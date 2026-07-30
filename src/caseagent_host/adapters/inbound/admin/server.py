from __future__ import annotations

import argparse
import hashlib
import hmac
import json
import math
import os
import re
import secrets
import sqlite3
import subprocess
import tempfile
import threading
import time
from collections import Counter
from datetime import datetime, timedelta, timezone
from http.cookies import SimpleCookie
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import parse_qs, unquote, urlparse

import yaml
from codex_cli_bin import bundled_codex_path

from caseagent_host.casework.web_history import WebCaseConflictError, WebCaseHistory
from caseagent_host.casework.web_users import WebUserStore
from caseagent_host.runtime_paths import state_home
from caseagent_host.scheduling import CronStore


PROJECT_ROOT = Path(__file__).resolve().parents[5]
CASEAGENT_ROOT = PROJECT_ROOT
CASEAGENT_REMOTE_URL = "ssh://git@172.18.254.56:221/haidilao-algo/agent/caseagent.git"
ADMIN_ROOT = PROJECT_ROOT / "apps" / "admin" / "static"
STATE_HOME = state_home()
CONFIG_PATH = STATE_HOME / "config.yaml"
SCHEDULER_STATE_PATH = STATE_HOME / "scheduler_state.json"
SCHEDULER_LOG_PATH = STATE_HOME / "logs" / "scheduler.log"
ENV_PATH = STATE_HOME / ".env"
CODEX_AUTH_PATH = Path.home() / ".codex" / "auth.json"
ADMIN_AUTH_PATH = STATE_HOME / "admin_auth.json"
WEB_HISTORY_PATH = STATE_HOME / "web_cases.sqlite3"
WEB_USERS_PATH = STATE_HOME / "web_users.sqlite3"
CODEX_BINARY = bundled_codex_path()
SESSION_COOKIE = "caseagent_admin_session"
SESSION_TTL_SECONDS = 8 * 60 * 60
CODEX_PATH_FRAGMENT = str(CODEX_BINARY)

LOG_PATTERN = re.compile(
    r"^(?P<timestamp>\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2},\d+) "
    r"(?P<level>DEBUG|INFO|WARNING|ERROR|CRITICAL) "
    r"(?P<logger>[^:]+): (?P<message>.*)$"
)


class ConfigConflictError(ValueError):
    pass


