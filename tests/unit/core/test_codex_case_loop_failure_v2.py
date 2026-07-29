from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any



import caseagent_eval.codex_case_loop as loop  # noqa: E402


def _evaluation_payload(
    *,
    case_id: str,
    proposed_key: str,
    should_optimize: bool,
    worth_modifying_files: bool,
) -> dict[str, Any]:
    return {
        "case_id": case_id,
        "status": "needs_improvement",
        "should_optimize": should_optimize,
        "worth_modifying_files": worth_modifying_files,
        "confidence": "high",
        "gap_type": "path_efficiency",
        "score": 0.5,
        "summary": "004 风格的失败评价",
        "failure_card": {
            "failure_mechanism": "证据链没有在正确节点闭合",
            "cluster_key": "proposed_new_failure_mechanism",
            "business_tag": "供应链归因",
            "chain_tag": "对象事实到代码机制",
            "failure_mechanism_key": "proposed_new_failure_mechanism",
            "proposed_failure_mechanism_key": proposed_key,
            "aggregation_layer": "route_frequency",
            "evidence_gap": "缺少可核验的闭环证据",
            "wrong_commitment": "过早锁定错误方向",
            "suggested_intervention": "增加证据闭合门禁",
            "missing_evidence_slots": ["mechanism_key_evidence"],
            "do_not_learn": ["case 专属对象值"],
            "representative_value": "可迁移的证据缺口",
        },
        "deviation_nodes": [
            {
                "type": "premature_convergence",
                "minimum_failure_node": "turn 3",
                "model_choice": "继续错误方向",
                "gold_counterfactual_choice": "切换到证据缺口",
                "missed_counterevidence": ["对象值反证"],
                "repair_principle": "反证后切换假设",
            }
        ],
        "transferable_experience": [
            {
                "scope": "global",
                "lesson": "按证据状态切换假设",
                "applies_to_future_cases": ["同类证据闭合失败"],
                "suggested_project_changes": [],
                "anti_hardcode_guard": "不保留对象值",
            }
        ],
        "recommended_patch_scope": {
            "allow_skill_changes": worth_modifying_files,
            "allow_engine_changes": False,
            "allow_schema_changes": False,
            "allow_test_changes": worth_modifying_files,
            "preferred_files": [],
            "files_to_avoid": ["knowledge/"],
        },
        "risk_flags": {
            "hardcode_risk": "low",
            "case_specificity_risk": "low",
            "requires_forbidden_path": False,
            "reason": "只沉淀通用门禁",
        },
        "case_specific_do_not_learn": ["case 专属对象值"],
        "turn_gains": [],
    }


def _write_004_style_case(
    output_dir: Path,
    *,
    row_number: int,
    case_id: str,
    proposed_key: str,
    should_optimize: bool,
    worth_modifying_files: bool,
) -> dict[str, Any]:
    case_dir = output_dir / f"{row_number:03d}_{case_id}"
    case_dir.mkdir(parents=True)
    artifact = {
        "run": {"returncode": 0, "role": "a_answer"},
        "answer_payload": {
            "case_id": case_id,
            "status": "pending",
            "reasons": [],
            "evidence_refs": [],
            "failure_boundary": "缺运行时快照",
            "trajectory_turns": [],
        },
        "local_eval": {},
        "evaluation_run": {"returncode": 0, "role": "b_evaluation"},
        "evaluation_payload": _evaluation_payload(
            case_id=case_id,
            proposed_key=proposed_key,
            should_optimize=should_optimize,
            worth_modifying_files=worth_modifying_files,
        ),
        "answer_trace_summary": {},
    }
    (case_dir / "before_evaluation.json").write_text(
        json.dumps(artifact, ensure_ascii=False), encoding="utf-8"
    )
    return {
        "case_id": case_id,
        "row_number": row_number,
        "case_dir": case_dir.name,
        "passed": False,
        # full_loop_apply_004 的旧 host 卡把真实 proposed key 也覆盖成了 sentinel。
        "cluster_key": "proposed_new_failure_mechanism",
        "failure_mechanism_key": "proposed_new_failure_mechanism",
        "proposed_failure_mechanism_key": "proposed_new_failure_mechanism",
    }


