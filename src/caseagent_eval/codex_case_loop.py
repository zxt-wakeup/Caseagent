from __future__ import annotations

import argparse
import asyncio
import copy
import csv
import datetime as dt
import difflib
import getpass
import hashlib
import http.server
import importlib.util
import json
import math
import os
import platform
import re
import secrets
import shutil
import socketserver
import statistics
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import urllib.error
import urllib.request
import unicodedata
import zipfile
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any
from xml.sax.saxutils import escape as xml_escape

try:  # pragma: no cover - Windows uses the exclusive-file fallback below
    import fcntl
except ImportError:  # pragma: no cover
    fcntl = None  # type: ignore[assignment]


REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_ANSWER_SCHEMA = REPO_ROOT / "contracts" / "caseagent" / "case_attribution_result.schema.json"
LEGACY_EVIDENCE_MECHANISM_REGISTRY = (
    REPO_ROOT
    / "src"
    / "caseagent"
    / "attribution"
    / "resources"
    / "evidence_mechanisms.json"
)
DEFAULT_EVALUATION_SCHEMA = REPO_ROOT / "contracts" / "caseagent" / "case_evaluation_result.schema.json"
DEFAULT_IMPROVEMENT_SCHEMA = REPO_ROOT / "contracts" / "caseagent" / "case_improvement_result.schema.json"
DEFAULT_RUBRIC_SCHEMA = REPO_ROOT / "contracts" / "caseagent" / "case_loop_rubric.schema.json"
DEFAULT_AB_JUDGE_SCHEMA = REPO_ROOT / "contracts" / "caseagent" / "case_ab_judge_result.schema.json"
DEFAULT_FAILURE_MECHANISMS_PATH = REPO_ROOT / "config" / "failure_mechanisms.yaml"
DEFAULT_RESULTS_ROOT = REPO_ROOT / ".local" / "eval" / "results"
DEFAULT_DOCKER_WORKSPACE_ROOT = REPO_ROOT / ".local" / "eval" / "docker_workspaces"
DEFAULT_LOOP_LOCK_ROOT = REPO_ROOT / ".local" / "eval" / "case_loop_locks"
DEFAULT_DOCKER_IMAGE = "caseagent-case-loop:local"
DEFAULT_DOCKER_BASE_IMAGE = "python:3.12-slim"
DEFAULT_DOCKERFILE = REPO_ROOT / "deploy" / "caseagent" / "case-loop" / "Dockerfile"
DEFAULT_CODEX_NPM_REGISTRY = "https://registry.npmjs.org"
CODEX_NPM_PACKAGE_PATH = "%40openai%2Fcodex"
CODEX_NPM_METADATA_TIMEOUT_SECONDS = 30
DOCKER_INSTALL_URL = "https://docs.docker.com/desktop/setup/install/mac-install/"
DOCKER_WINDOWS_INSTALL_URL = "https://docs.docker.com/desktop/setup/install/windows-install/"
DOCKER_LINUX_INSTALL_URL = "https://docs.docker.com/desktop/setup/install/linux/"
DOCKER_MAC_DOWNLOAD_URLS = {
    "arm64": "https://desktop.docker.com/mac/main/arm64/Docker.dmg",
    "amd64": "https://desktop.docker.com/mac/main/amd64/Docker.dmg",
}
DOCKER_WINDOWS_DOWNLOAD_URLS = {
    "arm64": "https://desktop.docker.com/win/main/arm64/Docker%20Desktop%20Installer.exe",
    "amd64": "https://desktop.docker.com/win/main/amd64/Docker%20Desktop%20Installer.exe",
}
DEFAULT_DOCKER_START_TIMEOUT_SECONDS = 5 * 60
CONTAINER_REPO_ROOT = Path("/workspace/repo")
CONTAINER_ARTIFACT_ROOT = Path("/workspace/artifacts")
CONTAINER_CODEX_HOME = Path("/codex-home")
DEFAULT_ANSWER_MODEL = "gpt-5.6-sol"
DEFAULT_ANSWER_REASONING_EFFORT = "high"
DEFAULT_EVALUATION_MODEL = "gpt-5.6-sol"
DEFAULT_EVALUATION_REASONING_EFFORT = "high"
DEFAULT_IMPROVEMENT_MODEL = "gpt-5.6-sol"
DEFAULT_IMPROVEMENT_REASONING_EFFORT = "high"
DEFAULT_CODEX_SERVICE_TIER = "fast"
DEFAULT_CODEX_TIMEOUT_SECONDS = 20 * 60
# Long-running Codex workers and Docker builds only need a coarse liveness
# signal. Keep the terminal readable during full benchmark runs.
CODEX_PROGRESS_HEARTBEAT_SECONDS = 5 * 60.0
CODEX_PROGRESS_STREAM_CHUNK_BYTES = 64 * 1024
CODEX_PROGRESS_MAX_EVENT_LINE_BYTES = 2 * 1024 * 1024
CODEX_PROCESS_STOP_GRACE_SECONDS = 5.0
CODEX_STREAM_DRAIN_GRACE_SECONDS = 5.0
DOCKER_FORCE_REMOVE_TIMEOUT_SECONDS = 5.0
DEFAULT_REGRESSION_EVERY = 1
DEFAULT_REGRESSION_LIMIT = 3
DEFAULT_PROBE_EVERY_CASES = 10
DEFAULT_PROBE_LIMIT = 10
DEFAULT_MAX_IMPROVEMENT_ROUNDS = 2
DEFAULT_LOW_SCORE_THRESHOLD = 0.6
DEFAULT_ISOLATION = "docker"
DEFAULT_CLUSTER_MIN_CASES = 3
DEFAULT_CLUSTER_MIN_CROSS_TAG_CASES = 2
DEFAULT_CLUSTER_REPRESENTATIVE_LIMIT = 3
DEFAULT_CLUSTER_MIN_REPRESENTATIVE_CASES = 2
DEFAULT_CLUSTER_HOLDOUT_LIMIT = 2
DEFAULT_CLUSTER_MIN_HOLDOUT_CASES = 1
MIN_AB_REPEATS = 1
DEFAULT_AB_REPEATS = 1
DEFAULT_AB_EFFICIENCY_MAX_RATIO = 0.9
DEFAULT_AB_HOLDOUT_MAX_REGRESSION_RATIO = 1.05
DEFAULT_AB_QUALITY_SCORE_MIN_DELTA = 0.03
DEFAULT_MAX_EFFICIENCY_REFINEMENT_ROUNDS = 0
DEFAULT_CASE_CONCURRENCY = 4
MAX_CASE_CONCURRENCY = 4
GENERIC_PROPOSED_FAILURE_MECHANISM = "proposed_new_failure_mechanism"
PROPOSED_CLUSTER_PREFIX = "proposed:"
AB_CORE_EVIDENCE_SLOTS = (
    "user_counterfactual_parsed",
    "actual_result_checked",
    "expected_value_checked",
    "source_fact_checked",
    "first_abnormal_layer_identified",
    "code_mechanism_verified",
    "hypothesis_consistency_checked",
    "review_gate_passed",
)
TURN_GAIN_SCORES = {
    "positive_gain": 2,
    "neutral_gain": 0,
    "wasted_gain": -1,
    "negative_gain": -2,
}
CODEX_AUTH_ENV_VARS = ("OPENAI_API_KEY", "OPENAI_BASE_URL", "OPENAI_ORG_ID", "OPENAI_PROJECT")
CODEX_HOME_COPY_FILES = (
    "auth.json",
    "config.toml",
    "installation_id",
    "models_cache.json",
    ".codex-global-state.json",
)

ALLOWED_IMPROVEMENT_PATHS = (
    "skills/case-attribution/SKILL.md",
    "src/caseagent/attribution/case_workflow.py",
    "src/caseagent/attribution/readonly_query.py",
    "src/caseagent/attribution/fifo_coverage.py",
    "src/caseagent/attribution/resources/query_catalog.json",
)
ALLOWED_IMPROVEMENT_DIR_PATTERNS = (
    ("skills/case-attribution/references/", ".md"),
    ("src/caseagent/attribution/resources/", ".json"),
    ("src/caseagent/attribution/resources/sql/", ".sql"),
    ("tests/", ".py"),
    ("tests/fixtures/", ".json"),
)
CODEX_RUN_ARTIFACT_STEMS = (
    "answer",
    "evaluation",
    "improve",
    "replay_answer",
    "replay_evaluation",
    "probe_answer",
    "intervention",
    "canary_answer",
    "canary_evaluation",
)
CODEX_RUN_ARTIFACT_SUFFIXES = (".events.jsonl", ".stderr.log", ".final.json")
DOCKER_WORKSPACE_EXCLUDE_DIRS = {
    ".git",
    ".venv",
    ".uv-cache",
    ".pytest_cache",
    "__pycache__",
    ".local",
    "config",
    "tmp",
}
DOCKER_WORKSPACE_EXCLUDE_FILE_PATTERNS = (
    re.compile(r".*_answers\.csv$"),
    re.compile(r".*\.pyc$"),
    re.compile(r"\.DS_Store$"),
)
DOCKER_WORKSPACE_PATHS = (
    "AGENTS.md",
    "README.md",
    "SOUL.md",
    "pyproject.toml",
    "uv.lock",
    ".python-version",
    "src/caseagent_eval",
    "contracts",
    "skills",
    "src",
    "scripts",
    "knowledge",
    "tests",
    "benchmarks",
)
DOCKER_WORKSPACE_DIFF_ROOTS = DOCKER_WORKSPACE_PATHS
DOCKER_GENERATED_WORKSPACE_FILES = {
    "src/caseagent/attribution/readonly_query.py",
}
DOCKER_A_ROLES = {"a_answer", "a_replay", "a_probe"}
DOCKER_B_ROLES = {"b_rubric", "b_evaluation", "b_improve", "b_ab_judge"}
DOCKER_QUERY_ROLES = {"a_answer", "a_replay", "a_probe"}
CODEX_ROLE_PROGRESS_LABELS = {
    "a_answer": "答案",
    "a_replay": "重放答案",
    "a_probe": "探针答案",
    "b_rubric": "评分规则",
    "b_evaluation": "评估",
    "b_improve": "优化",
    "b_ab_judge": "A/B 裁决",
}
PREPARED_DOCKER_IMAGES: set[tuple[str, str, bool]] = set()
PROGRESS_OUTPUT_AVAILABLE = True
STRUCTURED_OUTPUT_UNSUPPORTED_KEYWORDS = frozenset(
    {
        "oneOf",
        "allOf",
        "not",
        "dependentRequired",
        "dependentSchemas",
        "if",
        "then",
        "else",
    }
)
STRUCTURED_OUTPUT_SUPPORTED_TYPES = frozenset(
    {"string", "number", "boolean", "integer", "object", "array", "null"}
)
STRUCTURED_OUTPUT_MAX_OBJECT_PROPERTIES = 5000
STRUCTURED_OUTPUT_MAX_NESTING_DEPTH = 10
STRUCTURED_OUTPUT_MAX_ENUM_VALUES = 1000
STRUCTURED_OUTPUT_MAX_SCHEMA_STRING_LENGTH = 120_000
STRUCTURED_OUTPUT_LARGE_ENUM_THRESHOLD = 250
STRUCTURED_OUTPUT_MAX_LARGE_ENUM_STRING_LENGTH = 15_000
MAX_EVIDENCE_LEDGER_BYTES = 2 * 1024 * 1024
MAX_EVIDENCE_QUERY_BYTES = 10 * 1024 * 1024
SHALLOW_ROOT_OBSERVATION_RE = re.compile(
    r"(为空|空值|为\s*0|等于\s*0|状态异常|被过滤|未进入|没进入|"
    r"未产出|没产出|映射失败|任务延迟|预测缺失|缺行|无记录)",
    re.I,
)
SHALLOW_ROOT_VALUE_RE = re.compile(
    r"^\s*(?:|0+(?:\.0+)?|空|空值|null|none|nil|missing|缺失|无|无记录)\s*$",
    re.I,
)


class OutputSchemaCompatibilityError(ValueError):
    """Raised before Codex starts when an output schema is not API-compatible."""


def schema_location(parts: tuple[str | int, ...]) -> str:
    location = "$"
    for part in parts:
        if isinstance(part, int):
            location += f"[{part}]"
        else:
            location += f".{part}"
    return location


def validate_structured_output_schema(
    schema: Any,
    *,
    schema_name: str = "<schema>",
) -> None:
    """Validate the strict Structured Outputs subset used by ``codex exec``.

    This intentionally checks the API contract locally so a bad shared schema
    cannot fan out into one failed request per benchmark case.
    """

    violations: list[str] = []
    object_property_count = 0
    max_object_depth = 0
    enum_value_count = 0
    schema_string_length = 0

    if not isinstance(schema, dict):
        raise OutputSchemaCompatibilityError(
            f"输出 Schema 不兼容（{schema_name}）：根节点必须是 JSON object。"
        )
    if schema.get("type") != "object":
        violations.append("$: 根节点 type 必须是 object")
    if "anyOf" in schema:
        violations.append("$: 根节点不能使用 anyOf")

    def visit(node: Any, path: tuple[str | int, ...], object_depth: int) -> None:
        nonlocal object_property_count
        nonlocal max_object_depth
        nonlocal enum_value_count
        nonlocal schema_string_length

        if not isinstance(node, dict):
            violations.append(f"{schema_location(path)}: Schema 节点必须是 object")
            return

        location = schema_location(path)
        for keyword in sorted(STRUCTURED_OUTPUT_UNSUPPORTED_KEYWORDS):
            if keyword in node:
                violations.append(f"{location}: 不支持关键字 {keyword}")

        raw_type = node.get("type")
        if raw_type is not None:
            types = raw_type if isinstance(raw_type, list) else [raw_type]
            if not types or any(not isinstance(item, str) for item in types):
                violations.append(f"{location}: type 必须是字符串或非空字符串数组")
            else:
                unsupported_types = sorted(
                    set(types) - STRUCTURED_OUTPUT_SUPPORTED_TYPES
                )
                if unsupported_types:
                    violations.append(
                        f"{location}: 不支持 type {', '.join(unsupported_types)}"
                    )

        enum_values = node.get("enum")
        if isinstance(enum_values, list):
            enum_value_count += len(enum_values)
            enum_string_length = sum(
                len(item) for item in enum_values if isinstance(item, str)
            )
            schema_string_length += enum_string_length
            if (
                len(enum_values) > STRUCTURED_OUTPUT_LARGE_ENUM_THRESHOLD
                and enum_string_length
                > STRUCTURED_OUTPUT_MAX_LARGE_ENUM_STRING_LENGTH
            ):
                violations.append(
                    f"{location}: 超过 250 项的单个 enum 字符总长不能超过 "
                    f"{STRUCTURED_OUTPUT_MAX_LARGE_ENUM_STRING_LENGTH}"
                )
        const_value = node.get("const")
        if isinstance(const_value, str):
            schema_string_length += len(const_value)

        node_is_object = raw_type == "object" or (
            isinstance(raw_type, list) and "object" in raw_type
        )
        current_object_depth = object_depth + 1 if node_is_object else object_depth
        max_object_depth = max(max_object_depth, current_object_depth)

        if node_is_object:
            properties = node.get("properties")
            if not isinstance(properties, dict):
                violations.append(f"{location}: object 必须声明 properties")
                properties = {}
            if node.get("additionalProperties") is not False:
                violations.append(
                    f"{location}: object 必须设置 additionalProperties=false"
                )
            required = node.get("required")
            if not isinstance(required, list) or any(
                not isinstance(item, str) for item in required
            ):
                violations.append(f"{location}: object 必须声明 required 字符串数组")
                required_names: set[str] = set()
            else:
                required_names = set(required)
                if len(required_names) != len(required):
                    violations.append(f"{location}: required 不能包含重复字段")
            property_names = set(properties)
            missing_required = sorted(property_names - required_names)
            unknown_required = sorted(required_names - property_names)
            if missing_required:
                violations.append(
                    f"{location}: required 缺少 properties 字段 "
                    + ", ".join(missing_required)
                )
            if unknown_required:
                violations.append(
                    f"{location}: required 包含未定义字段 "
                    + ", ".join(unknown_required)
                )
            object_property_count += len(properties)
            schema_string_length += sum(len(name) for name in properties)
            for name, child in properties.items():
                visit(child, path + ("properties", name), current_object_depth)

        if raw_type == "array" or (
            isinstance(raw_type, list) and "array" in raw_type
        ):
            if "items" not in node:
                violations.append(f"{location}: array 必须声明 items")
            else:
                visit(node["items"], path + ("items",), current_object_depth)

        any_of = node.get("anyOf")
        if any_of is not None:
            if not isinstance(any_of, list) or not any_of:
                violations.append(f"{location}: anyOf 必须是非空数组")
            else:
                for index, child in enumerate(any_of):
                    visit(child, path + ("anyOf", index), current_object_depth)

        for definitions_key in ("$defs", "definitions"):
            definitions = node.get(definitions_key)
            if definitions is None:
                continue
            if not isinstance(definitions, dict):
                violations.append(f"{location}.{definitions_key}: 必须是 object")
                continue
            schema_string_length += sum(len(name) for name in definitions)
            for name, child in definitions.items():
                visit(
                    child,
                    path + (definitions_key, name),
                    current_object_depth,
                )

    visit(schema, (), 0)
    if object_property_count > STRUCTURED_OUTPUT_MAX_OBJECT_PROPERTIES:
        violations.append(
            f"$: object properties 总数 {object_property_count} 超过 "
            f"{STRUCTURED_OUTPUT_MAX_OBJECT_PROPERTIES}"
        )
    if max_object_depth > STRUCTURED_OUTPUT_MAX_NESTING_DEPTH:
        violations.append(
            f"$: object 嵌套深度 {max_object_depth} 超过 "
            f"{STRUCTURED_OUTPUT_MAX_NESTING_DEPTH}"
        )
    if enum_value_count > STRUCTURED_OUTPUT_MAX_ENUM_VALUES:
        violations.append(
            f"$: enum 值总数 {enum_value_count} 超过 "
            f"{STRUCTURED_OUTPUT_MAX_ENUM_VALUES}"
        )
    if schema_string_length > STRUCTURED_OUTPUT_MAX_SCHEMA_STRING_LENGTH:
        violations.append(
            f"$: Schema 关键字符串总长 {schema_string_length} 超过 "
            f"{STRUCTURED_OUTPUT_MAX_SCHEMA_STRING_LENGTH}"
        )
    if violations:
        details = "\n".join(f"- {item}" for item in violations)
        raise OutputSchemaCompatibilityError(
            f"输出 Schema 不兼容（{schema_name}），已在启动 Codex 前阻断：\n{details}"
        )


def load_and_validate_output_schema(path: Path) -> dict[str, Any]:
    try:
        schema = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise OutputSchemaCompatibilityError(
            f"无法读取输出 Schema {path}: {type(exc).__name__}: {exc}"
        ) from exc
    validate_structured_output_schema(schema, schema_name=str(path))
    return schema


def validate_default_output_schemas() -> None:
    for path in (
        DEFAULT_ANSWER_SCHEMA,
        DEFAULT_EVALUATION_SCHEMA,
        DEFAULT_IMPROVEMENT_SCHEMA,
        DEFAULT_RUBRIC_SCHEMA,
        DEFAULT_AB_JUDGE_SCHEMA,
    ):
        load_and_validate_output_schema(path)


SYSTEMIC_CODEX_FAILURE_PATTERNS = (
    ("invalid_json_schema", "服务端拒绝输出 Schema"),
    ("out of credits", "Codex workspace 额度不足"),
    ("executable file not found in $path", "运行环境缺少 Codex CLI"),
    ("docker: error response from daemon", "Docker 运行环境故障"),
    ("authentication_error", "Codex 认证失败"),
    ("invalid api key", "OpenAI API Key 无效"),
    ("model_not_found", "配置的模型不可用"),
    ("fast mode is not available", "当前模型或账号不支持 Codex Fast mode"),
    ("fast mode is unavailable", "当前模型或账号不支持 Codex Fast mode"),
    ("unsupported service tier", "当前模型或账号不支持 Codex Fast mode"),
    ("service tier is not supported", "当前模型或账号不支持 Codex Fast mode"),
    ("requires a newer version of codex", "容器内 Codex CLI 版本过旧"),
    ("please upgrade to the latest app or cli", "容器内 Codex CLI 版本过旧"),
)


def systemic_codex_failure_reason(run: CodexRun) -> str:
    """Return a batch-fatal reason for shared infrastructure failures only."""

    if run.returncode == 0:
        return ""
    error_parts: list[str] = []
    for path_value in (run.events_path, run.stderr_path):
        try:
            error_parts.append(Path(path_value).read_text(encoding="utf-8", errors="replace"))
        except OSError:
            continue
    error_text = "\n".join(error_parts).lower()
    for pattern, reason in SYSTEMIC_CODEX_FAILURE_PATTERNS:
        if pattern in error_text:
            return reason
    return ""


def raise_for_systemic_codex_failure(run: CodexRun) -> None:
    reason = systemic_codex_failure_reason(run)
    if not reason:
        return
    raise SystemExit(
        f"{reason}，已在首个失败 worker 后停止整批运行，避免重复失败。\n"
        f"events: {run.events_path}\n"
        f"stderr: {run.stderr_path}"
    )


@dataclass(frozen=True)
class BenchmarkCase:
    case_id: str
    case_prompt: str
    gold_answer: str
    must_include: tuple[str, ...] = ()
    expected_files: tuple[str, ...] = ()
    tags: tuple[str, ...] = ()


@dataclass(frozen=True)
class ProbeCase:
    case_id: str
    case_prompt: str
    tags: tuple[str, ...] = ()


@dataclass(frozen=True)
class CaseRecord:
    row_number: int
    case: BenchmarkCase


@dataclass(frozen=True)
class ProbeCaseRecord:
    row_number: int
    case: ProbeCase


@dataclass(frozen=True)
class CodexRun:
    command: tuple[str, ...]
    returncode: int
    final_text: str
    events_path: str
    stderr_path: str
    final_path: str
    elapsed_seconds: float | None = None
    role: str = ""
    isolation: str = "process"
    docker_image: str | None = None
    container_workspace: str | None = None


@dataclass(frozen=True)
class RunnerConfig:
    isolation: str = "process"
    docker_image: str = DEFAULT_DOCKER_IMAGE
    docker_base_image: str = DEFAULT_DOCKER_BASE_IMAGE
    skip_docker_build: bool = False
    codex_home: Path | None = None
    keep_docker_workspaces: bool = False
    docker_workspace_root: Path = DEFAULT_DOCKER_WORKSPACE_ROOT
    query_proxy_url: str | None = None
    query_proxy_token: str | None = None


@dataclass(frozen=True)
class GitSnapshot:
    dirty_files: tuple[str, ...]
    digests: dict[str, str | None]


@dataclass(frozen=True)
class ImprovementChangeAudit:
    reported_changed_files: tuple[str, ...]
    actual_changed_files: tuple[str, ...]
    allowed_changed_files: tuple[str, ...]
    forbidden_changed_files: tuple[str, ...]
    unreported_changed_files: tuple[str, ...]
    reported_missing_files: tuple[str, ...]
    git_dirty_files_after: tuple[str, ...]
    ignored_changed_files: tuple[str, ...] = ()


@dataclass(frozen=True)
class HardcodeAudit:
    passed: bool
    gold_leaks: tuple[str, ...]
    case_specific_leaks: tuple[str, ...]
    checked_terms: tuple[str, ...]


@dataclass(frozen=True)
class AnswerEvaluationCycle:
    answer_run: CodexRun
    answer_payload: dict[str, Any]
    local_eval: dict[str, Any]
    evaluation_run: CodexRun | None
    evaluation_payload: dict[str, Any]
    answer_trace_summary: dict[str, Any] = field(default_factory=dict)


@dataclass(frozen=True)
class CaseRunOutcome:
    passed: bool
    optimized_by_change: bool
    last_run_status: str
    accepted_optimization_delta: int
    initial_evaluation_passed: bool
    improvement_applied: bool
    replay_passed: bool
    restore_plan: RestorePlan | None = None
    optimization_audit_path: str | None = None
    collection_payload: dict[str, Any] = field(default_factory=dict, compare=False)


@dataclass(frozen=True)
class RestorePlan:
    before_snapshot: GitSnapshot
    before_contents: dict[str, bytes | None]
    changed_files: tuple[str, ...]
    audit_path: str


@dataclass(frozen=True)
class RestoreResult:
    restored_files: tuple[str, ...]
    restore_errors: tuple[str, ...]
    git_dirty_files_after_restore: tuple[str, ...]


@dataclass(frozen=True)
class ClusteredInterventionOutcome:
    accepted_count: int
    attempted_count: int
    result_path: str
    case_statuses: dict[str, str] = field(default_factory=dict, compare=False)
    applied_files: tuple[str, ...] = ()


@dataclass(frozen=True)
class RegressionResult:
    passed: bool
    result_path: str


@dataclass(frozen=True)
class ProbeResult:
    succeeded: bool
    result_path: str


class RunDirectoryLock:
    def __init__(self, output_dir: Path, *, label: str = "run") -> None:
        self.path = output_dir / ".run.lock"
        self.label = label
        self.handle: Any | None = None
        self.fallback_active_path = output_dir / ".run.active"
        self.fallback_fd: int | None = None

    def acquire(self) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True)
        if fcntl is None:  # pragma: no cover - Windows fallback
            try:
                self.fallback_fd = os.open(
                    self.fallback_active_path,
                    os.O_CREAT | os.O_EXCL | os.O_WRONLY,
                )
            except FileExistsError as exc:
                raise SystemExit(
                    f"已有进程正在使用同一 {self.label}：{self.path.parent}"
                ) from exc
            os.write(self.fallback_fd, f"pid={os.getpid()}\n".encode("ascii"))
            return
        handle = self.path.open("a+", encoding="utf-8")
        try:
            fcntl.flock(handle.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as exc:
            handle.close()
            raise SystemExit(
                f"已有进程正在使用同一 {self.label}：{self.path.parent}"
            ) from exc
        handle.seek(0)
        handle.truncate()
        handle.write(f"pid={os.getpid()}\n")
        handle.flush()
        self.handle = handle

    def release(self) -> None:
        if self.fallback_fd is not None:  # pragma: no cover - Windows fallback
            os.close(self.fallback_fd)
            self.fallback_fd = None
            self.fallback_active_path.unlink(missing_ok=True)
        if self.handle is None:
            return
        try:
            fcntl.flock(self.handle.fileno(), fcntl.LOCK_UN)
        finally:
            self.handle.close()
            self.handle = None

    def __del__(self) -> None:  # pragma: no cover - interpreter cleanup fallback
        self.release()


def shared_loop_lock(name: str, value: str) -> RunDirectoryLock:
    digest = hashlib.sha256(value.encode("utf-8")).hexdigest()[:24]
    return RunDirectoryLock(
        DEFAULT_LOOP_LOCK_ROOT / f"{safe_id(name)}_{digest}",
        label=name,
    )


DEFAULT_OPTIMIZED_COLUMN = "optimized"
DEFAULT_PASSED_COLUMN = "passed"
DEFAULT_OPTIMIZED_BY_CHANGE_COLUMN = "optimized_by_change"
DEFAULT_MANUAL_OPTIMIZATION_COLUMN = "manual_optimization_required"
DEFAULT_LAST_RUN_STATUS_COLUMN = "last_run_status"
OPTIMIZED_TRUE_VALUES = {"1", "true", "yes", "y", "done", "optimized", "已优化"}
ANSWER_COLUMN_ALIASES = ("gold_answer", "case_answer", "answer", "expected_answer")


def pick(row: dict[str, str], names: tuple[str, ...]) -> str:
    for name in names:
        value = row.get(name)
        if value and value.strip():
            return value.strip()
    return ""


def split_terms(value: str) -> tuple[str, ...]:
    if not value:
        return ()
    return tuple(term.strip() for term in re.split(r"[|;\n]+", value) if term.strip())


def is_optimized_flag(value: str | None) -> bool:
    return bool(value and value.strip().lower() in OPTIMIZED_TRUE_VALUES)


def infer_answers_csv(path: Path | str) -> Path | None:
    path = Path(path)
    candidates = [
        path.with_name(f"{path.stem}_answers{path.suffix}"),
    ]
    if path.stem.endswith("_cases"):
        candidates.append(path.with_name(f"{path.stem[:-6]}_answers{path.suffix}"))
    for candidate in candidates:
        if candidate.exists():
            return candidate
    return None


def load_answer_rows(path: Path | str | None) -> dict[str, dict[str, str]]:
    if path is None:
        return {}
    path = Path(path)
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        answers: dict[str, dict[str, str]] = {}
        for index, row in enumerate(reader, 1):
            case_id = pick(row, ("case_id", "id"))
            if not case_id:
                raise SystemExit(f"答案 CSV 第 {index} 行缺少 case_id/id")
            answers[case_id] = row
        return answers


def resolve_gold_answer(row: dict[str, str], answer_row: dict[str, str] | None) -> str:
    if answer_row:
        return pick(answer_row, ANSWER_COLUMN_ALIASES)
    return pick(row, ANSWER_COLUMN_ALIASES)


def public_case_payload(case: BenchmarkCase | ProbeCase) -> dict[str, Any]:
    return {
        "case_id": case.case_id,
        "case_prompt": case.case_prompt,
        "tags": list(case.tags),
    }


def resolve_codex_bin() -> str:
    explicit = os.environ.get("CODEX_BIN")
    if explicit:
        return os.path.expanduser(explicit)

    bundled_error: Exception | None = None
    try:
        from codex_cli_bin import bundled_codex_path
    except ImportError:
        bundled_error = None
    else:
        try:
            return str(bundled_codex_path())
        except FileNotFoundError as exc:
            bundled_error = exc

    path = shutil.which("codex")
    if path:
        return path

    message = (
        "找不到 Codex CLI。请先执行 `uv sync` 或 `uv add openai-codex`，"
        "或设置 CODEX_BIN 指向 codex 可执行文件。"
    )
    if bundled_error:
        message += f" bundled CLI 异常：{bundled_error}"
    raise SystemExit(message)


def append_codex_model_options(
    command: list[str],
    *,
    model: str | None = None,
    reasoning_effort: str | None = None,
    service_tier: str | None = DEFAULT_CODEX_SERVICE_TIER,
) -> None:
    if model:
        command.extend(["--model", model])
    if reasoning_effort:
        command.extend(["-c", f'model_reasoning_effort="{reasoning_effort}"'])
    if service_tier:
        command.extend(
            [
                "-c",
                f'service_tier="{service_tier}"',
                "-c",
                "features.fast_mode=true",
            ]
        )


def resolve_codex_home_for_docker(codex_home: Path | None, isolation: str) -> Path | None:
    if codex_home is not None:
        return codex_home.expanduser()
    if isolation != "docker":
        return None

    candidates: list[Path] = []
    if os.environ.get("CODEX_HOME"):
        candidates.append(Path(os.environ["CODEX_HOME"]).expanduser())
    candidates.append(Path.home() / ".codex")
    for candidate in candidates:
        if candidate.exists():
            return candidate
    return None


def has_codex_auth_env() -> bool:
    return bool(os.environ.get("OPENAI_API_KEY"))


def ensure_docker_codex_auth(config: RunnerConfig) -> None:
    if config.isolation != "docker":
        return
    if config.codex_home:
        if not config.codex_home.exists():
            raise SystemExit(
                f"Codex 登录目录不存在：{config.codex_home}。"
                "请先在宿主机登录 Codex，或用 --codex-home 指向正确目录。"
            )
        return
    if has_codex_auth_env():
        return
    raise SystemExit(
        "Docker 模式需要把宿主机 Codex 登录态挂进容器。"
        "请先在宿主机登录 Codex，或传入 --codex-home \"$HOME/.codex\"。"
    )


def runner_config_from_args(args: argparse.Namespace) -> RunnerConfig:
    codex_home = resolve_codex_home_for_docker(args.codex_home, args.isolation)
    return RunnerConfig(
        isolation=args.isolation,
        docker_image=args.docker_image,
        docker_base_image=args.docker_base_image,
        skip_docker_build=args.skip_docker_build,
        codex_home=codex_home,
        keep_docker_workspaces=args.keep_docker_workspaces,
        docker_workspace_root=args.docker_workspace_root,
    )


def should_exclude_from_docker_workspace(path: Path) -> bool:
    if path.is_absolute():
        try:
            rel_parts = path.relative_to(REPO_ROOT).parts
        except ValueError:
            rel_parts = path.parts
    else:
        rel_parts = path.parts
    if any(part in DOCKER_WORKSPACE_EXCLUDE_DIRS for part in rel_parts):
        return True
    return any(pattern.fullmatch(path.name) for pattern in DOCKER_WORKSPACE_EXCLUDE_FILE_PATTERNS)


def copy_workspace_tree(src: Path, dst: Path) -> None:
    def ignore(directory: str, names: list[str]) -> set[str]:
        ignored: set[str] = set()
        base = Path(directory)
        for name in names:
            candidate = base / name
            try:
                rel = candidate.resolve().relative_to(REPO_ROOT)
            except ValueError:
                rel = Path(name)
            if candidate.is_dir() and name in DOCKER_WORKSPACE_EXCLUDE_DIRS:
                ignored.add(name)
                continue
            if any(pattern.fullmatch(name) for pattern in DOCKER_WORKSPACE_EXCLUDE_FILE_PATTERNS):
                ignored.add(name)
                continue
            if should_exclude_from_docker_workspace(rel):
                ignored.add(name)
        return ignored

    shutil.copytree(src, dst, ignore=ignore, dirs_exist_ok=True)


def prepare_docker_workspace(
    workspace: Path,
    *,
    role: str,
    case_payload: dict[str, Any] | None = None,
    query_proxy_url: str | None = None,
) -> Path:
    if workspace.exists():
        shutil.rmtree(workspace)
    workspace.mkdir(parents=True)
    for rel_path in DOCKER_WORKSPACE_PATHS:
        source = REPO_ROOT / rel_path
        target = workspace / rel_path
        if not source.exists():
            continue
        if source.is_dir():
            copy_workspace_tree(source, target)
        elif not should_exclude_from_docker_workspace(Path(rel_path)):
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, target)
    if role in DOCKER_A_ROLES:
        # Answer workers receive exactly one public case payload below.  Hiding
        # the complete case catalog prevents them from browsing other cases or
        # any answer file whose name does not match the filename denylist.
        shutil.rmtree(workspace / "benchmarks", ignore_errors=True)
    elif role == "b_improve":
        strip_case_catalog_for_intervention(workspace)
    if case_payload is not None:
        write_json(workspace / "runtime" / "current_case" / "case.json", case_payload)
    if role in DOCKER_QUERY_ROLES and query_proxy_url:
        install_query_proxy_wrapper(workspace)
    return workspace


def strip_case_catalog_for_intervention(workspace: Path) -> None:
    """Hide the benchmark catalog from policy-modification workers.

    The cluster dossier is the modifier's complete and explicit learning input.
    Removing ``benchmarks/`` prevents a worker from discovering holdout prompts by
    browsing the otherwise sanitized workspace.
    """

    shutil.rmtree(workspace / "benchmarks", ignore_errors=True)


def clone_prepared_workspace(source: Path, target: Path) -> Path:
    """Clone one immutable policy snapshot for an isolated candidate."""

    if target.exists():
        shutil.rmtree(target)
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copytree(source, target)
    return target


def resolve_git_commit(value: str, *, repo_root: Path = REPO_ROOT) -> str:
    requested = value.strip() or "HEAD"
    result = subprocess.run(
        ["git", "-c", f"safe.directory={repo_root.resolve()}", "rev-parse", "--verify", f"{requested}^{{commit}}"],
        cwd=repo_root,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if result.returncode != 0:
        raise SystemExit(
            f"无法解析 A/B baseline commit {requested!r}: {result.stderr.strip()}"
        )
    return result.stdout.strip()


def prepare_fixed_baseline_workspace(
    workspace: Path,
    *,
    baseline_commit: str,
    role: str = "a_answer",
    query_proxy_url: str | None = None,
) -> Path:
    """Build an A/B baseline with current harness files and commit-fixed skills.

    Keeping contracts/caseagent and src/caseagent_eval at the current version prevents an older response schema
    from becoming an A/B confound. Only the agent policy surface (``skills/``) is
    restored from the fixed baseline commit.
    """

    resolved_commit = resolve_git_commit(baseline_commit)
    prepare_docker_workspace(
        workspace,
        role=role,
        case_payload=None,
        query_proxy_url=None,
    )
    skills_dir = workspace / "skills"
    if skills_dir.exists():
        shutil.rmtree(skills_dir)
    workspace.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        prefix="case-loop-baseline-",
        suffix=".tar",
        dir=workspace.parent,
        delete=False,
    ) as handle:
        archive_path = Path(handle.name)
    try:
        result = subprocess.run(
            [
                "git",
                "archive",
                "--format=tar",
                "-o",
                str(archive_path),
                resolved_commit,
                "skills",
                "src",
                "pyproject.toml",
            ],
            cwd=REPO_ROOT,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        if result.returncode != 0:
            raise SystemExit(
                "无法创建固定 baseline skill workspace: " + result.stderr.strip()
            )
        with tarfile.open(archive_path, mode="r") as archive:
            archive.extractall(workspace, filter="data")
    finally:
        archive_path.unlink(missing_ok=True)
    if role in DOCKER_QUERY_ROLES and query_proxy_url:
        install_query_proxy_wrapper(workspace)
    return workspace


def install_query_proxy_wrapper(workspace: Path) -> None:
    script_path = workspace / "src" / "caseagent" / "attribution" / "readonly_query.py"
    script_path.parent.mkdir(parents=True, exist_ok=True)
    script_path.write_text(
        r'''#!/usr/bin/env python3
from __future__ import annotations

import argparse
import importlib.util
import json
import os
import sys
import tempfile
import urllib.error
import urllib.request
import uuid
from pathlib import Path


EVIDENCE_LEDGER_IMPL = Path(__file__).with_name("evidence_ledger.py")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Proxy guarded read-only ODPS SQL to the host.")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--sql")
    source.add_argument("--sql-file")
    source.add_argument("--stdin", action="store_true")
    parser.add_argument("--format", choices=("table", "jsonl"), default="table")
    parser.add_argument("--max-rows", type=int)
    parser.add_argument("--retries", type=int, default=3)
    parser.add_argument("--retry-base-delay", type=float, default=1.0)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--display-max-rows", type=int, default=20)
    parser.add_argument("--display-max-cell-chars", type=int, default=240)
    parser.add_argument("--full-output", action="store_true")
    parser.add_argument("--evidence-ledger")
    parser.add_argument("--evidence-slot")
    parser.add_argument("--action-id")
    parser.add_argument("--evidence-output")
    parser.add_argument("--evidence-observation")
    parser.add_argument("--fact-kind", default="unknown")
    parser.add_argument("--changed-object", default="")
    parser.add_argument("--before-value", default="")
    parser.add_argument("--after-value", default="")
    parser.add_argument("--turn-id", type=int)
    return parser


def load_ledger_impl():
    spec = importlib.util.spec_from_file_location("_case_evidence_ledger", EVIDENCE_LEDGER_IMPL)
    if spec is None or spec.loader is None:
        raise RuntimeError("evidence ledger implementation is unavailable")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def read_sql(args: argparse.Namespace) -> str:
    if args.sql is not None:
        return args.sql
    if args.sql_file is not None:
        return Path(args.sql_file).read_text(encoding="utf-8")
    return sys.stdin.read()


def proxy_query(args: argparse.Namespace, sql: str, *, output_format: str) -> dict:
    url = os.environ.get("CASE_LOOP_QUERY_PROXY_URL")
    if not url:
        raise RuntimeError("CASE_LOOP_QUERY_PROXY_URL is not configured")
    token = os.environ.get("CASE_LOOP_QUERY_PROXY_TOKEN")
    if not token:
        raise RuntimeError("CASE_LOOP_QUERY_PROXY_TOKEN is not configured")
    payload = {
        "sql": sql,
        "format": output_format,
        "max_rows": args.max_rows,
        "dry_run": args.dry_run,
    }
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {token}",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=300) as response:
            return json.loads(response.read().decode("utf-8"))
    except urllib.error.URLError as exc:
        raise RuntimeError(f"host proxy unavailable: {exc}") from exc


def parse_jsonl_rows(text: str) -> list[dict]:
    rows = []
    for line in text.splitlines():
        if not line.strip():
            continue
        value = json.loads(line)
        if not isinstance(value, dict):
            raise RuntimeError("query proxy returned a non-object JSONL row")
        rows.append(value)
    return rows


def compact_value(value, max_chars: int):
    if value is None or isinstance(value, (int, float, bool)):
        return value
    text = str(value)
    return value if len(text) <= max_chars else text[: max_chars - 1] + "…"


def emit_rows(
    rows: list[dict],
    output_format: str,
    *,
    max_rows: int | None,
    max_cell_chars: int | None,
) -> None:
    visible = rows if max_rows is None else rows[:max_rows]
    if max_cell_chars is not None:
        visible = [
            {name: compact_value(value, max_cell_chars) for name, value in row.items()}
            for row in visible
        ]
    if output_format == "jsonl":
        for row in visible:
            print(json.dumps(row, ensure_ascii=False, default=str))
        if len(visible) < len(rows):
            print(
                f"Display truncated to {len(visible)} of {len(rows)} rows; full rows are in the evidence artifact.",
                file=sys.stderr,
            )
        return
    if not rows:
        print("(no rows)")
        return
    headers = list(visible[0])
    print("\t".join(headers))
    for row in visible:
        print("\t".join("" if row.get(name) is None else str(row.get(name)) for name in headers))
    if len(visible) < len(rows):
        print(
            f"(display truncated to {len(visible)} of {len(rows)} rows; full rows are in the evidence artifact)"
        )


def write_query_artifact(
    path: Path,
    *,
    sql: str,
    rows: list[dict],
    original_sql: str = "",
    auto_repairs: list[dict] | None = None,
) -> None:
    if path.exists():
        raise RuntimeError(f"evidence output already exists: {path}")
    path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "kind": "readonly_object_query",
        "artifact_id": str(uuid.uuid4()),
        "sql": sql,
        "row_count": len(rows),
        "rows": rows,
    }
    if original_sql and original_sql != sql:
        payload["original_sql"] = original_sql
    if auto_repairs:
        payload["auto_repairs"] = auto_repairs
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    temporary_path = Path(temporary)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(payload, handle, ensure_ascii=False, default=str, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        try:
            os.link(temporary_path, path)
        except FileExistsError as exc:
            raise RuntimeError(f"evidence output already exists: {path}") from exc
    finally:
        temporary_path.unlink(missing_ok=True)


def validate_ledger_request(args: argparse.Namespace, ledger_impl, ledger: dict, registry: dict) -> None:
    ledger_impl.validate_ledger(ledger, registry)
    ledger_impl.refresh_derived(registry, ledger)
    if ledger.get("phase") != "investigation":
        raise RuntimeError("evidence queries require investigation phase")
    slot = ledger_impl.slots_by_id(ledger).get(args.evidence_slot)
    if not slot or slot.get("status") != "open":
        raise RuntimeError(f"evidence slot is not open: {args.evidence_slot}")
    spec = ledger_impl.slot_specs(registry, ledger).get(args.evidence_slot, {})
    if args.action_id not in set(spec.get("allowed_actions", [])):
        raise RuntimeError(f"action is not allowed for slot: {args.action_id}")
    if args.action_id not in set(ledger_impl.active_open_actions(registry, ledger)):
        raise RuntimeError(f"action is outside allowed_next_actions: {args.action_id}")
    if "object_query" not in set(spec.get("allowed_evidence_kinds", [])):
        raise RuntimeError(f"slot does not accept object_query: {args.evidence_slot}")
    if not str(args.evidence_observation or "").strip():
        raise RuntimeError("evidence observation is required")
    if args.fact_kind not in set(registry.get("root_fact_kinds", [])):
        raise RuntimeError(f"unknown fact kind: {args.fact_kind}")
    if args.evidence_slot == "root_trigger_fact":
        if not args.changed_object.strip() or not args.before_value.strip() or not args.after_value.strip():
            raise RuntimeError("root trigger requires changed_object/before_value/after_value")
        if args.before_value.strip() == args.after_value.strip():
            raise RuntimeError("root trigger before_value equals after_value")
        if ledger_impl.root_fact_is_shallow(
            registry,
            args.fact_kind,
            args.evidence_observation,
            args.changed_object,
            args.before_value,
            args.after_value,
        ):
            raise RuntimeError("shallow fact cannot fill root_trigger_fact")
    if Path(args.evidence_output).exists():
        raise RuntimeError(f"evidence output already exists: {args.evidence_output}")


def record_query(
    args: argparse.Namespace,
    *,
    sql: str,
    rows: list[dict],
) -> None:
    ledger_impl = load_ledger_impl()
    ledger_path = Path(args.evidence_ledger)
    evidence_output = Path(args.evidence_output)
    with ledger_impl.ledger_lock(ledger_path):
        ledger = ledger_impl.read_ledger(ledger_path)
        registry = ledger_impl.load_registry()
        validate_ledger_request(args, ledger_impl, ledger, registry)
        result = proxy_query(args, sql, output_format="jsonl")
        if int(result.get("returncode", 1)) != 0:
            sys.stdout.write(str(result.get("stdout", "")))
            sys.stderr.write(str(result.get("stderr", "")))
            raise RuntimeError("host query failed")
        rows.extend(parse_jsonl_rows(str(result.get("stdout", ""))))
        metadata = result.get("metadata") if isinstance(result.get("metadata"), dict) else {}
        effective_sql = str(metadata.get("effective_sql") or sql)
        original_sql = str(metadata.get("original_sql") or sql)
        auto_repairs = metadata.get("auto_repairs")
        if not isinstance(auto_repairs, list):
            auto_repairs = []
        artifact_created = False
        try:
            write_query_artifact(
                evidence_output,
                sql=" ".join(effective_sql.rstrip(";\n").split()),
                rows=rows,
                original_sql=" ".join(original_sql.rstrip(";\n").split()),
                auto_repairs=auto_repairs,
            )
            artifact_created = True
            record_args = argparse.Namespace(
                slot=args.evidence_slot,
                status="confirmed",
                action_id=args.action_id,
                evidence_kind="object_query",
                fact_kind=args.fact_kind,
                artifact_ref=str(evidence_output),
                observation=args.evidence_observation,
                changed_object=args.changed_object,
                before_value=args.before_value,
                after_value=args.after_value,
                turn_id=args.turn_id,
                failure_boundary="",
            )
            ledger_impl.record_slot(record_args, ledger, registry)
            ledger_impl.refresh_derived(registry, ledger)
            ledger_impl.validate_ledger(ledger, registry)
            ledger_impl.atomic_write_json(ledger_path, ledger)
        except BaseException:
            if artifact_created:
                evidence_output.unlink(missing_ok=True)
            raise


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    evidence_options = (
        args.evidence_ledger,
        args.evidence_slot,
        args.action_id,
        args.evidence_output,
        args.evidence_observation,
    )
    if any(evidence_options) and not all(evidence_options):
        parser.error(
            "--evidence-ledger, --evidence-slot, --action-id, --evidence-output "
            "and --evidence-observation must be used together"
        )
    if args.max_rows is not None and not 1 <= args.max_rows <= 1000:
        parser.error("--max-rows must be between 1 and 1000")
    try:
        sql = read_sql(args)
        if all(evidence_options) and not args.dry_run:
            rows: list[dict] = []
            record_query(
                args,
                sql=sql,
                rows=rows,
            )
            emit_rows(
                rows,
                args.format,
                max_rows=None if args.full_output else args.display_max_rows,
                max_cell_chars=None if args.full_output else args.display_max_cell_chars,
            )
            return 0
        result = proxy_query(args, sql, output_format=args.format)
        sys.stdout.write(str(result.get("stdout", "")))
        sys.stderr.write(str(result.get("stderr", "")))
        return int(result.get("returncode", 1))
    except Exception as exc:
        print(f"Query failed: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
''',
        encoding="utf-8",
    )
def docker_workspace_for_run(
    root: Path,
    *,
    role: str,
    output_dir: Path,
    stem: str,
) -> Path:
    try:
        run_rel = output_dir.resolve().relative_to(DEFAULT_RESULTS_ROOT.resolve())
    except ValueError:
        run_rel = Path(safe_id(output_dir.name or "run"))
    return root / run_rel / f"{safe_id(role)}_{safe_id(stem)}"


def normalized_machine_architecture() -> str:
    machine = platform.machine().strip().lower()
    if machine in {"arm64", "aarch64"}:
        return "arm64"
    if machine in {"amd64", "x86_64", "x64"}:
        return "amd64"
    raise SystemExit(f"Docker Desktop 自动安装暂不支持 CPU 架构：{machine or 'unknown'}")


def docker_cli_candidates() -> list[Path]:
    candidates = [
        Path.home() / ".docker" / "bin" / "docker",
        Path("/Applications/Docker.app/Contents/Resources/bin/docker"),
        Path.home() / "Applications" / "Docker.app" / "Contents" / "Resources" / "bin" / "docker",
        Path("/usr/local/bin/docker"),
        Path("/opt/homebrew/bin/docker"),
    ]
    local_app_data = os.environ.get("LOCALAPPDATA")
    if local_app_data:
        candidates.extend(
            [
                Path(local_app_data) / "Programs" / "DockerDesktop" / "resources" / "bin" / "docker.exe",
                Path(local_app_data) / "Programs" / "DockerDesktop" / "Docker" / "resources" / "bin" / "docker.exe",
            ]
        )
    program_files = os.environ.get("ProgramFiles")
    if program_files:
        candidates.append(Path(program_files) / "Docker" / "Docker" / "resources" / "bin" / "docker.exe")
    return candidates


def find_docker_cli() -> str | None:
    docker_bin = shutil.which("docker")
    if docker_bin:
        return docker_bin
    for candidate in docker_cli_candidates():
        if candidate.is_file():
            return str(candidate)
    return None


def docker_daemon_status(docker_bin: str) -> tuple[bool, str]:
    try:
        result = subprocess.run(
            [docker_bin, "info", "--format", "{{.ServerVersion}}"],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=15,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        return False, str(exc)
    detail = "\n".join(
        part.strip()
        for part in (result.stdout, result.stderr)
        if part and part.strip()
    )
    return result.returncode == 0, detail


def find_docker_desktop_app(system_name: str | None = None) -> Path | None:
    system_name = system_name or platform.system()
    if system_name == "Darwin":
        candidates = [
            Path("/Applications/Docker.app"),
            Path.home() / "Applications" / "Docker.app",
        ]
    elif system_name == "Windows":
        candidates = []
        local_app_data = os.environ.get("LOCALAPPDATA")
        if local_app_data:
            root = Path(local_app_data) / "Programs" / "DockerDesktop"
            candidates.extend([root / "Docker Desktop.exe", root / "Docker" / "Docker Desktop.exe"])
        program_files = os.environ.get("ProgramFiles")
        if program_files:
            candidates.append(Path(program_files) / "Docker" / "Docker" / "Docker Desktop.exe")
    elif system_name == "Linux":
        candidates = [Path("/opt/docker-desktop/bin/docker-desktop")]
    else:
        return None
    return next((candidate for candidate in candidates if candidate.exists()), None)


def download_docker_installer(url: str, destination: Path) -> None:
    print(f"未检测到 Docker Desktop，开始从 Docker 官方地址下载：{url}", file=sys.stderr)
    request = urllib.request.Request(url, headers={"User-Agent": "caseagent-codex-case-loop"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response, destination.open("wb") as output:
            shutil.copyfileobj(response, output)
    except (OSError, urllib.error.URLError) as exc:
        raise SystemExit(f"Docker Desktop 下载失败：{exc}") from exc
    if not destination.is_file() or destination.stat().st_size == 0:
        raise SystemExit("Docker Desktop 下载失败：官方安装包为空。")


def install_docker_desktop_macos() -> Path:
    hdiutil = shutil.which("hdiutil")
    if not hdiutil:
        raise SystemExit(f"macOS 缺少 hdiutil，无法自动安装 Docker Desktop。安装文档：{DOCKER_INSTALL_URL}")
    download_url = DOCKER_MAC_DOWNLOAD_URLS[normalized_machine_architecture()]
    with tempfile.TemporaryDirectory(prefix="case-loop-docker-") as temp_dir_name:
        temp_dir = Path(temp_dir_name)
        installer_path = temp_dir / "Docker.dmg"
        mount_path = temp_dir / "Docker"
        mount_path.mkdir()
        download_docker_installer(download_url, installer_path)
        attach = subprocess.run(
            [hdiutil, "attach", str(installer_path), "-nobrowse", "-readonly", "-mountpoint", str(mount_path)],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        if attach.returncode != 0:
            raise SystemExit(f"Docker Desktop 安装包挂载失败：\n{attach.stderr.strip()}")
        try:
            install_bin = mount_path / "Docker.app" / "Contents" / "MacOS" / "install"
            if not install_bin.is_file():
                raise SystemExit("Docker Desktop 安装包内容不完整：缺少官方 install 程序。")
            command = [str(install_bin), f"--user={getpass.getuser()}"]
            if getattr(os, "geteuid", lambda: 1)() != 0:
                sudo = shutil.which("sudo")
                if not sudo:
                    raise SystemExit(f"Docker Desktop 安装需要管理员权限。安装文档：{DOCKER_INSTALL_URL}")
                command.insert(0, sudo)
                print("安装 Docker Desktop 需要输入本机管理员密码。", file=sys.stderr)
            install = subprocess.run(command, check=False)
            if install.returncode != 0:
                raise SystemExit(
                    f"Docker Desktop 自动安装失败（exit code {install.returncode}）。"
                    f"请按官方文档处理：{DOCKER_INSTALL_URL}"
                )
        finally:
            subprocess.run(
                [hdiutil, "detach", str(mount_path)],
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )
    app = find_docker_desktop_app("Darwin")
    if app is None:
        raise SystemExit(f"Docker Desktop 安装程序已结束，但未找到 Docker.app。安装文档：{DOCKER_INSTALL_URL}")
    return app


def install_docker_desktop_windows() -> Path:
    download_url = DOCKER_WINDOWS_DOWNLOAD_URLS[normalized_machine_architecture()]
    with tempfile.TemporaryDirectory(prefix="case-loop-docker-") as temp_dir_name:
        installer_path = Path(temp_dir_name) / "Docker Desktop Installer.exe"
        download_docker_installer(download_url, installer_path)
        print("开始以当前用户安装 Docker Desktop。", file=sys.stderr)
        install = subprocess.run(
            [str(installer_path), "install", "--user", "--quiet"],
            check=False,
        )
        if install.returncode != 0:
            raise SystemExit(
                f"Docker Desktop 自动安装失败（exit code {install.returncode}）。"
                f"请按官方文档处理：{DOCKER_WINDOWS_INSTALL_URL}"
            )
    app = find_docker_desktop_app("Windows")
    if app is None:
        raise SystemExit(
            "Docker Desktop 安装程序已结束，但未找到 Docker Desktop.exe。"
            f"安装文档：{DOCKER_WINDOWS_INSTALL_URL}"
        )
    return app


def install_docker_desktop(system_name: str | None = None) -> Path:
    system_name = system_name or platform.system()
    if system_name == "Darwin":
        return install_docker_desktop_macos()
    if system_name == "Windows":
        return install_docker_desktop_windows()
    if system_name == "Linux":
        raise SystemExit(
            "Linux 的 Docker Desktop 安装包依赖发行版，loop 不会自动修改系统软件源。"
            f"请先按官方文档安装一次：{DOCKER_LINUX_INSTALL_URL}"
        )
    raise SystemExit(f"Docker Desktop 自动安装暂不支持操作系统：{system_name or 'unknown'}")


def start_docker_desktop(
    docker_bin: str | None,
    app_path: Path | None,
    system_name: str | None = None,
) -> None:
    system_name = system_name or platform.system()
    if docker_bin:
        try:
            start = subprocess.run(
                [docker_bin, "desktop", "start"],
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                timeout=30,
                check=False,
            )
            if start.returncode == 0:
                return
        except (OSError, subprocess.TimeoutExpired):
            pass
    if system_name == "Darwin" and app_path:
        open_bin = shutil.which("open") or "/usr/bin/open"
        start = subprocess.run(
            [open_bin, str(app_path)],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        if start.returncode == 0:
            return
        raise SystemExit(f"Docker Desktop 启动失败：{start.stderr.strip()}")
    if system_name == "Windows" and app_path:
        try:
            subprocess.Popen(
                [str(app_path)],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
        except OSError as exc:
            raise SystemExit(f"Docker Desktop 启动失败：{exc}") from exc
        return
    if system_name == "Linux":
        systemctl = shutil.which("systemctl")
        if systemctl:
            start = subprocess.run(
                [systemctl, "--user", "start", "docker-desktop"],
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )
            if start.returncode == 0:
                return
        raise SystemExit(
            "检测到 Docker CLI，但 Docker daemon 未运行，且无法启动 docker-desktop 用户服务。"
            f"安装文档：{DOCKER_LINUX_INSTALL_URL}"
        )
    raise SystemExit("无法定位 Docker Desktop 应用程序，不能自动启动。")


def wait_for_docker_daemon(
    timeout_seconds: int = DEFAULT_DOCKER_START_TIMEOUT_SECONDS,
) -> tuple[str | None, str]:
    deadline = time.monotonic() + timeout_seconds
    last_detail = "尚未发现 Docker CLI"
    while True:
        docker_bin = find_docker_cli()
        if docker_bin:
            ready, detail = docker_daemon_status(docker_bin)
            if ready:
                return docker_bin, detail
            if detail:
                last_detail = detail
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            return None, last_detail
        time.sleep(min(2, remaining))


def ensure_docker_available() -> str:
    docker_bin = find_docker_cli()
    if docker_bin:
        ready, _ = docker_daemon_status(docker_bin)
        if ready:
            return docker_bin

    system_name = platform.system()
    app_path = find_docker_desktop_app(system_name)
    if app_path is None:
        app_path = install_docker_desktop(system_name)
        docker_bin = find_docker_cli()

    print("Docker daemon 未运行，正在启动 Docker Desktop……", file=sys.stderr)
    start_docker_desktop(docker_bin, app_path, system_name)
    print(
        "等待 Docker daemon 就绪；首次安装时请在 Docker Desktop 窗口确认许可协议和初始化设置。",
        file=sys.stderr,
    )
    ready_bin, detail = wait_for_docker_daemon()
    if ready_bin:
        print("Docker daemon 已就绪。", file=sys.stderr)
        return ready_bin
    install_url = {
        "Darwin": DOCKER_INSTALL_URL,
        "Windows": DOCKER_WINDOWS_INSTALL_URL,
        "Linux": DOCKER_LINUX_INSTALL_URL,
    }.get(system_name, DOCKER_INSTALL_URL)
    raise SystemExit(
        f"等待 {DEFAULT_DOCKER_START_TIMEOUT_SECONDS} 秒后 Docker daemon 仍未就绪。"
        "请检查 Docker Desktop 首次许可、虚拟化/WSL 和管理员授权后重试。\n"
        f"最后状态：{detail}\n官方文档：{install_url}"
    )


def docker_image_exists(docker_bin: str, image: str) -> bool:
    result = subprocess.run(
        [docker_bin, "image", "inspect", image],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    return result.returncode == 0


def docker_image_prepared_key(config: RunnerConfig) -> tuple[str, str, bool]:
    return (
        config.docker_image,
        config.docker_base_image,
        config.skip_docker_build,
    )


def resolve_latest_codex_cli_version(
    registry: str = DEFAULT_CODEX_NPM_REGISTRY,
) -> str:
    latest_url = f"{registry.rstrip('/')}/{CODEX_NPM_PACKAGE_PATH}/latest"
    request = urllib.request.Request(
        latest_url,
        headers={
            "Accept": "application/json",
            "Cache-Control": "no-cache",
            "User-Agent": "caseagent-case-loop",
        },
    )
    try:
        with urllib.request.urlopen(
            request,
            timeout=CODEX_NPM_METADATA_TIMEOUT_SECONDS,
        ) as response:
            payload = json.load(response)
    except (OSError, UnicodeError, ValueError) as exc:
        raise SystemExit(
            "无法从 npm registry 获取 @openai/codex 的 latest 版本，"
            "已停止以避免复用过期 CLI。\n"
            f"registry: {registry}\n"
            "如需离线显式复用已有镜像，请传 --skip-docker-build。\n"
            f"{exc}"
        ) from exc

    version = payload.get("version") if isinstance(payload, dict) else None
    if not isinstance(version, str) or not re.fullmatch(
        r"[0-9]+\.[0-9]+\.[0-9]+"
        r"(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?",
        version,
    ):
        raise SystemExit(
            "npm registry 返回了无效的 @openai/codex latest 版本，"
            "已停止以避免构建不可验证的镜像。\n"
            f"registry: {registry}\n"
            f"version: {version!r}"
        )
    return version


def run_docker_codex_check(docker_bin: str, image: str) -> subprocess.CompletedProcess[str]:
    try:
        return subprocess.run(
            [docker_bin, "run", "--rm", image, "codex", "--version"],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=60,
            check=False,
        )
    except subprocess.TimeoutExpired as exc:
        stdout = exc.stdout.decode("utf-8", "replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        stderr = exc.stderr.decode("utf-8", "replace") if isinstance(exc.stderr, bytes) else (exc.stderr or "")
        return subprocess.CompletedProcess(
            [docker_bin, "run", "--rm", image, "codex", "--version"],
            returncode=124,
            stdout=stdout,
            stderr=stderr + "\nDocker Codex CLI check timed out.",
        )


def docker_codex_check_message(result: subprocess.CompletedProcess[str]) -> str:
    output = "\n".join(
        part.strip()
        for part in (result.stdout, result.stderr)
        if part and part.strip()
    )
    return output or f"exit code {result.returncode}"


def parse_codex_cli_version(output: str) -> str:
    match = re.search(
        r"(?:^|\s)codex-cli\s+"
        r"([0-9]+\.[0-9]+\.[0-9]+"
        r"(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?)",
        output,
    )
    return match.group(1) if match else ""


def build_docker_image(
    docker_bin: str,
    config: RunnerConfig,
    *,
    codex_cli_version: str,
) -> None:
    build_started_at = time.monotonic()
    heartbeat_stop = threading.Event()

    def report_build_progress() -> None:
        while not heartbeat_stop.wait(CODEX_PROGRESS_HEARTBEAT_SECONDS):
            emit_progress(
                f"Docker image 仍在构建（elapsed="
                f"{progress_duration(time.monotonic() - build_started_at)}）",
                context="docker",
            )

    heartbeat_thread = threading.Thread(
        target=report_build_progress,
        name="case-loop-docker-build-progress",
        daemon=True,
    )
    heartbeat_thread.start()
    try:
        result = subprocess.run(
            [
                docker_bin,
                "build",
                "--build-arg",
                f"PYTHON_BASE_IMAGE={config.docker_base_image}",
                "--build-arg",
                f"CODEX_CLI_VERSION={codex_cli_version}",
                "--build-arg",
                f"CODEX_NPM_REGISTRY={DEFAULT_CODEX_NPM_REGISTRY}",
                "-f",
                str(DEFAULT_DOCKERFILE),
                "-t",
                config.docker_image,
                str(REPO_ROOT),
            ],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
    finally:
        heartbeat_stop.set()
        heartbeat_thread.join(timeout=1)
    if result.returncode != 0:
        raise SystemExit(
            f"Docker image 构建失败：{config.docker_image}\n"
            f"base image: {config.docker_base_image}\n"
            f"Codex CLI: {codex_cli_version}\n"
            "如果卡在 Docker Hub 元数据或拉取基础镜像，可设置 "
            "CASE_LOOP_DOCKER_BASE_IMAGE 或传 --docker-base-image 指向可访问的 Python 3.12 slim 镜像。\n"
            f"{result.stdout}\n{result.stderr}"
        )


def ensure_docker_image(config: RunnerConfig) -> str:
    docker_bin = ensure_docker_available()
    prepared_key = docker_image_prepared_key(config)
    if prepared_key in PREPARED_DOCKER_IMAGES:
        return docker_bin

    if config.skip_docker_build:
        emit_progress(
            f"正在复用 Docker image {config.docker_image}",
            context="docker",
        )
        if not docker_image_exists(docker_bin, config.docker_image):
            raise SystemExit(
                f"Docker image 不存在：{config.docker_image}。"
                "请先构建镜像，或去掉 --skip-docker-build。"
            )
        check = run_docker_codex_check(docker_bin, config.docker_image)
        installed_version = parse_codex_cli_version(docker_codex_check_message(check))
        if check.returncode != 0 or not installed_version:
            raise SystemExit(
                f"Docker image 已存在但容器内 Codex CLI 不可用：{config.docker_image}\n"
                f"{docker_codex_check_message(check)}\n"
                "请重建镜像，或去掉 --skip-docker-build 让 loop 自动重建。"
            )
        emit_progress(
            f"Docker image 已就绪：{config.docker_image}，Codex CLI {installed_version}",
            context="docker",
        )
        PREPARED_DOCKER_IMAGES.add(prepared_key)
        return docker_bin

    latest_version = resolve_latest_codex_cli_version()
    emit_progress(
        f"正在确认 Docker image {config.docker_image} 使用最新 Codex CLI "
        f"{latest_version}",
        context="docker",
    )
    build_docker_image(
        docker_bin,
        config,
        codex_cli_version=latest_version,
    )
    emit_progress(
        "Docker image 构建完成，正在验证容器内 Codex CLI",
        context="docker",
    )
    check = run_docker_codex_check(docker_bin, config.docker_image)
    if check.returncode != 0:
        raise SystemExit(
            f"Docker image 构建完成但容器内 Codex CLI 不可用：{config.docker_image}\n"
            f"{docker_codex_check_message(check)}"
        )
    installed_version = parse_codex_cli_version(docker_codex_check_message(check))
    if installed_version != latest_version:
        raise SystemExit(
            f"Docker image 中的 Codex CLI 不是 npm latest：{config.docker_image}\n"
            f"expected: {latest_version}\n"
            f"actual: {installed_version or '无法解析'}\n"
            "已停止运行，避免使用不支持目标模型的旧 CLI。"
        )
    emit_progress(
        f"Docker image 已就绪：{config.docker_image}，Codex CLI {installed_version}",
        context="docker",
    )
    PREPARED_DOCKER_IMAGES.add(prepared_key)
    return docker_bin


def container_repo_path(path: Path, *, workspace: Path) -> str:
    path = path.resolve()
    try:
        rel = path.relative_to(workspace.resolve())
        return str(CONTAINER_REPO_ROOT / rel)
    except ValueError:
        pass
    try:
        rel = path.relative_to(REPO_ROOT.resolve())
        return str(CONTAINER_REPO_ROOT / rel)
    except ValueError:
        return str(path)


def container_artifact_path(path: Path, *, output_dir: Path) -> str:
    try:
        rel = path.resolve().relative_to(output_dir.resolve())
        return str(CONTAINER_ARTIFACT_ROOT / rel)
    except ValueError:
        return str(path)


def docker_mount_arg(path: Path, target: Path, *, read_only: bool) -> str:
    suffix = "ro" if read_only else "rw"
    return f"{path.resolve()}:{target.as_posix()}:{suffix}"


def prepare_temporary_codex_home(source: Path, target: Path) -> Path:
    if target.exists():
        shutil.rmtree(target)
    target.mkdir(parents=True, exist_ok=True)
    copied = False
    auth_copied = False
    for name in CODEX_HOME_COPY_FILES:
        source_path = source / name
        if source_path.is_file():
            shutil.copy2(source_path, target / name)
            copied = True
            auth_copied = auth_copied or name == "auth.json"
    if not copied:
        raise SystemExit(
            f"Codex 登录目录中未找到可复制的认证文件：{source}。"
            "请先在宿主机登录 Codex，或设置 OPENAI_API_KEY。"
        )
    if not auth_copied and not has_codex_auth_env():
        raise SystemExit(
            f"Codex 登录目录中未找到 auth.json：{source}。"
            "请先在宿主机登录 Codex，或设置 OPENAI_API_KEY。"
        )
    return target


class ReadonlyQueryProxy:
    def __init__(self) -> None:
        self._server: socketserver.ThreadingTCPServer | None = None
        self._thread: threading.Thread | None = None
        self.url_for_container: str | None = None
        self.token = secrets.token_urlsafe(32)

    def __enter__(self) -> "ReadonlyQueryProxy":
        handler = self._make_handler(self.token)
        self._server = socketserver.ThreadingTCPServer(("0.0.0.0", 0), handler)
        port = self._server.server_address[1]
        self.url_for_container = f"http://host.docker.internal:{port}/query"
        self._thread = threading.Thread(target=self._server.serve_forever, daemon=True)
        self._thread.start()
        return self

    def __exit__(self, *_exc: object) -> None:
        if self._server:
            self._server.shutdown()
            self._server.server_close()
        if self._thread:
            self._thread.join(timeout=2)

    @staticmethod
    def _make_handler(token: str) -> type[http.server.BaseHTTPRequestHandler]:
        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *_args: object) -> None:
                return

            def do_POST(self) -> None:  # noqa: N802
                if self.path != "/query":
                    self.send_error(404)
                    return
                if self.headers.get("Authorization") != f"Bearer {token}":
                    self.send_error(403)
                    return
                length = int(self.headers.get("Content-Length", "0") or "0")
                if length <= 0 or length > 1024 * 1024:
                    self.send_error(413)
                    return
                raw_body = self.rfile.read(length)
                try:
                    payload = json.loads(raw_body.decode("utf-8"))
                    result = run_host_readonly_query(payload)
                    body = json.dumps(result, ensure_ascii=False).encode("utf-8")
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                except Exception as exc:  # pragma: no cover - defensive proxy path
                    body = json.dumps(
                        {
                            "returncode": 1,
                            "stdout": "",
                            "stderr": f"Query failed: {type(exc).__name__}: {exc}\n",
                        },
                        ensure_ascii=False,
                    ).encode("utf-8")
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)

        return Handler


def run_host_readonly_query(payload: dict[str, Any]) -> dict[str, Any]:
    if not isinstance(payload, dict):
        return {"returncode": 2, "stdout": "", "stderr": "Query rejected: invalid payload.\n"}
    if payload.get("allow_no_partition") or payload.get("allow_no_limit"):
        return {
            "returncode": 2,
            "stdout": "",
            "stderr": (
                "Query rejected: the host proxy never permits bypassing "
                "partition or LIMIT guards.\n"
            ),
        }
    sql = str(payload.get("sql") or "")
    if not sql or len(sql.encode("utf-8")) > 256 * 1024:
        return {
            "returncode": 2,
            "stdout": "",
            "stderr": "Query rejected: SQL is empty or exceeds 256 KiB.\n",
        }
    command = [
        sys.executable,
        str(REPO_ROOT / "src" / "caseagent" / "attribution" / "readonly_query.py"),
        "--sql",
        sql,
        "--format",
        str(payload.get("format") or "table"),
        "--full-output",
    ]
    if payload.get("max_rows") is not None:
        command.extend(["--max-rows", str(int(payload["max_rows"]))])
    if payload.get("dry_run"):
        command.append("--dry-run")
    with tempfile.NamedTemporaryFile(
        prefix="case-query-metadata-", suffix=".json", delete=False
    ) as handle:
        metadata_path = Path(handle.name)
    command.extend(["--execution-metadata-output", str(metadata_path)])
    try:
        result = subprocess.run(
            command,
            cwd=REPO_ROOT,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        metadata: dict[str, Any] = {}
        if metadata_path.is_file() and metadata_path.stat().st_size:
            metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
        return {
            "returncode": result.returncode,
            "stdout": result.stdout,
            "stderr": result.stderr,
            "metadata": metadata,
        }
    finally:
        metadata_path.unlink(missing_ok=True)


def read_case_records(
    path: Path | str,
    limit: int | None = None,
    *,
    answers_path: Path | str | None = None,
    skip_optimized: bool = True,
    optimized_column: str = DEFAULT_OPTIMIZED_COLUMN,
    passed_column: str = DEFAULT_PASSED_COLUMN,
    optimized_by_change_column: str = DEFAULT_OPTIMIZED_BY_CHANGE_COLUMN,
    manual_optimization_column: str = DEFAULT_MANUAL_OPTIMIZATION_COLUMN,
) -> list[CaseRecord]:
    path = Path(path)
    if answers_path is not None:
        answers_path = Path(answers_path)
    answer_rows = load_answer_rows(answers_path or infer_answers_csv(path))
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        records = []
        for index, row in enumerate(reader, 1):
            if skip_optimized:
                skip_flags = (
                    row.get(optimized_column),
                    row.get(passed_column),
                    row.get(optimized_by_change_column),
                    row.get(manual_optimization_column),
                )
                if any(is_optimized_flag(value) for value in skip_flags):
                    continue
            case_prompt = pick(row, ("case_prompt", "prompt", "question", "case"))
            if not case_prompt:
                raise SystemExit(f"CSV 第 {index} 行缺少 case_prompt/prompt/question/case")
            case_id = pick(row, ("case_id", "id")) or f"case_{index:03d}"
            answer_row = answer_rows.get(case_id)
            gold_answer = resolve_gold_answer(row, answer_row)
            if not gold_answer:
                answer_hint = f" 或答案 CSV 中 case_id={case_id} 的 gold_answer/case_answer/answer" if answer_rows else ""
                raise SystemExit(f"CSV 第 {index} 行缺少 gold_answer/case_answer/answer{answer_hint}")
            source_for_terms = answer_row or row
            records.append(
                CaseRecord(
                    row_number=index,
                    case=BenchmarkCase(
                        case_id=case_id,
                        case_prompt=case_prompt,
                        gold_answer=gold_answer,
                        must_include=split_terms(pick(source_for_terms, ("must_include", "gold_causes"))),
                        expected_files=split_terms(pick(source_for_terms, ("expected_files", "must_evidence"))),
                        tags=split_terms(pick(row, ("tags", "tag"))),
                    ),
                )
            )
            if limit and len(records) >= limit:
                break
    return records


def read_cases(
    path: Path | str,
    limit: int | None = None,
    *,
    answers_path: Path | str | None = None,
    skip_optimized: bool = True,
    optimized_column: str = DEFAULT_OPTIMIZED_COLUMN,
    passed_column: str = DEFAULT_PASSED_COLUMN,
    optimized_by_change_column: str = DEFAULT_OPTIMIZED_BY_CHANGE_COLUMN,
    manual_optimization_column: str = DEFAULT_MANUAL_OPTIMIZATION_COLUMN,
) -> list[BenchmarkCase]:
    return [
        record.case
        for record in read_case_records(
            path,
            limit=limit,
            answers_path=answers_path,
            skip_optimized=skip_optimized,
            optimized_column=optimized_column,
            passed_column=passed_column,
            optimized_by_change_column=optimized_by_change_column,
            manual_optimization_column=manual_optimization_column,
        )
    ]


def probe_case_fingerprint(case: ProbeCase, row_number: int) -> str:
    encoded = json.dumps(
        {
            "row_number": row_number,
            "case_id": case.case_id,
            "case_prompt": case.case_prompt,
            "tags": list(case.tags),
        },
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def case_manifest_payload(
    records: list[CaseRecord],
    *,
    regression_records: list[CaseRecord] | None = None,
    probe_records: list[ProbeCaseRecord] | None = None,
) -> dict[str, Any]:
    return {
        "manifest_version": 1,
        "cases": [
            {
                "order": order,
                "row_number": record.row_number,
                "case_id": record.case.case_id,
                "fingerprint": benchmark_case_fingerprint(
                    record.case, record.row_number
                ),
            }
            for order, record in enumerate(records, 1)
        ],
        "regression_cases": [
            {
                "row_number": record.row_number,
                "case_id": record.case.case_id,
                "fingerprint": benchmark_case_fingerprint(
                    record.case, record.row_number
                ),
            }
            for record in (regression_records or [])
        ],
        "probe_cases": [
            {
                "row_number": record.row_number,
                "case_id": record.case.case_id,
                "fingerprint": probe_case_fingerprint(
                    record.case, record.row_number
                ),
            }
            for record in (probe_records or [])
        ],
    }


def validate_auxiliary_case_manifest(
    manifest: dict[str, Any],
    *,
    regression_records: list[CaseRecord],
    probe_records: list[ProbeCaseRecord],
) -> None:
    expected_regression = manifest.get("regression_cases")
    if isinstance(expected_regression, list):
        actual = [
            (record.row_number, record.case.case_id, benchmark_case_fingerprint(record.case, record.row_number))
            for record in regression_records
        ]
        expected = [
            (int(item.get("row_number") or 0), str(item.get("case_id") or ""), str(item.get("fingerprint") or ""))
            for item in expected_regression
            if isinstance(item, dict)
        ]
        if actual != expected:
            raise SystemExit("resume regression case manifest 已变化")
    expected_probe = manifest.get("probe_cases")
    if isinstance(expected_probe, list):
        actual_probe = [
            (record.row_number, record.case.case_id, probe_case_fingerprint(record.case, record.row_number))
            for record in probe_records
        ]
        expected_probe_rows = [
            (int(item.get("row_number") or 0), str(item.get("case_id") or ""), str(item.get("fingerprint") or ""))
            for item in expected_probe
            if isinstance(item, dict)
        ]
        if actual_probe != expected_probe_rows:
            raise SystemExit("resume probe case manifest 已变化")


def records_from_case_manifest(
    manifest: dict[str, Any],
    all_records: list[CaseRecord],
) -> list[CaseRecord]:
    items = manifest.get("cases") if isinstance(manifest, dict) else None
    if not isinstance(items, list) or not items:
        raise SystemExit("resume 的 case_manifest.json 无有效 cases")
    records_by_id: dict[str, CaseRecord] = {}
    for record in all_records:
        if record.case.case_id in records_by_id:
            raise SystemExit(f"主 CSV 存在重复 case_id：{record.case.case_id}")
        records_by_id[record.case.case_id] = record
    selected: list[CaseRecord] = []
    for item in sorted(
        (item for item in items if isinstance(item, dict)),
        key=lambda item: int(item.get("order") or 0),
    ):
        case_id = str(item.get("case_id") or "")
        record = records_by_id.get(case_id)
        if record is None:
            raise SystemExit(f"resume manifest 中的 case 已不在 CSV：{case_id}")
        expected = str(item.get("fingerprint") or "")
        actual = benchmark_case_fingerprint(record.case, record.row_number)
        if actual != expected or record.row_number != int(item.get("row_number") or 0):
            raise SystemExit(f"resume case 内容或行号已变化：{case_id}")
        selected.append(record)
    return selected


def validate_unique_case_ids(records: list[CaseRecord]) -> None:
    seen: set[str] = set()
    duplicates: set[str] = set()
    for record in records:
        if record.case.case_id in seen:
            duplicates.add(record.case.case_id)
        seen.add(record.case.case_id)
    if duplicates:
        raise SystemExit("主 CSV case_id 必须唯一：" + ", ".join(sorted(duplicates)))


def read_probe_case_records(
    path: Path,
    limit: int | None = None,
) -> list[ProbeCaseRecord]:
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        records = []
        for index, row in enumerate(reader, 1):
            case_prompt = pick(row, ("case_prompt", "prompt", "question", "case"))
            if not case_prompt:
                raise SystemExit(f"CSV 第 {index} 行缺少 case_prompt/prompt/question/case")
            case_id = pick(row, ("case_id", "id")) or f"probe_{index:03d}"
            records.append(
                ProbeCaseRecord(
                    row_number=index,
                    case=ProbeCase(
                        case_id=case_id,
                        case_prompt=case_prompt,
                        tags=split_terms(pick(row, ("tags", "tag"))),
                    ),
                )
            )
            if limit and len(records) >= limit:
                break
    return records


def mark_case_optimized(
    path: Path,
    row_number: int,
    *,
    optimized_column: str = DEFAULT_OPTIMIZED_COLUMN,
) -> None:
    raw = path.read_bytes()
    encoding = "utf-8-sig" if raw.startswith(b"\xef\xbb\xbf") else "utf-8"
    with path.open("r", encoding=encoding, newline="") as handle:
        reader = csv.DictReader(handle)
        fieldnames = list(reader.fieldnames or [])
        rows = list(reader)

    if not 1 <= row_number <= len(rows):
        raise ValueError(f"CSV 第 {row_number} 行不存在，无法标记已优化")

    if optimized_column not in fieldnames:
        fieldnames.append(optimized_column)

    rows[row_number - 1][optimized_column] = "true"
    tmp_path = path.with_suffix(path.suffix + ".tmp")
    with tmp_path.open("w", encoding=encoding, newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()
        for row in rows:
            writer.writerow({field: row.get(field, "") for field in fieldnames})
    tmp_path.replace(path)


def mark_case_run_status(
    path: Path,
    row_number: int,
    *,
    passed: bool,
    optimized_by_change: bool,
    last_run_status: str,
    optimized_column: str = DEFAULT_OPTIMIZED_COLUMN,
    passed_column: str = DEFAULT_PASSED_COLUMN,
    optimized_by_change_column: str = DEFAULT_OPTIMIZED_BY_CHANGE_COLUMN,
    manual_optimization_column: str = DEFAULT_MANUAL_OPTIMIZATION_COLUMN,
    last_run_status_column: str = DEFAULT_LAST_RUN_STATUS_COLUMN,
    expected_case_id: str | None = None,
) -> None:
    raw = path.read_bytes()
    encoding = "utf-8-sig" if raw.startswith(b"\xef\xbb\xbf") else "utf-8"
    with path.open("r", encoding=encoding, newline="") as handle:
        reader = csv.DictReader(handle)
        fieldnames = list(reader.fieldnames or [])
        rows = list(reader)

    if not 1 <= row_number <= len(rows):
        raise ValueError(f"CSV 第 {row_number} 行不存在，无法写入运行状态")

    for column in (
        passed_column,
        optimized_by_change_column,
        manual_optimization_column,
        last_run_status_column,
    ):
        if column not in fieldnames:
            fieldnames.append(column)
    if optimized_by_change and optimized_column not in fieldnames:
        fieldnames.append(optimized_column)

    row = rows[row_number - 1]
    if expected_case_id is not None:
        actual_case_id = pick(row, ("case_id", "id"))
        if actual_case_id != expected_case_id:
            raise ValueError(
                f"CSV 第 {row_number} 行 case_id 已变化："
                f"expected={expected_case_id}, actual={actual_case_id}"
            )
    manual_optimization_required = last_run_status == "manual_optimization_required"
    row[passed_column] = "true" if passed else ""
    row[optimized_by_change_column] = "true" if optimized_by_change else ""
    row[manual_optimization_column] = "true" if manual_optimization_required else ""
    row[last_run_status_column] = last_run_status
    if optimized_by_change:
        row[optimized_column] = "true"

    tmp_path = path.with_suffix(path.suffix + ".tmp")
    with tmp_path.open("w", encoding=encoding, newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()
        for csv_row in rows:
            writer.writerow({field: csv_row.get(field, "") for field in fieldnames})
    tmp_path.replace(path)


def mark_cluster_cases_accepted(
    path: Path,
    row_numbers: set[int],
    *,
    optimized_column: str = DEFAULT_OPTIMIZED_COLUMN,
    passed_column: str = DEFAULT_PASSED_COLUMN,
    optimized_by_change_column: str = DEFAULT_OPTIMIZED_BY_CHANGE_COLUMN,
    manual_optimization_column: str = DEFAULT_MANUAL_OPTIMIZATION_COLUMN,
    last_run_status_column: str = DEFAULT_LAST_RUN_STATUS_COLUMN,
    expected_case_ids: dict[int, str] | None = None,
) -> None:
    """Atomically mark all members of an accepted intervention in one CSV rewrite."""

    if not row_numbers:
        return
    raw = path.read_bytes()
    encoding = "utf-8-sig" if raw.startswith(b"\xef\xbb\xbf") else "utf-8"
    with path.open("r", encoding=encoding, newline="") as handle:
        reader = csv.DictReader(handle)
        fieldnames = list(reader.fieldnames or [])
        rows = list(reader)
    invalid = sorted(row for row in row_numbers if not 1 <= row <= len(rows))
    if invalid:
        raise ValueError(f"CSV 行不存在，无法写入 cluster 状态：{invalid}")
    for row_number, expected_case_id in (expected_case_ids or {}).items():
        actual_case_id = pick(rows[row_number - 1], ("case_id", "id"))
        if actual_case_id != expected_case_id:
            raise ValueError(
                f"CSV 第 {row_number} 行 case_id 已变化："
                f"expected={expected_case_id}, actual={actual_case_id}"
            )
    for column in (
        optimized_column,
        passed_column,
        optimized_by_change_column,
        manual_optimization_column,
        last_run_status_column,
    ):
        if column not in fieldnames:
            fieldnames.append(column)
    for row_number in sorted(row_numbers):
        row = rows[row_number - 1]
        row[optimized_column] = "true"
        row[passed_column] = ""
        row[optimized_by_change_column] = "true"
        row[manual_optimization_column] = ""
        row[last_run_status_column] = "intervention_accepted"

    tmp_path = path.with_suffix(path.suffix + ".tmp")
    with tmp_path.open("w", encoding=encoding, newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames, extrasaction="ignore")
        writer.writeheader()
        for csv_row in rows:
            writer.writerow({field: csv_row.get(field, "") for field in fieldnames})
    tmp_path.replace(path)


def repo_relative_path(path: str | Path, *, repo_root: Path = REPO_ROOT) -> str:
    value = Path(path)
    if value.is_absolute():
        try:
            return value.resolve().relative_to(repo_root).as_posix()
        except ValueError:
            return value.as_posix()
    return value.as_posix().strip("./")


def is_allowed_improvement_path(path: str | Path) -> bool:
    rel_path = repo_relative_path(path)
    if rel_path in ALLOWED_IMPROVEMENT_PATHS:
        return True
    for prefix, suffix in ALLOWED_IMPROVEMENT_DIR_PATTERNS:
        if not rel_path.startswith(prefix) or not rel_path.endswith(suffix):
            continue
        nested = rel_path[len(prefix) :]
        if nested and "/" not in nested:
            return True
    return False


def is_codex_run_artifact_path(path: str | Path) -> bool:
    rel_path = repo_relative_path(path)
    if not rel_path.startswith(".local/eval/results/"):
        return False
    name = Path(rel_path).name
    suffix = next((item for item in CODEX_RUN_ARTIFACT_SUFFIXES if name.endswith(item)), "")
    if not suffix:
        return False
    stem = name[: -len(suffix)]
    if stem in CODEX_RUN_ARTIFACT_STEMS or stem == "scoring_rubric":
        return True
    return bool(
        re.fullmatch(
            r"(improve_\d+|efficiency_refine_\d+|"
            r"replay(?:_\d+)?_(answer|evaluation)|regression_(answer|evaluation)|"
            r"ab_(baseline|candidate)(_(answer|evaluation|judge))?)",
            stem,
        )
    )


def normalize_changed_files(value: Any) -> tuple[str, ...]:
    if not isinstance(value, list):
        return ()
    paths = []
    for item in value:
        if isinstance(item, str) and item.strip():
            paths.append(repo_relative_path(item.strip()))
    return tuple(sorted(set(paths)))


def run_git_lines(args: list[str], *, repo_root: Path = REPO_ROOT) -> tuple[str, ...]:
    result = subprocess.run(
        ["git", "-c", f"safe.directory={repo_root.resolve()}", *args],
        cwd=repo_root,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if result.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {result.stderr.strip()}")
    return tuple(line.strip() for line in result.stdout.splitlines() if line.strip())


def run_git(args: list[str], *, repo_root: Path = REPO_ROOT) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", "-c", f"safe.directory={repo_root.resolve()}", *args],
        cwd=repo_root,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )


def git_diff_name_only(*, repo_root: Path = REPO_ROOT) -> tuple[str, ...]:
    paths: set[str] = set()
    for args in (
        ["diff", "--name-only", "--"],
        ["diff", "--name-only", "--cached", "--"],
        ["ls-files", "--others", "--exclude-standard"],
    ):
        paths.update(
            repo_relative_path(path, repo_root=repo_root)
            for path in run_git_lines(args, repo_root=repo_root)
        )
    return tuple(sorted(paths))


def is_git_tracked(path: str, *, repo_root: Path = REPO_ROOT) -> bool:
    result = run_git(["ls-files", "--error-unmatch", "--", path], repo_root=repo_root)
    return result.returncode == 0


def file_digest(path: Path) -> str | None:
    if not path.exists():
        return None
    if not path.is_file():
        return "<non-file>"
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def capture_git_snapshot(*, repo_root: Path = REPO_ROOT) -> GitSnapshot:
    dirty_files = git_diff_name_only(repo_root=repo_root)
    return GitSnapshot(
        dirty_files=dirty_files,
        digests={path: file_digest(repo_root / path) for path in dirty_files},
    )


def changed_since_snapshot(before: GitSnapshot, after: GitSnapshot) -> tuple[str, ...]:
    paths = set(before.digests) | set(after.digests)
    return tuple(
        sorted(path for path in paths if before.digests.get(path) != after.digests.get(path))
    )


def audit_improvement_changes(
    before: GitSnapshot,
    improvement_payload: dict[str, Any],
    *,
    repo_root: Path = REPO_ROOT,
) -> ImprovementChangeAudit:
    after = capture_git_snapshot(repo_root=repo_root)
    reported = normalize_changed_files(improvement_payload.get("changed_files"))
    raw_actual = changed_since_snapshot(before, after)
    ignored = tuple(path for path in raw_actual if is_codex_run_artifact_path(path))
    actual = tuple(path for path in raw_actual if not is_codex_run_artifact_path(path))
    allowed = tuple(path for path in actual if is_allowed_improvement_path(path))
    forbidden = tuple(path for path in actual if not is_allowed_improvement_path(path))
    actual_set = set(actual)
    reported_set = set(reported)
    return ImprovementChangeAudit(
        reported_changed_files=reported,
        actual_changed_files=actual,
        allowed_changed_files=allowed,
        forbidden_changed_files=forbidden,
        unreported_changed_files=tuple(sorted(actual_set - reported_set)),
        reported_missing_files=tuple(sorted(reported_set - actual_set)),
        git_dirty_files_after=after.dirty_files,
        ignored_changed_files=ignored,
    )


def allowed_improvement_existing_files(*, repo_root: Path = REPO_ROOT) -> tuple[str, ...]:
    paths = [path for path in ALLOWED_IMPROVEMENT_PATHS if (repo_root / path).exists()]
    for prefix, suffix in ALLOWED_IMPROVEMENT_DIR_PATTERNS:
        base = repo_root / prefix
        if not base.exists():
            continue
        paths.extend(
            repo_relative_path(path, repo_root=repo_root)
            for path in sorted(base.glob(f"*{suffix}"))
            if path.is_file()
        )
    return tuple(sorted(set(paths)))


def capture_text_files(paths: tuple[str, ...], *, repo_root: Path = REPO_ROOT) -> dict[str, str | None]:
    contents: dict[str, str | None] = {}
    for path in paths:
        file_path = repo_root / path
        contents[path] = file_path.read_text("utf-8") if file_path.exists() else None
    return contents


def capture_file_bytes(
    paths: tuple[str, ...],
    *,
    repo_root: Path = REPO_ROOT,
) -> dict[str, bytes | None]:
    contents: dict[str, bytes | None] = {}
    for path in paths:
        file_path = repo_root / path
        contents[path] = file_path.read_bytes() if file_path.exists() and file_path.is_file() else None
    return contents


def cleanup_codex_run_artifacts(output_dir: Path, stem: str) -> None:
    for suffix in (".events.jsonl", ".stderr.log", ".final.json"):
        artifact = output_dir / f"{stem}{suffix}"
        if artifact.exists():
            artifact.unlink()


def write_elapsed_seconds(path: Path, elapsed_seconds: float) -> str:
    if not path.exists():
        return ""
    try:
        final_data = json.loads(path.read_text("utf-8"))
    except json.JSONDecodeError:
        final_data = {}
    final_data["elapsed_seconds"] = elapsed_seconds
    final_text = json.dumps(final_data, ensure_ascii=False, indent=2)
    path.write_text(final_text, encoding="utf-8")
    return final_text


def restore_rejected_changes(
    *,
    before_snapshot: GitSnapshot,
    before_contents: dict[str, bytes | None],
    changed_files: tuple[str, ...],
    repo_root: Path = REPO_ROOT,
) -> RestoreResult:
    restored: list[str] = []
    errors: list[str] = []
    for changed_file in changed_files:
        target = repo_root / changed_file
        try:
            if changed_file in before_snapshot.digests:
                before = before_contents.get(changed_file)
                if before is None:
                    if target.is_dir():
                        shutil.rmtree(target)
                    elif target.exists():
                        target.unlink()
                else:
                    target.parent.mkdir(parents=True, exist_ok=True)
                    target.write_bytes(before)
            elif is_git_tracked(changed_file, repo_root=repo_root):
                result = run_git(
                    ["restore", "--source=HEAD", "--staged", "--worktree", "--", changed_file],
                    repo_root=repo_root,
                )
                if result.returncode != 0:
                    raise RuntimeError(result.stderr.strip())
            else:
                if target.is_dir():
                    shutil.rmtree(target)
                elif target.exists():
                    target.unlink()
            restored.append(changed_file)
        except Exception as exc:  # pragma: no cover - defensive audit path
            errors.append(f"{changed_file}: {exc}")

    return RestoreResult(
        restored_files=tuple(restored),
        restore_errors=tuple(errors),
        git_dirty_files_after_restore=git_diff_name_only(repo_root=repo_root),
    )


def merge_json_object(path: Path, payload: dict[str, Any]) -> None:
    existing: dict[str, Any] = {}
    if path.exists():
        try:
            existing = json.loads(path.read_text("utf-8"))
        except json.JSONDecodeError:
            existing = {}
    existing.update(payload)
    write_json(path, existing)


def write_patch_from_snapshot(
    path: Path,
    before_contents: dict[str, str | None],
    changed_files: tuple[str, ...],
    *,
    repo_root: Path = REPO_ROOT,
) -> None:
    patch_lines: list[str] = []
    for changed_file in sorted(changed_files):
        before = before_contents.get(changed_file)
        file_path = repo_root / changed_file
        after = file_path.read_text("utf-8") if file_path.exists() else None
        if before == after:
            continue
        before_lines = [] if before is None else before.splitlines(keepends=True)
        after_lines = [] if after is None else after.splitlines(keepends=True)
        fromfile = "/dev/null" if before is None else f"a/{changed_file}"
        tofile = "/dev/null" if after is None else f"b/{changed_file}"
        patch_lines.extend(
            difflib.unified_diff(
                before_lines,
                after_lines,
                fromfile=fromfile,
                tofile=tofile,
                lineterm="",
            )
        )
    path.write_text("\n".join(patch_lines) + ("\n" if patch_lines else ""), encoding="utf-8")


def iter_workspace_comparable_files(root: Path) -> set[str]:
    files: set[str] = set()
    for rel_root in DOCKER_WORKSPACE_DIFF_ROOTS:
        base = root / rel_root
        if not base.exists():
            continue
        if base.is_file():
            rel = Path(rel_root)
            if not should_exclude_from_docker_workspace(rel):
                files.add(rel.as_posix())
            continue
        for path in base.rglob("*"):
            if not path.is_file():
                continue
            rel = path.relative_to(root)
            if should_exclude_from_docker_workspace(rel):
                continue
            if rel.as_posix() in DOCKER_GENERATED_WORKSPACE_FILES:
                continue
            files.add(rel.as_posix())
    return files


def allowed_improvement_digest_snapshot(root: Path) -> dict[str, str | None]:
    return {
        rel_path: file_digest(root / rel_path)
        for rel_path in iter_workspace_comparable_files(root)
        if is_allowed_improvement_path(rel_path)
    }


def policy_state_id(root: Path) -> str:
    """Stable identity of the complete host-modifiable policy surface."""

    snapshot = allowed_improvement_digest_snapshot(root)
    digest = hashlib.sha256()
    for rel_path in sorted(snapshot):
        digest.update(rel_path.encode("utf-8"))
        digest.update(b"\0")
        digest.update(str(snapshot[rel_path]).encode("ascii"))
        digest.update(b"\n")
    return digest.hexdigest()


def changed_digest_snapshot(
    before: dict[str, str | None],
    after: dict[str, str | None],
) -> tuple[str, ...]:
    return tuple(
        sorted(
            rel_path
            for rel_path in set(before) | set(after)
            if before.get(rel_path) != after.get(rel_path)
        )
    )


def workspace_changed_files(
    workspace: Path,
    *,
    repo_root: Path = REPO_ROOT,
) -> tuple[str, ...]:
    workspace_files = iter_workspace_comparable_files(workspace)
    repo_files = iter_workspace_comparable_files(repo_root)
    paths = workspace_files | repo_files
    changed: list[str] = []
    for rel_path in sorted(paths):
        workspace_path = workspace / rel_path
        repo_path = repo_root / rel_path
        if file_digest(workspace_path) != file_digest(repo_path):
            changed.append(rel_path)
    return tuple(changed)


def audit_workspace_changes(
    workspace: Path,
    improvement_payload: dict[str, Any],
    *,
    repo_root: Path = REPO_ROOT,
) -> ImprovementChangeAudit:
    reported = normalize_changed_files(improvement_payload.get("changed_files"))
    actual = workspace_changed_files(workspace, repo_root=repo_root)
    allowed = tuple(path for path in actual if is_allowed_improvement_path(path))
    forbidden = tuple(path for path in actual if not is_allowed_improvement_path(path))
    actual_set = set(actual)
    reported_set = set(reported)
    try:
        git_dirty_files_after = git_diff_name_only(repo_root=repo_root)
    except RuntimeError:
        git_dirty_files_after = ()
    return ImprovementChangeAudit(
        reported_changed_files=reported,
        actual_changed_files=actual,
        allowed_changed_files=allowed,
        forbidden_changed_files=forbidden,
        unreported_changed_files=tuple(sorted(actual_set - reported_set)),
        reported_missing_files=tuple(sorted(reported_set - actual_set)),
        git_dirty_files_after=git_dirty_files_after,
        ignored_changed_files=(),
    )


def apply_workspace_changes(
    workspace: Path,
    changed_files: tuple[str, ...],
    *,
    repo_root: Path = REPO_ROOT,
) -> tuple[str, ...]:
    applied: list[str] = []
    for changed_file in changed_files:
        if not is_allowed_improvement_path(changed_file):
            continue
        source = workspace / changed_file
        target = repo_root / changed_file
        if source.exists() and source.is_file():
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, target)
        elif target.exists():
            target.unlink()
        applied.append(changed_file)
    return tuple(applied)


def write_json(path: Path, payload: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = path.with_suffix(path.suffix + ".tmp")
    with tmp_path.open("w", encoding="utf-8") as handle:
        json.dump(payload, handle, ensure_ascii=False, indent=2)
        handle.flush()
        os.fsync(handle.fileno())
    tmp_path.replace(path)


def write_bytes_atomic(path: Path, payload: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = path.with_suffix(path.suffix + ".tmp")
    with tmp_path.open("wb") as handle:
        handle.write(payload)
        handle.flush()
        os.fsync(handle.fileno())
    tmp_path.replace(path)


def restore_file_payloads(payloads: dict[Path, bytes | None]) -> tuple[str, ...]:
    errors: list[str] = []
    for path, payload in payloads.items():
        try:
            if payload is None:
                path.unlink(missing_ok=True)
            else:
                write_bytes_atomic(path, payload)
        except Exception as exc:  # pragma: no cover - defensive transaction path
            errors.append(f"{path}: {exc}")
    return tuple(errors)


def normalized_forbidden_term(value: Any) -> str:
    if not isinstance(value, str):
        return ""
    return re.sub(r"\s+", " ", value).strip()


def extract_long_spans(value: str, *, min_chars: int = 24) -> tuple[str, ...]:
    text = normalized_forbidden_term(value)
    if len(text) < min_chars:
        return ()
    spans: set[str] = set()
    for part in re.split(r"[\n。！？；;.!?]+", text):
        normalized = normalized_forbidden_term(part)
        if len(normalized) >= min_chars:
            spans.add(normalized)
    if len(text) >= min_chars:
        spans.add(text)
    return tuple(sorted(spans, key=lambda item: (len(item), item), reverse=True))


def extract_case_specific_terms(value: Any, *, min_chars: int = 6) -> tuple[str, ...]:
    if not isinstance(value, list):
        return ()
    terms = {
        normalized
        for item in value
        if (normalized := normalized_forbidden_term(item)) and len(normalized) >= min_chars
    }
    return tuple(sorted(terms))


def audit_hardcode_leaks(
    patch_text: str,
    *,
    gold_answer: str,
    case_specific_terms: Any,
    gold_min_chars: int = 24,
    case_specific_min_chars: int = 6,
) -> HardcodeAudit:
    gold_terms = extract_long_spans(gold_answer, min_chars=gold_min_chars)
    case_terms = extract_case_specific_terms(
        case_specific_terms,
        min_chars=case_specific_min_chars,
    )
    gold_leaks = tuple(term for term in gold_terms if term in patch_text)
    case_leaks = tuple(term for term in case_terms if term in patch_text)
    return HardcodeAudit(
        passed=not gold_leaks and not case_leaks,
        gold_leaks=gold_leaks,
        case_specific_leaks=case_leaks,
        checked_terms=tuple(sorted(set(gold_terms) | set(case_terms))),
    )


def is_effective_improvement(
    run: CodexRun,
    improvement_payload: dict[str, Any],
    *,
    apply_changes: bool,
    change_audit: ImprovementChangeAudit,
) -> bool:
    return (
        apply_changes
        and run.returncode == 0
        and improvement_payload.get("status") == "changed"
        and bool(change_audit.allowed_changed_files)
        and not change_audit.forbidden_changed_files
    )


def should_run_improvement(
    evaluation_run: CodexRun | None,
    evaluation_payload: dict[str, Any],
) -> bool:
    return (
        evaluation_run is not None
        and evaluation_run.returncode == 0
        and evaluation_payload.get("status") == "needs_improvement"
        and evaluation_payload.get("should_optimize") is True
        and evaluation_payload.get("worth_modifying_files", True) is not False
    )


def is_passing_evaluation(
    evaluation_run: CodexRun | None,
    evaluation_payload: dict[str, Any],
) -> bool:
    return (
        evaluation_run is not None
        and evaluation_run.returncode == 0
        and evaluation_payload.get("status") == "pass"
    )


def parse_json_response(text: str) -> dict[str, Any]:
    stripped = text.strip()
    if not stripped:
        return {}
    try:
        value = json.loads(stripped)
        return value if isinstance(value, dict) else {"value": value}
    except json.JSONDecodeError:
        pass
    match = re.search(r"\{.*\}\s*$", stripped, re.DOTALL)
    if not match:
        return {"raw": text}
    try:
        value = json.loads(match.group(0))
        return value if isinstance(value, dict) else {"value": value}
    except json.JSONDecodeError:
        return {"raw": text}


def short_text(value: Any, limit: int = 220) -> str:
    text = str(value or "").strip()
    text = re.sub(r"\s+", " ", text)
    return text if len(text) <= limit else f"{text[: limit - 3]}..."


def classify_command(command: str) -> str:
    if "readonly_odps_query.py" in command or "readonly_query.py" in command:
        return "readonly_query"
    if re.search(r"\brg\b", command):
        return "search"
    if re.search(r"\b(sed|nl|cat|head|tail)\b", command):
        return "file_read"
    if "python" in command:
        return "python"
    if command.startswith("uv ") or " uv " in command:
        return "uv"
    return "other"


def summarize_answer_events(events_path: str | Path | None) -> dict[str, Any]:
    summary: dict[str, Any] = {
        "available": False,
        "events_path": str(events_path) if events_path else "",
        "event_count": 0,
        "agent_message_count": 0,
        "command_count": 0,
        "command_kinds": {},
        "readonly_query_count": 0,
        "failed_command_count": 0,
        "failed_commands": [],
        "long_output_command_count": 0,
        "long_output_commands": [],
        "repeated_command_count": 0,
        "usage": {},
        "waste_indicators": [],
    }
    if not events_path:
        return summary
    path = Path(events_path)
    if not path.exists():
        return summary

    summary["available"] = True
    command_seen: dict[str, int] = {}
    command_kinds: dict[str, int] = {}
    failed_commands: list[dict[str, Any]] = []
    long_output_commands: list[dict[str, Any]] = []
    parse_errors = 0
    with path.open("r", encoding="utf-8") as handle:
        for raw_line in handle:
            raw_line = raw_line.strip()
            if not raw_line:
                continue
            summary["event_count"] += 1
            try:
                event = json.loads(raw_line)
            except json.JSONDecodeError:
                parse_errors += 1
                continue
            if event.get("type") == "turn.completed" and isinstance(event.get("usage"), dict):
                summary["usage"] = event["usage"]
            item = event.get("item")
            if not isinstance(item, dict):
                continue
            item_type = item.get("type")
            if item_type == "agent_message" and event.get("type") == "item.completed":
                summary["agent_message_count"] += 1
                continue
            if item_type != "command_execution" or event.get("type") != "item.completed":
                continue

            command = str(item.get("command") or "")
            status = str(item.get("status") or "")
            exit_code = item.get("exit_code")
            output_len = len(str(item.get("aggregated_output") or ""))
            kind = classify_command(command)
            command_kinds[kind] = command_kinds.get(kind, 0) + 1
            command_seen[command] = command_seen.get(command, 0) + 1
            summary["command_count"] += 1
            if kind == "readonly_query":
                summary["readonly_query_count"] += 1
            if status == "failed" or (isinstance(exit_code, int) and exit_code != 0):
                summary["failed_command_count"] += 1
                if len(failed_commands) < 8:
                    failed_commands.append(
                        {
                            "kind": kind,
                            "exit_code": exit_code,
                            "command": short_text(command, 260),
                        }
                    )
            if output_len > 12000:
                summary["long_output_command_count"] += 1
                if len(long_output_commands) < 8:
                    long_output_commands.append(
                        {
                            "kind": kind,
                            "output_chars": output_len,
                            "command": short_text(command, 260),
                        }
                    )

    repeated = sum(count - 1 for count in command_seen.values() if count > 1)
    summary["command_kinds"] = dict(sorted(command_kinds.items()))
    summary["failed_commands"] = failed_commands
    summary["long_output_commands"] = long_output_commands
    summary["repeated_command_count"] = repeated
    if parse_errors:
        summary["parse_error_count"] = parse_errors

    usage = summary.get("usage") if isinstance(summary.get("usage"), dict) else {}
    input_tokens = int(usage.get("input_tokens") or 0)
    reasoning_tokens = int(usage.get("reasoning_output_tokens") or 0)
    command_count = int(summary["command_count"])
    readonly_query_count = int(summary["readonly_query_count"])
    failed_command_count = int(summary["failed_command_count"])
    long_output_count = int(summary["long_output_command_count"])
    search_count = int(command_kinds.get("search", 0))
    indicators: list[str] = []
    if input_tokens >= 1_000_000:
        indicators.append("high_input_token_volume")
    if reasoning_tokens >= 8_000:
        indicators.append("high_reasoning_token_volume")
    if command_count >= 80:
        indicators.append("high_command_count")
    if readonly_query_count >= 25:
        indicators.append("high_readonly_query_count")
    if search_count >= 20:
        indicators.append("heavy_search_usage")
    if failed_command_count:
        indicators.append("failed_commands_present")
    if long_output_count:
        indicators.append("large_command_outputs_present")
    if repeated >= 5:
        indicators.append("repeated_commands_present")
    summary["waste_indicators"] = indicators
    return summary


def text_blob(value: Any) -> str:
    if isinstance(value, str):
        return value
    return json.dumps(value, ensure_ascii=False, sort_keys=True)


def answer_evidence_ledger_paths(
    *,
    case_dir: Path,
    answer_stem: str,
    runner_config: RunnerConfig | None,
) -> tuple[Path, Path, str]:
    """Return host path, worker path and stable reference for case_run.json."""

    relative = Path(safe_id(answer_stem)) / "case_run.json"
    host_path = case_dir / relative
    config = runner_config or RunnerConfig()
    worker_path = (
        CONTAINER_ARTIFACT_ROOT / relative
        if config.isolation == "docker"
        else host_path.resolve()
    )
    return host_path, worker_path, str(relative)


def _append_gate_blocker(blockers: list[str], blocker: str) -> None:
    if blocker not in blockers:
        blockers.append(blocker)


def _load_evidence_registry() -> dict[str, Any]:
    try:
        registry = json.loads(
            LEGACY_EVIDENCE_MECHANISM_REGISTRY.read_text(encoding="utf-8")
        )
    except (OSError, json.JSONDecodeError) as exc:
        raise ValueError(f"evidence_registry_unreadable:{type(exc).__name__}") from exc
    if not isinstance(registry, dict) or registry.get("version") != 1:
        raise ValueError("evidence_registry_unsupported")
    return registry


def _normalized_mechanism_text(value: Any) -> str:
    normalized = unicodedata.normalize("NFKC", str(value)).casefold()
    return "".join(character for character in normalized if character.isalnum())


def _matching_evidence_mechanisms(
    registry: dict[str, Any], texts: list[str]
) -> set[str]:
    normalized_text = _normalized_mechanism_text("\n".join(texts))
    matches: set[str] = set()
    mechanisms = registry.get("mechanisms")
    if not isinstance(mechanisms, dict):
        return matches
    for mechanism_id, mechanism in mechanisms.items():
        if not isinstance(mechanism, dict):
            continue
        if any(
            normalized_trigger
            and normalized_trigger in normalized_text
            for trigger in mechanism.get("triggers", [])
            if (normalized_trigger := _normalized_mechanism_text(trigger))
        ):
            matches.add(str(mechanism_id))
    return matches


def _matching_route_evidence_mechanisms(
    registry: dict[str, Any], route_id: str
) -> set[str]:
    normalized_route = str(route_id).strip()
    mechanisms = registry.get("mechanisms")
    if not normalized_route or not isinstance(mechanisms, dict):
        return set()
    return {
        str(mechanism_id)
        for mechanism_id, mechanism in mechanisms.items()
        if isinstance(mechanism, dict)
        and normalized_route
        in {str(item).strip() for item in mechanism.get("route_ids", [])}
    }


def validate_evidence_ledger_for_answer(
    ledger: dict[str, Any],
    *,
    expected_case_id: str,
    answer_status: str,
) -> list[str]:
    """Recompute the publish gate from ledger facts instead of trusting prose."""

    blockers: list[str] = []
    try:
        registry = _load_evidence_registry()
    except ValueError as exc:
        return [str(exc)]

    if ledger.get("version") != 1:
        _append_gate_blocker(blockers, "ledger_version_unsupported")
    if ledger.get("case_id") != expected_case_id:
        _append_gate_blocker(blockers, "ledger_case_id_mismatch")
    if ledger.get("phase") != "output":
        _append_gate_blocker(blockers, "ledger_phase_not_output")
    if ledger.get("conclusion_status") != answer_status:
        _append_gate_blocker(blockers, "ledger_conclusion_status_mismatch")

    mechanisms = registry.get("mechanisms")
    mechanisms = mechanisms if isinstance(mechanisms, dict) else {}
    active_mechanisms = ledger.get("active_mechanisms")
    if not isinstance(active_mechanisms, list) or any(
        not isinstance(item, str) for item in active_mechanisms
    ):
        _append_gate_blocker(blockers, "active_mechanisms_invalid")
        active_mechanisms = []
    elif len(active_mechanisms) != len(set(active_mechanisms)):
        _append_gate_blocker(blockers, "active_mechanisms_duplicated")

    target = ledger.get("target")
    trigger_parts = [str(target.get("symptom") or "")] if isinstance(target, dict) else []
    raw_trigger_slots = ledger.get("slots")
    if isinstance(raw_trigger_slots, list):
        trigger_parts.extend(
            str(slot.get("observation") or "")
            for slot in raw_trigger_slots
            if isinstance(slot, dict)
        )
    inferred_mechanisms = _matching_evidence_mechanisms(registry, trigger_parts)
    inferred_mechanisms.update(
        _matching_route_evidence_mechanisms(
            registry, str(ledger.get("route_id") or "")
        )
    )
    for mechanism_id in inferred_mechanisms:
        if mechanism_id not in active_mechanisms:
            _append_gate_blocker(
                blockers, f"triggered_mechanism_not_active:{mechanism_id}"
            )

    slot_specs: dict[str, dict[str, Any]] = {}
    universal_slots = registry.get("universal_slots")
    universal_slots = universal_slots if isinstance(universal_slots, list) else []
    for spec in universal_slots:
        if isinstance(spec, dict) and isinstance(spec.get("slot_id"), str):
            slot_specs[spec["slot_id"]] = spec
    for mechanism_id in active_mechanisms:
        mechanism = mechanisms.get(mechanism_id)
        if not isinstance(mechanism, dict):
            _append_gate_blocker(blockers, f"active_mechanism_unknown:{mechanism_id}")
            continue
        mechanism_slots = mechanism.get("slots")
        mechanism_slots = mechanism_slots if isinstance(mechanism_slots, list) else []
        for spec in mechanism_slots:
            if isinstance(spec, dict) and isinstance(spec.get("slot_id"), str):
                slot_specs[spec["slot_id"]] = spec

    raw_slots = ledger.get("slots")
    raw_slots = raw_slots if isinstance(raw_slots, list) else []
    if not isinstance(ledger.get("slots"), list):
        _append_gate_blocker(blockers, "ledger_slots_invalid")
    slots: dict[str, dict[str, Any]] = {}
    for item in raw_slots:
        if not isinstance(item, dict) or not isinstance(item.get("slot_id"), str):
            _append_gate_blocker(blockers, "ledger_slot_invalid")
            continue
        slot_id = item["slot_id"]
        if slot_id in slots:
            _append_gate_blocker(blockers, f"ledger_slot_duplicated:{slot_id}")
        slots[slot_id] = item

    for slot_id in sorted(set(slots) - set(slot_specs)):
        _append_gate_blocker(blockers, f"ledger_slot_unknown:{slot_id}")
    for slot_id, spec in slot_specs.items():
        slot = slots.get(slot_id)
        if slot is None:
            _append_gate_blocker(blockers, f"evidence_slot_missing:{slot_id}")
            continue
        status = slot.get("status")
        if status not in {"open", "confirmed", "blocked", "refuted", "not_required"}:
            _append_gate_blocker(blockers, f"evidence_slot_status_invalid:{slot_id}")
            continue
        if status != "open":
            allowed_actions = {
                str(action) for action in spec.get("allowed_actions", [])
            }
            if slot.get("action_id") not in allowed_actions:
                _append_gate_blocker(blockers, f"evidence_action_invalid:{slot_id}")
        if status == "confirmed" and not str(slot.get("artifact_ref") or "").strip():
            _append_gate_blocker(blockers, f"evidence_artifact_missing:{slot_id}")
        if status == "confirmed" and slot.get("evidence_kind") not in set(
            spec.get("allowed_evidence_kinds", [])
        ):
            _append_gate_blocker(blockers, f"evidence_kind_invalid:{slot_id}")
        if status == "confirmed":
            for dependency in spec.get("depends_on", []):
                dependency_id = str(dependency)
                if slots.get(dependency_id, {}).get("status") != "confirmed":
                    _append_gate_blocker(
                        blockers,
                        f"evidence_dependency_not_confirmed:{slot_id}:{dependency_id}",
                    )

    object_query_artifacts: dict[str, str] = {}
    for slot_id, slot in slots.items():
        artifact_ref = str(slot.get("artifact_ref") or "").strip()
        if slot.get("evidence_kind") != "object_query" or not artifact_ref:
            continue
        previous_slot = object_query_artifacts.get(artifact_ref)
        if previous_slot and previous_slot != slot_id:
            _append_gate_blocker(
                blockers,
                f"query_artifact_reused:{previous_slot}:{slot_id}",
            )
        object_query_artifacts[artifact_ref] = slot_id

    phase_artifacts = ledger.get("phase_artifacts")
    phase_artifacts = phase_artifacts if isinstance(phase_artifacts, dict) else {}
    phase_summaries = ledger.get("phase_summaries")
    phase_summaries = phase_summaries if isinstance(phase_summaries, dict) else {}
    hypotheses = ledger.get("hypotheses")
    hypotheses = hypotheses if isinstance(hypotheses, list) else []
    if answer_status == "confirmed":
        for slot_id in slot_specs:
            if slots.get(slot_id, {}).get("status") != "confirmed":
                _append_gate_blocker(
                    blockers, f"evidence_slot_not_confirmed:{slot_id}"
                )
        root_slot = slots.get("root_trigger_fact", {})
        shallow_kinds = {
            str(item) for item in registry.get("shallow_root_fact_kinds", [])
        }
        root_fact_kind = str(root_slot.get("fact_kind") or "unknown")
        root_observation = str(root_slot.get("observation") or "")
        changed_object = str(root_slot.get("changed_object") or "").strip()
        before_value = str(root_slot.get("before_value") or "").strip()
        after_value = str(root_slot.get("after_value") or "").strip()
        if not changed_object or not before_value or not after_value:
            _append_gate_blocker(blockers, "root_trigger_delta_missing")
        elif before_value == after_value:
            _append_gate_blocker(blockers, "root_trigger_before_equals_after")
        elif SHALLOW_ROOT_VALUE_RE.fullmatch(before_value) or SHALLOW_ROOT_VALUE_RE.fullmatch(
            after_value
        ):
            _append_gate_blocker(blockers, "root_trigger_delta_is_shallow_value")
        if root_fact_kind in shallow_kinds | {"", "unknown"}:
            _append_gate_blocker(blockers, "root_trigger_is_shallow_or_unknown")
        elif SHALLOW_ROOT_OBSERVATION_RE.search(changed_object):
            _append_gate_blocker(blockers, "root_trigger_changed_object_is_shallow")
        elif SHALLOW_ROOT_OBSERVATION_RE.search(root_observation):
            _append_gate_blocker(blockers, "root_trigger_observation_is_shallow")
        if any(
            isinstance(item, dict) and item.get("disposition") == "pending"
            for item in hypotheses
        ):
            _append_gate_blocker(blockers, "competing_hypothesis_pending")
        if not any(
            isinstance(item, dict)
            and item.get("disposition") in {"selected", "refuted"}
            for item in hypotheses
        ):
            _append_gate_blocker(blockers, "challenge_hypothesis_audit_missing")
        for phase in ("investigation", "challenge", "draft", "review"):
            if not str(phase_artifacts.get(phase) or "").strip():
                _append_gate_blocker(blockers, f"phase_artifact_missing:{phase}")
            if not str(phase_summaries.get(phase) or "").strip():
                _append_gate_blocker(blockers, f"phase_summary_missing:{phase}")
    elif answer_status in {"pending", "blocked"}:
        if slots.get("actual_result", {}).get("status") not in {
            "confirmed",
            "blocked",
        }:
            _append_gate_blocker(blockers, "actual_result_not_checked_or_blocked")
        for mechanism_id in active_mechanisms:
            mechanism = mechanisms.get(mechanism_id)
            if not isinstance(mechanism, dict):
                continue
            for spec in mechanism.get("slots", []):
                if not isinstance(spec, dict) or spec.get("required_for_close") is not True:
                    continue
                slot_id = str(spec.get("slot_id") or "")
                if slots.get(slot_id, {}).get("status") not in {"confirmed", "blocked"}:
                    _append_gate_blocker(
                        blockers,
                        f"evidence_slot_not_checked_or_blocked:{slot_id}",
                    )
        if not str(ledger.get("failure_boundary") or "").strip():
            _append_gate_blocker(blockers, "failure_boundary_missing")
        if not str(phase_artifacts.get("review") or "").strip():
            _append_gate_blocker(blockers, "phase_artifact_missing:review")
        if not str(phase_summaries.get("review") or "").strip():
            _append_gate_blocker(blockers, "phase_summary_missing:review")
    else:
        _append_gate_blocker(blockers, "answer_status_invalid")

    if ledger.get("close_allowed") is not True:
        _append_gate_blocker(blockers, "ledger_close_allowed_false")
    stop_blockers = ledger.get("stop_blockers")
    if not isinstance(stop_blockers, list):
        _append_gate_blocker(blockers, "ledger_stop_blockers_invalid")
    elif stop_blockers:
        _append_gate_blocker(blockers, "ledger_reports_stop_blockers")
    allowed_next_actions = ledger.get("allowed_next_actions")
    if not isinstance(allowed_next_actions, list) or allowed_next_actions:
        _append_gate_blocker(blockers, "ledger_has_remaining_actions")
    return blockers


def _resolve_ledger_artifact_ref(ref: str, *, ledger_path: Path) -> Path | None:
    text = ref.strip()
    if not text or "\x00" in text:
        return None
    artifact_root = ledger_path.parent.resolve()
    container_prefix = f"{CONTAINER_ARTIFACT_ROOT}/"
    if text.startswith(container_prefix):
        relative = Path(text[len(container_prefix) :])
        if relative.is_absolute() or ".." in relative.parts:
            return None
        candidate = artifact_root / relative
    else:
        raw_candidate = Path(text)
        if raw_candidate.is_absolute():
            candidate = raw_candidate
        else:
            if ".." in raw_candidate.parts:
                return None
            candidate = artifact_root / raw_candidate

    try:
        lexical_relative = candidate.relative_to(artifact_root)
    except ValueError:
        return None
    cursor = artifact_root
    for part in lexical_relative.parts:
        cursor = cursor / part
        if cursor.is_symlink():
            return None
    resolved = candidate.resolve(strict=False)
    if resolved != artifact_root and not resolved.is_relative_to(artifact_root):
        return None
    return resolved


def _resolve_code_evidence_ref(ref: str) -> tuple[Path, int] | None:
    """Resolve the required ``path:line`` code citation inside the repo."""

    matched = re.fullmatch(r"(.+):(\d+)", ref.strip())
    if not matched:
        return None
    path_text, line_text = matched.groups()
    container_prefix = f"{CONTAINER_REPO_ROOT}/"
    if path_text.startswith(container_prefix):
        relative = Path(path_text[len(container_prefix) :])
        if relative.is_absolute() or ".." in relative.parts:
            return None
        candidate = REPO_ROOT / relative
    else:
        candidate = Path(path_text)
        if not candidate.is_absolute():
            if ".." in candidate.parts:
                return None
            candidate = REPO_ROOT / candidate
    resolved = candidate.resolve(strict=False)
    repo_root = REPO_ROOT.resolve()
    if resolved != repo_root and not resolved.is_relative_to(repo_root):
        return None
    line = int(line_text)
    if line < 1:
        return None
    return candidate, line


def _query_sql_safety_blocker(sql: Any) -> str | None:
    if not isinstance(sql, str) or not sql.strip():
        return "query_artifact_sql_missing"
    without_block = re.sub(r"/\*.*?\*/", " ", sql, flags=re.S)
    without_comments = "\n".join(
        line.split("--", 1)[0] for line in without_block.splitlines()
    )
    statements = [part.strip() for part in without_comments.split(";") if part.strip()]
    if len(statements) != 1:
        return "query_artifact_sql_statement_count_invalid"
    normalized = re.sub(r"\s+", " ", statements[0]).strip().lower()
    if not normalized.startswith(("select ", "with ")):
        return "query_artifact_sql_not_readonly"
    if re.search(
        r"\b(insert|overwrite|update|delete|merge|drop|truncate|create|alter|grant|"
        r"revoke|write|put|add\s+file|set)\b",
        normalized,
    ):
        return "query_artifact_sql_forbidden_keyword"
    if not re.search(
        r"\b(ds\s*(=|between|in|like)|substr\s*\(\s*ds\s*,|max_pt\s*\()",
        normalized,
    ):
        return "query_artifact_sql_partition_missing"
    if not re.search(r"\blimit\s+\d+\b", normalized):
        return "query_artifact_sql_limit_missing"
    return None


def _query_object_binding_blockers(
    sql: str, *, ledger: dict[str, Any], slot_id: str
) -> list[str]:
    """Require generic query artifacts to mention the case's stable object keys."""

    clean_sql = re.sub(r"/\*.*?\*/", " ", sql, flags=re.S)
    clean_sql = "\n".join(line.split("--", 1)[0] for line in clean_sql.splitlines())
    target = ledger.get("target") if isinstance(ledger.get("target"), dict) else {}
    blockers: list[str] = []
    material = str(target.get("material") or "").strip()
    if material and re.fullmatch(r"[A-Za-z0-9_-]+", material) and material not in clean_sql:
        blockers.append(f"query_artifact_material_not_bound:{slot_id}")
    store = str(target.get("store") or "").strip()
    if store and re.fullmatch(r"[A-Za-z0-9_-]+", store) and store not in clean_sql:
        blockers.append(f"query_artifact_store_not_bound:{slot_id}")
    dates = target.get("business_dates")
    date_tokens: set[str] = set()
    if isinstance(dates, list):
        for value in dates:
            raw = str(value).strip()
            digits = re.sub(r"\D", "", raw)
            if raw:
                date_tokens.add(raw)
            if len(digits) >= 8:
                date_tokens.add(digits[:8])
    if date_tokens and not any(token in clean_sql for token in date_tokens):
        blockers.append(f"query_artifact_date_not_bound:{slot_id}")
    return blockers


def validate_persisted_ledger_artifacts(
    ledger: dict[str, Any], *, ledger_path: Path
) -> list[str]:
    """Check that evidence frozen outside the model context actually persisted."""

    blockers: list[str] = []
    try:
        registry = _load_evidence_registry()
    except ValueError as exc:
        registry = {}
        _append_gate_blocker(blockers, str(exc))
    active_mechanisms = {
        str(value) for value in ledger.get("active_mechanisms", [])
    }
    query_artifact_ids: dict[str, str] = {}
    for slot in ledger.get("slots", []):
        if not isinstance(slot, dict) or slot.get("evidence_kind") != "object_query":
            continue
        ref = str(slot.get("artifact_ref") or "").strip()
        if not ref:
            continue
        slot_id = str(slot.get("slot_id") or "unknown")
        label = f"query:{slot_id}"
        resolved = _resolve_ledger_artifact_ref(ref, ledger_path=ledger_path)
        if resolved is None:
            _append_gate_blocker(blockers, f"artifact_ref_outside_allowed_roots:{label}")
            continue
        if resolved.is_symlink():
            _append_gate_blocker(blockers, f"artifact_symlink_rejected:{label}")
            continue
        if not resolved.is_file():
            _append_gate_blocker(blockers, f"artifact_missing:{label}")
            continue
        try:
            if resolved.stat().st_size > MAX_EVIDENCE_QUERY_BYTES:
                _append_gate_blocker(blockers, f"query_artifact_too_large:{slot_id}")
                continue
            payload = json.loads(resolved.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            _append_gate_blocker(blockers, f"query_artifact_unreadable:{slot_id}")
            continue
        if not isinstance(payload, dict) or payload.get("kind") != "readonly_object_query":
            _append_gate_blocker(blockers, f"query_artifact_kind_invalid:{slot_id}")
            continue
        artifact_id = str(payload.get("artifact_id") or "").strip()
        if not artifact_id:
            _append_gate_blocker(blockers, f"query_artifact_id_missing:{slot_id}")
        elif artifact_id in query_artifact_ids:
            _append_gate_blocker(
                blockers,
                f"query_artifact_id_reused:{query_artifact_ids[artifact_id]}:{slot_id}",
            )
        else:
            query_artifact_ids[artifact_id] = slot_id
        try:
            raw_row_count = payload.get("row_count")
            if isinstance(raw_row_count, bool):
                raise ValueError("boolean row_count")
            row_count = int(raw_row_count)
        except (TypeError, ValueError):
            _append_gate_blocker(blockers, f"query_artifact_row_count_invalid:{slot_id}")
        else:
            rows = payload.get("rows")
            if row_count < 0:
                _append_gate_blocker(blockers, f"query_artifact_row_count_invalid:{slot_id}")
            elif not isinstance(rows, list) or any(
                not isinstance(row, dict) for row in rows
            ):
                _append_gate_blocker(blockers, f"query_artifact_rows_invalid:{slot_id}")
            elif row_count != len(rows):
                _append_gate_blocker(blockers, f"query_artifact_row_count_mismatch:{slot_id}")
            elif slot_id != "actual_result" and row_count == 0:
                _append_gate_blocker(blockers, f"query_artifact_empty:{slot_id}")
        sql = payload.get("sql")
        sql_blocker = _query_sql_safety_blocker(sql)
        if sql_blocker:
            _append_gate_blocker(blockers, f"{sql_blocker}:{slot_id}")
        elif isinstance(sql, str):
            for blocker in _query_object_binding_blockers(
                sql, ledger=ledger, slot_id=slot_id
            ):
                _append_gate_blocker(blockers, blocker)
        rows_for_triggers = payload.get("rows")
        if isinstance(rows_for_triggers, list):
            triggered = _matching_evidence_mechanisms(
                registry,
                [json.dumps(rows_for_triggers, ensure_ascii=False, default=str)],
            )
            for mechanism_id in sorted(triggered - active_mechanisms):
                _append_gate_blocker(
                    blockers,
                    f"query_triggered_mechanism_not_active:{mechanism_id}",
                )

    for slot in ledger.get("slots", []):
        if not isinstance(slot, dict) or slot.get("evidence_kind") != "code":
            continue
        slot_id = str(slot.get("slot_id") or "unknown")
        parsed = _resolve_code_evidence_ref(str(slot.get("artifact_ref") or ""))
        if parsed is None:
            _append_gate_blocker(blockers, f"code_artifact_ref_invalid:{slot_id}")
            continue
        code_path, line = parsed
        if code_path.is_symlink() or not code_path.is_file():
            _append_gate_blocker(blockers, f"code_artifact_missing:{slot_id}")
            continue
        try:
            line_count = sum(
                1 for _ in code_path.open("r", encoding="utf-8", errors="replace")
            )
        except OSError:
            _append_gate_blocker(blockers, f"code_artifact_unreadable:{slot_id}")
            continue
        if line > line_count:
            _append_gate_blocker(blockers, f"code_artifact_line_invalid:{slot_id}")

    phase_refs: list[tuple[str, str]] = []
    phase_artifacts = ledger.get("phase_artifacts")
    if isinstance(phase_artifacts, dict):
        for phase in ("investigation", "challenge", "draft", "review"):
            ref = str(phase_artifacts.get(phase) or "").strip()
            if ref:
                phase_refs.append((f"phase:{phase}", ref))

    phase_identities: dict[tuple[int, int], str] = {}
    for label, ref in phase_refs:
        resolved = _resolve_ledger_artifact_ref(ref, ledger_path=ledger_path)
        if resolved is None:
            _append_gate_blocker(blockers, f"artifact_ref_outside_allowed_roots:{label}")
        elif resolved.is_symlink():
            _append_gate_blocker(blockers, f"artifact_symlink_rejected:{label}")
        elif not resolved.is_file():
            _append_gate_blocker(blockers, f"artifact_missing:{label}")
        else:
            stat_result = resolved.stat()
            identity = (stat_result.st_dev, stat_result.st_ino)
            if identity in phase_identities:
                _append_gate_blocker(
                    blockers,
                    f"phase_artifact_reused:{phase_identities[identity]}:{label}",
                )
            else:
                phase_identities[identity] = label
    return blockers


def validate_case_run_for_answer(
    manifest: dict[str, Any],
    *,
    expected_case_id: str,
    answer_status: str,
) -> list[str]:
    """Validate the v2 script-managed manifest without trusting answer prose."""

    blockers: list[str] = []
    if manifest.get("version") != 2:
        return ["case_run_version_unsupported"]
    if manifest.get("case_id") != expected_case_id:
        _append_gate_blocker(blockers, "case_run_case_id_mismatch")
    final_status = manifest.get("final_status")
    if final_status not in {"not_ready", "ready_pending", "ready_confirmed"}:
        _append_gate_blocker(blockers, "case_run_final_status_invalid")
    steps = manifest.get("steps")
    if not isinstance(steps, list):
        return [*blockers, "case_run_steps_invalid"]
    for step in steps:
        if not isinstance(step, dict) or not step.get("required"):
            continue
        step_id = str(step.get("step_id") or "unknown")
        attempts = step.get("attempt_refs")
        if not isinstance(attempts, list) or not attempts:
            _append_gate_blocker(blockers, f"required_step_not_attempted:{step_id}")
        if step.get("status") not in {"succeeded", "empty_confirmed", "failed"}:
            _append_gate_blocker(blockers, f"required_step_not_terminal:{step_id}")
        diagnostics = step.get("diagnostic_refs")
        if step.get("status") == "empty_confirmed" and (
            not isinstance(diagnostics, list) or len(diagnostics) < 3
        ):
            _append_gate_blocker(blockers, f"empty_step_not_diagnosed:{step_id}")
    if answer_status == "confirmed" and final_status != "ready_confirmed":
        _append_gate_blocker(blockers, "case_run_not_ready_confirmed")
    analysis = manifest.get("analysis")
    if answer_status == "confirmed" and (
        not isinstance(analysis, dict) or analysis.get("status") != "confirmed"
    ):
        _append_gate_blocker(blockers, "case_run_analysis_not_confirmed")
    if answer_status == "confirmed" and isinstance(analysis, dict):
        reasons = analysis.get("reasons")
        if not isinstance(reasons, list) or not reasons:
            _append_gate_blocker(blockers, "case_run_confirmed_reasons_missing")
        else:
            for index, reason in enumerate(reasons):
                if not isinstance(reason, dict) or any(
                    not str(reason.get(key) or "").strip()
                    for key in ("changed_object", "before_value", "after_value", "causal_chain")
                ):
                    _append_gate_blocker(
                        blockers, f"case_run_confirmed_change_fact_missing:{index}"
                    )
                elif str(reason.get("before_value")).strip() == str(
                    reason.get("after_value")
                ).strip():
                    _append_gate_blocker(
                        blockers, f"case_run_confirmed_change_fact_unchanged:{index}"
                    )
    return blockers


def enforce_host_evidence_gate(
    answer_payload: dict[str, Any],
    *,
    expected_case_id: str,
    ledger_path: Path,
    original_status_override: str | None = None,
) -> tuple[dict[str, Any], dict[str, Any]]:
    """Fail closed for confirmed answers whose persisted ledger is incomplete."""

    accepted = copy.deepcopy(answer_payload)
    payload_status = str(accepted.get("status") or "")
    original_status = (
        original_status_override
        if original_status_override in {"confirmed", "pending", "blocked"}
        else payload_status
    )
    blockers: list[str] = []
    gate = accepted.get("evidence_gate")
    ledger_ref = (
        gate.get("manifest_ref") or gate.get("ledger_ref")
        if isinstance(gate, dict)
        else None
    )
    accepted_refs = {
        ledger_path.name,
        str(Path(ledger_path.parent.name) / ledger_path.name),
        str(ledger_path),
        str(ledger_path.resolve()),
        str(CONTAINER_ARTIFACT_ROOT / ledger_path.parent.name / ledger_path.name),
    }
    if not isinstance(ledger_ref, str) or ledger_ref not in accepted_refs:
        _append_gate_blocker(blockers, "ledger_ref_mismatch")

    ledger: dict[str, Any] | None = None
    if ledger_path.is_symlink():
        _append_gate_blocker(blockers, "ledger_symlink_rejected")
    elif not ledger_path.is_file():
        _append_gate_blocker(blockers, "ledger_artifact_missing")
    else:
        try:
            size = ledger_path.stat().st_size
            if size > MAX_EVIDENCE_LEDGER_BYTES:
                _append_gate_blocker(blockers, "ledger_artifact_too_large")
            else:
                value = json.loads(ledger_path.read_text(encoding="utf-8"))
                if isinstance(value, dict):
                    ledger = value
                else:
                    _append_gate_blocker(blockers, "ledger_json_not_object")
        except (OSError, json.JSONDecodeError):
            _append_gate_blocker(blockers, "ledger_artifact_unreadable")
    if ledger is not None:
        if ledger.get("version") == 2:
            for blocker in validate_case_run_for_answer(
                ledger,
                expected_case_id=expected_case_id,
                answer_status=original_status,
            ):
                _append_gate_blocker(blockers, blocker)
            if isinstance(gate, dict) and gate.get("final_status") != ledger.get(
                "final_status"
            ):
                _append_gate_blocker(blockers, "case_run_final_status_mismatch")
        else:
            for blocker in validate_evidence_ledger_for_answer(
                ledger,
                expected_case_id=expected_case_id,
                answer_status=original_status,
            ):
                _append_gate_blocker(blockers, blocker)
            for blocker in validate_persisted_ledger_artifacts(
                ledger,
                ledger_path=ledger_path,
            ):
                _append_gate_blocker(blockers, blocker)
        if original_status == "confirmed" and ledger.get("version") != 2:
            root_slot = next(
                (
                    slot
                    for slot in ledger.get("slots", [])
                    if isinstance(slot, dict)
                    and slot.get("slot_id") == "root_trigger_fact"
                ),
                {},
            )
            expected_binding = {
                "root_slot_id": "root_trigger_fact",
                "root_changed_object": str(root_slot.get("changed_object") or ""),
                "root_before_value": str(root_slot.get("before_value") or ""),
                "root_after_value": str(root_slot.get("after_value") or ""),
            }
            if not isinstance(gate, dict) or any(
                str(gate.get(key) or "") != value
                for key, value in expected_binding.items()
            ):
                _append_gate_blocker(blockers, "answer_root_binding_mismatch")
            conclusion_text = text_blob(
                {
                    "answer": accepted.get("answer"),
                    "reasons": accepted.get("reasons"),
                }
            )
            if any(
                value and value not in conclusion_text
                for key, value in expected_binding.items()
                if key != "root_slot_id"
            ):
                _append_gate_blocker(blockers, "answer_root_fact_not_stated")

    if blockers and original_status in {"confirmed", "pending", "blocked"}:
        accepted["status"] = "pending" if original_status == "confirmed" else "blocked"
        for reason in accepted.get("reasons", []):
            if isinstance(reason, dict) and reason.get("status") == "confirmed":
                reason["status"] = "pending"
        boundary = "宿主证据门禁未通过：" + "、".join(blockers)
        accepted["failure_boundary"] = boundary
        answer_prefix = (
            "待确认（宿主证据门禁未通过）："
            if original_status == "confirmed"
            else "已阻断（宿主证据门禁未通过）："
        )
        current_answer = str(accepted.get("answer") or "").strip()
        if not current_answer.startswith(answer_prefix):
            accepted["answer"] = answer_prefix + current_answer
        existing_validation = str(accepted.get("next_validation") or "").strip()
        accepted["next_validation"] = (
            "补齐并通过机器可读证据台账后再确认。"
            + (f" 原验证项：{existing_validation}" if existing_validation else "")
        )

    report = {
        "verdict": "fail" if blockers else "pass",
        "original_status": original_status,
        "accepted_status": str(accepted.get("status") or ""),
        "ledger_path": str(ledger_path),
        "blockers": blockers,
    }
    return accepted, report


def evaluate_locally(case: BenchmarkCase, answer_payload: dict[str, Any]) -> dict[str, Any]:
    answer_text = text_blob(answer_payload)
    missing_terms = [term for term in case.must_include if term not in answer_text]
    missing_files = [path for path in case.expected_files if path not in answer_text]
    score_parts = []
    if case.must_include:
        score_parts.append(1 - len(missing_terms) / len(case.must_include))
    if case.expected_files:
        score_parts.append(1 - len(missing_files) / len(case.expected_files))
    score = sum(score_parts) / len(score_parts) if score_parts else None
    return {
        "case_id": case.case_id,
        "score": score,
        "missing_terms": missing_terms,
        "missing_files": missing_files,
        "has_subject_code_ref": "knowledge/code/" in answer_text,
        "answer_chars": len(answer_text),
    }


def parse_float(value: Any) -> float | None:
    if value is None:
        return None
    try:
        return float(str(value).strip())
    except ValueError:
        return None


def parse_datetime(value: Any) -> dt.datetime | None:
    if not isinstance(value, str) or not value.strip():
        return None
    normalized = value.strip().replace("/", "-")
    for fmt in ("%Y-%m-%d %H:%M:%S", "%Y-%m-%d", "%Y%m%d%H%M%S", "%Y%m%d"):
        try:
            return dt.datetime.strptime(normalized, fmt)
        except ValueError:
            continue
    return None


def infer_first_check_layer(case_prompt: str, object_values: dict[str, Any]) -> str:
    text = f"{case_prompt}\n{text_blob(object_values)}"
    sales_num = parse_float(object_values.get("sales_num"))
    downstream_sales = parse_float(
        object_values.get("downstream_sales_num")
        or object_values.get("display_sales_num")
        or object_values.get("shown_sales_num")
    )
    if ("销量" in text or "流水" in text) and sales_num is not None:
        if sales_num != 0 and (downstream_sales == 0 or "为0" in text or "为 0" in text):
            if abs(sales_num) >= 100000:
                return "downstream_write_push"
            return "purchase_sales_output"

    start_time = parse_datetime(
        object_values.get("consume_start_time") or object_values.get("start_time")
    )
    end_time = parse_datetime(object_values.get("consume_end_time") or object_values.get("end_time"))
    if "消耗品" in text and start_time and end_time:
        interval_days = (end_time - start_time).total_seconds() / 86400
        if 3 <= interval_days <= 7:
            return "consume_short_inventory_window"
        return "consume_inventory_window"

    return "unknown"


def append_jsonl(path: Path, payload: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(payload, ensure_ascii=False, sort_keys=True))
        handle.write("\n")


def write_jsonl_atomic(path: Path, rows: list[dict[str, Any]]) -> None:
    """Atomically replace a JSONL file.

    Collection workers may finish out of order and resume may replay a completed
    case.  Replacing the file atomically keeps readers from observing a partial
    rewrite while allowing the host to maintain one logical row per key.
    """

    path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = path.with_suffix(path.suffix + ".tmp")
    with tmp_path.open("w", encoding="utf-8") as handle:
        for row in rows:
            handle.write(json.dumps(row, ensure_ascii=False, sort_keys=True))
            handle.write("\n")
    tmp_path.replace(path)


def upsert_jsonl(
    path: Path,
    payload: dict[str, Any],
    *,
    key_fields: tuple[str, ...] = ("case_id",),
) -> None:
    """Insert or replace one logical JSONL record by a stable non-empty key."""

    key = tuple(str(payload.get(field) or "").strip() for field in key_fields)
    if not all(key):
        raise ValueError(
            f"JSONL upsert key cannot be empty: fields={key_fields}, key={key}"
        )
    rows = read_jsonl(path)
    replacement_index: int | None = None
    duplicate_indexes: list[int] = []
    for index, row in enumerate(rows):
        row_key = tuple(str(row.get(field) or "").strip() for field in key_fields)
        if row_key != key:
            continue
        if replacement_index is None:
            replacement_index = index
        else:
            duplicate_indexes.append(index)
    if replacement_index is None:
        rows.append(payload)
    else:
        rows[replacement_index] = payload
        for index in reversed(duplicate_indexes):
            rows.pop(index)
    write_jsonl_atomic(path, rows)


def dedupe_jsonl_rows(
    rows: list[dict[str, Any]],
    *,
    key_fields: tuple[str, ...] = ("case_id",),
) -> list[dict[str, Any]]:
    """Keep the latest row for each non-empty logical key, deterministically."""

    latest: dict[tuple[str, ...], dict[str, Any]] = {}
    order: list[tuple[str, ...]] = []
    anonymous: list[dict[str, Any]] = []
    for row in rows:
        key = tuple(str(row.get(field) or "").strip() for field in key_fields)
        if not all(key):
            anonymous.append(row)
            continue
        if key not in latest:
            order.append(key)
        latest[key] = row
    return [latest[key] for key in order] + anonymous


def remove_jsonl_key(
    path: Path,
    *,
    key_fields: tuple[str, ...],
    key: tuple[str, ...],
) -> None:
    if not path.exists():
        return
    rows = [
        row
        for row in read_jsonl(path)
        if tuple(str(row.get(field) or "").strip() for field in key_fields) != key
    ]
    write_jsonl_atomic(path, rows)


def read_jsonl(path: Path) -> list[dict[str, Any]]:
    if not path.exists():
        return []
    rows: list[dict[str, Any]] = []
    with path.open("r", encoding="utf-8") as handle:
        for line in handle:
            text = line.strip()
            if not text:
                continue
            try:
                payload = json.loads(text)
            except json.JSONDecodeError:
                continue
            if isinstance(payload, dict):
                rows.append(payload)
    return rows


def read_simple_failure_mechanisms_yaml(path: Path = DEFAULT_FAILURE_MECHANISMS_PATH) -> dict[str, Any]:
    if not path.exists():
        return {}
    mechanisms: dict[str, dict[str, Any]] = {}
    current_key = ""
    current_list = ""
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        if not raw_line.strip() or raw_line.lstrip().startswith("#"):
            continue
        if not raw_line.startswith(" ") and raw_line.endswith(":"):
            current_key = raw_line[:-1].strip()
            mechanisms[current_key] = {
                "description": "",
                "valid_turn_types": [],
                "aliases": [],
            }
            current_list = ""
            continue
        if not current_key:
            continue
        stripped = raw_line.strip()
        if stripped.endswith(":"):
            current_list = stripped[:-1]
            mechanisms[current_key].setdefault(current_list, [])
            continue
        if stripped.startswith("- ") and current_list:
            mechanisms[current_key].setdefault(current_list, []).append(stripped[2:].strip())
            continue
        if ":" in stripped:
            name, value = stripped.split(":", 1)
            mechanisms[current_key][name.strip()] = value.strip().strip('"')
            current_list = ""
    return mechanisms


def failure_mechanism_alias_map(
    mechanisms: dict[str, Any] | None = None,
) -> dict[str, str]:
    payload = mechanisms if mechanisms is not None else read_simple_failure_mechanisms_yaml()
    alias_map: dict[str, str] = {}
    for key, spec in payload.items():
        normalized_key = stable_cluster_key(key)
        alias_map[normalized_key] = normalized_key
        if isinstance(spec, dict):
            for alias in string_list(spec.get("aliases")):
                alias_map[stable_cluster_key(alias)] = normalized_key
    return alias_map


def normalize_failure_mechanism_key(value: Any) -> tuple[str, str]:
    proposed = stable_cluster_key(value)
    if not proposed or proposed == "unknown_failure":
        return GENERIC_PROPOSED_FAILURE_MECHANISM, ""
    alias_map = failure_mechanism_alias_map()
    canonical = alias_map.get(proposed)
    if canonical:
        return canonical, ""
    if proposed == GENERIC_PROPOSED_FAILURE_MECHANISM:
        return GENERIC_PROPOSED_FAILURE_MECHANISM, ""
    return GENERIC_PROPOSED_FAILURE_MECHANISM, proposed


def normalize_failure_mechanism_fields(
    raw_key: Any,
    raw_proposed_key: Any = "",
) -> dict[str, str]:
    """Normalize a mechanism without collapsing distinct proposed mechanisms.

    The evaluator intentionally emits a generic sentinel for a new mechanism and
    puts the concrete candidate in ``proposed_failure_mechanism_key``.  The old
    host normalized only the sentinel, which made every new mechanism share one
    cluster.  Known aliases still collapse to their canonical key; unknown keys
    retain a namespaced, concrete host cluster key.
    """

    raw = stable_cluster_key(raw_key)
    proposed = stable_cluster_key(raw_proposed_key)
    if proposed in {"unknown_failure", GENERIC_PROPOSED_FAILURE_MECHANISM}:
        proposed = ""

    candidate = proposed if raw == GENERIC_PROPOSED_FAILURE_MECHANISM else raw
    if candidate and candidate != "unknown_failure":
        canonical = failure_mechanism_alias_map().get(candidate)
        if canonical:
            return {
                "failure_mechanism_key": canonical,
                "proposed_failure_mechanism_key": "",
                "cluster_key": canonical,
                "mechanism_kind": "known",
            }

    if raw != GENERIC_PROPOSED_FAILURE_MECHANISM:
        normalized, inferred_proposed = normalize_failure_mechanism_key(raw)
        if normalized != GENERIC_PROPOSED_FAILURE_MECHANISM:
            return {
                "failure_mechanism_key": normalized,
                "proposed_failure_mechanism_key": "",
                "cluster_key": normalized,
                "mechanism_kind": "known",
            }
        candidate = proposed or inferred_proposed

    if candidate and candidate not in {
        "unknown_failure",
        GENERIC_PROPOSED_FAILURE_MECHANISM,
    }:
        return {
            "failure_mechanism_key": GENERIC_PROPOSED_FAILURE_MECHANISM,
            "proposed_failure_mechanism_key": candidate,
            "cluster_key": f"{PROPOSED_CLUSTER_PREFIX}{candidate}",
            "mechanism_kind": "proposed",
        }
    return {
        "failure_mechanism_key": GENERIC_PROPOSED_FAILURE_MECHANISM,
        "proposed_failure_mechanism_key": "",
        "cluster_key": "",
        "mechanism_kind": "unresolved_proposed",
    }


def failure_mechanism_prompt_block() -> str:
    mechanisms = read_simple_failure_mechanisms_yaml()
    if not mechanisms:
        return "未配置 failure mechanism 枚举；若发现新机制，写 proposed_new_failure_mechanism。"
    lines = []
    for key, spec in mechanisms.items():
        description = spec.get("description", "") if isinstance(spec, dict) else ""
        turn_types = ", ".join(string_list(spec.get("valid_turn_types")) if isinstance(spec, dict) else [])
        lines.append(f"- {key}: {description} valid_turn_types=[{turn_types}]")
    return "\n".join(lines)


def excel_column_name(index: int) -> str:
    name = ""
    while index > 0:
        index, remainder = divmod(index - 1, 26)
        name = chr(65 + remainder) + name
    return name


def excel_cell_text(value: Any) -> str:
    if value is None:
        return ""
    if isinstance(value, (dict, list, tuple)):
        return json.dumps(value, ensure_ascii=False)
    return str(value)


def clean_excel_xml_text(value: str) -> str:
    return "".join(
        char
        for char in value
        if char in "\t\n\r" or ord(char) >= 0x20
    )


def write_simple_xlsx(path: Path, headers: list[str], rows: list[dict[str, Any]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet_rows = []
    for row_index, values in enumerate(
        [dict(zip(headers, headers, strict=False))]
        + [{header: row.get(header, "") for header in headers} for row in rows],
        1,
    ):
        cells = []
        for column_index, header in enumerate(headers, 1):
            cell_ref = f"{excel_column_name(column_index)}{row_index}"
            value = xml_escape(clean_excel_xml_text(excel_cell_text(values.get(header, ""))))
            cells.append(f'<c r="{cell_ref}" t="inlineStr"><is><t>{value}</t></is></c>')
        sheet_rows.append(f'<row r="{row_index}">{"".join(cells)}</row>')

    sheet_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        "<sheetData>"
        + "".join(sheet_rows)
        + "</sheetData></worksheet>"
    )
    workbook_xml = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets><sheet name="manual_optimizations" sheetId="1" r:id="rId1"/></sheets>'
        "</workbook>"
    )
    workbook_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
        'Target="worksheets/sheet1.xml"/></Relationships>'
    )
    root_rels = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" '
        'Target="xl/workbook.xml"/></Relationships>'
    )
    content_types = (
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" '
        'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" '
        'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        "</Types>"
    )
    with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("[Content_Types].xml", content_types)
        archive.writestr("_rels/.rels", root_rels)
        archive.writestr("xl/workbook.xml", workbook_xml)
        archive.writestr("xl/_rels/workbook.xml.rels", workbook_rels)
        archive.writestr("xl/worksheets/sheet1.xml", sheet_xml)


MANUAL_OPTIMIZATION_EXCEL_HEADERS = [
    "case_id",
    "row_number",
    "case_prompt",
    "tags",
    "reason",
    "final_score",
    "last_run_status",
    "attempt_count",
    "max_improvement_rounds",
    "case_dir",
    "optimization_audit",
]


def append_manual_optimization_record(output_dir: Path, payload: dict[str, Any]) -> Path:
    jsonl_path = output_dir / "manual_optimizations.jsonl"
    append_jsonl(jsonl_path, payload)
    xlsx_path = output_dir / "manual_optimizations.xlsx"
    write_simple_xlsx(
        xlsx_path,
        MANUAL_OPTIMIZATION_EXCEL_HEADERS,
        read_jsonl(jsonl_path),
    )
    return xlsx_path


def safe_id(value: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9_.-]+", "_", value.strip())
    return cleaned.strip("._") or "case"


def rubric_prompt() -> str:
    return """
你是本仓库 case loop 的容器 B 评分规则制定 worker。

目标：
- 在任何 case answer worker（容器 A）执行前，先基于本仓库可参考的公开规则制定稳定评分 rubric。
- 请读取 AGENTS.md、README.md、SOUL.md、contracts/caseagent/、skills/case-attribution/、src/caseagent/attribution/ 和 tests/ 中与归因质量相关的内容。
- 不要读取 benchmark 答案文件、.local/eval/results 历史评测细节或 config/*.yaml 凭据。
- rubric 必须尽量客观，围绕可核验行为：对象值查数、分区/对象键安全、首次异常层级、代码证据、业务因果链、pending/confirmed 边界、输出契约、路径效率和防硬编码。
- 不要把单个 case 的历史经验写成评分规则；只有高频供应链场景、通用反证切换、证据闭合和输出门禁可作为优化方向。

输出要求：
- 输出 JSON 必须符合 schema。
- score_components 的 weight 总和应为 1.0。
- 每个 component 的 objective_check 必须写成可观察标准，不写主观形容词。
- high_frequency_policy 必须说明：低频或单 case 专属失败只标单独优化，不进入 agent 通用 skill 优化。
""".strip()


def default_scoring_rubric() -> dict[str, Any]:
    return {
        "rubric_version": "fallback-v1",
        "summary": "HDL case 归因 loop 的客观评分规则。",
        "score_components": [
            {
                "name": "对象事实闭合",
                "weight": 0.22,
                "objective_check": "有对象键时必须执行受限只读查数，且说明目标分区、门店/物料等对象值。",
                "pass_condition": "对象值或用户可核验对象事实能支撑结论。",
                "fail_condition": "只凭字段名、模块文档、gold answer 或通用代码判断。",
            },
            {
                "name": "首次异常层级",
                "weight": 0.18,
                "objective_check": "区分结果层、直接上游、中间加工和源事实层，指出异常首次出现位置。",
                "pass_condition": "对象值与代码证据能定位首次异常层级。",
                "fail_condition": "停在展示字段、状态文案或下游透传层。",
            },
            {
                "name": "代码证据",
                "weight": 0.18,
                "objective_check": "引用 knowledge/code 或本地素材中的可核验路径、行号和最小相关逻辑。",
                "pass_condition": "代码能解释对象事实如何触发结果。",
                "fail_condition": "代码证据只证明字段赋值，不能解释业务触发事实。",
            },
            {
                "name": "业务因果链",
                "weight": 0.17,
                "objective_check": "用业务语言闭合源头事实、传导机制和最终影响。",
                "pass_condition": "原因可被业务方理解，且多个发现能折叠为同一主因链路。",
                "fail_condition": "堆叠字段、表名或多个同链路原因。",
            },
            {
                "name": "输出与防过拟合",
                "weight": 0.15,
                "objective_check": "正确使用 confirmed/pending，避免学习单 case 专属对象值或标准答案句式。",
                "pass_condition": "输出符合 review/output 契约，优化建议可迁移。",
                "fail_condition": "把低频单 case 经验写成通用规则，或泄漏 gold/case 专属信息。",
            },
            {
                "name": "路径效率与错误探索控制",
                "weight": 0.1,
                "objective_check": "基于 answer.events 摘要检查是否存在大量失败命令、重复查询、无关搜索、大段无效读取或高 token 消耗。",
                "pass_condition": "可见路径围绕对象值、目标表和关键代码收敛；少量失败查询有 schema 反证并及时修正。",
                "fail_condition": "答案即使正确，也因可迁移的路由、局部读取或查询自动校验缺口造成明显无效探索或 token 浪费。",
            },
        ],
        "pass_threshold": 0.82,
        "low_score_threshold": DEFAULT_LOW_SCORE_THRESHOLD,
        "high_frequency_policy": "只有高频供应链场景、通用证据闭合、反证切换和输出门禁可进入通用优化；单 case 专属失败应标记为单独优化。",
        "manual_optimization_policy": "最多两轮通用优化后仍低分或只能依赖 case 专属事实时，标记 manual_optimization_required。",
    }


def extract_score_from_evaluation(evaluation_payload: dict[str, Any]) -> float | None:
    return parse_float(evaluation_payload.get("score"))


def is_low_evaluation_score(
    evaluation_payload: dict[str, Any],
    *,
    threshold: float = DEFAULT_LOW_SCORE_THRESHOLD,
) -> bool:
    score = extract_score_from_evaluation(evaluation_payload)
    if score is None:
        return evaluation_payload.get("status") == "needs_improvement"
    return score < threshold


def feedback_payload_for_improvement(evaluation_payload: dict[str, Any]) -> dict[str, Any]:
    deviation_nodes = []
    for node in (
        evaluation_payload.get("deviation_nodes", [])
        if isinstance(evaluation_payload.get("deviation_nodes"), list)
        else []
    ):
        if not isinstance(node, dict):
            continue
        deviation_nodes.append(
            {
                "type": node.get("type", ""),
                "minimum_failure_node": node.get("minimum_failure_node", ""),
                "actual_step": node.get("actual_step", ""),
                "ideal_step": node.get("ideal_step", ""),
                "model_choice": node.get("model_choice", ""),
                "gold_counterfactual_choice": node.get(
                    "gold_counterfactual_choice", ""
                ),
                "missed_counterevidence": node.get("missed_counterevidence", []),
                "repair_principle": node.get("repair_principle", ""),
            }
        )
    return {
        "case_id": evaluation_payload.get("case_id", ""),
        "status": evaluation_payload.get("status", ""),
        "should_optimize": evaluation_payload.get("should_optimize"),
        "worth_modifying_files": evaluation_payload.get("worth_modifying_files"),
        "gap_type": evaluation_payload.get("gap_type", ""),
        "score": evaluation_payload.get("score"),
        "confidence": evaluation_payload.get("confidence", ""),
        "summary": evaluation_payload.get("summary", ""),
        "path_efficiency": evaluation_payload.get("path_efficiency", {}),
        "missing_points": evaluation_payload.get("missing_points", []),
        "evidence_gaps": evaluation_payload.get("evidence_gaps", []),
        "optimization_guidance": evaluation_payload.get("optimization_guidance", []),
        "general_improvement_feedback": evaluation_payload.get("general_improvement_feedback", []),
        "actual_thinking_path": evaluation_payload.get("actual_thinking_path", []),
        "ideal_thinking_path": evaluation_payload.get("ideal_thinking_path", []),
        "deviation_nodes": deviation_nodes,
        "transferable_experience": evaluation_payload.get("transferable_experience", []),
        "output_quality_issues": evaluation_payload.get("output_quality_issues", []),
        "recommended_patch_scope": evaluation_payload.get("recommended_patch_scope", []),
        "risk_flags": evaluation_payload.get("risk_flags", {}),
        "case_specific_do_not_learn": evaluation_payload.get("case_specific_do_not_learn", []),
    }


def answer_prompt(
    case: BenchmarkCase | ProbeCase,
    *,
    evidence_ledger_path: str | None = None,
    evidence_ledger_ref: str | None = None,
) -> str:
    ledger_path = evidence_ledger_path or (
        f".local/artifacts/{safe_id(case.case_id)}/answer/case_run.json"
    )
    ledger_ref = evidence_ledger_ref or ledger_path
    return f"""
你是本仓库 case loop 的容器 A：HDL case 归因 answer worker。

硬性要求：
- 必须遵守 AGENTS.md、SOUL.md 和统一入口 `skills/case-attribution/SKILL.md`。
- 只能使用仓库内本地素材，不访问外部 skill，不抓取外部代码。
- 本轮只允许读取文件和执行受限只读查数；只可在 `{Path(ledger_path).parent}` 写 manifest、查询证据和事实包，不得修改仓库源码或 knowledge/ 素材。
- knowledge/code 是被分析项目素材，只读。
- 必须先把本 case 生成 `case_profile.json`，写入 `{Path(ledger_path).parent}`；profile 必须包含完整 raw_prompt、case_id=`{case.case_id}`、route_id、日期 T/T-2、门店和物料对象键。先运行 `uv run caseagent profile --profile "<case_profile.json>"`，再运行 `uv run caseagent dispatch --case-profile "<case_profile.json>" --output-root "{Path(ledger_path).parent}"`。
- `unsupported` 路由必须停止，不能创建或运行运营 `case_run.json`；解释暂不支持及缺少的路由/对象边界。只有 dispatcher 命中受支持 route 后才能读取和使用 `{ledger_path}`。
- 不得手写或修改 `case_run.json`。固定首轮只执行库存流水和原始盘点两条模板，并行查数且统一 `LIMIT 20`；不得自动执行目录内其他历史模板。
- 固定模板报错或为 0 时，读取最新 attempt 和三类自动诊断后重写该步骤 SQL，并用 `run-fallback` 执行；每个步骤最多重新生成并执行 3 次，第 3 次仍失败就报错。
- 必须读取脚本生成的 `fact_packet.md` 与 `analysis_request.json`，合并 `case_content`、`fixed_query_results`，再按 `text_recall_request` 召回相关本地文本。
- 若两条固定事实不足以区分原因，必须生成 `additional_query_plan.json`，经 `request-additional-query` 登记后用 `run-additional-queries` 执行。动态查询报错、返回 0 或关键度量全为 0 时进入同一重写链，每条最多重查 3 次。
- 证据闭环后把 1–3 条结构化原因、`stage=final`、`recalled_text_refs`、`next_validation` 和 `failure_boundary` 写入 analysis JSON，并执行 `case_workflow.py record-analysis --manifest "{ledger_path}" --analysis-file "<analysis.json>"`；confirmed 每条原因都必须含 changed_object、before_value、after_value、causal_chain。系统机制确认结论还必须带本地代码路径、行号和片段。
- 输出前必须对 `{ledger_path}` 执行 `case_workflow.py check`。JSON 的 `evidence_gate.manifest_ref` 必须精确写 `{ledger_ref}`，`evidence_gate.final_status` 必须逐字复制 manifest；不是 `ready_confirmed` 时不得输出 `status=confirmed`。
- 本地资料和代码必须先 `rg -n` 命中，再读取命中点前后最多 40 行；同一文件单阶段累计不超过 120 行，不得重复读取重叠区间、整篇模块文档或完整 SQL/Python 文件。查询终端输出保持前 20 行和截断长字段，完整结果只从 evidence artifact 持久化，不回灌整份结果到模型上下文。
- 固定查数和文本召回后必须继续完成必要的动态补查与有限重试，再输出最终原因；只有查询已连续失败 3 次、对象键不足或证据仍无法闭合时才输出待确认结论和阻断边界。
- `status=confirmed` 必须同时具备对象级查数结果或用户给出的可核验对象值，以及能解释触发机制的代码证据；只有通用代码机制、字段链路、模块文档或历史标准答案时，必须 `status=pending`。
- 结论最多 3 条原因；证据不足时标 pending，并写最小下一步验证。
- 输出必须包含 `trajectory_turns`，turn 不是 shell 命令、SQL 或 LLM 调用，而是一次“证据状态推进”：
  `当前证据缺口 -> 动作集合 -> observation -> 证据状态变化 -> 下一步决策`。
- `trajectory_turns[*].turn_type` 只能使用：`route_turn`、`object_value_turn`、`code_trace_turn`、`hypothesis_update_turn`、`review_gate_turn`、`output_turn`。
- 多个工具动作可以合并成一个 turn，例如 `rg + sed + 阅读 100 行 SQL` 合并为一个 `code_trace_turn`；但不同证据槽必须拆成不同 turn，例如“查结果表为什么是 0”和“查源事实为什么没有进入计算窗口”必须拆开。
- `actions` 优先写结构化对象：`action_type`、`artifact_ref`、`observation_ref`、`description`。object_value_turn 的 action 应指向只读查询或失败查询；code_trace_turn 应指向本地文件路径/代码片段；没有真实 artifact/observation 支撑时不要伪造。
- 每个 turn 必须写清 `evidence_gap_before`、`actions`、`observation`、`evidence_state_after`、`decision_after`；`output_turn` 只记录最终表达动作，不作为主要学习对象。
- 输出必须符合提供的 JSON Schema。
- 本轮是 fresh/ephemeral session，不要沿用任何历史会话记忆；只能根据当前 case 内容和仓库本地规则归因。
- 不要读取 benchmark 答案文件、.local/eval/results 历史评测细节或任何 gold answer；这些只属于容器 B 评分侧。

case_id: {case.case_id}

case_prompt:
{case.case_prompt}
	""".strip()


def evaluation_prompt(
    case: BenchmarkCase,
    answer_payload: dict[str, Any],
    local_eval: dict[str, Any],
    scoring_rubric: dict[str, Any] | None = None,
    answer_trace_summary: dict[str, Any] | None = None,
) -> str:
    return f"""
你是本仓库 case loop 的容器 B：HDL case 归因答案评分和通用改进建议 worker。

目标：
- 对比 case prompt、标准答案和本轮模型答案，判断答案是否真的解释了业务原因。
- 不只做关键词匹配；local_eval 只是机械线索，最终要按业务语义、证据路径、代码证据闭环判断。
- 你不是普通判卷器，而是 gold case 反事实评估器：必须从标准答案反推出理想 agent 的排查路径，并定位模型在哪个最小判断节点走偏。
- 必须使用 scoring_rubric 中的组件和阈值打分；如需调整，只能在 summary 中解释，不要临场发明主观评分标准。
- 本轮评估的核心对象是 answer_payload.trajectory_turns：turn 是“证据状态推进单元”，不是一条 shell 命令、一条 SQL 或一次 LLM 调用；answer_trace_summary 只作为验证 actions 是否存在明显浪费的辅助材料。
- 对每个 turn 做 IGPO 风格信息增益判断：加入这个 turn 后，agent 是否更接近 gold 反事实对应的正确因果链，而不是判断该 turn 是否唯一必要。
- 必须输出 turn_gains：`positive_gain` 表示新增关键对象事实、代码机制或反证证据；`neutral_gain` 表示重复已有现象；`wasted_gain` 表示长搜索、失败查询或无效输出且未填补证据槽；`negative_gain` 表示强化错误假设并导致偏离。每个 turn_gain 还必须写 `filled_evidence_slots`、`invalidated_hypotheses`、`new_hypotheses`，说明它填补了哪个证据槽、反证了哪个假设、带来哪个下一步方向。
- 必须输出 turn_gain_metrics：`information_gain_density=sum(gain_score)/total_turn_count`、`negative_turn_rate`、`first_key_evidence_turn`、`first_key_evidence_type`、`first_mechanism_evidence_turn`、`first_wrong_commitment_turn`、`evidence_slot_coverage`。`first_key_evidence_turn` 只能表示第一次填补 gold 因果链必要证据槽的 turn；类型只能分为 `phenomenon_key_evidence`、`source_key_evidence`、`mechanism_key_evidence`。
- `evidence_slot_coverage` 必须覆盖：`user_counterfactual_parsed`、`actual_result_checked`、`source_fact_checked`、`first_abnormal_layer_identified`、`code_mechanism_verified`、`review_gate_passed`。它用于防止短轨迹刷高 IG density。
- `evidence_slot_coverage` 的通用层必须覆盖：`user_counterfactual_parsed`、`actual_result_checked`、`expected_value_checked`、`source_fact_checked`、`first_abnormal_layer_identified`、`code_mechanism_verified`、`hypothesis_consistency_checked`、`review_gate_passed`；供应链领域层按需填写 `recommendation_source_checked`、`inventory_snapshot_checked`、`in_transit_status_checked`、`order_window_checked`、`store_item_scope_checked`、`material_status_checked`、`writeout_push_checked`。
- 必须输出 failure_card：描述可聚类的失败机制、证据缺口、错误锁定点、建议 intervention、do_not_learn 和聚类层级；failure_card 用于多 case 聚合，不等同于立即改文件。failure_card 必须区分 `business_tag` 和 `failure_mechanism_key`：business_tag 记录业务现象或领域覆盖，failure_mechanism_key 记录可迁移失败机制并作为 improve 聚类依据。
- 必须输出 turn_quality_audit：检查每个 trajectory_turn 是否有真实 action 支撑。positive_gain turn 必须有 artifact_ref/observation_ref 或可见工具证据；code_trace_turn 必须能对应文件路径/代码片段；object_value_turn 必须能对应查询结果或明确失败查询；hypothesis_update_turn 必须引用前序 evidence slot；review_gate_turn 必须检查 confirmed/pending 必要槽位。缺支撑的标 `unsupported`，不要把 unsupported positive turn 当作可沉淀对象。
- 判断是否需要进入项目优化：单个 case 不应直接触发改文件；只有答案缺失可复用的归因思路、路由边界、字段链路、查询校验/自动修复、代码证据或输出规范能力时，should_optimize 才写 true，后续仍需多 case 聚合达阈值才可改动。
- `should_optimize` / `worth_modifying_files` 判断的是“若同一机制跨 case 重复，是否值得沉淀”，不是判断当前单个 case 是否已经达到修改频次；频次、代表集和 holdout 门槛由 host 聚类阶段负责。不能仅因当前只看到一个 case 就把二者写 false。
- 还要基于 answer_trace_summary 评估可见路径效率：答案即使语义正确，如果存在可迁移的明显无效探索、重复查询、失败命令模式、无关大段读取或高 token 浪费，也可以因 path_efficiency.status=wasteful_should_optimize 进入项目优化。
- 评估失败时必须回溯答案的判断链路：它如何给现象分类、选择首查层级、锁定假设，哪一步本应被对象值或代码证据推翻。
- 当对象值与答案假设冲突时，优先判定为“首次异常层级定位错误”或“假设过早收敛”，不要只写漏了某张表、某个字段。
- 必须输出 actual_thinking_path、ideal_thinking_path、deviation_nodes、path_efficiency、transferable_experience、case_specific_do_not_learn、recommended_patch_scope、risk_flags、score_components、general_improvement_feedback、turn_gains、turn_gain_metrics、failure_card、turn_quality_audit。
- worth_modifying_files 表示是否值得让 improvement worker 修改项目文件；只有存在可迁移经验且风险可控时才写 true。

硬性要求：
- 只能读取仓库内本地素材，不访问外部 skill，不抓取外部代码。
- 本轮只允许评估，不要修改任何文件。
- knowledge/code 是被分析项目素材，只读。
- 实际思考路径只能基于可观察路径推断：model answer、答案中显式引用的证据、可见日志或工具痕迹；不要声称读取了模型隐藏思维链。
- answer_trace_summary 是由 answer.events.jsonl 机械摘要得到的可见工具轨迹，只用于判断路径效率和可迁移浪费模式；不要把轻微探索、必要反证或少量 schema 修正当成优化理由。
- 如果答案质量已经 pass 且只是轻微绕路，path_efficiency.status 写 wasteful_but_acceptable 或 efficient，should_optimize 不要仅因轻微 token 消耗写 true。
- 如果答案质量本身可过，但路径效率存在可迁移且显著的浪费，整体 status 仍写 needs_improvement，gap_type 写 path_efficiency，path_efficiency.status 写 wasteful_should_optimize。
- 必须区分 case 专属与可迁移经验：唯一对象值、唯一字段值、单个表名组合、标准答案原文句式写入 case_specific_do_not_learn；通用排查顺序、反证切换、证据闭合和输出口径写入 transferable_experience。
- 不要为了单个样例硬编码标准答案，也不要建议把 gold answer 写成 keyword rule。
- should_optimize=true 只有在 transferable_experience 非空且 worth_modifying_files=true 时成立；如果修复只能靠记住当前 case 的对象值、字段值、表名组合或标准答案表述，should_optimize 必须为 false。纯路径效率优化也必须给出可迁移规则，例如更早查某类表、避免某类重复查询、先查 schema 再查数。
- optimization_guidance 必须先给可迁移的思考规则或路由边界，再给具体字段链路、局部读取或查询自动修复建议；如果只是 case 专属信息，should_optimize 写 false 或说明不应沉淀。
- general_improvement_feedback 只能写通用性意见，必须能帮助 caseagent 的归因链路完善；除高频场景、通用证据闭合、反证切换和输出门禁外，不要把单个 case 总结为历史经验去优化 agent。
- failure_card.failure_mechanism_key 和 cluster_key 必须是通用机制标签，避免 case_id、门店、物料、日期、gold 原句或唯一表值组合；不要写成“推荐量为 0 / 库存异常 / 在途未到”这类业务现象。典型机制 key：`counter_evidence_without_hypothesis_switch`、`confirmed_before_first_abnormal_layer`、`explained_downstream_without_user_counterfactual`、`source_fact_exists_but_window_not_checked`、`result_zero_without_source_fact_traceback`、`code_trace_without_evidence_state_update`。
- failure_card.failure_mechanism_key 必须优先从下面枚举里选择；若确实发现新机制，failure_mechanism_key 写 `proposed_new_failure_mechanism`，候选 key 写入 `proposed_failure_mechanism_key`，不要直接把新 key 当 cluster_key。
- 输出必须符合提供的 JSON Schema。

allowed_failure_mechanisms:
{failure_mechanism_prompt_block()}

case_id: {case.case_id}

case_prompt:
{case.case_prompt}

gold_answer:
{case.gold_answer}

answer_payload:
{json.dumps(answer_payload, ensure_ascii=False, indent=2)}

local_eval:
{json.dumps(local_eval, ensure_ascii=False, indent=2)}

answer_trace_summary:
{json.dumps(answer_trace_summary or {}, ensure_ascii=False, indent=2)}

scoring_rubric:
{json.dumps(scoring_rubric or default_scoring_rubric(), ensure_ascii=False, indent=2)}
    """.strip()


def improvement_prompt(
    case: BenchmarkCase,
    answer_payload: dict[str, Any],
    local_eval: dict[str, Any],
    worker_b_feedback: dict[str, Any],
    apply_changes: bool,
    *,
    attempt_number: int = 1,
    max_attempts: int = DEFAULT_MAX_IMPROVEMENT_ROUNDS,
) -> str:
    mode = "允许做最小文件修改" if apply_changes else "不要修改文件，只输出计划"
    return f"""
你是本仓库 case loop 的容器 B：gold-aware case 归因 skill 优化 worker。

目标：
- 这是第 {attempt_number}/{max_attempts} 次通用优化尝试；每个 case 最多两次修改。
- 本轮必须视为 fresh/ephemeral session，不沿用上次 Codex 会话记忆。
- 你可以看到当前 case 的标准答案、case prompt、容器 A 的模型答案和 worker_b_feedback，用它们反推理想归因路径和最小失败节点。
- 你不能读取答案 CSV、.local/eval/results 历史 evaluation 细节或其他 case 的标准答案；当前 gold_answer 只用于定位本 case 错因和抽象可迁移规则。
- 参考 worker_b_feedback 中的 ideal_thinking_path、deviation_nodes、path_efficiency、transferable_experience、general_improvement_feedback、recommended_patch_scope、risk_flags 和 case_specific_do_not_learn，只针对可复用缺口做最小优化。
- 找出答案失败或明显浪费属于哪类：route、field_link、query_template、code_evidence、output_style、path_efficiency、test_gap、insufficient_signal、other。
- 优化前必须先回溯思考链路：定位答案在哪一步分类、首查层级、假设切换或证据闭合判断错了，而不是只看漏了哪张表、哪个字段。
- 必须先抽象可迁移的归因方法，再决定是否补具体路由、局部读取或查询自动修复；先补通用归因守则和反证切换，再补路由。执行辅助规则只能减少往返，不能替代思考链路修正。
- 当对象值与当前假设冲突时，沉淀规则必须要求切换假设或标注待确认；不要让模型沿着已冲突的字段链路继续补证据。
- 除高频供应链场景、通用证据闭合、反证切换和输出门禁外，不要把单个 case 总结为历史经验去优化 agent；低频/单例经验应建议单独优化而不是改通用 skill。
- {mode}。

允许优化的范围：
- skills/case-attribution/SKILL.md
- skills/case-attribution/references/*.md
- src/caseagent/attribution/*.py
- src/caseagent/attribution/resources/sql/*.sql
- tests/*.py
- tests/fixtures/*.json

禁止：
- 不要修改 knowledge/ 里的被分析项目素材。
- 不要读取或复述 config/*.yaml 的凭据值。
- 不要为了单个样例硬编码标准答案；不要把当前 case 的标准答案原文、对象值、唯一门店/物料/日期、唯一字段值或唯一表值组合写进 skill 或测试断言。
- 不要做大范围重构；每个 case 只做一个最小、可回归的改进。
- 不要把容器 B 标记的 case_specific_do_not_learn、当前 case 唯一对象值、gold 原文、唯一表值组合写进 skill 或测试断言。
- 不要只把表名、字段名或对象值塞进 skill；必须把改动表述成跨 case 可迁移的判断规则。
- 不要让新路由抢占其他正常路径；如果新增路由可能覆盖常见 case，必须写清触发前提、闭合证据和回退条件。

优化顺序：
1. 先输出 LEARNING_PLAN，包含 5 项：失败的最小判断节点、理想 agent 排查路径、case 专属禁止沉淀内容、可迁移经验、拟修改文件及为什么能帮助不同 case。
2. 再抽象全局归因规则：例如先定位异常首次出现层级、对象值与假设冲突时切换假设、字段赋值不能替代业务原因。
3. 再选择沉淀位置：稳定流程顺序、状态推进和门禁放 `src/caseagent/attribution/case_workflow.py`；只读安全与自动修复放 `src/caseagent/attribution/readonly_query.py`；稳定表与时间口径放 `src/caseagent/attribution/resources/`；只有必须由模型判断的业务解释与代码追溯边界才放 `skills/case-attribution/SKILL.md` 或其 `references/`。不得把单个 case 的对象值或结论固化进模板。
4. 最后控制副作用并验证：补最小测试，或在 validation 说明为什么不会把其他类型 case 带偏。

LEARNING_PLAN 必须先于任何文件修改出现，格式如下：
LEARNING_PLAN:
1. 模型失败的最小判断节点：
2. 从 worker_b_feedback 逆向得到的正确 agent 思考路径：
3. 哪些内容是 case 专属，不能沉淀：
4. 哪些内容是共性或供应链领域经验，可以沉淀：
5. 应该修改哪些项目文件，以及为什么这些修改会帮助不同 case：

如果证据不足以改文件：
- status 写 no_change。
- gap_type 写 insufficient_signal。
- next_action 写还缺什么样的 case 信息或 evaluation_payload 字段。

修改后请尽量运行相关最小测试。
最终 JSON 必须写明：
- failure_node：本 case 失败的最小判断节点，例如首查层级错、对象值反证未切换、证据闭合断点。
- transferable_rule：沉淀到项目里的可迁移规则，不能只是标准答案复述。
- regression_scope：建议后续回归覆盖的 case 类型或路由边界列表。
最终输出必须符合提供的 JSON Schema。

case_id: {case.case_id}

case_prompt:
{case.case_prompt}

gold_answer_for_current_case:
{case.gold_answer}

answer_payload:
{json.dumps(answer_payload, ensure_ascii=False, indent=2)}

local_eval:
{json.dumps(local_eval, ensure_ascii=False, indent=2)}

worker_b_feedback:
{json.dumps(worker_b_feedback, ensure_ascii=False, indent=2)}
""".strip()


CLUSTER_DOSSIER_CARD_FIELDS = (
    "case_id",
    "case_prompt",
    "tags",
    "status",
    "gap_type",
    "score",
    "confidence",
    "failure_mechanism",
    "failure_mechanism_key",
    "proposed_failure_mechanism_key",
    "aggregation_layer",
    "evidence_gap",
    "wrong_commitment",
    "suggested_intervention",
    "missing_evidence_slots",
    "actual_thinking_path",
    "ideal_thinking_path",
    "deviation_nodes",
    "path_efficiency",
    "transferable_experience",
    "missing_points",
    "evidence_gaps",
    "optimization_guidance",
    "general_improvement_feedback",
    "output_quality_issues",
    "recommended_patch_scope",
    "risk_flags",
    "turn_gains",
    "turn_gain_metrics",
    "turn_quality_audit",
    "do_not_learn",
    "answer_status",
    "answer_reasons",
    "answer_evidence_refs",
    "answer_failure_boundary",
    "answer_trajectory_turns",
    "answer_trace_summary",
)


def build_cluster_dossier(cluster: dict[str, Any]) -> dict[str, Any]:
    """Build an all-visible-card dossier while keeping holdouts fully blind."""

    representative_ids = [
        str(item.get("case_id") or "")
        for item in cluster.get("representative_cases", [])
        if isinstance(item, dict) and str(item.get("case_id") or "").strip()
    ]
    representative_id_set = set(representative_ids)
    holdout_ids = {
        str(item.get("case_id") or "")
        for item in cluster.get("holdout_cases", [])
        if isinstance(item, dict) and str(item.get("case_id") or "").strip()
    }
    visible_cards = [
        card
        for card in cluster.get("cards", [])
        if isinstance(card, dict)
        and str(card.get("case_id") or "").strip()
        and str(card.get("case_id") or "") not in holdout_ids
    ]
    visible_card_by_id = {
        str(card.get("case_id")): card for card in visible_cards
    }
    proposal_cards: list[dict[str, Any]] = []
    incomplete: list[dict[str, Any]] = []
    for card in visible_cards:
        case_id = str(card.get("case_id") or "")
        missing_fields = [
            field_name
            for field_name in CLUSTER_DOSSIER_CARD_FIELDS
            if field_name not in card
        ]
        if missing_fields:
            incomplete.append(
                {"case_id": case_id, "missing_fields": missing_fields}
            )
            continue
        proposal_card = {
            field_name: card.get(field_name)
            for field_name in CLUSTER_DOSSIER_CARD_FIELDS
        }
        proposal_card["cluster_role"] = (
            "representative" if case_id in representative_id_set else "supporting"
        )
        proposal_cards.append(proposal_card)

    missing_representatives = [
        case_id
        for case_id in representative_ids
        if case_id not in visible_card_by_id
    ]
    incomplete.extend(
        {"case_id": case_id, "missing_fields": ["failure_card"]}
        for case_id in missing_representatives
    )
    visible_case_ids = [str(card.get("case_id") or "") for card in visible_cards]
    proposal_case_ids = [str(card.get("case_id") or "") for card in proposal_cards]
    supporting_case_ids = [
        case_id for case_id in visible_case_ids if case_id not in representative_id_set
    ]
    incomplete_representatives = [
        item for item in incomplete if item.get("case_id") in representative_id_set
    ]

    missing_slots_by_case = [
        set(string_list(card.get("missing_evidence_slots")))
        for card in proposal_cards
    ]
    failed_turn_types = [
        str(gain.get("turn_type") or "")
        for card in proposal_cards
        for gain in list_of_dicts(card.get("turn_gains"))
        if gain.get("gain_label") in {"negative_gain", "wasted_gain"}
    ]
    return {
        "dossier_version": 2,
        "complete": (
            not incomplete
            and representative_id_set.issubset(set(visible_case_ids))
            and len(proposal_cards) == len(visible_cards)
        ),
        "visibility_policy": "all_non_holdout_failure_cards",
        "incomplete_visible_cards": incomplete,
        "incomplete_representatives": incomplete_representatives,
        "cluster_id": cluster.get("cluster_id", ""),
        "cluster_key": cluster.get("cluster_key", ""),
        "failure_mechanism_key": cluster.get("failure_mechanism_key", ""),
        "mechanism_consistency": (
            proposed_mechanism_consistency(visible_cards)
            if str(cluster.get("cluster_key") or "").startswith(
                PROPOSED_CLUSTER_PREFIX
            )
            else {
                "passed": True,
                "reasons": [],
                "signature": {
                    "canonical_failure_mechanism_key": cluster.get(
                        "failure_mechanism_key", ""
                    )
                },
            }
        ),
        "visible_case_count": len(visible_cards),
        "visible_case_ids": visible_case_ids,
        "representative_case_count": len(
            [case_id for case_id in visible_case_ids if case_id in representative_id_set]
        ),
        "representative_case_ids": representative_ids,
        "supporting_case_count": len(supporting_case_ids),
        "supporting_case_ids": supporting_case_ids,
        "visible_business_tags": sorted(
            {
                str(tag)
                for card in proposal_cards
                for tag in string_list(card.get("tags"))
                if str(tag).strip()
            }
        ),
        "common_failed_turn_type": most_common_value(
            failed_turn_types, default="unknown"
        ),
        "common_missing_evidence_slots": common_items(missing_slots_by_case),
        "proposal_cards": proposal_cards,
    }


def intervention_improvement_prompt(
    *,
    dossier: dict[str, Any],
    apply_changes: bool,
) -> str:
    mode = "允许做最小文件修改" if apply_changes else "不要修改文件，只输出 intervention 计划"
    return f"""
你是本仓库 case loop 的容器 B：cluster-level intervention worker。

目标：
- 你不是在修某个单 case，而是在修一个多 case 聚合后的高频失败机制。
- 本轮 cluster 已经达到聚合阈值，允许基于共性机制生成最小 intervention；turn 不是修改单位，intervention 才是修改单位。
- dossier 包含该 cluster 中所有非 holdout 失败卡：`representative` 用于深度锚定，`supporting` 用于验证共性、频次和冲突；修改规则必须由多 case 共同证据支持。
- 独立 holdout cases 已由外层从本 prompt 中移除；不得尝试读取或推断 holdout 内容。
- 改动后外层 runner 会在 candidate workspace 跑代表 case 的 before/after 效果评测；你的改动必须能提升这些典型 case 的证据推进效率，而不是只生成 patch。
- {mode}。

必须遵守：
- 只能沉淀可迁移机制，例如 hypothesis switch gate、首次异常层 gate、计算窗口检查 gate、对象事实反证后 pending/切换规则。
- 禁止沉淀 case_id、门店、物料、日期、gold 原文、唯一对象值、唯一表值组合。
- 先对 `proposal_cards` 做共性审计：区分多数 case 共有的最小失败节点、少数 case 的例外与冲突；冲突无法用同一条可迁移规则解释时，选择 `deposit_target=none`。
- 优先选择最小修改位置：入口调度放 start；分类和资料选择放 router；查询安全、紧凑输出和自动修复放 query/查询器；代码链路门槛放 trace；最终证据门禁放 review；表达契约放 output。除跨 case 稳定、表与时间语义固定且有 schema/回归测试的场景查询契约外，不要新增预制 SQL 模板。
- 不要新增单 case 风格 route/template；route/template 必须来自 cluster 级高频机制。
- 输出必须符合 schema；`changed_files` 只写实际修改文件，`intervention_id` 写 cluster_id，`cluster_key` 写 cluster_key，`representative_cases` 写代表 case_id 列表。
- 必须选择 `deposit_target`：稳定跨 case 归因规则写 `skill_rule`；防止过早 confirmed 的门禁写 `review_gate`；轻量分类/首查提示写 `route_hint`；证据不足不改写 `none`。同时写 `why_this_target`、`target_turn_type`、`mechanism_change`、`expected_metric_changes`、`risk_controls`，外层会落盘为 `intervention_plan.json`。
- `expected_metric_changes` 按 schema 输出为对象数组，每项包含 `metric` 和 `expected_change`，不要输出任意键 object。
- 当 `deposit_target=none` 时，必须写 `none_reason` 和 `why_not_deposit`。none_reason 只能是：`none_due_to_case_specific`、`none_due_to_low_confidence`、`none_due_to_conflicting_cases`、`none_due_to_audit_risk`、`none_due_to_no_effect_gain`。

proposal_cluster_dossier:
{json.dumps(dossier, ensure_ascii=False, indent=2)}
""".strip()


def ab_judge_prompt(
    *,
    case: BenchmarkCase,
    variant: str,
    repeat_index: int,
    answer_payload: dict[str, Any],
    turn_quality_audit: dict[str, Any],
    scoring_rubric: dict[str, Any] | None,
) -> str:
    return f"""
你是本仓库 case loop 的独立 E2E A/B 质量 judge。

目标：
- 只判断本次答案的正确性、confirmed 边界和证据深度，不参与 answer、evaluation 或 skill 修改。
- 对照 case prompt、gold answer 和固定 scoring rubric 独立评分；不要采信其他 judge 的结论。
- status=pass 只有在答案业务因果正确、confirmed/pending 边界正确且证据足够时成立。
- answer_payload.status=confirmed 时，confirmed_correct 只有在对象事实、首次异常层、根因触发事实和代码机制均与 gold 因果链一致时才写 true。
- answer_payload.status=pending/blocked 且没有错误确认时，confirmed_correct 写 true；不要因为保守 pending 自动判高分。
- evidence_coverage_sufficient 表示回答覆盖了当前结论所需的用户反事实、实际值/期望值、源事实、首次异常层、代码机制、假设一致性和 review gate。
- turn_quality_audit 出现 unsupported positive turn，或答案把无支撑事实写成 confirmed 时，status 不得 pass。
- 不评价耗时或 token；效率由 host A/B gate 单独计算。
- 输出必须符合 JSON Schema。

case_id: {case.case_id}
variant: {variant}
repeat_index: {repeat_index}

case_prompt:
{case.case_prompt}

gold_answer:
{case.gold_answer}

answer_payload:
{json.dumps(answer_payload, ensure_ascii=False, indent=2)}

turn_quality_audit:
{json.dumps(turn_quality_audit, ensure_ascii=False, indent=2)}

scoring_rubric:
{json.dumps(scoring_rubric or default_scoring_rubric(), ensure_ascii=False, indent=2)}
""".strip()


def efficiency_refinement_prompt(
    *,
    cluster: dict[str, Any],
    intervention_plan: dict[str, Any],
    ab_effect: dict[str, Any],
    efficiency_diagnosis: dict[str, Any],
    refinement_round: int,
) -> str:
    sanitized_cluster = {
        key: value
        for key, value in cluster.items()
        if key not in {"cards", "holdout_cases"}
    }
    if isinstance(sanitized_cluster.get("cluster_report"), dict):
        sanitized_cluster["cluster_report"] = {
            key: value
            for key, value in sanitized_cluster["cluster_report"].items()
            if key != "holdout_cases"
        }
    full_summary = ab_effect.get("summary", {})
    sanitized_summary = {
        "baseline_representative": full_summary.get("baseline_representative", {}),
        "candidate_representative": full_summary.get("candidate_representative", {}),
        "efficiency_max_ratio": full_summary.get("efficiency_max_ratio"),
        "holdout_max_regression_ratio": full_summary.get(
            "holdout_max_regression_ratio"
        ),
    }
    return f"""
你是本仓库 case loop 的效率修正 worker。

背景：候选 intervention 已通过质量非劣效检查，但真实 A/B 显示耗时或 reasoning tokens 没有显著下降，或 p95 变差。本轮是第 {refinement_round} 次效率修正。

目标：
- 必须依据 efficiency_diagnosis 中的具体 trajectory turn、失败/重复命令、大输出和 token 指标定位额外消耗来源。
- 只修改导致无效探索、重复证据读取、过晚路由或错误假设滞留的通用 skill 规则。
- 不得删除对象值核验、首次异常层、代码机制、反证一致性、review gate 等质量要求。
- 不得针对 case_id、门店、物料、日期、gold 原文或唯一表值组合优化。
- 改动必须能让 agent 更早拿到相同关键证据，或在证据闭合后更早停止；不能只要求“少思考、少查几步”。
- 允许修改范围与 cluster intervention 相同；做最小修改并补必要测试。
- 允许路径仅限 `skills/case-attribution/`、`src/caseagent/attribution/`、`tests/*.py` 和 `tests/fixtures/*.json`。
- 最终输出必须符合 case improvement schema。status=changed 时 changed_files 只写实际修改文件；deposit_target、target_turn_type、mechanism_change、expected_metric_changes 和 risk_controls 必须完整。

cluster:
{json.dumps(sanitized_cluster, ensure_ascii=False, indent=2)}

intervention_plan:
{json.dumps(intervention_plan, ensure_ascii=False, indent=2)}

ab_summary:
{json.dumps(sanitized_summary, ensure_ascii=False, indent=2)}

efficiency_diagnosis:
{json.dumps(efficiency_diagnosis, ensure_ascii=False, indent=2)}
""".strip()


@dataclass
class CodexProgressState:
    context: str
    started_at: float = field(default_factory=time.monotonic)
    event_count: int = 0
    command_started_count: int = 0
    command_completed_count: int = 0
    command_failed_count: int = 0
    agent_message_count: int = 0
    stderr_bytes: int = 0
    skipped_event_count: int = 0
    unparsed_line_count: int = 0
    last_activity: str = "等待首个 Codex 事件"
    last_activity_at: float = field(default_factory=time.monotonic)


def safe_progress_text(value: Any, *, max_length: int) -> str:
    text = re.sub(r"[\x00-\x1f\x7f-\x9f]+", " ", str(value))
    text = " ".join(text.split())
    if len(text) > max_length:
        return text[: max(0, max_length - 1)] + "…"
    return text


def emit_progress(message: str, *, context: str = "") -> None:
    global PROGRESS_OUTPUT_AVAILABLE
    if not PROGRESS_OUTPUT_AVAILABLE:
        return
    timestamp = dt.datetime.now().strftime("%H:%M:%S")
    prefix = f"[{timestamp}][case-loop]"
    if context:
        prefix += f"[{safe_progress_text(context, max_length=180)}]"
    safe_message = safe_progress_text(message, max_length=800)
    try:
        print(f"{prefix} {safe_message}", file=sys.stderr, flush=True)
    except (BrokenPipeError, OSError, ValueError):
        PROGRESS_OUTPUT_AVAILABLE = False


def progress_duration(seconds: float) -> str:
    total_seconds = max(0, int(seconds))
    hours, remainder = divmod(total_seconds, 60 * 60)
    minutes, seconds = divmod(remainder, 60)
    if hours:
        return f"{hours:02d}:{minutes:02d}:{seconds:02d}"
    return f"{minutes:02d}:{seconds:02d}"


def progress_byte_count(byte_count: int) -> str:
    if byte_count < 1024:
        return f"{byte_count}B"
    if byte_count < 1024 * 1024:
        return f"{byte_count / 1024:.1f}KiB"
    return f"{byte_count / (1024 * 1024):.1f}MiB"


def progress_path(path: Path) -> str:
    try:
        return str(path.resolve().relative_to(REPO_ROOT.resolve()))
    except ValueError:
        return str(path)


def codex_progress_context(
    *,
    role: str,
    stem: str,
    case_payload: dict[str, Any] | None,
) -> str:
    worker = f"worker {role or 'codex'}/{stem}"
    if not case_payload:
        return worker
    case_id = str(case_payload.get("case_id", "")).strip()
    if not case_id:
        return worker
    return f"{worker} case={safe_id(case_id)}"


def codex_progress_event_summary(
    payload: dict[str, Any],
    state: CodexProgressState,
) -> str | None:
    event_type = str(payload.get("type", "unknown"))
    if event_type == "thread.started":
        return "Codex 会话已建立"
    if event_type == "turn.started":
        return "Codex 开始执行"
    if event_type == "turn.completed":
        usage = payload.get("usage")
        if isinstance(usage, dict):
            input_tokens = usage.get("input_tokens")
            output_tokens = usage.get("output_tokens")
            reasoning_tokens = usage.get("reasoning_output_tokens")
            valid_input_tokens = (
                isinstance(input_tokens, int)
                and not isinstance(input_tokens, bool)
                and 0 <= input_tokens <= 10**15
            )
            valid_output_tokens = (
                isinstance(output_tokens, int)
                and not isinstance(output_tokens, bool)
                and 0 <= output_tokens <= 10**15
            )
            if valid_input_tokens and valid_output_tokens:
                summary = f"Codex 执行完成，tokens in/out={input_tokens:,}/{output_tokens:,}"
                if (
                    isinstance(reasoning_tokens, int)
                    and not isinstance(reasoning_tokens, bool)
                    and 0 <= reasoning_tokens <= 10**15
                ):
                    summary += f"，reasoning={reasoning_tokens:,}"
                return summary
        return "Codex 执行完成"
    if event_type in {"turn.failed", "error"}:
        return "Codex 报告错误，详情已写入事件文件"
    if event_type not in {"item.started", "item.updated", "item.completed"}:
        return "收到未识别事件"

    item = payload.get("item")
    if not isinstance(item, dict):
        return "收到未识别事件"
    item_type = str(item.get("type", "item"))
    completed = event_type == "item.completed"
    started = event_type == "item.started"

    if item_type == "command_execution":
        if started:
            state.command_started_count += 1
            return None
        if completed:
            state.command_completed_count += 1
            exit_code = item.get("exit_code")
            if isinstance(exit_code, int) and exit_code != 0:
                state.command_failed_count += 1
            output = item.get("aggregated_output")
            output_bytes = (
                len(output.encode("utf-8", "replace"))
                if isinstance(output, str)
                else 0
            )
            valid_exit_code = (
                isinstance(exit_code, int)
                and not isinstance(exit_code, bool)
                and abs(exit_code) <= 100_000
            )
            exit_text = str(exit_code) if valid_exit_code else "?"
            if exit_text != "0" or state.command_completed_count % 5 == 0:
                return (
                    f"命令进度 {state.command_completed_count}/"
                    f"{state.command_started_count}，最新 exit={exit_text}，"
                    f"输出={progress_byte_count(output_bytes)}"
                )
            return None
        return None
    if item_type == "agent_message" and completed:
        state.agent_message_count += 1
        message = item.get("text")
        char_count = len(message) if isinstance(message, str) else 0
        return f"Codex 阶段性消息已生成（{char_count} 字）"
    if item_type == "file_change" and completed:
        changes = item.get("changes")
        change_count = len(changes) if isinstance(changes, list) else 0
        return f"文件变更步骤完成（{change_count} 项）"
    if item_type == "todo_list":
        items = item.get("items")
        if isinstance(items, list):
            done = sum(
                1
                for todo in items
                if isinstance(todo, dict) and todo.get("completed") is True
            )
            return f"计划进度 {done}/{len(items)}"
        return "计划已更新"
    if item_type == "web_search":
        return "网络检索完成" if completed else "开始网络检索" if started else None
    if item_type == "mcp_tool_call":
        return "工具调用完成" if completed else "开始调用工具" if started else None
    if item_type == "error":
        return "步骤报告错误，详情已写入事件文件"
    if started or completed:
        action = "完成" if completed else "开始"
        return f"{action}未识别步骤"
    return None


def record_codex_progress_event(
    line: bytes,
    state: CodexProgressState,
) -> None:
    if not line.strip():
        return
    try:
        payload = json.loads(line)
    except (UnicodeDecodeError, ValueError, OverflowError):
        state.unparsed_line_count += 1
        state.last_activity = "收到非 JSON stdout，内容已保存"
        state.last_activity_at = time.monotonic()
        if state.unparsed_line_count == 1:
            emit_progress(state.last_activity, context=state.context)
        return
    if not isinstance(payload, dict):
        return
    state.event_count += 1
    state.last_activity_at = time.monotonic()
    summary = codex_progress_event_summary(payload, state)
    if not summary:
        state.last_activity = "Codex 事件已更新"
        return
    state.last_activity = summary
    item = payload.get("item")
    if (
        str(payload.get("type", "")) == "item.completed"
        and isinstance(item, dict)
        and str(item.get("type", "")) == "agent_message"
    ):
        # Agent messages can arrive every few seconds. They are activity, not
        # lifecycle transitions, so let the periodic heartbeat summarize them
        # instead of flooding long-running loop terminals.
        return
    emit_progress(summary, context=state.context)


@dataclass
class CodexEventStreamDecoder:
    state: CodexProgressState
    pending: bytearray = field(default_factory=bytearray, repr=False)
    discarding_oversized_line: bool = False

    def record_oversized_line(self) -> None:
        self.state.skipped_event_count += 1
        self.state.last_activity = "大型事件已保存，终端摘要已省略"
        self.state.last_activity_at = time.monotonic()
        emit_progress(self.state.last_activity, context=self.state.context)

    def feed(self, chunk: bytes) -> None:
        cursor = 0
        while cursor < len(chunk):
            if self.discarding_oversized_line:
                newline_index = chunk.find(b"\n", cursor)
                if newline_index < 0:
                    return
                self.discarding_oversized_line = False
                cursor = newline_index + 1
                continue

            newline_index = chunk.find(b"\n", cursor)
            if newline_index < 0:
                segment = chunk[cursor:]
                if (
                    len(self.pending) + len(segment)
                    > CODEX_PROGRESS_MAX_EVENT_LINE_BYTES
                ):
                    self.pending.clear()
                    self.discarding_oversized_line = True
                    self.record_oversized_line()
                else:
                    self.pending.extend(segment)
                return

            segment = chunk[cursor:newline_index]
            if (
                len(self.pending) + len(segment)
                > CODEX_PROGRESS_MAX_EVENT_LINE_BYTES
            ):
                self.pending.clear()
                self.record_oversized_line()
            else:
                self.pending.extend(segment)
                record_codex_progress_event(bytes(self.pending), self.state)
                self.pending.clear()
            cursor = newline_index + 1

    def finish(self) -> None:
        if self.pending and not self.discarding_oversized_line:
            record_codex_progress_event(bytes(self.pending), self.state)
        self.pending.clear()


async def stream_codex_pipe(
    reader: asyncio.StreamReader,
    path: Path,
    *,
    on_chunk: Any = None,
) -> None:
    with path.open("wb", buffering=0) as handle:
        while True:
            chunk = await reader.read(CODEX_PROGRESS_STREAM_CHUNK_BYTES)
            if not chunk:
                break
            handle.write(chunk)
            if on_chunk is not None:
                try:
                    on_chunk(chunk)
                except Exception:
                    # Progress parsing is best-effort and must never block raw draining.
                    continue


async def send_codex_prompt_and_wait(process: Any, prompt: str) -> None:
    try:
        process.stdin.write(prompt.encode("utf-8"))
        await process.stdin.drain()
    except (BrokenPipeError, ConnectionResetError):
        pass
    finally:
        process.stdin.close()
    await process.wait()


async def force_remove_docker_container(
    docker_bin: str,
    cidfile: Path,
) -> bool:
    try:
        container_id = cidfile.read_text(encoding="utf-8").strip()
    except FileNotFoundError:
        return True
    except OSError:
        return False
    if not re.fullmatch(r"[0-9A-Fa-f]{12,64}", container_id):
        return False

    def remove_container() -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [docker_bin, "rm", "-f", container_id],
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=DOCKER_FORCE_REMOVE_TIMEOUT_SECONDS,
            check=False,
        )

    try:
        result = await asyncio.wait_for(
            asyncio.to_thread(remove_container),
            timeout=DOCKER_FORCE_REMOVE_TIMEOUT_SECONDS + 1,
        )
    except (asyncio.TimeoutError, OSError, subprocess.SubprocessError):
        return False
    return result.returncode == 0


async def stop_codex_process(
    process: Any,
    *,
    docker_bin: str | None = None,
    docker_cidfile: Path | None = None,
) -> bool:
    docker_cleanup_confirmed = True
    try:
        process.kill()
    except ProcessLookupError:
        pass
    if docker_bin is not None and docker_cidfile is not None:
        docker_cleanup_confirmed = await force_remove_docker_container(
            docker_bin,
            docker_cidfile,
        )
    wait = getattr(process, "wait", None)
    if callable(wait):
        try:
            await asyncio.wait_for(
                wait(),
                timeout=CODEX_PROCESS_STOP_GRACE_SECONDS,
            )
        except asyncio.TimeoutError:
            pass
    return docker_cleanup_confirmed


async def drain_codex_stream_group(
    stream_group: asyncio.Future[Any],
    *,
    timeout_seconds: float,
) -> bool:
    try:
        await asyncio.wait_for(
            asyncio.shield(stream_group),
            timeout=timeout_seconds,
        )
        return True
    except asyncio.TimeoutError:
        stream_group.cancel()
        try:
            await stream_group
        except (asyncio.CancelledError, Exception):
            pass
        return False


async def codex_progress_heartbeat(
    state: CodexProgressState,
    *,
    timeout_seconds: int,
) -> None:
    while True:
        await asyncio.sleep(CODEX_PROGRESS_HEARTBEAT_SECONDS)
        now = time.monotonic()
        elapsed = now - state.started_at
        remaining = max(0.0, timeout_seconds - elapsed)
        idle = now - state.last_activity_at
        emit_progress(
            "仍在运行 "
            f"{progress_duration(elapsed)}（距超时 {progress_duration(remaining)}，"
            f"parsed_events={state.event_count}，"
            f"命令={state.command_completed_count}/{state.command_started_count}，"
            f"失败命令={state.command_failed_count}，"
            f"stderr={progress_byte_count(state.stderr_bytes)}，"
            f"最近={state.last_activity}，距今 {progress_duration(idle)}）",
            context=state.context,
        )


async def run_codex_exec(
    *,
    prompt: str,
    sandbox: str,
    output_schema: Path,
    output_dir: Path,
    stem: str,
    timeout_seconds: int,
    model: str | None = None,
    reasoning_effort: str | None = None,
    role: str = "",
    runner_config: RunnerConfig | None = None,
    workspace: Path | None = None,
    workspace_read_only: bool = True,
    case_payload: dict[str, Any] | None = None,
) -> CodexRun:
    config = runner_config or RunnerConfig()
    load_and_validate_output_schema(output_schema)
    output_dir.mkdir(parents=True, exist_ok=True)
    events_path = output_dir / f"{stem}.events.jsonl"
    stderr_path = output_dir / f"{stem}.stderr.log"
    final_path = output_dir / f"{stem}.final.json"
    cleanup_codex_run_artifacts(output_dir, stem)

    docker_workspace: Path | None = None
    docker_codex_home: Path | None = None
    docker_bin_for_cleanup: str | None = None
    docker_cidfile: Path | None = None
    created_workspace = False
    container_workspace: str | None = None
    docker_image: str | None = None
    process_cwd = REPO_ROOT
    if config.isolation == "docker":
        docker_bin = ensure_docker_image(config)
        docker_bin_for_cleanup = docker_bin
        docker_cidfile = output_dir / f".{stem}.container.cid"
        docker_cidfile.unlink(missing_ok=True)
        docker_workspace = workspace
        if docker_workspace is None:
            docker_workspace = docker_workspace_for_run(
                config.docker_workspace_root,
                role=role or "worker",
                output_dir=output_dir,
                stem=stem,
            )
            prepare_docker_workspace(
                docker_workspace,
                role=role,
                case_payload=case_payload,
                query_proxy_url=config.query_proxy_url,
            )
            created_workspace = True
        else:
            docker_workspace.mkdir(parents=True, exist_ok=True)
            if case_payload is not None:
                write_json(docker_workspace / "runtime" / "current_case" / "case.json", case_payload)
            if role in DOCKER_QUERY_ROLES and config.query_proxy_url:
                install_query_proxy_wrapper(docker_workspace)

        final_path_for_codex = container_artifact_path(final_path, output_dir=output_dir)
        schema_for_codex = container_repo_path(output_schema, workspace=docker_workspace)
        command = [
            docker_bin,
            "run",
            "--rm",
            "-i",
            "--cidfile",
            str(docker_cidfile),
            "--network",
            "bridge",
            "--add-host",
            "host.docker.internal:host-gateway",
            "--workdir",
            str(CONTAINER_REPO_ROOT),
            "-e",
            "NO_COLOR=1",
            "-e",
            f"CASE_LOOP_ROLE={role}",
            "-v",
            docker_mount_arg(docker_workspace, CONTAINER_REPO_ROOT, read_only=workspace_read_only),
            "-v",
            docker_mount_arg(output_dir, CONTAINER_ARTIFACT_ROOT, read_only=False),
        ]
        for env_name in CODEX_AUTH_ENV_VARS:
            if os.environ.get(env_name):
                command.extend(["-e", env_name])
        if role in DOCKER_QUERY_ROLES and config.query_proxy_url:
            command.extend(["-e", f"CASE_LOOP_QUERY_PROXY_URL={config.query_proxy_url}"])
            if not config.query_proxy_token:
                raise SystemExit("Docker query proxy token is missing.")
            command.extend(
                ["-e", f"CASE_LOOP_QUERY_PROXY_TOKEN={config.query_proxy_token}"]
            )
        if config.codex_home:
            invocation_key = hashlib.sha256(
                f"{output_dir.resolve()}::{stem}".encode("utf-8")
            ).hexdigest()[:12]
            docker_codex_home = docker_workspace.parent / (
                f"{docker_workspace.name}_{safe_id(role or 'worker')}_"
                f"{safe_id(stem)}_{invocation_key}_codex_home"
            )
            prepare_temporary_codex_home(config.codex_home, docker_codex_home)
            command.extend(
                [
                    "-e",
                    f"CODEX_HOME={CONTAINER_CODEX_HOME}",
                    "-v",
                    docker_mount_arg(docker_codex_home, CONTAINER_CODEX_HOME, read_only=False),
                ]
            )
        command.extend(
            [
                config.docker_image,
                "codex",
                "exec",
                "--cd",
                str(CONTAINER_REPO_ROOT),
                "--dangerously-bypass-approvals-and-sandbox",
                "--json",
                "--ephemeral",
                "--skip-git-repo-check",
                "--output-schema",
                schema_for_codex,
                "-o",
                final_path_for_codex,
            ]
        )
        docker_image = config.docker_image
        container_workspace = str(CONTAINER_REPO_ROOT)
    else:
        process_cwd = workspace or REPO_ROOT
        process_schema = output_schema
        if workspace is not None:
            candidate_schema = workspace / repo_relative_path(output_schema)
            if candidate_schema.exists():
                process_schema = candidate_schema
        command = [
            resolve_codex_bin(),
            "exec",
            "--cd",
            str(process_cwd),
            "--sandbox",
            sandbox,
            "--add-dir",
            str(output_dir.resolve()),
            "--json",
            "--ephemeral",
            "--output-schema",
            str(process_schema),
            "-o",
            str(final_path),
        ]
    append_codex_model_options(
        command,
        model=model,
        reasoning_effort=reasoning_effort,
    )
    command.append("-")

    env = os.environ.copy()
    env.setdefault("NO_COLOR", "1")
    started_at = time.monotonic()
    context = codex_progress_context(
        role=role,
        stem=stem,
        case_payload=case_payload,
    )
    progress_state = CodexProgressState(context=context, started_at=started_at)
    event_decoder = CodexEventStreamDecoder(progress_state)
    role_label = CODEX_ROLE_PROGRESS_LABELS.get(role, role or "Codex")
    timed_out = False
    events_path.touch()
    stderr_path.touch()
    emit_progress(
        f"{role_label} worker 启动（model={model or 'default'}，"
        f"effort={reasoning_effort or 'default'}，timeout={timeout_seconds}s）；"
        f"事件实时写入 {progress_path(events_path)}",
        context=context,
    )
    docker_cleanup_evidence_safe = True

    async def stop_worker(worker_process: Any) -> None:
        nonlocal docker_cleanup_evidence_safe
        cleanup_confirmed = await stop_codex_process(
            worker_process,
            docker_bin=docker_bin_for_cleanup,
            docker_cidfile=docker_cidfile,
        )
        if not cleanup_confirmed and docker_cleanup_evidence_safe:
            docker_cleanup_evidence_safe = False
            emit_progress(
                "Docker container 强制清理未确认；已保留 cidfile 和临时目录供排查："
                f"{progress_path(docker_cidfile) if docker_cidfile else 'unknown'}",
                context=context,
            )

    try:
        process = await asyncio.create_subprocess_exec(
            *command,
            cwd=process_cwd,
            env=env,
            stdin=asyncio.subprocess.PIPE,
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE,
        )
        if process.stdin is None or process.stdout is None or process.stderr is None:
            await stop_worker(process)
            raise RuntimeError("Codex subprocess pipes are unavailable")
        heartbeat_task = asyncio.create_task(
            codex_progress_heartbeat(
                progress_state,
                timeout_seconds=timeout_seconds,
            )
        )
        try:
            stderr_reported = False

            def record_stderr_chunk(chunk: bytes) -> None:
                nonlocal stderr_reported
                progress_state.stderr_bytes += len(chunk)
                progress_state.last_activity = "stderr 有新内容，已保存"
                progress_state.last_activity_at = time.monotonic()
                if not stderr_reported:
                    stderr_reported = True
                    emit_progress(
                        f"stderr 已有输出，内容实时写入 {progress_path(stderr_path)}",
                        context=context,
                    )

            stdout_task = asyncio.create_task(
                stream_codex_pipe(
                    process.stdout,
                    events_path,
                    on_chunk=event_decoder.feed,
                )
            )
            stderr_task = asyncio.create_task(
                stream_codex_pipe(
                    process.stderr,
                    stderr_path,
                    on_chunk=record_stderr_chunk,
                )
            )
            stream_group = asyncio.gather(
                stdout_task,
                stderr_task,
                return_exceptions=True,
            )
            deadline = asyncio.get_running_loop().time() + timeout_seconds
            try:
                try:
                    await asyncio.wait_for(
                        send_codex_prompt_and_wait(process, prompt),
                        timeout=max(0.0, deadline - asyncio.get_running_loop().time()),
                    )
                    stream_results = await asyncio.wait_for(
                        asyncio.shield(stream_group),
                        timeout=max(0.0, deadline - asyncio.get_running_loop().time()),
                    )
                    for stream_result in stream_results:
                        if isinstance(stream_result, BaseException):
                            raise stream_result
                except asyncio.TimeoutError:
                    timed_out = True
                    emit_progress(
                        f"达到 {timeout_seconds}s 超时，正在停止 worker",
                        context=context,
                    )
                    await stop_worker(process)
                    try:
                        drained = await drain_codex_stream_group(
                            stream_group,
                            timeout_seconds=CODEX_STREAM_DRAIN_GRACE_SECONDS,
                        )
                    except (asyncio.CancelledError, Exception):
                        drained = False
                    if not drained:
                        emit_progress(
                            "worker 停止后输出流未在宽限期内结束，已保留部分日志",
                            context=context,
                        )
                except BaseException:
                    await stop_worker(process)
                    try:
                        await drain_codex_stream_group(
                            stream_group,
                            timeout_seconds=CODEX_STREAM_DRAIN_GRACE_SECONDS,
                        )
                    except (asyncio.CancelledError, Exception):
                        pass
                    raise
            finally:
                event_decoder.finish()
        finally:
            heartbeat_task.cancel()
            try:
                await heartbeat_task
            except (asyncio.CancelledError, Exception):
                pass
    finally:
        if docker_cidfile is not None and docker_cleanup_evidence_safe:
            docker_cidfile.unlink(missing_ok=True)
        if docker_codex_home is not None and docker_cleanup_evidence_safe:
            shutil.rmtree(docker_codex_home, ignore_errors=True)
        if (
            config.isolation == "docker"
            and created_workspace
            and docker_workspace is not None
            and not config.keep_docker_workspaces
            and docker_cleanup_evidence_safe
        ):
            shutil.rmtree(docker_workspace, ignore_errors=True)
    elapsed_seconds = round(time.monotonic() - started_at, 1)

    if timed_out:
        with stderr_path.open("ab") as handle:
            handle.write(f"\nTimed out after {timeout_seconds} seconds.".encode())
    final_text = final_path.read_text("utf-8") if final_path.exists() else ""
    write_elapsed_seconds(final_path, elapsed_seconds)
    run = CodexRun(
        command=tuple(command[:-1] + ["<stdin-prompt>"]),
        returncode=process.returncode if process.returncode is not None else -1,
        final_text=final_text,
        events_path=str(events_path),
        stderr_path=str(stderr_path),
        final_path=str(final_path),
        elapsed_seconds=elapsed_seconds,
        role=role,
        isolation=config.isolation,
        docker_image=docker_image,
        container_workspace=container_workspace,
    )
    result_label = "超时" if timed_out else "完成" if run.returncode == 0 else "失败"
    emit_progress(
        f"worker {result_label}（rc={run.returncode}，elapsed="
        f"{progress_duration(elapsed_seconds)}，parsed_events={progress_state.event_count}，"
        f"skipped_events={progress_state.skipped_event_count}，"
        f"unparsed_lines={progress_state.unparsed_line_count}，"
        f"命令={progress_state.command_completed_count}/"
        f"{progress_state.command_started_count}，"
        f"失败命令={progress_state.command_failed_count}）；"
        f"final={progress_path(final_path)}",
        context=context,
    )
    raise_for_systemic_codex_failure(run)
    return run


def answer_event_stream_completed(events_path: Path) -> bool:
    if not events_path.exists():
        return False
    last_event: dict[str, Any] | None = None
    try:
        with events_path.open("r", encoding="utf-8") as handle:
            for line in handle:
                text = line.strip()
                if not text:
                    continue
                try:
                    event = json.loads(text)
                except json.JSONDecodeError:
                    continue
                if isinstance(event, dict):
                    last_event = event
    except OSError:
        return False
    return bool(
        last_event
        and last_event.get("type") in {"turn.completed", "thread.completed"}
    )


def load_answer_checkpoint(
    *,
    case: BenchmarkCase,
    case_dir: Path,
    answer_stem: str,
) -> tuple[CodexRun, dict[str, Any], dict[str, Any], dict[str, Any]] | None:
    checkpoint_path = case_dir / f"{answer_stem}_checkpoint.json"
    if checkpoint_path.exists():
        try:
            checkpoint = json.loads(checkpoint_path.read_text("utf-8"))
        except (OSError, json.JSONDecodeError):
            checkpoint = {}
        if (
            isinstance(checkpoint, dict)
            and checkpoint.get("case_id") == case.case_id
            and checkpoint.get("case_fingerprint")
            == benchmark_case_fingerprint(case, 0)
            and isinstance(checkpoint.get("answer_payload"), dict)
        ):
            stored_local_eval = checkpoint.get("local_eval")
            stored_host_gate = (
                stored_local_eval.get("host_evidence_gate")
                if isinstance(stored_local_eval, dict)
                else None
            )
            original_status_override = (
                str(stored_host_gate.get("original_status") or "")
                if isinstance(stored_host_gate, dict)
                else None
            )
            answer_payload, host_gate = enforce_host_evidence_gate(
                checkpoint["answer_payload"],
                expected_case_id=case.case_id,
                ledger_path=case_dir / safe_id(answer_stem) / "case_run.json",
                original_status_override=original_status_override,
            )
            answer_run = codex_run_from_artifact(
                checkpoint.get("answer_run"),
                fallback_final_path=case_dir / f"{answer_stem}.final.json",
                role="a_answer",
            )
            return (
                answer_run,
                answer_payload,
                {
                    **evaluate_locally(case, answer_payload),
                    "host_evidence_gate": host_gate,
                },
                checkpoint.get("answer_trace_summary", {})
                if isinstance(checkpoint.get("answer_trace_summary"), dict)
                else summarize_answer_events(answer_run.events_path),
            )

    final_path = case_dir / f"{answer_stem}.final.json"
    events_path = case_dir / f"{answer_stem}.events.jsonl"
    if not final_path.exists() or not answer_event_stream_completed(events_path):
        return None
    try:
        answer_payload = json.loads(final_path.read_text("utf-8"))
    except (OSError, json.JSONDecodeError):
        return None
    if not isinstance(answer_payload, dict) or answer_payload.get("case_id") != case.case_id:
        return None
    elapsed_seconds = parse_float(answer_payload.pop("elapsed_seconds", None))
    answer_payload, host_gate = enforce_host_evidence_gate(
        answer_payload,
        expected_case_id=case.case_id,
        ledger_path=case_dir / safe_id(answer_stem) / "case_run.json",
    )
    answer_run = CodexRun(
        command=("artifact-resume",),
        returncode=0,
        final_text=json.dumps(answer_payload, ensure_ascii=False),
        events_path=str(events_path),
        stderr_path=str(case_dir / f"{answer_stem}.stderr.log"),
        final_path=str(final_path),
        elapsed_seconds=elapsed_seconds,
        role="a_answer",
        isolation="artifact",
    )
    local_eval = evaluate_locally(case, answer_payload)
    local_eval["host_evidence_gate"] = host_gate
    trace_summary = summarize_answer_events(events_path)
    write_json(
        checkpoint_path,
        {
            "checkpoint_version": 1,
            "legacy_migrated": True,
            "case_id": case.case_id,
            "case_fingerprint": benchmark_case_fingerprint(case, 0),
            "answer_run": asdict(answer_run),
            "answer_payload": answer_payload,
            "local_eval": local_eval,
            "answer_trace_summary": trace_summary,
        },
    )
    return answer_run, answer_payload, local_eval, trace_summary


async def run_answer_evaluation_cycle(
    *,
    case: BenchmarkCase,
    case_dir: Path,
    stem_prefix: str,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    scoring_rubric: dict[str, Any] | None = None,
    runner_config: RunnerConfig | None = None,
    answer_workspace: Path | None = None,
    evaluation_workspace: Path | None = None,
    reuse_completed_answer: bool = False,
    require_completed_answer: bool = False,
) -> AnswerEvaluationCycle:
    answer_stem = f"{stem_prefix}_answer" if stem_prefix else "answer"
    evaluation_stem = f"{stem_prefix}_evaluation" if stem_prefix else "evaluation"
    answer_role = "a_replay" if stem_prefix.startswith(("replay", "regression")) else "a_answer"
    ledger_path, worker_ledger_path, ledger_ref = answer_evidence_ledger_paths(
        case_dir=case_dir,
        answer_stem=answer_stem,
        runner_config=runner_config,
    )

    checkpoint = (
        load_answer_checkpoint(case=case, case_dir=case_dir, answer_stem=answer_stem)
        if reuse_completed_answer
        else None
    )
    if require_completed_answer and not reuse_completed_answer:
        raise ValueError("require_completed_answer requires reuse_completed_answer=True")
    if require_completed_answer and checkpoint is None:
        raise SystemExit(
            f"case {case.case_id} 的已完成 answer checkpoint 不可用；"
            "为保证每个 case 只归因一次，拒绝自动重跑"
        )
    if checkpoint is not None:
        answer_run, answer_payload, local_eval, answer_trace_summary = checkpoint
    else:
        ledger_path.unlink(missing_ok=True)
        answer_run = await run_codex_exec(
            prompt=answer_prompt(
                case,
                evidence_ledger_path=str(worker_ledger_path),
                evidence_ledger_ref=ledger_ref,
            ),
            sandbox="read-only",
            output_schema=DEFAULT_ANSWER_SCHEMA,
            output_dir=case_dir,
            stem=answer_stem,
            timeout_seconds=timeout_seconds,
            model=answer_model,
            reasoning_effort=answer_reasoning_effort,
            role=answer_role,
            runner_config=runner_config,
            workspace=answer_workspace,
            workspace_read_only=True,
            case_payload=public_case_payload(case),
        )
        answer_payload = parse_json_response(answer_run.final_text)
        answer_payload, host_gate = enforce_host_evidence_gate(
            answer_payload,
            expected_case_id=case.case_id,
            ledger_path=ledger_path,
        )
        local_eval = evaluate_locally(case, answer_payload)
        local_eval["host_evidence_gate"] = host_gate
        answer_trace_summary = summarize_answer_events(answer_run.events_path)
        if answer_run.returncode == 0 and answer_payload.get("case_id") == case.case_id:
            write_json(
                case_dir / f"{answer_stem}_checkpoint.json",
                {
                    "checkpoint_version": 1,
                    "case_id": case.case_id,
                    "case_fingerprint": benchmark_case_fingerprint(case, 0),
                    "answer_run": asdict(answer_run),
                    "answer_payload": answer_payload,
                    "local_eval": local_eval,
                    "answer_trace_summary": answer_trace_summary,
                },
            )
    if answer_run.returncode != 0:
        return AnswerEvaluationCycle(
            answer_run=answer_run,
            answer_payload=answer_payload,
            local_eval=local_eval,
            evaluation_run=None,
            evaluation_payload={
                "status": "answer_worker_failed",
                "should_optimize": False,
                "summary": "答案 worker 执行失败，跳过模型评估与项目优化。",
            },
            answer_trace_summary=answer_trace_summary,
        )

    evaluation_run = await run_codex_exec(
        prompt=evaluation_prompt(
            case,
            answer_payload,
            local_eval,
            scoring_rubric,
            answer_trace_summary,
        ),
        sandbox="read-only",
        output_schema=DEFAULT_EVALUATION_SCHEMA,
        output_dir=case_dir,
        stem=evaluation_stem,
        timeout_seconds=timeout_seconds,
        model=evaluation_model,
        reasoning_effort=evaluation_reasoning_effort,
        role="b_evaluation",
        runner_config=runner_config,
        workspace=evaluation_workspace,
        workspace_read_only=True,
    )
    evaluation_payload = parse_json_response(evaluation_run.final_text)
    return AnswerEvaluationCycle(
        answer_run=answer_run,
        answer_payload=answer_payload,
        local_eval=local_eval,
        evaluation_run=evaluation_run,
        evaluation_payload=evaluation_payload,
        answer_trace_summary=answer_trace_summary,
    )


async def run_answer_only_probe(
    *,
    case: ProbeCase,
    case_dir: Path,
    stem_prefix: str,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    runner_config: RunnerConfig | None = None,
) -> dict[str, Any]:
    answer_stem = f"{stem_prefix}_answer" if stem_prefix else "answer"
    ledger_path, worker_ledger_path, ledger_ref = answer_evidence_ledger_paths(
        case_dir=case_dir,
        answer_stem=answer_stem,
        runner_config=runner_config,
    )
    ledger_path.unlink(missing_ok=True)
    answer_run = await run_codex_exec(
        prompt=answer_prompt(
            case,
            evidence_ledger_path=str(worker_ledger_path),
            evidence_ledger_ref=ledger_ref,
        ),
        sandbox="read-only",
        output_schema=DEFAULT_ANSWER_SCHEMA,
        output_dir=case_dir,
        stem=answer_stem,
        timeout_seconds=timeout_seconds,
        model=answer_model,
        reasoning_effort=answer_reasoning_effort,
        role="a_probe",
        runner_config=runner_config,
        workspace_read_only=True,
        case_payload=public_case_payload(case),
    )
    answer_payload, host_gate = enforce_host_evidence_gate(
        parse_json_response(answer_run.final_text),
        expected_case_id=case.case_id,
        ledger_path=ledger_path,
    )

    return {
        "run": asdict(answer_run),
        "answer_payload": answer_payload,
        "host_evidence_gate": host_gate,
        "elapsed_seconds": answer_run.elapsed_seconds,
        "succeeded": answer_run.returncode == 0,
    }


def evaluation_artifact(cycle: AnswerEvaluationCycle) -> dict[str, Any]:
    return {
        "run": asdict(cycle.answer_run),
        "answer_payload": cycle.answer_payload,
        "local_eval": cycle.local_eval,
        "answer_trace_summary": cycle.answer_trace_summary,
        "evaluation_run": asdict(cycle.evaluation_run) if cycle.evaluation_run else None,
        "evaluation_payload": cycle.evaluation_payload,
    }


def percentile(values: list[float], fraction: float) -> float | None:
    clean = sorted(value for value in values if value >= 0)
    if not clean:
        return None
    if len(clean) == 1:
        return clean[0]
    position = (len(clean) - 1) * min(max(fraction, 0.0), 1.0)
    lower = int(position)
    upper = min(lower + 1, len(clean) - 1)
    weight = position - lower
    return clean[lower] * (1 - weight) + clean[upper] * weight


def answer_efficiency_metrics(cycle: AnswerEvaluationCycle) -> dict[str, Any]:
    trace = cycle.answer_trace_summary
    usage = trace.get("usage") if isinstance(trace.get("usage"), dict) else {}
    input_tokens = int(usage.get("input_tokens") or 0)
    cached_input_tokens = int(usage.get("cached_input_tokens") or 0)
    output_tokens = int(usage.get("output_tokens") or 0)
    reasoning_tokens = int(usage.get("reasoning_output_tokens") or 0)
    return {
        "elapsed_seconds": cycle.answer_run.elapsed_seconds,
        "input_tokens": input_tokens,
        "cached_input_tokens": cached_input_tokens,
        "uncached_input_tokens": max(input_tokens - cached_input_tokens, 0),
        "output_tokens": output_tokens,
        "reasoning_tokens": reasoning_tokens,
        "total_visible_tokens": input_tokens + output_tokens,
        "command_count": int(trace.get("command_count") or 0),
        "readonly_query_count": int(trace.get("readonly_query_count") or 0),
        "failed_command_count": int(trace.get("failed_command_count") or 0),
        "repeated_command_count": int(trace.get("repeated_command_count") or 0),
        "long_output_command_count": int(trace.get("long_output_command_count") or 0),
        "waste_indicators": string_list(trace.get("waste_indicators")),
    }


def metric_distribution(samples: list[dict[str, Any]], metric: str) -> dict[str, Any]:
    values = [
        float(value)
        for sample in samples
        if (value := sample.get("efficiency", {}).get(metric)) is not None
    ]
    return {
        "count": len(values),
        "median": statistics.median(values) if values else None,
        "p95": percentile(values, 0.95),
        "mean": statistics.fmean(values) if values else None,
        "min": min(values) if values else None,
        "max": max(values) if values else None,
    }


def summarize_ab_samples(samples: list[dict[str, Any]]) -> dict[str, Any]:
    judge_payloads = [
        sample.get("judge_payload", {})
        for sample in samples
        if isinstance(sample.get("judge_payload"), dict)
    ]
    pass_count = sum(
        1
        for sample in samples
        if sample.get("judge_payload", {}).get("status") == "pass"
        and sample.get("judge_payload", {}).get("evidence_coverage_sufficient") is True
        and not string_list(sample.get("judge_payload", {}).get("unsupported_claims"))
        and (
            sample.get("answer_status") != "confirmed"
            or sample.get("judge_payload", {}).get("confirmed_correct") is True
        )
    )
    scores = [
        value
        for payload in judge_payloads
        if (value := parse_float(payload.get("score"))) is not None
    ]
    confirmed_samples = [
        sample
        for sample in samples
        if sample.get("answer_status") == "confirmed"
    ]
    confirmed_correct = sum(
        1
        for sample in confirmed_samples
        if sample.get("judge_payload", {}).get("confirmed_correct") is True
    )
    coverage_rates: dict[str, float] = {}
    for slot in AB_CORE_EVIDENCE_SLOTS:
        coverage_rates[slot] = (
            sum(
                1
                for sample in samples
                if sample.get("evidence_slot_coverage", {}).get(slot) is True
            )
            / len(samples)
            if samples
            else 0.0
        )
    judge_coverage_count = sum(
        1
        for payload in judge_payloads
        if payload.get("evidence_coverage_sufficient") is True
    )
    unsupported_positive_turn_count = sum(
        len(sample.get("unsupported_positive_gain_turns", []))
        for sample in samples
    )
    judge_unsupported_claim_count = sum(
        len(string_list(payload.get("unsupported_claims")))
        for payload in judge_payloads
    )
    metrics = {
        metric: metric_distribution(samples, metric)
        for metric in (
            "elapsed_seconds",
            "reasoning_tokens",
            "input_tokens",
            "uncached_input_tokens",
            "output_tokens",
            "command_count",
            "readonly_query_count",
            "failed_command_count",
            "repeated_command_count",
            "long_output_command_count",
        )
    }
    return {
        "sample_count": len(samples),
        "answer_success_count": sum(
            1 for sample in samples if sample.get("answer_succeeded") is True
        ),
        "evaluation_success_count": sum(
            1 for sample in samples if sample.get("evaluation_succeeded") is True
        ),
        "judge_success_count": sum(1 for sample in samples if sample.get("judge_succeeded")),
        "pass_count": pass_count,
        "pass_rate": pass_count / len(samples) if samples else 0.0,
        "mean_score": statistics.fmean(scores) if scores else None,
        "confirmed_count": len(confirmed_samples),
        "confirmed_correct_count": confirmed_correct,
        "confirmed_accuracy": (
            confirmed_correct / len(confirmed_samples) if confirmed_samples else 1.0
        ),
        "judge_evidence_coverage_rate": (
            judge_coverage_count / len(samples) if samples else 0.0
        ),
        "evidence_slot_coverage_rates": coverage_rates,
        "unsupported_positive_turn_count": unsupported_positive_turn_count,
        "judge_unsupported_claim_count": judge_unsupported_claim_count,
        "metrics": metrics,
    }


def ratio_at_most(
    baseline: float | None,
    candidate: float | None,
    maximum_ratio: float,
) -> bool:
    if baseline is None or candidate is None or baseline <= 0:
        return False
    return candidate <= baseline * maximum_ratio


def metric_pair_improved(
    baseline_summary: dict[str, Any],
    candidate_summary: dict[str, Any],
    metric: str,
    maximum_ratio: float,
) -> bool:
    baseline_metric = baseline_summary.get("metrics", {}).get(metric, {})
    candidate_metric = candidate_summary.get("metrics", {}).get(metric, {})
    if (
        baseline_summary.get("sample_count", 0) <= 0
        or candidate_summary.get("sample_count", 0) <= 0
        or baseline_metric.get("count") != baseline_summary.get("sample_count")
        or candidate_metric.get("count") != candidate_summary.get("sample_count")
    ):
        return False
    return ratio_at_most(
        parse_float(baseline_metric.get("median")),
        parse_float(candidate_metric.get("median")),
        maximum_ratio,
    ) and ratio_at_most(
        parse_float(baseline_metric.get("p95")),
        parse_float(candidate_metric.get("p95")),
        maximum_ratio,
    )


def metric_pair_not_regressed(
    baseline_summary: dict[str, Any],
    candidate_summary: dict[str, Any],
    metric: str,
    maximum_ratio: float,
) -> bool:
    baseline_metric = baseline_summary.get("metrics", {}).get(metric, {})
    candidate_metric = candidate_summary.get("metrics", {}).get(metric, {})
    if (
        baseline_summary.get("sample_count", 0) <= 0
        or candidate_summary.get("sample_count", 0) <= 0
        or baseline_metric.get("count") != baseline_summary.get("sample_count")
        or candidate_metric.get("count") != candidate_summary.get("sample_count")
    ):
        return False
    for key in ("median", "p95"):
        baseline_value = parse_float(baseline_metric.get(key))
        candidate_value = parse_float(candidate_metric.get(key))
        if (
            baseline_value is None
            or candidate_value is None
            or baseline_value <= 0
            or candidate_value < 0
            or candidate_value > baseline_value * maximum_ratio
        ):
            return False
    return True


def ab_quality_improvement(
    baseline: dict[str, Any],
    candidate: dict[str, Any],
    *,
    score_min_delta: float = DEFAULT_AB_QUALITY_SCORE_MIN_DELTA,
) -> dict[str, Any]:
    """Describe material quality gains without using efficiency as a proxy."""

    pass_rate_delta = candidate["pass_rate"] - baseline["pass_rate"]
    confirmed_accuracy_delta = (
        candidate["confirmed_accuracy"] - baseline["confirmed_accuracy"]
    )
    judge_coverage_delta = (
        candidate["judge_evidence_coverage_rate"]
        - baseline["judge_evidence_coverage_rate"]
    )
    baseline_score = parse_float(baseline.get("mean_score"))
    candidate_score = parse_float(candidate.get("mean_score"))
    mean_score_delta = (
        candidate_score - baseline_score
        if baseline_score is not None and candidate_score is not None
        else None
    )
    evidence_slot_deltas = {
        slot: (
            candidate["evidence_slot_coverage_rates"].get(slot, 0.0)
            - baseline["evidence_slot_coverage_rates"].get(slot, 0.0)
        )
        for slot in AB_CORE_EVIDENCE_SLOTS
    }
    signals = {
        "pass_rate": pass_rate_delta > 0,
        "confirmed_accuracy": confirmed_accuracy_delta > 0,
        "judge_evidence_coverage": judge_coverage_delta > 0,
        "mean_score": (
            mean_score_delta is not None
            and (
                mean_score_delta >= score_min_delta
                or math.isclose(
                    mean_score_delta,
                    score_min_delta,
                    rel_tol=0.0,
                    abs_tol=1e-9,
                )
            )
        ),
        "evidence_slot_coverage": any(
            delta > 0 for delta in evidence_slot_deltas.values()
        ),
    }
    return {
        "improved": any(signals.values()),
        "signals": signals,
        "pass_rate_delta": pass_rate_delta,
        "confirmed_accuracy_delta": confirmed_accuracy_delta,
        "judge_evidence_coverage_delta": judge_coverage_delta,
        "mean_score_delta": mean_score_delta,
        "score_min_delta": score_min_delta,
        "evidence_slot_coverage_deltas": evidence_slot_deltas,
    }


def compare_ab_samples(
    *,
    baseline_samples: list[dict[str, Any]],
    candidate_samples: list[dict[str, Any]],
    repeats: int,
    efficiency_max_ratio: float = DEFAULT_AB_EFFICIENCY_MAX_RATIO,
    holdout_max_regression_ratio: float = DEFAULT_AB_HOLDOUT_MAX_REGRESSION_RATIO,
) -> dict[str, Any]:
    baseline = summarize_ab_samples(baseline_samples)
    candidate = summarize_ab_samples(candidate_samples)
    baseline_representative = summarize_ab_samples(
        [sample for sample in baseline_samples if sample.get("case_role") == "representative"]
    )
    candidate_representative = summarize_ab_samples(
        [
            sample
            for sample in candidate_samples
            if sample.get("case_role") == "representative"
        ]
    )
    case_ids = sorted(
        {
            str(sample.get("case_id"))
            for sample in baseline_samples + candidate_samples
            if str(sample.get("case_id") or "").strip()
        }
    )
    case_checks: list[dict[str, Any]] = []
    for case_id in case_ids:
        before = summarize_ab_samples(
            [sample for sample in baseline_samples if sample.get("case_id") == case_id]
        )
        after = summarize_ab_samples(
            [sample for sample in candidate_samples if sample.get("case_id") == case_id]
        )
        coverage_not_down = all(
            after["evidence_slot_coverage_rates"].get(slot, 0.0)
            >= before["evidence_slot_coverage_rates"].get(slot, 0.0)
            for slot in AB_CORE_EVIDENCE_SLOTS
        )
        score_not_down = (
            before["mean_score"] is None
            or after["mean_score"] is not None
            and after["mean_score"] + 0.01 >= before["mean_score"]
        )
        case_checks.append(
            {
                "case_id": case_id,
                "role": next(
                    (
                        str(sample.get("case_role") or "")
                        for sample in candidate_samples + baseline_samples
                        if sample.get("case_id") == case_id
                    ),
                    "",
                ),
                "baseline": before,
                "candidate": after,
                "pass_rate_not_down": after["pass_rate"] >= before["pass_rate"],
                "confirmed_accuracy_not_down": (
                    after["confirmed_accuracy"] >= before["confirmed_accuracy"]
                ),
                "evidence_coverage_not_down": coverage_not_down
                and after["judge_evidence_coverage_rate"]
                >= before["judge_evidence_coverage_rate"],
                "score_not_down": score_not_down,
                "repeat_count_valid": (
                    before["sample_count"] >= repeats and after["sample_count"] >= repeats
                ),
            }
        )

    global_coverage_not_down = all(
        candidate["evidence_slot_coverage_rates"].get(slot, 0.0)
        >= baseline["evidence_slot_coverage_rates"].get(slot, 0.0)
        for slot in AB_CORE_EVIDENCE_SLOTS
    ) and candidate["judge_evidence_coverage_rate"] >= baseline["judge_evidence_coverage_rate"]
    score_not_down = (
        baseline["mean_score"] is None
        or candidate["mean_score"] is not None
        and candidate["mean_score"] + 0.01 >= baseline["mean_score"]
    )
    quality_non_inferior = (
        baseline["answer_success_count"] == baseline["sample_count"]
        and baseline["evaluation_success_count"] == baseline["sample_count"]
        and baseline["judge_success_count"] == baseline["sample_count"]
        and candidate["answer_success_count"] == candidate["sample_count"]
        and candidate["evaluation_success_count"] == candidate["sample_count"]
        and candidate["judge_success_count"] == candidate["sample_count"]
        and candidate["pass_rate"] >= baseline["pass_rate"]
        and candidate["confirmed_accuracy"] >= baseline["confirmed_accuracy"]
        and global_coverage_not_down
        and candidate["unsupported_positive_turn_count"] == 0
        and score_not_down
        and all(
            item["pass_rate_not_down"]
            and item["confirmed_accuracy_not_down"]
            and item["evidence_coverage_not_down"]
            and item["score_not_down"]
            and item["repeat_count_valid"]
            for item in case_checks
        )
    )
    quality_improvement = ab_quality_improvement(baseline, candidate)
    representative_quality_improvement = ab_quality_improvement(
        baseline_representative,
        candidate_representative,
    )
    elapsed_improved = metric_pair_improved(
        baseline, candidate, "elapsed_seconds", efficiency_max_ratio
    )
    reasoning_improved = metric_pair_improved(
        baseline, candidate, "reasoning_tokens", efficiency_max_ratio
    )
    elapsed_not_regressed = metric_pair_not_regressed(
        baseline,
        candidate,
        "elapsed_seconds",
        holdout_max_regression_ratio,
    )
    reasoning_not_regressed = metric_pair_not_regressed(
        baseline,
        candidate,
        "reasoning_tokens",
        holdout_max_regression_ratio,
    )
    efficiency_improved = (
        elapsed_improved or reasoning_improved
    ) and elapsed_not_regressed and reasoning_not_regressed

    representative_elapsed_improved = metric_pair_improved(
        baseline_representative,
        candidate_representative,
        "elapsed_seconds",
        efficiency_max_ratio,
    )
    representative_reasoning_improved = metric_pair_improved(
        baseline_representative,
        candidate_representative,
        "reasoning_tokens",
        efficiency_max_ratio,
    )
    representative_elapsed_not_regressed = metric_pair_not_regressed(
        baseline_representative,
        candidate_representative,
        "elapsed_seconds",
        holdout_max_regression_ratio,
    )
    representative_reasoning_not_regressed = metric_pair_not_regressed(
        baseline_representative,
        candidate_representative,
        "reasoning_tokens",
        holdout_max_regression_ratio,
    )
    representative_efficiency_improved = (
        representative_elapsed_improved or representative_reasoning_improved
    ) and representative_elapsed_not_regressed and representative_reasoning_not_regressed

    baseline_holdout = summarize_ab_samples(
        [sample for sample in baseline_samples if sample.get("case_role") == "holdout"]
    )
    candidate_holdout = summarize_ab_samples(
        [sample for sample in candidate_samples if sample.get("case_role") == "holdout"]
    )
    holdout_present = bool(baseline_holdout["sample_count"] and candidate_holdout["sample_count"])
    holdout_efficiency_not_regressed = holdout_present and (
        metric_pair_not_regressed(
            baseline_holdout,
            candidate_holdout,
            "elapsed_seconds",
            holdout_max_regression_ratio,
        )
        and metric_pair_not_regressed(
            baseline_holdout,
            candidate_holdout,
            "reasoning_tokens",
            holdout_max_regression_ratio,
        )
    )
    efficiency_not_regressed = elapsed_not_regressed and reasoning_not_regressed
    representative_efficiency_not_regressed = (
        representative_elapsed_not_regressed
        and representative_reasoning_not_regressed
    )
    efficiency_acceptance_path = (
        quality_non_inferior
        and efficiency_improved
        and representative_efficiency_improved
        and holdout_efficiency_not_regressed
    )
    quality_acceptance_path = (
        quality_non_inferior
        and quality_improvement["improved"]
        and representative_quality_improvement["improved"]
        and efficiency_not_regressed
        and representative_efficiency_not_regressed
        and holdout_efficiency_not_regressed
    )
    passed = efficiency_acceptance_path or quality_acceptance_path
    if quality_acceptance_path and efficiency_acceptance_path:
        acceptance_path = "quality_and_efficiency"
    elif quality_acceptance_path:
        acceptance_path = "quality_improvement"
    elif efficiency_acceptance_path:
        acceptance_path = "efficiency_improvement"
    else:
        acceptance_path = ""
    efficiency_refinement_needed = (
        quality_non_inferior
        and not passed
        and holdout_efficiency_not_regressed
        and not representative_efficiency_improved
    )
    return {
        "passed": passed,
        "acceptance_path": acceptance_path,
        "quality_acceptance_path": quality_acceptance_path,
        "efficiency_acceptance_path": efficiency_acceptance_path,
        "quality_non_inferior": quality_non_inferior,
        "quality_materially_improved": quality_improvement["improved"],
        "representative_quality_materially_improved": (
            representative_quality_improvement["improved"]
        ),
        "quality_improvement": quality_improvement,
        "representative_quality_improvement": representative_quality_improvement,
        "efficiency_improved": efficiency_improved,
        "elapsed_improved": elapsed_improved,
        "reasoning_tokens_improved": reasoning_improved,
        "elapsed_not_regressed": elapsed_not_regressed,
        "reasoning_tokens_not_regressed": reasoning_not_regressed,
        "efficiency_not_regressed": efficiency_not_regressed,
        "representative_efficiency_improved": representative_efficiency_improved,
        "representative_elapsed_improved": representative_elapsed_improved,
        "representative_reasoning_tokens_improved": representative_reasoning_improved,
        "representative_elapsed_not_regressed": representative_elapsed_not_regressed,
        "representative_reasoning_tokens_not_regressed": (
            representative_reasoning_not_regressed
        ),
        "representative_efficiency_not_regressed": (
            representative_efficiency_not_regressed
        ),
        "holdout_present": holdout_present,
        "holdout_efficiency_not_regressed": holdout_efficiency_not_regressed,
        "efficiency_refinement_needed": efficiency_refinement_needed,
        "efficiency_max_ratio": efficiency_max_ratio,
        "holdout_max_regression_ratio": holdout_max_regression_ratio,
        "baseline": baseline,
        "candidate": candidate,
        "baseline_representative": baseline_representative,
        "candidate_representative": candidate_representative,
        "baseline_holdout": baseline_holdout,
        "candidate_holdout": candidate_holdout,
        "case_checks": case_checks,
    }


def should_run_efficiency_refinement(effect_payload: dict[str, Any]) -> bool:
    """Decide whether an A/B failure should enter the efficiency-only repair loop.

    New A/B summaries make this decision explicitly.  The fallback preserves the
    previous behavior for persisted summaries and test doubles created before the
    field existed.
    """

    if effect_payload.get("passed") is True:
        return False
    summary = effect_payload.get("summary", {})
    explicit_decision = summary.get("efficiency_refinement_needed")
    if isinstance(explicit_decision, bool):
        return explicit_decision
    if summary.get("quality_non_inferior") is not True:
        return False
    if summary.get("holdout_efficiency_not_regressed") is False:
        return False
    return summary.get("representative_efficiency_improved") is not True


def build_efficiency_diagnosis(
    *,
    comparison: dict[str, Any],
    candidate_samples: list[dict[str, Any]],
) -> dict[str, Any]:
    baseline_metrics = comparison.get("baseline_representative", {}).get("metrics", {})
    candidate_metrics = comparison.get("candidate_representative", {}).get("metrics", {})
    baseline_reasoning_median = parse_float(
        baseline_metrics.get("reasoning_tokens", {}).get("median")
    ) or 0.0
    baseline_elapsed_median = parse_float(
        baseline_metrics.get("elapsed_seconds", {}).get("median")
    ) or 0.0
    costly_samples: list[dict[str, Any]] = []
    for sample in candidate_samples:
        if sample.get("case_role") == "holdout":
            continue
        efficiency = sample.get("efficiency", {})
        reasoning_tokens = parse_float(efficiency.get("reasoning_tokens")) or 0.0
        elapsed_seconds = parse_float(efficiency.get("elapsed_seconds")) or 0.0
        if reasoning_tokens <= baseline_reasoning_median and elapsed_seconds <= baseline_elapsed_median:
            continue
        turn_by_id = {
            turn.get("turn_id"): turn
            for turn in list_of_dicts(sample.get("trajectory_turns"))
            if isinstance(turn.get("turn_id"), int)
        }
        costly_turns = []
        for gain in list_of_dicts(sample.get("turn_gains")):
            if gain.get("gain_label") not in {"negative_gain", "wasted_gain", "neutral_gain"}:
                continue
            turn = turn_by_id.get(gain.get("turn_id"), {})
            costly_turns.append(
                {
                    "turn_id": gain.get("turn_id"),
                    "turn_type": gain.get("turn_type"),
                    "gain_label": gain.get("gain_label"),
                    "reason": gain.get("reason", ""),
                    "evidence_gap_before": turn.get("evidence_gap_before", ""),
                    "actions": turn.get("actions", []),
                    "decision_after": turn.get("decision_after", ""),
                }
            )
        costly_samples.append(
            {
                "case_id": sample.get("case_id"),
                "case_role": sample.get("case_role"),
                "repeat_index": sample.get("repeat_index"),
                "reasoning_tokens": reasoning_tokens,
                "elapsed_seconds": elapsed_seconds,
                "baseline_reasoning_median": baseline_reasoning_median,
                "baseline_elapsed_median": baseline_elapsed_median,
                "waste_indicators": efficiency.get("waste_indicators", []),
                "failed_command_count": efficiency.get("failed_command_count", 0),
                "repeated_command_count": efficiency.get("repeated_command_count", 0),
                "long_output_command_count": efficiency.get("long_output_command_count", 0),
                "costly_turns": costly_turns,
            }
        )
    costly_samples.sort(
        key=lambda item: (
            item["reasoning_tokens"] - item["baseline_reasoning_median"],
            item["elapsed_seconds"] - item["baseline_elapsed_median"],
        ),
        reverse=True,
    )
    return {
        "quality_non_inferior": comparison.get("quality_non_inferior", False),
        "quality_materially_improved": comparison.get(
            "representative_quality_materially_improved", False
        ),
        "acceptance_path": comparison.get("acceptance_path", ""),
        "efficiency_improved": comparison.get(
            "representative_efficiency_improved", False
        ),
        "baseline_metrics": baseline_metrics,
        "candidate_metrics": candidate_metrics,
        "costly_samples": costly_samples[:12],
        "repair_instruction": (
            "优先修正 repeated/failed/long-output 对应的 wasted 或 negative turn；"
            "保留所有已覆盖证据槽，并把相同关键证据提前到更少动作中。"
        ),
    }


def list_of_dicts(value: Any) -> list[dict[str, Any]]:
    if not isinstance(value, list):
        return []
    return [item for item in value if isinstance(item, dict)]


def turn_gain_score(label: Any) -> int:
    return TURN_GAIN_SCORES.get(str(label or ""), 0)


def string_list(value: Any) -> list[str]:
    if not isinstance(value, list):
        return []
    return [str(item) for item in value if str(item).strip()]


def action_text(action: Any) -> str:
    if isinstance(action, dict):
        return " ".join(
            str(action.get(key, ""))
            for key in ("action_type", "artifact_ref", "observation_ref", "description")
            if str(action.get(key, "")).strip()
        )
    return str(action or "")


def action_has_ref(action: Any) -> bool:
    if not isinstance(action, dict):
        return False
    return bool(str(action.get("artifact_ref") or "").strip()) or bool(
        str(action.get("observation_ref") or "").strip()
    )


def trajectory_turns(answer_payload: dict[str, Any]) -> list[dict[str, Any]]:
    return list_of_dicts(answer_payload.get("trajectory_turns"))


def turn_gain_by_id(evaluation_payload: dict[str, Any]) -> dict[int, dict[str, Any]]:
    gains: dict[int, dict[str, Any]] = {}
    for gain in normalized_turn_gains(evaluation_payload):
        turn_id = gain.get("turn_id")
        if isinstance(turn_id, int):
            gains[turn_id] = gain
    return gains


def evaluate_turn_support(
    *,
    turn: dict[str, Any],
    answer_payload: dict[str, Any],
    answer_trace_summary: dict[str, Any],
    previous_slots: set[str],
) -> tuple[str, str]:
    turn_type = str(turn.get("turn_type") or "")
    actions = turn.get("actions") if isinstance(turn.get("actions"), list) else []
    action_blob = " ".join(action_text(action) for action in actions)
    observation_blob = " ".join(
        str(turn.get(key) or "")
        for key in ("observation", "evidence_state_after", "decision_after")
    )
    blob = f"{action_blob} {observation_blob}"
    has_structured_ref = any(action_has_ref(action) for action in actions)
    evidence_refs = answer_payload.get("evidence_refs") if isinstance(answer_payload.get("evidence_refs"), list) else []
    readonly_count = int(answer_trace_summary.get("readonly_query_count") or 0)
    command_kinds = answer_trace_summary.get("command_kinds") if isinstance(answer_trace_summary.get("command_kinds"), dict) else {}

    if has_structured_ref:
        return "supported", "turn action includes artifact_ref or observation_ref"

    if turn_type == "object_value_turn":
        if readonly_count > 0 or re.search(r"\b(sql|query|readonly|查数|查询|失败查询|结果表|源事实)\b", blob, re.I):
            return "weakly_supported", "object value turn has query-like action or visible readonly query"
        return "unsupported", "object_value_turn lacks query result or failed query reference"

    if turn_type == "code_trace_turn":
        if evidence_refs or re.search(r"(knowledge/code|\.sql|\.py|行|代码|rg|sed|file)", blob, re.I):
            return "weakly_supported", "code_trace_turn references local code or answer evidence refs"
        if int(command_kinds.get("search", 0) or 0) or int(command_kinds.get("file_read", 0) or 0):
            return "weakly_supported", "visible tool trace contains search/file_read commands"
        return "unsupported", "code_trace_turn lacks file path or code evidence"

    if turn_type == "hypothesis_update_turn":
        referenced_slots = {
            slot
            for slot in previous_slots
            if slot and slot in blob
        }
        if referenced_slots or re.search(r"(反证|切换|pending|exclude|排除|继续|假设)", blob, re.I):
            return "weakly_supported", "hypothesis_update_turn references prior evidence or explicit decision"
        return "unsupported", "hypothesis_update_turn does not cite prior evidence slot or decision"

    if turn_type == "review_gate_turn":
        if re.search(r"(confirmed|pending|pass|block|revise|证据槽|首次异常|review)", blob, re.I):
            return "weakly_supported", "review_gate_turn checks output status or evidence slots"
        return "unsupported", "review_gate_turn lacks confirmed/pending evidence gate"

    if turn_type in {"route_turn", "output_turn"}:
        if actions or observation_blob.strip():
            return "weakly_supported", f"{turn_type} has observable action or state"
        return "unsupported", f"{turn_type} has no observable action"

    return "unsupported", "unknown turn_type"


def build_turn_quality_audit(
    *,
    answer_payload: dict[str, Any],
    evaluation_payload: dict[str, Any],
    answer_trace_summary: dict[str, Any],
) -> dict[str, Any]:
    gain_by_id = turn_gain_by_id(evaluation_payload)
    turns = []
    previous_slots: set[str] = set()
    unsupported_positive: list[int] = []
    seen_turn_ids: set[int] = set()
    for turn in trajectory_turns(answer_payload):
        turn_id = turn.get("turn_id")
        turn_id_int = turn_id if isinstance(turn_id, int) else len(turns) + 1
        seen_turn_ids.add(turn_id_int)
        support_status, support_reason = evaluate_turn_support(
            turn=turn,
            answer_payload=answer_payload,
            answer_trace_summary=answer_trace_summary,
            previous_slots=previous_slots,
        )
        gain = gain_by_id.get(turn_id_int, {})
        if support_status == "unsupported" and gain.get("gain_label") == "positive_gain":
            unsupported_positive.append(turn_id_int)
        previous_slots.update(string_list(gain.get("filled_evidence_slots")))
        turns.append(
            {
                "turn_id": turn_id_int,
                "turn_type": str(turn.get("turn_type") or ""),
                "support_status": support_status,
                "support_reason": support_reason,
            }
        )
    for turn_id, gain in gain_by_id.items():
        if turn_id in seen_turn_ids:
            continue
        if gain.get("gain_label") == "positive_gain":
            unsupported_positive.append(turn_id)
            turns.append(
                {
                    "turn_id": turn_id,
                    "turn_type": str(gain.get("turn_type") or ""),
                    "support_status": "unsupported",
                    "support_reason": "turn_gain has no matching trajectory_turn",
                }
            )
    unsupported_count = sum(1 for item in turns if item["support_status"] == "unsupported")
    if unsupported_positive:
        risk = "high"
    elif unsupported_count:
        risk = "medium"
    else:
        risk = "low"
    return {
        "unsupported_turn_count": unsupported_count,
        "unsupported_positive_gain_turns": unsupported_positive,
        "hallucination_risk": risk,
        "turns": turns,
    }


def default_evidence_slot_coverage() -> dict[str, bool]:
    return {
        "user_counterfactual_parsed": False,
        "actual_result_checked": False,
        "expected_value_checked": False,
        "source_fact_checked": False,
        "first_abnormal_layer_identified": False,
        "code_mechanism_verified": False,
        "hypothesis_consistency_checked": False,
        "review_gate_passed": False,
        "recommendation_source_checked": False,
        "inventory_snapshot_checked": False,
        "in_transit_status_checked": False,
        "order_window_checked": False,
        "store_item_scope_checked": False,
        "material_status_checked": False,
        "writeout_push_checked": False,
    }


def normalized_turn_gains(evaluation_payload: dict[str, Any]) -> list[dict[str, Any]]:
    gains = []
    for item in list_of_dicts(evaluation_payload.get("turn_gains")):
        label = str(item.get("gain_label") or "neutral_gain")
        gains.append(
            {
                **item,
                "gain_label": label if label in TURN_GAIN_SCORES else "neutral_gain",
                "gain_score": turn_gain_score(label),
                "filled_evidence_slots": string_list(item.get("filled_evidence_slots"))
                or ([str(item.get("evidence_slot"))] if str(item.get("evidence_slot") or "").strip() else []),
                "invalidated_hypotheses": string_list(item.get("invalidated_hypotheses")),
                "new_hypotheses": string_list(item.get("new_hypotheses")),
            }
        )
    return gains


def calculate_turn_gain_metrics(turn_gains: list[dict[str, Any]]) -> dict[str, Any]:
    if not turn_gains:
        return {
            "information_gain_density": 0.0,
            "negative_turn_rate": 0.0,
            "first_key_evidence_turn": None,
            "first_wrong_commitment_turn": None,
        }
    total_score = sum(int(item.get("gain_score") or 0) for item in turn_gains)
    negative_count = sum(1 for item in turn_gains if item.get("gain_label") == "negative_gain")
    first_key = next(
        (
            item.get("turn_id")
            for item in turn_gains
            if item.get("gain_label") == "positive_gain" and isinstance(item.get("turn_id"), int)
        ),
        None,
    )
    first_wrong = next(
        (
            item.get("turn_id")
            for item in turn_gains
            if item.get("gain_label") == "negative_gain" and isinstance(item.get("turn_id"), int)
        ),
        None,
    )
    return {
        "information_gain_density": total_score / len(turn_gains),
        "negative_turn_rate": negative_count / len(turn_gains),
        "first_key_evidence_turn": first_key,
        "first_key_evidence_type": None,
        "first_mechanism_evidence_turn": next(
            (
                item.get("turn_id")
                for item in turn_gains
                if item.get("gain_label") == "positive_gain"
                and item.get("turn_type") == "code_trace_turn"
                and isinstance(item.get("turn_id"), int)
            ),
            None,
        ),
        "first_wrong_commitment_turn": first_wrong,
        "evidence_slot_coverage": default_evidence_slot_coverage(),
    }


def effective_turn_gain_metrics(evaluation_payload: dict[str, Any]) -> dict[str, Any]:
    metrics = evaluation_payload.get("turn_gain_metrics")
    defaults = calculate_turn_gain_metrics(normalized_turn_gains(evaluation_payload))
    if not isinstance(metrics, dict):
        return defaults
    coverage = default_evidence_slot_coverage()
    if isinstance(metrics.get("evidence_slot_coverage"), dict):
        for key in coverage:
            coverage[key] = metrics["evidence_slot_coverage"].get(key) is True
    key_type = metrics.get("first_key_evidence_type")
    if key_type not in {
        "phenomenon_key_evidence",
        "source_key_evidence",
        "mechanism_key_evidence",
        None,
    }:
        key_type = None
    return {
        "information_gain_density": parse_float(
            metrics.get("information_gain_density")
        )
        if parse_float(metrics.get("information_gain_density")) is not None
        else defaults["information_gain_density"],
        "negative_turn_rate": parse_float(metrics.get("negative_turn_rate"))
        if parse_float(metrics.get("negative_turn_rate")) is not None
        else defaults["negative_turn_rate"],
        "first_key_evidence_turn": metrics.get("first_key_evidence_turn")
        if isinstance(metrics.get("first_key_evidence_turn"), int)
        else defaults["first_key_evidence_turn"],
        "first_key_evidence_type": key_type,
        "first_mechanism_evidence_turn": metrics.get("first_mechanism_evidence_turn")
        if isinstance(metrics.get("first_mechanism_evidence_turn"), int)
        else defaults["first_mechanism_evidence_turn"],
        "first_wrong_commitment_turn": metrics.get("first_wrong_commitment_turn")
        if isinstance(metrics.get("first_wrong_commitment_turn"), int)
        else defaults["first_wrong_commitment_turn"],
        "evidence_slot_coverage": coverage,
    }


def stable_cluster_key(value: Any) -> str:
    text = re.sub(r"\s+", "_", str(value or "").strip())
    text = re.sub(r"[^A-Za-z0-9_.:-]+", "_", text).strip("_")
    return text or "unknown_failure"


def infer_failure_card(evaluation_payload: dict[str, Any]) -> dict[str, Any]:
    explicit = evaluation_payload.get("failure_card")
    if isinstance(explicit, dict):
        mechanism = normalize_failure_mechanism_fields(
            explicit.get("failure_mechanism_key") or explicit.get("cluster_key"),
            explicit.get("proposed_failure_mechanism_key"),
        )
        return {
            "failure_mechanism": str(explicit.get("failure_mechanism") or ""),
            "business_tag": stable_cluster_key(explicit.get("business_tag") or "unknown_business"),
            "chain_tag": stable_cluster_key(explicit.get("chain_tag") or "unknown_chain"),
            **mechanism,
            "aggregation_layer": str(explicit.get("aggregation_layer") or "general_attribution"),
            "evidence_gap": str(explicit.get("evidence_gap") or ""),
            "wrong_commitment": str(explicit.get("wrong_commitment") or ""),
            "suggested_intervention": str(explicit.get("suggested_intervention") or ""),
            "missing_evidence_slots": string_list(explicit.get("missing_evidence_slots")),
            "do_not_learn": string_list(explicit.get("do_not_learn")),
            "representative_value": str(explicit.get("representative_value") or ""),
        }

    deviation_nodes = list_of_dicts(evaluation_payload.get("deviation_nodes"))
    first_deviation = deviation_nodes[0] if deviation_nodes else {}
    failure_type = first_deviation.get("type") or evaluation_payload.get("gap_type") or "other"
    minimum_node = first_deviation.get("minimum_failure_node") or evaluation_payload.get("summary") or ""
    mechanism = normalize_failure_mechanism_fields(failure_type)
    evidence_gaps = string_list(evaluation_payload.get("evidence_gaps"))
    return {
        "failure_mechanism": str(minimum_node or failure_type),
        "business_tag": stable_cluster_key(evaluation_payload.get("gap_type") or "unknown_business"),
        "chain_tag": "unknown_chain",
        **mechanism,
        "aggregation_layer": "general_attribution"
        if failure_type not in {"route", "field_link", "query_template"}
        else "route_frequency",
        "evidence_gap": "; ".join(evidence_gaps),
        "wrong_commitment": str(first_deviation.get("model_choice") or ""),
        "suggested_intervention": str(evaluation_payload.get("optimization_guidance") or ""),
        "missing_evidence_slots": evidence_gaps,
        "do_not_learn": string_list(evaluation_payload.get("case_specific_do_not_learn")),
        "representative_value": str(first_deviation.get("repair_principle") or ""),
    }


def failure_card_learning_eligibility(
    *,
    answer_failed: bool,
    evaluation_failed: bool,
    evaluation_payload: dict[str, Any],
    failure_card: dict[str, Any],
) -> dict[str, Any]:
    """Return a fail-closed decision for whether a raw failure may teach policy."""

    blockers: list[str] = []
    warnings: list[str] = []
    if answer_failed:
        blockers.append("answer_worker_failed")
    if evaluation_failed:
        blockers.append("evaluation_worker_failed")
    if evaluation_payload.get("status") != "needs_improvement":
        blockers.append("status_not_needs_improvement")
    if evaluation_payload.get("should_optimize") is not True:
        blockers.append("should_optimize_not_true")
    if evaluation_payload.get("worth_modifying_files") is not True:
        blockers.append("worth_modifying_files_not_true")
    confidence = str(evaluation_payload.get("confidence") or "").strip().lower()
    if confidence not in {"medium", "high"}:
        blockers.append("confidence_below_medium_or_missing")
    if not list_of_dicts(evaluation_payload.get("transferable_experience")):
        blockers.append("missing_transferable_experience")

    risk_flags = (
        evaluation_payload.get("risk_flags")
        if isinstance(evaluation_payload.get("risk_flags"), dict)
        else {}
    )
    if risk_flags.get("requires_forbidden_path") is True:
        blockers.append("requires_forbidden_path")
    if risk_flags.get("hardcode_risk") == "high":
        blockers.append("high_hardcode_risk")
    if risk_flags.get("case_specificity_risk") == "high":
        blockers.append("high_case_specificity_risk")

    patch_scope = (
        evaluation_payload.get("recommended_patch_scope")
        if isinstance(evaluation_payload.get("recommended_patch_scope"), dict)
        else {}
    )
    if not any(
        patch_scope.get(flag) is True
        for flag in (
            "allow_skill_changes",
            "allow_test_changes",
        )
    ):
        blockers.append("no_supported_patch_scope")

    cluster_key = str(failure_card.get("cluster_key") or "").strip()
    if not cluster_key:
        blockers.append("unresolved_failure_mechanism")
    if cluster_key == GENERIC_PROPOSED_FAILURE_MECHANISM:
        blockers.append("generic_proposed_mechanism_is_not_clusterable")
    if not (
        str(failure_card.get("evidence_gap") or "").strip()
        or string_list(failure_card.get("missing_evidence_slots"))
        or list_of_dicts(evaluation_payload.get("deviation_nodes"))
    ):
        blockers.append("missing_failure_mechanism_evidence")
    if not string_list(evaluation_payload.get("case_specific_do_not_learn")):
        warnings.append("case_specific_do_not_learn_empty")
    return {
        "eligible": not blockers,
        "blockers": blockers,
        "warnings": warnings,
    }


def build_failure_card(
    *,
    case: BenchmarkCase,
    row_number: int,
    case_dir: Path,
    cycle: AnswerEvaluationCycle,
) -> dict[str, Any]:
    evaluation_payload = cycle.evaluation_payload
    failure_card = infer_failure_card(evaluation_payload)
    turn_gains = normalized_turn_gains(evaluation_payload)
    metrics = effective_turn_gain_metrics(evaluation_payload)
    turn_quality_audit = build_turn_quality_audit(
        answer_payload=cycle.answer_payload,
        evaluation_payload=evaluation_payload,
        answer_trace_summary=cycle.answer_trace_summary,
    )
    do_not_learn = set(failure_card["do_not_learn"])
    if isinstance(evaluation_payload.get("case_specific_do_not_learn"), list):
        do_not_learn |= {
            str(item)
            for item in evaluation_payload.get("case_specific_do_not_learn", [])
            if str(item).strip()
        }
    answer_failed = cycle.answer_run.returncode != 0
    evaluation_failed = (
        cycle.evaluation_run is None or cycle.evaluation_run.returncode != 0
    )
    eligibility = failure_card_learning_eligibility(
        answer_failed=answer_failed,
        evaluation_failed=evaluation_failed,
        evaluation_payload=evaluation_payload,
        failure_card=failure_card,
    )
    return {
        "failure_card_version": 2,
        "case_id": case.case_id,
        "row_number": row_number,
        "case_prompt": case.case_prompt,
        "tags": list(case.tags),
        "case_dir": str(case_dir),
        "passed": is_passing_evaluation(cycle.evaluation_run, evaluation_payload),
        "answer_failed": answer_failed,
        "evaluation_failed": evaluation_failed,
        "status": evaluation_payload.get("status", ""),
        "should_optimize": evaluation_payload.get("should_optimize"),
        "worth_modifying_files": evaluation_payload.get("worth_modifying_files"),
        "confidence": evaluation_payload.get("confidence", ""),
        "gap_type": evaluation_payload.get("gap_type", ""),
        "score": evaluation_payload.get("score"),
        "summary": evaluation_payload.get("summary", ""),
        "cluster_key": failure_card["cluster_key"],
        "business_tag": failure_card["business_tag"],
        "chain_tag": failure_card["chain_tag"],
        "failure_mechanism_key": failure_card["failure_mechanism_key"],
        "proposed_failure_mechanism_key": failure_card["proposed_failure_mechanism_key"],
        "failure_mechanism": failure_card["failure_mechanism"],
        "aggregation_layer": failure_card["aggregation_layer"],
        "evidence_gap": failure_card["evidence_gap"],
        "wrong_commitment": failure_card["wrong_commitment"],
        "suggested_intervention": failure_card["suggested_intervention"],
        "missing_evidence_slots": failure_card["missing_evidence_slots"],
        "do_not_learn": sorted(do_not_learn),
        "turn_gains": turn_gains,
        "turn_gain_metrics": metrics,
        "turn_quality_audit": turn_quality_audit,
        "deviation_nodes": evaluation_payload.get("deviation_nodes", []),
        "transferable_experience": evaluation_payload.get("transferable_experience", []),
        "recommended_patch_scope": evaluation_payload.get("recommended_patch_scope", {}),
        "risk_flags": evaluation_payload.get("risk_flags", {}),
        "actual_thinking_path": evaluation_payload.get("actual_thinking_path", []),
        "ideal_thinking_path": evaluation_payload.get("ideal_thinking_path", []),
        "path_efficiency": evaluation_payload.get("path_efficiency", {}),
        "missing_points": evaluation_payload.get("missing_points", []),
        "evidence_gaps": evaluation_payload.get("evidence_gaps", []),
        "optimization_guidance": evaluation_payload.get("optimization_guidance", ""),
        "general_improvement_feedback": evaluation_payload.get(
            "general_improvement_feedback", []
        ),
        "output_quality_issues": evaluation_payload.get("output_quality_issues", []),
        "answer_status": cycle.answer_payload.get("status", ""),
        "answer_reasons": cycle.answer_payload.get("reasons", []),
        "answer_evidence_refs": cycle.answer_payload.get("evidence_refs", []),
        "answer_failure_boundary": cycle.answer_payload.get("failure_boundary", ""),
        "answer_trajectory_turns": cycle.answer_payload.get("trajectory_turns", []),
        "answer_trace_summary": cycle.answer_trace_summary,
        "learning_eligible": eligibility["eligible"],
        "learning_blockers": eligibility["blockers"],
        "learning_warnings": eligibility["warnings"],
    }


def codex_run_from_artifact(
    payload: Any,
    *,
    fallback_final_path: Path,
    role: str,
) -> CodexRun:
    data = payload if isinstance(payload, dict) else {}
    command = data.get("command")
    if isinstance(command, list):
        command_tuple = tuple(str(item) for item in command)
    elif isinstance(command, tuple):
        command_tuple = tuple(str(item) for item in command)
    else:
        command_tuple = ("artifact-replay",)
    return CodexRun(
        command=command_tuple,
        returncode=int(data.get("returncode") or 0),
        final_text=str(data.get("final_text") or ""),
        events_path=str(data.get("events_path") or fallback_final_path.with_name("answer.events.jsonl")),
        stderr_path=str(data.get("stderr_path") or fallback_final_path.with_name("answer.stderr.log")),
        final_path=str(data.get("final_path") or fallback_final_path),
        elapsed_seconds=parse_float(data.get("elapsed_seconds")),
        role=str(data.get("role") or role),
        isolation=str(data.get("isolation") or "artifact"),
        docker_image=str(data.get("docker_image")) if data.get("docker_image") else None,
        container_workspace=str(data.get("container_workspace"))
        if data.get("container_workspace")
        else None,
    )


def failure_card_case_dir(card: dict[str, Any], output_dir: Path) -> Path:
    raw_case_dir = str(card.get("case_dir") or "").strip()
    if raw_case_dir:
        candidate = Path(raw_case_dir)
        if not candidate.is_absolute():
            candidate = output_dir / candidate
        if candidate.exists():
            return candidate
    row_number = int(card.get("row_number") or 0)
    case_id = str(card.get("case_id") or "")
    return output_dir / f"{row_number:03d}_{safe_id(case_id)}"


def enrich_failure_card(
    card: dict[str, Any],
    *,
    output_dir: Path,
) -> tuple[dict[str, Any], dict[str, Any]]:
    """Upgrade a legacy card from immutable per-case evaluation artifacts."""

    original = dict(card)
    case_dir = failure_card_case_dir(card, output_dir)
    before_path = case_dir / "before_evaluation.json"
    source = ""
    artifact: dict[str, Any] = {}
    if before_path.exists():
        try:
            loaded = json.loads(before_path.read_text("utf-8"))
            if isinstance(loaded, dict) and isinstance(
                loaded.get("evaluation_payload"), dict
            ):
                artifact = loaded
                source = str(before_path)
        except (OSError, json.JSONDecodeError):
            artifact = {}
    if not artifact:
        evaluation_path = case_dir / "evaluation.final.json"
        if evaluation_path.exists():
            try:
                evaluation_payload = json.loads(evaluation_path.read_text("utf-8"))
            except (OSError, json.JSONDecodeError):
                evaluation_payload = {}
            if isinstance(evaluation_payload, dict):
                artifact = {"evaluation_payload": evaluation_payload}
                answer_path = case_dir / "answer.final.json"
                if answer_path.exists():
                    try:
                        answer_payload = json.loads(answer_path.read_text("utf-8"))
                    except (OSError, json.JSONDecodeError):
                        answer_payload = {}
                    if isinstance(answer_payload, dict):
                        artifact["answer_payload"] = answer_payload
                source = str(evaluation_path)

    if artifact:
        evaluation_payload = artifact.get("evaluation_payload", {})
        answer_payload = artifact.get("answer_payload", {})
        case = BenchmarkCase(
            case_id=str(card.get("case_id") or evaluation_payload.get("case_id") or ""),
            case_prompt=str(card.get("case_prompt") or ""),
            gold_answer="",
            tags=tuple(string_list(card.get("tags"))),
        )
        answer_run = codex_run_from_artifact(
            artifact.get("run"),
            fallback_final_path=case_dir / "answer.final.json",
            role="a_answer",
        )
        evaluation_run = codex_run_from_artifact(
            artifact.get("evaluation_run"),
            fallback_final_path=case_dir / "evaluation.final.json",
            role="b_evaluation",
        )
        cycle = AnswerEvaluationCycle(
            answer_run=answer_run,
            answer_payload=answer_payload if isinstance(answer_payload, dict) else {},
            local_eval=artifact.get("local_eval", {})
            if isinstance(artifact.get("local_eval"), dict)
            else {},
            evaluation_run=evaluation_run,
            evaluation_payload=evaluation_payload,
            answer_trace_summary=artifact.get("answer_trace_summary", {})
            if isinstance(artifact.get("answer_trace_summary"), dict)
            else {},
        )
        enriched = build_failure_card(
            case=case,
            row_number=int(card.get("row_number") or 0),
            case_dir=case_dir,
            cycle=cycle,
        )
        enriched["migrated_from_artifact"] = source
    else:
        mechanism = normalize_failure_mechanism_fields(
            card.get("failure_mechanism_key") or card.get("cluster_key"),
            card.get("proposed_failure_mechanism_key"),
        )
        enriched = {
            **card,
            **mechanism,
            "failure_card_version": 2,
            "learning_eligible": False,
            "learning_blockers": sorted(
                set(string_list(card.get("learning_blockers")))
                | {"missing_evaluation_artifact"}
            ),
            "learning_warnings": string_list(card.get("learning_warnings")),
            "migrated_from_artifact": "",
        }
    migration = {
        "case_id": enriched.get("case_id"),
        "source": source,
        "old_cluster_key": original.get("cluster_key", ""),
        "new_cluster_key": enriched.get("cluster_key", ""),
        "old_proposed_failure_mechanism_key": original.get(
            "proposed_failure_mechanism_key", ""
        ),
        "new_proposed_failure_mechanism_key": enriched.get(
            "proposed_failure_mechanism_key", ""
        ),
        "learning_eligible": enriched.get("learning_eligible") is True,
        "learning_blockers": enriched.get("learning_blockers", []),
    }
    return enriched, migration


def load_normalized_failure_cards(output_dir: Path) -> list[dict[str, Any]]:
    """Read, deduplicate and non-destructively migrate the run's raw cards."""

    raw_rows = read_jsonl(output_dir / "failure_cards.jsonl")
    by_case: dict[str, list[dict[str, Any]]] = {}
    anonymous: list[dict[str, Any]] = []
    order: list[str] = []
    for row in raw_rows:
        case_id = str(row.get("case_id") or "").strip()
        if not case_id:
            anonymous.append(row)
            continue
        if case_id not in by_case:
            order.append(case_id)
            by_case[case_id] = []
        by_case[case_id].append(row)

    normalized: list[dict[str, Any]] = []
    migrations: list[dict[str, Any]] = []
    for case_id in order:
        candidates = by_case[case_id]
        selected_card: dict[str, Any] | None = None
        selected_migration: dict[str, Any] | None = None
        for candidate in reversed(candidates):
            enriched, migration = enrich_failure_card(candidate, output_dir=output_dir)
            if selected_card is None:
                selected_card, selected_migration = enriched, migration
            if migration.get("source"):
                selected_card, selected_migration = enriched, migration
                break
        if selected_card is not None and selected_migration is not None:
            normalized.append(selected_card)
            migrations.append(selected_migration)
    for row in anonymous:
        enriched, migration = enrich_failure_card(row, output_dir=output_dir)
        normalized.append(enriched)
        migrations.append(migration)

    write_jsonl_atomic(output_dir / "failure_cards.normalized.jsonl", normalized)
    write_json(
        output_dir / "failure_card_migration_report.json",
        {
            "raw_card_count": len(raw_rows),
            "normalized_card_count": len(normalized),
            "duplicate_card_count": max(len(raw_rows) - len(normalized), 0),
            "migrations": migrations,
        },
    )
    return normalized


def representative_sort_key(card: dict[str, Any]) -> tuple[float, float, float, str]:
    metrics = card.get("turn_gain_metrics") if isinstance(card.get("turn_gain_metrics"), dict) else {}
    negative_rate = parse_float(metrics.get("negative_turn_rate")) or 0.0
    wrong_turn = metrics.get("first_wrong_commitment_turn")
    wrong_bonus = 1.0 if isinstance(wrong_turn, int) else 0.0
    score = parse_float(card.get("score"))
    low_score_bonus = 1.0 - score if score is not None else 0.0
    return (negative_rate, wrong_bonus, low_score_bonus, str(card.get("case_id") or ""))


def select_representative_cards(
    cards: list[dict[str, Any]],
    *,
    limit: int = DEFAULT_CLUSTER_REPRESENTATIVE_LIMIT,
    reserve_holdouts: int = DEFAULT_CLUSTER_MIN_HOLDOUT_CASES,
) -> list[dict[str, Any]]:
    usable_limit = max(min(limit, len(cards) - max(reserve_holdouts, 0)), 0)
    return sorted(cards, key=representative_sort_key, reverse=True)[:usable_limit]


def select_holdout_cards(
    cards: list[dict[str, Any]],
    representatives: list[dict[str, Any]],
    *,
    limit: int = DEFAULT_CLUSTER_HOLDOUT_LIMIT,
) -> list[dict[str, Any]]:
    representative_ids = {str(card.get("case_id")) for card in representatives}
    remaining = [
        card
        for card in cards
        if str(card.get("case_id")) not in representative_ids
    ]
    return sorted(remaining, key=representative_sort_key, reverse=True)[:limit]


def most_common_value(values: list[str], default: str = "") -> str:
    counts: dict[str, int] = {}
    for value in values:
        if not value:
            continue
        counts[value] = counts.get(value, 0) + 1
    if not counts:
        return default
    return sorted(counts.items(), key=lambda item: (-item[1], item[0]))[0][0]


def common_items(items_by_case: list[set[str]]) -> list[str]:
    if not items_by_case:
        return []
    shared = set.intersection(*items_by_case) if items_by_case else set()
    if shared:
        return sorted(shared)
    counts: dict[str, int] = {}
    for items in items_by_case:
        for item in items:
            counts[item] = counts.get(item, 0) + 1
    minimum = max(2, len(items_by_case) // 2 + 1)
    return sorted(item for item, count in counts.items() if count >= minimum)


def proposed_mechanism_consistency(cards: list[dict[str, Any]]) -> dict[str, Any]:
    """Conservatively validate a proposed mechanism before automatic merging."""

    reasons: list[str] = []
    proposed_keys = {
        str(card.get("proposed_failure_mechanism_key") or "").strip()
        for card in cards
    }
    proposed_keys.discard("")
    if len(proposed_keys) != 1:
        reasons.append("proposed_key_not_identical")
    if not proposed_keys or GENERIC_PROPOSED_FAILURE_MECHANISM in proposed_keys:
        reasons.append("concrete_proposed_key_missing")
    if not cards or any(card.get("learning_eligible") is not True for card in cards):
        reasons.append("contains_learning_ineligible_card")
    if any(str(card.get("confidence") or "").lower() != "high" for card in cards):
        reasons.append("proposed_mechanism_requires_high_confidence")

    layers = {
        str(card.get("aggregation_layer") or "").strip()
        for card in cards
        if str(card.get("aggregation_layer") or "").strip()
    }
    if len(layers) != 1 or "insufficient_signal" in layers:
        reasons.append("aggregation_layer_inconsistent")

    gap_types = {
        str(card.get("gap_type") or "").strip()
        for card in cards
        if str(card.get("gap_type") or "").strip()
    }
    shared_missing_slots = (
        set.intersection(
            *(set(string_list(card.get("missing_evidence_slots"))) for card in cards)
        )
        if cards
        else set()
    )
    failed_turn_sets = [
        {
            str(gain.get("turn_type") or "")
            for gain in list_of_dicts(card.get("turn_gains"))
            if gain.get("gain_label") in {"negative_gain", "wasted_gain"}
            and str(gain.get("turn_type") or "").strip()
        }
        for card in cards
    ]
    shared_failed_turn_types = (
        set.intersection(*failed_turn_sets) if failed_turn_sets else set()
    )
    structural_anchor = (
        len(gap_types) == 1 and bool(gap_types)
    ) or bool(shared_missing_slots) or bool(shared_failed_turn_types)
    if not structural_anchor:
        reasons.append("no_shared_structural_anchor")
    return {
        "passed": not reasons,
        "reasons": reasons,
        "signature": {
            "proposed_failure_mechanism_key": next(iter(proposed_keys), ""),
            "aggregation_layers": sorted(layers),
            "gap_types": sorted(gap_types),
            "shared_missing_evidence_slots": sorted(shared_missing_slots),
            "shared_failed_turn_types": sorted(shared_failed_turn_types),
        },
    }


def cluster_report_for_cards(
    *,
    cluster_key: str,
    group: list[dict[str, Any]],
    representatives: list[dict[str, Any]],
    holdouts: list[dict[str, Any]] | None = None,
    eligible: bool,
    threshold_reason: str,
) -> dict[str, Any]:
    business_tags = sorted(
        {
            str(card.get("business_tag") or tag)
            for card in group
            for tag in (card.get("tags") or [""])
            if str(card.get("business_tag") or tag).strip()
        }
    )
    chain_tags = sorted(
        {
            str(card.get("chain_tag"))
            for card in group
            if str(card.get("chain_tag") or "").strip()
        }
    )
    failed_turn_types = [
        str(gain.get("turn_type"))
        for card in group
        for gain in list_of_dicts(card.get("turn_gains"))
        if gain.get("gain_label") in {"negative_gain", "wasted_gain"}
    ]
    missing_slots_by_case = [
        set(string_list(card.get("missing_evidence_slots")))
        for card in group
        if string_list(card.get("missing_evidence_slots"))
    ]
    if not missing_slots_by_case:
        missing_slots_by_case = [
            {
                slot
                for gain in list_of_dicts(card.get("turn_gains"))
                for slot in string_list(gain.get("filled_evidence_slots"))
                if gain.get("gain_label") == "negative_gain"
            }
            for card in group
        ]
    return {
        "cluster_key": cluster_key,
        "failure_mechanism_key": cluster_key,
        "case_count": len(group),
        "business_tags": business_tags,
        "chain_tags": chain_tags,
        "representative_cases": [
            str(card.get("case_id"))
            for card in representatives
            if str(card.get("case_id") or "").strip()
        ],
        "holdout_cases": [
            str(card.get("case_id"))
            for card in (holdouts or [])
            if str(card.get("case_id") or "").strip()
        ],
        "common_failed_turn_type": most_common_value(failed_turn_types, default="unknown"),
        "common_missing_evidence_slots": common_items(missing_slots_by_case),
        "allowed_to_improve": eligible,
        "allow_reason": threshold_reason,
    }


def cluster_without_holdouts(cluster: dict[str, Any]) -> dict[str, Any]:
    """Return the intervention-visible cluster without holdout-derived signals."""

    holdout_ids = {
        str(item.get("case_id"))
        for item in cluster.get("holdout_cases", [])
        if isinstance(item, dict) and str(item.get("case_id") or "").strip()
    }
    visible_cards = [
        card
        for card in cluster.get("cards", [])
        if isinstance(card, dict) and str(card.get("case_id") or "") not in holdout_ids
    ]
    representative_ids = {
        str(item.get("case_id"))
        for item in cluster.get("representative_cases", [])
        if isinstance(item, dict) and str(item.get("case_id") or "").strip()
    }
    visible_representatives = [
        card
        for card in visible_cards
        if str(card.get("case_id") or "") in representative_ids
    ]
    first_visible = visible_representatives[0] if visible_representatives else (
        visible_cards[0] if visible_cards else {}
    )
    visible = {
        "cluster_id": cluster.get("cluster_id", ""),
        "cluster_key": cluster.get("cluster_key", ""),
        "failure_mechanism_key": first_visible.get(
            "failure_mechanism_key", cluster.get("failure_mechanism_key", "")
        ),
        "failure_mechanism": first_visible.get("failure_mechanism", ""),
        "aggregation_layer": first_visible.get(
            "aggregation_layer", "general_attribution"
        ),
        "case_count": len(visible_cards),
        "distinct_tags": sorted(
            {
                str(tag)
                for card in visible_cards
                for tag in string_list(card.get("tags"))
                if str(tag).strip()
            }
        ),
        "eligible_for_intervention": bool(cluster.get("eligible_for_intervention")),
        "threshold_reason": "all non-holdout cards visible; holdout signals withheld",
        "mechanism_consistency": (
            proposed_mechanism_consistency(visible_cards)
            if str(cluster.get("cluster_key") or "").startswith(
                PROPOSED_CLUSTER_PREFIX
            )
            else {
                "passed": True,
                "reasons": [],
                "signature": {
                    "canonical_failure_mechanism_key": cluster.get(
                        "failure_mechanism_key", ""
                    )
                },
            }
        ),
        "representative_cases": [
            item
            for item in cluster.get("representative_cases", [])
            if isinstance(item, dict)
            and str(item.get("case_id") or "") in representative_ids
        ],
    }
    visible["cards"] = visible_cards
    visible["cluster_report"] = cluster_report_for_cards(
        cluster_key=str(cluster.get("cluster_key") or ""),
        group=visible_cards,
        representatives=visible_representatives,
        holdouts=[],
        eligible=bool(cluster.get("eligible_for_intervention")),
        threshold_reason="all non-holdout cards visible; holdout signals withheld",
    )
    return visible


def cluster_failure_cards(
    cards: list[dict[str, Any]],
    *,
    min_cases: int = DEFAULT_CLUSTER_MIN_CASES,
    min_cross_tag_cases: int = DEFAULT_CLUSTER_MIN_CROSS_TAG_CASES,
    representative_limit: int = DEFAULT_CLUSTER_REPRESENTATIVE_LIMIT,
) -> list[dict[str, Any]]:
    latest_by_case: dict[str, dict[str, Any]] = {}
    anonymous: list[dict[str, Any]] = []
    for card in cards:
        if card.get("passed"):
            continue
        case_id = str(card.get("case_id") or "").strip()
        if case_id:
            latest_by_case[case_id] = card
        else:
            anonymous.append(card)

    grouped: dict[str, list[dict[str, Any]]] = {}
    for card in [*latest_by_case.values(), *anonymous]:
        cluster_key = str(card.get("cluster_key") or "").strip()
        if not cluster_key or cluster_key == GENERIC_PROPOSED_FAILURE_MECHANISM:
            cluster_key = f"unresolved:{safe_id(str(card.get('case_id') or id(card)))}"
        grouped.setdefault(cluster_key, []).append(card)

    clusters: list[dict[str, Any]] = []
    for index, (cluster_key, raw_group) in enumerate(sorted(grouped.items()), 1):
        group = [
            card for card in raw_group if card.get("learning_eligible") is True
        ]
        excluded_cards = [
            card for card in raw_group if card.get("learning_eligible") is not True
        ]
        distinct_tags = sorted(
            {
                str(tag)
                for card in group
                for tag in card.get("tags", [])
                if str(tag).strip()
            }
        )
        threshold_eligible = len(group) >= min_cases or len(group) >= min_cross_tag_cases
        representatives = select_representative_cards(
            group,
            limit=representative_limit,
            reserve_holdouts=DEFAULT_CLUSTER_MIN_HOLDOUT_CASES,
        )
        holdouts = select_holdout_cards(group, representatives)
        split_eligible = (
            len(representatives) >= DEFAULT_CLUSTER_MIN_REPRESENTATIVE_CASES
            and len(holdouts) >= DEFAULT_CLUSTER_MIN_HOLDOUT_CASES
        )
        proposed_cluster = cluster_key.startswith(PROPOSED_CLUSTER_PREFIX)
        mechanism_consistency = (
            proposed_mechanism_consistency(group)
            if proposed_cluster
            else {
                "passed": True,
                "reasons": [],
                "signature": {"canonical_failure_mechanism_key": cluster_key},
            }
        )
        eligible = (
            threshold_eligible
            and split_eligible
            and mechanism_consistency["passed"] is True
        )
        if not threshold_eligible:
            threshold_reason = (
                "未达到阈值："
                f"case_count={len(group)} < small_cluster_threshold={min_cross_tag_cases}"
            )
        elif not split_eligible:
            threshold_reason = (
                "未达到独立 A/B split 门槛："
                f"representatives={len(representatives)} < {DEFAULT_CLUSTER_MIN_REPRESENTATIVE_CASES} "
                f"或 holdouts={len(holdouts)} < {DEFAULT_CLUSTER_MIN_HOLDOUT_CASES}"
            )
        elif not mechanism_consistency["passed"]:
            threshold_reason = (
                "新机制语义一致性门禁未通过："
                + ", ".join(mechanism_consistency["reasons"])
            )
        elif len(group) >= min_cases:
            threshold_reason = (
                f"case_count={len(group)} >= primary_threshold={min_cases}; "
                f"representatives={len(representatives)}, holdouts={len(holdouts)}"
            )
        else:
            threshold_reason = (
                f"case_count={len(group)} >= small_cluster_threshold={min_cross_tag_cases}; "
                f"representatives={len(representatives)}, holdouts={len(holdouts)}"
            )
        first = group[0] if group else raw_group[0]
        cluster_report = cluster_report_for_cards(
            cluster_key=cluster_key,
            group=group,
            representatives=representatives,
            holdouts=holdouts,
            eligible=eligible,
            threshold_reason=threshold_reason,
        )
        clusters.append(
            {
                "cluster_id": f"cluster_{index:03d}_{safe_id(cluster_key)[:80]}",
                "cluster_key": cluster_key,
                "failure_mechanism_key": first.get(
                    "failure_mechanism_key", cluster_key
                ),
                "failure_mechanism": first.get("failure_mechanism", ""),
                "aggregation_layer": first.get("aggregation_layer", "general_attribution"),
                "case_count": len(group),
                "raw_case_count": len(raw_group),
                "excluded_case_count": len(excluded_cards),
                "distinct_tags": distinct_tags,
                "eligible_for_intervention": eligible,
                "threshold_reason": threshold_reason,
                "mechanism_consistency": mechanism_consistency,
                "cluster_report": cluster_report,
                "representative_cases": [
                    {
                        "case_id": card.get("case_id"),
                        "row_number": card.get("row_number"),
                        "case_dir": card.get("case_dir"),
                        "score": card.get("score"),
                        "turn_gain_metrics": card.get("turn_gain_metrics", {}),
                    }
                    for card in representatives
                ],
                "holdout_cases": [
                    {
                        "case_id": card.get("case_id"),
                        "row_number": card.get("row_number"),
                        "case_dir": card.get("case_dir"),
                        "score": card.get("score"),
                        "turn_gain_metrics": card.get("turn_gain_metrics", {}),
                    }
                    for card in holdouts
                ],
                "cards": group,
                "excluded_cards": [
                    {
                        "case_id": card.get("case_id"),
                        "learning_blockers": card.get("learning_blockers", []),
                    }
                    for card in excluded_cards
                ],
            }
        )
    return clusters


def optimization_learning_payload(
    evaluation_payload: dict[str, Any],
    improvement_payload: dict[str, Any],
) -> dict[str, Any]:
    regression_scope = improvement_payload.get("regression_scope")
    if not isinstance(regression_scope, list):
        regression_scope = []
    deviation_nodes = evaluation_payload.get("deviation_nodes")
    first_deviation = deviation_nodes[0] if isinstance(deviation_nodes, list) and deviation_nodes else {}
    if not isinstance(first_deviation, dict):
        first_deviation = {}
    transferable = evaluation_payload.get("transferable_experience")
    first_transferable = transferable[0] if isinstance(transferable, list) and transferable else {}
    if not isinstance(first_transferable, dict):
        first_transferable = {}
    eval_scope = first_transferable.get("applies_to_future_cases") if isinstance(first_transferable, dict) else []
    if not regression_scope and isinstance(eval_scope, list):
        regression_scope = eval_scope
    return {
        "failure_node": improvement_payload.get("failure_node")
        or first_deviation.get("minimum_failure_node", "")
        or improvement_payload.get("summary")
        or evaluation_payload.get("summary", ""),
        "transferable_rule": improvement_payload.get("transferable_rule")
        or first_transferable.get("lesson", "")
        or evaluation_payload.get("optimization_guidance", ""),
        "regression_scope": [str(item) for item in regression_scope if str(item).strip()],
    }


def benchmark_case_fingerprint(case: BenchmarkCase, row_number: int) -> str:
    payload = {
        "row_number": row_number,
        "case_id": case.case_id,
        "case_prompt": case.case_prompt,
        "gold_answer": case.gold_answer,
        "must_include": list(case.must_include),
        "expected_files": list(case.expected_files),
        "tags": list(case.tags),
    }
    encoded = json.dumps(
        payload,
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def persist_case_collection_payload(
    output_dir: Path,
    collection_payload: dict[str, Any],
) -> None:
    case_id = str(collection_payload.get("case_id") or "").strip()
    if not case_id:
        raise ValueError("collection payload requires case_id")
    answer_row = collection_payload.get("answer")
    improvement_row = collection_payload.get("improvement")
    failure_card = collection_payload.get("failure_card")
    if not isinstance(answer_row, dict) or not isinstance(improvement_row, dict):
        raise ValueError(f"case {case_id} collection payload is incomplete")
    upsert_jsonl(output_dir / "answers.jsonl", answer_row)
    upsert_jsonl(output_dir / "improvements.jsonl", improvement_row)
    if isinstance(failure_card, dict):
        upsert_jsonl(output_dir / "failure_cards.jsonl", failure_card)
    else:
        remove_jsonl_key(
            output_dir / "failure_cards.jsonl",
            key_fields=("case_id",),
            key=(case_id,),
        )


def load_completed_clustered_outcome(
    record: CaseRecord,
    output_dir: Path,
) -> CaseRunOutcome | None:
    case = record.case
    case_dir = output_dir / f"{record.row_number:03d}_{safe_id(case.case_id)}"
    result_path = case_dir / "case_result.json"
    if not result_path.exists():
        audit_path = case_dir / "optimization_audit.json"
        before_path = case_dir / "before_evaluation.json"
        case_path = case_dir / "case.json"
        if not (audit_path.exists() and before_path.exists() and case_path.exists()):
            return None
        try:
            audit = json.loads(audit_path.read_text("utf-8"))
            before = json.loads(before_path.read_text("utf-8"))
            saved_case = json.loads(case_path.read_text("utf-8"))
        except (OSError, json.JSONDecodeError):
            return None
        evaluation_payload = before.get("evaluation_payload")
        if (
            not isinstance(audit, dict)
            or not isinstance(before, dict)
            or not isinstance(saved_case, dict)
            or not isinstance(evaluation_payload, dict)
            or audit.get("case_id") != case.case_id
            or evaluation_payload.get("case_id") != case.case_id
            or saved_case.get("case_id") != case.case_id
            or saved_case.get("case_prompt") != case.case_prompt
        ):
            return None
        passed = audit.get("passed") is True
        legacy_card: dict[str, Any] | None = None
        if not passed:
            old_card_path = case_dir / "failure_card.json"
            if old_card_path.exists():
                try:
                    loaded_card = json.loads(old_card_path.read_text("utf-8"))
                except (OSError, json.JSONDecodeError):
                    loaded_card = {}
                if isinstance(loaded_card, dict):
                    legacy_card = loaded_card
            if legacy_card is None:
                legacy_card = {
                    "case_id": case.case_id,
                    "row_number": record.row_number,
                    "case_prompt": case.case_prompt,
                    "tags": list(case.tags),
                    "case_dir": str(case_dir),
                }
            legacy_card, _migration = enrich_failure_card(
                legacy_card,
                output_dir=output_dir,
            )
            write_json(case_dir / "failure_card.json", legacy_card)
        answer_row = {
            "case_id": case.case_id,
            "row_number": record.row_number,
            "case": public_case_payload(case),
            "cycle": "initial",
            **before,
        }
        status = str(audit.get("status") or ("passed" if passed else "failure_collected"))
        improvement_row = {
            "case_id": case.case_id,
            "row_number": record.row_number,
            "apply_changes": False,
            "improvement_applied": False,
            "replay_passed": False,
            "passed": passed,
            "optimized_by_change": False,
            "last_run_status": status,
            "initial_evaluation_passed": passed,
            "clustered_improvement_pending": bool(
                legacy_card and legacy_card.get("learning_eligible") is True
            ),
            "raw_failure_card_collected": legacy_card is not None,
            "before_evaluation": str(before_path),
            "failure_card": legacy_card,
            "optimization_audit": str(audit_path),
        }
        collection_payload = {
            "case_id": case.case_id,
            "row_number": record.row_number,
            "answer": answer_row,
            "failure_card": legacy_card,
            "improvement": improvement_row,
        }
        outcome_payload = {
            "passed": passed,
            "optimized_by_change": False,
            "last_run_status": status,
            "initial_evaluation_passed": passed,
            "improvement_applied": False,
            "replay_passed": False,
            "optimization_audit_path": str(audit_path),
        }
        write_json(
            result_path,
            {
                "case_id": case.case_id,
                "row_number": record.row_number,
                "case_fingerprint": benchmark_case_fingerprint(
                    case, record.row_number
                ),
                "terminal": True,
                "legacy_migrated": True,
                "outcome": outcome_payload,
                "collection_payload": collection_payload,
            },
        )
    try:
        payload = json.loads(result_path.read_text("utf-8"))
    except (OSError, json.JSONDecodeError):
        return None
    if (
        not isinstance(payload, dict)
        or payload.get("terminal") is not True
        or payload.get("case_id") != case.case_id
        or payload.get("case_fingerprint")
        != benchmark_case_fingerprint(case, record.row_number)
    ):
        return None
    outcome = payload.get("outcome")
    collection_payload = payload.get("collection_payload")
    if not isinstance(outcome, dict) or not isinstance(collection_payload, dict):
        return None
    return CaseRunOutcome(
        passed=outcome.get("passed") is True,
        optimized_by_change=outcome.get("optimized_by_change") is True,
        last_run_status=str(outcome.get("last_run_status") or ""),
        accepted_optimization_delta=0,
        initial_evaluation_passed=outcome.get("initial_evaluation_passed") is True,
        improvement_applied=outcome.get("improvement_applied") is True,
        replay_passed=outcome.get("replay_passed") is True,
        optimization_audit_path=str(outcome.get("optimization_audit_path") or "")
        or None,
        collection_payload=collection_payload,
    )


async def run_scoring_rubric(
    *,
    output_dir: Path,
    timeout_seconds: int,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    runner_config: RunnerConfig | None = None,
) -> dict[str, Any]:
    rubric_run = await run_codex_exec(
        prompt=rubric_prompt(),
        sandbox="read-only",
        output_schema=DEFAULT_RUBRIC_SCHEMA,
        output_dir=output_dir,
        stem="scoring_rubric",
        timeout_seconds=timeout_seconds,
        model=evaluation_model,
        reasoning_effort=evaluation_reasoning_effort,
        role="b_rubric",
        runner_config=runner_config,
        workspace_read_only=True,
    )
    rubric_payload = parse_json_response(rubric_run.final_text)
    if rubric_run.returncode != 0 or not rubric_payload:
        rubric_payload = default_scoring_rubric()
        rubric_payload["rubric_version"] = "fallback-after-worker-failure"
    write_json(
        output_dir / "scoring_rubric.artifact.json",
        {
            "run": asdict(rubric_run),
            "rubric_payload": rubric_payload,
        },
    )
    return rubric_payload


async def run_case_collect_failure(
    *,
    case: BenchmarkCase,
    index: int,
    output_dir: Path,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    scoring_rubric: dict[str, Any] | None = None,
    runner_config: RunnerConfig | None = None,
    persist_shared: bool = True,
    resume_answer: bool = False,
) -> CaseRunOutcome:
    config = runner_config or RunnerConfig()
    case_dir = output_dir / f"{index:03d}_{safe_id(case.case_id)}"
    case_dir.mkdir(parents=True, exist_ok=True)
    write_json(case_dir / "case.json", public_case_payload(case))

    cycle = await run_answer_evaluation_cycle(
        case=case,
        case_dir=case_dir,
        stem_prefix="",
        timeout_seconds=timeout_seconds,
        answer_model=answer_model,
        answer_reasoning_effort=answer_reasoning_effort,
        evaluation_model=evaluation_model,
        evaluation_reasoning_effort=evaluation_reasoning_effort,
        scoring_rubric=scoring_rubric,
        runner_config=config,
        reuse_completed_answer=resume_answer,
    )
    before_path = case_dir / "before_evaluation.json"
    write_json(before_path, evaluation_artifact(cycle))
    answer_row = {
        "case_id": case.case_id,
        "row_number": index,
        "case": public_case_payload(case),
        "cycle": "initial",
        **evaluation_artifact(cycle),
    }
    passed = is_passing_evaluation(cycle.evaluation_run, cycle.evaluation_payload)
    if cycle.answer_run.returncode != 0:
        last_run_status = "answer_failed"
    elif cycle.evaluation_run is None:
        last_run_status = "answer_failed"
    elif cycle.evaluation_run.returncode != 0:
        last_run_status = "evaluation_failed"
    elif passed:
        last_run_status = "passed"
    else:
        last_run_status = "failure_collected"

    failure_card: dict[str, Any] | None = None
    if not passed:
        failure_card = build_failure_card(
            case=case,
            row_number=index,
            case_dir=case_dir,
            cycle=cycle,
        )
        write_json(case_dir / "failure_card.json", failure_card)
        write_json(
            case_dir / "turn_gain.json",
            {
                "case_id": case.case_id,
                "turn_gains": failure_card["turn_gains"],
                "turn_gain_metrics": failure_card["turn_gain_metrics"],
            },
        )
        write_json(case_dir / "turn_quality_audit.json", failure_card["turn_quality_audit"])

    optimization_audit_path = case_dir / "optimization_audit.json"
    write_json(
        optimization_audit_path,
        {
            "case_id": case.case_id,
            "status": last_run_status,
            "passed": passed,
            "optimized_by_change": False,
            "initial_evaluation_passed": passed,
            "improvement_applied": False,
            "replay_passed": False,
            "before_evaluation": str(before_path),
            "failure_card": failure_card,
            "final_decision_reason": (
                "单 case 阶段只收集 failure_card；cluster 达阈值后再生成 intervention。"
                if failure_card
                else last_run_status
            ),
        },
    )
    improvement_row = {
        "case_id": case.case_id,
        "row_number": index,
        "apply_changes": False,
        "improvement_applied": False,
        "replay_passed": False,
        "passed": passed,
        "optimized_by_change": False,
        "last_run_status": last_run_status,
        "initial_evaluation_passed": passed,
        "clustered_improvement_pending": bool(
            failure_card and failure_card.get("learning_eligible") is True
        ),
        "raw_failure_card_collected": failure_card is not None,
        "before_evaluation": str(before_path),
        "failure_card": failure_card,
        "optimization_audit": str(optimization_audit_path),
    }
    collection_payload = {
        "case_id": case.case_id,
        "row_number": index,
        "answer": answer_row,
        "failure_card": failure_card,
        "improvement": improvement_row,
    }
    write_json(
        case_dir / "case_result.json",
        {
            "case_id": case.case_id,
            "row_number": index,
            "case_fingerprint": benchmark_case_fingerprint(case, index),
            "terminal": True,
            "outcome": {
                "passed": passed,
                "optimized_by_change": False,
                "last_run_status": last_run_status,
                "initial_evaluation_passed": passed,
                "improvement_applied": False,
                "replay_passed": False,
                "optimization_audit_path": str(optimization_audit_path),
            },
            "collection_payload": collection_payload,
        },
    )
    if persist_shared:
        persist_case_collection_payload(output_dir, collection_payload)
    return CaseRunOutcome(
        passed=passed,
        optimized_by_change=False,
        last_run_status=last_run_status,
        accepted_optimization_delta=0,
        initial_evaluation_passed=passed,
        improvement_applied=False,
        replay_passed=False,
        optimization_audit_path=str(optimization_audit_path),
        collection_payload=collection_payload,
    )


def sort_case_collection_jsonls(output_dir: Path) -> None:
    for filename in ("answers.jsonl", "failure_cards.jsonl", "improvements.jsonl"):
        path = output_dir / filename
        rows = dedupe_jsonl_rows(read_jsonl(path))
        rows.sort(
            key=lambda row: (
                int(row.get("row_number") or 10**9),
                str(row.get("case_id") or ""),
            )
        )
        write_jsonl_atomic(path, rows)


def probe_checkpoint_complete(output_dir: Path, checkpoint: str) -> bool:
    result_path = output_dir / "probe" / checkpoint / "probe.final.json"
    if not result_path.exists():
        return False
    try:
        payload = json.loads(result_path.read_text("utf-8"))
    except (OSError, json.JSONDecodeError):
        return False
    return isinstance(payload, dict) and payload.get("checkpoint") == checkpoint


async def run_clustered_case_collection(
    *,
    records: list[CaseRecord],
    output_dir: Path,
    args: argparse.Namespace,
    scoring_rubric: dict[str, Any],
    runner_config: RunnerConfig,
    probe_records: list[ProbeCaseRecord],
) -> None:
    """Collect clustered failures with bounded case-level concurrency."""

    semaphore = asyncio.Semaphore(args.case_concurrency)
    total = len(records)
    segment_size = (
        args.probe_every_cases
        if probe_records and args.probe_every_cases > 0
        else max(total, 1)
    )

    async def run_one(
        position: int,
        record: CaseRecord,
    ) -> tuple[int, CaseRecord, CaseRunOutcome, float]:
        completed = load_completed_clustered_outcome(record, output_dir) if args.resume else None
        if completed is not None:
            return position, record, completed, 0.0
        started_at = time.monotonic()
        async with semaphore:
            outcome = await run_case_collect_failure(
                case=record.case,
                index=record.row_number,
                output_dir=output_dir,
                timeout_seconds=args.timeout_seconds,
                answer_model=args.model,
                answer_reasoning_effort=args.answer_reasoning_effort,
                evaluation_model=args.evaluation_model,
                evaluation_reasoning_effort=args.evaluation_reasoning_effort,
                scoring_rubric=scoring_rubric,
                runner_config=runner_config,
                persist_shared=False,
                resume_answer=args.resume,
            )
        return position, record, outcome, time.monotonic() - started_at

    for segment_start in range(0, total, segment_size):
        segment = records[segment_start : segment_start + segment_size]
        tasks = [
            asyncio.create_task(run_one(segment_start + offset + 1, record))
            for offset, record in enumerate(segment)
        ]
        try:
            for completed_task in asyncio.as_completed(tasks):
                position, record, outcome, elapsed = await completed_task
                persist_case_collection_payload(output_dir, outcome.collection_payload)
                mark_case_run_status(
                    args.csv,
                    record.row_number,
                    passed=outcome.passed,
                    optimized_by_change=outcome.optimized_by_change,
                    last_run_status=outcome.last_run_status,
                    optimized_column=args.optimized_column,
                    passed_column=args.passed_column,
                    optimized_by_change_column=args.optimized_by_change_column,
                    manual_optimization_column=args.manual_optimization_column,
                    last_run_status_column=args.last_run_status_column,
                    expected_case_id=record.case.case_id,
                )
                source = "续跑复用" if elapsed == 0.0 else "并发完成"
                emit_progress(
                    f"{source}（status={outcome.last_run_status}，"
                    f"passed={outcome.passed}，elapsed={progress_duration(elapsed)}）",
                    context=f"case {position}/{total} {safe_id(record.case.case_id)}",
                )
        except BaseException:
            for task in tasks:
                if not task.done():
                    task.cancel()
            await asyncio.gather(*tasks, return_exceptions=True)
            raise
        sort_case_collection_jsonls(output_dir)
        segment_end = segment_start + len(segment)
        if (
            probe_records
            and args.probe_every_cases > 0
            and segment_end % args.probe_every_cases == 0
        ):
            last_record = segment[-1]
            checkpoint = (
                f"after_cases_{segment_end:03d}_"
                f"{safe_id(last_record.case.case_id)}"
            )
            if not probe_checkpoint_complete(output_dir, checkpoint):
                await run_probe_suite(
                    records=probe_records,
                    checkpoint=checkpoint,
                    output_dir=output_dir,
                    timeout_seconds=args.timeout_seconds,
                    answer_model=args.model,
                    answer_reasoning_effort=args.answer_reasoning_effort,
                    runner_config=runner_config,
                    case_concurrency=args.case_concurrency,
                )

    incomplete = [
        record.case.case_id
        for record in records
        if load_completed_clustered_outcome(record, output_dir) is None
    ]
    if incomplete:
        raise SystemExit(
            "主 case 收集未形成 terminal marker，拒绝进入聚类："
            + ", ".join(incomplete)
        )
    sort_case_collection_jsonls(output_dir)


def representative_cases_for_cluster(
    cluster: dict[str, Any],
    case_by_id: dict[str, BenchmarkCase],
) -> list[BenchmarkCase]:
    cases: list[BenchmarkCase] = []
    for item in cluster.get("representative_cases", []):
        if not isinstance(item, dict):
            continue
        case = case_by_id.get(str(item.get("case_id") or ""))
        if case is not None:
            cases.append(case)
    return cases


def holdout_cases_for_cluster(
    cluster: dict[str, Any],
    case_by_id: dict[str, BenchmarkCase],
) -> list[BenchmarkCase]:
    cases: list[BenchmarkCase] = []
    for item in cluster.get("holdout_cases", []):
        if not isinstance(item, dict):
            continue
        case = case_by_id.get(str(item.get("case_id") or ""))
        if case is not None:
            cases.append(case)
    return cases


def baseline_card_by_case(cluster: dict[str, Any]) -> dict[str, dict[str, Any]]:
    return {
        str(card.get("case_id")): card
        for card in cluster.get("cards", [])
        if isinstance(card, dict) and card.get("case_id")
    }


def coverage_not_decreased(before: dict[str, Any], after: dict[str, Any]) -> bool:
    before_coverage = (
        before.get("evidence_slot_coverage")
        if isinstance(before.get("evidence_slot_coverage"), dict)
        else default_evidence_slot_coverage()
    )
    after_coverage = (
        after.get("evidence_slot_coverage")
        if isinstance(after.get("evidence_slot_coverage"), dict)
        else default_evidence_slot_coverage()
    )
    for key, before_value in before_coverage.items():
        if before_value is True and after_coverage.get(key) is not True:
            return False
    return True


def build_intervention_plan(
    cluster: dict[str, Any],
    improve_payload: dict[str, Any],
) -> dict[str, Any]:
    report = cluster.get("cluster_report") if isinstance(cluster.get("cluster_report"), dict) else {}
    raw_expected_metric_changes = improve_payload.get("expected_metric_changes")
    if isinstance(raw_expected_metric_changes, dict):
        expected_metric_changes = {
            str(metric): str(expected_change)
            for metric, expected_change in raw_expected_metric_changes.items()
            if str(metric).strip()
        }
    elif isinstance(raw_expected_metric_changes, list):
        expected_metric_changes = {
            str(item.get("metric")): str(item.get("expected_change"))
            for item in raw_expected_metric_changes
            if isinstance(item, dict) and str(item.get("metric") or "").strip()
        }
    else:
        expected_metric_changes = {}
    return {
        "intervention_id": str(
            improve_payload.get("intervention_id")
            or cluster.get("cluster_id")
            or ""
        ),
        "target_failure_mechanism": str(
            improve_payload.get("cluster_key")
            or cluster.get("failure_mechanism_key")
            or cluster.get("cluster_key")
            or ""
        ),
        "target_turn_type": str(
            improve_payload.get("target_turn_type")
            or report.get("common_failed_turn_type")
            or "unknown"
        ),
        "deposit_target": str(improve_payload.get("deposit_target") or "none"),
        "why_this_target": str(improve_payload.get("why_this_target") or ""),
        "none_reason": str(improve_payload.get("none_reason") or ""),
        "why_not_deposit": str(improve_payload.get("why_not_deposit") or ""),
        "mechanism_change": str(
            improve_payload.get("mechanism_change")
            or improve_payload.get("transferable_rule")
            or ""
        ),
        "expected_metric_changes": expected_metric_changes,
        "risk_controls": string_list(improve_payload.get("risk_controls")),
        "common_missing_evidence_slots": string_list(
            report.get("common_missing_evidence_slots")
        ),
        "representative_cases": [
            str(item.get("case_id"))
            for item in cluster.get("representative_cases", [])
            if isinstance(item, dict) and str(item.get("case_id") or "").strip()
        ],
    }


def suggestion_following_record(
    *,
    expected_slots: list[str],
    suggestion_text: str,
    after_turn_gains: list[dict[str, Any]],
    improved: bool,
) -> dict[str, Any]:
    positive_turns = [
        item
        for item in after_turn_gains
        if item.get("gain_label") == "positive_gain"
    ]
    filled_slots = {
        slot
        for item in positive_turns
        for slot in string_list(item.get("filled_evidence_slots"))
    }
    expected = [slot for slot in expected_slots if slot]
    if expected:
        matched_slots = sorted(set(expected) & filled_slots)
        unmatched_slots = sorted(set(expected) - filled_slots)
    else:
        matched_slots = sorted(filled_slots)
        unmatched_slots = []
    high_ig_turns = [
        item.get("turn_id")
        for item in positive_turns
        if isinstance(item.get("turn_id"), int)
        and (not expected or set(string_list(item.get("filled_evidence_slots"))) & set(expected))
    ]
    new_negative_turns = [
        item.get("turn_id")
        for item in after_turn_gains
        if item.get("gain_label") == "negative_gain"
        and isinstance(item.get("turn_id"), int)
        and (not expected or set(string_list(item.get("filled_evidence_slots"))) & set(expected))
    ]
    suggestion_followed = bool(matched_slots)
    suggestion_effective = bool(suggestion_followed and high_ig_turns and not new_negative_turns)
    if not suggestion_followed and improved and positive_turns:
        effect_summary = "建议未严格匹配，但改后轨迹出现新的 positive_gain turn"
    elif suggestion_effective:
        effect_summary = "建议被执行并产生 positive_gain turn"
    elif suggestion_followed:
        effect_summary = "建议被执行，但未产生可确认的正向信息增益"
    else:
        effect_summary = "建议未被执行"
    return {
        "followed": suggestion_followed or bool(improved and positive_turns),
        "suggestion_followed": suggestion_followed,
        "followed_items": matched_slots,
        "unfollowed_items": unmatched_slots,
        "suggestion_effective": suggestion_effective,
        "new_positive_gain_turns_from_suggestion": high_ig_turns,
        "new_negative_gain_turns_from_suggestion": new_negative_turns,
        "effect_summary": effect_summary,
    }


def case_effect_record(
    *,
    case: BenchmarkCase,
    before_card: dict[str, Any],
    after_cycle: AnswerEvaluationCycle,
    case_role: str,
    expected_slots: list[str] | None = None,
    suggestion_text: str = "",
) -> dict[str, Any]:
    before_metrics = (
        before_card.get("turn_gain_metrics")
        if isinstance(before_card.get("turn_gain_metrics"), dict)
        else {}
    )
    after_payload = after_cycle.evaluation_payload
    after_turn_gains = normalized_turn_gains(after_payload)
    after_metrics = effective_turn_gain_metrics(after_payload)
    after_turn_quality = build_turn_quality_audit(
        answer_payload=after_cycle.answer_payload,
        evaluation_payload=after_payload,
        answer_trace_summary=after_cycle.answer_trace_summary,
    )
    before_score = parse_float(before_card.get("score"))
    after_score = extract_score_from_evaluation(after_payload)
    before_passed = bool(before_card.get("passed"))
    after_passed = is_passing_evaluation(after_cycle.evaluation_run, after_payload)
    before_density = parse_float(before_metrics.get("information_gain_density")) or 0.0
    after_density = parse_float(after_metrics.get("information_gain_density")) or 0.0
    before_negative_rate = parse_float(before_metrics.get("negative_turn_rate")) or 0.0
    after_negative_rate = parse_float(after_metrics.get("negative_turn_rate")) or 0.0
    before_first_key = before_metrics.get("first_key_evidence_turn")
    after_first_key = after_metrics.get("first_key_evidence_turn")
    score_improved = (
        after_score is not None
        and before_score is not None
        and after_score >= before_score + 0.05
    )
    density_improved = after_density > before_density and after_negative_rate <= before_negative_rate
    first_key_not_later = (
        True
        if not isinstance(before_first_key, int)
        else isinstance(after_first_key, int) and after_first_key <= before_first_key
    )
    negative_not_up = after_negative_rate <= before_negative_rate
    coverage_not_down = coverage_not_decreased(before_metrics, after_metrics)
    improved = after_passed or score_improved or (density_improved and first_key_not_later)
    revision_followed = suggestion_following_record(
        expected_slots=expected_slots or [],
        suggestion_text=suggestion_text,
        after_turn_gains=after_turn_gains,
        improved=improved,
    )
    turn_quality_ok = not after_turn_quality["unsupported_positive_gain_turns"]
    return {
        "case_id": case.case_id,
        "case_role": case_role,
        "before": {
            "passed": before_passed,
            "score": before_score,
            "turn_gain_metrics": before_metrics,
        },
        "after": {
            "passed": after_passed,
            "score": after_score,
            "turn_gain_metrics": after_metrics,
            "turn_quality_audit": after_turn_quality,
            "evaluation_payload": after_payload,
        },
        "improved": improved,
        "negative_not_up": negative_not_up,
        "first_key_not_later": first_key_not_later,
        "evidence_slot_coverage_not_down": coverage_not_down,
        "revision_followed_suggestions": revision_followed,
        "turn_quality_ok": turn_quality_ok,
    }


def intervention_effect_passed(effect_payload: dict[str, Any]) -> bool:
    cases = [item for item in effect_payload.get("cases", []) if isinstance(item, dict)]
    if not cases:
        return False
    representatives = [
        item for item in cases if item.get("case_role", "representative") == "representative"
    ]
    holdouts = [item for item in cases if item.get("case_role") == "holdout"]
    target_cases = representatives or cases
    minimum_improved = (2 * len(target_cases) + 2) // 3
    improved_count = sum(1 for item in target_cases if item.get("improved"))
    holdout_ok = all(
        item.get("negative_not_up")
        and item.get("first_key_not_later")
        and item.get("evidence_slot_coverage_not_down")
        and item.get("turn_quality_ok")
        for item in holdouts
    )
    return (
        improved_count >= minimum_improved
        and all(item.get("negative_not_up") for item in target_cases)
        and all(item.get("first_key_not_later") for item in target_cases)
        and all(item.get("evidence_slot_coverage_not_down") for item in target_cases)
        and all(item.get("turn_quality_ok") for item in target_cases)
        and holdout_ok
        and any(
            isinstance(item.get("revision_followed_suggestions"), dict)
            and item["revision_followed_suggestions"].get("suggestion_effective")
            for item in target_cases
        )
    )


def high_ig_turn_pool_records(
    *,
    cluster: dict[str, Any],
    intervention_plan: dict[str, Any],
    effect_payload: dict[str, Any] | None = None,
) -> list[dict[str, Any]]:
    records: list[dict[str, Any]] = []
    deposit_target = str(intervention_plan.get("deposit_target") or "none")
    learning_cluster = cluster_without_holdouts(cluster)
    learning_cards = [
        card
        for card in learning_cluster.get("cards", [])
        if isinstance(card, dict)
    ]
    support_cases = [
        str(card.get("case_id"))
        for card in learning_cards
        if str(card.get("case_id") or "").strip()
    ]
    support_business_tags = sorted(
        {
            str(card.get("business_tag") or tag)
            for card in learning_cards
            for tag in (card.get("tags") or [""])
            if str(card.get("business_tag") or tag).strip()
        }
    )
    positive_scores = [
        turn_gain_score(gain.get("gain_label"))
        for card in learning_cards
        for gain in list_of_dicts(card.get("turn_gains"))
        if gain.get("gain_label") == "positive_gain"
    ]
    avg_gain = sum(positive_scores) / len(positive_scores) if positive_scores else 0.0
    ab_candidate_samples = [
        item
        for item in (effect_payload or {}).get("candidate_samples", [])
        if isinstance(item, dict) and item.get("case_role") == "representative"
    ]
    for sample in ab_candidate_samples:
        unsupported_positive = {
            item
            for item in sample.get("unsupported_positive_gain_turns", [])
            if isinstance(item, int)
        }
        for gain in list_of_dicts(sample.get("turn_gains")):
            if gain.get("gain_label") != "positive_gain":
                continue
            if gain.get("turn_id") in unsupported_positive:
                continue
            filled_slots = string_list(gain.get("filled_evidence_slots"))
            if not filled_slots:
                continue
            records.append(
                {
                    "turn_pattern_id": safe_id(
                        "_".join(
                            [
                                str(cluster.get("cluster_key", "")),
                                str(gain.get("turn_type", "")),
                                "_".join(filled_slots),
                            ]
                        )
                    )[:120],
                    "cluster_key": cluster.get("cluster_key", ""),
                    "failure_mechanism_key": cluster.get(
                        "failure_mechanism_key", ""
                    ),
                    "turn_type": gain.get("turn_type", ""),
                    "context_state": intervention_plan.get(
                        "target_failure_mechanism", ""
                    ),
                    "action_pattern": gain.get("reason", ""),
                    "filled_evidence_slots": filled_slots,
                    "invalidated_hypotheses": string_list(
                        gain.get("invalidated_hypotheses")
                    ),
                    "new_hypotheses": string_list(gain.get("new_hypotheses")),
                    "gain_reason": gain.get("reason", ""),
                    "support_cases": support_cases,
                    "support_case_count": len(set(support_cases)),
                    "support_business_tags": support_business_tags,
                    "avg_gain_score_delta": avg_gain,
                    "negative_control_regression": True,
                    "confidence": "medium"
                    if len(set(support_cases)) >= 2
                    else "low",
                    "status": "candidate",
                    "source_case_id": sample.get("case_id", ""),
                    "source_turn_id": gain.get("turn_id"),
                    "deposit_target": deposit_target,
                    "source": "accepted_ab_candidate",
                }
            )
    if records:
        return records
    effect_cases = [
        item
        for item in (effect_payload or {}).get("cases", [])
        if isinstance(item, dict)
    ]
    for effect_case in effect_cases:
        after = effect_case.get("after") if isinstance(effect_case.get("after"), dict) else {}
        turn_quality = (
            after.get("turn_quality_audit")
            if isinstance(after.get("turn_quality_audit"), dict)
            else {}
        )
        unsupported_positive = set(
            item
            for item in turn_quality.get("unsupported_positive_gain_turns", [])
            if isinstance(item, int)
        )
        evaluation_payload = (
            after.get("evaluation_payload")
            if isinstance(after.get("evaluation_payload"), dict)
            else {}
        )
        for gain in normalized_turn_gains(evaluation_payload):
            if gain.get("gain_label") != "positive_gain":
                continue
            if gain.get("turn_id") in unsupported_positive:
                continue
            filled_slots = string_list(gain.get("filled_evidence_slots"))
            if not filled_slots:
                continue
            records.append(
                {
                    "turn_pattern_id": safe_id(
                        "_".join(
                            [
                                str(cluster.get("cluster_key", "")),
                                str(gain.get("turn_type", "")),
                                "_".join(filled_slots),
                            ]
                        )
                    )[:120],
                    "cluster_key": cluster.get("cluster_key", ""),
                    "failure_mechanism_key": cluster.get("failure_mechanism_key", ""),
                    "turn_type": gain.get("turn_type", ""),
                    "context_state": intervention_plan.get("target_failure_mechanism", ""),
                    "action_pattern": gain.get("reason", ""),
                    "filled_evidence_slots": filled_slots,
                    "invalidated_hypotheses": string_list(gain.get("invalidated_hypotheses")),
                    "new_hypotheses": string_list(gain.get("new_hypotheses")),
                    "gain_reason": gain.get("reason", ""),
                    "support_cases": support_cases,
                    "support_case_count": len(set(support_cases)),
                    "support_business_tags": support_business_tags,
                    "avg_gain_score_delta": avg_gain,
                    "negative_control_regression": True,
                    "confidence": "medium" if len(set(support_cases)) >= 2 else "low",
                    "status": "candidate",
                    "source_case_id": effect_case.get("case_id", ""),
                    "source_turn_id": gain.get("turn_id"),
                    "deposit_target": deposit_target,
                    "source": "after_effect",
                }
            )
    if effect_payload is not None:
        return records

    for card in learning_cards:
        for gain in list_of_dicts(card.get("turn_gains")):
            if gain.get("gain_label") != "positive_gain":
                continue
            filled_slots = string_list(gain.get("filled_evidence_slots"))
            if not filled_slots:
                continue
            records.append(
                {
                    "turn_pattern_id": safe_id(
                        "_".join(
                            [
                                str(cluster.get("cluster_key", "")),
                                str(gain.get("turn_type", "")),
                                "_".join(filled_slots),
                            ]
                        )
                    )[:120],
                    "cluster_key": cluster.get("cluster_key", ""),
                    "failure_mechanism_key": cluster.get("failure_mechanism_key", ""),
                    "turn_type": gain.get("turn_type", ""),
                    "context_state": card.get("evidence_gap", ""),
                    "action_pattern": gain.get("reason", ""),
                    "filled_evidence_slots": filled_slots,
                    "invalidated_hypotheses": string_list(gain.get("invalidated_hypotheses")),
                    "new_hypotheses": string_list(gain.get("new_hypotheses")),
                    "gain_reason": gain.get("reason", ""),
                    "support_cases": support_cases,
                    "support_case_count": len(set(support_cases)),
                    "support_business_tags": support_business_tags,
                    "avg_gain_score_delta": avg_gain,
                    "negative_control_regression": True,
                    "confidence": "medium" if len(set(support_cases)) >= 2 else "low",
                    "status": "candidate",
                    "source_case_id": card.get("case_id", ""),
                    "source_turn_id": gain.get("turn_id"),
                    "deposit_target": deposit_target,
                    "source": "before_cluster",
                }
            )
    return records


def append_unique_high_ig_turn_pool_records(output_dir: Path, records: list[dict[str, Any]]) -> int:
    path = output_dir / "high_ig_turn_pool.jsonl"
    existing_ids = {
        str(item.get("turn_pattern_id"))
        for item in read_jsonl(path)
        if str(item.get("turn_pattern_id") or "").strip()
    }
    added = 0
    for record in records:
        pattern_id = str(record.get("turn_pattern_id") or "").strip()
        if not pattern_id or pattern_id in existing_ids:
            continue
        append_jsonl(path, record)
        existing_ids.add(pattern_id)
        added += 1
    return added


def average(values: list[float]) -> float | None:
    return sum(values) / len(values) if values else None


def write_loop_summary(
    *,
    output_dir: Path,
    total_cases: int,
) -> Path:
    failure_cards = read_jsonl(output_dir / "failure_cards.jsonl")
    interventions = read_jsonl(output_dir / "interventions.jsonl")
    high_ig_turns = read_jsonl(output_dir / "high_ig_turn_pool.jsonl")
    clusters_payload = {}
    clusters_path = output_dir / "failure_clusters.json"
    if clusters_path.exists():
        try:
            clusters_payload = json.loads(clusters_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            clusters_payload = {}
    clusters = clusters_payload.get("clusters", []) if isinstance(clusters_payload.get("clusters"), list) else []
    statuses = [str(item.get("last_run_status") or item.get("status") or "") for item in interventions]
    before_densities = [
        parse_float(card.get("turn_gain_metrics", {}).get("information_gain_density"))
        for card in failure_cards
        if isinstance(card.get("turn_gain_metrics"), dict)
    ]
    before_negative_rates = [
        parse_float(card.get("turn_gain_metrics", {}).get("negative_turn_rate"))
        for card in failure_cards
        if isinstance(card.get("turn_gain_metrics"), dict)
    ]
    after_densities = [
        parse_float(case.get("after", {}).get("turn_gain_metrics", {}).get("information_gain_density"))
        for intervention in interventions
        for case in intervention.get("effect", {}).get("cases", [])
        if isinstance(case, dict)
    ]
    after_negative_rates = [
        parse_float(case.get("after", {}).get("turn_gain_metrics", {}).get("negative_turn_rate"))
        for intervention in interventions
        for case in intervention.get("effect", {}).get("cases", [])
        if isinstance(case, dict)
    ]
    ab_summaries = [
        intervention.get("effect", {}).get("summary", {})
        for intervention in interventions
        if isinstance(intervention.get("effect", {}).get("summary"), dict)
    ]

    def ab_metric_values(variant: str, metric: str, statistic: str) -> list[float]:
        values = []
        for summary_item in ab_summaries:
            value = parse_float(
                summary_item.get(variant, {})
                .get("metrics", {})
                .get(metric, {})
                .get(statistic)
            )
            if value is not None:
                values.append(value)
        return values
    top_counts: dict[str, int] = {}
    for card in failure_cards:
        key = str(card.get("failure_mechanism_key") or card.get("cluster_key") or "")
        if key:
            top_counts[key] = top_counts.get(key, 0) + 1
    summary = {
        "total_cases": total_cases,
        "passed_cases": max(total_cases - len(failure_cards), 0),
        "failed_cases": len(failure_cards),
        "failure_clusters": len(clusters),
        "clusters_allowed_to_improve": sum(1 for cluster in clusters if cluster.get("eligible_for_intervention")),
        "interventions_generated": len(interventions),
        "interventions_accepted": statuses.count("intervention_accepted"),
        "interventions_rejected_audit": statuses.count("intervention_rejected_audit"),
        "interventions_rejected_effect": statuses.count("intervention_rejected_effect"),
        "interventions_rejected_efficiency": statuses.count(
            "intervention_rejected_efficiency"
        ),
        "interventions_rejected_regression": statuses.count("intervention_rejected_regression"),
        "high_ig_turns_added": len(high_ig_turns),
        "top_failure_mechanisms": [
            key
            for key, _count in sorted(top_counts.items(), key=lambda item: (-item[1], item[0]))[:10]
        ],
        "avg_information_gain_density_before": average([value for value in before_densities if value is not None]),
        "avg_information_gain_density_after": average([value for value in after_densities if value is not None]),
        "avg_negative_turn_rate_before": average([value for value in before_negative_rates if value is not None]),
        "avg_negative_turn_rate_after": average([value for value in after_negative_rates if value is not None]),
        "ab_quality_non_inferior_count": sum(
            1 for item in ab_summaries if item.get("quality_non_inferior") is True
        ),
        "ab_efficiency_improved_count": sum(
            1 for item in ab_summaries if item.get("efficiency_improved") is True
        ),
        "ab_quality_materially_improved_count": sum(
            1
            for item in ab_summaries
            if item.get("quality_materially_improved") is True
            and item.get("representative_quality_materially_improved") is True
        ),
        "ab_quality_acceptance_count": sum(
            1
            for item in ab_summaries
            if item.get("acceptance_path")
            in {"quality_improvement", "quality_and_efficiency"}
        ),
        "ab_efficiency_acceptance_count": sum(
            1
            for item in ab_summaries
            if item.get("acceptance_path")
            in {"efficiency_improvement", "quality_and_efficiency"}
        ),
        "avg_ab_elapsed_median_baseline": average(
            ab_metric_values("baseline", "elapsed_seconds", "median")
        ),
        "avg_ab_elapsed_median_candidate": average(
            ab_metric_values("candidate", "elapsed_seconds", "median")
        ),
        "avg_ab_elapsed_p95_baseline": average(
            ab_metric_values("baseline", "elapsed_seconds", "p95")
        ),
        "avg_ab_elapsed_p95_candidate": average(
            ab_metric_values("candidate", "elapsed_seconds", "p95")
        ),
        "avg_ab_reasoning_tokens_median_baseline": average(
            ab_metric_values("baseline", "reasoning_tokens", "median")
        ),
        "avg_ab_reasoning_tokens_median_candidate": average(
            ab_metric_values("candidate", "reasoning_tokens", "median")
        ),
        "avg_ab_reasoning_tokens_p95_baseline": average(
            ab_metric_values("baseline", "reasoning_tokens", "p95")
        ),
        "avg_ab_reasoning_tokens_p95_candidate": average(
            ab_metric_values("candidate", "reasoning_tokens", "p95")
        ),
    }
    path = output_dir / "loop_summary.json"
    write_json(path, summary)
    return path


async def run_intervention_effect_evaluation(
    *,
    cluster: dict[str, Any],
    representative_cases: list[BenchmarkCase],
    holdout_cases: list[BenchmarkCase] | None = None,
    cluster_dir: Path,
    intervention_plan: dict[str, Any],
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    scoring_rubric: dict[str, Any] | None,
    runner_config: RunnerConfig,
    candidate_workspace: Path | None,
) -> dict[str, Any]:
    before_cards = baseline_card_by_case(cluster)
    expected_slots = string_list(intervention_plan.get("common_missing_evidence_slots"))
    suggestion_text = str(intervention_plan.get("mechanism_change") or "")
    case_records = []
    effect_cases = [(case, "representative") for case in representative_cases] + [
        (case, "holdout") for case in (holdout_cases or [])
    ]
    for case, case_role in effect_cases:
        before_card = before_cards.get(case.case_id, {})
        case_dir = cluster_dir / "canary" / safe_id(case.case_id)
        case_dir.mkdir(parents=True, exist_ok=True)
        cycle = await run_answer_evaluation_cycle(
            case=case,
            case_dir=case_dir,
            stem_prefix="canary",
            timeout_seconds=timeout_seconds,
            answer_model=answer_model,
            answer_reasoning_effort=answer_reasoning_effort,
            evaluation_model=evaluation_model,
            evaluation_reasoning_effort=evaluation_reasoning_effort,
            scoring_rubric=scoring_rubric,
            runner_config=runner_config,
            answer_workspace=candidate_workspace,
        )
        write_json(case_dir / "canary_evaluation.json", evaluation_artifact(cycle))
        case_records.append(
            case_effect_record(
                case=case,
                before_card=before_card,
                after_cycle=cycle,
                case_role=case_role,
                expected_slots=expected_slots,
                suggestion_text=suggestion_text,
            )
        )
    effect_payload = {
        "cluster_id": cluster.get("cluster_id"),
        "cluster_key": cluster.get("cluster_key"),
        "intervention_plan": intervention_plan,
        "cases": case_records,
    }
    effect_payload["passed"] = intervention_effect_passed(effect_payload)
    write_json(cluster_dir / "before_after_effect.json", effect_payload)
    return effect_payload


async def run_ab_sample(
    *,
    case: BenchmarkCase,
    case_role: str,
    variant: str,
    repeat_index: int,
    sample_dir: Path,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    judge_model: str,
    judge_reasoning_effort: str,
    scoring_rubric: dict[str, Any] | None,
    runner_config: RunnerConfig,
    answer_workspace: Path | None,
    neutral_judge_workspace: Path,
) -> dict[str, Any]:
    sample_dir.mkdir(parents=True, exist_ok=True)
    cycle = await run_answer_evaluation_cycle(
        case=case,
        case_dir=sample_dir,
        stem_prefix=f"ab_{variant}",
        timeout_seconds=timeout_seconds,
        answer_model=answer_model,
        answer_reasoning_effort=answer_reasoning_effort,
        evaluation_model=evaluation_model,
        evaluation_reasoning_effort=evaluation_reasoning_effort,
        scoring_rubric=scoring_rubric,
        runner_config=runner_config,
        answer_workspace=answer_workspace,
        evaluation_workspace=neutral_judge_workspace,
    )
    write_json(sample_dir / "evaluation.json", evaluation_artifact(cycle))
    turn_quality = build_turn_quality_audit(
        answer_payload=cycle.answer_payload,
        evaluation_payload=cycle.evaluation_payload,
        answer_trace_summary=cycle.answer_trace_summary,
    )
    judge_run = await run_codex_exec(
        prompt=ab_judge_prompt(
            case=case,
            variant=variant,
            repeat_index=repeat_index,
            answer_payload=cycle.answer_payload,
            turn_quality_audit=turn_quality,
            scoring_rubric=scoring_rubric,
        ),
        sandbox="read-only",
        output_schema=DEFAULT_AB_JUDGE_SCHEMA,
        output_dir=sample_dir,
        stem=f"ab_{variant}_judge",
        timeout_seconds=timeout_seconds,
        model=judge_model,
        reasoning_effort=judge_reasoning_effort,
        role="b_ab_judge",
        runner_config=runner_config,
        workspace=neutral_judge_workspace,
        workspace_read_only=True,
    )
    judge_payload = parse_json_response(judge_run.final_text)
    judge_metadata_valid = (
        judge_payload.get("case_id") == case.case_id
        and judge_payload.get("variant") == variant
        and judge_payload.get("repeat_index") == repeat_index
    )
    coverage = effective_turn_gain_metrics(cycle.evaluation_payload).get(
        "evidence_slot_coverage", {}
    )
    sample = {
        "case_id": case.case_id,
        "case_role": case_role,
        "variant": variant,
        "repeat_index": repeat_index,
        "answer_status": cycle.answer_payload.get("status", ""),
        "answer_succeeded": cycle.answer_run.returncode == 0,
        "evaluation_succeeded": (
            cycle.evaluation_run is not None and cycle.evaluation_run.returncode == 0
        ),
        "judge_succeeded": judge_run.returncode == 0 and judge_metadata_valid,
        "judge_metadata_valid": judge_metadata_valid,
        "judge_payload": judge_payload,
        "efficiency": answer_efficiency_metrics(cycle),
        "evidence_slot_coverage": coverage,
        "unsupported_positive_gain_turns": turn_quality[
            "unsupported_positive_gain_turns"
        ],
        "trajectory_turns": trajectory_turns(cycle.answer_payload),
        "turn_gains": normalized_turn_gains(cycle.evaluation_payload),
        "answer_trace_summary": cycle.answer_trace_summary,
        "artifact_paths": {
            "answer": cycle.answer_run.final_path,
            "evaluation": cycle.evaluation_run.final_path
            if cycle.evaluation_run
            else "",
            "judge": judge_run.final_path,
        },
    }
    write_json(sample_dir / "ab_sample.json", sample)
    return sample


async def run_intervention_ab_evaluation(
    *,
    cluster: dict[str, Any],
    representative_cases: list[BenchmarkCase],
    holdout_cases: list[BenchmarkCase],
    cluster_dir: Path,
    baseline_commit: str,
    repeats: int,
    efficiency_max_ratio: float,
    holdout_max_regression_ratio: float,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    judge_model: str,
    judge_reasoning_effort: str,
    scoring_rubric: dict[str, Any] | None,
    runner_config: RunnerConfig,
    baseline_workspace: Path,
    candidate_workspace: Path | None,
    neutral_evaluation_workspace: Path | None = None,
    baseline_policy_state_id: str = "",
    candidate_policy_state_id: str = "",
) -> dict[str, Any]:
    effective_repeats = max(MIN_AB_REPEATS, repeats)
    baseline_samples: list[dict[str, Any]] = []
    candidate_samples: list[dict[str, Any]] = []
    cases_with_roles = [
        (case, "representative") for case in representative_cases
    ] + [(case, "holdout") for case in holdout_cases]
    total_samples = len(cases_with_roles) * effective_repeats * 2
    completed_samples = 0
    for case_index, (case, case_role) in enumerate(cases_with_roles):
        for repeat_index in range(1, effective_repeats + 1):
            variant_workspaces = [
                ("baseline", baseline_workspace),
                ("candidate", candidate_workspace),
            ]
            if (case_index + repeat_index) % 2 == 0:
                variant_workspaces.reverse()
            for variant, workspace in variant_workspaces:
                sample_number = completed_samples + 1
                sample_context = (
                    f"A/B {sample_number}/{total_samples} "
                    f"{safe_id(case.case_id)} {variant} r{repeat_index}"
                )
                emit_progress(
                    f"开始 {case_role} 样本",
                    context=sample_context,
                )
                sample_dir = (
                    cluster_dir
                    / "ab"
                    / safe_id(case.case_id)
                    / f"repeat_{repeat_index:02d}"
                    / variant
                )
                sample = await run_ab_sample(
                    case=case,
                    case_role=case_role,
                    variant=variant,
                    repeat_index=repeat_index,
                    sample_dir=sample_dir,
                    timeout_seconds=timeout_seconds,
                    answer_model=answer_model,
                    answer_reasoning_effort=answer_reasoning_effort,
                    evaluation_model=evaluation_model,
                    evaluation_reasoning_effort=evaluation_reasoning_effort,
                    judge_model=judge_model,
                    judge_reasoning_effort=judge_reasoning_effort,
                    scoring_rubric=scoring_rubric,
                    runner_config=runner_config,
                    answer_workspace=workspace,
                    neutral_judge_workspace=(
                        neutral_evaluation_workspace or baseline_workspace
                    ),
                )
                completed_samples += 1
                emit_progress(
                    f"样本完成（answer={sample.get('answer_succeeded')}，"
                    f"evaluation={sample.get('evaluation_succeeded')}，"
                    f"judge={sample.get('judge_succeeded')}）",
                    context=sample_context,
                )
                if variant == "baseline":
                    baseline_samples.append(sample)
                else:
                    candidate_samples.append(sample)

    comparison = compare_ab_samples(
        baseline_samples=baseline_samples,
        candidate_samples=candidate_samples,
        repeats=effective_repeats,
        efficiency_max_ratio=efficiency_max_ratio,
        holdout_max_regression_ratio=holdout_max_regression_ratio,
    )
    diagnosis = build_efficiency_diagnosis(
        comparison=comparison,
        candidate_samples=candidate_samples,
    )
    effect_payload = {
        "cluster_id": cluster.get("cluster_id"),
        "cluster_key": cluster.get("cluster_key"),
        "baseline_commit": baseline_commit,
        "baseline_policy_state_id": baseline_policy_state_id,
        "candidate_policy_state_id": candidate_policy_state_id,
        "repeats": effective_repeats,
        "representative_cases": [case.case_id for case in representative_cases],
        "holdout_cases": [case.case_id for case in holdout_cases],
        "passed": comparison["passed"],
        "summary": comparison,
        "efficiency_diagnosis": diagnosis,
        "baseline_samples": baseline_samples,
        "candidate_samples": candidate_samples,
    }
    write_json(cluster_dir / "ab_effect.json", effect_payload)
    write_json(cluster_dir / "before_after_effect.json", effect_payload)
    return effect_payload


async def _run_clustered_interventions_impl(
    *,
    records: list[CaseRecord],
    regression_records: list[CaseRecord] | None = None,
    output_dir: Path,
    apply_changes: bool,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    improvement_model: str,
    improvement_reasoning_effort: str,
    judge_model: str | None = None,
    judge_reasoning_effort: str | None = None,
    scoring_rubric: dict[str, Any] | None = None,
    runner_config: RunnerConfig | None = None,
    case_concurrency: int = DEFAULT_CASE_CONCURRENCY,
    cluster_min_cases: int = DEFAULT_CLUSTER_MIN_CASES,
    cluster_min_cross_tag_cases: int = DEFAULT_CLUSTER_MIN_CROSS_TAG_CASES,
    baseline_commit: str = "HEAD",
    ab_repeats: int = DEFAULT_AB_REPEATS,
    ab_efficiency_max_ratio: float = DEFAULT_AB_EFFICIENCY_MAX_RATIO,
    ab_holdout_max_regression_ratio: float = DEFAULT_AB_HOLDOUT_MAX_REGRESSION_RATIO,
    max_efficiency_refinement_rounds: int = DEFAULT_MAX_EFFICIENCY_REFINEMENT_ROUNDS,
) -> ClusteredInterventionOutcome:
    config = runner_config or RunnerConfig()
    if apply_changes and not regression_records:
        raise SystemExit(
            "clustered --apply 必须配置非空 regression CSV；"
            "可信 E2E A/B 不允许跳过最终回归。"
        )
    if apply_changes:
        primary_case_ids = {record.case.case_id for record in records}
        regression_case_ids = {
            record.case.case_id for record in (regression_records or [])
        }
        overlapping_case_ids = sorted(primary_case_ids & regression_case_ids)
        if overlapping_case_ids:
            raise SystemExit(
                "clustered --apply 要求回归集与主 A/B 集 case_id 独立；重复 case_id："
                + ", ".join(overlapping_case_ids)
            )
    effective_repeats = max(MIN_AB_REPEATS, ab_repeats)
    resolved_baseline_commit = resolve_git_commit(baseline_commit)
    effective_judge_model = judge_model or evaluation_model
    effective_judge_effort = judge_reasoning_effort or evaluation_reasoning_effort
    cards = load_normalized_failure_cards(output_dir)
    clusters = cluster_failure_cards(
        cards,
        min_cases=cluster_min_cases,
        min_cross_tag_cases=cluster_min_cross_tag_cases,
    )
    clusters_path = output_dir / "failure_clusters.json"
    write_json(clusters_path, {"clusters": clusters})
    write_json(
        output_dir / "cluster_reports.json",
        {
            "cluster_reports": [
                cluster.get("cluster_report", {})
                for cluster in clusters
            ]
        },
    )
    case_by_id = {record.case.case_id: record.case for record in records}
    interventions_dir = output_dir / "interventions"
    interventions_dir.mkdir(parents=True, exist_ok=True)
    neutral_evaluation_workspace = (
        config.docker_workspace_root
        / safe_id(output_dir.name or "run")
        / f"neutral_evaluator_{resolved_baseline_commit[:12]}"
    )
    if apply_changes:
        prepare_fixed_baseline_workspace(
            neutral_evaluation_workspace,
            baseline_commit=resolved_baseline_commit,
            role="b_evaluation",
            query_proxy_url=None,
        )

    attempted = 0
    accepted = 0
    high_ig_turns_added = 0
    case_statuses: dict[str, str] = {}
    all_applied_files: set[str] = set()
    for cluster in clusters:
        if not cluster.get("eligible_for_intervention"):
            continue
        representative_cases = representative_cases_for_cluster(cluster, case_by_id)
        holdout_cases = holdout_cases_for_cluster(cluster, case_by_id)
        if not representative_cases:
            continue
        improvement_cluster = cluster_without_holdouts(cluster)
        attempted += 1
        cluster_dir = interventions_dir / str(cluster["cluster_id"])
        cluster_dir.mkdir(parents=True, exist_ok=True)
        worker_artifact_dir = cluster_dir / "worker_artifacts"
        worker_artifact_dir.mkdir(parents=True, exist_ok=True)
        write_json(cluster_dir / "cluster.json", cluster)
        write_json(
            cluster_dir / "cluster_report.json",
            cluster.get("cluster_report", {}),
        )
        cluster_dossier = build_cluster_dossier(improvement_cluster)
        write_json(cluster_dir / "cluster_dossier.json", cluster_dossier)
        if cluster_dossier.get("complete") is not True:
            dossier_failure = {
                "cluster_id": cluster.get("cluster_id"),
                "cluster_key": cluster.get("cluster_key"),
                "status": "intervention_blocked_incomplete_dossier",
                "apply_changes": apply_changes,
                "cluster_dossier": str(cluster_dir / "cluster_dossier.json"),
                "incomplete_visible_cards": cluster_dossier.get(
                    "incomplete_visible_cards", []
                ),
            }
            write_json(cluster_dir / "intervention_result.json", dossier_failure)
            upsert_jsonl(
                output_dir / "interventions.jsonl",
                dossier_failure,
                key_fields=("cluster_id",),
            )
            continue

        before_snapshot = capture_git_snapshot(repo_root=REPO_ROOT)
        before_restore_contents = capture_file_bytes(
            before_snapshot.dirty_files,
            repo_root=REPO_ROOT,
        )
        policy_baseline_workspace: Path | None = None
        docker_candidate_workspace: Path | None = None
        baseline_policy_state = ""
        candidate_policy_state = ""
        if apply_changes:
            policy_baseline_workspace = (
                config.docker_workspace_root
                / safe_id(output_dir.name or "run")
                / "interventions"
                / str(cluster["cluster_id"])
                / "baseline"
            )
            docker_candidate_workspace = (
                config.docker_workspace_root
                / safe_id(output_dir.name or "run")
                / "interventions"
                / str(cluster["cluster_id"])
                / "candidate"
            )
            prepare_docker_workspace(
                policy_baseline_workspace,
                role="a_answer",
                case_payload=None,
                query_proxy_url=config.query_proxy_url,
            )
            strip_case_catalog_for_intervention(policy_baseline_workspace)
            clone_prepared_workspace(
                policy_baseline_workspace,
                docker_candidate_workspace,
            )
            baseline_policy_state = policy_state_id(policy_baseline_workspace)
            if baseline_policy_state != policy_state_id(REPO_ROOT):
                raise SystemExit(
                    "cluster policy baseline 与当前仓库策略状态不一致，无法形成可信边际 A/B。"
                )
            before_patch_contents = capture_text_files(
                allowed_improvement_existing_files(
                    repo_root=policy_baseline_workspace
                ),
                repo_root=policy_baseline_workspace,
            )
        else:
            before_patch_contents = capture_text_files(
                allowed_improvement_existing_files(repo_root=REPO_ROOT),
                repo_root=REPO_ROOT,
            )

        improve_run = await run_codex_exec(
            prompt=intervention_improvement_prompt(
                dossier=cluster_dossier,
                apply_changes=apply_changes,
            ),
            sandbox="workspace-write" if apply_changes else "read-only",
            output_schema=DEFAULT_IMPROVEMENT_SCHEMA,
            output_dir=worker_artifact_dir,
            stem="intervention",
            timeout_seconds=timeout_seconds,
            model=improvement_model,
            reasoning_effort=improvement_reasoning_effort,
            role="b_improve",
            runner_config=config,
            workspace=docker_candidate_workspace,
            workspace_read_only=not apply_changes,
        )
        improve_payload = parse_json_response(improve_run.final_text)
        if docker_candidate_workspace is not None:
            change_audit = audit_workspace_changes(
                docker_candidate_workspace,
                improve_payload,
                repo_root=policy_baseline_workspace or REPO_ROOT,
            )
        else:
            change_audit = audit_improvement_changes(
                before_snapshot,
                improve_payload,
                repo_root=REPO_ROOT,
            )
        patch_path = cluster_dir / "intervention.patch"
        write_patch_from_snapshot(
            patch_path,
            before_patch_contents,
            change_audit.allowed_changed_files,
            repo_root=docker_candidate_workspace or REPO_ROOT,
        )
        patch_text = patch_path.read_text("utf-8") if patch_path.exists() else ""
        audit_case_ids = list(
            dict.fromkeys(
                str(card.get("case_id") or "")
                for card in cluster.get("cards", [])
                if isinstance(card, dict) and str(card.get("case_id") or "").strip()
            )
        )
        combined_gold = "\n".join(
            case_by_id[case_id].gold_answer
            for case_id in audit_case_ids
            if case_id in case_by_id
        )
        combined_case_terms = [
            term
            for card in cluster.get("cards", [])
            if isinstance(card, dict)
            for term in card.get("do_not_learn", [])
            if str(term).strip()
        ]
        hardcode_audit = audit_hardcode_leaks(
            patch_text,
            gold_answer=combined_gold,
            case_specific_terms=combined_case_terms,
        )
        intervention_plan = build_intervention_plan(
            improvement_cluster, improve_payload
        )
        write_json(cluster_dir / "intervention_plan.json", intervention_plan)
        effective = is_effective_improvement(
            improve_run,
            improve_payload,
            apply_changes=apply_changes,
            change_audit=change_audit,
        ) and hardcode_audit.passed
        if docker_candidate_workspace is not None:
            candidate_policy_state = policy_state_id(docker_candidate_workspace)
        effect_payload: dict[str, Any] = {
            "passed": False,
            "summary": {
                "quality_non_inferior": False,
                "quality_materially_improved": False,
                "efficiency_improved": False,
                "efficiency_refinement_needed": False,
            },
        }
        refinement_runs: list[dict[str, Any]] = []
        if effective:
            effect_payload = await run_intervention_ab_evaluation(
                cluster=cluster,
                representative_cases=representative_cases,
                holdout_cases=holdout_cases,
                cluster_dir=cluster_dir / "ab_attempt_00",
                baseline_commit=resolved_baseline_commit,
                repeats=effective_repeats,
                efficiency_max_ratio=ab_efficiency_max_ratio,
                holdout_max_regression_ratio=ab_holdout_max_regression_ratio,
                timeout_seconds=timeout_seconds,
                answer_model=answer_model,
                answer_reasoning_effort=answer_reasoning_effort,
                evaluation_model=evaluation_model,
                evaluation_reasoning_effort=evaluation_reasoning_effort,
                judge_model=effective_judge_model,
                judge_reasoning_effort=effective_judge_effort,
                scoring_rubric=scoring_rubric,
                runner_config=config,
                baseline_workspace=policy_baseline_workspace or REPO_ROOT,
                candidate_workspace=docker_candidate_workspace,
                neutral_evaluation_workspace=neutral_evaluation_workspace,
                baseline_policy_state_id=baseline_policy_state,
                candidate_policy_state_id=candidate_policy_state,
            )
            for refinement_round in range(
                1, max(0, max_efficiency_refinement_rounds) + 1
            ):
                if not should_run_efficiency_refinement(effect_payload):
                    break
                refinement_workspace = docker_candidate_workspace or REPO_ROOT
                refinement_before_digests = allowed_improvement_digest_snapshot(
                    refinement_workspace
                )
                refinement_run = await run_codex_exec(
                    prompt=efficiency_refinement_prompt(
                        cluster=improvement_cluster,
                        intervention_plan=intervention_plan,
                        ab_effect=effect_payload,
                        efficiency_diagnosis=effect_payload.get(
                            "efficiency_diagnosis", {}
                        ),
                        refinement_round=refinement_round,
                    ),
                    sandbox="workspace-write",
                    output_schema=DEFAULT_IMPROVEMENT_SCHEMA,
                    output_dir=worker_artifact_dir,
                    stem=f"efficiency_refine_{refinement_round}",
                    timeout_seconds=timeout_seconds,
                    model=improvement_model,
                    reasoning_effort=improvement_reasoning_effort,
                    role="b_improve",
                    runner_config=config,
                    workspace=docker_candidate_workspace,
                    workspace_read_only=False,
                )
                refinement_payload = parse_json_response(refinement_run.final_text)
                refinement_changed_files = changed_digest_snapshot(
                    refinement_before_digests,
                    allowed_improvement_digest_snapshot(refinement_workspace),
                )
                if docker_candidate_workspace is not None:
                    change_audit = audit_workspace_changes(
                        docker_candidate_workspace,
                        refinement_payload,
                        repo_root=policy_baseline_workspace or REPO_ROOT,
                    )
                else:
                    change_audit = audit_improvement_changes(
                        before_snapshot,
                        refinement_payload,
                        repo_root=REPO_ROOT,
                    )
                write_patch_from_snapshot(
                    patch_path,
                    before_patch_contents,
                    change_audit.allowed_changed_files,
                    repo_root=docker_candidate_workspace or REPO_ROOT,
                )
                patch_text = patch_path.read_text("utf-8") if patch_path.exists() else ""
                hardcode_audit = audit_hardcode_leaks(
                    patch_text,
                    gold_answer="\n".join(
                        case.gold_answer
                        for case in representative_cases + holdout_cases
                    ),
                    case_specific_terms=combined_case_terms,
                )
                refinement_effective = is_effective_improvement(
                    refinement_run,
                    refinement_payload,
                    apply_changes=apply_changes,
                    change_audit=change_audit,
                ) and hardcode_audit.passed and bool(refinement_changed_files)
                refinement_record = {
                    "round": refinement_round,
                    "run": asdict(refinement_run),
                    "payload": refinement_payload,
                    "change_audit": asdict(change_audit),
                    "hardcode_audit": asdict(hardcode_audit),
                    "effective": refinement_effective,
                    "refinement_changed_files": refinement_changed_files,
                    "diagnosis": effect_payload.get("efficiency_diagnosis", {}),
                }
                refinement_runs.append(refinement_record)
                if not refinement_effective:
                    effective = False
                    break
                intervention_plan = build_intervention_plan(
                    improvement_cluster,
                    refinement_payload,
                )
                if docker_candidate_workspace is not None:
                    candidate_policy_state = policy_state_id(
                        docker_candidate_workspace
                    )
                write_json(cluster_dir / "intervention_plan.json", intervention_plan)
                effect_payload = await run_intervention_ab_evaluation(
                    cluster=cluster,
                    representative_cases=representative_cases,
                    holdout_cases=holdout_cases,
                    cluster_dir=cluster_dir
                    / f"ab_attempt_{refinement_round:02d}",
                    baseline_commit=resolved_baseline_commit,
                    repeats=effective_repeats,
                    efficiency_max_ratio=ab_efficiency_max_ratio,
                    holdout_max_regression_ratio=ab_holdout_max_regression_ratio,
                    timeout_seconds=timeout_seconds,
                    answer_model=answer_model,
                    answer_reasoning_effort=answer_reasoning_effort,
                    evaluation_model=evaluation_model,
                    evaluation_reasoning_effort=evaluation_reasoning_effort,
                    judge_model=effective_judge_model,
                    judge_reasoning_effort=effective_judge_effort,
                    scoring_rubric=scoring_rubric,
                    runner_config=config,
                    baseline_workspace=policy_baseline_workspace or REPO_ROOT,
                    candidate_workspace=docker_candidate_workspace,
                    neutral_evaluation_workspace=neutral_evaluation_workspace,
                    baseline_policy_state_id=baseline_policy_state,
                    candidate_policy_state_id=candidate_policy_state,
                )
        write_json(cluster_dir / "ab_effect.json", effect_payload)
        write_json(cluster_dir / "before_after_effect.json", effect_payload)
        accepted_intervention = effective and effect_payload.get("passed") is True
        applied_workspace_files: tuple[str, ...] = ()
        restore_result: RestoreResult | None = None
        regression_result_path: str | None = None
        regression_passed: bool | None = None
        workspace_drift = False
        if accepted_intervention:
            regression = await run_regression_suite(
                records=regression_records or [],
                checkpoint=f"after_intervention_{safe_id(str(cluster['cluster_id']))}",
                output_dir=output_dir,
                timeout_seconds=timeout_seconds,
                answer_model=answer_model,
                answer_reasoning_effort=answer_reasoning_effort,
                evaluation_model=evaluation_model,
                evaluation_reasoning_effort=evaluation_reasoning_effort,
                scoring_rubric=scoring_rubric,
                runner_config=config,
                answer_workspace=docker_candidate_workspace,
                evaluation_workspace=neutral_evaluation_workspace,
                case_concurrency=case_concurrency,
            )
            regression_result_path = regression.result_path
            regression_passed = regression.passed
            if not regression.passed:
                accepted_intervention = False
            elif policy_state_id(REPO_ROOT) != baseline_policy_state:
                accepted_intervention = False
                workspace_drift = True
            else:
                if docker_candidate_workspace is None:
                    raise SystemExit("cluster candidate workspace unexpectedly missing")
                planned_applied_files = tuple(
                    sorted(
                        set(all_applied_files)
                        | set(change_audit.allowed_changed_files)
                    )
                )
                write_json(
                    output_dir / "intervention_transaction.json",
                    {
                        "status": "applying",
                        "applied_files": list(planned_applied_files),
                        "applying_cluster_id": cluster.get("cluster_id"),
                    },
                )
                applied_workspace_files = apply_workspace_changes(
                    docker_candidate_workspace,
                    change_audit.allowed_changed_files,
                    repo_root=REPO_ROOT,
                )
                if policy_state_id(REPO_ROOT) != candidate_policy_state:
                    accepted_intervention = False
                    workspace_drift = True
                    restore_result = restore_rejected_changes(
                        before_snapshot=before_snapshot,
                        before_contents=before_restore_contents,
                        changed_files=applied_workspace_files,
                        repo_root=REPO_ROOT,
                    )
                    if (
                        restore_result.restore_errors
                        or policy_state_id(REPO_ROOT) != baseline_policy_state
                    ):
                        raise RuntimeError(
                            "candidate apply 后策略状态校验失败，且自动回滚未恢复基线"
                        )
                else:
                    accepted += 1
                    all_applied_files.update(applied_workspace_files)
                    write_json(
                        output_dir / "intervention_transaction.json",
                        {
                            "status": "applying",
                            "applied_files": sorted(all_applied_files),
                            "last_accepted_cluster_id": cluster.get("cluster_id"),
                        },
                    )
                    high_ig_turns_added += append_unique_high_ig_turn_pool_records(
                        output_dir,
                        high_ig_turn_pool_records(
                            cluster=cluster,
                            intervention_plan=intervention_plan,
                            effect_payload=effect_payload,
                        ),
                    )
                    for card in cluster.get("cards", []):
                        case_id = str(card.get("case_id") or "").strip()
                        if case_id:
                            case_statuses[case_id] = "intervention_accepted"
        elif change_audit.actual_changed_files and docker_candidate_workspace is None:
            restore_result = restore_rejected_changes(
                before_snapshot=before_snapshot,
                before_contents=before_restore_contents,
                changed_files=change_audit.actual_changed_files,
                repo_root=REPO_ROOT,
            )
        if docker_candidate_workspace is not None and not config.keep_docker_workspaces:
            shutil.rmtree(docker_candidate_workspace, ignore_errors=True)
        if policy_baseline_workspace is not None and not config.keep_docker_workspaces:
            shutil.rmtree(policy_baseline_workspace, ignore_errors=True)

        status = (
            "intervention_accepted"
            if accepted_intervention
            else "intervention_rejected_workspace_drift"
            if workspace_drift
            else "intervention_rejected_regression"
            if regression_passed is False
            else "intervention_rejected_efficiency"
            if effective
            and effect_payload.get("summary", {}).get("quality_non_inferior") is True
            and (
                effect_payload.get("summary", {}).get("efficiency_improved") is not True
                or effect_payload.get("summary", {}).get(
                    "representative_efficiency_improved"
                )
                is not True
                or effect_payload.get("summary", {}).get(
                    "holdout_efficiency_not_regressed"
                )
                is not True
            )
            else "intervention_rejected_effect"
            if effective
            else "intervention_rejected_audit"
        )
        intervention_record = {
            "cluster_id": cluster.get("cluster_id"),
            "cluster_key": cluster.get("cluster_key"),
            "status": status,
            "apply_changes": apply_changes,
            "improvement_run": asdict(improve_run),
            "improvement_payload": improve_payload,
            "change_audit": asdict(change_audit),
            "hardcode_audit": asdict(hardcode_audit),
            "intervention_plan": intervention_plan,
            "effect": effect_payload,
            "neutral_evaluator_commit": resolved_baseline_commit,
            "baseline_commit": resolved_baseline_commit,
            "parent_policy_state_id": baseline_policy_state,
            "baseline_policy_state_id": baseline_policy_state,
            "candidate_policy_state_id": candidate_policy_state,
            "candidate_delta_files": list(change_audit.allowed_changed_files),
            "ab_repeats": effective_repeats,
            "judge_model": effective_judge_model,
            "judge_reasoning_effort": effective_judge_effort,
            "efficiency_refinement_runs": refinement_runs,
            "regression_result": regression_result_path,
            "applied_workspace_files": applied_workspace_files,
            "restore_result": asdict(restore_result) if restore_result else None,
            "patch": str(patch_path),
        }
        write_json(cluster_dir / "intervention_result.json", intervention_record)
        upsert_jsonl(
            output_dir / "interventions.jsonl",
            intervention_record,
            key_fields=("cluster_id",),
        )
        upsert_jsonl(
            output_dir / "improvements.jsonl",
            {
                "case_id": "",
                "cluster_id": cluster.get("cluster_id"),
                "cluster_key": cluster.get("cluster_key"),
                "apply_changes": apply_changes,
                "improvement_applied": accepted_intervention,
                "replay_passed": effect_payload.get("passed") is True,
                "passed": accepted_intervention,
                "optimized_by_change": accepted_intervention,
                "last_run_status": status,
                "intervention_result": str(cluster_dir / "intervention_result.json"),
                "intervention_plan": str(cluster_dir / "intervention_plan.json"),
                "ab_effect": str(cluster_dir / "ab_effect.json"),
                "before_after_effect": str(cluster_dir / "before_after_effect.json"),
                "regression_result": regression_result_path,
                "patch": str(patch_path),
            },
            key_fields=("cluster_id",),
        )
        if workspace_drift:
            break

    summary_path = interventions_dir / "summary.json"
    write_json(
        summary_path,
        {
            "attempted_count": attempted,
            "accepted_count": accepted,
            "high_ig_turns_added": high_ig_turns_added,
            "clusters_path": str(clusters_path),
            "neutral_evaluator_commit": resolved_baseline_commit,
            "baseline_commit": resolved_baseline_commit,
            "ab_repeats": effective_repeats,
            "judge_model": effective_judge_model,
        },
    )
    if apply_changes and not config.keep_docker_workspaces:
        shutil.rmtree(neutral_evaluation_workspace, ignore_errors=True)
    return ClusteredInterventionOutcome(
        accepted_count=accepted,
        attempted_count=attempted,
        result_path=str(summary_path),
        case_statuses=case_statuses,
        applied_files=tuple(sorted(all_applied_files)),
    )


async def run_clustered_interventions(
    *,
    records: list[CaseRecord],
    regression_records: list[CaseRecord] | None = None,
    output_dir: Path,
    apply_changes: bool,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    improvement_model: str,
    improvement_reasoning_effort: str,
    judge_model: str | None = None,
    judge_reasoning_effort: str | None = None,
    scoring_rubric: dict[str, Any] | None = None,
    runner_config: RunnerConfig | None = None,
    case_concurrency: int = DEFAULT_CASE_CONCURRENCY,
    cluster_min_cases: int = DEFAULT_CLUSTER_MIN_CASES,
    cluster_min_cross_tag_cases: int = DEFAULT_CLUSTER_MIN_CROSS_TAG_CASES,
    baseline_commit: str = "HEAD",
    ab_repeats: int = DEFAULT_AB_REPEATS,
    ab_efficiency_max_ratio: float = DEFAULT_AB_EFFICIENCY_MAX_RATIO,
    ab_holdout_max_regression_ratio: float = DEFAULT_AB_HOLDOUT_MAX_REGRESSION_RATIO,
    max_efficiency_refinement_rounds: int = DEFAULT_MAX_EFFICIENCY_REFINEMENT_ROUNDS,
) -> ClusteredInterventionOutcome:
    """Run clustered interventions with a repository-level rollback boundary.

    The implementation may accept more than one cluster in sequence.  Once a
    cluster is copied into the live repository, every subsequently accepted file
    is recorded in the transaction journal.  Any exception before the caller
    commits CSV/audit metadata restores all recorded files to the exact policy
    state that existed on entry.
    """

    call_kwargs = {
        "records": records,
        "regression_records": regression_records,
        "output_dir": output_dir,
        "apply_changes": apply_changes,
        "timeout_seconds": timeout_seconds,
        "answer_model": answer_model,
        "answer_reasoning_effort": answer_reasoning_effort,
        "evaluation_model": evaluation_model,
        "evaluation_reasoning_effort": evaluation_reasoning_effort,
        "improvement_model": improvement_model,
        "improvement_reasoning_effort": improvement_reasoning_effort,
        "judge_model": judge_model,
        "judge_reasoning_effort": judge_reasoning_effort,
        "scoring_rubric": scoring_rubric,
        "runner_config": runner_config,
        "case_concurrency": case_concurrency,
        "cluster_min_cases": cluster_min_cases,
        "cluster_min_cross_tag_cases": cluster_min_cross_tag_cases,
        "baseline_commit": baseline_commit,
        "ab_repeats": ab_repeats,
        "ab_efficiency_max_ratio": ab_efficiency_max_ratio,
        "ab_holdout_max_regression_ratio": ab_holdout_max_regression_ratio,
        "max_efficiency_refinement_rounds": max_efficiency_refinement_rounds,
    }
    if not apply_changes:
        return await _run_clustered_interventions_impl(**call_kwargs)

    transaction_path = output_dir / "intervention_transaction.json"
    before_snapshot = capture_git_snapshot(repo_root=REPO_ROOT)
    before_contents = capture_file_bytes(
        before_snapshot.dirty_files,
        repo_root=REPO_ROOT,
    )
    before_policy_state = policy_state_id(REPO_ROOT)
    write_json(
        transaction_path,
        {
            "status": "started",
            "before_policy_state_id": before_policy_state,
            "applied_files": [],
        },
    )
    try:
        outcome = await _run_clustered_interventions_impl(**call_kwargs)
    except BaseException as exc:
        transaction: dict[str, Any] = {}
        if transaction_path.exists():
            try:
                loaded = json.loads(transaction_path.read_text("utf-8"))
                if isinstance(loaded, dict):
                    transaction = loaded
            except (OSError, json.JSONDecodeError):
                transaction = {}
        applied_files = tuple(
            sorted(
                {
                    str(path)
                    for path in transaction.get("applied_files", [])
                    if str(path).strip()
                }
            )
        )
        restore_result = restore_rejected_changes(
            before_snapshot=before_snapshot,
            before_contents=before_contents,
            changed_files=applied_files,
            repo_root=REPO_ROOT,
        )
        after_rollback_policy_state = policy_state_id(REPO_ROOT)
        rollback_verified = (
            not restore_result.restore_errors
            and after_rollback_policy_state == before_policy_state
        )
        write_json(
            transaction_path,
            {
                **transaction,
                "status": "rolled_back" if rollback_verified else "rollback_failed",
                "before_policy_state_id": before_policy_state,
                "after_rollback_policy_state_id": after_rollback_policy_state,
                "applied_files": list(applied_files),
                "restore_result": asdict(restore_result),
                "error_type": type(exc).__name__,
                "error": str(exc),
            },
        )
        raise

    write_json(
        transaction_path,
        {
            "status": "ready_for_metadata_commit",
            "before_policy_state_id": before_policy_state,
            "after_policy_state_id": policy_state_id(REPO_ROOT),
            "applied_files": list(outcome.applied_files),
            "accepted_count": outcome.accepted_count,
        },
    )
    return outcome


async def run_case_then_improve(
    *,
    case: BenchmarkCase,
    index: int,
    output_dir: Path,
    apply_changes: bool,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    improvement_model: str,
    improvement_reasoning_effort: str,
    scoring_rubric: dict[str, Any] | None = None,
    max_improvement_rounds: int = DEFAULT_MAX_IMPROVEMENT_ROUNDS,
    low_score_threshold: float = DEFAULT_LOW_SCORE_THRESHOLD,
    runner_config: RunnerConfig | None = None,
) -> CaseRunOutcome:
    config = runner_config or RunnerConfig()
    case_dir = output_dir / f"{index:03d}_{safe_id(case.case_id)}"
    case_dir.mkdir(parents=True, exist_ok=True)
    (case_dir / "case.json").write_text(
        json.dumps(public_case_payload(case), ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    initial_cycle = await run_answer_evaluation_cycle(
        case=case,
        case_dir=case_dir,
        stem_prefix="",
        timeout_seconds=timeout_seconds,
        answer_model=answer_model,
        answer_reasoning_effort=answer_reasoning_effort,
        evaluation_model=evaluation_model,
        evaluation_reasoning_effort=evaluation_reasoning_effort,
        scoring_rubric=scoring_rubric,
        runner_config=config,
    )
    write_json(case_dir / "before_evaluation.json", evaluation_artifact(initial_cycle))
    append_jsonl(
        output_dir / "answers.jsonl",
        {
            "case": public_case_payload(case),
            "cycle": "initial",
            **evaluation_artifact(initial_cycle),
        },
    )

    initial_evaluation_passed = is_passing_evaluation(
        initial_cycle.evaluation_run,
        initial_cycle.evaluation_payload,
    )
    if not should_run_improvement(initial_cycle.evaluation_run, initial_cycle.evaluation_payload):
        if initial_cycle.answer_run.returncode != 0:
            last_run_status = "answer_failed"
        elif initial_cycle.evaluation_run is None:
            last_run_status = "answer_failed"
        elif initial_cycle.evaluation_run.returncode != 0:
            last_run_status = "evaluation_failed"
        elif initial_evaluation_passed:
            last_run_status = "passed"
        else:
            last_run_status = "skipped_no_optimization"
        validation_path = (
            initial_cycle.evaluation_run.final_path
            if initial_cycle.evaluation_run
            else initial_cycle.answer_run.final_path
        )
        improvement_payload = {
            "case_id": case.case_id,
            "status": "no_change",
            "gap_type": "other",
            "summary": "模型评估未判定需要进入项目优化修改。",
            "changed_files": [],
            "validation": validation_path,
            "next_action": "如需强制优化，请检查 evaluation.final.json 后调整评估结论或重新运行。",
        }
        optimization_audit_path = case_dir / "optimization_audit.json"
        write_json(
            optimization_audit_path,
            {
                "case_id": case.case_id,
                "status": last_run_status,
                "passed": initial_evaluation_passed,
                "optimized_by_change": False,
                "initial_evaluation_passed": initial_evaluation_passed,
                "improvement_applied": False,
                "replay_passed": False,
                "before_evaluation": str(case_dir / "before_evaluation.json"),
                "after_evaluation": None,
                "patch": None,
                "change_audit": None,
                "improvement_payload": improvement_payload,
            },
        )
        append_jsonl(
            output_dir / "improvements.jsonl",
            {
                "case_id": case.case_id,
                "apply_changes": apply_changes,
                "improvement_applied": False,
                "replay_passed": False,
                "passed": initial_evaluation_passed,
                "optimized_by_change": False,
                "last_run_status": last_run_status,
                "initial_evaluation_passed": initial_evaluation_passed,
                "skipped_by_evaluation": True,
                "before_evaluation": str(case_dir / "before_evaluation.json"),
                "evaluation_payload": initial_cycle.evaluation_payload,
                "improvement_payload": improvement_payload,
                "optimization_audit": str(optimization_audit_path),
            },
        )
        return CaseRunOutcome(
            passed=initial_evaluation_passed,
            optimized_by_change=False,
            last_run_status=last_run_status,
            accepted_optimization_delta=0,
            initial_evaluation_passed=initial_evaluation_passed,
            improvement_applied=False,
            replay_passed=False,
            optimization_audit_path=str(optimization_audit_path),
        )

    before_snapshot = capture_git_snapshot(repo_root=REPO_ROOT)
    before_restore_contents = capture_file_bytes(
        before_snapshot.dirty_files,
        repo_root=REPO_ROOT,
    )
    before_patch_contents = capture_text_files(
        allowed_improvement_existing_files(repo_root=REPO_ROOT),
        repo_root=REPO_ROOT,
    )

    attempts: list[dict[str, Any]] = []
    current_cycle = initial_cycle
    replay_cycle: AnswerEvaluationCycle | None = None
    replay_passed = False
    improvement_applied = False
    improve_run: CodexRun | None = None
    improve_payload: dict[str, Any] = {}
    change_audit: ImprovementChangeAudit | None = None
    hardcode_audit = HardcodeAudit(True, (), (), ())
    patch_path = case_dir / "improvement.patch"
    after_evaluation_path: Path | None = None
    docker_candidate_workspace: Path | None = None
    if config.isolation == "docker" and apply_changes:
        docker_candidate_workspace = (
            config.docker_workspace_root
            / safe_id(output_dir.name or "run")
            / f"{index:03d}_{safe_id(case.case_id)}"
            / "candidate"
        )
        prepare_docker_workspace(
            docker_candidate_workspace,
            role="b_improve",
            case_payload=public_case_payload(case),
            query_proxy_url=None,
        )

    for attempt_number in range(1, max(1, max_improvement_rounds) + 1):
        attempt_snapshot = capture_git_snapshot(repo_root=REPO_ROOT)
        stem = "improve" if attempt_number == 1 else f"improve_{attempt_number}"
        improve_run = await run_codex_exec(
            prompt=improvement_prompt(
                case,
                current_cycle.answer_payload,
                current_cycle.local_eval,
                feedback_payload_for_improvement(current_cycle.evaluation_payload),
                apply_changes,
                attempt_number=attempt_number,
                max_attempts=max_improvement_rounds,
            ),
            sandbox="workspace-write" if apply_changes else "read-only",
            output_schema=DEFAULT_IMPROVEMENT_SCHEMA,
            output_dir=case_dir,
            stem=stem,
            timeout_seconds=timeout_seconds,
            model=improvement_model,
            reasoning_effort=improvement_reasoning_effort,
            role="b_improve",
            runner_config=config,
            workspace=docker_candidate_workspace,
            workspace_read_only=not apply_changes,
            case_payload=public_case_payload(case),
        )
        improve_payload = parse_json_response(improve_run.final_text)
        if docker_candidate_workspace is not None:
            attempt_change_audit = audit_workspace_changes(
                docker_candidate_workspace,
                improve_payload,
                repo_root=REPO_ROOT,
            )
            cumulative_audit = attempt_change_audit
        else:
            attempt_change_audit = audit_improvement_changes(
                attempt_snapshot,
                improve_payload,
                repo_root=REPO_ROOT,
            )
            cumulative_audit = audit_improvement_changes(
                before_snapshot,
                improve_payload,
                repo_root=REPO_ROOT,
            )
        change_audit = cumulative_audit
        attempt_patch_path = (
            patch_path if attempt_number == 1 else case_dir / f"improvement_attempt_{attempt_number}.patch"
        )
        write_patch_from_snapshot(
            attempt_patch_path,
            before_patch_contents,
            cumulative_audit.allowed_changed_files,
            repo_root=docker_candidate_workspace or REPO_ROOT,
        )
        patch_text = attempt_patch_path.read_text("utf-8") if attempt_patch_path.exists() else ""
        hardcode_audit = audit_hardcode_leaks(
            patch_text,
            gold_answer=case.gold_answer,
            case_specific_terms=current_cycle.evaluation_payload.get("case_specific_do_not_learn"),
        )
        attempt_applied = is_effective_improvement(
            improve_run,
            improve_payload,
            apply_changes=apply_changes,
            change_audit=attempt_change_audit,
        ) and hardcode_audit.passed
        improvement_applied = improvement_applied or attempt_applied

        attempt_record: dict[str, Any] = {
            "attempt": attempt_number,
            "run": asdict(improve_run),
            "improvement_payload": improve_payload,
            "worker_b_feedback": feedback_payload_for_improvement(current_cycle.evaluation_payload),
            "change_audit": asdict(attempt_change_audit),
            "cumulative_change_audit": asdict(cumulative_audit),
            "hardcode_audit": asdict(hardcode_audit),
            "patch": str(attempt_patch_path),
            "improvement_applied": attempt_applied,
        }

        if not attempt_applied:
            attempts.append(attempt_record)
            break

        replay_prefix = "replay" if attempt_number == 1 else f"replay_{attempt_number}"
        replay_cycle = await run_answer_evaluation_cycle(
            case=case,
            case_dir=case_dir,
            stem_prefix=replay_prefix,
            timeout_seconds=timeout_seconds,
            answer_model=answer_model,
            answer_reasoning_effort=answer_reasoning_effort,
            evaluation_model=evaluation_model,
            evaluation_reasoning_effort=evaluation_reasoning_effort,
            scoring_rubric=scoring_rubric,
            runner_config=config,
            answer_workspace=docker_candidate_workspace,
        )
        after_evaluation_path = (
            case_dir / "after_evaluation.json"
            if attempt_number == 1
            else case_dir / f"after_evaluation_attempt_{attempt_number}.json"
        )
        write_json(after_evaluation_path, evaluation_artifact(replay_cycle))
        append_jsonl(
            output_dir / "answers.jsonl",
            {
                "case": public_case_payload(case),
                "cycle": replay_prefix,
                **evaluation_artifact(replay_cycle),
            },
        )
        replay_passed = is_passing_evaluation(
            replay_cycle.evaluation_run,
            replay_cycle.evaluation_payload,
        )
        attempt_record["after_evaluation"] = str(after_evaluation_path)
        attempt_record["replay_passed"] = replay_passed
        attempt_record["replay_evaluation_payload"] = replay_cycle.evaluation_payload
        attempts.append(attempt_record)

        if replay_passed:
            break
        if not should_run_improvement(replay_cycle.evaluation_run, replay_cycle.evaluation_payload):
            break
        current_cycle = replay_cycle

    final_evaluation_payload = (
        replay_cycle.evaluation_payload if replay_cycle else initial_cycle.evaluation_payload
    )
    manual_optimization_required = (
        not replay_passed
        and improvement_applied
        and len(attempts) >= max(1, max_improvement_rounds)
        and is_low_evaluation_score(final_evaluation_payload, threshold=low_score_threshold)
    )
    restore_result: RestoreResult | None = None
    final_changed_files = change_audit.actual_changed_files if change_audit else ()
    if change_audit:
        write_patch_from_snapshot(
            patch_path,
            before_patch_contents,
            change_audit.allowed_changed_files,
            repo_root=docker_candidate_workspace or REPO_ROOT,
        )
    applied_workspace_files: tuple[str, ...] = ()
    if replay_passed and docker_candidate_workspace is not None and change_audit:
        applied_workspace_files = apply_workspace_changes(
            docker_candidate_workspace,
            change_audit.allowed_changed_files,
            repo_root=REPO_ROOT,
        )
    if not replay_passed and final_changed_files and docker_candidate_workspace is None:
        restore_result = restore_rejected_changes(
            before_snapshot=before_snapshot,
            before_contents=before_restore_contents,
            changed_files=final_changed_files,
            repo_root=REPO_ROOT,
        )

    learning_payload = optimization_learning_payload(
        initial_cycle.evaluation_payload,
        improve_payload,
    )
    optimization_audit_path = case_dir / "optimization_audit.json"
    last_run_status = (
        "optimized_by_change"
        if replay_passed
        else "manual_optimization_required"
        if manual_optimization_required
        else "optimization_rejected_gold_leak"
        if hardcode_audit.gold_leaks
        else "optimization_rejected_case_specific_leak"
        if hardcode_audit.case_specific_leaks
        else "replay_failed"
        if improvement_applied
        else "optimization_rejected"
    )
    restore_plan = (
        RestorePlan(
            before_snapshot=before_snapshot,
            before_contents=before_restore_contents,
            changed_files=final_changed_files,
            audit_path=str(optimization_audit_path),
        )
        if replay_passed and final_changed_files
        else None
    )
    audit_payload = {
        "case_id": case.case_id,
        "status": last_run_status,
        "passed": replay_passed,
        "optimized_by_change": replay_passed,
        "manual_optimization_required": manual_optimization_required,
        "max_improvement_rounds": max_improvement_rounds,
        "attempt_count": len(attempts),
        "initial_evaluation_passed": initial_evaluation_passed,
        "improvement_applied": improvement_applied,
        "replay_passed": replay_passed,
        "before_evaluation": str(case_dir / "before_evaluation.json"),
        "after_evaluation": str(after_evaluation_path) if after_evaluation_path else None,
        "patch": str(patch_path),
        "evaluation_payload": initial_cycle.evaluation_payload,
        "final_evaluation_payload": final_evaluation_payload,
        "improvement_payload": improve_payload,
        "change_audit": asdict(change_audit) if change_audit else None,
        "hardcode_audit": asdict(hardcode_audit),
        "applied_workspace_files": applied_workspace_files,
        "docker_candidate_workspace": str(docker_candidate_workspace) if docker_candidate_workspace else None,
        "attempts": attempts,
        "restore_result": asdict(restore_result) if restore_result else None,
        "case_specific_do_not_learn": initial_cycle.evaluation_payload.get(
            "case_specific_do_not_learn",
            [],
        ),
        "risk_flags": initial_cycle.evaluation_payload.get("risk_flags", {}),
        "final_decision_reason": last_run_status,
        **learning_payload,
    }
    write_json(optimization_audit_path, audit_payload)
    append_jsonl(
        output_dir / "improvements.jsonl",
        {
            "case_id": case.case_id,
            "apply_changes": apply_changes,
            "elapsed_seconds": improve_run.elapsed_seconds if improve_run else None,
            "improvement_applied": improvement_applied,
            "replay_passed": replay_passed,
            "passed": replay_passed,
            "optimized_by_change": replay_passed,
            "manual_optimization_required": manual_optimization_required,
            "last_run_status": last_run_status,
            "initial_evaluation_passed": initial_evaluation_passed,
            "run": asdict(improve_run) if improve_run else None,
            "improvement_payload": improve_payload,
            "evaluation_payload": initial_cycle.evaluation_payload,
            "final_evaluation_payload": final_evaluation_payload,
            "change_audit": asdict(change_audit) if change_audit else None,
            "hardcode_audit": asdict(hardcode_audit),
            "applied_workspace_files": applied_workspace_files,
            "docker_candidate_workspace": str(docker_candidate_workspace) if docker_candidate_workspace else None,
            "restore_result": asdict(restore_result) if restore_result else None,
            "attempts": attempts,
            "case_specific_do_not_learn": initial_cycle.evaluation_payload.get(
                "case_specific_do_not_learn",
                [],
            ),
            "risk_flags": initial_cycle.evaluation_payload.get("risk_flags", {}),
            "final_decision_reason": last_run_status,
            "patch": str(patch_path),
            "before_evaluation": str(case_dir / "before_evaluation.json"),
            "after_evaluation": str(after_evaluation_path) if after_evaluation_path else None,
            "optimization_audit": str(optimization_audit_path),
            **learning_payload,
        },
    )
    if manual_optimization_required:
        append_manual_optimization_record(
            output_dir,
            {
                "case_id": case.case_id,
                "row_number": index,
                "case_prompt": case.case_prompt,
                "tags": list(case.tags),
                "case_dir": str(case_dir),
                "reason": "两轮通用优化后评分仍低，需单独优化。",
                "final_score": extract_score_from_evaluation(final_evaluation_payload),
                "last_run_status": last_run_status,
                "attempt_count": len(attempts),
                "max_improvement_rounds": max_improvement_rounds,
                "optimization_audit": str(optimization_audit_path),
            },
        )
    if docker_candidate_workspace is not None and not config.keep_docker_workspaces:
        shutil.rmtree(docker_candidate_workspace, ignore_errors=True)
    return CaseRunOutcome(
        passed=replay_passed,
        optimized_by_change=replay_passed,
        last_run_status=last_run_status,
        accepted_optimization_delta=1 if replay_passed else 0,
        initial_evaluation_passed=initial_evaluation_passed,
        improvement_applied=improvement_applied,
        replay_passed=replay_passed,
        restore_plan=restore_plan,
        optimization_audit_path=str(optimization_audit_path),
    )


def read_regression_records(args: argparse.Namespace) -> list[CaseRecord]:
    if not args.regression_csv or args.regression_every <= 0 or args.regression_limit <= 0:
        return []
    return read_case_records(
        args.regression_csv,
        limit=args.regression_limit,
        answers_path=args.regression_answers_csv,
        skip_optimized=False,
        optimized_column=args.optimized_column,
        passed_column=args.passed_column,
        optimized_by_change_column=args.optimized_by_change_column,
        manual_optimization_column=args.manual_optimization_column,
    )


def read_probe_records(args: argparse.Namespace) -> list[ProbeCaseRecord]:
    if not args.probe_csv or args.probe_every_cases <= 0 or args.probe_limit <= 0:
        return []
    return read_probe_case_records(args.probe_csv, limit=args.probe_limit)


async def run_regression_suite(
    *,
    records: list[CaseRecord],
    checkpoint: str,
    output_dir: Path,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    scoring_rubric: dict[str, Any] | None = None,
    runner_config: RunnerConfig | None = None,
    answer_workspace: Path | None = None,
    evaluation_workspace: Path | None = None,
    case_concurrency: int = DEFAULT_CASE_CONCURRENCY,
) -> RegressionResult:
    config = runner_config or RunnerConfig()
    effective_concurrency = min(
        max(case_concurrency, 1),
        MAX_CASE_CONCURRENCY,
    )
    suite_dir = output_dir / "regression" / checkpoint
    suite_dir.mkdir(parents=True, exist_ok=True)
    suite_context = f"regression {checkpoint}"
    emit_progress(
        f"回归开始，共 {len(records)} 个 case，并发={effective_concurrency}",
        context=suite_context,
    )
    semaphore = asyncio.Semaphore(effective_concurrency)

    async def run_one(
        case_number: int,
        record: CaseRecord,
    ) -> dict[str, Any]:
        async with semaphore:
            case = record.case
            case_context = (
                f"{suite_context} {case_number}/{len(records)} "
                f"{safe_id(case.case_id)}"
            )
            emit_progress("开始", context=case_context)
            case_dir = suite_dir / f"{record.row_number:03d}_{safe_id(case.case_id)}"
            case_dir.mkdir(parents=True, exist_ok=True)
            case_answer_workspace = answer_workspace
            case_evaluation_workspace = evaluation_workspace
            owned_workspace_root: Path | None = None
            if config.isolation == "docker" and (
                answer_workspace is not None or evaluation_workspace is not None
            ):
                owned_workspace_root = (
                    config.docker_workspace_root
                    / safe_id(output_dir.name or "run")
                    / "regression_case_workspaces"
                    / safe_id(checkpoint)
                    / f"{record.row_number:03d}_{safe_id(case.case_id)}"
                )
                if answer_workspace is not None:
                    case_answer_workspace = clone_prepared_workspace(
                        answer_workspace,
                        owned_workspace_root / "answer",
                    )
                if evaluation_workspace is not None:
                    case_evaluation_workspace = clone_prepared_workspace(
                        evaluation_workspace,
                        owned_workspace_root / "evaluation",
                    )
            try:
                cycle = await run_answer_evaluation_cycle(
                    case=case,
                    case_dir=case_dir,
                    stem_prefix="regression",
                    timeout_seconds=timeout_seconds,
                    answer_model=answer_model,
                    answer_reasoning_effort=answer_reasoning_effort,
                    evaluation_model=evaluation_model,
                    evaluation_reasoning_effort=evaluation_reasoning_effort,
                    scoring_rubric=scoring_rubric,
                    runner_config=config,
                    answer_workspace=case_answer_workspace,
                    evaluation_workspace=case_evaluation_workspace,
                )
            finally:
                if owned_workspace_root is not None and not config.keep_docker_workspaces:
                    shutil.rmtree(owned_workspace_root, ignore_errors=True)
            passed = is_passing_evaluation(
                cycle.evaluation_run,
                cycle.evaluation_payload,
            )
            emit_progress(f"完成（passed={passed}）", context=case_context)
            return {
                "case_id": case.case_id,
                "row_number": record.row_number,
                "passed": passed,
                "evaluation_payload": cycle.evaluation_payload,
                "case_dir": str(case_dir),
            }

    tasks = [
        asyncio.create_task(run_one(case_number, record))
        for case_number, record in enumerate(records, 1)
    ]
    try:
        case_results = list(await asyncio.gather(*tasks))
    except BaseException:
        for task in tasks:
            if not task.done():
                task.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)
        raise

    result_payload = {
        "checkpoint": checkpoint,
        "passed": all(case_result["passed"] for case_result in case_results),
        "case_count": len(case_results),
        "cases": case_results,
    }
    result_path = suite_dir / "regression.final.json"
    write_json(result_path, result_payload)
    append_jsonl(output_dir / "regressions.jsonl", result_payload)
    emit_progress(
        f"回归完成（passed={result_payload['passed']}）",
        context=suite_context,
    )
    return RegressionResult(
        passed=result_payload["passed"],
        result_path=str(result_path),
    )


async def run_probe_suite(
    *,
    records: list[ProbeCaseRecord],
    checkpoint: str,
    output_dir: Path,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    runner_config: RunnerConfig | None = None,
    case_concurrency: int = DEFAULT_CASE_CONCURRENCY,
) -> ProbeResult:
    effective_concurrency = min(
        max(case_concurrency, 1),
        MAX_CASE_CONCURRENCY,
    )
    suite_dir = output_dir / "probe" / checkpoint
    suite_dir.mkdir(parents=True, exist_ok=True)
    suite_context = f"probe {checkpoint}"
    emit_progress(
        f"probe 开始，共 {len(records)} 个 case，并发={effective_concurrency}",
        context=suite_context,
    )
    semaphore = asyncio.Semaphore(effective_concurrency)

    async def run_one(
        case_number: int,
        record: ProbeCaseRecord,
    ) -> dict[str, Any]:
        async with semaphore:
            case = record.case
            case_context = (
                f"{suite_context} {case_number}/{len(records)} "
                f"{safe_id(case.case_id)}"
            )
            emit_progress("开始", context=case_context)
            case_dir = suite_dir / f"{record.row_number:03d}_{safe_id(case.case_id)}"
            case_dir.mkdir(parents=True, exist_ok=True)
            write_json(case_dir / "case.json", public_case_payload(case))
            answer_artifact = await run_answer_only_probe(
                case=case,
                case_dir=case_dir,
                stem_prefix="probe",
                timeout_seconds=timeout_seconds,
                answer_model=answer_model,
                answer_reasoning_effort=answer_reasoning_effort,
                runner_config=runner_config,
            )
            emit_progress(
                f"完成（succeeded={answer_artifact['succeeded']}）",
                context=case_context,
            )
            return {
                "case_id": case.case_id,
                "row_number": record.row_number,
                "succeeded": answer_artifact["succeeded"],
                "case_dir": str(case_dir),
                **answer_artifact,
            }

    tasks = [
        asyncio.create_task(run_one(case_number, record))
        for case_number, record in enumerate(records, 1)
    ]
    try:
        case_results = list(await asyncio.gather(*tasks))
    except BaseException:
        for task in tasks:
            if not task.done():
                task.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)
        raise

    result_payload = {
        "checkpoint": checkpoint,
        "succeeded": all(case_result["succeeded"] for case_result in case_results),
        "case_count": len(case_results),
        "cases": case_results,
    }
    result_path = suite_dir / "probe.final.json"
    write_json(result_path, result_payload)
    append_jsonl(output_dir / "probes.jsonl", result_payload)
    emit_progress(
        f"probe 完成（succeeded={result_payload['succeeded']}）",
        context=suite_context,
    )
    return ProbeResult(
        succeeded=result_payload["succeeded"],
        result_path=str(result_path),
    )


async def run_sequential(args: argparse.Namespace) -> Path:
    if args.case_concurrency < 1:
        raise SystemExit("--case-concurrency 必须大于等于 1")
    if args.case_concurrency > MAX_CASE_CONCURRENCY:
        raise SystemExit(f"--case-concurrency 不能大于 {MAX_CASE_CONCURRENCY}")
    if args.improvement_mode != "clustered":
        args.case_concurrency = 1
    if args.resume and not args.run_id:
        raise SystemExit("--resume 必须同时提供显式 --run-id")

    run_id = args.run_id or dt.datetime.now().strftime("%Y%m%d_%H%M%S")
    output_dir = args.output_dir / run_id
    run_config_path = output_dir / "run_config.json"
    resume_phase_hint = ""
    if args.resume:
        hinted_state_path = output_dir / "run_state.json"
        try:
            hinted_state = json.loads(hinted_state_path.read_text("utf-8"))
            if isinstance(hinted_state, dict):
                resume_phase_hint = str(hinted_state.get("phase") or "")
        except (OSError, json.JSONDecodeError):
            pass
    if args.resume:
        if not output_dir.exists() or not run_config_path.exists():
            raise SystemExit(f"找不到可续跑的 run：{output_dir}")
    elif output_dir.exists() and any(output_dir.iterdir()):
        raise SystemExit(
            f"run-id 已存在且目录非空：{output_dir}；如需续跑请显式使用 --resume。"
        )
    output_dir.mkdir(parents=True, exist_ok=True)

    skip_optimized = not args.include_optimized
    manifest_path = output_dir / "case_manifest.json"
    manifest_needs_write = False
    loaded_manifest: dict[str, Any] | None = None
    if args.resume and manifest_path.exists():
        try:
            manifest = json.loads(manifest_path.read_text("utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            raise SystemExit(f"resume case_manifest.json 损坏：{manifest_path}") from exc
        loaded_manifest = manifest
        all_records = read_case_records(
            args.csv,
            limit=None,
            answers_path=args.answers_csv,
            skip_optimized=False,
            optimized_column=args.optimized_column,
            passed_column=args.passed_column,
            optimized_by_change_column=args.optimized_by_change_column,
            manual_optimization_column=args.manual_optimization_column,
        )
        records = records_from_case_manifest(manifest, all_records)
    else:
        resume_limit = args.limit
        if args.resume:
            try:
                prior_config = json.loads(run_config_path.read_text("utf-8"))
            except (OSError, json.JSONDecodeError) as exc:
                raise SystemExit(f"resume run_config.json 损坏：{run_config_path}") from exc
            resume_limit = int(prior_config.get("limit") or args.limit or 0) or None
        records = read_case_records(
            args.csv,
            limit=resume_limit,
            answers_path=args.answers_csv,
            skip_optimized=False if args.resume else skip_optimized,
            optimized_column=args.optimized_column,
            passed_column=args.passed_column,
            optimized_by_change_column=args.optimized_by_change_column,
            manual_optimization_column=args.manual_optimization_column,
        )
        validate_unique_case_ids(records)
        manifest_needs_write = True
    if not records:
        raise SystemExit("CSV 中没有可执行 case")
    validate_unique_case_ids(records)
    regression_records = read_regression_records(args)
    probe_records = read_probe_records(args)
    if loaded_manifest is not None:
        validate_auxiliary_case_manifest(
            loaded_manifest,
            regression_records=regression_records,
            probe_records=probe_records,
        )
    if args.ab_repeats < MIN_AB_REPEATS:
        raise SystemExit(f"--ab-repeats 不能小于 {MIN_AB_REPEATS}")
    if not 0 < args.ab_efficiency_max_ratio < 1:
        raise SystemExit("--ab-efficiency-max-ratio 必须在 0 和 1 之间")
    if args.ab_holdout_max_regression_ratio < 1:
        raise SystemExit("--ab-holdout-max-regression-ratio 不能小于 1")
    if args.max_efficiency_refinement_rounds < 0:
        raise SystemExit("--max-efficiency-refinement-rounds 不能小于 0")
    if args.resume and args.improvement_mode != "clustered":
        raise SystemExit("当前 --resume 仅支持 clustered 模式")
    if args.improvement_mode == "clustered" and args.apply and not regression_records:
        raise SystemExit(
            "clustered --apply 必须通过 --regression-csv 配置非空独立回归集。"
        )
    if (
        args.improvement_mode == "clustered"
        and args.apply
        and resume_phase_hint not in {"policy_committed", "complete"}
    ):
        primary_case_ids = {record.case.case_id for record in records}
        regression_case_ids = {record.case.case_id for record in regression_records}
        overlapping_case_ids = sorted(primary_case_ids & regression_case_ids)
        if overlapping_case_ids:
            raise SystemExit(
                "clustered --apply 要求 --regression-csv 与主 CSV case_id 不重叠；"
                "重复 case_id：" + ", ".join(overlapping_case_ids)
            )
    resolved_baseline_commit = resolve_git_commit(args.baseline_commit)
    if args.resume:
        try:
            prior_config = json.loads(run_config_path.read_text("utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            raise SystemExit(f"resume run_config.json 损坏：{run_config_path}") from exc
        current_critical = {
            "csv": str(args.csv),
            "answers_csv": str(args.answers_csv or infer_answers_csv(args.csv))
            if (args.answers_csv or infer_answers_csv(args.csv))
            else None,
            "apply_changes": args.apply,
            "timeout_seconds": args.timeout_seconds,
            "improvement_mode": args.improvement_mode,
            "cluster_min_cases": args.cluster_min_cases,
            "cluster_min_cross_tag_cases": args.cluster_min_cross_tag_cases,
            "baseline_commit": resolved_baseline_commit,
            "ab_repeats": args.ab_repeats,
            "ab_efficiency_max_ratio": args.ab_efficiency_max_ratio,
            "ab_holdout_max_regression_ratio": args.ab_holdout_max_regression_ratio,
            "max_efficiency_refinement_rounds": args.max_efficiency_refinement_rounds,
            "model": args.model,
            "answer_reasoning_effort": args.answer_reasoning_effort,
            "evaluation_model": args.evaluation_model,
            "evaluation_reasoning_effort": args.evaluation_reasoning_effort,
            "improvement_model": args.improvement_model,
            "improvement_reasoning_effort": args.improvement_reasoning_effort,
            "ab_judge_model": args.ab_judge_model or args.evaluation_model,
            "ab_judge_reasoning_effort": args.ab_judge_reasoning_effort
            or args.evaluation_reasoning_effort,
            "regression_every": args.regression_every,
            "regression_limit": args.regression_limit,
            "regression_csv": str(args.regression_csv)
            if args.regression_csv
            else None,
            "regression_answers_csv": str(args.regression_answers_csv)
            if args.regression_answers_csv
            else None,
            "probe_every_cases": args.probe_every_cases,
            "probe_limit": args.probe_limit,
            "probe_csv": str(args.probe_csv) if args.probe_csv else None,
            "isolation": args.isolation,
            "docker_image": args.docker_image if args.isolation == "docker" else None,
            "docker_base_image": args.docker_base_image
            if args.isolation == "docker"
            else None,
        }
        mismatches = [
            key
            for key, value in current_critical.items()
            if key in prior_config and prior_config.get(key) != value
        ]
        if mismatches:
            raise SystemExit(
                "resume 参数与原 run 不兼容：" + ", ".join(sorted(mismatches))
            )
    if args.improvement_mode == "clustered" and args.apply:
        dirty_allowed_files = tuple(
            path
            for path in git_diff_name_only(repo_root=REPO_ROOT)
            if is_allowed_improvement_path(path)
        )
        if dirty_allowed_files:
            raise SystemExit(
                "clustered A/B 前发现未提交的 agent policy/test 改动，无法形成可信初始策略状态："
                + ", ".join(dirty_allowed_files)
            )
    validate_default_output_schemas()

    run_started_at = time.monotonic()
    run_context = f"run {safe_id(run_id)}"
    emit_progress(
        f"run {safe_id(run_id)} 启动：主 case={len(records)}，"
        f"回归 case={len(regression_records)}，probe={len(probe_records)}，"
        f"mode={args.improvement_mode}，apply={args.apply}；"
        f"产物目录={progress_path(output_dir)}",
        context=run_context,
    )
    run_lock = RunDirectoryLock(output_dir)
    run_lock.acquire()
    csv_lock: RunDirectoryLock | None = None
    policy_lock: RunDirectoryLock | None = None
    if manifest_needs_write:
        write_json(
            manifest_path,
            case_manifest_payload(
                records,
                regression_records=regression_records,
                probe_records=probe_records,
            ),
        )
    run_state_path = output_dir / "run_state.json"
    resume_policy_committed = False
    resumed_accepted_optimization_count = 0
    if args.resume and run_state_path.exists():
        try:
            run_state = json.loads(run_state_path.read_text("utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            run_lock.release()
            raise SystemExit(f"resume run_state.json 损坏：{run_state_path}") from exc
        phase = str(run_state.get("phase") or "")
        if phase == "complete":
            run_lock.release()
            emit_progress("run 已完整结束，无需重复续跑", context=run_context)
            return output_dir
        if phase == "policy_committed":
            resume_policy_committed = True
            resumed_accepted_optimization_count = int(
                run_state.get("accepted_optimizations") or 0
            )
        if phase == "intervening":
            run_lock.release()
            raise SystemExit(
                "该 run 已进入 clustered intervention 且未完整结束；"
                "为避免重复 apply，当前版本拒绝自动重放优化阶段。"
            )
    else:
        legacy_intervention_artifacts = bool(
            read_jsonl(output_dir / "interventions.jsonl")
        ) or any(
            (output_dir / "interventions").glob("*/intervention_result.json")
        )
        if args.resume and legacy_intervention_artifacts:
            run_lock.release()
            raise SystemExit(
                "旧 run 已存在 intervention 产物但缺少 run_state；"
                "无法证明是否已经 apply，拒绝自动续跑以避免重复修改。"
            )
        write_json(run_state_path, {"phase": "collecting", "run_id": run_id})
    try:
        csv_lock = shared_loop_lock("case CSV", str(args.csv.resolve()))
        csv_lock.acquire()
        if args.apply:
            policy_lock = shared_loop_lock("repository policy", str(REPO_ROOT.resolve()))
            policy_lock.acquire()
    except BaseException:
        if policy_lock:
            policy_lock.release()
        if csv_lock:
            csv_lock.release()
        run_lock.release()
        raise
    runner_config = runner_config_from_args(args)
    if not args.resume:
        write_json(
            run_config_path,
            {
                "config_version": 2,
                "bootstrap_complete": True,
                "csv": str(args.csv),
                "answers_csv": str(args.answers_csv or infer_answers_csv(args.csv))
                if (args.answers_csv or infer_answers_csv(args.csv))
                else None,
                "limit": args.limit,
                "apply_changes": args.apply,
                "timeout_seconds": args.timeout_seconds,
                "improvement_mode": args.improvement_mode,
                "cluster_min_cases": args.cluster_min_cases,
                "cluster_min_cross_tag_cases": args.cluster_min_cross_tag_cases,
                "baseline_commit": resolved_baseline_commit,
                "ab_repeats": args.ab_repeats,
                "ab_efficiency_max_ratio": args.ab_efficiency_max_ratio,
                "ab_holdout_max_regression_ratio": args.ab_holdout_max_regression_ratio,
                "max_efficiency_refinement_rounds": args.max_efficiency_refinement_rounds,
                "model": args.model,
                "answer_reasoning_effort": args.answer_reasoning_effort,
                "evaluation_model": args.evaluation_model,
                "evaluation_reasoning_effort": args.evaluation_reasoning_effort,
                "improvement_model": args.improvement_model,
                "improvement_reasoning_effort": args.improvement_reasoning_effort,
                "ab_judge_model": args.ab_judge_model or args.evaluation_model,
                "ab_judge_reasoning_effort": args.ab_judge_reasoning_effort
                or args.evaluation_reasoning_effort,
                "regression_every": args.regression_every,
                "regression_limit": args.regression_limit,
                "regression_csv": str(args.regression_csv)
                if args.regression_csv
                else None,
                "regression_answers_csv": str(args.regression_answers_csv)
                if args.regression_answers_csv
                else None,
                "probe_every_cases": args.probe_every_cases,
                "probe_limit": args.probe_limit,
                "probe_csv": str(args.probe_csv) if args.probe_csv else None,
                "isolation": runner_config.isolation,
                "docker_image": runner_config.docker_image
                if runner_config.isolation == "docker"
                else None,
                "docker_base_image": runner_config.docker_base_image
                if runner_config.isolation == "docker"
                else None,
                "run_id": run_id,
                "case_concurrency": args.case_concurrency,
            },
        )
    query_proxy: ReadonlyQueryProxy | None = None
    try:
        if runner_config.isolation == "docker":
            ensure_docker_codex_auth(runner_config)
            PREPARED_DOCKER_IMAGES.discard(docker_image_prepared_key(runner_config))
            ensure_docker_image(runner_config)
            query_proxy = ReadonlyQueryProxy().__enter__()
            runner_config = RunnerConfig(
                isolation=runner_config.isolation,
                docker_image=runner_config.docker_image,
                docker_base_image=runner_config.docker_base_image,
                skip_docker_build=runner_config.skip_docker_build,
                codex_home=runner_config.codex_home,
                keep_docker_workspaces=runner_config.keep_docker_workspaces,
                docker_workspace_root=runner_config.docker_workspace_root,
                query_proxy_url=query_proxy.url_for_container,
                query_proxy_token=query_proxy.token,
            )
    except BaseException:
        if policy_lock:
            policy_lock.release()
        if csv_lock:
            csv_lock.release()
        run_lock.release()
        raise
    try:
        if args.resume:
            rubric_path = output_dir / "scoring_rubric.artifact.json"
            try:
                rubric_artifact = json.loads(rubric_path.read_text("utf-8"))
            except (OSError, json.JSONDecodeError):
                rubric_artifact = {}
            scoring_rubric = rubric_artifact.get("rubric_payload")
            if isinstance(scoring_rubric, dict):
                emit_progress("已复用原 run 的固定评分规则", context=run_context)
            else:
                emit_progress(
                    "原 run 尚无完整评分规则，续跑将重新生成该固定规则",
                    context=run_context,
                )
                scoring_rubric = await run_scoring_rubric(
                    output_dir=output_dir,
                    timeout_seconds=args.timeout_seconds,
                    evaluation_model=args.evaluation_model,
                    evaluation_reasoning_effort=args.evaluation_reasoning_effort,
                    runner_config=runner_config,
                )
        else:
            emit_progress(
                "开始生成本轮评分规则",
                context=run_context,
            )
            scoring_rubric = await run_scoring_rubric(
                output_dir=output_dir,
                timeout_seconds=args.timeout_seconds,
                evaluation_model=args.evaluation_model,
                evaluation_reasoning_effort=args.evaluation_reasoning_effort,
                runner_config=runner_config,
            )
        emit_progress(
            "本轮评分规则已就绪",
            context=run_context,
        )
        if not args.resume:
            write_json(
                output_dir / "run_config.json",
                {
                    "csv": str(args.csv),
                    "answers_csv": str(args.answers_csv or infer_answers_csv(args.csv))
                    if (args.answers_csv or infer_answers_csv(args.csv))
                    else None,
                    "limit": args.limit,
                    "apply_changes": args.apply,
                    "timeout_seconds": args.timeout_seconds,
                    "max_improvement_rounds": args.max_improvement_rounds,
                    "low_score_threshold": args.low_score_threshold,
                    "improvement_mode": args.improvement_mode,
                    "cluster_min_cases": args.cluster_min_cases,
                    "cluster_min_cross_tag_cases": args.cluster_min_cross_tag_cases,
                    "baseline_commit": resolved_baseline_commit,
                    "ab_repeats": args.ab_repeats,
                    "ab_efficiency_max_ratio": args.ab_efficiency_max_ratio,
                    "ab_holdout_max_regression_ratio": args.ab_holdout_max_regression_ratio,
                    "max_efficiency_refinement_rounds": args.max_efficiency_refinement_rounds,
                    "model": args.model,
                    "answer_model": args.model,
                    "answer_reasoning_effort": args.answer_reasoning_effort,
                    "evaluation_model": args.evaluation_model,
                    "evaluation_reasoning_effort": args.evaluation_reasoning_effort,
                    "improvement_model": args.improvement_model,
                    "improvement_reasoning_effort": args.improvement_reasoning_effort,
                    "ab_judge_model": args.ab_judge_model or args.evaluation_model,
                    "ab_judge_reasoning_effort": args.ab_judge_reasoning_effort
                    or args.evaluation_reasoning_effort,
                    "run_id": run_id,
                    "skip_optimized": skip_optimized,
                    "optimized_column": args.optimized_column,
                    "passed_column": args.passed_column,
                    "optimized_by_change_column": args.optimized_by_change_column,
                    "manual_optimization_column": args.manual_optimization_column,
                    "last_run_status_column": args.last_run_status_column,
                    "regression_every": args.regression_every,
                    "regression_limit": args.regression_limit,
                    "regression_csv": str(args.regression_csv) if args.regression_csv else None,
                    "regression_answers_csv": str(args.regression_answers_csv)
                    if args.regression_answers_csv
                    else None,
                    "probe_every_cases": args.probe_every_cases,
                    "probe_limit": args.probe_limit,
                    "probe_csv": str(args.probe_csv) if args.probe_csv else None,
                    "isolation": runner_config.isolation,
                    "docker_image": runner_config.docker_image
                    if runner_config.isolation == "docker"
                    else None,
                    "docker_base_image": runner_config.docker_base_image
                    if runner_config.isolation == "docker"
                    else None,
                    "docker_workspace_root": str(runner_config.docker_workspace_root)
                    if runner_config.isolation == "docker"
                    else None,
                    "codex_home": str(runner_config.codex_home)
                    if runner_config.codex_home
                    else None,
                    "keep_docker_workspaces": runner_config.keep_docker_workspaces,
                    "case_concurrency": args.case_concurrency,
                    "scoring_rubric": scoring_rubric,
                },
            )

        accepted_optimization_count = resumed_accepted_optimization_count
        coordinated_collection = (
            not resume_policy_committed
            and
            args.improvement_mode == "clustered"
            and (args.case_concurrency > 1 or args.resume)
        )
        if coordinated_collection:
            await run_clustered_case_collection(
                records=records,
                output_dir=output_dir,
                args=args,
                scoring_rubric=scoring_rubric,
                runner_config=runner_config,
                probe_records=probe_records,
            )
        main_loop_records = (
            [] if coordinated_collection or resume_policy_committed else records
        )
        for processed_count, record in enumerate(main_loop_records, 1):
            case_started_at = time.monotonic()
            case_context = (
                f"case {processed_count}/{len(records)} "
                f"{safe_id(record.case.case_id)}"
            )
            emit_progress(
                f"开始处理（CSV row={record.row_number}）",
                context=case_context,
            )
            if args.improvement_mode == "per-case":
                outcome = await run_case_then_improve(
                    case=record.case,
                    index=record.row_number,
                    output_dir=output_dir,
                    apply_changes=args.apply,
                    timeout_seconds=args.timeout_seconds,
                    answer_model=args.model,
                    answer_reasoning_effort=args.answer_reasoning_effort,
                    evaluation_model=args.evaluation_model,
                    evaluation_reasoning_effort=args.evaluation_reasoning_effort,
                    improvement_model=args.improvement_model,
                    improvement_reasoning_effort=args.improvement_reasoning_effort,
                    scoring_rubric=scoring_rubric,
                    max_improvement_rounds=args.max_improvement_rounds,
                    low_score_threshold=args.low_score_threshold,
                    runner_config=runner_config,
                )
            else:
                outcome = await run_case_collect_failure(
                    case=record.case,
                    index=record.row_number,
                    output_dir=output_dir,
                    timeout_seconds=args.timeout_seconds,
                    answer_model=args.model,
                    answer_reasoning_effort=args.answer_reasoning_effort,
                    evaluation_model=args.evaluation_model,
                    evaluation_reasoning_effort=args.evaluation_reasoning_effort,
                    scoring_rubric=scoring_rubric,
                    runner_config=runner_config,
                )
            passed = outcome.passed
            optimized_by_change = outcome.optimized_by_change
            last_run_status = outcome.last_run_status
            if (
                args.improvement_mode == "per-case"
                and
                optimized_by_change
                and regression_records
                and args.regression_every > 0
                and (accepted_optimization_count + 1) % args.regression_every == 0
            ):
                regression = await run_regression_suite(
                    records=regression_records,
                    checkpoint=(
                        f"after_accepted_{accepted_optimization_count + 1:03d}_"
                        f"{safe_id(record.case.case_id)}"
                    ),
                    output_dir=output_dir,
                    timeout_seconds=args.timeout_seconds,
                    answer_model=args.model,
                    answer_reasoning_effort=args.answer_reasoning_effort,
                    evaluation_model=args.evaluation_model,
                    evaluation_reasoning_effort=args.evaluation_reasoning_effort,
                    scoring_rubric=scoring_rubric,
                    runner_config=runner_config,
                    case_concurrency=args.case_concurrency,
                )
                if not regression.passed:
                    restore_result = None
                    if outcome.restore_plan:
                        restore_result = restore_rejected_changes(
                            before_snapshot=outcome.restore_plan.before_snapshot,
                            before_contents=outcome.restore_plan.before_contents,
                            changed_files=outcome.restore_plan.changed_files,
                            repo_root=REPO_ROOT,
                        )
                        merge_json_object(
                            Path(outcome.restore_plan.audit_path),
                            {
                                "status": "regression_failed",
                                "passed": False,
                                "optimized_by_change": False,
                                "regression_result": regression.result_path,
                                "restore_result": asdict(restore_result),
                            },
                        )
                    passed = False
                    optimized_by_change = False
                    last_run_status = "regression_failed"
                    append_jsonl(
                        output_dir / "improvements.jsonl",
                        {
                            "case_id": record.case.case_id,
                            "regression_failed": True,
                            "regression_result": regression.result_path,
                            "optimized_mark_blocked": True,
                            "restore_result": asdict(restore_result) if restore_result else None,
                        },
                    )
                    mark_case_run_status(
                        args.csv,
                        record.row_number,
                        passed=passed,
                        optimized_by_change=optimized_by_change,
                        last_run_status=last_run_status,
                        optimized_column=args.optimized_column,
                        passed_column=args.passed_column,
                        optimized_by_change_column=args.optimized_by_change_column,
                        manual_optimization_column=args.manual_optimization_column,
                        last_run_status_column=args.last_run_status_column,
                        expected_case_id=record.case.case_id,
                    )
                    raise SystemExit(f"回归失败，已停止批量优化：{regression.result_path}")
            if optimized_by_change:
                accepted_optimization_count += outcome.accepted_optimization_delta
            mark_case_run_status(
                args.csv,
                record.row_number,
                passed=passed,
                optimized_by_change=optimized_by_change,
                last_run_status=last_run_status,
                optimized_column=args.optimized_column,
                passed_column=args.passed_column,
                optimized_by_change_column=args.optimized_by_change_column,
                manual_optimization_column=args.manual_optimization_column,
                last_run_status_column=args.last_run_status_column,
                expected_case_id=record.case.case_id,
            )
            emit_progress(
                f"处理完成（status={last_run_status}，passed={passed}，"
                f"optimized_by_change={optimized_by_change}，elapsed="
                f"{progress_duration(time.monotonic() - case_started_at)}）",
                context=case_context,
            )
            if (
                probe_records
                and args.probe_every_cases > 0
                and processed_count % args.probe_every_cases == 0
            ):
                await run_probe_suite(
                    records=probe_records,
                    checkpoint=f"after_cases_{processed_count:03d}_{safe_id(record.case.case_id)}",
                    output_dir=output_dir,
                    timeout_seconds=args.timeout_seconds,
                    answer_model=args.model,
                    answer_reasoning_effort=args.answer_reasoning_effort,
                    runner_config=runner_config,
                    case_concurrency=args.case_concurrency,
                )
        if args.improvement_mode == "clustered" and not resume_policy_committed:
            write_json(
                run_state_path,
                {"phase": "intervening", "run_id": run_id},
            )
            emit_progress(
                "主 case 已处理完，开始聚类干预阶段",
                context=run_context,
            )
            cluster_stage_snapshot = capture_git_snapshot(repo_root=REPO_ROOT)
            cluster_stage_contents = capture_file_bytes(
                cluster_stage_snapshot.dirty_files,
                repo_root=REPO_ROOT,
            )
            cluster_stage_policy_state = policy_state_id(REPO_ROOT)
            transaction_path = output_dir / "intervention_transaction.json"
            transactional_paths = {
                args.csv,
                output_dir / "high_ig_turn_pool.jsonl",
                output_dir / "improvements.jsonl",
                *(
                    output_dir
                    / f"{record.row_number:03d}_{safe_id(record.case.case_id)}"
                    / "optimization_audit.json"
                    for record in records
                ),
            }
            before_transaction_payloads = {
                path: path.read_bytes() if path.exists() and path.is_file() else None
                for path in transactional_paths
            }
            try:
                intervention_outcome = await run_clustered_interventions(
                    records=records,
                    regression_records=regression_records
                    if args.regression_every > 0
                    else None,
                    output_dir=output_dir,
                    apply_changes=args.apply,
                    timeout_seconds=args.timeout_seconds,
                    answer_model=args.model,
                    answer_reasoning_effort=args.answer_reasoning_effort,
                    evaluation_model=args.evaluation_model,
                    evaluation_reasoning_effort=args.evaluation_reasoning_effort,
                    improvement_model=args.improvement_model,
                    improvement_reasoning_effort=args.improvement_reasoning_effort,
                    judge_model=args.ab_judge_model or args.evaluation_model,
                    judge_reasoning_effort=args.ab_judge_reasoning_effort
                    or args.evaluation_reasoning_effort,
                    scoring_rubric=scoring_rubric,
                    runner_config=runner_config,
                    case_concurrency=args.case_concurrency,
                    cluster_min_cases=args.cluster_min_cases,
                    cluster_min_cross_tag_cases=args.cluster_min_cross_tag_cases,
                    baseline_commit=resolved_baseline_commit,
                    ab_repeats=args.ab_repeats,
                    ab_efficiency_max_ratio=args.ab_efficiency_max_ratio,
                    ab_holdout_max_regression_ratio=args.ab_holdout_max_regression_ratio,
                    max_efficiency_refinement_rounds=args.max_efficiency_refinement_rounds,
                )
            except BaseException:
                transaction: dict[str, Any] = {}
                if transaction_path.exists():
                    try:
                        loaded = json.loads(transaction_path.read_text("utf-8"))
                        if isinstance(loaded, dict):
                            transaction = loaded
                    except (OSError, json.JSONDecodeError):
                        transaction = {}
                artifacts_restored = restore_file_payloads(
                    before_transaction_payloads
                )
                safely_rolled_back = (
                    not args.apply or transaction.get("status") == "rolled_back"
                ) and not artifacts_restored
                if transaction_path.exists() or args.apply:
                    write_json(
                        transaction_path,
                        {
                            **transaction,
                            "metadata_restore_errors": list(artifacts_restored),
                            "status": (
                                "rolled_back"
                                if safely_rolled_back
                                else "rollback_failed"
                            ),
                        },
                    )
                if safely_rolled_back:
                    write_json(
                        run_state_path,
                        {"phase": "collecting", "run_id": run_id},
                    )
                raise
            accepted_optimization_count += intervention_outcome.accepted_count
            accepted_case_ids = set(intervention_outcome.case_statuses)
            accepted_rows = {
                record.row_number
                for record in records
                if record.case.case_id in accepted_case_ids
            }
            try:
                mark_cluster_cases_accepted(
                    args.csv,
                    accepted_rows,
                    optimized_column=args.optimized_column,
                    passed_column=args.passed_column,
                    optimized_by_change_column=args.optimized_by_change_column,
                    manual_optimization_column=args.manual_optimization_column,
                    last_run_status_column=args.last_run_status_column,
                    expected_case_ids={
                        record.row_number: record.case.case_id
                        for record in records
                        if record.case.case_id in accepted_case_ids
                    },
                )
                for record in records:
                    if record.case.case_id not in accepted_case_ids:
                        continue
                    case_dir = output_dir / (
                        f"{record.row_number:03d}_{safe_id(record.case.case_id)}"
                    )
                    audit_path = case_dir / "optimization_audit.json"
                    if audit_path.exists():
                        merge_json_object(
                            audit_path,
                            {
                                "status": "intervention_accepted",
                                "optimized_by_change": True,
                                "cluster_intervention_accepted": True,
                            },
                        )
                    existing_improvement = next(
                        (
                            row
                            for row in read_jsonl(output_dir / "improvements.jsonl")
                            if row.get("case_id") == record.case.case_id
                        ),
                        {"case_id": record.case.case_id},
                    )
                    upsert_jsonl(
                        output_dir / "improvements.jsonl",
                        {
                            **existing_improvement,
                            "optimized_by_change": True,
                            "last_run_status": "intervention_accepted",
                            "cluster_intervention_accepted": True,
                        },
                    )
            except BaseException as exc:
                restore_result = restore_rejected_changes(
                    before_snapshot=cluster_stage_snapshot,
                    before_contents=cluster_stage_contents,
                    changed_files=intervention_outcome.applied_files,
                    repo_root=REPO_ROOT,
                )
                metadata_restore_errors = restore_file_payloads(
                    before_transaction_payloads
                )
                after_rollback_policy_state = policy_state_id(REPO_ROOT)
                rollback_verified = (
                    not restore_result.restore_errors
                    and not metadata_restore_errors
                    and after_rollback_policy_state == cluster_stage_policy_state
                )
                transaction: dict[str, Any] = {}
                if transaction_path.exists():
                    try:
                        loaded = json.loads(transaction_path.read_text("utf-8"))
                        if isinstance(loaded, dict):
                            transaction = loaded
                    except (OSError, json.JSONDecodeError):
                        transaction = {}
                write_json(
                    transaction_path,
                    {
                        **transaction,
                        "status": (
                            "rolled_back_after_metadata_failure"
                            if rollback_verified
                            else "rollback_failed"
                        ),
                        "error_type": type(exc).__name__,
                        "error": str(exc),
                        "restore_result": asdict(restore_result),
                        "metadata_restore_errors": list(metadata_restore_errors),
                        "after_rollback_policy_state_id": after_rollback_policy_state,
                    },
                )
                if rollback_verified:
                    write_json(
                        run_state_path,
                        {"phase": "collecting", "run_id": run_id},
                    )
                raise
            if transaction_path.exists():
                write_json(
                    transaction_path,
                    {
                        "status": "committed",
                        "before_policy_state_id": cluster_stage_policy_state,
                        "after_policy_state_id": policy_state_id(REPO_ROOT),
                        "applied_files": list(intervention_outcome.applied_files),
                        "accepted_count": intervention_outcome.accepted_count,
                        "accepted_case_ids": sorted(accepted_case_ids),
                    },
                )
            emit_progress(
                f"聚类干预阶段完成（attempted={intervention_outcome.attempted_count}，"
                f"accepted={intervention_outcome.accepted_count}）",
                context=run_context,
            )
        write_loop_summary(output_dir=output_dir, total_cases=len(records))
        write_json(
            run_state_path,
            {
                "phase": "policy_committed",
                "run_id": run_id,
                "accepted_optimizations": accepted_optimization_count,
            },
        )
        if probe_records:
            final_probe_checkpoint = (
                f"final_after_cases_{len(records):03d}_"
                f"{safe_id(records[-1].case.case_id)}"
            )
            if not probe_checkpoint_complete(output_dir, final_probe_checkpoint):
                await run_probe_suite(
                    records=probe_records,
                    checkpoint=final_probe_checkpoint,
                    output_dir=output_dir,
                    timeout_seconds=args.timeout_seconds,
                    answer_model=args.model,
                    answer_reasoning_effort=args.answer_reasoning_effort,
                    runner_config=runner_config,
                    case_concurrency=args.case_concurrency,
                )
        write_json(
            run_state_path,
            {
                "phase": "complete",
                "run_id": run_id,
                "accepted_optimizations": accepted_optimization_count,
            },
        )
    finally:
        if query_proxy:
            query_proxy.__exit__(None, None, None)
        if policy_lock:
            policy_lock.release()
        if csv_lock:
            csv_lock.release()
        run_lock.release()
    emit_progress(
        f"run 完成（elapsed={progress_duration(time.monotonic() - run_started_at)}，"
        f"accepted_optimizations={accepted_optimization_count}）；"
        f"产物目录={progress_path(output_dir)}",
        context=run_context,
    )
    return output_dir


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Run case prompts through Codex and iteratively improve local skills."
    )
    parser.add_argument("--csv", type=Path, required=True, help="CSV with case_prompt/prompt/question/case columns.")
    parser.add_argument(
        "--answers-csv",
        type=Path,
        help="Separate CSV with case_id and gold_answer/case_answer/answer columns. Defaults to <csv_stem>_answers.csv when present.",
    )
    parser.add_argument("--limit", type=int, default=5, help="Maximum cases to run.")
    parser.add_argument("--run-id", help="Optional stable run id for .local/eval/results.")
    parser.add_argument(
        "--resume",
        action="store_true",
        help="Resume a previously interrupted clustered run with the same explicit run id.",
    )
    parser.add_argument(
        "--case-concurrency",
        type=int,
        default=DEFAULT_CASE_CONCURRENCY,
        help=(
            "Concurrent independent case chains for clustered collection, "
            "regression, and probe suites; "
            f"defaults to {DEFAULT_CASE_CONCURRENCY} and cannot exceed "
            f"{MAX_CASE_CONCURRENCY}."
        ),
    )
    parser.add_argument(
        "--model",
        default=DEFAULT_ANSWER_MODEL,
        help="Codex model used by the answer worker.",
    )
    parser.add_argument(
        "--answer-reasoning-effort",
        default=DEFAULT_ANSWER_REASONING_EFFORT,
        choices=("low", "medium", "high", "xhigh", "max"),
        help="Reasoning effort used by the answer worker.",
    )
    parser.add_argument(
        "--evaluation-model",
        default=DEFAULT_EVALUATION_MODEL,
        help="Codex model used by the answer evaluation worker.",
    )
    parser.add_argument(
        "--evaluation-reasoning-effort",
        default=DEFAULT_EVALUATION_REASONING_EFFORT,
        choices=("low", "medium", "high", "xhigh", "max"),
        help="Reasoning effort used by the answer evaluation worker.",
    )
    parser.add_argument(
        "--improvement-model",
        default=DEFAULT_IMPROVEMENT_MODEL,
        help="Codex model used by the project optimization worker.",
    )
    parser.add_argument(
        "--improvement-reasoning-effort",
        default=DEFAULT_IMPROVEMENT_REASONING_EFFORT,
        choices=("low", "medium", "high", "xhigh", "max"),
        help="Reasoning effort used by the project optimization worker.",
    )
    parser.add_argument(
        "--ab-judge-model",
        help=(
            "Independent fresh judge model used for E2E A/B quality gates. "
            "Defaults to --evaluation-model when omitted."
        ),
    )
    parser.add_argument(
        "--ab-judge-reasoning-effort",
        choices=("low", "medium", "high", "xhigh", "max"),
        help=(
            "Reasoning effort used by the independent A/B judge. "
            "Defaults to --evaluation-reasoning-effort."
        ),
    )
    parser.add_argument(
        "--optimized-column",
        default=DEFAULT_OPTIMIZED_COLUMN,
        help="Legacy CSV column treated as completed when truthy; new runs only set it after accepted changes.",
    )
    parser.add_argument(
        "--passed-column",
        default=DEFAULT_PASSED_COLUMN,
        help="CSV column used to mark cases whose answer/evaluation already passed.",
    )
    parser.add_argument(
        "--optimized-by-change-column",
        default=DEFAULT_OPTIMIZED_BY_CHANGE_COLUMN,
        help="CSV column used to mark cases that accepted a project optimization change.",
    )
    parser.add_argument(
        "--manual-optimization-column",
        default=DEFAULT_MANUAL_OPTIMIZATION_COLUMN,
        help="CSV column used to mark cases moved to the manual optimization pool.",
    )
    parser.add_argument(
        "--last-run-status-column",
        default=DEFAULT_LAST_RUN_STATUS_COLUMN,
        help="CSV column used to store the last case-loop status.",
    )
    parser.add_argument(
        "--include-optimized",
        action="store_true",
        help="Run cases even when completion/status columns are already truthy.",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=DEFAULT_RESULTS_ROOT,
        help="Directory where answer/evaluation/improvement artifacts are written.",
    )
    parser.add_argument(
        "--isolation",
        choices=("docker", "process"),
        default=DEFAULT_ISOLATION,
        help="Worker isolation mode. docker is the strong file-system isolation mode; process keeps legacy local subprocess behavior.",
    )
    parser.add_argument(
        "--docker-image",
        default=DEFAULT_DOCKER_IMAGE,
        help="Docker image used when --isolation docker.",
    )
    parser.add_argument(
        "--docker-base-image",
        default=os.environ.get("CASE_LOOP_DOCKER_BASE_IMAGE", DEFAULT_DOCKER_BASE_IMAGE),
        help=(
            "Python 3.12 base image used to build the case-loop Docker image. "
            "Can also be set with CASE_LOOP_DOCKER_BASE_IMAGE."
        ),
    )
    parser.add_argument(
        "--skip-docker-build",
        action="store_true",
        help=(
            "Skip the npm latest lookup and Docker image refresh, and explicitly reuse "
            "an existing image after a basic Codex CLI check."
        ),
    )
    parser.add_argument(
        "--codex-home",
        type=Path,
        help=(
            "Minimal Codex home directory copied into a temporary Docker worker CODEX_HOME for authentication. "
            "Defaults to CODEX_HOME or ~/.codex in Docker mode."
        ),
    )
    parser.add_argument(
        "--keep-docker-workspaces",
        action="store_true",
        help="Keep sanitized Docker workspaces under .local/eval/docker_workspaces for debugging.",
    )
    parser.add_argument(
        "--docker-workspace-root",
        type=Path,
        default=DEFAULT_DOCKER_WORKSPACE_ROOT,
        help="Host directory used for sanitized Docker worker workspaces.",
    )
    parser.add_argument(
        "--timeout-seconds",
        type=int,
        default=DEFAULT_CODEX_TIMEOUT_SECONDS,
        help="Timeout for each Codex subprocess.",
    )
    parser.add_argument(
        "--max-improvement-rounds",
        type=int,
        default=DEFAULT_MAX_IMPROVEMENT_ROUNDS,
        help="Maximum general improvement attempts per case before marking manual optimization.",
    )
    parser.add_argument(
        "--low-score-threshold",
        type=float,
        default=DEFAULT_LOW_SCORE_THRESHOLD,
        help="Evaluation score below this value after max attempts is marked for manual optimization.",
    )
    parser.add_argument(
        "--improvement-mode",
        choices=("clustered", "per-case"),
        default="clustered",
        help=(
            "clustered collects failure cards and improves only cluster-level interventions; "
            "per-case keeps the legacy immediate improve/replay behavior."
        ),
    )
    parser.add_argument(
        "--cluster-min-cases",
        type=int,
        default=DEFAULT_CLUSTER_MIN_CASES,
        help="Minimum cases with the same failure mechanism before clustered improvement may run.",
    )
    parser.add_argument(
        "--cluster-min-cross-tag-cases",
        type=int,
        default=DEFAULT_CLUSTER_MIN_CROSS_TAG_CASES,
        help=(
            "Minimum cases for a smaller same-mechanism cluster to become eligible. "
            "The option name is kept for compatibility; tags are not required."
        ),
    )
    parser.add_argument(
        "--baseline-commit",
        default="HEAD",
        help=(
            "Fixed git commit used only by the neutral E2E evaluator/judge. "
            "Each cluster's answer baseline is the latest accepted policy state."
        ),
    )
    parser.add_argument(
        "--ab-repeats",
        type=int,
        default=DEFAULT_AB_REPEATS,
        help=(
            "Paired baseline and candidate replays per representative/holdout "
            f"case; defaults to {DEFAULT_AB_REPEATS} and cannot be less than "
            f"{MIN_AB_REPEATS}."
        ),
    )
    parser.add_argument(
        "--ab-efficiency-max-ratio",
        type=float,
        default=DEFAULT_AB_EFFICIENCY_MAX_RATIO,
        help=(
            "Candidate median and p95 elapsed time or reasoning tokens must each be at most "
            "this fraction of baseline."
        ),
    )
    parser.add_argument(
        "--ab-holdout-max-regression-ratio",
        type=float,
        default=DEFAULT_AB_HOLDOUT_MAX_REGRESSION_RATIO,
        help="Maximum allowed holdout median/p95 efficiency ratio.",
    )
    parser.add_argument(
        "--max-efficiency-refinement-rounds",
        type=int,
        default=DEFAULT_MAX_EFFICIENCY_REFINEMENT_ROUNDS,
        help=(
            "When quality improves but efficiency regresses, diagnose costly trajectory turns, "
            "refine the candidate, and rerun A/B this many times; defaults to 0 "
            "so refinement is opt-in."
        ),
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Allow the improvement worker to edit project files. Without this it only proposes.",
    )
    parser.add_argument(
        "--regression-every",
        type=int,
        default=DEFAULT_REGRESSION_EVERY,
        help=(
            "Run holdout/regression after every N accepted per-case changes; use 0 to disable "
            "only in per-case mode. Clustered --apply always requires regression."
        ),
    )
    parser.add_argument(
        "--regression-limit",
        type=int,
        default=DEFAULT_REGRESSION_LIMIT,
        help="Number of holdout cases to replay when a regression checkpoint runs.",
    )
    parser.add_argument(
        "--regression-csv",
        type=Path,
        help=(
            "Independent CSV for holdout/regression cases. Required by clustered --apply."
        ),
    )
    parser.add_argument(
        "--regression-answers-csv",
        type=Path,
        help="Separate answer CSV for holdout/regression cases. Defaults to <regression_csv_stem>_answers.csv when present.",
    )
    parser.add_argument(
        "--probe-csv",
        "--test-csv",
        dest="probe_csv",
        type=Path,
        help="Question-only CSV to run as an answer-only probe suite after each case batch.",
    )
    parser.add_argument(
        "--probe-every-cases",
        "--test-every-cases",
        dest="probe_every_cases",
        type=int,
        default=DEFAULT_PROBE_EVERY_CASES,
        help="Run the answer-only probe suite after every N processed main cases; use 0 to disable.",
    )
    parser.add_argument(
        "--probe-limit",
        "--test-limit",
        dest="probe_limit",
        type=int,
        default=DEFAULT_PROBE_LIMIT,
        help="Number of question-only probe cases to run at each checkpoint.",
    )
    return parser


def main() -> None:
    args = build_parser().parse_args()
    output_dir = asyncio.run(run_sequential(args))
    print(f"wrote run artifacts to {output_dir}")


if __name__ == "__main__":
    main()
