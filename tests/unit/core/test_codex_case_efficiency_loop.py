from __future__ import annotations

import asyncio
import csv
import hashlib
import json
import sys
from pathlib import Path

import pytest


import caseagent_eval.codex_case_efficiency_loop as speed
from caseagent_eval.codex_case_efficiency_loop import (
    DEFAULT_AB_REPEATS,
    DEFAULT_BASELINE_REPEATS,
    apply_planner_run_gate,
    build_efficiency_dossier,
    build_parser,
    correctness_decision,
    split_records_for_holdout,
    strict_speed_gate,
    validate_efficiency_plan,
)
from caseagent_eval.codex_case_loop import (
    AnswerEvaluationCycle,
    BenchmarkCase,
    CaseRecord,
    CodexRun,
    validate_structured_output_schema,
)


def codex_run(*, returncode: int = 0, elapsed: float = 12.0) -> CodexRun:
    return CodexRun(
        command=("codex",),
        returncode=returncode,
        final_text="{}",
        events_path="answer.events.jsonl",
        stderr_path="answer.stderr.log",
        final_path="answer.final.json",
        elapsed_seconds=elapsed,
    )


def correct_cycle(case_id: str, *, evaluator_status: str = "needs_improvement") -> AnswerEvaluationCycle:
    answer_payload = {
        "case_id": case_id,
        "status": "confirmed",
        "trajectory_turns": [
            {
                "turn_id": 1,
                "turn_type": "object_value_turn",
                "evidence_gap_before": "缺对象值",
                "actions": [
                    {
                        "action_type": "sql_query",
                        "artifact_ref": "runtime/query/1",
                        "observation_ref": "runtime/query/1#row1",
                        "description": "受限查数",
                    }
                ],
                "observation": "对象值已核验",
                "evidence_state_after": "actual_result_checked",
                "decision_after": "继续定位首次异常层",
            }
        ],
    }
    evaluation_payload = {
        "case_id": case_id,
        "status": evaluator_status,
        "gap_type": "path_efficiency" if evaluator_status != "pass" else "other",
        "score": 0.91,
        "path_efficiency": {
            "status": "wasteful_should_optimize",
            "should_optimize_for_efficiency": True,
        },
        "turn_gains": [
            {
                "turn_id": 1,
                "turn_type": "object_value_turn",
                "gain_label": "positive_gain",
                "gain_score": 2,
                "filled_evidence_slots": ["actual_result_checked"],
                "invalidated_hypotheses": [],
                "new_hypotheses": [],
            }
        ],
        "turn_gain_metrics": {"evidence_slot_coverage": {}},
    }
    return AnswerEvaluationCycle(
        answer_run=codex_run(),
        answer_payload=answer_payload,
        local_eval={"missing_terms": [], "missing_files": []},
        evaluation_run=codex_run(),
        evaluation_payload=evaluation_payload,
        answer_trace_summary={"readonly_query_count": 1, "command_kinds": {"readonly_query": 1}},
    )


def judge_payload(case_id: str, *, status: str = "pass") -> dict[str, object]:
    return {
        "case_id": case_id,
        "variant": "baseline",
        "repeat_index": 1,
        "status": status,
        "score": 0.93,
        "confirmed_correct": True,
        "evidence_coverage_sufficient": True,
        "unsupported_claims": [],
    }


def test_correct_but_wasteful_case_enters_certified_pool() -> None:
    case = BenchmarkCase("C1", "为什么推荐量异常", "标准原因")
    result = correctness_decision(
        case=case,
        cycle=correct_cycle(case.case_id),
        judge_run=codex_run(),
        judge_payload=judge_payload(case.case_id),
        scoring_rubric={"pass_threshold": 0.82},
        repeat_index=1,
    )

    assert result["certified_correct"] is True
    assert result["checks"]["evaluator_quality_vote"] is True


def test_fast_but_wrong_case_is_rejected_by_independent_judge() -> None:
    case = BenchmarkCase("C2", "为什么库存异常", "标准原因")
    result = correctness_decision(
        case=case,
        cycle=correct_cycle(case.case_id, evaluator_status="pass"),
        judge_run=codex_run(elapsed=1.0),
        judge_payload=judge_payload(case.case_id, status="needs_improvement"),
        scoring_rubric={"pass_threshold": 0.82},
        repeat_index=1,
    )

    assert result["certified_correct"] is False
    assert "judge_quality_vote" in result["blockers"]


def test_unsupported_wasted_turn_is_not_learned_as_real_efficiency_signal() -> None:
    case = BenchmarkCase("C3", "为什么绕路", "标准原因")
    cycle = correct_cycle(case.case_id)
    cycle.answer_payload["trajectory_turns"][0]["actions"] = []
    cycle.answer_payload["trajectory_turns"][0]["observation"] = ""
    cycle.answer_trace_summary.clear()
    cycle.evaluation_payload["turn_gains"][0]["gain_label"] = "wasted_gain"
    cycle.evaluation_payload["turn_gains"][0]["gain_score"] = -1

    result = correctness_decision(
        case=case,
        cycle=cycle,
        judge_run=codex_run(),
        judge_payload=judge_payload(case.case_id),
        scoring_rubric={"pass_threshold": 0.82},
        repeat_index=1,
    )

    assert result["certified_correct"] is False
    assert "turns_supported" in result["blockers"]


def test_split_is_deterministic_and_keeps_prompt_family_together() -> None:
    records = [
        CaseRecord(1, BenchmarkCase("C1", "门店 1001 在 2026-01-02 推荐量为 0", "A")),
        CaseRecord(2, BenchmarkCase("C2", "门店 9008 在 2026-07-03 推荐量为 0", "B")),
        CaseRecord(3, BenchmarkCase("C3", "物料 777 的在途为什么没到", "C")),
        CaseRecord(4, BenchmarkCase("C4", "盘点任务为什么未生成", "D")),
    ]

    first = split_records_for_holdout(records, holdout_ratio=0.25, seed="seed")
    second = split_records_for_holdout(records, holdout_ratio=0.25, seed="seed")

    assert first == second
    assert first["assignments"]["C1"] == first["assignments"]["C2"]
    assert first["learning_case_ids"]
    assert first["holdout_case_ids"]


