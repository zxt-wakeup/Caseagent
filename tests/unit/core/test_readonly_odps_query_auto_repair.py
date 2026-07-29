from __future__ import annotations

import json

import pytest

import caseagent.attribution.readonly_query as query


def write_schema(tmp_path, table: str, *, fields: list[str], partitions: list[str]) -> None:
    lines = [f"# {table}", "", "## 字段", "", "| 字段 | 类型 | 备注 |", "|---|---|---|"]
    lines.extend(f"| `{name}` | `STRING` | |" for name in fields)
    lines.extend(["", "## 分区", "", "| 分区字段 | 类型 | 备注 |", "|---|---|---|"])
    lines.extend(f"| `{name}` | `STRING` | |" for name in partitions)
    (tmp_path / f"{table}.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def test_qualified_column_and_partition_are_repaired_from_local_schema(tmp_path):
    write_schema(
        tmp_path,
        "udi.inventory_flow",
        fields=["id", "shop_id", "pt"],
        partitions=["pt"],
    )
    statement = (
        "SELECT f.data_id, f.shop_id FROM udi.inventory_flow f "
        "WHERE f.ds = '20260720' LIMIT 10"
    )

    repaired, repairs = query.repair_qualified_columns_from_local_schema(
        statement,
        schema_dir=tmp_path,
    )

    assert "f.id" in repaired
    assert "f.pt = '20260720'" in repaired
    assert [(item["from"], item["to"]) for item in repairs] == [
        ("f.data_id", "f.id"),
        ("f.ds", "f.pt"),
    ]
    assert query.validate_readonly_sql(repaired, partition_columns=("pt",))


def test_odps_unresolved_column_retries_once_without_model_turn(tmp_path, monkeypatch):
    write_schema(
        tmp_path,
        "udi.inventory_flow",
        fields=["id", "shop_id", "ds"],
        partitions=["ds"],
    )
    attempts = []

    def fake_execute(statement, _config, **_kwargs):
        attempts.append(statement)
        if len(attempts) == 1:
            raise RuntimeError("column data_id cannot be resolved")
        return [{"id": 7}]

    monkeypatch.setattr(query, "execute_query_with_retries", fake_execute)

    effective, rows, repairs = query.execute_query_with_auto_repairs(
        "SELECT data_id FROM udi.inventory_flow WHERE ds = '20260720' LIMIT 10",
        {},
        reader_limit=10,
        retries=0,
        auto_repairs=1,
        schema_dir=tmp_path,
    )

    assert len(attempts) == 2
    assert "SELECT id" in effective
    assert rows == [{"id": 7}]
    assert repairs == [
        {
            "kind": "odps_unresolved_column",
            "table": "udi.inventory_flow",
            "from": "data_id",
            "to": "id",
        }
    ]


def test_ambiguous_schema_error_is_returned_to_model(tmp_path, monkeypatch):
    for table in ("udi.flow_a", "udi.flow_b"):
        write_schema(
            tmp_path,
            table,
            fields=["id", "shop_id", "ds"],
            partitions=["ds"],
        )

    def fail(*_args, **_kwargs):
        raise RuntimeError("column data_id cannot be resolved")

    monkeypatch.setattr(query, "execute_query_with_retries", fail)

    with pytest.raises(RuntimeError, match="data_id cannot be resolved"):
        query.execute_query_with_auto_repairs(
            "SELECT data_id FROM udi.flow_a a JOIN udi.flow_b b "
            "ON a.shop_id = b.shop_id WHERE a.ds = '20260720' LIMIT 10",
            {},
            reader_limit=10,
            retries=0,
            auto_repairs=2,
            schema_dir=tmp_path,
        )


def test_strict_sql_skips_all_schema_rewrites(monkeypatch):
    observed = {}

    def fail_if_repaired(*_args, **_kwargs):
        raise AssertionError("strict SQL must not enter local schema repair")

    def fake_execute(
        statement,
        _config,
        *,
        reader_limit,
        retries,
        retry_base_delay,
        query_timeout_sec,
        auto_repairs,
        schema_dir,
    ):
        observed.update(
            statement=statement,
            reader_limit=reader_limit,
            auto_repairs=auto_repairs,
        )
        return statement, [], []

    monkeypatch.setattr(
        query,
        "repair_qualified_columns_from_local_schema",
        fail_if_repaired,
    )
    monkeypatch.setattr(
        query,
        "parse_simple_yaml",
        lambda _path: {"default_max_rows": "20"},
    )
    monkeypatch.setattr(
        query,
        "execute_query_with_auto_repairs",
        fake_execute,
    )
    args = query.build_parser().parse_args(
        [
            "--sql",
            "SELECT material_code FROM example WHERE ds = '20260720' LIMIT 20",
            "--strict-sql",
        ]
    )

    assert query.run_query(args) == 0
    assert observed["statement"] == (
        "SELECT material_code FROM example WHERE ds = '20260720' LIMIT 20"
    )
    assert observed["reader_limit"] == 20
    assert observed["auto_repairs"] == 0


def test_display_is_compact_but_evidence_artifact_remains_lossless(tmp_path, capsys):
    rows = [{"id": index, "payload": "x" * 80} for index in range(25)]
    query.emit_table(rows, max_rows=3, max_cell_chars=16)
    displayed = capsys.readouterr().out

    assert "display truncated to 3 of 25 rows" in displayed
    assert "x" * 17 not in displayed

    artifact = tmp_path / "query.json"
    query.write_query_evidence(
        artifact,
        statement="SELECT id, payload FROM t WHERE ds = '20260720' LIMIT 25",
        original_statement="SELECT data_id, payload FROM t WHERE ds = '20260720' LIMIT 25",
        auto_repairs=[{"kind": "test", "table": "t", "from": "data_id", "to": "id"}],
        rows=rows,
    )
    payload = json.loads(artifact.read_text(encoding="utf-8"))
    assert payload["row_count"] == 25
    assert payload["rows"][-1]["payload"] == "x" * 80
    assert payload["original_sql"].startswith("SELECT data_id")
    assert payload["auto_repairs"][0]["to"] == "id"
