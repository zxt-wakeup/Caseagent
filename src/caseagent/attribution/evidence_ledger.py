#!/usr/bin/env python3
"""Machine-enforced evidence ledger for HDL case attribution.

The ledger externalizes open evidence slots, restricts the next action set,
freezes investigation evidence before challenge/draft/review phases, and
fails closed when a shallow symptom is submitted as a confirmed root cause.
"""

from __future__ import annotations

import argparse
import copy
import fcntl
import json
import os
import re
import sys
import tempfile
import unicodedata
from contextlib import contextmanager
from datetime import date, datetime, timedelta
from pathlib import Path
from typing import Any


SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_REGISTRY = SCRIPT_DIR / "resources" / "evidence_mechanisms.json"
PHASES = ("investigation", "challenge", "draft", "review", "output")
PHASE_TRANSITIONS = {
    "investigation": "challenge",
    "challenge": "draft",
    "draft": "review",
    "review": "output",
}
CORE_CONFIRMED_SLOTS = (
    "actual_result",
    "first_abnormal_layer",
    "root_trigger_fact",
    "code_mechanism",
    "time_alignment",
    "grain_alignment",
    "propagation",
    "hypothesis_consistency",
    "review_gate",
)
SHALLOW_SIGNAL_RE = re.compile(
    r"(为空|空值|为\s*0|等于\s*0|状态异常|被过滤|未进入|没进入|"
    r"未产出|没产出|映射失败|任务延迟|预测缺失|缺行|无记录)",
    re.I,
)
SHALLOW_CHANGED_OBJECT_RE = re.compile(
    r"(预测|推荐|状态|过滤|映射结果|任务状态|是否进入|是否产出|是否有记录|"
    r"输出值|结果值|需求承接量)",
    re.I,
)
SHALLOW_VALUE_RE = re.compile(
    r"^\s*(?:|0+(?:\.0+)?|空|空值|null|none|nil|missing|缺失|无|无记录)\s*$",
    re.I,
)
SLOT_STATUSES = {"open", "confirmed", "blocked", "refuted", "not_required"}
PHASE_ARTIFACT_KEYS = ("investigation", "challenge", "draft", "review")
MATERIAL_IDENTITY_MECHANISM = "material_identity_guard"
MATERIAL_IDENTITY_SLOT = "material_identity"
MATERIAL_IDENTITY_ACTION = "verify_material_identity"
MATERIAL_IDENTITY_MISMATCH = "material_identity_mismatch"
MATERIAL_IDENTITY_NOT_FOUND = "material_code_not_found"
MATERIAL_IDENTITY_MESSAGES = {
    MATERIAL_IDENTITY_MISMATCH: "物料编码和名称不一致，请用户确认",
    MATERIAL_IDENTITY_NOT_FOUND: "未查到物料编码对应名称，请用户确认",
}
MATERIAL_MASTER_TABLES = (
    "udi.ods_chain_scm_material_df",
    "argo_2.dim_jxc_store_material_base_df",
)


class LedgerError(ValueError):
    """Raised when a ledger transition violates an attribution gate."""


@contextmanager
def ledger_lock(path: Path):
    """Serialize every read-modify-write transaction for one ledger.

    Atomic replacement prevents torn JSON, while this advisory lock prevents
    two successful queries from both committing against the same stale slot.
    The lock file is intentionally retained: deleting it would introduce an
    inode race between waiters.
    """

    path.parent.mkdir(parents=True, exist_ok=True)
    lock_path = path.with_name(f".{path.name}.lock")
    descriptor = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
    try:
        with os.fdopen(descriptor, "a+", encoding="utf-8") as handle:
            fcntl.flock(handle.fileno(), fcntl.LOCK_EX)
            yield
    finally:
        # fdopen owns and closes descriptor, including when yield raises.
        pass


def load_registry(path: Path = DEFAULT_REGISTRY) -> dict[str, Any]:
    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict) or payload.get("version") != 1:
        raise LedgerError(f"Unsupported evidence mechanism registry: {path}")
    return payload


def atomic_write_json(path: Path, payload: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    temporary_path = Path(temporary)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(payload, handle, ensure_ascii=False, indent=2, sort_keys=True)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary_path, path)
    finally:
        temporary_path.unlink(missing_ok=True)


def read_ledger(path: Path) -> dict[str, Any]:
    if not path.is_file():
        raise LedgerError(f"Evidence ledger does not exist: {path}")
    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict) or payload.get("version") != 1:
        raise LedgerError(f"Unsupported evidence ledger: {path}")
    return payload


def new_slot(spec: dict[str, Any], revision: int) -> dict[str, Any]:
    return {
        "slot_id": str(spec["slot_id"]),
        "label": str(spec["label"]),
        "status": "open",
        "action_id": "",
        "evidence_kind": "",
        "fact_kind": "unknown",
        "artifact_ref": "",
        "observation": "",
        "changed_object": "",
        "before_value": "",
        "after_value": "",
        "turn_id": None,
        "revision": revision,
    }


def slot_specs(registry: dict[str, Any], ledger: dict[str, Any]) -> dict[str, dict[str, Any]]:
    specs = {
        str(item["slot_id"]): item
        for item in registry.get("universal_slots", [])
        if isinstance(item, dict) and item.get("slot_id")
    }
    for mechanism_id in ledger.get("active_mechanisms", []):
        mechanism = registry.get("mechanisms", {}).get(mechanism_id, {})
        for item in mechanism.get("slots", []):
            if isinstance(item, dict) and item.get("slot_id"):
                specs[str(item["slot_id"])] = item
    return specs


def slots_by_id(ledger: dict[str, Any]) -> dict[str, dict[str, Any]]:
    return {
        str(item.get("slot_id")): item
        for item in ledger.get("slots", [])
        if isinstance(item, dict) and item.get("slot_id")
    }


def required_slot_ids(registry: dict[str, Any], ledger: dict[str, Any]) -> list[str]:
    ids = [str(item["slot_id"]) for item in registry.get("universal_slots", [])]
    for mechanism_id in ledger.get("active_mechanisms", []):
        mechanism = registry.get("mechanisms", {}).get(mechanism_id, {})
        ids.extend(str(item["slot_id"]) for item in mechanism.get("slots", []))
    return list(dict.fromkeys(ids))


def close_required_slot_ids(
    registry: dict[str, Any], ledger: dict[str, Any]
) -> list[str]:
    """Return mechanism slots that must be checked even for pending output."""

    ids: list[str] = []
    for mechanism_id in ledger.get("active_mechanisms", []):
        mechanism = registry.get("mechanisms", {}).get(mechanism_id, {})
        ids.extend(
            str(item["slot_id"])
            for item in mechanism.get("slots", [])
            if item.get("required_for_close") is True
        )
    return list(dict.fromkeys(ids))


def active_open_actions(registry: dict[str, Any], ledger: dict[str, Any]) -> list[str]:
    if ledger.get("terminal_error"):
        return []
    if ledger.get("phase") != "investigation":
        if ledger.get("phase") == "challenge":
            return ["challenge_hypotheses", "reopen_investigation"]
        if ledger.get("phase") == "draft":
            return ["assemble_cause_draft", "advance_to_review"]
        if ledger.get("phase") == "review":
            return ["run_review_gate", "reopen_investigation", "advance_to_output"]
        return []

    by_id = slots_by_id(ledger)
    identity_slot = by_id.get(MATERIAL_IDENTITY_SLOT)
    if identity_slot is not None:
        if identity_slot.get("status") == "open":
            return [MATERIAL_IDENTITY_ACTION]
        if identity_slot.get("status") != "confirmed":
            return []

    specs = slot_specs(registry, ledger)
    # Once a mechanism is activated, expose only its bounded discriminating
    # actions.  This is the point of the registry: a weak model should not have
    # to choose again from every table and every possible upstream branch.
    mechanism_actions: list[str] = []
    for mechanism_id in ledger.get("active_mechanisms", []):
        mechanism = registry.get("mechanisms", {}).get(mechanism_id, {})
        for spec in mechanism.get("slots", []):
            slot = by_id.get(str(spec.get("slot_id")))
            dependencies = [str(value) for value in spec.get("depends_on", [])]
            dependencies_ready = all(
                by_id.get(dependency, {}).get("status") == "confirmed"
                for dependency in dependencies
            )
            if slot and slot.get("status") == "open" and dependencies_ready:
                mechanism_actions.extend(
                    str(action) for action in spec.get("allowed_actions", [])
                )
    if mechanism_actions:
        return list(dict.fromkeys(mechanism_actions))[:3]

    actions: list[str] = []
    for slot_id in required_slot_ids(registry, ledger):
        if slot_id in {"hypothesis_consistency", "review_gate"}:
            continue
        slot = by_id.get(slot_id)
        if slot and slot.get("status") == "open":
            actions.extend(str(action) for action in specs[slot_id].get("allowed_actions", []))
    return list(dict.fromkeys(actions))[:3]


