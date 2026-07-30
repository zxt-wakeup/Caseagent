from __future__ import annotations

import asyncio
import inspect
from pathlib import Path
from typing import Any

from codex_cli_bin import bundled_codex_path

from caseagent_host.adapters.outbound.codex import (
    PROGRESS_PHASES as HOST_PROGRESS_PHASES,
    CodexExecutor,
    CodexSettings,
)
from caseagent_host.jobs.errors import (
    ExecutionCancelled,
    ExecutionFailed,
    ExecutionTimeout,
)
from caseagent_protocol import CaseMode, CaseRequest, ProgressEvent
from caseagent_host.runtime_paths import runtime_root as managed_runtime_root

from .models import AttributionResult, CaseSubmission
from .runtime_config import DEFAULT_MODEL


_PROJECT_ROOT = Path(__file__).resolve().parents[3]
CASEAGENT_ROOT = _PROJECT_ROOT
CODEX_PATH = bundled_codex_path()

PROGRESS_PHASES = (
    "正在启动归因任务",
    "正在加载 CaseAgent 入口与路由技能",
    "正在识别直送与可用日业务链路",
    "正在查询门店与物料对象数据",
    "正在核验交货日与可用日计算结果",
    "正在追溯策略路由与可用日代码",
    "正在交叉复核数据证据与代码证据",
    "正在生成归因结论",
)
_LEGACY_PHASES = dict(zip(HOST_PROGRESS_PHASES, PROGRESS_PHASES, strict=True))


class CodexRunnerError(RuntimeError):
    """A fixed, user-safe Codex execution error."""


class CodexTimeoutError(CodexRunnerError):
    pass


class CodexCancelledError(CodexRunnerError):
    pass


class _LegacyCodexExecutor(CodexExecutor):
    def __init__(
        self,
        settings: CodexSettings,
        *,
        track_threads: bool,
        virtual_env: Path,
    ) -> None:
        super().__init__(settings)
        self._track_threads = track_threads
        self._virtual_env = virtual_env

    def _thread_id(self, event: dict[str, Any]) -> str | None:
        if not self._track_threads:
            return None
        return super()._thread_id(event)

    def _subprocess_env(self) -> dict[str, str]:
        env = super()._subprocess_env()
        if self._virtual_env.is_dir():
            env["VIRTUAL_ENV"] = str(self._virtual_env)
            # Codex executes commands through a login shell, which can rebuild PATH
            # and bypass scripts/bin/uv. Pin uv to the managed environment so
            # it can never create a second repository-level .venv.
            env["UV_PROJECT_ENVIRONMENT"] = str(self._virtual_env)
            env["UV_NO_SYNC"] = "1"
        return env


