import asyncio
import sqlite3
from datetime import datetime, timezone
from types import SimpleNamespace

import pytest

from caseagent_host.casework.codex_runner import CodexCancelledError, CodexTimeoutError
from caseagent_plugin.controller import CaseController
from caseagent_host.casework.submission_history import SubmissionHistory
from caseagent_host.casework.models import AttributionResult, SessionIdentity
from caseagent_host.casework.sessions import ReserveResult, SessionRegistry


def identity(user: str) -> SessionIdentity:
    return SessionIdentity(app_id="app", tenant_key="tenant", chat_id="chat",
                           thread_id="thread", operator_open_id=user)


def form() -> dict[str, str]:
    return {"occurred_on": "2026-07-13", "store": "001", "material": "M1",
            "anomaly": "库存异常"}


def result() -> AttributionResult:
    return AttributionResult(reasons="原因：库存流水同步延迟。")


class Transport:
    def __init__(self):
        self.sent = []
        self.updated = []

    async def send(self, chat_id, card, **kwargs):
        self.sent.append((chat_id, card, kwargs))
        return SimpleNamespace(success=True, message_id=f"message-{len(self.sent)}")

    async def update(self, message_id, card):
        self.updated.append((message_id, card))
        return SimpleNamespace(success=True, message_id=message_id)


class BlockingRunner:
    def __init__(self, outcome="success"):
        self.started = asyncio.Event()
        self.release = asyncio.Event()
        self.outcome = outcome
        self.calls = []

    async def run(self, submission, *, on_progress, cancel_event, on_event=None):
        self.calls.append(submission)
        self.started.set()
        release = asyncio.create_task(self.release.wait())
        cancel = asyncio.create_task(cancel_event.wait())
        await asyncio.wait((release, cancel), return_when=asyncio.FIRST_COMPLETED)
        release.cancel()
        cancel.cancel()
        if cancel_event.is_set():
            raise CodexCancelledError("归因已取消")
        if self.outcome == "timeout":
            raise CodexTimeoutError("归因执行超时")
        return result()


class UnexpectedFailureRunner:
    async def run(self, submission, *, on_progress, cancel_event, on_event=None):
        raise RuntimeError("sensitive implementation detail")


class ProgressRunner:
    async def run(self, submission, *, on_progress, cancel_event, on_event=None):
        if on_event:
            on_event({"type": "thread.started", "thread_id": "thread-1"})
        await on_progress("正在加载 CaseAgent 入口与路由技能")
        if on_event:
            on_event({"type": "item.started", "item": {"type": "command_execution", "command": "query --token secret-value"}})
        await on_progress("正在查询门店与物料对象数据")
        if on_event:
            on_event({"type": "turn.completed", "usage": {"input_tokens": 10}})
        return result()


async def submit(controller, owner):
    nonce = controller.nonces.issue(owner)
    return await controller.submit_form(
        nonce=nonce, form=form(), app_id=owner.app_id, tenant_key=owner.tenant_key,
        chat_id=owner.chat_id, operator_open_id=owner.operator_open_id)


def test_same_session_second_submission_is_immediately_rejected():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(send_card=transport.send, update_card=transport.update,
                                    runner=runner)
        owner = identity("u1")
        assert await submit(controller, owner) is ReserveResult.STARTED
        assert await submit(controller, owner) is ReserveResult.SESSION_BUSY
        runner.release.set()
        await controller.wait_for_tasks()
        assert len(runner.calls) == 1
    asyncio.run(invoke())


def test_four_sessions_run_and_fifth_is_rejected():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(send_card=transport.send, update_card=transport.update,
                                    runner=runner)
        for index in range(4):
            assert await submit(controller, identity(f"u{index}")) is ReserveResult.STARTED
        assert await submit(controller, identity("u5")) is ReserveResult.CAPACITY_BUSY
        runner.release.set()
        await controller.wait_for_tasks()
        assert len(runner.calls) == 4
    asyncio.run(invoke())


def test_capacity_message_uses_configured_limit():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=runner,
            max_concurrent=2,
        )
        assert await submit(controller, identity("u1")) is ReserveResult.STARTED
        assert await submit(controller, identity("u2")) is ReserveResult.STARTED
        assert await submit(controller, identity("u3")) is ReserveResult.CAPACITY_BUSY
        assert "最多同时处理 2 个任务" in str(transport.sent[-1][1])
        runner.release.set()
        await controller.wait_for_tasks()

    asyncio.run(invoke())


