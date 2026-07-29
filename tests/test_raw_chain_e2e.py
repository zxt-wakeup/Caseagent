import asyncio
import http.cookiejar
import json
import sqlite3
import threading
import urllib.request
from types import SimpleNamespace

from caseagent_host.adapters.inbound.admin import server as admin_server
from caseagent_host.casework.codex_runner import CodexRunner
from caseagent_plugin.controller import CaseController
from caseagent_host.casework.submission_history import SubmissionHistory
from caseagent_host.casework.models import SessionIdentity
from caseagent_host.casework.sessions import ReserveResult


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


def fake_codex(tmp_path):
    result = "原因1：库存同步延迟。对象记录晚于业务事件入库。"
    events = [
        {"type": "thread.started", "thread_id": "thread-private", "session_token": "session-private"},
        {
            "type": "item.started",
            "item": {
                "type": "command_execution",
                "command": "python readonly_odps_query.py --sql 'select * from inventory' OPENAI_API_KEY=sk-proj-private",
            },
        },
        {
            "type": "item.completed",
            "item": {
                "type": "command_execution",
                "command": "python readonly_odps_query.py",
                "status": "completed",
                "exit_code": 0,
                "aggregated_output": "row_count=12 app_secret=private-app-secret",
            },
        },
        {"type": "item.completed", "item": {"type": "agent_message", "text": result}},
        {"type": "turn.completed", "usage": {"input_tokens": 1200, "output_tokens": 200, "secret": "usage-private"}},
    ]
    executable = tmp_path / "codex"
    executable.write_text(
        "#!/usr/bin/env python3\n"
        "import json, sys\n"
        "sys.stdin.read()\n"
        f"events = {events!r}\n"
        "for event in events:\n"
        "    print(json.dumps(event, ensure_ascii=False), flush=True)\n",
        encoding="utf-8",
    )
    executable.chmod(0o755)
    return executable