def _cluster_card(
    case_id: str,
    *,
    cluster_key: str = "source_fact_exists_but_window_not_checked",
    proposed_key: str = "",
    aggregation_layer: str = "route_frequency",
    gap_type: str = "path_efficiency",
    missing_slot: str = "mechanism_key_evidence",
) -> dict[str, Any]:
    proposed = cluster_key.startswith(loop.PROPOSED_CLUSTER_PREFIX)
    return {
        "case_id": case_id,
        "cluster_key": cluster_key,
        "failure_mechanism_key": (
            loop.GENERIC_PROPOSED_FAILURE_MECHANISM
            if proposed
            else cluster_key
        ),
        "proposed_failure_mechanism_key": proposed_key,
        "failure_mechanism": "证据链没有在正确节点闭合",
        "business_tag": "供应链归因",
        "chain_tag": "对象事实到代码机制",
        "aggregation_layer": aggregation_layer,
        "tags": ["supply_chain"],
        "passed": False,
        "learning_eligible": True,
        "confidence": "high",
        "gap_type": gap_type,
        "score": 0.3,
        "missing_evidence_slots": [missing_slot],
        "turn_gains": [],
        "turn_gain_metrics": {
            "negative_turn_rate": 0.5,
            "first_wrong_commitment_turn": 2,
        },
    }


def _complete_dossier_card(case_id: str, marker: str) -> dict[str, Any]:
    values: dict[str, Any] = {
        "case_id": case_id,
        "case_prompt": f"prompt-{marker}",
        "tags": [f"tag-{marker}"],
        "status": "needs_improvement",
        "gap_type": "path_efficiency",
        "score": 0.4,
        "confidence": "high",
        "failure_mechanism": f"mechanism-{marker}",
        "failure_mechanism_key": "source_fact_exists_but_window_not_checked",
        "proposed_failure_mechanism_key": "",
        "aggregation_layer": "route_frequency",
        "evidence_gap": f"evidence-gap-{marker}",
        "wrong_commitment": f"wrong-{marker}",
        "suggested_intervention": f"intervention-{marker}",
        "missing_evidence_slots": [f"slot-{marker}"],
        "actual_thinking_path": [f"actual-{marker}"],
        "ideal_thinking_path": [f"ideal-{marker}"],
        "deviation_nodes": [{"minimum_failure_node": f"node-{marker}"}],
        "path_efficiency": {"summary": f"efficiency-{marker}"},
        "transferable_experience": [{"lesson": f"lesson-{marker}"}],
        "missing_points": [f"missing-{marker}"],
        "evidence_gaps": [f"gap-{marker}"],
        "optimization_guidance": [f"guidance-{marker}"],
        "general_improvement_feedback": [f"feedback-{marker}"],
        "output_quality_issues": [{"issue": f"issue-{marker}"}],
        "recommended_patch_scope": {"preferred_files": [f"file-{marker}"]},
        "risk_flags": {"reason": f"risk-{marker}"},
        "turn_gains": [],
        "turn_gain_metrics": {"information_gain_density": 0.5},
        "turn_quality_audit": {"hallucination_risk": "low"},
        "do_not_learn": [f"do-not-learn-{marker}"],
        "answer_status": "pending",
        "answer_reasons": [{"title": f"reason-{marker}"}],
        "answer_evidence_refs": [{"path": f"path-{marker}"}],
        "answer_failure_boundary": f"boundary-{marker}",
        "answer_trajectory_turns": [{"turn_id": 1, "marker": marker}],
        "answer_trace_summary": {"marker": marker},
    }
    assert set(loop.CLUSTER_DOSSIER_CARD_FIELDS) == set(values)
    return values


def test_004_legacy_cards_restore_distinct_proposed_keys_and_eligibility(
    tmp_path: Path,
) -> None:
    raw_cards = [
        _write_004_style_case(
            tmp_path,
            row_number=1,
            case_id="supply_chain_011",
            proposed_key="broad_search_before_join_key_closure",
            should_optimize=False,
            worth_modifying_files=False,
        ),
        _write_004_style_case(
            tmp_path,
            row_number=2,
            case_id="supply_chain_012",
            proposed_key="continued_downstream_trace_after_counterfactual_closure",
            should_optimize=True,
            worth_modifying_files=True,
        ),
    ]
    (tmp_path / "failure_cards.jsonl").write_text(
        "".join(json.dumps(card, ensure_ascii=False) + "\n" for card in raw_cards),
        encoding="utf-8",
    )

    cards = loop.load_normalized_failure_cards(tmp_path)
    by_case = {card["case_id"]: card for card in cards}

    assert by_case["supply_chain_011"]["cluster_key"] == (
        "proposed:broad_search_before_join_key_closure"
    )
    assert by_case["supply_chain_012"]["cluster_key"] == (
        "proposed:continued_downstream_trace_after_counterfactual_closure"
    )
    assert by_case["supply_chain_011"]["learning_eligible"] is False
    assert "should_optimize_not_true" in by_case["supply_chain_011"][
        "learning_blockers"
    ]
    assert by_case["supply_chain_012"]["learning_eligible"] is True

    clusters = loop.cluster_failure_cards(cards, min_cases=1, min_cross_tag_cases=1)
    assert {cluster["cluster_key"] for cluster in clusters} == {
        "proposed:broad_search_before_join_key_closure",
        "proposed:continued_downstream_trace_after_counterfactual_closure",
    }
    assert all(cluster["raw_case_count"] == 1 for cluster in clusters)