class CodexRunner:
    """Host-owned runner that adapts legacy UI callbacks to the executor port."""

    TIMEOUT_SECONDS = 15 * 60
    CHECKPOINT_SECONDS = 5 * 60
    MAX_STDOUT_BYTES = CodexExecutor.MAX_STDOUT_BYTES
    MAX_STDERR_BYTES = CodexExecutor.MAX_STDERR_BYTES
    REAP_TIMEOUT_SECONDS = CodexExecutor.REAP_TIMEOUT_SECONDS

    def __init__(
        self,
        *,
        codex_path: str | Path = CODEX_PATH,
        caseagent_root: str | Path = CASEAGENT_ROOT,
        model: str = DEFAULT_MODEL,
        reasoning_effort: str = "high",
        timeout_seconds: float = TIMEOUT_SECONDS,
        checkpoint_seconds: float = CHECKPOINT_SECONDS,
    ) -> None:
        self.codex_path = Path(codex_path)
        self.caseagent_root = Path(caseagent_root)
        self.model = str(model).strip()
        self.reasoning_effort = str(reasoning_effort).strip().lower()
        self.timeout_seconds = min(float(timeout_seconds), 2 * 60 * 60)
        self.checkpoint_seconds = float(checkpoint_seconds)
        self._settings()

    def _settings(self) -> CodexSettings:
        runtime_venv = _PROJECT_ROOT / ".local" / "venvs" / "runtime"
        return CodexSettings(
            codex_path=self.codex_path,
            workdir=self.caseagent_root,
            model=self.model,
            reasoning_effort=self.reasoning_effort,
            timeout_seconds=self.timeout_seconds,
            checkpoint_seconds=self.checkpoint_seconds,
            runtime_bin=runtime_venv / "bin",
            compatibility_bin=_PROJECT_ROOT / "scripts" / "bin",
            runtime_root=managed_runtime_root(),
        )

    @property
    def command(self) -> tuple[str, ...]:
        return CodexExecutor(self._settings()).command_for(
            CaseRequest(
                occurred_on="2000-01-01",
                store="<command>",
                material="<command>",
                anomaly="<command>",
            )
        )

    async def run(
        self,
        submission: CaseSubmission,
        *,
        on_progress: Any = None,
        on_event: Any = None,
        on_thread_started: Any = None,
        cancel_event: asyncio.Event | None = None,
        persist_session: bool = False,
        resume_thread_id: str | None = None,
        prompt: str | None = None,
        strict_events: bool = False,
    ) -> AttributionResult:
        followup = resume_thread_id is not None
        prompt_text = prompt
        if followup and not str(prompt_text or "").strip():
            prompt_text = self._build_prompt(submission)
        if followup:
            prompt_text = self._build_followup_prompt(str(prompt_text or ""))
        request = CaseRequest(
            mode=CaseMode.FOLLOWUP if followup else CaseMode.INITIAL,
            occurred_on=submission.occurred_on,
            store=submission.store,
            material=submission.material,
            anomaly=submission.anomaly,
            trace_target=submission.trace_target,
            prompt=prompt_text,
            resume_thread_id=resume_thread_id,
            persist_session=persist_session or followup,
        )
        runtime_venv = _PROJECT_ROOT / ".local" / "venvs" / "runtime"
        executor = _LegacyCodexExecutor(
            self._settings(),
            track_threads=persist_session or followup,
            virtual_env=runtime_venv,
        )

        def progress_adapter(event: ProgressEvent) -> Any:
            if on_progress is None:
                return None
            return on_progress(_LEGACY_PHASES.get(event.phase, event.phase))

        try:
            result = await executor.execute(
                request,
                on_progress=progress_adapter,
                on_raw_event=on_event,
                on_thread_started=on_thread_started,
                cancel_event=cancel_event,
                strict_events=strict_events,
            )
        except ExecutionTimeout:
            raise CodexTimeoutError("归因执行超时") from None
        except ExecutionCancelled:
            raise CodexCancelledError("归因已取消") from None
        except ExecutionFailed as exc:
            raise CodexRunnerError(self._legacy_error(str(exc))) from None
        return AttributionResult(reasons=result.reasons)

    @staticmethod
    def _build_prompt(submission: CaseSubmission) -> str:
        trace_target = (
            f"追溯字段/指标：{submission.trace_target}\n"
            if submission.trace_target
            else ""
        )
        return (
            f"发生日期：{submission.occurred_on.isoformat()}\n"
            f"门店：{submission.store}\n"
            f"物料：{submission.material}\n"
            f"异常说明：{submission.anomaly}\n"
            f"{trace_target}"
        )

    @staticmethod
    def _build_followup_prompt(message: str) -> str:
        return (
            "任务类型：当前供应链 Case 的同会话追问，不是代码开发。\n"
            "执行策略：先按 case-attribution 的 classify-turn 判断本轮；追问仅核验"
            "回答本轮问题所需的最小证据集，满足证据门禁后立即结束，不重复首轮固定"
            "查询，不穷举无关可能。\n"
            "写入边界：只允许更新当前 Case 在 .local/artifacts 下的运行产物，"
            "不得修改项目源码、knowledge、skills、配置或文档。\n"
            f"用户追问：{message.strip()}\n"
        )

    @staticmethod
    def _legacy_error(message: str) -> str:
        if message == "attribution result is invalid":
            return "归因结果格式无效"
        if message == "Codex event persistence failed":
            return "Codex 归因日志持久化失败"
        if message == "Codex thread id is invalid":
            return "Codex 会话标识无效"
        if message == "Codex thread id mismatch":
            return "Codex 会话标识不一致"
        if message == "Codex session was not initialized":
            return "Codex 会话初始化失败"
        if message == "Codex CLI is unavailable":
            return "Codex CLI 不可用"
        if message == "CaseAgent workdir is unavailable":
            return "CaseAgent 工作目录不可用"
        if message == "Codex CLI failed to start":
            return "Codex CLI 启动失败"
        if message == "Codex output exceeded the limit":
            return "Codex 输出超过限制"
        if message == "Codex stderr exceeded the limit":
            return "Codex 错误输出超过限制"
        if message == "Codex event is invalid":
            return "Codex 事件格式无效"
        if message == "Codex process cleanup failed":
            return "Codex 进程回收失败"
        return "归因执行失败"