def confirmed_blockers(registry: dict[str, Any], ledger: dict[str, Any]) -> list[str]:
    blockers: list[str] = []
    by_id = slots_by_id(ledger)
    for slot_id in required_slot_ids(registry, ledger):
        slot = by_id.get(slot_id)
        if not slot or slot.get("status") != "confirmed":
            blockers.append(f"evidence_slot_not_confirmed:{slot_id}")

    root_slot = by_id.get("root_trigger_fact", {})
    if root_fact_is_shallow(
        registry,
        str(root_slot.get("fact_kind") or ""),
        str(root_slot.get("observation") or ""),
        str(root_slot.get("changed_object") or ""),
        str(root_slot.get("before_value") or ""),
        str(root_slot.get("after_value") or ""),
    ):
        blockers.append("root_trigger_is_shallow_or_unknown")
    if (
        not str(root_slot.get("changed_object") or "").strip()
        or not str(root_slot.get("before_value") or "").strip()
        or not str(root_slot.get("after_value") or "").strip()
        or str(root_slot.get("before_value") or "").strip()
        == str(root_slot.get("after_value") or "").strip()
    ):
        blockers.append("root_trigger_structured_delta_missing")

    if any(item.get("disposition") == "pending" for item in ledger.get("hypotheses", [])):
        blockers.append("competing_hypothesis_pending")

    for phase in ("investigation", "challenge", "draft", "review"):
        if not str(ledger.get("phase_artifacts", {}).get(phase) or "").strip():
            blockers.append(f"phase_artifact_missing:{phase}")
    return blockers


def pending_blockers(
    registry: dict[str, Any], ledger: dict[str, Any]
) -> list[str]:
    blockers: list[str] = []
    by_id = slots_by_id(ledger)
    actual = by_id.get("actual_result", {})
    if actual.get("status") not in {"confirmed", "blocked"}:
        blockers.append("actual_result_not_checked_or_blocked")
    for slot_id in close_required_slot_ids(registry, ledger):
        if by_id.get(slot_id, {}).get("status") not in {"confirmed", "blocked"}:
            blockers.append(f"evidence_slot_not_checked_or_blocked:{slot_id}")
    if not str(ledger.get("failure_boundary") or "").strip():
        blockers.append("failure_boundary_missing")
    if not str(ledger.get("phase_artifacts", {}).get("review") or "").strip():
        blockers.append("phase_artifact_missing:review")
    return blockers


def refresh_derived(registry: dict[str, Any], ledger: dict[str, Any]) -> None:
    if ledger.get("terminal_error"):
        ledger["stop_blockers"] = []
        ledger["close_allowed"] = ledger.get("conclusion_status") == "blocked"
        ledger["allowed_next_actions"] = []
        return
    conclusion_status = str(ledger.get("conclusion_status") or "")
    if conclusion_status == "confirmed":
        blockers = confirmed_blockers(registry, ledger)
    elif conclusion_status in {"pending", "blocked"}:
        blockers = pending_blockers(registry, ledger)
    else:
        blockers = [
            f"evidence_slot_open:{slot_id}"
            for slot_id, slot in slots_by_id(ledger).items()
            if slot.get("status") == "open"
        ]
    ledger["stop_blockers"] = blockers
    ledger["close_allowed"] = bool(
        ledger.get("phase") == "output" and conclusion_status and not blockers
    )
    ledger["allowed_next_actions"] = active_open_actions(registry, ledger)


def init_ledger(args: argparse.Namespace, registry: dict[str, Any]) -> dict[str, Any]:
    dates = [item.strip() for item in args.business_dates.split(",") if item.strip()]
    material_name = str(getattr(args, "material_name", "") or "").strip()
    ledger = {
        "version": 1,
        "case_id": args.case_id,
        "route_id": args.route_id,
        "target": {
            "business_dates": dates,
            "store": args.store,
            "material": args.material,
            "material_name": material_name,
            "symptom": args.symptom,
        },
        "phase": "investigation",
        "revision": 0,
        "active_mechanisms": [],
        "slots": [new_slot(item, 0) for item in registry["universal_slots"]],
        "evidence_archive": [],
        "hypotheses": [],
        "phase_artifacts": {phase: "" for phase in ("investigation", "challenge", "draft", "review")},
        "phase_summaries": {phase: "" for phase in ("investigation", "challenge", "draft", "review")},
        "allowed_next_actions": [],
        "stop_blockers": [],
        "close_allowed": False,
        "conclusion_status": "",
        "failure_boundary": "",
        "terminal_error": {},
        "history": [
            {
                "event": "init",
                "phase": "investigation",
                "detail": "evidence ledger initialized",
                "revision": 0,
            }
        ],
    }
    if material_name:
        activate_mechanisms(ledger, registry, [MATERIAL_IDENTITY_MECHANISM])
    triggered = matching_route_mechanisms(registry, args.route_id)
    triggered.extend(matching_mechanisms(registry, args.symptom))
    if triggered:
        activate_mechanisms(ledger, registry, list(dict.fromkeys(triggered)))
    refresh_derived(registry, ledger)
    return ledger


def matching_mechanisms(registry: dict[str, Any], trigger_text: str) -> list[str]:
    normalized = normalize_trigger_text(trigger_text)
    matches = []
    for mechanism_id, mechanism in registry.get("mechanisms", {}).items():
        if any(
            term and term in normalized
            for term in (
                normalize_trigger_text(str(item))
                for item in mechanism.get("triggers", [])
            )
        ):
            matches.append(str(mechanism_id))
    return matches


def matching_route_mechanisms(
    registry: dict[str, Any], route_id: str
) -> list[str]:
    normalized_route = str(route_id).strip()
    return [
        str(mechanism_id)
        for mechanism_id, mechanism in registry.get("mechanisms", {}).items()
        if normalized_route
        and normalized_route
        in {str(item).strip() for item in mechanism.get("route_ids", [])}
    ]


def effective_mechanisms(
    registry: dict[str, Any], mechanism_ids: list[str]
) -> list[str]:
    """Drop narrower mechanisms whose evidence is covered by an active superset."""

    requested = list(dict.fromkeys(str(value) for value in mechanism_ids))
    requested_set = set(requested)
    return [
        mechanism_id
        for mechanism_id in requested
        if not (
            {
                str(value)
                for value in registry.get("mechanisms", {})
                .get(mechanism_id, {})
                .get("superseded_by", [])
            }
            & requested_set
        )
    ]


def normalize_trigger_text(value: str) -> str:
    """Normalize width/case and remove whitespace/punctuation for trigger matching."""

    normalized = unicodedata.normalize("NFKC", str(value)).casefold()
    return "".join(
        character
        for character in normalized
        if not character.isspace()
        and not unicodedata.category(character).startswith("P")
    )


def normalize_material_name(value: str) -> str:
    """Normalize harmless presentation differences without accepting fuzzy matches."""

    normalized = unicodedata.normalize("NFKC", str(value)).casefold()
    return "".join(
        character
        for character in normalized
        if not character.isspace()
        and not unicodedata.category(character).startswith(("P", "S"))
    )


def material_identity_row_value(
    row: dict[str, Any], candidates: tuple[str, ...]
) -> Any:
    lowered = {str(key).casefold(): value for key, value in row.items()}
    for candidate in candidates:
        if candidate in lowered:
            return lowered[candidate]
    return None


