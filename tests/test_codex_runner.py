import asyncio
import json
import os
import subprocess
from pathlib import Path

import pytest

from caseagent_host.casework.codex_runner import (
    PROGRESS_PHASES,
    CodexCancelledError,
    CodexRunner,
    CodexRunnerError,
    CodexTimeoutError,
)
from caseagent_host.casework.models import CaseSubmission


def submission() -> CaseSubmission:
    return CaseSubmission(
        occurred_on="2026-07-13",
        store="001",
        material="M1",
        anomaly="库存异常",
    )


def result_text() -> str:
    return "原因1：库存同步延迟。对象记录晚于业务事件入库。"


THREAD_ID = "019f5ffa-9243-77e1-8b58-abefd81a971b"


def fake_codex(tmp_path: Path, body: str) -> Path:
    path = tmp_path / "codex"
    path.write_text("#!/usr/bin/env python3\n" + body, encoding="utf-8")
    path.chmod(0o755)
    return path


def runner(tmp_path: Path, body: str, **changes) -> CodexRunner:
    root = tmp_path / "caseagent"
    root.mkdir()
    return CodexRunner(codex_path=fake_codex(tmp_path, body), caseagent_root=root, **changes)


def success_script(extra_events: str = "", thread_id: str = "private") -> str:
    payload = result_text()
    return f'''import json, os, sys
prompt = sys.stdin.read()
record = os.environ.get("FAKE_RECORD")
if record:
    open(record, "w", encoding="utf-8").write(json.dumps({{"argv": sys.argv[1:], "prompt": prompt, "cwd": os.getcwd(), "path": os.environ.get("PATH"), "virtual_env": os.environ.get("VIRTUAL_ENV"), "uv_project_environment": os.environ.get("UV_PROJECT_ENVIRONMENT"), "uv_no_sync": os.environ.get("UV_NO_SYNC"), "runtime_root": os.environ.get("CASEAGENT_RUNTIME_ROOT"), "xdg_cache_home": os.environ.get("XDG_CACHE_HOME"), "tmpdir": os.environ.get("TMPDIR")}}, ensure_ascii=False))
print(json.dumps({{"type": "thread.started", "thread_id": {thread_id!r}}}))
{extra_events}
print(json.dumps({{"type": "item.completed", "item": {{"type": "agent_message", "text": {payload!r}}}}}, ensure_ascii=False))
print(json.dumps({{"type": "turn.completed", "usage": {{"secret": "raw"}}}}))
'''


def test_command_is_fixed_and_prompt_uses_stdin(tmp_path, monkeypatch):
    record = tmp_path / "record.json"
    monkeypatch.setenv("FAKE_RECORD", str(record))
    codex_runner = runner(tmp_path, success_script())

    result = asyncio.run(codex_runner.run(submission()))

    invocation = json.loads(record.read_text(encoding="utf-8"))
    assert invocation["argv"] == [
        "--sandbox",
        "workspace-write",
        "--ask-for-approval",
        "never",
        "--config",
        "sandbox_workspace_write.network_access=true",
        "--cd",
        str(codex_runner.caseagent_root),
        "exec",
        "--json",
        "--ephemeral",
        "--model",
        "gpt-5.6-terra",
        "--config",
        'model_reasoning_effort="high"',
        "--config",
        'service_tier="fast"',
        "--config",
        "features.fast_mode=true",
        "--skip-git-repo-check",
        "-",
    ]
    assert invocation["cwd"] == str(codex_runner.caseagent_root)
    assert "2026-07-13" not in invocation["argv"]
    assert invocation["prompt"].endswith(
        "发生日期：2026-07-13\n"
        "门店：001\n"
        "物料：M1\n"
        "异常说明：库存异常\n"
    )
    assert "首轮快速通道" in invocation["prompt"]
    assert "不得修改项目源码" in invocation["prompt"]
    assert result.reasons == result_text()


def test_command_uses_configured_model(tmp_path):
    codex_runner = runner(
        tmp_path, success_script(), model="gpt-admin", reasoning_effort="medium"
    )

    assert codex_runner.command[codex_runner.command.index("--model") + 1] == "gpt-admin"
    assert 'model_reasoning_effort="medium"' in codex_runner.command


def test_runtime_venv_is_added_to_codex_environment(tmp_path, monkeypatch):
    record = tmp_path / "record.json"
    monkeypatch.setenv("FAKE_RECORD", str(record))
    codex_runner = runner(tmp_path, success_script())
    runtime_venv = Path(__file__).resolve().parents[1] / ".local" / "venvs" / "runtime"
    (runtime_venv / "bin").mkdir(parents=True, exist_ok=True)

    asyncio.run(codex_runner.run(submission()))

    invocation = json.loads(record.read_text(encoding="utf-8"))
    path_parts = invocation["path"].split(os.pathsep)
    compatibility_bin = Path(__file__).resolve().parents[1] / "scripts" / "bin"
    assert path_parts[0] == str(compatibility_bin)
    assert path_parts[1] == str(runtime_venv / "bin")
    assert invocation["virtual_env"] == str(runtime_venv)
    assert invocation["uv_project_environment"] == str(runtime_venv)
    assert invocation["uv_no_sync"] == "1"
    runtime_root = Path(__file__).resolve().parents[1] / ".local" / "runtime"
    assert invocation["runtime_root"] == str(runtime_root)
    assert invocation["xdg_cache_home"] == str(runtime_root / "cache")
    assert invocation["tmpdir"] == str(runtime_root / "tmp")
    assert all((runtime_root / name).is_dir() for name in ("cache", "tmp", "locks"))