def test_split_redacts_alphanumeric_object_codes_next_to_chinese() -> None:
    records = [
        CaseRecord(1, BenchmarkCase("C1", "门店A1001物料SKU_9008推荐量为零", "A")),
        CaseRecord(2, BenchmarkCase("C2", "门店B7002物料SKU_3006推荐量为零", "B")),
        CaseRecord(3, BenchmarkCase("C3", "盘点任务未生成", "C")),
    ]

    split = split_records_for_holdout(records, holdout_ratio=0.34, seed="seed")

    assert split["assignments"]["C1"] == split["assignments"]["C2"]


def test_split_keeps_near_duplicate_nonidentical_templates_together() -> None:
    records = [
        CaseRecord(
            1,
            BenchmarkCase(
                "C1",
                (
                    "发生日期为2026-06-21，门店名称为深圳一店，"
                    "物料编码为4019138，问题分类为过期，备注为过量过期，"
                    "物料分类为果蔬，开货单位为包，金额为4.24"
                ),
                "A",
            ),
        ),
        CaseRecord(
            2,
            BenchmarkCase(
                "C2",
                (
                    "发生日期为2026-06-22，门店名称为北京二店，"
                    "称重照片为IMG_20260622.jpg，物料编码为1700606，"
                    "问题分类为过期，备注为空，物料分类为保鲜，"
                    "开货单位为公斤，金额为21.52"
                ),
                "B",
            ),
        ),
        CaseRecord(3, BenchmarkCase("C3", "盘点任务为什么未生成", "C")),
    ]

    assert speed.normalized_case_signature(records[0].case) != (
        speed.normalized_case_signature(records[1].case)
    )
    split = split_records_for_holdout(
        records,
        holdout_ratio=0.34,
        seed="seed",
        similarity_threshold=0.72,
    )

    assert split["assignments"]["C1"] == split["assignments"]["C2"]
    assert split["cross_partition_near_duplicates"] == []


def dossier_for_plan() -> dict[str, object]:
    return {
        "cases": [
            {
                "case_id": case_id,
                "route_signature": "route-a" if case_id != "C3" else "route-b",
                "samples": [
                    {
                        "repeat_index": 1,
                        "trajectory_turns": [{"turn_id": 1}],
                        "turn_gains": [
                            {"turn_id": 1, "gain_label": "wasted_gain"}
                        ],
                        "trace_profile": {},
                    }
                ],
            }
            for case_id in ("C1", "C2", "C3")
        ]
    }


def valid_plan() -> dict[str, object]:
    return {
        "status": "ready",
        "summary": "存在跨场景的宽搜索绕路",
        "analyzed_case_ids": ["C1", "C2", "C3"],
        "selected_optimization_key": "broad_search_before_route",
        "selection_reason": "三条正确轨迹均先做了宽搜索",
        "optimization_points": [
            {
                "optimization_key": "broad_search_before_route",
                "title": "先收敛异常表",
                "common_waste_pattern": "明确异常表后仍全仓搜索",
                "target_turn_type": "route_turn",
                "supporting_case_ids": ["C1", "C2", "C3"],
                "supporting_turn_refs": [
                    {
                        "case_id": case_id,
                        "repeat_index": 1,
                        "turn_ids": [1],
                        "waste_signal": "重复搜索",
                    }
                    for case_id in ("C1", "C2", "C3")
                ],
                "proposed_rule": "有明确异常表时先读产出逻辑",
                "correctness_invariants": ["保留对象值和代码机制核验"],
                "safe_stop_condition": "因果链已闭合并通过 review",
                "fallback_condition": "目标表不明确时回退 router",
                "target_files": ["skills/case-attribution/SKILL.md"],
                "expected_savings": [],
                "anti_overfit_guard": "不包含表名、门店、物料或日期",
                "confidence": "high",
            }
        ],
        "holdout_policy": "holdout 未暴露，仅在候选完成后验证",
    }


def test_plan_requires_multi_case_supported_turns() -> None:
    accepted = validate_efficiency_plan(
        valid_plan(), dossier=dossier_for_plan(), minimum_support=3
    )
    assert accepted["ready"] is True
    assert accepted["selected_point"]["optimization_key"] == "broad_search_before_route"

    broken = valid_plan()
    broken["optimization_points"][0]["supporting_turn_refs"] = [
        {
            "case_id": "C1",
            "repeat_index": 1,
            "turn_ids": [99],
            "waste_signal": "不存在的 turn",
        }
    ]
    rejected = validate_efficiency_plan(
        broken, dossier=dossier_for_plan(), minimum_support=3
    )
    assert rejected["ready"] is False
    assert rejected["rejected_points"]


def test_nonzero_planner_exit_fails_closed_even_with_valid_json() -> None:
    validated = validate_efficiency_plan(
        valid_plan(), dossier=dossier_for_plan(), minimum_support=3
    )

    gated = apply_planner_run_gate(validated, codex_run(returncode=1))

    assert validated["ready"] is True
    assert gated["ready"] is False
    assert gated["planner_succeeded"] is False


def test_dossier_contains_no_prompt_gold_or_holdout() -> None:
    card = {
        "case_id": "C1",
        "tags": ["supply_chain"],
        "route_signature": "sig",
        "certified_repeat_count": 2,
        "has_efficiency_signal": True,
        "samples": [
            {
                "repeat_index": 1,
                "answer_status": "confirmed",
                "trajectory_turns": [{"turn_id": 1}],
                "efficiency": {"elapsed_seconds": 10},
            }
        ],
    }
    dossier = build_efficiency_dossier([card])

    assert "gold_answer" not in dossier["cases"][0]
    assert "case_prompt" not in dossier["cases"][0]
    assert "gold_answer" not in dossier["cases"][0]["samples"][0]
    assert "case_prompt" not in dossier["cases"][0]["samples"][0]
    assert "holdout" not in dossier["case_ids"]
    assert dossier["privacy_contract"]["contains_holdout_cases"] is False


