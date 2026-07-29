import sqlite3

from caseagent_host.casework.submission_history import SubmissionHistory
from caseagent_host.casework.models import CaseSubmission, SessionIdentity


def identity(user="u1"):
    return SessionIdentity(
        app_id="app", tenant_key="tenant", chat_id="chat",
        thread_id="thread", operator_open_id=user,
    )


def submission():
    return CaseSubmission(
        occurred_on="2026-07-13", store="001", material="M1",
        anomaly="库存异常", trace_target="可用库存",
    )


def test_submission_history_survives_new_store_instance(tmp_path):
    path = tmp_path / "history.sqlite3"
    SubmissionHistory(path).record("job-1", identity(), submission())

    rows = SubmissionHistory(path).list_for(identity())

    assert len(rows) == 1
    assert rows[0]["job_id"] == "job-1"
    assert rows[0]["occurred_on"] == "2026-07-13"
    assert rows[0]["trace_target"] == "可用库存"


def test_submission_history_is_isolated_by_full_session_key(tmp_path):
    history = SubmissionHistory(tmp_path / "history.sqlite3")
    history.record("job-1", identity("u1"), submission())

    assert history.list_for(identity("u2")) == []


def test_submission_history_schema_contains_identity_and_form_fields(tmp_path):
    history = SubmissionHistory(tmp_path / "history.sqlite3")
    history.record("job-1", identity(), submission())

    with sqlite3.connect(history.path) as connection:
        row = connection.execute("SELECT * FROM submissions").fetchone()

    assert row[0] == "job-1"
    assert row[3:8] == ("app", "tenant", "chat", "thread", "u1")
    assert row[8:13] == ("2026-07-13", "001", "M1", "库存异常", "可用库存")


def test_failed_submission_survives_new_store_instance(tmp_path):
    path = tmp_path / "history.sqlite3"
    history = SubmissionHistory(path)
    attempt_id = history.record_failure(
        status="validation_failed",
        failure_reason="表单内容无效",
        form={"occurred_on": "bad-date", "store": "001", "material": "M1"},
        app_id="app",
        tenant_key="tenant",
        chat_id="chat",
        operator_open_id="u1",
    )

    rows = SubmissionHistory(path).list_failures()

    assert rows == [
        {
            "attempt_id": attempt_id,
            "attempted_at": rows[0]["attempted_at"],
            "app_id": "app",
            "tenant_key": "tenant",
            "chat_id": "chat",
            "operator_open_id": "u1",
            "occurred_on": "bad-date",
            "store": "001",
            "material": "M1",
            "anomaly": None,
            "trace_target": None,
            "status": "validation_failed",
            "failure_reason": "表单内容无效",
        }
    ]


def test_submission_lifecycle_and_result_are_persisted(tmp_path):
    history = SubmissionHistory(tmp_path / "history.sqlite3")
    history.record("job-1", identity(), submission())

    assert history.update_status(
        "job-1",
        status="completed",
        phase="归因完成",
        progress=100,
        result={"status": "confirmed", "case_summary": "摘要"},
    )

    with sqlite3.connect(history.path) as connection:
        row = connection.execute(
            "SELECT status, phase, progress, updated_at, result_json FROM submissions"
        ).fetchone()
    assert row[:3] == ("completed", "归因完成", 100)
    assert row[3]
    assert '"status":"confirmed"' in row[4]

    events = history.list_events("job-1")
    assert [event["event_type"] for event in events] == [
        "submission.accepted",
        "job.updated",
    ]
    assert events[0]["status"] == "accepted"
    assert events[0]["progress"] == 5
    assert events[1]["status"] == "completed"
    assert events[1]["progress"] == 100


