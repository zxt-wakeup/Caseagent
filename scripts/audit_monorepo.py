#!/usr/bin/env python3
"""Audit whether the workspace is ready to become one clean Git repository.

Default mode is read-only and always succeeds. Use --require-clean before a
history-preserving migration and --strict as the final CI gate.
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
from dataclasses import asdict, dataclass
from pathlib import Path, PurePosixPath
from typing import Iterable, Sequence


_WALK_PRUNE_NAMES = {
    ".local",
    ".nested-git-backup",
    ".pytest_cache",
    ".venv",
    "__pycache__",
    "node_modules",
    "venv",
}

@dataclass(frozen=True)
class RepositoryStatus:
    path: str
    branch: str
    commit: str
    changed: int
    deleted: int
    untracked: int

    @property
    def dirty(self) -> bool:
        return self.changed > 0 or self.untracked > 0


def _run_git(repository: Path, *arguments: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", "-c", f"safe.directory={repository}", "-C", str(repository), *arguments],
        check=False,
        capture_output=True,
        text=True,
    )


def discover_git_roots(root: Path) -> tuple[Path, ...]:
    """Return the root repository and every nested Git worktree."""

    root = root.resolve()
    repositories: list[Path] = []
    for current_raw, directory_names, file_names in os.walk(root, topdown=True):
        current = Path(current_raw)
        has_git_directory = ".git" in directory_names
        has_git_file = ".git" in file_names
        if has_git_directory or has_git_file:
            repositories.append(current)
            if has_git_directory:
                directory_names.remove(".git")
            if current != root:
                directory_names[:] = []
                continue
        directory_names[:] = [
            name for name in directory_names if name not in _WALK_PRUNE_NAMES
        ]
    return tuple(sorted(repositories, key=lambda path: (len(path.parts), str(path))))


def repository_status(repository: Path, workspace_root: Path) -> RepositoryStatus:
    branch_result = _run_git(repository, "branch", "--show-current")
    commit_result = _run_git(repository, "rev-parse", "--verify", "HEAD")
    status_result = _run_git(repository, "status", "--porcelain=v1")
    if status_result.returncode != 0:
        raise RuntimeError(
            f"cannot inspect Git status for {repository}: {status_result.stderr.strip()}"
        )

    changed = 0
    deleted = 0
    untracked = 0
    for line in status_result.stdout.splitlines():
        if line.startswith("??"):
            untracked += 1
            continue
        changed += 1
        if "D" in line[:2]:
            deleted += 1

    relative = repository.resolve().relative_to(workspace_root.resolve())
    return RepositoryStatus(
        path="." if not relative.parts else relative.as_posix(),
        branch=branch_result.stdout.strip() or "(detached/unborn)",
        commit=commit_result.stdout.strip() if commit_result.returncode == 0 else "(unborn)",
        changed=changed,
        deleted=deleted,
        untracked=untracked,
    )


def classify_tracked_path(path: str) -> str | None:
    """Return the hygiene violation category for a tracked path, if any."""

    normalized = PurePosixPath(path).as_posix().removeprefix("./")
    parts = PurePosixPath(normalized).parts
    if normalized.startswith((".local/", "runtime/")):
        return "runtime-artifact"
    if "node_modules" in parts:
        return "dependency-installation"
    if ".venv" in parts or "venv" in parts:
        return "python-environment"
    if "__pycache__" in parts or normalized.endswith((".pyc", ".pyo")):
        return "python-cache"
    if normalized.endswith(".egg-info") or any(
        part.endswith(".egg-info") for part in parts
    ):
        return "build-metadata"
    return None


def tracked_hygiene_violations(root: Path) -> tuple[dict[str, str], ...]:
    result = _run_git(root, "ls-files", "-z")
    if result.returncode != 0:
        raise RuntimeError(f"cannot list tracked files: {result.stderr.strip()}")
    violations = []
    for path in filter(None, result.stdout.split("\0")):
        # The audit describes the physical workspace. A migration may have removed
        # indexed paths before the operator chooses how to record Git changes.
        if not (root / path).exists():
            continue
        category = classify_tracked_path(path)
        if category is not None:
            violations.append({"path": path, "category": category})
    return tuple(violations)


def build_report(root: Path) -> dict[str, object]:
    root = root.resolve()
    repositories = discover_git_roots(root)
    if root not in repositories:
        raise RuntimeError(f"{root} is not a Git worktree")

    statuses = tuple(repository_status(repository, root) for repository in repositories)
    root_status = next(status for status in statuses if status.path == ".")
    nested_statuses = tuple(status for status in statuses if status.path != ".")
    violations = tracked_hygiene_violations(root)
    categories: dict[str, int] = {}
    for violation in violations:
        category = violation["category"]
        categories[category] = categories.get(category, 0) + 1

    checks = {
        "single_git_root": not nested_statuses,
        "root_clean": not root_status.dirty,
        "nested_repositories_clean": all(not status.dirty for status in nested_statuses),
        "tracked_tree_clean": not violations,
    }
    return {
        "workspace": str(root),
        "repositories": [
            {**asdict(status), "dirty": status.dirty} for status in statuses
        ],
        "nested_git_roots": [status.path for status in nested_statuses],
        "tracked_hygiene": {
            "count": len(violations),
            "categories": dict(sorted(categories.items())),
            "sample": list(violations[:20]),
        },
        "checks": checks,
        "history_merge_ready": (
            checks["root_clean"] and checks["nested_repositories_clean"]
        ),
        "monorepo_compliant": (
            checks["single_git_root"] and checks["tracked_tree_clean"]
        ),
    }


def _human_lines(report: dict[str, object]) -> Iterable[str]:
    repositories = report["repositories"]
    assert isinstance(repositories, list)
    yield f"Workspace: {report['workspace']}"
    yield f"Git roots: {len(repositories)}"
    for repository in repositories:
        assert isinstance(repository, dict)
        yield (
            f"  - {repository['path']}: {repository['branch']} "
            f"{str(repository['commit'])[:12]}, changed={repository['changed']}, "
            f"deleted={repository['deleted']}, untracked={repository['untracked']}"
        )
    hygiene = report["tracked_hygiene"]
    assert isinstance(hygiene, dict)
    yield (
        "Tracked generated/dependency artifacts: "
        f"{hygiene['count']} {hygiene['categories']}"
    )
    yield f"History merge ready: {'yes' if report['history_merge_ready'] else 'no'}"
    yield f"Single-repository compliant: {'yes' if report['monorepo_compliant'] else 'no'}"


def parse_args(arguments: Sequence[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="workspace root (defaults to the repository containing this script)",
    )
    parser.add_argument("--json", action="store_true", help="emit JSON")
    parser.add_argument(
        "--require-clean",
        action="store_true",
        help="fail unless root and nested repositories are clean enough to merge",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="fail unless there is one Git root and no tracked generated artifacts",
    )
    return parser.parse_args(arguments)


def main(arguments: Sequence[str] | None = None) -> int:
    args = parse_args(arguments)
    report = build_report(args.root)
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2, sort_keys=True))
    else:
        print("\n".join(_human_lines(report)))

    if args.require_clean and not report["history_merge_ready"]:
        return 2
    if args.strict and not report["monorepo_compliant"]:
        return 3
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