def ab_effect(*, elapsed_improved: bool = True, candidate_score: float = 0.92) -> dict[str, object]:
    def turn(turn_id: int) -> dict[str, object]:
        return {
            "turn_id": turn_id,
            "turn_type": "route_turn",
            "evidence_gap_before": "缺路由",
            "actions": [
                {
                    "action_type": "file_search",
                    "artifact_ref": f"knowledge/index#{turn_id}",
                    "observation_ref": f"knowledge/index#{turn_id}",
                    "description": "读取路由",
                }
            ],
            "observation": "已收敛模块",
            "evidence_state_after": "route_checked",
            "decision_after": "继续",
        }

    def gain(turn_id: int, label: str) -> dict[str, object]:
        return {
            "turn_id": turn_id,
            "turn_type": "route_turn",
            "gain_label": label,
            "gain_score": -1 if label == "wasted_gain" else 2,
            "filled_evidence_slots": [],
            "invalidated_hypotheses": [],
            "new_hypotheses": [],
        }

    baseline_sample = {
        "case_id": "C1",
        "case_role": "representative",
        "variant": "baseline",
        "repeat_index": 1,
        "answer_status": "confirmed",
        "answer_succeeded": True,
        "evaluation_succeeded": True,
        "judge_succeeded": True,
        "turn_gains": [gain(1, "wasted_gain"), gain(2, "positive_gain")],
        "trajectory_turns": [turn(1), turn(2)],
        "answer_payload": {
            "case_id": "C1",
            "status": "confirmed",
            "trajectory_turns": [turn(1), turn(2)],
            "evidence_refs": [],
        },
        "evaluation_payload": {
            "case_id": "C1",
            "status": "pass",
            "gap_type": "other",
            "score": 0.92,
            "turn_gains": [gain(1, "wasted_gain"), gain(2, "positive_gain")],
        },
        "judge_payload": {
            "case_id": "C1",
            "variant": "baseline",
            "repeat_index": 1,
            "status": "pass",
            "score": 0.92,
            "confirmed_correct": True,
            "evidence_coverage_sufficient": True,
            "unsupported_claims": [],
        },
        "unsupported_positive_gain_turns": [],
        "answer_trace_summary": {},
        "efficiency": {
            "elapsed_seconds": 100,
            "reasoning_tokens": 1000,
            "command_count": 10,
            "failed_command_count": 1,
            "repeated_command_count": 2,
            "long_output_command_count": 1,
            "readonly_query_count": 4,
        },
    }
    candidate_sample = {
        "case_id": "C1",
        "case_role": "representative",
        "variant": "candidate",
        "repeat_index": 1,
        "answer_status": "confirmed",
        "answer_succeeded": True,
        "evaluation_succeeded": True,
        "judge_succeeded": True,
        "turn_gains": [gain(1, "positive_gain")],
        "trajectory_turns": [turn(1)],
        "answer_payload": {
            "case_id": "C1",
            "status": "confirmed",
            "trajectory_turns": [turn(1)],
            "evidence_refs": [],
        },
        "evaluation_payload": {
            "case_id": "C1",
            "status": "pass",
            "gap_type": "other",
            "score": candidate_score,
            "turn_gains": [gain(1, "positive_gain")],
        },
        "judge_payload": {
            "case_id": "C1",
            "variant": "candidate",
            "repeat_index": 1,
            "status": "pass",
            "score": candidate_score,
            "confirmed_correct": True,
            "evidence_coverage_sufficient": True,
            "unsupported_claims": [],
        },
        "unsupported_positive_gain_turns": [],
        "answer_trace_summary": {},
        "efficiency": {
            "elapsed_seconds": 80,
            "reasoning_tokens": 700,
            "command_count": 7,
            "failed_command_count": 0,
            "repeated_command_count": 0,
            "long_output_command_count": 0,
            "readonly_query_count": 3,
        },
    }
    return {
        "summary": {
            "quality_non_inferior": True,
            "efficiency_acceptance_path": True,
            "elapsed_improved": elapsed_improved,
            "representative_elapsed_improved": elapsed_improved,
            "holdout_present": True,
            "holdout_efficiency_not_regressed": True,
            "baseline": {"mean_score": 0.92, "pass_rate": 1.0},
            "candidate": {"mean_score": candidate_score, "pass_rate": 1.0},
            "case_checks": [
                {
                    "case_id": "C1",
                    "baseline": {"mean_score": 0.92},
                    "candidate": {"mean_score": candidate_score},
                }
            ],
        },
        "baseline_samples": [baseline_sample],
        "candidate_samples": [candidate_sample],
    }


def test_speed_gate_requires_real_wall_clock_gain() -> None:
    result = strict_speed_gate(ab_effect(elapsed_improved=False))

    assert result["passed"] is False
    assert "elapsed_improved" in result["blockers"]
    assert result["structural_comparison"]["passed"] is True


def test_speed_gate_rejects_any_score_regression() -> None:
    result = strict_speed_gate(ab_effect(candidate_score=0.919))

    assert result["passed"] is False
    assert "score_not_down_exact" in result["blockers"]


def test_speed_gate_rejects_confirmed_to_pending_shortcut() -> None:
    effect = ab_effect()
    candidate = effect["candidate_samples"][0]
    candidate["answer_status"] = "pending"
    candidate["answer_payload"]["status"] = "pending"

    result = strict_speed_gate(effect)

    assert result["passed"] is False
    assert "all_samples_dual_vote_certified" in result["blockers"]