def test_runtime_query_command_works_without_a_real_uv_installation():
    project_root = Path(__file__).resolve().parents[1]
    caseagent_root = project_root
    runtime_venv = project_root / ".local" / "venvs" / "runtime"
    env = {
        "PATH": os.pathsep.join((
            str(project_root / "scripts" / "bin"),
            str(runtime_venv / "bin"),
            "/usr/bin",
            "/bin",
        )),
        "VIRTUAL_ENV": str(runtime_venv),
    }
    query = "SELECT * FROM t WHERE ds = '20260717' AND store_code = '136367' LIMIT 1"

    completed = subprocess.run(
        [
            "uv", "run", "caseagent", "query",
            "--sql", query, "--dry-run",
        ],
        cwd=caseagent_root,
        env=env,
        text=True,
        capture_output=True,
        check=False,
    )

    assert completed.returncode == 0
    assert json.loads(completed.stdout) == {"status": "validated", "sql": query, "auto_repairs": []}


def test_command_does_not_force_an_output_schema(tmp_path):
    codex_runner = runner(tmp_path, success_script())

    assert "--output-schema" not in codex_runner.command


def test_optional_trace_target_is_sent_to_codex(tmp_path, monkeypatch):
    record = tmp_path / "record.json"
    monkeypatch.setenv("FAKE_RECORD", str(record))
    case = submission().model_copy(update={"trace_target": "可用库存"})

    asyncio.run(runner(tmp_path, success_script()).run(case))

    invocation = json.loads(record.read_text(encoding="utf-8"))
    assert "追溯字段/指标：可用库存" in invocation["prompt"]


def test_two_runs_do_not_share_codex_sessions(tmp_path, monkeypatch):
    records = [tmp_path / "one.json", tmp_path / "two.json"]
    codex_runner = runner(tmp_path, success_script())

    async def invoke():
        monkeypatch.setenv("FAKE_RECORD", str(records[0]))
        await codex_runner.run(submission())
        monkeypatch.setenv("FAKE_RECORD", str(records[1]))
        await codex_runner.run(submission())

    asyncio.run(invoke())

    for path in records:
        invocation = json.loads(path.read_text(encoding="utf-8"))
        assert "--ephemeral" in invocation["argv"]
        assert "resume" not in invocation["argv"]


def test_persistent_run_captures_thread_and_followup_resumes_it(tmp_path, monkeypatch):
    records = [tmp_path / "root.json", tmp_path / "followup.json"]
    codex_runner = runner(tmp_path, success_script(thread_id=THREAD_ID))
    started = []

    async def invoke():
        monkeypatch.setenv("FAKE_RECORD", str(records[0]))
        await codex_runner.run(
            submission(), persist_session=True, on_thread_started=started.append
        )
        monkeypatch.setenv("FAKE_RECORD", str(records[1]))
        await codex_runner.run(
            submission(),
            resume_thread_id=THREAD_ID,
            prompt="为什么只影响这家门店？",
            on_thread_started=started.append,
        )

    asyncio.run(invoke())

    root = json.loads(records[0].read_text(encoding="utf-8"))
    followup = json.loads(records[1].read_text(encoding="utf-8"))
    assert "--ephemeral" not in root["argv"]
    assert "resume" not in root["argv"]
    assert followup["argv"][followup["argv"].index("exec") + 1] == "resume"
    assert "--ephemeral" not in followup["argv"]
    assert THREAD_ID in followup["argv"]
    assert followup["prompt"].endswith("用户追问：为什么只影响这家门店？")
    assert "最小证据集" in followup["prompt"]
    assert "不穷举无关可能" in followup["prompt"]
    assert started == [THREAD_ID, THREAD_ID]


def test_raw_events_are_not_forwarded_and_phases_are_fixed_chinese(tmp_path):
    marker = "RAW_SECRET_COMMAND_SQL_STDOUT"
    event = (
        "print(json.dumps({\"type\": \"item.completed\", \"item\": "
        "{\"type\": \"command_execution\", \"command\": " + repr(marker) + "}}))"
    )
    phases = []
    codex_runner = runner(tmp_path, success_script(event))

    asyncio.run(codex_runner.run(submission(), on_progress=phases.append))

    assert marker not in "".join(phases)
    assert phases
    assert set(phases) <= set(PROGRESS_PHASES)
    assert all(any("\u4e00" <= character <= "\u9fff" for character in phase) for phase in phases)


