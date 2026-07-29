from __future__ import annotations

import os
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_STATE_HOME = PROJECT_ROOT / ".local" / "state" / "caseagent"


def state_home() -> Path:
    configured = os.environ.get("CASEAGENT_STATE_HOME", "").strip()
    return Path(configured).expanduser().resolve() if configured else DEFAULT_STATE_HOME


def runtime_root() -> Path:
    configured = os.environ.get("CASEAGENT_RUNTIME_ROOT", "").strip()
    if configured:
        return Path(configured).expanduser().resolve()
    return PROJECT_ROOT / ".local" / "runtime"
