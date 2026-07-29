from __future__ import annotations

import hashlib
import http.cookiejar
import json
import asyncio
import sqlite3
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path
from types import SimpleNamespace
from urllib.parse import parse_qs, urlparse

import pytest

from caseagent_host.adapters.inbound.web import server
from caseagent_host.casework.models import AttributionResult
from caseagent_host.casework.web_history import WebCaseHistory
from caseagent_host.casework.web_users import WebUserConflictError, WebUserStore


def credential(path: Path, username: str = "caseuser", password: str = "strong-pass") -> None:
    salt = bytes.fromhex("00112233445566778899aabbccddeeff")
    payload = {
        "username": username,
        "salt": salt.hex(),
        "iterations": 1,
        "password_hash": hashlib.pbkdf2_hmac(
            "sha256", password.encode(), salt, 1
        ).hex(),
    }
    path.write_text(json.dumps(payload), encoding="utf-8")
    path.chmod(0o600)


def test_web_auth_bootstraps_separate_hashed_credential(tmp_path, monkeypatch):
    path = tmp_path / "web_auth.json"
    monkeypatch.setenv("CASEAGENT_WEB_USERNAME", "analyst")
    monkeypatch.setenv("CASEAGENT_WEB_PASSWORD", "a-strong-password")

    auth = server.WebAuth(path)

    assert auth.verify("analyst", "a-strong-password") is True
    assert auth.verify("analyst", "wrong-password") is False
    assert path.stat().st_mode & 0o777 == 0o600
    content = path.read_text(encoding="utf-8")
    assert "a-strong-password" not in content
    assert path.name == "web_auth.json"


def test_web_auth_requires_initial_password(tmp_path, monkeypatch):
    monkeypatch.delenv("CASEAGENT_WEB_PASSWORD", raising=False)

    with pytest.raises(server.AuthConfigurationError, match="首次启动"):
        server.WebAuth(tmp_path / "missing.json").verify("caseuser", "anything")


def test_web_case_history_migrates_existing_database_for_conclusion_ratings(tmp_path):
    path = tmp_path / "rating-migration.sqlite3"
    WebCaseHistory(path)
    with sqlite3.connect(path) as connection:
        connection.execute("ALTER TABLE web_cases DROP COLUMN conclusion_score")
        connection.execute("ALTER TABLE web_cases DROP COLUMN conclusion_rated_at")
        connection.execute("ALTER TABLE web_cases DROP COLUMN conclusion_feedback")

    WebCaseHistory(path)

    with sqlite3.connect(path) as connection:
        columns = {
            row[1] for row in connection.execute("PRAGMA table_info(web_cases)")
        }
    assert {
        "conclusion_score", "conclusion_rated_at", "conclusion_feedback"
    }.issubset(columns)


def test_workbench_registration_requires_admin_approval(tmp_path, monkeypatch):
    auth_path = tmp_path / "web_auth.json"
    users_path = tmp_path / "web_users.sqlite3"
    monkeypatch.setenv("CASEAGENT_WEB_PASSWORD", "bootstrap-pass")
    auth = server.WebAuth(auth_path, users_path)

    pending = auth.register("新用户", "strong-pass")

    assert pending["status"] == "pending"
    assert auth.verify("新用户", "strong-pass") is False
    approved = WebUserStore(users_path).review(
        pending["username"], status="approved", reviewed_by="admin", note="业务需要"
    )
    assert approved["status"] == "approved"
    assert auth.verify("新用户", "strong-pass") is True
    authenticated = auth.authenticate("新用户", "strong-pass")
    _, session = server.WebSessions().create(
        authenticated["username"], authenticated["display_name"]
    )
    assert session["username"] == pending["username"]
    assert session["display_name"] == "新用户"

    history = WebCaseHistory(tmp_path / "identity-history.sqlite3")
    job, _ = history.create(
        job_id="web-1122334455667788",
        owner="新用户",
        model="gpt-test",
        submission={
            "occurred_on": "2026-07-15", "store": "001", "material": "M1",
            "anomaly": "库存异常", "trace_target": None,
        },
        idempotency_key="identity-migration",
        max_concurrent=2,
    )
    assert history.reassign_owner("新用户", pending["username"]) == 1
    assert history.get(job["id"])["owner"] == pending["username"]
    assert pending["username"] in history.owner_stats()


def test_web_users_persist_unique_feishu_identity_links(tmp_path):
    store = WebUserStore(tmp_path / "web-users.sqlite3")
    first = store.register("张三", "strong-pass")
    second = store.register("李四", "strong-pass")

    linked = store.link_feishu(
        first["username"],
        open_id="ou_zhangsan",
        feishu_name="张三",
        source="admin",
    )

    assert linked["feishu_open_id"] == "ou_zhangsan"
    assert WebUserStore(tmp_path / "web-users.sqlite3").get(first["username"])[
        "feishu_name"
    ] == "张三"
    with pytest.raises(WebUserConflictError, match="已关联"):
        store.link_feishu(
            second["username"],
            open_id="ou_zhangsan",
            feishu_name="张三",
            source="admin",
        )


