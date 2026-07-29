from __future__ import annotations

from caseagent_host.casework.runtime_config import DEFAULT_MODEL, load_runtime_config


def test_runtime_config_reads_admin_managed_values(tmp_path, monkeypatch):
    home = tmp_path / "hermes-home"
    home.mkdir()
    (home / "config.yaml").write_text(
        """
model:
  default: gpt-admin
platforms:
  feishu:
    extra:
      caseagent_enabled: false
      caseagent_route_all_dm_messages: false
      caseagent_answer_card: false
      caseagent_max_concurrent: 8
      caseagent_timeout_seconds: 1200
      caseagent_progress_update_seconds: 20
""".lstrip(),
        encoding="utf-8",
    )
    monkeypatch.setenv("HERMES_HOME", str(home))

    result = load_runtime_config()

    assert result.model == "gpt-admin"
    assert result.enabled is False
    assert result.route_all_messages is False
    assert result.answer_card is False
    assert result.max_concurrent == 8
    assert result.timeout_seconds == 1200
    assert result.progress_update_seconds == 20


def test_runtime_config_uses_safe_defaults_for_invalid_file(tmp_path, monkeypatch):
    home = tmp_path / "hermes-home"
    home.mkdir()
    (home / "config.yaml").write_text("platforms: invalid", encoding="utf-8")
    monkeypatch.setenv("HERMES_HOME", str(home))

    result = load_runtime_config()

    assert result.model == DEFAULT_MODEL
    assert result.enabled is True
