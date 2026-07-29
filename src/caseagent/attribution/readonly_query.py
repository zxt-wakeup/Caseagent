#!/usr/bin/env python3
"""Run a guarded read-only ODPS query for case attribution."""

from __future__ import annotations

import argparse
import difflib
import importlib.util
import json
import os
import re
import sys
import tempfile
import time
import uuid
from math import ceil
from pathlib import Path
from typing import Any


REPO_ROOT = Path(__file__).resolve().parents[3]
DEFAULT_CONFIG = (
    REPO_ROOT
    / ".local"
    / "state"
    / "hermes-home"
    / "caseagent"
    / "data_value_query.yaml"
)
DEFAULT_LIMIT = 100
DEFAULT_RETRIES = 3
DEFAULT_RETRY_BASE_DELAY = 1.0
DEFAULT_AUTO_REPAIRS = 2
DEFAULT_DISPLAY_MAX_ROWS = 20
DEFAULT_DISPLAY_MAX_CELL_CHARS = 240
DEFAULT_SCHEMA_DIR = Path("knowledge/table_schema")
EVIDENCE_LEDGER_IMPL = Path(__file__).with_name("evidence_ledger.py")

_RETRYABLE_MESSAGE_MARKERS = (
    "connection reset",
    "connection aborted",
    "connection broken",
    "remote end closed connection",
    "remote disconnected",
    "broken pipe",
)

_SQL_ALIAS_STOP_WORDS = {
    "where",
    "join",
    "left",
    "right",
    "full",
    "inner",
    "outer",
    "cross",
    "on",
    "group",
    "order",
    "limit",
    "union",
    "having",
}
_COMMON_COLUMN_EQUIVALENTS = {
    "business_date": ("busi_date",),
    "busi_date": ("business_date",),
    "data_id": ("id",),
    "id": ("data_id",),
    "material_unit": ("material_unit_name",),
    "material_unit_name": ("material_unit",),
    "pos_store_id": ("shop_id",),
    "shop_code": ("store_code",),
    "shop_id": ("pos_store_id",),
    "shop_name": ("store_name",),
    "store_code": ("shop_code",),
    "store_name": ("shop_name",),
}
_UNRESOLVED_COLUMN_PATTERNS = (
    re.compile(r"column\s+[`'\"]?([\w.]+)[`'\"]?\s+cannot\s+be\s+resolved", re.I),
    re.compile(r"unknown\s+column\s+[`'\"]?([\w.]+)[`'\"]?", re.I),
    re.compile(r"invalid\s+column(?:\s+reference)?\s+[`'\"]?([\w.]+)[`'\"]?", re.I),
)


class QuerySafetyError(ValueError):
    """Raised when SQL does not satisfy read-only case-query guardrails."""


class QueryExecutionTimeout(TimeoutError):
    """Raised after an ODPS instance exceeds the bounded query runtime."""


def parse_schema_markdown(path: Path) -> dict[str, tuple[str, ...]]:
    """Read the locally distilled field and partition names for one ODPS table."""

    fields: list[str] = []
    partitions: list[str] = []
    section = ""
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if line.startswith("## "):
            section = line[3:].strip()
            continue
        match = re.match(r"\|\s*`([^`]+)`\s*\|", line)
        if match is None:
            continue
        name = match.group(1).strip()
        if section == "字段":
            fields.append(name)
        elif section == "分区":
            partitions.append(name)
    return {
        "fields": tuple(dict.fromkeys(fields)),
        "partitions": tuple(dict.fromkeys(partitions)),
    }


def referenced_table_aliases(statement: str) -> dict[str, str]:
    """Return physical table names keyed by table/base/explicit alias."""

    aliases: dict[str, str] = {}
    pattern = re.compile(
        r"\b(?:from|join)\s+`?([A-Za-z_]\w*(?:\.[A-Za-z_]\w*)+)`?"
        r"(?:\s+(?:as\s+)?([A-Za-z_]\w*))?",
        re.I,
    )
    for match in pattern.finditer(strip_sql_comments(statement)):
        table = match.group(1)
        alias = (match.group(2) or "").strip()
        aliases[table.casefold()] = table
        aliases[table.rsplit(".", 1)[-1].casefold()] = table
        if alias and alias.casefold() not in _SQL_ALIAS_STOP_WORDS:
            aliases[alias.casefold()] = table
    return aliases


def load_referenced_schemas(
    statement: str, *, schema_dir: Path = DEFAULT_SCHEMA_DIR
) -> tuple[dict[str, str], dict[str, dict[str, tuple[str, ...]]]]:
    aliases = referenced_table_aliases(statement)
    schemas: dict[str, dict[str, tuple[str, ...]]] = {}
    for table in dict.fromkeys(aliases.values()):
        path = schema_dir / f"{table}.md"
        if path.is_file():
            schemas[table] = parse_schema_markdown(path)
    return aliases, schemas


