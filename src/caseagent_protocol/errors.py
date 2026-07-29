from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

from .version import PROTOCOL_VERSION


class ExecutionError(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    protocol_version: Literal["1.0"] = PROTOCOL_VERSION
    request_id: str = Field(pattern=r"^[0-9a-f]{32}$")
    code: str = Field(min_length=1, max_length=100)
    retryable: bool = False
    safe_message: str = Field(min_length=1, max_length=500)
    diagnostic_ref: str | None = Field(default=None, min_length=1, max_length=4096)

