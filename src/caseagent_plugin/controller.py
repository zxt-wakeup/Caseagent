from __future__ import annotations

import asyncio
import json
import logging
import re
import time
from collections.abc import Awaitable, Callable
from datetime import date, datetime, timezone
from typing import Any

from pydantic import ValidationError

from caseagent_host.casework.raw_events import redact_codex_event

from caseagent_host.casework.cards import (
    build_answer_card,
    build_busy_card,
    build_case_form_card,
    build_progress_card,
    build_status_card,
    build_submitted_case_card,
)
from caseagent_host.casework.codex_runner import CodexCancelledError, CodexRunner, CodexRunnerError
from caseagent_host.casework.submission_history import HistoryError, SubmissionHistory
from caseagent_host.casework.models import CaseSubmission, SessionIdentity
from .nonces import NonceError, NonceStore
from caseagent_host.casework.sessions import ReserveResult, SessionRegistry

CardSender = Callable[..., Awaitable[Any]]
CardUpdater = Callable[[str, dict[str, Any]], Awaitable[Any]]
logger = logging.getLogger(__name__)


class CaseController:
    def __init__(self, *, send_card: CardSender, update_card: CardUpdater,
                 runner: CodexRunner | None = None, registry: SessionRegistry | None = None,
                 nonces: NonceStore | None = None,
                  history: SubmissionHistory | None = None,
                  progress_update_seconds: float = 10,
                  route_all_messages: bool = True,
                  answer_card: bool = True,
                  max_concurrent: int = 4) -> None:
        self.send_card = send_card
        self.update_card = update_card
        self.runner = runner or CodexRunner()
        self.registry = registry or SessionRegistry(global_limit=max_concurrent)
        self.max_concurrent = int(max_concurrent)
        self.nonces = nonces or NonceStore()
        self.history = history
        self.progress_update_seconds = float(progress_update_seconds)
        self.route_all_messages = bool(route_all_messages)
        self.answer_card = bool(answer_card)
        if self.progress_update_seconds <= 0:
            raise ValueError("progress_update_seconds 必须大于 0")
        self._tasks: set[asyncio.Task[None]] = set()

    async def handle_command(self, identity: SessionIdentity, text: str,
                             *, reply_to: str | None = None) -> None:
        command = str(text or "").strip()
        if command == "/case" or (
            self.route_all_messages and command and not command.startswith("/")
        ):
            nonce = self.nonces.issue(identity)
            card = build_case_form_card(nonce)
        elif command == "/status":
            card = build_status_card(self.registry.status(identity))
        elif command == "/stop":
            card = (build_busy_card("已请求停止当前任务。")
                    if self.registry.request_stop(identity)
                    else build_status_card(None))
        else:
            card = build_busy_card("只支持 /case、/stop、/status。")
        await self.send_card(identity.chat_id, card, reply_to=reply_to)

    async def submit_form(self, *, nonce: str, form: dict[str, Any], app_id: str,
                          tenant_key: str, chat_id: str, operator_open_id: str,
                          reply_to: str | None = None) -> ReserveResult | None:
        normalized_form = self._normalize_form(form)
        try:
            submission = CaseSubmission.model_validate(normalized_form)
        except ValidationError as exc:
            logger.warning(
                "Case 表单校验失败：%s；字段类型=%s；日期特征=%s",
                [
                    {"field": ".".join(map(str, error["loc"])), "type": error["type"]}
                    for error in exc.errors(include_input=False)
                ],
                {name: type(value).__name__ for name, value in form.items()},
                self._date_fingerprint(form.get("occurred_on")),
            )
            self._record_failed_submission(
                status="validation_failed",
                failure_reason="表单内容无效",
                form=normalized_form,
                app_id=app_id,
                tenant_key=tenant_key,
                chat_id=chat_id,
                operator_open_id=operator_open_id,
            )
            await self.send_card(
                chat_id, build_busy_card("表单内容无效，请重新提交。"), reply_to=reply_to
            )
            return None

        try:
            record = self.nonces.consume_callback(
                nonce, app_id=app_id, tenant_key=tenant_key, chat_id=chat_id,
                operator_open_id=operator_open_id,
            )
        except NonceError as exc:
            self._record_failed_submission(
                status="nonce_failed",
                failure_reason=str(exc),
                form=normalized_form,
                app_id=app_id,
                tenant_key=tenant_key,
                chat_id=chat_id,
                operator_open_id=operator_open_id,
            )
            await self.send_card(chat_id, build_busy_card(str(exc)), reply_to=reply_to)
            return None

        identity = record.identity
        reserve, job = self.registry.reserve(identity, submission, identity.session_key)
        if reserve is not ReserveResult.STARTED or job is None:
            message = ("当前会话已有任务正在执行。" if reserve is ReserveResult.SESSION_BUSY
                       else f"系统繁忙，最多同时处理 {self.max_concurrent} 个任务。")
            self._record_failed_submission(
                status=("session_busy" if reserve is ReserveResult.SESSION_BUSY else "capacity_busy"),
                failure_reason=message,
                form=submission.model_dump(mode="json"),
                app_id=identity.app_id,
                tenant_key=identity.tenant_key,
                chat_id=identity.chat_id,
                operator_open_id=identity.operator_open_id,
            )
            await self.send_card(chat_id, build_busy_card(message), reply_to=reply_to)
            return reserve

        if self.history is not None:
            try:
                self.history.record(
                    job.job_id,
                    identity,
                    submission,
                    model=getattr(self.runner, "model", None),
                )
            except HistoryError as exc:
                self.registry.finish(job.job_id)
                await self.send_card(chat_id, build_busy_card(str(exc)), reply_to=reply_to)
                return None

        cancellation = asyncio.Event()
        job.interrupt = cancellation.set
        state: dict[str, Any] = {
            "percent": 5, "phase": "正在启动归因任务",
            "event_count": 0, "started_at": time.time(),
        }
        sent = await self.send_card(chat_id, build_progress_card(state))
        if not bool(getattr(sent, "success", False)):
            self._update_history(
                job.job_id,
                status="card_send_failed",
                phase="进度卡发送失败",
                failure_reason="进度卡发送失败",
                event_type="delivery.progress_card_failed",
            )
            self.registry.finish(job.job_id)
            return None
        job.progress_message_id = str(getattr(sent, "message_id", "") or "")
        if reply_to:
            receipt = await self.update_card(
                reply_to, build_submitted_case_card(submission)
            )
            if not bool(getattr(receipt, "success", False)):
                logger.warning("更新 Case 已提交回执失败：job=%s", job.job_id)
        self._update_history(
            job.job_id,
            status="running",
            phase=str(state["phase"]),
            progress=int(state["percent"]),
            event_type="job.running",
        )
        task = asyncio.create_task(self._execute(job.job_id, state, cancellation))
        self._tasks.add(task)
        task.add_done_callback(self._tasks.discard)
        return reserve

    async def _execute(self, job_id: str, state: dict[str, Any],
                       cancellation: asyncio.Event) -> None:
        job = self.registry._by_job[job_id]
        update_lock = asyncio.Lock()
        raw_events: list[tuple[str, dict[str, Any]]] = []
        if self.history is not None:
            try:
                self.history.mark_codex_started(job_id)
            except HistoryError:
                logger.warning("Codex 执行开始时间保存失败：job=%s", job_id)

        def capture_event(event: dict[str, Any]) -> None:
            if len(raw_events) >= 10_000:
                return
            envelope = redact_codex_event(event)
            event = (datetime.now(timezone.utc).isoformat(), envelope)
            if self.history is not None:
                try:
                    self.history.append_codex_events(job_id, [event])
                    return
                except HistoryError:
                    pass
            raw_events.append(event)

        async def update_progress_card() -> None:
            async with update_lock:
                updated = await self.update_card(
                    job.progress_message_id, build_progress_card(state)
                )
            if not bool(getattr(updated, "success", False)):
                logger.warning("更新 CaseAgent 进度卡失败：job=%s", job_id)

        async def progress(phase: str) -> None:
            state["event_count"] += 1
            state["percent"] = min(90, max(state["percent"], 10 + state["event_count"] * 10))
            state["phase"] = phase
            self._update_history(
                job_id,
                status="running",
                phase=phase,
                progress=int(state["percent"]),
                event_type="codex.phase",
            )
            await update_progress_card()

        async def heartbeat() -> None:
            while True:
                await asyncio.sleep(self.progress_update_seconds)
                await update_progress_card()

        heartbeat_task = asyncio.create_task(heartbeat())

        async def stop_heartbeat() -> None:
            if not heartbeat_task.done():
                heartbeat_task.cancel()
            await asyncio.gather(heartbeat_task, return_exceptions=True)

        try:
            result = await self.runner.run(
                job.submission,
                on_progress=progress,
                on_event=capture_event,
                cancel_event=cancellation,
            )
            await stop_heartbeat()
            self._update_history(
                job_id,
                status="completed",
                phase="归因完成",
                progress=100,
                result=result.model_dump(mode="json"),
                event_type="codex.completed",
                codex_completed_at=datetime.now(timezone.utc).isoformat(),
            )
            updated = await self.update_card(
                job.progress_message_id,
                (
                    build_answer_card(result, job_id=job_id)
                    if self.answer_card
                    else build_progress_card(state, terminal="success")
                ),
            )
            if not bool(getattr(updated, "success", False)):
                logger.error(
                    "更新 CaseAgent 结果卡失败：job=%s error=%s",
                    job_id,
                    getattr(updated, "error", None),
                )
        except CodexCancelledError:
            await stop_heartbeat()
            state["phase"] = "归因已取消"
            self._update_history(
                job_id,
                status="cancelled",
                phase=str(state["phase"]),
                failure_reason="归因已取消",
                event_type="codex.cancelled",
                codex_completed_at=datetime.now(timezone.utc).isoformat(),
            )
            await self.update_card(job.progress_message_id,
                                   build_progress_card(state, terminal="cancelled"))
        except CodexRunnerError as exc:
            await stop_heartbeat()
            logger.warning("Codex 归因任务失败：job=%s error=%s", job_id, exc)
            state["phase"] = "归因执行失败"
            self._update_history(
                job_id,
                status="failed",
                phase=str(state["phase"]),
                failure_reason=str(exc),
                event_type="codex.failed",
                codex_completed_at=datetime.now(timezone.utc).isoformat(),
            )
            updated = await self.update_card(
                job.progress_message_id, build_progress_card(state, terminal="failure")
            )
            if not bool(getattr(updated, "success", False)):
                logger.warning("更新 CaseAgent 失败卡失败：job=%s", job_id)
        except Exception:
            await stop_heartbeat()
            logger.exception("CaseAgent 归因任务发生未预期错误：job=%s", job_id)
            state["phase"] = "归因执行失败"
            self._update_history(
                job_id,
                status="failed",
                phase=str(state["phase"]),
                failure_reason="归因执行发生内部错误",
                event_type="codex.failed",
                codex_completed_at=datetime.now(timezone.utc).isoformat(),
            )
            updated = await self.update_card(
                job.progress_message_id, build_progress_card(state, terminal="failure")
            )
            if not bool(getattr(updated, "success", False)):
                logger.warning("更新 CaseAgent 内部错误卡失败：job=%s", job_id)
        finally:
            await stop_heartbeat()
            self._record_codex_events(job_id, raw_events)
            self.registry.finish(job_id)

    async def wait_for_tasks(self) -> None:
        if self._tasks:
            await asyncio.gather(*tuple(self._tasks))

    def _record_failed_submission(
        self,
        *,
        status: str,
        failure_reason: str,
        form: dict[str, Any],
        app_id: str,
        tenant_key: str,
        chat_id: str,
        operator_open_id: str,
    ) -> None:
        if self.history is None:
            return
        try:
            self.history.record_failure(
                status=status,
                failure_reason=failure_reason,
                form=form,
                app_id=app_id,
                tenant_key=tenant_key,
                chat_id=chat_id,
                operator_open_id=operator_open_id,
            )
        except HistoryError:
            logger.warning("失败提交记录保存失败：status=%s", status)

    def _update_history(self, job_id: str, **changes: Any) -> None:
        if self.history is None:
            return
        try:
            self.history.update_status(job_id, **changes)
        except HistoryError:
            logger.warning("提交状态保存失败：job=%s status=%s", job_id, changes.get("status"))

    def _record_codex_events(
        self, job_id: str, events: list[tuple[str, dict[str, Any]]]
    ) -> None:
        if self.history is None or not events:
            return
        try:
            self.history.append_codex_events(job_id, events)
        except HistoryError:
            logger.warning("Codex 原始事件保存失败：job=%s", job_id)

    @staticmethod
    def _normalize_form(form: dict[str, Any]) -> dict[str, Any]:
        normalized = dict(form)
        for name in ("occurred_on", "store", "material", "anomaly", "trace_target"):
            value = normalized.get(name)
            if isinstance(value, dict):
                for key in ("date", "value", "text", "input_value"):
                    if key in value:
                        value = value[key]
                        break
            normalized[name] = value
        normalized["occurred_on"] = CaseController._normalize_date(
            normalized.get("occurred_on")
        )
        return normalized

    @staticmethod
    def _normalize_date(value: Any) -> Any:
        if isinstance(value, datetime):
            return value.date().isoformat()
        if isinstance(value, date):
            return value.isoformat()
        if isinstance(value, (int, float)):
            if isinstance(value, int) and 10_000_000 <= value <= 99_999_999:
                try:
                    return datetime.strptime(str(value), "%Y%m%d").date().isoformat()
                except ValueError:
                    return value
            timestamp = float(value)
            if timestamp > 100_000_000_000:
                timestamp /= 1000
            try:
                return datetime.fromtimestamp(timestamp, timezone.utc).date().isoformat()
            except (OverflowError, OSError, ValueError):
                return value
        if not isinstance(value, str):
            return value

        text = value.strip()
        if text[:1] in {'"', "{", "["}:
            try:
                decoded = json.loads(text)
            except json.JSONDecodeError:
                pass
            else:
                if decoded != value:
                    if isinstance(decoded, dict):
                        for key in ("date", "value", "text", "input_value"):
                            if key in decoded:
                                return CaseController._normalize_date(decoded[key])
                    return CaseController._normalize_date(decoded)
        if len(text) == 8 and text.isdigit():
            try:
                return datetime.strptime(text, "%Y%m%d").date().isoformat()
            except ValueError:
                return value
        if text.isdigit() and len(text) in {10, 13}:
            return CaseController._normalize_date(int(text))
        numeric_timestamp = re.fullmatch(r"(\d{10}|\d{13})\.0+", text)
        if numeric_timestamp:
            return CaseController._normalize_date(int(numeric_timestamp.group(1)))
        embedded = re.search(
            r"(?<!\d)(\d{4})[-/.年](\d{1,2})[-/.月](\d{1,2})(?:日)?(?!\d)",
            text,
        )
        if embedded:
            try:
                return date(
                    int(embedded.group(1)),
                    int(embedded.group(2)),
                    int(embedded.group(3)),
                ).isoformat()
            except ValueError:
                return value
        for pattern in ("%Y/%m/%d", "%Y年%m月%d日"):
            try:
                return datetime.strptime(text, pattern).date().isoformat()
            except ValueError:
                pass
        try:
            return date.fromisoformat(text).isoformat()
        except ValueError:
            pass
        try:
            return datetime.fromisoformat(text.replace("Z", "+00:00")).date().isoformat()
        except ValueError:
            return value

    @staticmethod
    def _date_fingerprint(value: Any) -> dict[str, object]:
        text = str(value)
        return {
            "length": len(text),
            "digits": sum(character.isdigit() for character in text),
            "has_dash": "-" in text,
            "has_slash": "/" in text,
            "has_colon": ":" in text,
            "starts_json": text[:1] in {'"', "{", "["},
        }
