import json
from pathlib import Path

from caseagent_protocol.schema_export import export_schemas
from caseagent_protocol.version import PROTOCOL_VERSION


ROOT = Path(__file__).resolve().parents[1]


def test_checked_in_protocol_schemas_have_no_drift(tmp_path):
    generated = export_schemas(tmp_path)

    assert {
        path.name: path.read_text(encoding="utf-8") for path in generated
    } == {
        path.name: (ROOT / "contracts" / path.name).read_text(encoding="utf-8")
        for path in generated
    }


def test_protocol_version_manifest_matches_package():
    payload = json.loads(
        (ROOT / "contracts/protocol_version.json").read_text(encoding="utf-8")
    )

    assert payload == {"protocol_version": PROTOCOL_VERSION}
