from __future__ import annotations

import time
from typing import Any

from .models import AttributionResult, CaseSubmission
from .sessions import JobContext

_BAR_WIDTH = 20
_DEFAULT_PROGRESS_PHASE = "正在初始化归因环境"
_PROGRESS_PHASES = frozenset(
    {
        _DEFAULT_PROGRESS_PHASE,
        "正在启动归因任务",
        "正在加载 CaseAgent 入口与路由技能",
        "正在识别直送与可用日业务链路",
        "正在查询门店与物料对象数据",
        "正在核验交货日与可用日计算结果",
        "正在追溯策略路由与可用日代码",
        "正在交叉复核数据证据与代码证据",
        "正在生成归因结论",
        "任务仍在分析，尚未形成可公开初判",
        "正在定位异常首次出现层级",
        "正在核验代码和业务证据",
        "正在加载归因规则和业务路由",
        "正在执行受限排查步骤",
        "正在闭合证据并整理结论",
        "归因执行完成",
        "归因执行失败",
        "归因已取消",
    }
)

CASE_HANDLER_OPTIONS = (
    ("冯毅", "ou_f226e9427d84ac099e7103c858737da3"),
)


def _markdown(content: str) -> dict[str, object]:
    return {"tag": "markdown", "content": content}


def _plain_text(content: object) -> dict[str, object]:
    return {
        "tag": "div",
        "text": {"tag": "plain_text", "content": str(content)},
    }


def progress_bar(percent: int) -> str:
    bounded = max(0, min(100, int(percent)))
    filled = round(bounded * _BAR_WIDTH / 100)
    return "█" * filled + "░" * (_BAR_WIDTH - filled)


def classify_progress(content: str, current_percent: int = 5) -> tuple[int, str]:
    """Map observable Hermes tool activity to a monotonic phase percentage."""
    text = str(content or "")
    lowered = text.lower()
    completed = sum(
        1 for line in text.splitlines() if line.strip().startswith(("✅", "✓"))
    )
    percent = max(5, int(current_percent), min(88, 8 + completed * 6))
    phase = _DEFAULT_PROGRESS_PHASE

    if "readonly_odps_query" in lowered or "odps" in lowered:
        percent, phase = max(percent, 50), "正在核验对象级数据"
    elif "search_files" in lowered or "grep" in lowered:
        percent, phase = max(percent, 62), "正在定位异常首次出现层级"
    elif "read_file" in lowered:
        percent, phase = max(percent, 70), "正在核验代码和业务证据"
    elif "skill_view" in lowered or "skill" in lowered:
        percent, phase = max(percent, 20), "正在加载归因规则和业务路由"
    elif "terminal" in lowered or "command" in lowered:
        percent, phase = max(percent, 35), "正在执行受限排查步骤"

    if completed >= 8:
        percent, phase = max(percent, 85), "正在闭合证据并整理结论"
    return min(percent, 90), phase