def test_speed_gate_requires_evaluator_and_judge_to_both_pass() -> None:
    effect = ab_effect()
    candidate = effect["candidate_samples"][0]
    candidate["evaluation_payload"]["status"] = "needs_improvement"
    candidate["evaluation_payload"]["gap_type"] = "code_evidence"

    result = strict_speed_gate(effect)

    assert result["passed"] is False
    dual_vote = result["dual_vote_comparison"]
    assert dual_vote["checks"]["all_candidate_samples_certified"] is False


def test_speed_gate_accepts_exact_quality_and_structural_elapsed_gain() -> None:
    result = strict_speed_gate(ab_effect())

    assert result["passed"] is True
    assert "command_count" in result["structural_comparison"]["improved_metrics"]


def test_cli_defaults_are_conservative() -> None:
    with pytest.raises(SystemExit):
        build_parser().parse_args(["--csv", "benchmarks/benchmark.sample.csv"])

    args = build_parser().parse_args(
        [
            "--csv",
            "benchmarks/benchmark.sample.csv",
            "--answers-csv",
            "benchmarks/benchmark.sample_answers.csv",
        ]
    )

    assert args.answers_csv == Path("benchmarks/benchmark.sample_answers.csv")
    assert args.baseline_repeats == DEFAULT_BASELINE_REPEATS == 1
    assert args.case_concurrency == 4
    assert args.ab_repeats == DEFAULT_AB_REPEATS == 3
    assert args.apply is False
    assert args.minimum_candidate_pass_rate == 1.0


def test_separate_case_answer_files_rejects_same_file(tmp_path) -> None:
    combined_csv = tmp_path / "combined.csv"
    combined_csv.write_text(
        "case_id,case_prompt,gold_answer\nC1,推荐量为什么为零,标准答案\n",
        encoding="utf-8",
    )

    with pytest.raises(SystemExit):
        speed.validate_separate_case_answer_files(
            combined_csv,
            combined_csv,
            label="主集",
        )


@pytest.mark.parametrize(
    "answer_side_column",
    [
        "gold_answer",
        "case_answer",
        "answer",
        "expected_answer",
        "must_include",
        "gold_causes",
        "expected_files",
        "must_evidence",
    ],
)
def test_separate_case_answer_files_rejects_answer_columns_in_case_csv(
    tmp_path, answer_side_column
) -> None:
    case_csv = tmp_path / "cases.csv"
    answers_csv = tmp_path / "answers.csv"
    case_csv.write_text(
        f"case_id,case_prompt,{answer_side_column}\nC1,推荐量为什么为零,不应出现\n",
        encoding="utf-8",
    )
    answers_csv.write_text(
        "case_id,gold_answer\nC1,标准答案\n",
        encoding="utf-8",
    )

    with pytest.raises(SystemExit):
        speed.validate_separate_case_answer_files(
            case_csv,
            answers_csv,
            label="主集",
        )


def test_separate_case_answer_files_rejects_missing_answer_file(tmp_path) -> None:
    case_csv = tmp_path / "cases.csv"
    case_csv.write_text(
        "case_id,case_prompt\nC1,推荐量为什么为零\n",
        encoding="utf-8",
    )

    with pytest.raises(SystemExit):
        speed.validate_separate_case_answer_files(
            case_csv,
            tmp_path / "missing_answers.csv",
            label="主集",
        )


@pytest.mark.parametrize(
    "answers_content",
    [
        "gold_answer\n标准答案\n",
        "case_id\nC1\n",
    ],
)
def test_separate_case_answer_files_rejects_missing_answer_columns(
    tmp_path, answers_content
) -> None:
    case_csv = tmp_path / "cases.csv"
    answers_csv = tmp_path / "answers.csv"
    case_csv.write_text(
        "case_id,case_prompt\nC1,推荐量为什么为零\n",
        encoding="utf-8",
    )
    answers_csv.write_text(answers_content, encoding="utf-8")

    with pytest.raises(SystemExit):
        speed.validate_separate_case_answer_files(
            case_csv,
            answers_csv,
            label="主集",
        )


def test_separate_case_answer_files_accepts_valid_files(tmp_path) -> None:
    case_csv = tmp_path / "cases.csv"
    answers_csv = tmp_path / "answers.csv"
    case_csv.write_text(
        "case_id,case_prompt,tags\nC1,推荐量为什么为零,推荐\n",
        encoding="utf-8",
    )
    answers_csv.write_text(
        (
            "case_id,gold_answer,must_include,expected_files\n"
            "C1,标准答案,对象值,knowledge/code/a.sql\n"
        ),
        encoding="utf-8",
    )

    speed.validate_separate_case_answer_files(
        case_csv,
        answers_csv,
        label="主集",
    )


def test_separate_case_answer_files_rejects_case_content_in_answers(tmp_path) -> None:
    case_csv = tmp_path / "cases.csv"
    answers_csv = tmp_path / "answers.csv"
    case_csv.write_text("case_id,case_prompt\nC1,问题\n", encoding="utf-8")
    answers_csv.write_text(
        "case_id,gold_answer,case_prompt\nC1,标准答案,问题\n",
        encoding="utf-8",
    )

    with pytest.raises(SystemExit, match="禁止包含 case 内容列"):
        speed.validate_separate_case_answer_files(
            case_csv,
            answers_csv,
            label="主集",
        )


def test_repo_local_inputs_must_live_under_cases(monkeypatch, tmp_path) -> None:
    repo = tmp_path / "repo"
    subject = repo / "knowledge"
    subject.mkdir(parents=True)
    case_csv = subject / "cases.csv"
    answers_csv = subject / "answers.csv"
    case_csv.write_text("case_id,case_prompt\nC1,问题\n", encoding="utf-8")
    answers_csv.write_text(
        "case_id,gold_answer\nC1,SECRET_GOLD\n", encoding="utf-8"
    )
    monkeypatch.setattr(speed, "REPO_ROOT", repo)

    with pytest.raises(SystemExit, match="必须放在 benchmarks/"):
        speed.validate_separate_case_answer_files(
            case_csv,
            answers_csv,
            label="主集",
        )


