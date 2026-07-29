from __future__ import annotations

import asyncio
import json
import importlib
import logging
import os
from pathlib import Path
from typing import Any

from caseagent_host.casework.cards import (
    CASE_HANDLER_OPTIONS,
    build_busy_card,
    build_manual_review_card,
    build_manual_review_started_card,
    build_manual_review_status_card,
)
from .controller import CaseController
from caseagent_host.casework.codex_runner import CodexRunner
from caseagent_host.casework.submission_history import HistoryError, SubmissionHistory
from caseagent_host.casework.identity import HermesIdentityDirectory
from caseagent_host.casework.models import AttributionResult, SessionIdentity
from caseagent_host.casework.manual_review import APPROVAL_RADIO_VALUES, create_manual_review_instance
from caseagent_host.casework.runtime_config import FEISHU_MAX_CONCURRENT, load_runtime_config

logger = logging.getLogger(__name__)
_PATCH_MARKER = "_caseagent_codex_patch_installed"
def _remember_feishu_name(identifier: str, name: str | None) -> None:
    if not name:
        return
    hermes_home = Path(os.environ.get("HERMES_HOME", Path.home() / ".hermes"))
    try:
        HermesIdentityDirectory(hermes_home / "state.db").remember(identifier, name)
    except OSError:
        logger.warning("飞书用户姓名缓存写入失败：user=%s", identifier)


_APPROVAL_RADIO_VALUES = APPROVAL_RADIO_VALUES


def _tenant_key(raw: Any) -> str:
    value = getattr(getattr(raw, "header", None), "tenant_key", None)
    if value:
        return str(value)
    operator = getattr(getattr(raw, "event", None), "operator", None)
    return str(getattr(operator, "tenant_key", "") or "")


def _event_identity(adapter: Any, event: Any) -> SessionIdentity:
    source = event.source
    return SessionIdentity(
        app_id=str(adapter._app_id), tenant_key=_tenant_key(event.raw_message),
        chat_id=str(source.chat_id), thread_id=str(source.thread_id or "<root>"),
        operator_open_id=str(source.user_id_alt or source.user_id),
    )


def _operator_id(operator: Any) -> str:
    return str(
        getattr(operator, "union_id", None)
        or getattr(operator, "user_id", None)
        or getattr(operator, "open_id", None)
        or ""
    )


def _form_text(form: dict[str, Any], field: str) -> str:
    value = form.get(field)
    if isinstance(value, dict):
        for key in ("value", "content", "text", "input_value"):
            if key in value:
                value = value[key]
                break
    return str(value or "").strip()


def _manual_review_content(record: dict[str, object]) -> tuple[str, str]:
    case_lines = [
        f"发生日期：{record.get('occurred_on') or ''}",
        f"门店：{record.get('store') or ''}",
        f"物料：{record.get('material') or ''}",
        f"Case 内容：{record.get('anomaly') or ''}",
    ]
    if record.get("trace_target"):
        case_lines.append(f"追溯字段/指标：{record['trace_target']}")

    try:
        result = json.loads(str(record.get("result_json") or "{}"))
    except json.JSONDecodeError:
        result = {}
    reasons = result.get("reasons")
    if isinstance(reasons, str):
        answer = reasons
    else:
        # Historical records used structured reasons; keep them reviewable.
        answer_lines = []
        if result.get("case_summary"):
            answer_lines.append(f"Case 摘要：{result['case_summary']}")
        for index, reason in enumerate(reasons or (), start=1):
            if not isinstance(reason, dict):
                continue
            answer_lines.append(
                f"原因 {index}：{reason.get('title') or ''}；{reason.get('description') or ''}"
            )
            for evidence in reason.get("evidence") or ():
                answer_lines.append(f"证据：{evidence}")
        if result.get("impact"):
            answer_lines.append(f"影响：{result['impact']}")
        if result.get("failure_boundary"):
            answer_lines.append(f"当前失败边界：{result['failure_boundary']}")
        if result.get("next_verification"):
            answer_lines.append(f"下一步验证：{result['next_verification']}")
        answer = "\n".join(answer_lines)
    return "\n".join(case_lines), answer


