import json
from datetime import datetime

import pytest
from pydantic import ValidationError

from caseagent_protocol import (
    AttributionResult,
    CaseMode,
    CaseRequest,
    ProgressEvent,
)
from caseagent_protocol.schema_export import export_schemas


def request(**updates):
    payload = {
        "occurred_on": "2026-07-15",
        "store": " 001 ",
        "material": " M1 ",
        "anomaly": " 库存异常 ",
    }
    payload.update(updates)
    return CaseRequest(**payload)


def test_initial_request_is_normalized_and_versioned():
    value = request(trace_target=" 可用库存 ")

    assert value.protocol_version == "1.0"
    assert len(value.request_id) == 32
    assert value.store == "001"
    assert value.trace_target == "可用库存"
    assert value.submitted_at.tzinfo is not None


def test_followup_requires_prompt_and_thread_id():
    with pytest.raises(ValidationError):
        request(mode=CaseMode.FOLLOWUP, prompt="为什么？")


def test_initial_request_cannot_resume_a_thread():
    with pytest.raises(ValidationError):
        request(resume_thread_id="123")


def test_result_and_progress_are_bound_to_request():
    value = request()
    progress = ProgressEvent(
        request_id=value.request_id,
        sequence=1,
        phase="正在查询",
    )
    result = AttributionResult(
        request_id=value.request_id,
        reasons=" 原因：库存同步延迟。 ",
    )

    assert progress.request_id == value.request_id
    assert isinstance(progress.occurred_at, datetime)
    assert result.reasons == "原因：库存同步延迟。"


def test_schema_export_is_deterministic(tmp_path):
    first = export_schemas(tmp_path)
    snapshots = {path.name: path.read_text(encoding="utf-8") for path in first}
    second = export_schemas(tmp_path)

    assert first == second
    assert snapshots == {
        path.name: path.read_text(encoding="utf-8") for path in second
    }
    assert json.loads((tmp_path / "case_request.schema.json").read_text())[
        "title"
    ] == "CaseRequest"