def evaluate_material_identity(
    query_payload: dict[str, Any],
    *,
    submitted_code: str,
    submitted_name: str,
) -> tuple[str, list[str]]:
    """Compare one submitted code/name pair with canonical master-data rows."""

    sql = str(query_payload.get("sql") or "")
    normalized_sql = re.sub(r"\s+", " ", sql).casefold()
    if not any(table in normalized_sql for table in MATERIAL_MASTER_TABLES):
        raise LedgerError(
            "material_identity must query an approved material master table: "
            + ", ".join(MATERIAL_MASTER_TABLES)
        )
    if submitted_code not in sql:
        raise LedgerError("material_identity query is not bound to the submitted material code.")

    validate_query_artifact_rows(query_payload, slot_id=MATERIAL_IDENTITY_SLOT)
    rows = query_payload.get("rows", [])
    if not rows:
        return MATERIAL_IDENTITY_NOT_FOUND, []

    canonical_names: list[str] = []
    for row in rows:
        row_code = material_identity_row_value(
            row, ("material_code", "sku_code")
        )
        row_name = material_identity_row_value(
            row, ("material_name", "sku_name")
        )
        if row_code is None or row_name is None:
            raise LedgerError(
                "material_identity rows must contain material_code/material_name "
                "or sku_code/sku_name."
            )
        if str(row_code).strip() != submitted_code:
            raise LedgerError(
                "material_identity query returned a different material code: "
                f"{row_code!r}"
            )
        canonical_name = str(row_name).strip()
        if not canonical_name:
            raise LedgerError("material_identity query returned a blank material name.")
        if canonical_name not in canonical_names:
            canonical_names.append(canonical_name)

    normalized_submitted = normalize_material_name(submitted_name)
    if not normalized_submitted:
        raise LedgerError("Submitted material name must not be blank.")
    if any(
        normalize_material_name(canonical_name) == normalized_submitted
        for canonical_name in canonical_names
    ):
        return "matched", canonical_names
    return MATERIAL_IDENTITY_MISMATCH, canonical_names


def record_material_identity_query(
    *,
    ledger: dict[str, Any],
    registry: dict[str, Any],
    artifact_ref: str,
    turn_id: int | None = None,
) -> str:
    """Commit the mandatory identity preflight and stop on an input conflict."""

    if ledger.get("phase") != "investigation":
        raise LedgerError("Material identity may only be checked during investigation.")
    if ledger.get("terminal_error"):
        raise LedgerError("Case attribution already stopped on a terminal input error.")

    target = ledger.get("target", {})
    submitted_code = str(target.get("material") or "").strip()
    submitted_name = str(target.get("material_name") or "").strip()
    if not submitted_code or not submitted_name:
        raise LedgerError(
            "material_identity requires both target.material and target.material_name."
        )
    if MATERIAL_IDENTITY_MECHANISM not in ledger.get("active_mechanisms", []):
        raise LedgerError("material_identity_guard is not active.")

    slot = slots_by_id(ledger).get(MATERIAL_IDENTITY_SLOT)
    if not slot or slot.get("status") != "open":
        raise LedgerError("material_identity evidence slot is not open.")
    if MATERIAL_IDENTITY_ACTION not in active_open_actions(registry, ledger):
        raise LedgerError("verify_material_identity is not the current bounded action.")

    query_payload = query_artifact_payload(artifact_ref)
    if query_payload is None:
        raise LedgerError(
            "material_identity must reference an artifact generated by `caseagent query`."
        )
    for existing_slot in ledger["slots"]:
        existing_payload = query_artifact_payload(
            str(existing_slot.get("artifact_ref") or "")
        )
        if existing_payload is not None and (
            existing_payload["artifact_id"] == query_payload["artifact_id"]
        ):
            raise LedgerError(
                "One query artifact may fill only one evidence slot; "
                f"already used by {existing_slot['slot_id']}."
            )

    outcome, canonical_names = evaluate_material_identity(
        query_payload,
        submitted_code=submitted_code,
        submitted_name=submitted_name,
    )
    matched = outcome == "matched"
    observation = (
        f"物料编码 {submitted_code} 的主数据名称与提交名称一致：{submitted_name}"
        if matched
        else (
            f"物料编码 {submitted_code} 未查到主数据名称"
            if outcome == MATERIAL_IDENTITY_NOT_FOUND
            else (
                f"物料编码 {submitted_code} 的主数据名称为"
                f" {' / '.join(canonical_names)}，提交名称为 {submitted_name}"
            )
        )
    )
    slot.update(
        {
            "status": "confirmed" if matched else "blocked",
            "action_id": MATERIAL_IDENTITY_ACTION,
            "evidence_kind": "object_query",
            "fact_kind": "unknown",
            "artifact_ref": artifact_ref,
            "observation": observation,
            "changed_object": "",
            "before_value": "",
            "after_value": "",
            "turn_id": turn_id,
            "revision": ledger["revision"],
        }
    )
    if not matched:
        message = MATERIAL_IDENTITY_MESSAGES[outcome]
        ledger["conclusion_status"] = "blocked"
        ledger["failure_boundary"] = message
        ledger["terminal_error"] = {
            "code": outcome,
            "message": message,
            "submitted_material_code": submitted_code,
            "submitted_material_name": submitted_name,
            "canonical_material_names": canonical_names,
        }
    ledger["history"].append(
        {
            "event": "verify_material_identity",
            "phase": "investigation",
            "detail": outcome,
            "revision": ledger["revision"],
        }
    )
    return outcome


def activate_mechanisms(
    ledger: dict[str, Any], registry: dict[str, Any], mechanism_ids: list[str]
) -> None:
    if ledger.get("phase") != "investigation":
        raise LedgerError("Mechanisms may only be activated during investigation.")
    known = registry.get("mechanisms", {})
    requested = effective_mechanisms(
        registry, [*ledger.get("active_mechanisms", []), *mechanism_ids]
    )
    for mechanism_id in requested:
        if mechanism_id not in known:
            raise LedgerError(f"Unknown mechanism: {mechanism_id}")
        if mechanism_id in ledger["active_mechanisms"]:
            continue
        ledger["active_mechanisms"].append(mechanism_id)
        existing = slots_by_id(ledger)
        for spec in known[mechanism_id].get("slots", []):
            if spec["slot_id"] not in existing:
                ledger["slots"].append(new_slot(spec, ledger["revision"]))
        ledger["history"].append(
            {
                "event": "activate_mechanism",
                "phase": "investigation",
                "detail": mechanism_id,
                "revision": ledger["revision"],
            }
        )


def root_fact_is_shallow(
    registry: dict[str, Any],
    fact_kind: str,
    observation: str,
    changed_object: str = "",
    before_value: str | None = None,
    after_value: str | None = None,
) -> bool:
    if fact_kind in set(registry.get("shallow_root_fact_kinds", [])) | {"unknown", ""}:
        return True
    if SHALLOW_CHANGED_OBJECT_RE.search(changed_object):
        return True
    if (
        before_value is not None
        and SHALLOW_VALUE_RE.fullmatch(before_value)
    ) or (
        after_value is not None
        and SHALLOW_VALUE_RE.fullmatch(after_value)
    ):
        return True
    # Root and propagation are separate slots.  Change-language such as
    # “从…变为空” cannot turn the downstream empty/zero symptom into a cause.
    return bool(SHALLOW_SIGNAL_RE.search(observation))


def query_artifact_payload(artifact_ref: str) -> dict[str, Any] | None:
    """Return a guarded-query artifact payload, or None for a non-query ref."""

    if not artifact_ref.strip():
        return None
    path = Path(artifact_ref)
    if path.is_symlink() or not path.is_file():
        return None
    try:
        payload = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return None
    if (
        isinstance(payload, dict)
        and payload.get("kind") == "readonly_object_query"
        and str(payload.get("artifact_id") or "").strip()
    ):
        return payload
    return None


def validate_query_artifact_rows(
    query_payload: dict[str, Any], *, slot_id: str
) -> int:
    raw_row_count = query_payload.get("row_count")
    if isinstance(raw_row_count, bool) or not isinstance(raw_row_count, int):
        raise LedgerError("Query evidence has an invalid row_count.")
    rows = query_payload.get("rows")
    if not isinstance(rows, list) or any(not isinstance(row, dict) for row in rows):
        raise LedgerError("Query evidence rows must be an array of objects.")
    if raw_row_count != len(rows):
        raise LedgerError("Query evidence row_count does not match rows.")
    if slot_id != "actual_result" and raw_row_count <= 0:
        raise LedgerError(f"empty query cannot confirm evidence slot: {slot_id}")
    return raw_row_count


