from __future__ import annotations

import json
from pathlib import Path

from caseagent_eval.codex_case_loop import (
    enforce_host_evidence_gate,
    validate_case_run_for_answer,
    validate_evidence_ledger_for_answer,
)


def manifest(case_id: str, *, final_status: str = "ready_confirmed") -> dict:
    return {
        "version": 2,
        "case_id": case_id,
        "final_status": final_status,
        "analysis": {
            "status": "confirmed",
            "reasons": [{
                "changed_object": "实际订货量",
                "before_value": "10",
                "after_value": "5",
                "causal_chain": "减量导致收货不足"
            }]
        },
        "steps": [
            {
                "step_id": "check_result",
                "required": True,
                "status": "succeeded",
                "attempt_refs": ["attempts/check_result/001-template.json"],
                "diagnostic_refs": [],
            }
        ],
    }


def answer(case_id: str, ref: str, *, status: str = "confirmed") -> dict:
    return {
        "case_id": case_id,
        "status": status,
        "answer": "结论",
        "reasons": [],
        "evidence_refs": [],
        "next_validation": "",
        "failure_boundary": "",
        "evidence_gate": {
            "manifest_ref": ref,
            "final_status": "ready_confirmed",
        },
        "trajectory_turns": [],
    }


def test_v2_gate_accepts_confirmed_only_when_manifest_is_ready(tmp_path: Path):
    path = tmp_path / "answer" / "case_run.json"
    path.parent.mkdir()
    path.write_text(json.dumps(manifest("c1")), encoding="utf-8")
    accepted, gate = enforce_host_evidence_gate(
        answer("c1", "answer/case_run.json"),
        expected_case_id="c1",
        ledger_path=path,
    )
    assert accepted["status"] == "confirmed"
    assert gate["verdict"] == "pass"


def test_v2_gate_downgrades_confirmed_when_query_was_not_attempted(tmp_path: Path):
    value = manifest("c1")
    value["steps"][0]["attempt_refs"] = []
    value["steps"][0]["status"] = "pending"
    path = tmp_path / "answer" / "case_run.json"
    path.parent.mkdir()
    path.write_text(json.dumps(value), encoding="utf-8")
    accepted, gate = enforce_host_evidence_gate(
        answer("c1", "answer/case_run.json"),
        expected_case_id="c1",
        ledger_path=path,
    )
    assert accepted["status"] == "pending"
    assert "required_step_not_attempted:check_result" in gate["blockers"]


def test_v2_empty_result_requires_three_diagnostic_artifacts():
    value = manifest("c1", final_status="ready_pending")
    value["steps"][0].update(
        status="empty_confirmed",
        diagnostic_refs=["partition.json", "store.json"],
    )
    blockers = validate_case_run_for_answer(
        value, expected_case_id="c1", answer_status="pending"
    )
    assert "empty_step_not_diagnosed:check_result" in blockers


def test_v1_ledger_remains_readable():
    fixture = (
        Path(__file__).resolve().parents[3]
        / "src/caseagent/attribution/resources/evidence_mechanisms.json"
    )
    assert fixture.is_file()
    # The validator remains compatible with persisted version-1 ledgers.
    blockers = validate_evidence_ledger_for_answer(
        {"version": 1, "case_id": "old", "phase": "investigation", "slots": []},
        expected_case_id="old",
        answer_status="pending",
    )
    assert isinstance(blockers, list)