def test_stop_cannot_cancel_another_user_task():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(send_card=transport.send, update_card=transport.update,
                                    runner=runner)
        owner = identity("u1")
        await submit(controller, owner)
        await runner.started.wait()
        await controller.handle_command(identity("u2"), "/stop")
        assert controller.registry.status(owner).stop_requested is False
        idle_card = transport.sent[-1][1]
        assert idle_card["header"]["title"]["content"] == "Case 任务状态"
        assert idle_card["header"]["template"] == "grey"
        assert "任务繁忙" not in str(idle_card)
        assert "当前没有正在执行的任务" in str(idle_card)
        await controller.handle_command(owner, "/stop")
        await controller.wait_for_tasks()
    asyncio.run(invoke())


def test_another_user_in_same_chat_can_submit_form_and_owns_task():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(
            send_card=transport.send, update_card=transport.update, runner=runner
        )
        issuer = identity("u1")
        nonce = controller.nonces.issue(issuer)
        assert await controller.submit_form(
            nonce=nonce,
            form=form(),
            app_id=issuer.app_id,
            tenant_key=issuer.tenant_key,
            chat_id=issuer.chat_id,
            operator_open_id="u2",
        ) is ReserveResult.STARTED
        submitter = identity("u2")
        assert controller.registry.status(submitter) is not None
        assert controller.registry.status(issuer) is None
        await controller.handle_command(submitter, "/stop")
        await controller.wait_for_tasks()

    asyncio.run(invoke())


def test_feishu_wrapped_form_values_are_normalized_and_persisted(tmp_path):
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        path = tmp_path / "submissions.sqlite3"
        history = SubmissionHistory(path)
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=runner,
            history=history,
        )
        owner = identity("u1")
        nonce = controller.nonces.issue(owner)
        wrapped_form = {
            "occurred_on": {"date": "2026-07-13"},
            "store": {"value": "001"},
            "material": {"text": "M1"},
            "anomaly": {"input_value": "库存异常"},
            "trace_target": {"value": "可用库存"},
        }

        assert await controller.submit_form(
            nonce=nonce,
            form=wrapped_form,
            app_id=owner.app_id,
            tenant_key=owner.tenant_key,
            chat_id=owner.chat_id,
            operator_open_id="u2",
        ) is ReserveResult.STARTED

        submitter = identity("u2")
        rows = SubmissionHistory(path).list_for(submitter)
        assert len(rows) == 1
        assert rows[0]["store"] == "001"
        assert rows[0]["anomaly"] == "库存异常"
        await controller.handle_command(submitter, "/stop")
        await controller.wait_for_tasks()

    asyncio.run(invoke())


@pytest.mark.parametrize(
    "raw_date",
    (
        "20260713",
        "2026/07/13",
        "2026年07月13日",
        "2026-07-13 00:00:00",
        "2026-07-13T00:00:00+08:00",
        "2026-07-13 +0800",
        "2026-07-13 00:00:00 +0800 CST",
        "日期：2026-07-13（星期一）",
        '"2026-07-13"',
        '{"date":"2026-07-13"}',
        20260713,
        str(int(datetime(2026, 7, 13, tzinfo=timezone.utc).timestamp())),
        str(int(datetime(2026, 7, 13, tzinfo=timezone.utc).timestamp() * 1000)),
    ),
)
def test_feishu_date_formats_are_normalized(raw_date):
    normalized = CaseController._normalize_form({"occurred_on": raw_date})
    assert normalized["occurred_on"] == "2026-07-13"


def test_invalid_form_does_not_consume_nonce():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(
            send_card=transport.send, update_card=transport.update, runner=runner
        )
        owner = identity("u1")
        nonce = controller.nonces.issue(owner)

        invalid = form() | {"occurred_on": "not-a-date"}
        assert await controller.submit_form(
            nonce=nonce, form=invalid, app_id=owner.app_id,
            tenant_key=owner.tenant_key, chat_id=owner.chat_id,
            operator_open_id=owner.operator_open_id,
        ) is None
        assert await controller.submit_form(
            nonce=nonce, form=form(), app_id=owner.app_id,
            tenant_key=owner.tenant_key, chat_id=owner.chat_id,
            operator_open_id=owner.operator_open_id,
        ) is ReserveResult.STARTED
        runner.release.set()
        await controller.wait_for_tasks()

    asyncio.run(invoke())


