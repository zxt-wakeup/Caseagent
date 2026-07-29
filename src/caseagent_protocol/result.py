from __future__ import annotations

from enum import StrEnum
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator

from .version import PROTOCOL_VERSION


class ResultStatus(StrEnum):
    COMPLETED = "completed"


class AttributionResult(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    protocol_version: Literal["1.0"] = PROTOCOL_VERSION
    request_id: str = Field(pattern=r"^[0-9a-f]{32}$")
    status: ResultStatus = ResultStatus.COMPLETED
    reasons: str = Field(min_length=1)
    case_id: str | None = Field(default=None, min_length=1, max_length=256)
    manifest_ref: str | None = Field(default=None, min_length=1, max_length=4096)

    @field_validator("reasons", mode="before")
    @classmethod
    def strip_reasons(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