def test_collector_rejects_repeats_and_duplicate_ids_before_workers(tmp_path) -> None:
    common = {
        "split": {},
        "output_dir": tmp_path,
        "case_concurrency": 4,
        "timeout_seconds": 60,
        "answer_model": "answer-model",
        "answer_reasoning_effort": "high",
        "evaluation_model": "evaluation-model",
        "evaluation_reasoning_effort": "high",
        "judge_model": "judge-model",
        "judge_reasoning_effort": "high",
        "scoring_rubric": {"pass_threshold": 0.82},
        "runner_config": speed.RunnerConfig(isolation="process"),
        "score_threshold": 0.82,
        "allow_pending": False,
    }
    with pytest.raises(ValueError, match="只能归因一次"):
        asyncio.run(
            speed.collect_correct_trajectory_cards(
                records=[], baseline_repeats=2, **common
            )
        )

    duplicate_records = [
        CaseRecord(1, BenchmarkCase("C1", "问题一", "答案一")),
        CaseRecord(2, BenchmarkCase("C1", "问题二", "答案二")),
    ]
    with pytest.raises(SystemExit, match="case_id 必须唯一"):
        asyncio.run(
            speed.collect_correct_trajectory_cards(
                records=duplicate_records, baseline_repeats=1, **common
            )
        )


def test_efficiency_plan_schema_is_supported() -> None:
    schema_path = Path(__file__).parents[3] / "contracts" / "caseagent" / "case_efficiency_plan.schema.json"
    schema = json.loads(schema_path.read_text("utf-8"))

    validate_structured_output_schema(schema, schema_name=str(schema_path))


