#!/usr/bin/env python3
"""Validate distilled knowledge coverage and all local routing targets."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
from typing import Any


MODULE_ROOT = Path(__file__).resolve().parent
REPO_ROOT = MODULE_ROOT.parents[2]
MANIFEST_PATH = REPO_ROOT / "knowledge/manifests/knowledge_distillation_index.json"
REGISTRY_PATH = MODULE_ROOT / "resources" / "specialized_route_registry.json"
MODULE_INDEX_PATH = REPO_ROOT / "knowledge/docs/modules/index.json"


def load_json(path: Path) -> dict[str, Any]:
    return json.loads(path.read_text(encoding="utf-8"))


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def validate(source_root: Path | None = None) -> dict[str, int]:
    manifest = load_json(MANIFEST_PATH)
    registry = load_json(REGISTRY_PATH)
    module_index = load_json(MODULE_INDEX_PATH)
    errors: list[str] = []

    source_entries = manifest["source_documents"]
    source_names = [entry["source"] for entry in source_entries]
    if len(source_names) != len(set(source_names)):
        errors.append("knowledge manifest contains duplicate source documents")

    route_ids = {registry["ordinary_route"]["id"]}
    route_ids.update(route["id"] for route in registry["routes"])
    for entry in source_entries:
        for relative_path in entry["targets"]:
            if not (REPO_ROOT / relative_path).is_file():
                errors.append(f"missing distilled target: {entry['source']} -> {relative_path}")
        for route_id in entry["routes"]:
            if route_id not in route_ids:
                errors.append(f"unknown route: {entry['source']} -> {route_id}")

    routes = [registry["ordinary_route"], *registry["routes"]]
    routed_docs: set[str] = set()
    for route in routes:
        for relative_path in [*route["first_tasks"], *route["local_docs"]]:
            if not (REPO_ROOT / relative_path).is_file():
                errors.append(f"missing route target: {route['id']} -> {relative_path}")
        routed_docs.update(Path(path).name for path in route["local_docs"])

    indexed_docs = {module["doc"] for module in module_index["modules"]}
    actual_docs = {
        path.name
        for path in (REPO_ROOT / "knowledge/docs/modules").glob("*.md")
    }
    for doc in sorted(actual_docs - indexed_docs):
        errors.append(f"module document is not indexed: {doc}")
    for doc in sorted(indexed_docs - actual_docs):
        errors.append(f"module index points to missing document: {doc}")
    for doc in sorted(actual_docs - routed_docs):
        errors.append(f"module document is not reachable from a route: {doc}")
    code_root = REPO_ROOT / "knowledge/code"
    for module in module_index["modules"]:
        # trace/core/background fields are executable entry points. Direct
        # upstreams may intentionally be source table names with no local task.
        for field in ("trace_entries", "core_outputs", "background_tasks"):
            for task in module[field]:
                if Path(task).suffix not in {".sql", ".py"}:
                    continue
                if not (code_root / task).is_file():
                    errors.append(
                        f"module index points to missing task: "
                        f"{module['module']}[{field}] -> {task}"
                    )

    if source_root is None:
        configured = Path(manifest["source_root_logical"])
        source_root = configured if configured.is_dir() else None
    if source_root is not None:
        actual_sources = {path.name for path in source_root.glob("*.md")}
        expected_sources = set(source_names)
        for name in sorted(actual_sources - expected_sources):
            errors.append(f"new source document is not distilled: {name}")
        for name in sorted(expected_sources - actual_sources):
            errors.append(f"manifest source document is missing: {name}")
        for entry in source_entries:
            path = source_root / entry["source"]
            if path.is_file() and sha256(path) != entry["sha256"]:
                errors.append(f"source document changed and needs re-distillation: {entry['source']}")

    if errors:
        raise ValueError("\n".join(errors))

    return {
        "source_documents": len(source_entries),
        "routes": len(routes),
        "module_documents": len(actual_docs),
    }


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Validate all distilled source knowledge and local route targets."
    )
    parser.add_argument(
        "--source-root",
        type=Path,
        help="Optional current source knowledge directory; hashes are checked when present.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    counts = validate(args.source_root)
    print(
        "knowledge coverage valid: "
        f"{counts['source_documents']} sources, "
        f"{counts['routes']} routes, "
        f"{counts['module_documents']} module docs"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