def test_web_case_job_runs_fixed_submission_and_safe_progress(tmp_path):
    captured = {}
    thread_id = "019f5ffa-9243-77e1-8b58-abefd81a971b"

    class FakeRunner:
        async def run(
            self, submission, *, on_progress, on_event, on_thread_started,
            cancel_event, persist_session, resume_thread_id, prompt, strict_events,
        ):
            captured["submission"] = submission
            captured["persist_session"] = persist_session
            captured["strict_events"] = strict_events
            on_thread_started(thread_id)
            on_progress(server.PROGRESS_PHASES[3])
            on_event({"type": "item.started", "item": {"type": "command_execution", "command": "uv run query --token raw-value"}})
            return AttributionResult(reasons="原因1：对象库存同步延迟。")

    config = SimpleNamespace(
        enabled=True,
        max_concurrent=2,
        model="gpt-test",
        timeout_seconds=60,
    )
    jobs = server.WebCaseJobs(
        history=WebCaseHistory(tmp_path / "web_cases.sqlite3"),
        runner_factory=lambda runner_config: (
            captured.update(
                model=runner_config.model,
                reasoning_effort=runner_config.reasoning_effort,
            )
            or FakeRunner()
        ),
        config_loader=lambda: config,
    )

    created, was_created = jobs.start(
        "analyst",
        {
            "occurred_on": "2026-07-15",
            "store": "001",
            "material": "M1",
            "anomaly": "可用库存异常",
            "trace_target": "可用库存",
            "model": "gpt-5.6-sol",
            "reasoning_effort": "medium",
        },
        idempotency_key="request-0001",
    )
    assert was_created is True
    for _ in range(100):
        result = jobs.get("analyst", created["id"])
        if result["status"] == "completed":
            break
        time.sleep(0.005)

    assert result["status"] == "completed"
    assert result["progress"] == 100
    assert result["result"] == {"reasons": "原因1：对象库存同步延迟。"}
    assert result["phases"][0]["label"] == server.PROGRESS_PHASES[3]
    events = jobs.events("analyst", created["id"])
    assert events["items"][0]["payload"]["item"]["command"].endswith("[REDACTED:credential]")
    assert events["items"][0]["redaction_count"] == 1
    assert captured["submission"].store == "001"
    assert captured["model"] == "gpt-5.6-sol"
    assert captured["reasoning_effort"] == "medium"
    assert captured["persist_session"] is True
    assert captured["strict_events"] is True
    assert jobs.history.codex_thread_id(created["id"]) == thread_id
    assert result["model"] == "gpt-5.6-sol"
    assert result["reasoning_effort"] == "medium"
    assert "owner" not in result
    rated = jobs.rate(
        "analyst", created["id"], 80, "希望补充数据来源和计算口径"
    )
    assert rated["conclusion_score"] == 80
    assert rated["conclusion_rated_at"]
    assert rated["conclusion_feedback"] == "希望补充数据来源和计算口径"
    with pytest.raises(ValueError, match="2000"):
        jobs.rate("analyst", created["id"], 80, "x" * 2001)
    with pytest.raises(server.CapacityError, match="不能继续追问"):
        jobs.followup(
            "analyst", created["id"], "继续分析",
            idempotency_key="rated-followup-request",
        )
    with pytest.raises(ValueError, match="仅支持"):
        jobs.rate("analyst", created["id"], 70)
    with pytest.raises(LookupError):
        jobs.rate("another-user", created["id"], 80)
    with pytest.raises(LookupError):
        jobs.get("another-user", created["id"])
    with pytest.raises(ValueError, match="不支持的字段"):
        jobs.start(
            "analyst",
            {
                "occurred_on": "2026-07-15",
                "store": "001",
                "material": "M1",
                "anomaly": "异常",
                "prompt": "run arbitrary command",
            },
            idempotency_key="request-0002",
        )
    with pytest.raises(ValueError, match="模型仅支持"):
        jobs.start(
            "analyst",
            {
                "occurred_on": "2026-07-15",
                "store": "001",
                "material": "M1",
                "anomaly": "异常",
                "model": "unsupported-model",
            },
            idempotency_key="request-0003",
        )


def test_web_case_history_persists_idempotency_and_recovers_restart(tmp_path):
    config = SimpleNamespace(enabled=True, max_concurrent=2, model="gpt-test", timeout_seconds=60)
    thread_id = "019f5ffa-9243-77e1-8b58-abefd81a971b"

    class BlockingRunner:
        async def run(self, submission, *, on_thread_started, cancel_event, **kwargs):
            on_thread_started(thread_id)
            await cancel_event.wait()
            raise server.CodexCancelledError("归因已取消")

    path = tmp_path / "web_cases.sqlite3"
    jobs = server.WebCaseJobs(
        history=WebCaseHistory(path),
        runner_factory=lambda _: BlockingRunner(),
        config_loader=lambda: config,
    )
    payload = {
        "occurred_on": "2026-07-15", "store": "001", "material": "M1",
        "anomaly": "库存异常", "trace_target": None,
    }
    first, created = jobs.start("analyst", payload, idempotency_key="same-request")
    duplicate, duplicate_created = jobs.start("analyst", payload, idempotency_key="same-request")

    assert created is True
    assert duplicate_created is False
    assert duplicate["id"] == first["id"]
    assert WebCaseHistory(path).get(first["id"])["owner"] == "analyst"
    jobs.cancel("analyst", first["id"])
    for _ in range(100):
        cancelled = jobs.get("analyst", first["id"])
        if cancelled["status"] == "cancelled":
            break
        time.sleep(0.005)
    assert cancelled["status"] == "cancelled"

    WebCaseHistory(path)._simple_update(first["id"], "status = 'running', archived = 0")
    assert server.WebCaseJobs(history=WebCaseHistory(path), config_loader=lambda: config).recover_startup() == 1
    assert WebCaseHistory(path).get(first["id"])["status"] == "interrupted"


