#!/usr/bin/env python3
from __future__ import annotations

import argparse
import os
import plistlib
import subprocess
import sys
import tempfile
from pathlib import Path


LABEL = "com.caseagent.dataworks-code-sync"


def build_plist(
    *,
    project_root: Path,
    python_path: Path,
    hour: int,
    minute: int,
) -> dict[str, object]:
    log_dir = project_root / ".local" / "logs" / "dataworks-code-sync"
    return {
        "Label": LABEL,
        "ProgramArguments": [
            str(python_path),
            "-m",
            "caseagent.cli",
            "dataworks-sync",
            "--mode",
            "auto",
        ],
        "WorkingDirectory": str(project_root),
        "StartCalendarInterval": {"Hour": hour, "Minute": minute},
        "StandardOutPath": str(log_dir / "schedule.stdout.log"),
        "StandardErrorPath": str(log_dir / "schedule.stderr.log"),
        "ProcessType": "Background",
    }


def write_plist_atomic(path: Path, payload: dict[str, object]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    data = plistlib.dumps(payload, fmt=plistlib.FMT_XML, sort_keys=True)
    fd, temporary_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    try:
        with os.fdopen(fd, "wb") as handle:
            handle.write(data)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary_name, path)
    except Exception:
        try:
            os.unlink(temporary_name)
        except FileNotFoundError:
            pass
        raise


def launchd_target() -> Path:
    return Path.home() / "Library" / "LaunchAgents" / f"{LABEL}.plist"


def launchd_domain() -> str:
    return f"gui/{os.getuid()}"


def install(*, project_root: Path, python_path: Path, hour: int, minute: int) -> Path:
    if sys.platform != "darwin":
        raise RuntimeError("This installer only supports macOS launchd.")
    if not python_path.is_file():
        raise FileNotFoundError(f"Python runtime not found: {python_path}")
    sync_module = (
        project_root
        / "src"
        / "caseagent"
        / "integrations"
        / "dataworks"
        / "sync.py"
    )
    if not sync_module.is_file():
        raise FileNotFoundError(f"Sync module not found: {sync_module}")

    log_dir = project_root / ".local" / "logs" / "dataworks-code-sync"
    log_dir.mkdir(parents=True, exist_ok=True)
    target = launchd_target()
    payload = build_plist(
        project_root=project_root,
        python_path=python_path,
        hour=hour,
        minute=minute,
    )
    write_plist_atomic(target, payload)

    domain = launchd_domain()
    subprocess.run(
        ["launchctl", "bootout", domain, str(target)],
        check=False,
        capture_output=True,
        text=True,
    )
    subprocess.run(
        ["launchctl", "bootstrap", domain, str(target)],
        check=True,
        capture_output=True,
        text=True,
    )
    subprocess.run(
        ["launchctl", "enable", f"{domain}/{LABEL}"],
        check=True,
        capture_output=True,
        text=True,
    )
    return target


def uninstall() -> Path:
    target = launchd_target()
    subprocess.run(
        ["launchctl", "bootout", launchd_domain(), str(target)],
        check=False,
        capture_output=True,
        text=True,
    )
    target.unlink(missing_ok=True)
    return target


def build_parser(project_root: Path) -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Install the daily DataWorks code sync as a macOS LaunchAgent."
    )
    parser.add_argument("--hour", type=int, default=6)
    parser.add_argument("--minute", type=int, default=30)
    parser.add_argument(
        "--python",
        default=str(project_root / ".local" / "venvs" / "runtime" / "bin" / "python"),
        help="Absolute Python runtime used by launchd",
    )
    parser.add_argument("--uninstall", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    return parser


def main(argv: list[str] | None = None) -> int:
    project_root = Path(__file__).resolve().parents[4]
    args = build_parser(project_root).parse_args(argv)
    if not 0 <= args.hour <= 23 or not 0 <= args.minute <= 59:
        print("ERROR\tInvalid schedule time.", file=sys.stderr)
        return 1
    if args.uninstall:
        target = launchd_target()
        if args.dry_run:
            print(f"WOULD_UNINSTALL\t{target}")
            return 0
        removed = uninstall()
        print(f"UNINSTALLED\t{removed}")
        return 0

    # Keep the virtualenv entry point instead of resolving its interpreter symlink.
    python_path = Path(args.python).expanduser().absolute()
    if args.dry_run:
        payload = build_plist(
            project_root=project_root,
            python_path=python_path,
            hour=args.hour,
            minute=args.minute,
        )
        print(f"WOULD_INSTALL\t{launchd_target()}")
        print(f"SCHEDULE\t{args.hour:02d}:{args.minute:02d} daily")
        print("COMMAND\t" + " ".join(payload["ProgramArguments"]))
        return 0

    try:
        target = install(
            project_root=project_root,
            python_path=python_path,
            hour=args.hour,
            minute=args.minute,
        )
    except (FileNotFoundError, RuntimeError, subprocess.CalledProcessError) as exc:
        print(f"ERROR\t{exc}", file=sys.stderr)
        return 1
    print(f"INSTALLED\t{target}")
    print(f"SCHEDULE\t{args.hour:02d}:{args.minute:02d} daily")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