def schema_column_candidate(
    invalid: str,
    fields: tuple[str, ...],
    *,
    partitions: tuple[str, ...] = (),
) -> str | None:
    """Return only deterministic local-schema corrections; never guess a table."""

    by_fold = {value.casefold(): value for value in fields}
    folded = invalid.casefold()
    if folded in by_fold:
        return by_fold[folded]
    aliases = [
        by_fold[value.casefold()]
        for value in _COMMON_COLUMN_EQUIVALENTS.get(folded, ())
        if value.casefold() in by_fold
    ]
    if len(aliases) == 1:
        return aliases[0]
    if folded == "ds" and "ds" not in by_fold and len(partitions) == 1:
        return partitions[0]
    close = difflib.get_close_matches(folded, list(by_fold), n=2, cutoff=0.9)
    if len(close) == 1:
        return by_fold[close[0]]
    return None


def replace_sql_identifier(
    statement: str,
    *,
    old: str,
    new: str,
    qualifier: str = "",
) -> str:
    """Replace an identifier outside SQL string literals."""

    if old.casefold() == new.casefold() and old == new:
        return statement
    if qualifier:
        pattern = re.compile(
            rf"(?<![\w]){re.escape(qualifier)}\s*\.\s*{re.escape(old)}(?![\w])",
            re.I,
        )
        replacement = f"{qualifier}.{new}"
    else:
        pattern = re.compile(rf"(?<![\w]){re.escape(old)}(?![\w])", re.I)
        replacement = new
    parts = re.split(r"('(?:''|[^'])*')", statement)
    for index in range(0, len(parts), 2):
        parts[index] = pattern.sub(replacement, parts[index])
    return "".join(parts)


def repair_qualified_columns_from_local_schema(
    statement: str, *, schema_dir: Path = DEFAULT_SCHEMA_DIR
) -> tuple[str, list[dict[str, str]]]:
    """Fix qualified column names when the local schema gives one safe answer."""

    aliases, schemas = load_referenced_schemas(statement, schema_dir=schema_dir)
    repaired = statement
    repairs: list[dict[str, str]] = []
    qualified = list(
        re.finditer(r"(?<![\w])([A-Za-z_]\w*)\.([A-Za-z_]\w*)(?![\w])", statement)
    )
    for match in qualified:
        qualifier, column = match.groups()
        table = aliases.get(qualifier.casefold())
        schema = schemas.get(table or "")
        if schema is None:
            continue
        fields = schema["fields"]
        if column.casefold() in {value.casefold() for value in fields}:
            continue
        candidate = schema_column_candidate(
            column,
            fields,
            partitions=schema["partitions"],
        )
        if candidate is None:
            continue
        updated = replace_sql_identifier(
            repaired,
            old=column,
            new=candidate,
            qualifier=qualifier,
        )
        if updated != repaired:
            repairs.append(
                {
                    "kind": "local_schema_column",
                    "table": str(table),
                    "from": f"{qualifier}.{column}",
                    "to": f"{qualifier}.{candidate}",
                }
            )
            repaired = updated
    return repaired, repairs


def unresolved_column_from_error(exc: BaseException) -> str | None:
    for current in iter_exception_chain(exc):
        message = str(current)
        for pattern in _UNRESOLVED_COLUMN_PATTERNS:
            match = pattern.search(message)
            if match is not None:
                return match.group(1)
    return None


def repair_sql_from_error(
    statement: str,
    exc: BaseException,
    *,
    schema_dir: Path = DEFAULT_SCHEMA_DIR,
) -> tuple[str, dict[str, str] | None]:
    """Repair one unresolved column only when local schemas identify one target."""

    unresolved = unresolved_column_from_error(exc)
    if not unresolved:
        return statement, None
    aliases, schemas = load_referenced_schemas(statement, schema_dir=schema_dir)
    qualifier, _, column = unresolved.rpartition(".")
    candidate_matches: list[tuple[str, str]] = []
    if qualifier:
        table = aliases.get(qualifier.casefold())
        schema = schemas.get(table or "")
        if schema is not None:
            candidate = schema_column_candidate(
                column,
                schema["fields"],
                partitions=schema["partitions"],
            )
            if candidate:
                candidate_matches.append((str(table), candidate))
    else:
        for table, schema in schemas.items():
            candidate = schema_column_candidate(
                column,
                schema["fields"],
                partitions=schema["partitions"],
            )
            if candidate:
                candidate_matches.append((table, candidate))
    unique = list(dict.fromkeys(candidate_matches))
    if len(unique) != 1:
        return statement, None
    table, candidate = unique[0]
    repaired = replace_sql_identifier(
        statement,
        old=column,
        new=candidate,
        qualifier=qualifier,
    )
    if repaired == statement:
        return statement, None
    return repaired, {
        "kind": "odps_unresolved_column",
        "table": table,
        "from": unresolved,
        "to": f"{qualifier}.{candidate}" if qualifier else candidate,
    }


