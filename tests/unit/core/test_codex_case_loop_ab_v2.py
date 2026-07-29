import asyncio
import csv
import json
import sys
from pathlib import Path

import pytest



import caseagent_eval.codex_case_loop as loop  # noqa: E402


def successful_cycle(case: loop.BenchmarkCase, case_dir: Path, stem: str) -> loop.AnswerEvaluationCycle:
    answer_run = loop.CodexRun(
        command=("codex",),
        returncode=0,
        final_text='{"status":"pending"}',
        events_path=str(case_dir / f"{stem}_answer.events.jsonl"),
        stderr_path=str(case_dir / f"{stem}_answer.stderr.log"),
        final_path=str(case_dir / f"{stem}_answer.final.json"),
        elapsed_seconds=1.0,
    )
    evaluation_run = loop.CodexRun(
        command=("codex",),
        returncode=0,
        final_text='{"status":"pass"}',
        events_path=str(case_dir / f"{stem}_evaluation.events.jsonl"),
        stderr_path=str(case_dir / f"{stem}_evaluation.stderr.log"),
        final_path=str(case_dir / f"{stem}_evaluation.final.json"),
        elapsed_seconds=0.5,
    )
    return loop.AnswerEvaluationCycle(
        answer_run=answer_run,
        answer_payload={
            "case_id": case.case_id,
            "status": "pending",
            "answer": "待确认",
            "trajectory_turns": [],
            "evidence_refs": [],
        },
        local_eval={},
        evaluation_run=evaluation_run,
        evaluation_payload={
            "case_id": case.case_id,
            "status": "pass",
            "score": 0.95,
            "turn_gains": [],
            "turn_gain_metrics": {
                "information_gain_density": 0.0,
                "negative_turn_rate": 0.0,
                "first_key_evidence_turn": None,
                "first_mechanism_evidence_turn": 1,
                "first_wrong_commitment_turn": None,
                "evidence_slot_coverage": {},
            },
        },
        answer_trace_summary={
            "usage": {
                "input_tokens": 100,
                "output_tokens": 20,
                "reasoning_output_tokens": 10,
            }
        },
    )


def test_run_ab_sample_variants_share_neutral_evaluator_and_judge(
    monkeypatch,
    tmp_path,
):
    case = loop.BenchmarkCase("case-1", "为什么异常", "标准答案")
    baseline_workspace = tmp_path / "baseline"
    candidate_workspace = tmp_path / "candidate"
    neutral_workspace = tmp_path / "neutral"
    cycle_calls = []
    judge_calls = []

    async def fake_cycle(**kwargs):
        cycle_calls.append(
            {
                "stem": kwargs["stem_prefix"],
                "answer_workspace": kwargs["answer_workspace"],
                "evaluation_workspace": kwargs["evaluation_workspace"],
            }
        )
        return successful_cycle(kwargs["case"], kwargs["case_dir"], kwargs["stem_prefix"])

    async def fake_judge(**kwargs):
        variant = "baseline" if "baseline" in kwargs["stem"] else "candidate"
        judge_calls.append(
            {
                "variant": variant,
                "workspace": kwargs["workspace"],
                "workspace_read_only": kwargs["workspace_read_only"],
            }
        )
        return loop.CodexRun(
            command=("codex",),
            returncode=0,
            final_text=json.dumps(
                {
                    "case_id": case.case_id,
                    "variant": variant,
                    "repeat_index": 1,
                    "status": "pass",
                    "score": 0.95,
                    "confirmed_correct": True,
                    "core_evidence_coverage": True,
                    "no_new_hardcode": True,
                    "rationale": "neutral judge",
                }
            ),
            events_path=str(tmp_path / f"{variant}.judge.events.jsonl"),
            stderr_path=str(tmp_path / f"{variant}.judge.stderr.log"),
            final_path=str(tmp_path / f"{variant}.judge.final.json"),
        )

    monkeypatch.setattr(loop, "run_answer_evaluation_cycle", fake_cycle)
    monkeypatch.setattr(loop, "run_codex_exec", fake_judge)

    async def scenario():
        samples = []
        for variant, answer_workspace in (
            ("baseline", baseline_workspace),
            ("candidate", candidate_workspace),
        ):
            samples.append(
                await loop.run_ab_sample(
                    case=case,
                    case_role="representative",
                    variant=variant,
                    repeat_index=1,
                    sample_dir=tmp_path / "samples" / variant,
                    timeout_seconds=1,
                    answer_model="answer-model",
                    answer_reasoning_effort="medium",
                    evaluation_model="evaluation-model",
                    evaluation_reasoning_effort="medium",
                    judge_model="judge-model",
                    judge_reasoning_effort="medium",
                    scoring_rubric=None,
                    runner_config=loop.RunnerConfig(isolation="process"),
                    answer_workspace=answer_workspace,
                    neutral_judge_workspace=neutral_workspace,
                )
            )
        return samples

    samples = asyncio.run(scenario())

    assert [call["answer_workspace"] for call in cycle_calls] == [
        baseline_workspace,
        candidate_workspace,
    ]
    assert {call["evaluation_workspace"] for call in cycle_calls} == {
        neutral_workspace
    }
    assert {call["workspace"] for call in judge_calls} == {neutral_workspace}
    assert all(call["workspace_read_only"] for call in judge_calls)
    assert [sample["variant"] for sample in samples] == ["baseline", "candidate"]
    assert all(sample["judge_succeeded"] for sample in samples)


