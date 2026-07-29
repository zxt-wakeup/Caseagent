#!/usr/bin/env python3
"""Rebuild code-derived subject knowledge after a full DataWorks snapshot refresh.

This script never edits ``knowledge/code``. It derives deterministic retrieval
metadata, repeated-field links, and schemas backed by explicit CREATE TABLE DDL.
Existing hand-written metric links and table schemas are preserved.
"""

from __future__ import annotations

import hashlib
import json
import re
from collections import Counter, defaultdict
from dataclasses import dataclass
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CODE_DIR = ROOT / "knowledge/code"
DOCS_DIR = ROOT / "knowledge/docs/modules"
METRIC_DIR = ROOT / "knowledge/metric_links"
MANIFEST_DIR = ROOT / "knowledge/manifests"
SCHEMA_DIR = ROOT / "knowledge/table_schema"

GENERATED_SCHEMA_MARKER = "<!-- generated-from-code-ddl -->"
GENERATED_METRIC_MARKER = "<!-- generated-from-code-field-index -->"

TABLE_REF_RE = re.compile(
    r"(?is)\b(?:from|join|insert\s+(?:overwrite|into)(?:\s+table)?|"
    r"update|merge\s+into)\s+`?([a-zA-Z_]\w*)`?\.`?([a-zA-Z_]\w*)`?"
)
CREATE_RE = re.compile(
    r"(?is)\bcreate\s+table\s+(?:if\s+not\s+exists\s+)?"
    r"(?:`?([a-zA-Z_]\w*)`?\.)?`?([a-zA-Z_]\w*)`?\s*\("
)
PY_TABLE_RE = re.compile(
    r"""(?is)\b(?:get_table|write_table|read_table)\s*\(\s*['"]"""
    r"([a-zA-Z_]\w*)\.([a-zA-Z_]\w*)"
)
OUTPUT_RE = re.compile(
    r"(?is)\binsert\s+(?:overwrite|into)(?:\s+table)?\s+"
    r"`?([a-zA-Z_]\w*)`?\.`?([a-zA-Z_]\w*)`?"
)

DOMAIN_RULES: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "anticheat",
        re.compile(r"(anticheat|black[_-]?list|risk|反作弊|黑产|封禁)", re.I),
    ),
    (
        "member_marketing",
        re.compile(r"(mbr|member|coupon|marketing|会员|营销|优惠券)", re.I),
    ),
    (
        "workforce_operation",
        re.compile(r"(schedule|shift|position|排班|岗位|工时)", re.I),
    ),
    (
        "forecasting",
        re.compile(r"(forecast|predict|预测|lgbm|tft|model)", re.I),
    ),
    (
        "inventory_ordering",
        re.compile(
            r"(jxc|inventory|stock|material|订货|开货|库存|物料|盘点|"
            r"replenish|sellout|seal[_-]?stock|opengoods|quota)",
            re.I,
        ),
    ),
    (
        "supply_chain",
        re.compile(
            r"(scm|gyl|supply|purchase|delivery|receive_bill|供应链|采购|"
            r"收货|配送|客户商品)",
            re.I,
        ),
    ),
    (
        "dish_operation",
        re.compile(r"(dish|bom|菜品|沽清|备菜|套餐|外卖)", re.I),
    ),
    (
        "platform_integration",
        re.compile(r"(feishu|api|push|monitor|alarm|飞书|推送|告警)", re.I),
    ),
)

NON_PRODUCTION_RE = re.compile(
    r"(?:^|[_\-.])(test|dev|tmp|copy|gray|backup)(?:[_\-.]|$)|"
    r"测试|草稿|临时|备份|副本",
    re.I,
)
IN_SCOPE_DOMAINS = {
    "inventory_ordering",
    "supply_chain",
    "forecasting",
    "dish_operation",
    "workforce_operation",
}
GENERIC_FIELDS = {
    "id",
    "ds",
    "dr",
    "ts",
    "type",
    "status",
    "source",
    "version",
    "create_time",
    "update_time",
    "modify_time",
    "etl_time",
    "etl_date",
    "data_time",
    "adb_time",
    "adb_date",
    "creator",
    "modifier",
    "flag",
}


@dataclass(frozen=True)
class DDL:
    project: str | None
    table: str
    source: str
    fields: tuple[tuple[str, str, str], ...]
    partitions: tuple[tuple[str, str, str], ...]

    @property
    def full_name(self) -> str:
        return f"{self.project}.{self.table}" if self.project else self.table


def strip_sql_comments(text: str) -> str:
    text = re.sub(r"(?s)/\*.*?\*/", " ", text)
    return re.sub(r"(?m)--[^\n]*$", " ", text)


