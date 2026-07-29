import json
import os
import sqlite3
import subprocess
import sys
from pathlib import Path
from types import SimpleNamespace

from caseagent_host.casework.identity import HermesIdentityDirectory
from caseagent_host.casework.identity import FeishuContactLookup


def test_directory_resolves_all_persisted_feishu_identifiers(tmp_path):
    path = tmp_path / "state.db"
    with sqlite3.connect(path) as connection:
        connection.execute(
            "CREATE TABLE sessions (source TEXT, origin_json TEXT, started_at REAL)"
        )
        connection.execute(
            "INSERT INTO sessions VALUES (?, ?, ?)",
            (
                "feishu",
                json.dumps(
                    {
                        "user_name": "冯毅",
                        "user_id": "11812253",
                        "user_id_alt": "on_union",
                        "open_id": "ou_open",
                    },
                    ensure_ascii=False,
                ),
                2,
            ),
        )

    directory = HermesIdentityDirectory(path)

    assert directory.resolve("on_union") == "冯毅"
    assert directory.resolve("ou_open") == "冯毅"
    assert directory.resolve("11812253") == "冯毅"
    assert directory.resolve("missing") is None


def test_directory_prefers_newest_name_and_skips_malformed_rows(tmp_path):
    path = tmp_path / "state.db"
    with sqlite3.connect(path) as connection:
        connection.execute(
            "CREATE TABLE sessions (source TEXT, origin_json TEXT, started_at REAL)"
        )
        connection.executemany(
            "INSERT INTO sessions VALUES (?, ?, ?)",
            [
                ("feishu", json.dumps({"user_name": "旧名称", "user_id_alt": "on_user"}), 1),
                ("feishu", "not-json", 2),
                ("feishu", json.dumps({"user_name": "新名称", "user_id_alt": "on_user"}), 3),
            ],
        )

    assert HermesIdentityDirectory(path).resolve("on_user") == "新名称"


def test_directory_remote_fallback_is_persisted_and_reused(tmp_path):
    state_path = tmp_path / "state.db"
    cache_path = tmp_path / "caseagent" / "feishu_users.json"
    calls = []
    directory = HermesIdentityDirectory(state_path, cache_path)

    names = directory.resolve_many(
        {"on_missing"}, lookup=lambda identifier: calls.append(identifier) or "张三"
    )

    assert names["on_missing"] == "张三"
    assert calls == ["on_missing"]
    assert cache_path.stat().st_mode & 0o777 == 0o600
    assert HermesIdentityDirectory(state_path, cache_path).resolve("on_missing") == "张三"


def test_feishu_contact_lookup_infers_union_id_and_returns_name(tmp_path, monkeypatch):
    lookup = FeishuContactLookup(tmp_path / ".env")
    observed = {}

    class UserApi:
        def get(self, request):
            observed["request"] = request
            return SimpleNamespace(
                success=lambda: True,
                data=SimpleNamespace(user=SimpleNamespace(name="李四")),
            )

    client = SimpleNamespace(
        contact=SimpleNamespace(v3=SimpleNamespace(user=UserApi()))
    )
    monkeypatch.setattr(lookup, "_get_client", lambda: client)

    assert lookup("on_union") == "李四"
    assert observed["request"].user_id == "on_union"
    assert observed["request"].user_id_type == "union_id"


def test_feishu_user_directory_skill_script_uses_shared_resolver(tmp_path):
    path = tmp_path / "state.db"
    with sqlite3.connect(path) as connection:
        connection.execute(
            "CREATE TABLE sessions (source TEXT, origin_json TEXT, started_at REAL)"
        )
        connection.execute(
            "INSERT INTO sessions VALUES (?, ?, ?)",
            ("feishu", json.dumps({"user_name": "冯毅", "user_id_alt": "on_user"}, ensure_ascii=False), 1),
        )
    directory = HermesIdentityDirectory(path)

    assert directory.resolve("on_user") == "冯毅"
