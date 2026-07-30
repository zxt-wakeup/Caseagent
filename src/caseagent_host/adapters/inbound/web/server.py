from __future__ import annotations

import argparse
import asyncio
import hashlib
import hmac
import json
import logging
import os
import re
import secrets
import sys
import tempfile
import threading
import time
from datetime import datetime, timezone
from http import HTTPStatus
from http.cookies import SimpleCookie
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from types import SimpleNamespace
from typing import Any, Callable
from urllib.parse import parse_qs, urlencode, urlparse

from pydantic import ValidationError

from caseagent_host.runtime_paths import state_home


PROJECT_ROOT = Path(__file__).resolve().parents[5]
WEB_ROOT = PROJECT_ROOT / "apps" / "web" / "static"
STATE_HOME = state_home()
WEB_AUTH_PATH = STATE_HOME / "web_auth.json"
SESSION_COOKIE = "caseagent_web_session"
SESSION_TTL_SECONDS = 8 * 60 * 60

os.environ.setdefault("CASEAGENT_STATE_HOME", str(STATE_HOME))

from caseagent_host.casework.codex_runner import (  # noqa: E402
    CODEX_PATH,
    PROGRESS_PHASES,
    CodexCancelledError,
    CodexRunner,
    CodexRunnerError,
)
from caseagent_host.casework.reviewers import DEFAULT_CASE_REVIEWERS  # noqa: E402
from caseagent_host.casework.manual_review import (  # noqa: E402
    APPROVAL_RADIO_VALUES,
    create_manual_review_instance,
)
from caseagent_host.casework.models import CaseSubmission  # noqa: E402
from caseagent_host.casework.runtime_config import load_runtime_config  # noqa: E402
from caseagent_host.casework.raw_events import redact_codex_event  # noqa: E402
from caseagent_host.casework.web_history import (  # noqa: E402
    TERMINAL_STATUSES,
    WebCaseConflictError,
    WebCaseHistory,
)
from caseagent_host.casework.web_users import WebUserConflictError, WebUserStore  # noqa: E402

WEB_HISTORY_PATH = STATE_HOME / "web_cases.sqlite3"
WEB_USERS_PATH = STATE_HOME / "web_users.sqlite3"
WEB_MODELS = {"gpt-5.6-terra", "gpt-5.6-sol"}
WEB_REASONING_EFFORTS = {"medium", "high"}
logger = logging.getLogger(__name__)


class AuthConfigurationError(RuntimeError):
    pass


class CapacityError(RuntimeError):
    pass


class ManualReviewError(RuntimeError):
    pass


class FeishuOAuthError(RuntimeError):
    pass


