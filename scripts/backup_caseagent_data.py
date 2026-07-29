#!/usr/bin/env python3
"""Create and verify a live-safe backup of CaseAgent case and user data."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sqlite3
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterable, Sequence
from urllib.parse import quote


MANIFEST_NAME = "backup-manifest.json"
DATABASE_SUFFIXES = {".db", ".sqlite", ".sqlite3"}
SKIPPED_DIRECTORY_NAMES = {
    ".pytest_cache",
    ".venv",
    "__pycache__",
    "node_modules",
    "venv",
}
HERMES_STATE_FILES = {
    "channel_directory.json",
    "feishu_seen_message_ids.json",
}


@dataclass(frozen=True)
class BackupSource:
    source: Path
    archive_path: Path
    kind: str


def _is_skipped_directory(name: str) -> bool:
    return name in SKIPPED_DIRECTORY_NAMES or name.endswith("-venv")


def _iter_regular_files(root: Path) -> Iterable[Path]:
    if not root.exists():
        return
    if root.is_symlink():
        raise RuntimeError(f"refusing to follow backup root symlink: {root}")
    for current_raw, directory_names, file_names in os.walk(root, topdown=True):
        current = Path(current_raw)
        directory_names[:] = [
            name
            for name in directory_names
            if not _is_skipped_directory(name)
            and not (current / name).is_symlink()
        ]
        for name in file_names:
            path = current / name
            if path.is_symlink() or not path.is_file():
                continue
            yield path


def _is_database(path: Path) -> bool:
    return path.suffix.lower() in DATABASE_SUFFIXES


def _archive_path(project_root: Path, hermes_home: Path, path: Path) -> Path:
    try:
        return path.resolve().relative_to(project_root.resolve())
    except ValueError:
        try:
            relative = path.resolve().relative_to(hermes_home.resolve())
        except ValueError:
            raise RuntimeError(f"backup source is outside approved roots: {path}") from None
        return Path("external-hermes-home") / relative


def discover_sources(project_root: Path, hermes_home: Path) -> tuple[BackupSource, ...]:
    """Find durable state without copying dependency installations or lock files."""

    project_root = project_root.resolve()
    hermes_home = hermes_home.resolve()
    selected: dict[Path, BackupSource] = {}

    for path in _iter_regular_files(hermes_home):
        if _is_database(path):
            selected[path.resolve()] = BackupSource(
                path,
                _archive_path(project_root, hermes_home, path),
                "sqlite",
            )

    regular_roots = (
        hermes_home / "caseagent",
        hermes_home / "sessions",
        project_root / ".local" / "artifacts",
        project_root / ".local" / "eval" / "results",
    )
    for root in regular_roots:
        for path in _iter_regular_files(root):
            if _is_database(path) or path.name.endswith(("-wal", "-shm")):
                continue
            selected[path.resolve()] = BackupSource(
                path,
                _archive_path(project_root, hermes_home, path),
                "file",
            )

    for name in HERMES_STATE_FILES:
        path = hermes_home / name
        if path.is_file() and not path.is_symlink():
            selected[path.resolve()] = BackupSource(
                path,
                _archive_path(project_root, hermes_home, path),
                "file",
            )

    return tuple(
        sorted(selected.values(), key=lambda item: item.archive_path.as_posix())
    )


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _prepare_target(destination: Path, archive_path: Path) -> Path:
    target = destination / archive_path
    target.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(target.parent, 0o700)
    return target


def _copy_stable_file(source: Path, target: Path) -> None:
    before = source.stat()
    shutil.copyfile(source, target)
    after = source.stat()
    if (
        before.st_size != after.st_size
        or before.st_mtime_ns != after.st_mtime_ns
        or _sha256(source) != _sha256(target)
    ):
        raise RuntimeError(f"source changed while being backed up: {source}")
    os.chmod(target, 0o600)


def _sqlite_uri(path: Path) -> str:
    return f"file:{quote(str(path))}?mode=ro"


def _sqlite_integrity(path: Path) -> str:
    with sqlite3.connect(_sqlite_uri(path), uri=True, timeout=30) as connection:
        result = connection.execute("PRAGMA integrity_check").fetchone()
    return str(result[0]) if result else "missing integrity result"


def _backup_sqlite(source: Path, target: Path) -> None:
    with sqlite3.connect(_sqlite_uri(source), uri=True, timeout=30) as source_db:
        with sqlite3.connect(target, timeout=30) as target_db:
            source_db.backup(target_db)
    os.chmod(target, 0o600)
    integrity = _sqlite_integrity(target)
    if integrity != "ok":
        raise RuntimeError(f"SQLite backup failed integrity check: {source.name}: {integrity}")


def create_backup(
    project_root: Path,
    hermes_home: Path,
    destination: Path,
) -> dict[str, object]:
    """Create a new backup directory; an existing destination is never overwritten."""

    project_root = project_root.resolve()
    hermes_home = hermes_home.resolve()
    destination = destination.resolve()
    destination.mkdir(mode=0o700, parents=True, exist_ok=False)
    os.chmod(destination, 0o700)

    records: list[dict[str, object]] = []
    for item in discover_sources(project_root, hermes_home):
        target = _prepare_target(destination, item.archive_path)
        if item.kind == "sqlite":
            _backup_sqlite(item.source, target)
        else:
            _copy_stable_file(item.source, target)
        records.append(
            {
                "path": item.archive_path.as_posix(),
                "kind": item.kind,
                "size": target.stat().st_size,
                "sha256": _sha256(target),
            }
        )

    manifest: dict[str, object] = {
        "format_version": 1,
        "created_at": datetime.now(timezone.utc).isoformat(),
        "project_root_name": project_root.name,
        "file_count": len(records),
        "total_bytes": sum(int(record["size"]) for record in records),
        "files": records,
    }
    manifest_path = destination / MANIFEST_NAME
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    os.chmod(manifest_path, 0o600)
    verify_backup(destination)
    return manifest


def verify_backup(destination: Path) -> dict[str, object]:
    """Verify every checksum and every SQLite snapshot in a backup."""

    destination = destination.resolve()
    manifest_path = destination / MANIFEST_NAME
    if not manifest_path.is_file():
        raise RuntimeError(f"backup manifest is missing: {manifest_path}")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("format_version") != 1 or not isinstance(manifest.get("files"), list):
        raise RuntimeError("unsupported backup manifest")

    total_bytes = 0
    for record in manifest["files"]:
        relative = Path(record["path"])
        if relative.is_absolute() or ".." in relative.parts:
            raise RuntimeError(f"unsafe path in backup manifest: {relative}")
        path = destination / relative
        if not path.is_file():
            raise RuntimeError(f"backup file is missing: {relative}")
        size = path.stat().st_size
        if size != record["size"] or _sha256(path) != record["sha256"]:
            raise RuntimeError(f"backup checksum mismatch: {relative}")
        if record["kind"] == "sqlite":
            integrity = _sqlite_integrity(path)
            if integrity != "ok":
                raise RuntimeError(f"SQLite integrity check failed: {relative}: {integrity}")
        total_bytes += size

    if total_bytes != manifest.get("total_bytes"):
        raise RuntimeError("backup total size mismatch")
    return manifest


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    create = subparsers.add_parser("create", help="create a new verified backup")
    create.add_argument("--destination", type=Path, required=True)
    create.add_argument(
        "--project-root",
        type=Path,
        default=Path(__file__).resolve().parents[1],
    )
    create.add_argument("--hermes-home", type=Path)
    verify = subparsers.add_parser("verify", help="verify an existing backup")
    verify.add_argument("destination", type=Path)
    return parser


def main(arguments: Sequence[str] | None = None) -> int:
    args = _parser().parse_args(arguments)
    if args.command == "create":
        project_root = args.project_root.resolve()
        hermes_home = (
            args.hermes_home.resolve()
            if args.hermes_home
            else project_root / ".local" / "state" / "hermes-home"
        )
        manifest = create_backup(project_root, hermes_home, args.destination)
        print(
            f"Verified backup: {args.destination.resolve()} "
            f"({manifest['file_count']} files, {manifest['total_bytes']} bytes)"
        )
        return 0
    manifest = verify_backup(args.destination)
    print(
        f"Backup valid: {args.destination.resolve()} "
        f"({manifest['file_count']} files, {manifest['total_bytes']} bytes)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
