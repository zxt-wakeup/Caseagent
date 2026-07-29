from __future__ import annotations

from pathlib import Path

from scripts.backup_caseagent_data import discover_sources


def test_external_hermes_home_preserves_relative_paths(tmp_path: Path) -> None:
    project = tmp_path / "project"
    project.mkdir()
    hermes_home = tmp_path / "durable-state"
    first = hermes_home / "caseagent" / "users.json"
    second = hermes_home / "sessions" / "users.json"
    first.parent.mkdir(parents=True)
    second.parent.mkdir(parents=True)
    first.write_text("caseagent", encoding="utf-8")
    second.write_text("sessions", encoding="utf-8")

    paths = {
        item.archive_path.as_posix()
        for item in discover_sources(project, hermes_home)
    }

    assert "external-hermes-home/caseagent/users.json" in paths
    assert "external-hermes-home/sessions/users.json" in paths
