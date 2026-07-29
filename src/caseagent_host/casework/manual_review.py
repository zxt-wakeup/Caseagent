from __future__ import annotations

import hashlib
import json
import logging
import os
from datetime import datetime
from typing import Any, Awaitable, Callable


APPROVAL_CODE = "1BCF19FD-14FE-4809-87B1-735CD64643C2"
APPROVAL_NODE_ID = "6738a5dba1aa38844ac08a4d31709802"
APPROVAL_WIDGETS = {
    "reporter": "widget17685453375380001",
    "submit_time": "widget17685453690990001",
    "problem_type": "widget17685470902230001",
    "is_history": "widget17685569047790001",
    "case_content": "widget17685447097750001",
    "ai_answer": "widget17799366912620001",
    "handler": "widget17685571137740001",
}
APPROVAL_RADIO_VALUES = {
    "problem_type": {
        "策略问题": "mkgj9wdr-mp56yvykt1-0",
        "数据问题": "mkgj9wdr-x1hlhklcqbb-0",
        "系统问题": "mkgj9wdr-6sp2kr1zwne-0",
    },
    "is_history": {
        "是": "mkgp49cc-lwamovvyxg8-0",
        "否": "mkgp49cc-ali777h95rd-0",
    },
}

logger = logging.getLogger(__name__)


async def create_manual_review_instance(
    client: Any,
    *,
    open_id: str,
    problem_type: str,
    is_historical_similar: str,
    case_handler_open_id: str,
    case_text: str,
    ai_answer: str,
    job_id: str,
    run_blocking: Callable[[Callable[..., Any], Any], Awaitable[Any]],
) -> tuple[bool, str, str]:
    """Create the shared Supply Chain Case approval used by all frontends."""
    from lark_oapi.api.approval.v4 import (
        CreateInstanceRequest,
        InstanceCreate,
        NodeApprover,
    )

    approval_code = str(
        os.environ.get("FEISHU_CASEAGENT_MANUAL_REVIEW_APPROVAL_CODE")
        or APPROVAL_CODE
    ).strip()
    form = [
        {
            "id": APPROVAL_WIDGETS["reporter"],
            "type": "contact",
            "value": [],
            "open_ids": [open_id],
        },
        {
            "id": APPROVAL_WIDGETS["submit_time"],
            "type": "date",
            "value": datetime.now().astimezone().isoformat(timespec="seconds"),
        },
        {
            "id": APPROVAL_WIDGETS["problem_type"],
            "type": "radioV2",
            "value": APPROVAL_RADIO_VALUES["problem_type"][problem_type],
        },
        {
            "id": APPROVAL_WIDGETS["is_history"],
            "type": "radioV2",
            "value": APPROVAL_RADIO_VALUES["is_history"][is_historical_similar],
        },
        {
            "id": APPROVAL_WIDGETS["case_content"],
            "type": "textarea",
            "value": case_text[:12000],
        },
        {
            "id": APPROVAL_WIDGETS["ai_answer"],
            "type": "textarea",
            "value": ai_answer[:12000],
        },
        {
            "id": APPROVAL_WIDGETS["handler"],
            "type": "contact",
            "value": [],
            "open_ids": [case_handler_open_id],
        },
    ]
    request_id = hashlib.sha256(
        "|".join(
            (
                approval_code,
                job_id,
                open_id,
                problem_type,
                is_historical_similar,
                case_handler_open_id,
                case_text,
                ai_answer,
            )
        ).encode("utf-8")
    ).hexdigest()
    body = (
        InstanceCreate.builder()
        .approval_code(approval_code)
        .open_id(open_id)
        .form(json.dumps(form, ensure_ascii=False, separators=(",", ":")))
        .node_approver_open_id_list(
            [
                NodeApprover.builder()
                .key(APPROVAL_NODE_ID)
                .value([case_handler_open_id])
                .build()
            ]
        )
        .uuid(request_id[:64])
        .with_link(True)
        .build()
    )
    request = CreateInstanceRequest.builder().request_body(body).build()
    try:
        response = await run_blocking(client.approval.v4.instance.create, request)
    except Exception:
        logger.exception("调用飞书人工排查审批接口失败 job_id=%s", job_id)
        return False, "", "调用飞书审批接口失败，请稍后重试。"
    if not bool(getattr(response, "success", lambda: False)()):
        error = (
            f"[{getattr(response, 'code', 'unknown')}] "
            f"{getattr(response, 'msg', '创建审批实例失败')}"
        )
        logger.error("飞书人工排查审批被拒绝 job_id=%s error=%s", job_id, error)
        return False, "", error
    instance_code = str(
        getattr(getattr(response, "data", None), "instance_code", "") or ""
    )
    if not instance_code:
        return False, "", "飞书返回成功，但未返回审批实例 Code。"
    return True, instance_code, ""
