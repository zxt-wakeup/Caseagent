from __future__ import annotations

from pathlib import Path

from scripts.audit_monorepo import discover_git_roots


ROOT = Path(__file__).resolve().parents[1]


def test_single_repository_layout_has_only_the_new_top_level_modules() -> None:
    required = {
        "apps",
        "benchmarks",
        "config",
        "contracts",
        "deploy",
        "docs",
        "knowledge",
        "skills",
        "scripts",
        "src",
        "tests",
    }
    forbidden = {
        "admin",
        "caseagent",
        "deployment",
        "hermes-agent",
        "runtime",
        "node_modules",
        "plugins",
        "tools",
        "vendor",
        "web",
    }

    assert not {name for name in required if not (ROOT / name).is_dir()}
    assert not {name for name in forbidden if (ROOT / name).exists()}
    assert (ROOT / "apps" / "package.json").is_file()
    assert (ROOT / "apps" / "package-lock.json").is_file()
    assert not (ROOT / "package.json").exists()
    assert not (ROOT / "package-lock.json").exists()
    assert not (ROOT / "apps" / "node_modules").exists()
    assert not (ROOT / "src" / "caseagent_plugin").exists()
    assert not (ROOT / "third_party").exists()


def test_only_the_workspace_root_is_a_source_repository() -> None:
    assert discover_git_roots(ROOT) == (ROOT.resolve(),)
