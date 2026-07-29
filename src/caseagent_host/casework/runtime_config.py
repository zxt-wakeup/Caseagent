from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

import yaml


DEFAULT_MODEL = "gpt-5.6-terra"
FEISHU_MAX_CONCURRENT = 4


@dataclass(frozen=True, slots=True)
class CaseAgentRuntimeConfig:
    model: str = DEFAULT_MODEL
    enabled: bool = True
    route_all_messages: bool = True
    answer_card: bool = True
    max_concurrent: int = 4
    timeout_seconds: int = 900
    progress_update_seconds: int = 10


def load_runtime_config() -> CaseAgentRuntimeConfig:
    path = Path(os.environ.get("HERMES_HOME", Path.home() / ".hermes")) / "config.yaml"
    try:
        payload = yaml.safe_load(path.read_text(encoding="utf-8"))
    except (OSError, yaml.YAMLError):
        return CaseAgentRuntimeConfig()
    if not isinstance(payload, dict):
        return CaseAgentRuntimeConfig()

    model_config = payload.get("model")
    model = model_config.get("default") if isinstance(model_config, dict) else None
    platforms = payload.get("platforms")
    feishu = platforms.get("feishu") if isinstance(platforms, dict) else None
    extra = feishu.get("extra") if isinstance(feishu, dict) else None
    extra = extra if isinstance(extra, dict) else {}
    return CaseAgentRuntimeConfig(
        model=str(model).strip() if isinstance(model, str) and model.strip() else DEFAULT_MODEL,
        enabled=extra.get("caseagent_enabled", True) is True,
        route_all_messages=extra.get("caseagent_route_all_dm_messages", True) is True,
        answer_card=extra.get("caseagent_answer_card", True) is True,
        max_concurrent=_bounded_int(extra.get("caseagent_max_concurrent"), 4, 1, 16),
        timeout_seconds=_bounded_int(extra.get("caseagent_timeout_seconds"), 900, 60, 7200),
        progress_update_seconds=_bounded_int(
            extra.get("caseagent_progress_update_seconds"), 10, 2, 300
        ),
    )


def _bounded_int(value: object, default: int, minimum: int, maximum: int) -> int:
    if isinstance(value, bool):
        return default
    try:
        parsed = int(value)
    except (TypeError, ValueError):
        return default
    return parsed if minimum <= parsed <= maximum else default
