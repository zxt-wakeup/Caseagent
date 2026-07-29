from __future__ import annotations

import json
from datetime import date
from pathlib import Path

import pytest


from caseagent.attribution import case_workflow as workflow
from caseagent.attribution import dispatch_case as dispatcher
from caseagent.attribution import validate_case_profile as validator


def profile(*, case_type: str = "expiry", route_id: str = "ops_expiry") -> dict:
    prompts = {
        "expiry": "日期：2026-07-15，门店：深圳二十三店，物料：4045193，库存过期。",
        "shortage": "日期：2026-07-15，门店：深圳二十三店，物料：4045193，现场缺货。",
        "backlog": "日期：2026-07-15，门店：深圳二十三店，物料：4045193，库存积压。",
        "unsupported": "日期：2026-07-15，门店：深圳二十三店，物料：4045193，数据异常。",
    }
    routing = {
        "expiry": ("ops_open_goods", "ops_expiry", "expiry"),
        "shortage": ("ops_open_goods", "ops_shortage", "actual_shortage"),
        "backlog": ("ops_open_goods", "ops_backlog", "backlog"),
        "unsupported": (
            "ordinary_replenishment",
            "unsupported",
            "recommendation_anomaly",
        ),
    }
    followup_route_id, initial_route_id, case_family = routing[case_type]
    return {
        "version": 1,
        "case_id": "profile-4045193",
        "raw_prompt": prompts[case_type],
        "domain": "ops_inventory",
        "case_type": case_type,
        "route_id": route_id,
        "routing": {
            "followup_route_id": followup_route_id,
            "initial_route_id": initial_route_id,
            "case_family": case_family,
            "mapping_reason": "测试用确定性路由映射。",
        },
        "phenomenon": "门店物料到期后仍有剩余",
        "issue_date": "20260715",
        "store": {"name": "深圳二十三店", "shop_id": ""},
        "material": {"code": "4045193", "name": ""},
        "user_claims": ["用户反馈过期 1kg"],
        "date_alignment": {
            "result_date": "20260715",
            "decision_date": "20260713",
            "comparison_decision_date": "20260712",
            "primary_date": "20260715",
            "primary_date_role": "result_date",
            "reason": "用户描述的是7月15日发生库存过期，日期属于经营结果日。",
        },
        "required_evidence_groups": ["ops_common"],
        "subject_refs": [],
        "routing_confidence": "high",
        "unresolved_fields": [],
    }


def write_profile(tmp_path: Path, value: dict) -> Path:
    path = tmp_path / "case_profile.json"
    path.write_text(json.dumps(value, ensure_ascii=False), encoding="utf-8")
    return path


def test_profile_requires_route_and_t_minus_2_alignment():
    value = profile()
    assert validator.validate_profile(value)["route_id"] == "ops_expiry"
    value["date_alignment"]["decision_date"] = "20260714"
    with pytest.raises(validator.ProfileError, match="T-2"):
        validator.validate_profile(value)


def test_recommendation_date_is_aligned_as_decision_date(tmp_path: Path):
    prompt = (
        "看一下北京七十五店的4732552 娃娃菜（小），这个物料20260628号"
        "还正常在推荐，20260629号就不给推荐了，状态变成了异常"
    )
    value = validator.infer_profile(prompt)
    value["case_id"] = "profile-4732552"

    validated = validator.validate_profile(value)
    profile_path = write_profile(tmp_path, value)
    _, manifest = workflow.prepare_manifest(
        case_profile=profile_path,
        output_dir=tmp_path / "run",
    )

    assert validated["issue_date"] == "20260701"
    assert validated["case_type"] == "unsupported"
    assert validated["route_id"] == "unsupported"
    assert validated["routing"]["followup_route_id"] == "ordinary_replenishment"
    assert validated["date_alignment"]["decision_date"] == "20260629"
    assert validated["date_alignment"]["comparison_decision_date"] == "20260628"
    assert manifest["date_windows"]["decision_date"] == "20260629"
    assert manifest["date_windows"]["comparison_decision_date"] == "20260628"
    assert workflow.template_values(manifest)["order_date"] == "20260629"
    assert workflow.template_values(manifest)["comparison_order_date"] == "20260628"
    assert {step["step_id"] for step in manifest["steps"]} == {
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
    }

    values = workflow.template_values(manifest)
    for template in ("recommend_order_detail.sql", "recommend_order_rollup.sql"):
        rendered = workflow.render_template(workflow.SQL_ROOT / template, values)
        assert "'2026062811'" in rendered
        assert "'2026062911'" in rendered

    workflow.refresh_outputs(profile_path.parent / "run/case_run.json", manifest)
    request = workflow.read_json(profile_path.parent / "run/analysis_request.json")
    assert request["route_id"] == "unsupported"
    assert request["analysis_output_contract"]["date_comparison"] == {
        "required": True,
        "abnormal_decision_date": "20260629",
        "comparison_decision_date": "20260628",
        "source_steps": [
            "recommend_order_detail",
            "recommend_order_rollup",
        ],
        "instruction": (
            "必须先比较正常对照日与异常日的同店同料推荐对象；"
            "不得用 T-2 的单日库存覆盖解释替代用户陈述的推荐状态变化。"
        ),
    }


