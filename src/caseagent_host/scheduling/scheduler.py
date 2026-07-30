from __future__ import annotations

import argparse
import json
import logging
import os
import signal
import subprocess
import tempfile
import threading
import time
from concurrent.futures import Future, ThreadPoolExecutor
from datetime import datetime
from pathlib import Path
from typing import Any

from codex_cli_bin import bundled_codex_path

from caseagent_host.casework.runtime_config import load_runtime_config
from caseagent_host.runtime_paths import PROJECT_ROOT, runtime_root, state_home

from .jobs import CronStore


logger = logging.getLogger(__name__)
MAX_STDOUT_BYTES = 2 * 1024 * 1024
MAX_STDERR_BYTES = 128 * 1024


class ScheduledPromptRunner:
    """Execute an administrator-authored prompt with bounded Codex access."""

    def run(self, job: dict[str, Any]) -> str:
        prompt = str(job.get("prompt") or "").strip()
        if not prompt:
            raise RuntimeError("任务提示词为空")
        config = load_runtime_config()
        if not config.enabled:
            raise RuntimeError("CaseAgent 运行功能已停用")
        workdir = PROJECT_ROOT
        configured_workdir = str(job.get("workdir") or "").strip()
        if configured_workdir:
            candidate = Path(configured_workdir).expanduser().resolve()
            try:
                candidate.relative_to(PROJECT_ROOT)
            except ValueError:
                raise RuntimeError("任务工作目录必须位于 CaseAgent 项目内") from None
            if candidate.is_dir():
                workdir = candidate
        command = [
            str(bundled_codex_path()),
            "--sandbox",
            "workspace-write",
            "--ask-for-approval",
            "never",
            "--cd",
            str(workdir),
            "exec",
            "--json",
            "--ephemeral",
            "--model",
            str(job.get("model") or config.model),
            "--config",
            f'model_reasoning_effort="{config.reasoning_effort}"',
            "--config",
            'service_tier="fast"',
            "--config",
            "features.fast_mode=true",
            "--skip-git-repo-check",
            "-",
        ]
        environment = os.environ.copy()
        managed_runtime = runtime_root()
        for directory in (
            managed_runtime,
            managed_runtime / "cache",
            managed_runtime / "tmp",
            managed_runtime / "locks",
        ):
            directory.mkdir(parents=True, exist_ok=True, mode=0o700)
        environment.update(
            {
                "CASEAGENT_STATE_HOME": str(state_home()),
                "CASEAGENT_RUNTIME_ROOT": str(managed_runtime),
                "XDG_CACHE_HOME": str(managed_runtime / "cache"),
                "TMPDIR": str(managed_runtime / "tmp"),
                "UV_PROJECT_ENVIRONMENT": str(PROJECT_ROOT / ".local/venvs/runtime"),
                "UV_NO_SYNC": "1",
            }
        )
        try:
            process = subprocess.run(
                command,
                cwd=workdir,
                env=environment,
                input=prompt,
                text=True,
                capture_output=True,
                timeout=config.timeout_seconds,
                check=False,
                start_new_session=True,
            )
        except subprocess.TimeoutExpired:
            raise RuntimeError("定时任务执行超时") from None
        except OSError:
            raise RuntimeError("Codex CLI 无法启动") from None
        if len(process.stdout.encode("utf-8")) > MAX_STDOUT_BYTES:
            raise RuntimeError("Codex 输出超过 2 MB 限制")
        if len(process.stderr.encode("utf-8")) > MAX_STDERR_BYTES:
            raise RuntimeError("Codex 错误输出超过限制")
        if process.returncode != 0:
            raise RuntimeError("Codex 定时任务执行失败")
        result = self._last_message(process.stdout)
        if not result:
            raise RuntimeError("Codex 未返回最终结果")
        return result

    @staticmethod
    def _last_message(output: str) -> str:
        result = ""
        for line in output.splitlines():
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                continue
            item = event.get("item") if isinstance(event, dict) else None
            if (
                event.get("type") == "item.completed"
                and isinstance(item, dict)
                and item.get("type") == "agent_message"
                and isinstance(item.get("text"), str)
            ):
                result = item["text"].strip()
        return result