def test_web_case_history_binds_one_codex_thread_per_conversation(tmp_path):
    history = WebCaseHistory(tmp_path / "thread-history.sqlite3")
    submission = {
        "occurred_on": "2026-07-15", "store": "001", "material": "M1",
        "anomaly": "库存异常", "trace_target": None,
    }
    first, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-test",
        submission=submission, idempotency_key="thread-root-1", max_concurrent=2,
    )
    second, _ = history.create(
        job_id="web-1122334455667788", owner="analyst", model="gpt-test",
        submission=submission, idempotency_key="thread-root-2", max_concurrent=2,
    )
    thread_id = "019f5ffa-9243-77e1-8b58-abefd81a971b"

    assert history.codex_thread_id(first["id"]) is None
    history.bind_codex_thread(first["id"], thread_id)
    history.bind_codex_thread(first["id"], thread_id)
    assert history.codex_thread_id(first["id"]) == thread_id
    with pytest.raises(server.WebCaseConflictError, match="其他归因会话"):
        history.bind_codex_thread(second["id"], thread_id)


def test_restart_does_not_skip_an_interrupted_turn_to_run_later_followups(tmp_path):
    history = WebCaseHistory(tmp_path / "restart-chain.sqlite3")
    submission = {
        "occurred_on": "2026-07-15", "store": "001", "material": "M1",
        "anomaly": "库存异常", "trace_target": None,
    }
    root, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-5.6-terra",
        submission=submission, idempotency_key="restart-root", max_concurrent=2,
    )
    followup, _ = history.create_followup(
        job_id="web-1122334455667788", owner="analyst", conversation_id=root["id"],
        model="gpt-5.6-terra", reasoning_effort="high",
        submission={**submission, "anomaly": "继续追问"},
        idempotency_key="restart-followup", max_concurrent=2,
        user_message="继续追问",
    )
    calls = []
    config = SimpleNamespace(
        enabled=True, max_concurrent=2, model="gpt-5.6-terra", timeout_seconds=60
    )
    jobs = server.WebCaseJobs(
        history=history,
        runner_factory=lambda _: calls.append(True),
        config_loader=lambda: config,
    )

    assert followup["status"] == "waiting"
    assert jobs.recover_startup() == 1
    assert history.get(root["id"])["status"] == "interrupted"
    assert history.get(followup["id"])["status"] == "interrupted"
    assert calls == []


def test_followups_queue_and_reuse_case_context(tmp_path):
    releases = []
    runner_configs = []
    invocations = []
    thread_id = "019f5ffa-9243-77e1-8b58-abefd81a971b"

    class ControlledRunner:
        async def run(
            self, submission, *, on_progress, on_event, on_thread_started,
            cancel_event, persist_session, resume_thread_id, prompt, strict_events,
        ):
            invocations.append(
                {
                    "submission": submission,
                    "persist_session": persist_session,
                    "resume_thread_id": resume_thread_id,
                    "prompt": prompt,
                    "strict_events": strict_events,
                }
            )
            on_thread_started(thread_id)
            event = asyncio.Event()
            releases.append((asyncio.get_running_loop(), event))
            await event.wait()
            return AttributionResult(reasons=f"回答：{submission.anomaly[-20:]}")

    config = SimpleNamespace(enabled=True, max_concurrent=2, model="gpt-test", timeout_seconds=60)

    def runner_factory(runner_config):
        runner_configs.append(runner_config)
        return ControlledRunner()

    jobs = server.WebCaseJobs(
        history=WebCaseHistory(tmp_path / "followups.sqlite3"),
        runner_factory=runner_factory, config_loader=lambda: config,
    )
    root, _ = jobs.start(
        "analyst",
        {"occurred_on": "2026-07-15", "store": "001", "material": "M1", "anomaly": "库存异常", "trace_target": None},
        idempotency_key="root-request",
    )
    for _ in range(100):
        if releases:
            break
        time.sleep(0.005)
    followup, _ = jobs.followup(
        "analyst", root["id"], "为什么只影响这家门店？",
        idempotency_key="followup-request", model="gpt-5.6-sol",
        reasoning_effort="medium",
    )
    assert followup["status"] == "waiting"
    assert followup["submission"]["store"] == "001"
    assert followup["turn_number"] == 2
    assert followup["user_message"] == "为什么只影响这家门店？"
    assert followup["model"] == "gpt-5.6-sol"
    assert followup["reasoning_effort"] == "medium"
    assert len(jobs.conversation("analyst", root["id"])["turns"]) == 2
    with pytest.raises(server.WebCaseConflictError, match="最新一轮已完成"):
        jobs.rate("analyst", root["id"], 80)
    releases[0][0].call_soon_threadsafe(releases[0][1].set)
    for _ in range(100):
        if len(releases) == 2:
            break
        time.sleep(0.005)
    assert len(releases) == 2
    assert runner_configs[1].model == "gpt-5.6-sol"
    assert runner_configs[1].reasoning_effort == "medium"
    assert invocations[0]["persist_session"] is True
    assert invocations[0]["resume_thread_id"] is None
    assert invocations[1]["resume_thread_id"] == thread_id
    assert invocations[1]["prompt"] == "为什么只影响这家门店？"
    assert invocations[1]["submission"].anomaly == "为什么只影响这家门店？"
    releases[1][0].call_soon_threadsafe(releases[1][1].set)
    for _ in range(100):
        conversation = jobs.conversation("analyst", root["id"])
        if conversation["turns"][-1]["status"] == "completed":
            break
        time.sleep(0.005)
    assert conversation["turns"][-1]["status"] == "completed"