def test_yearless_recommendation_date_uses_request_time_year():
    prompt = (
        "西安二十店 3729397 十秒牛肉，这个店物料7.16推荐了50公斤，"
        "参考销量和参考订货基本日均在5公斤左右"
    )

    value = validator.infer_profile(
        prompt,
        reference_date=date(2026, 7, 28),
    )
    validated = validator.validate_profile(
        value,
        reference_date=date(2026, 7, 28),
    )

    assert validated["date_alignment"]["primary_date"] == "20260716"
    assert validated["date_alignment"]["decision_date"] == "20260716"
    assert validated["date_alignment"]["comparison_decision_date"] == "20260715"
    assert validated["date_alignment"]["result_date"] == "20260718"
    assert validated["issue_date"] == "20260718"
    assert validated["store"]["name"] == "西安二十店"
    assert validated["material"]["code"] == "3729397"


def test_yearless_audit_date_and_unlabeled_target_use_request_time_year():
    prompt = (
        "7.10核查系统数据 北京七十二店 4066304 "
        "翡翠绿笋（纤多多，固形物≥50%，1KG*10包/箱）高峰销量3.21 "
        "需要看一下计算逻辑"
    )

    value = validator.infer_profile(
        prompt,
        reference_date=date(2026, 7, 28),
    )

    assert value["date_alignment"]["primary_date"] == "20260710"
    assert value["date_alignment"]["decision_date"] == "20260710"
    assert value["date_alignment"]["result_date"] == "20260712"
    assert value["store"]["name"] == "北京七十二店"
    assert value["material"]["code"] == "4066304"


def test_profile_accepts_store_label_with_natural_language_copula():
    prompt = (
        "2026年7月10日核查系统数据，门店名称为北京七十二店，"
        "物料编码为4066304，高峰销量3.21公斤"
    )

    value = validator.infer_profile(prompt)

    assert value["store"]["name"] == "北京七十二店"
    assert value["material"]["code"] == "4066304"


def test_yearless_chinese_date_uses_request_time_year():
    prompt = "日期：7月16日，门店：深圳二十三店，物料：4045193，库存过期。"

    value = validator.infer_profile(
        prompt,
        reference_date=date(2026, 7, 28),
    )

    assert value["date_alignment"]["primary_date"] == "20260716"
    assert value["date_alignment"]["decision_date"] == "20260714"


def test_yearless_dates_roll_forward_across_new_year():
    prompt = (
        "北京七十五店的4732552 娃娃菜，12.31推荐正常，"
        "1.1推荐状态异常"
    )

    value = validator.infer_profile(
        prompt,
        reference_date=date(2026, 12, 31),
    )

    assert value["date_alignment"]["comparison_decision_date"] == "20261231"
    assert value["date_alignment"]["decision_date"] == "20270101"
    assert value["issue_date"] == "20270103"


def test_decimal_quantity_is_not_mistaken_for_yearless_date():
    prompt = (
        "西安二十店 3729397 十秒牛肉，日均销量7.16公斤，"
        "7.18推荐了50公斤"
    )

    values = validator.prompt_dates(
        prompt,
        reference_date=date(2026, 7, 28),
    )

    assert [value.strftime("%Y%m%d") for value in values] == ["20260718"]