def test_run_regression_suite_separates_candidate_answer_and_neutral_evaluation(
    monkeypatch,
    tmp_path,
):
    candidate_workspace = tmp_path / "candidate"
    neutral_workspace = tmp_path / "neutral"
    records = [
        loop.CaseRecord(
            row_number=1,
            case=loop.BenchmarkCase("reg-1", "回归问题一", "答案一"),
        ),
        loop.CaseRecord(
            row_number=2,
            case=loop.BenchmarkCase("reg-2", "回归问题二", "答案二"),
        ),
    ]
    calls = []

    async def fake_cycle(**kwargs):
        calls.append(kwargs)
        return successful_cycle(kwargs["case"], kwargs["case_dir"], kwargs["stem_prefix"])

    monkeypatch.setattr(loop, "run_answer_evaluation_cycle", fake_cycle)

    result = asyncio.run(
        loop.run_regression_suite(
            records=records,
            checkpoint="candidate-before-apply",
            output_dir=tmp_path / "run",
            timeout_seconds=1,
            answer_model="answer-model",
            answer_reasoning_effort="medium",
            evaluation_model="evaluation-model",
            evaluation_reasoning_effort="medium",
            runner_config=loop.RunnerConfig(isolation="process"),
            answer_workspace=candidate_workspace,
            evaluation_workspace=neutral_workspace,
        )
    )

    assert result.passed
    assert len(calls) == 2
    assert all(call["answer_workspace"] == candidate_workspace for call in calls)
    assert all(call["evaluation_workspace"] == neutral_workspace for call in calls)
    assert all(call["stem_prefix"] == "regression" for call in calls)
    payload = json.loads(Path(result.result_path).read_text(encoding="utf-8"))
    assert payload["passed"] is True
    assert [item["case_id"] for item in payload["cases"]] == ["reg-1", "reg-2"]


