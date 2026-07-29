from __future__ import annotations

from pathlib import Path

from scripts.backup_caseagent_data import discover_sources


def test_external_state_home_preserves_relative_paths(tmp_path: Path) -> None:
    project = tmp_path / "project"
    project.mkdir()
    state_home = tmp_path / "durable-state"
    first = state_home / "users.json"
    second = state_home / "cron" / "jobs.json"
    first.parent.mkdir(parents=True)
    second.parent.mkdir(parents=True)
    first.write_text("caseagent", encoding="utf-8")
    second.write_text("sessions", encoding="utf-8")

    paths = {
        item.archive_path.as_posix()
        for item in discover_sources(project, state_home)
    }

    assert "external-caseagent-state/users.json" in paths
    assert "external-caseagent-state/cron/jobs.json" in paths