def test_recommendation_status_change_cannot_use_shortage_route():
    prompt = (
        "看一下北京七十五店的4732552 娃娃菜（小），这个物料20260628号"
        "还正常在推荐，20260629号就不给推荐了，状态变成了异常"
    )
    value = validator.infer_profile(prompt)
    value["case_type"] = "shortage"
    value["route_id"] = "ops_shortage"
    value["routing"]["initial_route_id"] = "ops_shortage"
    value["routing"]["case_family"] = "actual_shortage"

    with pytest.raises(validator.ProfileError, match="不等于真实缺货"):
        validator.validate_profile(value)


def test_profile_rejects_primary_date_role_mismatch():
    value = profile()
    value["date_alignment"]["primary_date"] = "20260713"

    with pytest.raises(validator.ProfileError, match="业务日期不一致"):
        validator.validate_profile(value)


def test_profile_requires_date_semantic_reason():
    value = profile()
    value["date_alignment"]["reason"] = " "

    with pytest.raises(validator.ProfileError, match="判断依据"):
        validator.validate_profile(value)


def test_profile_draft_may_omit_controller_generated_case_id():
    value = profile()
    del value["case_id"]
    assert "case_id" not in validator.validate_profile(value)


def test_profile_rejects_route_type_mismatch():
    with pytest.raises(validator.ProfileError, match="不匹配"):
        validator.validate_profile(profile(case_type="backlog", route_id="ops_expiry"))


def test_unsupported_dispatch_prepares_the_four_fixed_queries(tmp_path: Path):
    value = profile(case_type="unsupported", route_id="unsupported")
    value["store"] = {"name": "深圳二十三店", "shop_id": "99123"}
    path = write_profile(tmp_path, value)
    result = dispatcher.dispatch(path, tmp_path / "runs", run=False)
    assert result["status"] == "prepared"
    assert result["executor"] == "case-attribution"
    run_dir = Path(result["run_dir"])
    assert run_dir.parent == tmp_path / "runs"
    manifest = workflow.read_json(run_dir / "case_run.json")
    assert manifest["route_id"] == "unsupported"
    assert {step["step_id"] for step in manifest["steps"]} == {
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
    }


def test_unsupported_profile_without_query_object_keys_is_rejected():
    value = profile(case_type="unsupported", route_id="unsupported")
    value["store"] = {"name": "", "shop_id": ""}
    value["material"] = {"code": "", "name": ""}
    with pytest.raises(validator.ProfileError, match="门店名称或 shop_id"):
        validator.validate_profile(value)


def test_unsupported_dispatch_with_run_executes_the_fixed_workflow(
    tmp_path: Path, monkeypatch
):
    path = write_profile(
        tmp_path,
        profile(case_type="unsupported", route_id="unsupported"),
    )
    calls: list[Path] = []

    class FakeWorkflow:
        prepare_manifest = staticmethod(workflow.prepare_manifest)

        @staticmethod
        def run_manifest(manifest_path):
            calls.append(Path(manifest_path))
            return workflow.read_json(manifest_path)

    monkeypatch.setattr(dispatcher, "_load_workflow", lambda: FakeWorkflow)
    result = dispatcher.dispatch(path, tmp_path / "runs", run=True)

    assert result["status"] == "ran"
    assert calls == [Path(result["run_dir"]) / "case_run.json"]


def test_dispatch_allocates_a_new_business_object_case_id_each_time(tmp_path: Path):
    value = profile()
    path = write_profile(tmp_path, value)

    first = dispatcher.dispatch(path, tmp_path / "runs", run=False)
    second = dispatcher.dispatch(path, tmp_path / "runs", run=False)

    assert first["case_id"] != second["case_id"]
    assert first["case_id"] != value["case_id"]
    assert first["case_id"].startswith("expiry-20260715-store-")
    assert "-4045193-" in first["case_id"]
    assert Path(first["run_dir"]).parent == tmp_path / "runs"
    assert Path(second["run_dir"]).parent == tmp_path / "runs"
    assert json.loads(
        (Path(first["run_dir"]) / "case_profile.json").read_text(encoding="utf-8")
    )["case_id"] == first["case_id"]
    assert json.loads(
        (Path(second["run_dir"]) / "case_run.json").read_text(encoding="utf-8")
    )["case_id"] == second["case_id"]


