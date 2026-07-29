from __future__ import annotations

import http.cookiejar
import json
import sqlite3
import subprocess
import threading
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from types import SimpleNamespace

import pytest
import yaml

from caseagent_host.adapters.inbound.admin import server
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


def create_completed_case(
    path: Path,
    *,
    job_id: str = "web-0011223344556677",
    owner: str = "analyst",
) -> dict[str, object]:
    history = WebCaseHistory(path)
    job, _ = history.create(
        job_id=job_id,
        owner=owner,
        model="gpt-test",
        submission={
            "occurred_on": "2026-07-15",
            "store": "001",
            "material": "M1",
            "anomaly": "库存异常",
            "trace_target": "可用库存",
        },
        idempotency_key=f"create-{job_id}",
        max_concurrent=2,
    )
    completed_at = datetime.now(timezone.utc).replace(microsecond=0).isoformat()
    history.append_phase(job_id, "正在查询对象数据", 40)
    history.append_codex_event(
        job_id,
        completed_at,
        {
            "payload": {"type": "turn.completed", "usage": {"input_tokens": 100}},
            "redaction_count": 0,
            "redaction_version": 1,
            "truncated": False,
            "original_bytes": 80,
            "stored_bytes": 80,
        },
    )
    history.update(
        job_id,
        status="completed",
        phase="归因完成",
        progress=100,
        result={"reasons": "原因1：库存同步延迟。"},
        completed_at=completed_at,
        codex_started_at=completed_at,
        codex_completed_at=completed_at,
    )
    return job


def test_admin_manages_web_cases_and_projects_overview(tmp_path, monkeypatch):
    history_path = tmp_path / "web_cases.sqlite3"
    job = create_completed_case(history_path)
    WebCaseHistory(history_path).rate_conversation(
        str(job["id"]), 80, feedback="补充口径", owner="analyst"
    )
    monkeypatch.setattr(server, "WEB_HISTORY_PATH", history_path)
    monkeypatch.setattr(server, "WEB_USERS_PATH", tmp_path / "missing-users.sqlite3")
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    monkeypatch.setattr(
        server.AdminData,
        "_read_config",
        lambda self: (
            {"model": {"default": "gpt-test"}, "runtime": {"max_concurrent": 4}},
            "revision",
        ),
    )

    data = server.AdminData()
    listing = data.web_cases()
    detail = data.web_case_detail(str(job["id"]))
    exported = data.web_case_export(str(job["id"]))
    overview = data.overview()

    assert listing["page"]["total"] == 1
    assert listing["items"][0]["conclusion_score"] == 80
    assert data.web_cases(owner="analyst")["page"]["total"] == 1
    assert data.web_cases(rating="80", rating_operator="gte")["page"]["total"] == 1
    assert detail["turns"][0]["result"]["reasons"].startswith("原因1")
    assert exported["schema"] == "caseagent.learning-case.v1"
    assert data.sessions()[0]["job_id"] == job["id"]
    assert overview["submissions_total"] == 1
    assert overview["range_stats"]["1"]["web_tasks"] == 1
    assert "feishu_tasks" not in overview["range_stats"]["1"]
    assert overview["submission_trends"]["1"][0]["web_count"] == 1


def test_admin_manages_web_users_without_exposing_passwords(tmp_path, monkeypatch):
    users_path = tmp_path / "web_users.sqlite3"
    history_path = tmp_path / "web_cases.sqlite3"
    store = WebUserStore(users_path)
    store.register("新用户", "strong-pass", username="new.user")
    create_completed_case(history_path, owner="new.user")
    WebCaseHistory(history_path).rate_conversation(
        "web-0011223344556677", 100, owner="new.user"
    )
    monkeypatch.setattr(server, "WEB_USERS_PATH", users_path)
    monkeypatch.setattr(server, "WEB_HISTORY_PATH", history_path)

    data = server.AdminData()
    users = data.web_users(status="pending")
    approved = data.review_web_user(
        "new.user", {"status": "approved", "review_note": "已核验"}
    )
    detail = data.web_user_detail("new.user")

    assert users[0]["submissions"] == 1
    assert users[0]["average_score"] == 100
    assert "password_hash" not in json.dumps(users)
    assert approved["status"] == "approved"
    assert approved["review_note"] == "已核验"
    assert detail["sessions"][0]["id"] == "web-0011223344556677"


