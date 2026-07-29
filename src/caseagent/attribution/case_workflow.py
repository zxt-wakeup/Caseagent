#!/usr/bin/env python3
"""Deterministic workflow for HDL operational shortage and expiry cases."""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
import re
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import date, datetime, timedelta
from pathlib import Path
from typing import Any


MODULE_ROOT = Path(__file__).resolve().parent
REPO_ROOT = MODULE_ROOT.parents[2]
RESOURCE_ROOT = MODULE_ROOT / "resources"
CATALOG_PATH = RESOURCE_ROOT / "query_catalog.json"
RULES_PATH = RESOURCE_ROOT / "workflow_rules.json"
SQL_ROOT = RESOURCE_ROOT / "sql"
QUERY_RUNNER = Path(__file__).with_name("readonly_query.py")
ROUTE_CATALOG_PATH = RESOURCE_ROOT / "route_catalog.json"
DEFAULT_RUNTIME = REPO_ROOT / ".local" / "artifacts"
MANIFEST_VERSION = 2
SAFE_ID = re.compile(r"[^A-Za-z0-9_.-]+")
PLACEHOLDER = re.compile(
    r"(?:\$\{([a-z_]+)\}|\{\{([a-z_]+)\}\})"
)
QUERY_TIMEOUT_RETURNCODE = 124
DEFAULT_TEMPLATE_TIMEOUT_SEC = 30.0
DEFAULT_DIAGNOSTIC_TIMEOUT_SEC = 15.0
DEFAULT_FALLBACK_TIMEOUT_SEC = 45.0
DEFAULT_FALLBACK_MAX_REVISIONS = 3
DEFAULT_SUBPROCESS_GRACE_SEC = 5.0
DEFAULT_MAX_PARALLEL_QUERIES = 8
KEY_DATA_GROUP_STEPS = {
    "recommendation_fulfillment": (
        "recommend_order_detail",
        "recommend_order_rollup",
    ),
    "inventory_flow": ("inventory_flow",),
    "inventory_count": ("inventory_count",),
}
SHORTAGE_KEY_DATA_GROUP_STEPS = {
    "shortage_attribution": ("sellout_attribution",),
    **KEY_DATA_GROUP_STEPS,
}
FOLLOWUP_V1_STAGE_ORDER = [
    "router",
    "query",
    "trace",
    "challenge",
    "draft",
    "review",
    "output",
]
FOLLOWUP_V1_STAGE_REFS = {
    "router": [
        "skills/case-attribution/references/investigation-routing.md",
        "skills/case-attribution/references/evidence-ledger.md",
    ],
    "query": ["skills/case-attribution/references/investigation-query.md"],
    "trace": ["skills/case-attribution/references/investigation-trace.md"],
    "challenge": ["skills/case-attribution/references/evidence-ledger.md"],
    "draft": ["skills/case-attribution/references/draft.md"],
    "review": ["skills/case-attribution/references/review.md"],
    "output": ["skills/case-attribution/references/output.md"],
}
V1_ROUTER_SCRIPT = MODULE_ROOT / "route_hint.py"
V1_LEDGER_SCRIPT = MODULE_ROOT / "evidence_ledger.py"
V1_QUERY_SCRIPT = MODULE_ROOT / "readonly_query.py"
V1_PHASE_CONTEXT_SCRIPT = MODULE_ROOT / "phase_context_packet.py"


class WorkflowError(ValueError):
    """Raised when a case cannot safely advance."""


def execution_rules() -> dict[str, Any]:
    rules = read_json(RULES_PATH).get("execution", {})
    return {
        "template_timeout_sec": float(
            rules.get("template_timeout_sec", DEFAULT_TEMPLATE_TIMEOUT_SEC)
        ),
        "diagnostic_timeout_sec": float(
            rules.get("diagnostic_timeout_sec", DEFAULT_DIAGNOSTIC_TIMEOUT_SEC)
        ),
        "fallback_timeout_sec": float(
            rules.get("fallback_timeout_sec", DEFAULT_FALLBACK_TIMEOUT_SEC)
        ),
        "fallback_max_revisions": int(
            rules.get(
                "fallback_max_revisions",
                DEFAULT_FALLBACK_MAX_REVISIONS,
            )
        ),
        "subprocess_grace_sec": float(
            rules.get("subprocess_grace_sec", DEFAULT_SUBPROCESS_GRACE_SEC)
        ),
        "max_parallel_queries": int(
            rules.get("max_parallel_queries", DEFAULT_MAX_PARALLEL_QUERIES)
        ),
    }


def read_json(path: Path) -> dict[str, Any]:
    value = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(value, dict):
        raise WorkflowError(f"{path} must contain a JSON object.")
    return value


