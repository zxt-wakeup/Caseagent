import asyncio
import json
import sys
from dataclasses import asdict
from pathlib import Path

import pytest



import caseagent_eval.codex_case_loop as loop  # noqa: E402


def make_case(case_id: str = "case-1") -> loop.BenchmarkCase:
    return loop.BenchmarkCase(
        case_id=case_id,
        case_prompt=f"why did {case_id} fail?",
        gold_answer=f"gold answer for {case_id}",
        tags=("supply-chain",),
    )


def make_run(
    tmp_path: Path,
    *,
    final_text: str,
    role: str,
    command: tuple[str, ...] = ("codex",),
) -> loop.CodexRun:
    return loop.CodexRun(
        command=command,
        returncode=0,
        final_text=final_text,
        events_path=str(tmp_path / f"{role}.events.jsonl"),
        stderr_path=str(tmp_path / f"{role}.stderr.log"),
        final_path=str(tmp_path / f"{role}.final.json"),
        elapsed_seconds=0.1,
        role=role,
        isolation="process",
    )


def collection_payload(case_id: str, *, version: int, failed: bool) -> dict:
    return {
        "case_id": case_id,
        "row_number": version,
        "answer": {
            "case_id": case_id,
            "row_number": version,
            "answer_version": version,
        },
        "failure_card": (
            {
                "case_id": case_id,
                "row_number": version,
                "failure_version": version,
            }
            if failed
            else None
        ),
        "improvement": {
            "case_id": case_id,
            "row_number": version,
            "improvement_version": version,
        },
    }


def test_upsert_jsonl_replaces_and_collapses_duplicate_keys(tmp_path):
    path = tmp_path / "rows.jsonl"
    path.write_text(
        "\n".join(
            json.dumps(row)
            for row in (
                {"case_id": "case-1", "value": "oldest"},
                {"case_id": "case-2", "value": "keep"},
                {"case_id": "case-1", "value": "duplicate"},
            )
        )
        + "\n",
        encoding="utf-8",
    )

    loop.upsert_jsonl(path, {"case_id": "case-1", "value": "latest"})

    assert loop.read_jsonl(path) == [
        {"case_id": "case-1", "value": "latest"},
        {"case_id": "case-2", "value": "keep"},
    ]


def test_persist_collection_upserts_shared_rows_and_removes_stale_failure(tmp_path):
    loop.persist_case_collection_payload(
        tmp_path, collection_payload("case-1", version=1, failed=True)
    )
    loop.persist_case_collection_payload(
        tmp_path, collection_payload("case-1", version=2, failed=False)
    )

    answers = loop.read_jsonl(tmp_path / "answers.jsonl")
    improvements = loop.read_jsonl(tmp_path / "improvements.jsonl")
    failures = loop.read_jsonl(tmp_path / "failure_cards.jsonl")
    assert len(answers) == len(improvements) == 1
    assert answers[0]["answer_version"] == 2
    assert improvements[0]["improvement_version"] == 2
    assert failures == []


def test_terminal_case_result_is_reused_only_with_matching_fingerprint(tmp_path):
    case = make_case()
    record = loop.CaseRecord(row_number=3, case=case)
    case_dir = tmp_path / "003_case-1"
    case_dir.mkdir()
    marker = {
        "case_id": case.case_id,
        "row_number": record.row_number,
        "case_fingerprint": loop.benchmark_case_fingerprint(
            case, record.row_number
        ),
        "terminal": True,
        "outcome": {
            "passed": True,
            "optimized_by_change": False,
            "last_run_status": "passed",
            "initial_evaluation_passed": True,
            "improvement_applied": False,
            "replay_passed": False,
        },
        "collection_payload": collection_payload(
            case.case_id, version=3, failed=False
        ),
    }
    loop.write_json(case_dir / "case_result.json", marker)

    restored = loop.load_completed_clustered_outcome(record, tmp_path)

    assert restored is not None
    assert restored.passed is True
    assert restored.last_run_status == "passed"
    assert restored.collection_payload["case_id"] == case.case_id

    marker["case_fingerprint"] = "stale-fingerprint"
    loop.write_json(case_dir / "case_result.json", marker)
    assert loop.load_completed_clustered_outcome(record, tmp_path) is None


def test_legacy_complete_case_artifacts_rebuild_terminal_marker(tmp_path):
    case = make_case()
    record = loop.CaseRecord(row_number=4, case=case)
    case_dir = tmp_path / "004_case-1"
    case_dir.mkdir()
    loop.write_json(case_dir / "case.json", loop.public_case_payload(case))
    loop.write_json(
        case_dir / "before_evaluation.json",
        {
            "answer_payload": {"case_id": case.case_id},
            "evaluation_payload": {
                "case_id": case.case_id,
                "status": "pass",
            },
        },
    )
    loop.write_json(
        case_dir / "optimization_audit.json",
        {
            "case_id": case.case_id,
            "status": "passed",
            "passed": True,
        },
    )

    restored = loop.load_completed_clustered_outcome(record, tmp_path)

    assert restored is not None
    assert restored.passed is True
    marker = json.loads((case_dir / "case_result.json").read_text("utf-8"))
    assert marker["terminal"] is True
    assert marker["legacy_migrated"] is True
    assert marker["case_fingerprint"] == loop.benchmark_case_fingerprint(
        case, record.row_number
    )