def test_submission_events_are_append_only_and_ordered(tmp_path):
    path = tmp_path / "history.sqlite3"
    history = SubmissionHistory(path)
    history.record("job-1", identity(), submission())
    history.update_status(
        "job-1", status="running", phase="正在查询对象数据", progress=40,
        event_type="codex.phase",
    )
    history.update_status(
        "job-1", status="completed", phase="归因完成", progress=100,
        result={"status": "confirmed"}, event_type="codex.completed",
    )

    events = SubmissionHistory(path).list_events("job-1")

    assert [event["event_type"] for event in events] == [
        "submission.accepted", "codex.phase", "codex.completed",
    ]
    assert [event["event_id"] for event in events] == sorted(
        event["event_id"] for event in events
    )
    assert [event["progress"] for event in events] == [5, 40, 100]


def test_unknown_job_does_not_create_attribution_event(tmp_path):
    history = SubmissionHistory(tmp_path / "history.sqlite3")

    assert history.update_status(
        "missing", status="failed", event_type="codex.failed"
    ) is False
    assert history.list_events("missing") == []


def test_codex_execution_timestamps_are_persisted_separately(tmp_path):
    history = SubmissionHistory(tmp_path / "history.sqlite3")
    history.record("job-1", identity(), submission())

    assert history.mark_codex_started("job-1", "2026-07-15T10:04:00+00:00")
    assert history.update_status(
        "job-1",
        status="completed",
        codex_completed_at="2026-07-15T10:05:30+00:00",
    )

    with sqlite3.connect(history.path) as connection:
        timing = connection.execute(
            "SELECT codex_started_at, codex_completed_at FROM submissions"
        ).fetchone()
    assert timing == (
        "2026-07-15T10:04:00+00:00",
        "2026-07-15T10:05:30+00:00",
    )


def test_codex_raw_events_round_trip_in_sequence(tmp_path):
    history = SubmissionHistory(tmp_path / "history.sqlite3")
    history.record("job-1", identity(), submission())
    events = [
        (
            "2026-07-15T10:00:00+00:00",
            {
                "payload": {"type": "thread.started", "thread_id": "thread-1"},
                "redaction_count": 0,
                "redaction_version": 1,
                "truncated": False,
                "original_bytes": 50,
                "stored_bytes": 50,
            },
        ),
        (
            "2026-07-15T10:00:01+00:00",
            {
                "payload": {"type": "item.started", "item": {"type": "command_execution", "command": "query"}},
                "redaction_count": 1,
                "redaction_version": 1,
                "truncated": True,
                "original_bytes": 100,
                "stored_bytes": 80,
            },
        ),
    ]

    assert history.append_codex_events("job-1", events) == 2
    stored = history.list_codex_events("job-1")

    assert [item["sequence"] for item in stored] == [1, 2]
    assert stored[1]["item_type"] == "command_execution"
    assert stored[1]["payload"]["item"]["command"] == "query"
    assert stored[1]["redaction_count"] == 1
    assert stored[1]["truncated"] is True


def test_existing_submission_database_is_migrated_without_data_loss(tmp_path):
    path = tmp_path / "history.sqlite3"
    with sqlite3.connect(path) as connection:
        connection.execute(
            """
            CREATE TABLE submissions (
                job_id TEXT PRIMARY KEY, submitted_at TEXT NOT NULL,
                session_key TEXT NOT NULL, app_id TEXT NOT NULL,
                tenant_key TEXT NOT NULL, chat_id TEXT NOT NULL,
                thread_id TEXT NOT NULL, operator_open_id TEXT NOT NULL,
                occurred_on TEXT NOT NULL, store TEXT NOT NULL,
                material TEXT NOT NULL, anomaly TEXT NOT NULL,
                trace_target TEXT
            )
            """
        )
        connection.execute(
            "INSERT INTO submissions VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
            (
                "old-job", "2026-07-14T00:00:00+00:00", "key", "app", "tenant",
                "chat", "thread", "u1", "2026-07-13", "001", "M1", "异常", None,
            ),
        )

    history = SubmissionHistory(path)

    with sqlite3.connect(history.path) as connection:
        row = connection.execute(
            "SELECT job_id, status FROM submissions WHERE job_id = 'old-job'"
        ).fetchone()
        events = connection.execute("SELECT * FROM submission_events").fetchall()
    assert row == ("old-job", "recorded")
    assert events == []
