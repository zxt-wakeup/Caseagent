from __future__ import annotations

import os
import json
import sqlite3
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from .models import CaseSubmission, SessionIdentity


DEFAULT_HISTORY_PATH = Path(
    os.environ.get(
        "HERMES_HOME",
        str(
            Path(__file__).resolve().parents[3]
            / ".local"
            / "state"
            / "hermes-home"
        )
    )
) / "caseagent" / "submissions.sqlite3"


class HistoryError(RuntimeError):
    pass


class SubmissionHistory:
    def __init__(self, path: str | Path = DEFAULT_HISTORY_PATH) -> None:
        self.path = Path(path)
        try:
            self.path.parent.mkdir(parents=True, exist_ok=True)
            with self._connect() as connection:
                connection.execute(
                    """
                    CREATE TABLE IF NOT EXISTS submissions (
                        job_id TEXT PRIMARY KEY,
                        submitted_at TEXT NOT NULL,
                        session_key TEXT NOT NULL,
                        app_id TEXT NOT NULL,
                        tenant_key TEXT NOT NULL,
                        chat_id TEXT NOT NULL,
                        thread_id TEXT NOT NULL,
                        operator_open_id TEXT NOT NULL,
                        occurred_on TEXT NOT NULL,
                        store TEXT NOT NULL,
                        material TEXT NOT NULL,
                        anomaly TEXT NOT NULL,
                        trace_target TEXT,
                        codex_started_at TEXT,
                        codex_completed_at TEXT
                    )
                    """
                )
                self._migrate_submissions(connection)
                connection.execute(
                    """
                    CREATE TABLE IF NOT EXISTS submission_events (
                        event_id INTEGER PRIMARY KEY,
                        job_id TEXT NOT NULL,
                        occurred_at TEXT NOT NULL,
                        event_type TEXT NOT NULL,
                        status TEXT NOT NULL,
                        phase TEXT,
                        progress INTEGER CHECK (
                            progress IS NULL OR (progress >= 0 AND progress <= 100)
                        ),
                        failure_reason TEXT,
                        FOREIGN KEY (job_id) REFERENCES submissions(job_id) ON DELETE CASCADE
                    )
                    """
                )
                connection.execute(
                    """
                    CREATE INDEX IF NOT EXISTS idx_submission_events_job_event
                    ON submission_events(job_id, event_id)
                    """
                )
                connection.execute(
                    """
                    CREATE TABLE IF NOT EXISTS codex_raw_events (
                        event_id INTEGER PRIMARY KEY,
                        job_id TEXT NOT NULL,
                        sequence INTEGER NOT NULL,
                        occurred_at TEXT NOT NULL,
                        event_type TEXT NOT NULL,
                        item_type TEXT,
                        payload_json TEXT NOT NULL,
                        redaction_count INTEGER NOT NULL DEFAULT 0,
                        redaction_version INTEGER NOT NULL DEFAULT 1,
                        truncated INTEGER NOT NULL DEFAULT 0,
                        original_bytes INTEGER NOT NULL,
                        stored_bytes INTEGER NOT NULL,
                        UNIQUE(job_id, sequence),
                        FOREIGN KEY (job_id) REFERENCES submissions(job_id) ON DELETE CASCADE
                    )
                    """
                )
                connection.execute(
                    """
                    CREATE INDEX IF NOT EXISTS idx_codex_raw_events_job_sequence
                    ON codex_raw_events(job_id, sequence)
                    """
                )
                connection.execute(
                    """
                    UPDATE submissions
                    SET codex_started_at = COALESCE(
                            codex_started_at,
                            (SELECT MIN(occurred_at) FROM codex_raw_events
                             WHERE codex_raw_events.job_id = submissions.job_id)
                        ),
                        codex_completed_at = COALESCE(
                            codex_completed_at,
                            CASE WHEN status IN ('completed','failed','cancelled','card_send_failed')
                                 THEN (SELECT MAX(occurred_at) FROM codex_raw_events
                                       WHERE codex_raw_events.job_id = submissions.job_id)
                            END
                        )
                    WHERE codex_started_at IS NULL OR codex_completed_at IS NULL
                    """
                )
                connection.execute(
                    """
                    CREATE TABLE IF NOT EXISTS failed_submissions (
                        attempt_id TEXT PRIMARY KEY,
                        attempted_at TEXT NOT NULL,
                        app_id TEXT NOT NULL,
                        tenant_key TEXT NOT NULL,
                        chat_id TEXT NOT NULL,
                        operator_open_id TEXT NOT NULL,
                        occurred_on TEXT,
                        store TEXT,
                        material TEXT,
                        anomaly TEXT,
                        trace_target TEXT,
                        status TEXT NOT NULL,
                        failure_reason TEXT NOT NULL
                    )
                    """
                )
        except (OSError, sqlite3.Error):
            raise HistoryError("提交历史存储不可用") from None

    def record(
        self,
        job_id: str,
        identity: SessionIdentity,
        submission: CaseSubmission,
        model: str | None = None,
    ) -> None:
        try:
            submitted_at = datetime.now(timezone.utc).isoformat()
            with self._connect() as connection:
                connection.execute(
                    """
                    INSERT INTO submissions (
                        job_id, submitted_at, session_key, app_id, tenant_key,
                        chat_id, thread_id, operator_open_id, occurred_on,
                        store, material, anomaly, trace_target, status, phase,
                        progress, updated_at, failure_reason, result_json, model
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        job_id,
                        submitted_at,
                        identity.session_key,
                        identity.app_id,
                        identity.tenant_key,
                        identity.chat_id,
                        identity.thread_id,
                        identity.operator_open_id,
                        submission.occurred_on.isoformat(),
                        submission.store,
                        submission.material,
                        submission.anomaly,
                        submission.trace_target,
                        "accepted",
                        "正在启动归因任务",
                        5,
                        submitted_at,
                        None,
                        None,
                        model,
                    ),
                )
                connection.execute(
                    """
                    INSERT INTO submission_events (
                        job_id, occurred_at, event_type, status, phase, progress,
                        failure_reason
                    ) VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        job_id,
                        submitted_at,
                        "submission.accepted",
                        "accepted",
                        "正在启动归因任务",
                        5,
                        None,
                    ),
                )
        except sqlite3.Error:
            raise HistoryError("提交历史保存失败") from None

    def record_failure(
        self,
        *,
        status: str,
        failure_reason: str,
        form: dict[str, Any],
        app_id: str,
        tenant_key: str,
        chat_id: str,
        operator_open_id: str,
    ) -> str:
        attempt_id = uuid.uuid4().hex
        try:
            with self._connect() as connection:
                connection.execute(
                    """
                    INSERT INTO failed_submissions (
                        attempt_id, attempted_at, app_id, tenant_key, chat_id,
                        operator_open_id, occurred_on, store, material, anomaly,
                        trace_target, status, failure_reason
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        attempt_id,
                        datetime.now(timezone.utc).isoformat(),
                        self._text(app_id, 128) or "<unknown>",
                        self._text(tenant_key, 256) or "<unknown>",
                        self._text(chat_id, 256) or "<unknown>",
                        self._text(operator_open_id, 256) or "<unknown>",
                        self._text(form.get("occurred_on"), 128),
                        self._text(form.get("store"), 256),
                        self._text(form.get("material"), 256),
                        self._text(form.get("anomaly"), 2000),
                        self._text(form.get("trace_target"), 256),
                        self._text(status, 64) or "failed",
                        self._text(failure_reason, 1000) or "提交失败",
                    ),
                )
        except sqlite3.Error:
            raise HistoryError("失败提交保存失败") from None
        return attempt_id

    def update_status(
        self,
        job_id: str,
        *,
        status: str,
        phase: str | None = None,
        progress: int | None = None,
        failure_reason: str | None = None,
        result: dict[str, Any] | None = None,
        event_type: str = "job.updated",
        codex_completed_at: str | None = None,
    ) -> bool:
        result_json = (
            json.dumps(result, ensure_ascii=False, separators=(",", ":"))
            if result is not None
            else None
        )
        try:
            with self._connect() as connection:
                updated_at = datetime.now(timezone.utc).isoformat()
                cursor = connection.execute(
                    """
                    UPDATE submissions
                    SET status = ?, phase = COALESCE(?, phase),
                        progress = COALESCE(?, progress), updated_at = ?,
                        failure_reason = ?, result_json = COALESCE(?, result_json),
                        codex_completed_at = COALESCE(?, codex_completed_at)
                    WHERE job_id = ?
                    """,
                    (
                        status,
                        phase,
                        progress,
                        updated_at,
                        failure_reason,
                        result_json,
                        codex_completed_at,
                        job_id,
                    ),
                )
                if cursor.rowcount != 1:
                    return False
                connection.execute(
                    """
                    INSERT INTO submission_events (
                        job_id, occurred_at, event_type, status, phase, progress,
                        failure_reason
                    )
                    SELECT job_id, ?, ?, status, phase, progress, failure_reason
                    FROM submissions
                    WHERE job_id = ?
                    """,
                    (updated_at, self._text(event_type, 64) or "job.updated", job_id),
                )
                return True
        except sqlite3.Error:
            raise HistoryError("提交状态保存失败") from None

    def mark_codex_started(self, job_id: str, occurred_at: str | None = None) -> bool:
        try:
            with self._connect() as connection:
                cursor = connection.execute(
                    "UPDATE submissions SET codex_started_at = COALESCE(codex_started_at, ?) "
                    "WHERE job_id = ?",
                    (occurred_at or datetime.now(timezone.utc).isoformat(), job_id),
                )
                return cursor.rowcount == 1
        except sqlite3.Error:
            raise HistoryError("Codex 执行时间保存失败") from None

    def list_events(self, job_id: str) -> list[dict[str, object]]:
        try:
            with self._connect() as connection:
                connection.row_factory = sqlite3.Row
                rows = connection.execute(
                    """
                    SELECT event_id, job_id, occurred_at, event_type, status,
                           phase, progress, failure_reason
                    FROM submission_events
                    WHERE job_id = ?
                    ORDER BY event_id
                    """,
                    (job_id,),
                ).fetchall()
            return [dict(row) for row in rows]
        except sqlite3.Error:
            raise HistoryError("归因事件读取失败") from None

    def append_codex_events(
        self, job_id: str, events: list[tuple[str, dict[str, Any]]]
    ) -> int:
        if not events:
            return 0
        try:
            with self._connect() as connection:
                start = connection.execute(
                    "SELECT COALESCE(MAX(sequence), 0) FROM codex_raw_events WHERE job_id = ?",
                    (job_id,),
                ).fetchone()[0]
                rows = []
                for offset, (occurred_at, envelope) in enumerate(events[:10_000], start=1):
                    payload = envelope.get("payload")
                    event_type = str(payload.get("type") or "unknown") if isinstance(payload, dict) else "unknown"
                    item = payload.get("item") if isinstance(payload, dict) else None
                    item_type = str(item.get("type")) if isinstance(item, dict) and item.get("type") else None
                    rows.append(
                        (
                            job_id,
                            start + offset,
                            occurred_at,
                            self._text(event_type, 128),
                            self._text(item_type, 128),
                            json.dumps(payload, ensure_ascii=False, separators=(",", ":")),
                            int(envelope.get("redaction_count") or 0),
                            int(envelope.get("redaction_version") or 1),
                            int(bool(envelope.get("truncated"))),
                            int(envelope.get("original_bytes") or 0),
                            int(envelope.get("stored_bytes") or 0),
                        )
                    )
                connection.executemany(
                    """
                    INSERT INTO codex_raw_events (
                        job_id, sequence, occurred_at, event_type, item_type,
                        payload_json, redaction_count, redaction_version,
                        truncated, original_bytes, stored_bytes
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    rows,
                )
                return len(rows)
        except sqlite3.Error:
            raise HistoryError("Codex 原始事件保存失败") from None

    def list_codex_events(self, job_id: str, *, limit: int = 2_000) -> list[dict[str, object]]:
        limit = max(1, min(int(limit), 10_000))
        try:
            with self._connect() as connection:
                connection.row_factory = sqlite3.Row
                rows = connection.execute(
                    """
                    SELECT sequence, occurred_at, event_type, item_type,
                           payload_json, redaction_count, redaction_version,
                           truncated, original_bytes, stored_bytes
                    FROM codex_raw_events WHERE job_id = ?
                    ORDER BY sequence LIMIT ?
                    """,
                    (job_id, limit),
                ).fetchall()
            result = []
            for row in rows:
                item = dict(row)
                item["payload"] = json.loads(item.pop("payload_json"))
                item["truncated"] = bool(item["truncated"])
                result.append(item)
            return result
        except (sqlite3.Error, json.JSONDecodeError):
            raise HistoryError("Codex 原始事件读取失败") from None

    def list_failures(self) -> list[dict[str, object]]:
        try:
            with self._connect() as connection:
                connection.row_factory = sqlite3.Row
                rows = connection.execute(
                    """
                    SELECT * FROM failed_submissions
                    ORDER BY attempted_at, attempt_id
                    """
                ).fetchall()
            return [dict(row) for row in rows]
        except sqlite3.Error:
            raise HistoryError("失败提交读取失败") from None

    def list_for(self, identity: SessionIdentity) -> list[dict[str, object]]:
        try:
            with self._connect() as connection:
                connection.row_factory = sqlite3.Row
                rows = connection.execute(
                    """
                    SELECT job_id, submitted_at, occurred_on, store, material,
                           anomaly, trace_target
                    FROM submissions
                    WHERE session_key = ?
                    ORDER BY submitted_at, job_id
                    """,
                    (identity.session_key,),
                ).fetchall()
            return [dict(row) for row in rows]
        except sqlite3.Error:
            raise HistoryError("提交历史读取失败") from None

    def get_job(self, job_id: str, *, chat_id: str) -> dict[str, object] | None:
        try:
            with self._connect() as connection:
                connection.row_factory = sqlite3.Row
                row = connection.execute(
                    """
                    SELECT job_id, occurred_on, store, material, anomaly,
                           trace_target, status, result_json
                    FROM submissions
                    WHERE job_id = ? AND chat_id = ?
                    """,
                    (job_id, chat_id),
                ).fetchone()
            return dict(row) if row is not None else None
        except sqlite3.Error:
            raise HistoryError("提交记录读取失败") from None

    def get_latest_completed(self, *, chat_id: str) -> dict[str, object] | None:
        try:
            with self._connect() as connection:
                connection.row_factory = sqlite3.Row
                row = connection.execute(
                    """
                    SELECT job_id, occurred_on, store, material, anomaly,
                           trace_target, status, result_json
                    FROM submissions
                    WHERE chat_id = ? AND status = 'completed'
                          AND result_json IS NOT NULL
                    ORDER BY COALESCE(updated_at, submitted_at) DESC, job_id DESC
                    LIMIT 1
                    """,
                    (chat_id,),
                ).fetchone()
            return dict(row) if row is not None else None
        except sqlite3.Error:
            raise HistoryError("已完成归因记录读取失败") from None

    def _connect(self) -> sqlite3.Connection:
        connection = sqlite3.connect(self.path, timeout=5)
        connection.execute("PRAGMA foreign_keys = ON")
        return connection

    @staticmethod
    def _migrate_submissions(connection: sqlite3.Connection) -> None:
        columns = {
            row[1] for row in connection.execute("PRAGMA table_info(submissions)").fetchall()
        }
        additions = {
            "status": "TEXT NOT NULL DEFAULT 'recorded'",
            "phase": "TEXT",
            "progress": "INTEGER",
            "updated_at": "TEXT",
            "failure_reason": "TEXT",
            "result_json": "TEXT",
            "model": "TEXT",
            "codex_started_at": "TEXT",
            "codex_completed_at": "TEXT",
        }
        for name, declaration in additions.items():
            if name not in columns:
                connection.execute(
                    f"ALTER TABLE submissions ADD COLUMN {name} {declaration}"
                )

    @staticmethod
    def _text(value: Any, limit: int) -> str | None:
        if value is None:
            return None
        if isinstance(value, (dict, list, tuple)):
            text = json.dumps(value, ensure_ascii=False, default=str)
        else:
            text = str(value)
        text = text.strip()
        return text[:limit] or None