def test_raw_event_callback_receives_every_parsed_event_in_order(tmp_path):
    events = []

    result = asyncio.run(
        runner(tmp_path, success_script()).run(submission(), on_event=events.append)
    )

    assert result.reasons == result_text()
    assert [event["type"] for event in events] == [
        "thread.started", "item.completed", "turn.completed",
    ]
    assert events[-1]["usage"]["secret"] == "raw"


def test_strict_event_persistence_failure_aborts_the_codex_turn(tmp_path):
    def reject_event(_event):
        raise OSError("disk full")

    with pytest.raises(CodexRunnerError, match="日志持久化失败"):
        asyncio.run(
            runner(tmp_path, success_script()).run(
                submission(), on_event=reject_event, strict_events=True
            )
        )


def test_command_events_map_to_unique_key_progress_phases(tmp_path):
    events = "\n".join(
        f"print(json.dumps({event!r}, ensure_ascii=False))"
        for event in (
            {"type": "item.started", "item": {"type": "command_execution", "command": "cat skills/case-attribution-start/SKILL.md"}},
            {"type": "item.started", "item": {"type": "command_execution", "command": "caseagent query --sql RAW_SECRET_SQL"}},
            {"type": "item.started", "item": {"type": "command_execution", "command": "rg availableDate knowledge/code"}},
            {"type": "item.started", "item": {"type": "command_execution", "command": "cat skills/case-attribution-review/SKILL.md"}},
            {"type": "item.started", "item": {"type": "command_execution", "command": "cat skills/case-attribution-review/SKILL.md"}},
        )
    )
    phases = []

    asyncio.run(runner(tmp_path, success_script(events)).run(submission(), on_progress=phases.append))

    assert "正在查询门店与物料对象数据" in phases
    assert "正在追溯策略路由与可用日代码" in phases
    assert "正在交叉复核数据证据与代码证据" in phases
    assert phases.count("正在交叉复核数据证据与代码证据") == 1
    assert "RAW_SECRET_SQL" not in "".join(phases)


def test_jsonl_event_larger_than_default_stream_limit_is_supported(tmp_path):
    large_command = "RAW_LARGE_COMMAND_" + "x" * 70_000
    event = (
        "print(json.dumps({\"type\": \"item.started\", \"item\": "
        "{\"type\": \"command_execution\", \"command\": "
        + repr(large_command)
        + "}}))"
    )
    phases = []

    result = asyncio.run(
        runner(tmp_path, success_script(event)).run(
            submission(), on_progress=phases.append
        )
    )

    assert result.reasons == result_text()
    assert large_command not in "".join(phases)


@pytest.mark.parametrize(
    "text",
    (
        "普通文本结果",
        "```json\n{}\n```",
        "{not-json}",
        "[]",
    ),
)
def test_normal_codex_text_is_kept_as_reasons(tmp_path, text):
    body = f'''import json
print(json.dumps({{"type": "item.completed", "item": {{"type": "agent_message", "text": {text!r}}}}}, ensure_ascii=False))
'''

    result = asyncio.run(runner(tmp_path, body).run(submission()))

    assert result.reasons == text


@pytest.mark.parametrize("text", ("", " \t\n"))
def test_empty_final_result_is_rejected(tmp_path, text):
    body = f'''import json
print(json.dumps({{"type": "item.completed", "item": {{"type": "agent_message", "text": {text!r}}}}}, ensure_ascii=False))
'''

    with pytest.raises(CodexRunnerError, match="^归因结果格式无效$"):
        asyncio.run(runner(tmp_path, body).run(submission()))


def test_fake_codex_nonzero_failure_is_fixed_chinese(tmp_path):
    body = "import sys\nsys.stderr.write('RAW_SECRET')\nraise SystemExit(7)\n"

    with pytest.raises(CodexRunnerError, match="^归因执行失败$"):
        asyncio.run(runner(tmp_path, body).run(submission()))


def test_fake_codex_timeout_kills_process_group(tmp_path):
    body = "import time\ntime.sleep(60)\n"
    codex_runner = runner(tmp_path, body, timeout_seconds=0.05, checkpoint_seconds=30)

    with pytest.raises(CodexTimeoutError, match="^归因执行超时$"):
        asyncio.run(codex_runner.run(submission()))


def test_fake_codex_cancellation_kills_process_group(tmp_path):
    body = "import time\ntime.sleep(60)\n"
    codex_runner = runner(tmp_path, body, timeout_seconds=30, checkpoint_seconds=30)

    async def invoke():
        cancelled = asyncio.Event()
        task = asyncio.create_task(codex_runner.run(submission(), cancel_event=cancelled))
        await asyncio.sleep(0.05)
        cancelled.set()
        await task

    with pytest.raises(CodexCancelledError, match="^归因已取消$"):
        asyncio.run(invoke())


def test_checkpoint_uses_only_fixed_chinese_text(tmp_path):
    body = "import time\ntime.sleep(0.1)\n"
    phases = []
    codex_runner = runner(tmp_path, body, timeout_seconds=1, checkpoint_seconds=0.02)

    with pytest.raises(CodexRunnerError, match="^归因结果格式无效$"):
        asyncio.run(codex_runner.run(submission(), on_progress=phases.append))

    assert phases == ["任务仍在分析，尚未形成可公开初判"]