class Scheduler:
    def __init__(
        self,
        *,
        store: CronStore,
        poll_seconds: float = 10,
        max_workers: int = 2,
        runner: ScheduledPromptRunner | None = None,
    ) -> None:
        self.store = store
        self.poll_seconds = max(1.0, float(poll_seconds))
        self.max_workers = max(1, min(int(max_workers), 4))
        self.runner = runner or ScheduledPromptRunner()
        self.stop_event = threading.Event()
        self.pool = ThreadPoolExecutor(
            max_workers=self.max_workers, thread_name_prefix="caseagent-cron"
        )
        self.futures: dict[Future[None], str] = {}
        self.state_path = self.store.state_home / "scheduler_state.json"

    def serve(self) -> None:
        recovered = self.store.recover_interrupted()
        if recovered:
            logger.warning("Recovered %s interrupted scheduled task(s)", recovered)
        self._write_state("running")
        try:
            while not self.stop_event.is_set():
                self._reap()
                capacity = self.max_workers - len(self.futures)
                if capacity > 0:
                    for job in self.store.claim_due(limit=capacity):
                        future = self.pool.submit(self._run_job, job)
                        self.futures[future] = str(job["id"])
                self._write_state("running")
                self.stop_event.wait(self.poll_seconds)
        finally:
            self._write_state("stopping")
            self.pool.shutdown(wait=True, cancel_futures=True)
            self._write_state("stopped")

    def stop(self) -> None:
        self.stop_event.set()

    def _reap(self) -> None:
        for future in [item for item in self.futures if item.done()]:
            job_id = self.futures.pop(future)
            try:
                future.result()
            except Exception:
                logger.exception("Scheduled task worker crashed: job=%s", job_id)

    def _run_job(self, job: dict[str, Any]) -> None:
        ran_at = datetime.now().astimezone()
        prompt = str(job.get("prompt") or "")
        try:
            response = self.runner.run(job)
        except Exception as exc:
            error = str(exc)[:2000] or "任务执行失败"
            self.store.save_output(
                job, prompt=prompt, response="", error=error, ran_at=ran_at
            )
            self.store.complete(str(job["id"]), succeeded=False, error=error)
            logger.warning("Scheduled task failed: job=%s error=%s", job["id"], error)
        else:
            self.store.save_output(
                job, prompt=prompt, response=response, ran_at=ran_at
            )
            self.store.complete(str(job["id"]), succeeded=True)
            logger.info("Scheduled task completed: job=%s", job["id"])

    def _write_state(self, status: str) -> None:
        payload = {
            "status": status,
            "pid": os.getpid(),
            "heartbeat_at": datetime.now().astimezone().isoformat(),
            "running_jobs": sorted(self.futures.values()),
            "poll_seconds": self.poll_seconds,
            "max_workers": self.max_workers,
        }
        self.state_path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        handle, temporary = tempfile.mkstemp(
            prefix=".scheduler-state-", suffix=".json", dir=self.state_path.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                json.dump(payload, file, ensure_ascii=False, separators=(",", ":"))
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary, 0o600)
            os.replace(temporary, self.state_path)
        except BaseException:
            try:
                os.unlink(temporary)
            except OSError:
                pass
            raise


def _configure_logging(home: Path) -> None:
    log_dir = home / "logs"
    log_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s %(message)s",
        handlers=[
            logging.StreamHandler(),
            logging.FileHandler(log_dir / "scheduler.log", encoding="utf-8"),
        ],
    )
    os.chmod(log_dir / "scheduler.log", 0o600)


def main() -> None:
    parser = argparse.ArgumentParser(description="CaseAgent native scheduled task runner")
    parser.add_argument("--poll-seconds", type=float)
    parser.add_argument("--max-workers", type=int)
    args = parser.parse_args()
    home = state_home()
    _configure_logging(home)
    config = load_runtime_config()
    scheduler = Scheduler(
        store=CronStore(home),
        poll_seconds=args.poll_seconds or config.scheduler_poll_seconds,
        max_workers=args.max_workers or config.scheduler_max_workers,
    )
    signal.signal(signal.SIGTERM, lambda *_: scheduler.stop())
    signal.signal(signal.SIGINT, lambda *_: scheduler.stop())
    scheduler.serve()


if __name__ == "__main__":
    main()
