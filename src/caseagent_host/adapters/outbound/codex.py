from __future__ import annotations

import asyncio
import inspect
import json
import os
import signal
import uuid
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from pydantic import ValidationError

from caseagent_protocol import (
    AttributionResult,
    CaseMode,
    CaseRequest,
    ProgressEvent,
)

from ...jobs.errors import ExecutionCancelled, ExecutionFailed, ExecutionTimeout
from ...jobs.executor_port import (
    ProgressCallback,
    RawEventCallback,
    ThreadStartedCallback,
)


PROGRESS_PHASES = (
    "正在启动归因任务",
    "正在加载 CaseAgent 入口与路由技能",
    "正在识别供应链业务链路",
    "正在查询门店与物料对象数据",
    "正在核验时间与数据粒度",
    "正在追溯业务代码",
    "正在交叉复核数据与代码证据",
    "正在生成归因结论",
)

_EVENT_PHASES = {
    "thread.started": PROGRESS_PHASES[0],
    "turn.started": PROGRESS_PHASES[1],
}
_ITEM_PHASES = {
    "reasoning": PROGRESS_PHASES[2],
    "mcp_tool_call": PROGRESS_PHASES[3],
    "agent_message": PROGRESS_PHASES[7],
}


@dataclass(frozen=True, slots=True)
class CodexSettings:
    codex_path: Path
    workdir: Path
    model: str
    reasoning_effort: str = "high"
    timeout_seconds: float = 15 * 60
    checkpoint_seconds: float = 5 * 60
    runtime_bin: Path | None = None
    compatibility_bin: Path | None = None
    runtime_root: Path | None = None

    def __post_init__(self) -> None:
        if not self.model.strip() or len(self.model) > 100:
            raise ValueError("model must be a valid name")
        if self.reasoning_effort not in {
            "minimal", "low", "medium", "high", "xhigh"
        }:
            raise ValueError("reasoning_effort is invalid")
        if self.timeout_seconds <= 0 or self.timeout_seconds > 2 * 60 * 60:
            raise ValueError("timeout_seconds is invalid")
        if self.checkpoint_seconds <= 0:
            raise ValueError("checkpoint_seconds is invalid")