def test_config_update_is_minimal_atomic_and_conflict_safe(tmp_path, monkeypatch):
    config_path = tmp_path / "config.yaml"
    config_path.write_text(
        "version: 1\nmodel:\n  default: old\nruntime:\n  enabled: true\nsecret: hidden\n",
        encoding="utf-8",
    )
    config_path.chmod(0o600)
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)
    data = server.AdminData()
    revision = data.config()["_revision"]

    result = data.update_config(
        {
            "model": "gpt-test",
            "reasoning_effort": "high",
            "enabled": False,
            "max_concurrent": 8,
            "timeout_seconds": 1200,
        },
        expected_revision=revision,
    )

    assert result["model"] == {
        "default": "gpt-test",
        "reasoning_effort": "high",
    }
    assert result["runtime"] == {
        "enabled": False,
        "max_concurrent": 8,
        "timeout_seconds": 1200,
    }
    assert "secret" not in json.dumps(result)
    assert config_path.stat().st_mode & 0o777 == 0o600
    with pytest.raises(server.ConfigConflictError):
        data.update_config({"model": "stale"}, expected_revision=revision)
    with pytest.raises(ValueError, match="不支持的配置项"):
        data.update_config({"unknown": True})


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


def test_cron_jobs_use_native_store_and_local_outputs(tmp_path, monkeypatch):
    state_home = tmp_path / "state"
    monkeypatch.setattr(server, "STATE_HOME", state_home)
    data = server.AdminData()

    created = data.create_cron_job(
        {
            "name": "每日库存摘要",
            "schedule": "every 2h",
            "prompt": "汇总库存异常。",
            "deliver": "local",
        }
    )
    output_dir = state_home / "cron" / "output" / created["id"]
    output_dir.mkdir(parents=True)
    (output_dir / "2026-07-17_08-01-34.md").write_text(
        "# Cron Job\n\n## Prompt\n\n汇总库存异常。\n\n"
        "## Response\n\n今日发现 2 条库存异常。\n",
        encoding="utf-8",
    )

    runs = data.cron_job_runs(created["id"])
    detail = data.cron_job_run_detail(created["id"], runs["runs"][0]["id"])

    assert created["schedule"] == "every 120m"
    assert created["deliver"] == "local"
    assert (state_home / "cron" / "jobs.json").stat().st_mode & 0o777 == 0o600
    assert detail["result"] == "今日发现 2 条库存异常。"
    assert data.set_cron_job_state(created["id"], "pause")["enabled"] is False
    assert data.set_cron_job_state(created["id"], "resume")["enabled"] is True
    assert data.set_cron_job_state(created["id"], "trigger")["next_run_at"]
    with pytest.raises(ValueError, match="只支持 local"):
        data.create_cron_job(
            {"schedule": "every 1h", "prompt": "执行", "deliver": "remote"}
        )
    assert data.delete_cron_job(created["id"])["deleted"] is True


def test_health_reads_scheduler_heartbeat_and_web_history(tmp_path, monkeypatch):
    history_path = tmp_path / "web_cases.sqlite3"
    create_completed_case(history_path)
    state_path = tmp_path / "scheduler_state.json"
    state_path.write_text(
        json.dumps(
            {
                "status": "running",
                "pid": 123,
                "heartbeat_at": datetime.now(timezone.utc).isoformat(),
                "running_jobs": ["job-1"],
            }
        ),
        encoding="utf-8",
    )
    log_path = tmp_path / "scheduler.log"
    log_path.write_text(
        "2026-07-29 20:00:00,000 INFO caseagent.scheduler: completed\n",
        encoding="utf-8",
    )
    config_path = tmp_path / "config.yaml"
    config_path.write_text(
        "model:\n  default: gpt-test\nruntime:\n  enabled: true\n",
        encoding="utf-8",
    )
    monkeypatch.setattr(server, "WEB_HISTORY_PATH", history_path)
    monkeypatch.setattr(server, "SCHEDULER_STATE_PATH", state_path)
    monkeypatch.setattr(server, "SCHEDULER_LOG_PATH", log_path)
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)
    monkeypatch.setattr(server.os, "kill", lambda pid, signal: None)
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])

    health = server.AdminData().health()
    logs = server.AdminData().logs()

    assert health["scheduler"]["running"] is True
    assert health["scheduler"]["running_jobs"] == ["job-1"]
    assert health["history"]["records"] == 1
    assert logs[0]["message"] == "completed"


