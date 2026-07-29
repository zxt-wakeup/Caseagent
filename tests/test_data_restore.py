from __future__ import annotations

import sqlite3
import sys
from pathlib import Path


SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"
if str(SCRIPTS) not in sys.path:
    sys.path.insert(0, str(SCRIPTS))

from backup_caseagent_data import create_backup
from restore_caseagent_data import restore_backup


def test_restore_requires_a_new_destination_and_preserves_data(tmp_path: Path) -> None:
    project = tmp_path / "project"
    hermes = project / ".local" / "state" / "hermes-home"
    home = hermes / "caseagent"
    home.mkdir(parents=True)
    database = home / "web_users.sqlite3"
    with sqlite3.connect(database) as connection:
        connection.execute("CREATE TABLE users (name TEXT PRIMARY KEY)")
        connection.execute("INSERT INTO users VALUES ('保留用户')")
    artifact = project / ".local/artifacts/case-1"
    artifact.mkdir(parents=True)
    (artifact / "case_run.json").write_text(
        '{"case_id": "case-1"}',
        encoding="utf-8",
    )
    backup = tmp_path / "backup"
    create_backup(project, hermes, backup)

    restored = tmp_path / "restored"
    receipt = restore_backup(backup, restored)

    assert receipt["status"] == "verified"
    restored_database = (
        restored / ".local/state/hermes-home/caseagent/web_users.sqlite3"
    )
    with sqlite3.connect(restored_database) as connection:
        assert connection.execute("SELECT name FROM users").fetchone() == ("保留用户",)
    assert (
        restored / ".local/artifacts/case-1/case_run.json"
    ).read_text(encoding="utf-8") == '{"case_id": "case-1"}'