def test_parallel_docker_regression_is_bounded_and_clones_case_workspaces(
    monkeypatch,
    tmp_path,
):
    candidate_workspace = tmp_path / "candidate"
    neutral_workspace = tmp_path / "neutral"
    (candidate_workspace / "skills").mkdir(parents=True)
    (candidate_workspace / "skills" / "policy.md").write_text(
        "candidate policy\n",
        encoding="utf-8",
    )
    (neutral_workspace / "skills").mkdir(parents=True)
    (neutral_workspace / "skills" / "judge.md").write_text(
        "neutral policy\n",
        encoding="utf-8",
    )
    records = [
        loop.CaseRecord(
            row_number=index,
            case=loop.BenchmarkCase(
                f"reg-{index}",
                f"回归问题 {index}",
                f"答案 {index}",
            ),
        )
        for index in range(1, 7)
    ]
    active = 0
    peak = 0
    answer_workspaces = []
    evaluation_workspaces = []

    async def fake_cycle(**kwargs):
        nonlocal active, peak
        answer_copy = kwargs["answer_workspace"]
        evaluation_copy = kwargs["evaluation_workspace"]
        assert (answer_copy / "skills" / "policy.md").is_file()
        assert (evaluation_copy / "skills" / "judge.md").is_file()
        answer_workspaces.append(answer_copy)
        evaluation_workspaces.append(evaluation_copy)
        active += 1
        peak = max(peak, active)
        try:
            await asyncio.sleep(0.01)
        finally:
            active -= 1
        return successful_cycle(
            kwargs["case"],
            kwargs["case_dir"],
            kwargs["stem_prefix"],
        )

    monkeypatch.setattr(loop, "run_answer_evaluation_cycle", fake_cycle)
    result = asyncio.run(
        loop.run_regression_suite(
            records=records,
            checkpoint="parallel-regression",
            output_dir=tmp_path / "run",
            timeout_seconds=1,
            answer_model="answer-model",
            answer_reasoning_effort="high",
            evaluation_model="evaluation-model",
            evaluation_reasoning_effort="high",
            runner_config=loop.RunnerConfig(
                isolation="docker",
                docker_workspace_root=tmp_path / "docker-workspaces",
            ),
            answer_workspace=candidate_workspace,
            evaluation_workspace=neutral_workspace,
            case_concurrency=4,
        )
    )

    payload = json.loads(Path(result.result_path).read_text(encoding="utf-8"))
    assert result.passed
    assert peak == 4
    assert len(set(answer_workspaces)) == len(records)
    assert len(set(evaluation_workspaces)) == len(records)
    assert [case["case_id"] for case in payload["cases"]] == [
        f"reg-{index}" for index in range(1, 7)
    ]
    assert all(not workspace.exists() for workspace in answer_workspaces)
    assert all(not workspace.exists() for workspace in evaluation_workspaces)


def test_clone_preserves_policy_state_until_candidate_policy_changes(tmp_path):
    baseline = tmp_path / "baseline"
    candidate = tmp_path / "candidate"
    trace_skill = baseline / "skills" / "case-attribution" / "SKILL.md"
    trace_skill.parent.mkdir(parents=True)
    trace_skill.write_text("baseline gate\n", encoding="utf-8")
    readme = baseline / "README.md"
    readme.write_text("baseline harness\n", encoding="utf-8")

    baseline_state = loop.policy_state_id(baseline)
    cloned = loop.clone_prepared_workspace(baseline, candidate)

    assert cloned == candidate
    assert loop.policy_state_id(candidate) == baseline_state
    (candidate / "README.md").write_text("candidate harness noise\n", encoding="utf-8")
    assert loop.policy_state_id(candidate) == baseline_state
    (candidate / "skills" / "case-attribution" / "SKILL.md").write_text(
        "candidate gate\n",
        encoding="utf-8",
    )
    assert loop.policy_state_id(candidate) != baseline_state
    assert trace_skill.read_text(encoding="utf-8") == "baseline gate\n"


def test_mark_cluster_cases_accepted_is_atomic_and_preserves_other_rows(tmp_path):
    csv_path = tmp_path / "cases.csv"
    with csv_path.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(
            handle,
            fieldnames=["case_id", "passed", "last_run_status"],
        )
        writer.writeheader()
        writer.writerows(
            [
                {"case_id": "c1", "passed": "true", "last_run_status": "passed"},
                {
                    "case_id": "c2",
                    "passed": "true",
                    "last_run_status": "untouched",
                },
                {
                    "case_id": "c3",
                    "passed": "",
                    "last_run_status": "failure_collected",
                },
            ]
        )

    original = csv_path.read_bytes()
    with pytest.raises(ValueError, match="CSV 行不存在"):
        loop.mark_cluster_cases_accepted(csv_path, {1, 4})
    assert csv_path.read_bytes() == original

    loop.mark_cluster_cases_accepted(csv_path, {1, 3})

    with csv_path.open("r", encoding="utf-8-sig", newline="") as handle:
        rows = list(csv.DictReader(handle))
    for index in (0, 2):
        assert rows[index]["optimized"] == "true"
        assert rows[index]["optimized_by_change"] == "true"
        assert rows[index]["passed"] == ""
        assert rows[index]["manual_optimization_required"] == ""
        assert rows[index]["last_run_status"] == "intervention_accepted"
    assert rows[1]["case_id"] == "c2"
    assert rows[1]["passed"] == "true"
    assert rows[1]["last_run_status"] == "untouched"
    assert rows[1]["optimized"] == ""
    assert rows[1]["optimized_by_change"] == ""
    assert not csv_path.with_suffix(".csv.tmp").exists()