def test_resume_answer_checkpoint_runs_only_evaluation(tmp_path, monkeypatch):
    case = make_case()
    case_dir = tmp_path / "case"
    case_dir.mkdir()
    answer_payload = {
        "case_id": case.case_id,
        "status": "complete",
        "answer": "saved answer",
        "reasons": [],
        "evidence_refs": [],
    }
    saved_answer_run = make_run(
        tmp_path,
        final_text=json.dumps(answer_payload),
        role="a_answer",
        command=("saved-answer",),
    )
    loop.write_json(
        case_dir / "answer_checkpoint.json",
        {
            "checkpoint_version": 1,
            "case_id": case.case_id,
            "case_fingerprint": loop.benchmark_case_fingerprint(case, 0),
            "answer_run": asdict(saved_answer_run),
            "answer_payload": answer_payload,
            "local_eval": {"passed": False},
            "answer_trace_summary": {"turn_count": 2},
        },
    )
    roles: list[str] = []

    async def fake_run_codex_exec(**kwargs):
        roles.append(kwargs["role"])
        evaluation_payload = {
            "case_id": case.case_id,
            "status": "needs_improvement",
            "score": 0.8,
        }
        return make_run(
            tmp_path,
            final_text=json.dumps(evaluation_payload),
            role=kwargs["role"],
        )

    monkeypatch.setattr(loop, "run_codex_exec", fake_run_codex_exec)

    cycle = asyncio.run(
        loop.run_answer_evaluation_cycle(
            case=case,
            case_dir=case_dir,
            stem_prefix="",
            timeout_seconds=10,
            answer_model="answer-model",
            answer_reasoning_effort="high",
            evaluation_model="evaluation-model",
            evaluation_reasoning_effort="high",
            reuse_completed_answer=True,
        )
    )

    assert roles == ["b_evaluation"]
    assert cycle.answer_run.command == ("saved-answer",)
    assert cycle.answer_payload["answer"] == "saved answer"
    assert cycle.evaluation_payload["status"] == "needs_improvement"


def test_clustered_collection_enforces_bounded_case_concurrency(
    tmp_path, monkeypatch
):
    records = [
        loop.CaseRecord(row_number=index, case=make_case(f"case-{index}"))
        for index in range(1, 7)
    ]
    active = 0
    peak = 0
    completed: dict[str, loop.CaseRunOutcome] = {}

    async def fake_run_case_collect_failure(*, case, index, **_kwargs):
        nonlocal active, peak
        active += 1
        peak = max(peak, active)
        try:
            await asyncio.sleep(0.01)
        finally:
            active -= 1
        payload = collection_payload(case.case_id, version=index, failed=False)
        outcome = loop.CaseRunOutcome(
            passed=True,
            optimized_by_change=False,
            last_run_status="passed",
            accepted_optimization_delta=0,
            initial_evaluation_passed=True,
            improvement_applied=False,
            replay_passed=False,
            collection_payload=payload,
        )
        completed[case.case_id] = outcome
        return outcome

    def fake_load_completed(record, _output_dir):
        return completed.get(record.case.case_id)

    monkeypatch.setattr(
        loop, "run_case_collect_failure", fake_run_case_collect_failure
    )
    monkeypatch.setattr(loop, "load_completed_clustered_outcome", fake_load_completed)
    monkeypatch.setattr(loop, "persist_case_collection_payload", lambda *_args: None)
    monkeypatch.setattr(loop, "mark_case_run_status", lambda *_args, **_kwargs: None)
    monkeypatch.setattr(loop, "sort_case_collection_jsonls", lambda *_args: None)
    args = loop.build_parser().parse_args(
        [
            "--csv",
            str(tmp_path / "cases.csv"),
            "--case-concurrency",
            "2",
            "--isolation",
            "process",
        ]
    )

    asyncio.run(
        loop.run_clustered_case_collection(
            records=records,
            output_dir=tmp_path,
            args=args,
            scoring_rubric={"rubric_version": "test"},
            runner_config=loop.RunnerConfig(),
            probe_records=[],
        )
    )

    assert peak == 2
    assert set(completed) == {record.case.case_id for record in records}


def test_parser_exposes_resume_and_case_concurrency():
    args = loop.build_parser().parse_args(
        [
            "--csv",
            "cases.csv",
            "--run-id",
            "resume-run",
            "--resume",
            "--case-concurrency",
            "3",
        ]
    )

    assert args.resume is True
    assert args.run_id == "resume-run"
    assert args.case_concurrency == 3

    default_args = loop.build_parser().parse_args(["--csv", "cases.csv"])
    assert default_args.case_concurrency == 4


