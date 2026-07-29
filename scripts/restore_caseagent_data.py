#!/usr/bin/env python3
"""Restore a verified CaseAgent backup into a new, empty rehearsal directory."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sqlite3
from pathlib import Path
from typing import Sequence
from urllib.parse import quote

from backup_caseagent_data import MANIFEST_NAME, verify_backup


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _sqlite_integrity(path: Path) -> str:
    uri = f"file:{quote(str(path))}?mode=ro"
    with sqlite3.connect(uri, uri=True, timeout=30) as connection:
        result = connection.execute("PRAGMA integrity_check").fetchone()
    return str(result[0]) if result else "missing integrity result"


def restore_backup(backup: Path, destination_root: Path) -> dict[str, object]:
    """Restore into a path that must not already exist."""

    backup = backup.resolve()
    destination_root = destination_root.resolve()
    manifest = verify_backup(backup)
    destination_root.mkdir(mode=0o700, parents=True, exist_ok=False)
    os.chmod(destination_root, 0o700)

    for record in manifest["files"]:
        relative = Path(record["path"])
        if relative.is_absolute() or ".." in relative.parts:
            raise RuntimeError(f"unsafe path in backup manifest: {relative}")
        source = backup / relative
        target = destination_root / relative
        target.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
        os.chmod(target.parent, 0o700)
        shutil.copyfile(source, target)
        os.chmod(target, 0o600)
        if target.stat().st_size != record["size"] or _sha256(target) != record["sha256"]:
            raise RuntimeError(f"restored checksum mismatch: {relative}")
        if record["kind"] == "sqlite":
            integrity = _sqlite_integrity(target)
            if integrity != "ok":
                raise RuntimeError(
                    f"restored SQLite integrity check failed: {relative}: {integrity}"
                )

    receipt = {
        "format_version": 1,
        "source_manifest_sha256": _sha256(backup / MANIFEST_NAME),
        "file_count": manifest["file_count"],
        "total_bytes": manifest["total_bytes"],
        "status": "verified",
    }
    receipt_path = destination_root / "restore-receipt.json"
    receipt_path.write_text(
        json.dumps(receipt, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    os.chmod(receipt_path, 0o600)
    return receipt


def main(arguments: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--backup", type=Path, required=True)
    parser.add_argument("--destination-root", type=Path, required=True)
    args = parser.parse_args(arguments)
    receipt = restore_backup(args.backup, args.destination_root)
    print(
        f"Verified restore rehearsal: {args.destination_root.resolve()} "
        f"({receipt['file_count']} files, {receipt['total_bytes']} bytes)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
