from __future__ import annotations

import json
from pathlib import Path
from typing import TypeAlias

from pydantic import BaseModel

from .errors import ExecutionError
from .events import ProgressEvent
from .request import CaseRequest
from .result import AttributionResult


SchemaModel: TypeAlias = type[BaseModel]
SCHEMA_MODELS: dict[str, SchemaModel] = {
    "attribution_result": AttributionResult,
    "case_request": CaseRequest,
    "execution_error": ExecutionError,
    "progress_event": ProgressEvent,
}


def export_schemas(output_dir: str | Path) -> tuple[Path, ...]:
    target = Path(output_dir)
    target.mkdir(parents=True, exist_ok=True)
    written: list[Path] = []
    for name, model in sorted(SCHEMA_MODELS.items()):
        path = target / f"{name}.schema.json"
        path.write_text(
            json.dumps(
                model.model_json_schema(),
                ensure_ascii=False,
                indent=2,
                sort_keys=True,
            )
            + "\n",
            encoding="utf-8",
        )
        written.append(path)
    return tuple(written)