def balanced_block(text: str, start: int) -> tuple[str | None, int | None]:
    depth = 1
    quote: str | None = None
    index = start
    while index < len(text):
        char = text[index]
        if quote:
            if char == quote and (index == 0 or text[index - 1] != "\\"):
                quote = None
        elif char in "'\"`":
            quote = char
        elif char == "(":
            depth += 1
        elif char == ")":
            depth -= 1
            if depth == 0:
                return text[start:index], index
        index += 1
    return None, None


def split_top_level(text: str) -> list[str]:
    items: list[str] = []
    start = 0
    depth = 0
    quote: str | None = None
    for index, char in enumerate(text):
        if quote:
            if char == quote and (index == 0 or text[index - 1] != "\\"):
                quote = None
        elif char in "'\"`":
            quote = char
        elif char in "(<[":
            depth += 1
        elif char in ")>]":
            depth = max(0, depth - 1)
        elif char == "," and depth == 0:
            items.append(text[start:index])
            start = index + 1
    items.append(text[start:])
    return items


def parse_columns(block: str) -> tuple[tuple[str, str, str], ...]:
    columns: list[tuple[str, str, str]] = []
    for item in split_top_level(block):
        match = re.match(
            r"""(?is)^\s*`?([a-zA-Z_]\w*)`?\s+
            ([a-zA-Z]+(?:\s*<[^>]+>|\s*\([^)]*\))?)
            (?:\s+comment\s+['"]([^'"]*)['"])?""",
            item,
            re.X,
        )
        if not match:
            continue
        name = match.group(1).lower()
        if name in {"primary", "constraint", "unique", "key", "partitioned"}:
            continue
        columns.append((name, re.sub(r"\s+", " ", match.group(2)).upper(), match.group(3) or ""))
    return tuple(columns)


def parse_ddls(text: str, source: str) -> list[DDL]:
    ddls: list[DDL] = []
    for match in CREATE_RE.finditer(text):
        block, end = balanced_block(text, match.end())
        if block is None or end is None:
            continue
        fields = parse_columns(block)
        if not fields:
            continue
        tail = text[end + 1 : end + 1200]
        partition_match = re.search(r"(?is)\bpartitioned\s+by\s*\(", tail)
        partitions: tuple[tuple[str, str, str], ...] = ()
        if partition_match:
            partition_block, _ = balanced_block(tail, partition_match.end())
            if partition_block is not None:
                partitions = parse_columns(partition_block)
        ddls.append(
            DDL(
                project=match.group(1),
                table=match.group(2),
                source=source,
                fields=fields,
                partitions=partitions,
            )
        )
    return ddls


def classify_domain(search_text: str) -> str:
    for domain, pattern in DOMAIN_RULES:
        if pattern.search(search_text):
            return domain
    return "analysis_or_other"


def module_maps() -> tuple[dict[str, str], list[tuple[re.Pattern[str], str]]]:
    index = json.loads((DOCS_DIR / "index.json").read_text())
    exact: dict[str, str] = {}
    aliases: list[tuple[re.Pattern[str], str]] = []
    for module in index["modules"]:
        doc = module["doc"]
        for key in ("trace_entries", "core_outputs", "direct_upstreams", "background_tasks"):
            for task in module.get(key, []):
                exact.setdefault(task, doc)
        for alias in module.get("aliases", []):
            if len(alias) >= 3 and re.fullmatch(r"[\w\u3400-\u9fff+=-]+", alias):
                aliases.append((re.compile(re.escape(alias), re.I), doc))
    return exact, aliases


def task_modules(
    filename: str,
    search_text: str,
    exact: dict[str, str],
    aliases: list[tuple[re.Pattern[str], str]],
) -> list[str]:
    docs: list[str] = []
    if filename in exact:
        docs.append(exact[filename])
    for pattern, doc in aliases:
        if doc not in docs and pattern.search(search_text):
            docs.append(doc)
        if len(docs) >= 4:
            break
    return docs or ["代码素材全量目录与范围边界.md"]


def markdown_escape(value: str) -> str:
    return value.replace("|", "\\|").replace("\n", " ")


def render_schema(full_name: str, ddls: list[DDL]) -> str:
    best = max(ddls, key=lambda item: (len(item.fields), len(item.partitions)))
    sources = sorted({item.source for item in ddls})
    lines = [
        GENERATED_SCHEMA_MARKER,
        f"# `{full_name}`",
        "",
        "- 来源：代码快照中的显式 `CREATE TABLE` DDL。",
        "- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。",
        "- 代码出处：" + "、".join(f"`knowledge/code/{source}`" for source in sources),
        "",
        "## 字段",
        "",
        "| 字段 | 类型 | 备注 |",
        "|---|---|---|",
    ]
    for name, field_type, comment in best.fields:
        lines.append(
            f"| `{name}` | `{markdown_escape(field_type)}` | {markdown_escape(comment)} |"
        )
    lines.extend(["", "## 分区", ""])
    if best.partitions:
        lines.extend(["| 字段 | 类型 | 备注 |", "|---|---|---|"])
        for name, field_type, comment in best.partitions:
            lines.append(
                f"| `{name}` | `{markdown_escape(field_type)}` | {markdown_escape(comment)} |"
            )
    else:
        lines.append("DDL 中未声明分区字段。")
    return "\n".join(lines) + "\n"