def atomic_json(path: Path, payload: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    temp_path = Path(temporary)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(payload, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temp_path, path)
    finally:
        temp_path.unlink(missing_ok=True)


def run_v1_script(script: Path, *arguments: str) -> subprocess.CompletedProcess[str]:
    """Run one restored v1 script without reimplementing its behavior."""

    if not script.is_file():
        raise WorkflowError(f"Restored v1 script is unavailable: {script}")
    completed = subprocess.run(
        [sys.executable, str(script), *arguments],
        cwd=REPO_ROOT,
        capture_output=True,
        text=True,
        check=False,
    )
    if completed.returncode != 0:
        detail = completed.stderr.strip() or completed.stdout.strip()
        raise WorkflowError(
            f"Restored v1 script failed ({script.name}, rc={completed.returncode}): "
            f"{detail or 'no output'}"
        )
    return completed


def case_relative_ref(
    manifest_path: Path, artifact: Path, *, require_file: bool = False
) -> str:
    """Return a normalized artifact reference contained by the current run dir."""

    run_dir = manifest_path.parent.resolve()
    if artifact.is_absolute():
        candidate = artifact.resolve()
    else:
        repo_candidate = (REPO_ROOT / artifact).resolve()
        run_candidate = (run_dir / artifact).resolve()
        candidate = (
            repo_candidate
            if repo_candidate == run_dir or run_dir in repo_candidate.parents
            else run_candidate
        )
    try:
        relative = candidate.relative_to(run_dir)
    except ValueError as exc:
        raise WorkflowError(
            f"Follow-up artifact must be inside the current run directory: {artifact}"
        ) from exc
    if require_file and not candidate.is_file():
        raise WorkflowError(f"Follow-up artifact does not exist: {candidate}")
    return str(relative)


def artifact_path(manifest_path: Path, reference: str) -> Path:
    """Resolve a controller-owned relative artifact reference safely."""

    if not reference.strip():
        raise WorkflowError("Follow-up artifact reference cannot be empty.")
    run_dir = manifest_path.parent.resolve()
    candidate = (run_dir / reference).resolve()
    try:
        candidate.relative_to(run_dir)
    except ValueError as exc:
        raise WorkflowError(f"Unsafe follow-up artifact reference: {reference}") from exc
    return candidate


def safe_case_id(value: str) -> str:
    cleaned = SAFE_ID.sub("-", value.strip()).strip(".-")
    if not cleaned:
        raise WorkflowError("case_id cannot be empty.")
    return cleaned[:120]


def sql_literal(value: Any, *, field: str) -> str:
    text = str(value).strip()
    if not text:
        raise WorkflowError(f"Missing template value: {field}")
    if "'" in text or "\x00" in text:
        raise WorkflowError(f"Unsafe template value: {field}")
    return text


def parse_issue_date(
    prompt: str,
    *,
    reference_date: date | None = None,
) -> date:
    from caseagent.attribution.validate_case_profile import prompt_dates

    inferred_dates = prompt_dates(prompt, reference_date=reference_date)
    if inferred_dates:
        return inferred_dates[0].date()
    iso = re.search(r"(20\d{2})[-/.年](\d{1,2})[-/.月](\d{1,2})日?", prompt)
    if iso:
        return date(*(int(part) for part in iso.groups()))
    compact = re.search(r"\b(20\d{2})(\d{2})(\d{2})\b", prompt)
    if compact:
        return date(*(int(part) for part in compact.groups()))
    raise WorkflowError("无法从原始问题识别问题日期。")


def extract_labeled(prompt: str, labels: tuple[str, ...]) -> str:
    label_pattern = "|".join(re.escape(item) for item in labels)
    match = re.search(
        rf"(?:{label_pattern})\s*[：:]\s*([^·,，；;\n]+)",
        prompt,
        flags=re.I,
    )
    return match.group(1).strip() if match else ""


def parse_target(prompt: str) -> dict[str, str]:
    issue = parse_issue_date(prompt)
    store_name = extract_labeled(prompt, ("门店", "店名", "门店名称"))
    material_code = extract_labeled(prompt, ("物料", "物料编码", "商品编码"))
    material_match = re.search(r"\d{5,16}", material_code)
    if not store_name:
        raise WorkflowError("无法从原始问题识别门店名称。")
    if material_match is None:
        raise WorkflowError("无法从原始问题识别物料编码。")
    if "过期" in prompt or "临期" in prompt or "效期" in prompt:
        case_type = "expiry"
    elif "缺货" in prompt or "库存不足" in prompt or "没开够" in prompt:
        case_type = "shortage"
    else:
        raise WorkflowError("当前 skill 只处理运营缺货或过期 case。")
    production_date = ""
    production_match = re.search(r"(\d{1,2})月(\d{1,2})日?生产", prompt)
    if production_match:
        production_date = date(
            issue.year,
            int(production_match.group(1)),
            int(production_match.group(2)),
        ).strftime("%Y%m%d")
    return {
        "issue_date": issue.strftime("%Y%m%d"),
        "store_name": store_name,
        "store_code": "",
        "shop_id": "",
        "material_code": material_match.group(0),
        "material_name": "",
        "base_unit": "",
        "production_date": production_date,
        "case_type": case_type,
    }


def date_windows(
    issue: date,
    *,
    production_date: str = "",
    decision_date: str = "",
    comparison_decision_date: str = "",
) -> dict[str, str]:
    fmt = lambda value: value.strftime("%Y%m%d")
    start_date = fmt(issue - timedelta(days=5))
    end_date = fmt(issue + timedelta(days=1))
    decision = (
        datetime.strptime(decision_date, "%Y%m%d").date()
        if decision_date
        else issue - timedelta(days=2)
    )
    comparison = (
        datetime.strptime(comparison_decision_date, "%Y%m%d").date()
        if comparison_decision_date
        else decision - timedelta(days=1)
    )
    return {
        "issue_date": fmt(issue),
        "decision_date": fmt(decision),
        "comparison_decision_date": fmt(comparison),
        "start_date": start_date,
        "end_date": end_date,
        "window_start": start_date,
        "window_end": end_date,
        "partition_start": start_date,
        "partition_end": end_date,
        "receipt_start": fmt(issue - timedelta(days=14)),
        "receipt_partition_start": fmt(issue - timedelta(days=14)),
        "deduction_start": production_date or fmt(issue - timedelta(days=7)),
        "diagnostic_date_start": fmt(issue - timedelta(days=14)),
        "diagnostic_date_end": fmt(issue + timedelta(days=7)),
    }


def selected_steps(case_type: str, catalog: dict[str, Any]) -> list[dict[str, Any]]:
    result: list[dict[str, Any]] = []
    for step_id, definition in catalog["steps"].items():
        if not definition.get("fixed_initial"):
            continue
        case_types = definition.get("case_types")
        if case_types is not None and case_type not in case_types:
            continue
        if case_types is None and definition.get("case_type") not in (None, case_type):
            continue
        if definition.get("conditional"):
            continue
        result.append(
            {
                "step_id": step_id,
                "status": "pending",
                "required": bool(definition.get("required")),
                "template": definition["template"],
                "attempt_refs": [],
                "diagnostic_refs": [],
                "fallback_ref": "",
                "fallback_attempt_count": 0,
                "zero_review_ref": "",
                "zero_review_decision_ref": "",
                "zero_review_status": "not_required",
                "zero_review_kind": "",
                "row_count": None,
                "observation": "",
                "error": "",
            }
        )
    return result


def key_data_group_steps(manifest: dict[str, Any]) -> dict[str, tuple[str, ...]]:
    """Return the grounded key-data contract for the current case type."""

    if manifest.get("case_type") == "shortage":
        return SHORTAGE_KEY_DATA_GROUP_STEPS
    return KEY_DATA_GROUP_STEPS


def target_from_profile(profile: dict[str, Any]) -> dict[str, str]:
    """Map a validated Codex profile into the executor's fixed template values."""

    store = profile.get("store", {})
    material = profile.get("material", {})
    issue_date = str(profile.get("issue_date") or "")
    return {
        "issue_date": issue_date,
        "store_name": str(store.get("name") or "").strip(),
        "store_code": "",
        "shop_id": str(store.get("shop_id") or "").strip(),
        "material_code": str(material.get("code") or "").strip(),
        "material_name": str(material.get("name") or "").strip(),
        "base_unit": "",
        "production_date": "",
        "case_type": str(profile.get("case_type") or ""),
    }


def prepare_manifest(
    *,
    prompt: str | None = None,
    case_id: str | None = None,
    output_dir: Path | None = None,
    case_profile: Path | None = None,
) -> tuple[Path, dict[str, Any]]:
    """Create a script-owned manifest from legacy text or a validated profile."""

    profile: dict[str, Any] | None = None
    if case_profile is not None:
        profile = read_json(case_profile)
        validator_path = MODULE_ROOT / "validate_case_profile.py"
        spec = importlib.util.spec_from_file_location("_case_profile_validator", validator_path)
        if spec is None or spec.loader is None:
            raise WorkflowError("Case profile validator is unavailable.")
        validator = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(validator)
        try:
            profile = validator.validate_profile(profile)
        except ValueError as exc:
            raise WorkflowError(str(exc)) from exc
        target = target_from_profile(profile)
        prompt = str(profile.get("raw_prompt") or "")
        profile_case_id = str(profile.get("case_id") or "")
        if not profile_case_id:
            raise WorkflowError(
                "case_profile.case_id is missing; dispatch it through "
                "`uv run caseagent dispatch` first."
            )
        if case_id and safe_case_id(case_id) != safe_case_id(profile_case_id):
            raise WorkflowError("case_id does not match case_profile.case_id.")
        case_id = profile_case_id
    elif prompt is not None and case_id is not None:
        target = parse_target(prompt)
    else:
        raise WorkflowError("prepare needs --prompt/--case-id or --case-profile.")
    assert prompt is not None and case_id is not None
    issue = datetime.strptime(target["issue_date"], "%Y%m%d").date()
    catalog = read_json(CATALOG_PATH)
    case_dir = output_dir or DEFAULT_RUNTIME / safe_case_id(case_id)
    manifest_path = case_dir / "case_run.json"
    if manifest_path.exists():
        raise WorkflowError(f"Manifest already exists: {manifest_path}")
    manifest = {
        "version": MANIFEST_VERSION,
        "case_id": safe_case_id(case_id),
        "created_at": datetime.now().astimezone().isoformat(),
        "updated_at": datetime.now().astimezone().isoformat(),
        "prompt": prompt,
        "target": target,
        "case_type": target["case_type"],
        "route_id": (
            str(profile.get("route_id") or "")
            if profile is not None
            else f"ops_{target['case_type']}"
        ),
        "routing": (
            dict(profile.get("routing", {}))
            if profile is not None
            else {}
        ),
        "case_profile_ref": str(case_profile.resolve()) if case_profile else "",
        "required_evidence_groups": (
            list(profile.get("required_evidence_groups", [])) if profile else []
        ),
        "date_windows": date_windows(
            issue,
            production_date=target.get("production_date", ""),
            decision_date=(
                str(profile.get("date_alignment", {}).get("decision_date") or "")
                if profile
                else ""
            ),
            comparison_decision_date=(
                str(
                    profile.get("date_alignment", {}).get(
                        "comparison_decision_date"
                    )
                    or ""
                )
                if profile
                else ""
            ),
        ),
        "steps": selected_steps(target["case_type"], catalog),
        "query_attempts": [],
        "facts": {},
        "analysis_questions": [],
        "analysis": {
            "status": "not_submitted",
            "stage": "",
            "preliminary_conclusion": "",
            "key_data_summary": [],
            "reasons": [],
            "recalled_text_refs": [],
            "supplementary_query_suggestions": [],
            "competing_hypotheses": [],
            "next_validation": "",
            "failure_boundary": ""
        },
        "preliminary_analysis": {},
        "interaction": {
            "initial_attribution_completed": False,
            "phase": "initial_preparing",
            "turn_count": 1,
            "turns": [
                {
                    "turn_no": 1,
                    "kind": "initial",
                    "user_instruction": prompt,
                    "status": "running",
                    "plan_ref": "",
                    "analysis_ref": "",
                }
            ],
        },
        "coverage": {},
        "final_status": "not_ready",
    }
    atomic_json(manifest_path, manifest)
    return manifest_path, manifest


def template_values(manifest: dict[str, Any]) -> dict[str, str]:
    values = {**manifest["date_windows"], **manifest["target"]}
    rendered = {
        key: sql_literal(value, field=key) for key, value in values.items() if value
    }
    shop_id = rendered.get("shop_id")
    store_name = rendered.get("store_name")
    if shop_id:
        store_predicate = f"shop_id = '{shop_id}'"
        rendered["flow_store_filter"] = store_predicate
        rendered["shop_filter"] = store_predicate
        rendered["store_filter"] = store_predicate
        rendered["attribution_store_filter"] = f"pos_store_id = '{shop_id}'"
    elif store_name:
        store_predicate = f"store_name = '{store_name}'"
        rendered["flow_store_filter"] = f"shop_name = '{store_name}'"
        rendered["shop_filter"] = f"shop_name = '{store_name}'"
        rendered["store_filter"] = store_predicate
        rendered["attribution_store_filter"] = store_predicate
    decision_date = rendered.get("decision_date")
    if decision_date:
        rendered["order_date"] = decision_date
    comparison_decision_date = rendered.get("comparison_decision_date")
    if comparison_decision_date:
        rendered["comparison_order_date"] = comparison_decision_date
    return rendered


def render_template(template_path: Path, values: dict[str, str]) -> str:
    raw = template_path.read_text(encoding="utf-8")
    placeholders = {
        match.group(1) or match.group(2)
        for match in PLACEHOLDER.finditer(raw)
    }
    missing = sorted(placeholders - set(values))
    if missing:
        raise WorkflowError(f"Missing template values: {', '.join(missing)}")
    rendered = PLACEHOLDER.sub(
        lambda match: values[match.group(1) or match.group(2)],
        raw,
    )
    if PLACEHOLDER.search(rendered):
        raise WorkflowError("Unresolved SQL template placeholder.")
    return rendered.rstrip() + "\n"


def parse_jsonl(stdout: str) -> list[dict[str, Any]]:
    rows: list[dict[str, Any]] = []
    for line in stdout.splitlines():
        line = line.strip()
        if not line:
            continue
        value = json.loads(line)
        if not isinstance(value, dict):
            raise WorkflowError("Query runner JSONL row must be an object.")
        rows.append(value)
    return rows


def write_attempt(
    manifest_path: Path,
    manifest: dict[str, Any],
    *,
    step: dict[str, Any],
    kind: str,
    sql: str,
    returncode: int,
    stdout: str,
    stderr: str,
    rows: list[dict[str, Any]],
    started_at: str,
    duration_seconds: float,
    timeout_seconds: float | None,
) -> str:
    attempt_no = len(manifest["query_attempts"]) + 1
    rel = Path("attempts") / step["step_id"] / f"{attempt_no:03d}-{kind}.json"
    path = manifest_path.parent / rel
    payload = {
        "attempt_id": attempt_no,
        "step_id": step["step_id"],
        "kind": kind,
        "started_at": started_at,
        "attempted_at": datetime.now().astimezone().isoformat(),
        "duration_seconds": round(duration_seconds, 3),
        "timeout_seconds": timeout_seconds,
        "timed_out": returncode == QUERY_TIMEOUT_RETURNCODE,
        "sql_sha256": hashlib.sha256(sql.encode("utf-8")).hexdigest(),
        "sql": sql,
        "runner": str(QUERY_RUNNER.relative_to(REPO_ROOT)),
        "returncode": returncode,
        "stdout": stdout,
        "stderr": stderr,
        "row_count": len(rows) if returncode == 0 else None,
        "rows": rows,
    }
    atomic_json(path, payload)
    reference = str(rel)
    manifest["query_attempts"].append(
        {
            "attempt_id": attempt_no,
            "step_id": step["step_id"],
            "kind": kind,
            "artifact_ref": reference,
            "returncode": returncode,
            "row_count": payload["row_count"],
            "timed_out": payload["timed_out"],
            "duration_seconds": payload["duration_seconds"],
        }
    )
    return reference


def execute_sql(
    manifest_path: Path,
    manifest: dict[str, Any],
    step: dict[str, Any],
    sql: str,
    *,
    kind: str,
    timeout_sec: float,
    subprocess_grace_sec: float = DEFAULT_SUBPROCESS_GRACE_SEC,
    attempt_lock: threading.Lock | None = None,
) -> tuple[int, list[dict[str, Any]], str]:
    query_dir = manifest_path.parent / "queries"
    query_dir.mkdir(parents=True, exist_ok=True)
    sql_path = query_dir / f"{step['step_id']}-{kind}.sql"
    sql_path.write_text(sql, encoding="utf-8")
    command = [
        sys.executable,
        str(QUERY_RUNNER),
        "--sql-file",
        str(sql_path),
        "--format",
        "jsonl",
        "--full-output",
        "--strict-sql",
        "--query-timeout-sec",
        str(timeout_sec),
    ]
    started_at = datetime.now().astimezone().isoformat()
    started = time.monotonic()
    try:
        completed = subprocess.run(
            command,
            cwd=REPO_ROOT,
            text=True,
            capture_output=True,
            check=False,
            timeout=timeout_sec + subprocess_grace_sec,
            start_new_session=True,
        )
    except subprocess.TimeoutExpired as exc:
        timeout_stdout = exc.stdout or ""
        timeout_stderr = exc.stderr or ""
        if isinstance(timeout_stdout, bytes):
            timeout_stdout = timeout_stdout.decode("utf-8", errors="replace")
        if isinstance(timeout_stderr, bytes):
            timeout_stderr = timeout_stderr.decode("utf-8", errors="replace")
        completed = subprocess.CompletedProcess(
            command,
            QUERY_TIMEOUT_RETURNCODE,
            stdout=timeout_stdout,
            stderr=(
                f"{timeout_stderr}\n"
                f"Query runner exceeded {timeout_sec + subprocess_grace_sec:g}s "
                "subprocess deadline."
            ).strip(),
        )
    duration_seconds = time.monotonic() - started
    rows: list[dict[str, Any]] = []
    parse_error = ""
    if completed.returncode == 0:
        try:
            rows = parse_jsonl(completed.stdout)
        except (json.JSONDecodeError, WorkflowError) as exc:
            parse_error = str(exc)
            completed = subprocess.CompletedProcess(
                completed.args,
                1,
                stdout=completed.stdout,
                stderr=f"{completed.stderr}\nJSONL parse failed: {exc}".strip(),
            )
    def commit_attempt() -> str:
        return write_attempt(
            manifest_path,
            manifest,
            step=step,
            kind=kind,
            sql=sql,
            returncode=completed.returncode,
            stdout=completed.stdout,
            stderr=completed.stderr,
            rows=rows,
            started_at=started_at,
            duration_seconds=duration_seconds,
            timeout_seconds=timeout_sec,
        )

    if attempt_lock is None:
        reference = commit_attempt()
    else:
        with attempt_lock:
            reference = commit_attempt()
    return completed.returncode, rows, reference if not parse_error else reference


def remove_predicate(sql: str, field_names: tuple[str, ...]) -> str:
    lines = []
    for line in sql.splitlines():
        lowered = line.lower()
        if any(
            re.search(rf"\b{re.escape(field)}\s*=", lowered)
            for field in field_names
        ):
            continue
        lines.append(line)
    return "\n".join(lines).rstrip() + "\n"


def broaden_dates(sql: str, windows: dict[str, str]) -> str:
    replacements = {
        windows["window_start"]: windows["diagnostic_date_start"],
        windows["receipt_start"]: windows["diagnostic_date_start"],
        windows["receipt_partition_start"]: windows["diagnostic_date_start"],
        windows["deduction_start"]: windows["diagnostic_date_start"],
        windows["window_end"]: windows["diagnostic_date_end"],
        windows["partition_end"]: windows["diagnostic_date_end"],
        windows["issue_date"]: windows["diagnostic_date_end"],
    }
    result = sql
    for old, new in replacements.items():
        result = result.replace(old, new)
    return result


def diagnostic_queries(
    manifest: dict[str, Any],
    step: dict[str, Any],
    sql: str,
    definition: dict[str, Any],
) -> list[tuple[str, str]]:
    """Build bounded partition, store and date probes for one empty template."""

    templates = definition.get("diagnostic_templates", {})
    values = template_values(manifest)

    def probe(kind: str, fallback_sql: str) -> str:
        template = templates.get(kind)
        if not template:
            return fallback_sql
        return render_template(SQL_ROOT / template, values)

    return [
        (
            "partition_probe",
            f"SELECT MAX_PT('{definition['table']}') AS max_partition LIMIT 1\n",
        ),
        (
            "store_probe",
            probe(
                "store_probe",
                remove_predicate(
                    sql,
                    (
                        "shop_id",
                        "pos_store_id",
                        "shop_name",
                        "shop_code",
                        "store_name",
                        "store_code",
                    ),
                ),
            ),
        ),
        (
            "date_probe",
            probe("date_probe", broaden_dates(sql, manifest["date_windows"])),
        ),
    ]


def diagnose_empty_steps(
    manifest_path: Path,
    manifest: dict[str, Any],
    candidates: list[tuple[dict[str, Any], dict[str, Any], str]],
    *,
    timeout_sec: float,
    subprocess_grace_sec: float,
    max_parallel_queries: int,
    attempt_lock: threading.Lock,
) -> dict[str, list[tuple[str, int, str]]]:
    """Run every zero-row diagnostic probe concurrently."""

    results: dict[str, list[tuple[str, int, str]]] = {
        step["step_id"]: [] for step, _, _ in candidates
    }
    jobs: list[tuple[dict[str, Any], str, str]] = []
    for step, definition, sql in candidates:
        jobs.extend(
            (step, kind, probe_sql)
            for kind, probe_sql in diagnostic_queries(
                manifest, step, sql, definition
            )
        )
    if not jobs:
        return results
    with ThreadPoolExecutor(
        max_workers=min(max_parallel_queries, len(jobs))
    ) as executor:
        future_jobs = {
            executor.submit(
                execute_sql,
                manifest_path,
                manifest,
                step,
                probe_sql,
                kind=kind,
                timeout_sec=timeout_sec,
                subprocess_grace_sec=subprocess_grace_sec,
                attempt_lock=attempt_lock,
            ): (step["step_id"], kind)
            for step, kind, probe_sql in jobs
        }
        for future in as_completed(future_jobs):
            step_id, kind = future_jobs[future]
            returncode, _, reference = future.result()
            results[step_id].append((kind, returncode, reference))
    for step_results in results.values():
        step_results.sort(key=lambda item: item[0])
    return results


def infer_identity(manifest: dict[str, Any], rows: list[dict[str, Any]]) -> None:
    if not rows:
        return
    target = manifest["target"]
    for field in ("shop_id", "store_code", "material_name"):
        values = {
            str(row.get(field, "")).strip()
            for row in rows
            if str(row.get(field, "")).strip()
        }
        if len(values) == 1:
            target[field] = values.pop()
    for field in ("material_base_unit_name", "material_unit", "unit_name"):
        values = {
            str(row.get(field, "")).strip()
            for row in rows
            if str(row.get(field, "")).strip()
        }
        if len(values) == 1:
            target["base_unit"] = values.pop()
            break


def infer_deduction_start(manifest: dict[str, Any], rows: list[dict[str, Any]]) -> None:
    """Anchor expiry deductions to the earliest matching production/receipt event."""

    candidates: list[date] = []
    production_date = manifest["target"].get("production_date", "")
    for row in rows:
        manufacture = re.sub(r"\D", "", str(row.get("manufacture_date", "")))[:8]
        if production_date and manufacture != production_date:
            continue
        text = str(row.get("receive_time", "")).strip()
        match = re.search(r"(20\d{2})[-/]?(\d{2})[-/]?(\d{2})", text)
        if match:
            candidates.append(date(*(int(part) for part in match.groups())))
    if candidates:
        inferred = max(candidates).strftime("%Y%m%d")
        if inferred <= manifest["date_windows"]["issue_date"]:
            manifest["date_windows"]["deduction_start"] = inferred


def step_by_id(manifest: dict[str, Any], step_id: str) -> dict[str, Any]:
    for step in manifest["steps"]:
        if step["step_id"] == step_id:
            return step
    raise WorkflowError(f"Unknown step_id: {step_id}")


def definition_for_step(step: dict[str, Any]) -> dict[str, Any]:
    """Return the fixed catalog contract or a registered additional-query contract."""

    definition = read_json(CATALOG_PATH).get("steps", {}).get(step["step_id"])
    if isinstance(definition, dict):
        return definition
    additional = step.get("additional_query")
    if isinstance(additional, dict):
        return {
            "table": "",
            "zero_review": {
                "measure_fields": list(additional.get("expected_columns", []))
            },
        }
    raise WorkflowError(f"No query definition for step_id: {step['step_id']}")


def zero_result_kind(
    definition: dict[str, Any], rows: list[dict[str, Any]]
) -> str:
    """Classify empty rowsets and configured all-zero measures for Codex review."""

    if not rows:
        return "zero_rows"
    measure_fields = definition.get("zero_review", {}).get("measure_fields", [])
    if not measure_fields:
        return ""
    values: list[float] = []
    for row in rows:
        for field in measure_fields:
            value = row.get(field)
            if value is None or isinstance(value, bool):
                continue
            try:
                values.append(float(value))
            except (TypeError, ValueError):
                continue
    if values and all(abs(value) <= 1e-9 for value in values):
        return "all_measures_zero"
    return ""


def zero_review_request(
    manifest_path: Path,
    manifest: dict[str, Any],
    step: dict[str, Any],
    *,
    kind: str,
) -> str:
    """Create an auditable request for the supervising Codex to review a zero."""

    source_ref = step["attempt_refs"][-1] if step["attempt_refs"] else ""
    cross_evidence_refs = [
        other["attempt_refs"][-1]
        for other in manifest["steps"]
        if other["step_id"] != step["step_id"]
        and other.get("attempt_refs")
        and other.get("status") == "succeeded"
    ]
    payload = {
        "step_id": step["step_id"],
        "kind": kind,
        "prompt": manifest["prompt"],
        "target": manifest["target"],
        "date_windows": manifest["date_windows"],
        "source_attempt_ref": source_ref,
        "diagnostic_refs": step.get("diagnostic_refs", []),
        "cross_evidence_refs": cross_evidence_refs,
        "allowed_decisions": ["accept_zero", "rewrite"],
        "review_requirements": [
            "read the original SQL and all diagnostic/cross-evidence artifacts",
            "accept zero only when partition, object key, date and business semantics agree",
            "choose rewrite when zero conflicts with another object-level fact or the SQL source semantics",
            "cite real attempt artifact refs and explain the decision in business terms",
            "for rewrite, generate one bounded SELECT/WITH SQL preserving the required metric"
        ],
    }
    path = (
        manifest_path.parent
        / "zero_review_requests"
        / f"{step['step_id']}.json"
    )
    atomic_json(path, payload)
    return str(path.relative_to(manifest_path.parent))


def fallback_request(
    manifest_path: Path,
    step: dict[str, Any],
    reason: str,
    *,
    latest_error_ref: str = "",
    latest_attempt_ref: str = "",
) -> str:
    manifest = read_json(manifest_path)
    definition = definition_for_step(step)
    table = str(definition.get("table") or "")
    table_leaf = table.rsplit(".", 1)[-1]
    subject_lookup_hints = [
        ref
        for ref in (
            f"knowledge/code/{table_leaf}.sql" if table_leaf else "",
            f"knowledge/table_schema/{table}.md" if table else "",
        )
        if ref and (REPO_ROOT / ref).is_file()
    ]
    additional = step.get("additional_query")
    if isinstance(additional, dict):
        subject_lookup_hints.extend(
            str(ref).split(":", 1)[0]
            for ref in additional.get("subject_refs", [])
            if str(ref).startswith("knowledge/")
        )
        subject_lookup_hints = list(dict.fromkeys(subject_lookup_hints))
    max_revisions = execution_rules()["fallback_max_revisions"]
    attempts_used = int(step.get("fallback_attempt_count", 0))
    latest_attempt_ref = latest_attempt_ref or latest_error_ref
    payload = {
        "step_id": step["step_id"],
        "route_id": manifest.get("route_id", f"ops_{manifest.get('case_type', '')}"),
        "reason": reason,
        "evidence_need": step.get("observation") or f"补齐 {step['step_id']} 的固定证据。",
        "source_attempt_ref": (
            step["attempt_refs"][-1] if step["attempt_refs"] else ""
        ),
        "latest_error_ref": latest_error_ref,
        "latest_attempt_ref": latest_attempt_ref,
        "original_sql_ref": step["attempt_refs"][-1] if step["attempt_refs"] else "",
        "expected_columns": list(
            definition.get("zero_review", {}).get("measure_fields", [])
        ),
        "subject_lookup_hints": subject_lookup_hints,
        "retry_policy": {
            "attempts_used": attempts_used,
            "max_attempts": max_revisions,
            "next_attempt": attempts_used + 1,
            "remaining_attempts": max(0, max_revisions - attempts_used),
        },
        "zero_review_decision_ref": step.get("zero_review_decision_ref", ""),
        "requirements": [
            "SELECT/WITH only",
            "explicit partition filter or MAX_PT",
            "exact store and material key",
            "bounded business date window",
            "explicit LIMIT",
            "do not change the required business metric or source semantics",
            "project only required columns; SELECT alias.* is forbidden",
            "push exact partition, store and material filters before joins/windows",
            "avoid global ORDER BY unless the bounded evidence semantics require it",
            "when latest_attempt_ref is present, read that full artifact before revising",
            "for SQL errors revise only failing mechanics; for zero results revise object/date/source semantics without changing the required metric"
        ],
        "diagnostic_refs": step["diagnostic_refs"],
    }
    path = manifest_path.parent / "fallback_requests" / f"{step['step_id']}.json"
    atomic_json(path, payload)
    return str(path.relative_to(manifest_path.parent))


SQL_REPAIRABLE_ERROR = re.compile(
    r"(?:"
    r"ODPS-013\d+|"
    r"semantic analysis exception|"
    r"parse exception|"
    r"syntax error|"
    r"invalid operand|"
    r"cannot be resolved|"
    r"unknown column|"
    r"invalid column|"
    r"function .+ not found|"
    r"table .+ not found"
    r")",
    flags=re.I,
)


def is_sql_repairable_error(stderr: str) -> bool:
    """Return whether Codex can plausibly fix the failed SQL itself."""

    return bool(SQL_REPAIRABLE_ERROR.search(stderr))


def summarize_deduction(rows: list[dict[str, Any]]) -> dict[str, Any]:
    by_source = {"sales": 0.0, "collect": 0.0, "discard": 0.0}
    units: set[str] = set()
    observed: set[str] = set()
    for row in rows:
        source = str(row.get("deduction_source", "")).strip().lower()
        if source not in by_source:
            continue
        observed.add(source)
        raw_unit = row.get("unit_name")
        unit = "" if raw_unit is None else str(raw_unit).strip()
        if unit:
            units.add(unit)
        value = row.get("deduction_qty")
        if value is not None:
            by_source[source] += float(value)
    return {
        **{f"{key}_deduction": value for key, value in by_source.items()},
        "actual_deduction": sum(by_source.values()),
        "observed_sources": sorted(observed),
        "missing_sources": sorted(set(by_source) - observed),
        "units": sorted(units),
        "units_consistent": len(units) <= 1,
    }


def derive_fifo_fact(
    expiry_rows: list[dict[str, Any]],
    deduction: dict[str, Any],
    receipt_rows: list[dict[str, Any]] | None = None,
    production_date: str = "",
    expired_rows: list[dict[str, Any]] | None = None,
    preceding_rows: list[dict[str, Any]] | None = None,
) -> dict[str, Any]:
    due_quantities = [
        float(row.get("due_to_expire_qty", row.get("expiry_qty")))
        for row in expiry_rows
        if row.get("due_to_expire_qty", row.get("expiry_qty")) is not None
    ]
    if not due_quantities:
        return {"status": "not_evaluable", "reason": "missing_due_to_expire_quantity"}
    units = deduction.get("units", [])
    if not deduction.get("units_consistent") or not units:
        return {"status": "not_evaluable", "reason": "deduction_unit_not_closed"}
    spec = importlib.util.spec_from_file_location(
        "_ops_fifo_coverage", Path(__file__).with_name("fifo_coverage.py")
    )
    if spec is None or spec.loader is None:
        raise WorkflowError("FIFO calculator is unavailable.")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    receipt_quantities: list[float] = []
    receipt_units: set[str] = set()
    for row in receipt_rows or []:
        manufacture = re.sub(r"\D", "", str(row.get("manufacture_date", "")))[:8]
        if production_date and manufacture != production_date:
            continue
        if str(row.get("receiving_status", "")) != "1":
            continue
        value = row.get("receive_num")
        if value is not None:
            receipt_quantities.append(float(value))
        unit = str(row.get("material_unit", "")).strip()
        if unit:
            receipt_units.add(unit)
    receipt_closed = (
        bool(receipt_quantities)
        and len(receipt_units) == 1
        and receipt_units == set(map(str, units))
    )
    expired_quantities = [
        float(row["expired_qty"])
        for row in expired_rows or []
        if row.get("expired_qty") is not None
    ]
    expired_units = {
        str(row.get("unit_name", "")).strip()
        for row in expired_rows or []
        if str(row.get("unit_name", "")).strip()
    }
    expired_closed = bool(expired_quantities) and (
        not expired_units or expired_units == set(map(str, units))
    )
    preceding_quantities = [
        float(row["preceding_qty"])
        for row in preceding_rows or []
        if row.get("preceding_qty") is not None
    ]
    preceding_units = {
        str(row.get("unit_name", "")).strip()
        for row in preceding_rows or []
        if str(row.get("unit_name", "")).strip()
    }
    preceding_closed = bool(preceding_quantities) and (
        not preceding_units or preceding_units == set(map(str, units))
    )
    batch_qty = sum(receipt_quantities) if receipt_closed else max(due_quantities)
    evaluation = module.evaluate_fifo_coverage(
        expiry_qty=batch_qty,
        preceding_qty=sum(preceding_quantities) if preceding_closed else None,
        expired_qty=sum(expired_quantities) if expired_closed else None,
        sales_deduction=deduction.get("sales_deduction", 0),
        collect_deduction=deduction.get("collect_deduction", 0),
        discard_deduction=deduction.get("discard_deduction", 0),
    )
    return {
        "status": "evaluated",
        "batch_qty_source": (
            "signed_receipt" if receipt_closed else "due_to_expire_snapshot_max"
        ),
        "receipt_units": sorted(receipt_units),
        "preceding_units": sorted(preceding_units),
        "preceding_batch_source": (
            "arrival_snapshot" if preceding_closed else "missing"
        ),
        "expired_remainder_source": (
            "completed_post_cutoff_discard" if expired_closed else "missing"
        ),
        **evaluation,
    }


def collect_facts(manifest_path: Path, manifest: dict[str, Any]) -> None:
    facts: dict[str, Any] = {}
    for step in manifest["steps"]:
        if not step["attempt_refs"]:
            continue
        artifact = read_json(manifest_path.parent / step["attempt_refs"][-1])
        rows = artifact.get("rows", [])
        facts[step["step_id"]] = {
            "row_count": len(rows),
            "artifact_ref": step["attempt_refs"][-1],
            "sample": rows[:5],
        }
    manifest["facts"] = facts


def ensure_interaction(manifest: dict[str, Any]) -> dict[str, Any]:
    """Return the controller-owned interaction state, deriving it for old manifests."""

    interaction = manifest.get("interaction")
    if isinstance(interaction, dict) and isinstance(interaction.get("turns"), list):
        return interaction

    analysis = manifest.get("analysis", {})
    initial_completed = (
        isinstance(analysis, dict)
        and analysis.get("stage") in {"preliminary", "final"}
        and analysis.get("status") in {"confirmed", "pending"}
    )
    interaction = {
        "initial_attribution_completed": initial_completed,
        "phase": "initial_completed" if initial_completed else "initial_preparing",
        "turn_count": 1,
        "turns": [
            {
                "turn_no": 1,
                "kind": "initial",
                "user_instruction": str(manifest.get("prompt") or ""),
                "status": "completed" if initial_completed else "running",
                "plan_ref": "",
                "analysis_ref": "",
            }
        ],
    }
    manifest["interaction"] = interaction
    if initial_completed and not manifest.get("preliminary_analysis"):
        manifest["preliminary_analysis"] = analysis
    return interaction


def current_turn(manifest: dict[str, Any]) -> dict[str, Any]:
    interaction = ensure_interaction(manifest)
    turns = interaction["turns"]
    if not turns:
        raise WorkflowError("interaction.turns cannot be empty.")
    turn = turns[-1]
    if not isinstance(turn, dict):
        raise WorkflowError("interaction current turn must be an object.")
    return turn


def classify_turn(manifest: dict[str, Any], user_instruction: str) -> str:
    """Classify a message without mutating persisted state."""

    interaction = ensure_interaction(manifest)
    text = user_instruction.strip()
    if re.search(r"(?:新\s*case|新的?\s*case|另一个问题|另外一个问题|换一个\s*case)", text, re.I):
        return "new_case"

    labeled_date = extract_labeled(text, ("问题日", "发生日期", "日期"))
    if labeled_date:
        try:
            supplied_date = parse_issue_date(labeled_date).strftime("%Y%m%d")
        except WorkflowError:
            supplied_date = ""
        if supplied_date and supplied_date != str(
            manifest.get("date_windows", {}).get("issue_date") or ""
        ):
            return "new_case"

    labeled_store = extract_labeled(text, ("门店", "店名", "门店名称"))
    target = manifest.get("target", {})
    known_stores = {
        str(target.get(key) or "").strip()
        for key in ("store_name", "store_code", "shop_id")
        if str(target.get(key) or "").strip()
    }
    if labeled_store and known_stores and labeled_store not in known_stores:
        return "new_case"

    labeled_material = extract_labeled(text, ("物料", "物料编码", "商品编码"))
    material_match = re.search(r"\d{5,16}", labeled_material)
    if material_match and material_match.group(0) != str(
        target.get("material_code") or ""
    ):
        return "new_case"

    if interaction.get("initial_attribution_completed"):
        return "followup"
    return "initial_resume"


def evaluate_coverage(manifest: dict[str, Any]) -> dict[str, Any]:
    required = [step for step in manifest["steps"] if step["required"]]
    attempted = all(step["attempt_refs"] for step in required)
    terminal = all(
        step["status"] in {"succeeded", "empty_confirmed", "failed", "timed_out"}
        for step in required
    )
    coverage: dict[str, Any] = {
        "required_step_count": len(required),
        "attempted_required_count": sum(bool(step["attempt_refs"]) for step in required),
        "all_required_steps_attempted": attempted,
        "all_required_steps_terminal": terminal,
        "query_failures": [
            step["step_id"]
            for step in required
            if step["status"] in {"failed", "timed_out"}
        ],
        "timed_out_steps": [
            step["step_id"] for step in required if step["status"] == "timed_out"
        ],
        "zero_review_pending_steps": [],
        "fallback_retry_pending_steps": [],
        "empty_steps": [
            step["step_id"] for step in required if step["status"] == "empty_confirmed"
        ],
    }
    return coverage


def refresh_outputs(manifest_path: Path, manifest: dict[str, Any]) -> None:
    ensure_interaction(manifest)
    collect_facts(manifest_path, manifest)
    coverage = evaluate_coverage(manifest)
    manifest["coverage"] = coverage
    if manifest["case_type"] == "shortage":
        manifest["analysis_questions"] = [
            "缺货归因主表是否证明同店同料或替换物料组在结果日真实缺货？",
            "归因主表、库存流水、原始盘点和推荐履约链共同显示的首次异常变化是什么？",
            "证据不足时，最可能原因和首轮收敛边界是什么；下一轮 CaseAgent 可以查什么，从而确认什么更具体的结论？",
        ]
    else:
        manifest["analysis_questions"] = [
            "库存流水、原始盘点和推荐履约链共同显示的首次异常变化是什么？",
            "结合 case 内容和本地文档，现有四条固定查询是否足以确认原因？",
            "证据不足时，最可能原因和首轮收敛边界是什么；下一轮 CaseAgent 可以查什么，从而确认什么更具体的结论？",
        ]
    blockers = coverage["query_failures"]
    analysis = manifest.get("analysis", {})
    if (
        not coverage["all_required_steps_attempted"]
    ):
        manifest["final_status"] = "not_ready"
    elif blockers or coverage["empty_steps"]:
        manifest["final_status"] = "ready_pending"
    elif analysis.get("status") == "confirmed":
        manifest["final_status"] = "ready_confirmed"
    else:
        manifest["final_status"] = "ready_pending"
    manifest["updated_at"] = datetime.now().astimezone().isoformat()
    atomic_json(manifest_path, manifest)
    write_fact_packet(manifest_path, manifest)
    write_analysis_request(manifest_path, manifest)


def write_fact_packet(manifest_path: Path, manifest: dict[str, Any]) -> None:
    interaction = ensure_interaction(manifest)
    lines = [
        f"# Case {manifest['case_id']} 事实包",
        "",
        f"- 场景：{manifest['case_type']}",
        f"- 问题日 T：{manifest['date_windows']['issue_date']}",
        f"- 推荐决策日 T-2：{manifest['date_windows']['decision_date']}",
        f"- 门店：{manifest['target']['store_name']}（{manifest['target']['shop_id'] or 'shop_id 未识别'}）",
        f"- 物料：{manifest['target']['material_code']}",
        f"- 最终门禁：{manifest['final_status']}",
        f"- 交互阶段：{interaction['phase']}",
        f"- 当前轮次：{interaction['turn_count']}",
        "",
        "## 查询覆盖",
        "",
    ]
    for step in manifest["steps"]:
        lines.append(
            f"- {step['step_id']}: {step['status']}; rows={step['row_count']}; "
            f"attempts={len(step['attempt_refs'])}; diagnostics={len(step['diagnostic_refs'])}; "
            f"zero_review={step.get('zero_review_status', 'not_required')}"
        )
    lines.extend(["", "## 结构化事实", "", "```json"])
    lines.append(json.dumps(manifest["facts"], ensure_ascii=False, indent=2))
    lines.extend(["```", "", "## 分析问题", ""])
    lines.extend(f"- {item}" for item in manifest["analysis_questions"])
    (manifest_path.parent / "fact_packet.md").write_text(
        "\n".join(lines) + "\n", encoding="utf-8"
    )


def fixed_query_results(
    manifest_path: Path, manifest: dict[str, Any]
) -> list[dict[str, Any]]:
    """Package every fixed query's latest rows for direct Codex analysis."""

    fixed_steps = read_json(CATALOG_PATH).get("steps", {})
    results: list[dict[str, Any]] = []
    for step in manifest["steps"]:
        if step["step_id"] not in fixed_steps:
            continue
        latest_ref = step["attempt_refs"][-1] if step.get("attempt_refs") else ""
        artifact: dict[str, Any] = {}
        if latest_ref:
            try:
                artifact = read_json(manifest_path.parent / latest_ref)
            except (OSError, ValueError, json.JSONDecodeError):
                artifact = {}
        rows = artifact.get("rows", [])
        if not isinstance(rows, list):
            rows = []
        results.append(
            {
                "step_id": step["step_id"],
                "status": step["status"],
                "row_count": step.get("row_count"),
                "observation": step.get("observation", ""),
                "latest_attempt_ref": latest_ref,
                "diagnostic_refs": step.get("diagnostic_refs", []),
                "rows": rows,
            }
        )
    return results


def additional_query_results(
    manifest_path: Path, manifest: dict[str, Any]
) -> list[dict[str, Any]]:
    """Package full rows from every Codex-authored additional query."""

    results: list[dict[str, Any]] = []
    for step in manifest["steps"]:
        if not step.get("additional_query_plan_ref"):
            continue
        latest_ref = step["attempt_refs"][-1] if step.get("attempt_refs") else ""
        artifact = (
            read_json(manifest_path.parent / latest_ref)
            if latest_ref and (manifest_path.parent / latest_ref).is_file()
            else {}
        )
        rows = artifact.get("rows", [])
        results.append(
            {
                "step_id": step["step_id"],
                "status": step["status"],
                "row_count": step.get("row_count"),
                "observation": step.get("observation", ""),
                "latest_attempt_ref": latest_ref,
                "plan_ref": step.get("additional_query_plan_ref", ""),
                "user_instruction": step.get("followup_user_instruction", ""),
                "rows": rows if isinstance(rows, list) else [],
            }
        )
    return results


def direct_text_recall_request(
    manifest: dict[str, Any],
    profile: dict[str, Any],
    query_results: list[dict[str, Any]],
) -> dict[str, Any]:
    """Build deterministic local-text hints from the case and fixed result fields."""

    candidates: list[dict[str, str]] = []
    seen_paths: set[str] = set()

    def add_candidate(path: str, purpose: str, source: str) -> None:
        if (
            not path.startswith("knowledge/")
            or path in seen_paths
            or not (REPO_ROOT / path).is_file()
        ):
            return
        seen_paths.add(path)
        candidates.append({"path": path, "purpose": purpose, "source": source})

    for ref in profile.get("subject_refs", []):
        if not isinstance(ref, dict):
            continue
        add_candidate(
            str(ref.get("path") or ""),
            str(ref.get("purpose") or "case profile 指定材料"),
            "case_profile",
        )

    catalog = read_json(CATALOG_PATH).get("steps", {})
    for result in query_results:
        step_id = str(result.get("step_id") or "")
        definition = catalog.get(step_id, {})
        table = str(definition.get("table") or "")
        table_leaf = table.rsplit(".", 1)[-1]
        if table:
            add_candidate(
                f"knowledge/table_schema/{table}.md",
                f"理解固定查询 {step_id} 的表口径与字段含义",
                step_id,
            )
        if table_leaf:
            add_candidate(
                f"knowledge/code/{table_leaf}.sql",
                f"追溯固定查询 {step_id} 对应结果表的产出逻辑",
                step_id,
            )
        rows = result.get("rows", [])
        field_names = sorted(
            {
                str(field)
                for row in rows
                if isinstance(row, dict)
                for field in row
            }
        )
        for field in field_names:
            add_candidate(
                f"knowledge/metric_links/{field}.md",
                f"按固定查询 {step_id} 返回字段 {field} 收敛指标链路",
                step_id,
            )

    add_candidate(
        "knowledge/docs/modules/index.json",
        "仅在候选材料仍不能解释业务模块时用于模块路由",
        "fallback_index",
    )
    concepts = {
        "expiry": ["过期", "临期", "效期", "批次", "FIFO", "实际耗减"],
        "shortage": ["缺货", "推荐", "订货", "收货", "库存耗尽"],
        "backlog": ["积压", "库存", "周转", "推荐", "订货"],
    }.get(manifest["case_type"], [])
    result_fields = sorted(
        {
            str(field)
            for result in query_results
            for row in result.get("rows", [])
            if isinstance(row, dict)
            for field in row
        }
    )
    return {
        "mode": "direct_local_text_recall",
        "candidate_refs": candidates,
        "search_terms": [*concepts, *result_fields],
        "instructions": [
            "先读取 candidate_refs 中与对象值异常直接相关的文本，不做全仓无边界搜索",
            "有具体字段时先读 metric_links；有明确异常表时先读对应 knowledge/code 产出逻辑",
            "候选仍不足时才使用模块索引或代码位置索引继续收敛",
            "召回文本只用于解释口径和机制，初步原因仍必须引用本次真实查询 artifact",
        ],
    }


def write_analysis_request(manifest_path: Path, manifest: dict[str, Any]) -> None:
    interaction = ensure_interaction(manifest)
    turn = current_turn(manifest)
    profile: dict[str, Any] = {}
    profile_ref = str(manifest.get("case_profile_ref") or "")
    if profile_ref:
        try:
            profile = read_json(Path(profile_ref))
        except (OSError, ValueError, json.JSONDecodeError):
            profile = {}
    completed_groups = [
        step["step_id"]
        for step in manifest["steps"]
        if step.get("status") in {"succeeded", "empty_confirmed"}
    ]
    missing_groups = [
        step["step_id"]
        for step in manifest["steps"]
        if step.get("required") and step.get("status") not in {"succeeded", "empty_confirmed"}
    ]
    query_results = fixed_query_results(manifest_path, manifest)
    recall_request = direct_text_recall_request(manifest, profile, query_results)
    key_data_groups = key_data_group_steps(manifest)
    allowed_templates = [step["step_id"] for step in manifest["steps"]]
    is_followup = turn.get("kind") == "followup"
    required_fields = [
        "stage",
        "status",
        "reasons",
        "recalled_text_refs",
        "next_validation",
        "failure_boundary",
    ]
    if not is_followup:
        required_fields.insert(2, "key_data_summary")
    else:
        required_fields.extend(["followup_user_instruction", "review"])
    payload = {
        "case_id": manifest["case_id"],
        "raw_prompt": manifest["prompt"],
        "case_content": {
            "raw_prompt": manifest["prompt"],
            "user_claims": profile.get("user_claims", []),
            "target": manifest["target"],
            "date_windows": manifest["date_windows"],
        },
        "case_profile_ref": profile_ref,
        "route_id": manifest.get("route_id", ""),
        "user_claims": profile.get("user_claims", []),
        "final_status": manifest["final_status"],
        "interaction_stage": interaction["phase"],
        "current_turn": turn,
        "preliminary_analysis": manifest.get("preliminary_analysis", {}),
        "questions": manifest["analysis_questions"],
        "facts": manifest.get("facts", {}),
        "fixed_query_results": query_results,
        "completed_evidence_groups": completed_groups,
        "missing_evidence_groups": missing_groups,
        "suggested_subject_refs": profile.get("subject_refs", []),
        "text_recall_request": recall_request,
        "competing_hypotheses": [],
        "query_policy": {
            "allowed_templates": allowed_templates,
            "initial_additional_sql_allowed": False,
            "user_followup_sql_allowed": is_followup,
            "followup_query_executor": (
                str(V1_QUERY_SCRIPT.relative_to(REPO_ROOT)) if is_followup else ""
            ),
            "retry_sql_allowed": False,
            "empty_or_failed_query_handling": "retain_artifact_and_return_pending",
        },
        "analysis_output_contract": {
            "stage": "final" if is_followup else "preliminary",
            "required_fields": required_fields,
            "recalled_text_ref_fields": ["path", "purpose", "finding"],
            "key_data_summary": {
                "required_group_order": list(key_data_groups),
                "group_fields": ["group_id", "sources", "items", "failure_boundary"],
                "item_fields": ["label", "source_step_id", "row_index", "values"],
                "max_items_per_group": 5,
                "values_must_match_source_row": True,
            },
            "followup_review": {
                "required_fields": ["verdict", "summary"],
                "required_verdict": "pass",
            },
            "max_reasons": 3,
            "single_case_target_seconds": 180,
            "pending_continuation": {
                "next_validation_prefix": "下一轮我可以",
                "must_name": [
                    "CaseAgent 下一轮要查找或核验的具体对象",
                    "取得该证据后能区分或确认的更具体结论",
                ],
                "external_answer_rule": (
                    "先说明首轮已收敛到的范围，再给 CaseAgent 可执行的下一轮调查；"
                    "不得以“目前缺少 XXX”收尾，也不得把 CaseAgent 能执行的调查"
                    "笼统转交人工。"
                ),
                "manual_only_when": "线下事实、额外权限或外部系统变更无法由 CaseAgent 查询",
            },
        },
    }
    if manifest.get("routing", {}).get("case_family") == "recommendation_anomaly":
        payload["analysis_output_contract"]["date_comparison"] = {
            "required": True,
            "abnormal_decision_date": manifest["date_windows"]["decision_date"],
            "comparison_decision_date": manifest["date_windows"][
                "comparison_decision_date"
            ],
            "source_steps": [
                "recommend_order_detail",
                "recommend_order_rollup",
            ],
            "instruction": (
                "必须先比较正常对照日与异常日的同店同料推荐对象；"
                "不得用 T-2 的单日库存覆盖解释替代用户陈述的推荐状态变化。"
            ),
        }
    if is_followup:
        ledger_ref = str(turn.get("ledger_ref") or "")
        payload["analysis_output_contract"] = {
            "stage": "restored_v1_followup",
            "required_artifacts": [
                "investigation",
                "challenge",
                "draft",
                "review",
                "output",
                "check_final",
            ],
            "ledger_ref": ledger_ref,
            "max_reasons": 3,
            "case_run_update_command": (
                "uv run caseagent case complete-v1-followup"
            ),
        }
        payload["followup_reasoning_policy"] = {
            "mode": "consolidated_followup_runtime",
            "stage_order": FOLLOWUP_V1_STAGE_ORDER,
            "entry_skill": "skills/case-attribution/SKILL.md",
            "always_loaded_refs": [
                "skills/case-attribution/SKILL.md",
                "skills/case-attribution/references/followup-workflow.md",
            ],
            "stage_refs": FOLLOWUP_V1_STAGE_REFS,
            "master_memory": "case_run.json",
            "turn_ledger_ref": ledger_ref,
            "route_ref": str(turn.get("route_ref") or ""),
            "script_chain": [
                str(V1_ROUTER_SCRIPT.relative_to(REPO_ROOT)),
                str(V1_LEDGER_SCRIPT.relative_to(REPO_ROOT)),
                str(V1_QUERY_SCRIPT.relative_to(REPO_ROOT)),
                str(V1_PHASE_CONTEXT_SCRIPT.relative_to(REPO_ROOT)),
                str(V1_LEDGER_SCRIPT.relative_to(REPO_ROOT)) + " check-final",
            ],
            "forbidden_current_commands": [
                "request-followup-query",
                "run-followup-queries",
            ],
        }
    if is_followup:
        payload["instruction"] = (
            "Continue with skills/case-attribution/SKILL.md and execute the follow-up "
            "router, evidence-ledger, guarded-query, phase-context and check-final scripts "
            "in their prescribed order. The current turn_ledger_ref is the only evidence "
            "state for this follow-up; case_run.json remains the conversation master "
            "memory. Do not use request-followup-query or run-followup-queries. After the "
            "v1 output artifact is written, close the turn with complete-v1-followup."
        )
    else:
        fixed_query_count = len(query_results)
        key_data_group_count = len(key_data_groups)
        payload["instruction"] = (
            f"Combine case_content with the {fixed_query_count} fixed_query_results, execute "
            "text_recall_request, and produce one preliminary analysis within 180 seconds. "
            f"Include the {key_data_group_count} grounded key_data_summary groups and present "
            "the external "
            "answer as conclusion, key data, reasons/evidence, then impact or boundary. "
            "During this initial pass, do not load the seven follow-up v1 skills or generate, "
            "register, rewrite, or execute additional SQL. If evidence does not close the chain, "
            "return status=pending with the most likely cause and first-pass boundary. Set "
            "next_validation to a concrete first-person continuation beginning with "
            "'下一轮我可以', naming both what CaseAgent can investigate next and what more "
            "specific conclusion that evidence can establish. In the external answer, state "
            "the scope already narrowed by the first pass, then this continuation; do not end "
            "with '目前缺少 XXX' or delegate agent-executable investigation to a human."
        )
    atomic_json(manifest_path.parent / "analysis_request.json", payload)


def record_zero_reviews(
    manifest_path: Path, review_file: Path
) -> dict[str, Any]:
    """Record Codex decisions for every pending zero result."""

    raise WorkflowError(
        "Zero-result SQL review is disabled; analyze the selected fixed artifacts and "
        "return a pending conclusion."
    )

    manifest = read_json(manifest_path)
    payload = read_json(review_file)
    reviews = payload.get("reviews")
    if not isinstance(reviews, list) or not reviews:
        raise WorkflowError("zero review file must contain a non-empty reviews list.")
    pending = {
        step["step_id"]: step
        for step in manifest["steps"]
        if step.get("zero_review_status") == "pending"
    }
    supplied = {
        str(review.get("step_id") or ""): review
        for review in reviews
        if isinstance(review, dict)
    }
    missing = sorted(set(pending) - set(supplied))
    unknown = sorted(set(supplied) - set(pending))
    if missing or unknown:
        raise WorkflowError(
            "zero reviews must cover exactly the pending steps; "
            f"missing={missing}, unknown={unknown}"
        )
    known_refs = {
        attempt["artifact_ref"] for attempt in manifest.get("query_attempts", [])
    }
    catalog = read_json(CATALOG_PATH)
    for step_id, step in pending.items():
        review = supplied[step_id]
        decision = str(review.get("decision") or "")
        explanation = str(review.get("explanation") or "").strip()
        evidence_refs = review.get("evidence_refs")
        if decision not in {"accept_zero", "rewrite"}:
            raise WorkflowError(
                f"{step_id} zero review decision must be accept_zero or rewrite."
            )
        if not explanation:
            raise WorkflowError(f"{step_id} zero review lacks explanation.")
        if not isinstance(evidence_refs, list) or not evidence_refs:
            raise WorkflowError(f"{step_id} zero review lacks evidence_refs.")
        invalid_refs = sorted(set(map(str, evidence_refs)) - known_refs)
        if invalid_refs:
            raise WorkflowError(
                f"{step_id} zero review references unknown artifacts: "
                + ", ".join(invalid_refs)
            )
        decision_payload = {
            "step_id": step_id,
            "decision": decision,
            "explanation": explanation,
            "evidence_refs": list(map(str, evidence_refs)),
            "reviewed_at": datetime.now().astimezone().isoformat(),
            "request_ref": step.get("zero_review_ref", ""),
        }
        decision_path = (
            manifest_path.parent / "zero_reviews" / f"{step_id}.json"
        )
        atomic_json(decision_path, decision_payload)
        step["zero_review_decision_ref"] = str(
            decision_path.relative_to(manifest_path.parent)
        )
        if decision == "accept_zero":
            step["zero_review_status"] = "accepted"
            step["status"] = (
                "empty_confirmed"
                if step.get("zero_review_kind") == "zero_rows"
                else "succeeded"
            )
            step["observation"] = (
                f"{step['observation']} Codex 复核接受该零结果：{explanation}"
            )
            source_ref = step["attempt_refs"][-1]
            rows = read_json(manifest_path.parent / source_ref).get("rows", [])
            if rows:
                apply_success_side_effects(
                    manifest, step, catalog["steps"][step_id], rows
                )
        else:
            step["zero_review_status"] = "rewrite_requested"
            step["status"] = "failed"
            step["observation"] = (
                f"{step['observation']} Codex 复核认为 SQL 需重写：{explanation}"
            )
            step["fallback_ref"] = fallback_request(
                manifest_path, step, "codex_zero_review_rewrite"
            )
    refresh_outputs(manifest_path, manifest)
    return manifest


def validate_key_data_summary(
    manifest_path: Path,
    manifest: dict[str, Any],
    summary: Any,
) -> None:
    """Validate that every displayed key value is copied from a fixed-query row."""

    if not isinstance(summary, list):
        raise WorkflowError("analysis.key_data_summary must be a list.")
    group_ids = [
        str(group.get("group_id") or "") if isinstance(group, dict) else ""
        for group in summary
    ]
    expected_groups = key_data_group_steps(manifest)
    if group_ids != list(expected_groups):
        raise WorkflowError(
            "analysis.key_data_summary must contain "
            f"{', '.join(expected_groups)} in order."
        )

    for group in summary:
        group_id = str(group["group_id"])
        expected_steps = expected_groups[group_id]
        sources = group.get("sources")
        items = group.get("items")
        failure_boundary = str(group.get("failure_boundary") or "").strip()
        if not isinstance(sources, list) or not isinstance(items, list):
            raise WorkflowError(f"key data group {group_id} needs sources and items lists.")
        if not 0 <= len(items) <= 5:
            raise WorkflowError(f"key data group {group_id} may contain at most 5 items.")
        supplied_steps = [
            str(source.get("step_id") or "")
            if isinstance(source, dict)
            else ""
            for source in sources
        ]
        if supplied_steps != list(expected_steps):
            raise WorkflowError(
                f"key data group {group_id} must cover sources {list(expected_steps)}."
            )

        source_rows: dict[str, list[dict[str, Any]]] = {}
        has_succeeded_source = False
        has_blocked_source = False
        for source in sources:
            if not isinstance(source, dict):
                raise WorkflowError(f"key data group {group_id} source must be an object.")
            step_id = str(source["step_id"])
            step = step_by_id(manifest, step_id)
            latest_ref = step["attempt_refs"][-1] if step.get("attempt_refs") else ""
            if source.get("status") != step.get("status"):
                raise WorkflowError(f"key data source {step_id} status does not match manifest.")
            if source.get("row_count") != step.get("row_count"):
                raise WorkflowError(
                    f"key data source {step_id} row_count does not match manifest."
                )
            if str(source.get("artifact_ref") or "") != latest_ref:
                raise WorkflowError(
                    f"key data source {step_id} artifact_ref does not match latest attempt."
                )
            rows: list[dict[str, Any]] = []
            if latest_ref:
                artifact_path = manifest_path.parent / latest_ref
                if not artifact_path.is_file():
                    raise WorkflowError(f"key data source artifact is missing: {latest_ref}")
                raw_rows = read_json(artifact_path).get("rows", [])
                if not isinstance(raw_rows, list):
                    raise WorkflowError(f"key data source {step_id} rows must be a list.")
                rows = [row for row in raw_rows if isinstance(row, dict)]
            source_rows[step_id] = rows
            if step.get("status") == "succeeded":
                has_succeeded_source = True
            else:
                has_blocked_source = True

        if has_succeeded_source and not items:
            raise WorkflowError(
                f"key data group {group_id} must display at least one succeeded row."
            )
        if has_blocked_source and not failure_boundary:
            raise WorkflowError(
                f"key data group {group_id} needs a failure boundary for non-success sources."
            )

        for item_index, item in enumerate(items):
            if not isinstance(item, dict):
                raise WorkflowError(
                    f"key data group {group_id} item {item_index} must be an object."
                )
            label = str(item.get("label") or "").strip()
            source_step_id = str(item.get("source_step_id") or "")
            row_index = item.get("row_index")
            values = item.get("values")
            if (
                not label
                or source_step_id not in expected_steps
                or not isinstance(row_index, int)
                or isinstance(row_index, bool)
                or row_index < 0
                or not isinstance(values, dict)
                or not values
            ):
                raise WorkflowError(
                    f"key data group {group_id} item {item_index} has invalid fields."
                )
            rows = source_rows[source_step_id]
            if row_index >= len(rows):
                raise WorkflowError(
                    f"key data item {group_id}/{item_index} row_index is out of range."
                )
            row = rows[row_index]
            for field, value in values.items():
                if field not in row or row[field] != value:
                    raise WorkflowError(
                        f"key data item {group_id}/{item_index} value does not match "
                        f"{source_step_id} row {row_index} field {field}."
                    )

        if (
            group_id == "recommendation_fulfillment"
            and manifest.get("routing", {}).get("case_family")
            == "recommendation_anomaly"
        ):
            expected_dates = {
                manifest["date_windows"]["comparison_decision_date"],
                manifest["date_windows"]["decision_date"],
            }
            available_dates = {
                str(row.get("recommendation_date") or "")
                for rows in source_rows.values()
                for row in rows
            }
            if expected_dates <= available_dates:
                displayed_dates = {
                    str(item.get("values", {}).get("recommendation_date") or "")
                    for item in items
                    if isinstance(item, dict)
                }
                if not expected_dates <= displayed_dates:
                    raise WorkflowError(
                        "recommendation anomaly key data must display both the "
                        "comparison and abnormal decision dates."
                    )


def record_analysis(
    manifest_path: Path, analysis_file: Path
) -> dict[str, Any]:
    manifest = read_json(manifest_path)
    analysis = read_json(analysis_file)
    interaction = ensure_interaction(manifest)
    turn = current_turn(manifest)
    if turn.get("kind") == "followup":
        raise WorkflowError(
            "Follow-up analysis is owned by the restored v1 ledger; use "
            "complete-v1-followup instead of record-analysis."
        )
    stage = str(analysis.get("stage") or "final")
    status = analysis.get("status")
    reasons = analysis.get("reasons")
    if stage not in {"preliminary", "final"}:
        raise WorkflowError("analysis.stage must be preliminary or final.")
    if status not in {"confirmed", "pending"}:
        raise WorkflowError("analysis.status must be confirmed or pending.")
    if not isinstance(reasons, list) or not 1 <= len(reasons) <= 3:
        raise WorkflowError("analysis.reasons must contain 1 to 3 reasons.")
    preliminary_conclusion = str(
        analysis.get("preliminary_conclusion") or ""
    ).strip()
    recalled_text_refs = analysis.get("recalled_text_refs", [])
    supplementary_suggestions = analysis.get(
        "supplementary_query_suggestions", []
    )
    key_data_summary = analysis.get("key_data_summary", [])
    if stage == "preliminary":
        if not preliminary_conclusion:
            raise WorkflowError(
                "preliminary analysis needs preliminary_conclusion."
            )
        if not isinstance(recalled_text_refs, list) or not recalled_text_refs:
            raise WorkflowError(
                "preliminary analysis needs recalled_text_refs."
            )
        if status == "pending" and not str(
            analysis.get("next_validation") or ""
        ).strip():
            raise WorkflowError("preliminary analysis needs next_validation.")
        if status == "pending" and not str(
            analysis.get("next_validation") or ""
        ).strip().startswith("下一轮我可以"):
            raise WorkflowError(
                "pending preliminary analysis next_validation must start with "
                "'下一轮我可以' and describe CaseAgent's executable continuation."
            )
        if status == "pending" and not str(
            analysis.get("failure_boundary") or ""
        ).strip():
            raise WorkflowError("preliminary analysis needs failure_boundary.")
        validate_key_data_summary(manifest_path, manifest, key_data_summary)
    else:
        if not isinstance(recalled_text_refs, list) or not recalled_text_refs:
            raise WorkflowError("final analysis needs recalled_text_refs.")
        if status == "pending" and not str(
            analysis.get("next_validation") or ""
        ).strip():
            raise WorkflowError("pending final analysis needs next_validation.")
        if status == "pending" and not str(
            analysis.get("failure_boundary") or ""
        ).strip():
            raise WorkflowError("pending final analysis needs failure_boundary.")
    if not isinstance(recalled_text_refs, list):
        raise WorkflowError("analysis.recalled_text_refs must be a list.")
    for index, ref in enumerate(recalled_text_refs):
        if not isinstance(ref, dict):
            raise WorkflowError(f"recalled text ref {index} must be an object.")
        path = str(ref.get("path") or "")
        purpose = str(ref.get("purpose") or "").strip()
        finding = str(ref.get("finding") or "").strip()
        resolved = (REPO_ROOT / path).resolve()
        subject_root = (REPO_ROOT / "knowledge").resolve()
        if (
            not path.startswith("knowledge/")
            or not resolved.is_relative_to(subject_root)
            or not resolved.is_file()
            or not purpose
            or not finding
        ):
            raise WorkflowError(f"Invalid recalled text ref: {path}")
    if not isinstance(supplementary_suggestions, list):
        raise WorkflowError(
            "analysis.supplementary_query_suggestions must be a list."
        )
    if supplementary_suggestions:
        raise WorkflowError(
            "Automatic supplementary SQL is disabled during preliminary attribution; "
            "user-followup SQL must be requested after preliminary analysis."
        )
    known_refs = {
        attempt["artifact_ref"] for attempt in manifest.get("query_attempts", [])
    }
    for index, reason in enumerate(reasons):
        if not isinstance(reason, dict):
            raise WorkflowError(f"analysis reason {index} must be an object.")
        if reason.get("reason_type") not in {"operational_action", "system_mechanism"}:
            raise WorkflowError(
                f"analysis reason {index} needs reason_type operational_action/system_mechanism."
            )
        if not str(reason.get("title") or "").strip() or not str(
            reason.get("business_explanation") or ""
        ).strip():
            raise WorkflowError(f"analysis reason {index} lacks title/explanation.")
        refs = reason.get("evidence_refs")
        if not isinstance(refs, list) or not refs:
            raise WorkflowError(f"analysis reason {index} lacks evidence_refs.")
        unknown = sorted(set(map(str, refs)) - known_refs)
        if unknown:
            raise WorkflowError(
                f"analysis reason {index} references unknown artifacts: {', '.join(unknown)}"
            )
        code_refs = reason.get("code_refs")
        if not isinstance(code_refs, list):
            raise WorkflowError(f"analysis reason {index} code_refs must be a list.")
        if status == "confirmed" and reason["reason_type"] == "system_mechanism":
            if not code_refs:
                raise WorkflowError(
                    f"confirmed system mechanism reason {index} needs code evidence."
                )
        for code_ref in code_refs:
            if not isinstance(code_ref, dict):
                raise WorkflowError("code_refs entries must be objects.")
            path = str(code_ref.get("path") or "")
            line = code_ref.get("line")
            snippet = str(code_ref.get("snippet") or "")
            if not path.startswith("knowledge/code/") or not isinstance(line, int) or line < 1:
                raise WorkflowError("code_refs must use knowledge/code paths and positive lines.")
            if not snippet.strip() or not (REPO_ROOT / path).is_file():
                raise WorkflowError(f"Invalid code evidence: {path}")
        if status == "confirmed":
            required_change = ("changed_object", "before_value", "after_value", "causal_chain")
            if any(not str(reason.get(key) or "").strip() for key in required_change):
                raise WorkflowError(
                    f"confirmed reason {index} needs changed_object, before_value, after_value and causal_chain."
                )
            if str(reason["before_value"]).strip() == str(reason["after_value"]).strip():
                raise WorkflowError(
                    f"confirmed reason {index} must contain a before/after change fact."
                )
    manifest["analysis"] = {
        "status": status,
        "stage": stage,
        "preliminary_conclusion": preliminary_conclusion,
        "key_data_summary": key_data_summary,
        "reasons": reasons,
        "recalled_text_refs": recalled_text_refs,
        "supplementary_query_suggestions": supplementary_suggestions,
        "competing_hypotheses": analysis.get("competing_hypotheses", []),
        "next_validation": str(analysis.get("next_validation") or ""),
        "failure_boundary": str(analysis.get("failure_boundary") or ""),
    }
    if stage == "preliminary":
        manifest["preliminary_analysis"] = manifest["analysis"]
        if turn.get("kind") != "initial":
            raise WorkflowError("preliminary analysis can only be recorded on the initial turn.")
        interaction["phase"] = "initial_check_pending"
    analysis_dir = manifest_path.parent / "analyses"
    analysis_ref = (
        Path("analyses")
        / f"turn-{int(turn['turn_no']):03d}-{stage}.json"
    )
    atomic_json(analysis_dir / analysis_ref.name, manifest["analysis"])
    turn["analysis_ref"] = str(analysis_ref)
    refresh_outputs(manifest_path, manifest)
    return manifest


def apply_success_side_effects(
    manifest: dict[str, Any],
    step: dict[str, Any],
    definition: dict[str, Any],
    rows: list[dict[str, Any]],
) -> None:
    if definition.get("identity_source"):
        infer_identity(manifest, rows)
    if step["step_id"] == "receipts" and manifest["case_type"] == "expiry":
        infer_deduction_start(manifest, rows)


def run_template_batch(
    manifest_path: Path,
    manifest: dict[str, Any],
    jobs: list[tuple[dict[str, Any], dict[str, Any]]],
    *,
    rules: dict[str, Any],
    attempt_lock: threading.Lock,
) -> None:
    """Execute one dependency-safe template batch and all empty diagnostics."""

    rendered: list[tuple[dict[str, Any], dict[str, Any], str]] = []
    values = template_values(manifest)
    for step, definition in jobs:
        try:
            sql = render_template(SQL_ROOT / definition["template"], values)
        except WorkflowError as exc:
            step["status"] = "pending"
            step["error"] = str(exc)
            continue
        rendered.append((step, definition, sql))
    if not rendered:
        return

    template_results: dict[str, tuple[int, list[dict[str, Any]], str]] = {}
    with ThreadPoolExecutor(
        max_workers=min(rules["max_parallel_queries"], len(rendered))
    ) as executor:
        future_jobs = {
            executor.submit(
                execute_sql,
                manifest_path,
                manifest,
                step,
                sql,
                kind="template",
                timeout_sec=float(
                    definition.get(
                        "timeout_sec", rules["template_timeout_sec"]
                    )
                ),
                subprocess_grace_sec=rules["subprocess_grace_sec"],
                attempt_lock=attempt_lock,
            ): (step, definition, sql)
            for step, definition, sql in rendered
        }
        for future in as_completed(future_jobs):
            step, _, _ = future_jobs[future]
            template_results[step["step_id"]] = future.result()

    for step, definition, sql in rendered:
        returncode, rows, reference = template_results[step["step_id"]]
        step["attempt_refs"].append(reference)
        artifact = read_json(manifest_path.parent / reference)
        if returncode == QUERY_TIMEOUT_RETURNCODE:
            step["status"] = "timed_out"
            step["row_count"] = None
            step["error"] = artifact.get("stderr", "")
            step["observation"] = (
                "固定模板查询超过总时限，已保留执行产物；不生成或执行补查 SQL。"
            )
        elif returncode != 0:
            step["status"] = "failed"
            step["row_count"] = None
            step["error"] = artifact.get("stderr", "")
            step["observation"] = (
                "固定模板查询失败，已保留执行产物；不生成或执行补查 SQL。"
            )
        elif rows:
            step["status"] = "succeeded"
            step["row_count"] = len(rows)
            step["observation"] = f"固定模板查询返回 {len(rows)} 行。"
            step["error"] = ""
            apply_success_side_effects(manifest, step, definition, rows)
        else:
            step["status"] = "empty_confirmed"
            step["row_count"] = 0
            step["observation"] = (
                "固定模板查询返回 0 行，已保留执行产物；不运行诊断或补查 SQL，"
                "归因结论必须保持待确认。"
            )
            step["error"] = ""

    manifest["updated_at"] = datetime.now().astimezone().isoformat()
    atomic_json(manifest_path, manifest)


def run_manifest(manifest_path: Path) -> dict[str, Any]:
    manifest = read_json(manifest_path)
    if manifest.get("version") != MANIFEST_VERSION:
        raise WorkflowError("Only case_run.json version 2 can be mutated.")
    catalog = read_json(CATALOG_PATH)
    rules = execution_rules()
    attempt_lock = threading.Lock()

    pending = [step for step in manifest["steps"] if step["status"] == "pending"]
    if pending:
        run_template_batch(
            manifest_path,
            manifest,
            [(step, catalog["steps"][step["step_id"]]) for step in pending],
            rules=rules,
            attempt_lock=attempt_lock,
        )
    refresh_outputs(manifest_path, manifest)
    return manifest


def validate_dynamic_sql(
    manifest: dict[str, Any],
    sql: str,
    *,
    expected_columns: list[str],
    require_schema_columns: bool = False,
) -> None:
    """Validate any model-authored SQL against the fixed object and schema contract."""

    lowered = sql.lower()
    if not re.match(r"^\s*(?:with\b[\s\S]+?\bselect\b|select\b)", lowered):
        raise WorkflowError("Dynamic SQL must start with SELECT or WITH ... SELECT.")
    if re.search(r"\b(?:insert|update|delete|merge|drop|alter|create|grant|revoke|set)\b", lowered):
        raise WorkflowError("Dynamic SQL must be read-only.")
    target = manifest["target"]
    required_fragments = (target["material_code"], "limit")
    missing = [item for item in required_fragments if item.lower() not in lowered]
    if missing:
        raise WorkflowError(
            f"Dynamic SQL lacks exact material/limit fragments: {', '.join(missing)}"
        )
    store_keys = [
        str(target.get(key) or "").strip().lower()
        for key in ("shop_id", "store_code", "store_name")
    ]
    store_keys = [value for value in store_keys if value]
    if not store_keys or not any(value in lowered for value in store_keys):
        raise WorkflowError(
            "Dynamic SQL must contain an exact shop_id, store_code or store_name."
        )
    if not re.search(r"\b(ds|substr\s*\(\s*ds|max_pt\s*\()", lowered):
        raise WorkflowError("Dynamic SQL lacks an explicit partition constraint.")
    limits = [int(value) for value in re.findall(r"\blimit\s+(\d+)\b", lowered)]
    if not limits or any(value < 1 or value > 20 for value in limits):
        raise WorkflowError("Dynamic SQL LIMIT must be between 1 and 20.")
    if re.search(r"(?:\bselect|,)\s+(?:[a-z_]\w*\.)?\*", lowered):
        raise WorkflowError("Dynamic SQL must project required columns; SELECT * is forbidden.")
    if expected_columns and any(column.lower() not in lowered for column in expected_columns):
        raise WorkflowError("Dynamic SQL does not project the declared expected columns.")
    table_names = re.findall(r"\b(?:from|join)\s+([a-z_][\w.]*)", lowered)
    cte_names = set(re.findall(r"(?:\bwith|,)\s*([a-z_]\w*)\s+as\s*\(", lowered))
    if not table_names:
        raise WorkflowError("Dynamic SQL must name a source table.")
    missing_schema = [
        table
        for table in table_names
        if table not in cte_names
        and not (REPO_ROOT / "knowledge" / "table_schema" / f"{table}.md").is_file()
    ]
    if missing_schema:
        raise WorkflowError(
            "Dynamic SQL references tables absent from local schema: "
            + ", ".join(sorted(set(missing_schema)))
        )
    if require_schema_columns:
        schema_text = "\n".join(
            (REPO_ROOT / "knowledge" / "table_schema" / f"{table}.md").read_text(
                encoding="utf-8"
            ).lower()
            for table in table_names
            if table not in cte_names
        )
        absent_columns = [
            column
            for column in expected_columns
            if f"`{column.lower()}`" not in schema_text
        ]
        if absent_columns:
            raise WorkflowError(
                "Dynamic SQL expected_columns absent from local schema: "
                + ", ".join(absent_columns)
            )


def validate_fallback_sql(
    manifest: dict[str, Any], step: dict[str, Any], sql: str
) -> None:
    if not step["fallback_ref"]:
        raise WorkflowError("Fallback SQL was not requested for this step.")
    if step["status"] == "empty_confirmed" and len(step["diagnostic_refs"]) < 3:
        raise WorkflowError("Empty template result lacks all automatic diagnostics.")
    definition = definition_for_step(step)
    validate_dynamic_sql(
        manifest,
        sql,
        expected_columns=list(definition.get("zero_review", {}).get("measure_fields", [])),
    )


def apply_fallback_result(
    manifest_path: Path,
    manifest: dict[str, Any],
    step: dict[str, Any],
    *,
    returncode: int,
    rows: list[dict[str, Any]],
    reference: str,
    max_revisions: int | None = None,
) -> None:
    step["attempt_refs"].append(reference)
    step["fallback_attempt_count"] = int(step.get("fallback_attempt_count", 0)) + 1
    artifact = read_json(manifest_path.parent / reference)
    if max_revisions is None:
        max_revisions = execution_rules()["fallback_max_revisions"]
    definition = definition_for_step(step)
    fallback_zero_kind = zero_result_kind(definition, rows)
    if returncode == 0 and rows and not fallback_zero_kind:
        step["status"] = "succeeded"
        step["row_count"] = len(rows)
        step["error"] = ""
        step["observation"] = f"Fallback 查询返回 {len(rows)} 行。"
        step["fallback_ref"] = ""
        apply_success_side_effects(manifest, step, definition, rows)
    elif returncode == 0:
        step["status"] = "failed"
        step["row_count"] = len(rows)
        step["error"] = ""
        attempts_used = int(step["fallback_attempt_count"])
        if attempts_used < max_revisions:
            step["zero_review_status"] = "fallback_zero_retry_pending"
            step["observation"] = (
                f"Codex 重查第 {attempts_used}/{max_revisions} 次仍返回零行"
                "或关键度量全为 0；允许继续调整 SQL。"
            )
            step["fallback_ref"] = fallback_request(
                manifest_path,
                step,
                "fallback_zero_retryable",
                latest_attempt_ref=reference,
            )
        else:
            step["zero_review_status"] = "fallback_still_zero"
            step["observation"] = (
                f"Codex 已完成 {max_revisions} 次 SQL 重查，"
                "仍返回零行或关键度量全为 0；停止自动调整并报错。"
            )
            step["fallback_ref"] = ""
    elif returncode == QUERY_TIMEOUT_RETURNCODE:
        step["status"] = "timed_out"
        step["error"] = artifact.get("stderr", "")
        step["observation"] = "Codex fallback 查询超过总时限，已取消远端作业。"
        step["fallback_ref"] = ""
    else:
        step["status"] = "failed"
        step["error"] = artifact.get("stderr", "")
        attempts_used = int(step["fallback_attempt_count"])
        if (
            is_sql_repairable_error(step["error"])
            and attempts_used < max_revisions
        ):
            step["observation"] = (
                f"Codex 重查第 {attempts_used}/{max_revisions} 次执行失败；"
                "错误可由 SQL 修正，允许继续调整。"
            )
            step["fallback_ref"] = fallback_request(
                manifest_path,
                step,
                "fallback_query_failed_retryable",
                latest_error_ref=reference,
                latest_attempt_ref=reference,
            )
        else:
            step["fallback_ref"] = ""
            if is_sql_repairable_error(step["error"]):
                step["observation"] = (
                    f"Codex 已完成 {max_revisions} 次 SQL 重查，"
                    "查询仍失败；停止自动调整并转人工处理。"
                )
            else:
                step["observation"] = (
                    "Codex fallback 查询因非 SQL 可修正错误失败；转人工处理。"
                )


def run_fallback(manifest_path: Path, step_id: str, sql_file: Path) -> dict[str, Any]:
    raise WorkflowError(
        "Fallback SQL is disabled; only the four catalogued fixed templates may execute."
    )

    manifest = read_json(manifest_path)
    step = step_by_id(manifest, step_id)
    sql = sql_file.read_text(encoding="utf-8")
    validate_fallback_sql(manifest, step, sql)
    rules = execution_rules()
    returncode, rows, reference = execute_sql(
        manifest_path,
        manifest,
        step,
        sql,
        kind="fallback",
        timeout_sec=rules["fallback_timeout_sec"],
        subprocess_grace_sec=rules["subprocess_grace_sec"],
    )
    apply_fallback_result(
        manifest_path,
        manifest,
        step,
        returncode=returncode,
        rows=rows,
        reference=reference,
        max_revisions=rules["fallback_max_revisions"],
    )
    refresh_outputs(manifest_path, manifest)
    return manifest


def run_fallbacks(manifest_path: Path, sql_dir: Path) -> dict[str, Any]:
    """Run every requested Codex fallback SQL file concurrently."""

    raise WorkflowError(
        "Fallback SQL is disabled; only the four catalogued fixed templates may execute."
    )

    manifest = read_json(manifest_path)
    rules = execution_rules()
    jobs: list[tuple[dict[str, Any], str]] = []
    for step in manifest["steps"]:
        if not step["fallback_ref"]:
            continue
        sql_path = sql_dir / f"{step['step_id']}.sql"
        if not sql_path.is_file():
            continue
        sql = sql_path.read_text(encoding="utf-8")
        validate_fallback_sql(manifest, step, sql)
        jobs.append((step, sql))
    if not jobs:
        raise WorkflowError(
            f"No requested fallback SQL files found in {sql_dir}; "
            "name files <step_id>.sql."
        )

    attempt_lock = threading.Lock()
    results: dict[str, tuple[int, list[dict[str, Any]], str]] = {}
    with ThreadPoolExecutor(
        max_workers=min(rules["max_parallel_queries"], len(jobs))
    ) as executor:
        future_jobs = {
            executor.submit(
                execute_sql,
                manifest_path,
                manifest,
                step,
                sql,
                kind="fallback",
                timeout_sec=rules["fallback_timeout_sec"],
                subprocess_grace_sec=rules["subprocess_grace_sec"],
                attempt_lock=attempt_lock,
            ): step
            for step, sql in jobs
        }
        for future in as_completed(future_jobs):
            step = future_jobs[future]
            results[step["step_id"]] = future.result()
    for step, _ in jobs:
        returncode, rows, reference = results[step["step_id"]]
        apply_fallback_result(
            manifest_path,
            manifest,
            step,
            returncode=returncode,
            rows=rows,
            reference=reference,
            max_revisions=rules["fallback_max_revisions"],
        )
    refresh_outputs(manifest_path, manifest)
    return manifest


def _known_attempt_refs(manifest: dict[str, Any]) -> set[str]:
    return {
        str(attempt.get("artifact_ref") or "")
        for attempt in manifest.get("query_attempts", [])
        if isinstance(attempt, dict)
    }


def start_v1_followup(
    manifest_path: Path, user_instruction: str
) -> dict[str, Any]:
    """Create one follow-up turn and initialize its restored-v1 investigation ledger."""

    manifest = read_json(manifest_path)
    interaction = ensure_interaction(manifest)
    if not interaction.get("initial_attribution_completed"):
        raise WorkflowError("A v1 follow-up requires completed initial attribution.")
    instruction = user_instruction.strip()
    if not instruction:
        raise WorkflowError("A v1 follow-up requires the current user instruction.")

    prior_turn = current_turn(manifest)
    if prior_turn.get("kind") == "followup" and prior_turn.get("status") != "completed":
        if str(prior_turn.get("user_instruction") or "") == instruction:
            return manifest
        raise WorkflowError("Complete the current v1 follow-up before starting another.")

    turn_no = int(interaction.get("turn_count") or len(interaction["turns"])) + 1
    turn_dir_ref = Path("followups") / f"turn-{turn_no:04d}"
    turn_dir = manifest_path.parent / turn_dir_ref
    try:
        turn_dir.mkdir(parents=True, exist_ok=False)
    except FileExistsError as exc:
        raise WorkflowError(f"Follow-up turn directory already exists: {turn_dir}") from exc

    combined_prompt = (
        f"{manifest.get('prompt', '')}\n"
        f"当前追问：{instruction}"
    )
    route_completed = run_v1_script(
        V1_ROUTER_SCRIPT,
        "--prompt",
        combined_prompt,
        "--format",
        "json",
    )
    try:
        route_result = json.loads(route_completed.stdout)
        route_id = str(route_result["main_route"]["id"])
    except (json.JSONDecodeError, KeyError, TypeError) as exc:
        raise WorkflowError("Restored v1 router returned invalid JSON.") from exc
    route_ref = turn_dir_ref / "route_hint.json"
    atomic_json(
        manifest_path.parent / route_ref,
        {
            "case_id": manifest["case_id"],
            "turn_no": turn_no,
            "user_instruction": instruction,
            "combined_prompt": combined_prompt,
            "route_result": route_result,
        },
    )

    ledger_ref = turn_dir_ref / "evidence_ledger.json"
    target = manifest.get("target", {})
    dates = manifest.get("date_windows", {})
    store = str(target.get("shop_id") or target.get("store_name") or "").strip()
    material = str(target.get("material_code") or "").strip()
    issue_date = str(dates.get("issue_date") or "").strip()
    if not store or not material or not issue_date:
        raise WorkflowError("Current case lacks store, material, or issue date for v1 ledger.")
    ledger_arguments = [
        "init",
        "--ledger",
        str((manifest_path.parent / ledger_ref).resolve()),
        "--case-id",
        str(manifest["case_id"]),
        "--route-id",
        route_id,
        "--business-dates",
        issue_date,
        "--store",
        store,
        "--material",
        material,
        "--symptom",
        combined_prompt,
    ]
    material_name = str(target.get("material_name") or "").strip()
    if material_name:
        ledger_arguments.extend(["--material-name", material_name])
    ledger_completed = run_v1_script(V1_LEDGER_SCRIPT, *ledger_arguments)
    ledger_init_ref = turn_dir_ref / "ledger_init_result.json"
    try:
        ledger_init_result = json.loads(ledger_completed.stdout)
    except json.JSONDecodeError as exc:
        raise WorkflowError("Restored v1 ledger init returned invalid JSON.") from exc
    atomic_json(
        manifest_path.parent / ledger_init_ref,
        {
            "case_id": manifest["case_id"],
            "turn_no": turn_no,
            "script_ref": str(V1_LEDGER_SCRIPT.relative_to(REPO_ROOT)),
            "result": ledger_init_result,
        },
    )

    interaction["turn_count"] = turn_no
    interaction["phase"] = "followup_v1_investigation"
    interaction["turns"].append(
        {
            "turn_no": turn_no,
            "kind": "followup",
            "user_instruction": instruction,
            "status": "running",
            "entry_skill_ref": "skills/case-attribution/SKILL.md",
            "v1_route_id": route_id,
            "route_ref": str(route_ref),
            "plan_ref": str(route_ref),
            "ledger_ref": str(ledger_ref),
            "ledger_init_ref": str(ledger_init_ref),
            "phase_context_dir_ref": str(turn_dir_ref / "phase_context"),
            "analysis_ref": "",
            "check_final_ref": "",
        }
    )
    refresh_outputs(manifest_path, manifest)
    return manifest


def complete_v1_followup(
    manifest_path: Path, analysis_file: Path
) -> dict[str, Any]:
    """Run the restored v1 final gate and close the current master-memory turn."""

    manifest = read_json(manifest_path)
    interaction = ensure_interaction(manifest)
    turn = current_turn(manifest)
    if turn.get("kind") != "followup" or turn.get("status") != "running":
        raise WorkflowError("No active v1 follow-up turn is available to complete.")
    ledger_ref = str(turn.get("ledger_ref") or "")
    ledger_path = artifact_path(manifest_path, ledger_ref)
    ledger = read_json(ledger_path)
    if str(ledger.get("case_id") or "") != str(manifest.get("case_id") or ""):
        raise WorkflowError("Follow-up ledger case_id does not match case_run.json.")
    if ledger.get("phase") != "output":
        raise WorkflowError("Restored v1 ledger has not advanced to output.")

    analysis_ref = case_relative_ref(
        manifest_path, analysis_file, require_file=True
    )
    turn_dir_ref = Path(ledger_ref).parent
    analysis_ref_path = Path(analysis_ref)
    if (
        analysis_ref_path == turn_dir_ref
        or turn_dir_ref not in analysis_ref_path.parents
    ):
        raise WorkflowError(
            "Follow-up output artifact must be inside the current turn directory."
        )
    check_completed = run_v1_script(
        V1_LEDGER_SCRIPT,
        "check-final",
        "--ledger",
        str(ledger_path),
        "--full-output",
    )
    try:
        checked_ledger = json.loads(check_completed.stdout)
    except json.JSONDecodeError as exc:
        raise WorkflowError("Restored v1 check-final returned invalid JSON.") from exc
    if not checked_ledger.get("close_allowed"):
        raise WorkflowError("Restored v1 check-final did not allow closure.")

    check_ref = turn_dir_ref / "check_final.json"
    atomic_json(
        manifest_path.parent / check_ref,
        {
            "case_id": manifest["case_id"],
            "turn_no": turn["turn_no"],
            "script_ref": str(V1_LEDGER_SCRIPT.relative_to(REPO_ROOT)),
            "checked_at": datetime.now().astimezone().isoformat(),
            "ledger_revision": checked_ledger.get("revision"),
            "phase": checked_ledger.get("phase"),
            "conclusion_status": checked_ledger.get("conclusion_status"),
            "failure_boundary": checked_ledger.get("failure_boundary"),
            "close_allowed": checked_ledger.get("close_allowed"),
            "stop_blockers": checked_ledger.get("stop_blockers", []),
        },
    )
    turn["analysis_ref"] = analysis_ref
    turn["check_final_ref"] = str(check_ref)
    turn["conclusion_status"] = str(checked_ledger.get("conclusion_status") or "")
    turn["failure_boundary"] = str(checked_ledger.get("failure_boundary") or "")
    turn["status"] = "completed"
    interaction["phase"] = "followup_completed"
    manifest["updated_at"] = datetime.now().astimezone().isoformat()
    atomic_json(manifest_path, manifest)
    return manifest


def request_additional_query(manifest_path: Path, plan_file: Path) -> dict[str, Any]:
    """Register bounded SQL requested by a user follow-up after preliminary analysis."""

    raise WorkflowError(
        "request-followup-query is disabled; use start-v1-followup and the "
        "the consolidated case-attribution follow-up runtime."
    )

    manifest = read_json(manifest_path)
    plan = read_json(plan_file)
    interaction = ensure_interaction(manifest)
    if not interaction.get("initial_attribution_completed"):
        raise WorkflowError(
            "User-followup SQL requires a completed preliminary analysis."
        )
    prior_turn = current_turn(manifest)
    if (
        prior_turn.get("kind") == "followup"
        and prior_turn.get("status") != "completed"
    ):
        raise WorkflowError("Complete the current follow-up turn before starting another.")
    if plan.get("version") != 1 or plan.get("trigger") != "user_followup":
        raise WorkflowError(
            "Follow-up query plan must use version=1 and trigger=user_followup."
        )
    if str(plan.get("case_id") or "") != str(manifest.get("case_id") or ""):
        raise WorkflowError("follow-up query case_id does not match manifest.")
    user_instruction = str(plan.get("user_instruction") or "").strip()
    if not user_instruction:
        raise WorkflowError("follow-up query plan needs the current user instruction.")
    route_id = str(plan.get("route_id") or "")
    if route_id != manifest.get("route_id"):
        raise WorkflowError("additional query route_id does not match manifest.")
    queries = plan.get("queries")
    if not isinstance(queries, list) or not 1 <= len(queries) <= 3:
        raise WorkflowError(
            "follow-up query plan must contain 1 to 3 queries."
        )
    known_refs = _known_attempt_refs(manifest)
    existing = {step["step_id"] for step in manifest["steps"]}
    validated: list[dict[str, Any]] = []
    for item in queries:
        if not isinstance(item, dict):
            raise WorkflowError("additional query entries must be objects.")
        step_id = str(item.get("step_id") or "")
        if not re.fullmatch(r"additional_[a-z0-9_]{3,80}", step_id):
            raise WorkflowError("additional step_id must start with additional_.")
        if step_id in existing or any(row["step_id"] == step_id for row in validated):
            raise WorkflowError(f"duplicate additional step_id: {step_id}")
        required = ("why", "time_semantics", "object_grain", "sql")
        if any(not str(item.get(key) or "").strip() for key in required):
            raise WorkflowError(f"{step_id} lacks why/time_semantics/object_grain/sql.")
        refs = item.get("subject_refs")
        expected = item.get("expected_columns")
        if not isinstance(refs, list) or not refs or not isinstance(expected, list) or not expected:
            raise WorkflowError(f"{step_id} needs subject_refs and expected_columns.")
        for ref in refs:
            path = str(ref).split(":", 1)[0]
            if not path.startswith("knowledge/") or not (REPO_ROOT / path).is_file():
                raise WorkflowError(f"{step_id} has invalid subject reference: {ref}")
        evidence_refs = item.get("evidence_refs", [])
        if not isinstance(evidence_refs, list) or set(map(str, evidence_refs)) - known_refs:
            raise WorkflowError(f"{step_id} references unknown evidence artifacts.")
        sql = str(item["sql"])
        validate_dynamic_sql(
            manifest,
            sql,
            expected_columns=[str(value) for value in expected],
            require_schema_columns=True,
        )
        validated.append(
            {
                "step_id": step_id,
                "why": str(item["why"]),
                "subject_refs": list(map(str, refs)),
                "time_semantics": str(item["time_semantics"]),
                "object_grain": str(item["object_grain"]),
                "expected_columns": list(map(str, expected)),
                "evidence_refs": list(map(str, evidence_refs)),
                "sql": sql,
            }
        )
    plan_ref = Path("additional_query_plans") / f"{datetime.now().strftime('%Y%m%d%H%M%S%f')}.json"
    atomic_json(manifest_path.parent / plan_ref, {**plan, "queries": validated})
    turn_no = int(interaction.get("turn_count") or len(interaction["turns"])) + 1
    interaction["turn_count"] = turn_no
    interaction["phase"] = "followup_querying"
    interaction["turns"].append(
        {
            "turn_no": turn_no,
            "kind": "followup",
            "user_instruction": user_instruction,
            "status": "running",
            "plan_ref": str(plan_ref),
            "analysis_ref": "",
        }
    )
    for query in validated:
        manifest["steps"].append(
            {
                "step_id": query["step_id"],
                "status": "additional_pending",
                "required": False,
                "template": "",
                "attempt_refs": [],
                "diagnostic_refs": [],
                "fallback_ref": "",
                "fallback_attempt_count": 0,
                "zero_review_ref": "",
                "zero_review_decision_ref": "",
                "zero_review_status": "not_required",
                "zero_review_kind": "",
                "row_count": None,
                "observation": query["why"],
                "error": "",
                "additional_query_plan_ref": str(plan_ref),
                "followup_user_instruction": user_instruction,
                "additional_query": query,
            }
        )
    refresh_outputs(manifest_path, manifest)
    return manifest


def run_additional_queries(manifest_path: Path) -> dict[str, Any]:
    raise WorkflowError(
        "run-followup-queries is disabled; execute the restored v1 guarded-query "
        "and evidence-ledger scripts instead."
    )

    manifest = read_json(manifest_path)
    interaction = ensure_interaction(manifest)
    turn = current_turn(manifest)
    if turn.get("kind") != "followup" or turn.get("status") != "running":
        raise WorkflowError("Follow-up queries require an active follow-up turn.")
    pending = [step for step in manifest["steps"] if step.get("status") == "additional_pending"]
    if not pending:
        raise WorkflowError("No pending additional queries.")
    rules = execution_rules()
    attempt_lock = threading.Lock()
    with ThreadPoolExecutor(max_workers=min(rules["max_parallel_queries"], len(pending))) as executor:
        futures = {
            executor.submit(
                execute_sql,
                manifest_path,
                manifest,
                step,
                str(step["additional_query"]["sql"]),
                kind="additional",
                timeout_sec=rules["fallback_timeout_sec"],
                subprocess_grace_sec=rules["subprocess_grace_sec"],
                attempt_lock=attempt_lock,
            ): step
            for step in pending
        }
        for future in as_completed(futures):
            step = futures[future]
            returncode, rows, reference = future.result()
            step["attempt_refs"].append(reference)
            step["row_count"] = len(rows) if returncode == 0 else None
            definition = definition_for_step(step)
            zero_kind = zero_result_kind(definition, rows)
            if returncode == 0 and rows and not zero_kind:
                step["status"] = "succeeded"
                step["observation"] = f"用户追问查询返回 {len(rows)} 行。"
            elif returncode == 0:
                step["status"] = "empty_confirmed"
                step["zero_review_kind"] = zero_kind
                step["observation"] = (
                    "用户追问查询返回零行或关键度量全为 0；已保留真实产物，"
                    "不自动重写或重试。"
                )
            elif returncode == QUERY_TIMEOUT_RETURNCODE:
                step["status"] = "timed_out"
                step["error"] = read_json(manifest_path.parent / reference).get("stderr", "")
                step["observation"] = (
                    "用户追问查询超时；已保留真实产物，不自动重写或重试。"
                )
            else:
                step["status"] = "failed"
                step["error"] = read_json(manifest_path.parent / reference).get("stderr", "")
                step["observation"] = (
                    "用户追问查询执行失败；已保留真实产物，不自动重写或重试。"
                )
    interaction["phase"] = "followup_analysis_pending"
    refresh_outputs(manifest_path, manifest)
    return manifest


def activate_conditional_step(
    manifest_path: Path, step_id: str, evidence_refs: list[str], reason: str
) -> dict[str, Any]:
    """Activate a catalogued conditional query through the controller only."""

    raise WorkflowError(
        "Conditional SQL is disabled; only the four catalogued fixed templates may execute."
    )

    manifest = read_json(manifest_path)
    catalog = read_json(CATALOG_PATH)
    definition = catalog.get("steps", {}).get(step_id)
    if not isinstance(definition, dict) or not definition.get("conditional"):
        raise WorkflowError(f"{step_id} is not an activatable conditional step.")
    if any(step["step_id"] == step_id for step in manifest["steps"]):
        raise WorkflowError(f"{step_id} is already active.")
    if not reason.strip() or not evidence_refs:
        raise WorkflowError("conditional activation needs a reason and evidence refs.")
    unknown = set(evidence_refs) - _known_attempt_refs(manifest)
    if unknown:
        raise WorkflowError("conditional activation references unknown evidence artifacts.")
    manifest["steps"].append(
        {
            "step_id": step_id,
            "status": "pending",
            "required": bool(definition.get("required")),
            "template": definition["template"],
            "attempt_refs": [],
            "diagnostic_refs": [],
            "fallback_ref": "",
            "fallback_attempt_count": 0,
            "zero_review_ref": "",
            "zero_review_decision_ref": "",
            "zero_review_status": "not_required",
            "zero_review_kind": "",
            "row_count": None,
            "observation": "",
            "error": "",
            "activation": {"reason": reason, "evidence_refs": evidence_refs},
        }
    )
    refresh_outputs(manifest_path, manifest)
    return manifest


def resume_fallback(manifest_path: Path, step_id: str) -> dict[str, Any]:
    """Reopen a legacy/closed repairable fallback failure without editing manifest."""

    raise WorkflowError(
        "Fallback SQL is disabled; only the four catalogued fixed templates may execute."
    )

    manifest = read_json(manifest_path)
    step = step_by_id(manifest, step_id)
    if step.get("fallback_ref"):
        raise WorkflowError(f"{step_id} already has a pending fallback request.")
    if not step.get("attempt_refs"):
        raise WorkflowError(f"{step_id} has no prior query attempt to resume.")

    fallback_refs: list[str] = []
    for reference in step["attempt_refs"]:
        artifact_path = manifest_path.parent / reference
        if not artifact_path.is_file():
            continue
        artifact = read_json(artifact_path)
        if artifact.get("kind") == "fallback":
            fallback_refs.append(reference)
    if not fallback_refs:
        raise WorkflowError(f"{step_id} has no prior fallback attempt to resume.")

    latest_ref = fallback_refs[-1]
    latest = read_json(manifest_path.parent / latest_ref)
    returncode = int(latest.get("returncode", 0))
    stderr = str(latest.get("stderr") or "")
    if returncode in {0, QUERY_TIMEOUT_RETURNCODE} or not is_sql_repairable_error(stderr):
        raise WorkflowError(
            f"{step_id} latest fallback is not a repairable SQL execution error."
        )

    max_revisions = execution_rules()["fallback_max_revisions"]
    attempts_used = max(
        int(step.get("fallback_attempt_count", 0)),
        len(fallback_refs),
    )
    if attempts_used >= max_revisions:
        raise WorkflowError(
            f"{step_id} exhausted {max_revisions} fallback SQL attempts."
        )

    step["fallback_attempt_count"] = attempts_used
    step["status"] = "failed"
    step["error"] = stderr
    step["observation"] = (
        f"已恢复历史 fallback 失败；允许第 "
        f"{attempts_used + 1}/{max_revisions} 次 SQL 重查。"
    )
    step["fallback_ref"] = fallback_request(
        manifest_path,
        step,
        "fallback_query_failed_retryable",
        latest_error_ref=latest_ref,
    )
    refresh_outputs(manifest_path, manifest)
    return manifest


def check_manifest(manifest_path: Path) -> dict[str, Any]:
    manifest = read_json(manifest_path)
    interaction = ensure_interaction(manifest)
    for step in manifest["steps"]:
        if step["required"] and step["status"] in {
            "failed",
            "empty_confirmed",
            "timed_out",
        }:
            if not step["attempt_refs"]:
                raise WorkflowError(
                    f"{step['step_id']} cannot be blocked without a runner attempt artifact."
                )
    refresh_outputs(manifest_path, manifest)
    turn = current_turn(manifest)
    analysis = manifest.get("analysis", {})
    if (
        turn.get("kind") == "initial"
        and not interaction.get("initial_attribution_completed")
        and analysis.get("stage") == "preliminary"
        and analysis.get("status") in {"confirmed", "pending"}
        and manifest.get("final_status") in {"ready_confirmed", "ready_pending"}
    ):
        interaction["initial_attribution_completed"] = True
        interaction["phase"] = "initial_completed"
        turn["status"] = "completed"
    refresh_outputs(manifest_path, manifest)
    return manifest


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    prepare = commands.add_parser("prepare")
    source = prepare.add_mutually_exclusive_group(required=True)
    source.add_argument("--prompt")
    source.add_argument("--case-profile", type=Path)
    prepare.add_argument("--case-id")
    prepare.add_argument("--output-dir", type=Path)
    run = commands.add_parser("run")
    run.add_argument("--manifest", type=Path, required=True)
    record = commands.add_parser("record-analysis")
    record.add_argument("--manifest", type=Path, required=True)
    record.add_argument("--analysis-file", type=Path, required=True)
    start_followup = commands.add_parser("start-v1-followup")
    start_followup.add_argument("--manifest", type=Path, required=True)
    start_followup.add_argument("--user-instruction", required=True)
    complete_followup = commands.add_parser("complete-v1-followup")
    complete_followup.add_argument("--manifest", type=Path, required=True)
    complete_followup.add_argument("--analysis-file", type=Path, required=True)
    classify = commands.add_parser("classify-turn")
    classify.add_argument("--manifest", type=Path, required=True)
    classify.add_argument("--user-instruction", required=True)
    check = commands.add_parser("check")
    check.add_argument("--manifest", type=Path, required=True)
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    turn_type = ""
    try:
        if args.command == "prepare":
            path, manifest = prepare_manifest(
                prompt=args.prompt,
                case_id=args.case_id,
                output_dir=args.output_dir,
                case_profile=args.case_profile,
            )
        elif args.command == "run":
            path = args.manifest
            manifest = run_manifest(path)
        elif args.command == "record-analysis":
            path = args.manifest
            manifest = record_analysis(path, args.analysis_file)
        elif args.command == "start-v1-followup":
            path = args.manifest
            manifest = start_v1_followup(path, args.user_instruction)
        elif args.command == "complete-v1-followup":
            path = args.manifest
            manifest = complete_v1_followup(path, args.analysis_file)
        elif args.command == "classify-turn":
            path = args.manifest
            manifest = read_json(path)
            turn_type = classify_turn(manifest, args.user_instruction)
        else:
            path = args.manifest
            manifest = check_manifest(path)
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(json.dumps({"ok": False, "error": str(exc)}, ensure_ascii=False), file=sys.stderr)
        return 2
    result = {
        "ok": True,
        "manifest": str(path),
        "case_id": manifest["case_id"],
        "final_status": manifest["final_status"],
    }
    if turn_type:
        result["turn_type"] = turn_type
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