def parse_simple_yaml(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or ":" not in line:
            continue
        key, value = line.split(":", 1)
        value = value.strip()
        if "#" in value and not value.startswith(("'", '"')):
            value = value.split("#", 1)[0].strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in {"'", '"'}:
            value = value[1:-1]
        values[key.strip()] = value
    return values


def strip_sql_comments(sql: str) -> str:
    without_block = re.sub(r"/\*.*?\*/", " ", sql, flags=re.S)
    return "\n".join(line.split("--", 1)[0] for line in without_block.splitlines())


def normalized_sql(sql: str) -> str:
    return re.sub(r"\s+", " ", strip_sql_comments(sql)).strip()


def split_statements(sql: str) -> list[str]:
    statements = [
        part.strip() for part in strip_sql_comments(sql).split(";") if part.strip()
    ]
    return statements


def validate_readonly_sql(
    sql: str,
    *,
    require_partition: bool = True,
    require_limit: bool = True,
    partition_columns: tuple[str, ...] = (),
) -> str:
    statements = split_statements(sql)
    if len(statements) != 1:
        raise QuerySafetyError("SQL must contain exactly one statement.")

    statement = normalized_sql(statements[0])
    lowered = statement.lower()
    if not lowered.startswith(("select ", "with ")):
        raise QuerySafetyError("Only SELECT/WITH read-only SQL is allowed.")

    blocked = re.search(
        r"\b(insert|overwrite|update|delete|merge|drop|truncate|create|alter|grant|revoke|"
        r"write|put|add\s+file|set)\b",
        lowered,
    )
    if blocked:
        raise QuerySafetyError(f"Forbidden SQL keyword: {blocked.group(1)}")

    partition_names = tuple(
        dict.fromkeys(("ds", *(value.casefold() for value in partition_columns)))
    )
    partition_pattern = "|".join(re.escape(value) for value in partition_names)
    if require_partition and not re.search(
        rf"\b((?:{partition_pattern})\s*(=|between|in|like)|"
        rf"substr\s*\(\s*(?:{partition_pattern})\s*,|max_pt\s*\()",
        lowered,
    ):
        raise QuerySafetyError("SQL must include an explicit ds partition filter or MAX_PT.")

    if require_limit and not re.search(r"\blimit\s+\d+\b", lowered):
        raise QuerySafetyError("SQL must include LIMIT.")

    return statement


def read_sql(args: argparse.Namespace) -> str:
    sources = [bool(args.sql), bool(args.sql_file), args.stdin]
    if sum(sources) != 1:
        raise QuerySafetyError("Provide exactly one of --sql, --sql-file, or --stdin.")
    if args.sql:
        return args.sql
    if args.sql_file:
        return Path(args.sql_file).read_text(encoding="utf-8")
    return sys.stdin.read()


def build_odps(config: dict[str, str]) -> Any:
    try:
        from odps import ODPS, options
    except ImportError as exc:
        raise RuntimeError("pyodps is not installed; run `uv sync --group dev`.") from exc

    access_id = config.get("ODPS_ACCESS_ID") or config.get("access_id")
    secret = config.get("ODPS_SECRET_ACCESS_KEY") or config.get("secret_access_key")
    project = config.get("ODPS_PROJECT") or config.get("project")
    endpoint = config.get("ODPS_ENDPOINT") or config.get("endpoint")
    missing = [
        name
        for name, value in (
            ("ODPS_ACCESS_ID", access_id),
            ("ODPS_SECRET_ACCESS_KEY", secret),
            ("project", project),
            ("endpoint", endpoint),
        )
        if not value
    ]
    if missing:
        raise RuntimeError(f"Missing ODPS config keys: {', '.join(missing)}")

    timeout_value = config.get("timeout_sec")
    if timeout_value:
        try:
            timeout_sec = int(timeout_value)
        except ValueError as exc:
            raise RuntimeError("timeout_sec must be a positive integer.") from exc
        if timeout_sec <= 0:
            raise RuntimeError("timeout_sec must be a positive integer.")
        options.connect_timeout = timeout_sec
        options.read_timeout = timeout_sec

    return ODPS(access_id, secret, project, endpoint=endpoint)


def iter_exception_chain(exc: BaseException):
    """Yield an exception and its explicit / implicit causes once each."""

    current: BaseException | None = exc
    seen: set[int] = set()
    while current is not None and id(current) not in seen:
        seen.add(id(current))
        yield current
        current = current.__cause__ or current.__context__


def is_retryable_connection_error(exc: BaseException) -> bool:
    """Return whether an error is transient transport / gateway failure."""

    try:
        from odps import errors as odps_errors
        from requests import exceptions as requests_errors
    except ImportError:  # pragma: no cover - dependencies are validated by build_odps
        odps_errors = None
        requests_errors = None

    retryable_types: tuple[type[BaseException], ...] = (
        ConnectionError,
        TimeoutError,
    )
    if requests_errors is not None:
        retryable_types += (
            requests_errors.ConnectionError,
            requests_errors.Timeout,
            requests_errors.ChunkedEncodingError,
        )
    if odps_errors is not None:
        retryable_types += (
            odps_errors.ConnectTimeout,
            odps_errors.ServiceUnavailable,
            odps_errors.BadGatewayError,
        )

    for current in iter_exception_chain(exc):
        if isinstance(current, retryable_types):
            return True
        message = str(current).lower()
        if any(marker in message for marker in _RETRYABLE_MESSAGE_MARKERS):
            return True
    return False


def is_wait_timeout_error(exc: BaseException) -> bool:
    """Return whether PyODPS stopped waiting because the job deadline elapsed."""

    try:
        from odps import errors as odps_errors
    except ImportError:  # pragma: no cover - dependencies are validated by build_odps
        return False
    return any(
        isinstance(current, odps_errors.WaitTimeoutError)
        for current in iter_exception_chain(exc)
    )


def row_to_dict(row: Any) -> dict[str, Any]:
    names = getattr(row, "_name_indexes", None)
    if isinstance(names, dict):
        return {name: row[idx] for name, idx in names.items()}
    values = list(row)
    return {f"col_{idx + 1}": value for idx, value in enumerate(values)}


def compact_display_value(value: Any, *, max_chars: int) -> Any:
    if value is None or isinstance(value, (int, float, bool)):
        return value
    text = str(value)
    if len(text) <= max_chars:
        return value
    return text[: max(0, max_chars - 1)] + "…"


def display_rows(
    rows: list[dict[str, Any]],
    *,
    max_rows: int | None,
    max_cell_chars: int | None,
) -> tuple[list[dict[str, Any]], bool]:
    visible = rows if max_rows is None else rows[:max_rows]
    if max_cell_chars is not None:
        visible = [
            {
                key: compact_display_value(value, max_chars=max_cell_chars)
                for key, value in row.items()
            }
            for row in visible
        ]
    return visible, len(visible) < len(rows)


def emit_jsonl(
    rows: list[dict[str, Any]],
    *,
    max_rows: int | None = None,
    max_cell_chars: int | None = None,
) -> None:
    visible, truncated = display_rows(
        rows,
        max_rows=max_rows,
        max_cell_chars=max_cell_chars,
    )
    for row in visible:
        print(json.dumps(row, ensure_ascii=False, default=str))
    if truncated:
        print(
            f"Display truncated to {len(visible)} of {len(rows)} rows; full rows are in the evidence artifact.",
            file=sys.stderr,
        )


def emit_table(
    rows: list[dict[str, Any]],
    *,
    max_rows: int | None = None,
    max_cell_chars: int | None = None,
) -> None:
    if not rows:
        print("(no rows)")
        return
    visible, truncated = display_rows(
        rows,
        max_rows=max_rows,
        max_cell_chars=max_cell_chars,
    )
    headers = list(visible[0])
    print("\t".join(headers))
    for row in visible:
        print(
            "\t".join(
                "" if row.get(header) is None else str(row.get(header))
                for header in headers
            )
        )
    if truncated:
        print(
            f"(display truncated to {len(visible)} of {len(rows)} rows; full rows are in the evidence artifact)"
        )


def write_query_evidence(
    path: Path,
    *,
    statement: str,
    rows: list[dict[str, Any]],
    original_statement: str | None = None,
    auto_repairs: list[dict[str, str]] | None = None,
) -> None:
    """Persist one query artifact without credentials for ledger references."""

    path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "kind": "readonly_object_query",
        "artifact_id": str(uuid.uuid4()),
        "sql": statement,
        "row_count": len(rows),
        "rows": rows,
    }
    if original_statement is not None and original_statement != statement:
        payload["original_sql"] = original_statement
    if auto_repairs:
        payload["auto_repairs"] = auto_repairs
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    temporary_path = Path(temporary)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(payload, handle, ensure_ascii=False, default=str, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        # link(2) is an atomic no-clobber publish on the same filesystem.  An
        # exists()+replace() pair could overwrite evidence created by a second
        # ledger process between those two calls.
        try:
            os.link(temporary_path, path)
        except FileExistsError as exc:
            raise RuntimeError(
                f"Refusing to overwrite existing query evidence: {path}"
            ) from exc
    finally:
        temporary_path.unlink(missing_ok=True)


def load_evidence_ledger_impl() -> Any:
    spec = importlib.util.spec_from_file_location(
        "_case_attribution_evidence_ledger", EVIDENCE_LEDGER_IMPL
    )
    if spec is None or spec.loader is None:
        raise RuntimeError(f"Could not load evidence ledger from {EVIDENCE_LEDGER_IMPL}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def record_query_in_ledger(
    *,
    ledger_path: Path,
    evidence_output: Path,
    evidence_slot: str,
    action_id: str,
    observation: str,
    turn_id: int | None,
    fact_kind: str = "unknown",
    changed_object: str = "",
    before_value: str = "",
    after_value: str = "",
) -> None:
    ledger_impl = load_evidence_ledger_impl()
    registry = ledger_impl.load_registry()
    ledger = ledger_impl.read_ledger(ledger_path)
    record_args = argparse.Namespace(
        slot=evidence_slot,
        status="confirmed",
        action_id=action_id,
        evidence_kind="object_query",
        fact_kind=fact_kind,
        artifact_ref=str(evidence_output),
        observation=observation,
        changed_object=changed_object,
        before_value=before_value,
        after_value=after_value,
        turn_id=turn_id,
        failure_boundary="",
    )
    ledger_impl.record_slot(record_args, ledger, registry)
    ledger_impl.refresh_derived(registry, ledger)
    ledger_impl.validate_ledger(ledger, registry)
    ledger_impl.atomic_write_json(ledger_path, ledger)


def validate_query_ledger_request(
    *,
    ledger_path: Path,
    evidence_output: Path,
    evidence_slot: str,
    action_id: str,
    observation: str = "",
    fact_kind: str = "unknown",
    changed_object: str = "",
    before_value: str = "",
    after_value: str = "",
    statement: str = "",
) -> None:
    """Reject a query before execution when it is not the ledger's next action."""

    ledger_impl = load_evidence_ledger_impl()
    registry = ledger_impl.load_registry()
    ledger = ledger_impl.read_ledger(ledger_path)
    ledger_impl.validate_ledger(ledger, registry)
    ledger_impl.refresh_derived(registry, ledger)
    if ledger.get("phase") != "investigation":
        raise RuntimeError("Readonly evidence queries are only allowed in investigation phase.")
    by_id = ledger_impl.slots_by_id(ledger)
    slot = by_id.get(evidence_slot)
    if not slot or slot.get("status") != "open":
        raise RuntimeError(f"Evidence slot is not open: {evidence_slot}")
    specs = ledger_impl.slot_specs(registry, ledger)
    allowed_for_slot = set(specs[evidence_slot].get("allowed_actions", []))
    if action_id not in allowed_for_slot:
        raise RuntimeError(
            f"Action {action_id!r} is not allowed for slot {evidence_slot!r}."
        )
    current_actions = ledger_impl.active_open_actions(registry, ledger)
    if action_id not in set(current_actions):
        raise RuntimeError(
            f"Action {action_id!r} is outside allowed_next_actions: "
            + ", ".join(current_actions)
        )
    if "object_query" not in set(
        specs[evidence_slot].get("allowed_evidence_kinds", [])
    ):
        raise RuntimeError(f"Slot does not accept object_query evidence: {evidence_slot}")
    ledger_impl.validate_query_sql_for_slot(
        statement,
        slot_id=evidence_slot,
        spec=specs[evidence_slot],
        ledger=ledger,
    )
    if not observation.strip():
        raise RuntimeError("Evidence observation must not be blank.")
    if fact_kind not in set(registry.get("root_fact_kinds", [])):
        raise RuntimeError(f"Unknown fact_kind: {fact_kind}")
    if evidence_slot == "root_trigger_fact":
        if not changed_object.strip() or not before_value.strip() or not after_value.strip():
            raise RuntimeError(
                "root_trigger_fact requires changed_object, before_value and after_value."
            )
        if before_value.strip() == after_value.strip():
            raise RuntimeError("Root trigger before_value and after_value must differ.")
        if ledger_impl.root_fact_is_shallow(
            registry,
            fact_kind,
            observation,
            changed_object,
            before_value,
            after_value,
        ):
            raise RuntimeError("A shallow/unknown fact cannot fill root_trigger_fact.")
    if evidence_output.exists():
        raise RuntimeError(f"Evidence output already exists: {evidence_output}")


def execute_query_with_retries(
    statement: str,
    config: dict[str, str],
    *,
    reader_limit: int,
    retries: int = DEFAULT_RETRIES,
    retry_base_delay: float = DEFAULT_RETRY_BASE_DELAY,
    query_timeout_sec: float | None = None,
    sleep_func=time.sleep,
) -> list[dict[str, Any]]:
    """Execute a guarded query and retry only transient connection failures.

    Once an instance has been created, retries reconnect to that instance and
    reopen its result reader instead of submitting duplicate compute work.
    """

    instance_id: str | None = None
    submission_id = str(uuid.uuid4())
    deadline = (
        time.monotonic() + query_timeout_sec
        if query_timeout_sec is not None
        else None
    )

    for attempt in range(retries + 1):
        remaining = None if deadline is None else deadline - time.monotonic()
        if remaining is not None and remaining <= 0:
            raise QueryExecutionTimeout(
                f"ODPS query exceeded {query_timeout_sec:g}s before completion "
                f"(instance_id={instance_id or 'not_submitted'})."
            )
        try:
            effective_config = dict(config)
            if remaining is not None:
                configured_transport_timeout = int(
                    effective_config.get("timeout_sec") or ceil(remaining)
                )
                effective_config["timeout_sec"] = str(
                    max(1, min(configured_transport_timeout, ceil(remaining)))
                )
            odps = build_odps(effective_config)
            if instance_id is None:
                instance = odps.run_sql(
                    statement,
                    unique_identifier_id=submission_id,
                )
                instance_id = instance.id
            else:
                instance = odps.get_instance(instance_id)

            if remaining is None:
                instance.wait_for_success()
            else:
                instance.wait_for_success(timeout=max(0.001, remaining))
            rows: list[dict[str, Any]] = []
            with instance.open_reader(reopen=True) as reader:
                for row in reader:
                    rows.append(row_to_dict(row))
                    if len(rows) >= reader_limit:
                        break
            return rows
        except Exception as exc:
            if is_wait_timeout_error(exc):
                try:
                    instance.stop()
                except Exception as stop_exc:  # pragma: no cover - best effort cleanup
                    print(
                        f"Failed to stop timed-out ODPS instance {instance_id}: "
                        f"{type(stop_exc).__name__}: {stop_exc}",
                        file=sys.stderr,
                    )
                timeout_label = (
                    f"{query_timeout_sec:g}s"
                    if query_timeout_sec is not None
                    else "the configured wait deadline"
                )
                raise QueryExecutionTimeout(
                    f"ODPS query exceeded {timeout_label} "
                    f"(instance_id={instance_id})."
                ) from exc
            if attempt >= retries or not is_retryable_connection_error(exc):
                raise

            delay = retry_base_delay * (2**attempt)
            phase = "existing instance" if instance_id is not None else "submission"
            print(
                "Retryable ODPS connection error "
                f"({type(exc).__name__}, {phase}); retrying in {delay:g}s "
                f"[{attempt + 1}/{retries}].",
                file=sys.stderr,
            )
            sleep_func(delay)

    raise AssertionError("ODPS retry loop exited unexpectedly")  # pragma: no cover


def execute_query_with_auto_repairs(
    statement: str,
    config: dict[str, str],
    *,
    reader_limit: int,
    retries: int = DEFAULT_RETRIES,
    retry_base_delay: float = DEFAULT_RETRY_BASE_DELAY,
    query_timeout_sec: float | None = None,
    auto_repairs: int = DEFAULT_AUTO_REPAIRS,
    schema_dir: Path = DEFAULT_SCHEMA_DIR,
) -> tuple[str, list[dict[str, Any]], list[dict[str, str]]]:
    """Execute SQL and retry deterministic schema corrections without an LLM turn."""

    effective = statement
    repairs: list[dict[str, str]] = []
    for repair_attempt in range(auto_repairs + 1):
        try:
            rows = execute_query_with_retries(
                effective,
                config,
                reader_limit=reader_limit,
                retries=retries,
                retry_base_delay=retry_base_delay,
                query_timeout_sec=query_timeout_sec,
            )
            return effective, rows, repairs
        except Exception as exc:
            if repair_attempt >= auto_repairs:
                raise
            repaired, repair = repair_sql_from_error(
                effective,
                exc,
                schema_dir=schema_dir,
            )
            if repair is None or repaired == effective:
                raise
            _, schemas = load_referenced_schemas(repaired, schema_dir=schema_dir)
            partition_columns = tuple(
                dict.fromkeys(
                    value
                    for schema in schemas.values()
                    for value in schema["partitions"]
                )
            )
            effective = validate_readonly_sql(
                repaired,
                partition_columns=partition_columns,
            )
            repairs.append(repair)
            print(
                "Auto-repaired query from local schema: "
                f"{repair['from']} -> {repair['to']} ({repair['table']}).",
                file=sys.stderr,
            )
    raise AssertionError("ODPS auto-repair loop exited unexpectedly")  # pragma: no cover


def write_execution_metadata(
    path: Path | None,
    *,
    original_statement: str,
    effective_statement: str,
    auto_repairs: list[dict[str, str]],
    row_count: int | None,
    status: str,
) -> None:
    if path is None:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "status": status,
        "original_sql": original_statement,
        "effective_sql": effective_statement,
        "auto_repairs": auto_repairs,
        "row_count": row_count,
    }
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    temporary_path = Path(temporary)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(payload, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary_path, path)
    finally:
        temporary_path.unlink(missing_ok=True)


