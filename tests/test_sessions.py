from concurrent.futures import ThreadPoolExecutor
from threading import Barrier, Event, Thread

import pytest

from caseagent_host.casework.models import CaseSubmission, SessionIdentity
from caseagent_host.casework.sessions import ReserveResult, SessionRegistry


def identity(user: str, chat: str = "chat") -> SessionIdentity:
    return SessionIdentity(
        app_id="app",
        tenant_key="tenant",
        chat_id=chat,
        thread_id="<root>",
        operator_open_id=user,
    )


def submission() -> CaseSubmission:
    return CaseSubmission(
        occurred_on="2026-07-13",
        store="001",
        material="M1",
        anomaly="库存异常",
    )


def test_same_session_is_rejected_without_queueing():
    registry = SessionRegistry(global_limit=4)
    first, job = registry.reserve(identity("u1"), submission(), "hermes-1")
    second, duplicate = registry.reserve(identity("u1"), submission(), "hermes-1")

    assert first is ReserveResult.STARTED
    assert job is not None
    assert second is ReserveResult.SESSION_BUSY
    assert duplicate is None


def test_duplicate_active_hermes_session_is_rejected_without_overwrite_or_capacity_leak():
    registry = SessionRegistry(global_limit=2)
    first_result, first_job = registry.reserve(identity("u1"), submission(), "shared-hermes")
    duplicate_result, duplicate_job = registry.reserve(
        identity("u2"), submission(), "shared-hermes"
    )

    assert first_result is ReserveResult.STARTED
    assert first_job is not None
    assert duplicate_result is ReserveResult.SESSION_BUSY
    assert duplicate_job is None
    assert registry.require_by_hermes_session("shared-hermes") is first_job
    assert registry.reserve(identity("u3"), submission(), "hermes-3")[0] is ReserveResult.STARTED


def test_empty_hermes_session_id_is_rejected():
    registry = SessionRegistry(global_limit=1)

    with pytest.raises(ValueError, match="Hermes 会话 ID 不能为空"):
        registry.reserve(identity("u1"), submission(), "")


def test_four_sessions_run_and_fifth_is_rejected():
    registry = SessionRegistry(global_limit=4)
    for index in range(4):
        result, _ = registry.reserve(identity(f"u{index}"), submission(), f"h{index}")
        assert result is ReserveResult.STARTED

    result, job = registry.reserve(identity("u5"), submission(), "h5")

    assert result is ReserveResult.CAPACITY_BUSY
    assert job is None


def test_finish_releases_capacity_exactly_once():
    registry = SessionRegistry(global_limit=1)
    _, job = registry.reserve(identity("u1"), submission(), "h1")
    assert job is not None

    assert registry.finish(job.job_id) is True
    assert registry.finish(job.job_id) is False
    assert registry.reserve(identity("u2"), submission(), "h2")[0] is ReserveResult.STARTED


def test_finish_removes_job_index_and_preserves_completion_semantics():
    registry = SessionRegistry(global_limit=1)
    _, job = registry.reserve(identity("u1"), submission(), "h1")
    assert job is not None

    assert registry.finish(job.job_id) is True
    assert job.job_id not in registry._by_job
    assert job.finished is True
    assert registry.finish(job.job_id) is False
    assert registry.reserve(identity("u2"), submission(), "h2")[0] is ReserveResult.STARTED


def test_stop_requires_the_same_owner_and_session():
    registry = SessionRegistry(global_limit=4)
    _, job = registry.reserve(identity("u1"), submission(), "h1")
    assert job is not None

    assert registry.request_stop(identity("u2")) is False
    assert registry.request_stop(identity("u1")) is True
    assert job.stop_requested is True


def test_status_and_hermes_lookup_only_return_active_job():
    registry = SessionRegistry(global_limit=1)
    owner = identity("u1")
    _, job = registry.reserve(owner, submission(), "h1")
    assert job is not None

    assert registry.status(owner) is job
    assert registry.require_by_hermes_session("h1") is job
    assert registry.finish(job.job_id) is True
    assert registry.status(owner) is None
    with pytest.raises(PermissionError, match="有效的 CaseAgent 任务上下文"):
        registry.require_by_hermes_session("h1")


def test_global_limit_must_be_positive():
    with pytest.raises(ValueError, match="global_limit must be positive"):
        SessionRegistry(global_limit=0)


def test_concurrent_reservations_of_same_session_start_exactly_one_job():
    contender_count = 16
    registry = SessionRegistry(global_limit=contender_count)
    gate = Barrier(contender_count)

    def reserve(index: int):
        gate.wait()
        return registry.reserve(identity("shared"), submission(), f"h{index}")

    with ThreadPoolExecutor(max_workers=contender_count) as executor:
        outcomes = list(executor.map(reserve, range(contender_count)))

    results = [result for result, _ in outcomes]
    assert results.count(ReserveResult.STARTED) == 1
    assert results.count(ReserveResult.SESSION_BUSY) == contender_count - 1
    assert sum(job is not None for _, job in outcomes) == 1


def test_concurrent_reservations_cannot_exceed_global_capacity():
    contender_count = 16
    global_limit = 4
    registry = SessionRegistry(global_limit=global_limit)
    gate = Barrier(contender_count)

    def reserve(index: int):
        gate.wait()
        return registry.reserve(identity(f"u{index}"), submission(), f"h{index}")

    with ThreadPoolExecutor(max_workers=contender_count) as executor:
        outcomes = list(executor.map(reserve, range(contender_count)))

    results = [result for result, _ in outcomes]
    assert results.count(ReserveResult.STARTED) == global_limit
    assert results.count(ReserveResult.CAPACITY_BUSY) == contender_count - global_limit
    assert ReserveResult.SESSION_BUSY not in results


def test_interrupt_runs_outside_registry_lock_without_deadlock():
    registry = SessionRegistry(global_limit=1)
    owner = identity("u1")
    _, job = registry.reserve(owner, submission(), "h1")
    assert job is not None
    callback_finished = Event()

    def interrupt() -> None:
        lookup_finished = Event()

        def look_up_status() -> None:
            assert registry.status(owner) is job
            lookup_finished.set()

        lookup_thread = Thread(target=look_up_status)
        lookup_thread.start()
        assert lookup_finished.wait(timeout=1), "interrupt callback ran while registry lock was held"
        lookup_thread.join(timeout=1)
        callback_finished.set()

    job.interrupt = interrupt
    stop_thread = Thread(target=registry.request_stop, args=(owner,))
    stop_thread.start()
    stop_thread.join(timeout=2)

    assert not stop_thread.is_alive(), "request_stop deadlocked"
    assert callback_finished.is_set()
