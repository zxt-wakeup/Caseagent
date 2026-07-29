#!/usr/bin/env python3
"""Export and validate phase-isolated context packets for attribution sessions.

The evidence ledger remains the source of truth.  A packet is a deterministic,
read-only projection of that ledger for exactly one phase.  It intentionally
omits phase summaries, history and future/current phase artifacts so a fresh
model session cannot inherit a draft or review conclusion through incidental
context.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import tempfile
from pathlib import Path
from typing import Any


PHASES = ("investigation", "challenge", "draft", "review", "output")
PRIOR_PHASES = {
    "investigation": (),
    "challenge": ("investigation",),
    "draft": ("investigation", "challenge"),
    "review": ("investigation", "challenge", "draft"),
    "output": ("investigation", "challenge", "draft", "review"),
}
PRIVATE_SLOT_VISIBILITY = {
    "investigation": frozenset({"hypothesis_consistency", "review_gate"}),
    "challenge": frozenset({"hypothesis_consistency", "review_gate"}),
    "draft": frozenset({"review_gate"}),
    "review": frozenset({"review_gate"}),
    "output": frozenset(),
}
PHASE_TASKS = {
    "investigation": {
        "objective": "只调查对象事实与代码传导，每次动作只填一个证据槽。",
        "constraints": [
            "不得形成或输出最终归因结论",
            "只能从 allowed_actions 选择下一步",
            "查询结果必须回填机器证据台账，不能改写本上下文包",
        ],
    },
    "challenge": {
        "objective": "只扮演反方，逐项选择、反证或保留竞争假设。",
        "constraints": [
            "不得新增或改写调查事实",
            "不得读取草稿、审核结论或后续阶段摘要",
            "证据不足的竞争解释必须保留为 pending 并写明缺口",
        ],
    },
    "draft": {
        "objective": "只用冻结事实与已审核假设组装候选结论。",
        "constraints": [
            "不得补查数据或创造新事实",
            "不得删除仍为 pending 的竞争假设",
            "证据未闭合时只能草拟待确认结论",
        ],
    },
    "review": {
        "objective": "只做独立反向审核，寻找证据缺口和未排除解释。",
        "constraints": [
            "不得补造调查证据",
            "发现缺口必须要求 reopen_investigation",
            "不得把首次异常、空值、0 或状态文案当作根因",
        ],
    },
    "output": {
        "objective": "只根据已通过的审核结果组织对外表达。",
        "constraints": [
            "不得加入台账外的新事实",
            "close_allowed 为 false 时禁止输出确认结论",
        ],
    },
}
SAFE_SLOT_FIELDS = (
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
    "revision",
)


class PhaseContextError(ValueError):
    """Raised when a ledger or packet violates phase isolation."""


def read_json_object(path: Path, label: str) -> dict[str, Any]:
    if not path.is_file():
        raise PhaseContextError(f"{label} does not exist: {path}")
    payload = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(payload, dict):
        raise PhaseContextError(f"{label} must contain a JSON object: {path}")
    return payload


def canonical_digest(payload: dict[str, Any]) -> str:
    encoded = json.dumps(
        payload,
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def atomic_write_json(path: Path, payload: dict[str, Any]) -> None:
    if path.exists():
        raise PhaseContextError(f"Refusing to overwrite existing context packet: {path}")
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


def validate_ledger_phase(ledger: dict[str, Any], requested_phase: str) -> None:
    if ledger.get("version") != 1:
        raise PhaseContextError("Unsupported evidence ledger version.")
    ledger_phase = str(ledger.get("phase") or "")
    if requested_phase not in PHASES:
        raise PhaseContextError(f"Unknown requested phase: {requested_phase}")
    if ledger_phase != requested_phase:
        raise PhaseContextError(
            f"Requested phase {requested_phase!r} does not match ledger phase {ledger_phase!r}."
        )
    if not str(ledger.get("case_id") or "").strip():
        raise PhaseContextError("Ledger case_id is required.")
    if not isinstance(ledger.get("target"), dict):
        raise PhaseContextError("Ledger target must be an object.")
    revision = ledger.get("revision")
    if not isinstance(revision, int) or revision < 0:
        raise PhaseContextError("Ledger revision must be a non-negative integer.")
    if not isinstance(ledger.get("slots"), list):
        raise PhaseContextError("Ledger slots must be an array.")
    if not isinstance(ledger.get("hypotheses"), list):
        raise PhaseContextError("Ledger hypotheses must be an array.")
    if not isinstance(ledger.get("history"), list):
        raise PhaseContextError("Ledger history must be an array.")
    if not isinstance(ledger.get("allowed_next_actions"), list):
        raise PhaseContextError("Ledger allowed_next_actions must be an array.")

    seen_slots: set[str] = set()
    for slot in ledger["slots"]:
        if not isinstance(slot, dict) or not str(slot.get("slot_id") or "").strip():
            raise PhaseContextError("Every ledger slot must be an object with slot_id.")
        slot_id = str(slot["slot_id"])
        if slot_id in seen_slots:
            raise PhaseContextError(f"Duplicate evidence slot: {slot_id}")
        seen_slots.add(slot_id)
        slot_revision = slot.get("revision")
        if not isinstance(slot_revision, int) or not 0 <= slot_revision <= revision:
            raise PhaseContextError(f"Invalid revision for evidence slot: {slot_id}")

    artifacts = ledger.get("phase_artifacts")
    summaries = ledger.get("phase_summaries")
    if not isinstance(artifacts, dict) or not isinstance(summaries, dict):
        raise PhaseContextError("Ledger phase artifacts and summaries must be objects.")
    for prior_phase in PRIOR_PHASES[requested_phase]:
        if not str(artifacts.get(prior_phase) or "").strip():
            raise PhaseContextError(
                f"Prior phase artifact is missing for {prior_phase!r}."
            )

    current_index = PHASES.index(requested_phase)
    for future_phase in PHASES[current_index + 1 :]:
        if future_phase == "output":
            continue
        if str(artifacts.get(future_phase) or "").strip():
            raise PhaseContextError(
                f"Future phase artifact must be empty while in {requested_phase!r}: "
                f"{future_phase!r}."
            )
        if str(summaries.get(future_phase) or "").strip():
            raise PhaseContextError(
                f"Future phase summary must be empty while in {requested_phase!r}: "
                f"{future_phase!r}."
            )


def current_revision_hypotheses(ledger: dict[str, Any]) -> list[dict[str, Any]]:
    hypotheses = ledger["hypotheses"]
    revision = ledger["revision"]
    isolated: list[dict[str, Any]] = []
    for hypothesis in hypotheses:
        if not isinstance(hypothesis, dict):
            raise PhaseContextError("Every hypothesis must be a JSON object.")
        hypothesis_revision = hypothesis.get("revision")
        if not isinstance(hypothesis_revision, int) or not 0 <= hypothesis_revision <= revision:
            raise PhaseContextError("Every hypothesis must have a valid revision.")
        if hypothesis_revision == revision:
            isolated.append(
                {
                    "candidate": str(hypothesis.get("candidate") or ""),
                    "disposition": str(hypothesis.get("disposition") or ""),
                    "evidence_ref": str(hypothesis.get("evidence_ref") or ""),
                    "gap": str(hypothesis.get("gap") or ""),
                    "revision": hypothesis_revision,
                }
            )
    return isolated


def visible_slot_snapshot(
    ledger: dict[str, Any], phase: str
) -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[dict[str, str]]]:
    hidden_slot_ids = PRIVATE_SLOT_VISIBILITY[phase]
    confirmed: list[dict[str, Any]] = []
    boundaries: list[dict[str, Any]] = []
    open_slots: list[dict[str, str]] = []
    for slot in ledger["slots"]:
        if slot["slot_id"] in hidden_slot_ids:
            continue
        safe_slot = {field: slot.get(field) for field in SAFE_SLOT_FIELDS}
        status = slot.get("status")
        if status == "confirmed":
            confirmed.append(safe_slot)
        elif status == "open":
            open_slots.append(
                {"slot_id": str(slot["slot_id"]), "label": str(slot.get("label") or "")}
            )
        else:
            boundaries.append(safe_slot)
    return confirmed, boundaries, open_slots


def build_phase_packet(ledger: dict[str, Any], requested_phase: str) -> dict[str, Any]:
    validate_ledger_phase(ledger, requested_phase)
    confirmed, boundaries, open_slots = visible_slot_snapshot(ledger, requested_phase)
    ledger_digest = canonical_digest(ledger)
    packet_seed = {
        "case_id": ledger["case_id"],
        "ledger_digest": ledger_digest,
        "ledger_revision": ledger["revision"],
        "phase": requested_phase,
    }
    task = PHASE_TASKS[requested_phase]
    packet: dict[str, Any] = {
        "version": 1,
        "packet_type": "case_attribution_phase_context",
        "packet_id": canonical_digest(packet_seed),
        "ledger_digest": ledger_digest,
        "ledger_revision": ledger["revision"],
        "case_id": ledger["case_id"],
        "route_id": str(ledger.get("route_id") or "unknown"),
        "phase": requested_phase,
        "target": ledger["target"],
        "active_mechanisms": list(ledger.get("active_mechanisms") or []),
        "immutable_facts": confirmed,
        "evidence_boundaries": boundaries,
        "open_evidence_slots": open_slots,
        "prior_phase_artifacts": {
            phase: str(ledger["phase_artifacts"][phase])
            for phase in PRIOR_PHASES[requested_phase]
        },
        "current_task": {
            "objective": task["objective"],
            "constraints": list(task["constraints"]),
            "allowed_actions": list(ledger["allowed_next_actions"]),
        },
    }

    if requested_phase in {"challenge", "draft", "review", "output"}:
        packet["audited_hypotheses"] = current_revision_hypotheses(ledger)
    if requested_phase == "output":
        packet["final_gate"] = {
            "conclusion_status": str(ledger.get("conclusion_status") or ""),
            "failure_boundary": str(ledger.get("failure_boundary") or ""),
            "close_allowed": bool(ledger.get("close_allowed")),
            "stop_blockers": list(ledger.get("stop_blockers") or []),
        }
    return packet


def validate_packet(
    packet: dict[str, Any], ledger: dict[str, Any], requested_phase: str
) -> None:
    expected = build_phase_packet(ledger, requested_phase)
    if packet == expected:
        return
    unexpected_keys = sorted(set(packet) - set(expected))
    missing_keys = sorted(set(expected) - set(packet))
    changed_keys = sorted(
        key
        for key in set(expected) & set(packet)
        if packet.get(key) != expected.get(key)
    )
    details = []
    if unexpected_keys:
        details.append("unexpected=" + ",".join(unexpected_keys))
    if missing_keys:
        details.append("missing=" + ",".join(missing_keys))
    if changed_keys:
        details.append("changed=" + ",".join(changed_keys))
    raise PhaseContextError(
        "Context packet is stale, modified or contains unauthorized phase data"
        + (": " + "; ".join(details) if details else ".")
    )


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Export or validate a phase-isolated attribution context packet."
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    export = subparsers.add_parser("export")
    export.add_argument("--ledger", required=True)
    export.add_argument("--phase", choices=PHASES, required=True)
    export.add_argument("--output")

    validate = subparsers.add_parser("validate")
    validate.add_argument("--ledger", required=True)
    validate.add_argument("--phase", choices=PHASES, required=True)
    validate.add_argument("--packet", required=True)
    return parser


def run(args: argparse.Namespace) -> int:
    ledger = read_json_object(Path(args.ledger), "Evidence ledger")
    if args.command == "export":
        packet = build_phase_packet(ledger, args.phase)
        if args.output:
            atomic_write_json(Path(args.output), packet)
        print(json.dumps(packet, ensure_ascii=False, indent=2, sort_keys=True))
        return 0

    packet = read_json_object(Path(args.packet), "Context packet")
    validate_packet(packet, ledger, args.phase)
    print(
        json.dumps(
            {
                "valid": True,
                "case_id": ledger["case_id"],
                "phase": args.phase,
                "packet_id": packet["packet_id"],
            },
            ensure_ascii=False,
        )
    )
    return 0


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    try:
        return run(args)
    except (PhaseContextError, OSError, json.JSONDecodeError) as exc:
        print(f"Phase context rejected: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