def test_generic_proposed_without_concrete_key_never_forms_a_cluster() -> None:
    mechanism = loop.normalize_failure_mechanism_fields(
        loop.GENERIC_PROPOSED_FAILURE_MECHANISM, ""
    )
    assert mechanism["cluster_key"] == ""

    cards = []
    for index in range(1, 4):
        card = _cluster_card(f"generic-{index}", cluster_key="")
        card.update(mechanism)
        # 即使上游错误地把它标成 eligible，host 也不能让 sentinel 合并。
        card["learning_eligible"] = True
        cards.append(card)

    clusters = loop.cluster_failure_cards(cards, min_cases=2, min_cross_tag_cases=2)

    assert len(clusters) == 3
    assert len({cluster["cluster_key"] for cluster in clusters}) == 3
    assert all(cluster["cluster_key"].startswith("unresolved:") for cluster in clusters)
    assert all(cluster["eligible_for_intervention"] is False for cluster in clusters)


def test_duplicate_case_ids_cannot_fake_the_cluster_threshold() -> None:
    cards = [
        _cluster_card("same-case"),
        _cluster_card("same-case"),
        _cluster_card("same-case"),
        _cluster_card("same-case"),
    ]

    clusters = loop.cluster_failure_cards(cards, min_cases=3, min_cross_tag_cases=3)

    assert len(clusters) == 1
    assert clusters[0]["case_count"] == 1
    assert clusters[0]["raw_case_count"] == 1
    assert clusters[0]["eligible_for_intervention"] is False


def test_proposed_mechanism_semantic_gate_accepts_consistent_cards() -> None:
    proposed_key = "same_new_mechanism"
    cards = [
        _cluster_card(
            f"consistent-{index}",
            cluster_key=f"proposed:{proposed_key}",
            proposed_key=proposed_key,
        )
        for index in range(1, 4)
    ]

    clusters = loop.cluster_failure_cards(cards, min_cases=3, min_cross_tag_cases=3)

    assert len(clusters) == 1
    assert clusters[0]["mechanism_consistency"]["passed"] is True
    assert clusters[0]["eligible_for_intervention"] is True


def test_proposed_mechanism_semantic_gate_rejects_conflicting_cards() -> None:
    proposed_key = "same_label_but_conflicting_meaning"
    cards = [
        _cluster_card(
            "conflict-1",
            cluster_key=f"proposed:{proposed_key}",
            proposed_key=proposed_key,
            aggregation_layer="route_frequency",
            gap_type="path_efficiency",
            missing_slot="slot-a",
        ),
        _cluster_card(
            "conflict-2",
            cluster_key=f"proposed:{proposed_key}",
            proposed_key=proposed_key,
            aggregation_layer="general_attribution",
            gap_type="data_flow",
            missing_slot="slot-b",
        ),
        _cluster_card(
            "conflict-3",
            cluster_key=f"proposed:{proposed_key}",
            proposed_key=proposed_key,
            aggregation_layer="general_attribution",
            gap_type="domain_rule",
            missing_slot="slot-c",
        ),
    ]

    clusters = loop.cluster_failure_cards(cards, min_cases=3, min_cross_tag_cases=3)

    assert len(clusters) == 1
    consistency = clusters[0]["mechanism_consistency"]
    assert consistency["passed"] is False
    assert "aggregation_layer_inconsistent" in consistency["reasons"]
    assert "no_shared_structural_anchor" in consistency["reasons"]
    assert clusters[0]["eligible_for_intervention"] is False


