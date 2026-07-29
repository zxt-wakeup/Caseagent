import asyncio
import json
from types import SimpleNamespace

import pytest
from lark_oapi.event.callback.model.p2_card_action_trigger import P2CardActionTrigger

import caseagent_plugin.adapter_patch as adapter_patch
from caseagent_plugin.adapter_patch import install
from caseagent_plugin.controller import CaseController
from caseagent_host.casework.submission_history import SubmissionHistory
from caseagent_host.casework.models import AttributionResult, SessionIdentity
from caseagent_host.casework.runtime_config import CaseAgentRuntimeConfig


@pytest.fixture(autouse=True)
def isolate_adapter_history(tmp_path, monkeypatch):
    monkeypatch.setattr(
        adapter_patch,
        "SubmissionHistory",
        lambda: SubmissionHistory(tmp_path / "submissions.sqlite3"),
    )


def test_adapter_applies_runtime_configuration(monkeypatch):
    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = None

        async def _handle_message_with_guards(self, event):
            return None

        async def _handle_card_action_event(self, data):
            return None

    monkeypatch.setattr(
        adapter_patch,
        "load_runtime_config",
        lambda: CaseAgentRuntimeConfig(
            model="gpt-admin",
            enabled=False,
            route_all_messages=False,
            answer_card=False,
            max_concurrent=7,
            timeout_seconds=1200,
            progress_update_seconds=25,
        ),
    )

    assert install(FakeAdapter)
    adapter = FakeAdapter()

    assert adapter._caseagent_enabled is False
    assert adapter._caseagent_controller.runner.model == "gpt-admin"
    assert adapter._caseagent_controller.route_all_messages is False
    assert adapter._caseagent_controller.answer_card is False
    assert adapter._caseagent_controller.runner.timeout_seconds == 1200
    assert adapter._caseagent_controller.progress_update_seconds == 25
    assert adapter._caseagent_controller.max_concurrent == 4


def test_adapter_routes_only_allowed_commands_and_keeps_identity_fields():
    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = None
        async def _handle_message_with_guards(self, event):
            raise AssertionError("Hermes agent path must not run")
        async def _handle_card_action_event(self, data):
            return None

    assert install(FakeAdapter)
    adapter = FakeAdapter()
    calls = []

    async def handle(identity, text, **kwargs):
        calls.append((identity, text, kwargs))
    adapter._caseagent_controller.handle_command = handle
    event = SimpleNamespace(
        text="/case", message_id="m1",
        raw_message=SimpleNamespace(header=SimpleNamespace(tenant_key="tenant")),
        source=SimpleNamespace(chat_id="chat", thread_id="thread", user_id_alt="u1", user_id=""),
    )

    asyncio.run(adapter._handle_message_with_guards(event))

    identity, text, kwargs = calls[0]
    assert text == "/case"
    assert (identity.app_id, identity.tenant_key, identity.chat_id,
            identity.thread_id, identity.operator_open_id) == (
                "app", "tenant", "chat", "thread", "u1")
    assert kwargs == {"reply_to": "m1"}


def test_form_callback_uses_operator_tenant_and_form_values():
    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = None
        async def _handle_message_with_guards(self, event):
            return None
        async def _handle_card_action_event(self, data):
            return None

    assert install(FakeAdapter)
    adapter = FakeAdapter()
    calls = []
    async def submit(**kwargs):
        calls.append(kwargs)
    adapter._caseagent_controller.submit_form = submit
    action = SimpleNamespace(
        value={"caseagent_action": "submit", "nonce": "n1"},
        form_value={"occurred_on": "2026-07-13", "store": "001",
                    "material": "M1", "anomaly": "异常"},
    )
    data = SimpleNamespace(event=SimpleNamespace(
        action=action,
        operator=SimpleNamespace(
            tenant_key="tenant", open_id="open-u1", user_id="user-u1", union_id="u1"
        ),
        context=SimpleNamespace(open_chat_id="chat", open_message_id="m1"),
    ))

    asyncio.run(adapter._handle_card_action_event(data))
    assert calls == [{
        "nonce": "n1", "form": action.form_value, "app_id": "app",
        "tenant_key": "tenant", "chat_id": "chat", "operator_open_id": "u1",
        "reply_to": "m1",
    }]


def test_manual_review_content_uses_free_text_reasons_directly():
    case_text, ai_answer = adapter_patch._manual_review_content({
        "occurred_on": "2026-07-13",
        "store": "001",
        "material": "M1",
        "anomaly": "库存异常",
        "result_json": json.dumps(
            {"reasons": "原因1：库存流水同步延迟。"}, ensure_ascii=False
        ),
    })

    assert "Case 内容：库存异常" in case_text
    assert ai_answer == "原因1：库存流水同步延迟。"


