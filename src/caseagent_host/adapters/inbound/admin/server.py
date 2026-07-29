from __future__ import annotations

import argparse
import contextlib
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
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, unquote, urlparse
from urllib.request import Request, urlopen

import yaml
from codex_cli_bin import bundled_codex_path

from caseagent_host.casework.identity import FeishuContactLookup, HermesIdentityDirectory
from caseagent_host.casework.runtime_config import FEISHU_MAX_CONCURRENT
from caseagent_host.casework.web_history import WebCaseConflictError, WebCaseHistory
from caseagent_host.casework.web_users import WebUserStore
from gateway.status import get_running_pid


PROJECT_ROOT = Path(__file__).resolve().parents[5]
CASEAGENT_ROOT = PROJECT_ROOT
CASEAGENT_REMOTE_URL = "ssh://git@172.18.254.56:221/haidilao-algo/agent/caseagent.git"
ADMIN_ROOT = PROJECT_ROOT / "apps" / "admin" / "static"
HERMES_HOME = Path(
    os.environ.get(
        "HERMES_HOME", PROJECT_ROOT / ".local" / "state" / "hermes-home"
    )
)
HISTORY_PATH = HERMES_HOME / "caseagent" / "submissions.sqlite3"
CONFIG_PATH = HERMES_HOME / "config.yaml"
GATEWAY_STATE_PATH = HERMES_HOME / "gateway_state.json"
GATEWAY_LOG_PATH = HERMES_HOME / "logs" / "gateway.log"
GATEWAY_PID_PATH = HERMES_HOME / "gateway.pid"
HERMES_STATE_PATH = HERMES_HOME / "state.db"
ENV_PATH = HERMES_HOME / ".env"
HERMES_AUTH_PATH = HERMES_HOME / "auth.json"
CODEX_AUTH_PATH = Path.home() / ".codex" / "auth.json"
FEISHU_BOTS_PATH = HERMES_HOME / "caseagent" / "feishu_bots.json"
ADMIN_AUTH_PATH = HERMES_HOME / "caseagent" / "admin_auth.json"
GATEWAY_ALERT_STATE_PATH = HERMES_HOME / "caseagent" / "gateway_alert_state.json"
GATEWAY_ALERT_RULES_PATH = HERMES_HOME / "caseagent" / "gateway_alert_rules.json"
WEB_HISTORY_PATH = HERMES_HOME / "caseagent" / "web_cases.sqlite3"
WEB_USERS_PATH = HERMES_HOME / "caseagent" / "web_users.sqlite3"
CODEX_BINARY = bundled_codex_path()
HERMES_BINARY = PROJECT_ROOT / ".local" / "venvs" / "runtime" / "bin" / "hermes"
SESSION_COOKIE = "caseagent_admin_session"
SESSION_TTL_SECONDS = 8 * 60 * 60
CODEX_PATH_FRAGMENT = str(CODEX_BINARY)
GATEWAY_ALERT_THRESHOLD_SECONDS = 30 * 60
GATEWAY_ALERT_POLL_SECONDS = 60
GATEWAY_ALERT_WEBHOOK = os.environ.get(
    "CASEAGENT_GATEWAY_ALERT_WEBHOOK",
    "",
).strip()

LOG_PATTERN = re.compile(
    r"^(?P<timestamp>\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2},\d+) "
    r"(?P<level>DEBUG|INFO|WARNING|ERROR|CRITICAL) "
    r"(?P<logger>[^:]+): (?P<message>.*)$"
)


class ConfigConflictError(ValueError):
    pass


class GatewayOperationConflict(RuntimeError):
    pass


def _gateway_running_pid() -> int | None:
    return get_running_pid(GATEWAY_PID_PATH, cleanup_stale=False)