def target_issue_date(ledger: dict[str, Any], *, slot_id: str) -> date:
    """Return T, defined as the latest target business date in the ledger."""

    business_dates: list[date] = []
    for value in ledger.get("target", {}).get("business_dates", []):
        text = str(value).strip()
        for date_format in ("%Y%m%d", "%Y-%m-%d"):
            try:
                business_dates.append(datetime.strptime(text, date_format).date())
                break
            except ValueError:
                continue
        else:
            raise LedgerError(
                f"Invalid target business date for {slot_id}: {text or '<blank>'}"
            )
    if not business_dates:
        raise LedgerError(f"Query for {slot_id} requires a target business date.")
    return max(business_dates)


def parse_result_business_date(value: Any) -> date | None:
    """Parse common ODPS day/timestamp representations into a calendar date."""

    text = str(value or "").strip()
    match = re.match(r"^(20\d{2})-?(\d{2})-?(\d{2})", text)
    if match is None:
        return None
    try:
        return date(*(int(part) for part in match.groups()))
    except ValueError:
        return None


def validate_query_result_for_slot(
    query_payload: dict[str, Any],
    *,
    slot_id: str,
    spec: dict[str, Any],
    ledger: dict[str, Any],
) -> None:
    """Enforce registry-declared result-day and evidence-field requirements."""

    raw_offset = spec.get("required_result_business_date_offset_days")
    if raw_offset is None:
        return
    if isinstance(raw_offset, bool) or not isinstance(raw_offset, int):
        raise LedgerError(
            f"Invalid required_result_business_date_offset_days for {slot_id}."
        )
    required_date = target_issue_date(ledger, slot_id=slot_id) + timedelta(
        days=raw_offset
    )
    date_fields = {
        str(value).strip().casefold()
        for value in spec.get("required_result_date_fields", [])
        if str(value).strip()
    }
    if not date_fields:
        raise LedgerError(f"No required_result_date_fields configured for {slot_id}.")

    rows = query_payload.get("rows", [])
    matching_rows: list[dict[str, Any]] = []
    observed_date_field = False
    for row in rows:
        lowered = {str(key).casefold(): value for key, value in row.items()}
        for field in date_fields & set(lowered):
            observed_date_field = True
            if parse_result_business_date(lowered[field]) == required_date:
                matching_rows.append(row)
                break
    if not observed_date_field:
        raise LedgerError(
            f"Query result for {slot_id} must expose one of the date fields: "
            + ", ".join(sorted(date_fields))
        )
    if not matching_rows:
        raise LedgerError(
            f"Query result for {slot_id} must contain the T{raw_offset:+d} evidence row: "
            f"{required_date:%Y%m%d}."
        )

    required_any_fields = {
        str(value).strip().casefold()
        for value in spec.get("required_result_any_fields", [])
        if str(value).strip()
    }
    if required_any_fields and not any(
        required_any_fields & {str(key).casefold() for key in row}
        for row in matching_rows
    ):
        raise LedgerError(
            f"The T{raw_offset:+d} row for {slot_id} must expose recommendation/open-goods "
            "evidence through one of: " + ", ".join(sorted(required_any_fields))
        )

    required_all_fields = {
        str(value).strip().casefold()
        for value in spec.get("required_result_all_fields", [])
        if str(value).strip()
    }
    if required_all_fields and not any(
        required_all_fields
        <= {str(key).casefold() for key in row}
        for row in matching_rows
    ):
        raise LedgerError(
            f"The T{raw_offset:+d} row for {slot_id} must expose all required "
            "fields: " + ", ".join(sorted(required_all_fields))
        )


def validate_query_sql_for_slot(
    sql: str,
    *,
    slot_id: str,
    spec: dict[str, Any],
    ledger: dict[str, Any] | None = None,
) -> None:
    """Enforce registry-declared source tables and business-date windows."""

    without_block_comments = re.sub(r"/\*.*?\*/", " ", str(sql), flags=re.S)
    without_comments = "\n".join(
        line.split("--", 1)[0] for line in without_block_comments.splitlines()
    )
    normalized = re.sub(r"\s+", " ", without_comments).casefold()

    required_tables = [
        str(value).strip().casefold()
        for value in spec.get("required_query_tables", [])
        if str(value).strip()
    ]
    if required_tables and not any(
        re.search(rf"(?<![\w.]){re.escape(table)}(?![\w.])", normalized)
        for table in required_tables
    ):
        raise LedgerError(
            f"Query for {slot_id} must read one of the required tables: "
            + ", ".join(required_tables)
        )

    raw_lookback_days = spec.get("required_business_date_lookback_days")
    if raw_lookback_days is None:
        return
    if isinstance(raw_lookback_days, bool) or not isinstance(raw_lookback_days, int):
        raise LedgerError(
            f"Invalid required_business_date_lookback_days for {slot_id}."
        )
    if raw_lookback_days < 0:
        raise LedgerError(
            f"required_business_date_lookback_days must be non-negative for {slot_id}."
        )
    if ledger is None:
        raise LedgerError(
            f"Query for {slot_id} requires an evidence ledger to validate its date window."
        )

    issue_date = target_issue_date(ledger, slot_id=slot_id)
    required_start = issue_date - timedelta(days=raw_lookback_days)
    where_sql = normalized.split(" where ", 1)[1] if " where " in normalized else ""
    where_sql = where_sql.rsplit(" limit ", 1)[0]
    date_literals: list[date] = []
    for compact, dashed in re.findall(
        r"(?<!\d)(?:(20\d{6})|(20\d{2}-\d{2}-\d{2}))(?!\d)", where_sql
    ):
        literal = compact or dashed
        date_format = "%Y%m%d" if compact else "%Y-%m-%d"
        try:
            date_literals.append(datetime.strptime(literal, date_format).date())
        except ValueError:
            continue

    if (
        not date_literals
        or min(date_literals) > required_start
        or max(date_literals) < issue_date
    ):
        raise LedgerError(
            f"Query for {slot_id} must explicitly cover T-{raw_lookback_days} through T "
            f"in its WHERE date literals: {required_start:%Y%m%d}..{issue_date:%Y%m%d}."
        )


def transitive_dependent_slots(
    registry: dict[str, Any], ledger: dict[str, Any], reset_ids: set[str]
) -> set[str]:
    """Return explicitly reset slots plus registry-declared dependants."""

    expanded = set(reset_ids)
    specs = slot_specs(registry, ledger)
    changed = True
    while changed:
        changed = False
        for slot_id, spec in specs.items():
            dependencies = {str(value) for value in spec.get("depends_on", [])}
            if slot_id not in expanded and dependencies & expanded:
                expanded.add(slot_id)
                changed = True
    return expanded


def regular_artifact_identity(artifact_ref: str, *, label: str) -> tuple[int, int]:
    """Return physical identity for an existing non-symlink artifact."""

    path = Path(artifact_ref)
    if path.is_symlink() or not path.is_file():
        raise LedgerError(f"{label} must reference an existing non-symlink file: {path}")
    stat = path.stat()
    return stat.st_dev, stat.st_ino