def test_official_feishu_date_callback_reaches_runner():
    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = None
        async def _handle_message_with_guards(self, event):
            return None
        async def _handle_card_action_event(self, data):
            return None

    class Runner:
        def __init__(self):
            self.submissions = []
        async def run(self, submission, **kwargs):
            self.submissions.append(submission)
            return AttributionResult(reasons="原因：库存流水同步延迟。")

    sent = []
    updated = []
    async def send(chat_id, card, **kwargs):
        sent.append(card)
        return SimpleNamespace(success=True, message_id="progress-1")
    async def update(message_id, card):
        updated.append(card)
        return SimpleNamespace(success=True, message_id=message_id)

    assert install(FakeAdapter)
    adapter = FakeAdapter()
    runner = Runner()
    controller = CaseController(send_card=send, update_card=update, runner=runner)
    adapter._caseagent_controller = controller
    identity = SessionIdentity(
        app_id="app", tenant_key="tenant", chat_id="chat",
        thread_id="thread", operator_open_id="u1",
    )
    nonce = controller.nonces.issue(identity)
    callback = P2CardActionTrigger({
        "event": {
            "operator": {
                "tenant_key": "tenant", "open_id": "open-u1", "union_id": "u1"
            },
            "action": {
                "value": {"caseagent_action": "submit", "nonce": nonce},
                "tag": "button",
                "name": "submit_case",
                "form_value": {
                    "occurred_on": "2026-07-13 +0800",
                    "store": "001",
                    "material": "M1",
                    "anomaly": "库存异常",
                    "trace_target": "可用库存",
                },
            },
            "context": {"open_chat_id": "chat", "open_message_id": "m1"},
        }
    })

    async def invoke():
        await adapter._handle_card_action_event(callback)
        await controller.wait_for_tasks()

    asyncio.run(invoke())

    assert len(runner.submissions) == 1
    assert runner.submissions[0].occurred_on.isoformat() == "2026-07-13"
    assert len(sent) == 1
    assert len(updated) >= 1


def test_card_updates_use_patch_message_api():
    calls = []

    class MessageApi:
        def patch(self, request):
            calls.append(request)
            return SimpleNamespace(code=0, msg="success", data=None)

    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = SimpleNamespace(
                im=SimpleNamespace(v1=SimpleNamespace(message=MessageApi()))
            )
        async def _handle_message_with_guards(self, event):
            return None
        async def _handle_card_action_event(self, data):
            return None
        async def _run_blocking(self, function, request):
            return function(request)
        def _finalize_send_result(self, response, fallback):
            return SimpleNamespace(
                success=response.code == 0,
                error=None if response.code == 0 else fallback,
                message_id=None,
            )

    assert install(FakeAdapter)
    adapter = FakeAdapter()

    result = asyncio.run(
        adapter._caseagent_update_card("message-1", {"header": {}, "elements": []})
    )

    assert result.success is True
    assert result.message_id == "message-1"
    assert len(calls) == 1
    assert calls[0].message_id == "message-1"
    assert json.loads(calls[0].request_body.content) == {"header": {}, "elements": []}


def test_manual_review_button_sends_prefilled_approval_form():
    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = None
        async def _handle_message_with_guards(self, event):
            return None
        async def _handle_card_action_event(self, data):
            return None

    class History:
        def get_job(self, job_id, *, chat_id):
            assert (job_id, chat_id) == ("stale-job", "chat")
            return None

        def get_latest_completed(self, *, chat_id):
            assert chat_id == "chat"
            return {
                "job_id": "job-1",
                "status": "completed",
                "occurred_on": "2026-07-13",
                "store": "001",
                "material": "M1",
                "anomaly": "库存异常",
                "trace_target": "可用库存",
                "result_json": json.dumps({
                    "case_summary": "摘要",
                    "status": "confirmed",
                    "reasons": [{
                        "title": "原因", "description": "说明", "evidence": ["证据"]
                    }],
                    "impact": "影响",
                }, ensure_ascii=False),
            }

    assert install(FakeAdapter)
    adapter = FakeAdapter()
    adapter._caseagent_controller.history = History()
    sent = []

    async def send(chat_id, card, **kwargs):
        sent.append((chat_id, card))
        return SimpleNamespace(success=True, message_id="manual-form")

    adapter._caseagent_send_card = send
    updates = []

    async def update(message_id, card):
        updates.append((message_id, card))
        return SimpleNamespace(success=True, message_id=message_id)

    adapter._caseagent_update_card = update
    data = SimpleNamespace(event=SimpleNamespace(
        action=SimpleNamespace(
            value={"caseagent_action": "start_manual_review", "job_id": "stale-job"},
            form_value={},
        ),
        operator=SimpleNamespace(open_id="open-u1", tenant_key="tenant"),
        context=SimpleNamespace(open_chat_id="chat", open_message_id="result-message"),
    ))

    async def invoke_twice():
        await adapter._handle_card_action_event(data)
        await adapter._handle_card_action_event(data)

    asyncio.run(invoke_twice())

    assert len(sent) == 1
    assert len(updates) == 2
    assert all(message_id == "result-message" for message_id, _ in updates)
    assert all("人工排查审批已发起" in json.dumps(card, ensure_ascii=False)
               for _, card in updates)
    assert all('"tag": "button"' not in json.dumps(card, ensure_ascii=False)
               for _, card in updates)
    assert sent[0][0] == "chat"
    assert sent[0][1]["header"]["title"]["content"] == "发起人工排查审批"
    assert "2026-07-13" in json.dumps(sent[0][1], ensure_ascii=False)
    assert "摘要" in json.dumps(sent[0][1], ensure_ascii=False)
    assert '"job_id": "job-1"' in json.dumps(sent[0][1], ensure_ascii=False)