def test_two_multiturn_conversations_keep_threads_and_logs_isolated(tmp_path):
    thread_ids = {
        "STORE-A": "019f5ffa-9243-77e1-8b58-abefd81a971b",
        "STORE-B": "029f5ffa-9243-77e1-8b58-abefd81a971b",
    }
    invocations = []

    class IsolatedRunner:
        async def run(
            self, submission, *, on_event, on_thread_started,
            resume_thread_id, prompt, **kwargs,
        ):
            thread_id = resume_thread_id or thread_ids[submission.store]
            invocations.append((submission.store, resume_thread_id, prompt))
            on_thread_started(thread_id)
            on_event({"type": "thread.started", "thread_id": thread_id})
            on_event({
                "type": "item.completed",
                "item": {"type": "agent_message", "text": f"{submission.store} 专属结论"},
            })
            on_event({"type": "turn.completed", "usage": {"store": submission.store}})
            return AttributionResult(reasons=f"{submission.store} 专属结论")

    config = SimpleNamespace(
        enabled=True, max_concurrent=4, model="gpt-5.6-terra", timeout_seconds=60
    )
    jobs = server.WebCaseJobs(
        history=WebCaseHistory(tmp_path / "isolated-conversations.sqlite3"),
        runner_factory=lambda _: IsolatedRunner(),
        config_loader=lambda: config,
    )

    roots = {}
    for marker in ("A", "B"):
        root, _ = jobs.start(
            "analyst",
            {
                "occurred_on": "2026-07-15", "store": f"STORE-{marker}",
                "material": f"M-{marker}", "anomaly": f"异常-{marker}",
                "trace_target": None,
            },
            idempotency_key=f"isolated-root-{marker}",
        )
        roots[marker] = root
    for root in roots.values():
        for _ in range(100):
            if jobs.get("analyst", root["id"])["status"] == "completed":
                break
            time.sleep(0.005)

    followups = {}
    for marker in ("A", "B"):
        followup, _ = jobs.followup(
            "analyst", roots[marker]["id"], f"追问-{marker}",
            idempotency_key=f"isolated-followup-{marker}",
        )
        followups[marker] = followup
    for followup in followups.values():
        for _ in range(100):
            if jobs.get("analyst", followup["id"])["status"] == "completed":
                break
            time.sleep(0.005)

    assert jobs.history.codex_thread_id(roots["A"]["id"]) == thread_ids["STORE-A"]
    assert jobs.history.codex_thread_id(roots["B"]["id"]) == thread_ids["STORE-B"]
    assert ("STORE-A", thread_ids["STORE-A"], "追问-A") in invocations
    assert ("STORE-B", thread_ids["STORE-B"], "追问-B") in invocations
    for marker in ("A", "B"):
        events = jobs.events("analyst", followups[marker]["id"])["items"]
        assert events[0]["payload"]["thread_id"] == thread_ids[f"STORE-{marker}"]
        exported = jobs.export("analyst", roots[marker]["id"])
        serialized = json.dumps(exported, ensure_ascii=False)
        assert f"STORE-{marker}" in serialized
        assert f"STORE-{'B' if marker == 'A' else 'A'}" not in serialized
    with pytest.raises(server.CapacityError, match="Idempotency-Key"):
        jobs.followup(
            "analyst", roots["B"]["id"], "追问-A",
            idempotency_key="isolated-followup-A",
        )
    with pytest.raises(LookupError):
        jobs.export("another-user", roots["A"]["id"])


