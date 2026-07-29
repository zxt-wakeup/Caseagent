import ast
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"


def imported_roots(path: Path) -> set[str]:
    tree = ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
    roots = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            roots.update(alias.name.split(".", 1)[0] for alias in node.names)
        elif isinstance(node, ast.ImportFrom) and node.module:
            roots.add(node.module.split(".", 1)[0])
    return roots


def test_protocol_does_not_depend_on_product_packages():
    forbidden = {"caseagent", "caseagent_host", "caseagent_eval", "caseagent_plugin"}
    for path in (SRC / "caseagent_protocol").rglob("*.py"):
        assert not imported_roots(path) & forbidden, path


def test_host_does_not_import_plugin_or_core_internals():
    forbidden = {"caseagent", "caseagent_eval", "caseagent_plugin"}
    for path in (SRC / "caseagent_host").rglob("*.py"):
        assert not imported_roots(path) & forbidden, path


def test_new_packages_do_not_embed_the_deployment_path():
    marker = "/data/project/caseagent_project"
    for package in ("caseagent_protocol", "caseagent_host"):
        for path in (SRC / package).rglob("*.py"):
            assert marker not in path.read_text(encoding="utf-8"), path
