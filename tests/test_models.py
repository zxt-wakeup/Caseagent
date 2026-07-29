import json
from datetime import date

import pytest
from pydantic import ValidationError

from caseagent_host.casework.models import (
    AttributionResult,
    CaseSubmission,
    SessionIdentity,
)


def test_session_key_isolated_by_app_tenant_chat_thread_and_user():
    base = {
        "app_id": "app-a",
        "tenant_key": "tenant-a",
        "chat_id": "chat-a",
        "thread_id": "thread-a",
        "operator_open_id": "user-a",
    }
    baseline = SessionIdentity(**base).session_key

    for field, replacement in {
        "app_id": "app-b",
        "tenant_key": "tenant-b",
        "chat_id": "chat-b",
        "thread_id": "thread-b",
        "operator_open_id": "user-b",
    }.items():
        changed = SessionIdentity(**{**base, field: replacement})
        assert changed.session_key != baseline, field


def test_case_submission_requires_all_four_fields():
    with pytest.raises(ValidationError):
        CaseSubmission(occurred_on="2026-07-13", store="001", material="M1", anomaly="")


def test_case_submission_normalizes_values():
    value = CaseSubmission(
        occurred_on="2026-07-13",
        store=" 001 ",
        material=" M1 ",
        anomaly=" 库存异常 ",
    )
    assert value.occurred_on == date(2026, 7, 13)
    assert value.store == "001"
    assert value.material == "M1"
    assert value.anomaly == "库存异常"


def test_case_submission_normalizes_optional_trace_target():
    value = CaseSubmission(
        occurred_on="2026-07-13",
        store="001",
        material="M1",
        anomaly="库存异常",
        trace_target="  可用库存  ",
    )
    assert value.trace_target == "可用库存"


def test_attribution_result_contains_only_free_text_reasons():
    result = AttributionResult(reasons=" 原因1：库存流水同步延迟。 ")

    assert result.reasons == "原因1：库存流水同步延迟。"
    assert json.loads(result.model_dump_json()) == {
        "reasons": "原因1：库存流水同步延迟。"
    }


@pytest.mark.parametrize("reasons", ["", " \t\n", None, [], {}])
def test_attribution_result_rejects_empty_or_non_text_reasons(reasons):
    with pytest.raises(ValidationError):
        AttributionResult(reasons=reasons)


def test_attribution_result_rejects_removed_fields():
    with pytest.raises(ValidationError):
        AttributionResult(reasons="原因", status="confirmed")