def test_cluster_regression_runs_before_candidate_is_applied(monkeypatch, tmp_path):
    representative = loop.BenchmarkCase("rep", "代表问题", "代表答案")
    holdout = loop.BenchmarkCase("hold", "留出问题", "留出答案")
    regression_case = loop.BenchmarkCase("reg", "回归问题", "回归答案")
    records = [
        loop.CaseRecord(1, representative),
        loop.CaseRecord(2, holdout),
    ]
    cluster = {
        "cluster_id": "cluster-1",
        "cluster_key": "source_fact_exists_but_window_not_checked",
        "failure_mechanism_key": "source_fact_exists_but_window_not_checked",
        "failure_mechanism": "窗口证据未闭合",
        "aggregation_layer": "supply_chain_domain",
        "eligible_for_intervention": True,
        "representative_cases": [{"case_id": "rep"}],
        "holdout_cases": [{"case_id": "hold"}],
        "cards": [
            {
                "case_id": "rep",
                "tags": ["inventory"],
                "business_tag": "inventory",
                "missing_evidence_slots": ["calculation_window_checked"],
                "turn_gains": [],
                "do_not_learn": [],
            },
            {
                "case_id": "hold",
                "tags": ["order"],
                "business_tag": "order",
                "missing_evidence_slots": ["calculation_window_checked"],
                "turn_gains": [],
                "do_not_learn": [],
            },
        ],
        "cluster_report": {
            "common_failed_turn_type": "hypothesis_update_turn",
            "common_missing_evidence_slots": ["calculation_window_checked"],
        },
    }
    events = []
    workspace_states = {}
    repo_state = {"value": "parent-policy"}
    neutral_workspace_seen = {"path": None}

    monkeypatch.setattr(loop, "resolve_git_commit", lambda _value: "fixed-commit")
    monkeypatch.setattr(loop, "load_normalized_failure_cards", lambda _output: [])
    monkeypatch.setattr(loop, "cluster_failure_cards", lambda *_args, **_kwargs: [cluster])
    monkeypatch.setattr(
        loop,
        "build_cluster_dossier",
        lambda _cluster: {
            "dossier_version": 1,
            "complete": True,
            "cluster_id": "cluster-1",
            "cluster_key": cluster["cluster_key"],
            "representative_case_ids": ["rep"],
            "representative_cards": [],
        },
    )
    monkeypatch.setattr(
        loop,
        "capture_git_snapshot",
        lambda **_kwargs: loop.GitSnapshot(dirty_files=(), digests={}),
    )
    monkeypatch.setattr(loop, "capture_file_bytes", lambda *_args, **_kwargs: {})
    monkeypatch.setattr(
        loop,
        "allowed_improvement_existing_files",
        lambda **_kwargs: [],
    )
    monkeypatch.setattr(loop, "capture_text_files", lambda *_args, **_kwargs: {})

    def fake_prepare_fixed(workspace, **_kwargs):
        workspace.mkdir(parents=True, exist_ok=True)
        neutral_workspace_seen["path"] = workspace
        return workspace

    def fake_prepare_policy(workspace, **_kwargs):
        workspace.mkdir(parents=True, exist_ok=True)
        workspace_states[str(workspace)] = "parent-policy"
        return workspace

    def fake_clone(source, target):
        target.mkdir(parents=True, exist_ok=True)
        workspace_states[str(target)] = workspace_states[str(source)]
        return target

    def fake_policy_state_id(root):
        if Path(root) == loop.REPO_ROOT:
            return repo_state["value"]
        return workspace_states[str(root)]

    monkeypatch.setattr(loop, "prepare_fixed_baseline_workspace", fake_prepare_fixed)
    monkeypatch.setattr(loop, "prepare_docker_workspace", fake_prepare_policy)
    monkeypatch.setattr(loop, "clone_prepared_workspace", fake_clone)
    monkeypatch.setattr(loop, "policy_state_id", fake_policy_state_id)

    async def fake_improvement(**kwargs):
        workspace_states[str(kwargs["workspace"])] = "candidate-policy"
        return loop.CodexRun(
            command=("codex",),
            returncode=0,
            final_text=json.dumps(
                {
                    "status": "changed",
                    "changed_files": ["skills/case-attribution/SKILL.md"],
                    "cluster_key": cluster["cluster_key"],
                    "deposit_target": "review_gate",
                    "why_this_target": "闭合窗口证据",
                    "target_turn_type": "hypothesis_update_turn",
                    "mechanism_change": "补齐窗口证据后再确认",
                    "expected_metric_changes": {},
                    "risk_controls": [],
                },
                ensure_ascii=False,
            ),
            events_path=str(tmp_path / "improvement.events.jsonl"),
            stderr_path=str(tmp_path / "improvement.stderr.log"),
            final_path=str(tmp_path / "improvement.final.json"),
        )

    change_audit = loop.ImprovementChangeAudit(
        reported_changed_files=("skills/case-attribution/SKILL.md",),
        actual_changed_files=("skills/case-attribution/SKILL.md",),
        allowed_changed_files=("skills/case-attribution/SKILL.md",),
        forbidden_changed_files=(),
        unreported_changed_files=(),
        reported_missing_files=(),
        git_dirty_files_after=(),
    )
    monkeypatch.setattr(loop, "run_codex_exec", fake_improvement)
    monkeypatch.setattr(
        loop,
        "audit_workspace_changes",
        lambda *_args, **_kwargs: change_audit,
    )
    monkeypatch.setattr(
        loop,
        "write_patch_from_snapshot",
        lambda path, *_args, **_kwargs: path.write_text(
            "+窗口证据门禁\n",
            encoding="utf-8",
        ),
    )

    async def fake_ab(**kwargs):
        assert kwargs["baseline_policy_state_id"] == "parent-policy"
        assert kwargs["candidate_policy_state_id"] == "candidate-policy"
        return {
            "passed": True,
            "summary": {
                "quality_non_inferior": True,
                "efficiency_improved": True,
                "representative_efficiency_improved": True,
                "holdout_efficiency_not_regressed": True,
            },
            "candidate_samples": [],
        }

    async def fake_regression(**kwargs):
        events.append("regression")
        assert repo_state["value"] == "parent-policy"
        assert workspace_states[str(kwargs["answer_workspace"])] == "candidate-policy"
        assert kwargs["evaluation_workspace"] == neutral_workspace_seen["path"]
        return loop.RegressionResult(True, str(tmp_path / "regression.final.json"))

    def fake_apply(workspace, changed_files, **_kwargs):
        events.append("apply")
        assert events == ["regression", "apply"]
        assert workspace_states[str(workspace)] == "candidate-policy"
        repo_state["value"] = "candidate-policy"
        return tuple(changed_files)

    monkeypatch.setattr(loop, "run_intervention_ab_evaluation", fake_ab)
    monkeypatch.setattr(loop, "run_regression_suite", fake_regression)
    monkeypatch.setattr(loop, "apply_workspace_changes", fake_apply)
    monkeypatch.setattr(
        loop,
        "append_unique_high_ig_turn_pool_records",
        lambda *_args, **_kwargs: 0,
    )

    outcome = asyncio.run(
        loop.run_clustered_interventions(
            records=records,
            regression_records=[loop.CaseRecord(3, regression_case)],
            output_dir=tmp_path / "run",
            apply_changes=True,
            timeout_seconds=1,
            answer_model="answer-model",
            answer_reasoning_effort="medium",
            evaluation_model="evaluation-model",
            evaluation_reasoning_effort="medium",
            improvement_model="improvement-model",
            improvement_reasoning_effort="medium",
            runner_config=loop.RunnerConfig(
                isolation="process",
                docker_workspace_root=tmp_path / "workspaces",
            ),
            max_efficiency_refinement_rounds=0,
        )
    )

    assert events == ["regression", "apply"]
    assert outcome.accepted_count == 1
    assert outcome.applied_files == ("skills/case-attribution/SKILL.md",)