def build_case_form_card(nonce: str) -> dict[str, object]:
    return {
        "schema": "2.0",
        "config": {"wide_screen_mode": True},
        "header": {
            "title": {
                "content": "首席排查官 · Case 提交",
                "tag": "plain_text",
            },
            "template": "blue",
        },
        "body": {
            "direction": "vertical",
            "elements": [
                {
                    "tag": "markdown",
                    "content": (
                        "你好，我是 **首席排查官机器人**。\n\n"
                        "我负责供应链 Case 的自动归因、证据核验与结论整理。"
                    ),
                },
                {"tag": "hr"},
                {
                    "tag": "form",
                    "name": "caseagent_submission",
                    "elements": [
                        {
                            "tag": "column_set",
                            "columns": [
                                {
                                    "tag": "column",
                                    "width": "weighted",
                                    "weight": 1,
                                    "elements": [
                                        {
                                            "tag": "markdown",
                                            "content": "**Case 发生日期 · 必填**",
                                        },
                                        {
                                            "tag": "date_picker",
                                            "name": "occurred_on",
                                            "required": True,
                                            "placeholder": {
                                                "tag": "plain_text",
                                                "content": "请选择发生日期",
                                            },
                                        },
                                    ],
                                },
                                {
                                    "tag": "column",
                                    "width": "weighted",
                                    "weight": 1,
                                    "elements": [
                                        {
                                            "tag": "markdown",
                                            "content": "**追溯字段/指标 · 选填**",
                                        },
                                        {
                                            "tag": "input",
                                            "name": "trace_target",
                                            "required": False,
                                            "placeholder": {
                                                "tag": "plain_text",
                                                "content": "例如：可用量、在途量",
                                            },
                                        },
                                    ],
                                },
                            ],
                        },
                        {
                            "tag": "column_set",
                            "columns": [
                                {
                                    "tag": "column",
                                    "width": "weighted",
                                    "weight": 1,
                                    "elements": [
                                        {
                                            "tag": "markdown",
                                            "content": "**门店 · 必填**",
                                        },
                                        {
                                            "tag": "input",
                                            "name": "store",
                                            "required": True,
                                            "placeholder": {
                                                "tag": "plain_text",
                                                "content": "名称或编码",
                                            },
                                        },
                                    ],
                                },
                                {
                                    "tag": "column",
                                    "width": "weighted",
                                    "weight": 1,
                                    "elements": [
                                        {
                                            "tag": "markdown",
                                            "content": "**物料 · 必填**",
                                        },
                                        {
                                            "tag": "input",
                                            "name": "material",
                                            "required": True,
                                            "placeholder": {
                                                "tag": "plain_text",
                                                "content": "名称或编码",
                                            },
                                        },
                                    ],
                                },
                            ],
                        },
                        {
                            "tag": "markdown",
                            "content": "**Case 内容 · 必填**\n请描述异常现象、影响范围和已知线索。",
                        },
                        {
                            "tag": "input",
                            "name": "anomaly",
                            "required": True,
                            "input_type": "multiline_text",
                            "rows": 4,
                            "width": "fill",
                            "placeholder": {
                                "tag": "plain_text",
                                "content": "Case 内容（必填）",
                            },
                        },
                        {
                            "tag": "button",
                            "name": "submit_case",
                            "text": {"tag": "plain_text", "content": "归因分析"},
                            "type": "primary",
                            "action_type": "form_submit",
                            "value": {"caseagent_action": "submit", "nonce": nonce},
                        },
                    ],
                },
            ],
        },
    }


def build_submitted_case_card(submission: CaseSubmission) -> dict[str, object]:
    if not isinstance(submission, CaseSubmission):
        raise TypeError("已提交卡片必须使用 CaseSubmission")
    elements = [
        _markdown("**Case 发生日期**"),
        _plain_text(submission.occurred_on.isoformat()),
        _markdown("**门店**"),
        _plain_text(submission.store),
        _markdown("**物料**"),
        _plain_text(submission.material),
        _markdown("**追溯字段/指标**"),
        _plain_text(submission.trace_target or "未填写"),
        _markdown("**Case 内容**"),
        _plain_text(submission.anomaly),
        _markdown("该 Case 已提交，归因进度请查看下方进度卡。"),
    ]
    return {
        "schema": "2.0",
        "config": {"wide_screen_mode": True},
        "header": {
            "title": {"content": "首席排查官 · Case 已提交", "tag": "plain_text"},
            "template": "turquoise",
        },
        "body": {"elements": elements},
    }


def build_busy_card(message: str) -> dict[str, object]:
    visible = str(message or "").strip() or "当前任务正在执行，请稍候。"
    return {
        "config": {"wide_screen_mode": True},
        "header": {
            "title": {"content": "任务繁忙", "tag": "plain_text"},
            "template": "orange",
        },
        "elements": [_plain_text(visible)],
    }


