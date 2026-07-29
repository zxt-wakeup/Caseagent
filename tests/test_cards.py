import json
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier, Thread

import pytest

import caseagent_plugin.nonces as nonces_module
from caseagent_host.casework.cards import (
    build_answer_card,
    build_busy_card,
    build_case_form_card,
    build_manual_review_card,
    build_manual_review_started_card,
    build_manual_review_status_card,
    build_progress_card,
    build_status_card,
    build_submitted_case_card,
)
from caseagent_host.casework.models import (
    AttributionResult,
    CaseSubmission,
    SessionIdentity,
)
from caseagent_plugin.nonces import NonceError, NonceStore
from caseagent_host.casework.sessions import JobContext


def identity(**changes: str) -> SessionIdentity:
    values = {
        "app_id": "app",
        "tenant_key": "tenant",
        "chat_id": "chat",
        "thread_id": "<root>",
        "operator_open_id": "user",
    }
    values.update(changes)
    return SessionIdentity(**values)


def result() -> AttributionResult:
    return AttributionResult(
        reasons="原因：库存流水尚未全部同步。\n证据：目标表缺少最新批次。"
    )


def tagged_objects(value, tag):
    if isinstance(value, dict):
        if value.get("tag") == tag:
            yield value
        for child in value.values():
            yield from tagged_objects(child, tag)
    elif isinstance(value, list):
        for child in value:
            yield from tagged_objects(child, tag)


def test_form_contains_four_required_fields_and_submit_nonce():
    card = build_case_form_card("nonce-1")

    assert card["schema"] == "2.0"
    assert card["config"] == {"wide_screen_mode": True}
    form = next(
        element for element in card["body"]["elements"] if element["tag"] == "form"
    )
    controls = list(tagged_objects(form, "input")) + list(
        tagged_objects(form, "date_picker")
    )
    fields = {element["name"]: element for element in controls}
    assert set(fields) == {
        "occurred_on", "store", "material", "anomaly", "trace_target"
    }
    assert all(
        fields[name]["required"] is True
        for name in {"occurred_on", "store", "material", "anomaly"}
    )
    assert fields["trace_target"]["required"] is False
    assert {name: field["placeholder"]["content"] for name, field in fields.items()} == {
        "occurred_on": "请选择发生日期",
        "store": "名称或编码",
        "material": "名称或编码",
        "anomaly": "Case 内容（必填）",
        "trace_target": "例如：可用量、在途量",
    }
    assert fields["occurred_on"]["tag"] == "date_picker"
    assert fields["store"]["tag"] == "input"
    assert fields["material"]["tag"] == "input"
    assert fields["anomaly"]["tag"] == "input"
    assert fields["anomaly"]["input_type"] == "multiline_text"
    assert fields["anomaly"]["rows"] == 4
    assert fields["anomaly"]["width"] == "fill"
    assert fields["anomaly"] in form["elements"]
    rows = [element for element in form["elements"] if element["tag"] == "column_set"]
    assert len(rows) == 2
    assert [
        [control["name"] for column in row["columns"] for control in column["elements"] if "name" in control]
        for row in rows
    ] == [["occurred_on", "trace_target"], ["store", "material"]]

    submit = next(element for element in form["elements"] if element["tag"] == "button")
    assert submit["action_type"] == "form_submit"
    assert submit["name"] == "submit_case"
    assert submit["text"]["content"] == "归因分析"
    assert submit["value"] == {"caseagent_action": "submit", "nonce": "nonce-1"}

    rendered = json.dumps(card, ensure_ascii=False)
    assert "首席排查官 · Case 提交" in rendered
    assert "首席排查官机器人" in rendered
    assert "Case 发生日期 · 必填" in rendered
    assert "Case 发生时间" not in rendered
    assert "填写 Case 信息" not in rendered
    assert rendered.count('"tag": "hr"') == 1
    assert not any(f"**{index}." in rendered for index in range(1, 6))


@pytest.mark.parametrize(
    ("field", "replacement"),
    [
        ("operator_open_id", "other-user"),
        ("chat_id", "other-chat"),
        ("tenant_key", "other-tenant"),
    ],
)
def test_nonce_rejects_a_different_user_chat_or_tenant(field, replacement):
    store = NonceStore(ttl_seconds=900)
    nonce = store.issue(identity())

    with pytest.raises(NonceError, match="无权"):
        store.consume(nonce, identity(**{field: replacement}))


def test_identity_mismatch_does_not_invalidate_the_legitimate_nonce():
    store = NonceStore(ttl_seconds=900)
    owner = identity()
    nonce = store.issue(owner)

    with pytest.raises(NonceError, match="无权"):
        store.consume(nonce, identity(operator_open_id="attacker"))

    assert store.consume(nonce, owner).identity == owner


