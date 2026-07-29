from __future__ import annotations

import copy
import json
import os
import re
import secrets
import shutil
import tempfile
import threading
from contextlib import contextmanager
from datetime import datetime, timedelta
from pathlib import Path
from typing import Any, Iterator

from croniter import croniter

try:
    import fcntl
except ImportError:  # pragma: no cover - Linux production path
    fcntl = None


_INTERVAL = re.compile(r"^every\s+(\d+)\s*([smhd])$", re.IGNORECASE)
_ONESHOT_DELAY = re.compile(r"^(\d+)\s*([smhd])$", re.IGNORECASE)
_UNITS = {
    "s": ("seconds", 1),
    "m": ("minutes", 60),
    "h": ("hours", 3600),
    "d": ("days", 86400),
}


class CronStore:
    """Small, locked JSON store with compatibility for the legacy cron data."""

    def __init__(self, state_home: str | Path) -> None:
        self.state_home = Path(state_home)
        self.cron_dir = self.state_home / "cron"
        self.jobs_path = self.cron_dir / "jobs.json"
        self.output_root = self.cron_dir / "output"
        self.lock_path = self.cron_dir / ".jobs.lock"
        self._thread_lock = threading.RLock()

    def list_jobs(self, *, include_disabled: bool = True) -> list[dict[str, Any]]:
        with self._locked():
            jobs = self._load_unlocked()
        if not include_disabled:
            jobs = [job for job in jobs if job.get("enabled", True) is True]
        return copy.deepcopy(jobs)

    def get_job(self, job_id: str) -> dict[str, Any] | None:
        job_id = self._job_id(job_id)
        with self._locked():
            job = next(
                (item for item in self._load_unlocked() if item.get("id") == job_id),
                None,
            )
        return copy.deepcopy(job) if job else None

    def create(
        self, *, name: str, prompt: str, schedule: str, deliver: str = "local"
    ) -> dict[str, Any]:
        if deliver.strip().lower() != "local":
            raise ValueError("Web-only 模式只支持 local 结果存储")
        now = self._now()
        parsed, display, next_run = self._parse_schedule(schedule, now)
        job = {
            "id": secrets.token_hex(6),
            "name": name.strip() or "未命名任务",
            "prompt": prompt.strip(),
            "schedule": parsed,
            "schedule_display": display,
            "enabled": True,
            "state": "scheduled",
            "created_at": now.isoformat(),
            "next_run_at": next_run.isoformat(),
            "last_run_at": None,
            "last_status": None,
            "last_error": None,
            "last_delivery_error": None,
            "deliver": "local",
            "repeat": {"times": None, "completed": 0},
            "model": None,
            "provider": None,
            "skills": [],
            "no_agent": False,
        }
        with self._locked():
            jobs = self._load_unlocked()
            jobs.append(job)
            self._save_unlocked(jobs)
        return copy.deepcopy(job)

    def update(self, job_id: str, **changes: str) -> dict[str, Any]:
        job_id = self._job_id(job_id)
        with self._locked():
            jobs = self._load_unlocked()
            job = self._require_unlocked(jobs, job_id)
            if "deliver" in changes and changes["deliver"].strip().lower() != "local":
                raise ValueError("Web-only 模式只支持 local 结果存储")
            if "name" in changes:
                job["name"] = changes["name"].strip() or "未命名任务"
            if "prompt" in changes:
                job["prompt"] = changes["prompt"].strip()
            if "deliver" in changes:
                job["deliver"] = "local"
            if "schedule" in changes:
                parsed, display, next_run = self._parse_schedule(
                    changes["schedule"], self._now()
                )
                job["schedule"] = parsed
                job["schedule_display"] = display
                if job.get("enabled", True):
                    job["next_run_at"] = next_run.isoformat()
                    job["state"] = "scheduled"
            self._save_unlocked(jobs)
            return copy.deepcopy(job)

    def pause(self, job_id: str) -> dict[str, Any]:
        return self._set_enabled(job_id, False)

    def resume(self, job_id: str) -> dict[str, Any]:
        return self._set_enabled(job_id, True)

    def trigger(self, job_id: str) -> dict[str, Any]:
        job_id = self._job_id(job_id)
        with self._locked():
            jobs = self._load_unlocked()
            job = self._require_unlocked(jobs, job_id)
            job["enabled"] = True
            job["state"] = "scheduled"
            job["next_run_at"] = self._now().isoformat()
            self._save_unlocked(jobs)
            return copy.deepcopy(job)

    def remove(self, job_id: str) -> bool:
        job_id = self._job_id(job_id)
        with self._locked():
            jobs = self._load_unlocked()
            self._require_unlocked(jobs, job_id)
            jobs = [job for job in jobs if job.get("id") != job_id]
            self._save_unlocked(jobs)
        shutil.rmtree(self.output_root / job_id, ignore_errors=True)
        return True

    def claim_due(self, *, limit: int = 1) -> list[dict[str, Any]]:
        now = self._now()
        claimed: list[dict[str, Any]] = []
        with self._locked():
            jobs = self._load_unlocked()
            for job in jobs:
                if len(claimed) >= max(1, limit):
                    break
                if job.get("enabled", True) is not True or job.get("state") == "running":
                    continue
                next_run = self._datetime(job.get("next_run_at"))
                if next_run is None or next_run > now:
                    continue
                job["state"] = "running"
                job["running_since"] = now.isoformat()
                claimed.append(copy.deepcopy(job))
            if claimed:
                self._save_unlocked(jobs)
        return claimed

    def complete(
        self, job_id: str, *, succeeded: bool, error: str | None = None
    ) -> dict[str, Any]:
        job_id = self._job_id(job_id)
        now = self._now()
        with self._locked():
            jobs = self._load_unlocked()
            job = self._require_unlocked(jobs, job_id)
            repeat = job.get("repeat") if isinstance(job.get("repeat"), dict) else {}
            repeat["completed"] = int(repeat.get("completed") or 0) + 1
            job["repeat"] = repeat
            job["last_run_at"] = now.isoformat()
            job["last_status"] = "ok" if succeeded else "error"
            job["last_error"] = None if succeeded else str(error or "任务执行失败")[:2000]
            job["last_delivery_error"] = None
            job.pop("running_since", None)
            schedule = job.get("schedule") if isinstance(job.get("schedule"), dict) else {}
            repeats = schedule.get("kind") in {"interval", "cron"}
            repeat_limit = repeat.get("times")
            exhausted = isinstance(repeat_limit, int) and repeat["completed"] >= repeat_limit
            if job.get("enabled", True) and repeats and not exhausted:
                job["state"] = "scheduled"
                job["next_run_at"] = self._next_run(schedule, now).isoformat()
            else:
                job["enabled"] = False
                job["state"] = "completed" if succeeded else "failed"
                job["next_run_at"] = None
            self._save_unlocked(jobs)
            return copy.deepcopy(job)

    def recover_interrupted(self) -> int:
        recovered = 0
        now = self._now()
        with self._locked():
            jobs = self._load_unlocked()
            for job in jobs:
                if job.get("state") != "running":
                    continue
                recovered += 1
                job["last_status"] = "error"
                job["last_error"] = "Scheduler 重启，中断了上一次执行"
                job["last_run_at"] = job.get("running_since") or now.isoformat()
                job.pop("running_since", None)
                if job.get("enabled", True):
                    job["state"] = "scheduled"
                    schedule = job.get("schedule") or {}
                    job["next_run_at"] = self._next_run(schedule, now).isoformat()
                else:
                    job["state"] = "paused"
                    job["next_run_at"] = None
            if recovered:
                self._save_unlocked(jobs)
        return recovered

    def save_output(
        self,
        job: dict[str, Any],
        *,
        prompt: str,
        response: str,
        error: str | None = None,
        ran_at: datetime | None = None,
    ) -> Path:
        ran_at = ran_at or self._now()
        job_id = self._job_id(str(job.get("id") or ""))
        directory = self.output_root / job_id
        directory.mkdir(parents=True, exist_ok=True, mode=0o700)
        path = directory / ran_at.strftime("%Y-%m-%d_%H-%M-%S.md")
        content = (
            f"# Cron Job: {job.get('name') or job_id}\n\n"
            f"**Job ID:** {job_id}\n"
            f"**Run Time:** {ran_at.isoformat()}\n\n"
            f"## Prompt\n\n{prompt.strip()}\n\n"
            f"## Response\n\n{response.strip()}\n"
        )
        if error:
            content += f"\n## Error\n\n{error.strip()}\n"
        self._atomic_text(path, content, mode=0o600)
        return path

    def _set_enabled(self, job_id: str, enabled: bool) -> dict[str, Any]:
        job_id = self._job_id(job_id)
        with self._locked():
            jobs = self._load_unlocked()
            job = self._require_unlocked(jobs, job_id)
            job["enabled"] = enabled
            job["state"] = "scheduled" if enabled else "paused"
            job["next_run_at"] = (
                self._next_run(job.get("schedule") or {}, self._now()).isoformat()
                if enabled
                else None
            )
            self._save_unlocked(jobs)
            return copy.deepcopy(job)

    @classmethod
    def _parse_schedule(
        cls, raw: str, now: datetime
    ) -> tuple[dict[str, Any], str, datetime]:
        text = str(raw or "").strip()
        interval = _INTERVAL.fullmatch(text)
        if interval:
            value = int(interval.group(1))
            unit = interval.group(2).lower()
            if value < 1:
                raise ValueError("调度间隔必须大于 0")
            seconds = value * _UNITS[unit][1]
            if seconds < 60:
                raise ValueError("调度间隔不能短于 1 分钟")
            display = f"every {seconds // 60}m"
            return (
                {"kind": "interval", "seconds": seconds, "display": display},
                display,
                now + timedelta(seconds=seconds),
            )
        delay = _ONESHOT_DELAY.fullmatch(text)
        if delay:
            value = int(delay.group(1))
            unit = delay.group(2).lower()
            seconds = value * _UNITS[unit][1]
            if seconds < 60:
                raise ValueError("单次任务至少延后 1 分钟")
            run_at = now + timedelta(seconds=seconds)
            return (
                {"kind": "at", "at": run_at.isoformat(), "display": text},
                text,
                run_at,
            )
        try:
            run_at = datetime.fromisoformat(text.replace("Z", "+00:00"))
        except ValueError:
            run_at = None
        if run_at is not None:
            if run_at.tzinfo is None:
                run_at = run_at.replace(tzinfo=now.tzinfo)
            if run_at <= now:
                raise ValueError("单次任务时间必须晚于当前时间")
            return (
                {"kind": "at", "at": run_at.isoformat(), "display": text},
                text,
                run_at,
            )
        if len(text.split()) == 5:
            try:
                next_run = croniter(text, now).get_next(datetime)
            except (ValueError, KeyError):
                pass
            else:
                return (
                    {"kind": "cron", "expr": text, "display": text},
                    text,
                    next_run,
                )
        raise ValueError("调度表达式无效")

    @classmethod
    def _next_run(cls, schedule: dict[str, Any], now: datetime) -> datetime:
        kind = schedule.get("kind")
        if kind == "interval":
            seconds = int(schedule.get("seconds") or 0)
            if seconds <= 0:
                raise ValueError("定时任务间隔无效")
            return now + timedelta(seconds=seconds)
        if kind == "cron":
            return croniter(str(schedule.get("expr") or ""), now).get_next(datetime)
        if kind == "at":
            value = cls._datetime(schedule.get("at"))
            if value is None:
                raise ValueError("单次任务时间无效")
            return value
        raise ValueError("定时任务调度类型无效")

    @contextmanager
    def _locked(self) -> Iterator[None]:
        self.cron_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
        with self._thread_lock:
            handle = self.lock_path.open("a+", encoding="utf-8")
            try:
                os.chmod(self.lock_path, 0o600)
                if fcntl is not None:
                    fcntl.flock(handle.fileno(), fcntl.LOCK_EX)
                yield
            finally:
                if fcntl is not None:
                    fcntl.flock(handle.fileno(), fcntl.LOCK_UN)
                handle.close()

    def _load_unlocked(self) -> list[dict[str, Any]]:
        try:
            payload = json.loads(self.jobs_path.read_text(encoding="utf-8"))
        except FileNotFoundError:
            return []
        except (OSError, json.JSONDecodeError):
            raise ValueError("定时任务存储不可用") from None
        jobs = payload.get("jobs") if isinstance(payload, dict) else payload
        if not isinstance(jobs, list) or any(not isinstance(job, dict) for job in jobs):
            raise ValueError("定时任务存储格式无效")
        return jobs

    def _save_unlocked(self, jobs: list[dict[str, Any]]) -> None:
        payload = {
            "jobs": jobs,
            "updated_at": self._now().isoformat(),
        }
        self._atomic_text(
            self.jobs_path,
            json.dumps(payload, ensure_ascii=False, indent=2) + "\n",
            mode=0o600,
        )

    @staticmethod
    def _require_unlocked(
        jobs: list[dict[str, Any]], job_id: str
    ) -> dict[str, Any]:
        job = next((item for item in jobs if item.get("id") == job_id), None)
        if job is None:
            raise LookupError("定时任务不存在")
        return job

    @staticmethod
    def _job_id(value: str) -> str:
        value = str(value or "").strip()
        if not re.fullmatch(r"[A-Za-z0-9_-]{6,64}", value):
            raise LookupError("定时任务不存在")
        return value

    @staticmethod
    def _now() -> datetime:
        return datetime.now().astimezone()

    @staticmethod
    def _datetime(value: Any) -> datetime | None:
        try:
            parsed = datetime.fromisoformat(str(value).replace("Z", "+00:00"))
        except (TypeError, ValueError):
            return None
        if parsed.tzinfo is None:
            parsed = parsed.astimezone()
        return parsed

    @staticmethod
    def _atomic_text(path: Path, content: str, *, mode: int) -> None:
        path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        handle, temporary = tempfile.mkstemp(
            prefix=f".{path.name}-", suffix=".tmp", dir=path.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                file.write(content)
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary, mode)
            os.replace(temporary, path)
        except BaseException:
            try:
                os.unlink(temporary)
            except OSError:
                pass
            raise
