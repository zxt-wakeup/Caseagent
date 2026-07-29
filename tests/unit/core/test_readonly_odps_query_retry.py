from __future__ import annotations

import pytest

import caseagent.attribution.readonly_query as query


class FakeReader:
    def __init__(self, rows):
        self._rows = rows

    def __enter__(self):
        return iter(self._rows)

    def __exit__(self, exc_type, exc, traceback):
        return False


class FakeInstance:
    def __init__(self, instance_id, *, rows=(), reader_error=None, wait_error=None):
        self.id = instance_id
        self._rows = rows
        self._reader_error = reader_error
        self._wait_error = wait_error

    def wait_for_success(self):
        if self._wait_error is not None:
            raise self._wait_error

    def open_reader(self, *, reopen):
        assert reopen is True
        if self._reader_error is not None:
            raise self._reader_error
        return FakeReader(self._rows)


def test_build_odps_applies_configured_timeout(monkeypatch):
    import odps

    created = {}

    def fake_odps(access_id, secret, project, *, endpoint):
        created.update(
            access_id=access_id,
            secret=secret,
            project=project,
            endpoint=endpoint,
        )
        return object()

    monkeypatch.setattr(odps, "ODPS", fake_odps)
    monkeypatch.setattr(odps.options, "connect_timeout", odps.options.connect_timeout)
    monkeypatch.setattr(odps.options, "read_timeout", odps.options.read_timeout)

    query.build_odps(
        {
            "ODPS_ACCESS_ID": "access",
            "ODPS_SECRET_ACCESS_KEY": "secret",
            "project": "project",
            "endpoint": "endpoint",
            "timeout_sec": "37",
        }
    )

    assert odps.options.connect_timeout == 37
    assert odps.options.read_timeout == 37
    assert created == {
        "access_id": "access",
        "secret": "secret",
        "project": "project",
        "endpoint": "endpoint",
    }


def test_query_deadline_stops_remote_instance(monkeypatch):
    from odps import errors as odps_errors

    class TimedOutInstance:
        id = "instance-timeout"

        def __init__(self):
            self.stopped = False
            self.received_timeout = None

        def wait_for_success(self, *, timeout):
            self.received_timeout = timeout
            raise odps_errors.WaitTimeoutError("deadline")

        def stop(self):
            self.stopped = True

    instance = TimedOutInstance()

    class FakeClient:
        def run_sql(self, statement, *, unique_identifier_id):
            return instance

    monkeypatch.setattr(query, "build_odps", lambda config: FakeClient())

    with pytest.raises(query.QueryExecutionTimeout, match="instance-timeout"):
        query.execute_query_with_retries(
            "SELECT 1 LIMIT 1",
            {},
            reader_limit=1,
            retries=0,
            query_timeout_sec=1,
        )

    assert instance.stopped is True
    assert 0 < instance.received_timeout <= 1


def test_reader_connection_reset_reuses_instance_with_fresh_client(monkeypatch):
    first_instance = FakeInstance(
        "instance-1",
        reader_error=ConnectionResetError("connection reset by peer"),
    )
    resumed_instance = FakeInstance("instance-1", rows=[(1,)])
    client_count = 0
    run_calls = []
    get_calls = []

    class FakeClient:
        def __init__(self, number):
            self.number = number

        def run_sql(self, statement, *, unique_identifier_id):
            run_calls.append((statement, unique_identifier_id))
            return first_instance

        def get_instance(self, instance_id):
            get_calls.append(instance_id)
            return resumed_instance

    def fake_build_odps(config):
        nonlocal client_count
        client_count += 1
        return FakeClient(client_count)

    delays = []
    monkeypatch.setattr(query, "build_odps", fake_build_odps)

    rows = query.execute_query_with_retries(
        "SELECT 1 LIMIT 1",
        {},
        reader_limit=1,
        sleep_func=delays.append,
    )

    assert rows == [{"col_1": 1}]
    assert client_count == 2
    assert len(run_calls) == 1
    assert get_calls == ["instance-1"]
    assert delays == [1.0]


def test_submission_connection_reset_retries_three_times_with_same_id(monkeypatch):
    client_count = 0
    submission_ids = []

    class FakeClient:
        def run_sql(self, statement, *, unique_identifier_id):
            submission_ids.append(unique_identifier_id)
            if len(submission_ids) <= 3:
                raise ConnectionResetError("connection reset by server")
            return FakeInstance("instance-2", rows=[("ok",)])

    def fake_build_odps(config):
        nonlocal client_count
        client_count += 1
        return FakeClient()

    delays = []
    monkeypatch.setattr(query, "build_odps", fake_build_odps)

    rows = query.execute_query_with_retries(
        "SELECT 1 LIMIT 1",
        {},
        reader_limit=1,
        retries=3,
        retry_base_delay=1,
        sleep_func=delays.append,
    )

    assert rows == [{"col_1": "ok"}]
    assert client_count == 4
    assert len(set(submission_ids)) == 1
    assert delays == [1, 2, 4]


def test_non_network_error_is_not_retried(monkeypatch):
    class SqlError(RuntimeError):
        pass

    class FakeClient:
        def run_sql(self, statement, *, unique_identifier_id):
            return FakeInstance("instance-3", wait_error=SqlError("invalid SQL"))

    build_count = 0

    def fake_build_odps(config):
        nonlocal build_count
        build_count += 1
        return FakeClient()

    delays = []
    monkeypatch.setattr(query, "build_odps", fake_build_odps)

    with pytest.raises(SqlError, match="invalid SQL"):
        query.execute_query_with_retries(
            "SELECT bad LIMIT 1",
            {},
            reader_limit=1,
            sleep_func=delays.append,
        )

    assert build_count == 1
    assert delays == []


@pytest.mark.parametrize(
    ("extra_args", "expected_reader_limit"),
    [
        ([], 20),
        (["--max-rows", "500"], 500),
        (["--max-rows", "5001"], 5001),
    ],
)
def test_explicit_max_rows_can_override_config_default(
    monkeypatch, extra_args, expected_reader_limit
):
    observed = {}
    monkeypatch.setattr(
        query,
        "parse_simple_yaml",
        lambda _path: {"default_max_rows": "20"},
    )

    def fake_execute(statement, config, *, reader_limit, **kwargs):
        observed["reader_limit"] = reader_limit
        return []

    monkeypatch.setattr(query, "execute_query_with_retries", fake_execute)
    args = query.build_parser().parse_args(
        [
            "--sql",
            "SELECT material_code FROM example WHERE ds = '20260629' LIMIT 500",
            *extra_args,
        ]
    )

    assert query.run_query(args) == 0
    assert observed["reader_limit"] == expected_reader_limit
