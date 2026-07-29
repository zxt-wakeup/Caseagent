#!/usr/bin/env python3
"""Dispatch every validated case profile to the four-query fixed executor."""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import re
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from uuid import uuid4


MODULE_ROOT = Path(__file__).resolve().parent
REPO_ROOT = MODULE_ROOT.parents[2]
VALIDATOR_PATH = Path(__file__).with_name("validate_case_profile.py")
WORKFLOW_PATH = Path(__file__).with_name("case_workflow.py")
SAFE_SEGMENT = re.compile(r"[^A-Za-z0-9]+")


def _load_validator() -> Any:
    spec = importlib.util.spec_from_file_location("case_profile_validator", VALIDATOR_PATH)
    if spec is None or spec.loader is None:
        raise RuntimeError("case profile validator unavailable")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def write_json(path: Path, value: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def _safe_segment(value: str, *, fallback: str, max_length: int = 24) -> str:
    segment = SAFE_SEGMENT.sub("-", value.strip()).strip("-").lower()
    return (segment or fallback)[:max_length].strip("-")


def generate_case_id(profile: dict[str, Any]) -> str:
    """Build a readable business-object prefix plus a unique run suffix."""

    store = profile.get("store")
    material = profile.get("material")
    store = store if isinstance(store, dict) else {}
    material = material if isinstance(material, dict) else {}
    shop_id = _safe_segment(str(store.get("shop_id") or ""), fallback="")
    if shop_id:
        store_key = f"shop-{shop_id}"
    else:
        store_name = str(store.get("name") or "")
        store_hash = hashlib.sha256(store_name.encode("utf-8")).hexdigest()[:10]
        store_key = f"store-{store_hash}"
    parts = [
        _safe_segment(str(profile.get("case_type") or ""), fallback="case"),
        _safe_segment(str(profile.get("issue_date") or ""), fallback="unknown-date"),
        store_key,
        _safe_segment(str(material.get("code") or ""), fallback="unknown-material"),
        datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ"),
        uuid4().hex[:12],
    ]
    return "-".join(parts)[:120].rstrip("-")


def _dispatch_to_directory(
    profile_path: Path,
    profile: dict[str, Any],
    output_dir: Path,
    *,
    run: bool,
) -> dict[str, Any]:
    validator = _load_validator()
    case_id = str(profile["case_id"])
    normalized_profile_path = output_dir / "case_profile.json"
    profile = validator.validate_profile(profile)
    write_json(normalized_profile_path, profile)
    result_path = output_dir / "dispatch_result.json"
    result: dict[str, Any] = {
        "version": 1,
        "case_id": case_id,
        "route_id": profile["route_id"],
        "case_profile_ref": str(normalized_profile_path.resolve()),
        "source_profile_ref": str(profile_path.resolve()),
        "run_dir": str(output_dir.resolve()),
        "dispatched_at": datetime.now().astimezone().isoformat(),
    }
    prepare_cmd = [
        sys.executable,
        str(WORKFLOW_PATH),
        "prepare",
        "--case-profile",
        str(normalized_profile_path.resolve()),
        "--output-dir",
        str(output_dir.resolve()),
    ]
    prepared = subprocess.run(prepare_cmd, cwd=REPO_ROOT, text=True, capture_output=True, check=False)
    if prepared.returncode != 0:
        result.update(status="dispatch_failed", executor="case-attribution", stderr=prepared.stderr)
        write_json(result_path, result)
        raise RuntimeError(prepared.stderr.strip() or "executor prepare failed")
    manifest_path = output_dir / "case_run.json"
    result.update(status="prepared", executor="case-attribution", manifest_ref="case_run.json")
    if run:
        executed = subprocess.run(
            [sys.executable, str(WORKFLOW_PATH), "run", "--manifest", str(manifest_path)],
            cwd=REPO_ROOT,
            text=True,
            capture_output=True,
            check=False,
        )
        if executed.returncode != 0:
            result.update(status="run_failed", stderr=executed.stderr)
            write_json(result_path, result)
            raise RuntimeError(executed.stderr.strip() or "executor run failed")
        result["status"] = "ran"
    write_json(result_path, result)
    return result


def dispatch(profile_path: Path, output_root: Path, *, run: bool = True) -> dict[str, Any]:
    """Allocate a unique case_id and dispatch into a new child of output_root."""

    validator = _load_validator()
    draft = validator.validate_profile(validator.read_json(profile_path))
    output_root.mkdir(parents=True, exist_ok=True)
    case_id = generate_case_id(draft)
    output_dir = output_root / case_id
    output_dir.mkdir(parents=False, exist_ok=False)
    return _dispatch_to_directory(
        profile_path,
        {**draft, "case_id": case_id},
        output_dir,
        run=run,
    )


def dispatch_fixed_directory(
    profile_path: Path, output_dir: Path, *, run: bool = True
) -> dict[str, Any]:
    """Compatibility path for callers whose parent run already provides isolation."""

    validator = _load_validator()
    profile = validator.validate_profile(validator.read_json(profile_path))
    if not profile.get("case_id"):
        raise ValueError("--output-dir compatibility mode requires profile.case_id.")
    output_dir.mkdir(parents=True, exist_ok=True)
    return _dispatch_to_directory(profile_path, profile, output_dir, run=run)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--case-profile", type=Path, required=True)
    output = parser.add_mutually_exclusive_group(required=True)
    output.add_argument(
        "--output-root",
        type=Path,
        help="Root directory; each dispatch creates a unique case_id subdirectory.",
    )
    output.add_argument(
        "--output-dir",
        type=Path,
        help=(
            "Compatibility mode for an already-isolated exact directory; "
            "new interactive cases must use --output-root."
        ),
    )
    parser.add_argument("--prepare-only", action="store_true")
    args = parser.parse_args(argv)
    try:
        if args.output_root is not None:
            result = dispatch(
                args.case_profile, args.output_root, run=not args.prepare_only
            )
        else:
            result = dispatch_fixed_directory(
                args.case_profile, args.output_dir, run=not args.prepare_only
            )
    except Exception as exc:  # keep a machine-readable error for the worker
        print(json.dumps({"ok": False, "error": str(exc)}, ensure_ascii=False), file=sys.stderr)
        return 2
    print(json.dumps({"ok": True, **result}, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
