from __future__ import annotations

import hashlib
import json
from datetime import date
from pydantic import BaseModel, ConfigDict, Field, field_validator


class SessionIdentity(BaseModel):
    model_config = ConfigDict(frozen=True)

    app_id: str = Field(min_length=1, max_length=128)
    tenant_key: str = Field(min_length=1, max_length=256)
    chat_id: str = Field(min_length=1, max_length=256)
    thread_id: str = Field(default="<root>", min_length=1, max_length=256)
    operator_open_id: str = Field(min_length=1, max_length=256)

    @property
    def session_key(self) -> str:
        payload = json.dumps(
            [self.app_id, self.tenant_key, self.chat_id, self.thread_id, self.operator_open_id],
            ensure_ascii=False,
            separators=(",", ":"),
        )
        return hashlib.sha256(payload.encode("utf-8")).hexdigest()


class CaseSubmission(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    occurred_on: date
    store: str = Field(min_length=1, max_length=64)
    material: str = Field(min_length=1, max_length=64)
    anomaly: str = Field(min_length=1, max_length=2000)
    trace_target: str | None = Field(default=None, min_length=1, max_length=200)

    @field_validator("store", "material", "anomaly", mode="before")
    @classmethod
    def strip_text(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value

    @field_validator("trace_target", mode="before")
    @classmethod
    def strip_optional_text(cls, value: object) -> object:
        if isinstance(value, str):
            return value.strip() or None
        return value


class AttributionResult(BaseModel):
    model_config = ConfigDict(extra="forbid", frozen=True)

    reasons: str = Field(min_length=1)

    @field_validator("reasons", mode="before")
    @classmethod
    def strip_reasons(cls, value: object) -> object:
        return value.strip() if isinstance(value, str) else value
