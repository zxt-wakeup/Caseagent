from __future__ import annotations

import secrets
import threading
from dataclasses import dataclass
from time import monotonic

from caseagent_host.casework.models import SessionIdentity


class NonceError(ValueError):
    pass


@dataclass(frozen=True, slots=True)
class NonceRecord:
    identity: SessionIdentity
    issued_at: float


class NonceStore:
    def __init__(self, ttl_seconds: int = 900, max_records: int = 4096):
        self._ttl_seconds = ttl_seconds
        self._max_records = max_records
        self._records: dict[str, NonceRecord] = {}
        self._lock = threading.RLock()

    def issue(self, identity: SessionIdentity) -> str:
        with self._lock:
            now = monotonic()
            expired = [
                nonce
                for nonce, record in self._records.items()
                if now - record.issued_at >= self._ttl_seconds
            ]
            for nonce in expired:
                self._records.pop(nonce, None)
            if len(self._records) >= self._max_records:
                raise NonceError("卡片请求已达上限，请稍后重试")
            nonce = secrets.token_urlsafe(32)
            self._records[nonce] = NonceRecord(identity=identity, issued_at=now)
        return nonce

    def consume(self, nonce: str, identity: SessionIdentity) -> NonceRecord:
        with self._lock:
            record = self._records.get(nonce)
            if record is None:
                raise NonceError("卡片已失效或已提交")
            if record.identity != identity:
                raise NonceError("当前用户无权提交此卡片")
            now = monotonic()
            if now - record.issued_at >= self._ttl_seconds:
                self._records.pop(nonce, None)
                raise NonceError("卡片已过期，请重新获取")
            self._records.pop(nonce, None)
            return record

    def consume_callback(
        self,
        nonce: str,
        *,
        app_id: str,
        tenant_key: str,
        chat_id: str,
        operator_open_id: str,
    ) -> NonceRecord:
        """Consume a callback while retaining the thread bound at form creation."""
        with self._lock:
            record = self._records.get(nonce)
            if record is None:
                raise NonceError("卡片已失效或已提交")
            identity = record.identity
            if (
                identity.app_id != app_id
                or identity.tenant_key != tenant_key
                or identity.chat_id != chat_id
            ):
                raise NonceError("当前用户无权提交此卡片")
            if monotonic() - record.issued_at >= self._ttl_seconds:
                self._records.pop(nonce, None)
                raise NonceError("卡片已过期，请重新获取")
            self._records.pop(nonce, None)
            return NonceRecord(
                identity=SessionIdentity(
                    app_id=identity.app_id,
                    tenant_key=identity.tenant_key,
                    chat_id=identity.chat_id,
                    thread_id=identity.thread_id,
                    operator_open_id=operator_open_id,
                ),
                issued_at=record.issued_at,
            )
