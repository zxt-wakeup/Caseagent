from __future__ import annotations

import json
from datetime import datetime, timedelta

import pytest

from caseagent_host.scheduling.jobs import CronStore
from caseagent_host.scheduling.scheduler import Scheduler


class FakeRunner:
    def __init__(self, result: str = "归因完成", error: Exception | None = None) -> None:
        self.result = result
        self.error = error
        self.jobs: list[dict[str, object]] = []

    def run(self, job):
        self.jobs.append(job)
        if self.error:
            raise self.error
        return self.result


def test_cron_store_supports_interval_cron_and_one_shot(tmp_path):
    store = CronStore(tmp_path)

    interval = store.create(
        name="interval", prompt="run", schedule="every 2h", deliver="local"
    )
    cron = store.create(
        name="cron", prompt="run", schedule="0 8 * * *", deliver="local"
    )
    once = store.create(
        name="once",
        prompt="run",
        schedule=(datetime.now().astimezone() + timedelta(hours=1)).isoformat(),
        deliver="local",
    )

    assert interval["schedule"]["seconds"] == 7200
    assert cron["schedule"]["kind"] == "cron"
    assert once["schedule"]["kind"] == "at"
    assert (tmp_path / "cron" / "jobs.json").stat().st_mode & 0o777 == 0o600
    with pytest.raises(ValueError, match="只支持 local"):
        store.create(name="bad", prompt="run", schedule="every 1h", deliver="remote")
    with pytest.raises(ValueError, match="调度表达式无效"):
        store.create(name="bad", prompt="run", schedule="tomorrow")


def test_trigger_claim_complete_and_recover_are_atomic(tmp_path):
    store = CronStore(tmp_path)
    job = store.create(name="job", prompt="run", schedule="every 1h")
    store.trigger(job["id"])

    claimed = store.claim_due(limit=2)

    assert [item["id"] for item in claimed] == [job["id"]]
    assert store.claim_due(limit=2) == []
    completed = store.complete(job["id"], succeeded=True)
    assert completed["last_status"] == "ok"
    assert completed["repeat"]["completed"] == 1
    assert completed["state"] == "scheduled"
    store.trigger(job["id"])
    assert store.claim_due()[0]["state"] == "running"
    assert store.recover_interrupted() == 1
    recovered = store.get_job(job["id"])
    assert recovered["last_status"] == "error"
    assert recovered["state"] == "scheduled"


def test_scheduler_saves_success_and_failure_output(tmp_path):
    success_store = CronStore(tmp_path / "success")
    success_job = success_store.create(
        name="success", prompt="run success", schedule="every 1h"
    )
    success_runner = FakeRunner()
    scheduler = Scheduler(store=success_store, runner=success_runner)
    scheduler._run_job(success_job)
    scheduler.pool.shutdown(wait=True)

    success = success_store.get_job(success_job["id"])
    outputs = list((success_store.output_root / success_job["id"]).glob("*.md"))
    assert success["last_status"] == "ok"
    assert len(outputs) == 1
    assert "归因完成" in outputs[0].read_text(encoding="utf-8")

    failure_store = CronStore(tmp_path / "failure")
    failure_job = failure_store.create(
        name="failure", prompt="run failure", schedule="30m"
    )
    failure_runner = FakeRunner(error=RuntimeError("expected failure"))
    scheduler = Scheduler(store=failure_store, runner=failure_runner)
    scheduler._run_job(failure_job)
    scheduler.pool.shutdown(wait=True)

    failure = failure_store.get_job(failure_job["id"])
    output = next((failure_store.output_root / failure_job["id"]).glob("*.md"))
    assert failure["last_status"] == "error"
    assert failure["enabled"] is False
    assert "expected failure" in output.read_text(encoding="utf-8")


def test_legacy_job_json_remains_readable(tmp_path):
    cron_dir = tmp_path / "cron"
    cron_dir.mkdir(parents=True)
    (cron_dir / "jobs.json").write_text(
        json.dumps(
            {
                "jobs": [
                    {
                        "id": "83d123319790",
                        "name": "历史任务",
                        "prompt": "run",
                        "schedule": {
                            "kind": "cron",
                            "expr": "0 8 * * *",
                            "display": "0 8 * * *",
                        },
                        "enabled": True,
                        "deliver": "local",
                        "repeat": {"times": None, "completed": 13},
                    }
                ]
            }
        ),
        encoding="utf-8",
    )

    job = CronStore(tmp_path).get_job("83d123319790")

    assert job["schedule"]["display"] == "0 8 * * *"
    assert job["repeat"]["completed"] == 13