def test_nonce_is_single_use():
    store = NonceStore(ttl_seconds=900)
    owner = identity()
    nonce = store.issue(owner)

    assert store.consume(nonce, owner).identity == owner
    with pytest.raises(NonceError, match="失效|已提交"):
        store.consume(nonce, owner)


def test_expired_nonce_is_rejected(monkeypatch):
    times = iter((100.0, 1001.0))
    monkeypatch.setattr(nonces_module, "monotonic", lambda: next(times))
    store = NonceStore(ttl_seconds=900)
    nonce = store.issue(identity())

    with pytest.raises(NonceError, match="过期"):
        store.consume(nonce, identity())


def test_wrong_identity_cannot_inspect_or_delete_an_expired_nonce(monkeypatch):
    now = [100.0]
    monkeypatch.setattr(nonces_module, "monotonic", lambda: now[0])
    store = NonceStore(ttl_seconds=10)
    owner = identity()
    nonce = store.issue(owner)
    now[0] = 111.0

    with pytest.raises(NonceError, match="无权"):
        store.consume(nonce, identity(operator_open_id="attacker"))
    with pytest.raises(NonceError, match="过期"):
        store.consume(nonce, owner)
    with pytest.raises(NonceError, match="失效|已提交"):
        store.consume(nonce, owner)


def test_nonce_expires_at_the_ttl_boundary(monkeypatch):
    now = [100.0]
    monkeypatch.setattr(nonces_module, "monotonic", lambda: now[0])
    store = NonceStore(ttl_seconds=10)
    nonce = store.issue(identity())
    now[0] = 110.0

    with pytest.raises(NonceError, match="过期"):
        store.consume(nonce, identity())


def test_consume_reads_time_while_holding_the_store_lock(monkeypatch):
    store = NonceStore(ttl_seconds=900)
    owner = identity()
    nonce = store.issue(owner)
    competing_thread_acquired_lock = []

    def observed_monotonic() -> float:
        def try_lock() -> None:
            acquired = store._lock.acquire(blocking=False)
            competing_thread_acquired_lock.append(acquired)
            if acquired:
                store._lock.release()

        contender = Thread(target=try_lock)
        contender.start()
        contender.join(timeout=1)
        return 100.0

    monkeypatch.setattr(nonces_module, "monotonic", observed_monotonic)

    assert store.consume(nonce, owner).identity == owner
    assert competing_thread_acquired_lock == [False]


def test_issue_sweeps_all_expired_records_before_adding_a_new_one(monkeypatch):
    now = [100.0]
    monkeypatch.setattr(nonces_module, "monotonic", lambda: now[0])
    store = NonceStore(ttl_seconds=10, max_records=2)
    first = store.issue(identity(operator_open_id="first"))
    second = store.issue(identity(operator_open_id="second"))
    now[0] = 110.0

    current = store.issue(identity(operator_open_id="current"))

    assert current not in {first, second}
    assert set(store._records) == {current}


def test_issue_rejects_growth_beyond_the_active_record_limit(monkeypatch):
    monkeypatch.setattr(nonces_module, "monotonic", lambda: 100.0)
    store = NonceStore(ttl_seconds=10, max_records=2)
    first = store.issue(identity(operator_open_id="first"))
    second = store.issue(identity(operator_open_id="second"))

    with pytest.raises(NonceError, match="上限|稍后"):
        store.issue(identity(operator_open_id="third"))

    assert set(store._records) == {first, second}


def test_concurrent_consumers_can_succeed_only_once():
    contender_count = 16
    owner = identity()
    store = NonceStore(ttl_seconds=900)
    nonce = store.issue(owner)
    gate = Barrier(contender_count)

    def consume_once(_: int) -> bool:
        gate.wait()
        try:
            store.consume(nonce, owner)
        except NonceError:
            return False
        return True

    with ThreadPoolExecutor(max_workers=contender_count) as executor:
        outcomes = list(executor.map(consume_once, range(contender_count)))

    assert outcomes.count(True) == 1
    assert outcomes.count(False) == contender_count - 1


def test_status_card_does_not_expose_submission_or_internal_secrets():
    marker = "USER_INPUT_SECRET_7f931"
    job = JobContext(
        job_id=f"job-{marker}",
        identity=identity(operator_open_id=f"user-{marker}"),
        submission=CaseSubmission(
            occurred_on="2026-07-13",
            store=f"store-{marker}",
            material=f"material-{marker}",
            anomaly=f"anomaly-{marker}",
        ),
        hermes_session_id=f"hermes-{marker}",
    )

    rendered = json.dumps(build_status_card(job), ensure_ascii=False)

    assert marker not in rendered
    assert "正在执行" in rendered


def test_busy_and_empty_status_cards_use_chinese_prompts():
    busy = json.dumps(build_busy_card("当前任务正在执行，请稍候。"), ensure_ascii=False)
    idle = json.dumps(build_status_card(None), ensure_ascii=False)

    assert "任务繁忙" in busy
    assert "当前任务正在执行，请稍候。" in busy
    assert "当前没有正在执行的任务" in idle


