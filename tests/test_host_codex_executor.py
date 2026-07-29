import asyncio
import json
import os
from pathlib import Path

from caseagent_host.adapters.outbound.codex import CodexExecutor, CodexSettings
from caseagent_protocol import CaseMode, CaseRequest


THREAD_ID = "11111111-2222-4333-8444-555555555555"


def fake_codex(tmp_path: Path) -> Path:
    path = tmp_path / "codex"
    path.write_text(
        """#!/usr/bin/env python3
import json
import os
import sys
record = os.environ.get("FAKE_RECORD")
if record:
    with open(record, "w", encoding="utf-8") as handle:
        json.dump({"argv": sys.argv[1:], "prompt": sys.stdin.read(), "cwd": os.getcwd()}, handle)
else:
    sys.stdin.read()
print(json.dumps({"type": "thread.started", "thread_id": "11111111-2222-4333-8444-555555555555"}))
print(json.dumps({"type": "item.completed", "item": {"type": "agent_message", "text": " 归因结果 "}}, ensure_ascii=False))
""",
        encoding="utf-8",
    )
    path.chmod(0o755)
    return path


def request(**updates):
    payload = {
        "occurred_on": "2026-07-15",
        "store": "001",
        "material": "M1",
        "anomaly": "库存异常",
    }
    payload.update(updates)
    return CaseRequest(**payload)


def test_codex_executor_has_no_project_absolute_path(tmp_path, monkeypatch):
    record = tmp_path / "record.json"
    monkeypatch.setenv("FAKE_RECORD", str(record))
    workdir = tmp_path / "workdir"
    workdir.mkdir()
    executor = CodexExecutor(
        CodexSettings(
            codex_path=fake_codex(tmp_path),
            workdir=workdir,
            model="gpt-test",
        )
    )

    result = asyncio.run(executor.execute(request()))

    invocation = json.loads(record.read_text(encoding="utf-8"))
    assert invocation["cwd"] == str(workdir)
    assert invocation["prompt"].startswith("任务类型：新的供应链 Case 归因")
    assert "发生日期：2026-07-15" in invocation["prompt"]
    assert "--ephemeral" in invocation["argv"]
    assert result.reasons == "归因结果"


def test_followup_resumes_the_bound_thread(tmp_path, monkeypatch):
    record = tmp_path / "record.json"
    monkeypatch.setenv("FAKE_RECORD", str(record))
    workdir = tmp_path / "workdir"
    workdir.mkdir()
    executor = CodexExecutor(
        CodexSettings(
            codex_path=fake_codex(tmp_path),
            workdir=workdir,
            model="gpt-test",
        )
    )
    value = request(
        mode=CaseMode.FOLLOWUP,
        prompt="为什么只影响这家门店？",
        resume_thread_id=THREAD_ID,
    )

    asyncio.run(executor.execute(value))

    invocation = json.loads(record.read_text(encoding="utf-8"))
    assert invocation["argv"][invocation["argv"].index("exec") + 1] == "resume"
    assert THREAD_ID in invocation["argv"]
    assert "--ephemeral" not in invocation["argv"]
    assert invocation["prompt"] == "为什么只影响这家门店？"
