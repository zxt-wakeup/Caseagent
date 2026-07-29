from __future__ import annotations

import json
import os
import sqlite3
import tempfile
import threading
import time
from pathlib import Path
from typing import Callable


class HermesIdentityDirectory:
    """Resolve platform identifiers from persisted Hermes session metadata."""

    def __init__(
        self, state_path: str | Path, cache_path: str | Path | None = None
    ) -> None:
        self.state_path = Path(state_path)
        self.cache_path = Path(cache_path) if cache_path else self.state_path.parent / "caseagent" / "feishu_users.json"
        self._lock = threading.Lock()

    def mapping(self, *, source: str = "feishu") -> dict[str, str]:
        names: dict[str, str] = {}
        try:
            available = self.state_path.is_file()
        except OSError:
            available = False
        rows = []
        if available:
            try:
                with sqlite3.connect(
                    f"file:{self.state_path}?mode=ro", uri=True, timeout=3
                ) as connection:
                    rows = connection.execute(
                        """
                        SELECT origin_json FROM sessions
                        WHERE LOWER(source) = LOWER(?) AND origin_json IS NOT NULL
                        ORDER BY started_at DESC
                        """,
                        (source,),
                    ).fetchall()
            except sqlite3.Error:
                rows = []
        for (raw_origin,) in rows:
            try:
                origin = json.loads(raw_origin)
            except (TypeError, json.JSONDecodeError):
                continue
            if not isinstance(origin, dict):
                continue
            name = str(origin.get("user_name") or "").strip()
            if not name:
                continue
            for field in ("user_id_alt", "user_id", "open_id", "union_id"):
                identifier = str(origin.get(field) or "").strip()
                if identifier and identifier not in names:
                    names[identifier] = name
        names.update(self._cached_mapping(source))
        return names

    def resolve(self, identifier: str, *, source: str = "feishu") -> str | None:
        return self.mapping(source=source).get(str(identifier or "").strip())

    def resolve_many(
        self,
        identifiers: list[str] | tuple[str, ...] | set[str],
        *,
        source: str = "feishu",
        lookup: Callable[[str], str | None] | None = None,
    ) -> dict[str, str]:
        names = self.mapping(source=source)
        if lookup is None:
            return names
        for identifier in dict.fromkeys(str(item or "").strip() for item in identifiers):
            if not identifier or identifier in names:
                continue
            name = lookup(identifier)
            if name:
                self.remember(identifier, name, source=source)
                names[identifier] = name
        return names

    def remember(
        self,
        identifier: str,
        name: str,
        *,
        source: str = "feishu",
        aliases: tuple[str, ...] = (),
    ) -> None:
        identifier = str(identifier or "").strip()
        name = str(name or "").strip()
        if not identifier or not name or len(identifier) > 256 or len(name) > 200:
            return
        with self._lock:
            payload = self._read_cache()
            bucket = payload.setdefault(source, {})
            record = {"name": name, "updated_at": time.time()}
            bucket[identifier] = record
            for alias in aliases:
                alias = str(alias or "").strip()
                if alias and len(alias) <= 256:
                    bucket[alias] = record
            self._write_cache(payload)

    def _cached_mapping(self, source: str) -> dict[str, str]:
        payload = self._read_cache()
        bucket = payload.get(source)
        if not isinstance(bucket, dict):
            return {}
        result = {}
        for identifier, record in bucket.items():
            name = record.get("name") if isinstance(record, dict) else None
            if isinstance(name, str) and name.strip():
                result[str(identifier)] = name.strip()
        return result

    def _read_cache(self) -> dict[str, object]:
        try:
            payload = json.loads(self.cache_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return {"version": 1}
        return payload if isinstance(payload, dict) else {"version": 1}

    def _write_cache(self, payload: dict[str, object]) -> None:
        self.cache_path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        handle, temporary_name = tempfile.mkstemp(
            prefix=".feishu-users-", suffix=".json", dir=self.cache_path.parent
        )
        try:
            with os.fdopen(handle, "w", encoding="utf-8") as file:
                json.dump(payload, file, ensure_ascii=False, separators=(",", ":"))
                file.flush()
                os.fsync(file.fileno())
            os.chmod(temporary_name, 0o600)
            os.replace(temporary_name, self.cache_path)
        except BaseException:
            try:
                os.unlink(temporary_name)
            except OSError:
                pass
            raise


class FeishuContactLookup:
    _negative_cache: dict[str, float] = {}
    _negative_lock = threading.Lock()

    def __init__(self, env_path: str | Path) -> None:
        self.env_path = Path(env_path)
        self._client = None

    def __call__(self, identifier: str) -> str | None:
        identifier = str(identifier or "").strip()
        if not identifier or self._negative_cached(identifier):
            return None
        try:
            client = self._get_client()
            if client is None:
                return None
            from lark_oapi.api.contact.v3 import GetUserRequest

            id_type = "open_id" if identifier.startswith("ou_") else "union_id" if identifier.startswith("on_") else "user_id"
            request = (
                GetUserRequest.builder()
                .user_id(identifier)
                .user_id_type(id_type)
                .build()
            )
            response = client.contact.v3.user.get(request)
            if not response or not response.success():
                self._remember_negative(identifier)
                return None
            user = getattr(getattr(response, "data", None), "user", None)
            name = (
                getattr(user, "name", None)
                or getattr(user, "display_name", None)
                or getattr(user, "nickname", None)
                or getattr(user, "en_name", None)
            )
            return str(name).strip() if name and str(name).strip() else None
        except Exception:
            self._remember_negative(identifier)
            return None

    def _get_client(self):
        if self._client is not None:
            return self._client
        values = {}
        try:
            for line in self.env_path.read_text(encoding="utf-8").splitlines():
                stripped = line.strip()
                if stripped and not stripped.startswith("#") and "=" in stripped:
                    key, value = stripped.split("=", 1)
                    values[key.strip()] = value.strip()
        except OSError:
            return None
        app_id = values.get("FEISHU_APP_ID") or os.environ.get("FEISHU_APP_ID")
        app_secret = values.get("FEISHU_APP_SECRET") or os.environ.get("FEISHU_APP_SECRET")
        if not app_id or not app_secret:
            return None
        import lark_oapi as lark

        domain = lark.LARK_DOMAIN if (values.get("FEISHU_DOMAIN") or "feishu").lower() == "lark" else lark.FEISHU_DOMAIN
        self._client = (
            lark.Client.builder()
            .app_id(app_id)
            .app_secret(app_secret)
            .domain(domain)
            .log_level(lark.LogLevel.WARNING)
            .timeout(5)
            .build()
        )
        return self._client

    @classmethod
    def _negative_cached(cls, identifier: str) -> bool:
        with cls._negative_lock:
            expires_at = cls._negative_cache.get(identifier, 0)
            if expires_at > time.time():
                return True
            cls._negative_cache.pop(identifier, None)
            return False

    @classmethod
    def _remember_negative(cls, identifier: str) -> None:
        with cls._negative_lock:
            cls._negative_cache[identifier] = time.time() + 60