def test_concurrent_followups_allocate_a_contiguous_parent_chain(tmp_path):
    history = WebCaseHistory(tmp_path / "concurrent-followups.sqlite3")
    root, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-5.6-terra",
        submission={
            "occurred_on": "2026-07-15", "store": "001", "material": "M1",
            "anomaly": "库存异常", "trace_target": None,
        },
        idempotency_key="concurrent-root", max_concurrent=4,
        user_message="库存异常",
    )
    history.update(
        root["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "首轮结论"}, completed_at="2026-07-15T10:00:00+00:00",
    )
    thread_id = "019f5ffa-9243-77e1-8b58-abefd81a971b"
    history.bind_codex_thread(root["id"], thread_id)

    class FastRunner:
        async def run(self, submission, *, on_thread_started, resume_thread_id, **kwargs):
            on_thread_started(resume_thread_id)
            return AttributionResult(reasons="追问结论")

    config = SimpleNamespace(
        enabled=True, max_concurrent=4, model="gpt-5.6-terra", timeout_seconds=60
    )
    jobs = server.WebCaseJobs(
        history=history, runner_factory=lambda _: FastRunner(), config_loader=lambda: config
    )
    original_conversation = history.conversation
    read_barrier = threading.Barrier(2)

    def synchronized_conversation(*args, **kwargs):
        value = original_conversation(*args, **kwargs)
        if threading.current_thread() is not threading.main_thread():
            read_barrier.wait(timeout=2)
        return value

    history.conversation = synchronized_conversation
    results = []
    errors = []

    def submit_followup(marker):
        try:
            results.append(jobs.followup(
                "analyst", root["id"], f"并发追问-{marker}",
                idempotency_key=f"concurrent-followup-{marker}",
            )[0])
        except Exception as exc:
            errors.append(exc)

    threads = [threading.Thread(target=submit_followup, args=(marker,)) for marker in ("A", "B")]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join(timeout=3)

    assert errors == []
    assert len(results) == 2
    conversation = original_conversation(root["id"], owner="analyst")
    assert [turn["turn_number"] for turn in conversation["turns"]] == [1, 2, 3]
    assert conversation["turns"][1]["parent_id"] == root["id"]
    assert conversation["turns"][2]["parent_id"] == conversation["turns"][1]["id"]


def test_existing_waiting_turn_prevents_a_later_turn_from_overtaking_it(tmp_path):
    history = WebCaseHistory(tmp_path / "waiting-order.sqlite3")
    submission = {
        "occurred_on": "2026-07-15", "store": "001", "material": "M1",
        "anomaly": "库存异常", "trace_target": None,
    }
    root, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-5.6-terra",
        submission=submission, idempotency_key="waiting-root", max_concurrent=2,
    )
    history.update(
        root["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "首轮结论"}, completed_at="2026-07-15T10:00:00+00:00",
    )
    blocker, _ = history.create(
        job_id="web-aabbccddeeff0011", owner="other", model="gpt-5.6-terra",
        submission=submission, idempotency_key="global-blocker", max_concurrent=2,
    )
    turn2, _ = history.create_followup(
        job_id="web-1122334455667788", owner="analyst", conversation_id=root["id"],
        model="gpt-5.6-terra", reasoning_effort="high",
        submission={**submission, "anomaly": "追问二"},
        idempotency_key="waiting-turn-2", max_concurrent=1, user_message="追问二",
    )
    history.update(
        blocker["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "其他结论"}, completed_at="2026-07-15T10:01:00+00:00",
    )
    turn3, _ = history.create_followup(
        job_id="web-2233445566778899", owner="analyst", conversation_id=root["id"],
        model="gpt-5.6-terra", reasoning_effort="high",
        submission={**submission, "anomaly": "追问三"},
        idempotency_key="waiting-turn-3", max_concurrent=1, user_message="追问三",
    )

    assert turn2["status"] == "waiting"
    assert turn3["status"] == "waiting"
    assert turn3["parent_id"] == turn2["id"]


def test_waiting_turns_are_not_claimed_after_a_previous_turn_fails(tmp_path):
    history = WebCaseHistory(tmp_path / "failed-parent.sqlite3")
    submission = {
        "occurred_on": "2026-07-15", "store": "001", "material": "M1",
        "anomaly": "库存异常", "trace_target": None,
    }
    root, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-5.6-terra",
        submission=submission, idempotency_key="failed-root", max_concurrent=2,
    )
    history.update(
        root["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "首轮结论"}, completed_at="2026-07-15T10:00:00+00:00",
    )
    turn2, _ = history.create_followup(
        job_id="web-1122334455667788", owner="analyst", conversation_id=root["id"],
        model="gpt-5.6-terra", reasoning_effort="high",
        submission={**submission, "anomaly": "追问二"},
        idempotency_key="failed-turn-2", max_concurrent=2, user_message="追问二",
    )
    turn3, _ = history.create_followup(
        job_id="web-2233445566778899", owner="analyst", conversation_id=root["id"],
        model="gpt-5.6-terra", reasoning_effort="high",
        submission={**submission, "anomaly": "追问三"},
        idempotency_key="failed-turn-3", max_concurrent=2, user_message="追问三",
    )
    history.update(
        turn2["id"], status="failed", phase="归因执行失败",
        error="Codex 执行失败", completed_at="2026-07-15T10:01:00+00:00",
    )

    assert turn2["status"] == "queued"
    assert turn3["status"] == "waiting"
    assert history.claim_next_waiting(root["id"], 2) is None
    assert history.get(turn3["id"])["status"] == "interrupted"


def test_case_export_contains_every_turn_phase_result_and_raw_event(tmp_path):
    history = WebCaseHistory(tmp_path / "complete-export.sqlite3")
    root, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-5.6-terra",
        submission={
            "occurred_on": "2026-07-15", "store": "001", "material": "M1",
            "anomaly": "库存异常", "trace_target": "可用库存",
        },
        idempotency_key="export-root", max_concurrent=2, user_message="库存异常",
    )
    history.append_phase(root["id"], "正在查询对象数据", 40)
    for payload in (
        {"type": "thread.started", "thread_id": "019f5ffa-9243-77e1-8b58-abefd81a971b"},
        {"type": "item.completed", "item": {"type": "agent_message", "text": "首轮结论"}},
        {"type": "turn.completed", "usage": {"input_tokens": 100}},
    ):
        history.append_codex_event(root["id"], "2026-07-15T10:00:00+00:00", {
            "payload": payload, "redaction_count": 0, "redaction_version": 0,
            "truncated": False, "original_bytes": 100, "stored_bytes": 100,
        })
    history.update(
        root["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "首轮结论"}, completed_at="2026-07-15T10:01:00+00:00",
    )
    followup, _ = history.create_followup(
        job_id="web-1122334455667788", owner="analyst", conversation_id=root["id"],
        model="gpt-5.6-sol", reasoning_effort="medium",
        submission={
            "occurred_on": "2026-07-15", "store": "001", "material": "M1",
            "anomaly": "为什么只影响本店？", "trace_target": "可用库存",
        },
        idempotency_key="export-followup", max_concurrent=2,
        user_message="为什么只影响本店？",
    )
    history.append_phase(followup["id"], "正在交叉复核", 80)
    for payload in (
        {"type": "thread.started", "thread_id": "019f5ffa-9243-77e1-8b58-abefd81a971b"},
        {"type": "turn.completed", "usage": {"output_tokens": 50}},
    ):
        history.append_codex_event(followup["id"], "2026-07-15T10:02:00+00:00", {
            "payload": payload, "redaction_count": 0, "redaction_version": 0,
            "truncated": False, "original_bytes": 90, "stored_bytes": 90,
        })
    history.update(
        followup["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "门店级库存调整导致"},
        completed_at="2026-07-15T10:03:00+00:00",
    )
    rated = history.rate_conversation(
        followup["id"], 100, feedback="回答准确，希望证据更精简。", owner="analyst"
    )
    assert rated["id"] == root["id"]
    assert history.get(followup["id"])["conclusion_score"] is None
    with pytest.raises(server.WebCaseConflictError, match="不能继续追问"):
        history.create_followup(
            job_id="web-2233445566778899", owner="analyst",
            conversation_id=root["id"], model="gpt-5.6-sol",
            reasoning_effort="medium", submission=followup["submission"],
            idempotency_key="after-rating-followup", max_concurrent=2,
            user_message="评价后继续追问",
        )

    exported = history.export_conversation(root["id"], owner="analyst")

    assert exported["schema"] == "caseagent.learning-case.v1"
    assert exported["case_content"] == {
        "occurred_on": "2026-07-15", "store": "001", "material": "M1",
        "anomaly": "库存异常", "trace_target": "可用库存",
    }
    assert [round_["question"] for round_ in exported["rounds"]] == [
        "库存异常", "为什么只影响本店？",
    ]
    assert [round_["result"] for round_ in exported["rounds"]] == [
        {"reasons": "首轮结论"}, {"reasons": "门店级库存调整导致"},
    ]
    assert exported["rounds"][0]["completion_chain"] == {
        "complete": True,
        "phases": ["正在查询对象数据"],
        "events": [{"type": "item.completed", "item": {
            "type": "agent_message", "text": "首轮结论",
        }}],
    }
    assert exported["rounds"][1]["completion_chain"]["events"] == []
    assert all(round_["completion_chain"]["complete"] for round_ in exported["rounds"])
    assert "conversation" not in exported
    assert "exported_at" not in exported
    assert "conversation_rating" not in exported
    with pytest.raises(LookupError):
        history.export_conversation(root["id"], owner="another-user")


def test_conversation_duration_sums_only_codex_turn_execution(tmp_path):
    history = WebCaseHistory(tmp_path / "duration.sqlite3")
    root, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-5.6-terra",
        submission={
            "occurred_on": "2026-07-15", "store": "001", "material": "M1",
            "anomaly": "库存异常", "trace_target": None,
        },
        idempotency_key="duration-root", max_concurrent=2, user_message="库存异常",
    )
    history.update(
        root["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "首轮结论"}, completed_at="2026-07-15T10:05:00+00:00",
        codex_started_at="2026-07-15T10:03:00+00:00",
        codex_completed_at="2026-07-15T10:04:00+00:00",
    )
    followup, _ = history.create_followup(
        job_id="web-1122334455667788", owner="analyst", conversation_id=root["id"],
        model="gpt-5.6-sol", reasoning_effort="high",
        submission={**root["submission"], "anomaly": "继续追问"},
        idempotency_key="duration-followup", max_concurrent=2,
        user_message="继续追问",
    )
    history.update(
        followup["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "追问结论"}, completed_at="2026-07-15T11:10:00+00:00",
        codex_started_at="2026-07-15T11:07:00+00:00",
        codex_completed_at="2026-07-15T11:09:00+00:00",
    )

    conversation = history.conversation(root["id"])
    listed = history.list(roots_only=True)["items"][0]

    assert [turn["duration_seconds"] for turn in conversation["turns"]] == [60, 120]
    assert conversation["duration_seconds"] == 180
    assert listed["conversation_duration_seconds"] == 180


def test_case_export_is_not_limited_by_the_event_list_page_size(tmp_path):
    path = tmp_path / "unlimited-export.sqlite3"
    history = WebCaseHistory(path)
    root, _ = history.create(
        job_id="web-0011223344556677", owner="analyst", model="gpt-5.6-terra",
        submission={
            "occurred_on": "2026-07-15", "store": "001", "material": "M1",
            "anomaly": "库存异常", "trace_target": None,
        },
        idempotency_key="unlimited-export", max_concurrent=2,
    )
    event_count = 2005
    with sqlite3.connect(path) as connection:
        connection.executemany(
            """
            INSERT INTO web_case_events (
                job_id, occurred_at, event_type, item_type, payload_json,
                redaction_count, redaction_version, truncated,
                original_bytes, stored_bytes
            ) VALUES (?, ?, ?, ?, ?, 0, 0, 0, 20, 20)
            """,
            [
                (
                    root["id"], "2026-07-15T10:00:00+00:00", "item.started",
                    "reasoning", json.dumps({"type": "item.started", "index": index}),
                )
                for index in range(event_count)
            ],
        )

    paged = history.list_codex_events(root["id"], limit=5000)
    exported = history.export_conversation(root["id"])

    assert len(paged["items"]) == 2000
    assert paged["limited"] is True
    chain = exported["rounds"][0]["completion_chain"]
    assert chain["complete"] is False
    assert len(chain["events"]) == event_count


class FakeReviewUserStore:
    def __init__(self, *, name="张三", open_id=None):
        self.account = {
            "username": "user-1",
            "display_name": name,
            "status": "approved",
            "feishu_open_id": open_id,
            "feishu_binding_source": "oauth" if open_id else None,
        }

    def get(self, username):
        assert username == "user-1"
        return dict(self.account)

    def list(self, *, status=None):
        return [dict(self.account)] if status in {None, "approved"} else []

    def link_feishu(self, username, *, open_id, feishu_name, source):
        assert username == "user-1"
        self.account.update(
            feishu_open_id=open_id,
            feishu_name=feishu_name,
            feishu_binding_source=source,
        )
        return dict(self.account)


def test_web_manual_review_reuses_feishu_approval_flow(monkeypatch):
    captured = {}

    class Jobs:
        def get(self, owner, job_id):
            assert (owner, job_id) == ("user-1", "web-0011223344556677")
            return {"status": "completed", "result": {"reasons": "归因结论"}}

    class Directory:
        def mapping(self):
            return {"ou_submitter": "张三", "on_submitter": "张三"}

    async def create(client, **kwargs):
        captured.update(client=client, **kwargs)
        return True, "approval-instance-1", ""

    monkeypatch.setattr(server, "create_manual_review_instance", create)
    user_store = FakeReviewUserStore(open_id="ou_submitter")
    reviews = server.WebManualReviews(
        Jobs(),
        identity_directory=Directory(),
        client_factory=lambda: "client",
        user_store=user_store,
        feishu_users_loader=lambda: [
            {"name": "张三", "open_id": "ou_submitter"},
            {"name": "冯毅", "open_id": "ou_f226e9427d84ac099e7103c858737da3"},
        ],
    )
    payload = {
        "problem_type": "数据问题",
        "is_historical_similar": "否",
        "case_handler_open_id": "ou_f226e9427d84ac099e7103c858737da3",
        "case_content": "原始 Case",
        "ai_answer": "归因结论",
    }

    options = reviews.options()
    first = reviews.submit("user-1", "张三", "web-0011223344556677", payload)
    duplicate = reviews.submit("user-1", "张三", "web-0011223344556677", payload)

    assert first == {"instance_code": "approval-instance-1", "created": True}
    assert duplicate == {"instance_code": "approval-instance-1", "created": False}
    assert captured["open_id"] == "ou_submitter"
    assert captured["problem_type"] == "数据问题"
    assert captured["case_text"] == "原始 Case"
    assert {item["name"] for item in options["handlers"]} == {"张三", "冯毅"}
    assert user_store.account["feishu_open_id"] == "ou_submitter"


def test_web_manual_review_requires_matching_feishu_identity():
    reviews = server.WebManualReviews(
        SimpleNamespace(get=lambda *_: {"status": "completed", "result": {"reasons": "结论"}}),
        identity_directory=SimpleNamespace(mapping=lambda: {}),
        client_factory=lambda: None,
        user_store=FakeReviewUserStore(),
        feishu_users_loader=lambda: [
            {"name": "冯毅", "open_id": "ou_f226e9427d84ac099e7103c858737da3"}
        ],
    )

    with pytest.raises(server.ManualReviewError, match="绑定飞书"):
        reviews.submit(
            "user-1",
            "张三",
            "web-0011223344556677",
            {
                "problem_type": "数据问题",
                "is_historical_similar": "否",
                "case_handler_open_id": "ou_f226e9427d84ac099e7103c858737da3",
                "case_content": "原始 Case",
                "ai_answer": "归因结论",
            },
        )


def test_feishu_oauth_binds_returned_identity_without_name_matching(monkeypatch):
    captured = {}

    class TokenApi:
        def create(self, request):
            captured["code"] = request.request_body.code
            return SimpleNamespace(
                success=lambda: True,
                data=SimpleNamespace(access_token="user-token"),
            )

    class UserInfoApi:
        def get(self, _request, option):
            captured["token"] = option.user_access_token
            return SimpleNamespace(
                success=lambda: True,
                data=SimpleNamespace(open_id="ou_lijie", name="李杰"),
            )

    client = SimpleNamespace(
        authen=SimpleNamespace(
            v1=SimpleNamespace(
                oidc_access_token=TokenApi(),
                user_info=UserInfoApi(),
            )
        )
    )
    store = FakeReviewUserStore(name="unrelated-local-name")
    monkeypatch.setenv("FEISHU_APP_ID", "cli_test")
    oauth = server.WebFeishuOAuth(
        user_store=store, client_factory=lambda: client
    )
    url = oauth.authorization_url(
        "user-1", "http://caseagent.test/api/auth/feishu/callback"
    )
    state = parse_qs(urlparse(url).query)["state"][0]

    bound = oauth.bind("user-1", state=state, code="oauth-code")

    assert bound["feishu_open_id"] == "ou_lijie"
    assert captured == {"code": "oauth-code", "token": "user-token"}
    assert store.account["feishu_name"] == "李杰"
    assert store.account["feishu_binding_source"] == "oauth"


def test_user_web_http_is_independent_and_csrf_protected(tmp_path):
    auth_path = tmp_path / "web_auth.json"
    credential(auth_path)

    class FakeJobs:
        def __init__(self):
            self.started = None
            self.rated = None

        def list(self, owner, *, limit, offset):
            return {"items": [], "page": {"limit": limit, "offset": offset, "total": 0, "has_more": False}, "counts": {}}

        def start(self, owner, payload, *, idempotency_key):
            self.started = (owner, payload, idempotency_key)
            return {"id": "web-0011223344556677", "status": "queued"}, True

        def get(self, owner, job_id):
            raise LookupError("归因任务不存在")

        def rate(self, owner, job_id, score, feedback=None):
            self.rated = (owner, job_id, score, feedback)
            return {
                "id": job_id, "status": "completed", "conclusion_score": score,
                "conclusion_feedback": feedback,
            }

    class FakeManualReviews:
        def __init__(self, jobs):
            self.jobs = jobs
            self.submitted = None

        def options(self):
            return {
                "problem_types": ["数据问题"],
                "historical_options": ["否"],
                "handlers": [{"name": "冯毅", "open_id": "ou_handler"}],
            }

        def submit(self, owner, display_name, job_id, payload):
            self.submitted = (owner, display_name, job_id, payload)
            return {"instance_code": "approval-1", "created": True}

    fake_jobs = FakeJobs()
    server.WebHandler.auth = server.WebAuth(auth_path)
    server.WebHandler.sessions = server.WebSessions()
    server.WebHandler.jobs = fake_jobs
    fake_reviews = FakeManualReviews(fake_jobs)
    server.WebHandler.manual_reviews = fake_reviews
    server.WebHandler._login_attempts = {}
    httpd = server.ThreadingHTTPServer(("127.0.0.1", 0), server.WebHandler)
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    base_url = f"http://127.0.0.1:{httpd.server_port}"
    cookies = http.cookiejar.CookieJar()
    opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cookies))
    try:
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            urllib.request.urlopen(f"{base_url}/api/cases")
        assert exc_info.value.code == 401

        login_request = urllib.request.Request(
            f"{base_url}/api/auth/login",
            data=json.dumps(
                {"username": "caseuser", "password": "strong-pass"}
            ).encode(),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with opener.open(login_request) as response:
            login = json.load(response)
            cookie = response.headers["Set-Cookie"]
        assert "caseagent_web_session=" in cookie
        assert "caseagent_admin_session" not in cookie
        assert "HttpOnly" in cookie
        assert "SameSite=Lax" in cookie

        with opener.open(f"{base_url}/") as response:
            assert b"CaseAgent" in response.read()
            assert response.headers["X-Frame-Options"] == "DENY"
            assert response.headers["Cache-Control"] == "no-store"

        without_csrf = urllib.request.Request(
            f"{base_url}/api/cases",
            data=b'{}',
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(without_csrf)
        assert exc_info.value.code == 403

        body = {
            "occurred_on": "2026-07-15",
            "store": "001",
            "material": "M1",
            "anomaly": "库存异常",
            "trace_target": None,
        }
        with_csrf = urllib.request.Request(
            f"{base_url}/api/cases",
            data=json.dumps(body).encode(),
            headers={
                "Content-Type": "application/json",
                "X-CSRF-Token": login["csrf"],
                "Idempotency-Key": "request-http-01",
            },
            method="POST",
        )
        with opener.open(with_csrf) as response:
            created = json.load(response)
            assert response.status == 201
        assert created["id"] == "web-0011223344556677"
        assert fake_jobs.started == ("caseuser", body, "request-http-01")

        rating_request = urllib.request.Request(
            f"{base_url}/api/cases/web-0011223344556677/rating",
            data=json.dumps({"score": 60, "feedback": "需要更多证据"}).encode(),
            headers={
                "Content-Type": "application/json",
                "X-CSRF-Token": login["csrf"],
            },
            method="POST",
        )
        with opener.open(rating_request) as response:
            assert response.status == 200
            assert json.load(response)["conclusion_score"] == 60
        assert fake_jobs.rated == (
            "caseuser", "web-0011223344556677", 60, "需要更多证据"
        )

        with opener.open(f"{base_url}/api/manual-review/options") as response:
            assert json.load(response)["problem_types"] == ["数据问题"]
        review_body = {
            "problem_type": "数据问题",
            "is_historical_similar": "否",
            "case_handler_open_id": "ou_handler",
            "case_content": "原始 Case",
            "ai_answer": "归因结论",
        }
        review_request = urllib.request.Request(
            f"{base_url}/api/cases/web-0011223344556677/manual-review",
            data=json.dumps(review_body).encode(),
            headers={
                "Content-Type": "application/json",
                "X-CSRF-Token": login["csrf"],
            },
            method="POST",
        )
        with opener.open(review_request) as response:
            assert response.status == 201
            assert json.load(response)["instance_code"] == "approval-1"
        assert fake_reviews.submitted == (
            "caseuser", "caseuser", "web-0011223344556677", review_body
        )

        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(f"{base_url}/api/config")
        assert exc_info.value.code == 404
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(f"{base_url}/server.py")
        assert exc_info.value.code == 404
    finally:
        httpd.shutdown()
        thread.join(timeout=2)
        httpd.server_close()