def test_invalid_form_is_persisted_as_failed_submission(tmp_path):
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        history = SubmissionHistory(tmp_path / "submissions.sqlite3")
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=runner,
            history=history,
        )
        owner = identity("u1")
        nonce = controller.nonces.issue(owner)

        assert await controller.submit_form(
            nonce=nonce,
            form=form() | {"occurred_on": "not-a-date"},
            app_id=owner.app_id,
            tenant_key=owner.tenant_key,
            chat_id=owner.chat_id,
            operator_open_id=owner.operator_open_id,
        ) is None

        failures = history.list_failures()
        assert len(failures) == 1
        assert failures[0]["status"] == "validation_failed"
        assert failures[0]["failure_reason"] == "表单内容无效"

    asyncio.run(invoke())


def test_timeout_status_is_persisted(tmp_path):
    async def invoke():
        transport = Transport()
        runner = BlockingRunner(outcome="timeout")
        history = SubmissionHistory(tmp_path / "submissions.sqlite3")
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=runner,
            history=history,
        )
        owner = identity("u1")
        await submit(controller, owner)
        await runner.started.wait()
        runner.release.set()
        await controller.wait_for_tasks()

        with sqlite3.connect(history.path) as connection:
            row = connection.execute(
                "SELECT status, phase, failure_reason FROM submissions"
            ).fetchone()
        assert row == ("failed", "归因执行失败", "归因执行超时")

    asyncio.run(invoke())


def test_unexpected_failure_is_persisted_without_sensitive_detail(tmp_path):
    async def invoke():
        transport = Transport()
        history = SubmissionHistory(tmp_path / "submissions.sqlite3")
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=UnexpectedFailureRunner(),
            history=history,
        )
        owner = identity("u1")
        await submit(controller, owner)
        await controller.wait_for_tasks()

        with sqlite3.connect(history.path) as connection:
            record = connection.execute(
                "SELECT status, failure_reason FROM submissions"
            ).fetchone()
        assert record == ("failed", "归因执行发生内部错误")
        assert "sensitive" not in str(transport.updated)
        assert controller.registry.status(owner) is None

    asyncio.run(invoke())


@pytest.mark.parametrize("outcome", ("timeout", "cancel"))
def test_timeout_and_cancel_release_session_slot_once(outcome):
    async def invoke():
        transport = Transport()
        runner = BlockingRunner(outcome="timeout" if outcome == "timeout" else "success")
        registry = SessionRegistry(global_limit=1)
        controller = CaseController(send_card=transport.send, update_card=transport.update,
                                    runner=runner, registry=registry)
        owner = identity("u1")
        await submit(controller, owner)
        await runner.started.wait()
        if outcome == "cancel":
            await controller.handle_command(owner, "/stop")
        else:
            runner.release.set()
        await controller.wait_for_tasks()
        assert registry.status(owner) is None
        assert await submit(controller, identity("u2")) is ReserveResult.STARTED
        runner.release.set()
        await controller.wait_for_tasks()
    asyncio.run(invoke())


def test_plain_text_opens_form_and_unknown_command_is_rejected():
    async def invoke():
        transport = Transport()
        controller = CaseController(send_card=transport.send, update_card=transport.update,
                                    runner=BlockingRunner())
        await controller.handle_command(identity("u1"), "普通文本")
        await controller.handle_command(identity("u1"), "/help")
        assert "首席排查官 · Case 提交" in str(transport.sent[0])
        assert "只支持 /case、/stop、/status。" in str(transport.sent[1])
    asyncio.run(invoke())


def test_plain_text_routing_can_be_disabled():
    async def invoke():
        transport = Transport()
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=BlockingRunner(),
            route_all_messages=False,
        )
        await controller.handle_command(identity("u1"), "普通文本")
        await controller.handle_command(identity("u1"), "/case")
        assert "只支持 /case、/stop、/status。" in str(transport.sent[0])
        assert "首席排查官 · Case 提交" in str(transport.sent[1])

    asyncio.run(invoke())


