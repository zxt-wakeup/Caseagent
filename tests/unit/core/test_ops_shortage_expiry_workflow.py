from __future__ import annotations

import json
import re
import subprocess
import threading
import time
from datetime import date
from pathlib import Path

import pytest


from caseagent.attribution import case_workflow as workflow


REPO_ROOT = Path(__file__).resolve().parents[3]


PROMPT = (
    "日期：2026-07-15 · 门店：深圳二十三店 · 物料：4045193 · "
    "用户问题：7月11日生产的百页条在15号过期，过期数量1kg"
)


def prepare(tmp_path: Path):
    manifest_path, manifest = workflow.prepare_manifest(
        prompt=PROMPT, case_id="expiry-4045193", output_dir=tmp_path
    )
    return manifest_path, manifest


def seed_fixed_key_data(manifest_path: Path, manifest: dict) -> list[dict]:
    rows_by_step = {
        "recommend_order_detail": [
            {
                "recommendnum": 8,
                "operation_recommend_order_unit": 7,
                "actual_order_order_unit": 6,
            }
        ],
        "recommend_order_rollup": [
            {
                "actual_order_order_unit": 6,
                "real_ship_order_unit": 6,
                "receipt_order_unit": 5,
            }
        ],
        "inventory_flow": [
            {
                "变更时间": "2026-07-15 10:00:00",
                "变更数量": -2,
                "变更后库存": 1,
            }
        ],
        "inventory_count": [
            {
                "inventory_date": "2026-07-15 08:00:00",
                "sorting_inventory": 3,
                "available_stock": 4,
                "change_amount": -1,
            }
        ],
    }
    sources: dict[str, dict] = {}
    for step_id, rows in rows_by_step.items():
        artifact = f"attempts/{step_id}/001-template.json"
        step = workflow.step_by_id(manifest, step_id)
        step.update(
            status="succeeded",
            attempt_refs=[artifact],
            row_count=len(rows),
        )
        manifest["query_attempts"].append({"artifact_ref": artifact})
        workflow.atomic_json(
            manifest_path.parent / artifact,
            {"rows": rows, "returncode": 0, "stderr": ""},
        )
        sources[step_id] = {
            "step_id": step_id,
            "status": "succeeded",
            "row_count": len(rows),
            "artifact_ref": artifact,
        }
    return [
        {
            "group_id": "recommendation_fulfillment",
            "sources": [
                sources["recommend_order_detail"],
                sources["recommend_order_rollup"],
            ],
            "items": [
                {
                    "label": "推荐与实际订货",
                    "source_step_id": "recommend_order_detail",
                    "row_index": 0,
                    "values": {
                        "recommendnum": 8,
                        "operation_recommend_order_unit": 7,
                        "actual_order_order_unit": 6,
                    },
                },
                {
                    "label": "发货与收货",
                    "source_step_id": "recommend_order_rollup",
                    "row_index": 0,
                    "values": {
                        "real_ship_order_unit": 6,
                        "receipt_order_unit": 5,
                    },
                },
            ],
            "failure_boundary": "",
        },
        {
            "group_id": "inventory_flow",
            "sources": [sources["inventory_flow"]],
            "items": [
                {
                    "label": "关键库存变更",
                    "source_step_id": "inventory_flow",
                    "row_index": 0,
                    "values": {
                        "变更时间": "2026-07-15 10:00:00",
                        "变更数量": -2,
                        "变更后库存": 1,
                    },
                }
            ],
            "failure_boundary": "",
        },
        {
            "group_id": "inventory_count",
            "sources": [sources["inventory_count"]],
            "items": [
                {
                    "label": "原始盘点",
                    "source_step_id": "inventory_count",
                    "row_index": 0,
                    "values": {
                        "sorting_inventory": 3,
                        "available_stock": 4,
                        "change_amount": -1,
                    },
                }
            ],
            "failure_boundary": "",
        },
    ]


def complete_initial_interaction(manifest: dict) -> None:
    manifest["analysis"]["stage"] = "preliminary"
    manifest["analysis"]["status"] = "pending"
    manifest["interaction"]["initial_attribution_completed"] = True
    manifest["interaction"]["phase"] = "initial_completed"
    manifest["interaction"]["turns"][0]["status"] = "completed"


def pending_analysis_payload(key_data_summary: list[dict], evidence_ref: str) -> dict:
    return {
        "stage": "preliminary",
        "status": "pending",
        "preliminary_conclusion": "固定查询已定位差异，但根因仍待确认。",
        "key_data_summary": key_data_summary,
        "reasons": [
            {
                "reason_type": "operational_action",
                "title": "推荐履约数量存在差异",
                "business_explanation": "推荐、订货和收货数量没有完全一致。",
                "evidence_refs": [evidence_ref],
                "code_refs": [],
            }
        ],
        "recalled_text_refs": [
            {
                "path": "knowledge/metric_links/recommendnum.md",
                "purpose": "确认推荐量口径",
                "finding": "推荐量用于和实际订货、履约结果比较。",
            }
        ],
        "supplementary_query_suggestions": [],
        "next_validation": (
            "下一轮我可以核验推荐、订货和收货之间的具体变更记录，"
            "从而确认差异由哪个环节和哪次动作触发。"
        ),
        "failure_boundary": "首轮固定查询尚不能证明差异由谁触发。",
    }