def build_status_card(job: JobContext | None) -> dict[str, object]:
    if job is None:
        elements = [_plain_text("当前没有正在执行的任务。")]
        template = "grey"
    else:
        elapsed = max(0, int(time.monotonic() - job.started_monotonic))
        state = "正在停止" if job.stop_requested else "正在执行"
        elements = [
            _markdown("**任务状态**"),
            _plain_text(state),
            _markdown("**已运行时间**"),
            _plain_text(f"{elapsed // 60:02d}:{elapsed % 60:02d}"),
            _markdown("归因期间当前会话不接收新问题，可发送 `/stop` 取消。"),
        ]
        template = "blue"
    return {
        "config": {"wide_screen_mode": True},
        "header": {
            "title": {"content": "Case 任务状态", "tag": "plain_text"},
            "template": template,
        },
        "elements": elements,
    }


def build_progress_card(state: dict[str, Any], *, terminal: str = "") -> dict[str, Any]:
    percent = int(state.get("percent", 5))
    elapsed = max(0, int(time.time() - float(state.get("started_at", time.time()))))
    candidate_phase = state.get("phase")
    phase = (
        candidate_phase
        if isinstance(candidate_phase, str) and candidate_phase in _PROGRESS_PHASES
        else _DEFAULT_PROGRESS_PHASE
    )
    event_count = int(state.get("event_count", 0))

    template, title = "blue", "CaseAgent 归因进行中"
    if terminal == "success":
        template, title, percent = "green", "CaseAgent 归因完成", 100
    elif terminal in {"failure", "cancelled"}:
        template, title = "red", "CaseAgent 归因未完成"

    elements = [
        _markdown("**阶段进度**"),
        _plain_text(f"{progress_bar(percent)} {percent}%"),
        _markdown("**当前阶段**"),
        _plain_text(phase),
        _markdown("**已观察步骤**"),
        _plain_text(event_count),
        _markdown("**当前耗时**"),
        _plain_text(f"{elapsed // 60:02d}:{elapsed % 60:02d}"),
    ]
    if terminal == "failure":
        elements.append(_markdown("归因执行失败，请检查服务日志后重试。"))
    elif terminal == "cancelled":
        elements.append(_markdown("归因已取消。"))
    elif not terminal:
        elements.append(
            _markdown("归因期间当前会话不接收新问题，可发送 `/stop` 取消。")
        )

    return {
        "schema": "2.0",
        "config": {"wide_screen_mode": True},
        "header": {
            "title": {"content": title, "tag": "plain_text"},
            "template": template,
        },
        "body": {"elements": elements},
    }


def build_answer_card(result: AttributionResult, *, job_id: str = "") -> dict[str, object]:
    if not isinstance(result, AttributionResult):
        raise TypeError("归因结果必须是 AttributionResult")

    elements = [
        _markdown("**归因原因**"),
        _plain_text(result.reasons),
    ]
    if job_id:
        elements.append(
            {
                "tag": "button",
                "text": {"tag": "plain_text", "content": "发起人工排查"},
                "type": "primary",
                "value": {
                    "caseagent_action": "start_manual_review",
                    "job_id": job_id,
                },
            }
        )

    return {
        "schema": "2.0",
        "config": {"wide_screen_mode": True},
        "header": {
            "title": {"content": "CaseAgent 初步归因结果", "tag": "plain_text"},
            "template": "green",
        },
        "body": {"elements": elements},
    }


