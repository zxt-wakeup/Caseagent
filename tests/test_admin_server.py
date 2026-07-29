from __future__ import annotations

import json
import http.cookiejar
import sqlite3
import subprocess
import threading
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock

import pytest
import yaml

from caseagent_host.adapters.inbound.admin import server
from caseagent_host.casework.submission_history import SubmissionHistory
from caseagent_host.casework.web_history import WebCaseHistory
from caseagent_host.casework.web_users import WebUserStore


def run_git(repository: Path, *arguments: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", *arguments],
        cwd=repository,
        check=True,
        capture_output=True,
        text=True,
    )


def create_history(path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(path) as connection:
        connection.execute(
            """
            CREATE TABLE submissions (
                job_id TEXT PRIMARY KEY,
                submitted_at TEXT NOT NULL,
                session_key TEXT NOT NULL,
                app_id TEXT NOT NULL,
                tenant_key TEXT NOT NULL,
                chat_id TEXT NOT NULL,
                thread_id TEXT NOT NULL,
                operator_open_id TEXT NOT NULL,
                occurred_on TEXT NOT NULL,
                store TEXT NOT NULL,
                material TEXT NOT NULL,
                anomaly TEXT NOT NULL,
                trace_target TEXT
            )
            """
        )
        connection.execute(
            "INSERT INTO submissions VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
            (
                "job-1",
                "2026-07-14T11:34:01+00:00",
                "session-1",
                "app-1",
                "tenant-1",
                "chat-1",
                "<root>",
                "user-1",
                "2026-07-13",
                "北京八十八店",
                "1000538",
                "可用日异常",
                None,
            ),
        )


def create_hermes_state(path: Path, *, archived: int = 0, ended: float | None = None) -> None:
    with sqlite3.connect(path) as connection:
        connection.executescript(
            """
            CREATE TABLE sessions (
                id TEXT PRIMARY KEY, source TEXT NOT NULL, user_id TEXT,
                session_key TEXT, chat_id TEXT, chat_type TEXT, thread_id TEXT,
                display_name TEXT, origin_json TEXT, model TEXT, model_config TEXT,
                system_prompt TEXT, parent_session_id TEXT, started_at REAL NOT NULL,
                ended_at REAL, end_reason TEXT, message_count INTEGER DEFAULT 0,
                tool_call_count INTEGER DEFAULT 0, input_tokens INTEGER DEFAULT 0,
                output_tokens INTEGER DEFAULT 0, cache_read_tokens INTEGER DEFAULT 0,
                cache_write_tokens INTEGER DEFAULT 0, reasoning_tokens INTEGER DEFAULT 0,
                cwd TEXT, git_branch TEXT, git_repo_root TEXT, title TEXT,
                archived INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE messages (
                id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL,
                role TEXT NOT NULL, content TEXT, tool_call_id TEXT, tool_calls TEXT,
                tool_name TEXT, timestamp REAL NOT NULL, finish_reason TEXT,
                reasoning TEXT, active INTEGER NOT NULL DEFAULT 1,
                compacted INTEGER NOT NULL DEFAULT 0
            );
            CREATE TABLE session_model_usage (session_id TEXT);
            """
        )
        connection.execute(
            """
            INSERT INTO sessions (
                id, source, user_id, chat_id, chat_type, origin_json, model,
                system_prompt, started_at, ended_at, message_count,
                tool_call_count, input_tokens, output_tokens, cwd, title, archived
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                "hermes-1", "feishu", "11812253", "chat-1", "dm",
                json.dumps({"user_name": "冯毅", "user_id_alt": "on_union"}, ensure_ascii=False),
                "gpt-test", "must-not-leak", 1000.0, ended, 2, 1, 10, 5,
                "/workspace", "供应链对话", archived,
            ),
        )
        connection.executemany(
            "INSERT INTO messages (session_id, role, content, tool_calls, timestamp, reasoning) VALUES (?, ?, ?, ?, ?, ?)",
            [
                ("hermes-1", "user", "查询库存", None, 1001.0, "private-reasoning"),
                ("hermes-1", "assistant", "正在查询", '[{"function":{"name":"query","arguments":"{}"}}]', 1002.0, "private-reasoning"),
            ],
        )


def test_sessions_return_only_persisted_data(tmp_path, monkeypatch):
    history = tmp_path / "submissions.sqlite3"
    create_history(history)
    monkeypatch.setattr(server, "HISTORY_PATH", history)

    rows = server.AdminData().sessions()

    assert len(rows) == 1
    assert rows[0]["job_id"] == "job-1"
    assert rows[0]["store"] == "北京八十八店"
    assert rows[0]["status"] == "recorded"
    assert rows[0]["result"] is None
    assert rows[0]["events"] == []
    assert rows[0]["timeline_complete"] is False


def test_sessions_include_ordered_attribution_events(tmp_path, monkeypatch):
    history = tmp_path / "submissions.sqlite3"
    create_history(history)
    with sqlite3.connect(history) as connection:
        connection.execute(
            """
            CREATE TABLE submission_events (
                event_id INTEGER PRIMARY KEY, job_id TEXT NOT NULL,
                occurred_at TEXT NOT NULL, event_type TEXT NOT NULL,
                status TEXT NOT NULL, phase TEXT, progress INTEGER,
                failure_reason TEXT
            )
            """
        )
        connection.executemany(
            "INSERT INTO submission_events VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
            [
                (2, "job-1", "2026-07-14T11:35:00+00:00", "codex.phase", "running", "正在查询对象数据", 40, None),
                (1, "job-1", "2026-07-14T11:34:01+00:00", "submission.accepted", "accepted", "正在启动归因任务", 5, None),
            ],
        )
    monkeypatch.setattr(server, "HISTORY_PATH", history)

    row = server.AdminData().sessions()[0]

    assert [event["event_id"] for event in row["events"]] == [1, 2]
    assert row["events"][1]["phase"] == "正在查询对象数据"
    assert row["timeline_complete"] is True


def test_session_duration_uses_codex_execution_timestamps(tmp_path, monkeypatch):
    history_path = tmp_path / "submissions.sqlite3"
    create_history(history_path)
    SubmissionHistory(history_path)
    with sqlite3.connect(history_path) as connection:
        connection.execute(
            """
            UPDATE submissions
            SET status = 'completed', updated_at = '2026-07-15T10:08:00+00:00',
                codex_started_at = '2026-07-15T10:04:00+00:00',
                codex_completed_at = '2026-07-15T10:05:30+00:00'
            """
        )
    monkeypatch.setattr(server, "HISTORY_PATH", history_path)

    row = server.AdminData().sessions()[0]

    assert row["duration_seconds"] == 90


def test_codex_events_api_returns_redacted_raw_chain(tmp_path, monkeypatch):
    history_path = tmp_path / "submissions.sqlite3"
    create_history(history_path)
    history = SubmissionHistory(history_path)
    history.append_codex_events(
        "job-1",
        [
            (
                "2026-07-15T10:00:00+00:00",
                {
                    "payload": {"type": "thread.started", "thread_id": "thread-1"},
                    "redaction_count": 0,
                    "redaction_version": 1,
                    "truncated": False,
                    "original_bytes": 50,
                    "stored_bytes": 50,
                },
            )
        ],
    )
    monkeypatch.setattr(server, "HISTORY_PATH", history_path)

    result = server.AdminData().codex_events("job-1")

    assert result["total"] == 1
    assert result["items"][0]["event_type"] == "thread.started"
    assert result["items"][0]["payload"]["thread_id"] == "thread-1"
    assert result["limited"] is False


def test_caseagent_sessions_resolve_persisted_feishu_user_name(tmp_path, monkeypatch):
    history = tmp_path / "submissions.sqlite3"
    create_history(history)
    with sqlite3.connect(history) as connection:
        connection.execute(
            "UPDATE submissions SET operator_open_id = 'on_union'"
        )
    state = tmp_path / "state.db"
    create_hermes_state(state)
    monkeypatch.setattr(server, "HISTORY_PATH", history)
    monkeypatch.setattr(server, "HERMES_STATE_PATH", state)

    row = server.AdminData().sessions()[0]
    user = server.AdminData().users()[0]

    assert row["operator_display_name"] == "冯毅"
    assert user["display_name"] == "冯毅"
    assert user["operator_open_id"] == "on_union"


def test_hermes_session_api_projects_safe_messages(tmp_path, monkeypatch):
    state = tmp_path / "state.db"
    create_hermes_state(state)
    monkeypatch.setattr(server, "HERMES_STATE_PATH", state)

    listing = server.AdminData().hermes_sessions()
    detail = server.AdminData().hermes_session_detail("hermes-1")

    assert listing["page"]["total"] == 1
    assert listing["items"][0]["user_name"] == "冯毅"
    assert detail["messages"][0]["content"] == "查询库存"
    assert detail["messages"][1]["tool_calls"][0]["function"]["name"] == "query"
    serialized = json.dumps({"listing": listing, "detail": detail}, ensure_ascii=False)
    assert "must-not-leak" not in serialized
    assert "private-reasoning" not in serialized
    assert "origin_json" not in serialized


def test_hermes_session_archive_and_safe_delete(tmp_path, monkeypatch):
    state = tmp_path / "state.db"
    create_hermes_state(state, ended=1010.0)
    monkeypatch.setattr(server, "HERMES_STATE_PATH", state)
    data = server.AdminData()

    assert data.set_hermes_session_archived("hermes-1", True)["archived"] is True
    assert data.hermes_sessions(archived="only")["page"]["total"] == 1
    with pytest.raises(ValueError, match="确认 ID"):
        data.delete_hermes_session("hermes-1", "wrong")
    assert data.delete_hermes_session("hermes-1", "hermes-1")["deleted"] is True
    assert data.hermes_sessions(archived="include")["page"]["total"] == 0


def test_missing_history_returns_empty_list(tmp_path, monkeypatch):
    monkeypatch.setattr(server, "HISTORY_PATH", tmp_path / "missing.sqlite3")

    assert server.AdminData().sessions() == []


def test_admin_manages_persistent_web_cases(tmp_path, monkeypatch):
    path = tmp_path / "web_cases.sqlite3"
    history = WebCaseHistory(path)
    job, _ = history.create(
        job_id="web-0011223344556677",
        owner="analyst",
        model="gpt-test",
        submission={
            "occurred_on": "2026-07-15", "store": "001", "material": "M1",
            "anomaly": "库存异常", "trace_target": "可用库存",
        },
        idempotency_key="admin-test-request",
        max_concurrent=2,
    )
    history.append_phase(job["id"], "正在查询对象数据", 40)
    history.append_codex_event(
        job["id"], "2026-07-15T10:04:00+00:00",
        {
            "payload": {"type": "turn.completed", "usage": {"input_tokens": 100}},
            "redaction_count": 0, "redaction_version": 0, "truncated": False,
            "original_bytes": 80, "stored_bytes": 80,
        },
    )
    with pytest.raises(server.WebCaseConflictError, match="运行中或排队中"):
        history.delete_conversation(job["id"], job["id"])
    history.update(
        job["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "原因1：库存同步延迟。"}, completed_at="2026-07-15T10:05:00+00:00",
    )
    history.rate_conversation(
        job["id"], 80, feedback="希望增加数据口径说明", owner="analyst"
    )
    monkeypatch.setattr(server, "WEB_HISTORY_PATH", path)
    data = server.AdminData()

    listing = data.web_cases()
    detail = data.web_case_detail(job["id"])
    exported = data.web_case_export(job["id"])

    assert listing["page"]["total"] == 1
    assert listing["items"][0]["owner"] == "analyst"
    assert listing["items"][0]["conclusion_score"] == 80
    assert data.web_cases(owner="analyst")["page"]["total"] == 1
    assert data.web_cases(owner="another-user")["page"]["total"] == 0
    assert data.web_cases(rating="80")["page"]["total"] == 1
    assert data.web_cases(rating="80", rating_operator="gte")["page"]["total"] == 1
    assert data.web_cases(rating="100", rating_operator="gte")["page"]["total"] == 0
    assert data.web_cases(rating="80", rating_operator="lte")["page"]["total"] == 1
    assert data.web_cases(rating="60", rating_operator="lte")["page"]["total"] == 0
    assert data.web_cases(rating="unrated")["page"]["total"] == 0
    with pytest.raises(ValueError, match="评分参数无效"):
        data.web_cases(rating="81")
    with pytest.raises(ValueError, match="评分比较方式无效"):
        data.web_cases(rating="80", rating_operator="between")
    assert detail["turns"][0]["result"]["reasons"] == "原因1：库存同步延迟。"
    assert detail["conclusion_score"] == 80
    assert detail["conclusion_rated_at"]
    assert detail["conclusion_feedback"] == "希望增加数据口径说明"
    assert exported["schema"] == "caseagent.learning-case.v1"
    assert exported["case_content"]["anomaly"] == "库存异常"
    assert exported["rounds"][0]["result"] == {
        "reasons": "原因1：库存同步延迟。"
    }
    assert exported["rounds"][0]["completion_chain"] == {
        "complete": True,
        "phases": ["正在查询对象数据"],
        "events": [],
    }
    assert "conversation_rating" not in exported
    assert data.set_web_case_archived(job["id"], True)["archived"] is True
    assert data.web_cases(archived="only")["page"]["total"] == 1
    assert data.set_web_case_archived(job["id"], False)["archived"] is False
    with pytest.raises(ValueError, match="确认 ID"):
        data.delete_web_case(job["id"], "wrong")
    assert data.delete_web_case(job["id"], job["id"])["deleted"] is True


def test_admin_approves_workbench_registration(tmp_path, monkeypatch):
    path = tmp_path / "web_users.sqlite3"
    store = WebUserStore(path)
    store.register("新用户", "strong-pass", username="new.user")
    store.register("最近用户", "strong-pass", username="recent.user")
    store.review("recent.user", status="approved", reviewed_by="admin")
    history_path = tmp_path / "web_cases.sqlite3"
    history = WebCaseHistory(history_path)
    user_job, _ = history.create(
        job_id="web-aabbccddeeff0011",
        owner="new.user",
        model="gpt-test",
        submission={"occurred_on": "2026-07-15", "store": "001", "material": "M1", "anomaly": "库存异常", "trace_target": None},
        idempotency_key="user-detail-session",
        max_concurrent=2,
    )
    history.update(
        user_job["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "库存同步延迟"}, completed_at="2026-07-15T10:08:00+00:00",
        codex_started_at="2026-07-15T10:04:00+00:00",
        codex_completed_at="2026-07-15T10:06:00+00:00",
    )
    history.rate_conversation(user_job["id"], 80, owner="new.user")
    with sqlite3.connect(history_path) as connection:
        connection.execute(
            "UPDATE web_cases SET created_at = ?, conclusion_rated_at = ? WHERE id = ?",
            ("2026-07-15T10:00:00+00:00", "2026-07-15T10:10:00+00:00", user_job["id"]),
        )
    recent_job, _ = history.create(
        job_id="web-aabbccddeeff0022",
        owner="recent.user",
        model="gpt-test",
        submission={"occurred_on": "2026-07-16", "store": "002", "material": "M2", "anomaly": "在途异常", "trace_target": None},
        idempotency_key="recent-user-session",
        max_concurrent=2,
    )
    history.update(
        recent_job["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "配送延迟"}, completed_at="2026-07-16T10:05:00+00:00",
        codex_started_at="2026-07-16T10:03:00+00:00",
        codex_completed_at="2026-07-16T10:03:45+00:00",
    )
    with sqlite3.connect(history_path) as connection:
        connection.execute(
            "UPDATE web_cases SET created_at = ? WHERE id = ?",
            ("2026-07-16T10:00:00+00:00", recent_job["id"]),
        )
    monkeypatch.setattr(server, "WEB_USERS_PATH", path)
    monkeypatch.setattr(server, "WEB_HISTORY_PATH", history_path)

    pending = server.AdminData().web_users(status="pending")
    all_users = server.AdminData().web_users()
    approved = server.AdminData().review_web_user(
        "new.user", {"status": "approved", "review_note": "已核验"}
    )

    assert pending[0]["display_name"] == "新用户"
    assert all_users[0]["display_name"] == "最近用户"
    assert all_users[0]["average_score"] is None
    assert all_users[0]["average_duration_seconds"] == 45
    assert pending[0]["submissions"] == 1
    assert pending[0]["average_score"] == 80
    assert pending[0]["average_duration_seconds"] == 120
    assert pending[0]["rated_count"] == 1
    assert pending[0]["latest_question"] == "库存异常"
    assert server.AdminData().web_user_detail("new.user")["sessions"][0]["model"] == "gpt-test"
    listed_cases = server.AdminData().web_cases()["items"]
    assert next(item for item in listed_cases if item["id"] == user_job["id"])["owner_display_name"] == "新用户"
    assert server.AdminData().web_case_detail("web-aabbccddeeff0011")["owner_display_name"] == "新用户"
    assert approved["status"] == "approved"
    assert approved["review_note"] == "已核验"
    assert "password_hash" not in approved


def test_overview_separates_jobs_from_rejected_attempts(tmp_path, monkeypatch):
    history = tmp_path / "submissions.sqlite3"
    web_history = tmp_path / "missing-web-cases.sqlite3"
    config_path = tmp_path / "config.yaml"
    config_path.write_text(
        "platforms:\n  feishu:\n    extra:\n      caseagent_max_concurrent: 8\n",
        encoding="utf-8",
    )
    create_history(history)
    with sqlite3.connect(history) as connection:
        connection.execute("ALTER TABLE submissions ADD COLUMN status TEXT")
        connection.execute("ALTER TABLE submissions ADD COLUMN updated_at TEXT")
        connection.execute(
            "UPDATE submissions SET status = 'completed', updated_at = submitted_at"
        )
        connection.execute(
            """
            CREATE TABLE failed_submissions (
                attempt_id TEXT PRIMARY KEY, attempted_at TEXT NOT NULL,
                app_id TEXT NOT NULL, tenant_key TEXT NOT NULL, chat_id TEXT NOT NULL,
                operator_open_id TEXT NOT NULL, occurred_on TEXT, store TEXT,
                material TEXT, anomaly TEXT, trace_target TEXT, status TEXT NOT NULL,
                failure_reason TEXT NOT NULL
            )
            """
        )
        connection.execute(
            "INSERT INTO failed_submissions VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
            (
                "attempt-1", "2026-07-14T11:35:01+00:00", "app", "tenant",
                "chat", "user", None, None, None, None, None,
                "validation_failed", "表单内容无效",
            ),
        )
    monkeypatch.setattr(server, "HISTORY_PATH", history)
    monkeypatch.setattr(server, "WEB_HISTORY_PATH", web_history)
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    monkeypatch.setattr(server.AdminData, "gateway_state", lambda self: {})

    result = server.AdminData().overview()

    assert result["submissions_total"] == 1
    assert result["records_total"] == 2
    assert result["rejected_total"] == 1
    assert result["success_rate"] == 100.0
    assert result["worker_limit"] == 12


def test_overview_range_stats_count_workbench_conversations_once(tmp_path, monkeypatch):
    history_path = tmp_path / "missing-submissions.sqlite3"
    web_history_path = tmp_path / "web_cases.sqlite3"
    history = WebCaseHistory(web_history_path)
    now = datetime.now(timezone.utc)
    created_at = now.replace(microsecond=0).isoformat()
    completed_at = created_at
    job, _ = history.create(
        job_id="web-0011223344556677",
        owner="analyst",
        model="gpt-test",
        submission={
            "occurred_on": "2026-07-17", "store": "001", "material": "M1",
            "anomaly": "库存异常", "trace_target": "可用库存",
        },
        idempotency_key="overview-workbench-task",
        max_concurrent=2,
    )
    history.update(
        job["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "库存同步延迟"}, completed_at=completed_at,
        codex_started_at=completed_at, codex_completed_at=completed_at,
    )
    followup, _ = history.create_followup(
        job_id="web-1122334455667788",
        owner="analyst",
        conversation_id=job["id"],
        model="gpt-test",
        reasoning_effort="high",
        submission={
            "occurred_on": "2026-07-17", "store": "001", "material": "M1",
            "anomaly": "继续分析", "trace_target": "可用库存",
        },
        idempotency_key="overview-workbench-followup",
        max_concurrent=2,
        user_message="继续分析",
    )
    history.update(
        followup["id"], status="completed", phase="归因完成", progress=100,
        result={"reasons": "补充分析完成"}, completed_at=completed_at,
        codex_started_at=completed_at, codex_completed_at=completed_at,
    )
    history.rate_conversation(job["id"], 80, owner="analyst")
    with sqlite3.connect(web_history_path) as connection:
        connection.execute(
            "UPDATE web_cases SET created_at = ?, completed_at = ? WHERE root_id = ?",
            (created_at, completed_at, job["id"]),
        )
    monkeypatch.setattr(server, "HISTORY_PATH", history_path)
    monkeypatch.setattr(server, "WEB_HISTORY_PATH", web_history_path)
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    monkeypatch.setattr(server.AdminData, "gateway_state", lambda self: {})

    result = server.AdminData().overview()

    assert server.AdminData().web_cases()["page"]["total"] == 1
    assert result["range_stats"]["1"] == {
        "days": 1,
        "task_count": 1,
        "feishu_tasks": 0,
        "web_tasks": 1,
        "rejected_count": 0,
        "rating_count": 1,
        "average_rating": 80.0,
        "terminal_count": 1,
        "completed_count": 1,
        "success_rate": 100.0,
        "duration_count": 1,
        "average_duration_seconds": 0,
    }
    assert len(result["submission_trends"]["1"]) == 1
    assert sum(item["count"] for item in result["submission_trends"]["1"]) == 1
    assert sum(item["web_count"] for item in result["submission_trends"]["1"]) == 1
    assert sum(item["feishu_count"] for item in result["submission_trends"]["1"]) == 0
    assert len(result["submission_trends"]["7"]) == 7
    assert len(result["submission_trends"]["30"]) == 30


def test_config_update_writes_effective_runtime_config(tmp_path, monkeypatch):
    config_path = tmp_path / "config.yaml"
    config_path.write_text(
        """
model:
  default: old-model
display:
  busy_input_mode: queue
platforms:
  feishu:
    extra:
      caseagent_enabled: true
      caseagent_welcome_card: false
""".lstrip(),
        encoding="utf-8",
    )
    config_path.chmod(0o600)
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)

    result = server.AdminData().update_config(
        {
            "model": "gpt-test",
            "caseagent_enabled": False,
            "caseagent_answer_card": False,
            "caseagent_max_concurrent": 8,
            "caseagent_timeout_seconds": 1200,
            "caseagent_progress_update_seconds": 20,
            "busy_input_mode": "queue",
            "tool_progress": "verbose",
            "tool_progress_grouping": "separate",
        }
    )

    assert result["model"]["default"] == "gpt-test"
    assert result["display"]["busy_input_mode"] == "queue"
    assert result["platforms"]["feishu"]["extra"]["caseagent_enabled"] is False
    assert result["platforms"]["feishu"]["extra"]["caseagent_answer_card"] is False
    assert result["platforms"]["feishu"]["extra"]["caseagent_max_concurrent"] == 8
    assert result["platforms"]["feishu"]["extra"]["caseagent_timeout_seconds"] == 1200
    assert result["display"]["busy_input_mode"] == "queue"
    assert result["display"]["tool_progress"] == "verbose"
    assert result["display"]["tool_progress_grouping"] == "separate"
    assert "_revision" in result
    assert config_path.stat().st_mode & 0o777 == 0o600


def test_config_view_does_not_expose_unrelated_values(tmp_path, monkeypatch):
    config_path = tmp_path / "config.yaml"
    config_path.write_text(
        "model:\n  default: gpt-test\nprovider_secret: do-not-return\n",
        encoding="utf-8",
    )
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)

    result = server.AdminData().config()

    assert result["model"]["default"] == "gpt-test"
    assert "provider_secret" not in result
    assert "do-not-return" not in json.dumps(result)


def test_config_reports_when_gateway_restart_is_required(tmp_path, monkeypatch):
    config_path = tmp_path / "config.yaml"
    config_path.write_text("model:\n  default: gpt-test\n", encoding="utf-8")
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)
    monkeypatch.setattr(
        server.AdminData,
        "_config_restart_required",
        staticmethod(lambda: True),
    )

    assert server.AdminData().config()["_restart_required"] is True


def test_config_update_rejects_stale_revision(tmp_path, monkeypatch):
    config_path = tmp_path / "config.yaml"
    config_path.write_text("model:\n  default: old-model\n", encoding="utf-8")
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)
    revision = server.AdminData().config()["_revision"]
    config_path.write_text("model:\n  default: external-model\n", encoding="utf-8")

    with pytest.raises(server.ConfigConflictError):
        server.AdminData().update_config(
            {"model": "admin-model"}, expected_revision=revision
        )

    assert yaml.safe_load(config_path.read_text(encoding="utf-8"))["model"]["default"] == "external-model"


def test_config_update_rejects_unknown_fields(tmp_path, monkeypatch):
    config_path = tmp_path / "config.yaml"
    config_path.write_text("model:\n  default: old-model\n", encoding="utf-8")
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)

    with pytest.raises(ValueError, match="不支持的配置项"):
        server.AdminData().update_config({"unknown_setting": "value"})


def test_codex_models_filters_hidden_catalog_entries(monkeypatch):
    monkeypatch.setattr(
        server.subprocess,
        "run",
        lambda *args, **kwargs: SimpleNamespace(
            returncode=0,
            stdout=json.dumps(
                {
                    "models": [
                        {"slug": "gpt-visible", "display_name": "Visible", "priority": 2},
                        {"slug": "gpt-hidden", "visibility": "hidden", "priority": 1},
                    ]
                }
            ),
        ),
    )

    result = server.AdminData().codex_models()

    assert result["source"] == "codex-bundled"
    assert [item["slug"] for item in result["models"]] == ["gpt-visible"]


def test_cron_jobs_use_hermes_store_and_lifecycle(tmp_path, monkeypatch):
    hermes_home = tmp_path / "hermes-home"
    monkeypatch.setattr(server, "HERMES_HOME", hermes_home)
    data = server.AdminData()

    created = data.create_cron_job(
        {
            "name": "每日库存摘要",
            "schedule": "every 2h",
            "prompt": "汇总库存异常并输出简明摘要。",
            "deliver": "local",
        }
    )

    assert created["name"] == "每日库存摘要"
    assert created["schedule_kind"] == "interval"
    assert created["schedule"] == "every 120m"
    assert created["state"] == "scheduled"
    assert (hermes_home / "cron" / "jobs.json").is_file()
    assert (hermes_home / "cron" / "jobs.json").stat().st_mode & 0o777 == 0o600
    assert data.cron_jobs()[0]["id"] == created["id"]

    output_dir = hermes_home / "cron" / "output" / created["id"]
    output_dir.mkdir(parents=True)
    output_file = output_dir / "2026-07-17_08-01-34.md"
    output_file.write_text(
        "# Cron Job: 每日库存摘要\n\n"
        f"**Job ID:** {created['id']}\n"
        "**Run Time:** 2026-07-17 08:01:34\n\n"
        "## Prompt\n\n汇总库存异常。\n\n"
        "## Response\n\n今日发现 2 条库存异常。\n",
        encoding="utf-8",
    )
    runs = data.cron_job_runs(created["id"])
    detail = data.cron_job_run_detail(created["id"], runs["runs"][0]["id"])

    assert len(runs["runs"]) == 1
    assert runs["runs"][0]["result_excerpt"] == "今日发现 2 条库存异常。"
    assert detail["prompt"] == "汇总库存异常。"
    assert detail["result"] == "今日发现 2 条库存异常。"
    assert "## Response" in detail["log"]

    updated = data.update_cron_job(
        created["id"], {"name": "两小时库存摘要", "schedule": "every 3h"}
    )
    assert updated["name"] == "两小时库存摘要"
    assert updated["schedule"] == "every 180m"

    paused = data.set_cron_job_state(created["id"], "pause")
    assert paused["enabled"] is False
    assert paused["state"] == "paused"
    resumed = data.set_cron_job_state(created["id"], "resume")
    assert resumed["enabled"] is True
    triggered = data.set_cron_job_state(created["id"], "trigger")
    assert triggered["next_run_at"]

    assert data.delete_cron_job(created["id"])["deleted"] is True
    assert data.cron_jobs() == []


def test_cron_jobs_reject_unknown_fields_and_invalid_schedule(tmp_path, monkeypatch):
    monkeypatch.setattr(server, "HERMES_HOME", tmp_path / "hermes-home")
    data = server.AdminData()

    with pytest.raises(ValueError, match="不支持的定时任务字段"):
        data.create_cron_job(
            {"schedule": "every 1h", "prompt": "执行任务", "provider": "custom"}
        )
    with pytest.raises(ValueError):
        data.create_cron_job({"schedule": "not a schedule", "prompt": "执行任务"})


def test_repository_status_and_switch_are_limited_to_caseagent_repo(tmp_path, monkeypatch):
    repository = tmp_path / "caseagent"
    repository.mkdir()
    run_git(repository, "init")
    run_git(repository, "config", "user.name", "CaseAgent Test")
    run_git(repository, "config", "user.email", "caseagent@example.test")
    (repository / "tracked.txt").write_text("main\n", encoding="utf-8")
    run_git(repository, "add", "tracked.txt")
    run_git(repository, "commit", "-m", "Initial")
    run_git(repository, "branch", "-M", "main")
    run_git(repository, "branch", "feature")
    monkeypatch.setattr(server, "CASEAGENT_ROOT", repository)
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    data = server.AdminData()

    status = data.repository_status()

    assert status["available"] is True
    assert status["path"] == "caseagent"
    assert status["branch"] == "main"
    assert status["dirty"] is False
    assert {item["name"] for item in status["switch_targets"]} == {"feature"}
    assert status["actions"]["switch"]["allowed"] is True

    target = next(item for item in status["switch_targets"] if item["name"] == "feature")
    result = data.repository_action(
        {"action": "switch", "ref": target["ref"], "commit": target["commit"]}
    )

    assert result["repository"]["branch"] == "feature"
    assert run_git(repository, "branch", "--show-current").stdout.strip() == "feature"
    with pytest.raises(ValueError, match="不存在"):
        data.repository_action(
            {"action": "switch", "ref": "refs/heads/--discard-changes", "commit": target["commit"]}
        )


def test_repository_workers_block_writes_and_dirty_switch_preserves_changes(tmp_path, monkeypatch):
    repository = tmp_path / "caseagent"
    repository.mkdir()
    run_git(repository, "init")
    run_git(repository, "config", "user.name", "CaseAgent Test")
    run_git(repository, "config", "user.email", "caseagent@example.test")
    (repository / "tracked.txt").write_text("main\n", encoding="utf-8")
    run_git(repository, "add", "tracked.txt")
    run_git(repository, "commit", "-m", "Initial")
    run_git(repository, "branch", "other")
    monkeypatch.setattr(server, "CASEAGENT_ROOT", repository)
    data = server.AdminData()

    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [{"pid": 10}])
    worker_status = data.repository_status()
    assert worker_status["actions"]["switch"]["allowed"] is False
    assert "Worker" in worker_status["actions"]["switch"]["reason"]

    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    (repository / "tracked.txt").write_text("local change\n", encoding="utf-8")
    dirty_status = data.repository_status()
    assert dirty_status["dirty"] is True
    assert dirty_status["actions"]["switch"]["allowed"] is True
    target = next(item for item in dirty_status["switch_targets"] if item["name"] == "other")
    result = data.repository_action(
        {"action": "switch", "ref": target["ref"], "commit": target["commit"]}
    )
    assert result["repository"]["branch"] == "other"
    assert result["repository"]["dirty"] is True
    assert (repository / "tracked.txt").read_text(encoding="utf-8") == "local change\n"
    assert "保留 1 项本地修改" in result["message"]
    assert result["repository"]["actions"]["pull"]["allowed"] is False


def test_repository_clone_fetch_remote_switch_and_fast_forward_update(tmp_path, monkeypatch):
    remote = tmp_path / "caseagent.git"
    remote.mkdir()
    run_git(remote, "init", "--bare")
    seed = tmp_path / "seed"
    seed.mkdir()
    run_git(seed, "init")
    run_git(seed, "config", "user.name", "CaseAgent Test")
    run_git(seed, "config", "user.email", "caseagent@example.test")
    (seed / "version.txt").write_text("v1\n", encoding="utf-8")
    run_git(seed, "add", "version.txt")
    run_git(seed, "commit", "-m", "Initial")
    run_git(seed, "remote", "add", "origin", str(remote))
    run_git(seed, "push", "-u", "origin", "master")
    target = tmp_path / "managed" / "caseagent"
    monkeypatch.setattr(server, "CASEAGENT_ROOT", target)
    monkeypatch.setattr(server, "CASEAGENT_REMOTE_URL", str(remote))
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    data = server.AdminData()

    missing = data.repository_status()
    assert missing["actions"]["clone"]["allowed"] is True
    cloned = data.repository_action({"action": "clone"})["repository"]
    assert cloned["branch"] == "master"
    assert cloned["remote_valid"] is True

    run_git(seed, "checkout", "-b", "feature/nested")
    (seed / "feature.txt").write_text("feature\n", encoding="utf-8")
    run_git(seed, "add", "feature.txt")
    run_git(seed, "commit", "-m", "Feature")
    run_git(seed, "push", "-u", "origin", "feature/nested")
    fetched = data.repository_action({"action": "fetch"})["repository"]
    remote_target = next(
        item for item in fetched["switch_targets"] if item["name"] == "origin/feature/nested"
    )
    switched = data.repository_action(
        {"action": "switch", "ref": remote_target["ref"], "commit": remote_target["commit"]}
    )["repository"]
    assert switched["branch"] == "feature/nested"
    assert switched["upstream"] == "origin/feature/nested"

    run_git(seed, "checkout", "master")
    (seed / "version.txt").write_text("v2\n", encoding="utf-8")
    run_git(seed, "add", "version.txt")
    run_git(seed, "commit", "-m", "Update")
    run_git(seed, "push", "origin", "master")
    local_master = next(item for item in switched["switch_targets"] if item["name"] == "master")
    on_master = data.repository_action(
        {"action": "switch", "ref": local_master["ref"], "commit": local_master["commit"]}
    )["repository"]
    assert on_master["behind"] == 0
    (target / "version.txt").write_text("local change\n", encoding="utf-8")
    (target / "untracked.txt").write_text("local file\n", encoding="utf-8")
    dirty = data.repository_status()
    assert dirty["dirty"] is True
    assert dirty["actions"]["pull"]["allowed"] is True
    pull_result = data.repository_action({"action": "pull"})
    updated = pull_result["repository"]
    assert (target / "version.txt").read_text(encoding="utf-8") == "v2\n"
    assert not (target / "untracked.txt").exists()
    assert updated["dirty"] is False
    assert updated["behind"] == 0
    assert pull_result["message"] == "当前分支已强制同步到 origin/master 最新版本"
    assert pull_result["command"] == (
        "git fetch --prune origin && "
        "git reset --hard origin/master && git clean -fd"
    )


def test_repository_status_fails_closed_when_dirty_probe_fails(tmp_path, monkeypatch):
    repository = tmp_path / "caseagent"
    repository.mkdir()
    run_git(repository, "init")
    monkeypatch.setattr(server, "CASEAGENT_ROOT", repository)
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    original = server.AdminData._run_git

    def failing_status(arguments, **kwargs):
        if arguments and arguments[0] == "status":
            return subprocess.CompletedProcess(arguments, 1, "", "status failed")
        return original(arguments, **kwargs)

    monkeypatch.setattr(server.AdminData, "_run_git", staticmethod(failing_status))
    status = server.AdminData().repository_status()
    assert status["available"] is False
    assert status["actions"]["switch"]["allowed"] is False
    assert "状态读取失败" in status["message"]


def test_repository_rejects_concurrent_version_operations(monkeypatch):
    data = server.AdminData()
    locked = threading.Event()
    release = threading.Event()

    def hold_lock():
        with data._git_lock:
            locked.set()
            release.wait(timeout=2)

    thread = threading.Thread(target=hold_lock)
    thread.start()
    assert locked.wait(timeout=1)
    try:
        status = data.repository_status()
        assert status["available"] is False
        assert "正在执行" in status["message"]
        with pytest.raises(server.ConfigConflictError, match="正在执行"):
            data.repository_action({"action": "fetch"})
    finally:
        release.set()
        thread.join(timeout=2)


def test_feishu_bot_profiles_never_return_secrets_and_switch_env(tmp_path, monkeypatch):
    env_path = tmp_path / ".env"
    env_path.write_text(
        "OTHER=value\nFEISHU_APP_ID=cli_current\nFEISHU_APP_SECRET=current-secret\n",
        encoding="utf-8",
    )
    bots_path = tmp_path / "caseagent" / "feishu_bots.json"
    monkeypatch.setattr(server, "ENV_PATH", env_path)
    monkeypatch.setattr(server, "FEISHU_BOTS_PATH", bots_path)
    data = server.AdminData()

    initial = data.feishu_bots()
    created = data.update_feishu_bot(
        {
            "name": "备用机器人",
            "app_id": "cli_backup",
            "app_secret": "backup-secret",
        }
    )
    backup = next(item for item in created["bots"] if item["app_id"] == "cli_backup")
    selected = data.select_feishu_bot(backup["id"])

    assert len(initial["bots"]) == 1
    assert selected["active"] == backup["id"]
    assert selected["restart_required"] is True
    serialized = json.dumps(selected)
    assert "current-secret" not in serialized
    assert "backup-secret" not in serialized
    assert bots_path.stat().st_mode & 0o777 == 0o600
    env = env_path.read_text(encoding="utf-8")
    assert "OTHER=value" in env
    assert "FEISHU_APP_ID=cli_backup" in env
    assert "FEISHU_APP_SECRET=backup-secret" in env


def test_logs_parse_real_log_shape(tmp_path, monkeypatch):
    log_path = tmp_path / "gateway.log"
    log_path.write_text(
        "2026-07-14 19:34:01,692 INFO plugin.adapter: 收到 CaseAgent 表单提交\n"
        "not a structured line\n"
        "2026-07-14 19:34:02,100 WARNING plugin.controller: 归因执行失败\n",
        encoding="utf-8",
    )
    monkeypatch.setattr(server, "GATEWAY_LOG_PATH", log_path)

    rows = server.AdminData().logs()

    assert [row["level"] for row in rows] == ["WARNING", "INFO"]
    assert json.dumps(rows, ensure_ascii=False).find("CaseAgent") >= 0


def test_gateway_state_rejects_stale_running_file(tmp_path, monkeypatch):
    state_path = tmp_path / "gateway_state.json"
    state_path.write_text(
        json.dumps({"gateway_state": "running", "pid": 123, "platforms": {}}),
        encoding="utf-8",
    )
    monkeypatch.setattr(server, "GATEWAY_STATE_PATH", state_path)
    monkeypatch.setattr(server, "_gateway_running_pid", lambda: None)
    monkeypatch.setattr(server.GATEWAY_LIFECYCLE, "snapshot", lambda: None)

    result = server.AdminData().gateway_state()

    assert result["running"] is False
    assert result["gateway_state"] == "stopped"
    assert result["pid"] is None


def test_gateway_state_reports_liveness_permission_error(tmp_path, monkeypatch):
    monkeypatch.setattr(server, "GATEWAY_STATE_PATH", tmp_path / "missing.json")
    monkeypatch.setattr(
        server,
        "_gateway_running_pid",
        Mock(side_effect=PermissionError("permission denied")),
    )
    monkeypatch.setattr(server.GATEWAY_LIFECYCLE, "snapshot", lambda: None)

    result = server.AdminData().gateway_state()

    assert result["running"] is False
    assert result["gateway_state"] == "unknown"
    assert result["control_available"] is False
    assert "权限" in result["liveness_error"]


def test_gateway_alerts_once_after_continuous_30_minute_outage(tmp_path):
    now = [1_000.0]
    running_pid = [None]
    messages = []
    monitor = server.GatewayAlertMonitor(
        webhook_url="https://open.feishu.cn/test-hook",
        state_path=tmp_path / "gateway_alert_state.json",
        threshold_seconds=1800,
        pid_reader=lambda: running_pid[0],
        sender=messages.append,
        clock=lambda: now[0],
    )

    monitor.check_once()
    now[0] += 1799
    monitor.check_once()
    assert messages == []
    assert monitor.snapshot()["status"] == "pending"

    now[0] += 1
    monitor.check_once()
    monitor.check_once()
    assert len(messages) == 1
    assert "Hermes Gateway 持续非运行" in messages[0]
    assert monitor.snapshot()["status"] == "alerted"

    running_pid[0] = 123
    now[0] += 60
    monitor.check_once()
    assert monitor.snapshot()["status"] == "monitoring"
    assert monitor.snapshot()["outage_started_at"] is None

    running_pid[0] = None
    monitor.check_once()
    now[0] += 1800
    monitor.check_once()
    assert len(messages) == 2


def test_gateway_alert_outage_state_survives_admin_restart(tmp_path):
    now = [5_000.0]
    state_path = tmp_path / "gateway_alert_state.json"
    first = server.GatewayAlertMonitor(
        webhook_url="https://open.feishu.cn/test-hook",
        state_path=state_path,
        threshold_seconds=1800,
        pid_reader=lambda: None,
        sender=lambda message: None,
        clock=lambda: now[0],
    )
    first.check_once()

    messages = []
    now[0] += 1800
    restarted = server.GatewayAlertMonitor(
        webhook_url="https://open.feishu.cn/test-hook",
        state_path=state_path,
        threshold_seconds=1800,
        pid_reader=lambda: None,
        sender=messages.append,
        clock=lambda: now[0],
    )
    restarted.check_once()

    assert len(messages) == 1
    assert restarted.snapshot()["outage_started_at"] == datetime.fromtimestamp(
        5_000.0, timezone.utc
    ).isoformat()


def test_gateway_alert_retries_after_webhook_failure(tmp_path):
    now = [10_000.0]
    sender = Mock(side_effect=[RuntimeError("failed"), None])
    monitor = server.GatewayAlertMonitor(
        webhook_url="https://open.feishu.cn/test-hook",
        state_path=tmp_path / "gateway_alert_state.json",
        threshold_seconds=0,
        pid_reader=lambda: None,
        sender=sender,
        clock=lambda: now[0],
    )

    monitor.check_once()
    assert monitor.snapshot()["status"] == "error"
    now[0] += 60
    monitor.check_once()

    assert sender.call_count == 2
    assert monitor.snapshot()["status"] == "alerted"


def test_gateway_alert_rule_is_persisted_and_webhook_is_not_returned(tmp_path, monkeypatch):
    rule_path = tmp_path / "gateway_alert_rules.json"
    monitor = server.GatewayAlertMonitor(
        webhook_url="https://open.feishu.cn/open-apis/bot/v2/hook/original",
        state_path=tmp_path / "gateway_alert_state.json",
        rule_path=rule_path,
        pid_reader=lambda: 123,
    )
    monkeypatch.setattr(server, "GATEWAY_ALERT_MONITOR", monitor)

    result = server.AdminData.update_alert_rule(
        monitor.RULE_ID,
        {
            "name": "Gateway 生产告警",
            "threshold_minutes": 45,
            "webhook_url": "https://open.feishu.cn/open-apis/bot/v2/hook/replaced",
            "enabled": True,
        },
    )

    assert result["threshold_minutes"] == 45
    assert result["webhook_configured"] is True
    assert "webhook_url" not in result
    assert "replaced" not in json.dumps(server.AdminData.alert_rules())
    assert rule_path.stat().st_mode & 0o777 == 0o600
    persisted = json.loads(rule_path.read_text(encoding="utf-8"))
    assert persisted["webhook_url"].endswith("/replaced")

    restarted = server.GatewayAlertMonitor(
        webhook_url="",
        state_path=tmp_path / "gateway_alert_state.json",
        rule_path=rule_path,
        pid_reader=lambda: 123,
    )
    assert restarted.rule_view()["name"] == "Gateway 生产告警"
    assert restarted.rule_view()["threshold_minutes"] == 45


def test_gateway_alert_rule_rejects_invalid_fields(tmp_path):
    monitor = server.GatewayAlertMonitor(
        webhook_url="https://open.feishu.cn/open-apis/bot/v2/hook/original",
        state_path=tmp_path / "gateway_alert_state.json",
        rule_path=tmp_path / "gateway_alert_rules.json",
    )

    with pytest.raises(ValueError, match="1 到 1440"):
        monitor.update_rule({"threshold_minutes": 0})
    with pytest.raises(ValueError, match="有效的飞书"):
        monitor.update_rule({"webhook_url": "https://example.com/hook"})


def test_gateway_liveness_unknown_does_not_start_outage_timer(tmp_path):
    now = [1_000.0]
    messages = []
    monitor = server.GatewayAlertMonitor(
        webhook_url="https://open.feishu.cn/open-apis/bot/v2/hook/test",
        state_path=tmp_path / "gateway_alert_state.json",
        threshold_seconds=60,
        pid_reader=Mock(side_effect=PermissionError("denied")),
        sender=messages.append,
        clock=lambda: now[0],
    )

    monitor.check_once()
    now[0] += 120
    monitor.check_once()

    assert messages == []
    assert monitor.snapshot()["outage_started_at"] is None


def test_gateway_lifecycle_uses_fixed_cli_command(tmp_path, monkeypatch):
    binary = tmp_path / "hermes"
    binary.write_text("#!/bin/sh\n", encoding="utf-8")
    binary.chmod(0o700)
    state_path = tmp_path / "gateway_state.json"
    state_path.write_text('{"gateway_state":"running"}', encoding="utf-8")
    monkeypatch.setattr(server, "HERMES_BINARY", binary)
    monkeypatch.setattr(server, "HERMES_HOME", tmp_path / "hermes-home")
    monkeypatch.setattr(server, "GATEWAY_STATE_PATH", state_path)
    pids = iter([111, 222])
    monkeypatch.setattr(server, "_gateway_running_pid", lambda: next(pids, 222))
    process = Mock()
    process.poll.return_value = None
    popen = Mock(return_value=process)
    monkeypatch.setattr(server.subprocess, "Popen", popen)
    lifecycle = server.GatewayLifecycle(timeout_seconds=1, poll_seconds=0.001)

    operation = lifecycle.start("restart")
    for _ in range(100):
        if lifecycle.snapshot()["state"] != "running":
            break
        threading.Event().wait(0.002)

    assert operation["action"] == "restart"
    assert lifecycle.snapshot()["state"] == "succeeded"
    args, kwargs = popen.call_args
    assert args[0] == [str(binary), "gateway", "restart"]
    assert kwargs["env"]["HERMES_HOME"] == str(tmp_path / "hermes-home")
    assert "shell" not in kwargs
    assert kwargs["stdin"] is subprocess.DEVNULL
    assert kwargs["stdout"] is subprocess.DEVNULL
    assert kwargs["stderr"] is subprocess.DEVNULL


def test_gateway_lifecycle_rejects_parallel_operation(tmp_path, monkeypatch):
    binary = tmp_path / "hermes"
    binary.write_text("#!/bin/sh\n", encoding="utf-8")
    binary.chmod(0o700)
    monkeypatch.setattr(server, "HERMES_BINARY", binary)
    lifecycle = server.GatewayLifecycle()
    lifecycle._operation = {"state": "running"}

    with pytest.raises(server.GatewayOperationConflict, match="正在执行"):
        lifecycle.start("restart")


def test_http_contract_hides_files_and_sets_security_headers(tmp_path, monkeypatch):
    config_path = tmp_path / "config.yaml"
    config_path.write_text("model:\n  default: gpt-test\nsecret: hidden\n", encoding="utf-8")
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)
    monkeypatch.setattr(server, "HERMES_HOME", tmp_path / "hermes-home")
    repository = tmp_path / "caseagent"
    repository.mkdir()
    run_git(repository, "init")
    monkeypatch.setattr(server, "CASEAGENT_ROOT", repository)
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    lifecycle = Mock()
    lifecycle.snapshot.return_value = None
    lifecycle.start.return_value = {
        "id": "operation-1", "action": "restart", "state": "running"
    }
    monkeypatch.setattr(server, "GATEWAY_LIFECYCLE", lifecycle)
    auth_path = tmp_path / "admin_auth.json"
    server.AdminHandler.auth = server.AdminAuth(auth_path)
    server.AdminHandler.sessions = server.AdminSessions()
    server.AdminHandler._login_attempts = {}
    httpd = server.ThreadingHTTPServer(("127.0.0.1", 0), server.AdminHandler)
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    base_url = f"http://127.0.0.1:{httpd.server_port}"
    cookies = http.cookiejar.CookieJar()
    opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cookies))
    try:
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            urllib.request.urlopen(f"{base_url}/api/config")
        assert exc_info.value.code == 401

        wrong_request = urllib.request.Request(
            f"{base_url}/api/auth/login",
            data=json.dumps({"username": "admin", "password": "wrong"}).encode(),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(wrong_request)
        assert exc_info.value.code == 401

        login_request = urllib.request.Request(
            f"{base_url}/api/auth/login",
            data=json.dumps({"username": "admin", "password": "haidilao2026"}).encode(),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with opener.open(login_request) as response:
            login = json.load(response)
            cookie_header = response.headers["Set-Cookie"]
        assert login["username"] == "admin"
        assert login["csrf"]
        assert "HttpOnly" in cookie_header
        assert "SameSite=Strict" in cookie_header
        assert auth_path.stat().st_mode & 0o777 == 0o600
        assert "haidilao2026" not in auth_path.read_text(encoding="utf-8")

        with opener.open(f"{base_url}/api/config") as response:
            payload = json.load(response)
            assert response.headers["Cache-Control"] == "no-store"
            assert response.headers["X-Frame-Options"] == "DENY"
            assert response.headers["ETag"]
        assert payload["model"]["default"] == "gpt-test"
        assert "secret" not in payload

        cron_without_csrf = urllib.request.Request(
            f"{base_url}/api/cron/jobs",
            data=json.dumps(
                {"name": "测试任务", "schedule": "every 1h", "prompt": "输出状态"}
            ).encode(),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(cron_without_csrf)
        assert exc_info.value.code == 403

        cron_with_csrf = urllib.request.Request(
            f"{base_url}/api/cron/jobs",
            data=json.dumps(
                {"name": "测试任务", "schedule": "every 1h", "prompt": "输出状态"}
            ).encode(),
            headers={"Content-Type": "application/json", "X-CSRF-Token": login["csrf"]},
            method="POST",
        )
        with opener.open(cron_with_csrf) as response:
            cron_job = json.load(response)
            assert response.status == 201
        assert cron_job["name"] == "测试任务"
        with opener.open(f"{base_url}/api/cron/jobs") as response:
            cron_jobs = json.load(response)
        assert [item["id"] for item in cron_jobs] == [cron_job["id"]]

        with opener.open(f"{base_url}/api/repository") as response:
            repository_payload = json.load(response)
        assert repository_payload["available"] is True
        assert repository_payload["path"] == "caseagent"

        repository_without_csrf = urllib.request.Request(
            f"{base_url}/api/repository/actions",
            data=b'{"action":"invalid"}',
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(repository_without_csrf)
        assert exc_info.value.code == 403

        gateway_with_csrf = urllib.request.Request(
            f"{base_url}/api/gateway/restart",
            data=b"{}",
            headers={"Content-Type": "application/json", "X-CSRF-Token": login["csrf"]},
            method="POST",
        )
        with opener.open(gateway_with_csrf) as response:
            gateway_operation = json.load(response)
            assert response.status == 202
        assert gateway_operation["operation"]["action"] == "restart"
        lifecycle.start.assert_called_once_with("restart")

        repository_with_csrf = urllib.request.Request(
            f"{base_url}/api/repository/actions",
            data=b'{"action":"invalid"}',
            headers={"Content-Type": "application/json", "X-CSRF-Token": login["csrf"]},
            method="POST",
        )
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(repository_with_csrf)
        assert exc_info.value.code == 400

        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(f"{base_url}/server.py")
        assert exc_info.value.code == 404

        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(f"{base_url}/api/unknown")
        assert exc_info.value.code == 404
        assert json.load(exc_info.value)["error"] == "接口不存在"

        no_csrf = urllib.request.Request(
            f"{base_url}/api/config",
            data=b'{"unknown":true}',
            headers={"Content-Type": "application/json"},
            method="PUT",
        )
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(no_csrf)
        assert exc_info.value.code == 403

        with_csrf = urllib.request.Request(
            f"{base_url}/api/config",
            data=b'{"unknown":true}',
            headers={"Content-Type": "application/json", "X-CSRF-Token": login["csrf"]},
            method="PUT",
        )
        with pytest.raises(urllib.error.HTTPError) as exc_info:
            opener.open(with_csrf)
        assert exc_info.value.code == 400
    finally:
        httpd.shutdown()
        thread.join(timeout=2)
        httpd.server_close()