@pytest.mark.parametrize(
    ("case_type", "route_id"),
    [
        ("expiry", "ops_expiry"),
        ("shortage", "ops_shortage"),
        ("backlog", "ops_backlog"),
        ("unsupported", "unsupported"),
    ],
)
def test_all_routes_use_common_steps_and_shortage_adds_attribution(
    tmp_path: Path, case_type: str, route_id: str
):
    path = write_profile(
        tmp_path,
        profile(case_type=case_type, route_id=route_id),
    )
    _, manifest = workflow.prepare_manifest(
        case_profile=path,
        output_dir=tmp_path / "run",
    )
    assert manifest["route_id"] == route_id
    expected_steps = {
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
    }
    if case_type == "shortage":
        expected_steps.add("sellout_attribution")
    assert {step["step_id"] for step in manifest["steps"]} == expected_steps

    expected_groups = [
        "recommendation_fulfillment",
        "inventory_flow",
        "inventory_count",
    ]
    if case_type == "shortage":
        expected_groups.insert(0, "shortage_attribution")
    assert list(workflow.key_data_group_steps(manifest)) == expected_groups


def test_shortage_analysis_contract_requires_attribution_group(tmp_path: Path):
    path = write_profile(
        tmp_path,
        profile(case_type="shortage", route_id="ops_shortage"),
    )
    manifest_path, manifest = workflow.prepare_manifest(
        case_profile=path,
        output_dir=tmp_path / "run",
    )

    workflow.refresh_outputs(manifest_path, manifest)
    request = workflow.read_json(manifest_path.parent / "analysis_request.json")

    assert request["query_policy"]["allowed_templates"] == [
        "inventory_count",
        "inventory_flow",
        "recommend_order_detail",
        "recommend_order_rollup",
        "sellout_attribution",
    ]
    assert request["analysis_output_contract"]["key_data_summary"][
        "required_group_order"
    ] == [
        "shortage_attribution",
        "recommendation_fulfillment",
        "inventory_flow",
        "inventory_count",
    ]
    assert request["analysis_output_contract"]["pending_continuation"] == {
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
    }
    assert len(request["fixed_query_results"]) == 5


def test_v1_followup_requires_preliminary_analysis(tmp_path: Path):
    path = write_profile(tmp_path, profile())
    manifest_path, _ = workflow.prepare_manifest(
        case_profile=path, output_dir=tmp_path / "run"
    )

    with pytest.raises(workflow.WorkflowError, match="completed initial attribution"):
        workflow.start_v1_followup(
            manifest_path, "继续核对订货修改前后的数量。"
        )


def test_v1_followup_creates_per_turn_ledger_after_initial_analysis(tmp_path: Path):
    path = write_profile(tmp_path, profile())
    manifest_path, manifest = workflow.prepare_manifest(
        case_profile=path, output_dir=tmp_path / "run"
    )
    manifest["analysis"]["stage"] = "preliminary"
    manifest["analysis"]["status"] = "pending"
    manifest["interaction"]["initial_attribution_completed"] = True
    manifest["interaction"]["phase"] = "initial_completed"
    manifest["interaction"]["turns"][0]["status"] = "completed"
    workflow.atomic_json(manifest_path, manifest)

    saved = workflow.start_v1_followup(
        manifest_path, "继续核对订货修改前后的数量。"
    )

    turn = saved["interaction"]["turns"][-1]
    assert saved["interaction"]["turn_count"] == 2
    assert saved["interaction"]["phase"] == "followup_v1_investigation"
    assert turn["kind"] == "followup"
    assert turn["entry_skill_ref"] == "skills/case-attribution/SKILL.md"
    assert turn["ledger_ref"] == "followups/turn-0002/evidence_ledger.json"
    ledger = workflow.read_json(manifest_path.parent / turn["ledger_ref"])
    assert ledger["case_id"] == saved["case_id"]
    assert ledger["phase"] == "investigation"
