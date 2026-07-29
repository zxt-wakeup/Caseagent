from __future__ import annotations

import asyncio
from collections.abc import Awaitable, Callable
from typing import Any, Protocol

from caseagent_protocol import AttributionResult, CaseRequest, ProgressEvent


ProgressCallback = Callable[[ProgressEvent], Awaitable[None] | None]
RawEventCallback = Callable[[dict[str, Any]], None]
ThreadStartedCallback = Callable[[str], Awaitable[None] | None]


class CaseExecutor(Protocol):
    async def execute(
        self,
        request: CaseRequest,
        *,
        on_progress: ProgressCallback | None = None,
        on_raw_event: RawEventCallback | None = None,
        on_thread_started: ThreadStartedCallback | None = None,
        cancel_event: asyncio.Event | None = None,
        strict_events: bool = False,
    ) -> AttributionResult: ...