def validate_ledger(ledger: dict[str, Any], registry: dict[str, Any]) -> None:
    """Fail closed on malformed or manually weakened ledger state."""

    required_top_level = {
        "version",
        "case_id",
        "route_id",
        "target",
        "phase",
        "revision",
        "active_mechanisms",
        "slots",
        "evidence_archive",
        "hypotheses",
        "phase_artifacts",
        "phase_summaries",
        "allowed_next_actions",
        "stop_blockers",
        "close_allowed",
        "conclusion_status",
        "failure_boundary",
        "terminal_error",
        "history",
    }
    missing_top_level = required_top_level - set(ledger)
    if missing_top_level:
        raise LedgerError(
            "Ledger is missing fields: " + ", ".join(sorted(missing_top_level))
        )
    if ledger.get("phase") not in PHASES:
        raise LedgerError(f"Invalid ledger phase: {ledger.get('phase')!r}")
    revision = ledger.get("revision")
    if not isinstance(revision, int) or isinstance(revision, bool) or revision < 0:
        raise LedgerError("Ledger revision must be a non-negative integer.")

    mechanisms = ledger.get("active_mechanisms")
    if not isinstance(mechanisms, list) or len(mechanisms) != len(set(mechanisms)):
        raise LedgerError("active_mechanisms must be a unique list.")
    unknown_mechanisms = set(mechanisms) - set(registry.get("mechanisms", {}))
    if unknown_mechanisms:
        raise LedgerError(
            "Unknown active mechanism(s): " + ", ".join(sorted(unknown_mechanisms))
        )
    trigger_texts = [str(ledger.get("target", {}).get("symptom") or "")]
    trigger_texts.extend(
        str(slot.get("observation") or "")
        for slot in ledger.get("slots", [])
        if isinstance(slot, dict)
    )
    for slot in ledger.get("slots", []):
        if not isinstance(slot, dict):
            continue
        query_payload = query_artifact_payload(str(slot.get("artifact_ref") or ""))
        if query_payload is not None:
            trigger_texts.append(
                json.dumps(query_payload.get("rows", []), ensure_ascii=False, default=str)
            )
    inferred_mechanisms = {
        mechanism_id
        for text in trigger_texts
        for mechanism_id in matching_mechanisms(registry, text)
    }
    inferred_mechanisms.update(
        matching_route_mechanisms(registry, str(ledger.get("route_id") or ""))
    )
    inferred_mechanisms = set(
        effective_mechanisms(
            registry, [*mechanisms, *sorted(inferred_mechanisms)]
        )
    )
    missing_triggered = inferred_mechanisms - set(mechanisms)
    if missing_triggered:
        raise LedgerError(
            "Triggered mechanism was not activated: "
            + ", ".join(sorted(missing_triggered))
        )

    expected_ids = set(required_slot_ids(registry, ledger))
    slots = ledger.get("slots")
    if not isinstance(slots, list):
        raise LedgerError("Ledger slots must be a list.")
    actual_ids = [str(slot.get("slot_id")) for slot in slots if isinstance(slot, dict)]
    if len(actual_ids) != len(slots) or len(actual_ids) != len(set(actual_ids)):
        raise LedgerError("Ledger slot ids must be present and unique.")
    if set(actual_ids) != expected_ids:
        missing = sorted(expected_ids - set(actual_ids))
        extra = sorted(set(actual_ids) - expected_ids)
        raise LedgerError(f"Ledger slots do not match registry; missing={missing}, extra={extra}")

    allowed_fact_kinds = set(registry.get("root_fact_kinds", []))
    specs = slot_specs(registry, ledger)
    required_slot_fields = {
        "slot_id",
        "label",
        "status",
        "action_id",
        "evidence_kind",
        "fact_kind",
        "artifact_ref",
        "observation",
        "changed_object",
        "before_value",
        "after_value",
        "turn_id",
        "revision",
    }
    object_query_ids: set[str] = set()
    for slot in slots:
        missing_fields = required_slot_fields - set(slot)
        if missing_fields:
            raise LedgerError(
                f"Slot {slot.get('slot_id')} is missing fields: {sorted(missing_fields)}"
            )
        if slot.get("status") not in SLOT_STATUSES:
            raise LedgerError(f"Invalid status for slot {slot['slot_id']}: {slot.get('status')}")
        if slot.get("fact_kind") not in allowed_fact_kinds:
            raise LedgerError(
                f"Invalid fact_kind for slot {slot['slot_id']}: {slot.get('fact_kind')}"
            )
        slot_revision = slot.get("revision")
        if (
            not isinstance(slot_revision, int)
            or isinstance(slot_revision, bool)
            or slot_revision < 0
            or slot_revision > revision
        ):
            raise LedgerError(f"Invalid revision for slot {slot['slot_id']}.")
        if slot.get("status") == "confirmed" and not str(slot.get("artifact_ref") or "").strip():
            raise LedgerError(f"Confirmed slot lacks artifact_ref: {slot['slot_id']}")

        if slot.get("status") != "open":
            action_id = str(slot.get("action_id") or "")
            if action_id not in set(specs[slot["slot_id"]].get("allowed_actions", [])):
                raise LedgerError(
                    f"Slot {slot['slot_id']} uses an action not allowed by the registry."
                )
        if slot.get("status") == "confirmed":
            evidence_kind = str(slot.get("evidence_kind") or "")
            allowed_evidence = set(
                specs[slot["slot_id"]].get("allowed_evidence_kinds", [])
            )
            if evidence_kind not in allowed_evidence:
                raise LedgerError(
                    f"Evidence kind {evidence_kind!r} is not allowed for {slot['slot_id']}."
                )
            if evidence_kind == "phase_audit":
                regular_artifact_identity(
                    str(slot.get("artifact_ref") or ""),
                    label=f"phase_audit evidence for {slot['slot_id']}",
                )

        artifact_ref = str(slot.get("artifact_ref") or "")
        query_payload = query_artifact_payload(artifact_ref)
        if query_payload is not None and slot.get("evidence_kind") != "object_query":
            raise LedgerError(
                f"Query artifact is disguised as {slot.get('evidence_kind')}: {artifact_ref}"
            )
        if slot.get("evidence_kind") == "object_query" and artifact_ref:
            if query_payload is None:
                raise LedgerError(
                    f"object_query evidence is not a guarded query artifact: {artifact_ref}"
                )
            validate_query_artifact_rows(
                query_payload, slot_id=str(slot["slot_id"])
            )
            validate_query_result_for_slot(
                query_payload,
                slot_id=str(slot["slot_id"]),
                spec=specs[str(slot["slot_id"])],
                ledger=ledger,
            )
            validate_query_sql_for_slot(
                str(query_payload.get("sql") or ""),
                slot_id=str(slot["slot_id"]),
                spec=specs[str(slot["slot_id"])],
                ledger=ledger,
            )
            artifact_id = str(query_payload["artifact_id"])
            if artifact_id in object_query_ids:
                raise LedgerError(
                    f"One query artifact is referenced by multiple slots: {artifact_id}"
                )
            object_query_ids.add(artifact_id)

        if slot.get("status") == "confirmed":
            dependencies = {
                str(value) for value in specs[slot["slot_id"]].get("depends_on", [])
            }
            unresolved = sorted(
                dependency
                for dependency in dependencies
                if slots_by_id(ledger).get(dependency, {}).get("status") != "confirmed"
            )
            if unresolved:
                raise LedgerError(
                    f"Confirmed slot {slot['slot_id']} has unresolved dependencies: "
                    + ", ".join(unresolved)
                )

    root_slot = slots_by_id(ledger).get("root_trigger_fact", {})
    if root_slot.get("status") == "confirmed":
        changed_object = str(root_slot.get("changed_object") or "").strip()
        before_value = str(root_slot.get("before_value") or "").strip()
        after_value = str(root_slot.get("after_value") or "").strip()
        if not changed_object or not before_value or not after_value:
            raise LedgerError("Confirmed root_trigger_fact lacks a structured before/after delta.")
        if before_value == after_value:
            raise LedgerError("Confirmed root_trigger_fact before_value equals after_value.")
        if root_fact_is_shallow(
            registry,
            str(root_slot.get("fact_kind") or ""),
            str(root_slot.get("observation") or ""),
            changed_object,
            before_value,
            after_value,
        ):
            raise LedgerError("Confirmed root_trigger_fact is shallow or unknown.")

    artifacts = ledger.get("phase_artifacts")
    summaries = ledger.get("phase_summaries")
    if not isinstance(artifacts, dict) or set(artifacts) != set(PHASE_ARTIFACT_KEYS):
        raise LedgerError("phase_artifacts has invalid keys.")
    if not isinstance(summaries, dict) or set(summaries) != set(PHASE_ARTIFACT_KEYS):
        raise LedgerError("phase_summaries has invalid keys.")
    completed_count = PHASES.index(str(ledger["phase"]))
    for index, phase in enumerate(PHASE_ARTIFACT_KEYS):
        artifact = str(artifacts.get(phase) or "").strip()
        summary = str(summaries.get(phase) or "").strip()
        if index < completed_count and (not artifact or not summary):
            raise LedgerError(f"Completed phase lacks frozen artifact/summary: {phase}")
        if index >= completed_count and (artifact or summary):
            raise LedgerError(f"Future/current phase already has an artifact/summary: {phase}")
    completed_artifacts = [
        str(artifacts[phase]).strip()
        for phase in PHASE_ARTIFACT_KEYS[:completed_count]
        if str(artifacts[phase]).strip()
    ]
    if len(completed_artifacts) != len(set(completed_artifacts)):
        raise LedgerError("Each phase must use a distinct frozen artifact.")
    completed_identities = [
        regular_artifact_identity(artifact, label=f"{phase} phase artifact")
        for phase, artifact in zip(
            PHASE_ARTIFACT_KEYS[:completed_count], completed_artifacts, strict=True
        )
    ]
    if len(completed_identities) != len(set(completed_identities)):
        raise LedgerError("Each phase must use a physically distinct frozen artifact.")

    hypotheses = ledger.get("hypotheses")
    if not isinstance(hypotheses, list):
        raise LedgerError("hypotheses must be a list.")
    candidates: set[str] = set()
    for item in hypotheses:
        if not isinstance(item, dict) or item.get("disposition") not in {
            "selected",
            "refuted",
            "pending",
        }:
            raise LedgerError("Invalid hypothesis record.")
        candidate = str(item.get("candidate") or "").strip()
        normalized = candidate.casefold()
        if not candidate or normalized in candidates:
            raise LedgerError("Hypothesis candidates must be non-empty and unique.")
        candidates.add(normalized)
        if item.get("revision") != revision:
            raise LedgerError("Stale hypothesis from another investigation revision.")

    archive = ledger.get("evidence_archive")
    if not isinstance(archive, list):
        raise LedgerError("evidence_archive must be a list.")
    for item in archive:
        if (
            not isinstance(item, dict)
            or not isinstance(item.get("slot"), dict)
            or not str(item.get("reason") or "").strip()
            or not isinstance(item.get("archived_revision"), int)
            or item["archived_revision"] < 1
            or item["archived_revision"] > revision
        ):
            raise LedgerError("Invalid archived evidence record.")


