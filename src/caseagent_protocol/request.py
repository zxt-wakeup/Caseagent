from __future__ import annotations

import uuid
from datetime import date, datetime, timezone
from enum import StrEnum
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from .version import PROTOCOL_VERSION


class CaseMode(StrEnum):
    INITIAL = "initial"
    FOLLOWUP = "followup"


class CaseRequest(BaseModel):
    """Versioned request passed from the host to the execution boundary."""

    model_config = ConfigDict(extra="forbid", frozen=True)

    protocol_version: Literal["1.0"] = PROTOCOL_VERSION
    request_id: str = Field(
        default_factory=lambda: uuid.uuid4().hex,
        pattern=r"^[0-9a-f]{32}$",
    )
    submitted_at: datetime = Field(
        default_factory=lambda: datetime.now(timezone.utc)
    )
    mode: CaseMode = CaseMode.INITIAL
    occurred_on: date
    store: str = Field(min_length=1, max_length=64)
    material: str = Field(min_length=1, max_length=64)
    anomaly: str = Field(min_length=1, max_length=2000)
    trace_target: str | None = Field(default=None, min_length=1, max_length=200)
    prompt: str | None = Field(default=None, min_length=1, max_length=20_000)
    resume_thread_id: str | None = Field(default=None, min_length=1, max_length=64)
    persist_session: bool = False

    @field_validator("store", "material", "anomaly", mode="before")
    @classmethod
    def strip_text(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @field_validator("trace_target", "prompt", "resume_thread_id", mode="before")
    @classmethod
    def strip_optional_text(cls, value: object) -> object:
        if isinstance(value, str):
            return value.strip() or None
        return value

    @field_validator("submitted_at")
    @classmethod
    def require_timezone(cls, value: datetime) -> datetime:
        if value.tzinfo is None or value.utcoffset() is None:
            raise ValueError("submitted_at must be timezone-aware")
        return value

    @model_validator(mode="after")
    def validate_mode_contract(self) -> "CaseRequest":
        if self.mode is CaseMode.FOLLOWUP:
            if self.prompt is None or self.resume_thread_id is None:
                raise ValueError("followup requires prompt and resume_thread_id")
        elif self.resume_thread_id is not None:
            raise ValueError("initial request cannot resume a thread")
        return self

