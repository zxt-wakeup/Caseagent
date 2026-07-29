from __future__ import annotations

from dataclasses import dataclass

import yaml

from caseagent_host.runtime_paths import state_home


DEFAULT_MODEL = "gpt-5.6-terra"


@dataclass(frozen=True, slots=True)
class CaseAgentRuntimeConfig:
    model: str = DEFAULT_MODEL
    reasoning_effort: str = "medium"
    enabled: bool = True
    max_concurrent: int = 4
    timeout_seconds: int = 900
    scheduler_poll_seconds: int = 10
    scheduler_max_workers: int = 2


def load_runtime_config() -> CaseAgentRuntimeConfig:
    path = state_home() / "config.yaml"
    try:
        payload = yaml.safe_load(path.read_text(encoding="utf-8"))
    except (OSError, yaml.YAMLError):
        return CaseAgentRuntimeConfig()
    if not isinstance(payload, dict):
        return CaseAgentRuntimeConfig()

    model_config = payload.get("model")
    model = model_config.get("default") if isinstance(model_config, dict) else None
    reasoning_effort = (
        model_config.get("reasoning_effort") if isinstance(model_config, dict) else None
    )
    runtime = payload.get("runtime")
    runtime = runtime if isinstance(runtime, dict) else {}
    scheduler = payload.get("scheduler")
    scheduler = scheduler if isinstance(scheduler, dict) else {}
    return CaseAgentRuntimeConfig(
        model=str(model).strip() if isinstance(model, str) and model.strip() else DEFAULT_MODEL,
        reasoning_effort=(
            str(reasoning_effort).strip().lower()
            if reasoning_effort in {"minimal", "low", "medium", "high", "xhigh"}
            else "medium"
        ),
        enabled=runtime.get("enabled", True) is True,
        max_concurrent=_bounded_int(runtime.get("max_concurrent"), 4, 1, 16),
        timeout_seconds=_bounded_int(runtime.get("timeout_seconds"), 900, 60, 7200),
        scheduler_poll_seconds=_bounded_int(
            scheduler.get("poll_seconds"), 10, 1, 300
        ),
        scheduler_max_workers=_bounded_int(
            scheduler.get("max_workers"), 2, 1, 4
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