class AdminAuth:
    _DEFAULT_SALT = "9f5a6e3c8d7b2140f1a2c3d4e5f60718"
    _DEFAULT_HASH = "6e801d0db3f992be6c2b09b5b48bc2d489aabb75732e5875e39cd1223cc28f22"
    _ITERATIONS = 600_000

    def __init__(self, path: Path = ADMIN_AUTH_PATH) -> None:
        self.path = path
        self._lock = threading.Lock()

    def verify(self, username: str, password: str) -> bool:
        credential = self._load()
        if not hmac.compare_digest(str(username), str(credential["username"])):
            return False
        candidate = hashlib.pbkdf2_hmac(
            "sha256",
            str(password).encode("utf-8"),
            bytes.fromhex(str(credential["salt"])),
            int(credential["iterations"]),
        ).hex()
        return hmac.compare_digest(candidate, str(credential["password_hash"]))

    def _load(self) -> dict[str, Any]:
        with self._lock:
            try:
                payload = json.loads(self.path.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                payload = {
                    "username": "admin",
                    "salt": self._DEFAULT_SALT,
                    "iterations": self._ITERATIONS,
                    "password_hash": self._DEFAULT_HASH,
                }
                self._write(payload)
            required = {"username", "salt", "iterations", "password_hash"}
            if not isinstance(payload, dict) or not required.issubset(payload):
                raise ValueError("管理员认证文件格式无效")
            return payload

    def _write(self, payload: dict[str, Any]) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        handle, temporary_name = tempfile.mkstemp(
            prefix=".admin-auth-", suffix=".json", dir=self.path.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                json.dump(payload, file, ensure_ascii=False, separators=(",", ":"))
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary_name, 0o600)
            os.replace(temporary_name, self.path)
        except BaseException:
            try:
                os.unlink(temporary_name)
            except OSError:
                pass
            raise


class AdminSessions:
    def __init__(self) -> None:
        self._sessions: dict[str, dict[str, Any]] = {}
        self._lock = threading.Lock()

    def create(self, username: str) -> tuple[str, dict[str, Any]]:
        token = secrets.token_urlsafe(32)
        session = {
            "username": username,
            "csrf": secrets.token_urlsafe(24),
            "expires_at": time.time() + SESSION_TTL_SECONDS,
        }
        with self._lock:
            self._purge_locked()
            self._sessions[token] = session
        return token, dict(session)

    def get(self, token: str | None) -> dict[str, Any] | None:
        if not token:
            return None
        with self._lock:
            self._purge_locked()
            session = self._sessions.get(token)
            return dict(session) if session else None

    def delete(self, token: str | None) -> None:
        if not token:
            return
        with self._lock:
            self._sessions.pop(token, None)

    def _purge_locked(self) -> None:
        now = time.time()
        for token in [key for key, value in self._sessions.items() if value["expires_at"] <= now]:
            del self._sessions[token]


class AdminData:
    _config_lock = threading.Lock()
    _git_lock = threading.RLock()
    STATUS_LABELS = {
        "recorded": "仅有提交记录",
        "waiting": "等待执行",
        "queued": "排队中",
        "running": "执行中",
        "completed": "已完成",
        "failed": "执行失败",
        "cancelled": "已取消",
        "interrupted": "执行中断",
        "cancelling": "正在取消",
    }

    def sessions(self) -> list[dict[str, Any]]:
        if not WEB_HISTORY_PATH.is_file():
            return []
        payload = self._web_history().list(
            archived="include", roots_only=True, limit=10_000, offset=0
        )
        names = self._web_user_display_names()
        records = []
        for item in payload["items"]:
            submission = item.get("submission") or {}
            status = str(item.get("status") or "recorded")
            owner = str(item.get("owner") or "")
            records.append({
                "job_id": item["id"],
                "submitted_at": item["created_at"],
                "session_key": item.get("root_id"),
                "app_id": "web",
                "tenant_key": "web",
                "chat_id": item.get("root_id"),
                "thread_id": None,
                "operator_open_id": owner,
                "operator_display_name": names.get(owner, owner),
                "occurred_on": submission.get("occurred_on"),
                "store": submission.get("store"),
                "material": submission.get("material"),
                "anomaly": submission.get("anomaly"),
                "trace_target": submission.get("trace_target"),
                "record_type": "job",
                "status": status,
                "status_label": self.STATUS_LABELS.get(status, status),
                "phase": item.get("phase") or "等待执行",
                "progress": item.get("progress"),
                "updated_at": item.get("updated_at"),
                "failure_reason": item.get("error"),
                "duration_seconds": item.get("duration_seconds"),
                "result": item.get("result"),
                "conclusion_score": item.get("conclusion_score"),
                "events": [],
                "timeline_complete": True,
            })
        return records

    @staticmethod
    def _web_history() -> WebCaseHistory:
        return WebCaseHistory(WEB_HISTORY_PATH)

    def web_cases(
        self,
        *,
        archived: str = "exclude",
        status: str | None = None,
        search: str = "",
        owner: str | None = None,
        rating: str | None = None,
        rating_operator: str = "eq",
        limit: int = 50,
        offset: int = 0,
    ) -> dict[str, Any]:
        payload = self._web_history().list(
            archived=archived,
            status=status,
            search=search,
            owner=owner,
            rating=rating,
            rating_operator=rating_operator,
            limit=limit,
            offset=offset,
            roots_only=True,
        )
        display_names = self._web_user_display_names()
        for item in payload["items"]:
            item["owner_display_name"] = display_names.get(str(item["owner"]))
        return payload

    def web_case_detail(self, job_id: str) -> dict[str, Any]:
        conversation = self._web_history().conversation(job_id)
        conversation["owner_display_name"] = self._web_user_display_names().get(
            str(conversation["owner"])
        )
        return conversation

    @staticmethod
    def _web_user_display_names() -> dict[str, str]:
        names: dict[str, str] = {}
        try:
            users = WebUserStore(WEB_USERS_PATH).list()
        except (OSError, sqlite3.Error):
            return names
        for user in users:
            display_name = str(user["display_name"])
            names[str(user["username"])] = display_name
            names[display_name] = display_name
        return names

    def web_case_events(self, job_id: str, *, limit: int = 1000) -> dict[str, Any]:
        return self._web_history().list_codex_events(job_id, limit=limit)

    def web_case_export(self, job_id: str) -> dict[str, Any]:
        return self._web_history().export_conversation(job_id)

    def set_web_case_archived(self, job_id: str, archived: bool) -> dict[str, Any]:
        if not isinstance(archived, bool):
            raise ValueError("archived 必须是布尔值")
        return self._web_history().set_conversation_archived(job_id, archived)

    def cancel_web_case(self, job_id: str) -> dict[str, Any]:
        return self._web_history().request_cancel_conversation(job_id)

    def delete_web_case(self, job_id: str, confirm_id: str) -> dict[str, Any]:
        return self._web_history().delete_conversation(job_id, confirm_id)

    def web_users(self, *, status: str | None = None) -> list[dict[str, Any]]:
        users = WebUserStore(WEB_USERS_PATH).list(status=status)
        stats = self._web_history().owner_stats()
        for user in users:
            identities = {str(user["username"]), str(user["display_name"])}
            matched = [stats[identity] for identity in identities if identity in stats]
            rated_count = sum(int(item.get("rated_count") or 0) for item in matched)
            duration_count = sum(int(item.get("duration_count") or 0) for item in matched)
            score_total = sum(float(item.get("score_total") or 0) for item in matched)
            duration_total = sum(
                float(item.get("duration_total_seconds") or 0)
                for item in matched
            )
            latest = max(
                matched,
                key=lambda item: str(item.get("last_active") or ""),
                default=None,
            )
            user.update({
                "submissions": sum(int(item.get("submissions") or 0) for item in matched),
                "turns": sum(int(item.get("turns") or 0) for item in matched),
                "completed": sum(int(item.get("completed") or 0) for item in matched),
                "failed": sum(int(item.get("failed") or 0) for item in matched),
                "average_score": round(score_total / rated_count, 1) if rated_count else None,
                "average_duration_seconds": (
                    round(duration_total / duration_count) if duration_count else None
                ),
                "rated_count": rated_count,
                "latest_question": latest.get("latest_question") if latest else None,
                "last_active": latest.get("last_active") if latest else None,
            })
        return sorted(
            users,
            key=lambda user: str(user.get("applied_at") or ""),
            reverse=True,
        )

    def web_user_detail(self, username: str) -> dict[str, Any]:
        user = next(
            (item for item in self.web_users() if item["username"] == username),
            None,
        )
        if not user:
            raise LookupError("工作台用户不存在")
        identities = {username, str(user["display_name"])}
        sessions: list[dict[str, Any]] = []
        for identity in identities:
            sessions.extend(
                self._web_history().list(
                    owner=identity,
                    archived="include",
                    roots_only=True,
                    limit=100,
                )["items"]
            )
        sessions.sort(key=lambda item: item["created_at"], reverse=True)
        return {"source": "web", "user": user, "sessions": sessions[:100]}

    def review_web_user(self, username: str, payload: dict[str, Any]) -> dict[str, Any]:
        if set(payload) - {"status", "review_note"} or "status" not in payload:
            raise ValueError("用户审批字段无效")
        return WebUserStore(WEB_USERS_PATH).review(
            username,
            status=str(payload["status"]),
            reviewed_by="admin",
            note=str(payload.get("review_note") or ""),
        )

    def overview(self) -> dict[str, Any]:
        jobs = self.sessions()
        now = datetime.now(timezone.utc)
        workers = self.codex_workers()
        try:
            config, _ = self._read_config()
            worker_limit = self._configured_worker_limit(config)
        except ValueError:
            worker_limit = 4
        terminal_statuses = {"completed", "failed", "cancelled", "interrupted"}
        terminal = [item for item in jobs if item["status"] in terminal_statuses]
        completed = [item for item in terminal if item["status"] == "completed"]
        durations = [
            item["duration_seconds"] for item in completed
            if item.get("duration_seconds") is not None
        ]
        today_jobs = [
            item for item in jobs
            if self._parse_datetime(item["submitted_at"]).date() == now.date()
        ]
        hourly = Counter(
            self._parse_datetime(item["submitted_at"]).replace(
                minute=0, second=0, microsecond=0
            )
            for item in jobs
            if self._parse_datetime(item["submitted_at"]) >= now - timedelta(hours=24)
        )
        hours = [
            now.replace(minute=0, second=0, microsecond=0) - timedelta(hours=index)
            for index in range(23, -1, -1)
        ]
        range_stats = {}
        submission_trends = {}
        for days in (1, 7, 30):
            cutoff = now - timedelta(days=days)
            ranged = [
                item for item in jobs
                if cutoff <= self._parse_datetime(item["submitted_at"]) <= now
            ]
            ranged_terminal = [item for item in ranged if item["status"] in terminal_statuses]
            ranged_completed = [item for item in ranged_terminal if item["status"] == "completed"]
            ratings = [
                int(item["conclusion_score"]) for item in ranged
                if item.get("conclusion_score") is not None
            ]
            ranged_durations = [
                int(item["duration_seconds"]) for item in ranged_completed
                if item.get("duration_seconds") is not None
            ]
            periods = [cutoff + timedelta(days=index) for index in range(days)]
            buckets = [0 for _ in periods]
            for item in ranged:
                index = min(
                    days - 1,
                    int((self._parse_datetime(item["submitted_at"]) - cutoff).total_seconds() // 86400),
                )
                buckets[index] += 1
            submission_trends[str(days)] = [
                {"period": period.isoformat(), "count": count, "web_count": count}
                for period, count in zip(periods, buckets, strict=True)
            ]
            range_stats[str(days)] = {
                "days": days,
                "task_count": len(ranged),
                "web_tasks": len(ranged),
                "rejected_count": 0,
                "rating_count": len(ratings),
                "average_rating": round(sum(ratings) / len(ratings), 1) if ratings else None,
                "terminal_count": len(ranged_terminal),
                "completed_count": len(ranged_completed),
                "success_rate": (
                    round(len(ranged_completed) / len(ranged_terminal) * 100, 1)
                    if ranged_terminal else None
                ),
                "duration_count": len(ranged_durations),
                "average_duration_seconds": (
                    round(sum(ranged_durations) / len(ranged_durations))
                    if ranged_durations else None
                ),
            }
        scheduler = self.scheduler_state()
        return {
            "generated_at": now.isoformat(),
            "submissions_total": len(jobs),
            "records_total": len(jobs),
            "rejected_total": 0,
            "submissions_today": len(today_jobs),
            "unique_users": len({item["operator_open_id"] for item in jobs}),
            "unique_users_today": len({item["operator_open_id"] for item in today_jobs}),
            "active_workers": len(workers),
            "worker_limit": worker_limit,
            "success_rate": round(len(completed) / len(terminal) * 100, 1) if terminal else None,
            "average_duration_seconds": round(sum(durations) / len(durations)) if durations else None,
            "attention_count": len([item for item in terminal if item["status"] != "completed"]),
            "rejected_attention_count": 0,
            "scheduler_running": scheduler.get("running") is True,
            "range_stats": range_stats,
            "submission_trends": submission_trends,
            "hourly": [{"hour": hour.isoformat(), "count": hourly.get(hour, 0)} for hour in hours],
        }

    def users(self) -> list[dict[str, Any]]:
        grouped: dict[str, dict[str, Any]] = {}
        for session in self.sessions():
            user_id = session["operator_open_id"]
            record = grouped.setdefault(
                user_id,
                {
                    "operator_open_id": user_id,
                    "display_name": session.get("operator_display_name"),
                    "submissions": 0,
                    "last_active": session["submitted_at"],
                    "chat_ids": set(),
                },
            )
            record["submissions"] += 1
            record["chat_ids"].add(session["chat_id"])
            if session["submitted_at"] > record["last_active"]:
                record["last_active"] = session["submitted_at"]
            if not record.get("display_name") and session.get("operator_display_name"):
                record["display_name"] = session["operator_display_name"]
        result = []
        for record in grouped.values():
            chat_ids = record.pop("chat_ids")
            result.append(
                {
                    **record,
                    "chat_count": len(chat_ids),
                    "success_rate": None,
                    "average_duration_seconds": None,
                }
            )
        return sorted(result, key=lambda item: (-item["submissions"], item["operator_open_id"]))

    def codex_models(self) -> dict[str, Any]:
        fallback = [
            {"slug": slug, "display_name": slug, "description": ""}
            for slug in (
                "gpt-5.6-sol", "gpt-5.6-terra", "gpt-5.6-luna",
                "gpt-5.5", "gpt-5.4", "gpt-5.4-mini", "gpt-5.2",
            )
        ]
        try:
            completed = subprocess.run(
                [str(CODEX_BINARY), "debug", "models", "--bundled"],
                cwd=PROJECT_ROOT,
                capture_output=True,
                text=True,
                timeout=8,
                check=False,
            )
            payload = json.loads(completed.stdout) if completed.returncode == 0 else {}
            raw_models = payload.get("models") if isinstance(payload, dict) else None
            models = []
            for item in raw_models if isinstance(raw_models, list) else []:
                if not isinstance(item, dict):
                    continue
                slug = str(item.get("slug") or "").strip()
                visibility = str(item.get("visibility") or "list").lower()
                if not slug or visibility in {"hide", "hidden"}:
                    continue
                models.append(
                    {
                        "slug": slug,
                        "display_name": str(item.get("display_name") or slug),
                        "description": str(item.get("description") or "")[:500],
                        "reasoning_levels": item.get("supported_reasoning_levels") or [],
                        "priority": item.get("priority", 10000),
                    }
                )
            if models:
                models.sort(key=lambda item: (item["priority"], item["slug"]))
                return {"models": models, "source": "codex-bundled"}
        except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
            pass
        return {"models": fallback, "source": "fallback"}

    @staticmethod
    def _cron_store() -> CronStore:
        return CronStore(STATE_HOME)

    @staticmethod
    def _cron_job_view(job: dict[str, Any]) -> dict[str, Any]:
        schedule = job.get("schedule") if isinstance(job.get("schedule"), dict) else {}
        return {
            "id": str(job.get("id") or ""),
            "name": str(job.get("name") or ""),
            "prompt": str(job.get("prompt") or ""),
            "schedule": (
                job.get("schedule_display")
                or schedule.get("display")
                or schedule.get("expr")
                or ""
            ),
            "schedule_kind": schedule.get("kind"),
            "enabled": job.get("enabled", True) is True,
            "state": str(job.get("state") or "scheduled"),
            "created_at": job.get("created_at"),
            "next_run_at": job.get("next_run_at"),
            "last_run_at": job.get("last_run_at"),
            "last_status": job.get("last_status"),
            "last_error": job.get("last_error"),
            "last_delivery_error": job.get("last_delivery_error"),
            "deliver": str(job.get("deliver") or "local"),
            "repeat": job.get("repeat") or {"times": None, "completed": 0},
            "skills": list(job.get("skills") or []),
            "model": job.get("model"),
            "provider": job.get("provider"),
            "script": job.get("script"),
            "no_agent": job.get("no_agent") is True,
            "context_from": job.get("context_from"),
            "enabled_toolsets": job.get("enabled_toolsets"),
            "workdir": job.get("workdir"),
        }

    @staticmethod
    def _normalize_cron_payload(
        payload: dict[str, Any], *, creating: bool
    ) -> dict[str, Any]:
        allowed = {"name", "prompt", "schedule", "deliver"}
        unknown = sorted(set(payload) - allowed)
        if unknown:
            raise ValueError(f"不支持的定时任务字段：{', '.join(unknown)}")
        if creating and "schedule" not in payload:
            raise ValueError("必须填写调度表达式")
        if creating and "prompt" not in payload:
            raise ValueError("必须填写任务提示词")
        if not payload:
            raise ValueError("没有可更新的定时任务字段")

        limits = {"name": 200, "prompt": 50_000, "schedule": 200, "deliver": 500}
        normalized: dict[str, Any] = {}
        for key, value in payload.items():
            if not isinstance(value, str):
                raise ValueError(f"{key} 必须是字符串")
            text = value.strip()
            if len(text) > limits[key]:
                raise ValueError(f"{key} 长度超过限制")
            normalized[key] = text
        if not normalized.get("schedule") and (creating or "schedule" in normalized):
            raise ValueError("必须填写调度表达式")
        if not normalized.get("prompt") and (creating or "prompt" in normalized):
            raise ValueError("必须填写任务提示词")
        if creating:
            normalized.setdefault("name", "")
            normalized.setdefault("deliver", "local")
        return normalized

    def cron_jobs(self) -> list[dict[str, Any]]:
        jobs = self._cron_store().list_jobs(include_disabled=True)
        jobs.sort(key=lambda item: str(item.get("created_at") or ""), reverse=True)
        return [self._cron_job_view(job) for job in jobs]

    @staticmethod
    def _cron_output_sections(content: str) -> tuple[str, str]:
        prompt_marker = "## Prompt"
        response_marker = "## Response"
        prompt_start = content.find(prompt_marker)
        response_start = content.find(response_marker)
        prompt = ""
        response = ""
        if prompt_start >= 0:
            start = prompt_start + len(prompt_marker)
            end = response_start if response_start > start else len(content)
            prompt = content[start:end].strip()
        if response_start >= 0:
            response = content[response_start + len(response_marker):].strip()
        return prompt, response

    @staticmethod
    def _cron_run_time(run_id: str, content: str = "") -> str:
        match = re.search(r"^\*\*Run Time:\*\*\s*(.+)$", content, re.MULTILINE)
        if match:
            return match.group(1).strip()
        try:
            return datetime.strptime(run_id, "%Y-%m-%d_%H-%M-%S").isoformat()
        except ValueError:
            return run_id

    @staticmethod
    def _cron_status_view(status: Any) -> tuple[str, str]:
        normalized = str(status or "").strip().lower()
        if normalized in {"ok", "success", "completed"}:
            return "completed", "执行成功"
        if normalized in {"error", "failed", "failure", "crashed"}:
            return "failed", "执行失败"
        return "recorded", "结果已保存"

    def cron_job_runs(self, job_id: str) -> dict[str, Any]:
        job = self._cron_store().get_job(job_id)
        if not job:
            raise LookupError("定时任务不存在")

        output_dir = STATE_HOME / "cron" / "output" / job_id
        files = []
        try:
            files = sorted(
                (
                    path for path in output_dir.iterdir()
                    if path.is_file()
                    and re.fullmatch(r"\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}\.md", path.name)
                ),
                key=lambda path: path.name,
                reverse=True,
            )[:50]
        except FileNotFoundError:
            pass
        except OSError as exc:
            raise ValueError("定时任务执行历史不可读取") from exc

        runs: list[dict[str, Any]] = []
        latest_status, latest_label = self._cron_status_view(job.get("last_status"))
        last_run_at = job.get("last_run_at")
        try:
            expected_id = datetime.fromisoformat(
                str(last_run_at).replace("Z", "+00:00")
            ).strftime("%Y-%m-%d_%H-%M-%S") if last_run_at else ""
        except ValueError:
            expected_id = ""
        for index, path in enumerate(files):
            try:
                size = path.stat().st_size
                content = path.read_text(encoding="utf-8") if size <= 512 * 1024 else ""
            except OSError:
                continue
            _, response = self._cron_output_sections(content)
            status, status_label = (
                (latest_status, latest_label)
                if index == 0 and path.stem == expected_id
                else ("recorded", "结果已保存")
            )
            runs.append(
                {
                    "id": path.stem,
                    "ran_at": self._cron_run_time(path.stem, content),
                    "status": status,
                    "status_label": status_label,
                    "result_excerpt": response[:300],
                    "error": job.get("last_error") if index == 0 and status == "failed" else None,
                    "delivery_error": (
                        job.get("last_delivery_error") if index == 0 else None
                    ),
                    "has_output": True,
                    "size_bytes": size,
                }
            )

        if last_run_at and job.get("last_error"):
            if expected_id and all(run["id"] != expected_id for run in runs):
                runs.insert(
                    0,
                    {
                        "id": f"state-{expected_id}",
                        "ran_at": last_run_at,
                        "status": "failed",
                        "status_label": "执行失败",
                        "result_excerpt": "",
                        "error": job.get("last_error"),
                        "delivery_error": job.get("last_delivery_error"),
                        "has_output": False,
                        "size_bytes": 0,
                    },
                )
        return {"job": self._cron_job_view(job), "runs": runs}

    def cron_job_run_detail(self, job_id: str, run_id: str) -> dict[str, Any]:
        history = self.cron_job_runs(job_id)
        run = next((item for item in history["runs"] if item["id"] == run_id), None)
        if not run:
            raise LookupError("定时任务执行记录不存在")
        if not run["has_output"]:
            return {**run, "job": history["job"], "prompt": "", "result": "", "log": ""}
        if not re.fullmatch(r"\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}", run_id):
            raise LookupError("定时任务执行记录不存在")
        path = STATE_HOME / "cron" / "output" / job_id / f"{run_id}.md"
        try:
            if path.stat().st_size > 2 * 1024 * 1024:
                raise ValueError("执行日志超过 2 MB，无法在管理页面展示")
            content = path.read_text(encoding="utf-8")
        except FileNotFoundError:
            raise LookupError("定时任务执行记录不存在") from None
        except OSError:
            raise ValueError("定时任务执行日志不可读取") from None
        prompt, result = self._cron_output_sections(content)
        return {
            **run,
            "job": history["job"],
            "prompt": prompt,
            "result": result,
            "log": content,
        }

    def create_cron_job(self, payload: dict[str, Any]) -> dict[str, Any]:
        fields = self._normalize_cron_payload(payload, creating=True)
        job = self._cron_store().create(**fields)
        return self._cron_job_view(job)

    def update_cron_job(self, job_id: str, payload: dict[str, Any]) -> dict[str, Any]:
        fields = self._normalize_cron_payload(payload, creating=False)
        job = self._cron_store().update(job_id, **fields)
        return self._cron_job_view(job)

    def set_cron_job_state(self, job_id: str, action: str) -> dict[str, Any]:
        if action not in {"pause", "resume", "trigger"}:
            raise ValueError("不支持的定时任务操作")
        store = self._cron_store()
        job = {
            "pause": store.pause,
            "resume": store.resume,
            "trigger": store.trigger,
        }[action](job_id)
        return self._cron_job_view(job)

    def delete_cron_job(self, job_id: str) -> dict[str, Any]:
        self._cron_store().remove(job_id)
        return {"ok": True, "deleted": True, "id": job_id}

    def repository_status(self) -> dict[str, Any]:
        if not self._git_lock.acquire(blocking=False):
            return self._repository_status_error(
                "另一个版本管理操作正在执行", len(self.codex_workers())
            )
        try:
            return self._repository_status_unlocked()
        finally:
            self._git_lock.release()

    def _repository_status_unlocked(self) -> dict[str, Any]:
        workers = len(self.codex_workers())
        installable = not CASEAGENT_ROOT.exists() or (
            CASEAGENT_ROOT.is_dir() and not any(CASEAGENT_ROOT.iterdir())
        )
        unavailable = {
            "available": False,
            "path": CASEAGENT_ROOT.name,
            "source": CASEAGENT_REMOTE_URL,
            "workers": workers,
        }
        if not (CASEAGENT_ROOT / ".git").exists():
            clone_reason = (
                f"有 {workers} 个 CaseAgent Worker 正在运行"
                if workers
                else None if installable
                else "caseagent 目录非空，不能自动克隆"
            )
            return {
                **unavailable,
                "installable": installable,
                "message": "CaseAgent 尚未安装" if installable else "CaseAgent 目录不是 Git 仓库",
                "actions": {
                    "clone": {"allowed": clone_reason is None, "reason": clone_reason},
                    "fetch": {"allowed": False, "reason": "请先克隆 CaseAgent"},
                    "switch": {"allowed": False, "reason": "请先克隆 CaseAgent"},
                    "pull": {"allowed": False, "reason": "请先克隆 CaseAgent"},
                },
            }
        try:
            owner_matches = (
                CASEAGENT_ROOT.stat().st_uid == os.geteuid()
                and (CASEAGENT_ROOT / ".git").stat().st_uid == os.geteuid()
            )
        except OSError:
            owner_matches = False
        if not owner_matches:
            return self._repository_status_error(
                "CaseAgent 仓库所有者与管理服务用户不一致", workers
            )
        probe = self._run_git(["rev-parse", "--is-inside-work-tree"], check=False)
        if probe.returncode != 0 or probe.stdout.strip() != "true":
            return {**unavailable, "message": "CaseAgent Git 仓库不可读取"}

        branch_result = self._run_git(["branch", "--show-current"], check=False)
        if branch_result.returncode != 0:
            return self._repository_status_error("当前分支读取失败", workers)
        current_branch = branch_result.stdout.strip()
        commit_result = self._run_git(["rev-parse", "--short=12", "HEAD"], check=False)
        has_commit = commit_result.returncode == 0
        status_result = self._run_git(
            ["status", "--porcelain=v1", "--untracked-files=normal"], check=False
        )
        if status_result.returncode != 0:
            return self._repository_status_error("工作区状态读取失败", workers)
        status_lines = status_result.stdout.splitlines()
        changed = len(status_lines)
        untracked = sum(line.startswith("??") for line in status_lines)
        staged = sum(len(line) >= 2 and line[0] not in {" ", "?"} for line in status_lines)
        modified = sum(len(line) >= 2 and line[1] not in {" ", "?"} for line in status_lines)

        local_branches: list[dict[str, Any]] = []
        branches_result = self._run_git(
            [
                "for-each-ref",
                "--format=%(refname:short)%09%(objectname)%09%(upstream:short)",
                "refs/heads",
            ],
            check=False,
        )
        if branches_result.returncode != 0:
            return self._repository_status_error("本地分支读取失败", workers)
        for line in branches_result.stdout.splitlines():
            name, commit, upstream = (line.split("\t") + ["", ""])[:3]
            if name:
                local_branches.append(
                    {
                        "name": name,
                        "commit": commit or None,
                        "upstream": upstream or None,
                        "current": name == current_branch,
                    }
                )
        if current_branch and not any(branch["name"] == current_branch for branch in local_branches):
            local_branches.insert(
                0,
                {
                    "name": current_branch,
                    "commit": commit_result.stdout.strip() or None,
                    "upstream": None,
                    "current": True,
                },
            )

        remote_ref_result = self._run_git(
            [
                "for-each-ref",
                "--format=%(refname)%09%(refname:short)%09%(objectname)%09%(symref)",
                "refs/remotes",
            ],
            check=False,
        )
        if remote_ref_result.returncode != 0:
            return self._repository_status_error("远端分支读取失败", workers)
        remote_refs: list[dict[str, str]] = []
        for line in remote_ref_result.stdout.splitlines():
            ref, name, commit, symbolic = (line.split("\t") + ["", "", ""])[:4]
            if ref and name and commit and not symbolic:
                remote_refs.append({"ref": ref, "name": name, "commit": commit})
        remote_branches = [item["name"] for item in remote_refs]
        remotes_result = self._run_git(["remote"], check=False)
        if remotes_result.returncode != 0:
            return self._repository_status_error("Git 远端读取失败", workers)
        remotes = [name.strip() for name in remotes_result.stdout.splitlines() if name.strip()]
        origin_result = self._run_git(["remote", "get-url", "origin"], check=False)
        remote_valid = origin_result.returncode == 0 and origin_result.stdout.strip() == CASEAGENT_REMOTE_URL
        upstream_result = self._run_git(
            ["rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{upstream}"],
            check=False,
        )
        upstream = upstream_result.stdout.strip() if upstream_result.returncode == 0 else None
        ahead = behind = None
        if upstream:
            divergence = self._run_git(
                ["rev-list", "--left-right", "--count", "HEAD...@{upstream}"],
                check=False,
            )
            if divergence.returncode != 0:
                return self._repository_status_error("分支差异读取失败", workers)
            try:
                ahead, behind = [int(value) for value in divergence.stdout.split()[:2]]
            except (TypeError, ValueError):
                ahead = behind = None

        latest = None
        if has_commit:
            latest_result = self._run_git(
                ["log", "-1", "--format=%h%x09%s%x09%cI"], check=False
            )
            if latest_result.returncode != 0:
                return self._repository_status_error("最近提交读取失败", workers)
            parts = latest_result.stdout.strip().split("\t", 2)
            if len(parts) == 3:
                latest = {"commit": parts[0], "subject": parts[1], "committed_at": parts[2]}

        dirty = changed > 0
        local_names = {branch["name"] for branch in local_branches}
        switch_targets = [
            {"ref": f"refs/heads/{branch['name']}", "name": branch["name"], "kind": "local", "commit": branch["commit"]}
            for branch in local_branches
            if not branch["current"]
        ] + [
            {**item, "kind": "remote"}
            for item in remote_refs
            if item["name"].split("/", 1)[-1] not in local_names
        ]
        unavailable_switch = (
            "仓库尚无提交"
            if not has_commit
            else "没有其他可切换分支"
        )
        unavailable_pull = (
            "仓库尚无提交" if not has_commit
            else "origin 与受控 CaseAgent 仓库不一致" if not remote_valid
            else "当前分支未配置上游" if not upstream
            else "当前分支上游不是受控 origin 分支"
        )
        reasons = {
            "fetch": self._repository_action_reason(
                workers=workers,
                condition=remote_valid,
                unavailable="origin 与受控 CaseAgent 仓库不一致",
            ),
            "switch": self._repository_action_reason(
                workers=workers,
                condition=has_commit and bool(switch_targets),
                unavailable=unavailable_switch,
            ),
            "pull": self._repository_action_reason(
                workers=workers,
                condition=has_commit and bool(upstream) and remote_valid and upstream.startswith("origin/"),
                unavailable=unavailable_pull,
            ),
        }
        return {
            "available": True,
            "path": CASEAGENT_ROOT.name,
            "source": CASEAGENT_REMOTE_URL,
            "branch": current_branch or None,
            "commit": commit_result.stdout.strip() if has_commit else None,
            "has_commit": has_commit,
            "dirty": dirty,
            "changes": {
                "total": changed,
                "staged": staged,
                "modified": modified,
                "untracked": untracked,
            },
            "workers": workers,
            "remotes": remotes,
            "upstream": upstream,
            "ahead": ahead,
            "behind": behind,
            "latest": latest,
            "branches": local_branches,
            "remote_branches": remote_branches,
            "remote_valid": remote_valid,
            "switch_targets": switch_targets,
            "actions": {
                action: {"allowed": reason is None, "reason": reason}
                for action, reason in reasons.items()
            },
        }

    def repository_action(self, payload: dict[str, Any]) -> dict[str, Any]:
        action = str(payload.get("action") or "").strip()
        if action not in {"clone", "fetch", "switch", "pull"}:
            raise ValueError("不支持的 Git 操作")
        allowed_fields = {"action", "ref", "commit"} if action == "switch" else {"action"}
        if set(payload) - allowed_fields:
            raise ValueError("Git 操作包含未知参数")
        if not self._git_lock.acquire(blocking=False):
            raise ConfigConflictError("另一个版本管理操作正在执行")
        try:
            status = self._repository_status_unlocked()
            if action == "clone":
                clone_state = (status.get("actions") or {}).get("clone") or {}
                if not clone_state.get("allowed"):
                    raise ConfigConflictError(str(clone_state.get("reason") or "当前不能克隆 CaseAgent"))
                self._run_git_clone()
                return {
                    "ok": True,
                    "operation": action,
                    "message": "CaseAgent 已从受控仓库克隆",
                    "command": f"git clone {CASEAGENT_REMOTE_URL} caseagent",
                    "repository": self._repository_status_unlocked(),
                }
            if not status.get("available"):
                raise ConfigConflictError(str(status.get("message") or "Git 仓库不可用"))
            action_state = (status.get("actions") or {}).get(action) or {}
            if not action_state.get("allowed"):
                raise ConfigConflictError(str(action_state.get("reason") or "当前不能执行此操作"))
            if action == "fetch":
                self._run_git(["fetch", "--prune", "origin"], timeout=60)
                message = "远端分支信息已刷新"
                command = "git fetch --prune origin"
            elif action == "pull":
                upstream = str(status.get("upstream") or "")
                if not upstream.startswith("origin/"):
                    raise ConfigConflictError("当前分支上游不是受控 origin 分支")
                if self.codex_workers():
                    raise ConfigConflictError("CaseAgent Worker 已启动，未更新工作区")
                remote_branch = upstream.removeprefix("origin/")
                self._run_git(
                    ["fetch", "--prune", "origin"],
                    timeout=90,
                )
                self._run_git(["reset", "--hard", upstream, "--"], timeout=30)
                self._run_git(["clean", "-fd", "--"], timeout=30)
                message = f"当前分支已强制同步到 origin/{remote_branch} 最新版本"
                command = (
                    "git fetch --prune origin && "
                    f"git reset --hard {upstream} && git clean -fd"
                )
            else:
                target_ref = str(payload.get("ref") or "").strip()
                expected_commit = str(payload.get("commit") or "").strip()
                targets = {
                    item["ref"]: item for item in status.get("switch_targets") or []
                }
                target = targets.get(target_ref)
                if not target or not expected_commit or target.get("commit") != expected_commit:
                    raise ValueError("目标分支不存在、已更新或不可切换")
                resolved = self._run_git(["rev-parse", f"{target_ref}^{{commit}}"], check=False)
                if resolved.returncode != 0 or resolved.stdout.strip() != expected_commit:
                    raise ConfigConflictError("目标分支在确认后发生变化，请刷新状态")
                branch = target["name"]
                arguments = ["switch", "--no-overwrite-ignore", "--no-guess", "--", branch]
                if target["kind"] == "remote":
                    local_branch = branch.split("/", 1)[-1]
                    valid_name = self._run_git(["check-ref-format", "--branch", local_branch], check=False)
                    if valid_name.returncode != 0:
                        raise ValueError("远端分支无法映射为安全的本地分支名")
                    arguments = ["switch", "--no-overwrite-ignore", "--track", "-c", local_branch, "--", branch]
                self._run_git(arguments, timeout=30)
                switched_branch = branch if target["kind"] == "local" else local_branch
                message = f"已切换到 {switched_branch}"
                if status.get("dirty"):
                    message += f"，并保留 {status['changes']['total']} 项本地修改"
                command = f"git switch {branch}"
            return {
                "ok": True,
                "operation": action,
                "message": message,
                "command": command,
                "repository": self._repository_status_unlocked(),
            }
        finally:
            self._git_lock.release()

    def _repository_status_error(self, message: str, workers: int) -> dict[str, Any]:
        return {
            "available": False,
            "path": CASEAGENT_ROOT.name,
            "source": CASEAGENT_REMOTE_URL,
            "workers": workers,
            "message": message,
            "actions": {
                action: {"allowed": False, "reason": message}
                for action in ("clone", "fetch", "switch", "pull")
            },
        }

    @staticmethod
    def _repository_action_reason(
        *, workers: int, condition: bool, unavailable: str
    ) -> str | None:
        if workers:
            return f"有 {workers} 个 CaseAgent Worker 正在运行"
        return None if condition else unavailable

    @staticmethod
    def _run_git(
        arguments: list[str], *, timeout: int = 10, check: bool = True
    ) -> subprocess.CompletedProcess[str]:
        environment = AdminData._git_environment()
        try:
            completed = subprocess.run(
                [
                    "git",
                    "-c", f"safe.directory={CASEAGENT_ROOT}",
                    "-c", "core.hooksPath=/dev/null",
                    "-c", "core.fsmonitor=false",
                    *arguments,
                ],
                cwd=CASEAGENT_ROOT,
                capture_output=True,
                text=True,
                timeout=timeout,
                check=False,
                env=environment,
            )
        except (OSError, subprocess.SubprocessError) as exc:
            if check:
                raise ConfigConflictError("Git 命令无法执行") from exc
            return subprocess.CompletedProcess(arguments, 1, "", "")
        if check and completed.returncode != 0:
            raise ConfigConflictError(f"Git 操作失败（退出码 {completed.returncode}）")
        return completed

    @staticmethod
    def _run_git_clone() -> None:
        CASEAGENT_ROOT.parent.mkdir(parents=True, exist_ok=True)
        try:
            completed = subprocess.run(
                [
                    "git", "-c", "core.hooksPath=/dev/null", "clone",
                    "--origin", "origin", "--", CASEAGENT_REMOTE_URL, CASEAGENT_ROOT.name,
                ],
                cwd=CASEAGENT_ROOT.parent,
                capture_output=True,
                text=True,
                timeout=120,
                check=False,
                env=AdminData._git_environment(),
            )
        except (OSError, subprocess.SubprocessError) as exc:
            raise ConfigConflictError("CaseAgent 克隆命令无法执行") from exc
        if completed.returncode != 0:
            raise ConfigConflictError(f"CaseAgent 克隆失败（退出码 {completed.returncode}）")

    @staticmethod
    def _git_environment() -> dict[str, str]:
        environment = os.environ.copy()
        for name in (
            "GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR",
            "GIT_OBJECT_DIRECTORY", "GIT_ALTERNATE_OBJECT_DIRECTORIES",
            "GIT_CONFIG", "GIT_CONFIG_GLOBAL", "GIT_CONFIG_SYSTEM",
            "GIT_ASKPASS", "SSH_ASKPASS",
        ):
            environment.pop(name, None)
        environment["GIT_TERMINAL_PROMPT"] = "0"
        environment["GIT_CONFIG_NOSYSTEM"] = "1"
        environment["GIT_CONFIG_GLOBAL"] = "/dev/null"
        environment["GIT_SSH_COMMAND"] = "ssh -o BatchMode=yes"
        environment["LC_ALL"] = "C.UTF-8"
        return environment

    def codex_workers(self) -> list[dict[str, Any]]:
        workers: list[dict[str, Any]] = []
        proc = Path("/proc")
        for entry in proc.iterdir():
            if not entry.name.isdigit():
                continue
            try:
                argv = [
                    part.decode("utf-8", errors="replace")
                    for part in (entry / "cmdline").read_bytes().split(b"\0")
                    if part
                ]
                if not argv:
                    continue
                joined = " ".join(argv)
                if CODEX_PATH_FRAGMENT not in joined or "exec" not in argv:
                    continue
                stat = (entry / "stat").read_text(encoding="utf-8").split()
                parent_pid = int(stat[3])
                started_ticks = int(stat[21])
                ticks = os.sysconf(os.sysconf_names["SC_CLK_TCK"])
                uptime = float(Path("/proc/uptime").read_text().split()[0])
                age_seconds = max(0, uptime - (started_ticks / ticks))
                workers.append(
                    {
                        "pid": int(entry.name),
                        "parent_pid": parent_pid,
                        "age_seconds": round(age_seconds),
                        "model": self._argument_after(argv, "--model"),
                        "cwd": self._argument_after(argv, "--cd"),
                    }
                )
            except (OSError, ValueError, IndexError):
                continue
        worker_pids = {item["pid"] for item in workers}
        roots = [item for item in workers if item["parent_pid"] not in worker_pids]
        for item in roots:
            item.pop("parent_pid", None)
        return sorted(roots, key=lambda item: item["pid"])

    @staticmethod
    def scheduler_state() -> dict[str, Any]:
        try:
            payload = json.loads(SCHEDULER_STATE_PATH.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return {"running": False, "status": "stopped", "running_jobs": []}
        if not isinstance(payload, dict):
            return {"running": False, "status": "unknown", "running_jobs": []}
        pid = payload.get("pid")
        try:
            heartbeat = AdminData._parse_datetime(
                str(payload.get("heartbeat_at") or "")
            )
        except ValueError:
            heartbeat = datetime.min.replace(tzinfo=timezone.utc)
        try:
            poll_seconds = max(1.0, float(payload.get("poll_seconds") or 10))
        except (TypeError, ValueError):
            poll_seconds = 10
        fresh = (
            datetime.now(timezone.utc) - heartbeat
        ).total_seconds() < max(60, poll_seconds * 2 + 10)
        alive = False
        if isinstance(pid, int) and pid > 1:
            try:
                os.kill(pid, 0)
                alive = True
            except OSError:
                pass
        return {
            **payload,
            "running": bool(alive and fresh and payload.get("status") == "running"),
        }

    def health(self) -> dict[str, Any]:
        sessions = self.sessions()
        scheduler = self.scheduler_state()
        config = self.config()
        try:
            history_size = WEB_HISTORY_PATH.stat().st_size
        except OSError:
            history_size = None
        try:
            log_size = SCHEDULER_LOG_PATH.stat().st_size
        except OSError:
            log_size = None
        return {
            "scheduler": scheduler,
            "workers": self.codex_workers(),
            "history": {
                "available": WEB_HISTORY_PATH.is_file(),
                "path": str(WEB_HISTORY_PATH),
                "records": len(sessions),
                "size_bytes": history_size,
            },
            "logs": {
                "available": SCHEDULER_LOG_PATH.is_file(),
                "size_bytes": log_size,
            },
            "codex": {
                "available": os.access(CODEX_BINARY, os.X_OK),
                "model": (config.get("model") or {}).get("default"),
            },
        }

    def logs(self, limit: int = 100) -> list[dict[str, str]]:
        try:
            with SCHEDULER_LOG_PATH.open("rb") as file:
                size = file.seek(0, os.SEEK_END)
                start = max(0, size - 512 * 1024)
                file.seek(start)
                content = file.read()
        except OSError:
            return []
        lines = content.decode("utf-8", errors="replace").splitlines()
        if start and lines:
            lines = lines[1:]
        events: list[dict[str, str]] = []
        for line in lines[-max(limit * 4, 200) :]:
            match = LOG_PATTERN.match(line)
            if not match:
                continue
            record = match.groupdict()
            events.append(
                {
                    "timestamp": record["timestamp"],
                    "level": record["level"],
                    "logger": record["logger"],
                    "message": record["message"],
                }
            )
        return events[-limit:][::-1]

    def config(self) -> dict[str, Any]:
        config, revision = self._read_config()
        result = self._config_view(config, revision)
        result["_restart_required"] = self._config_restart_required()
        return result

    def _read_config(self) -> tuple[dict[str, Any], str]:
        try:
            content = CONFIG_PATH.read_bytes()
            payload = yaml.safe_load(content)
        except (OSError, yaml.YAMLError):
            raise ValueError("当前运行配置不可用") from None
        if not isinstance(payload, dict):
            raise ValueError("当前运行配置格式无效")
        revision = hashlib.sha256(content).hexdigest()
        return payload, revision

    @staticmethod
    def _config_view(config: dict[str, Any], revision: str) -> dict[str, Any]:
        model = config.get("model") if isinstance(config.get("model"), dict) else {}
        runtime = config.get("runtime") if isinstance(config.get("runtime"), dict) else {}
        return {
            "_revision": revision,
            "model": {
                "default": model.get("default", "gpt-5.6-terra"),
                "reasoning_effort": model.get("reasoning_effort", "medium"),
            },
            "runtime": {
                "enabled": runtime.get("enabled", True),
                "max_concurrent": runtime.get("max_concurrent", 4),
                "timeout_seconds": runtime.get("timeout_seconds", 900),
            },
        }

    @staticmethod
    def _configured_worker_limit(config: dict[str, Any]) -> int:
        runtime = config.get("runtime") if isinstance(config.get("runtime"), dict) else {}
        value = runtime.get("max_concurrent", 4)
        return value if isinstance(value, int) and not isinstance(value, bool) and 1 <= value <= 16 else 4

    @staticmethod
    def _config_restart_required() -> bool:
        return False

    def update_config(
        self, changes: dict[str, Any], *, expected_revision: str | None = None
    ) -> dict[str, Any]:
        allowed = {"model", "reasoning_effort", "enabled", "max_concurrent", "timeout_seconds"}
        unknown = set(changes) - allowed
        if unknown:
            raise ValueError(f"不支持的配置项：{', '.join(sorted(unknown))}")
        if not changes:
            raise ValueError("配置更改不能为空")
        with self._config_lock:
            config, revision = self._read_config()
            if expected_revision and expected_revision != revision:
                raise ConfigConflictError("配置已被其他进程更新，请刷新后重试")
            self._apply_config_changes(config, changes)
            self._write_config(config)
            updated, updated_revision = self._read_config()
        result = self._config_view(updated, updated_revision)
        result["_restart_required"] = False
        return result

    @staticmethod
    def _mapping(config: dict[str, Any], name: str) -> dict[str, Any]:
        value = config.get(name)
        if value is None:
            value = {}
            config[name] = value
        if not isinstance(value, dict):
            raise ValueError(f"配置段 {name} 格式无效")
        return value

    def _apply_config_changes(
        self, config: dict[str, Any], changes: dict[str, Any]
    ) -> None:
        model_config = self._mapping(config, "model")
        if "model" in changes:
            model = changes["model"]
            if not isinstance(model, str) or not model.strip() or len(model) > 100:
                raise ValueError("模型配置无效")
            model_config["default"] = model.strip()
        if "reasoning_effort" in changes:
            effort = changes["reasoning_effort"]
            if effort not in {"minimal", "low", "medium", "high", "xhigh"}:
                raise ValueError("reasoning_effort 配置无效")
            model_config["reasoning_effort"] = effort
        runtime = self._mapping(config, "runtime")
        if "enabled" in changes:
            if not isinstance(changes["enabled"], bool):
                raise ValueError("enabled 必须是布尔值")
            runtime["enabled"] = changes["enabled"]
        numeric = {"max_concurrent": (1, 16), "timeout_seconds": (60, 7200)}
        for name, (minimum, maximum) in numeric.items():
            if name not in changes:
                continue
            value = changes[name]
            if isinstance(value, bool) or not isinstance(value, int) or not minimum <= value <= maximum:
                raise ValueError(f"{name} 必须在 {minimum} 到 {maximum} 之间")
            runtime[name] = value

    @staticmethod
    def _write_config(config: dict[str, Any]) -> None:
        mode = CONFIG_PATH.stat().st_mode & 0o777
        handle, temporary_name = tempfile.mkstemp(
            prefix=".config-", suffix=".yaml", dir=CONFIG_PATH.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                yaml.safe_dump(config, file, allow_unicode=True, sort_keys=False)
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary_name, mode)
            os.replace(temporary_name, CONFIG_PATH)
            directory = os.open(CONFIG_PATH.parent, os.O_RDONLY | os.O_DIRECTORY)
            try:
                os.fsync(directory)
            finally:
                os.close(directory)
        except BaseException:
            try:
                os.unlink(temporary_name)
            except OSError:
                pass
            raise

    @staticmethod
    def _parse_datetime(value: str) -> datetime:
        return datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone(timezone.utc)

    @staticmethod
    def _argument_after(argv: list[str], name: str) -> str | None:
        try:
            return argv[argv.index(name) + 1]
        except (ValueError, IndexError):
            return None


class AdminHandler(SimpleHTTPRequestHandler):
    data = AdminData()
    auth = AdminAuth()
    sessions = AdminSessions()
    _login_attempts: dict[str, list[float]] = {}
    _login_lock = threading.Lock()

    def __init__(self, *args: Any, **kwargs: Any) -> None:
        super().__init__(*args, directory=str(ADMIN_ROOT), **kwargs)

    def do_HEAD(self) -> None:  # noqa: N802
        path = urlparse(self.path).path
        if path not in {"/login.html", "/login.js", "/styles.css", "/favicon.svg"}:
            if not self._require_auth():
                return
        if path not in {
            "/", "/index.html", "/app.js", "/login.html", "/login.js", "/styles.css", "/favicon.svg"
        }:
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        super().do_HEAD()

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path
        if path in {"/login.html", "/login.js", "/styles.css", "/favicon.svg"}:
            if path == "/login.html" and self._current_session():
                self._send_redirect("/")
                return
            super().do_GET()
            return
        if path == "/api/auth/session":
            session = self._require_auth()
            if session:
                self._send_json(
                    {"username": session["username"], "csrf": session["csrf"]}
                )
            return
        if not self._require_auth():
            return
        routes = {
            "/api/overview": self.data.overview,
            "/api/sessions": self.data.sessions,
            "/api/users": self.data.users,
            "/api/health": self.data.health,
            "/api/logs": self.data.logs,
            "/api/config": self.data.config,
            "/api/codex/models": self.data.codex_models,
            "/api/repository": self.data.repository_status,
            "/api/cron/jobs": self.data.cron_jobs,
        }
        cron_run_detail_match = re.fullmatch(
            r"/api/cron/jobs/([^/]+)/runs/([^/]+)", path
        )
        if cron_run_detail_match:
            try:
                payload = self.data.cron_job_run_detail(
                    unquote(cron_run_detail_match.group(1)),
                    unquote(cron_run_detail_match.group(2)),
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json(
                    {"error": str(exc)}, status=HTTPStatus.SERVICE_UNAVAILABLE
                )
                return
            self._send_json(payload)
            return
        cron_runs_match = re.fullmatch(r"/api/cron/jobs/([^/]+)/runs", path)
        if cron_runs_match:
            try:
                payload = self.data.cron_job_runs(
                    unquote(cron_runs_match.group(1))
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json(
                    {"error": str(exc)}, status=HTTPStatus.SERVICE_UNAVAILABLE
                )
                return
            self._send_json(payload)
            return
        if path == "/api/web/users":
            query = parse_qs(parsed.query)
            try:
                payload = self.data.web_users(
                    status=query.get("status", [None])[0]
                )
            except (ValueError, sqlite3.Error) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(payload)
            return
        web_user_detail_match = re.fullmatch(r"/api/web/users/([^/]+)", path)
        if web_user_detail_match:
            try:
                payload = self.data.web_user_detail(
                    unquote(web_user_detail_match.group(1))
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(payload)
            return
        if path == "/api/web/cases":
            query = parse_qs(parsed.query)
            try:
                payload = self.data.web_cases(
                    archived=query.get("archived", ["exclude"])[0],
                    status=query.get("status", [None])[0],
                    search=query.get("search", [""])[0],
                    owner=query.get("owner", [None])[0],
                    rating=query.get("rating", [None])[0],
                    rating_operator=query.get("rating_operator", ["eq"])[0],
                    limit=int(query.get("limit", ["50"])[0]),
                    offset=int(query.get("offset", ["0"])[0]),
                )
            except (ValueError, TypeError, sqlite3.Error) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(payload)
            return
        web_event_match = re.fullmatch(
            r"/api/web/cases/(web-[a-f0-9]{16})/events", path
        )
        if web_event_match:
            query = parse_qs(parsed.query)
            try:
                payload = self.data.web_case_events(
                    web_event_match.group(1),
                    limit=int(query.get("limit", ["1000"])[0]),
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(payload)
            return
        web_export_match = re.fullmatch(
            r"/api/web/cases/(web-[a-f0-9]{16})/export", path
        )
        if web_export_match:
            try:
                payload = self.data.web_case_export(web_export_match.group(1))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(payload)
            return
        web_case_match = re.fullmatch(r"/api/web/cases/(web-[a-f0-9]{16})", path)
        if web_case_match:
            try:
                payload = self.data.web_case_detail(web_case_match.group(1))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(payload)
            return
        if path in routes:
            try:
                payload = routes[path]()
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.SERVICE_UNAVAILABLE)
                return
            except Exception:
                self.log_error("Unhandled admin API error")
                self._send_json(
                    {"error": "管理服务读取失败"}, status=HTTPStatus.INTERNAL_SERVER_ERROR
                )
                return
            headers = {"ETag": f'"{payload["_revision"]}"'} if path == "/api/config" else None
            self._send_json(payload, headers=headers)
            return
        if path.startswith("/api/"):
            self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)
            return
        if path not in {"/", "/index.html", "/app.js", "/favicon.svg"}:
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        super().do_GET()

    def do_PUT(self) -> None:  # noqa: N802
        if not self._require_auth(write=True):
            return
        path = urlparse(self.path).path
        cron_match = re.fullmatch(r"/api/cron/jobs/([^/]+)", path)
        if cron_match:
            try:
                result = self.data.update_cron_job(
                    unquote(cron_match.group(1)), self._read_json_body()
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except (ValueError, json.JSONDecodeError, UnicodeDecodeError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        if path != "/api/config":
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length < 1 or length > 64 * 1024:
                raise ValueError("请求体大小无效")
            payload = json.loads(self.rfile.read(length))
            if not isinstance(payload, dict):
                raise ValueError("配置请求必须是对象")
            expected_revision = self.headers.get("If-Match", "").strip().strip('"') or None
            config = self.data.update_config(payload, expected_revision=expected_revision)
        except ConfigConflictError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
            return
        except (ValueError, json.JSONDecodeError, UnicodeDecodeError) as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
            return
        except (OSError, yaml.YAMLError):
            self._send_json(
                {"error": "配置写入失败"}, status=HTTPStatus.INTERNAL_SERVER_ERROR
            )
            return
        self._send_json(
            {
                "config": config,
                "restart_required": bool(config.get("_restart_required")),
            }
        )

    def do_POST(self) -> None:  # noqa: N802
        path = urlparse(self.path).path
        if path == "/api/auth/login":
            self._handle_login()
            return
        if path == "/api/auth/logout":
            session = self._require_auth(write=True)
            if not session:
                return
            self.sessions.delete(self._session_token())
            self._send_json(
                {"ok": True},
                headers={"Set-Cookie": self._expired_session_cookie()},
            )
            return
        if not self._require_auth(write=True):
            return
        web_cancel_match = re.fullmatch(
            r"/api/web/cases/(web-[a-f0-9]{16})/cancel", path
        )
        if web_cancel_match:
            try:
                result = self.data.cancel_web_case(web_cancel_match.group(1))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(result, status=HTTPStatus.ACCEPTED)
            return
        if path == "/api/cron/jobs":
            try:
                result = self.data.create_cron_job(self._read_json_body())
            except (ValueError, json.JSONDecodeError, UnicodeDecodeError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result, status=HTTPStatus.CREATED)
            return
        cron_match = re.fullmatch(r"/api/cron/jobs/([^/]+)/(pause|resume|trigger)", path)
        if cron_match:
            try:
                result = self.data.set_cron_job_state(
                    unquote(cron_match.group(1)), cron_match.group(2)
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        if path == "/api/repository/actions":
            try:
                result = self.data.repository_action(self._read_json_body())
            except ConfigConflictError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)

    def do_PATCH(self) -> None:  # noqa: N802
        if not self._require_auth(write=True):
            return
        path = urlparse(self.path).path
        web_user_match = re.fullmatch(r"/api/web/users/([^/]+)", path)
        if web_user_match:
            try:
                result = self.data.review_web_user(
                    unquote(web_user_match.group(1)), self._read_json_body()
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        web_match = re.fullmatch(r"/api/web/cases/(web-[a-f0-9]{16})", path)
        if web_match:
            try:
                payload = self._read_json_body()
                if set(payload) != {"archived"}:
                    raise ValueError("仅支持 archived 配置")
                result = self.data.set_web_case_archived(
                    web_match.group(1), payload["archived"]
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except WebCaseConflictError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)

    def do_DELETE(self) -> None:  # noqa: N802
        if not self._require_auth(write=True):
            return
        path = urlparse(self.path).path
        web_match = re.fullmatch(r"/api/web/cases/(web-[a-f0-9]{16})", path)
        if web_match:
            try:
                payload = self._read_json_body()
                result = self.data.delete_web_case(
                    web_match.group(1), str(payload.get("confirm_id") or "")
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except WebCaseConflictError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        cron_match = re.fullmatch(r"/api/cron/jobs/([^/]+)", path)
        if cron_match:
            try:
                result = self.data.delete_cron_job(unquote(cron_match.group(1)))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)

    def _read_json_body(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0"))
        if length < 1 or length > 64 * 1024:
            raise ValueError("请求体大小无效")
        payload = json.loads(self.rfile.read(length))
        if not isinstance(payload, dict):
            raise ValueError("请求体必须是对象")
        return payload

    def _handle_login(self) -> None:
        address = self.client_address[0]
        if self._login_rate_limited(address):
            self._send_json(
                {"error": "登录失败次数过多，请 5 分钟后重试"},
                status=HTTPStatus.TOO_MANY_REQUESTS,
            )
            return
        try:
            payload = self._read_json_body()
            username = str(payload.get("username") or "")
            password = str(payload.get("password") or "")
            if len(username) > 80 or len(password) > 512:
                raise ValueError("登录信息无效")
            valid = self.auth.verify(username, password)
        except (ValueError, OSError):
            valid = False
        if not valid:
            self._record_login_failure(address)
            time.sleep(0.25)
            self._send_json(
                {"error": "用户名或密码错误"}, status=HTTPStatus.UNAUTHORIZED
            )
            return
        self._clear_login_failures(address)
        token, session = self.sessions.create("admin")
        self._send_json(
            {"username": "admin", "csrf": session["csrf"]},
            headers={"Set-Cookie": self._session_cookie(token)},
        )

    def _current_session(self) -> dict[str, Any] | None:
        return self.sessions.get(self._session_token())

    def _require_auth(self, *, write: bool = False) -> dict[str, Any] | None:
        session = self._current_session()
        if not session:
            if urlparse(self.path).path.startswith("/api/"):
                self._send_json(
                    {"error": "请先登录"}, status=HTTPStatus.UNAUTHORIZED
                )
            else:
                self._send_redirect("/login.html")
            return None
        if write:
            supplied = self.headers.get("X-CSRF-Token", "")
            if not supplied or not hmac.compare_digest(supplied, session["csrf"]):
                self._send_json(
                    {"error": "CSRF 校验失败"}, status=HTTPStatus.FORBIDDEN
                )
                return None
        return session

    def _session_token(self) -> str | None:
        cookie = SimpleCookie()
        try:
            cookie.load(self.headers.get("Cookie", ""))
        except Exception:
            return None
        morsel = cookie.get(SESSION_COOKIE)
        return morsel.value if morsel else None

    @staticmethod
    def _session_cookie(token: str) -> str:
        return (
            f"{SESSION_COOKIE}={token}; Path=/; HttpOnly; SameSite=Strict; "
            f"Max-Age={SESSION_TTL_SECONDS}"
        )

    @staticmethod
    def _expired_session_cookie() -> str:
        return f"{SESSION_COOKIE}=; Path=/; HttpOnly; SameSite=Strict; Max-Age=0"

    def _send_redirect(self, location: str) -> None:
        self.send_response(HTTPStatus.SEE_OTHER)
        self.send_header("Location", location)
        self.send_header("Content-Length", "0")
        self.end_headers()

    @classmethod
    def _login_rate_limited(cls, address: str) -> bool:
        with cls._login_lock:
            now = time.time()
            attempts = [stamp for stamp in cls._login_attempts.get(address, []) if now - stamp < 300]
            cls._login_attempts[address] = attempts
            return len(attempts) >= 5

    @classmethod
    def _record_login_failure(cls, address: str) -> None:
        with cls._login_lock:
            cls._login_attempts.setdefault(address, []).append(time.time())

    @classmethod
    def _clear_login_failures(cls, address: str) -> None:
        with cls._login_lock:
            cls._login_attempts.pop(address, None)

    def end_headers(self) -> None:
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Security-Policy", "default-src 'self'; style-src 'self'; script-src 'self'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-Frame-Options", "DENY")
        super().end_headers()

    def _send_json(
        self,
        payload: Any,
        status: HTTPStatus = HTTPStatus.OK,
        headers: dict[str, str] | None = None,
    ) -> None:
        body = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        for name, value in (headers or {}).items():
            self.send_header(name, value)
        self.end_headers()
        self.wfile.write(body)


def main() -> None:
    parser = argparse.ArgumentParser(description="CaseAgent internal admin server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=43867)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), AdminHandler)
    print(f"CaseAgent admin listening on http://{args.host}:{args.port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