def record_slot(args: argparse.Namespace, ledger: dict[str, Any], registry: dict[str, Any]) -> None:
    if ledger.get("phase") != "investigation":
        raise LedgerError("Evidence is immutable outside investigation; reopen first.")
    by_id = slots_by_id(ledger)
    if args.slot not in by_id:
        raise LedgerError(f"Unknown or inactive evidence slot: {args.slot}")
    slot = by_id[args.slot]
    if slot.get("status") != "open":
        raise LedgerError(
            f"Evidence slot {args.slot!r} is already {slot.get('status')}; "
            "reopen and explicitly reset it before replacing evidence."
        )
    spec = slot_specs(registry, ledger)[args.slot]
    allowed_actions = {str(item) for item in spec.get("allowed_actions", [])}
    if args.action_id not in allowed_actions:
        raise LedgerError(
            f"Action {args.action_id!r} is not allowed for slot {args.slot!r}; "
            f"allowed: {', '.join(sorted(allowed_actions))}"
        )
    current_actions = active_open_actions(registry, ledger)
    if args.action_id not in current_actions:
        raise LedgerError(
            f"Action {args.action_id!r} is outside the current bounded next actions: "
            + ", ".join(current_actions)
        )
    if not args.observation.strip():
        raise LedgerError("Evidence observation must not be blank.")
    if args.status == "blocked":
        if args.evidence_kind != "failure_boundary" or not args.failure_boundary.strip():
            raise LedgerError(
                "Blocked evidence requires --evidence-kind failure_boundary and "
                "a non-empty --failure-boundary."
            )
    if args.status == "confirmed" and not args.artifact_ref.strip():
        raise LedgerError("Confirmed evidence requires --artifact-ref.")
    if args.status == "confirmed":
        allowed_evidence = set(spec.get("allowed_evidence_kinds", []))
        if args.evidence_kind not in allowed_evidence:
            raise LedgerError(
                f"Evidence kind {args.evidence_kind!r} is not allowed for "
                f"slot {args.slot!r}; allowed: {', '.join(sorted(allowed_evidence))}"
            )
    fact_kind = args.fact_kind or "unknown"
    if args.slot == "root_trigger_fact" and args.status == "confirmed":
        changed_object = args.changed_object.strip()
        before_value = args.before_value.strip()
        after_value = args.after_value.strip()
        if not changed_object or not before_value or not after_value:
            raise LedgerError(
                "Confirmed root_trigger_fact requires --changed-object, "
                "--before-value and --after-value."
            )
        if before_value == after_value:
            raise LedgerError("Root trigger before_value and after_value must differ.")
        if root_fact_is_shallow(
            registry,
            fact_kind,
            args.observation,
            changed_object,
            before_value,
            after_value,
        ):
            raise LedgerError(
                "A shallow result (empty/zero/status/filter/missing/mapping/delay) "
                "cannot confirm root_trigger_fact; trace the upstream changed fact."
            )

    query_payload = query_artifact_payload(args.artifact_ref)
    if query_payload is not None and args.evidence_kind != "object_query":
        raise LedgerError("A guarded query artifact must be recorded as object_query.")
    if args.evidence_kind == "object_query" and args.status == "confirmed":
        if query_payload is None:
            raise LedgerError(
                "object_query evidence must reference an artifact generated by "
                "`caseagent query`."
            )
        validate_query_artifact_rows(query_payload, slot_id=args.slot)
        validate_query_result_for_slot(
            query_payload,
            slot_id=args.slot,
            spec=spec,
            ledger=ledger,
        )
        validate_query_sql_for_slot(
            str(query_payload.get("sql") or ""),
            slot_id=args.slot,
            spec=spec,
            ledger=ledger,
        )

    if args.evidence_kind == "object_query" and query_payload is not None:
        for existing_slot in ledger["slots"]:
            if existing_slot.get("slot_id") == args.slot:
                continue
            existing_payload = query_artifact_payload(
                str(existing_slot.get("artifact_ref") or "")
            )
            if existing_payload is not None and (
                existing_payload["artifact_id"] == query_payload["artifact_id"]
            ):
                raise LedgerError(
                    "One query artifact may fill only one evidence slot; "
                    f"already used by {existing_slot['slot_id']}."
                )

    slot.update(
        {
            "status": args.status,
            "action_id": args.action_id,
            "evidence_kind": args.evidence_kind,
            "fact_kind": fact_kind,
            "artifact_ref": args.artifact_ref,
            "observation": args.observation,
            "changed_object": args.changed_object if args.slot == "root_trigger_fact" else "",
            "before_value": args.before_value if args.slot == "root_trigger_fact" else "",
            "after_value": args.after_value if args.slot == "root_trigger_fact" else "",
            "turn_id": args.turn_id,
            "revision": ledger["revision"],
        }
    )
    if args.failure_boundary:
        ledger["failure_boundary"] = args.failure_boundary
    ledger["history"].append(
        {
            "event": "record_slot",
            "phase": "investigation",
            "detail": f"{args.slot}:{args.status}:{args.action_id}",
            "revision": ledger["revision"],
        }
    )
    trigger_text = args.observation
    if query_payload is not None:
        trigger_text += "\n" + json.dumps(
            query_payload.get("rows", []), ensure_ascii=False, default=str
        )
    triggered = matching_mechanisms(registry, trigger_text)
    if triggered:
        activate_mechanisms(ledger, registry, triggered)


def add_hypothesis(args: argparse.Namespace, ledger: dict[str, Any]) -> None:
    if ledger.get("phase") != "challenge":
        raise LedgerError("Hypotheses may only be audited during challenge phase.")
    candidate = args.candidate.strip()
    if not candidate:
        raise LedgerError("Hypothesis candidate must not be blank.")
    if any(
        str(item.get("candidate") or "").strip().casefold() == candidate.casefold()
        for item in ledger["hypotheses"]
    ):
        raise LedgerError(f"Duplicate hypothesis candidate: {candidate}")
    if args.disposition in {"selected", "refuted"} and not args.evidence_ref.strip():
        raise LedgerError(f"{args.disposition} hypothesis requires --evidence-ref.")
    if args.disposition in {"selected", "refuted"}:
        confirmed_slots = [
            slot for slot in ledger["slots"] if slot.get("status") == "confirmed"
        ]
        valid_refs = {
            str(value)
            for slot in confirmed_slots
            for value in (slot.get("slot_id"), slot.get("artifact_ref"))
            if str(value or "").strip()
        }
        if args.evidence_ref not in valid_refs:
            raise LedgerError(
                "Hypothesis evidence_ref must name a confirmed slot or its artifact_ref."
            )
    if args.disposition == "pending" and not args.gap.strip():
        raise LedgerError("Pending hypothesis requires --gap.")
    ledger["hypotheses"].append(
        {
            "candidate": candidate,
            "disposition": args.disposition,
            "evidence_ref": args.evidence_ref,
            "gap": args.gap,
            "revision": ledger["revision"],
        }
    )
    ledger["history"].append(
        {
            "event": "audit_hypothesis",
            "phase": "challenge",
            "detail": f"{args.disposition}:{args.candidate}",
            "revision": ledger["revision"],
        }
    )