def test_busy_dynamic_message_is_plain_text_and_never_markdown():
    injection = 'SECRET_BUSY **加粗** <at user_id="attacker">用户</at> [链接](https://evil)'
    card = build_busy_card(injection)

    markdown = [element["content"] for element in tagged_objects(card, "markdown")]
    plain = [
        element["text"]["content"]
        for element in tagged_objects(card, "div")
        if element.get("text", {}).get("tag") == "plain_text"
    ]

    assert all(injection not in content for content in markdown)
    assert plain == [injection]


def test_progress_card_uses_schema_v2_for_in_place_form_updates():
    card = build_progress_card(
        {
            "percent": 20,
            "phase": "正在加载 CaseAgent 入口与路由技能",
            "event_count": 1,
            "started_at": 0,
        }
    )
    assert card["schema"] == "2.0"
    assert card["body"]["elements"]


def test_submitted_case_card_preserves_values_and_removes_submit_button():
    submission = CaseSubmission(
        occurred_on="2026-07-13",
        store="北京八十八店",
        material="1000538",
        anomaly="可用日异常",
        trace_target="可用日",
    )
    card = build_submitted_case_card(submission)
    rendered = json.dumps(card, ensure_ascii=False)

    assert card["schema"] == "2.0"
    assert "Case 已提交" in rendered
    assert "北京八十八店" in rendered
    assert "1000538" in rendered
    assert "可用日异常" in rendered
    assert list(tagged_objects(card, "button")) == []


@pytest.mark.parametrize("invalid", ["任意模型文本", {"status": "confirmed"}])
def test_answer_card_only_accepts_attribution_result(invalid):
    with pytest.raises(TypeError, match="归因结果"):
        build_answer_card(invalid)


def test_answer_card_renders_free_text_reasons():
    card = build_answer_card(result())
    rendered = json.dumps(card, ensure_ascii=False)

    assert card["schema"] == "2.0"
    assert card["body"]["elements"]
    assert "归因原因" in rendered
    assert "库存流水尚未全部同步" in rendered
    assert "目标表缺少最新批次" in rendered


def test_answer_card_uses_schema_v2_direct_button():
    card = build_answer_card(result(), job_id="job-1")
    buttons = list(tagged_objects(card, "button"))
    assert len(buttons) == 1
    assert buttons[0]["value"] == {
        "caseagent_action": "start_manual_review",
        "job_id": "job-1",
    }
    assert list(tagged_objects(card, "action")) == []


def test_answer_card_links_to_manual_review_form_by_job_id():
    card = build_answer_card(result(), job_id="job-1")
    rendered = json.dumps(card, ensure_ascii=False)

    assert "CaseAgent 初步归因结果" in rendered
    assert "发起人工排查" in rendered
    assert '"caseagent_action": "start_manual_review"' in rendered
    assert '"job_id": "job-1"' in rendered


def test_manual_review_card_submits_required_approval_fields():
    card = build_manual_review_card(
        job_id="job-1",
        case_text="原始 Case",
        ai_answer="归因结论",
    )
    rendered = json.dumps(card, ensure_ascii=False)

    assert card["schema"] == "2.0"
    assert "问题类型" in rendered
    assert "是否历史同类问题" in rendered
    assert "Case 处理人" in rendered
    assert "原始 Case" in rendered
    assert "归因结论" in rendered
    assert '"caseagent_action": "submit_manual_review"' in rendered


def test_manual_review_success_cards_are_schema_v2_without_buttons():
    started = build_manual_review_started_card(result())
    created = build_manual_review_status_card(
        success=True, instance_code="approval-1"
    )

    assert started["schema"] == "2.0"
    assert created["schema"] == "2.0"
    assert "人工排查审批已发起" in json.dumps(started, ensure_ascii=False)
    assert "库存流水尚未全部同步" in json.dumps(started, ensure_ascii=False)
    assert "人工排查审批已创建" in json.dumps(created, ensure_ascii=False)
    assert list(tagged_objects(started, "button")) == []
    assert list(tagged_objects(created, "button")) == []


def test_answer_dynamic_fields_are_plain_text_and_never_markdown():
    injection = 'SECRET_RESULT **加粗** <at user_id="attacker">用户</at> [链接](https://evil)'
    unsafe_result = AttributionResult(reasons=injection)

    card = build_answer_card(unsafe_result)
    markdown = [element["content"] for element in tagged_objects(card, "markdown")]
    plain = [
        element["text"]["content"]
        for element in tagged_objects(card, "div")
        if element.get("text", {}).get("tag") == "plain_text"
    ]

    assert all("SECRET_RESULT" not in content for content in markdown)
    assert all("<at" not in content for content in markdown)
    assert all("https://evil" not in content for content in markdown)
    assert plain == [injection]