def test_progress_card_heartbeat_refreshes_without_fake_steps():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=runner,
            progress_update_seconds=0.01,
        )
        await submit(controller, identity("u1"))
        await runner.started.wait()
        await asyncio.sleep(0.035)

        heartbeat_cards = [card for _, card in transport.updated]
        assert len(heartbeat_cards) >= 2
        assert all("已观察步骤" in str(card) and "'content': '0'" in str(card)
                   for card in heartbeat_cards)
        assert all("当前耗时" in str(card) for card in heartbeat_cards)

        runner.release.set()
        await controller.wait_for_tasks()

    asyncio.run(invoke())


def test_result_replaces_progress_card_without_new_message():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=runner,
        )
        await submit(controller, identity("u1"))
        await runner.started.wait()
        runner.release.set()
        await controller.wait_for_tasks()

        assert len(transport.updated) == 1
        assert transport.updated[0][1]["header"]["title"]["content"] == "CaseAgent 初步归因结果"
        assert len(transport.sent) == 1

    asyncio.run(invoke())


def test_codex_process_events_are_persisted_in_order(tmp_path):
    async def invoke():
        transport = Transport()
        history = SubmissionHistory(tmp_path / "submissions.sqlite3")
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=ProgressRunner(),
            history=history,
        )
        await submit(controller, identity("u1"))
        await controller.wait_for_tasks()

        events = history.list_events(history.list_for(identity("u1"))[0]["job_id"])
        assert [event["event_type"] for event in events] == [
            "submission.accepted",
            "job.running",
            "codex.phase",
            "codex.phase",
            "codex.completed",
        ]
        assert [event["progress"] for event in events] == [5, 5, 20, 30, 100]
        assert events[-1]["phase"] == "归因完成"
        raw_events = history.list_codex_events(events[0]["job_id"] if "job_id" in events[0] else history.list_for(identity("u1"))[0]["job_id"])
        assert [event["event_type"] for event in raw_events] == [
            "thread.started", "item.started", "turn.completed",
        ]
        assert "secret-value" not in str(raw_events)
        assert "[REDACTED:credential]" in str(raw_events)
        with sqlite3.connect(history.path) as connection:
            timing = connection.execute(
                "SELECT codex_started_at, codex_completed_at FROM submissions"
            ).fetchone()
        assert timing[0]
        assert timing[1]
        assert timing[1] >= timing[0]

    asyncio.run(invoke())


def test_result_card_can_be_replaced_with_completion_status():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(
            send_card=transport.send,
            update_card=transport.update,
            runner=runner,
            answer_card=False,
        )
        await submit(controller, identity("u1"))
        await runner.started.wait()
        runner.release.set()
        await controller.wait_for_tasks()

        card = transport.updated[0][1]
        assert card["header"]["title"]["content"] == "CaseAgent 归因完成"
        assert "CaseAgent 初步归因结果" not in str(card)

    asyncio.run(invoke())


def test_form_submission_preserves_form_and_uses_one_progress_card():
    async def invoke():
        transport, runner = Transport(), BlockingRunner()
        controller = CaseController(
            send_card=transport.send, update_card=transport.update, runner=runner
        )
        owner = identity("u1")
        nonce = controller.nonces.issue(owner)

        assert await controller.submit_form(
            nonce=nonce,
            form=form(),
            app_id=owner.app_id,
            tenant_key=owner.tenant_key,
            chat_id=owner.chat_id,
            operator_open_id=owner.operator_open_id,
            reply_to="original-form-message",
        ) is ReserveResult.STARTED

        assert len(transport.sent) == 1
        assert "CaseAgent 归因进行中" in str(transport.sent[0][1])
        assert controller.registry.status(owner).progress_message_id == "message-1"
        assert transport.updated[0][0] == "original-form-message"
        assert "Case 已提交" in str(transport.updated[0][1])
        assert "归因分析" not in str(transport.updated[0][1])

        runner.release.set()
        await controller.wait_for_tasks()
        assert sum(
            message_id == "original-form-message" for message_id, _ in transport.updated
        ) == 1
        assert all(
            message_id == "message-1" for message_id, _ in transport.updated[1:]
        )
        assert len(transport.sent) == 1
        assert transport.updated[-1][1]["header"]["title"]["content"] == "CaseAgent 初步归因结果"

    asyncio.run(invoke())