def test_cluster_dossier_contains_all_non_holdout_failure_cards() -> None:
    representative_a = _complete_dossier_card("representative-a", "REP_A")
    representative_b = _complete_dossier_card("representative-b", "REP_B")
    support = _complete_dossier_card("support-only", "SUPPORT_SENTINEL")
    holdout = _complete_dossier_card("holdout-secret", "HOLDOUT_SENTINEL")
    representative_b["missing_evidence_slots"] = ["shared-support-signal"]
    support["missing_evidence_slots"] = ["shared-support-signal"]
    cluster = {
        "cluster_id": "cluster-1",
        "cluster_key": "source_fact_exists_but_window_not_checked",
        "failure_mechanism_key": "source_fact_exists_but_window_not_checked",
        "mechanism_consistency": {"passed": True, "reasons": []},
        "representative_cases": [
            {"case_id": "representative-a"},
            {"case_id": "representative-b"},
        ],
        "holdout_cases": [{"case_id": "holdout-secret"}],
        "cards": [representative_a, representative_b, support, holdout],
    }

    dossier = loop.build_cluster_dossier(cluster)
    serialized = json.dumps(dossier, ensure_ascii=False)

    assert dossier["complete"] is True
    assert dossier["representative_case_ids"] == [
        "representative-a",
        "representative-b",
    ]
    assert dossier["supporting_case_ids"] == ["support-only"]
    assert dossier["common_missing_evidence_slots"] == ["shared-support-signal"]
    assert [card["case_id"] for card in dossier["proposal_cards"]] == [
        "representative-a",
        "representative-b",
        "support-only",
    ]
    assert [card["cluster_role"] for card in dossier["proposal_cards"]] == [
        "representative",
        "representative",
        "supporting",
    ]
    assert dossier["proposal_cards"][0]["actual_thinking_path"] == [
        "actual-REP_A"
    ]
    assert dossier["proposal_cards"][0]["ideal_thinking_path"] == [
        "ideal-REP_A"
    ]
    assert dossier["proposal_cards"][0]["deviation_nodes"] == [
        {"minimum_failure_node": "node-REP_A"}
    ]
    assert "support-only" in serialized
    assert "SUPPORT_SENTINEL" in serialized
    assert "holdout-secret" not in serialized
    assert "HOLDOUT_SENTINEL" not in serialized

    prompt = loop.intervention_improvement_prompt(
        dossier=dossier,
        apply_changes=True,
    )
    assert "SUPPORT_SENTINEL" in prompt
    assert "HOLDOUT_SENTINEL" not in prompt


def test_cluster_dossier_blocks_incomplete_support_but_ignores_incomplete_holdout() -> None:
    representative_a = _complete_dossier_card("representative-a", "REP_A")
    representative_b = _complete_dossier_card("representative-b", "REP_B")
    support = _complete_dossier_card("support-only", "SUPPORT_SENTINEL")
    holdout = _complete_dossier_card("holdout-secret", "HOLDOUT_SENTINEL")
    support.pop("ideal_thinking_path")
    holdout.pop("ideal_thinking_path")
    cluster = {
        "cluster_id": "cluster-1",
        "cluster_key": "source_fact_exists_but_window_not_checked",
        "failure_mechanism_key": "source_fact_exists_but_window_not_checked",
        "representative_cases": [
            {"case_id": "representative-a"},
            {"case_id": "representative-b"},
        ],
        "holdout_cases": [{"case_id": "holdout-secret"}],
        "cards": [representative_a, representative_b, support, holdout],
    }

    dossier = loop.build_cluster_dossier(cluster)

    assert dossier["complete"] is False
    assert dossier["incomplete_visible_cards"] == [
        {"case_id": "support-only", "missing_fields": ["ideal_thinking_path"]}
    ]
    assert "holdout-secret" not in json.dumps(dossier, ensure_ascii=False)

    cluster["cards"] = [representative_a, representative_b, holdout]
    dossier_without_support = loop.build_cluster_dossier(cluster)
    assert dossier_without_support["complete"] is True
    assert "holdout-secret" not in json.dumps(dossier_without_support, ensure_ascii=False)


def test_feedback_payload_keeps_new_deviation_step_fields() -> None:
    payload = loop.feedback_payload_for_improvement(
        {
            "deviation_nodes": [
                {
                    "type": "first_layer_wrong",
                    "minimum_failure_node": "首个错误节点",
                    "actual_step": "停在展示层继续搜索",
                    "ideal_step": "切换到首次异常层",
                    "model_choice": "继续下钻展示字段",
                    "gold_counterfactual_choice": "核验直接上游对象值",
                    "missed_counterevidence": ["下游值只是透传"],
                    "repair_principle": "先定位首次异常层",
                }
            ]
        }
    )

    deviation = payload["deviation_nodes"][0]
    assert deviation["actual_step"] == "停在展示层继续搜索"
    assert deviation["ideal_step"] == "切换到首次异常层"
    assert deviation["gold_counterfactual_choice"] == "核验直接上游对象值"
    assert deviation["missed_counterevidence"] == ["下游值只是透传"]
