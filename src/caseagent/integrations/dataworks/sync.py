#!/usr/bin/env python3
from __future__ import annotations

import argparse
import hashlib
import json
import os
import subprocess
import sys
import tempfile
from dataclasses import dataclass, field
from datetime import date, datetime, timezone
from pathlib import Path
from typing import Iterable


from caseagent.integrations.dataworks.client import (
    CodeClient,
    DataWorksError,
    RealDataWorksClient,
)
from caseagent.integrations.dataworks.settings import DEFAULT_CONFIG_PATH, Settings


DEFAULT_OUT_DIR = Path("knowledge/code")
DEFAULT_INDEX_PATH = Path("knowledge/manifests/code_position_index.jsonl")
DEFAULT_STATE_PATH = Path(".local/state/dataworks-code-sync/state.json")


@dataclass(frozen=True)
class SyncOptions:
    out_dir: Path
    index_path: Path
    state_path: Path
    mode: str = "auto"
    task_names: tuple[str, ...] = ()
    max_tasks: int = 0
    dry_run: bool = False
    overwrite_dirty: bool = False
    today: date | None = None


@dataclass
class SyncSummary:
    mode: str
    total: int = 0
    fetched: int = 0
    updated: int = 0
    unchanged: int = 0
    skipped: int = 0
    conflicts: int = 0
    failed: int = 0
    changed_paths: list[Path] = field(default_factory=list)

    @property
    def ok(self) -> bool:
        return self.failed == 0 and self.conflicts == 0


def resolve_mode(mode: str, *, today: date | None = None) -> str:
    if mode != "auto":
        return mode
    current = today or date.today()
    return "full" if current.weekday() == 6 else "incremental"