def install(adapter_cls: type[Any] | None = None) -> bool:
    if adapter_cls is None:
        try:
            from gateway.platform_registry import platform_registry

            # Feishu is deferred by Hermes; force its real runtime module to load
            # before looking up the class to patch.
            platform_registry.get("feishu")
        except Exception:
            pass
        installed = False
        seen: set[type[Any]] = set()
        for module_name in (
            "hermes_plugins.feishu_platform.adapter",
            "plugins.platforms.feishu.adapter",
        ):
            try:
                candidate = importlib.import_module(module_name).FeishuAdapter
            except Exception:
                continue
            if candidate not in seen:
                seen.add(candidate)
                installed = install(candidate) or installed
        if not installed:
            logger.warning("无法导入官方 FeishuAdapter")
        return installed
    if getattr(adapter_cls, _PATCH_MARKER, False):
        return True
    if any(not hasattr(adapter_cls, name) for name in
           ("_handle_message_with_guards", "_handle_card_action_event")):
        return False

    original_init = adapter_cls.__init__
    original_card_action = adapter_cls._handle_card_action_event

    def patched_init(self, *args, **kwargs):
        original_init(self, *args, **kwargs)
        runtime_config = load_runtime_config()
        self._caseagent_enabled = runtime_config.enabled
        self._caseagent_controller = CaseController(
            send_card=self._caseagent_send_card,
            update_card=self._caseagent_update_card,
            runner=CodexRunner(
                model=runtime_config.model,
                timeout_seconds=runtime_config.timeout_seconds,
            ),
            history=SubmissionHistory(),
            route_all_messages=runtime_config.route_all_messages,
            answer_card=runtime_config.answer_card,
            progress_update_seconds=runtime_config.progress_update_seconds,
            max_concurrent=FEISHU_MAX_CONCURRENT,
        )
        self._caseagent_manual_review_lock = asyncio.Lock()
        self._caseagent_manual_review_started: set[str] = set()
        self._caseagent_manual_review_creating: set[str] = set()
        self._caseagent_manual_review_instances: dict[str, str] = {}

    async def send_card(self, chat_id, card, *, reply_to=None, metadata=None):
        from gateway.platforms.base import SendResult
        if not self._client:
            return SendResult(success=False, error="尚未连接飞书服务")
        try:
            response = await asyncio.wait_for(
                self._feishu_send_with_retry(
                    chat_id=chat_id,
                    msg_type="interactive",
                    payload=json.dumps(card, ensure_ascii=False),
                    reply_to=None,
                    metadata=metadata,
                ),
                timeout=15,
            )
            result = self._finalize_send_result(response, "发送 CaseAgent 卡片失败")
            if not result.success:
                logger.warning(
                    "发送 CaseAgent 卡片被飞书拒绝：code=%s msg=%s",
                    getattr(response, "code", None),
                    getattr(response, "msg", None),
                )
            return result
        except asyncio.TimeoutError:
            logger.warning("发送 CaseAgent 卡片超时")
            return SendResult(success=False, error="发送 CaseAgent 卡片超时")
        except Exception:
            logger.warning("发送 CaseAgent 卡片失败", exc_info=True)
            return SendResult(success=False, error="发送 CaseAgent 卡片失败，请稍后重试")

    async def update_card(self, message_id, card):
        from gateway.platforms.base import SendResult
        from lark_oapi.api.im.v1 import PatchMessageRequest, PatchMessageRequestBody
        if not self._client:
            return SendResult(success=False, error="尚未连接飞书服务")
        try:
            payload = json.dumps(card, ensure_ascii=False)
            body = PatchMessageRequestBody.builder().content(payload).build()
            request = (
                PatchMessageRequest.builder()
                .message_id(message_id)
                .request_body(body)
                .build()
            )
            response = await self._run_blocking(self._client.im.v1.message.patch, request)
            result = self._finalize_send_result(response, "更新 CaseAgent 卡片失败")
            if result.success:
                result.message_id = message_id
            else:
                logger.warning(
                    "更新 CaseAgent 卡片被飞书拒绝：code=%s msg=%s",
                    getattr(response, "code", None),
                    getattr(response, "msg", None),
                )
            return result
        except Exception:
            logger.warning("更新 CaseAgent 卡片失败", exc_info=True)
            return SendResult(success=False, error="更新 CaseAgent 卡片失败，请稍后重试")

    async def create_manual_review(
        self,
        *,
        open_id: str,
        problem_type: str,
        is_historical_similar: str,
        case_handler_open_id: str,
        case_text: str,
        ai_answer: str,
        job_id: str,
    ) -> tuple[bool, str, str]:
        return await create_manual_review_instance(
            self._client,
            open_id=open_id,
            problem_type=problem_type,
            is_historical_similar=is_historical_similar,
            case_handler_open_id=case_handler_open_id,
            case_text=case_text,
            ai_answer=ai_answer,
            job_id=job_id,
            run_blocking=self._run_blocking,
        )

    async def handle_manual_review_action(self, *, event, value, chat_id):
        job_id = str(value.get("job_id") or "").strip()
        history = getattr(self._caseagent_controller, "history", None)
        try:
            record = history.get_job(job_id, chat_id=chat_id) if history else None
            if (
                history
                and (
                    not record
                    or record.get("status") != "completed"
                    or not record.get("result_json")
                )
            ):
                record = history.get_latest_completed(chat_id=chat_id)
        except HistoryError:
            record = None
        if not record or record.get("status") != "completed" or not record.get("result_json"):
            await self._caseagent_send_card(
                chat_id, build_busy_card("未找到可用于人工排查的已完成归因记录。")
            )
            return

        resolved_job_id = str(record.get("job_id") or job_id)
        if resolved_job_id != job_id:
            logger.info(
                "人工排查卡片任务 ID 已失效，改用同会话最近完成记录：requested=%s resolved=%s chat=%s",
                job_id or "<empty>",
                resolved_job_id,
                chat_id,
            )
        job_id = resolved_job_id

        case_text, ai_answer = _manual_review_content(record)
        try:
            attribution_result = AttributionResult(reasons=ai_answer)
        except (ValueError, TypeError):
            await self._caseagent_send_card(
                chat_id, build_busy_card("归因结果数据无效，无法发起人工排查。")
            )
            return
        action_name = str(value.get("caseagent_action") or "")
        context = getattr(event, "context", None)
        message_id = str(getattr(context, "open_message_id", "") or "")
        if action_name == "start_manual_review":
            async with self._caseagent_manual_review_lock:
                already_started = job_id in self._caseagent_manual_review_started
                if not already_started:
                    self._caseagent_manual_review_started.add(job_id)
            if already_started:
                if message_id:
                    await self._caseagent_update_card(
                        message_id, build_manual_review_started_card(attribution_result)
                    )
                return
            sent = await self._caseagent_send_card(
                chat_id,
                build_manual_review_card(
                    job_id=job_id,
                    case_text=case_text,
                    ai_answer=ai_answer,
                ),
            )
            if not bool(getattr(sent, "success", False)):
                async with self._caseagent_manual_review_lock:
                    self._caseagent_manual_review_started.discard(job_id)
                return
            if message_id:
                await self._caseagent_update_card(
                    message_id, build_manual_review_started_card(attribution_result)
                )
            return

        action = getattr(event, "action", None)
        form = getattr(action, "form_value", {}) or {}
        problem_type = _form_text(form, "problem_type")
        is_historical_similar = _form_text(form, "is_historical_similar")
        case_handler_open_id = _form_text(form, "case_handler_open_id")
        case_text = _form_text(form, "case_content") or case_text
        ai_answer = _form_text(form, "ai_answer") or ai_answer
        allowed_handlers = {open_id for _, open_id in CASE_HANDLER_OPTIONS}
        if (
            problem_type not in _APPROVAL_RADIO_VALUES["problem_type"]
            or is_historical_similar not in _APPROVAL_RADIO_VALUES["is_history"]
            or case_handler_open_id not in allowed_handlers
        ):
            await self._caseagent_send_card(
                chat_id, build_busy_card("人工排查审批字段无效，请重新填写。")
            )
            return

        operator = getattr(event, "operator", None)
        open_id = str(getattr(operator, "open_id", "") or "")
        async with self._caseagent_manual_review_lock:
            existing_instance = self._caseagent_manual_review_instances.get(job_id)
            if existing_instance:
                success, instance_code, error = True, existing_instance, ""
                should_create = False
            elif job_id in self._caseagent_manual_review_creating:
                return
            else:
                self._caseagent_manual_review_creating.add(job_id)
                success, instance_code, error = False, "", ""
                should_create = True
        if should_create:
            try:
                success, instance_code, error = await self._caseagent_create_manual_review(
                    open_id=open_id,
                    problem_type=problem_type,
                    is_historical_similar=is_historical_similar,
                    case_handler_open_id=case_handler_open_id,
                    case_text=case_text,
                    ai_answer=ai_answer,
                    job_id=job_id,
                )
            finally:
                async with self._caseagent_manual_review_lock:
                    self._caseagent_manual_review_creating.discard(job_id)
            if success:
                async with self._caseagent_manual_review_lock:
                    self._caseagent_manual_review_instances[job_id] = instance_code
        status_card = build_manual_review_status_card(
            success=success,
            instance_code=instance_code,
            error=error,
        )
        updated = (
            await self._caseagent_update_card(message_id, status_card)
            if message_id
            else None
        )
        if not bool(getattr(updated, "success", False)):
            logger.warning("更新人工排查审批状态卡失败：job=%s", job_id)

    async def patched_handle_message(self, event):
        try:
            identity = _event_identity(self, event)
        except Exception:
            logger.warning("飞书 CaseAgent 会话身份无效", exc_info=True)
            return
        source = getattr(event, "source", None)
        _remember_feishu_name(
            identity.operator_open_id,
            str(getattr(source, "user_name", "") or "").strip() or None,
        )
        if not self._caseagent_enabled:
            await self._caseagent_send_card(
                identity.chat_id,
                build_busy_card("CaseAgent 当前已停用，请联系管理员。"),
                reply_to=event.message_id,
            )
            return
        await self._caseagent_controller.handle_command(
            identity, event.text, reply_to=event.message_id
        )

    async def patched_card_action(self, data):
        event = getattr(data, "event", None)
        action = getattr(event, "action", None)
        value = getattr(action, "value", {}) or {}
        action_name = value.get("caseagent_action") if isinstance(value, dict) else None
        if action_name not in {
            "submit",
            "start_manual_review",
            "submit_manual_review",
        }:
            await original_card_action(self, data)
            return
        if not self._caseagent_enabled:
            context = getattr(event, "context", None)
            chat_id = str(getattr(context, "open_chat_id", "") or "")
            if chat_id:
                await self._caseagent_send_card(
                    chat_id, build_busy_card("CaseAgent 当前已停用，请联系管理员。")
                )
            return
        context = getattr(event, "context", None)
        operator = getattr(event, "operator", None)
        chat_id = str(getattr(context, "open_chat_id", "") or "")
        form = getattr(action, "form_value", {}) or {}
        logger.info(
            "收到 CaseAgent 卡片操作：action=%s chat=%s fields=%s",
            action_name,
            chat_id,
            sorted(form) if isinstance(form, dict) else "invalid",
        )
        try:
            if action_name != "submit":
                await self._caseagent_handle_manual_review_action(
                    event=event,
                    value=value,
                    chat_id=chat_id,
                )
                return
            operator_id = _operator_id(operator)
            resolver = getattr(self, "_resolve_sender_name_from_api", None)
            if callable(resolver):
                try:
                    _remember_feishu_name(operator_id, await resolver(operator_id))
                except Exception:
                    logger.warning("飞书提交用户姓名解析失败：user=%s", operator_id)
            await self._caseagent_controller.submit_form(
                nonce=str(value.get("nonce") or ""),
                form=form,
                app_id=str(self._app_id),
                tenant_key=str(getattr(operator, "tenant_key", "") or ""),
                chat_id=chat_id,
                operator_open_id=operator_id,
                reply_to=str(getattr(context, "open_message_id", "") or "") or None,
            )
        except Exception:
            logger.exception("处理 CaseAgent 表单提交失败")
            if chat_id:
                await self._caseagent_send_card(
                    chat_id,
                    build_busy_card("提交失败，请重新打开 Case 表单后再试。"),
                )

    adapter_cls.__init__ = patched_init
    adapter_cls._caseagent_send_card = send_card
    adapter_cls._caseagent_update_card = update_card
    adapter_cls._caseagent_create_manual_review = create_manual_review
    adapter_cls._caseagent_handle_manual_review_action = handle_manual_review_action
    adapter_cls._handle_message_with_guards = patched_handle_message
    adapter_cls._handle_card_action_event = patched_card_action
    setattr(adapter_cls, _PATCH_MARKER, True)
    logger.info("已安装 CaseAgent Codex 飞书适配器")
    return True
