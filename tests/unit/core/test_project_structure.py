from pathlib import Path

from caseagent import cli


REPO_ROOT = Path(__file__).resolve().parents[3]


def test_only_user_level_capabilities_are_registered_as_skills() -> None:
    skill_files = {
        path.parent.relative_to(REPO_ROOT).as_posix()
        for path in (REPO_ROOT / "skills").glob("*/SKILL.md")
    }
    assert skill_files == {
        "skills/case-attribution",
        "skills/dataworks-code-sync",
        "skills/feishu-doc-reader",
    }


def test_skill_directories_do_not_own_runtime_python() -> None:
    assert not list((REPO_ROOT / "skills").rglob("*.py"))


def test_attribution_assets_and_phase_contracts_are_centralized() -> None:
    runtime = REPO_ROOT / "src/caseagent/attribution"
    assert (runtime / "case_workflow.py").is_file()
    assert (runtime / "readonly_query.py").is_file()
    assert (runtime / "resources/query_catalog.json").is_file()
    assert len(list((runtime / "resources/sql").glob("*.sql"))) == 5

    references = REPO_ROOT / "skills/case-attribution/references"
    draft = (references / "draft.md").read_text(encoding="utf-8")
    output = (references / "output.md").read_text(encoding="utf-8")
    assert "内部输出格式" in draft
    assert "开发人员版" in output
    assert not (references / "composition.md").exists()
    assert (references / "review.md").is_file()


def test_initial_attribution_runs_fixed_queries_before_loading_long_references() -> None:
    skill = (
        REPO_ROOT / "skills/case-attribution/SKILL.md"
    ).read_text(encoding="utf-8")
    initial = (
        REPO_ROOT / "skills/case-attribution/references/initial-workflow.md"
    ).read_text(encoding="utf-8")

    assert "首轮查数前快速通道" in skill
    assert "固定 SQL 完成前禁止读取 `references/`" in skill
    assert "不得先用 `--prepare-only` 拆开 dispatch 和 run" in skill
    assert "本 reference 只能在新 case 的固定 SQL 执行完成后加载" in initial


def test_stable_cli_exposes_each_runtime_capability() -> None:
    parser = cli.build_parser()
    choices = next(
        action.choices for action in parser._actions if action.dest == "component"
    )
    assert {
        "case",
        "dispatch",
        "profile",
        "route",
        "query",
        "evidence",
        "phase-context",
        "feishu",
        "dataworks-sync",
        "dataworks-schedule",
    } <= set(choices)
