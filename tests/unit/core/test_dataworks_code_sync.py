from __future__ import annotations

import json
import subprocess
from datetime import date
from pathlib import Path

import pytest


from caseagent.integrations.dataworks.settings import Settings
from caseagent.integrations.dataworks.client import (
    DataWorksError,
    RealDataWorksClient,
    _build_credential_client,
)
from caseagent.integrations.dataworks.schedule import LABEL, build_plist
from caseagent.integrations.dataworks.sync import (
    SyncOptions,
    resolve_mode,
    run_sync,
    target_path_for_task,
)


class FakeClient:
    def __init__(self, tasks: list[dict[str, str]], codes: dict[str, str]) -> None:
        self.tasks = tasks
        self.codes = codes
        self.fetch_calls: list[str] = []

    def list_files(self, keyword: str = "") -> list[dict[str, str]]:
        if not keyword:
            return list(self.tasks)
        return [task for task in self.tasks if keyword in task["task_name"]]

    def fetch_code(self, task: dict[str, str], *, project_env: str) -> str:
        assert project_env == "PROD"
        self.fetch_calls.append(task["task_name"])
        return self.codes[task["task_name"]]


def make_settings(root: Path) -> Settings:
    return Settings(
        project_root=root,
        project_identifier="project",
        project_id="1",
        endpoint="dataworks.cn-beijing.aliyuncs.com",
        timeout_sec=10,
        published_env="PROD",
    )


def make_options(root: Path, *, mode: str = "incremental") -> SyncOptions:
    return SyncOptions(
        out_dir=root / "knowledge" / "code",
        index_path=root / "knowledge" / "manifests" / "code_position_index.jsonl",
        state_path=root / "runtime" / "dataworks-code-sync" / "state.json",
        mode=mode,
    )


def test_incremental_sync_writes_changed_code_and_then_skips(tmp_path: Path) -> None:
    tasks = [
        {
            "task_name": "demo_task",
            "node_id": "n1",
            "file_id": "f1",
            "last_edit_time": "2026-07-16 01:00:00",
        }
    ]
    client = FakeClient(tasks, {"demo_task": "select 1;\n"})
    settings = make_settings(tmp_path)
    options = make_options(tmp_path)

    first = run_sync(settings, options, client=client)

    target = options.out_dir / "demo_task.sql"
    assert first.updated == 1
    assert target.read_text(encoding="utf-8") == "select 1;\n"
    index_entry = json.loads(options.index_path.read_text(encoding="utf-8"))
    assert index_entry == {
        "kind": "sql",
        "line_count": 1,
        "path": "knowledge/code/demo_task.sql",
        "stem": "demo_task",
        "task": "demo_task.sql",
    }

    second = run_sync(settings, options, client=client)

    assert second.skipped == 1
    assert client.fetch_calls == ["demo_task"]


def test_full_sync_refetches_and_preserves_existing_index_metadata(tmp_path: Path) -> None:
    tasks = [
        {
            "task_name": "demo.py",
            "node_id": "n1",
            "file_id": "f1",
            "last_edit_time": "same",
        }
    ]
    client = FakeClient(tasks, {"demo.py": "print('new')\n"})
    settings = make_settings(tmp_path)
    options = make_options(tmp_path, mode="full")
    target = options.out_dir / "demo.py"
    target.parent.mkdir(parents=True)
    target.write_text("print('old')\n", encoding="utf-8")
    options.index_path.parent.mkdir(parents=True)
    options.index_path.write_text(
        json.dumps(
            {
                "deduped_from": ["legacy/demo.py"],
                "kind": "python",
                "line_count": 1,
                "path": "knowledge/code/demo.py",
                "stem": "demo",
                "task": "demo.py",
            }
        )
        + "\n",
        encoding="utf-8",
    )

    result = run_sync(settings, options, client=client)

    assert result.updated == 1
    entry = json.loads(options.index_path.read_text(encoding="utf-8"))
    assert entry["deduped_from"] == ["legacy/demo.py"]
    assert target.read_text(encoding="utf-8") == "print('new')\n"


def test_sync_preserves_dirty_git_file(tmp_path: Path) -> None:
    subprocess.run(["git", "init", "-q"], cwd=tmp_path, check=True)
    target = tmp_path / "knowledge" / "code" / "demo_task.sql"
    target.parent.mkdir(parents=True)
    target.write_text("select 1;\n", encoding="utf-8")
    subprocess.run(["git", "add", str(target.relative_to(tmp_path))], cwd=tmp_path, check=True)
    subprocess.run(
        [
            "git",
            "-c",
            "user.name=Test",
            "-c",
            "user.email=test@example.invalid",
            "commit",
            "-qm",
            "initial",
        ],
        cwd=tmp_path,
        check=True,
    )
    target.write_text("select 'local';\n", encoding="utf-8")

    client = FakeClient(
        [
            {
                "task_name": "demo_task",
                "node_id": "n2",
                "file_id": "f2",
                "last_edit_time": "new",
            }
        ],
        {"demo_task": "select 'remote';\n"},
    )

    result = run_sync(make_settings(tmp_path), make_options(tmp_path, mode="full"), client=client)

    assert result.conflicts == 1
    assert not result.ok
    assert target.read_text(encoding="utf-8") == "select 'local';\n"


