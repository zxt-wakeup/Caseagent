from __future__ import annotations

import subprocess
from pathlib import Path

from scripts.audit_monorepo import (
    build_report,
    classify_tracked_path,
    discover_git_roots,
)


def _git(repository: Path, *arguments: str) -> None:
    subprocess.run(
        ["git", "-C", str(repository), *arguments],
        check=True,
        capture_output=True,
        text=True,
    )


def test_classify_tracked_path_rejects_generated_and_installed_content() -> None:
    assert classify_tracked_path(".local/artifacts/case.json") == "runtime-artifact"
    assert classify_tracked_path("runtime/venv/bin/python") == "runtime-artifact"
    assert classify_tracked_path("web/node_modules/pkg/index.js") == "dependency-installation"
    assert classify_tracked_path("src/pkg/__pycache__/model.pyc") == "python-cache"
    assert classify_tracked_path("pkg.egg-info/PKG-INFO") == "build-metadata"
    assert classify_tracked_path("src/caseagent/domain/model.py") is None


def test_discover_git_roots_finds_nested_repositories_but_prunes_dependencies(
    tmp_path: Path,
) -> None:
    (tmp_path / ".git").mkdir()
    (tmp_path / "caseagent" / ".git").mkdir(parents=True)
    (tmp_path / ".local" / "legacy" / ".git").mkdir(parents=True)
    (tmp_path / "node_modules" / "ignored" / ".git").mkdir(parents=True)

    assert discover_git_roots(tmp_path) == (
        tmp_path.resolve(),
        (tmp_path / "caseagent").resolve(),
    )


def test_build_report_separates_merge_readiness_from_final_compliance(
    tmp_path: Path,
) -> None:
    _git(tmp_path, "init")
    nested = tmp_path / "caseagent"
    nested.mkdir()
    _git(nested, "init")
    generated = tmp_path / ".local" / "probe.log"
    generated.parent.mkdir()
    generated.write_text("local output", encoding="utf-8")
    _git(tmp_path, "add", "-f", ".local/probe.log")

    report = build_report(tmp_path)

    assert report["nested_git_roots"] == ["caseagent"]
    assert report["checks"]["single_git_root"] is False
    assert report["checks"]["tracked_tree_clean"] is False
    assert report["history_merge_ready"] is False
    assert report["monorepo_compliant"] is False
    assert report["tracked_hygiene"]["categories"] == {"runtime-artifact": 1}
