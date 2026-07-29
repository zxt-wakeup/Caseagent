from __future__ import annotations

import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


ACTIVE_STATUSES = {"queued", "running", "cancelling"}
TERMINAL_STATUSES = {"completed", "failed", "cancelled", "interrupted"}
CONCLUSION_SCORES = {0, 20, 40, 60, 80, 100}
_UNSET = object()


class WebCaseConflictError(ValueError):
    pass


class WebCaseHistory:
    """Persistent job state shared by the user workspace and admin console."""

    def __init__(self, path: str | Path) -> None:
        self.path = Path(path)
        self.path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        self._initialize()

    def create(
        self,
        *,
        job_id: str,
        owner: str,
        model: str,
        submission: dict[str, Any],
        idempotency_key: str,
        max_concurrent: int | None,
        reasoning_effort: str = "high",
        root_id: str | None = None,
        parent_id: str | None = None,
        turn_number: int = 1,
        user_message: str | None = None,
        initial_status: str = "queued",
    ) -> tuple[dict[str, Any], bool]:
        now = self._now()
        with self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            existing = connection.execute(
                "SELECT id FROM web_cases WHERE owner = ? AND idempotency_key = ?",
                (owner, idempotency_key),
            ).fetchone()
            if existing:
                connection.commit()
                return self.get(existing["id"], owner=owner), False
            if initial_status == "queued" and max_concurrent is not None:
                active = connection.execute(
                    "SELECT COUNT(*) FROM web_cases WHERE status IN ('queued','running','cancelling')"
                ).fetchone()[0]
                if active >= max_concurrent:
                    raise WebCaseConflictError("当前归因任务已达到并发上限，请稍后重试")
            resolved_root_id = root_id or job_id
            phase = "追问已排队" if initial_status == "waiting" else "正在排队"
            progress = 0 if initial_status == "waiting" else 5
            connection.execute(
                """
                INSERT INTO web_cases (
                    id, owner, status, phase, progress, version, created_at,
                    updated_at, model, reasoning_effort, submission_json, idempotency_key,
                    root_id, parent_id, turn_number, user_message
                ) VALUES (?, ?, ?, ?, ?, 1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    job_id,
                    owner,
                    initial_status,
                    phase,
                    progress,
                    now,
                    now,
                    model,
                    reasoning_effort,
                    self._dump(submission),
                    idempotency_key,
                    resolved_root_id,
                    parent_id,
                    turn_number,
                    user_message,
                ),
            )
            connection.commit()
        return self.get(job_id, owner=owner), True

    def create_followup(
        self,
        *,
        job_id: str,
        owner: str,
        conversation_id: str,
        model: str,
        reasoning_effort: str,
        submission: dict[str, Any],
        idempotency_key: str,
        max_concurrent: int,
        user_message: str,
    ) -> tuple[dict[str, Any], bool]:
        now = self._now()
        selected_id: str
        with self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            selected = connection.execute(
                "SELECT root_id FROM web_cases WHERE id = ? AND owner = ?",
                (conversation_id, owner),
            ).fetchone()
            if not selected:
                raise LookupError("归因任务不存在")
            root_id = str(selected["root_id"] or conversation_id)
            root = connection.execute(
                "SELECT archived, conclusion_score FROM web_cases "
                "WHERE id = ? AND owner = ? AND root_id = id",
                (root_id, owner),
            ).fetchone()
            if not root:
                raise LookupError("归因会话不存在")
            if root["archived"]:
                raise WebCaseConflictError("已归档会话不能继续追问")
            if root["conclusion_score"] is not None:
                raise WebCaseConflictError("本次 Case 已完成评价，不能继续追问")

            existing = connection.execute(
                "SELECT id, root_id, model, reasoning_effort, user_message FROM web_cases "
                "WHERE owner = ? AND idempotency_key = ?",
                (owner, idempotency_key),
            ).fetchone()
            if existing:
                if (
                    existing["root_id"] != root_id
                    or existing["model"] != model
                    or existing["reasoning_effort"] != reasoning_effort
                    or existing["user_message"] != user_message
                ):
                    raise WebCaseConflictError("Idempotency-Key 已用于其他请求")
                selected_id = str(existing["id"])
                connection.commit()
                return self.get(selected_id, owner=owner), False

            latest = connection.execute(
                "SELECT id, turn_number FROM web_cases WHERE root_id = ? "
                "ORDER BY turn_number DESC LIMIT 1",
                (root_id,),
            ).fetchone()
            assert latest is not None
            active_root = connection.execute(
                "SELECT 1 FROM web_cases WHERE root_id = ? "
                "AND status IN ('waiting','queued','running','cancelling') LIMIT 1",
                (root_id,),
            ).fetchone()
            active_global = connection.execute(
                "SELECT COUNT(*) FROM web_cases "
                "WHERE status IN ('queued','running','cancelling')"
            ).fetchone()[0]
            waiting = bool(active_root or active_global >= max_concurrent)
            status = "waiting" if waiting else "queued"
            phase = "追问已排队" if waiting else "正在排队"
            progress = 0 if waiting else 5
            connection.execute(
                """
                INSERT INTO web_cases (
                    id, owner, status, phase, progress, version, created_at,
                    updated_at, model, reasoning_effort, submission_json,
                    idempotency_key, root_id, parent_id, turn_number, user_message
                ) VALUES (?, ?, ?, ?, ?, 1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    job_id, owner, status, phase, progress, now, now, model,
                    reasoning_effort, self._dump(submission), idempotency_key,
                    root_id, latest["id"], int(latest["turn_number"]) + 1,
                    user_message,
                ),
            )
            selected_id = job_id
            connection.commit()
        return self.get(selected_id, owner=owner), True

    def list(
        self,
        *,
        owner: str | None = None,
        rating: str | int | None = None,
        rating_operator: str = "eq",
        archived: str = "exclude",
        status: str | None = None,
        search: str = "",
        limit: int = 50,
        offset: int = 0,
        roots_only: bool = False,
    ) -> dict[str, Any]:
        if archived not in {"exclude", "only", "include"}:
            raise ValueError("archived 参数无效")
        if rating_operator not in {"eq", "gte", "lte"}:
            raise ValueError("评分比较方式无效")
        limit = max(1, min(int(limit), 100))
        offset = max(0, int(offset))
        clauses: list[str] = []
        parameters: list[Any] = []
        if owner is not None:
            clauses.append("owner = ?")
            parameters.append(owner)
        if rating not in (None, "", "all"):
            if rating == "unrated":
                clauses.append("conclusion_score IS NULL")
            else:
                try:
                    normalized_rating = int(rating)
                except (TypeError, ValueError) as exc:
                    raise ValueError("评分参数无效") from exc
                if rating_operator == "eq" and normalized_rating not in CONCLUSION_SCORES:
                    raise ValueError("评分参数无效")
                if rating_operator != "eq" and not 0 <= normalized_rating <= 100:
                    raise ValueError("评分参数无效")
                comparison = {"eq": "=", "gte": ">=", "lte": "<="}[rating_operator]
                clauses.append(f"conclusion_score {comparison} ?")
                parameters.append(normalized_rating)
        if roots_only:
            clauses.append("id = root_id")
        if archived != "include":
            clauses.append("archived = ?")
            parameters.append(1 if archived == "only" else 0)
        if status and status != "all":
            if status == "active":
                clauses.append("status IN ('queued','running','cancelling')")
            elif status == "failure":
                clauses.append("status IN ('failed','cancelled','interrupted')")
            else:
                clauses.append("status = ?")
                parameters.append(status)
        normalized_search = search.strip()[:200]
        if normalized_search:
            clauses.append(
                "(id LIKE ? OR owner LIKE ? OR submission_json LIKE ? OR phase LIKE ?)"
            )
            term = f"%{normalized_search}%"
            parameters.extend((term, term, term, term))
        where = f" WHERE {' AND '.join(clauses)}" if clauses else ""
        with self._connect(read_only=True) as connection:
            total = connection.execute(
                f"SELECT COUNT(*) FROM web_cases{where}", parameters
            ).fetchone()[0]
            rows = connection.execute(
                f"""
                SELECT id, owner, status, phase, progress, version, created_at,
                       updated_at, completed_at, codex_started_at, codex_completed_at,
                       model, reasoning_effort, submission_json, error,
                       archived, cancel_requested, root_id, parent_id, turn_number,
                       user_message, conclusion_score, conclusion_rated_at,
                       conclusion_feedback,
                       (SELECT COUNT(*) FROM web_cases turns WHERE turns.root_id = web_cases.root_id) AS turn_count,
                       (SELECT status FROM web_cases latest WHERE latest.root_id = web_cases.root_id ORDER BY CASE WHEN latest.status IN ('queued','running','cancelling') THEN 0 WHEN latest.status = 'waiting' THEN 1 ELSE 2 END, latest.turn_number DESC LIMIT 1) AS conversation_status,
                       (SELECT phase FROM web_cases latest WHERE latest.root_id = web_cases.root_id ORDER BY CASE WHEN latest.status IN ('queued','running','cancelling') THEN 0 WHEN latest.status = 'waiting' THEN 1 ELSE 2 END, latest.turn_number DESC LIMIT 1) AS conversation_phase,
                       (SELECT progress FROM web_cases latest WHERE latest.root_id = web_cases.root_id ORDER BY CASE WHEN latest.status IN ('queued','running','cancelling') THEN 0 WHEN latest.status = 'waiting' THEN 1 ELSE 2 END, latest.turn_number DESC LIMIT 1) AS conversation_progress
                        ,(SELECT updated_at FROM web_cases latest WHERE latest.root_id = web_cases.root_id ORDER BY latest.turn_number DESC LIMIT 1) AS conversation_updated_at
                        ,(SELECT SUM(
                            CASE WHEN turns.codex_started_at IS NOT NULL
                                      AND julianday(COALESCE(
                                          turns.codex_completed_at,
                                          CASE WHEN turns.status IN ('queued','running','cancelling')
                                               THEN CURRENT_TIMESTAMP END
                                      )) >= julianday(turns.codex_started_at)
                                 THEN (julianday(COALESCE(
                                          turns.codex_completed_at,
                                          CASE WHEN turns.status IN ('queued','running','cancelling')
                                               THEN CURRENT_TIMESTAMP END
                                      )) - julianday(turns.codex_started_at)) * 86400
                            END
                          ) FROM web_cases turns WHERE turns.root_id = web_cases.root_id
                        ) AS conversation_duration_seconds
                 FROM web_cases{where}
                ORDER BY created_at DESC LIMIT ? OFFSET ?
                """,
                (*parameters, limit, offset),
            ).fetchall()
            counts = connection.execute(
                "SELECT status, COUNT(*) AS count FROM web_cases GROUP BY status"
            ).fetchall()
        return {
            "items": [self._row_view(row, detail=False) for row in rows],
            "page": {
                "limit": limit,
                "offset": offset,
                "total": total,
                "has_more": offset + len(rows) < total,
            },
            "counts": {row["status"]: row["count"] for row in counts},
        }

    def get(self, job_id: str, *, owner: str | None = None) -> dict[str, Any]:
        clauses = ["id = ?"]
        parameters: list[Any] = [job_id]
        if owner is not None:
            clauses.append("owner = ?")
            parameters.append(owner)
        with self._connect(read_only=True) as connection:
            row = connection.execute(
                f"SELECT * FROM web_cases WHERE {' AND '.join(clauses)}", parameters
            ).fetchone()
            if not row:
                raise LookupError("归因任务不存在")
            phases = connection.execute(
                "SELECT label, occurred_at FROM web_case_phases WHERE job_id = ? ORDER BY sequence",
                (job_id,),
            ).fetchall()
            event_count = connection.execute(
                "SELECT COUNT(*) FROM web_case_events WHERE job_id = ?", (job_id,)
            ).fetchone()[0]
        view = self._row_view(row, detail=True)
        view["phases"] = [dict(item) for item in phases]
        view["event_count"] = event_count
        return view

    def conversation(self, job_id: str, *, owner: str | None = None) -> dict[str, Any]:
        selected = self.get(job_id, owner=owner)
        root_id = selected["root_id"]
        with self._connect(read_only=True) as connection:
            rows = connection.execute(
                "SELECT id FROM web_cases WHERE root_id = ? ORDER BY turn_number", (root_id,)
            ).fetchall()
        turns = [self.get(row["id"], owner=owner) for row in rows]
        root = turns[0]
        representative = next(
            (turn for turn in reversed(turns) if turn["status"] in ACTIVE_STATUSES),
            next(
                (turn for turn in reversed(turns) if turn["status"] == "waiting"),
                turns[-1],
            ),
        )
        return {
            "id": root_id,
            "owner": root["owner"],
            "submission": root["submission"],
            "created_at": root["created_at"],
            "archived": all(turn["archived"] for turn in turns),
            "status": representative["status"],
            "phase": representative["phase"],
            "conclusion_score": root["conclusion_score"],
            "conclusion_rated_at": root["conclusion_rated_at"],
            "conclusion_feedback": root["conclusion_feedback"],
            "duration_seconds": (
                round(sum(durations)) if (
                    durations := [
                        turn["duration_seconds"] for turn in turns
                        if turn.get("duration_seconds") is not None
                    ]
                ) else None
            ),
            "turns": turns,
        }

    def append_codex_event(self, job_id: str, occurred_at: str, envelope: dict[str, Any]) -> None:
        self.append_codex_events(job_id, [(occurred_at, envelope)])

    def append_codex_events(
        self,
        job_id: str,
        events: list[tuple[str, dict[str, Any]]],
    ) -> None:
        """Persist one ordered stream batch in a single WAL transaction."""

        if not events:
            return
        rows = []
        for occurred_at, envelope in events:
            payload = envelope.get("payload")
            event_type = (
                str(payload.get("type") or "unknown")
                if isinstance(payload, dict)
                else "unknown"
            )
            item = payload.get("item") if isinstance(payload, dict) else None
            item_type = (
                str(item.get("type"))
                if isinstance(item, dict) and item.get("type")
                else None
            )
            rows.append(
                (
                    job_id,
                    occurred_at,
                    event_type,
                    item_type,
                    self._dump(payload),
                    int(envelope.get("redaction_count") or 0),
                    int(envelope.get("redaction_version") or 1),
                    int(bool(envelope.get("truncated"))),
                    int(envelope.get("original_bytes") or 0),
                    int(envelope.get("stored_bytes") or 0),
                )
            )
        with self._connect() as connection:
            connection.executemany(
                """
                INSERT INTO web_case_events (
                    job_id, occurred_at, event_type, item_type, payload_json,
                    redaction_count, redaction_version, truncated, original_bytes, stored_bytes
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                rows,
            )

    def list_codex_events(
        self, job_id: str, *, owner: str | None = None, limit: int = 500
    ) -> dict[str, Any]:
        self.get(job_id, owner=owner)
        limit = max(1, min(int(limit), 2000))
        with self._connect(read_only=True) as connection:
            total = connection.execute(
                "SELECT COUNT(*) FROM web_case_events WHERE job_id = ?", (job_id,)
            ).fetchone()[0]
            rows = connection.execute(
                """
                SELECT sequence, occurred_at, event_type, item_type, payload_json,
                       redaction_count, redaction_version, truncated,
                       original_bytes, stored_bytes
                FROM web_case_events WHERE job_id = ? ORDER BY sequence LIMIT ?
                """,
                (job_id, limit),
            ).fetchall()
        items = []
        for row in rows:
            item = dict(row)
            item["payload"] = self._load(item.pop("payload_json"), {})
            item["truncated"] = bool(item["truncated"])
            items.append(item)
        return {"items": items, "total": total, "limited": len(items) < total}

    def export_conversation(
        self, job_id: str, *, owner: str | None = None
    ) -> dict[str, Any]:
        clauses = ["id = ?"]
        parameters: list[Any] = [job_id]
        if owner is not None:
            clauses.append("owner = ?")
            parameters.append(owner)
        with self._connect(read_only=True) as connection:
            connection.execute("BEGIN")
            selected = connection.execute(
                f"SELECT root_id FROM web_cases WHERE {' AND '.join(clauses)}",
                parameters,
            ).fetchone()
            if not selected:
                raise LookupError("归因任务不存在")
            root_id = str(selected["root_id"] or job_id)
            rows = connection.execute(
                "SELECT * FROM web_cases WHERE root_id = ? ORDER BY turn_number",
                (root_id,),
            ).fetchall()
            phases = connection.execute(
                """
                SELECT phases.job_id, phases.label
                FROM web_case_phases phases
                JOIN web_cases turns ON turns.id = phases.job_id
                WHERE turns.root_id = ? ORDER BY phases.sequence
                """,
                (root_id,),
            ).fetchall()
            events = connection.execute(
                """
                SELECT events.job_id, events.event_type, events.payload_json,
                       events.truncated
                FROM web_case_events events
                JOIN web_cases turns ON turns.id = events.job_id
                WHERE turns.root_id = ? ORDER BY events.sequence
                """,
                (root_id,),
            ).fetchall()
            connection.commit()

        phase_map: dict[str, list[str]] = {}
        for row in phases:
            phase_map.setdefault(str(row["job_id"]), []).append(str(row["label"]))
        event_map: dict[str, list[dict[str, Any]]] = {}
        for row in events:
            event_map.setdefault(str(row["job_id"]), []).append(
                {
                    "event_type": row["event_type"],
                    "payload": self._load(row["payload_json"], {}),
                    "truncated": bool(row["truncated"]),
                }
            )

        rounds = []
        for row in rows:
            turn = self._row_view(row, detail=True)
            turn_events = event_map.get(turn["id"], [])
            complete = bool(
                turn["status"] == "completed"
                and turn_events
                and turn_events[-1]["event_type"] == "turn.completed"
                and not any(event["truncated"] for event in turn_events)
            )
            completion_chain: dict[str, Any] = {
                "complete": complete,
                "phases": phase_map.get(turn["id"], []),
                "events": [
                    event["payload"]
                    for event in turn_events
                    if event["event_type"] not in {"thread.started", "turn.completed"}
                ],
            }
            if turn["error"]:
                completion_chain["failure_reason"] = turn["error"]
            rounds.append(
                {
                    "round": turn["turn_number"],
                    "question": (
                        turn["user_message"]
                        or turn["submission"].get("anomaly")
                        or ""
                    ),
                    "result": turn["result"],
                    "completion_chain": completion_chain,
                }
            )

        root = self._row_view(rows[0], detail=True)
        return {
            "schema": "caseagent.learning-case.v1",
            "case_content": root["submission"],
            "rounds": rounds,
        }

    def codex_thread_id(self, root_id: str) -> str | None:
        with self._connect(read_only=True) as connection:
            row = connection.execute(
                "SELECT codex_thread_id FROM web_cases WHERE id = ? AND root_id = id",
                (root_id,),
            ).fetchone()
        if not row:
            raise LookupError("归因会话不存在")
        return str(row["codex_thread_id"]) if row["codex_thread_id"] else None

    def bind_codex_thread(self, root_id: str, thread_id: str) -> None:
        with self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            row = connection.execute(
                "SELECT codex_thread_id FROM web_cases WHERE id = ? AND root_id = id",
                (root_id,),
            ).fetchone()
            if not row:
                raise LookupError("归因会话不存在")
            current = row["codex_thread_id"]
            if current and current != thread_id:
                raise WebCaseConflictError("归因会话已绑定其他 Codex 会话")
            if not current:
                try:
                    connection.execute(
                        "UPDATE web_cases SET codex_thread_id = ? WHERE id = ?",
                        (thread_id, root_id),
                    )
                except sqlite3.IntegrityError:
                    raise WebCaseConflictError("Codex 会话已被其他归因会话使用") from None
            connection.commit()

    def has_active_turn(self, root_id: str) -> bool:
        with self._connect(read_only=True) as connection:
            row = connection.execute(
                "SELECT 1 FROM web_cases WHERE root_id = ? AND status IN ('queued','running','cancelling') LIMIT 1",
                (root_id,),
            ).fetchone()
        return row is not None

    def next_turn_number(self, root_id: str) -> int:
        with self._connect(read_only=True) as connection:
            value = connection.execute(
                "SELECT COALESCE(MAX(turn_number), 0) + 1 FROM web_cases WHERE root_id = ?",
                (root_id,),
            ).fetchone()[0]
        return int(value)

    def claim_next_waiting(self, root_id: str, max_concurrent: int) -> dict[str, Any] | None:
        with self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            active_root = connection.execute(
                "SELECT 1 FROM web_cases WHERE root_id = ? AND status IN ('queued','running','cancelling') LIMIT 1",
                (root_id,),
            ).fetchone()
            active_global = connection.execute(
                "SELECT COUNT(*) FROM web_cases WHERE status IN ('queued','running','cancelling')"
            ).fetchone()[0]
            if active_root or active_global >= max_concurrent:
                connection.commit()
                return None
            row = connection.execute(
                "SELECT id, turn_number FROM web_cases WHERE root_id = ? "
                "AND status = 'waiting' ORDER BY turn_number LIMIT 1",
                (root_id,),
            ).fetchone()
            if not row:
                connection.commit()
                return None
            incomplete_previous = connection.execute(
                "SELECT 1 FROM web_cases WHERE root_id = ? AND turn_number < ? "
                "AND status != 'completed' LIMIT 1",
                (root_id, row["turn_number"]),
            ).fetchone()
            if incomplete_previous:
                now = self._now()
                connection.execute(
                    """
                    UPDATE web_cases
                    SET status = 'interrupted', phase = '前序轮次未完成，追问未执行',
                        error = '前序轮次未完成，请重新提交追问', completed_at = ?,
                        updated_at = ?, version = version + 1
                    WHERE root_id = ? AND status = 'waiting'
                    """,
                    (now, now, root_id),
                )
                connection.commit()
                return None
            connection.execute(
                "UPDATE web_cases SET status = 'queued', phase = '正在排队', progress = 5, updated_at = ?, version = version + 1 WHERE id = ?",
                (self._now(), row["id"]),
            )
            connection.commit()
        return self.get(row["id"])

    def update(
        self,
        job_id: str,
        *,
        status: str | None = None,
        phase: str | None = None,
        progress: int | None = None,
        result: dict[str, Any] | None | object = _UNSET,
        error: str | None | object = _UNSET,
        completed_at: str | None | object = _UNSET,
        codex_started_at: str | None | object = _UNSET,
        codex_completed_at: str | None | object = _UNSET,
    ) -> dict[str, Any]:
        with self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            current = connection.execute(
                "SELECT status, progress FROM web_cases WHERE id = ?", (job_id,)
            ).fetchone()
            if not current:
                raise LookupError("归因任务不存在")
            if current["status"] in TERMINAL_STATUSES and status not in {None, current["status"]}:
                connection.commit()
                return self.get(job_id)
            assignments = ["updated_at = ?", "version = version + 1"]
            values: list[Any] = [self._now()]
            if status is not None:
                assignments.append("status = ?")
                values.append(status)
            if phase is not None:
                assignments.append("phase = ?")
                values.append(phase)
            if progress is not None:
                assignments.append("progress = ?")
                values.append(max(int(current["progress"]), min(100, max(0, int(progress)))))
            if result is not _UNSET:
                assignments.append("result_json = ?")
                values.append(self._dump(result) if result is not None else None)
            if error is not _UNSET:
                assignments.append("error = ?")
                values.append(error)
            if completed_at is not _UNSET:
                assignments.append("completed_at = ?")
                values.append(completed_at)
            if codex_started_at is not _UNSET:
                assignments.append("codex_started_at = COALESCE(codex_started_at, ?)")
                values.append(codex_started_at)
            if codex_completed_at is not _UNSET:
                assignments.append("codex_completed_at = COALESCE(codex_completed_at, ?)")
                values.append(codex_completed_at)
            values.append(job_id)
            connection.execute(
                f"UPDATE web_cases SET {', '.join(assignments)} WHERE id = ?", values
            )
            connection.commit()
        return self.get(job_id)

    def append_phase(self, job_id: str, label: str, progress: int) -> dict[str, Any]:
        now = self._now()
        with self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            current = connection.execute(
                "SELECT status, progress FROM web_cases WHERE id = ?", (job_id,)
            ).fetchone()
            if not current:
                raise LookupError("归因任务不存在")
            if current["status"] in TERMINAL_STATUSES:
                connection.commit()
                return self.get(job_id)
            previous = connection.execute(
                "SELECT label FROM web_case_phases WHERE job_id = ? ORDER BY sequence DESC LIMIT 1",
                (job_id,),
            ).fetchone()
            if not previous or previous["label"] != label:
                connection.execute(
                    "INSERT INTO web_case_phases (job_id, label, occurred_at) VALUES (?, ?, ?)",
                    (job_id, label, now),
                )
            connection.execute(
                """
                UPDATE web_cases SET phase = ?, progress = ?, updated_at = ?,
                    version = version + 1 WHERE id = ?
                """,
                (label, max(current["progress"], progress), now, job_id),
            )
            connection.commit()
        return self.get(job_id)

    def request_cancel(self, job_id: str, *, owner: str | None = None) -> dict[str, Any]:
        current = self.get(job_id, owner=owner)
        if current["status"] in TERMINAL_STATUSES:
            return current
        if current["status"] == "waiting":
            return self.update(
                job_id,
                status="cancelled",
                phase="排队追问已取消",
                error=None,
                completed_at=self._now(),
            )
        return self._simple_update(
            job_id,
            "status = 'cancelling', phase = '正在取消任务', cancel_requested = 1",
        )

    def rate_conversation(
        self,
        job_id: str,
        score: int,
        *,
        feedback: str | None = None,
        owner: str | None = None,
    ) -> dict[str, Any]:
        if (
            isinstance(score, bool)
            or not isinstance(score, int)
            or score not in CONCLUSION_SCORES
        ):
            raise ValueError("评分仅支持 0、20、40、60、80 或 100")
        normalized_feedback = str(feedback or "").strip() or None
        if normalized_feedback and len(normalized_feedback) > 2000:
            raise ValueError("评价建议不能超过 2000 个字符")
        clauses = ["id = ?"]
        parameters: list[Any] = [job_id]
        if owner is not None:
            clauses.append("owner = ?")
            parameters.append(owner)
        with self._connect() as connection:
            connection.execute("BEGIN IMMEDIATE")
            selected = connection.execute(
                f"SELECT root_id FROM web_cases WHERE {' AND '.join(clauses)}",
                parameters,
            ).fetchone()
            if not selected:
                raise LookupError("归因任务不存在")
            root_id = str(selected["root_id"] or job_id)
            latest = connection.execute(
                """
                SELECT status, result_json FROM web_cases
                WHERE root_id = ? ORDER BY turn_number DESC LIMIT 1
                """,
                (root_id,),
            ).fetchone()
            unfinished = connection.execute(
                """
                SELECT COUNT(*) FROM web_cases
                WHERE root_id = ? AND status IN ('waiting','queued','running','cancelling')
                """,
                (root_id,),
            ).fetchone()[0]
            if (
                unfinished
                or not latest
                or latest["status"] != "completed"
                or not latest["result_json"]
            ):
                raise WebCaseConflictError("仅最新一轮已完成的 Case 会话可评价")
            now = self._now()
            connection.execute(
                """
                UPDATE web_cases
                SET conclusion_score = ?, conclusion_rated_at = ?,
                    conclusion_feedback = ?, version = version + 1
                WHERE id = ?
                """,
                (score, now, normalized_feedback, root_id),
            )
            connection.commit()
        return self.get(root_id, owner=owner)

    def set_archived(self, job_id: str, archived: bool) -> dict[str, Any]:
        current = self.get(job_id)
        if current["status"] not in TERMINAL_STATUSES:
            raise WebCaseConflictError("运行中的任务不能归档")
        return self._simple_update(job_id, "archived = ?", (int(archived),))

    def set_conversation_archived(self, job_id: str, archived: bool) -> dict[str, Any]:
        conversation = self.conversation(job_id)
        if any(turn["status"] not in TERMINAL_STATUSES for turn in conversation["turns"]):
            raise WebCaseConflictError("运行中或排队中的会话不能归档")
        with self._connect() as connection:
            connection.execute(
                "UPDATE web_cases SET archived = ?, updated_at = ?, version = version + 1 WHERE root_id = ?",
                (int(archived), self._now(), conversation["id"]),
            )
        return self.conversation(conversation["id"])

    def delete(self, job_id: str, confirm_id: str) -> dict[str, Any]:
        if confirm_id != job_id:
            raise ValueError("确认 ID 与目标会话不一致")
        current = self.get(job_id)
        if not current["archived"] or current["status"] not in TERMINAL_STATUSES:
            raise WebCaseConflictError("仅可删除已归档且已结束的会话")
        with self._connect() as connection:
            connection.execute("DELETE FROM web_cases WHERE id = ?", (job_id,))
        return {"ok": True, "deleted": True, "id": job_id}

    def delete_conversation(self, job_id: str, confirm_id: str) -> dict[str, Any]:
        conversation = self.conversation(job_id)
        root_id = conversation["id"]
        if confirm_id != root_id:
            raise ValueError("确认 ID 与目标会话不一致")
        if any(turn["status"] not in TERMINAL_STATUSES for turn in conversation["turns"]):
            raise WebCaseConflictError("运行中或排队中的会话不能删除")
        with self._connect() as connection:
            connection.execute("DELETE FROM web_cases WHERE root_id = ?", (root_id,))
        return {"ok": True, "deleted": True, "id": root_id}

    def request_cancel_conversation(self, job_id: str) -> dict[str, Any]:
        conversation = self.conversation(job_id)
        for turn in reversed(conversation["turns"]):
            if turn["status"] in ACTIVE_STATUSES or turn["status"] == "waiting":
                self.request_cancel(turn["id"])
        return self.conversation(conversation["id"])

    def archive_for_owner(self, job_id: str, owner: str) -> dict[str, Any]:
        conversation = self.conversation(job_id, owner=owner)
        if any(turn["status"] not in TERMINAL_STATUSES for turn in conversation["turns"]):
            raise WebCaseConflictError("运行中或排队中的会话不能移除")
        with self._connect() as connection:
            connection.execute(
                "UPDATE web_cases SET archived = 1, updated_at = ?, version = version + 1 WHERE root_id = ?",
                (self._now(), conversation["id"]),
            )
        return self.get(conversation["id"], owner=owner)

    def recover_interrupted(self) -> int:
        now = self._now()
        with self._connect() as connection:
            cursor = connection.execute(
                """
                UPDATE web_cases SET status = 'interrupted', phase = '服务重启，任务已中断',
                    error = '任务因服务重启而中断，可重新提交分析', completed_at = ?,
                    updated_at = ?, version = version + 1
                WHERE status IN ('queued','running','cancelling')
                """,
                (now, now),
            )
            connection.execute(
                """
                UPDATE web_cases AS waiting
                SET status = 'interrupted', phase = '前序轮次中断，追问未执行',
                    error = '前序轮次未完成，请重新提交追问', completed_at = ?,
                    updated_at = ?, version = version + 1
                WHERE waiting.status = 'waiting' AND EXISTS (
                    SELECT 1 FROM web_cases AS previous
                    WHERE previous.root_id = waiting.root_id
                      AND previous.turn_number < waiting.turn_number
                      AND previous.status IN ('failed','cancelled','interrupted')
                )
                """,
                (now, now),
            )
        return cursor.rowcount

    def interrupt_waiting(self, root_id: str) -> int:
        now = self._now()
        with self._connect() as connection:
            cursor = connection.execute(
                """
                UPDATE web_cases
                SET status = 'interrupted', phase = '前序轮次失败，追问未执行',
                    error = '前序轮次未完成，请重新提交追问', completed_at = ?,
                    updated_at = ?, version = version + 1
                WHERE root_id = ? AND status = 'waiting'
                """,
                (now, now, root_id),
            )
        return cursor.rowcount

    def waiting_roots(self) -> list[str]:
        with self._connect(read_only=True) as connection:
            rows = connection.execute(
                "SELECT DISTINCT root_id FROM web_cases WHERE status = 'waiting'"
            ).fetchall()
        return [str(row["root_id"]) for row in rows if row["root_id"]]

    def owner_stats(self) -> dict[str, dict[str, Any]]:
        with self._connect(read_only=True) as connection:
            rows = connection.execute(
                """
                SELECT owner,
                       COUNT(DISTINCT root_id) AS submissions,
                       COUNT(*) AS turns,
                       SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS completed,
                       SUM(CASE WHEN status IN ('failed','cancelled','interrupted') THEN 1 ELSE 0 END) AS failed,
                       SUM(CASE WHEN id = root_id AND conclusion_score IS NOT NULL
                                THEN conclusion_score ELSE 0 END) AS score_total,
                       SUM(CASE WHEN id = root_id AND conclusion_score IS NOT NULL
                                THEN 1 ELSE 0 END) AS rated_count,
                        SUM(CASE WHEN status = 'completed'
                                     AND codex_started_at IS NOT NULL
                                     AND codex_completed_at IS NOT NULL
                                     AND julianday(codex_completed_at) >= julianday(codex_started_at)
                                THEN (julianday(codex_completed_at) - julianday(codex_started_at)) * 86400
                                ELSE 0 END) AS duration_total_seconds,
                        SUM(CASE WHEN status = 'completed'
                                     AND codex_started_at IS NOT NULL
                                     AND codex_completed_at IS NOT NULL
                                     AND julianday(codex_completed_at) >= julianday(codex_started_at)
                                THEN 1 ELSE 0 END) AS duration_count,
                       MAX(created_at) AS last_active
                FROM web_cases GROUP BY owner
                """
            ).fetchall()
            latest_rows = connection.execute(
                """
                SELECT owner, user_message, submission_json, created_at FROM (
                    SELECT owner, user_message, submission_json, created_at,
                           ROW_NUMBER() OVER (
                               PARTITION BY owner ORDER BY created_at DESC, turn_number DESC
                           ) AS position
                    FROM web_cases
                ) WHERE position = 1
                """
            ).fetchall()
        stats = {str(row["owner"]): dict(row) for row in rows}
        for row in latest_rows:
            owner = str(row["owner"])
            submission = self._load(row["submission_json"], {})
            stats[owner]["latest_question"] = (
                row["user_message"] or submission.get("anomaly") or None
            )
        return stats

    def reassign_owner(self, alias: str, canonical_owner: str) -> int:
        alias = alias.strip()
        canonical_owner = canonical_owner.strip()
        if not alias or not canonical_owner or alias == canonical_owner:
            return 0
        with self._connect() as connection:
            cursor = connection.execute(
                "UPDATE web_cases SET owner = ? WHERE owner = ?",
                (canonical_owner, alias),
            )
        return cursor.rowcount

    def cancel_requested(self, job_id: str) -> bool:
        with self._connect(read_only=True) as connection:
            row = connection.execute(
                "SELECT cancel_requested FROM web_cases WHERE id = ?", (job_id,)
            ).fetchone()
        return bool(row and row["cancel_requested"])

    def _simple_update(
        self, job_id: str, expression: str, parameters: tuple[Any, ...] = ()
    ) -> dict[str, Any]:
        with self._connect() as connection:
            cursor = connection.execute(
                f"UPDATE web_cases SET {expression}, updated_at = ?, version = version + 1 WHERE id = ?",
                (*parameters, self._now(), job_id),
            )
            if not cursor.rowcount:
                raise LookupError("归因任务不存在")
        return self.get(job_id)

    def _initialize(self) -> None:
        with self._connect() as connection:
            connection.execute("PRAGMA journal_mode = WAL")
            connection.executescript(
                """
                CREATE TABLE IF NOT EXISTS web_cases (
                    id TEXT PRIMARY KEY,
                    owner TEXT NOT NULL,
                    status TEXT NOT NULL,
                    phase TEXT NOT NULL,
                    progress INTEGER NOT NULL,
                    version INTEGER NOT NULL DEFAULT 1,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL,
                    completed_at TEXT,
                    codex_started_at TEXT,
                    codex_completed_at TEXT,
                    model TEXT NOT NULL,
                    reasoning_effort TEXT NOT NULL DEFAULT 'high',
                    submission_json TEXT NOT NULL,
                    result_json TEXT,
                    error TEXT,
                    archived INTEGER NOT NULL DEFAULT 0,
                    cancel_requested INTEGER NOT NULL DEFAULT 0,
                    idempotency_key TEXT NOT NULL,
                    root_id TEXT,
                    parent_id TEXT,
                    turn_number INTEGER NOT NULL DEFAULT 1,
                    user_message TEXT,
                    codex_thread_id TEXT,
                    conclusion_score INTEGER,
                    conclusion_rated_at TEXT,
                    conclusion_feedback TEXT,
                    UNIQUE(owner, idempotency_key)
                );
                CREATE TABLE IF NOT EXISTS web_case_phases (
                    sequence INTEGER PRIMARY KEY AUTOINCREMENT,
                    job_id TEXT NOT NULL REFERENCES web_cases(id) ON DELETE CASCADE,
                    label TEXT NOT NULL,
                    occurred_at TEXT NOT NULL
                );
                CREATE INDEX IF NOT EXISTS idx_web_cases_owner_created
                    ON web_cases(owner, created_at DESC);
                CREATE INDEX IF NOT EXISTS idx_web_cases_status ON web_cases(status);
                CREATE INDEX IF NOT EXISTS idx_web_phases_job ON web_case_phases(job_id, sequence);
                CREATE TABLE IF NOT EXISTS web_case_events (
                    sequence INTEGER PRIMARY KEY AUTOINCREMENT,
                    job_id TEXT NOT NULL REFERENCES web_cases(id) ON DELETE CASCADE,
                    occurred_at TEXT NOT NULL,
                    event_type TEXT NOT NULL,
                    item_type TEXT,
                    payload_json TEXT NOT NULL,
                    redaction_count INTEGER NOT NULL DEFAULT 0,
                    redaction_version INTEGER NOT NULL DEFAULT 1,
                    truncated INTEGER NOT NULL DEFAULT 0,
                    original_bytes INTEGER NOT NULL DEFAULT 0,
                    stored_bytes INTEGER NOT NULL DEFAULT 0
                );
                CREATE INDEX IF NOT EXISTS idx_web_events_job ON web_case_events(job_id, sequence);
                """
            )
            columns = {
                row[1] for row in connection.execute("PRAGMA table_info(web_cases)").fetchall()
            }
            additions = {
                "root_id": "TEXT",
                "parent_id": "TEXT",
                "turn_number": "INTEGER NOT NULL DEFAULT 1",
                "user_message": "TEXT",
                "reasoning_effort": "TEXT NOT NULL DEFAULT 'high'",
                "codex_thread_id": "TEXT",
                "conclusion_score": "INTEGER",
                "conclusion_rated_at": "TEXT",
                "conclusion_feedback": "TEXT",
                "codex_started_at": "TEXT",
                "codex_completed_at": "TEXT",
            }
            for name, declaration in additions.items():
                if name not in columns:
                    connection.execute(f"ALTER TABLE web_cases ADD COLUMN {name} {declaration}")
            connection.execute("UPDATE web_cases SET root_id = id WHERE root_id IS NULL")
            connection.execute(
                "CREATE UNIQUE INDEX IF NOT EXISTS idx_web_turn_unique ON web_cases(root_id, turn_number)"
            )
            connection.execute(
                "CREATE UNIQUE INDEX IF NOT EXISTS idx_web_codex_thread_unique "
                "ON web_cases(codex_thread_id) WHERE codex_thread_id IS NOT NULL"
            )
            connection.execute(
                """
                UPDATE web_cases
                SET codex_started_at = COALESCE(
                        codex_started_at,
                        (SELECT MIN(occurred_at) FROM web_case_events
                         WHERE web_case_events.job_id = web_cases.id)
                    ),
                    codex_completed_at = COALESCE(
                        codex_completed_at,
                        CASE WHEN status IN ('completed','failed','cancelled','interrupted')
                             THEN (SELECT MAX(occurred_at) FROM web_case_events
                                   WHERE web_case_events.job_id = web_cases.id)
                        END
                    )
                WHERE codex_started_at IS NULL OR codex_completed_at IS NULL
                """
            )
        try:
            self.path.chmod(0o600)
        except OSError:
            pass

    def _connect(self, *, read_only: bool = False) -> sqlite3.Connection:
        if read_only:
            connection = sqlite3.connect(
                f"file:{self.path}?mode=ro", uri=True, timeout=10
            )
        else:
            connection = sqlite3.connect(self.path, timeout=10)
            connection.execute("PRAGMA foreign_keys = ON")
            connection.execute("PRAGMA synchronous = NORMAL")
        connection.execute("PRAGMA busy_timeout = 10000")
        connection.row_factory = sqlite3.Row
        return connection

    @classmethod
    def _row_view(cls, row: sqlite3.Row, *, detail: bool) -> dict[str, Any]:
        item = {
            "id": row["id"],
            "owner": row["owner"],
            "status": row["status"],
            "phase": row["phase"],
            "progress": row["progress"],
            "version": row["version"],
            "created_at": row["created_at"],
            "updated_at": row["updated_at"],
            "completed_at": row["completed_at"],
            "codex_started_at": row["codex_started_at"],
            "codex_completed_at": row["codex_completed_at"],
            "model": row["model"],
            "reasoning_effort": row["reasoning_effort"],
            "submission": cls._load(row["submission_json"], {}),
            "error": row["error"],
            "archived": bool(row["archived"]),
            "cancel_requested": bool(row["cancel_requested"]),
            "root_id": row["root_id"] or row["id"],
            "parent_id": row["parent_id"],
            "turn_number": row["turn_number"],
            "user_message": row["user_message"],
            "conclusion_score": row["conclusion_score"],
            "conclusion_rated_at": row["conclusion_rated_at"],
            "conclusion_feedback": row["conclusion_feedback"],
        }
        if "turn_count" in row.keys():
            item["turn_count"] = row["turn_count"]
            item["conversation_status"] = row["conversation_status"]
            item["conversation_phase"] = row["conversation_phase"]
            item["conversation_progress"] = row["conversation_progress"]
            item["conversation_updated_at"] = row["conversation_updated_at"]
            duration = row["conversation_duration_seconds"]
            item["conversation_duration_seconds"] = (
                max(0, round(float(duration))) if duration is not None else None
            )
        item["duration_seconds"] = cls._duration_seconds(
            row["codex_started_at"], row["codex_completed_at"], row["status"]
        )
        if detail:
            item["result"] = cls._load(row["result_json"], None)
        return item

    @staticmethod
    def _duration_seconds(started_at: str | None, completed_at: str | None, status: str) -> int | None:
        if not started_at:
            return None
        if not completed_at and status not in ACTIVE_STATUSES:
            return None
        try:
            started = datetime.fromisoformat(started_at.replace("Z", "+00:00"))
            completed = (
                datetime.fromisoformat(completed_at.replace("Z", "+00:00"))
                if completed_at else datetime.now(timezone.utc)
            )
        except (TypeError, ValueError):
            return None
        return max(0, round((completed - started).total_seconds()))

    @staticmethod
    def _dump(value: Any) -> str:
        return json.dumps(value, ensure_ascii=False, separators=(",", ":"))

    @staticmethod
    def _load(value: str | None, default: Any) -> Any:
        if not value:
            return default
        try:
            return json.loads(value)
        except json.JSONDecodeError:
            return default

    @staticmethod
    def _now() -> str:
        return datetime.now(timezone.utc).isoformat()