def build_manual_review_card(*, job_id: str, case_text: str,
                             ai_answer: str) -> dict[str, object]:
    case_value = str(case_text or "").strip()[:1200] or "（未获取到原始 Case 内容）"
    answer_value = str(ai_answer or "").strip()[:2000] or "（未获取到 AI 回答内容）"
    return {
        "schema": "2.0",
        "config": {"update_multi": True, "width_mode": "fill"},
        "header": {
            "title": {"content": "发起人工排查审批", "tag": "plain_text"},
            "template": "blue",
        },
        "body": {
            "direction": "vertical",
            "padding": "12px 12px 12px 12px",
            "vertical_spacing": "12px",
            "elements": [
                {"tag": "markdown", "content": "请补全/确认以下必填字段，然后点击 **提交审批**。"},
                {
                    "tag": "form",
                    "name": "caseagent_manual_review_form",
                    "direction": "vertical",
                    "vertical_spacing": "12px",
                    "elements": [
                        {"tag": "markdown", "content": "**问题类型**"},
                        {
                            "tag": "select_static",
                            "name": "problem_type",
                            "required": True,
                            "placeholder": {"tag": "plain_text", "content": "请选择问题类型（必填）"},
                            "initial_option": "数据问题",
                            "width": "fill",
                            "options": [
                                {"text": {"tag": "plain_text", "content": value}, "value": value}
                                for value in ("数据问题", "策略问题", "系统问题")
                            ],
                        },
                        {"tag": "markdown", "content": "**是否历史同类问题**"},
                        {
                            "tag": "select_static",
                            "name": "is_historical_similar",
                            "required": True,
                            "placeholder": {"tag": "plain_text", "content": "是否历史同类问题（必填）"},
                            "initial_option": "否",
                            "width": "fill",
                            "options": [
                                {"text": {"tag": "plain_text", "content": value}, "value": value}
                                for value in ("是", "否")
                            ],
                        },
                        {"tag": "markdown", "content": "**Case 处理人**"},
                        {
                            "tag": "select_static",
                            "name": "case_handler_open_id",
                            "required": True,
                            "placeholder": {"tag": "plain_text", "content": "请选择 Case 处理人（必填）"},
                            "initial_option": CASE_HANDLER_OPTIONS[0][1],
                            "width": "fill",
                            "options": [
                                {
                                    "text": {"tag": "plain_text", "content": name},
                                    "value": open_id,
                                }
                                for name, open_id in CASE_HANDLER_OPTIONS
                            ],
                        },
                        {
                            "tag": "input",
                            "name": "case_content",
                            "required": True,
                            "label": {"tag": "plain_text", "content": "Case 内容（必填，已自动填入）"},
                            "label_position": "top",
                            "placeholder": {"tag": "plain_text", "content": "Case 内容"},
                            "default_value": case_value,
                            "width": "fill",
                            "input_type": "multiline_text",
                            "rows": 4,
                            "auto_resize": True,
                        },
                        {
                            "tag": "input",
                            "name": "ai_answer",
                            "required": True,
                            "label": {"tag": "plain_text", "content": "AI 回答（必填，已自动填入）"},
                            "label_position": "top",
                            "placeholder": {"tag": "plain_text", "content": "AI 回答"},
                            "default_value": answer_value,
                            "width": "fill",
                            "input_type": "multiline_text",
                            "rows": 6,
                            "auto_resize": True,
                        },
                        {
                            "tag": "button",
                            "name": "caseagent_manual_review_submit",
                            "form_action_type": "submit",
                            "text": {"tag": "plain_text", "content": "提交审批"},
                            "type": "primary_filled",
                            "width": "fill",
                            "behaviors": [
                                {
                                    "type": "callback",
                                    "value": {
                                        "caseagent_action": "submit_manual_review",
                                        "job_id": job_id,
                                    },
                                }
                            ],
                        },
                    ],
                },
            ],
        },
    }


def build_manual_review_started_card(result: AttributionResult) -> dict[str, object]:
    card = build_answer_card(result)
    card["header"] = {
        "title": {"content": "人工排查审批已发起", "tag": "plain_text"},
        "template": "blue",
    }
    card["body"]["elements"].extend(
        (
            _markdown("**人工排查状态**"),
            _plain_text("审批表单已发送，请在审批卡中完成并提交。"),
        )
    )
    return card


def build_manual_review_status_card(*, success: bool, instance_code: str = "",
                                    error: str = "") -> dict[str, object]:
    if success:
        title = "人工排查审批已创建"
        template = "green"
        elements = [
            _plain_text("已成功提交到“供应链 Case 提报”，请等待审批流转。"),
            _markdown("**审批实例 Code**"),
            _plain_text(instance_code or "未返回"),
        ]
    else:
        title = "人工排查审批提交失败"
        template = "red"
        elements = [
            _plain_text(error or "飞书未能创建审批实例，请稍后重试。"),
        ]
    return {
        "schema": "2.0",
        "config": {"wide_screen_mode": True},
        "header": {
            "title": {"content": title, "tag": "plain_text"},
            "template": template,
        },
        "body": {"elements": elements},
    }