def test_collector_answers_once_before_comparison_cleans_wrong_and_writes_table(
    monkeypatch, tmp_path
) -> None:
    gold_sentinels = {f"GOLD_SENTINEL_C{index}" for index in range(1, 7)}
    records = [
        CaseRecord(
            index,
            BenchmarkCase(
                f"C{index}",
                f"问题 {index}",
                f"GOLD_SENTINEL_C{index}",
                tags=("supply-chain",),
            ),
        )
        for index in range(1, 7)
    ]
    split = split_records_for_holdout(
        records,
        holdout_ratio=0.34,
        seed="answer-wave-test",
    )
    answer_counts = {record.case.case_id: 0 for record in records}
    completed_answers: set[str] = set()
    comparison_snapshots: list[set[str]] = []
    active_answers = 0
    maximum_active_answers = 0
    rejected_secret = "WRONG_CASE_PRIVATE_TRAJECTORY"

    async def fake_exec(**kwargs):
        nonlocal active_answers, maximum_active_answers
        output_dir = Path(kwargs["output_dir"])
        output_dir.mkdir(parents=True, exist_ok=True)
        stem = kwargs["stem"]
        events_path = output_dir / f"{stem}.events.jsonl"
        stderr_path = output_dir / f"{stem}.stderr.log"
        final_path = output_dir / f"{stem}.final.json"
        if kwargs["role"] == "a_answer":
            serialized_input = json.dumps(
                {
                    "prompt": kwargs["prompt"],
                    "case_payload": kwargs["case_payload"],
                },
                ensure_ascii=False,
            )
            assert not any(gold in serialized_input for gold in gold_sentinels)
            assert set(kwargs["case_payload"]) == {
                "case_id",
                "case_prompt",
                "tags",
            }
            case_id = kwargs["case_payload"]["case_id"]
            answer_counts[case_id] += 1
            active_answers += 1
            maximum_active_answers = max(maximum_active_answers, active_answers)
            await asyncio.sleep(0.02)
            payload = {
                "case_id": case_id,
                "status": "confirmed",
                "answer": f"answer-{case_id}",
                "trajectory_turns": [],
            }
            events_path.write_text(
                rejected_secret if case_id == "C6" else f"trace-{case_id}",
                encoding="utf-8",
            )
            final_path.write_text(json.dumps(payload), encoding="utf-8")
            active_answers -= 1
            completed_answers.add(case_id)
            final_text = json.dumps(payload)
        else:
            comparison_snapshots.append(set(completed_answers))
            events_path.write_text("judge", encoding="utf-8")
            final_path.write_text('{"status":"pass"}', encoding="utf-8")
            final_text = '{"status":"pass"}'
        stderr_path.write_text("", encoding="utf-8")
        return CodexRun(
            command=("codex",),
            returncode=0,
            final_text=final_text,
            events_path=str(events_path),
            stderr_path=str(stderr_path),
            final_path=str(final_path),
            elapsed_seconds=0.02,
        )

    async def fake_evaluation_cycle(*, case, **kwargs):
        assert kwargs["reuse_completed_answer"] is True
        assert kwargs["require_completed_answer"] is True
        assert kwargs["stem_prefix"] == "baseline"
        comparison_snapshots.append(set(completed_answers))
        return correct_cycle(case.case_id, evaluator_status="pass")

    def assert_answer_barrier() -> None:
        assert completed_answers == set(answer_counts)
        barrier = json.loads((tmp_path / "answer_barrier.json").read_text("utf-8"))
        assert barrier["answer_runs_complete"] is True
        assert barrier["answer_runs_per_case"] == 1
        assert barrier["case_count"] == 6
        assert set(barrier["case_ids"]) == set(answer_counts)

    def fake_local_eval(*_args):
        assert_answer_barrier()
        comparison_snapshots.append(set(completed_answers))
        return {}

    def fake_decision(*, case, **_kwargs):
        assert_answer_barrier()
        certified = case.case_id != "C6"
        return {
            "certified_correct": certified,
            "blockers": [] if certified else ["judge_quality_vote"],
            "evaluator_score": 0.93 if certified else 0.1,
            "judge_score": 0.94 if certified else 0.1,
        }

    def fake_sample(*, case, cycle, decision, **_kwargs):
        return {
            "case_id": case.case_id,
            "answer_status": "confirmed",
            "trajectory_turns": [],
            "turn_gains": [],
            "correctness": decision,
            "artifact_paths": {"answer": cycle.answer_run.final_path},
        }

    monkeypatch.setattr(speed, "run_codex_exec", fake_exec)
    monkeypatch.setattr(speed, "run_answer_evaluation_cycle", fake_evaluation_cycle)
    monkeypatch.setattr(speed, "correctness_decision", fake_decision)
    monkeypatch.setattr(speed, "efficiency_sample", fake_sample)
    monkeypatch.setattr(speed, "evaluate_locally", fake_local_eval)
    monkeypatch.setattr(speed, "summarize_answer_events", lambda *_args: {})
    monkeypatch.setattr(speed, "case_has_efficiency_signal", lambda _card: True)

    cards = asyncio.run(
        speed.collect_correct_trajectory_cards(
            records=records,
            split=split,
            output_dir=tmp_path,
            baseline_repeats=1,
            case_concurrency=4,
            timeout_seconds=60,
            answer_model="answer-model",
            answer_reasoning_effort="high",
            evaluation_model="evaluation-model",
            evaluation_reasoning_effort="high",
            judge_model="judge-model",
            judge_reasoning_effort="high",
            scoring_rubric={"pass_threshold": 0.82},
            runner_config=speed.RunnerConfig(isolation="process"),
            score_threshold=0.82,
            allow_pending=False,
        )
    )

    assert answer_counts == {f"C{index}": 1 for index in range(1, 7)}
    assert maximum_active_answers == 4
    assert comparison_snapshots
    assert all(snapshot == set(answer_counts) for snapshot in comparison_snapshots)
    assert len(cards) == 6
    assert (tmp_path / "baseline" / "001_C1").is_dir()
    assert not (tmp_path / "baseline" / "006_C6").exists()
    retained = [json.loads(line) for line in (tmp_path / "efficiency_cards.jsonl").read_text("utf-8").splitlines()]
    assert {item["case_id"] for item in retained} == {f"C{index}" for index in range(1, 6)}
    rejected_text = (tmp_path / "rejected_cases.jsonl").read_text("utf-8")
    assert rejected_secret not in rejected_text
    assert "answer-C6" not in rejected_text
    with (tmp_path / "correct_cases.csv").open(
        "r", encoding="utf-8", newline=""
    ) as handle:
        correct_rows = list(csv.DictReader(handle))
    assert len(correct_rows) == 5
    assert {row["case_id"] for row in correct_rows} == {
        f"C{index}" for index in range(1, 6)
    }
    assert not {
        "gold_answer",
        "case_answer",
        "expected_answer",
        "must_include",
        "expected_files",
    }.intersection(correct_rows[0])
    table_text = (tmp_path / "correct_cases.csv").read_text("utf-8")
    assert not any(gold in table_text for gold in gold_sentinels)
    assert "answer-C6" not in table_text
    for row in correct_rows:
        assert Path(row["answer_artifact_path"]).is_file()
        assert Path(row["trajectory_events_path"]).is_file()
    correct_jsonl = [
        json.loads(line)
        for line in (tmp_path / "correct_cases.jsonl")
        .read_text("utf-8")
        .splitlines()
    ]
    assert [item["case_id"] for item in correct_jsonl] == [
        f"C{index}" for index in range(1, 6)
    ]
    rejected = [json.loads(line) for line in rejected_text.splitlines()]
    assert rejected == [
        {
            "artifact_directory": str(tmp_path / "baseline" / "006_C6"),
            "artifacts_deleted": True,
            "blockers": ["judge_quality_vote"],
            "case_id": "C6",
            "evaluator_score": 0.1,
            "judge_score": 0.1,
            "partition": split["assignments"]["C6"],
            "row_number": 6,
            "status": "rejected_and_deleted",
        }
    ]
    cleanup = json.loads((tmp_path / "filter_cleanup.json").read_text("utf-8"))
    assert cleanup["retained_correct_case_count"] == 5
    assert cleanup["deleted_rejected_case_count"] == 1
    assert cleanup["wrong_answer_or_trajectory_content_retained"] is False
    assert all(
        rejected_secret not in path.read_text("utf-8", errors="ignore")
        for path in tmp_path.rglob("*")
        if path.is_file()
    )