def advance_phase(args: argparse.Namespace, ledger: dict[str, Any], registry: dict[str, Any]) -> None:
    current = str(ledger.get("phase"))
    expected = PHASE_TRANSITIONS.get(current)
    if args.to != expected:
        raise LedgerError(f"Invalid phase transition: {current} -> {args.to}; expected {expected}.")
    if not args.artifact_ref.strip() or not args.summary.strip():
        raise LedgerError("Phase transition requires non-empty --artifact-ref and --summary.")
    artifact_identity = regular_artifact_identity(
        args.artifact_ref, label=f"{current} phase artifact"
    )
    if args.artifact_ref in {
        str(value) for value in ledger.get("phase_artifacts", {}).values() if str(value)
    }:
        raise LedgerError("Each phase requires a distinct frozen artifact_ref.")
    existing_identities = {
        regular_artifact_identity(str(value), label="prior phase artifact")
        for value in ledger.get("phase_artifacts", {}).values()
        if str(value)
    }
    if artifact_identity in existing_identities:
        raise LedgerError("Each phase requires a physically distinct frozen artifact.")

    if current == "investigation":
        by_id = slots_by_id(ledger)
        for slot_id in ("actual_result", "first_abnormal_layer"):
            if by_id.get(slot_id, {}).get("status") not in {"confirmed", "blocked"}:
                raise LedgerError(f"Cannot freeze investigation before {slot_id} is checked or blocked.")
    elif current == "challenge":
        if not ledger["hypotheses"]:
            raise LedgerError(
                "Challenge phase must audit at least one competing or selected hypothesis."
            )
        hypothesis_slot = slots_by_id(ledger)["hypothesis_consistency"]
        pending = [item for item in ledger["hypotheses"] if item["disposition"] == "pending"]
        selected = [item for item in ledger["hypotheses"] if item["disposition"] == "selected"]
        if not pending and not selected:
            raise LedgerError(
                "Challenge phase must retain a selected hypothesis or an explicit pending gap."
            )
        hypothesis_slot.update(
            {
                "status": "blocked" if pending else "confirmed",
                "action_id": "challenge_hypotheses",
                "evidence_kind": "phase_audit",
                "fact_kind": "unknown",
                "artifact_ref": args.artifact_ref,
                "observation": args.summary,
                "changed_object": "",
                "before_value": "",
                "after_value": "",
                "revision": ledger["revision"],
            }
        )
    elif current == "draft":
        if not str(slots_by_id(ledger).get("root_trigger_fact", {}).get("status")) in {
            "confirmed",
            "blocked",
        }:
            raise LedgerError("Draft cannot enter review before root_trigger_fact is confirmed or blocked.")
    elif current == "review":
        if not args.conclusion_status:
            raise LedgerError("review -> output requires --conclusion-status.")
        if args.conclusion_status == "confirmed" and args.failure_boundary.strip():
            raise LedgerError("A confirmed conclusion must not carry a failure boundary.")
        if args.conclusion_status in {"pending", "blocked"} and not args.failure_boundary.strip():
            raise LedgerError(
                "A pending/blocked conclusion requires a non-empty failure boundary."
            )

        # Build and validate a prospective copy.  This keeps the in-memory
        # ledger unchanged when the final gate rejects the transition and,
        # importantly, lets blockers see the review artifact being submitted.
        prospective = copy.deepcopy(ledger)
        prospective["conclusion_status"] = args.conclusion_status
        prospective["failure_boundary"] = args.failure_boundary
        review_slot = slots_by_id(prospective)["review_gate"]
        review_slot.update(
            {
                "status": "confirmed",
                "action_id": "run_review_gate",
                "evidence_kind": "phase_audit",
                "fact_kind": "unknown",
                "artifact_ref": args.artifact_ref,
                "observation": args.summary,
                "changed_object": "",
                "before_value": "",
                "after_value": "",
                "revision": prospective["revision"],
            }
        )
        prospective["phase_artifacts"][current] = args.artifact_ref
        prospective["phase_summaries"][current] = args.summary
        prospective["phase"] = "output"
        blockers = (
            confirmed_blockers(registry, prospective)
            if args.conclusion_status == "confirmed"
            else pending_blockers(registry, prospective)
        )
        if blockers:
            raise LedgerError("Final gate blocked: " + ", ".join(blockers))

        prospective["history"].append(
            {
                "event": "advance_phase",
                "phase": "output",
                "detail": "review->output",
                "revision": prospective["revision"],
            }
        )
        ledger.clear()
        ledger.update(prospective)
        return

    ledger["phase_artifacts"][current] = args.artifact_ref
    ledger["phase_summaries"][current] = args.summary
    ledger["phase"] = args.to
    ledger["history"].append(
        {
            "event": "advance_phase",
            "phase": args.to,
            "detail": f"{current}->{args.to}",
            "revision": ledger["revision"],
        }
    )


