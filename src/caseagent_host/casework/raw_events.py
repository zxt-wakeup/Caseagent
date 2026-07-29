from __future__ import annotations

import json
import re
from typing import Any


MAX_EVENT_BYTES = 256 * 1024
MAX_STRING_BYTES = 64 * 1024
MAX_DEPTH = 32
MAX_ITEMS = 2_000
REDACTION_VERSION = 1

_SENSITIVE_KEY = re.compile(
    r"(?:^|_)(?:password|passwd|passphrase|pwd|secret|token|authorization|cookie|credential|credentials|private_key|api_key|apikey|access_key|secret_key)(?:$|_)",
    re.IGNORECASE,
)
_TEXT_PATTERNS = (
    (re.compile(r"(?i)\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]+"), r"\1 [REDACTED:token]"),
    (
        re.compile(
            r"(?i)(?:^|\s)(--?)?(api[_-]?key|access[_-]?token|refresh[_-]?token|token|password|client[_-]?secret|app[_-]?secret)\s*([:=]|\s)\s*(['\"]?)[^\s,'\"]+\4"
        ),
        r" \1\2\3[REDACTED:credential]",
    ),
    (
        re.compile(r"\b(sk-(?:proj-)?|gh[pousr]_|github_pat_|glpat-|xox[bp]-|npm_|pypi-)[A-Za-z0-9._-]+"),
        "[REDACTED:token]",
    ),
)


def redact_codex_event(event: dict[str, Any]) -> dict[str, Any]:
    original_bytes = len(
        json.dumps(event, ensure_ascii=False, separators=(",", ":"), default=str).encode("utf-8")
    )
    state = {"redactions": 0, "truncated": False, "items": 0}
    payload = _redact_value(event, state, depth=0)
    encoded = json.dumps(
        payload, ensure_ascii=False, separators=(",", ":"), default=str
    ).encode("utf-8")
    if len(encoded) > MAX_EVENT_BYTES:
        preview = _redact_text(encoded[:MAX_STRING_BYTES].decode("utf-8", errors="replace"), state)
        payload = {
            "type": str(event.get("type") or "unknown"),
            "$truncated": True,
            "reason": "event_byte_limit",
            "preview": preview,
        }
        state["truncated"] = True
        encoded = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    return {
        "payload": payload,
        "redaction_count": state["redactions"],
        "redaction_version": REDACTION_VERSION,
        "truncated": state["truncated"],
        "original_bytes": original_bytes,
        "stored_bytes": len(encoded),
    }


def _redact_value(value: Any, state: dict[str, Any], *, depth: int) -> Any:
    state["items"] += 1
    if depth > MAX_DEPTH or state["items"] > MAX_ITEMS:
        state["truncated"] = True
        return "[TRUNCATED:structure_limit]"
    if isinstance(value, dict):
        result: dict[str, Any] = {}
        for index, (key, child) in enumerate(value.items()):
            if index >= 1_000:
                result["$truncated"] = "object_property_limit"
                state["truncated"] = True
                break
            text_key = str(key)
            normalized = re.sub(r"[-.\s]+", "_", text_key)
            if _SENSITIVE_KEY.search(normalized):
                result[text_key] = "[REDACTED:credential]"
                state["redactions"] += 1
            else:
                result[text_key] = _redact_value(child, state, depth=depth + 1)
        return result
    if isinstance(value, list):
        result = [
            _redact_value(child, state, depth=depth + 1)
            for child in value[:MAX_ITEMS]
        ]
        if len(value) > MAX_ITEMS:
            result.append("[TRUNCATED:array_item_limit]")
            state["truncated"] = True
        return result
    if isinstance(value, str):
        return _redact_text(value, state)
    if value is None or isinstance(value, (bool, int, float)):
        return value
    return _redact_text(str(value), state)


def _redact_text(value: str, state: dict[str, Any]) -> str:
    encoded = value.encode("utf-8")
    if len(encoded) > MAX_STRING_BYTES:
        value = encoded[:MAX_STRING_BYTES].decode("utf-8", errors="ignore")
        value += f"\n[TRUNCATED:{len(encoded) - MAX_STRING_BYTES}_bytes]"
        state["truncated"] = True
    for pattern, replacement in _TEXT_PATTERNS:
        value, count = pattern.subn(replacement, value)
        state["redactions"] += count
    return value