def test_comparison_failure_deletes_all_unverified_answer_artifacts(
    monkeypatch, tmp_path
) -> None:
    records = [
        CaseRecord(index, BenchmarkCase(f"C{index}", f"问题 {index}", f"答案 {index}"))
        for index in range(1, 3)
    ]
    split = split_records_for_holdout(records, holdout_ratio=0.5, seed="cleanup")

    async def fake_answer(**kwargs):
        case_id = kwargs["case_payload"]["case_id"]
        output_dir = Path(kwargs["output_dir"])
        output_dir.mkdir(parents=True, exist_ok=True)
        payload = {
            "case_id": case_id,
            "status": "confirmed",
            "answer": f"answer-{case_id}",
            "trajectory_turns": [],
        }
        events_path = output_dir / f"{kwargs['stem']}.events.jsonl"
        final_path = output_dir / f"{kwargs['stem']}.final.json"
        stderr_path = output_dir / f"{kwargs['stem']}.stderr.log"
        events_path.write_text(f"private-trace-{case_id}", encoding="utf-8")
        final_path.write_text(json.dumps(payload), encoding="utf-8")
        stderr_path.write_text("", encoding="utf-8")
        return CodexRun(
            command=("codex",),
            returncode=0,
            final_text=json.dumps(payload),
            events_path=str(events_path),
            stderr_path=str(stderr_path),
            final_path=str(final_path),
            elapsed_seconds=0.01,
        )

    async def comparison_fails(**_kwargs):
        raise RuntimeError("comparison unavailable")

    monkeypatch.setattr(speed, "run_codex_exec", fake_answer)
    monkeypatch.setattr(speed, "run_answer_evaluation_cycle", comparison_fails)
    monkeypatch.setattr(speed, "evaluate_locally", lambda *_args: {})
    monkeypatch.setattr(speed, "summarize_answer_events", lambda *_args: {})

    with pytest.raises(RuntimeError, match="comparison unavailable"):
        asyncio.run(
            speed.collect_correct_trajectory_cards(
                records=records,
                split=split,
                output_dir=tmp_path,
                baseline_repeats=1,
                case_concurrency=4,
                timeout_seconds=60,
                answer_model="answer-model",
                answer_reasoning_effort="high",
                evaluation_model="evaluation-model",
                evaluation_reasoning_effort="high",
                judge_model="judge-model",
                judge_reasoning_effort="high",
                scoring_rubric={"pass_threshold": 0.82},
                runner_config=speed.RunnerConfig(isolation="process"),
                score_threshold=0.82,
                allow_pending=False,
            )
        )

    assert not (tmp_path / "baseline").exists()
    cleanup = json.loads((tmp_path / "filter_cleanup.json").read_text("utf-8"))
    assert cleanup["status"] == "aborted_unverified_artifacts_deleted"
    assert cleanup["failed_phase"] == "comparison_wave"
    assert cleanup["wrong_answer_or_trajectory_content_retained"] is False
    assert all(
        "private-trace" not in path.read_text("utf-8", errors="ignore")
        for path in tmp_path.rglob("*")
        if path.is_file()
    )


def test_external_regression_requires_both_correctness_votes(monkeypatch, tmp_path) -> None:
    sample = ab_effect()["candidate_samples"][0]
    sample["evaluation_payload"]["status"] = "needs_improvement"
    sample["evaluation_payload"]["gap_type"] = "code_evidence"

    async def fake_ab_sample(**_kwargs):
        return sample

    monkeypatch.setattr(speed, "run_ab_sample", fake_ab_sample)
    result = asyncio.run(
        speed.run_certified_regression_suite(
            records=[CaseRecord(1, BenchmarkCase("C1", "问题", "标准答案"))],
            repeats=1,
            output_dir=tmp_path,
            timeout_seconds=60,
            answer_model="answer-model",
            answer_reasoning_effort="high",
            evaluation_model="evaluation-model",
            evaluation_reasoning_effort="high",
            judge_model="judge-model",
            judge_reasoning_effort="high",
            scoring_rubric={"pass_threshold": 0.82},
            score_threshold=0.82,
            runner_config=speed.RunnerConfig(isolation="process"),
            candidate_workspace=tmp_path / "candidate",
            neutral_workspace=tmp_path / "neutral",
        )
    )

    assert result["passed"] is False
    assert result["decisions"][0]["checks"]["evaluator_quality_vote"] is False
    assert Path(result["result_path"]).exists()


def test_host_candidate_tests_fail_closed_on_pytest_failure(monkeypatch, tmp_path) -> None:
    workspace = tmp_path / "candidate"
    workspace.mkdir()
    commands: list[list[str]] = []

    monkeypatch.setattr(speed.shutil, "which", lambda name: f"/usr/bin/{name}")
    monkeypatch.setattr(speed, "evaluation_state_id", lambda _root: "candidate-state")

    def fake_run(command, **_kwargs):
        commands.append(list(command))
        is_pytest = any("pytest" in str(part) for part in command)
        return speed.subprocess.CompletedProcess(
            command,
            1 if is_pytest else 0,
            stdout="assertion failed" if is_pytest else "",
        )

    monkeypatch.setattr(speed.subprocess, "run", fake_run)
    result_path = tmp_path / "candidate_test_gate.json"
    result = speed.run_host_candidate_tests(
        workspace=workspace,
        output_path=result_path,
        timeout_seconds=60,
        docker_image="case-loop:test",
        trusted_tests_source=speed.REPO_ROOT / "tests",
    )

    assert result["passed"] is False
    assert result["returncode"] == 1
    assert "assertion failed" in result["output"]
    assert any(
        any("pytest" in str(part) for part in command) for command in commands
    )
    assert json.loads(result_path.read_text("utf-8"))["passed"] is False


def test_dirty_policy_filter_only_returns_apply_surface(monkeypatch) -> None:
    monkeypatch.setattr(
        speed,
        "git_diff_name_only",
        lambda **_kwargs: (
            "src/caseagent_eval/codex_case_efficiency_loop.py",
            "skills/case-attribution/SKILL.md",
            "tests/test_policy.py",
        ),
    )

    assert speed.dirty_allowed_policy_files() == [
        "skills/case-attribution/SKILL.md",
        "tests/test_policy.py",
    ]


def test_process_isolation_is_rejected_before_any_worker_runs(tmp_path) -> None:
    args = build_parser().parse_args(
        [
            "--csv",
            str(tmp_path / "cases.csv"),
            "--answers-csv",
            str(tmp_path / "answers.csv"),
            "--isolation",
            "process",
        ]
    )

    with pytest.raises(SystemExit, match="必须使用 --isolation docker"):
        asyncio.run(speed.run_efficiency_loop(args))