def test_repository_switch_is_scoped_and_workers_block_mutation(tmp_path, monkeypatch):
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
    data = server.AdminData()

    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [{"pid": 10}])
    assert data.repository_status()["actions"]["switch"]["allowed"] is False
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    status = data.repository_status()
    target = next(item for item in status["switch_targets"] if item["name"] == "feature")
    result = data.repository_action(
        {"action": "switch", "ref": target["ref"], "commit": target["commit"]}
    )

    assert result["repository"]["branch"] == "feature"
    with pytest.raises(ValueError, match="不存在"):
        data.repository_action(
            {
                "action": "switch",
                "ref": "refs/heads/--discard-changes",
                "commit": target["commit"],
            }
        )


def test_http_contract_requires_auth_csrf_and_has_no_gateway_routes(
    tmp_path, monkeypatch
):
    state_home = tmp_path / "state"
    state_home.mkdir()
    config_path = state_home / "config.yaml"
    config_path.write_text(
        "model:\n  default: gpt-test\nruntime:\n  enabled: true\n",
        encoding="utf-8",
    )
    auth_path = state_home / "admin_auth.json"
    repository = tmp_path / "caseagent"
    repository.mkdir()
    run_git(repository, "init")
    monkeypatch.setattr(server, "STATE_HOME", state_home)
    monkeypatch.setattr(server, "CONFIG_PATH", config_path)
    monkeypatch.setattr(server, "CASEAGENT_ROOT", repository)
    monkeypatch.setattr(server.AdminData, "codex_workers", lambda self: [])
    server.AdminHandler.auth = server.AdminAuth(auth_path)
    server.AdminHandler.sessions = server.AdminSessions()
    server.AdminHandler._login_attempts = {}
    httpd = server.ThreadingHTTPServer(("127.0.0.1", 0), server.AdminHandler)
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    base_url = f"http://127.0.0.1:{httpd.server_port}"
    cookies = http.cookiejar.CookieJar()
    opener = urllib.request.build_opener(
        urllib.request.ProxyHandler({}),
        urllib.request.HTTPCookieProcessor(cookies),
    )
    try:
        with pytest.raises(urllib.error.HTTPError) as error:
            opener.open(f"{base_url}/api/config")
        assert error.value.code == 401
        login_request = urllib.request.Request(
            f"{base_url}/api/auth/login",
            data=json.dumps(
                {"username": "admin", "password": "haidilao2026"}
            ).encode(),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with opener.open(login_request) as response:
            login = json.load(response)
            assert "HttpOnly" in response.headers["Set-Cookie"]
        without_csrf = urllib.request.Request(
            f"{base_url}/api/cron/jobs",
            data=b'{"schedule":"every 1h","prompt":"test"}',
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with pytest.raises(urllib.error.HTTPError) as error:
            opener.open(without_csrf)
        assert error.value.code == 403
        removed_route = urllib.request.Request(
            f"{base_url}/api/gateway/restart",
            data=b"{}",
            headers={
                "Content-Type": "application/json",
                "X-CSRF-Token": login["csrf"],
            },
            method="POST",
        )
        with pytest.raises(urllib.error.HTTPError) as error:
            opener.open(removed_route)
        assert error.value.code == 404
        with opener.open(f"{base_url}/api/config") as response:
            assert response.headers["X-Frame-Options"] == "DENY"
            assert response.headers["ETag"]
        with pytest.raises(urllib.error.HTTPError) as error:
            opener.open(f"{base_url}/server.py")
        assert error.value.code == 404
    finally:
        httpd.shutdown()
        thread.join(timeout=2)
        httpd.server_close()
