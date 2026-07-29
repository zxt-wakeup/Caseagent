from __future__ import annotations

import asyncio
import threading
import uuid
from dataclasses import dataclass, field
from enum import StrEnum
from time import monotonic, time
from typing import Callable

from .models import CaseSubmission, SessionIdentity


class ReserveResult(StrEnum):
    STARTED = "started"
    SESSION_BUSY = "session_busy"
    CAPACITY_BUSY = "capacity_busy"


@dataclass(slots=True)
class JobContext:
    job_id: str
    identity: SessionIdentity
    submission: CaseSubmission
    hermes_session_id: str
    created_at: float = field(default_factory=time)
    started_monotonic: float = field(default_factory=monotonic)
    stop_requested: bool = False
    finished: bool = False
    progress_message_id: str = ""
    interrupt: Callable[[], None] | None = None
    timer_tasks: list[asyncio.Task[object]] = field(default_factory=list)
    tool_events: list[str] = field(default_factory=list)
    read_paths: list[str] = field(default_factory=list)


class SessionRegistry:
    def __init__(self, global_limit: int = 4):
        if global_limit < 1:
            raise ValueError("global_limit must be positive")
        self._lock = threading.RLock()
        self._capacity = threading.BoundedSemaphore(global_limit)
        self._by_session: dict[str, JobContext] = {}
        self._by_job: dict[str, JobContext] = {}
        self._by_hermes_session: dict[str, JobContext] = {}

    def reserve(
        self,
        identity: SessionIdentity,
        submission: CaseSubmission,
        hermes_session_id: str,
    ) -> tuple[ReserveResult, JobContext | None]:
        if not hermes_session_id:
            raise ValueError("Hermes 会话 ID 不能为空")

        with self._lock:
            if (
                identity.session_key in self._by_session
                or hermes_session_id in self._by_hermes_session
            ):
                return ReserveResult.SESSION_BUSY, None
            if not self._capacity.acquire(blocking=False):
                return ReserveResult.CAPACITY_BUSY, None

            job = JobContext(
                job_id=uuid.uuid4().hex,
                identity=identity,
                submission=submission,
                hermes_session_id=hermes_session_id,
            )
            self._by_session[identity.session_key] = job
            self._by_job[job.job_id] = job
            self._by_hermes_session[hermes_session_id] = job
            return ReserveResult.STARTED, job

    def finish(self, job_id: str) -> bool:
        with self._lock:
            job = self._by_job.pop(job_id, None)
            if job is None:
                return False

            job.finished = True
            self._by_session.pop(job.identity.session_key, None)
            self._by_hermes_session.pop(job.hermes_session_id, None)
            self._capacity.release()
            return True

    def status(self, identity: SessionIdentity) -> JobContext | None:
        with self._lock:
            return self._by_session.get(identity.session_key)

    def request_stop(self, identity: SessionIdentity) -> bool:
        with self._lock:
            job = self._by_session.get(identity.session_key)
            if job is None or job.finished:
                return False
            job.stop_requested = True
            interrupt = job.interrupt

        if interrupt is not None:
            interrupt()
        return True

    def require_by_hermes_session(self, session_id: str) -> JobContext:
        with self._lock:
            job = self._by_hermes_session.get(session_id)
            if job is None or job.finished:
                raise PermissionError("当前工具调用没有有效的 CaseAgent 任务上下文")
            return job
