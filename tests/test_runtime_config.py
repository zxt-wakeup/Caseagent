from __future__ import annotations

from caseagent_host.casework.runtime_config import DEFAULT_MODEL, load_runtime_config


def test_runtime_config_reads_native_state(tmp_path, monkeypatch):
    home = tmp_path / "caseagent"
    home.mkdir()
    (home / "config.yaml").write_text(
        """
model:
  default: gpt-admin
  reasoning_effort: xhigh
runtime:
  enabled: false
  max_concurrent: 8
  timeout_seconds: 1200
scheduler:
  poll_seconds: 5
  max_workers: 3
""".lstrip(),
        encoding="utf-8",
    )
    monkeypatch.setenv("CASEAGENT_STATE_HOME", str(home))

    result = load_runtime_config()

    assert result.model == "gpt-admin"
    assert result.reasoning_effort == "xhigh"
    assert result.enabled is False
    assert result.max_concurrent == 8
    assert result.timeout_seconds == 1200
    assert result.scheduler_poll_seconds == 5
    assert result.scheduler_max_workers == 3


def test_runtime_config_uses_bounded_defaults_for_invalid_values(
    tmp_path, monkeypatch
):
    home = tmp_path / "caseagent"
    home.mkdir()
    (home / "config.yaml").write_text(
        """
model:
  reasoning_effort: impossible
runtime:
  max_concurrent: 100
  timeout_seconds: false
scheduler:
  poll_seconds: 0
  max_workers: 20
""".lstrip(),
        encoding="utf-8",
    )
    monkeypatch.setenv("CASEAGENT_STATE_HOME", str(home))

    result = load_runtime_config()

    assert result.model == DEFAULT_MODEL
    assert result.reasoning_effort == "medium"
    assert result.max_concurrent == 4
    assert result.timeout_seconds == 900
    assert result.scheduler_poll_seconds == 10
    assert result.scheduler_max_workers == 2