def run_query(args: argparse.Namespace) -> int:
    sql = read_sql(args)
    schema_dir = Path(getattr(args, "schema_dir", DEFAULT_SCHEMA_DIR))
    execution_metadata_output = getattr(args, "execution_metadata_output", None)
    original_statement = normalized_sql(sql.rstrip(";\n"))
    strict_sql = bool(getattr(args, "strict_sql", False))
    if strict_sql:
        locally_repaired, local_repairs = original_statement, []
    else:
        locally_repaired, local_repairs = repair_qualified_columns_from_local_schema(
            original_statement,
            schema_dir=schema_dir,
        )
    _, local_schemas = load_referenced_schemas(
        locally_repaired,
        schema_dir=schema_dir,
    )
    partition_columns = tuple(
        dict.fromkeys(
            value
            for schema in local_schemas.values()
            for value in schema["partitions"]
        )
    )
    statement = validate_readonly_sql(
        locally_repaired,
        require_partition=not args.allow_no_partition,
        require_limit=not args.allow_no_limit,
        partition_columns=partition_columns,
    )

    if args.dry_run:
        payload = {
            "status": "validated",
            "sql": statement,
            "auto_repairs": local_repairs,
        }
        print(json.dumps(payload, ensure_ascii=False))
        write_execution_metadata(
            Path(execution_metadata_output) if execution_metadata_output else None,
            original_statement=original_statement,
            effective_statement=statement,
            auto_repairs=local_repairs,
            row_count=None,
            status="validated",
        )
        return 0

    def execute() -> tuple[str, list[dict[str, Any]], list[dict[str, str]]]:
        config = parse_simple_yaml(Path(args.config))
        # An explicit --max-rows may intentionally exceed the operator default.
        # The SQL itself remains partition- and LIMIT-bounded.
        configured_limit = int(
            config.get("default_max_rows", DEFAULT_LIMIT) or DEFAULT_LIMIT
        )
        reader_limit = (
            configured_limit if args.max_rows is None else int(args.max_rows)
        )
        return execute_query_with_auto_repairs(
            statement,
            config,
            reader_limit=reader_limit,
            retries=args.retries,
            retry_base_delay=args.retry_base_delay,
            query_timeout_sec=args.query_timeout_sec,
            auto_repairs=(
                0
                if strict_sql
                else getattr(args, "auto_repairs", DEFAULT_AUTO_REPAIRS)
            ),
            schema_dir=schema_dir,
        )

    effective_statement = statement
    repairs = list(local_repairs)
    if args.evidence_ledger:
        ledger_impl = load_evidence_ledger_impl()
        ledger_path = Path(args.evidence_ledger)
        evidence_output = Path(args.evidence_output)
        # Keep the authorization check, query and commit in one transaction.
        # This deliberately serializes evidence queries for a case: concurrent
        # network work is less important than preserving one-query-one-slot.
        with ledger_impl.ledger_lock(ledger_path):
            validate_query_ledger_request(
                ledger_path=ledger_path,
                evidence_output=evidence_output,
                evidence_slot=args.evidence_slot,
                action_id=args.action_id,
                observation=args.evidence_observation,
                fact_kind=args.fact_kind,
                changed_object=args.changed_object,
                before_value=args.before_value,
                after_value=args.after_value,
                statement=statement,
            )
            effective_statement, rows, execution_repairs = execute()
            repairs.extend(execution_repairs)
            _, effective_schemas = load_referenced_schemas(
                effective_statement,
                schema_dir=schema_dir,
            )
            effective_partition_columns = tuple(
                dict.fromkeys(
                    value
                    for schema in effective_schemas.values()
                    for value in schema["partitions"]
                )
            )
            effective_statement = validate_readonly_sql(
                effective_statement,
                require_partition=not args.allow_no_partition,
                require_limit=not args.allow_no_limit,
                partition_columns=effective_partition_columns,
            )
            if effective_statement != statement:
                validate_query_ledger_request(
                    ledger_path=ledger_path,
                    evidence_output=evidence_output,
                    evidence_slot=args.evidence_slot,
                    action_id=args.action_id,
                    observation=args.evidence_observation,
                    fact_kind=args.fact_kind,
                    changed_object=args.changed_object,
                    before_value=args.before_value,
                    after_value=args.after_value,
                    statement=effective_statement,
                )
            artifact_created = False
            try:
                write_query_evidence(
                    evidence_output,
                    statement=effective_statement,
                    rows=rows,
                    original_statement=original_statement,
                    auto_repairs=repairs,
                )
                artifact_created = True
                record_query_in_ledger(
                    ledger_path=ledger_path,
                    evidence_output=evidence_output,
                    evidence_slot=args.evidence_slot,
                    action_id=args.action_id,
                    observation=args.evidence_observation,
                    turn_id=args.turn_id,
                    fact_kind=args.fact_kind,
                    changed_object=args.changed_object,
                    before_value=args.before_value,
                    after_value=args.after_value,
                )
            except BaseException:
                # We created this immutable artifact in the transaction, so it
                # is safe to remove if the ledger commit rejects it.  This lets
                # the same bounded action be retried instead of leaving an
                # orphan that permanently occupies --evidence-output.
                if artifact_created:
                    evidence_output.unlink(missing_ok=True)
                raise
    else:
        effective_statement, rows, execution_repairs = execute()
        repairs.extend(execution_repairs)

    write_execution_metadata(
        Path(execution_metadata_output) if execution_metadata_output else None,
        original_statement=original_statement,
        effective_statement=effective_statement,
        auto_repairs=repairs,
        row_count=len(rows),
        status="completed",
    )

    full_output = bool(getattr(args, "full_output", False))
    display_max_rows = (
        None if full_output else getattr(args, "display_max_rows", DEFAULT_DISPLAY_MAX_ROWS)
    )
    display_max_cell_chars = (
        None
        if full_output
        else getattr(args, "display_max_cell_chars", DEFAULT_DISPLAY_MAX_CELL_CHARS)
    )
    if args.format == "jsonl":
        emit_jsonl(
            rows,
            max_rows=display_max_rows,
            max_cell_chars=display_max_cell_chars,
        )
    else:
        emit_table(
            rows,
            max_rows=display_max_rows,
            max_cell_chars=display_max_cell_chars,
        )
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Execute one guarded read-only ODPS SQL statement for case attribution.",
    )
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--sql", help="SQL text to execute.")
    source.add_argument("--sql-file", help="Path to a SQL file.")
    source.add_argument("--stdin", action="store_true", help="Read SQL from stdin.")
    parser.add_argument("--config", default=str(DEFAULT_CONFIG), help="ODPS config path.")
    parser.add_argument("--format", choices=("table", "jsonl"), default="table")
    parser.add_argument(
        "--max-rows",
        type=int,
        help=(
            "Maximum returned rows. When omitted, use the configured default; "
            "explicit values may override it."
        ),
    )
    parser.add_argument(
        "--retries",
        type=int,
        default=DEFAULT_RETRIES,
        help="Retry transient connection failures this many times (default: 3).",
    )
    parser.add_argument(
        "--retry-base-delay",
        type=float,
        default=DEFAULT_RETRY_BASE_DELAY,
        help="Initial retry delay in seconds; subsequent delays double (default: 1).",
    )
    parser.add_argument(
        "--query-timeout-sec",
        type=float,
        help=(
            "Maximum wall-clock seconds for one ODPS query, including submission, "
            "polling and connection retries. The remote instance is stopped on timeout."
        ),
    )
    parser.add_argument(
        "--auto-repairs",
        type=int,
        default=DEFAULT_AUTO_REPAIRS,
        help=(
            "Retry deterministic local-schema corrections this many times "
            "before returning the error to the caller (default: 2)."
        ),
    )
    parser.add_argument(
        "--strict-sql",
        action="store_true",
        help=(
            "Execute the supplied statement without local-schema rewrites or "
            "error-driven SQL repairs."
        ),
    )
    parser.add_argument(
        "--schema-dir",
        default=str(DEFAULT_SCHEMA_DIR),
        help="Local distilled table-schema directory used for deterministic repairs.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help=(
            "Validate SQL without connecting to ODPS. Normal execution already validates "
            "before connecting, so agents should not call dry-run separately."
        ),
    )
    parser.add_argument(
        "--display-max-rows",
        type=int,
        default=DEFAULT_DISPLAY_MAX_ROWS,
        help="Rows printed to the caller; the immutable evidence artifact keeps all rows.",
    )
    parser.add_argument(
        "--display-max-cell-chars",
        type=int,
        default=DEFAULT_DISPLAY_MAX_CELL_CHARS,
        help="Maximum characters printed per cell; evidence artifacts remain lossless.",
    )
    parser.add_argument("--full-output", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--execution-metadata-output", help=argparse.SUPPRESS)
    parser.add_argument("--allow-no-partition", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument("--allow-no-limit", action="store_true", help=argparse.SUPPRESS)
    parser.add_argument(
        "--evidence-ledger",
        help="Ledger JSON to update after a successful query; requires all evidence options.",
    )
    parser.add_argument("--evidence-slot", help="Exactly one ledger slot filled by this query.")
    parser.add_argument("--action-id", help="Allowed ledger action id for this query.")
    parser.add_argument("--evidence-output", help="JSON artifact path for query rows and SQL.")
    parser.add_argument("--evidence-observation", help="Concise object-level observation.")
    parser.add_argument(
        "--fact-kind",
        default="unknown",
        help="Structured root fact kind; required when filling root_trigger_fact.",
    )
    parser.add_argument("--changed-object", default="")
    parser.add_argument("--before-value", default="")
    parser.add_argument("--after-value", default="")
    parser.add_argument("--turn-id", type=int, help="Optional trajectory turn id for the slot.")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if args.retries < 0:
        parser.error("--retries must be zero or greater.")
    if args.retry_base_delay < 0:
        parser.error("--retry-base-delay must be zero or greater.")
    if args.query_timeout_sec is not None and args.query_timeout_sec <= 0:
        parser.error("--query-timeout-sec must be positive.")
    if args.auto_repairs < 0:
        parser.error("--auto-repairs must be zero or greater.")
    if args.max_rows is not None and args.max_rows < 1:
        parser.error("--max-rows must be a positive integer.")
    if args.display_max_rows < 1:
        parser.error("--display-max-rows must be a positive integer.")
    if args.display_max_cell_chars < 16:
        parser.error("--display-max-cell-chars must be at least 16.")
    evidence_options = (
        args.evidence_ledger,
        args.evidence_slot,
        args.action_id,
        args.evidence_output,
        args.evidence_observation,
    )
    if any(evidence_options) and not all(evidence_options):
        parser.error(
            "--evidence-ledger, --evidence-slot, --action-id, "
            "--evidence-output and --evidence-observation must be used together."
        )
    try:
        return run_query(args)
    except QuerySafetyError as exc:
        print(f"Query rejected: {exc}", file=sys.stderr)
        return 2
    except QueryExecutionTimeout as exc:
        print(f"Query timed out: {exc}", file=sys.stderr)
        return 124
    except Exception as exc:
        print(f"Query failed: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
