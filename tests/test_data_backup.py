from __future__ import annotations

import sqlite3
from pathlib import Path

import pytest

from scripts.backup_caseagent_data import (
    MANIFEST_NAME,
    create_backup,
    discover_sources,
    verify_backup,
)


def _fixture_project(tmp_path: Path) -> tuple[Path, Path]:
    project = tmp_path / "project"
    hermes_home = project / ".local" / "state" / "hermes-home"
    caseagent_home = hermes_home / "caseagent"
    caseagent_home.mkdir(parents=True)
    database = caseagent_home / "web_cases.sqlite3"
    with sqlite3.connect(database) as connection:
        connection.execute("PRAGMA journal_mode=WAL")
        connection.execute("CREATE TABLE cases (id TEXT PRIMARY KEY, result TEXT)")
        connection.execute("INSERT INTO cases VALUES ('case-1', 'verified')")
    (caseagent_home / "feishu_users.json").write_text(
        '{"users": 1}', encoding="utf-8"
    )
    artifact = project / ".local" / "artifacts" / "case-1"
    artifact.mkdir(parents=True)
    (artifact / "case_run.json").write_text('{"case_id": "case-1"}', encoding="utf-8")
    ignored = project / ".local" / "artifacts" / "dataworks-sdk-venv"
    ignored.mkdir()
    (ignored / "installed.txt").write_text("not durable data", encoding="utf-8")
    return project, hermes_home


def test_discovery_includes_databases_users_and_case_artifacts(tmp_path: Path) -> None:
    project, hermes_home = _fixture_project(tmp_path)

    paths = {
        item.archive_path.as_posix()
        for item in discover_sources(project, hermes_home)
    }

    assert ".local/state/hermes-home/caseagent/web_cases.sqlite3" in paths
    assert ".local/state/hermes-home/caseagent/feishu_users.json" in paths
    assert ".local/artifacts/case-1/case_run.json" in paths
    assert not any("dataworks-sdk-venv" in path for path in paths)


def test_backup_is_consistent_and_verifiable(tmp_path: Path) -> None:
    project, hermes_home = _fixture_project(tmp_path)
    destination = tmp_path / "backup"

    manifest = create_backup(project, hermes_home, destination)
    verified = verify_backup(destination)

    assert manifest == verified
    assert (destination / MANIFEST_NAME).is_file()
    copied_database = (
        destination / ".local/state/hermes-home/caseagent/web_cases.sqlite3"
    )
    with sqlite3.connect(copied_database) as connection:
        assert connection.execute("SELECT result FROM cases").fetchone() == ("verified",)


def test_verification_detects_tampering(tmp_path: Path) -> None:
    project, hermes_home = _fixture_project(tmp_path)
    destination = tmp_path / "backup"
    create_backup(project, hermes_home, destination)
    artifact = destination / ".local/artifacts/case-1/case_run.json"
    artifact.write_text("changed", encoding="utf-8")

    with pytest.raises(RuntimeError, match="checksum mismatch"):
        verify_backup(destination)