def run_sync(
    settings: Settings,
    options: SyncOptions,
    *,
    client: CodeClient | None = None,
) -> SyncSummary:
    mode = resolve_mode(options.mode, today=options.today)
    summary = SyncSummary(mode=mode)
    api = client or RealDataWorksClient(settings)
    state = load_state(options.state_path)

    tasks = collect_tasks(api, options.task_names)
    tasks = [task for task in tasks if task.get("node_id")]
    if options.max_tasks > 0:
        tasks = tasks[: options.max_tasks]
    validate_targets(tasks, options.out_dir)
    summary.total = len(tasks)

    task_state = state.setdefault("tasks", {})
    if not isinstance(task_state, dict):
        task_state = {}
        state["tasks"] = task_state

    for task in tasks:
        task_name = task["task_name"]
        target = target_path_for_task(options.out_dir, task_name)
        relative_target = relative_display_path(target, settings.project_root)
        previous = task_state.get(task_name, {})
        if not isinstance(previous, dict):
            previous = {}

        if mode == "incremental" and can_skip_fetch(task, target, previous):
            summary.skipped += 1
            print_status("SKIPPED", task, relative_target)
            continue

        try:
            code = api.fetch_code(task, project_env=settings.published_env)
            summary.fetched += 1
        except Exception as exc:  # Continue other tasks and fail the run at the end.
            summary.failed += 1
            print_status("FAILED", task, relative_target, detail=str(exc), stream=sys.stderr)
            continue

        old_code = target.read_text(encoding="utf-8") if target.is_file() else None
        code_hash = sha256_text(code)
        if old_code == code:
            summary.unchanged += 1
            task_state[task_name] = state_entry(task, target, code_hash, settings.project_root)
            print_status("UNCHANGED", task, relative_target)
            continue

        if target.exists() and is_git_dirty(target, settings.project_root) and not options.overwrite_dirty:
            summary.conflicts += 1
            print_status(
                "CONFLICT",
                task,
                relative_target,
                detail="local Git working-tree change preserved; use --overwrite-dirty to replace",
                stream=sys.stderr,
            )
            continue

        if options.dry_run:
            summary.updated += 1
            print_status("WOULD_UPDATE", task, relative_target)
            continue

        atomic_write_text(target, code)
        summary.updated += 1
        summary.changed_paths.append(target)
        task_state[task_name] = state_entry(task, target, code_hash, settings.project_root)
        print_status("UPDATED", task, relative_target)

    if not options.dry_run:
        if summary.changed_paths:
            update_code_index(
                options.index_path,
                summary.changed_paths,
                project_root=settings.project_root,
            )
        state.update(
            {
                "schema_version": 1,
                "last_run_at": datetime.now(timezone.utc).isoformat(),
                "last_run_mode": mode,
                "last_run_status": "success" if summary.ok else "partial",
            }
        )
        atomic_write_text(
            options.state_path,
            json.dumps(state, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        )
    return summary


def collect_tasks(client: CodeClient, task_names: Iterable[str]) -> list[dict[str, str]]:
    requested = tuple(dict.fromkeys(name.strip() for name in task_names if name.strip()))
    raw: list[dict[str, str]] = []
    if requested:
        for task_name in requested:
            matches = [
                item
                for item in client.list_files(task_name)
                if item.get("task_name", "").strip() == task_name
            ]
            if len(matches) != 1:
                raise DataWorksError(
                    f"Expected one exact DataWorks task named {task_name}, found {len(matches)}."
                )
            raw.extend(matches)
    else:
        raw = client.list_files("")

    deduped: dict[str, dict[str, str]] = {}
    duplicates: set[str] = set()
    for item in raw:
        task_name = item.get("task_name", "").strip()
        if not task_name:
            continue
        normalized = {
            "task_name": task_name,
            "node_id": item.get("node_id", "").strip(),
            "file_id": item.get("file_id", "").strip(),
            "last_edit_time": item.get("last_edit_time", "").strip(),
        }
        if task_name in deduped and deduped[task_name] != normalized:
            duplicates.add(task_name)
        deduped[task_name] = normalized
    if duplicates:
        raise DataWorksError(
            "DataWorks returned duplicate task names with different identities: "
            + ", ".join(sorted(duplicates))
        )
    return [deduped[name] for name in sorted(deduped, key=str.casefold)]


def target_path_for_task(out_dir: Path, task_name: str) -> Path:
    if not task_name or task_name in {".", ".."}:
        raise ValueError("DataWorks task name is empty or unsafe.")
    if Path(task_name).name != task_name or "/" in task_name or "\\" in task_name:
        raise ValueError(f"DataWorks task name contains a path separator: {task_name}")
    file_name = task_name if Path(task_name).suffix else f"{task_name}.sql"
    return out_dir / file_name


def validate_targets(tasks: list[dict[str, str]], out_dir: Path) -> None:
    targets: dict[Path, str] = {}
    for task in tasks:
        task_name = task["task_name"]
        target = target_path_for_task(out_dir, task_name)
        previous = targets.get(target)
        if previous and previous != task_name:
            raise ValueError(
                f"DataWorks tasks map to the same local file: {previous}, {task_name}"
            )
        targets[target] = task_name


def can_skip_fetch(task: dict[str, str], target: Path, previous: dict[str, object]) -> bool:
    if not target.is_file() or not previous:
        return False
    last_edit_time = task.get("last_edit_time", "")
    if not last_edit_time:
        return False
    if str(previous.get("last_edit_time", "")) != last_edit_time:
        return False
    if str(previous.get("node_id", "")) != task.get("node_id", ""):
        return False
    expected_hash = str(previous.get("sha256", ""))
    return bool(expected_hash) and expected_hash == sha256_file(target)


def load_state(path: Path) -> dict[str, object]:
    if not path.is_file():
        return {"schema_version": 1, "tasks": {}}
    try:
        payload = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ValueError(f"Invalid DataWorks sync state file: {path}: {exc}") from exc
    if not isinstance(payload, dict):
        raise ValueError(f"Invalid DataWorks sync state file: {path}: expected object")
    return payload


def state_entry(
    task: dict[str, str],
    target: Path,
    code_hash: str,
    project_root: Path,
) -> dict[str, str]:
    return {
        "file_id": task.get("file_id", ""),
        "last_edit_time": task.get("last_edit_time", ""),
        "node_id": task.get("node_id", ""),
        "path": relative_display_path(target, project_root),
        "sha256": code_hash,
    }


def update_code_index(index_path: Path, changed_paths: list[Path], *, project_root: Path) -> None:
    entries: list[dict[str, object]] = []
    if index_path.is_file():
        for line_no, line in enumerate(index_path.read_text(encoding="utf-8").splitlines(), 1):
            if not line.strip():
                continue
            try:
                entry = json.loads(line)
            except json.JSONDecodeError as exc:
                raise ValueError(
                    f"Invalid code position index at {index_path}:{line_no}"
                ) from exc
            if isinstance(entry, dict):
                entries.append(entry)

    by_path = {str(entry.get("path", "")): entry for entry in entries}
    for path in changed_paths:
        relative = relative_display_path(path, project_root)
        existing = by_path.get(relative, {})
        existing.update(
            {
                "kind": code_kind(path),
                "line_count": len(path.read_text(encoding="utf-8").splitlines()),
                "path": relative,
                "stem": path.stem,
                "task": path.name,
            }
        )
        by_path[relative] = existing

    rendered = sorted(
        by_path.values(),
        key=lambda entry: (
            str(entry.get("task", "")).casefold(),
            str(entry.get("path", "")).casefold(),
        ),
    )
    text = "".join(
        json.dumps(entry, ensure_ascii=False, sort_keys=True) + "\n" for entry in rendered
    )
    atomic_write_text(index_path, text)


def code_kind(path: Path) -> str:
    if path.suffix.lower() == ".py":
        return "python"
    if path.suffix.lower() == ".sql":
        return "sql"
    return "resource"


def is_git_dirty(path: Path, project_root: Path) -> bool:
    try:
        relative = path.resolve().relative_to(project_root.resolve())
    except ValueError:
        return False
    result = subprocess.run(
        ["git", "status", "--porcelain", "--", str(relative)],
        cwd=project_root,
        check=False,
        capture_output=True,
        text=True,
    )
    return bool(result.stdout.strip())


def atomic_write_text(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="") as handle:
            handle.write(content)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary_name, path)
    except Exception:
        try:
            os.unlink(temporary_name)
        except FileNotFoundError:
            pass
        raise