def test_settings_rejects_credentials_in_git_config(tmp_path: Path) -> None:
    config = tmp_path / "config" / "dataworks.yaml"
    config.parent.mkdir(parents=True)
    config.write_text(
        "project_identifier: p\n"
        "project_id: '1'\n"
        "endpoint: dataworks.cn-beijing.aliyuncs.com\n"
        "timeout_sec: 10\n"
        "access_key_secret: forbidden\n",
        encoding="utf-8",
    )

    with pytest.raises(ValueError, match="Do not store credentials"):
        Settings.from_yaml(config, project_root=tmp_path)


def test_settings_resolves_local_credential_config_path(tmp_path: Path) -> None:
    config = tmp_path / "config" / "dataworks.yaml"
    config.parent.mkdir(parents=True)
    config.write_text(
        "project_identifier: p\n"
        "project_id: '1'\n"
        "endpoint: dataworks.cn-beijing.aliyuncs.com\n"
        "timeout_sec: 10\n"
        "credential_config: config/data_value_query.yaml\n",
        encoding="utf-8",
    )

    settings = Settings.from_yaml(config, project_root=tmp_path)

    assert settings.credential_config_path == (
        tmp_path / "config" / "data_value_query.yaml"
    ).resolve()


def test_credential_client_falls_back_to_existing_odps_identity(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from alibabacloud_credentials import client as credential_client_module

    class FakeCredentialClient:
        def __init__(self, config: object | None = None) -> None:
            self.config = config

        def get_credential(self) -> object:
            if self.config is None:
                raise RuntimeError("default chain unavailable")
            return object()

    monkeypatch.setattr(credential_client_module, "Client", FakeCredentialClient)
    credential_path = tmp_path / "config" / "data_value_query.yaml"
    credential_path.parent.mkdir(parents=True)
    credential_path.write_text(
        "ODPS_ACCESS_ID: test-id\nODPS_SECRET_ACCESS_KEY: test-secret\n",
        encoding="utf-8",
    )
    settings = make_settings(tmp_path)
    settings = Settings(
        **{**settings.__dict__, "credential_config_path": credential_path}
    )

    client = _build_credential_client(settings)

    assert isinstance(client, FakeCredentialClient)
    assert client.config.type == "access_key"
    assert client.config.access_key_id == "test-id"


def test_launchd_plist_runs_auto_sync_daily(tmp_path: Path) -> None:
    python_path = tmp_path / ".venv" / "bin" / "python"

    payload = build_plist(
        project_root=tmp_path,
        python_path=python_path,
        hour=6,
        minute=30,
    )

    assert payload["Label"] == LABEL
    assert payload["StartCalendarInterval"] == {"Hour": 6, "Minute": 30}
    assert payload["ProgramArguments"][-2:] == ["--mode", "auto"]
    assert "EnvironmentVariables" not in payload


def test_text_resource_falls_back_to_file_content(tmp_path: Path) -> None:
    class ResourceClient(RealDataWorksClient):
        def __post_init__(self) -> None:
            pass

        def _fetch_node_code(
            self, *, task_name: str, node_id: str, project_env: str
        ) -> str:
            raise DataWorksError("published node unavailable")

        def _fetch_file_content(self, *, task_name: str, file_id: str) -> str:
            return "print('resource')\n"

    client = ResourceClient(make_settings(tmp_path), sdk_client=object())

    code = client.fetch_code(
        {"task_name": "resource.py", "node_id": "node", "file_id": "file"},
        project_env="PROD",
    )

    assert code == "print('resource')\n"


def test_sql_does_not_fallback_to_draft_file_content(tmp_path: Path) -> None:
    class SqlClient(RealDataWorksClient):
        def __post_init__(self) -> None:
            pass

        def _fetch_node_code(
            self, *, task_name: str, node_id: str, project_env: str
        ) -> str:
            raise DataWorksError("published node unavailable")

        def _fetch_file_content(self, *, task_name: str, file_id: str) -> str:
            raise AssertionError("SQL must not fall back to draft file content")

    client = SqlClient(make_settings(tmp_path), sdk_client=object())

    with pytest.raises(DataWorksError, match="published node unavailable"):
        client.fetch_code(
            {"task_name": "task.sql", "node_id": "node", "file_id": "file"},
            project_env="PROD",
        )


def test_auto_mode_is_full_on_sunday_and_incremental_otherwise() -> None:
    assert resolve_mode("auto", today=date(2026, 7, 19)) == "full"
    assert resolve_mode("auto", today=date(2026, 7, 20)) == "incremental"


def test_task_name_cannot_escape_output_directory(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="path separator"):
        target_path_for_task(tmp_path, "../escape.sql")