def test_prepare_extracts_target_and_t_minus_2(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    assert manifest["case_type"] == "expiry"
    assert manifest["target"]["store_name"] == "深圳二十三店"
    assert manifest["target"]["material_code"] == "4045193"
    assert manifest["date_windows"]["issue_date"] == "20260715"
    assert manifest["date_windows"]["decision_date"] == "20260713"
    assert manifest["target"]["production_date"] == "20260711"
    assert manifest["date_windows"]["deduction_start"] == "20260711"
    assert manifest["interaction"]["initial_attribution_completed"] is False
    assert manifest["interaction"]["phase"] == "initial_preparing"
    assert manifest["interaction"]["turn_count"] == 1
    assert manifest["interaction"]["turns"][0]["kind"] == "initial"


def test_legacy_prompt_parser_accepts_yearless_case_date():
    assert workflow.parse_issue_date(
        "日期：7.16",
        reference_date=date(2026, 7, 28),
    ) == date(2026, 7, 16)


def test_analysis_request_passes_case_and_fixed_rows_to_codex(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_count")
    artifact = "attempts/inventory_count/001-template.json"
    rows = [
        {
            "material_code": "4045193",
            "shop_name": "深圳二十三店",
            "sorting_inventory": 7,
            "available_stock": 5,
        }
    ]
    step.update(
        status="succeeded",
        attempt_refs=[artifact],
        row_count=1,
        observation="固定核查结果返回 1 行。",
    )
    manifest["query_attempts"] = [{"artifact_ref": artifact}]
    workflow.atomic_json(
        manifest_path.parent / artifact,
        {"rows": rows, "returncode": 0, "stderr": ""},
    )

    workflow.refresh_outputs(manifest_path, manifest)

    request = workflow.read_json(manifest_path.parent / "analysis_request.json")
    result = next(
        item
        for item in request["fixed_query_results"]
        if item["step_id"] == "inventory_count"
    )
    assert request["case_content"]["raw_prompt"] == PROMPT
    assert request["case_content"]["target"]["material_code"] == "4045193"
    assert result["latest_attempt_ref"] == artifact
    assert result["rows"] == rows
    assert request["analysis_output_contract"]["stage"] == "preliminary"
    assert request["analysis_output_contract"]["single_case_target_seconds"] == 180
    assert request["query_policy"]["allowed_templates"] == [
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
    ]
    assert request["query_policy"]["initial_additional_sql_allowed"] is False
    assert request["query_policy"]["user_followup_sql_allowed"] is False
    assert request["interaction_stage"] == "initial_preparing"
    assert request["analysis_output_contract"]["required_fields"][2] == (
        "key_data_summary"
    )
    assert "followup_query_results" not in request


def test_initial_analysis_only_completes_after_check(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    summary = seed_fixed_key_data(manifest_path, manifest)
    workflow.atomic_json(manifest_path, manifest)
    analysis_path = tmp_path / "analysis.json"
    workflow.atomic_json(
        analysis_path,
        pending_analysis_payload(
            summary,
            "attempts/recommend_order_detail/001-template.json",
        ),
    )

    recorded = workflow.record_analysis(manifest_path, analysis_path)

    assert recorded["interaction"]["initial_attribution_completed"] is False
    assert recorded["interaction"]["phase"] == "initial_check_pending"
    assert recorded["interaction"]["turns"][0]["analysis_ref"].endswith(
        "turn-001-preliminary.json"
    )
    checked = workflow.check_manifest(manifest_path)
    assert checked["interaction"]["initial_attribution_completed"] is True
    assert checked["interaction"]["phase"] == "initial_completed"
    assert checked["interaction"]["turns"][0]["status"] == "completed"
    assert checked["preliminary_analysis"]["key_data_summary"] == summary


def test_turn_classifier_distinguishes_resume_followup_and_new_case(
    tmp_path: Path,
):
    _, manifest = prepare(tmp_path)
    assert workflow.classify_turn(manifest, "继续执行") == "initial_resume"

    complete_initial_interaction(manifest)
    assert workflow.classify_turn(manifest, "再核对一下订货量") == "followup"
    assert (
        workflow.classify_turn(
            manifest,
            "日期：2026-07-15，门店：深圳二十三店，物料：4045193，继续核对",
        )
        == "followup"
    )
    assert (
        workflow.classify_turn(manifest, "日期：2026-07-16，继续分析")
        == "new_case"
    )
    assert (
        workflow.classify_turn(manifest, "门店：北京七十五店，物料：4045193")
        == "new_case"
    )
    assert workflow.classify_turn(manifest, "新 case：请分析另一个问题") == "new_case"


def test_old_manifest_derives_completed_initial_interaction(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    manifest.pop("interaction")
    manifest.pop("preliminary_analysis")
    manifest["analysis"]["stage"] = "preliminary"
    manifest["analysis"]["status"] = "pending"

    interaction = workflow.ensure_interaction(manifest)

    assert interaction["initial_attribution_completed"] is True
    assert interaction["phase"] == "initial_completed"
    assert interaction["turns"][0]["status"] == "completed"


def test_key_data_summary_rejects_value_not_in_source_row(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    summary = seed_fixed_key_data(manifest_path, manifest)
    summary[0]["items"][0]["values"]["recommendnum"] = 999

    with pytest.raises(workflow.WorkflowError, match="does not match"):
        workflow.validate_key_data_summary(manifest_path, manifest, summary)


def test_key_data_summary_retains_empty_query_boundary(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    summary = seed_fixed_key_data(manifest_path, manifest)
    step = workflow.step_by_id(manifest, "inventory_flow")
    step["status"] = "empty_confirmed"
    step["row_count"] = 0
    artifact = manifest_path.parent / step["attempt_refs"][-1]
    workflow.atomic_json(artifact, {"rows": [], "returncode": 0, "stderr": ""})
    summary[1]["sources"][0]["status"] = "empty_confirmed"
    summary[1]["sources"][0]["row_count"] = 0
    summary[1]["items"] = []
    summary[1]["failure_boundary"] = "库存流水固定查询返回 0 行。"

    workflow.validate_key_data_summary(manifest_path, manifest, summary)


def test_analysis_request_builds_direct_local_text_recall_candidates(
    tmp_path: Path,
):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_count")
    artifact = "attempts/inventory_count/001-template.json"
    step.update(status="succeeded", attempt_refs=[artifact], row_count=1)
    manifest["query_attempts"] = [{"artifact_ref": artifact}]
    workflow.atomic_json(
        manifest_path.parent / artifact,
        {"rows": [{"sorting_inventory": 7, "available_stock": 5}]},
    )

    workflow.refresh_outputs(manifest_path, manifest)

    request = workflow.read_json(manifest_path.parent / "analysis_request.json")
    recall = request["text_recall_request"]
    paths = {item["path"] for item in recall["candidate_refs"]}
    assert recall["mode"] == "direct_local_text_recall"
    assert "knowledge/metric_links/sorting_inventory.md" in paths
    assert (
        "knowledge/table_schema/udi.ods_chain_scm_inventory_count_details_df.md"
        in paths
    )


def test_fixed_workflow_contains_the_four_supplied_queries(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    step_ids = {step["step_id"] for step in manifest["steps"] if step["required"]}
    assert step_ids == {
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
    }


def test_required_input_templates_use_supplied_sources_and_limit_20():
    sql_root = REPO_ROOT / "src/caseagent/attribution/resources/sql"
    count_sql = (sql_root / "inventory_count.sql").read_text(encoding="utf-8")
    flow_sql = (sql_root / "inventory_flow.sql").read_text(encoding="utf-8")
    detail_sql = (sql_root / "recommend_order_detail.sql").read_text(
        encoding="utf-8"
    )
    rollup_sql = (sql_root / "recommend_order_rollup.sql").read_text(
        encoding="utf-8"
    )
    attribution_sql = (sql_root / "sellout_attribution.sql").read_text(
        encoding="utf-8"
    )

    assert "udi.ods_chain_scm_inventory_count_details_df" in count_sql
    assert "BETWEEN '${start_date}' AND '${end_date}'" in count_sql
    assert "(${shop_filter})" in count_sql
    assert "LIMIT 20" in count_sql

    assert "udi.ods_chain_scm_material_change_record_hi" in flow_sql
    assert "BETWEEN '${start_date}' AND '${end_date}'" in flow_sql
    assert "(${flow_store_filter})" in flow_sql
    assert "shop_id" in flow_sql
    assert "LIMIT 20" in flow_sql

    for recommend_sql in (detail_sql, rollup_sql):
        assert "argo_2.ads_algo_material_recommend_check_df" in recommend_sql
        assert "'${comparison_order_date}11'" in recommend_sql
        assert "'${order_date}11'" in recommend_sql
        assert "recommendation_date" in recommend_sql
        assert "(${store_filter})" in recommend_sql
        assert "material_code = '${material_code}'" in recommend_sql
        assert "LIMIT 20" in recommend_sql
        assert "](http" not in recommend_sql

    assert (
        "argo_2.dwd_jxc_store_material_sellout_attribution_main_df"
        in attribution_sql
    )
    assert "ds = '${issue_date}'" in attribution_sql
    assert "adb_time = '${issue_date}'" in attribution_sql
    assert "(${attribution_store_filter})" in attribution_sql
    assert "material_code = '${material_code}'" in attribution_sql
    assert "LIMIT 20" in attribution_sql


def test_sql_asset_directory_contains_common_and_shortage_fixed_templates():
    sql_root = REPO_ROOT / "src/caseagent/attribution/resources/sql"
    paths = {
        path.relative_to(sql_root).as_posix()
        for path in sql_root.rglob("*.sql")
    }
    assert paths == {
        "inventory_count.sql",
        "inventory_flow.sql",
        "recommend_order_detail.sql",
        "recommend_order_rollup.sql",
        "sellout_attribution.sql",
    }


def test_all_template_result_limits_are_20_except_singleton_anchors():
    sql_root = REPO_ROOT / "src/caseagent/attribution/resources/sql"
    for path in sql_root.rglob("*.sql"):
        limits = [int(value) for value in re.findall(r"\bLIMIT\s+(\d+)", path.read_text(
            encoding="utf-8"
        ), flags=re.I)]
        assert limits
        assert set(limits) <= {1, 20}, path


def test_deduction_summary_adds_all_three_sources():
    summary = workflow.summarize_deduction(
        [
            {"deduction_source": "sales", "unit_name": "kg", "deduction_qty": 6.75},
            {"deduction_source": "collect", "unit_name": "kg", "deduction_qty": 1.0},
            {"deduction_source": "discard", "unit_name": "kg", "deduction_qty": 0.25},
        ]
    )
    assert summary["actual_deduction"] == pytest.approx(8.0)
    assert summary["missing_sources"] == []
    assert summary["units_consistent"] is True


def test_deduction_summary_rejects_mixed_units_for_confirmation():
    summary = workflow.summarize_deduction(
        [
            {"deduction_source": "sales", "unit_name": "kg", "deduction_qty": 1},
            {"deduction_source": "collect", "unit_name": "箱", "deduction_qty": 1},
            {"deduction_source": "discard", "unit_name": "kg", "deduction_qty": 0},
        ]
    )
    assert summary["units_consistent"] is False


def test_deduction_summary_does_not_treat_null_as_a_unit():
    summary = workflow.summarize_deduction(
        [
            {"deduction_source": "sales", "unit_name": None, "deduction_qty": 0},
            {"deduction_source": "collect", "unit_name": None, "deduction_qty": 0},
            {"deduction_source": "discard", "unit_name": None, "deduction_qty": 0},
        ]
    )
    assert summary["units"] == []
    assert summary["units_consistent"] is True


def test_query_catalog_contains_common_and_shortage_fixed_templates():
    steps = workflow.read_json(workflow.CATALOG_PATH)["steps"]
    assert set(steps) == {
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
        "sellout_attribution",
    }
    assert steps["sellout_attribution"]["case_types"] == ["shortage"]
    assert steps["sellout_attribution"]["required"] is True


def test_recommend_queries_use_t_minus_2_and_exact_store_filter(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    values = workflow.template_values(manifest)
    assert values["order_date"] == "20260713"
    assert values["comparison_order_date"] == "20260712"
    assert values["store_filter"] == "store_name = '深圳二十三店'"
    assert values["shop_filter"] == "shop_name = '深圳二十三店'"
    assert values["flow_store_filter"] == "shop_name = '深圳二十三店'"
    assert values["attribution_store_filter"] == "store_name = '深圳二十三店'"


def test_shop_id_is_preferred_for_all_fixed_store_filters(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    manifest["target"]["shop_id"] = "99123"
    values = workflow.template_values(manifest)
    assert values["store_filter"] == "shop_id = '99123'"
    assert values["shop_filter"] == "shop_id = '99123'"
    assert values["flow_store_filter"] == "shop_id = '99123'"
    assert values["attribution_store_filter"] == "pos_store_id = '99123'"


def test_dynamic_followup_sql_limit_is_capped_at_20(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    sql = """
SELECT ds, store_name, material_code, sell_num_hight
FROM argo_2.ads_algo_material_recommend_check_df
WHERE ds = '2026071311'
  AND store_name = '深圳二十三店'
  AND material_code = '4045193'
LIMIT 100
"""
    with pytest.raises(workflow.WorkflowError, match="between 1 and 20"):
        workflow.validate_dynamic_sql(
            manifest,
            sql,
            expected_columns=["sell_num_hight"],
            require_schema_columns=True,
        )


def test_all_four_templates_render_without_unresolved_parameters(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    values = workflow.template_values(manifest)
    catalog = workflow.read_json(workflow.CATALOG_PATH)["steps"]

    for step in manifest["steps"]:
        rendered = workflow.render_template(
            workflow.SQL_ROOT / catalog[step["step_id"]]["template"],
            values,
        )
        assert "${" not in rendered
        assert "{{" not in rendered
        assert "LIMIT 20" in rendered


def test_empty_fixed_result_is_ready_for_pending_analysis(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    for step in manifest["steps"]:
        if step["required"]:
            step["attempt_refs"] = [
                f"attempts/{step['step_id']}/001-template.json"
            ]
            step["status"] = "succeeded"
            workflow.atomic_json(
                manifest_path.parent / step["attempt_refs"][0],
                {"rows": [], "row_count": 0},
            )
    target = workflow.step_by_id(manifest, "inventory_flow")
    target["status"] = "empty_confirmed"

    workflow.refresh_outputs(manifest_path, manifest)

    saved = workflow.read_json(manifest_path)
    assert saved["coverage"]["zero_review_pending_steps"] == []
    assert saved["coverage"]["empty_steps"] == ["inventory_flow"]
    assert saved["final_status"] == "ready_pending"


def test_fifo_fact_uses_sales_collect_and_discard():
    fact = workflow.derive_fifo_fact(
        [{"due_to_expire_qty": 7}],
        {
            "sales_deduction": 3.65,
            "collect_deduction": 1.0,
            "discard_deduction": 2.5,
            "units": ["kg"],
            "units_consistent": True,
        },
        expired_rows=[{"expired_qty": 1, "unit_name": "kg"}],
        preceding_rows=[{"preceding_qty": 0, "unit_name": "kg"}],
    )
    assert fact["actual_deduction"] == pytest.approx(7.15)
    assert fact["expiry_qty"] == pytest.approx(7)
    assert fact["expired_qty"] == pytest.approx(1)
    assert fact["fifo_not_followed"] is True


def test_fifo_fact_does_not_treat_due_quantity_as_expired_remainder():
    fact = workflow.derive_fifo_fact(
        [{"due_to_expire_qty": 7}],
        {
            "sales_deduction": 7.0,
            "collect_deduction": 0.0,
            "discard_deduction": 0.0,
            "units": ["kg"],
            "units_consistent": True,
        },
    )
    assert fact["expiry_qty"] == pytest.approx(7)
    assert fact["expired_qty"] is None
    assert fact["fifo_not_followed"] is None
    assert fact["reason_code"] == "missing_preceding_batch_qty"


def test_empty_step_passes_check_with_only_fixed_attempt_artifact(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = manifest["steps"][0]
    step["status"] = "empty_confirmed"
    artifact = "attempts/inventory_count/001-template.json"
    step["attempt_refs"] = [artifact]
    workflow.atomic_json(
        manifest_path.parent / artifact,
        {"rows": [], "returncode": 0, "stderr": ""},
    )
    workflow.atomic_json(manifest_path, manifest)
    checked = workflow.check_manifest(manifest_path)
    assert checked["final_status"] == "not_ready"


def test_failed_step_cannot_pass_check_without_runner_artifact(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = manifest["steps"][0]
    step["status"] = "failed"
    workflow.atomic_json(manifest_path, manifest)
    with pytest.raises(workflow.WorkflowError, match="without a runner attempt"):
        workflow.check_manifest(manifest_path)


def test_fallback_requires_script_request_and_object_guards(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = manifest["steps"][0]
    with pytest.raises(workflow.WorkflowError, match="not requested"):
        workflow.validate_fallback_sql(
            manifest,
            step,
            "SELECT * FROM t WHERE ds='20260715' AND material_code='4045193' LIMIT 1",
        )
    step["fallback_ref"] = "fallback_requests/check_result.json"
    with pytest.raises(workflow.WorkflowError, match="exact shop_id"):
        workflow.validate_fallback_sql(
            manifest,
            step,
            "SELECT * FROM t WHERE ds='20260715' AND material_code='4045193' LIMIT 1",
        )


def test_repairable_fallback_error_requests_bounded_codex_revision(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_flow")
    step["fallback_ref"] = "fallback_requests/inventory_flow.json"
    artifact = "attempts/inventory_flow/001-fallback.json"
    workflow.atomic_json(
        manifest_path.parent / artifact,
        {
            "kind": "fallback",
            "returncode": 1,
            "stderr": (
                "ODPS-0130071: Semantic analysis exception - "
                "invalid operand type(s) TIMESTAMP,DATETIME"
            ),
            "rows": [],
        },
    )

    workflow.apply_fallback_result(
        manifest_path,
        manifest,
        step,
        returncode=1,
        rows=[],
        reference=artifact,
        max_revisions=3,
    )

    assert step["status"] == "failed"
    assert step["fallback_attempt_count"] == 1
    assert step["fallback_ref"] == "fallback_requests/inventory_flow.json"
    request = workflow.read_json(manifest_path.parent / step["fallback_ref"])
    assert request["reason"] == "fallback_query_failed_retryable"
    assert request["latest_error_ref"] == artifact
    assert request["retry_policy"] == {
        "attempts_used": 1,
        "max_attempts": 3,
        "next_attempt": 2,
        "remaining_attempts": 2,
    }


def test_fallback_stops_after_three_failed_revisions(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_flow")
    step["fallback_ref"] = "fallback_requests/inventory_flow.json"

    for attempt in range(1, 4):
        artifact = f"attempts/inventory_flow/{attempt:03d}-fallback.json"
        workflow.atomic_json(
            manifest_path.parent / artifact,
            {
                "kind": "fallback",
                "returncode": 1,
                "stderr": "ODPS-0130071: Semantic analysis exception",
                "rows": [],
            },
        )
        workflow.apply_fallback_result(
            manifest_path,
            manifest,
            step,
            returncode=1,
            rows=[],
            reference=artifact,
            max_revisions=3,
        )

    assert step["fallback_attempt_count"] == 3
    assert step["fallback_ref"] == ""
    assert "转人工处理" in step["observation"]


def test_fallback_zero_allows_three_revisions_then_reports_error(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_flow")
    step["fallback_ref"] = "fallback_requests/inventory_flow.json"

    for attempt in range(1, 4):
        artifact = f"attempts/inventory_flow/{attempt:03d}-fallback.json"
        workflow.atomic_json(
            manifest_path.parent / artifact,
            {
                "kind": "fallback",
                "returncode": 0,
                "stderr": "",
                "rows": [],
            },
        )
        workflow.apply_fallback_result(
            manifest_path,
            manifest,
            step,
            returncode=0,
            rows=[],
            reference=artifact,
            max_revisions=3,
        )
        if attempt < 3:
            request = workflow.read_json(
                manifest_path.parent / step["fallback_ref"]
            )
            assert request["reason"] == "fallback_zero_retryable"
            assert request["latest_attempt_ref"] == artifact

    assert step["fallback_attempt_count"] == 3
    assert step["fallback_ref"] == ""
    assert step["zero_review_status"] == "fallback_still_zero"
    assert "报错" in step["observation"]


def start_v1_followup(
    manifest_path: Path,
    manifest: dict,
    instruction: str = "继续查询高峰销量的对象值。",
) -> dict:
    complete_initial_interaction(manifest)
    workflow.atomic_json(manifest_path, manifest)
    return workflow.start_v1_followup(manifest_path, instruction)


def test_v1_followup_uses_restored_skill_and_script_chain(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    saved = start_v1_followup(manifest_path, manifest)
    turn = saved["interaction"]["turns"][-1]
    assert turn["entry_skill_ref"] == "skills/case-attribution/SKILL.md"
    assert turn["route_ref"] == "followups/turn-0002/route_hint.json"
    assert turn["ledger_ref"] == "followups/turn-0002/evidence_ledger.json"
    assert (manifest_path.parent / turn["route_ref"]).is_file()
    assert (manifest_path.parent / turn["ledger_ref"]).is_file()

    request = workflow.read_json(manifest_path.parent / "analysis_request.json")
    assert request["analysis_output_contract"]["stage"] == "restored_v1_followup"
    assert request["interaction_stage"] == "followup_v1_investigation"
    assert request["followup_reasoning_policy"]["stage_order"] == [
        "router",
        "query",
        "trace",
        "challenge",
        "draft",
        "review",
        "output",
    ]
    policy = request["followup_reasoning_policy"]
    assert policy["master_memory"] == "case_run.json"
    assert policy["turn_ledger_ref"] == turn["ledger_ref"]
    assert policy["entry_skill"] == "skills/case-attribution/SKILL.md"
    assert policy["script_chain"] == [
        "src/caseagent/attribution/route_hint.py",
        "src/caseagent/attribution/evidence_ledger.py",
        "src/caseagent/attribution/readonly_query.py",
        "src/caseagent/attribution/phase_context_packet.py",
        "src/caseagent/attribution/evidence_ledger.py check-final",
    ]
    assert "followup_query_results" not in request


def test_current_followup_query_commands_are_disabled(tmp_path: Path):
    parser = workflow.build_parser()
    choices = parser._subparsers._group_actions[0].choices
    assert "start-v1-followup" in choices
    assert "complete-v1-followup" in choices
    assert "request-followup-query" not in choices
    assert "run-followup-queries" not in choices
    with pytest.raises(workflow.WorkflowError, match="disabled"):
        workflow.request_additional_query(
            tmp_path / "case_run.json", tmp_path / "plan.json"
        )
    with pytest.raises(workflow.WorkflowError, match="disabled"):
        workflow.run_additional_queries(tmp_path / "case_run.json")


def test_multiple_v1_followups_reuse_case_and_isolate_ledgers(
    tmp_path: Path, monkeypatch
):
    manifest_path, manifest = prepare(tmp_path)
    first = start_v1_followup(manifest_path, manifest)
    first_turn = first["interaction"]["turns"][-1]
    first_ledger_path = manifest_path.parent / first_turn["ledger_ref"]
    first_ledger = workflow.read_json(first_ledger_path)
    first_ledger.update(
        phase="output",
        close_allowed=True,
        conclusion_status="pending",
        failure_boundary="对象证据仍有缺口。",
        stop_blockers=[],
    )
    workflow.atomic_json(first_ledger_path, first_ledger)
    output_path = manifest_path.parent / "followups/turn-0002/output.md"
    output_path.write_text("待确认结论", encoding="utf-8")

    def checked(_script, *arguments):
        assert arguments[0] == "check-final"
        return subprocess.CompletedProcess(
            arguments,
            0,
            stdout=json.dumps(first_ledger, ensure_ascii=False),
            stderr="",
        )

    monkeypatch.setattr(workflow, "run_v1_script", checked)
    completed = workflow.complete_v1_followup(manifest_path, output_path)
    assert completed["interaction"]["turns"][-1]["status"] == "completed"
    assert completed["interaction"]["turns"][-1]["check_final_ref"].endswith(
        "check_final.json"
    )

    monkeypatch.undo()
    third_turn = workflow.start_v1_followup(
        manifest_path, "第三轮继续核对低峰销量。"
    )
    latest = third_turn["interaction"]["turns"][-1]
    assert third_turn["case_id"] == "expiry-4045193"
    assert third_turn["interaction"]["turn_count"] == 3
    assert latest["turn_no"] == 3
    assert latest["ledger_ref"] == "followups/turn-0003/evidence_ledger.json"
    assert latest["ledger_ref"] != first_turn["ledger_ref"]
    assert first_ledger_path.is_file()
    assert (manifest_path.parent / latest["ledger_ref"]).is_file()


def test_record_analysis_cannot_close_v1_followup(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    start_v1_followup(manifest_path, manifest)
    analysis_path = manifest_path.parent / "followups/turn-0002/final.json"
    workflow.atomic_json(
        analysis_path,
        {
            "stage": "final",
            "status": "pending",
            "reasons": [
                {
                    "reason_type": "operational_action",
                    "title": "待确认",
                    "business_explanation": "证据尚未闭合。",
                    "evidence_refs": [],
                    "code_refs": [],
                }
            ],
            "recalled_text_refs": [],
            "supplementary_query_suggestions": [],
            "next_validation": "继续按 ledger 补证据。",
            "failure_boundary": "本轮尚未完成。",
        },
    )
    with pytest.raises(workflow.WorkflowError, match="complete-v1-followup"):
        workflow.record_analysis(manifest_path, analysis_path)


def test_case_interaction_files_are_isolated(tmp_path: Path):
    first_path, first = workflow.prepare_manifest(
        prompt=PROMPT,
        case_id="case-one",
        output_dir=tmp_path / "case-one",
    )
    second_path, second = workflow.prepare_manifest(
        prompt=PROMPT,
        case_id="case-two",
        output_dir=tmp_path / "case-two",
    )
    complete_initial_interaction(first)
    workflow.atomic_json(first_path, first)

    unchanged = workflow.read_json(second_path)
    assert unchanged["case_id"] == "case-two"
    assert unchanged["interaction"]["initial_attribution_completed"] is False
    assert unchanged["interaction"]["turn_count"] == 1


def test_non_sql_fallback_error_does_not_retry(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_flow")
    step["fallback_ref"] = "fallback_requests/inventory_flow.json"
    artifact = "attempts/inventory_flow/001-fallback.json"
    workflow.atomic_json(
        manifest_path.parent / artifact,
        {
            "kind": "fallback",
            "returncode": 1,
            "stderr": "Authentication failed for configured ODPS account",
            "rows": [],
        },
    )

    workflow.apply_fallback_result(
        manifest_path,
        manifest,
        step,
        returncode=1,
        rows=[],
        reference=artifact,
        max_revisions=3,
    )

    assert step["fallback_ref"] == ""
    assert "非 SQL 可修正错误" in step["observation"]


def test_legacy_fallback_cannot_be_resumed(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_flow")
    step["status"] = "failed"
    artifact = "attempts/inventory_flow/001-fallback.json"
    step["attempt_refs"] = [artifact]
    workflow.atomic_json(
        manifest_path.parent / artifact,
        {
            "kind": "fallback",
            "returncode": 1,
            "stderr": (
                "ODPS-0130071: Semantic analysis exception - "
                "invalid operand type(s) TIMESTAMP,DATETIME"
            ),
            "rows": [],
        },
    )
    workflow.atomic_json(manifest_path, manifest)

    with pytest.raises(workflow.WorkflowError, match="Fallback SQL is disabled"):
        workflow.resume_fallback(manifest_path, "inventory_flow")


def test_execute_sql_records_subprocess_timeout(tmp_path: Path, monkeypatch):
    manifest_path, manifest = prepare(tmp_path)
    step = manifest["steps"][0]

    def expire(*args, **kwargs):
        raise subprocess.TimeoutExpired(args[0], timeout=35, output="", stderr="")

    monkeypatch.setattr(workflow.subprocess, "run", expire)
    returncode, rows, reference = workflow.execute_sql(
        manifest_path,
        manifest,
        step,
        "SELECT * FROM t WHERE ds='20260715' LIMIT 1",
        kind="template",
        timeout_sec=30,
        subprocess_grace_sec=5,
    )

    artifact = workflow.read_json(manifest_path.parent / reference)
    assert returncode == workflow.QUERY_TIMEOUT_RETURNCODE
    assert rows == []
    assert artifact["timed_out"] is True
    assert artifact["timeout_seconds"] == 30


def test_execute_sql_enables_strict_template_mode(tmp_path: Path, monkeypatch):
    manifest_path, manifest = prepare(tmp_path)
    step = manifest["steps"][0]
    observed = {}

    def succeed(command, **_kwargs):
        observed["command"] = command
        return subprocess.CompletedProcess(command, 0, stdout="", stderr="")

    monkeypatch.setattr(workflow.subprocess, "run", succeed)
    workflow.execute_sql(
        manifest_path,
        manifest,
        step,
        "SELECT material_code FROM t WHERE ds='20260715' LIMIT 20",
        kind="template",
        timeout_sec=30,
    )

    assert "--strict-sql" in observed["command"]


def test_template_batch_runs_independent_queries_in_parallel(tmp_path: Path, monkeypatch):
    manifest_path, manifest = prepare(tmp_path)
    manifest["target"]["shop_id"] = "shop-1"
    catalog = workflow.read_json(workflow.CATALOG_PATH)
    steps = [
        workflow.step_by_id(manifest, "inventory_count"),
        workflow.step_by_id(manifest, "inventory_flow"),
    ]
    active = 0
    max_active = 0
    active_lock = threading.Lock()

    def fake_execute(
        manifest_path,
        manifest,
        step,
        sql,
        *,
        kind,
        timeout_sec,
        subprocess_grace_sec,
        attempt_lock,
    ):
        nonlocal active, max_active
        with active_lock:
            active += 1
            max_active = max(max_active, active)
        time.sleep(0.05)
        with active_lock:
            active -= 1
        with attempt_lock:
            reference = workflow.write_attempt(
                manifest_path,
                manifest,
                step=step,
                kind=kind,
                sql=sql,
                returncode=0,
                stdout='{"value": 1}\n',
                stderr="",
                rows=[{"value": 1}],
                started_at="2026-07-23T00:00:00+08:00",
                duration_seconds=0.05,
                timeout_seconds=timeout_sec,
            )
        return 0, [{"value": 1}], reference

    monkeypatch.setattr(workflow, "execute_sql", fake_execute)
    workflow.run_template_batch(
        manifest_path,
        manifest,
        [(step, catalog["steps"][step["step_id"]]) for step in steps],
        rules={
            "template_timeout_sec": 30,
            "diagnostic_timeout_sec": 15,
            "fallback_timeout_sec": 45,
            "subprocess_grace_sec": 5,
            "max_parallel_queries": 8,
        },
        attempt_lock=threading.Lock(),
    )

    assert max_active >= 2
    assert all(step["status"] == "succeeded" for step in steps)


def test_run_manifest_schedules_each_required_template_once(
    tmp_path: Path, monkeypatch
):
    manifest_path, manifest = prepare(tmp_path)
    manifest["target"]["shop_id"] = "shop-1"
    workflow.atomic_json(manifest_path, manifest)
    scheduled: list[str] = []
    batches: list[list[str]] = []

    def fake_batch(
        manifest_path,
        manifest,
        jobs,
        *,
        rules,
        attempt_lock,
    ):
        batches.append([step["step_id"] for step, _ in jobs])
        for step, _ in jobs:
            scheduled.append(step["step_id"])
            step["status"] = "failed"

    monkeypatch.setattr(workflow, "run_template_batch", fake_batch)
    saved = workflow.run_manifest(manifest_path)

    assert len(scheduled) == len(set(scheduled))
    assert set(scheduled) == {
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
    }
    assert len(batches) == 1
    assert set(batches[0]) == {step["step_id"] for step in saved["steps"]}


def test_template_timeout_is_retained_without_fallback(tmp_path: Path, monkeypatch):
    manifest_path, manifest = prepare(tmp_path)
    manifest["target"]["shop_id"] = "shop-1"
    step = workflow.step_by_id(manifest, "inventory_count")
    definition = workflow.read_json(workflow.CATALOG_PATH)["steps"]["inventory_count"]

    def fake_timeout(
        manifest_path,
        manifest,
        step,
        sql,
        *,
        kind,
        timeout_sec,
        subprocess_grace_sec,
        attempt_lock,
    ):
        with attempt_lock:
            reference = workflow.write_attempt(
                manifest_path,
                manifest,
                step=step,
                kind=kind,
                sql=sql,
                returncode=workflow.QUERY_TIMEOUT_RETURNCODE,
                stdout="",
                stderr="Query timed out",
                rows=[],
                started_at="2026-07-23T00:00:00+08:00",
                duration_seconds=timeout_sec,
                timeout_seconds=timeout_sec,
            )
        return workflow.QUERY_TIMEOUT_RETURNCODE, [], reference

    monkeypatch.setattr(workflow, "execute_sql", fake_timeout)
    workflow.run_template_batch(
        manifest_path,
        manifest,
        [(step, definition)],
        rules={
            "template_timeout_sec": 30,
            "diagnostic_timeout_sec": 15,
            "fallback_timeout_sec": 45,
            "subprocess_grace_sec": 5,
            "max_parallel_queries": 8,
        },
        attempt_lock=threading.Lock(),
    )

    assert step["status"] == "timed_out"
    assert step["fallback_ref"] == ""
    assert len(step["attempt_refs"]) == 1
    assert "不生成或执行补查 SQL" in step["observation"]


def test_zero_rows_are_retained_without_diagnostics_or_rewrite(
    tmp_path: Path, monkeypatch
):
    manifest_path, manifest = prepare(tmp_path)
    manifest["target"]["shop_id"] = "shop-1"
    step = workflow.step_by_id(manifest, "inventory_flow")
    definition = workflow.read_json(workflow.CATALOG_PATH)["steps"]["inventory_flow"]

    def fake_zero(
        manifest_path,
        manifest,
        step,
        sql,
        *,
        kind,
        timeout_sec,
        subprocess_grace_sec,
        attempt_lock,
    ):
        rows = []
        stdout = ""
        with attempt_lock:
            reference = workflow.write_attempt(
                manifest_path,
                manifest,
                step=step,
                kind=kind,
                sql=sql,
                returncode=0,
                stdout=stdout,
                stderr="",
                rows=rows,
                started_at="2026-07-23T00:00:00+08:00",
                duration_seconds=0.01,
                timeout_seconds=timeout_sec,
            )
        return 0, rows, reference

    monkeypatch.setattr(workflow, "execute_sql", fake_zero)
    workflow.run_template_batch(
        manifest_path,
        manifest,
        [(step, definition)],
        rules={
            "template_timeout_sec": 30,
            "diagnostic_timeout_sec": 15,
            "fallback_timeout_sec": 45,
            "subprocess_grace_sec": 5,
            "max_parallel_queries": 8,
        },
        attempt_lock=threading.Lock(),
    )

    assert step["status"] == "empty_confirmed"
    assert step["diagnostic_refs"] == []
    assert step["fallback_ref"] == ""
    assert len(step["attempt_refs"]) == 1
    assert "不运行诊断或补查 SQL" in step["observation"]


def test_zero_review_and_rewrite_route_is_disabled(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    step = workflow.step_by_id(manifest, "inventory_flow")
    artifact = "attempts/inventory_flow/001-template.json"
    step["status"] = "zero_review_pending"
    step["attempt_refs"] = [artifact]
    step["zero_review_kind"] = "all_measures_zero"
    step["zero_review_status"] = "pending"
    step["zero_review_ref"] = "zero_review_requests/inventory_flow.json"
    manifest["query_attempts"] = [{"artifact_ref": artifact}]
    workflow.atomic_json(
        manifest_path.parent / artifact,
        {"rows": [], "stderr": "", "returncode": 0},
    )
    workflow.atomic_json(manifest_path, manifest)
    review_path = tmp_path / "rewrite_review.json"
    workflow.atomic_json(
        review_path,
        {
            "reviews": [
                {
                    "step_id": "inventory_flow",
                    "decision": "rewrite",
                    "explanation": "三项为 0，但核查表已有出库，当前模板口径冲突。",
                    "evidence_refs": [artifact],
                }
            ]
        },
    )

    with pytest.raises(workflow.WorkflowError, match="Zero-result SQL review is disabled"):
        workflow.record_zero_reviews(manifest_path, review_path)


def test_manifest_has_no_global_legacy_ledger(tmp_path: Path):
    _, manifest = prepare(tmp_path)
    assert "legacy_evidence_ledger_ref" not in manifest


def test_confirmed_system_reason_requires_code_evidence(tmp_path: Path):
    manifest_path, manifest = prepare(tmp_path)
    artifact = "attempts/check_result/001-template.json"
    manifest["query_attempts"] = [{"artifact_ref": artifact}]
    workflow.atomic_json(manifest_path, manifest)
    analysis_path = tmp_path / "analysis.json"
    workflow.atomic_json(
        analysis_path,
        {
            "status": "confirmed",
            "recalled_text_refs": [
                {
                    "path": "knowledge/metric_links/recommendnum.md",
                    "purpose": "确认推荐量口径",
                    "finding": "推荐量来自订货策略链路。",
                }
            ],
            "reasons": [
                {
                    "reason_type": "system_mechanism",
                    "title": "推荐机制异常",
                    "business_explanation": "输入变化传导至推荐。",
                    "evidence_refs": [artifact],
                    "code_refs": [],
                }
            ],
        },
    )
    with pytest.raises(workflow.WorkflowError, match="needs code evidence"):
        workflow.record_analysis(manifest_path, analysis_path)


def test_record_preliminary_analysis_persists_agent_executable_continuation(
    tmp_path: Path,
):
    manifest_path, manifest = prepare(tmp_path)
    artifact = "attempts/check_result/001-template.json"
    manifest["query_attempts"] = [{"artifact_ref": artifact}]
    key_data_summary = seed_fixed_key_data(manifest_path, manifest)
    workflow.atomic_json(manifest_path, manifest)
    analysis_path = tmp_path / "analysis.json"
    workflow.atomic_json(
        analysis_path,
        {
            "stage": "preliminary",
            "status": "pending",
            "preliminary_conclusion": "订货量低于推荐量，可能导致后续可用库存不足。",
            "key_data_summary": key_data_summary,
            "reasons": [
                {
                    "reason_type": "operational_action",
                    "title": "实际订货少于建议量",
                    "business_explanation": "固定核查结果显示订货环节发生减量。",
                    "evidence_refs": [artifact],
                    "code_refs": [],
                }
            ],
            "recalled_text_refs": [
                {
                    "path": "knowledge/metric_links/recommendnum.md",
                    "purpose": "确认推荐量口径",
                    "finding": "推荐量用于对比门店实际订货动作。",
                }
            ],
            "supplementary_query_suggestions": [],
            "next_validation": (
                "下一轮我可以核验 T-2 订货窗口的修改日志，"
                "从而确认减量动作的时间、操作对象和触发原因。"
            ),
            "failure_boundary": "尚未取得订货修改日志，不能确认减量原因。",
        },
    )

    saved = workflow.record_analysis(manifest_path, analysis_path)

    assert saved["analysis"]["stage"] == "preliminary"
    assert saved["analysis"]["status"] == "pending"
    assert saved["analysis"]["preliminary_conclusion"].startswith("订货量低于")
    assert saved["analysis"]["recalled_text_refs"][0]["path"].startswith("knowledge/")
    assert saved["analysis"]["supplementary_query_suggestions"] == []
    assert saved["analysis"]["next_validation"].startswith("下一轮我可以")


def test_preliminary_analysis_rejects_passive_missing_evidence_handoff(
    tmp_path: Path,
):
    manifest_path, manifest = prepare(tmp_path)
    artifact = "attempts/check_result/001-template.json"
    manifest["query_attempts"] = [{"artifact_ref": artifact}]
    key_data_summary = seed_fixed_key_data(manifest_path, manifest)
    workflow.atomic_json(manifest_path, manifest)
    analysis_path = tmp_path / "analysis.json"
    payload = pending_analysis_payload(key_data_summary, artifact)
    payload["next_validation"] = "目前缺少订货修改日志，需要人工进一步核验。"
    workflow.atomic_json(analysis_path, payload)

    with pytest.raises(
        workflow.WorkflowError,
        match="next_validation must start with '下一轮我可以'",
    ):
        workflow.record_analysis(manifest_path, analysis_path)


def test_preliminary_analysis_rejects_automatic_supplementary_query_direction(
    tmp_path: Path,
):
    manifest_path, manifest = prepare(tmp_path)
    artifact = "attempts/check_result/001-template.json"
    manifest["query_attempts"] = [{"artifact_ref": artifact}]
    key_data_summary = seed_fixed_key_data(manifest_path, manifest)
    workflow.atomic_json(manifest_path, manifest)
    analysis_path = tmp_path / "analysis.json"
    workflow.atomic_json(
        analysis_path,
        {
            "stage": "preliminary",
            "status": "pending",
            "preliminary_conclusion": "当前只能形成待确认结论。",
            "key_data_summary": key_data_summary,
            "reasons": [
                {
                    "reason_type": "operational_action",
                    "title": "证据链尚未闭合",
                    "business_explanation": "固定查数已定位差异，但缺少动作记录。",
                    "evidence_refs": [artifact],
                    "code_refs": [],
                }
            ],
            "recalled_text_refs": [
                {
                    "path": "knowledge/metric_links/recommendnum.md",
                    "purpose": "确认推荐量口径",
                    "finding": "推荐量不能单独证明运营动作。",
                }
            ],
            "supplementary_query_suggestions": [
                {
                    "direction": "补查订货修改记录",
                    "why": "当前只能看到推荐量与实际订货量的差异。",
                    "target_evidence": "减量操作人、操作时间和修改前后数量。",
                }
            ],
            "next_validation": (
                "下一轮我可以补查订货动作记录，从而确认修改前后数量和操作来源。"
            ),
            "failure_boundary": "缺少操作日志。",
        },
    )

    with pytest.raises(workflow.WorkflowError, match="Automatic supplementary SQL is disabled"):
        workflow.record_analysis(manifest_path, analysis_path)