@pytest.mark.parametrize(
    ("extra_args", "message"),
    [
        (["--case-concurrency", "0"], "必须大于等于 1"),
        (["--case-concurrency", "5"], "不能大于 4"),
        (["--resume"], "必须同时提供显式 --run-id"),
    ],
)
def test_invalid_resume_and_concurrency_settings_fail_before_io(
    tmp_path, extra_args, message
):
    args = loop.build_parser().parse_args(
        ["--csv", str(tmp_path / "missing.csv"), *extra_args]
    )

    with pytest.raises(SystemExit, match=message):
        asyncio.run(loop.run_sequential(args))


def test_existing_run_id_without_resume_is_rejected_before_rubric(
    tmp_path, monkeypatch
):
    output_dir = tmp_path / "results"
    run_dir = output_dir / "existing-run"
    run_dir.mkdir(parents=True)
    (run_dir / "partial.txt").write_text("partial", encoding="utf-8")
    rubric_called = False

    async def fail_if_rubric_runs(**_kwargs):
        nonlocal rubric_called
        rubric_called = True
        raise AssertionError("rubric must not run for a conflicting run id")

    monkeypatch.setattr(loop, "run_scoring_rubric", fail_if_rubric_runs)
    args = loop.build_parser().parse_args(
        [
            "--csv",
            str(tmp_path / "missing.csv"),
            "--run-id",
            "existing-run",
            "--output-dir",
            str(output_dir),
            "--isolation",
            "process",
        ]
    )

    with pytest.raises(SystemExit, match="如需续跑请显式使用 --resume"):
        asyncio.run(loop.run_sequential(args))

    assert rubric_called is False


def test_resume_reuses_saved_rubric_without_running_rubric_worker(
    tmp_path, monkeypatch
):
    csv_path = tmp_path / "cases.csv"
    csv_path.write_text(
        "case_id,case_prompt,gold_answer\n"
        "case-1,why did it fail?,because upstream was empty\n",
        encoding="utf-8",
    )
    output_root = tmp_path / "results"
    run_dir = output_root / "resume-run"
    run_dir.mkdir(parents=True)
    args = loop.build_parser().parse_args(
        [
            "--csv",
            str(csv_path),
            "--run-id",
            "resume-run",
            "--resume",
            "--output-dir",
            str(output_root),
            "--isolation",
            "process",
            "--limit",
            "1",
        ]
    )
    resolved_baseline = "resolved-baseline"
    prior_config = {
        "csv": str(csv_path),
        "limit": 1,
        "apply_changes": args.apply,
        "improvement_mode": args.improvement_mode,
        "cluster_min_cases": args.cluster_min_cases,
        "cluster_min_cross_tag_cases": args.cluster_min_cross_tag_cases,
        "baseline_commit": resolved_baseline,
        "ab_repeats": args.ab_repeats,
        "ab_efficiency_max_ratio": args.ab_efficiency_max_ratio,
        "ab_holdout_max_regression_ratio": args.ab_holdout_max_regression_ratio,
        "max_efficiency_refinement_rounds": args.max_efficiency_refinement_rounds,
        "model": args.model,
        "answer_reasoning_effort": args.answer_reasoning_effort,
        "evaluation_model": args.evaluation_model,
        "evaluation_reasoning_effort": args.evaluation_reasoning_effort,
        "improvement_model": args.improvement_model,
        "improvement_reasoning_effort": args.improvement_reasoning_effort,
        "isolation": args.isolation,
    }
    loop.write_json(run_dir / "run_config.json", prior_config)
    saved_rubric = {"rubric_version": "saved-v1", "dimensions": []}
    loop.write_json(
        run_dir / "scoring_rubric.artifact.json",
        {"rubric_payload": saved_rubric},
    )
    loop.write_json(
        run_dir / "run_state.json",
        {"phase": "collecting", "run_id": "resume-run"},
    )
    observed_rubrics: list[dict] = []

    async def fail_if_rubric_runs(**_kwargs):
        raise AssertionError("resume must not invoke the rubric worker")

    async def fake_collection(**kwargs):
        observed_rubrics.append(kwargs["scoring_rubric"])

    async def fake_interventions(**kwargs):
        observed_rubrics.append(kwargs["scoring_rubric"])
        return loop.ClusteredInterventionOutcome(
            accepted_count=0,
            attempted_count=0,
            result_path=str(run_dir / "clustered_interventions.json"),
        )

    monkeypatch.setattr(loop, "resolve_git_commit", lambda _value: resolved_baseline)
    monkeypatch.setattr(loop, "run_scoring_rubric", fail_if_rubric_runs)
    monkeypatch.setattr(loop, "run_clustered_case_collection", fake_collection)
    monkeypatch.setattr(loop, "run_clustered_interventions", fake_interventions)
    monkeypatch.setattr(loop, "mark_cluster_cases_accepted", lambda *_a, **_k: None)
    monkeypatch.setattr(loop, "write_loop_summary", lambda **_kwargs: None)

    result = asyncio.run(loop.run_sequential(args))

    assert result == run_dir
    assert observed_rubrics == [saved_rubric, saved_rubric]
    state = json.loads((run_dir / "run_state.json").read_text("utf-8"))
    assert state["phase"] == "complete"