class WebAuth:
    _ITERATIONS = 600_000

    def __init__(
        self, path: Path | None = None, users_path: Path | None = None
    ) -> None:
        self.path = path or WEB_AUTH_PATH
        self.users_path = users_path or (
            self.path.with_name("web_users.sqlite3") if path else WEB_USERS_PATH
        )
        self._lock = threading.Lock()

    def verify(self, username: str, password: str) -> bool:
        user = self.authenticate(username, password)
        return bool(user and user["status"] == "approved")

    def authenticate(self, username: str, password: str) -> dict[str, Any] | None:
        credential = self._load_or_bootstrap()
        store = WebUserStore(self.users_path)
        store.import_approved(
            username=str(credential["username"]),
            display_name=str(credential["username"]),
            salt=str(credential["salt"]),
            iterations=int(credential["iterations"]),
            password_hash=str(credential["password_hash"]),
        )
        return store.authenticate(username, password)

    def register(self, display_name: str, password: str) -> dict[str, Any]:
        self._load_or_bootstrap()
        return WebUserStore(self.users_path).register(display_name, password)

    def _load_or_bootstrap(self) -> dict[str, Any]:
        with self._lock:
            try:
                payload = json.loads(self.path.read_text(encoding="utf-8"))
            except FileNotFoundError:
                payload = self._bootstrap_payload()
                self._write(payload)
            except (OSError, json.JSONDecodeError):
                raise AuthConfigurationError("用户认证配置不可用") from None
            required = {"username", "salt", "iterations", "password_hash"}
            if not isinstance(payload, dict) or not required.issubset(payload):
                raise AuthConfigurationError("用户认证配置格式无效")
            return payload

    def _bootstrap_payload(self) -> dict[str, Any]:
        username = os.environ.get("CASEAGENT_WEB_USERNAME", "caseuser").strip()
        password = os.environ.get("CASEAGENT_WEB_PASSWORD", "")
        if not username or len(username) > 80 or len(password) < 8 or len(password) > 512:
            raise AuthConfigurationError(
                "首次启动必须配置 CASEAGENT_WEB_PASSWORD（至少 8 位）"
            )
        salt = secrets.token_bytes(16)
        return {
            "username": username,
            "salt": salt.hex(),
            "iterations": self._ITERATIONS,
            "password_hash": hashlib.pbkdf2_hmac(
                "sha256", password.encode("utf-8"), salt, self._ITERATIONS
            ).hex(),
        }

    def _write(self, payload: dict[str, Any]) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        handle, temporary_name = tempfile.mkstemp(
            prefix=".web-auth-", suffix=".json", dir=self.path.parent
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


class WebSessions:
    def __init__(self) -> None:
        self._sessions: dict[str, dict[str, Any]] = {}
        self._lock = threading.Lock()

    def create(
        self, username: str, display_name: str | None = None
    ) -> tuple[str, dict[str, Any]]:
        token = secrets.token_urlsafe(32)
        session = {
            "username": username,
            "display_name": display_name or username,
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
            value = self._sessions.get(token)
            return dict(value) if value else None

    def delete(self, token: str | None) -> None:
        if token:
            with self._lock:
                self._sessions.pop(token, None)

    def _purge_locked(self) -> None:
        now = time.time()
        for token in [key for key, value in self._sessions.items() if value["expires_at"] <= now]:
            self._sessions.pop(token, None)


class WebCaseJobs:
    """Run fixed CaseAgent submissions and expose only user-safe progress."""

    def __init__(
        self,
        *,
        history: WebCaseHistory,
        runner_factory: Callable[[Any], CodexRunner] | None = None,
        config_loader: Callable[[], Any] = load_runtime_config,
    ) -> None:
        self._runner_factory = runner_factory or (
            lambda config: CodexRunner(
                model=config.model,
                reasoning_effort=config.reasoning_effort,
                timeout_seconds=config.timeout_seconds,
            )
        )
        self._config_loader = config_loader
        self.history = history
        self._controls: dict[str, tuple[asyncio.AbstractEventLoop, asyncio.Event]] = {}
        self._lock = threading.Lock()

    def recover_startup(self) -> int:
        recovered = self.history.recover_interrupted()
        self._drain_waiting()
        return recovered

    def start(
        self, owner: str, payload: dict[str, Any], *, idempotency_key: str
    ) -> tuple[dict[str, Any], bool]:
        allowed = {
            "occurred_on", "store", "material", "anomaly", "trace_target",
            "model", "reasoning_effort",
        }
        if set(payload) - allowed:
            raise ValueError("Case 包含不支持的字段")
        config = self._config_loader()
        model = self._selected_model(payload.get("model"), default=config.model)
        reasoning_effort = self._selected_effort(
            payload.get("reasoning_effort"),
            default=getattr(config, "reasoning_effort", "medium"),
        )
        submission_payload = {
            key: value for key, value in payload.items()
            if key in {"occurred_on", "store", "material", "anomaly", "trace_target"}
        }
        try:
            submission = CaseSubmission.model_validate(submission_payload)
        except ValidationError as exc:
            detail = exc.errors(include_url=False)[0]
            field = ".".join(str(part) for part in detail.get("loc", ()))
            raise ValueError(f"Case 字段无效：{field or '请求内容'}") from None

        if not config.enabled:
            raise CapacityError("CaseAgent 当前已停用")
        try:
            job, created = self.history.create(
                job_id=f"web-{secrets.token_hex(8)}",
                owner=owner,
                model=model,
                reasoning_effort=reasoning_effort,
                submission=submission.model_dump(mode="json"),
                idempotency_key=idempotency_key,
                max_concurrent=config.max_concurrent,
                user_message=submission.anomaly,
            )
        except WebCaseConflictError as exc:
            raise CapacityError(str(exc)) from None
        if not created:
            return job, False
        try:
            self._start_thread(
                job["id"], submission,
                self._runner_config(config, model, reasoning_effort),
            )
        except RuntimeError:
            self.history.update(
                job["id"],
                status="failed",
                phase="任务启动失败",
                error="归因任务无法启动，请稍后重试",
                completed_at=datetime.now(timezone.utc).isoformat(),
            )
            raise CapacityError("归因任务无法启动，请稍后重试") from None
        return self.get(owner, job["id"]), True

    def list(self, owner: str, *, limit: int = 50, offset: int = 0) -> dict[str, Any]:
        payload = self.history.list(
            owner=owner, limit=limit, offset=offset, roots_only=True
        )
        payload["items"] = [self._user_view(item) for item in payload["items"]]
        return payload

    def get(self, owner: str, job_id: str) -> dict[str, Any]:
        if not re.fullmatch(r"web-[a-f0-9]{16}", job_id):
            raise LookupError("归因任务不存在")
        return self._user_view(self.history.get(job_id, owner=owner))

    def cancel(self, owner: str, job_id: str) -> dict[str, Any]:
        job = self.history.request_cancel(job_id, owner=owner)
        with self._lock:
            control = self._controls.get(job_id)
        if control:
            loop, event = control
            loop.call_soon_threadsafe(event.set)
        return self.get(owner, job_id)

    def archive(self, owner: str, job_id: str) -> dict[str, Any]:
        return self._user_view(self.history.archive_for_owner(job_id, owner))

    def rate(
        self, owner: str, job_id: str, score: Any, feedback: Any = None
    ) -> dict[str, Any]:
        if isinstance(score, bool) or not isinstance(score, int):
            raise ValueError("评分必须是整数")
        if feedback is not None and not isinstance(feedback, str):
            raise ValueError("评价建议必须是文本")
        return self._user_view(
            self.history.rate_conversation(
                job_id, score, feedback=feedback, owner=owner
            )
        )

    def conversation(self, owner: str, job_id: str) -> dict[str, Any]:
        payload = self.history.conversation(job_id, owner=owner)
        payload.pop("owner", None)
        payload["turns"] = [self._user_view(turn) for turn in payload["turns"]]
        return payload

    def events(self, owner: str, job_id: str, *, limit: int = 500) -> dict[str, Any]:
        return self.history.list_codex_events(job_id, owner=owner, limit=limit)

    def export(self, owner: str, job_id: str) -> dict[str, Any]:
        return self.history.export_conversation(job_id, owner=owner)

    def followup(
        self,
        owner: str,
        job_id: str,
        message: str,
        *,
        idempotency_key: str,
        model: str | None = None,
        reasoning_effort: str | None = None,
    ) -> tuple[dict[str, Any], bool]:
        message = str(message).strip()
        if not message or len(message) > 2000:
            raise ValueError("追问内容长度无效")
        conversation = self.history.conversation(job_id, owner=owner)
        root = conversation["turns"][0]
        latest = conversation["turns"][-1]
        original = root["submission"]
        if conversation["conclusion_score"] is not None:
            raise CapacityError("本次 Case 已完成评价，不能继续追问")
        if not self.history.codex_thread_id(root["id"]) and not self.history.has_active_turn(
            root["id"]
        ):
            raise ValueError("该历史归因未保留 Codex 会话，请新建归因后再追问")
        submission = CaseSubmission(
            occurred_on=original["occurred_on"],
            store=original["store"],
            material=original["material"],
            anomaly=message,
            trace_target=original.get("trace_target"),
        )
        config = self._config_loader()
        if not config.enabled:
            raise CapacityError("CaseAgent 当前已停用")
        selected_model = self._selected_model(model, default=latest["model"])
        selected_effort = self._selected_effort(
            reasoning_effort, default=latest.get("reasoning_effort", "high")
        )
        try:
            turn, created = self.history.create_followup(
                job_id=f"web-{secrets.token_hex(8)}",
                owner=owner,
                conversation_id=root["id"],
                model=selected_model,
                reasoning_effort=selected_effort,
                submission=submission.model_dump(mode="json"),
                idempotency_key=idempotency_key,
                max_concurrent=config.max_concurrent,
                user_message=message,
            )
        except WebCaseConflictError as exc:
            raise CapacityError(str(exc)) from None
        if created and turn["status"] == "queued":
            self._start_thread(
                turn["id"], submission,
                self._runner_config(config, selected_model, selected_effort),
            )
        return self._user_view(self.history.get(turn["id"])), created

    def _start_thread(self, job_id: str, submission: CaseSubmission, config: Any) -> None:
        threading.Thread(
            target=self._run,
            args=(job_id, submission, config),
            daemon=True,
            name=f"web-case-{job_id[-8:]}",
        ).start()

    def _start_next(self, root_id: str) -> bool:
        config = self._config_loader()
        turn = self.history.claim_next_waiting(root_id, config.max_concurrent)
        if turn:
            self._start_thread(
                turn["id"], CaseSubmission.model_validate(turn["submission"]),
                self._runner_config(
                    config, turn["model"], turn.get("reasoning_effort", "high")
                ),
            )
            return True
        return False

    def _drain_waiting(self) -> None:
        for root_id in self.history.waiting_roots():
            self._start_next(root_id)

    @staticmethod
    def _user_view(job: dict[str, Any]) -> dict[str, Any]:
        return {key: value for key, value in job.items() if key != "owner"}

    @staticmethod
    def _selected_model(value: Any, *, default: str) -> str:
        if value is None:
            return str(default)
        selected = str(value).strip().lower()
        if selected not in WEB_MODELS:
            raise ValueError("模型仅支持 gpt-5.6-terra 或 gpt-5.6-sol")
        return selected

    @staticmethod
    def _selected_effort(value: Any, *, default: str = "high") -> str:
        selected = str(default if value is None else value).strip().lower()
        if selected not in WEB_REASONING_EFFORTS:
            raise ValueError("模型强度仅支持 medium 或 high")
        return selected

    @staticmethod
    def _runner_config(config: Any, model: str, reasoning_effort: str) -> Any:
        return SimpleNamespace(
            model=model,
            reasoning_effort=reasoning_effort,
            timeout_seconds=config.timeout_seconds,
        )

    def _run(self, job_id: str, submission: CaseSubmission, config: Any) -> None:
        turn = self.history.get(job_id)
        root_id = turn["root_id"]
        is_followup = int(turn["turn_number"]) > 1
        resume_thread_id = self.history.codex_thread_id(root_id) if is_followup else None
        event_buffer: list[tuple[str, dict[str, Any]]] = []
        last_event_flush = time.monotonic()

        def flush_events() -> None:
            nonlocal last_event_flush
            if not event_buffer:
                return
            batch = list(event_buffer)
            self.history.append_codex_events(job_id, batch)
            del event_buffer[: len(batch)]
            last_event_flush = time.monotonic()

        async def execute() -> Any:
            if is_followup and resume_thread_id is None:
                raise CodexRunnerError("原 Codex 归因会话不可用，请新建归因")
            loop = asyncio.get_running_loop()
            cancel_event = asyncio.Event()

            async def monitor_cancel_request() -> None:
                while not cancel_event.is_set():
                    if self.history.cancel_requested(job_id):
                        cancel_event.set()
                        return
                    await asyncio.sleep(0.5)

            with self._lock:
                self._controls[job_id] = (loop, cancel_event)
            if self.history.cancel_requested(job_id):
                cancel_event.set()
            monitor = asyncio.create_task(monitor_cancel_request())
            try:
                return await self._runner_factory(config).run(
                    submission,
                    on_progress=on_progress,
                    on_event=on_event,
                    on_thread_started=on_thread_started,
                    cancel_event=cancel_event,
                    persist_session=True,
                    resume_thread_id=resume_thread_id,
                    prompt=turn["user_message"] if is_followup else None,
                    strict_events=True,
                )
            finally:
                try:
                    flush_events()
                except Exception:
                    raise CodexRunnerError("Codex 归因日志持久化失败") from None
                monitor.cancel()
                await asyncio.gather(monitor, return_exceptions=True)
                with self._lock:
                    self._controls.pop(job_id, None)

        self.history.update(
            job_id,
            status="running",
            phase=PROGRESS_PHASES[0],
            progress=10,
            codex_started_at=datetime.now(timezone.utc).isoformat(),
        )

        def on_progress(phase: str) -> None:
            try:
                index = PROGRESS_PHASES.index(phase)
            except ValueError:
                index = 0
            progress = min(
                90,
                15 + round(index / max(1, len(PROGRESS_PHASES) - 1) * 75),
            )
            self.history.append_phase(job_id, phase, progress)

        def on_event(event: dict[str, Any]) -> None:
            event_buffer.append(
                (
                    datetime.now(timezone.utc).isoformat(),
                    redact_codex_event(event),
                )
            )
            event_type = str(event.get("type") or "")
            if (
                len(event_buffer) >= 16
                or event_type in {"thread.started", "turn.completed"}
                or time.monotonic() - last_event_flush >= 0.25
            ):
                flush_events()

        def on_thread_started(thread_id: str) -> None:
            try:
                self.history.bind_codex_thread(root_id, thread_id)
            except (LookupError, WebCaseConflictError):
                raise CodexRunnerError("Codex 会话初始化失败") from None

        completed = False
        try:
            result = asyncio.run(execute())
        except CodexCancelledError:
            completed_at = datetime.now(timezone.utc).isoformat()
            self.history.update(
                job_id,
                status="cancelled",
                phase="归因已取消",
                error=None,
                completed_at=completed_at,
                codex_completed_at=completed_at,
            )
        except CodexRunnerError as exc:
            completed_at = datetime.now(timezone.utc).isoformat()
            self.history.update(
                job_id,
                status="failed",
                phase="归因执行失败",
                error=str(exc),
                completed_at=completed_at,
                codex_completed_at=completed_at,
            )
        except Exception:
            completed_at = datetime.now(timezone.utc).isoformat()
            self.history.update(
                job_id,
                status="failed",
                phase="归因服务异常",
                error="归因服务暂时不可用",
                completed_at=completed_at,
                codex_completed_at=completed_at,
            )
        else:
            completed_at = datetime.now(timezone.utc).isoformat()
            updated = self.history.update(
                job_id,
                status="completed",
                phase="归因完成",
                progress=100,
                result={"reasons": result.reasons},
                completed_at=completed_at,
                codex_completed_at=completed_at,
            )
            completed = updated["status"] == "completed"
        finally:
            try:
                if not completed:
                    self.history.interrupt_waiting(root_id)
                self._drain_waiting()
            except Exception:
                pass


class WebManualReviews:
    """Submit one completed workbench turn to the configured Feishu approval."""

    def __init__(
        self,
        jobs: WebCaseJobs,
        *,
        client_factory: Callable[[], Any] | None = None,
        user_store: WebUserStore | None = None,
        feishu_users_loader: Callable[[], list[dict[str, str]]] | None = None,
    ) -> None:
        self.jobs = jobs
        self._client_factory = client_factory or self._build_client
        self.user_store = user_store or WebUserStore(WEB_USERS_PATH)
        self._feishu_users_loader = feishu_users_loader
        self._client = None
        self._feishu_users_cache: tuple[float, list[dict[str, str]]] | None = None
        self._instances: dict[str, str] = {}
        self._lock = threading.Lock()

    def options(self) -> dict[str, Any]:
        with self._lock:
            users = self._feishu_users()
            return {
                "problem_types": list(APPROVAL_RADIO_VALUES["problem_type"]),
                "historical_options": list(APPROVAL_RADIO_VALUES["is_history"]),
                "handlers": users,
            }

    def submit(
        self,
        owner: str,
        display_name: str,
        job_id: str,
        payload: dict[str, Any],
    ) -> dict[str, Any]:
        expected = {
            "problem_type",
            "is_historical_similar",
            "case_handler_open_id",
            "case_content",
            "ai_answer",
        }
        if set(payload) != expected:
            raise ValueError("人工排查请求字段无效")
        job = self.jobs.get(owner, job_id)
        if job.get("status") != "completed" or not job.get("result"):
            raise ValueError("仅已完成的归因记录可发起人工排查")

        problem_type = str(payload["problem_type"] or "").strip()
        is_historical = str(payload["is_historical_similar"] or "").strip()
        handler = str(payload["case_handler_open_id"] or "").strip()
        case_content = str(payload["case_content"] or "").strip()
        ai_answer = str(payload["ai_answer"] or "").strip()
        if problem_type not in APPROVAL_RADIO_VALUES["problem_type"]:
            raise ValueError("问题类型无效")
        if is_historical not in APPROVAL_RADIO_VALUES["is_history"]:
            raise ValueError("历史同类问题选项无效")
        if not case_content or len(case_content) > 12000:
            raise ValueError("Case 内容长度无效")
        if not ai_answer or len(ai_answer) > 12000:
            raise ValueError("AI 回答长度无效")

        with self._lock:
            existing = self._instances.get(job_id)
            if existing:
                return {"instance_code": existing, "created": False}
            client = self._client
            if client is None:
                client = self._client_factory()
                self._client = client
            feishu_users = self._feishu_users()
            if handler not in {user["open_id"] for user in feishu_users}:
                raise ValueError("Case 处理人无效")
            open_id = self._resolve_open_id(owner)

            async def call(function: Callable[..., Any], request: Any) -> Any:
                return function(request)

            success, instance_code, error = asyncio.run(
                create_manual_review_instance(
                    client,
                    open_id=open_id,
                    problem_type=problem_type,
                    is_historical_similar=is_historical,
                    case_handler_open_id=handler,
                    case_text=case_content,
                    ai_answer=ai_answer,
                    job_id=job_id,
                    run_blocking=call,
                )
            )
            if not success:
                raise ManualReviewError(error or "人工排查审批提交失败")
            self._instances[job_id] = instance_code
            return {"instance_code": instance_code, "created": True}

    def _resolve_open_id(self, owner: str) -> str:
        try:
            account = self.user_store.get(owner)
        except LookupError:
            account = {}
        linked = str(account.get("feishu_open_id") or "").strip()
        source = str(account.get("feishu_binding_source") or "").strip()
        if linked.startswith("ou_") and source in {"oauth", "admin"}:
            return linked
        raise ManualReviewError("当前工作台账号尚未绑定飞书身份，请先完成飞书授权。")

    def _feishu_users(self, *, force_refresh: bool = False) -> list[dict[str, str]]:
        if (
            not force_refresh
            and self._feishu_users_cache
            and time.monotonic() - self._feishu_users_cache[0] < 300
        ):
            return self._feishu_users_cache[1]
        if self._feishu_users_loader is not None:
            users = self._feishu_users_loader()
        else:
            users = self._load_feishu_users()
        normalized = sorted(
            {
                (str(user.get("name") or "").strip(), str(user.get("open_id") or "").strip())
                for user in users
                if str(user.get("name") or "").strip()
                and str(user.get("open_id") or "").startswith("ou_")
            },
            key=lambda item: item[0],
        )
        if not normalized:
            normalized = list(DEFAULT_CASE_REVIEWERS)
        result = [{"name": name, "open_id": open_id} for name, open_id in normalized]
        self._feishu_users_cache = (time.monotonic(), result)
        return result

    def _load_feishu_users(self) -> list[dict[str, str]]:
        from lark_oapi.api.contact.v3 import GetUserRequest, ListScopeRequest

        client = self._client
        if client is None:
            client = self._client_factory()
            self._client = client
        open_ids: list[str] = []
        page_token = ""
        while True:
            builder = (
                ListScopeRequest.builder()
                .user_id_type("open_id")
                .page_size(100)
            )
            if page_token:
                builder = builder.page_token(page_token)
            response = client.contact.v3.scope.list(builder.build())
            if not response or not response.success():
                raise ManualReviewError("飞书用户范围读取失败，无法发起人工排查。")
            data = getattr(response, "data", None)
            open_ids.extend(str(item) for item in (getattr(data, "user_ids", None) or []))
            if not getattr(data, "has_more", False):
                break
            page_token = str(getattr(data, "page_token", "") or "")
            if not page_token:
                break

        users = []
        for open_id in dict.fromkeys(open_ids):
            request = (
                GetUserRequest.builder()
                .user_id(open_id)
                .user_id_type("open_id")
                .build()
            )
            response = client.contact.v3.user.get(request)
            if not response or not response.success():
                continue
            user = getattr(getattr(response, "data", None), "user", None)
            name = str(getattr(user, "name", "") or "").strip()
            resolved = str(getattr(user, "open_id", "") or open_id).strip()
            if name and resolved.startswith("ou_"):
                users.append({"name": name, "open_id": resolved})
        return users

    @staticmethod
    def _feishu_values() -> dict[str, str]:
        values: dict[str, str] = {}
        try:
            for line in (STATE_HOME / ".env").read_text(encoding="utf-8").splitlines():
                stripped = line.strip()
                if stripped and not stripped.startswith("#") and "=" in stripped:
                    key, value = stripped.split("=", 1)
                    values[key.strip()] = value.strip()
        except OSError:
            pass
        return values

    @staticmethod
    def _build_client() -> Any:
        values = WebManualReviews._feishu_values()
        app_id = values.get("FEISHU_APP_ID") or os.environ.get("FEISHU_APP_ID")
        app_secret = values.get("FEISHU_APP_SECRET") or os.environ.get("FEISHU_APP_SECRET")
        if not app_id or not app_secret:
            raise ManualReviewError("飞书应用凭据未配置，无法发起人工排查。")
        import lark_oapi as lark

        configured_domain = (
            values.get("FEISHU_DOMAIN")
            or os.environ.get("FEISHU_DOMAIN")
            or "feishu"
        ).lower()
        domain = (
            lark.LARK_DOMAIN
            if configured_domain == "lark"
            else lark.FEISHU_DOMAIN
        )
        return (
            lark.Client.builder()
            .app_id(app_id)
            .app_secret(app_secret)
            .domain(domain)
            .enable_set_token(True)
            .log_level(lark.LogLevel.WARNING)
            .timeout(10)
            .build()
        )


class WebFeishuOAuth:
    def __init__(
        self,
        *,
        user_store: WebUserStore | None = None,
        client_factory: Callable[[], Any] | None = None,
    ) -> None:
        self.user_store = user_store or WebUserStore(WEB_USERS_PATH)
        self._client_factory = client_factory or WebManualReviews._build_client
        self._states: dict[str, tuple[str, str, float]] = {}
        self._lock = threading.Lock()

    def authorization_url(self, username: str, redirect_uri: str) -> str:
        values = WebManualReviews._feishu_values()
        app_id = values.get("FEISHU_APP_ID") or os.environ.get("FEISHU_APP_ID")
        if not app_id:
            raise FeishuOAuthError("飞书应用凭据未配置")
        state = secrets.token_urlsafe(32)
        with self._lock:
            now = time.time()
            self._states = {
                key: value for key, value in self._states.items() if value[2] > now
            }
            self._states[state] = (username, redirect_uri, now + 600)
        configured_domain = (
            values.get("FEISHU_DOMAIN")
            or os.environ.get("FEISHU_DOMAIN")
            or "feishu"
        ).lower()
        host = (
            "accounts.larksuite.com"
            if configured_domain == "lark"
            else "accounts.feishu.cn"
        )
        query = urlencode(
            {
                "app_id": app_id,
                "redirect_uri": redirect_uri,
                "scope": "contact:user.base:readonly",
                "state": state,
            }
        )
        return f"https://{host}/open-apis/authen/v1/authorize?{query}"

    def bind(self, username: str, *, state: str, code: str) -> dict[str, Any]:
        with self._lock:
            pending = self._states.pop(state, None)
        if not pending or pending[2] <= time.time() or pending[0] != username:
            raise FeishuOAuthError("飞书授权状态无效或已过期，请重新绑定")
        if not code:
            raise FeishuOAuthError("飞书未返回授权码")

        from lark_oapi.api.authen.v1 import (
            CreateOidcAccessTokenRequest,
            CreateOidcAccessTokenRequestBody,
            GetUserInfoRequest,
        )
        from lark_oapi.core.model import RequestOption

        client = self._client_factory()
        body = (
            CreateOidcAccessTokenRequestBody.builder()
            .grant_type("authorization_code")
            .code(code)
            .build()
        )
        token_response = client.authen.v1.oidc_access_token.create(
            CreateOidcAccessTokenRequest.builder().request_body(body).build()
        )
        if not token_response or not token_response.success():
            raise FeishuOAuthError(
                f"飞书授权码兑换失败：{getattr(token_response, 'msg', 'unknown')}"
            )
        access_token = str(
            getattr(getattr(token_response, "data", None), "access_token", "") or ""
        )
        if not access_token:
            raise FeishuOAuthError("飞书授权成功但未返回用户令牌")
        option = RequestOption.builder().user_access_token(access_token).build()
        try:
            user_response = client.authen.v1.user_info.get(
                GetUserInfoRequest.builder().build(), option
            )
        except Exception:
            logger.exception("飞书 OAuth 用户身份读取异常 username=%s", username)
            raise FeishuOAuthError("飞书用户身份读取失败，请重新授权") from None
        if not user_response or not user_response.success():
            raise FeishuOAuthError(
                f"飞书用户身份读取失败：{getattr(user_response, 'msg', 'unknown')}"
            )
        user = getattr(user_response, "data", None)
        open_id = str(getattr(user, "open_id", "") or "").strip()
        name = str(getattr(user, "name", "") or "").strip()
        if not open_id.startswith("ou_") or not name:
            raise FeishuOAuthError("飞书返回的用户身份不完整")
        try:
            return self.user_store.link_feishu(
                username,
                open_id=open_id,
                feishu_name=name,
                source="oauth",
            )
        except WebUserConflictError:
            raise FeishuOAuthError("该飞书身份已绑定其他工作台账号") from None


class WebHandler(SimpleHTTPRequestHandler):
    auth = WebAuth()
    sessions = WebSessions()
    jobs: WebCaseJobs | Any = None
    manual_reviews: WebManualReviews | Any = None
    feishu_oauth: WebFeishuOAuth | Any = None
    _login_attempts: dict[str, list[float]] = {}
    _login_lock = threading.Lock()

    def __init__(self, *args: Any, **kwargs: Any) -> None:
        super().__init__(*args, directory=str(WEB_ROOT), **kwargs)

    def end_headers(self) -> None:
        if urlparse(self.path).path in {"/", "/index.html", "/app.js", "/app.css"}:
            self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path
        if path == "/health/live":
            self._send_json({"ok": True})
            return
        if path in {
            "/login.html", "/login.js", "/login.css", "/register.html",
            "/register.js", "/favicon.svg",
        }:
            if path == "/login.html" and self._current_session():
                self._redirect("/")
                return
            super().do_GET()
            return
        if path == "/api/auth/session":
            session = self._require_auth()
            if session:
                account = WebUserStore(self.auth.users_path).get(session["username"])
                self._send_json(
                    {
                        "username": session["display_name"],
                        "user_id": session["username"],
                        "feishu_bound": bool(
                            account.get("feishu_open_id")
                            and account.get("feishu_binding_source") in {"oauth", "admin"}
                        ),
                        "feishu_name": account.get("feishu_name"),
                        "csrf": session["csrf"],
                    }
                )
            return
        if path == "/api/auth/feishu/callback":
            session = self._require_auth()
            if not session:
                return
            query = parse_qs(parsed.query)
            try:
                self._feishu_oauth().bind(
                    session["username"],
                    state=query.get("state", [""])[0],
                    code=query.get("code", [""])[0],
                )
            except (FeishuOAuthError, ValueError, LookupError) as exc:
                self.log_error("Feishu OAuth binding failed: %s", exc)
                self._redirect("/?feishu_binding=error")
                return
            self._redirect("/?feishu_binding=success")
            return
        session = self._require_auth()
        if not session:
            return
        if path == "/api/health/ready":
            ready = bool(
                self.jobs
                and load_runtime_config().enabled
                and os.access(CODEX_PATH, os.X_OK)
                and (PROJECT_ROOT / "src" / "caseagent").is_dir()
            )
            self._send_json({"ready": ready}, status=HTTPStatus.OK if ready else HTTPStatus.SERVICE_UNAVAILABLE)
            return
        if path == "/api/auth/feishu/start":
            try:
                url = self._feishu_oauth().authorization_url(
                    session["username"], self._feishu_oauth_redirect_uri()
                )
            except FeishuOAuthError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.SERVICE_UNAVAILABLE)
                return
            self._redirect(url)
            return
        if path == "/api/cases":
            query = parse_qs(parsed.query)
            try:
                payload = self._jobs().list(
                    session["username"],
                    limit=int(query.get("limit", ["50"])[0]),
                    offset=int(query.get("offset", ["0"])[0]),
                )
            except (TypeError, ValueError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(payload)
            return
        if path == "/api/manual-review/options":
            self._send_json(self._manual_reviews().options())
            return
        conversation_match = re.fullmatch(
            r"/api/cases/(web-[a-f0-9]{16})/conversation", path
        )
        if conversation_match:
            try:
                payload = self._jobs().conversation(
                    session["username"], conversation_match.group(1)
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(payload)
            return
        export_match = re.fullmatch(
            r"/api/cases/(web-[a-f0-9]{16})/export", path
        )
        if export_match:
            try:
                payload = self._jobs().export(
                    session["username"], export_match.group(1)
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(payload)
            return
        events_match = re.fullmatch(
            r"/api/cases/(web-[a-f0-9]{16})/events", path
        )
        if events_match:
            query = parse_qs(parsed.query)
            try:
                payload = self._jobs().events(
                    session["username"],
                    events_match.group(1),
                    limit=int(query.get("limit", ["500"])[0]),
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(payload)
            return
        match = re.fullmatch(r"/api/cases/(web-[a-f0-9]{16})", path)
        if match:
            try:
                payload = self._jobs().get(session["username"], match.group(1))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(payload)
            return
        if path.startswith("/api/"):
            self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)
            return
        if path not in {"/", "/index.html", "/app.js", "/app.css"}:
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        super().do_GET()

    def do_POST(self) -> None:  # noqa: N802
        path = urlparse(self.path).path
        if path == "/api/auth/login":
            self._handle_login()
            return
        if path == "/api/auth/register":
            self._handle_register()
            return
        session = self._require_auth(write=True)
        if not session:
            return
        if path == "/api/auth/logout":
            self.sessions.delete(self._session_token())
            self._send_json(
                {"ok": True}, headers={"Set-Cookie": self._expired_session_cookie()}
            )
            return
        if path == "/api/cases":
            try:
                idempotency_key = self.headers.get("Idempotency-Key", "").strip()
                if not idempotency_key:
                    idempotency_key = secrets.token_urlsafe(18)
                if not re.fullmatch(r"[A-Za-z0-9._:-]{8,128}", idempotency_key):
                    raise ValueError("Idempotency-Key 格式无效")
                result, created = self._jobs().start(
                    session["username"],
                    self._read_json_body(),
                    idempotency_key=idempotency_key,
                )
            except CapacityError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
                return
            except (ValueError, json.JSONDecodeError, UnicodeDecodeError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            self._send_json(
                result, status=HTTPStatus.CREATED if created else HTTPStatus.OK
            )
            return
        followup_match = re.fullmatch(
            r"/api/cases/(web-[a-f0-9]{16})/followups", path
        )
        if followup_match:
            try:
                idempotency_key = self.headers.get("Idempotency-Key", "").strip()
                if not re.fullmatch(r"[A-Za-z0-9._:-]{8,128}", idempotency_key):
                    raise ValueError("Idempotency-Key 格式无效")
                body = self._read_json_body()
                if (
                    set(body) - {"message", "model", "reasoning_effort"}
                    or "message" not in body
                ):
                    raise ValueError("追问请求字段无效")
                result, created = self._jobs().followup(
                    session["username"],
                    followup_match.group(1),
                    str(body["message"]),
                    idempotency_key=idempotency_key,
                    model=body.get("model"),
                    reasoning_effort=body.get("reasoning_effort"),
                )
            except CapacityError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
                return
            except (ValueError, json.JSONDecodeError, UnicodeDecodeError) as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(
                result, status=HTTPStatus.CREATED if created else HTTPStatus.OK
            )
            return
        cancel_match = re.fullmatch(r"/api/cases/(web-[a-f0-9]{16})/cancel", path)
        if cancel_match:
            try:
                result = self._jobs().cancel(session["username"], cancel_match.group(1))
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            self._send_json(result, status=HTTPStatus.ACCEPTED)
            return
        rating_match = re.fullmatch(r"/api/cases/(web-[a-f0-9]{16})/rating", path)
        if rating_match:
            try:
                body = self._read_json_body()
                if "score" not in body or set(body) - {"score", "feedback"}:
                    raise ValueError("评分请求字段无效")
                result = self._jobs().rate(
                    session["username"], rating_match.group(1), body["score"],
                    body.get("feedback"),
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
        manual_review_match = re.fullmatch(
            r"/api/cases/(web-[a-f0-9]{16})/manual-review", path
        )
        if manual_review_match:
            try:
                result = self._manual_reviews().submit(
                    session["username"],
                    session["display_name"],
                    manual_review_match.group(1),
                    self._read_json_body(),
                )
            except LookupError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
                return
            except ValueError as exc:
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
                return
            except ManualReviewError as exc:
                self.log_error(
                    "Manual review failed job_id=%s owner=%s error=%s",
                    manual_review_match.group(1),
                    session["username"],
                    exc,
                )
                self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_GATEWAY)
                return
            self._send_json(
                result,
                status=HTTPStatus.CREATED if result["created"] else HTTPStatus.OK,
            )
            return
        self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)

    def do_DELETE(self) -> None:  # noqa: N802
        session = self._require_auth(write=True)
        if not session:
            return
        path = urlparse(self.path).path
        match = re.fullmatch(r"/api/cases/(web-[a-f0-9]{16})", path)
        if not match:
            self._send_json({"error": "接口不存在"}, status=HTTPStatus.NOT_FOUND)
            return
        try:
            result = self._jobs().archive(session["username"], match.group(1))
        except LookupError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
            return
        except WebCaseConflictError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
            return
        self._send_json({"ok": True, "archived": True, "id": result["id"]})

    def do_HEAD(self) -> None:  # noqa: N802
        path = urlparse(self.path).path
        if path not in {"/login.html", "/login.js", "/login.css", "/register.html", "/register.js", "/favicon.svg"} and not self._require_auth():
            return
        if path not in {
            "/", "/index.html", "/app.js", "/app.css",
            "/login.html", "/login.js", "/login.css",
            "/register.html", "/register.js",
            "/favicon.svg",
        }:
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        super().do_HEAD()

    def _handle_login(self) -> None:
        address = self.client_address[0]
        if self._login_rate_limited(address):
            self._send_json(
                {"error": "登录失败次数过多，请 5 分钟后重试"},
                status=HTTPStatus.TOO_MANY_REQUESTS,
            )
            return
        user = None
        try:
            payload = self._read_json_body()
            username = str(payload.get("username") or "")
            password = str(payload.get("password") or "")
            if len(username) > 80 or len(password) > 512:
                raise ValueError("登录信息无效")
            user = self.auth.authenticate(username, password)
            valid = bool(user and user["status"] == "approved")
        except AuthConfigurationError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.SERVICE_UNAVAILABLE)
            return
        except (ValueError, OSError):
            valid = False
        if user and user["status"] != "approved":
            messages = {
                "pending": "注册申请正在等待管理员审批",
                "rejected": "注册申请未通过，请联系管理员",
                "disabled": "账号已停用，请联系管理员",
            }
            self._send_json(
                {"error": messages.get(user["status"], "账号当前不可登录")},
                status=HTTPStatus.FORBIDDEN,
            )
            return
        if not valid:
            self._record_login_failure(address)
            time.sleep(0.25)
            self._send_json(
                {"error": "用户名或密码错误"}, status=HTTPStatus.UNAUTHORIZED
            )
            return
        self._clear_login_failures(address)
        history = getattr(self._jobs(), "history", None)
        if history is not None:
            history.reassign_owner(username, user["username"])
        token, session = self.sessions.create(
            user["username"], user["display_name"]
        )
        self._send_json(
            {
                "username": user["display_name"],
                "user_id": user["username"],
                "csrf": session["csrf"],
            },
            headers={"Set-Cookie": self._session_cookie(token)},
        )

    def _handle_register(self) -> None:
        try:
            payload = self._read_json_body()
            if set(payload) != {"display_name", "password"}:
                raise ValueError("注册信息字段无效")
            user = self.auth.register(
                str(payload["display_name"]),
                str(payload["password"]),
            )
        except WebUserConflictError as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.CONFLICT)
            return
        except (AuthConfigurationError, ValueError, OSError) as exc:
            self._send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
            return
        self._send_json(
            {"display_name": user["display_name"], "status": user["status"]},
            status=HTTPStatus.CREATED,
        )

    def _read_json_body(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0"))
        if length < 1 or length > 64 * 1024:
            raise ValueError("请求体大小无效")
        payload = json.loads(self.rfile.read(length))
        if not isinstance(payload, dict):
            raise ValueError("请求体必须是对象")
        return payload

    def _current_session(self) -> dict[str, Any] | None:
        return self.sessions.get(self._session_token())

    def _jobs(self) -> WebCaseJobs:
        if self.jobs is None:
            raise RuntimeError("Web Case 服务未初始化")
        return self.jobs

    def _manual_reviews(self) -> WebManualReviews:
        if self.manual_reviews is None or getattr(self.manual_reviews, "jobs", None) is not self._jobs():
            self.__class__.manual_reviews = WebManualReviews(self._jobs())
        return self.manual_reviews

    def _feishu_oauth(self) -> WebFeishuOAuth:
        if self.feishu_oauth is None:
            self.__class__.feishu_oauth = WebFeishuOAuth(
                user_store=WebUserStore(self.auth.users_path)
            )
        return self.feishu_oauth

    def _feishu_oauth_redirect_uri(self) -> str:
        configured = str(os.environ.get("CASEAGENT_WEB_PUBLIC_URL") or "").strip()
        if configured:
            base = configured.rstrip("/")
        else:
            host = str(self.headers.get("Host") or "").strip()
            if not host or not re.fullmatch(r"[A-Za-z0-9.:[\]-]+", host):
                raise FeishuOAuthError("工作台访问地址无效")
            forwarded = str(self.headers.get("X-Forwarded-Proto") or "").lower()
            scheme = forwarded if forwarded in {"http", "https"} else "http"
            base = f"{scheme}://{host}"
        return f"{base}/api/auth/feishu/callback"

    def _require_auth(self, *, write: bool = False) -> dict[str, Any] | None:
        session = self._current_session()
        if not session:
            if urlparse(self.path).path.startswith("/api/"):
                self._send_json({"error": "请先登录"}, status=HTTPStatus.UNAUTHORIZED)
            else:
                self._redirect("/login.html")
            return None
        if write:
            supplied = self.headers.get("X-CSRF-Token", "")
            if not supplied or not hmac.compare_digest(supplied, session["csrf"]):
                self._send_json({"error": "CSRF 校验失败"}, status=HTTPStatus.FORBIDDEN)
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
        secure = "; Secure" if os.environ.get("CASEAGENT_WEB_COOKIE_SECURE") == "true" else ""
        return (
            f"{SESSION_COOKIE}={token}; Path=/; HttpOnly; SameSite=Lax; "
            f"Max-Age={SESSION_TTL_SECONDS}{secure}"
        )

    @staticmethod
    def _expired_session_cookie() -> str:
        return f"{SESSION_COOKIE}=; Path=/; HttpOnly; SameSite=Lax; Max-Age=0"

    def _redirect(self, location: str) -> None:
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
        self.send_header(
            "Content-Security-Policy",
            "default-src 'self'; style-src 'self'; script-src 'self'; "
            "img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'",
        )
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
    parser = argparse.ArgumentParser(description="CaseAgent user web server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=43868)
    args = parser.parse_args()
    WebHandler.jobs = WebCaseJobs(history=WebCaseHistory(WEB_HISTORY_PATH))
    WebHandler.manual_reviews = WebManualReviews(WebHandler.jobs)
    WebHandler.feishu_oauth = WebFeishuOAuth()
    for user in WebUserStore(WEB_USERS_PATH).list():
        WebHandler.jobs.history.reassign_owner(
            str(user["display_name"]), str(user["username"])
        )
    recovered = WebHandler.jobs.recover_startup()
    if recovered:
        print(f"Recovered {recovered} interrupted web case jobs", flush=True)
    server = ThreadingHTTPServer((args.host, args.port), WebHandler)
    print(f"CaseAgent web listening on http://{args.host}:{args.port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