class CodexExecutor:
    MAX_STDOUT_BYTES = 2 * 1024 * 1024
    MAX_STDERR_BYTES = 128 * 1024
    REAP_TIMEOUT_SECONDS = 3

    def __init__(self, settings: CodexSettings) -> None:
        self.settings = settings

    def command_for(self, request: CaseRequest) -> tuple[str, ...]:
        command = [
            str(self.settings.codex_path),
            "--sandbox",
            "workspace-write",
            "--ask-for-approval",
            "never",
            "--config",
            "sandbox_workspace_write.network_access=true",
            "--cd",
            str(self.settings.workdir),
            "exec",
        ]
        if request.mode is CaseMode.FOLLOWUP:
            command.append("resume")
        command.append("--json")
        if not request.persist_session and request.mode is CaseMode.INITIAL:
            command.append("--ephemeral")
        command.extend((
            "--model",
            self.settings.model,
            "--config",
            f'model_reasoning_effort="{self.settings.reasoning_effort}"',
            "--config",
            'service_tier="fast"',
            "--config",
            "features.fast_mode=true",
            "--skip-git-repo-check",
        ))
        if request.mode is CaseMode.FOLLOWUP:
            assert request.resume_thread_id is not None
            command.append(self._normalize_thread_id(request.resume_thread_id))
        command.append("-")
        return tuple(command)

    async def execute(
        self,
        request: CaseRequest,
        *,
        on_progress: ProgressCallback | None = None,
        on_raw_event: RawEventCallback | None = None,
        on_thread_started: ThreadStartedCallback | None = None,
        cancel_event: asyncio.Event | None = None,
        strict_events: bool = False,
    ) -> AttributionResult:
        settings = self.settings
        if not settings.codex_path.is_file() or not os.access(
            settings.codex_path, os.X_OK
        ):
            raise ExecutionFailed("Codex CLI is unavailable")
        if not settings.workdir.is_dir():
            raise ExecutionFailed("CaseAgent workdir is unavailable")

        try:
            process = await asyncio.create_subprocess_exec(
                *self.command_for(request),
                cwd=settings.workdir,
                env=self._subprocess_env(),
                stdin=asyncio.subprocess.PIPE,
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.PIPE,
                start_new_session=True,
                limit=self.MAX_STDOUT_BYTES,
            )
        except (OSError, ValueError):
            raise ExecutionFailed("Codex CLI failed to start") from None

        prompt = request.prompt if request.prompt is not None else self._build_prompt(request)
        if not prompt.strip():
            await self._stop_process(process)
            raise ExecutionFailed("attribution prompt is empty")
        assert process.stdin is not None
        process.stdin.write(prompt.encode("utf-8"))
        await process.stdin.drain()
        process.stdin.close()

        stderr_task = asyncio.create_task(self._drain_stderr(process))
        cancellation = cancel_event or asyncio.Event()
        cancel_task = asyncio.create_task(cancellation.wait())
        checkpoint_sent = False
        loop = asyncio.get_running_loop()
        deadline = loop.time() + settings.timeout_seconds
        checkpoint_at = loop.time() + settings.checkpoint_seconds
        final_text: str | None = None
        stdout_size = 0
        phases: set[str] = set()
        observed_thread_id: str | None = None
        sequence = 0

        try:
            assert process.stdout is not None
            while True:
                line_task = asyncio.create_task(process.stdout.readline())
                wake_at = min(deadline, checkpoint_at) if not checkpoint_sent else deadline
                done, _ = await asyncio.wait(
                    (line_task, cancel_task),
                    timeout=max(0.0, wake_at - loop.time()),
                    return_when=asyncio.FIRST_COMPLETED,
                )
                if cancel_task in done:
                    line_task.cancel()
                    await asyncio.gather(line_task, return_exceptions=True)
                    raise ExecutionCancelled("execution was cancelled")
                if line_task in done:
                    line = line_task.result()
                    if not line:
                        break
                    stdout_size += len(line)
                    if stdout_size > self.MAX_STDOUT_BYTES:
                        raise ExecutionFailed("Codex output exceeded the limit")
                    event, candidate = self._parse_event(line)
                    thread_id = self._thread_id(event)
                    if thread_id is not None:
                        if (
                            request.resume_thread_id is not None
                            and thread_id != request.resume_thread_id
                        ):
                            raise ExecutionFailed("Codex thread id mismatch")
                        if observed_thread_id is not None and thread_id != observed_thread_id:
                            raise ExecutionFailed("Codex thread id mismatch")
                        if observed_thread_id is None:
                            observed_thread_id = thread_id
                            await self._notify_thread(on_thread_started, thread_id)
                    self._notify_raw(on_raw_event, event, strict=strict_events)
                    if candidate is not None:
                        final_text = candidate
                    phase = self._phase_for_event(event)
                    if phase is not None and phase not in phases:
                        phases.add(phase)
                        sequence += 1
                        await self._notify_progress(
                            on_progress,
                            ProgressEvent(
                                request_id=request.request_id,
                                sequence=sequence,
                                phase=phase,
                            ),
                        )
                    continue

                line_task.cancel()
                await asyncio.gather(line_task, return_exceptions=True)
                now = loop.time()
                if now >= deadline:
                    raise ExecutionTimeout("execution timed out")
                if not checkpoint_sent and now >= checkpoint_at:
                    checkpoint_sent = True
                    sequence += 1
                    await self._notify_progress(
                        on_progress,
                        ProgressEvent(
                            request_id=request.request_id,
                            sequence=sequence,
                            phase="任务仍在分析，尚未形成可公开初判",
                        ),
                    )

            returncode = await process.wait()
            await stderr_task
            if returncode != 0:
                raise ExecutionFailed("execution failed")
            if (
                request.persist_session or request.mode is CaseMode.FOLLOWUP
            ) and observed_thread_id is None:
                raise ExecutionFailed("Codex session was not initialized")
            return self._validate_result(request, final_text)
        except BaseException:
            await self._stop_process(process)
            raise
        finally:
            cancel_task.cancel()
            stderr_task.cancel()
            await asyncio.gather(cancel_task, stderr_task, return_exceptions=True)

    def _subprocess_env(self) -> dict[str, str]:
        env = os.environ.copy()
        if self.settings.runtime_root is not None:
            runtime_root = self.settings.runtime_root
            cache_root = runtime_root / "cache"
            tmp_root = runtime_root / "tmp"
            lock_root = runtime_root / "locks"
            for directory in (runtime_root, cache_root, tmp_root, lock_root):
                directory.mkdir(parents=True, exist_ok=True, mode=0o700)
            env["CASEAGENT_RUNTIME_ROOT"] = str(runtime_root)
            env["XDG_CACHE_HOME"] = str(cache_root)
            env["TMPDIR"] = str(tmp_root)
        path_prefix = [
            str(path)
            for path in (
                self.settings.compatibility_bin,
                self.settings.runtime_bin,
            )
            if path is not None and path.is_dir()
        ]
        if path_prefix:
            current = env.get("PATH", "")
            env["PATH"] = os.pathsep.join((*path_prefix, current))
        return env

    @staticmethod
    def _build_prompt(request: CaseRequest) -> str:
        trace = (
            f"追溯字段/指标：{request.trace_target}\n"
            if request.trace_target
            else ""
        )
        return (
            "任务类型：新的供应链 Case 归因，不是代码开发。\n"
            "执行策略：严格使用 skills/case-attribution/SKILL.md 的首轮快速通道；"
            "先只执行 profile 和 dispatch，让固定查询立即并行运行。固定查询完成前"
            "不要读取其他资料；完成后只读取命中资料，经过证据门禁后直接输出中文"
            "结论。禁止穷举无关假设。\n"
            "写入边界：只允许写入 .local/artifacts 下本 Case 的运行产物，"
            "不得修改项目源码、knowledge、skills、配置或文档。\n"
            f"发生日期：{request.occurred_on.isoformat()}\n"
            f"门店：{request.store}\n"
            f"物料：{request.material}\n"
            f"异常说明：{request.anomaly}\n"
            f"{trace}"
        )

    @staticmethod
    def _parse_event(line: bytes) -> tuple[dict[str, Any], str | None]:
        try:
            event = json.loads(line.decode("utf-8", errors="strict"))
        except (UnicodeDecodeError, json.JSONDecodeError):
            raise ExecutionFailed("Codex event is invalid") from None
        if not isinstance(event, dict) or not isinstance(event.get("type"), str):
            raise ExecutionFailed("Codex event is invalid")
        item = event.get("item")
        if (
            event["type"] == "item.completed"
            and isinstance(item, dict)
            and item.get("type") == "agent_message"
            and isinstance(item.get("text"), str)
        ):
            return event, item["text"]
        return event, None

    @classmethod
    def _thread_id(cls, event: dict[str, Any]) -> str | None:
        if event["type"] != "thread.started":
            return None
        return cls._normalize_thread_id(event.get("thread_id"))

    @staticmethod
    def _normalize_thread_id(value: Any) -> str:
        try:
            return str(uuid.UUID(str(value)))
        except (ValueError, TypeError, AttributeError):
            raise ExecutionFailed("Codex thread id is invalid") from None

    @staticmethod
    def _phase_for_event(event: dict[str, Any]) -> str | None:
        phase = _EVENT_PHASES.get(event["type"])
        if phase is not None:
            return phase
        item = event.get("item")
        if event["type"] == "item.started" and isinstance(item, dict):
            item_type = item.get("type")
            if item_type == "command_execution":
                return CodexExecutor._phase_for_command(item.get("command"))
            if isinstance(item_type, str):
                return _ITEM_PHASES.get(item_type)
        if (
            event["type"] == "item.completed"
            and isinstance(item, dict)
            and item.get("type") == "agent_message"
        ):
            return PROGRESS_PHASES[7]
        return None

    @staticmethod
    def _phase_for_command(command: Any) -> str:
        text = (
            " ".join(str(part) for part in command)
            if isinstance(command, list)
            else str(command or "")
        )
        lowered = text.lower()
        if "review" in lowered:
            return PROGRESS_PHASES[6]
        if "draft" in lowered or "output" in lowered:
            return PROGRESS_PHASES[7]
        if "readonly" in lowered or " query" in lowered:
            return PROGRESS_PHASES[3]
        if "knowledge/code" in lowered or "trace" in lowered:
            return PROGRESS_PHASES[5]
        if "skill.md" in lowered or "route" in lowered:
            return PROGRESS_PHASES[1]
        return PROGRESS_PHASES[4]

    @staticmethod
    def _validate_result(
        request: CaseRequest, text: str | None
    ) -> AttributionResult:
        if text is None:
            raise ExecutionFailed("attribution result is invalid")
        try:
            return AttributionResult(
                request_id=request.request_id,
                reasons=text,
            )
        except (ValidationError, TypeError):
            raise ExecutionFailed("attribution result is invalid") from None

    async def _drain_stderr(self, process: asyncio.subprocess.Process) -> None:
        assert process.stderr is not None
        size = 0
        while chunk := await process.stderr.read(65536):
            size += len(chunk)
            if size > self.MAX_STDERR_BYTES:
                raise ExecutionFailed("Codex stderr exceeded the limit")

    @classmethod
    async def _stop_process(cls, process: asyncio.subprocess.Process) -> None:
        if process.returncode is not None:
            return
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        except OSError:
            raise ExecutionFailed("Codex process cleanup failed") from None
        try:
            await asyncio.wait_for(process.wait(), timeout=cls.REAP_TIMEOUT_SECONDS)
        except asyncio.TimeoutError:
            raise ExecutionFailed("Codex process cleanup failed") from None

    @staticmethod
    async def _notify_progress(
        callback: ProgressCallback | None, event: ProgressEvent
    ) -> None:
        if callback is None:
            return
        result = callback(event)
        if inspect.isawaitable(result):
            await result

    @staticmethod
    async def _notify_thread(
        callback: ThreadStartedCallback | None, thread_id: str
    ) -> None:
        if callback is None:
            return
        result = callback(thread_id)
        if inspect.isawaitable(result):
            await result

    @staticmethod
    def _notify_raw(
        callback: RawEventCallback | None,
        event: dict[str, Any],
        *,
        strict: bool,
    ) -> None:
        if callback is None:
            return
        try:
            callback(event)
        except Exception:
            if strict:
                raise ExecutionFailed("Codex event persistence failed") from None