def reopen_investigation(
    args: argparse.Namespace,
    ledger: dict[str, Any],
    registry: dict[str, Any] | None = None,
) -> None:
    if ledger.get("phase") not in {"challenge", "draft", "review"}:
        raise LedgerError("Only challenge/draft/review may reopen investigation.")
    if not args.reason.strip():
        raise LedgerError("Reopen requires --reason.")
    previous = str(ledger["phase"])
    by_id = slots_by_id(ledger)
    explicit_reset_ids = set(args.reset_slot)
    if not explicit_reset_ids:
        if previous != "review":
            raise LedgerError(
                "Reopen without --reset-slot is only valid for review -> draft rewrite."
            )
        prospective = copy.deepcopy(ledger)
        prospective["phase"] = "draft"
        prospective["conclusion_status"] = ""
        prospective["failure_boundary"] = ""
        prospective["phase_artifacts"]["draft"] = ""
        prospective["phase_summaries"]["draft"] = ""
        prospective["phase_artifacts"]["review"] = ""
        prospective["phase_summaries"]["review"] = ""
        review_slot = slots_by_id(prospective)["review_gate"]
        if review_slot.get("status") != "open":
            prospective["evidence_archive"].append(
                {
                    "slot": copy.deepcopy(review_slot),
                    "archived_revision": prospective["revision"],
                    "reason": args.reason,
                }
            )
        review_slot.update(
            new_slot(
                {"slot_id": "review_gate", "label": review_slot["label"]},
                prospective["revision"],
            )
        )
        prospective["history"].append(
            {
                "event": "reopen_draft",
                "phase": "draft",
                "detail": f"from review: {args.reason}",
                "revision": prospective["revision"],
            }
        )
        ledger.clear()
        ledger.update(prospective)
        return

    registry = registry or load_registry()
    reset_ids = transitive_dependent_slots(
        registry, ledger, explicit_reset_ids
    ) | {"hypothesis_consistency", "review_gate"}
    unknown = reset_ids - set(by_id)
    if unknown:
        raise LedgerError("Cannot reset unknown/inactive slot(s): " + ", ".join(sorted(unknown)))

    prospective = copy.deepcopy(ledger)
    prospective["revision"] += 1
    prospective["phase"] = "investigation"
    prospective["conclusion_status"] = ""
    prospective["failure_boundary"] = ""
    impacted_evidence_refs = {
        value
        for slot_id in reset_ids
        for value in (
            slot_id,
            str(by_id.get(slot_id, {}).get("artifact_ref") or ""),
        )
        if value
    }
    preserved_hypotheses = [
        copy.deepcopy(item)
        for item in prospective["hypotheses"]
        if str(item.get("evidence_ref") or "") not in impacted_evidence_refs
    ]
    for item in preserved_hypotheses:
        item["revision"] = prospective["revision"]
    invalidated_hypothesis_count = len(prospective["hypotheses"]) - len(
        preserved_hypotheses
    )
    prospective["hypotheses"] = preserved_hypotheses
    for phase in PHASE_ARTIFACT_KEYS:
        prospective["phase_artifacts"][phase] = ""
        prospective["phase_summaries"][phase] = ""
    by_id = slots_by_id(prospective)
    for slot_id in sorted(reset_ids):
        slot = by_id[slot_id]
        if slot.get("status") != "open":
            prospective["evidence_archive"].append(
                {
                    "slot": copy.deepcopy(slot),
                    "archived_revision": prospective["revision"],
                    "reason": args.reason,
                }
            )
        slot.update(
            new_slot(
                {"slot_id": slot_id, "label": slot["label"]}, prospective["revision"]
            )
        )
    prospective["history"].append(
        {
            "event": "reopen_investigation",
            "phase": "investigation",
            "detail": (
                f"from {previous}: {args.reason}; reset="
                + ",".join(sorted(reset_ids))
                + f"; invalidated_hypotheses={invalidated_hypothesis_count}"
            ),
            "revision": prospective["revision"],
        }
    )
    ledger.clear()
    ledger.update(prospective)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Maintain a machine-readable case evidence ledger.")
    parser.add_argument("--registry", default=str(DEFAULT_REGISTRY))
    subparsers = parser.add_subparsers(dest="command", required=True)

    init = subparsers.add_parser("init")
    init.add_argument("--ledger", required=True)
    init.add_argument("--case-id", required=True)
    init.add_argument("--route-id", default="unknown")
    init.add_argument("--business-dates", required=True)
    init.add_argument("--store", required=True)
    init.add_argument("--material", required=True)
    init.add_argument("--material-name", default="")
    init.add_argument("--symptom", required=True)

    activate = subparsers.add_parser("activate")
    activate.add_argument("--ledger", required=True)
    activate.add_argument("--mechanism", action="append", default=[])
    activate.add_argument("--trigger-text", default="")

    record = subparsers.add_parser("record")
    record.add_argument("--ledger", required=True)
    record.add_argument("--slot", required=True)
    record.add_argument("--status", choices=("confirmed", "blocked", "refuted", "not_required"), required=True)
    record.add_argument("--action-id", required=True)
    record.add_argument(
        "--evidence-kind",
        choices=("code", "user_value", "failure_boundary", "phase_audit"),
        required=True,
        help=(
            "Object-query evidence cannot be recorded here; use "
            "`caseagent query` so query execution and slot commit stay atomic."
        ),
    )
    record.add_argument("--fact-kind", default="unknown")
    record.add_argument("--artifact-ref", default="")
    record.add_argument("--observation", required=True)
    record.add_argument("--changed-object", default="")
    record.add_argument("--before-value", default="")
    record.add_argument("--after-value", default="")
    record.add_argument("--turn-id", type=int)
    record.add_argument("--failure-boundary", default="")

    hypothesis = subparsers.add_parser("hypothesis")
    hypothesis.add_argument("--ledger", required=True)
    hypothesis.add_argument("--candidate", required=True)
    hypothesis.add_argument("--disposition", choices=("selected", "refuted", "pending"), required=True)
    hypothesis.add_argument("--evidence-ref", default="")
    hypothesis.add_argument("--gap", default="")

    advance = subparsers.add_parser("advance")
    advance.add_argument("--ledger", required=True)
    advance.add_argument("--to", choices=PHASES, required=True)
    advance.add_argument("--artifact-ref", required=True)
    advance.add_argument("--summary", required=True)
    advance.add_argument("--conclusion-status", choices=("confirmed", "pending", "blocked"))
    advance.add_argument("--failure-boundary", default="")

    reopen = subparsers.add_parser("reopen")
    reopen.add_argument("--ledger", required=True)
    reopen.add_argument("--reason", required=True)
    reopen.add_argument(
        "--reset-slot",
        action="append",
        default=[],
        help="Explicitly archive and reopen a previously filled evidence slot.",
    )

    status = subparsers.add_parser("status")
    status.add_argument("--ledger", required=True)
    status.add_argument("--compact", action="store_true")
    status.add_argument("--full-output", action="store_true")

    check = subparsers.add_parser("check-final")
    check.add_argument("--ledger", required=True)
    check.add_argument("--full-output", action="store_true")
    for command_parser in (init, activate, record, hypothesis, advance, reopen):
        command_parser.add_argument("--full-output", action="store_true")
    return parser


def compact_ledger_output(
    ledger: dict[str, Any], *, errors: list[Any] | None = None
) -> dict[str, Any]:
    """Return only the state an agent needs to choose its next action."""

    if errors is None:
        terminal_error = ledger.get("terminal_error")
        errors = [terminal_error] if terminal_error else []
    return {
        "open_slots": [
            item["slot_id"] for item in ledger["slots"] if item["status"] == "open"
        ],
        "allowed_next_actions": ledger["allowed_next_actions"],
        "errors": errors,
    }


def run_locked(
    args: argparse.Namespace, registry: dict[str, Any], ledger_path: Path
) -> int:
    if args.command == "init":
        if ledger_path.exists():
            raise LedgerError(f"Refusing to overwrite existing ledger: {ledger_path}")
        ledger = init_ledger(args, registry)
        validate_ledger(ledger, registry)
        atomic_write_json(ledger_path, ledger)
    else:
        ledger = read_ledger(ledger_path)
        validate_ledger(ledger, registry)
        # Derived values are never trusted as authorization input.  Recompute
        # them from slots and phase before applying a command.
        refresh_derived(registry, ledger)
        if args.command == "activate":
            mechanism_ids = list(args.mechanism)
            mechanism_ids.extend(matching_mechanisms(registry, args.trigger_text))
            if not mechanism_ids:
                raise LedgerError("No mechanism matched; provide --mechanism or --trigger-text.")
            activate_mechanisms(ledger, registry, list(dict.fromkeys(mechanism_ids)))
        elif args.command == "record":
            if args.evidence_kind == "object_query":
                raise LedgerError(
                    "Direct object_query recording is forbidden; use "
                    "`caseagent query`."
                )
            if args.fact_kind not in registry.get("root_fact_kinds", []):
                raise LedgerError(f"Unknown --fact-kind: {args.fact_kind}")
            record_slot(args, ledger, registry)
        elif args.command == "hypothesis":
            add_hypothesis(args, ledger)
        elif args.command == "advance":
            advance_phase(args, ledger, registry)
        elif args.command == "reopen":
            reopen_investigation(args, ledger, registry)
        elif args.command == "check-final":
            refresh_derived(registry, ledger)
            if not ledger.get("close_allowed"):
                print(
                    json.dumps(
                        compact_ledger_output(
                            ledger,
                            errors=list(ledger["stop_blockers"]),
                        ),
                        ensure_ascii=False,
                    )
                )
                return 3
        elif args.command != "status":
            raise LedgerError(f"Unsupported command: {args.command}")

        refresh_derived(registry, ledger)
        if args.command not in {"status", "check-final"}:
            validate_ledger(ledger, registry)
            atomic_write_json(ledger_path, ledger)

    if getattr(args, "full_output", False):
        print(json.dumps(ledger, ensure_ascii=False, indent=2, sort_keys=True))
    else:
        print(json.dumps(compact_ledger_output(ledger), ensure_ascii=False))
    return 0


def run(args: argparse.Namespace) -> int:
    registry = load_registry(Path(args.registry))
    ledger_path = Path(args.ledger)
    with ledger_lock(ledger_path):
        return run_locked(args, registry, ledger_path)


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return run(args)
    except (LedgerError, OSError, json.JSONDecodeError, KeyError, TypeError) as exc:
        error_payload = {
            "open_slots": [],
            "allowed_next_actions": [],
            "errors": [str(exc)],
        }
        try:
            ledger_path = Path(args.ledger)
            if ledger_path.is_file():
                ledger = read_ledger(ledger_path)
                error_payload = compact_ledger_output(ledger, errors=[str(exc)])
        except (OSError, json.JSONDecodeError, KeyError, TypeError):
            pass
        print(json.dumps(error_payload, ensure_ascii=False), file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