def test_submission_to_authenticated_admin_raw_chain(tmp_path, monkeypatch):
    history_path = tmp_path / "submissions.sqlite3"
    history = SubmissionHistory(history_path)
    caseagent_root = tmp_path / "caseagent"
    caseagent_root.mkdir()
    runner = CodexRunner(
        codex_path=fake_codex(tmp_path),
        caseagent_root=caseagent_root,
        model="gpt-test",
        timeout_seconds=10,
    )
    transport = Transport()
    controller = CaseController(
        send_card=transport.send,
        update_card=transport.update,
        runner=runner,
        history=history,
        progress_update_seconds=60,
    )
    owner = SessionIdentity(
        app_id="app",
        tenant_key="tenant",
        chat_id="chat",
        thread_id="thread",
        operator_open_id="on_user",
    )

    async def submit():
        nonce = controller.nonces.issue(owner)
        reserved = await controller.submit_form(
            nonce=nonce,
            form={
                "occurred_on": "2026-07-15",
                "store": "001",
                "material": "M1",
                "anomaly": "库存异常",
                "trace_target": "可用库存",
            },
            app_id=owner.app_id,
            tenant_key=owner.tenant_key,
            chat_id=owner.chat_id,
            operator_open_id=owner.operator_open_id,
        )
        assert reserved is ReserveResult.STARTED
        await controller.wait_for_tasks()

    asyncio.run(submit())

    lifecycle = history.list_events(history.list_for(owner)[0]["job_id"])
    assert lifecycle[-1]["event_type"] == "codex.completed"
    assert transport.updated[-1][1]["header"]["title"]["content"] == "CaseAgent 初步归因结果"

    monkeypatch.setattr(admin_server, "HISTORY_PATH", history_path)
    monkeypatch.setattr(
        admin_server.AdminHandler, "auth", admin_server.AdminAuth(tmp_path / "admin_auth.json")
    )
    monkeypatch.setattr(
        admin_server.AdminHandler, "sessions", admin_server.AdminSessions()
    )
    monkeypatch.setattr(admin_server.AdminHandler, "_login_attempts", {})
    httpd = admin_server.ThreadingHTTPServer(("127.0.0.1", 0), admin_server.AdminHandler)
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    base_url = f"http://127.0.0.1:{httpd.server_port}"
    opener = urllib.request.build_opener(
        urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar())
    )
    try:
        login_request = urllib.request.Request(
            f"{base_url}/api/auth/login",
            data=json.dumps(
                {"username": "admin", "password": "haidilao2026"}
            ).encode(),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with opener.open(login_request) as response:
            assert response.status == 200

        with opener.open(f"{base_url}/api/sessions") as response:
            sessions = json.load(response)
        assert len(sessions) == 1
        assert sessions[0]["status"] == "completed"
        assert sessions[0]["result"]["reasons"] == (
            "原因1：库存同步延迟。对象记录晚于业务事件入库。"
        )
        assert "readonly_odps_query" not in json.dumps(sessions, ensure_ascii=False)

        job_id = sessions[0]["job_id"]
        with opener.open(
            f"{base_url}/api/sessions/{job_id}/codex-events"
        ) as response:
            raw = json.load(response)
        assert raw["total"] == 5
        assert [item["event_type"] for item in raw["items"]] == [
            "thread.started",
            "item.started",
            "item.completed",
            "item.completed",
            "turn.completed",
        ]
        serialized = json.dumps(raw, ensure_ascii=False)
        assert "select * from inventory" in serialized
        assert "row_count=12" in serialized
        assert "command_execution" in serialized
        assert "[REDACTED:credential]" in serialized
        assert "sk-proj-private" not in serialized
        assert "private-app-secret" not in serialized
        assert "usage-private" not in serialized
        assert "session-private" not in serialized
    finally:
        httpd.shutdown()
        thread.join(timeout=2)
        httpd.server_close()


def test_failed_codex_run_keeps_already_received_raw_event_prefix(tmp_path):
    history_path = tmp_path / "submissions.sqlite3"
    history = SubmissionHistory(history_path)
    caseagent_root = tmp_path / "caseagent"
    caseagent_root.mkdir()
    executable = tmp_path / "codex"
    executable.write_text(
        "#!/usr/bin/env python3\n"
        "import json, sys\n"
        "sys.stdin.read()\n"
        "print(json.dumps({'type':'thread.started','access_token':'private-token'}), flush=True)\n"
        "print('not-json', flush=True)\n",
        encoding="utf-8",
    )
    executable.chmod(0o755)
    controller = CaseController(
        send_card=Transport().send,
        update_card=Transport().update,
        runner=CodexRunner(
            codex_path=executable,
            caseagent_root=caseagent_root,
            model="gpt-test",
            timeout_seconds=10,
        ),
        history=history,
        progress_update_seconds=60,
    )
    owner = SessionIdentity(
        app_id="app",
        tenant_key="tenant",
        chat_id="chat",
        thread_id="thread",
        operator_open_id="on_user",
    )

    async def submit():
        nonce = controller.nonces.issue(owner)
        assert await controller.submit_form(
            nonce=nonce,
            form={"occurred_on": "2026-07-15", "store": "001", "material": "M1", "anomaly": "库存异常"},
            app_id=owner.app_id,
            tenant_key=owner.tenant_key,
            chat_id=owner.chat_id,
            operator_open_id=owner.operator_open_id,
        ) is ReserveResult.STARTED
        await controller.wait_for_tasks()

    asyncio.run(submit())

    job_id = history.list_for(owner)[0]["job_id"]
    raw = history.list_codex_events(job_id)
    with sqlite3.connect(history_path) as connection:
        status, reason = connection.execute(
            "SELECT status, failure_reason FROM submissions WHERE job_id = ?",
            (job_id,),
        ).fetchone()
    assert status == "failed"
    assert reason == "Codex 事件格式无效"
    assert len(raw) == 1
    assert raw[0]["event_type"] == "thread.started"
    assert raw[0]["payload"]["access_token"] == "[REDACTED:credential]"
    assert "private-token" not in str(raw)
