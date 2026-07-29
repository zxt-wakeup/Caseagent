from caseagent_host.casework.raw_events import MAX_STRING_BYTES, redact_codex_event


def test_raw_event_redacts_credentials_but_preserves_operational_content():
    result = redact_codex_event(
        {
            "type": "item.completed",
            "item": {
                "type": "command_execution",
                "command": "python query.py --sql 'select * from inventory' OPENAI_API_KEY=sk-proj-private",
                "aggregated_output": "rows=12 path=/workspace/output.json",
                "headers": {"Authorization": "Bearer private-token", "X-Trace": "trace-1"},
            },
            "usage": {"input_tokens": 100, "secret": "must-not-survive"},
        }
    )

    text = str(result["payload"])
    assert "select * from inventory" in text
    assert "/workspace/output.json" in text
    assert "trace-1" in text
    assert "private-token" not in text
    assert "must-not-survive" not in text
    assert "sk-proj-private" not in text
    assert result["redaction_count"] >= 3


def test_raw_event_marks_long_strings_as_truncated():
    result = redact_codex_event(
        {"type": "item.completed", "item": {"type": "command_execution", "aggregated_output": "x" * (MAX_STRING_BYTES + 100)}}
    )

    assert result["truncated"] is True
    assert "TRUNCATED" in str(result["payload"])
    assert result["stored_bytes"] < result["original_bytes"]