def sha256_text(content: str) -> str:
    return hashlib.sha256(content.encode("utf-8")).hexdigest()


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def relative_display_path(path: Path, project_root: Path) -> str:
    try:
        return path.resolve().relative_to(project_root.resolve()).as_posix()
    except ValueError:
        return str(path.resolve())


def print_status(
    status: str,
    task: dict[str, str],
    path: str,
    *,
    detail: str = "",
    stream: object = sys.stdout,
) -> None:
    fields = [
        status,
        task.get("task_name", ""),
        task.get("node_id", ""),
        task.get("file_id", ""),
        path,
    ]
    if detail:
        fields.append(detail.replace("\t", " ").replace("\n", " "))
    print("\t".join(fields), file=stream)


def build_parser(project_root: Path) -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "Synchronize published DataWorks task code into knowledge/code. "
            "Auto mode runs incremental checks Monday-Saturday and a full check Sunday."
        )
    )
    parser.add_argument("task_names", nargs="*", help="Optional exact task names")
    parser.add_argument("--config", default=str(project_root / DEFAULT_CONFIG_PATH))
    parser.add_argument("--out-dir", default=str(project_root / DEFAULT_OUT_DIR))
    parser.add_argument("--index-path", default=str(project_root / DEFAULT_INDEX_PATH))
    parser.add_argument("--state-path", default=str(project_root / DEFAULT_STATE_PATH))
    parser.add_argument(
        "--mode",
        choices=("auto", "incremental", "full"),
        default="auto",
    )
    parser.add_argument("--max-tasks", type=int, default=0)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument(
        "--overwrite-dirty",
        action="store_true",
        help="Allow replacing files modified in the Git working tree",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    project_root = Path(__file__).resolve().parents[4]
    args = build_parser(project_root).parse_args(argv)
    try:
        settings = Settings.from_yaml(args.config, project_root=project_root)
        options = SyncOptions(
            out_dir=Path(args.out_dir),
            index_path=Path(args.index_path),
            state_path=Path(args.state_path),
            mode=args.mode,
            task_names=tuple(args.task_names),
            max_tasks=max(0, args.max_tasks),
            dry_run=args.dry_run,
            overwrite_dirty=args.overwrite_dirty,
        )
        summary = run_sync(settings, options)
    except (DataWorksError, FileNotFoundError, ValueError) as exc:
        print(f"ERROR\t{exc}", file=sys.stderr)
        return 1

    print(
        "SUMMARY\t"
        f"mode={summary.mode}\ttotal={summary.total}\tfetched={summary.fetched}\t"
        f"updated={summary.updated}\tunchanged={summary.unchanged}\t"
        f"skipped={summary.skipped}\tconflicts={summary.conflicts}\tfailed={summary.failed}",
        file=sys.stderr,
    )
    return 0 if summary.ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