def test_manual_review_submission_builds_supply_chain_approval_request():
    calls = []

    class InstanceApi:
        def create(self, request):
            calls.append(request)
            return SimpleNamespace(
                success=lambda: True,
                data=SimpleNamespace(instance_code="approval-instance-1"),
            )

    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = SimpleNamespace(
                approval=SimpleNamespace(v4=SimpleNamespace(instance=InstanceApi()))
            )
        async def _handle_message_with_guards(self, event):
            return None
        async def _handle_card_action_event(self, data):
            return None
        async def _run_blocking(self, function, request):
            return function(request)

    assert install(FakeAdapter)
    adapter = FakeAdapter()
    success, instance_code, error = asyncio.run(
        adapter._caseagent_create_manual_review(
            open_id="open-u1",
            problem_type="数据问题",
            is_historical_similar="否",
            case_handler_open_id="ou_f226e9427d84ac099e7103c858737da3",
            case_text="原始 Case",
            ai_answer="归因结论",
            job_id="job-1",
        )
    )

    assert (success, instance_code, error) == (True, "approval-instance-1", "")
    body = calls[0].request_body
    assert body.open_id == "open-u1"
    assert body.approval_code == "1BCF19FD-14FE-4809-87B1-735CD64643C2"
    assert body.node_approver_open_id_list[0].value == [
        "ou_f226e9427d84ac099e7103c858737da3"
    ]
    form = json.loads(body.form)
    assert any(item.get("value") == "原始 Case" for item in form)
    assert any(item.get("value") == "归因结论" for item in form)


def test_manual_review_submission_creates_only_one_approval_instance():
    class FakeAdapter:
        def __init__(self):
            self._app_id = "app"
            self._client = None
        async def _handle_message_with_guards(self, event):
            return None
        async def _handle_card_action_event(self, data):
            return None

    class History:
        def get_job(self, job_id, *, chat_id):
            return {
                "job_id": job_id,
                "status": "completed",
                "occurred_on": "2026-07-13",
                "store": "001",
                "material": "M1",
                "anomaly": "库存异常",
                "trace_target": "可用库存",
                "result_json": json.dumps({
                    "case_summary": "摘要",
                    "status": "confirmed",
                    "reasons": [{
                        "title": "原因", "description": "说明", "evidence": ["证据"]
                    }],
                    "impact": "影响",
                }, ensure_ascii=False),
            }

    assert install(FakeAdapter)
    adapter = FakeAdapter()
    adapter._caseagent_controller.history = History()
    create_calls = []
    updates = []

    async def create(**kwargs):
        create_calls.append(kwargs)
        return True, "approval-instance-1", ""

    async def update(message_id, card):
        updates.append((message_id, card))
        return SimpleNamespace(success=True, message_id=message_id)

    adapter._caseagent_create_manual_review = create
    adapter._caseagent_update_card = update
    data = SimpleNamespace(event=SimpleNamespace(
        action=SimpleNamespace(
            value={"caseagent_action": "submit_manual_review", "job_id": "job-1"},
            form_value={
                "problem_type": "数据问题",
                "is_historical_similar": "否",
                "case_handler_open_id": "ou_f226e9427d84ac099e7103c858737da3",
                "case_content": "原始 Case",
                "ai_answer": "归因结论",
            },
        ),
        operator=SimpleNamespace(open_id="open-u1", tenant_key="tenant"),
        context=SimpleNamespace(open_chat_id="chat", open_message_id="manual-form"),
    ))

    async def invoke_twice():
        await adapter._handle_card_action_event(data)
        await adapter._handle_card_action_event(data)

    asyncio.run(invoke_twice())

    assert len(create_calls) == 1
    assert len(updates) == 2
    assert all(message_id == "manual-form" for message_id, _ in updates)
    assert all("人工排查审批已创建" in json.dumps(card, ensure_ascii=False)
               for _, card in updates)