def test_repository_before_after_and_probe_candidate_files_pass_preflight() -> None:
    root = Path(__file__).resolve().parents[3]
    comparison_cases = root / "benchmarks" / "loop_efficiency_before_after.csv"
    comparison_answers = (
        root / "benchmarks" / "loop_efficiency_before_after_answers.csv"
    )
    probe_candidate_cases = root / "benchmarks" / "supply_chain_probe_cases.csv"
    probe_candidate_answers = (
        root / "benchmarks" / "supply_chain_probe_cases_answers.csv"
    )

    speed.validate_separate_case_answer_files(
        comparison_cases,
        comparison_answers,
        label="固定前后对比集",
    )
    speed.validate_separate_case_answer_files(
        probe_candidate_cases,
        probe_candidate_answers,
        label="待认证 probe 候选集",
    )

    with comparison_cases.open(encoding="utf-8-sig", newline="") as handle:
        comparison_rows = list(csv.DictReader(handle))
        comparison_ids = {row["case_id"] for row in comparison_rows}
    with comparison_answers.open(encoding="utf-8-sig", newline="") as handle:
        answer_reader = csv.DictReader(handle)
        comparison_answer_rows = list(answer_reader)
        comparison_answer_ids = {
            row["case_id"] for row in comparison_answer_rows
        }
        assert answer_reader.fieldnames == ["case_id", "gold_answer"]
    with probe_candidate_cases.open(encoding="utf-8-sig", newline="") as handle:
        probe_candidate_rows = list(csv.DictReader(handle))
        probe_candidate_ids = {row["case_id"] for row in probe_candidate_rows}
    with probe_candidate_answers.open(encoding="utf-8-sig", newline="") as handle:
        answer_reader = csv.DictReader(handle)
        probe_candidate_answer_rows = list(answer_reader)
        probe_candidate_answer_ids = {
            row["case_id"] for row in probe_candidate_answer_rows
        }
        assert answer_reader.fieldnames == ["case_id", "gold_answer"]
    with (
        root / "benchmarks" / "supply_chain_case_benchmark.csv"
    ).open(encoding="utf-8-sig", newline="") as handle:
        canonical_cases = {
            row["case_id"]: row for row in csv.DictReader(handle)
        }
    with (
        root / "benchmarks" / "supply_chain_case_benchmark_answers.csv"
    ).open(encoding="utf-8-sig", newline="") as handle:
        canonical_answers = {
            row["case_id"]: row for row in csv.DictReader(handle)
        }

    assert len(comparison_rows) == len(comparison_ids) == 7
    assert len(comparison_answer_rows) == len(comparison_answer_ids) == 7
    assert len(probe_candidate_rows) == len(probe_candidate_ids) == 10
    assert (
        len(probe_candidate_answer_rows)
        == len(probe_candidate_answer_ids)
        == 10
    )
    assert comparison_ids == comparison_answer_ids
    assert probe_candidate_ids == probe_candidate_answer_ids
    assert comparison_ids.isdisjoint(probe_candidate_ids)
    assert all(row["gold_answer"].strip() for row in comparison_answer_rows)
    assert all(row["gold_answer"].strip() for row in probe_candidate_answer_rows)
    assert hashlib.sha256(comparison_cases.read_bytes()).hexdigest() == (
        "2eb7bbc0ceb1796aff03ee7356065a2613b1079035c5ce2e9215d25735226c67"
    )
    assert hashlib.sha256(comparison_answers.read_bytes()).hexdigest() == (
        "fed6a0a6fcc59f299ee035ff40c0c41c28258374d59b0903e221c67fe3ba756d"
    )
    for row in comparison_rows:
        canonical = canonical_cases[row["case_id"]]
        assert row["case_prompt"] == canonical["case_prompt"]
        assert row["tags"] == canonical["tags"]
    curated_gold_ids = {
        "supply_chain_027",
        "supply_chain_029",
        "supply_chain_034",
        "supply_chain_038",
    }
    for row in comparison_answer_rows:
        canonical_gold = canonical_answers[row["case_id"]]["gold_answer"]
        if row["case_id"] in curated_gold_ids:
            assert row["gold_answer"] != canonical_gold
        else:
            assert row["gold_answer"] == canonical_gold

    curated_gold = {
        row["case_id"]: row["gold_answer"]
        for row in comparison_answer_rows
        if row["case_id"] in curated_gold_ids
    }
    assert "so_far_real_qty = 25.0" in canonical_answers["supply_chain_027"][
        "gold_answer"
    ]
    assert "so_far_real_qty = 35.0" in curated_gold["supply_chain_027"]
    assert "7.767616" in curated_gold["supply_chain_029"]
    assert "逾期未签收在途" in curated_gold["supply_chain_029"]
    assert "订单键不足" in curated_gold["supply_chain_029"]
    assert "3月23日本身不在" in curated_gold["supply_chain_034"]
    assert "先把推荐量减到0件" in curated_gold["supply_chain_038"]
    assert "随后" in curated_gold["supply_chain_038"]


def test_repository_before_after_pack_has_stable_sealed_holdout() -> None:
    root = Path(__file__).resolve().parents[3]
    case_path = root / "benchmarks" / "loop_efficiency_before_after.csv"
    answer_path = root / "benchmarks" / "loop_efficiency_before_after_answers.csv"
    records = speed.read_case_records(case_path, answers_path=answer_path)
    explicit_families = speed.load_explicit_case_families(case_path)
    split = split_records_for_holdout(
        records,
        holdout_ratio=0.25,
        seed="correct-path-efficiency-v1",
        explicit_families=explicit_families,
    )

    assert explicit_families == {
        "supply_chain_021": "strategy_log_long_template",
        "supply_chain_025": "consumables_route_shift",
        "supply_chain_027": "theory_inventory_positive_adjustment",
        "supply_chain_029": "theory_inventory_positive_adjustment",
        "supply_chain_031": "strategy_log_long_template",
        "supply_chain_034": "theory_inventory_positive_adjustment",
        "supply_chain_038": "strategy_log_inventory_low_group",
    }
    assert split["learning_case_ids"] == [
        "supply_chain_025",
        "supply_chain_027",
        "supply_chain_029",
        "supply_chain_034",
        "supply_chain_038",
    ]
    assert split["holdout_case_ids"] == [
        "supply_chain_021",
        "supply_chain_031",
    ]
    assert split["cross_partition_near_duplicates"] == []