def render_metric(field: str, entries: list[tuple[str, str]]) -> str:
    lines = [
        GENERATED_METRIC_MARKER,
        f"# {field}",
        "",
        "## 定位结论",
        "",
        f"`{field}` 在当前代码快照的多个显式 DDL 中出现。此文件提供代码入口，不声明跨表统一业务口径；具体含义以目标表 DDL、赋值表达式和对象值为准。",
        "",
        "## 关键代码入口",
        "",
        "| 任务 | 声明表 |",
        "|---|---|",
    ]
    for source, table in entries[:20]:
        lines.append(f"| `knowledge/code/{source}` | `{table}` |")
    lines.extend(
        [
            "",
            "## 排查边界",
            "",
            "- 先从异常结果表确认字段值、对象键和分区。",
            "- 再读取对应任务中该字段的最终赋值或透传表达式。",
            "- 若只是透传或状态聚合，继续追直接上游；静态字段同名不能单独确认口径或根因。",
        ]
    )
    return "\n".join(lines) + "\n"


def write_json(path: Path, value: object) -> None:
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n")


def main() -> None:
    exact_modules, alias_modules = module_maps()
    code_rows: list[dict[str, object]] = []
    all_ddls: list[DDL] = []
    domain_counts: Counter[str] = Counter()
    lifecycle_counts: Counter[str] = Counter()

    for path in sorted(p for p in CODE_DIR.rglob("*") if p.is_file() and p.name != ".gitkeep"):
        relative = path.relative_to(CODE_DIR).as_posix()
        raw = path.read_text(errors="replace")
        clean = strip_sql_comments(raw) if path.suffix.lower() == ".sql" else raw
        ddls = parse_ddls(raw, relative) if path.suffix.lower() == ".sql" else []
        all_ddls.extend(ddls)

        table_refs = {
            f"{project}.{table}" for project, table in TABLE_REF_RE.findall(clean)
        }
        table_refs.update(
            f"{project}.{table}" for project, table in PY_TABLE_RE.findall(clean)
        )
        outputs = {
            f"{project}.{table}" for project, table in OUTPUT_RE.findall(clean)
        }
        outputs.update(ddl.full_name for ddl in ddls)
        search_text = " ".join([relative, *sorted(table_refs), *sorted(outputs)])
        domain = classify_domain(search_text)
        lifecycle = "non_production_candidate" if NON_PRODUCTION_RE.search(relative) else "production_candidate"
        domain_counts[domain] += 1
        lifecycle_counts[lifecycle] += 1

        code_rows.append(
            {
                "task": path.stem,
                "path": f"knowledge/code/{relative}",
                "kind": path.suffix.lower().lstrip(".") or "resource",
                "domain": domain,
                "in_inventory_ordering_scope": domain in IN_SCOPE_DOMAINS,
                "lifecycle": lifecycle,
                "outputs": sorted(outputs),
                "upstreams": sorted(table_refs - outputs),
                "ddl_fields": sorted({field[0] for ddl in ddls for field in ddl.fields}),
                "module_docs": task_modules(
                    path.name, search_text, exact_modules, alias_modules
                ),
                "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            }
        )

    knowledge_index = MANIFEST_DIR / "code_knowledge_index.jsonl"
    knowledge_index.write_text(
        "".join(json.dumps(row, ensure_ascii=False, sort_keys=True) + "\n" for row in code_rows)
    )

    ddl_by_table: dict[str, list[DDL]] = defaultdict(list)
    for ddl in all_ddls:
        if ddl.project:
            ddl_by_table[ddl.full_name].append(ddl)

    for path in SCHEMA_DIR.glob("*.md"):
        if (
            GENERATED_SCHEMA_MARKER in path.read_text(errors="ignore")
            and path.stem not in ddl_by_table
        ):
            path.unlink()

    generated_schema_paths: list[str] = []
    preserved_schema_paths: list[str] = []
    for full_name, ddls in sorted(ddl_by_table.items()):
        path = SCHEMA_DIR / f"{full_name}.md"
        if path.exists() and GENERATED_SCHEMA_MARKER not in path.read_text(errors="ignore"):
            preserved_schema_paths.append(path.name)
            continue
        path.write_text(render_schema(full_name, ddls))
        generated_schema_paths.append(path.name)

    task_domain = {row["path"].removeprefix("knowledge/code/"): row["domain"] for row in code_rows}
    field_entries: dict[str, set[tuple[str, str]]] = defaultdict(set)
    for ddl in all_ddls:
        if task_domain.get(ddl.source) not in IN_SCOPE_DOMAINS:
            continue
        for field, _, _ in (*ddl.fields, *ddl.partitions):
            if field not in GENERIC_FIELDS and re.fullmatch(r"[a-z][a-z0-9_]*", field):
                field_entries[field].add((ddl.source, ddl.full_name))

    generated_metrics: list[str] = []
    existing_metrics: list[str] = []
    candidate_fields = {
        field for field, entries in field_entries.items() if len({item[0] for item in entries}) >= 2
    }
    for path in METRIC_DIR.glob("*.md"):
        if (
            GENERATED_METRIC_MARKER in path.read_text(errors="ignore")
            and path.stem not in candidate_fields
        ):
            path.unlink()
    for field in sorted(candidate_fields):
        path = METRIC_DIR / f"{field}.md"
        if path.exists() and GENERATED_METRIC_MARKER not in path.read_text(errors="ignore"):
            existing_metrics.append(field)
            continue
        path.write_text(render_metric(field, sorted(field_entries[field])))
        generated_metrics.append(field)

    all_explicit_fields = sorted(field_entries)
    missing_single_use = sorted(
        field
        for field in all_explicit_fields
        if not (METRIC_DIR / f"{field}.md").exists()
    )
    metric_coverage = {
        "source": "explicit_create_table_ddl_in_inventory_ordering_scope",
        "candidate_fields": len(all_explicit_fields),
        "linked_fields": sum((METRIC_DIR / f"{field}.md").exists() for field in all_explicit_fields),
        "generated_repeated_field_links": generated_metrics,
        "preserved_handwritten_links": existing_metrics,
        "single_use_or_unlinked_fields": missing_single_use,
        "rule": "Generate a field link when the field is declared by at least two in-scope task files; keep one-off fields in this manifest.",
    }
    write_json(MANIFEST_DIR / "metric_link_coverage.json", metric_coverage)

    schema_docs = sorted(
        path.name
        for path in SCHEMA_DIR.glob("*.md")
        if not path.name.startswith("_")
    )
    ddl_summary = {
        "source_code_files": len(code_rows),
        "qualified_tables_with_explicit_ddl": len(ddl_by_table),
        "generated_or_refreshed_schema_docs": generated_schema_paths,
        "preserved_existing_schema_docs": preserved_schema_paths,
        "total_schema_docs": len(schema_docs),
        "rule": "Only explicit CREATE TABLE DDL is used for code-derived schemas; existing metadata-backed docs are never overwritten.",
    }
    write_json(SCHEMA_DIR / "_code_ddl_refresh_summary.json", ddl_summary)

    for manifest_name in ("_manifest.json", "_source_refresh_summary.json"):
        manifest_path = SCHEMA_DIR / manifest_name
        manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {}
        manifest["schema_docs"] = len(schema_docs)
        manifest["code_snapshot_files"] = len(code_rows)
        manifest["qualified_code_ddl_tables"] = len(ddl_by_table)
        manifest["code_ddl_generated_or_refreshed"] = len(generated_schema_paths)
        write_json(manifest_path, manifest)

    module_index = json.loads((DOCS_DIR / "index.json").read_text())
    subject_summary = {
        "code_files": len(code_rows),
        "code_position_index_rows": sum(
            1 for line in (MANIFEST_DIR / "code_position_index.jsonl").read_text().splitlines() if line
        ),
        "code_knowledge_index_rows": len(code_rows),
        "domain_counts": dict(sorted(domain_counts.items())),
        "lifecycle_counts": dict(sorted(lifecycle_counts.items())),
        "module_docs": len(list(DOCS_DIR.glob("*.md"))),
        "module_routes": len(module_index["modules"]),
        "metric_links": len(list(METRIC_DIR.glob("*.md"))),
        "explicit_ddl_metric_candidates": len(all_explicit_fields),
        "explicit_ddl_metric_candidates_linked": metric_coverage["linked_fields"],
        "table_schema_docs": len(schema_docs),
        "qualified_tables_with_explicit_ddl": len(ddl_by_table),
        "coverage_policy": {
            "all_code_files": "code_position_index.jsonl + code_knowledge_index.jsonl",
            "module_docs": "curated business routes plus full-snapshot boundary route",
            "metric_links": "handwritten links plus repeated fields from in-scope explicit DDL",
            "table_schema": "existing metadata docs plus explicit code DDL only",
        },
    }
    write_json(MANIFEST_DIR / "subject_coverage_summary.json", subject_summary)

    print(json.dumps(subject_summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