class GatewayLifecycle:
    def __init__(self, *, timeout_seconds: float = 120.0, poll_seconds: float = 0.25) -> None:
        self.timeout_seconds = timeout_seconds
        self.poll_seconds = poll_seconds
        self._lock = threading.Lock()
        self._operation: dict[str, Any] | None = None

    def start(self, action: str) -> dict[str, Any]:
        if action not in {"stop", "restart"}:
            raise ValueError("不支持的 Gateway 操作")
        if not os.access(HERMES_BINARY, os.X_OK):
            raise OSError("Hermes CLI 不可执行")

        with self._lock:
            if self._operation and self._operation["state"] == "running":
                raise GatewayOperationConflict("已有 Gateway 操作正在执行")
            try:
                old_pid = _gateway_running_pid()
            except OSError:
                raise OSError(
                    "Gateway 状态不可读取，请检查管理服务运行用户和 HERMES_HOME 权限"
                ) from None
            if action == "stop" and old_pid is None:
                raise ValueError("Gateway 当前未运行")
            operation = {
                "id": secrets.token_hex(8),
                "action": action,
                "state": "running",
                "started_at": datetime.now(timezone.utc).isoformat(),
                "completed_at": None,
                "old_pid": old_pid,
                "exit_code": None,
                "error": None,
            }
            environment = dict(os.environ)
            environment["HERMES_HOME"] = str(HERMES_HOME)
            try:
                process = subprocess.Popen(
                    [str(HERMES_BINARY), "gateway", action],
                    cwd=PROJECT_ROOT,
                    env=environment,
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    close_fds=True,
                    start_new_session=True,
                )
            except OSError:
                raise OSError("Gateway 管理命令启动失败") from None
            self._operation = operation

        threading.Thread(
            target=self._monitor,
            args=(operation["id"], action, old_pid, process),
            daemon=True,
            name=f"gateway-{action}-monitor",
        ).start()
        return self.snapshot() or {}

    def snapshot(self) -> dict[str, Any] | None:
        with self._lock:
            return dict(self._operation) if self._operation else None

    def _monitor(
        self,
        operation_id: str,
        action: str,
        old_pid: int | None,
        process: subprocess.Popen[Any],
    ) -> None:
        deadline = time.monotonic() + self.timeout_seconds
        while time.monotonic() < deadline:
            try:
                current_pid = _gateway_running_pid()
            except OSError:
                self._finish(
                    operation_id,
                    "failed",
                    process.poll(),
                    "Gateway 状态不可读取，请检查管理服务运行用户和 HERMES_HOME 权限",
                )
                return
            if action == "stop" and current_pid is None:
                self._finish(operation_id, "succeeded", process.poll())
                return
            if action == "restart" and current_pid is not None and current_pid != old_pid:
                if self._runtime_gateway_state() == "running":
                    self._finish(operation_id, "succeeded", process.poll())
                    return
            exit_code = process.poll()
            if exit_code not in {None, 0}:
                self._finish(operation_id, "failed", exit_code, "Gateway 管理命令执行失败")
                return
            time.sleep(self.poll_seconds)
        self._finish(operation_id, "failed", process.poll(), "Gateway 操作等待超时")

    def _finish(
        self,
        operation_id: str,
        state: str,
        exit_code: int | None,
        error: str | None = None,
    ) -> None:
        with self._lock:
            if not self._operation or self._operation["id"] != operation_id:
                return
            self._operation.update(
                {
                    "state": state,
                    "completed_at": datetime.now(timezone.utc).isoformat(),
                    "exit_code": exit_code,
                    "error": error,
                }
            )

    @staticmethod
    def _runtime_gateway_state() -> str | None:
        try:
            payload = json.loads(GATEWAY_STATE_PATH.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return None
        value = payload.get("gateway_state") if isinstance(payload, dict) else None
        return value if isinstance(value, str) else None


GATEWAY_LIFECYCLE = GatewayLifecycle()


class GatewayAlertMonitor:
    RULE_ID = "hermes-gateway-non-running"

    def __init__(
        self,
        *,
        webhook_url: str = GATEWAY_ALERT_WEBHOOK,
        state_path: Path = GATEWAY_ALERT_STATE_PATH,
        threshold_seconds: float = GATEWAY_ALERT_THRESHOLD_SECONDS,
        poll_seconds: float = GATEWAY_ALERT_POLL_SECONDS,
        pid_reader: Any = None,
        sender: Any = None,
        clock: Any = None,
        rule_path: Path | None = None,
    ) -> None:
        self.webhook_url = webhook_url.strip()
        self.rule_name = "Hermes Gateway 非运行告警"
        self.enabled = True
        self.state_path = state_path
        self.rule_path = rule_path
        self.threshold_seconds = threshold_seconds
        self.poll_seconds = poll_seconds
        self._pid_reader = pid_reader or _gateway_running_pid
        self._sender = sender or self._send_feishu_webhook
        self._clock = clock or time.time
        self._lock = threading.Lock()
        self._check_lock = threading.Lock()
        self._stop_event = threading.Event()
        self._thread: threading.Thread | None = None
        self._storage_error: str | None = None
        self._load_rule()
        self._state = self._load_state()

    def start(self) -> None:
        with self._lock:
            if self._thread and self._thread.is_alive():
                return
            self._stop_event.clear()
            self._thread = threading.Thread(
                target=self._run,
                daemon=True,
                name="gateway-alert-monitor",
            )
            self._thread.start()

    def stop(self) -> None:
        self._stop_event.set()
        with self._lock:
            thread = self._thread
        if thread and thread is not threading.current_thread():
            thread.join(timeout=max(1.0, self.poll_seconds + 1.0))

    def check_once(self) -> None:
        with self._check_lock:
            self._check_once()

    def _check_once(self) -> None:
        now = float(self._clock())
        try:
            running = self._pid_reader() is not None
            gateway_status = "running" if running else "stopped"
            liveness_error = None
        except OSError:
            running = False
            gateway_status = "unknown"
            liveness_error = "Gateway 状态不可读取"

        with self._lock:
            self._state["last_checked_at"] = now
            self._state["last_gateway_status"] = gateway_status
            self._state["liveness_error"] = liveness_error
            if running:
                self._state["outage_started_at"] = None
                self._state["alerted_at"] = None
                self._state["last_error"] = None
                should_alert = False
            elif gateway_status == "unknown":
                self._state["outage_started_at"] = None
                self._state["alerted_at"] = None
                should_alert = False
            else:
                if self._state.get("outage_started_at") is None:
                    self._state["outage_started_at"] = now
                outage_age = now - float(self._state["outage_started_at"])
                should_alert = (
                    self.enabled
                    and bool(self.webhook_url)
                    and self._state.get("alerted_at") is None
                    and outage_age >= self.threshold_seconds
                )
            self._write_state_locked()
            outage_started_at = float(self._state.get("outage_started_at") or now)

        if not should_alert:
            return
        message = self._alert_message(
            gateway_status=gateway_status,
            outage_started_at=outage_started_at,
            checked_at=now,
        )
        try:
            self._sender(message)
        except (HTTPError, URLError, OSError, RuntimeError, ValueError) as exc:
            with self._lock:
                self._state["last_error"] = f"飞书 Webhook 发送失败（{type(exc).__name__}）"
                self._write_state_locked()
            return
        with self._lock:
            self._state["alerted_at"] = now
            self._state["last_error"] = None
            self._write_state_locked()

    def snapshot(self) -> dict[str, Any]:
        with self._lock:
            state = dict(self._state)
            storage_error = self._storage_error
        now = float(self._clock())
        outage_started_at = state.get("outage_started_at")
        if not self.enabled:
            status = "disabled"
        elif not self.webhook_url:
            status = "disabled"
        elif state.get("last_error") or storage_error:
            status = "error"
        elif state.get("alerted_at") is not None:
            status = "alerted"
        elif outage_started_at is not None:
            status = "pending"
        elif state.get("last_checked_at") is None:
            status = "starting"
        else:
            status = "monitoring"
        outage_age = max(0, now - float(outage_started_at)) if outage_started_at is not None else 0
        return {
            "enabled": self.enabled and bool(self.webhook_url),
            "status": status,
            "threshold_seconds": self.threshold_seconds,
            "poll_seconds": self.poll_seconds,
            "last_gateway_status": state.get("last_gateway_status"),
            "last_checked_at": self._isoformat(state.get("last_checked_at")),
            "outage_started_at": self._isoformat(outage_started_at),
            "alerted_at": self._isoformat(state.get("alerted_at")),
            "remaining_seconds": max(0, round(self.threshold_seconds - outage_age)),
            "last_error": state.get("last_error") or storage_error,
            "rule": self.rule_view(),
        }

    def rule_view(self) -> dict[str, Any]:
        with self._lock:
            return {
                "id": self.RULE_ID,
                "name": self.rule_name,
                "target": "Hermes Gateway",
                "metric": "运行状态",
                "operator": "连续非运行",
                "threshold_minutes": round(self.threshold_seconds / 60),
                "channel": "飞书 Webhook",
                "webhook_configured": bool(self.webhook_url),
                "enabled": self.enabled,
            }

    def update_rule(self, payload: dict[str, Any]) -> dict[str, Any]:
        allowed = {"name", "threshold_minutes", "webhook_url", "enabled"}
        if not isinstance(payload, dict) or not set(payload).issubset(allowed):
            raise ValueError("告警规则字段无效")
        name = str(payload.get("name", self.rule_name)).strip()
        if not name or len(name) > 80:
            raise ValueError("规则名称长度必须为 1 到 80 个字符")
        threshold_minutes = payload.get(
            "threshold_minutes", round(self.threshold_seconds / 60)
        )
        if isinstance(threshold_minutes, bool) or not isinstance(threshold_minutes, int):
            raise ValueError("持续时间必须为整数分钟")
        if threshold_minutes < 1 or threshold_minutes > 1440:
            raise ValueError("持续时间必须在 1 到 1440 分钟之间")
        enabled = payload.get("enabled", self.enabled)
        if not isinstance(enabled, bool):
            raise ValueError("启用状态必须为布尔值")
        webhook_url = str(payload.get("webhook_url") or "").strip()
        if webhook_url and (
            len(webhook_url) > 2048
            or not webhook_url.startswith(
                "https://open.feishu.cn/open-apis/bot/v2/hook/"
            )
        ):
            raise ValueError("请输入有效的飞书 Webhook 地址")

        with self._check_lock:
            with self._lock:
                previous_rule = (
                    self.rule_name,
                    self.threshold_seconds,
                    self.enabled,
                    self.webhook_url,
                )
                previous_state = dict(self._state)
                self.rule_name = name
                self.threshold_seconds = threshold_minutes * 60
                self.enabled = enabled
                if webhook_url:
                    self.webhook_url = webhook_url
                if not self.enabled:
                    self._state["outage_started_at"] = None
                    self._state["alerted_at"] = None
                    self._state["last_error"] = None
                try:
                    self._write_rule_locked()
                except OSError:
                    (
                        self.rule_name,
                        self.threshold_seconds,
                        self.enabled,
                        self.webhook_url,
                    ) = previous_rule
                    self._state = previous_state
                    raise
                self._write_state_locked()
        return self.rule_view()

    def _run(self) -> None:
        while not self._stop_event.is_set():
            try:
                self.check_once()
            except Exception as exc:
                with self._lock:
                    self._state["last_error"] = f"告警监控检查失败（{type(exc).__name__}）"
                    self._write_state_locked()
            if self._stop_event.wait(self.poll_seconds):
                break

    def _load_state(self) -> dict[str, Any]:
        default = {
            "outage_started_at": None,
            "alerted_at": None,
            "last_checked_at": None,
            "last_gateway_status": None,
            "liveness_error": None,
            "last_error": None,
        }
        try:
            payload = json.loads(self.state_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return default
        if not isinstance(payload, dict):
            return default
        for key in ("outage_started_at", "alerted_at", "last_checked_at"):
            value = payload.get(key)
            if value is not None and (
                isinstance(value, bool)
                or not isinstance(value, (int, float))
                or not math.isfinite(value)
            ):
                return default
        return {key: payload.get(key, value) for key, value in default.items()}

    def _load_rule(self) -> None:
        if self.rule_path is None:
            return
        try:
            payload = json.loads(self.rule_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return
        if not isinstance(payload, dict) or payload.get("id") != self.RULE_ID:
            return
        name = payload.get("name")
        threshold_minutes = payload.get("threshold_minutes")
        webhook_url = payload.get("webhook_url")
        enabled = payload.get("enabled")
        if isinstance(name, str) and 1 <= len(name.strip()) <= 80:
            self.rule_name = name.strip()
        if (
            isinstance(threshold_minutes, int)
            and not isinstance(threshold_minutes, bool)
            and 1 <= threshold_minutes <= 1440
        ):
            self.threshold_seconds = threshold_minutes * 60
        if isinstance(webhook_url, str) and webhook_url.startswith(
            "https://open.feishu.cn/open-apis/bot/v2/hook/"
        ):
            self.webhook_url = webhook_url
        if isinstance(enabled, bool):
            self.enabled = enabled

    def _write_rule_locked(self) -> None:
        if self.rule_path is None:
            return
        payload = {
            "id": self.RULE_ID,
            "name": self.rule_name,
            "target": "hermes_gateway",
            "threshold_minutes": round(self.threshold_seconds / 60),
            "webhook_url": self.webhook_url,
            "enabled": self.enabled,
        }
        self.rule_path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        handle, temporary_name = tempfile.mkstemp(
            prefix=".gateway-alert-rule-", suffix=".json", dir=self.rule_path.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                json.dump(
                    payload,
                    file,
                    ensure_ascii=False,
                    separators=(",", ":"),
                    allow_nan=False,
                )
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary_name, 0o600)
            os.replace(temporary_name, self.rule_path)
        except BaseException:
            with contextlib.suppress(OSError):
                os.unlink(temporary_name)
            raise

    def _write_state_locked(self) -> None:
        try:
            self.state_path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
            handle, temporary_name = tempfile.mkstemp(
                prefix=".gateway-alert-", suffix=".json", dir=self.state_path.parent
            )
            try:
                with os.fdopen(handle, "w", encoding="utf-8") as file:
                    json.dump(
                        self._state,
                        file,
                        ensure_ascii=False,
                        separators=(",", ":"),
                        allow_nan=False,
                    )
                    file.flush()
                    os.fsync(file.fileno())
                os.chmod(temporary_name, 0o600)
                os.replace(temporary_name, self.state_path)
            except BaseException:
                with contextlib.suppress(OSError):
                    os.unlink(temporary_name)
                raise
            self._storage_error = None
        except OSError:
            self._storage_error = "告警状态无法持久化"

    def _send_feishu_webhook(self, message: str) -> None:
        body = json.dumps(
            {"msg_type": "text", "content": {"text": message}},
            ensure_ascii=False,
        ).encode("utf-8")
        request = Request(
            self.webhook_url,
            data=body,
            headers={"Content-Type": "application/json; charset=utf-8"},
            method="POST",
        )
        with urlopen(request, timeout=10) as response:
            payload = json.loads(response.read().decode("utf-8"))
        if not isinstance(payload, dict):
            raise RuntimeError("飞书 Webhook 返回格式无效")
        response_code = payload.get("code", payload.get("StatusCode"))
        if response_code not in {0, "0"}:
            raise RuntimeError("飞书 Webhook 拒绝了告警")

    def _alert_message(
        self,
        *,
        gateway_status: str,
        outage_started_at: float,
        checked_at: float,
    ) -> str:
        hostname = os.environ.get("HOSTNAME") or os.uname().nodename
        return (
            "[CaseAgent 告警] Hermes Gateway 持续非运行\n"
            f"主机：{hostname}\n"
            f"当前状态：{gateway_status}\n"
            f"非运行开始：{self._isoformat(outage_started_at)}\n"
            f"检测时间：{self._isoformat(checked_at)}\n"
            f"持续时间：已超过 {round(self.threshold_seconds / 60)} 分钟\n"
            "请登录 CaseAgent 后台管理检查并恢复 Gateway。"
        )

    @staticmethod
    def _isoformat(timestamp: Any) -> str | None:
        if not isinstance(timestamp, (int, float)):
            return None
        try:
            return datetime.fromtimestamp(timestamp, timezone.utc).isoformat()
        except (OSError, OverflowError, ValueError):
            return None


GATEWAY_ALERT_MONITOR = GatewayAlertMonitor(rule_path=GATEWAY_ALERT_RULES_PATH)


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
    _bot_lock = threading.Lock()
    _git_lock = threading.RLock()
    STATUS_LABELS = {
        "recorded": "仅有提交记录",
        "accepted": "已接收",
        "running": "执行中",
        "completed": "已完成",
        "failed": "执行失败",
        "cancelled": "已取消",
        "card_send_failed": "进度卡发送失败",
        "validation_failed": "表单校验失败",
        "nonce_failed": "提交凭证失效",
        "session_busy": "会话已有任务",
        "capacity_busy": "系统容量已满",
    }

    def sessions(self) -> list[dict[str, Any]]:
        if not HISTORY_PATH.is_file():
            return []
        try:
            connection = sqlite3.connect(f"file:{HISTORY_PATH}?mode=ro", uri=True)
            connection.row_factory = sqlite3.Row
            columns = {
                row[1] for row in connection.execute("PRAGMA table_info(submissions)").fetchall()
            }
            base_columns = [
                "job_id", "submitted_at", "session_key", "app_id", "tenant_key",
                "chat_id", "thread_id", "operator_open_id", "occurred_on", "store",
                "material", "anomaly", "trace_target",
            ]
            optional_columns = [
                name for name in (
                    "status", "phase", "progress", "updated_at",
                    "failure_reason", "result_json", "model",
                    "codex_started_at", "codex_completed_at",
                ) if name in columns
            ]
            rows = connection.execute(
                f"SELECT {', '.join(base_columns + optional_columns)} "
                "FROM submissions ORDER BY submitted_at DESC, job_id DESC"
            ).fetchall()
            failure_table = connection.execute(
                "SELECT 1 FROM sqlite_master WHERE type='table' AND name='failed_submissions'"
            ).fetchone()
            failures = (
                connection.execute(
                    "SELECT * FROM failed_submissions ORDER BY attempted_at DESC, attempt_id DESC"
                ).fetchall()
                if failure_table
                else []
            )
            events_by_job: dict[str, list[dict[str, Any]]] = {}
            event_table = connection.execute(
                "SELECT 1 FROM sqlite_master WHERE type='table' AND name='submission_events'"
            ).fetchone()
            if event_table:
                try:
                    event_rows = connection.execute(
                        """
                        SELECT event_id, job_id, occurred_at, event_type, status,
                               phase, progress, failure_reason
                        FROM submission_events
                        ORDER BY job_id, event_id
                        """
                    ).fetchall()
                    for event_row in event_rows:
                        event = dict(event_row)
                        job_id = str(event.pop("job_id"))
                        events_by_job.setdefault(job_id, []).append(event)
                except sqlite3.Error:
                    events_by_job = {}
        except sqlite3.Error:
            return []
        finally:
            if "connection" in locals():
                connection.close()

        identifiers = {
            str(row["operator_open_id"])
            for row in [*rows, *failures]
            if row["operator_open_id"]
        }
        identity_names = self.identity_names(identifiers)
        records = [
            self._submission_record(
                dict(row), events_by_job.get(str(row["job_id"]), [])
            )
            for row in rows
        ]
        records.extend(self._failure_record(dict(row)) for row in failures)
        for record in records:
            record["operator_display_name"] = identity_names.get(
                str(record["operator_open_id"])
            )
        return sorted(
            records,
            key=lambda item: (item["submitted_at"], item["job_id"]),
            reverse=True,
        )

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

    def feishu_user_detail(self, operator_open_id: str) -> dict[str, Any]:
        user = next(
            (item for item in self.users() if item["operator_open_id"] == operator_open_id),
            None,
        )
        if not user:
            raise LookupError("飞书用户不存在")
        sessions = [
            item for item in self.sessions()
            if item.get("operator_open_id") == operator_open_id
        ]
        return {"source": "feishu", "user": user, "sessions": sessions[:100]}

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
        sessions = self.sessions()
        jobs = [item for item in sessions if item["record_type"] == "job"]
        rejected = [item for item in sessions if item["record_type"] == "failed_attempt"]
        now = datetime.now(timezone.utc)
        today = now.date()
        today_sessions = [
            item for item in jobs if self._parse_datetime(item["submitted_at"]).date() == today
        ]
        hourly = Counter(
            self._parse_datetime(item["submitted_at"]).replace(minute=0, second=0, microsecond=0)
            for item in jobs
            if self._parse_datetime(item["submitted_at"]) >= now - timedelta(hours=24)
        )
        hours = [now.replace(minute=0, second=0, microsecond=0) - timedelta(hours=index) for index in range(23, -1, -1)]
        workers = self.codex_workers()
        gateway = self.gateway_state()
        terminal = [
            item for item in jobs
            if item["status"] not in {"recorded", "accepted", "running"}
        ]
        completed = [item for item in terminal if item["status"] == "completed"]
        durations = [
            item["duration_seconds"] for item in completed
            if item["duration_seconds"] is not None
        ]
        try:
            config, _ = self._read_config()
            worker_limit = FEISHU_MAX_CONCURRENT + self._configured_worker_limit(config)
        except ValueError:
            worker_limit = FEISHU_MAX_CONCURRENT + 4

        web_tasks: list[dict[str, Any]] = []
        if WEB_HISTORY_PATH.is_file():
            try:
                self._web_history()
                with sqlite3.connect(
                    f"file:{WEB_HISTORY_PATH}?mode=ro", uri=True, timeout=5
                ) as connection:
                    connection.row_factory = sqlite3.Row
                    web_tasks = [
                        dict(row) for row in connection.execute(
                            """
                            SELECT root.created_at, root.conclusion_score,
                                   (SELECT latest.status FROM web_cases AS latest
                                    WHERE latest.root_id = root.id
                                    ORDER BY CASE
                                        WHEN latest.status IN ('queued','running','cancelling') THEN 0
                                        WHEN latest.status = 'waiting' THEN 1
                                        ELSE 2 END,
                                        latest.turn_number DESC LIMIT 1) AS status,
                                   (SELECT SUM(CASE
                                        WHEN turn.codex_started_at IS NOT NULL
                                         AND turn.codex_completed_at IS NOT NULL
                                         AND julianday(turn.codex_completed_at) >= julianday(turn.codex_started_at)
                                        THEN (julianday(turn.codex_completed_at)
                                            - julianday(turn.codex_started_at)) * 86400
                                        END)
                                    FROM web_cases AS turn
                                    WHERE turn.root_id = root.id) AS duration_seconds
                            FROM web_cases AS root
                            WHERE root.id = root.root_id AND root.archived = 0
                            """
                        ).fetchall()
                    ]
            except (OSError, sqlite3.Error):
                web_tasks = []

        range_stats: dict[str, dict[str, Any]] = {}
        submission_trends: dict[str, list[dict[str, Any]]] = {}
        for days in (1, 7, 30):
            cutoff = now - timedelta(days=days)
            ranged_jobs = [
                item for item in jobs
                if cutoff <= self._parse_datetime(item["submitted_at"]) <= now
            ]
            ranged_rejected = [
                item for item in rejected
                if cutoff <= self._parse_datetime(item["submitted_at"]) <= now
            ]
            ranged_web_tasks = [
                item for item in web_tasks
                if cutoff <= self._parse_datetime(item["created_at"]) <= now
            ]
            ranged_terminal = [
                item for item in ranged_jobs
                if item["status"] not in {"recorded", "accepted", "running"}
            ]
            ranged_web_terminal = [
                item for item in ranged_web_tasks
                if item["status"] in {"completed", "failed", "cancelled", "interrupted"}
            ]
            ranged_completed = [
                item for item in ranged_terminal if item["status"] == "completed"
            ]
            ranged_web_completed = [
                item for item in ranged_web_terminal if item["status"] == "completed"
            ]
            range_ratings = [
                int(item["conclusion_score"]) for item in ranged_web_tasks
                if item["conclusion_score"] is not None
            ]
            range_durations = [
                item["duration_seconds"] for item in ranged_completed
                if item["duration_seconds"] is not None
            ]
            range_durations.extend(
                round(float(item["duration_seconds"])) for item in ranged_web_completed
                if item["duration_seconds"] is not None
            )
            periods = [cutoff + timedelta(days=index) for index in range(days)]
            trend_buckets = {
                period: {"count": 0, "feishu_count": 0, "web_count": 0}
                for period in periods
            }
            ranged_trend_records = [
                (self._parse_datetime(item["submitted_at"]), "feishu")
                for item in ranged_jobs
            ]
            ranged_trend_records.extend(
                (self._parse_datetime(item["created_at"]), "web")
                for item in ranged_web_tasks
            )
            for occurred_at, source in ranged_trend_records:
                index = min(
                    days - 1,
                    int((occurred_at - cutoff).total_seconds() // 86400),
                )
                bucket = trend_buckets[periods[index]]
                bucket["count"] += 1
                bucket[f"{source}_count"] += 1
            submission_trends[str(days)] = [
                {"period": period.isoformat(), **trend_buckets[period]}
                for period in periods
            ]
            terminal_count = len(ranged_terminal) + len(ranged_web_terminal)
            completed_count = len(ranged_completed) + len(ranged_web_completed)
            range_stats[str(days)] = {
                "days": days,
                "task_count": len(ranged_jobs) + len(ranged_web_tasks),
                "feishu_tasks": len(ranged_jobs),
                "web_tasks": len(ranged_web_tasks),
                "rejected_count": len(ranged_rejected),
                "rating_count": len(range_ratings),
                "average_rating": (
                    round(sum(range_ratings) / len(range_ratings), 1)
                    if range_ratings else None
                ),
                "terminal_count": terminal_count,
                "completed_count": completed_count,
                "success_rate": (
                    round(completed_count / terminal_count * 100, 1)
                    if terminal_count else None
                ),
                "duration_count": len(range_durations),
                "average_duration_seconds": (
                    round(sum(range_durations) / len(range_durations))
                    if range_durations else None
                ),
            }
        return {
            "generated_at": now.isoformat(),
            "submissions_total": len(jobs),
            "records_total": len(sessions),
            "rejected_total": len(rejected),
            "submissions_today": len(today_sessions),
            "unique_users": len({item["operator_open_id"] for item in jobs}),
            "unique_users_today": len({item["operator_open_id"] for item in today_sessions}),
            "active_workers": len(workers),
            "worker_limit": worker_limit,
            "success_rate": (round(len(completed) / len(terminal) * 100, 1) if terminal else None),
            "average_duration_seconds": (round(sum(durations) / len(durations)) if durations else None),
            "attention_count": len([item for item in terminal if item["status"] != "completed"]),
            "rejected_attention_count": len(rejected),
            "gateway_running": gateway.get("gateway_state") == "running",
            "feishu_state": (gateway.get("platforms") or {}).get("feishu", {}).get("state"),
            "range_stats": range_stats,
            "submission_trends": submission_trends,
            "hourly": [
                {"hour": hour.isoformat(), "count": hourly.get(hour, 0)} for hour in hours
            ],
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

    def codex_events(self, job_id: str, *, limit: int = 2_000) -> dict[str, Any]:
        job_id = unquote(job_id).strip()
        if not job_id or len(job_id) > 256 or "/" in job_id or "\0" in job_id:
            raise LookupError("归因任务不存在")
        limit = max(1, min(int(limit), 10_000))
        if not HISTORY_PATH.is_file():
            raise LookupError("归因任务不存在")
        try:
            with sqlite3.connect(
                f"file:{HISTORY_PATH}?mode=ro", uri=True, timeout=5
            ) as connection:
                connection.row_factory = sqlite3.Row
                exists = connection.execute(
                    "SELECT 1 FROM submissions WHERE job_id = ?", (job_id,)
                ).fetchone()
                if not exists:
                    raise LookupError("归因任务不存在")
                table_exists = connection.execute(
                    "SELECT 1 FROM sqlite_master WHERE type='table' AND name='codex_raw_events'"
                ).fetchone()
                if not table_exists:
                    return {"job_id": job_id, "items": [], "total": 0, "limited": False}
                total = connection.execute(
                    "SELECT COUNT(*) FROM codex_raw_events WHERE job_id = ?", (job_id,)
                ).fetchone()[0]
                rows = connection.execute(
                    """
                    SELECT sequence, occurred_at, event_type, item_type,
                           payload_json, redaction_count, redaction_version,
                           truncated, original_bytes, stored_bytes
                    FROM codex_raw_events WHERE job_id = ?
                    ORDER BY sequence LIMIT ?
                    """,
                    (job_id, limit),
                ).fetchall()
        except LookupError:
            raise
        except sqlite3.Error:
            raise ValueError("Codex 原始链路不可用") from None
        items = []
        for row in rows:
            item = dict(row)
            try:
                item["payload"] = json.loads(item.pop("payload_json"))
            except json.JSONDecodeError:
                item["payload"] = {"type": "caseagent.invalid_stored_event"}
                item.pop("payload_json", None)
                item["truncated"] = 1
            item["truncated"] = bool(item["truncated"])
            items.append(item)
        return {
            "job_id": job_id,
            "items": items,
            "total": total,
            "limited": total > len(items),
        }

    def identity_names(self, identifiers: set[str] | None = None) -> dict[str, str]:
        directory = HermesIdentityDirectory(HERMES_STATE_PATH)
        return directory.resolve_many(
            identifiers or set(),
            lookup=FeishuContactLookup(ENV_PATH),
        )

    def hermes_sessions(
        self, *, archived: str = "exclude", limit: int = 50, offset: int = 0
    ) -> dict[str, Any]:
        if archived not in {"exclude", "only", "include"}:
            raise ValueError("Hermes 会话筛选无效")
        limit = max(1, min(int(limit), 100))
        offset = max(0, int(offset))
        where = {"exclude": "archived = 0", "only": "archived = 1", "include": "1 = 1"}[archived]
        try:
            with self._hermes_connection(read_only=True) as connection:
                total = connection.execute(
                    f"SELECT COUNT(*) FROM sessions WHERE {where}"
                ).fetchone()[0]
                rows = connection.execute(
                    f"""
                    SELECT id, source, user_id, chat_id, chat_type, thread_id,
                           origin_json, model, title, started_at, ended_at,
                           end_reason, message_count, tool_call_count, input_tokens,
                           output_tokens, archived,
                           COALESCE((SELECT MAX(timestamp) FROM messages m
                                     WHERE m.session_id = sessions.id), started_at) AS last_active,
                           (SELECT content FROM messages m
                            WHERE m.session_id = sessions.id AND m.active = 1
                                  AND m.content IS NOT NULL
                            ORDER BY m.id DESC LIMIT 1) AS preview
                    FROM sessions WHERE {where}
                    ORDER BY last_active DESC, id DESC LIMIT ? OFFSET ?
                    """,
                    (limit, offset),
                ).fetchall()
        except sqlite3.Error:
            raise ValueError("Hermes 会话存储不可用") from None
        items = [self._hermes_session_view(dict(row)) for row in rows]
        return {
            "items": items,
            "page": {
                "limit": limit,
                "offset": offset,
                "total": total,
                "has_more": offset + len(items) < total,
            },
        }

    def hermes_session_detail(self, session_id: str) -> dict[str, Any]:
        session_id = self._session_id(session_id)
        try:
            with self._hermes_connection(read_only=True) as connection:
                row = connection.execute(
                    """
                    SELECT id, source, user_id, chat_id, chat_type, thread_id,
                           origin_json, model, title, started_at, ended_at,
                           end_reason, message_count, tool_call_count, input_tokens,
                           output_tokens, cache_read_tokens, cache_write_tokens,
                           reasoning_tokens, archived, cwd, git_branch, git_repo_root
                    FROM sessions WHERE id = ?
                    """,
                    (session_id,),
                ).fetchone()
                if row is None:
                    raise LookupError("Hermes 会话不存在")
                messages = connection.execute(
                    """
                    SELECT id, role, content, tool_call_id, tool_calls, tool_name,
                           timestamp, finish_reason, active, compacted
                    FROM messages WHERE session_id = ? AND active = 1
                    ORDER BY id LIMIT 500
                    """,
                    (session_id,),
                ).fetchall()
        except LookupError:
            raise
        except sqlite3.Error:
            raise ValueError("Hermes 会话存储不可用") from None
        item = self._hermes_session_view(dict(row))
        item["workspace"] = {
            "cwd": row["cwd"],
            "git_branch": row["git_branch"],
            "git_repo_root": row["git_repo_root"],
        }
        item["usage"] = {
            name: row[name]
            for name in (
                "input_tokens", "output_tokens", "cache_read_tokens",
                "cache_write_tokens", "reasoning_tokens",
            )
        }
        transcript = []
        for message_row in messages:
            message = dict(message_row)
            try:
                calls = json.loads(message.pop("tool_calls") or "[]")
            except json.JSONDecodeError:
                calls = []
            message["tool_calls"] = calls if isinstance(calls, list) else []
            transcript.append(message)
        revision = self._session_revision(item)
        return {"item": item, "messages": transcript, "revision": revision}

    def set_hermes_session_archived(
        self, session_id: str, archived: bool
    ) -> dict[str, Any]:
        session_id = self._session_id(session_id)
        if not isinstance(archived, bool):
            raise ValueError("archived 必须是布尔值")
        try:
            with self._hermes_connection(read_only=False) as connection:
                exists = connection.execute(
                    "SELECT 1 FROM sessions WHERE id = ?", (session_id,)
                ).fetchone()
                if not exists:
                    raise LookupError("Hermes 会话不存在")
                connection.execute(
                    """
                    WITH RECURSIVE lineage(id) AS (
                        SELECT id FROM sessions WHERE id = ?
                        UNION ALL
                        SELECT sessions.id FROM sessions JOIN lineage
                          ON sessions.parent_session_id = lineage.id
                    )
                    UPDATE sessions SET archived = ? WHERE id IN (SELECT id FROM lineage)
                    """,
                    (session_id, int(archived)),
                )
        except LookupError:
            raise
        except sqlite3.Error:
            raise ValueError("Hermes 会话更新失败") from None
        return {"ok": True, "id": session_id, "archived": archived}

    def delete_hermes_session(self, session_id: str, confirm_id: str) -> dict[str, Any]:
        session_id = self._session_id(session_id)
        if confirm_id != session_id:
            raise ValueError("会话删除确认 ID 不匹配")
        try:
            with self._hermes_connection(read_only=False) as connection:
                row = connection.execute(
                    "SELECT archived, ended_at FROM sessions WHERE id = ?", (session_id,)
                ).fetchone()
                if row is None:
                    raise LookupError("Hermes 会话不存在")
                if not row["archived"] or row["ended_at"] is None:
                    raise ConfigConflictError("仅可删除已结束且已归档的 Hermes 会话")
                ids = [
                    item[0]
                    for item in connection.execute(
                        """
                        WITH RECURSIVE descendants(id) AS (
                            SELECT id FROM sessions WHERE id = ?
                            UNION ALL SELECT sessions.id FROM sessions JOIN descendants
                              ON sessions.parent_session_id = descendants.id
                        ) SELECT id FROM descendants
                        """,
                        (session_id,),
                    ).fetchall()
                ]
                placeholders = ",".join("?" for _ in ids)
                connection.execute(
                    f"DELETE FROM messages WHERE session_id IN ({placeholders})", ids
                )
                connection.execute(
                    f"DELETE FROM session_model_usage WHERE session_id IN ({placeholders})", ids
                )
                connection.execute(
                    f"DELETE FROM sessions WHERE id IN ({placeholders})", ids
                )
        except (LookupError, ConfigConflictError):
            raise
        except sqlite3.Error:
            raise ValueError("Hermes 会话删除失败") from None
        return {"ok": True, "deleted": True, "id": session_id}

    def hermes_overview(self) -> dict[str, Any]:
        config = self.config()
        allowed_credentials = (
            ("FEISHU_APP_ID", "飞书应用 ID", "messaging"),
            ("FEISHU_APP_SECRET", "飞书应用密钥", "messaging"),
            ("OPENAI_API_KEY", "OpenAI API Key", "provider"),
            ("ANTHROPIC_API_KEY", "Anthropic API Key", "provider"),
        )
        configured_names: set[str] = set()
        try:
            for line in ENV_PATH.read_text(encoding="utf-8").splitlines():
                stripped = line.strip()
                if stripped and not stripped.startswith("#") and "=" in stripped:
                    name, value = stripped.split("=", 1)
                    if name.strip() and value.strip():
                        configured_names.add(name.strip())
        except OSError:
            pass
        credentials = [
            {"name": name, "label": label, "category": category, "configured": name in configured_names}
            for name, label, category in allowed_credentials
        ]
        credentials.extend(
            (
                {"name": "HERMES_AUTH", "label": "Hermes 认证存储", "category": "store", "configured": HERMES_AUTH_PATH.is_file()},
                {"name": "CODEX_AUTH", "label": "Codex 认证存储", "category": "store", "configured": CODEX_AUTH_PATH.is_file()},
            )
        )
        skills = self._skills_inventory()
        return {
            "config": config,
            "gateway": self.gateway_state(),
            "credentials": credentials,
            "unknown_configured_count": len(configured_names - {item[0] for item in allowed_credentials}),
            "skills": skills,
            "execution": {
                "hermes": "Hermes Gateway 工具链",
                "caseagent": "Codex CLI 直接执行，不使用 Hermes 模型工具 schema",
            },
        }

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
    @contextlib.contextmanager
    def _cron_scope():
        from cron import jobs as cron_jobs
        from hermes_constants import reset_hermes_home_override, set_hermes_home_override

        token = set_hermes_home_override(str(HERMES_HOME))
        try:
            with cron_jobs.use_cron_store(HERMES_HOME):
                yield cron_jobs
        finally:
            reset_hermes_home_override(token)

    @staticmethod
    def _cron_job_view(job: dict[str, Any]) -> dict[str, Any]:
        return {
            "id": str(job.get("id") or ""),
            "name": str(job.get("name") or ""),
            "prompt": str(job.get("prompt") or ""),
            "schedule": job.get("schedule_display") or "",
            "schedule_kind": (job.get("schedule") or {}).get("kind"),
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

    @staticmethod
    def _cron_tool_result(action: str, **kwargs: Any) -> dict[str, Any]:
        from tools.cronjob_tools import cronjob

        result = json.loads(cronjob(action=action, **kwargs))
        if not isinstance(result, dict) or result.get("success") is not True:
            raise ValueError(str(result.get("error") or "Hermes 定时任务操作失败"))
        return result

    def cron_jobs(self) -> list[dict[str, Any]]:
        with self._cron_scope() as cron_jobs:
            jobs = cron_jobs.list_jobs(include_disabled=True)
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
        with self._cron_scope() as cron_jobs:
            job = cron_jobs.get_job(job_id)
        if not job:
            raise LookupError("定时任务不存在")

        output_dir = HERMES_HOME / "cron" / "output" / job_id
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
        path = HERMES_HOME / "cron" / "output" / job_id / f"{run_id}.md"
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
        with self._cron_scope() as cron_jobs:
            result = self._cron_tool_result("create", **fields)
            job = cron_jobs.get_job(str(result.get("job_id") or ""))
        if not job:
            raise ValueError("Hermes 已创建任务，但无法重新读取任务")
        return self._cron_job_view(job)

    def update_cron_job(self, job_id: str, payload: dict[str, Any]) -> dict[str, Any]:
        fields = self._normalize_cron_payload(payload, creating=False)
        with self._cron_scope() as cron_jobs:
            existing = cron_jobs.get_job(job_id)
            if not existing:
                raise LookupError("定时任务不存在")
            self._cron_tool_result("update", job_id=job_id, **fields)
            job = cron_jobs.get_job(job_id)
        if not job:
            raise LookupError("定时任务不存在")
        return self._cron_job_view(job)

    def set_cron_job_state(self, job_id: str, action: str) -> dict[str, Any]:
        if action not in {"pause", "resume", "trigger"}:
            raise ValueError("不支持的定时任务操作")
        with self._cron_scope() as cron_jobs:
            if not cron_jobs.get_job(job_id):
                raise LookupError("定时任务不存在")
            if action == "trigger":
                job = cron_jobs.trigger_job(job_id)
                from tools.cronjob_tools import _notify_provider_jobs_changed_safe

                _notify_provider_jobs_changed_safe()
            else:
                self._cron_tool_result(action, job_id=job_id)
                job = cron_jobs.get_job(job_id)
        if not job:
            raise LookupError("定时任务不存在")
        return self._cron_job_view(job)

    def delete_cron_job(self, job_id: str) -> dict[str, Any]:
        with self._cron_scope() as cron_jobs:
            if not cron_jobs.get_job(job_id):
                raise LookupError("定时任务不存在")
            self._cron_tool_result("remove", job_id=job_id)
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

    def feishu_bots(self) -> dict[str, Any]:
        with self._bot_lock:
            store = self._load_bot_store(bootstrap=True)
        return self._bot_store_view(store)

    def update_feishu_bot(self, payload: dict[str, Any]) -> dict[str, Any]:
        profile_id = str(payload.get("id") or "").strip()
        name = str(payload.get("name") or "").strip()
        app_id = str(payload.get("app_id") or "").strip()
        app_secret = str(payload.get("app_secret") or "")
        if not name or len(name) > 80:
            raise ValueError("机器人名称不能为空且最多 80 个字符")
        if not app_id or len(app_id) > 128 or any(char.isspace() for char in app_id):
            raise ValueError("App ID 格式无效")
        if any(char in app_secret for char in "\r\n\0") or len(app_secret) > 512:
            raise ValueError("App Secret 格式无效")
        with self._bot_lock:
            store = self._load_bot_store(bootstrap=True)
            if not profile_id:
                profile_id = f"bot-{hashlib.sha256(app_id.encode()).hexdigest()[:12]}"
            if not re.fullmatch(r"[a-zA-Z0-9_-]{3,64}", profile_id):
                raise ValueError("机器人配置 ID 格式无效")
            existing = store["bots"].get(profile_id, {})
            secret = app_secret or existing.get("app_secret", "")
            if not secret:
                raise ValueError("新机器人必须填写 App Secret")
            store["bots"][profile_id] = {
                "name": name,
                "app_id": app_id,
                "app_secret": secret,
            }
            self._write_bot_store(store)
            if store.get("active") == profile_id:
                self._write_active_feishu_env(app_id, secret)
        return self._bot_store_view(store)

    def select_feishu_bot(self, profile_id: str) -> dict[str, Any]:
        with self._bot_lock:
            store = self._load_bot_store(bootstrap=True)
            bot = store["bots"].get(profile_id)
            if not isinstance(bot, dict):
                raise LookupError("飞书机器人配置不存在")
            store["active"] = profile_id
            self._write_bot_store(store)
            self._write_active_feishu_env(bot["app_id"], bot["app_secret"])
        result = self._bot_store_view(store)
        result["restart_required"] = True
        return result

    def delete_feishu_bot(self, profile_id: str) -> dict[str, Any]:
        with self._bot_lock:
            store = self._load_bot_store(bootstrap=True)
            if store.get("active") == profile_id:
                raise ConfigConflictError("不能删除当前正在使用的飞书机器人")
            if profile_id not in store["bots"]:
                raise LookupError("飞书机器人配置不存在")
            del store["bots"][profile_id]
            self._write_bot_store(store)
        return self._bot_store_view(store)

    @staticmethod
    def _env_values() -> dict[str, str]:
        values: dict[str, str] = {}
        try:
            lines = ENV_PATH.read_text(encoding="utf-8").splitlines()
        except OSError:
            return values
        for line in lines:
            stripped = line.strip()
            if stripped and not stripped.startswith("#") and "=" in stripped:
                name, value = stripped.split("=", 1)
                values[name.strip()] = value.strip()
        return values

    def _load_bot_store(self, *, bootstrap: bool) -> dict[str, Any]:
        try:
            payload = json.loads(FEISHU_BOTS_PATH.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            payload = {"version": 1, "active": None, "bots": {}}
        if not isinstance(payload, dict) or not isinstance(payload.get("bots"), dict):
            raise ValueError("飞书机器人配置存储格式无效")
        payload.setdefault("version", 1)
        payload.setdefault("active", None)
        if bootstrap and not payload["bots"]:
            env = self._env_values()
            app_id = env.get("FEISHU_APP_ID", "")
            secret = env.get("FEISHU_APP_SECRET", "")
            if app_id and secret:
                profile_id = f"bot-{hashlib.sha256(app_id.encode()).hexdigest()[:12]}"
                payload["bots"][profile_id] = {
                    "name": "当前飞书机器人",
                    "app_id": app_id,
                    "app_secret": secret,
                }
                payload["active"] = profile_id
                self._write_bot_store(payload)
        return payload

    @staticmethod
    def _bot_store_view(store: dict[str, Any]) -> dict[str, Any]:
        return {
            "active": store.get("active"),
            "bots": [
                {
                    "id": profile_id,
                    "name": bot.get("name"),
                    "app_id": bot.get("app_id"),
                    "secret_configured": bool(bot.get("app_secret")),
                    "active": profile_id == store.get("active"),
                }
                for profile_id, bot in sorted(
                    store.get("bots", {}).items(),
                    key=lambda item: str(item[1].get("name") or item[0]).lower(),
                )
            ],
        }

    @staticmethod
    def _write_bot_store(store: dict[str, Any]) -> None:
        FEISHU_BOTS_PATH.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        handle, temporary_name = tempfile.mkstemp(
            prefix=".feishu-bots-", suffix=".json", dir=FEISHU_BOTS_PATH.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                json.dump(store, file, ensure_ascii=False, separators=(",", ":"))
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary_name, 0o600)
            os.replace(temporary_name, FEISHU_BOTS_PATH)
        except BaseException:
            try:
                os.unlink(temporary_name)
            except OSError:
                pass
            raise

    @staticmethod
    def _write_active_feishu_env(app_id: str, app_secret: str) -> None:
        try:
            lines = ENV_PATH.read_text(encoding="utf-8").splitlines()
            mode = ENV_PATH.stat().st_mode & 0o777
        except OSError:
            lines, mode = [], 0o600
        retained = [
            line for line in lines
            if not line.lstrip().startswith("FEISHU_APP_ID=")
            and not line.lstrip().startswith("FEISHU_APP_SECRET=")
        ]
        retained.extend((f"FEISHU_APP_ID={app_id}", f"FEISHU_APP_SECRET={app_secret}"))
        handle, temporary_name = tempfile.mkstemp(
            prefix=".env-feishu-", dir=ENV_PATH.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                file.write("\n".join(retained).rstrip() + "\n")
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary_name, mode or 0o600)
            os.replace(temporary_name, ENV_PATH)
        except BaseException:
            try:
                os.unlink(temporary_name)
            except OSError:
                pass
            raise

    @staticmethod
    def _session_id(value: str) -> str:
        value = unquote(value).strip()
        if not value or len(value) > 256 or "/" in value or "\0" in value:
            raise LookupError("Hermes 会话不存在")
        return value

    @staticmethod
    def _session_revision(item: dict[str, Any]) -> str:
        return hashlib.sha256(
            json.dumps(item, sort_keys=True, ensure_ascii=False, default=str).encode("utf-8")
        ).hexdigest()

    @staticmethod
    def _origin_name(raw_origin: Any) -> str | None:
        try:
            origin = json.loads(raw_origin) if raw_origin else {}
        except (TypeError, json.JSONDecodeError):
            return None
        name = str(origin.get("user_name") or "").strip() if isinstance(origin, dict) else ""
        return name or None

    def _hermes_session_view(self, row: dict[str, Any]) -> dict[str, Any]:
        origin = row.pop("origin_json", None)
        row["user_name"] = self._origin_name(origin)
        row["archived"] = bool(row.get("archived"))
        last_active = float(row.get("last_active") or row.get("started_at") or 0)
        row["last_active"] = last_active
        row["is_active"] = row.get("ended_at") is None and last_active >= datetime.now(timezone.utc).timestamp() - 300
        if row.get("preview"):
            row["preview"] = str(row["preview"])[:300]
        return row

    @staticmethod
    def _hermes_connection(*, read_only: bool) -> sqlite3.Connection:
        if not HERMES_STATE_PATH.is_file():
            raise sqlite3.OperationalError("state database missing")
        if read_only:
            connection = sqlite3.connect(
                f"file:{HERMES_STATE_PATH}?mode=ro", uri=True, timeout=5
            )
        else:
            connection = sqlite3.connect(HERMES_STATE_PATH, timeout=5)
            connection.execute("PRAGMA foreign_keys = ON")
        connection.row_factory = sqlite3.Row
        return connection

    @staticmethod
    def _skills_inventory() -> dict[str, Any]:
        roots = [
            HERMES_HOME / "skills",
            PROJECT_ROOT / "tools" / "hermes-agent" / "skills",
            PROJECT_ROOT / "skills",
        ]
        items: dict[str, dict[str, Any]] = {}
        for root in roots:
            if not root.is_dir():
                continue
            for path in root.rglob("SKILL.md"):
                try:
                    text = path.read_text(encoding="utf-8")[:5000]
                except OSError:
                    continue
                name_match = re.search(r"^name:\s*[\"']?([^\n\"']+)", text, re.MULTILINE)
                description_match = re.search(r"^description:\s*[\"']?([^\n\"']+)", text, re.MULTILINE)
                name = (name_match.group(1).strip() if name_match else path.parent.name)
                items[name] = {
                    "name": name,
                    "description": description_match.group(1).strip() if description_match else "",
                    "category": path.parent.parent.name,
                    "enabled": True,
                }
        values = sorted(items.values(), key=lambda item: item["name"].lower())
        return {"total": len(values), "enabled": len(values), "items": values}

    def gateway_state(self) -> dict[str, Any]:
        try:
            payload = json.loads(GATEWAY_STATE_PATH.read_text(encoding="utf-8"))
            payload = payload if isinstance(payload, dict) else {}
        except (OSError, json.JSONDecodeError):
            payload = {}
        try:
            pid = _gateway_running_pid()
            liveness_error = None
        except OSError:
            pid = None
            liveness_error = "Gateway 状态不可读取，请检查管理服务运行用户和 HERMES_HOME 权限"
        payload["running"] = pid is not None
        payload["pid"] = pid
        if liveness_error:
            payload["gateway_state"] = "unknown"
        elif pid is None:
            payload["gateway_state"] = "stopped"
        payload["liveness_error"] = liveness_error
        payload["control_available"] = not liveness_error and os.access(HERMES_BINARY, os.X_OK)
        payload["operation"] = GATEWAY_LIFECYCLE.snapshot()
        return payload

    @staticmethod
    def alert_rules() -> list[dict[str, Any]]:
        return [GATEWAY_ALERT_MONITOR.rule_view()]

    @staticmethod
    def update_alert_rule(rule_id: str, payload: dict[str, Any]) -> dict[str, Any]:
        if rule_id != GATEWAY_ALERT_MONITOR.RULE_ID:
            raise LookupError("告警规则不存在")
        return GATEWAY_ALERT_MONITOR.update_rule(payload)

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

    def health(self) -> dict[str, Any]:
        sessions = self.sessions()
        gateway = self.gateway_state()
        config = self.config()
        try:
            history_size = HISTORY_PATH.stat().st_size
        except OSError:
            history_size = None
        try:
            log_size = GATEWAY_LOG_PATH.stat().st_size
        except OSError:
            log_size = None
        return {
            "gateway": gateway,
            "gateway_alert": GATEWAY_ALERT_MONITOR.snapshot(),
            "workers": self.codex_workers(),
            "history": {
                "available": HISTORY_PATH.is_file(),
                "path": str(HISTORY_PATH),
                "records": len(sessions),
                "size_bytes": history_size,
            },
            "logs": {
                "available": GATEWAY_LOG_PATH.is_file(),
                "size_bytes": log_size,
            },
            "codex": {
                "available": os.access(CODEX_BINARY, os.X_OK),
                "model": (config.get("model") or {}).get("default"),
            },
        }

    def logs(self, limit: int = 100) -> list[dict[str, str]]:
        try:
            with GATEWAY_LOG_PATH.open("rb") as file:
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
        display = config.get("display") if isinstance(config.get("display"), dict) else {}
        platforms = config.get("platforms") if isinstance(config.get("platforms"), dict) else {}
        feishu = platforms.get("feishu") if isinstance(platforms.get("feishu"), dict) else {}
        extra = feishu.get("extra") if isinstance(feishu.get("extra"), dict) else {}
        return {
            "_revision": revision,
            "model": {"default": model.get("default")},
            "display": {
                "busy_input_mode": display.get("busy_input_mode", "interrupt"),
                "tool_progress": display.get("tool_progress", "all"),
                "tool_progress_grouping": display.get(
                    "tool_progress_grouping", "accumulate"
                ),
            },
            "platforms": {
                "feishu": {
                    "extra": {
                        name: extra.get(name)
                        for name in (
                            "caseagent_enabled",
                            "caseagent_welcome_card",
                            "caseagent_answer_card",
                            "caseagent_route_all_dm_messages",
                            "caseagent_max_concurrent",
                            "caseagent_timeout_seconds",
                            "caseagent_progress_update_seconds",
                        )
                    }
                }
            },
        }

    @staticmethod
    def _configured_worker_limit(config: dict[str, Any]) -> int:
        platforms = (
            config.get("platforms")
            if isinstance(config.get("platforms"), dict)
            else {}
        )
        feishu = (
            platforms.get("feishu")
            if isinstance(platforms.get("feishu"), dict)
            else {}
        )
        extra = feishu.get("extra") if isinstance(feishu.get("extra"), dict) else {}
        value = extra.get("caseagent_max_concurrent", 4)
        valid = (
            isinstance(value, int)
            and not isinstance(value, bool)
            and 1 <= value <= 16
        )
        return value if valid else 4

    @staticmethod
    def _config_restart_required() -> bool:
        try:
            pid = _gateway_running_pid()
            if pid is None:
                return False
            stat = (Path("/proc") / str(pid) / "stat").read_text(
                encoding="utf-8"
            ).split()
            started_ticks = int(stat[21])
            ticks_per_second = os.sysconf(os.sysconf_names["SC_CLK_TCK"])
            uptime_seconds = float(
                Path("/proc/uptime").read_text(encoding="utf-8").split()[0]
            )
            process_started_at = (
                time.time() - uptime_seconds + started_ticks / ticks_per_second
            )
            return CONFIG_PATH.stat().st_mtime > process_started_at + 1
        except (OSError, ValueError, IndexError):
            return True

    def update_config(
        self, changes: dict[str, Any], *, expected_revision: str | None = None
    ) -> dict[str, Any]:
        allowed = {
            "model",
            "caseagent_enabled",
            "caseagent_answer_card",
            "caseagent_route_all_dm_messages",
            "caseagent_max_concurrent",
            "caseagent_timeout_seconds",
            "caseagent_progress_update_seconds",
            "busy_input_mode",
            "tool_progress",
            "tool_progress_grouping",
        }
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
        result["_restart_required"] = self._config_restart_required()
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
        model = changes.get("model")
        if model is not None:
            if not isinstance(model, str) or not model.strip() or len(model) > 100:
                raise ValueError("模型配置无效")
            self._mapping(config, "model")["default"] = model.strip()

        display = self._mapping(config, "display")
        enum_values = {
            "busy_input_mode": {"interrupt", "queue", "steer"},
            "tool_progress": {"off", "new", "all", "verbose"},
            "tool_progress_grouping": {"accumulate", "separate"},
        }
        for name, values in enum_values.items():
            if name in changes:
                if changes[name] not in values:
                    raise ValueError(f"{name} 配置无效")
                display[name] = changes[name]

        platforms = self._mapping(config, "platforms")
        feishu = self._mapping(platforms, "feishu")
        extra = self._mapping(feishu, "extra")
        for name in (
            "caseagent_enabled",
            "caseagent_answer_card",
            "caseagent_route_all_dm_messages",
        ):
            if name in changes:
                if not isinstance(changes[name], bool):
                    raise ValueError(f"{name} 必须是布尔值")
                extra[name] = changes[name]
        numeric_values = {
            "caseagent_max_concurrent": (1, 16),
            "caseagent_timeout_seconds": (60, 7200),
            "caseagent_progress_update_seconds": (2, 300),
        }
        for name, (minimum, maximum) in numeric_values.items():
            if name not in changes:
                continue
            value = changes[name]
            if isinstance(value, bool) or not isinstance(value, int) or not minimum <= value <= maximum:
                raise ValueError(f"{name} 必须在 {minimum} 到 {maximum} 之间")
            extra[name] = value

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

    def _submission_record(
        self, row: dict[str, Any], events: list[dict[str, Any]] | None = None
    ) -> dict[str, Any]:
        status = row.get("status") or "recorded"
        result = None
        if row.get("result_json"):
            try:
                result = json.loads(row["result_json"])
            except (TypeError, json.JSONDecodeError):
                result = None
        duration = None
        if status in {
            "completed", "failed", "cancelled", "card_send_failed"
        }:
            duration = self._codex_duration_seconds(row)
        timeline = events or []
        return {
            **row,
            "record_type": "job",
            "status": status,
            "status_label": self.STATUS_LABELS.get(status, status),
            "phase": row.get("phase") or "当前历史表未记录执行状态",
            "progress": row.get("progress"),
            "duration_seconds": duration,
            "result": result,
            "events": timeline,
            "timeline_complete": bool(
                timeline and timeline[0].get("event_type") == "submission.accepted"
            ),
        }

    def _failure_record(self, row: dict[str, Any]) -> dict[str, Any]:
        status = row.get("status") or "failed"
        return {
            "job_id": row["attempt_id"],
            "submitted_at": row["attempted_at"],
            "session_key": None,
            "app_id": row["app_id"],
            "tenant_key": row["tenant_key"],
            "chat_id": row["chat_id"],
            "thread_id": None,
            "operator_open_id": row["operator_open_id"],
            "occurred_on": row.get("occurred_on"),
            "store": row.get("store"),
            "material": row.get("material"),
            "anomaly": row.get("anomaly"),
            "trace_target": row.get("trace_target"),
            "record_type": "failed_attempt",
            "status": status,
            "status_label": self.STATUS_LABELS.get(status, status),
            "phase": row["failure_reason"],
            "progress": 0,
            "updated_at": row["attempted_at"],
            "failure_reason": row["failure_reason"],
            "duration_seconds": None,
            "result": None,
            "events": [],
            "timeline_complete": False,
        }

    @staticmethod
    def _parse_datetime(value: str) -> datetime:
        return datetime.fromisoformat(value.replace("Z", "+00:00")).astimezone(timezone.utc)

    @classmethod
    def _codex_duration_seconds(cls, row: dict[str, Any]) -> int | None:
        started_at = row.get("codex_started_at")
        completed_at = row.get("codex_completed_at")
        if not started_at or not completed_at:
            return None
        return max(
            0,
            round(
                (
                    cls._parse_datetime(str(completed_at))
                    - cls._parse_datetime(str(started_at))
                ).total_seconds()
            ),
        )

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
            "/api/alert-rules": self.data.alert_rules,
            "/api/logs": self.data.logs,
            "/api/config": self.data.config,
            "/api/hermes/overview": self.data.hermes_overview,
            "/api/codex/models": self.data.codex_models,
            "/api/feishu/bots": self.data.feishu_bots,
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
        feishu_user_detail_match = re.fullmatch(r"/api/users/([^/]+)", path)
        if feishu_user_detail_match:
            try:
                payload = self.data.feishu_user_detail(
                    unquote(feishu_user_detail_match.group(1))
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
        if path == "/api/hermes/sessions":
            query = parse_qs(parsed.query)
            try:
                payload = self.data.hermes_sessions(
                    archived=query.get("archived", ["exclude"])[0],
                    limit=int(query.get("limit", ["50"])[0]),
                    offset=int(query.get("offset", ["0"])[0]),
                )
            except (ValueError, TypeError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(payload)
            return
        codex_events_match = re.fullmatch(
            r"/api/sessions/([^/]+)/codex-events", path
        )
        if codex_events_match:
            query = parse_qs(parsed.query)
            try:
                payload = self.data.codex_events(
                    codex_events_match.group(1),
                    limit=int(query.get("limit", ["2000"])[0]),
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except (TypeError, ValueError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(payload)
            return
        detail_match = re.fullmatch(r"/api/hermes/sessions/([^/]+)", path)
        if detail_match:
            try:
                payload = self.data.hermes_session_detail(detail_match.group(1))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.SERVICE_UNAVAILABLE)
                return
            self._send_json(payload, headers={"ETag": f'"{payload["revision"]}"'})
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
        alert_rule_match = re.fullmatch(r"/api/alert-rules/([^/]+)", path)
        if alert_rule_match:
            try:
                result = self.data.update_alert_rule(
                    unquote(alert_rule_match.group(1)), self._read_json_body()
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except (ValueError, json.JSONDecodeError, UnicodeDecodeError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            except OSError:
                self._send_json(
                    {"error": "告警规则写入失败"},
                    status=HTTPStatus.INTERNAL_SERVER_ERROR,
                )
                return
            self._send_json(result)
            return
        if path == "/api/feishu/bots":
            try:
                result = self.data.update_feishu_bot(self._read_json_body())
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            except OSError:
                self._send_json({"error": "飞书机器人配置写入失败"}, status=HTTPStatus.INTERNAL_SERVER_ERROR)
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
        gateway_match = re.fullmatch(r"/api/gateway/(stop|restart)", path)
        if gateway_match:
            try:
                operation = GATEWAY_LIFECYCLE.start(gateway_match.group(1))
            except GatewayOperationConflict as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            except OSError as exc:
                self._send_json(
                    {"error": str(exc)}, status=HTTPStatus.INTERNAL_SERVER_ERROR
                )
                return
            self._send_json({"operation": operation}, status=HTTPStatus.ACCEPTED)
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
        match = re.fullmatch(r"/api/feishu/bots/([^/]+)/select", path)
        if not match:
            self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)
            return
        try:
            result = self.data.select_feishu_bot(unquote(match.group(1)))
        except LookupError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
            return
        except (ValueError, OSError) as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
            return
        self._send_json(result)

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
        match = re.fullmatch(r"/api/hermes/sessions/([^/]+)", path)
        if not match:
            self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)
            return
        try:
            payload = self._read_json_body()
            if set(payload) != {"archived"}:
                raise ValueError("仅支持 archived 配置")
            result = self.data.set_hermes_session_archived(
                match.group(1), payload["archived"]
            )
        except LookupError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
            return
        except ValueError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
            return
        self._send_json(result)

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
        bot_match = re.fullmatch(r"/api/feishu/bots/([^/]+)", path)
        if bot_match:
            try:
                result = self.data.delete_feishu_bot(unquote(bot_match.group(1)))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ConfigConflictError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
                return
            except (ValueError, OSError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(result)
            return
        match = re.fullmatch(r"/api/hermes/sessions/([^/]+)", path)
        if not match:
            self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)
            return
        try:
            payload = self._read_json_body()
            result = self.data.delete_hermes_session(
                match.group(1), str(payload.get("confirm_id") or "")
            )
        except LookupError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
            return
        except ConfigConflictError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
            return
        except ValueError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
            return
        self._send_json(result)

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
    GATEWAY_ALERT_MONITOR.start()
    print(f"CaseAgent admin listening on http://{args.host}:{args.port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        GATEWAY_ALERT_MONITOR.stop()
        server.server_close()


if __name__ == "__main__":
    main()
