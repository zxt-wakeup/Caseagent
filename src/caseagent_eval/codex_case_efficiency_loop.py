from __future__ import annotations

import argparse
import asyncio
import csv
import datetime as dt
import difflib
import hashlib
import json
import math
import os
import re
import shutil
import statistics
import subprocess
import sys
import time
from dataclasses import asdict
from pathlib import Path
from typing import Any

if __package__ in {None, ""}:  # support ``python src/caseagent_eval/codex_case_efficiency_loop.py``
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from caseagent_eval.codex_case_loop import (
    ANSWER_COLUMN_ALIASES,
    DEFAULT_AB_JUDGE_SCHEMA,
    DEFAULT_ANSWER_SCHEMA,
    DEFAULT_ANSWER_MODEL,
    DEFAULT_ANSWER_REASONING_EFFORT,
    DEFAULT_CODEX_TIMEOUT_SECONDS,
    DEFAULT_DOCKER_BASE_IMAGE,
    DEFAULT_DOCKER_IMAGE,
    DEFAULT_DOCKER_WORKSPACE_ROOT,
    DEFAULT_EVALUATION_MODEL,
    DEFAULT_EVALUATION_REASONING_EFFORT,
    DEFAULT_IMPROVEMENT_MODEL,
    DEFAULT_IMPROVEMENT_REASONING_EFFORT,
    DEFAULT_IMPROVEMENT_SCHEMA,
    DEFAULT_RESULTS_ROOT,
    MAX_CASE_CONCURRENCY,
    REPO_ROOT,
    AnswerEvaluationCycle,
    BenchmarkCase,
    CaseRecord,
    CodexRun,
    GitSnapshot,
    ReadonlyQueryProxy,
    RunDirectoryLock,
    RunnerConfig,
    ab_judge_prompt,
    allowed_improvement_existing_files,
    answer_efficiency_metrics,
    answer_evidence_ledger_paths,
    answer_prompt,
    apply_workspace_changes,
    audit_hardcode_leaks,
    audit_workspace_changes,
    benchmark_case_fingerprint,
    build_turn_quality_audit,
    capture_file_bytes,
    capture_git_snapshot,
    capture_text_files,
    clone_prepared_workspace,
    effective_turn_gain_metrics,
    ensure_docker_available,
    ensure_docker_codex_auth,
    ensure_docker_image,
    enforce_host_evidence_gate,
    evaluate_locally,
    evaluation_artifact,
    extract_score_from_evaluation,
    git_diff_name_only,
    is_allowed_improvement_path,
    is_effective_improvement,
    load_and_validate_output_schema,
    normalized_turn_gains,
    parse_float,
    parse_json_response,
    policy_state_id,
    prepare_docker_workspace,
    prepare_fixed_baseline_workspace,
    public_case_payload,
    read_case_records,
    resolve_git_commit,
    restore_rejected_changes,
    run_ab_sample,
    run_answer_evaluation_cycle,
    run_codex_exec,
    run_intervention_ab_evaluation,
    run_scoring_rubric,
    runner_config_from_args,
    safe_id,
    shared_loop_lock,
    strip_case_catalog_for_intervention,
    string_list,
    summarize_answer_events,
    trajectory_turns,
    validate_default_output_schemas,
    validate_unique_case_ids,
    write_json,
    write_jsonl_atomic,
    write_patch_from_snapshot,
)


DEFAULT_PLAN_SCHEMA = REPO_ROOT / "contracts" / "caseagent" / "case_efficiency_plan.schema.json"
DEFAULT_BASELINE_REPEATS = 1
DEFAULT_AB_REPEATS = 3
DEFAULT_HOLDOUT_RATIO = 0.25
DEFAULT_MIN_LEARNING_CORRECT = 3
DEFAULT_MIN_HOLDOUT_CORRECT = 1
DEFAULT_MIN_PATTERN_SUPPORT = 3
DEFAULT_MIN_ROUTE_SIGNATURES = 2
DEFAULT_MAX_OPTIMIZATION_POINTS = 3
DEFAULT_CORRECTNESS_SCORE_THRESHOLD = 0.82
DEFAULT_ELAPSED_MAX_RATIO = 0.90
DEFAULT_HOLDOUT_MAX_REGRESSION_RATIO = 1.05
DEFAULT_MIN_CANDIDATE_PASS_RATE = 1.0
DEFAULT_CASE_LIMIT = 12
DEFAULT_FAMILY_SIMILARITY_THRESHOLD = 0.72
CASE_PROMPT_COLUMN_ALIASES = ("case_prompt", "prompt", "question", "case")
CASE_ID_COLUMN_ALIASES = ("case_id", "id")
ANSWER_SIDE_COLUMNS = frozenset(ANSWER_COLUMN_ALIASES) | {
    "must_include",
    "gold_causes",
    "expected_files",
    "must_evidence",
}
EVALUATION_STATE_PATHS = (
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
)
EVALUATION_STATE_EXCLUDED_PARTS = {
    ".git",
    ".venv",
    ".uv-cache",
    ".pytest_cache",
    ".baseline_tests",
    "__pycache__",
}
EVALUATION_STATE_EXCLUDED_FILES = {
    ".DS_Store",
    "src/caseagent/attribution/readonly_query.py",
}


def evaluation_state_id(root: Path) -> str:
    """Fingerprint every non-secret repository input visible to A/B workers."""

    digest = hashlib.sha256()
    for configured_path in EVALUATION_STATE_PATHS:
        base = root / configured_path
        if base.is_file():
            candidates = [base]
        elif base.exists():
            candidates = sorted(base.rglob("*"))
        else:
            candidates = []
        for path in candidates:
            if not path.is_file():
                continue
            relative = path.relative_to(root).as_posix()
            if (
                relative in EVALUATION_STATE_EXCLUDED_FILES
                or path.name.endswith(".pyc")
                or any(part in EVALUATION_STATE_EXCLUDED_PARTS for part in path.parts)
            ):
                continue
            digest.update(relative.encode("utf-8"))
            digest.update(b"\0")
            with path.open("rb") as handle:
                for chunk in iter(lambda: handle.read(1024 * 1024), b""):
                    digest.update(chunk)
            digest.update(b"\0")
    return digest.hexdigest()


def dirty_allowed_policy_files(*, repo_root: Path = REPO_ROOT) -> list[str]:
    return sorted(
        path
        for path in git_diff_name_only(repo_root=repo_root)
        if is_allowed_improvement_path(path)
    )


def _csv_header(path: Path, *, label: str) -> tuple[str, ...]:
    if not path.is_file():
        raise SystemExit(f"{label}不存在或不是文件：{path}")
    try:
        with path.open("r", encoding="utf-8-sig", newline="") as handle:
            fieldnames = csv.DictReader(handle).fieldnames
    except (OSError, csv.Error) as exc:
        raise SystemExit(f"无法读取{label}表头：{path}（{exc}）") from exc
    columns = tuple(str(name or "").strip() for name in (fieldnames or ()))
    if not columns or any(not column for column in columns):
        raise SystemExit(f"{label}缺少有效 CSV 表头：{path}")
    duplicates = sorted(
        column for column in set(columns) if columns.count(column) > 1
    )
    if duplicates:
        raise SystemExit(f"{label}包含重复列：{', '.join(duplicates)}")
    return columns


def validate_separate_case_answer_files(
    case_path: Path,
    answers_path: Path | None,
    *,
    label: str,
) -> None:
    """Fail closed unless case content and gold data are physically separate."""

    case_path = Path(case_path).expanduser()
    if answers_path is None:
        raise SystemExit(f"{label}必须显式提供独立的 answers CSV")
    answers_path = Path(answers_path).expanduser()
    if case_path.resolve() == answers_path.resolve():
        raise SystemExit(f"{label}的 case CSV 与 answers CSV 必须是两个不同文件")

    for input_path, input_kind in (
        (case_path, "case CSV"),
        (answers_path, "answers CSV"),
    ):
        try:
            relative = input_path.resolve().relative_to(REPO_ROOT.resolve())
        except ValueError:
            # Files outside the repository are read by the host and are not
            # included in the Docker workspace copy.
            continue
        if not relative.parts or relative.parts[0] != "benchmarks":
            raise SystemExit(
                f"{label} {input_kind} 位于仓库内时必须放在 benchmarks/ 下，"
                f"否则可能被复制给 answer worker：{input_path}"
            )

    case_columns = set(_csv_header(case_path, label=f"{label} case CSV"))
    answer_columns = set(_csv_header(answers_path, label=f"{label} answers CSV"))
    leaked_answer_columns = sorted(case_columns & ANSWER_SIDE_COLUMNS)
    if leaked_answer_columns:
        raise SystemExit(
            f"{label} case CSV 禁止包含答案侧列："
            + ", ".join(leaked_answer_columns)
        )
    leaked_case_columns = sorted(answer_columns & set(CASE_PROMPT_COLUMN_ALIASES))
    if leaked_case_columns:
        raise SystemExit(
            f"{label} answers CSV 禁止包含 case 内容列："
            + ", ".join(leaked_case_columns)
        )
    if not case_columns.intersection(CASE_ID_COLUMN_ALIASES):
        raise SystemExit(f"{label} case CSV 缺少 case_id/id")
    if not answer_columns.intersection(CASE_ID_COLUMN_ALIASES):
        raise SystemExit(f"{label} answers CSV 缺少 case_id/id")
    if not case_columns.intersection(CASE_PROMPT_COLUMN_ALIASES):
        raise SystemExit(
            f"{label} case CSV 缺少 case_prompt/prompt/question/case"
        )
    if not answer_columns.intersection(ANSWER_COLUMN_ALIASES):
        raise SystemExit(
            f"{label} answers CSV 缺少 gold_answer/case_answer/answer/expected_answer"
        )


def run_host_candidate_tests(
    *,
    workspace: Path,
    output_path: Path,
    timeout_seconds: int,
    docker_image: str,
    trusted_tests_source: Path,
) -> dict[str, Any]:
    """Run candidate tests in a networkless, read-only Docker sandbox."""

    git = shutil.which("git")
    docker = shutil.which("docker")
    result: dict[str, Any] = {
        "passed": False,
        "command": [],
        "returncode": None,
        "timed_out": False,
        "setup_errors": [],
        "output": "",
    }
    if not git or not docker:
        result["setup_errors"] = [
            name
            for name, executable in (("git", git), ("docker", docker))
            if not executable
        ]
        write_json(output_path, result)
        return result

    # The modifier never sees these host-trusted test fixtures.  They are added
    # only after A/B and regression workers have exited.
    shutil.rmtree(workspace / "docker", ignore_errors=True)
    shutil.copytree(REPO_ROOT / "deploy" / "caseagent", workspace / "docker")
    shutil.rmtree(workspace / "config", ignore_errors=True)
    trusted_config = workspace / "config" / "failure_mechanisms.yaml"
    trusted_config.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(REPO_ROOT / "config" / "failure_mechanisms.yaml", trusted_config)
    (workspace / "runtime").mkdir(parents=True, exist_ok=True)
    shutil.rmtree(workspace / ".baseline_tests", ignore_errors=True)
    shutil.copytree(trusted_tests_source, workspace / ".baseline_tests")

    # Docker workspaces deliberately exclude .git.  Commit only skills so the
    # baseline-workspace tests can archive them without exposing live history.
    shutil.rmtree(workspace / ".git", ignore_errors=True)
    setup_commands = (
        [git, "init", "-q"],
        [git, "add", "--", "skills"],
        [
            git,
            "-c",
            "user.name=case-efficiency-loop",
            "-c",
            "user.email=case-efficiency-loop@localhost",
            "commit",
            "--allow-empty",
            "-q",
            "-m",
            "candidate test snapshot",
        ],
    )
    for command in setup_commands:
        setup = subprocess.run(
            command,
            cwd=workspace,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            check=False,
            timeout=60,
        )
        if setup.returncode != 0:
            result["setup_errors"] = [
                f"{' '.join(command[1:])}: {setup.stdout[-4000:]}"
            ]
            write_json(output_path, result)
            return result

    container_name = "case-efficiency-tests-" + hashlib.sha256(
        str(output_path.resolve()).encode("utf-8")
    ).hexdigest()[:12]
    subprocess.run(
        [docker, "rm", "-f", container_name],
        text=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
        timeout=30,
    )
    command = [
        docker,
        "run",
        "--rm",
        "--name",
        container_name,
        "--network",
        "none",
        "--read-only",
        "--pids-limit",
        "256",
        "--memory",
        "2g",
        "--cpus",
        "2",
        "--tmpfs",
        "/tmp:rw,nosuid,size=1g",
        "--tmpfs",
        "/workspace/repo/runtime:rw,nosuid,size=256m",
        "-e",
        "HOME=/tmp/home",
        "-e",
        "PYTHONDONTWRITEBYTECODE=1",
        "-v",
        f"{workspace.resolve()}:/workspace/repo:ro",
        "--workdir",
        "/workspace/repo",
        docker_image,
        "sh",
        "-lc",
        (
            "python -m pytest -q -p no:cacheprovider .baseline_tests "
            "&& python -m pytest -q -p no:cacheprovider tests"
        ),
    ]
    result["command"] = command[1:]
    try:
        completed = subprocess.run(
            command,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            check=False,
            timeout=max(60, timeout_seconds),
        )
        result["returncode"] = completed.returncode
        result["output"] = completed.stdout[-50_000:]
        result["passed"] = completed.returncode == 0
    except subprocess.TimeoutExpired as exc:
        captured = exc.stdout or ""
        if isinstance(captured, bytes):
            captured = captured.decode("utf-8", errors="replace")
        result["timed_out"] = True
        result["output"] = str(captured)[-50_000:]
        subprocess.run(
            [docker, "rm", "-f", container_name],
            text=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
            timeout=30,
        )
    result["evaluation_state_id_after"] = evaluation_state_id(workspace)
    write_json(output_path, result)
    return result


def rubric_threshold(
    scoring_rubric: dict[str, Any] | None,
    fallback: float = DEFAULT_CORRECTNESS_SCORE_THRESHOLD,
) -> float:
    value = parse_float((scoring_rubric or {}).get("pass_threshold"))
    return value if value is not None else fallback


def evaluator_quality_vote(evaluation_payload: dict[str, Any]) -> bool:
    """Separate answer correctness from the evaluator's efficiency verdict."""

    if evaluation_payload.get("status") == "pass":
        return True
    path_efficiency = evaluation_payload.get("path_efficiency")
    return (
        evaluation_payload.get("status") == "needs_improvement"
        and evaluation_payload.get("gap_type") == "path_efficiency"
        and isinstance(path_efficiency, dict)
        and path_efficiency.get("status")
        in {"wasteful_but_acceptable", "wasteful_should_optimize"}
    )


def correctness_decision(
    *,
    case: BenchmarkCase,
    cycle: AnswerEvaluationCycle,
    judge_run: CodexRun | None,
    judge_payload: dict[str, Any],
    scoring_rubric: dict[str, Any] | None,
    repeat_index: int,
    score_threshold: float | None = None,
    allow_pending: bool = False,
) -> dict[str, Any]:
    """Certify a correct trajectory with two independent semantic votes.

    The gold-aware evaluator is one vote.  The fresh correctness judge is the
    second.  The host also applies mechanical metadata, trajectory-support and
    timing checks.  Any missing signal fails closed.
    """

    threshold = (
        score_threshold
        if score_threshold is not None
        else rubric_threshold(scoring_rubric)
    )
    answer_payload = cycle.answer_payload
    evaluation_payload = cycle.evaluation_payload
    turn_quality = build_turn_quality_audit(
        answer_payload=answer_payload,
        evaluation_payload=evaluation_payload,
        answer_trace_summary=cycle.answer_trace_summary,
    )
    evaluator_score = extract_score_from_evaluation(evaluation_payload)
    judge_score = parse_float(judge_payload.get("score"))
    answer_status = str(answer_payload.get("status") or "")
    blockers: list[str] = []

    checks = {
        "answer_worker_succeeded": cycle.answer_run.returncode == 0,
        "evaluation_worker_succeeded": (
            cycle.evaluation_run is not None
            and cycle.evaluation_run.returncode == 0
        ),
        "judge_worker_succeeded": judge_run is not None and judge_run.returncode == 0,
        "answer_metadata_valid": answer_payload.get("case_id") == case.case_id,
        "evaluation_metadata_valid": evaluation_payload.get("case_id") == case.case_id,
        "judge_metadata_valid": (
            judge_payload.get("case_id") == case.case_id
            and judge_payload.get("variant") == "baseline"
            and judge_payload.get("repeat_index") == repeat_index
        ),
        "evaluator_quality_vote": evaluator_quality_vote(evaluation_payload),
        "evaluator_score_at_floor": (
            evaluator_score is not None and evaluator_score >= threshold
        ),
        "judge_quality_vote": judge_payload.get("status") == "pass",
        "judge_score_at_floor": judge_score is not None and judge_score >= threshold,
        "judge_evidence_sufficient": (
            judge_payload.get("evidence_coverage_sufficient") is True
        ),
        "judge_confirmed_boundary_correct": (
            judge_payload.get("confirmed_correct") is True
        ),
        "judge_has_no_unsupported_claims": not string_list(
            judge_payload.get("unsupported_claims")
        ),
        "turns_supported": turn_quality["unsupported_turn_count"] == 0,
        "local_contract_satisfied": (
            not string_list(cycle.local_eval.get("missing_terms"))
            and not string_list(cycle.local_eval.get("missing_files"))
        ),
        "answer_status_eligible": (
            answer_status == "confirmed"
            or allow_pending
            and answer_status == "pending"
        ),
        "trajectory_available": bool(trajectory_turns(answer_payload)),
        "elapsed_available": (
            cycle.answer_run.elapsed_seconds is not None
            and cycle.answer_run.elapsed_seconds > 0
        ),
    }
    for name, passed in checks.items():
        if not passed:
            blockers.append(name)

    certified = not blockers
    return {
        "case_id": case.case_id,
        "repeat_index": repeat_index,
        "status": "certified_correct" if certified else "rejected",
        "certified_correct": certified,
        "answer_status": answer_status,
        "evaluator_status": evaluation_payload.get("status", ""),
        "evaluator_gap_type": evaluation_payload.get("gap_type", ""),
        "evaluator_score": evaluator_score,
        "judge_score": judge_score,
        "score_threshold": threshold,
        "checks": checks,
        "blockers": blockers,
        "turn_quality_audit": turn_quality,
    }


def trace_profile(trace_summary: dict[str, Any]) -> dict[str, Any]:
    """Keep aggregate observable signals; omit raw commands and object values."""

    return {
        "command_count": int(trace_summary.get("command_count") or 0),
        "command_kinds": trace_summary.get("command_kinds", {}),
        "readonly_query_count": int(trace_summary.get("readonly_query_count") or 0),
        "failed_command_count": int(trace_summary.get("failed_command_count") or 0),
        "long_output_command_count": int(
            trace_summary.get("long_output_command_count") or 0
        ),
        "repeated_command_count": int(trace_summary.get("repeated_command_count") or 0),
        "waste_indicators": string_list(trace_summary.get("waste_indicators")),
    }


def efficiency_sample(
    *,
    case: BenchmarkCase,
    repeat_index: int,
    cycle: AnswerEvaluationCycle,
    decision: dict[str, Any],
    judge_run: CodexRun,
) -> dict[str, Any]:
    evaluation_payload = cycle.evaluation_payload
    return {
        "case_id": case.case_id,
        "repeat_index": repeat_index,
        "correctness": decision,
        "answer_status": cycle.answer_payload.get("status", ""),
        "evaluation_status": evaluation_payload.get("status", ""),
        "evaluation_score": extract_score_from_evaluation(evaluation_payload),
        "path_efficiency": evaluation_payload.get("path_efficiency", {}),
        "trajectory_turns": trajectory_turns(cycle.answer_payload),
        "turn_gains": normalized_turn_gains(evaluation_payload),
        "turn_gain_metrics": effective_turn_gain_metrics(evaluation_payload),
        "actual_thinking_path": evaluation_payload.get("actual_thinking_path", []),
        "ideal_thinking_path": evaluation_payload.get("ideal_thinking_path", []),
        "transferable_experience": evaluation_payload.get(
            "transferable_experience", []
        ),
        "case_specific_do_not_learn": string_list(
            evaluation_payload.get("case_specific_do_not_learn")
        ),
        "efficiency": answer_efficiency_metrics(cycle),
        "trace_profile": trace_profile(cycle.answer_trace_summary),
        "artifact_paths": {
            "answer": cycle.answer_run.final_path,
            "evaluation": (
                cycle.evaluation_run.final_path if cycle.evaluation_run else ""
            ),
            "judge": judge_run.final_path,
        },
    }


def case_has_efficiency_signal(card: dict[str, Any]) -> bool:
    for sample in card.get("samples", []):
        if not isinstance(sample, dict):
            continue
        path_efficiency = sample.get("path_efficiency", {})
        if isinstance(path_efficiency, dict) and (
            path_efficiency.get("should_optimize_for_efficiency") is True
            or path_efficiency.get("status")
            in {"wasteful_but_acceptable", "wasteful_should_optimize"}
        ):
            return True
        if any(
            gain.get("gain_label") in {"wasted_gain", "negative_gain"}
            for gain in sample.get("turn_gains", [])
            if isinstance(gain, dict)
        ):
            return True
        profile = sample.get("trace_profile", {})
        if (
            string_list(profile.get("waste_indicators"))
            or int(profile.get("failed_command_count") or 0) > 0
            or int(profile.get("repeated_command_count") or 0) > 0
            or int(profile.get("long_output_command_count") or 0) > 0
        ):
            return True
    return False


def normalized_case_signature(case: BenchmarkCase) -> str:
    """Group prompt variants that differ mainly by dates or object identifiers."""

    text = case.case_prompt.casefold()
    text = re.sub(r"\b20\d{2}[-/.年]\d{1,2}[-/.月]\d{1,2}日?\b", "<date>", text)
    text = re.sub(
        r"(?<![a-z0-9_])(?=[a-z0-9_-]*\d)[a-z0-9_-]{4,}(?![a-z0-9_])",
        "<id>",
        text,
    )
    text = re.sub(r"\d+(?:\.\d+)?", "<num>", text)
    text = re.sub(r"\s+", " ", text)
    text = re.sub(r"[，。！？；：、,.!?;:]+", " ", text)
    return text.strip()


def load_explicit_case_families(path: Path) -> dict[str, str]:
    family_columns = (
        "case_family",
        "family_id",
        "prompt_family",
        "route_signature",
        "module",
    )
    result: dict[str, str] = {}
    try:
        with path.open("r", encoding="utf-8-sig", newline="") as handle:
            for row in csv.DictReader(handle):
                case_id = str(row.get("case_id") or row.get("id") or "").strip()
                family = next(
                    (
                        str(row.get(column) or "").strip()
                        for column in family_columns
                        if str(row.get(column) or "").strip()
                    ),
                    "",
                )
                if case_id and family:
                    result[case_id] = family
    except (OSError, csv.Error):
        return {}
    return result


def split_records_for_holdout(
    records: list[CaseRecord],
    *,
    holdout_ratio: float,
    seed: str,
    explicit_families: dict[str, str] | None = None,
    similarity_threshold: float = DEFAULT_FAMILY_SIMILARITY_THRESHOLD,
) -> dict[str, Any]:
    if not 0 < holdout_ratio < 1:
        raise ValueError("holdout_ratio must be between 0 and 1")
    if not 0 < similarity_threshold <= 1:
        raise ValueError("similarity_threshold must be between 0 and 1")
    explicit_families = explicit_families or {}
    normalized = [normalized_case_signature(record.case) for record in records]
    parent = list(range(len(records)))

    def find(index: int) -> int:
        while parent[index] != index:
            parent[index] = parent[parent[index]]
            index = parent[index]
        return index

    def union(left: int, right: int) -> None:
        left_root = find(left)
        right_root = find(right)
        if left_root != right_root:
            parent[right_root] = left_root

    for left in range(len(records)):
        for right in range(left + 1, len(records)):
            left_family = explicit_families.get(records[left].case.case_id, "")
            right_family = explicit_families.get(records[right].case.case_id, "")
            explicit_match = bool(left_family and left_family == right_family)
            similarity = difflib.SequenceMatcher(
                None,
                normalized[left],
                normalized[right],
                autojunk=False,
            ).ratio()
            if explicit_match or similarity >= similarity_threshold:
                union(left, right)

    grouped_indexes: dict[int, list[int]] = {}
    for index in range(len(records)):
        grouped_indexes.setdefault(find(index), []).append(index)
    groups: dict[str, list[CaseRecord]] = {}
    family_key_by_case: dict[str, str] = {}
    for indexes in grouped_indexes.values():
        family_material = "\n".join(
            sorted(
                {
                    explicit_families.get(records[index].case.case_id, "")
                    or normalized[index]
                    for index in indexes
                }
            )
        )
        family_key = hashlib.sha256(family_material.encode("utf-8")).hexdigest()[:16]
        groups[family_key] = [records[index] for index in indexes]
        for index in indexes:
            family_key_by_case[records[index].case.case_id] = family_key

    target = max(1, math.ceil(len(records) * holdout_ratio)) if records else 0
    ranked_groups = sorted(
        groups.items(),
        key=lambda item: hashlib.sha256(
            f"{seed}:{item[0]}".encode("utf-8")
        ).hexdigest(),
    )
    holdout_ids: set[str] = set()
    if len(ranked_groups) > 1:
        for _, group in ranked_groups:
            group_ids = {record.case.case_id for record in group}
            if len(holdout_ids) + len(group_ids) >= len(records):
                continue
            if len(holdout_ids) >= target:
                break
            holdout_ids.update(group_ids)

    assignments = {
        record.case.case_id: (
            "holdout_sealed" if record.case.case_id in holdout_ids else "learning_visible"
        )
        for record in records
    }
    cross_partition_near_duplicates: list[dict[str, Any]] = []
    for left in range(len(records)):
        for right in range(left + 1, len(records)):
            left_id = records[left].case.case_id
            right_id = records[right].case.case_id
            if assignments[left_id] == assignments[right_id]:
                continue
            similarity = difflib.SequenceMatcher(
                None,
                normalized[left],
                normalized[right],
                autojunk=False,
            ).ratio()
            if similarity >= similarity_threshold:
                cross_partition_near_duplicates.append(
                    {
                        "left_case_id": left_id,
                        "right_case_id": right_id,
                        "similarity": round(similarity, 4),
                    }
                )
    cross_partition_near_duplicates.sort(
        key=lambda item: item["similarity"], reverse=True
    )
    return {
        "seed": seed,
        "holdout_ratio": holdout_ratio,
        "family_similarity_threshold": similarity_threshold,
        "explicit_family_count": len(explicit_families),
        "target_holdout_count": target,
        "learning_case_ids": sorted(
            case_id for case_id, part in assignments.items() if part == "learning_visible"
        ),
        "holdout_case_ids": sorted(holdout_ids),
        "assignments": assignments,
        "case_family_signatures": family_key_by_case,
        "family_groups": {
            family_key: sorted(record.case.case_id for record in group)
            for family_key, group in groups.items()
        },
        "cross_partition_near_duplicates": cross_partition_near_duplicates,
    }


def build_efficiency_dossier(cards: list[dict[str, Any]]) -> dict[str, Any]:
    cases: list[dict[str, Any]] = []
    for card in cards:
        samples = []
        for sample in card.get("samples", []):
            if not isinstance(sample, dict):
                continue
            samples.append(
                {
                    key: sample.get(key)
                    for key in (
                        "repeat_index",
                        "answer_status",
                        "evaluation_status",
                        "evaluation_score",
                        "path_efficiency",
                        "trajectory_turns",
                        "turn_gains",
                        "turn_gain_metrics",
                        "actual_thinking_path",
                        "ideal_thinking_path",
                        "transferable_experience",
                        "case_specific_do_not_learn",
                        "efficiency",
                        "trace_profile",
                    )
                }
            )
        cases.append(
            {
                "case_id": card.get("case_id"),
                "tags": card.get("tags", []),
                "route_signature": card.get("route_signature", ""),
                "certified_repeat_count": card.get("certified_repeat_count", 0),
                "has_efficiency_signal": card.get("has_efficiency_signal", False),
                "samples": samples,
            }
        )
    return {
        "dossier_version": 1,
        "learning_case_count": len(cases),
        "efficiency_signal_case_count": sum(
            1 for case in cases if case["has_efficiency_signal"]
        ),
        "case_ids": [str(case["case_id"]) for case in cases],
        "privacy_contract": {
            "contains_gold_answers": False,
            "contains_case_prompts": False,
            "contains_holdout_cases": False,
            "contains_hidden_chain_of_thought": False,
            "observable_trajectory_only": True,
        },
        "cases": cases,
    }


def efficiency_plan_prompt(
    *,
    dossier: dict[str, Any],
    minimum_support: int,
    minimum_route_signatures: int,
    maximum_points: int,
) -> str:
    return f"""
你是 caseagent 正确轨迹提速分析 worker。你只能分析可观察的调查轨迹，不能声称读取了模型隐藏思维链。

目标：
- 输入中的每个 case 已经过 gold-aware evaluator 和独立 correctness judge 双门禁，多次 replay 均答对。
- 从这些正确轨迹中找出跨 case 重复的绕路机制，提出在保留正确性证据槽的前提下可执行的最小提速规则。
- 最多输出 {maximum_points} 个优化点；每个优化点必须至少由 {minimum_support} 个不同 case、{minimum_route_signatures} 个不同脱敏 prompt 家族支撑。
- 按绕路机制聚合，不按业务答案、表名、门店、物料、日期或 case_id 句式聚合。

优先检查：
- 明确异常表后仍先做全仓搜索；对象值闭合前大段读代码。
- 查询失败后重复同类查询，未先查 schema 或切换对象键。
- 同一文件/schema 重复读取；为小证据缺口读取过大输出。
- 反证已出现但假设切换太晚；证据已经闭合仍继续追溯。
- review/draft/output 重复执行但没有新增证据。

每条 proposed_rule 必须写成：触发前提 -> 更短动作或顺序 -> 必须保留的正确性不变量 -> 安全停止条件 -> 失败回退。
正确性不变量至少覆盖与该机制相关的对象值、首次异常层、代码机制、假设一致性和 review gate；不能通过跳过必要查数或把 confirmed 降成无意义 pending 来提速。
supporting_turn_refs 必须引用 dossier 中真实存在的 case_id、repeat_index 和 turn_id，并说明可观察 waste signal；不得把不同 replay 的同号 turn 混为一条证据。
target_files 只能选择本仓库 case-attribution skill、start references 或相应测试；不要建议修改 knowledge/、config/、benchmark 答案或 engine。
低置信、case 专属、相互冲突或只有单次 wall-clock 波动而没有轨迹证据的建议不得选中。
本阶段只分析并输出计划，不修改文件。holdout 未提供，也不得猜测其内容。
输出必须符合 JSON Schema。

correct_trajectory_dossier:
{json.dumps(dossier, ensure_ascii=False, indent=2)}
""".strip()


def _dossier_turn_evidence(
    dossier: dict[str, Any],
) -> dict[tuple[str, int], dict[str, Any]]:
    result: dict[tuple[str, int], dict[str, Any]] = {}
    for case in dossier.get("cases", []):
        if not isinstance(case, dict):
            continue
        case_id = str(case.get("case_id") or "")
        for sample in case.get("samples", []):
            if not isinstance(sample, dict):
                continue
            repeat_index = sample.get("repeat_index")
            if not isinstance(repeat_index, int):
                continue
            turns: set[int] = set()
            for turn in sample.get("trajectory_turns", []):
                if isinstance(turn, dict) and isinstance(turn.get("turn_id"), int):
                    turns.add(turn["turn_id"])
            waste_turns = {
                int(gain["turn_id"])
                for gain in sample.get("turn_gains", [])
                if isinstance(gain, dict)
                and isinstance(gain.get("turn_id"), int)
                and gain.get("gain_label") in {"wasted_gain", "negative_gain"}
            }
            profile = sample.get("trace_profile", {})
            trace_waste = bool(
                isinstance(profile, dict)
                and (
                    string_list(profile.get("waste_indicators"))
                    or int(profile.get("failed_command_count") or 0) > 0
                    or int(profile.get("repeated_command_count") or 0) > 0
                    or int(profile.get("long_output_command_count") or 0) > 0
                )
            )
            result[(case_id, repeat_index)] = {
                "turn_ids": turns,
                "waste_turn_ids": waste_turns,
                "trace_waste": trace_waste,
            }
    return result


def validate_efficiency_plan(
    plan: dict[str, Any],
    *,
    dossier: dict[str, Any],
    minimum_support: int,
    minimum_route_signatures: int = DEFAULT_MIN_ROUTE_SIGNATURES,
) -> dict[str, Any]:
    turn_evidence = _dossier_turn_evidence(dossier)
    known_cases = {case_id for case_id, _ in turn_evidence}
    route_signature_by_case = {
        str(case.get("case_id") or ""): str(case.get("route_signature") or "")
        for case in dossier.get("cases", [])
        if isinstance(case, dict)
    }
    eligible: list[dict[str, Any]] = []
    rejected: list[dict[str, Any]] = []
    seen_keys: set[str] = set()

    for index, raw_point in enumerate(plan.get("optimization_points", [])):
        if not isinstance(raw_point, dict):
            rejected.append({"index": index, "reasons": ["point_not_object"]})
            continue
        point = dict(raw_point)
        key = str(point.get("optimization_key") or "").strip()
        support = list(
            dict.fromkeys(
                str(case_id).strip()
                for case_id in point.get("supporting_case_ids", [])
                if str(case_id).strip()
            )
        )
        reasons: list[str] = []
        if not key:
            reasons.append("missing_optimization_key")
        elif key in seen_keys:
            reasons.append("duplicate_optimization_key")
        seen_keys.add(key)
        unknown_support = sorted(set(support) - known_cases)
        if unknown_support:
            reasons.append("unknown_supporting_cases:" + ",".join(unknown_support))
        if len(set(support) & known_cases) < minimum_support:
            reasons.append("insufficient_distinct_case_support")
        support_signatures = {
            route_signature_by_case.get(case_id, "")
            for case_id in support
            if case_id in known_cases and route_signature_by_case.get(case_id, "")
        }
        if len(support_signatures) < minimum_route_signatures:
            reasons.append("insufficient_route_signature_support")
        refs_by_case: dict[str, int] = {}
        for ref in point.get("supporting_turn_refs", []):
            if not isinstance(ref, dict):
                continue
            case_id = str(ref.get("case_id") or "")
            repeat_index = ref.get("repeat_index")
            turn_ids = [
                value for value in ref.get("turn_ids", []) if isinstance(value, int)
            ]
            evidence = turn_evidence.get((case_id, repeat_index))
            if evidence is None:
                continue
            if not turn_ids or any(
                turn_id not in evidence["turn_ids"] for turn_id in turn_ids
            ):
                continue
            if not str(ref.get("waste_signal") or "").strip():
                continue
            if not (
                set(turn_ids) & evidence["waste_turn_ids"]
                or evidence["trace_waste"]
            ):
                continue
            refs_by_case[case_id] = refs_by_case.get(case_id, 0) + 1
        missing_refs = sorted(set(support) - set(refs_by_case))
        if missing_refs:
            reasons.append("missing_valid_turn_refs:" + ",".join(missing_refs))
        target_files = [
            str(path).strip()
            for path in point.get("target_files", [])
            if str(path).strip()
        ]
        if not target_files or any(
            not is_allowed_improvement_path(path) for path in target_files
        ):
            reasons.append("target_files_outside_allowlist")
        if not any(
            path.startswith(("skills/case-attribution/", "src/caseagent/attribution/"))
            for path in target_files
        ):
            reasons.append("missing_behavior_policy_target")
        if point.get("confidence") not in {"medium", "high"}:
            reasons.append("confidence_too_low")
        for required_text in (
            "proposed_rule",
            "safe_stop_condition",
            "fallback_condition",
            "anti_overfit_guard",
        ):
            if not str(point.get(required_text) or "").strip():
                reasons.append(f"missing_{required_text}")
        if not string_list(point.get("correctness_invariants")):
            reasons.append("missing_correctness_invariants")

        if reasons:
            rejected.append({"optimization_key": key, "reasons": reasons})
        else:
            point["supporting_case_ids"] = support
            point["target_files"] = target_files
            point["host_support_count"] = len(support)
            point["host_route_signature_count"] = len(support_signatures)
            eligible.append(point)

    confidence_rank = {"high": 0, "medium": 1}
    eligible.sort(
        key=lambda point: (
            confidence_rank.get(str(point.get("confidence")), 2),
            -int(point.get("host_support_count") or 0),
            str(point.get("optimization_key") or ""),
        )
    )
    requested_key = str(plan.get("selected_optimization_key") or "")
    selected = next(
        (
            point
            for point in eligible
            if point.get("optimization_key") == requested_key
        ),
        eligible[0] if eligible else None,
    )
    analyzed_cases = {
        str(value) for value in plan.get("analyzed_case_ids", [])
    }
    analyzed_case_ids_valid = analyzed_cases == known_cases
    ready = (
        plan.get("status") == "ready"
        and selected is not None
        and analyzed_case_ids_valid
    )
    return {
        "ready": ready,
        "raw_status": plan.get("status", ""),
        "analyzed_case_ids_valid": analyzed_case_ids_valid,
        "eligible_points": eligible,
        "rejected_points": rejected,
        "selected_point": selected,
        "selection_reason": plan.get("selection_reason", ""),
    }


def apply_planner_run_gate(
    validated_plan: dict[str, Any],
    planner_run: CodexRun,
) -> dict[str, Any]:
    result = dict(validated_plan)
    result["planner_run"] = asdict(planner_run)
    result["planner_succeeded"] = planner_run.returncode == 0
    if planner_run.returncode != 0:
        result["ready"] = False
    return result


def efficiency_improvement_prompt(
    *,
    selected_point: dict[str, Any],
    dossier: dict[str, Any],
    apply_changes: bool,
) -> str:
    mode = "允许在候选 workspace 做最小修改" if apply_changes else "只输出计划，不修改文件"
    supporting_ids = set(string_list(selected_point.get("supporting_case_ids")))
    supporting_cases = [
        case
        for case in dossier.get("cases", [])
        if isinstance(case, dict) and str(case.get("case_id")) in supporting_ids
    ]
    visible_payload = {
        "selected_optimization": selected_point,
        "supporting_correct_trajectories": supporting_cases,
        "privacy_contract": dossier.get("privacy_contract", {}),
    }
    return f"""
你是 caseagent 正确轨迹提速 intervention worker。

目标：
- 本轮只实现 selected_optimization 这一条跨 case 共性规则，一次只改一个机制，便于归因 A/B 效果。
- {mode}。
- 优先删除、合并、重排或条件化已有步骤；不要简单追加一大段“要更快”的泛化文字。
- 必须保留 correctness_invariants、safe_stop_condition 和 fallback_condition。不能跳过必要对象值、首次异常层、代码机制、假设一致性或 final review gate，也不能靠把 confirmed 降成无意义 pending 通过。
- 只允许修改 case-attribution skills、start references 和最小相关测试。禁止修改 engine、schemas、subject、config、cases、runtime。
- 不要把 case_id、对象值、表名组合、门店、物料、日期、标准答案句式或 case_specific_do_not_learn 写入规则或测试。
- 修改前先核对支持轨迹是否真能由同一个触发前提解释；如果冲突或证据不足，status=no_change、deposit_target=none。
- changed_files 只写实际修改文件；gap_type=path_efficiency；cluster_key 和 intervention_id 使用 optimization_key；representative_cases 使用 supporting_case_ids。
- expected_metric_changes 至少包含 answer elapsed_seconds 和一项可观察路径指标。
- 修改后运行最小相关测试。最终输出必须符合 JSON Schema。

efficiency_intervention_dossier:
{json.dumps(visible_payload, ensure_ascii=False, indent=2)}
""".strip()


def _waste_turn_count(sample: dict[str, Any]) -> int:
    return sum(
        1
        for gain in sample.get("turn_gains", [])
        if isinstance(gain, dict)
        and gain.get("gain_label") in {"wasted_gain", "negative_gain"}
    )


def structural_efficiency_comparison(effect_payload: dict[str, Any]) -> dict[str, Any]:
    baseline_samples = [
        sample
        for sample in effect_payload.get("baseline_samples", [])
        if isinstance(sample, dict) and sample.get("case_role") == "representative"
    ]
    candidate_samples = [
        sample
        for sample in effect_payload.get("candidate_samples", [])
        if isinstance(sample, dict) and sample.get("case_role") == "representative"
    ]

    def median_metric(samples: list[dict[str, Any]], metric: str) -> float | None:
        values: list[float] = []
        for sample in samples:
            if metric == "waste_turn_count":
                value: Any = _waste_turn_count(sample)
            elif metric == "trajectory_turn_count":
                value = len(sample.get("trajectory_turns", []))
            else:
                value = sample.get("efficiency", {}).get(metric)
            parsed = parse_float(value)
            if parsed is not None:
                values.append(parsed)
        return statistics.median(values) if values else None

    metrics = (
        "waste_turn_count",
        "trajectory_turn_count",
        "command_count",
        "failed_command_count",
        "repeated_command_count",
        "long_output_command_count",
        "readonly_query_count",
        "reasoning_tokens",
    )
    signals: dict[str, dict[str, Any]] = {}
    for metric in metrics:
        before = median_metric(baseline_samples, metric)
        after = median_metric(candidate_samples, metric)
        signals[metric] = {
            "baseline_median": before,
            "candidate_median": after,
            "improved": before is not None and after is not None and after < before,
        }
    improved_metrics = [
        metric for metric, values in signals.items() if values["improved"]
    ]
    return {
        "passed": bool(baseline_samples and candidate_samples and improved_metrics),
        "improved_metrics": improved_metrics,
        "metrics": signals,
    }


def _ab_evaluation_payload(sample: dict[str, Any]) -> dict[str, Any]:
    embedded = sample.get("evaluation_payload")
    if isinstance(embedded, dict):
        return embedded
    path_value = sample.get("artifact_paths", {}).get("evaluation")
    if not str(path_value or "").strip():
        return {}
    try:
        payload = json.loads(Path(str(path_value)).read_text("utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return payload if isinstance(payload, dict) else {}


def _ab_answer_payload(sample: dict[str, Any]) -> dict[str, Any]:
    embedded = sample.get("answer_payload")
    if isinstance(embedded, dict):
        return embedded
    path_value = sample.get("artifact_paths", {}).get("answer")
    if not str(path_value or "").strip():
        return {}
    try:
        payload = json.loads(Path(str(path_value)).read_text("utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return payload if isinstance(payload, dict) else {}


def certify_ab_sample(
    sample: dict[str, Any],
    *,
    score_threshold: float,
) -> dict[str, Any]:
    """Re-run the new loop's dual-vote contract over a persisted A/B sample."""

    case_id = str(sample.get("case_id") or "")
    variant = str(sample.get("variant") or "")
    repeat_index = sample.get("repeat_index")
    answer_payload = _ab_answer_payload(sample)
    evaluation_payload = _ab_evaluation_payload(sample)
    judge_payload = (
        sample.get("judge_payload")
        if isinstance(sample.get("judge_payload"), dict)
        else {}
    )
    host_turn_quality = build_turn_quality_audit(
        answer_payload=answer_payload,
        evaluation_payload=evaluation_payload,
        answer_trace_summary=(
            sample.get("answer_trace_summary")
            if isinstance(sample.get("answer_trace_summary"), dict)
            else {}
        ),
    )
    evaluator_score = extract_score_from_evaluation(evaluation_payload)
    judge_score = parse_float(judge_payload.get("score"))
    checks = {
        "answer_succeeded": sample.get("answer_succeeded") is True,
        "evaluation_succeeded": sample.get("evaluation_succeeded") is True,
        "judge_succeeded": sample.get("judge_succeeded") is True,
        "answer_metadata_valid": answer_payload.get("case_id") == case_id,
        "answer_remains_confirmed": (
            answer_payload.get("status") == "confirmed"
            and sample.get("answer_status") == "confirmed"
        ),
        "trajectory_available": bool(trajectory_turns(answer_payload)),
        "evaluation_metadata_valid": evaluation_payload.get("case_id") == case_id,
        "evaluator_quality_vote": evaluator_quality_vote(evaluation_payload),
        "evaluator_score_at_floor": (
            evaluator_score is not None and evaluator_score >= score_threshold
        ),
        "judge_metadata_valid": (
            judge_payload.get("case_id") == case_id
            and judge_payload.get("variant") == variant
            and judge_payload.get("repeat_index") == repeat_index
        ),
        "judge_quality_vote": judge_payload.get("status") == "pass",
        "judge_score_at_floor": (
            judge_score is not None and judge_score >= score_threshold
        ),
        "confirmed_boundary_correct": (
            judge_payload.get("confirmed_correct") is True
        ),
        "judge_evidence_sufficient": (
            judge_payload.get("evidence_coverage_sufficient") is True
        ),
        "judge_has_no_unsupported_claims": not string_list(
            judge_payload.get("unsupported_claims")
        ),
        "host_turns_supported": host_turn_quality["unsupported_turn_count"] == 0,
        "no_unsupported_positive_turns": not sample.get(
            "unsupported_positive_gain_turns", []
        ),
    }
    blockers = [name for name, passed in checks.items() if not passed]
    return {
        "case_id": case_id,
        "variant": variant,
        "repeat_index": repeat_index,
        "certified_correct": not blockers,
        "evaluator_score": evaluator_score,
        "judge_score": judge_score,
        "checks": checks,
        "blockers": blockers,
        "host_turn_quality": host_turn_quality,
    }


def dual_vote_ab_comparison(
    effect_payload: dict[str, Any],
    *,
    score_threshold: float,
) -> dict[str, Any]:
    baseline_decisions = [
        certify_ab_sample(sample, score_threshold=score_threshold)
        for sample in effect_payload.get("baseline_samples", [])
        if isinstance(sample, dict)
    ]
    candidate_decisions = [
        certify_ab_sample(sample, score_threshold=score_threshold)
        for sample in effect_payload.get("candidate_samples", [])
        if isinstance(sample, dict)
    ]
    baseline_by_pair = {
        (item["case_id"], item["repeat_index"]): item
        for item in baseline_decisions
    }
    candidate_by_pair = {
        (item["case_id"], item["repeat_index"]): item
        for item in candidate_decisions
    }
    pairs_match = bool(baseline_by_pair) and set(baseline_by_pair) == set(
        candidate_by_pair
    )
    evaluator_scores_not_down = pairs_match and all(
        baseline_by_pair[key]["evaluator_score"] is not None
        and candidate_by_pair[key]["evaluator_score"] is not None
        and candidate_by_pair[key]["evaluator_score"]
        >= baseline_by_pair[key]["evaluator_score"]
        for key in baseline_by_pair
    )
    checks = {
        "paired_samples_match": pairs_match,
        "all_baseline_samples_certified": bool(baseline_decisions)
        and all(item["certified_correct"] for item in baseline_decisions),
        "all_candidate_samples_certified": bool(candidate_decisions)
        and all(item["certified_correct"] for item in candidate_decisions),
        "evaluator_scores_not_down": evaluator_scores_not_down,
    }
    return {
        "passed": all(checks.values()),
        "checks": checks,
        "baseline_decisions": baseline_decisions,
        "candidate_decisions": candidate_decisions,
    }


def strict_speed_gate(
    effect_payload: dict[str, Any],
    *,
    minimum_candidate_pass_rate: float = DEFAULT_MIN_CANDIDATE_PASS_RATE,
    score_threshold: float = DEFAULT_CORRECTNESS_SCORE_THRESHOLD,
) -> dict[str, Any]:
    """Require zero quality regression, real elapsed gain and fewer detours."""

    summary = effect_payload.get("summary", {})
    baseline = summary.get("baseline", {})
    candidate = summary.get("candidate", {})
    candidate_score = parse_float(candidate.get("mean_score"))
    baseline_score = parse_float(baseline.get("mean_score"))
    score_not_down = (
        baseline_score is not None
        and candidate_score is not None
        and candidate_score >= baseline_score
    )
    case_scores_not_down = all(
        (
            parse_float(item.get("baseline", {}).get("mean_score")) is not None
            and parse_float(item.get("candidate", {}).get("mean_score")) is not None
            and parse_float(item.get("candidate", {}).get("mean_score"))
            >= parse_float(item.get("baseline", {}).get("mean_score"))
        )
        for item in summary.get("case_checks", [])
        if isinstance(item, dict)
    ) and bool(summary.get("case_checks"))
    structural = structural_efficiency_comparison(effect_payload)
    dual_vote = dual_vote_ab_comparison(
        effect_payload,
        score_threshold=score_threshold,
    )
    checks = {
        "quality_non_inferior": summary.get("quality_non_inferior") is True,
        "base_efficiency_acceptance_path": (
            summary.get("efficiency_acceptance_path") is True
        ),
        "candidate_pass_rate_at_floor": (
            parse_float(candidate.get("pass_rate")) is not None
            and float(candidate["pass_rate"]) >= minimum_candidate_pass_rate
        ),
        "score_not_down_exact": score_not_down and case_scores_not_down,
        "elapsed_improved": summary.get("elapsed_improved") is True,
        "representative_elapsed_improved": (
            summary.get("representative_elapsed_improved") is True
        ),
        "holdout_present": summary.get("holdout_present") is True,
        "holdout_efficiency_not_regressed": (
            summary.get("holdout_efficiency_not_regressed") is True
        ),
        "all_samples_dual_vote_certified": dual_vote["passed"],
        "structural_path_improved": structural["passed"],
    }
    blockers = [name for name, passed in checks.items() if not passed]
    return {
        "passed": not blockers,
        "checks": checks,
        "blockers": blockers,
        "minimum_candidate_pass_rate": minimum_candidate_pass_rate,
        "score_threshold": score_threshold,
        "dual_vote_comparison": dual_vote,
        "structural_comparison": structural,
    }


def _validated_case_artifact(
    reported_path: str | Path,
    *,
    expected_path: Path,
    label: str,
) -> str:
    reported = Path(reported_path)
    if reported.is_symlink() or expected_path.is_symlink():
        raise SystemExit(f"{label} 不允许是符号链接：{reported}")
    if reported.resolve() != expected_path.resolve():
        raise SystemExit(
            f"{label} 不属于预期 case 目录：{reported}（预期 {expected_path}）"
        )
    if not expected_path.is_file():
        raise SystemExit(f"{label} 缺失，拒绝生成正确 case 表格：{expected_path}")
    return str(expected_path.resolve())


def write_correct_cases_table(
    *,
    output_path: Path,
    records: list[CaseRecord],
    cards: list[dict[str, Any]],
    answer_results: dict[str, dict[str, Any]],
    answer_model: str,
    answer_reasoning_effort: str,
) -> None:
    """Persist only A-side output plus mechanical correctness/efficiency fields."""

    fieldnames = (
        "run_id",
        "case_id",
        "row_number",
        "case_prompt",
        "tags_json",
        "partition",
        "caseagent_status",
        "caseagent_answer",
        "caseagent_answer_json",
        "trajectory_turns_json",
        "answer_elapsed_seconds",
        "trajectory_turn_count",
        "command_count",
        "readonly_query_count",
        "failed_command_count",
        "repeated_command_count",
        "evaluator_score",
        "judge_score",
        "certified_correct",
        "has_efficiency_signal",
        "answer_model",
        "answer_reasoning_effort",
        "answer_artifact_path",
        "trajectory_events_path",
    )
    record_by_id = {record.case.case_id: record for record in records}
    rows: list[dict[str, Any]] = []
    for card in cards:
        if card.get("certified_correct") is not True:
            continue
        case_id = str(card["case_id"])
        record = record_by_id[case_id]
        result = answer_results[case_id]
        answer_run: CodexRun = result["answer_run"]
        answer_payload = result["answer_payload"]
        trace_summary = result["answer_trace_summary"]
        case_dir = (
            output_path.parent
            / "baseline"
            / f"{record.row_number:03d}_{safe_id(case_id)}"
        )
        repeat_dir = case_dir / "repeat_01"
        answer_artifact_path = _validated_case_artifact(
            answer_run.final_path,
            expected_path=repeat_dir / "baseline_answer.final.json",
            label=f"case {case_id} answer artifact",
        )
        events_artifact_path = _validated_case_artifact(
            answer_run.events_path,
            expected_path=repeat_dir / "baseline_answer.events.jsonl",
            label=f"case {case_id} trajectory events",
        )
        _validated_case_artifact(
            case_dir / "efficiency_card.json",
            expected_path=case_dir / "efficiency_card.json",
            label=f"case {case_id} efficiency card",
        )
        sample = card.get("samples", [{}])[0]
        correctness = (
            sample.get("correctness", {}) if isinstance(sample, dict) else {}
        )
        rows.append(
            {
                "run_id": output_path.parent.name,
                "case_id": case_id,
                "row_number": record.row_number,
                "case_prompt": record.case.case_prompt,
                "tags_json": json.dumps(
                    list(record.case.tags), ensure_ascii=False, separators=(",", ":")
                ),
                "partition": card.get("partition", ""),
                "caseagent_status": answer_payload.get("status", ""),
                "caseagent_answer": answer_payload.get("answer", ""),
                "caseagent_answer_json": json.dumps(
                    answer_payload, ensure_ascii=False, separators=(",", ":")
                ),
                "trajectory_turns_json": json.dumps(
                    trajectory_turns(answer_payload),
                    ensure_ascii=False,
                    separators=(",", ":"),
                ),
                "answer_elapsed_seconds": answer_run.elapsed_seconds,
                "trajectory_turn_count": len(trajectory_turns(answer_payload)),
                "command_count": int(trace_summary.get("command_count") or 0),
                "readonly_query_count": int(
                    trace_summary.get("readonly_query_count") or 0
                ),
                "failed_command_count": int(
                    trace_summary.get("failed_command_count") or 0
                ),
                "repeated_command_count": int(
                    trace_summary.get("repeated_command_count") or 0
                ),
                "evaluator_score": correctness.get("evaluator_score"),
                "judge_score": correctness.get("judge_score"),
                "certified_correct": True,
                "has_efficiency_signal": card.get("has_efficiency_signal") is True,
                "answer_model": answer_model,
                "answer_reasoning_effort": answer_reasoning_effort,
                "answer_artifact_path": answer_artifact_path,
                "trajectory_events_path": events_artifact_path,
            }
        )

    output_path.parent.mkdir(parents=True, exist_ok=True)
    temporary = output_path.with_name(
        f".{output_path.name}.{os.getpid()}.{time.time_ns()}.tmp"
    )
    try:
        with temporary.open("w", encoding="utf-8", newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(rows)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, output_path)
    finally:
        temporary.unlink(missing_ok=True)


def delete_rejected_case_artifacts(
    *,
    baseline_dir: Path,
    row_number: int,
    case_id: str,
) -> str:
    case_dir = baseline_dir / f"{row_number:03d}_{safe_id(case_id)}"
    if case_dir.is_symlink():
        raise SystemExit(f"拒绝删除符号链接形式的错例目录：{case_dir}")
    if case_dir.resolve().parent != baseline_dir.resolve():
        raise SystemExit(f"错例目录越出本轮 baseline 边界：{case_dir}")
    if not case_dir.is_dir():
        raise SystemExit(f"错例目录不存在，无法确认答复与轨迹已清理：{case_dir}")
    shutil.rmtree(case_dir)
    if case_dir.exists() or case_dir.is_symlink():
        raise SystemExit(f"错例答复与轨迹清理失败：{case_dir}")
    return str(case_dir)


def delete_unverified_batch_artifacts(
    *,
    output_dir: Path,
    baseline_dir: Path,
    phase: str,
) -> None:
    if baseline_dir.is_symlink():
        raise SystemExit(f"拒绝清理符号链接形式的 baseline 目录：{baseline_dir}")
    if baseline_dir.resolve().parent != output_dir.resolve():
        raise SystemExit(f"baseline 目录越出本轮输出边界：{baseline_dir}")
    directory_count = (
        sum(1 for path in baseline_dir.iterdir() if path.is_dir())
        if baseline_dir.is_dir()
        else 0
    )
    if baseline_dir.exists():
        shutil.rmtree(baseline_dir)
    if baseline_dir.exists() or baseline_dir.is_symlink():
        raise SystemExit(f"未认证答复与轨迹清理失败：{baseline_dir}")
    write_json(
        output_dir / "filter_cleanup.json",
        {
            "status": "aborted_unverified_artifacts_deleted",
            "failed_phase": phase,
            "deleted_unverified_case_count": directory_count,
            "retained_correct_case_count": 0,
            "wrong_answer_or_trajectory_content_retained": False,
        },
    )


async def collect_correct_trajectory_cards(
    *,
    records: list[CaseRecord],
    split: dict[str, Any],
    output_dir: Path,
    baseline_repeats: int,
    case_concurrency: int,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    judge_model: str,
    judge_reasoning_effort: str,
    scoring_rubric: dict[str, Any],
    runner_config: RunnerConfig,
    score_threshold: float,
    allow_pending: bool,
) -> list[dict[str, Any]]:
    if baseline_repeats != 1:
        raise ValueError("正确轨迹初筛中每个 case 只能归因一次")
    validate_unique_case_ids(records)
    semaphore = asyncio.Semaphore(min(max(case_concurrency, 1), MAX_CASE_CONCURRENCY))
    baseline_dir = output_dir / "baseline"
    answer_stem = "baseline_answer"

    async def run_answer_once(record: CaseRecord) -> dict[str, Any]:
        async with semaphore:
            case = record.case
            case_dir = baseline_dir / f"{record.row_number:03d}_{safe_id(case.case_id)}"
            repeat_dir = case_dir / "repeat_01"
            repeat_dir.mkdir(parents=True, exist_ok=True)
            write_json(case_dir / "case.json", public_case_payload(case))
            ledger_path, worker_ledger_path, ledger_ref = answer_evidence_ledger_paths(
                case_dir=repeat_dir,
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
                output_dir=repeat_dir,
                stem=answer_stem,
                timeout_seconds=timeout_seconds,
                model=answer_model,
                reasoning_effort=answer_reasoning_effort,
                role="a_answer",
                runner_config=runner_config,
                workspace_read_only=True,
                case_payload=public_case_payload(case),
            )
            answer_payload, host_gate = enforce_host_evidence_gate(
                parse_json_response(answer_run.final_text),
                expected_case_id=case.case_id,
                ledger_path=ledger_path,
            )
            answer_trace_summary = summarize_answer_events(answer_run.events_path)
            answer_valid = (
                answer_run.returncode == 0
                and answer_payload.get("case_id") == case.case_id
            )
            if answer_valid:
                # Gold-dependent local comparison is deliberately deferred until
                # every case has crossed the answer barrier below.
                write_json(
                    repeat_dir / f"{answer_stem}_checkpoint.json",
                    {
                        "checkpoint_version": 1,
                        "case_id": case.case_id,
                        "case_fingerprint": benchmark_case_fingerprint(case, 0),
                        "answer_run": asdict(answer_run),
                        "answer_payload": answer_payload,
                        # Gold-dependent local evaluation remains behind the
                        # all-answer barrier; the host evidence gate itself is
                        # gold-blind and may be persisted immediately.
                        "local_eval": {"host_evidence_gate": host_gate},
                        "answer_trace_summary": answer_trace_summary,
                    },
                )
            return {
                "record": record,
                "case_dir": case_dir,
                "repeat_dir": repeat_dir,
                "answer_run": answer_run,
                "answer_payload": answer_payload,
                "host_evidence_gate": host_gate,
                "answer_trace_summary": answer_trace_summary,
                "answer_valid": answer_valid,
            }

    answer_tasks = [asyncio.create_task(run_answer_once(record)) for record in records]
    try:
        answer_results_list = list(await asyncio.gather(*answer_tasks))
    except BaseException:
        for task in answer_tasks:
            if not task.done():
                task.cancel()
        await asyncio.gather(*answer_tasks, return_exceptions=True)
        delete_unverified_batch_artifacts(
            output_dir=output_dir,
            baseline_dir=baseline_dir,
            phase="answer_wave",
        )
        raise
    answer_results_list.sort(key=lambda item: item["record"].row_number)
    answer_results = {
        item["record"].case.case_id: item for item in answer_results_list
    }
    write_json(
        output_dir / "answer_barrier.json",
        {
            "answer_runs_complete": True,
            "answer_runs_per_case": 1,
            "case_concurrency": min(case_concurrency, MAX_CASE_CONCURRENCY),
            "case_count": len(answer_results_list),
            "valid_answer_count": sum(
                1 for item in answer_results_list if item["answer_valid"]
            ),
            "case_ids": [item["record"].case.case_id for item in answer_results_list],
        },
    )

    async def compare_completed_answer(result: dict[str, Any]) -> dict[str, Any]:
        async with semaphore:
            record: CaseRecord = result["record"]
            case = record.case
            repeat_dir: Path = result["repeat_dir"]
            answer_run: CodexRun = result["answer_run"]
            answer_payload: dict[str, Any] = result["answer_payload"]
            trace_summary: dict[str, Any] = result["answer_trace_summary"]
            judge_run: CodexRun | None = None
            judge_payload: dict[str, Any] = {
                "case_id": case.case_id,
                "variant": "baseline",
                "repeat_index": 1,
                "status": "not_run",
            }

            if result["answer_valid"]:
                local_eval = {
                    **evaluate_locally(case, answer_payload),
                    "host_evidence_gate": result["host_evidence_gate"],
                }
                write_json(
                    repeat_dir / f"{answer_stem}_checkpoint.json",
                    {
                        "checkpoint_version": 1,
                        "case_id": case.case_id,
                        "case_fingerprint": benchmark_case_fingerprint(case, 0),
                        "answer_run": asdict(answer_run),
                        "answer_payload": answer_payload,
                        "local_eval": local_eval,
                        "answer_trace_summary": trace_summary,
                    },
                )
                cycle = await run_answer_evaluation_cycle(
                    case=case,
                    case_dir=repeat_dir,
                    stem_prefix="baseline",
                    timeout_seconds=timeout_seconds,
                    answer_model=answer_model,
                    answer_reasoning_effort=answer_reasoning_effort,
                    evaluation_model=evaluation_model,
                    evaluation_reasoning_effort=evaluation_reasoning_effort,
                    scoring_rubric=scoring_rubric,
                    runner_config=runner_config,
                    reuse_completed_answer=True,
                    require_completed_answer=True,
                )
                turn_quality = build_turn_quality_audit(
                    answer_payload=cycle.answer_payload,
                    evaluation_payload=cycle.evaluation_payload,
                    answer_trace_summary=cycle.answer_trace_summary,
                )
                judge_run = await run_codex_exec(
                    prompt=ab_judge_prompt(
                        case=case,
                        variant="baseline",
                        repeat_index=1,
                        answer_payload=cycle.answer_payload,
                        turn_quality_audit=turn_quality,
                        scoring_rubric=scoring_rubric,
                    ),
                    sandbox="read-only",
                    output_schema=DEFAULT_AB_JUDGE_SCHEMA,
                    output_dir=repeat_dir,
                    stem="correctness_judge",
                    timeout_seconds=timeout_seconds,
                    model=judge_model,
                    reasoning_effort=judge_reasoning_effort,
                    role="b_ab_judge",
                    runner_config=runner_config,
                    workspace_read_only=True,
                )
                judge_payload = parse_json_response(judge_run.final_text)
            else:
                cycle = AnswerEvaluationCycle(
                    answer_run=answer_run,
                    answer_payload=answer_payload,
                    local_eval={},
                    evaluation_run=None,
                    evaluation_payload={
                        "case_id": case.case_id,
                        "status": "answer_worker_failed",
                        "score": 0.0,
                        "summary": "答案 worker 失败或返回了错误 case_id。",
                    },
                    answer_trace_summary=trace_summary,
                )

            decision = correctness_decision(
                case=case,
                cycle=cycle,
                judge_run=judge_run,
                judge_payload=judge_payload,
                scoring_rubric=scoring_rubric,
                repeat_index=1,
                score_threshold=score_threshold,
                allow_pending=allow_pending,
            )
            if judge_run is not None:
                sample = efficiency_sample(
                    case=case,
                    repeat_index=1,
                    cycle=cycle,
                    decision=decision,
                    judge_run=judge_run,
                )
            else:
                sample = {
                    "case_id": case.case_id,
                    "repeat_index": 1,
                    "correctness": decision,
                    "answer_status": answer_payload.get("status", ""),
                    "evaluation_status": cycle.evaluation_payload.get("status", ""),
                    "evaluation_score": 0.0,
                    "path_efficiency": {},
                    "trajectory_turns": trajectory_turns(answer_payload),
                    "turn_gains": [],
                    "turn_gain_metrics": {},
                    "actual_thinking_path": [],
                    "ideal_thinking_path": [],
                    "transferable_experience": [],
                    "case_specific_do_not_learn": [],
                    "efficiency": answer_efficiency_metrics(cycle),
                    "trace_profile": trace_profile(trace_summary),
                    "artifact_paths": {
                        "answer": answer_run.final_path,
                        "evaluation": "",
                        "judge": "",
                    },
                }
            write_json(
                repeat_dir / "sample_result.json",
                {
                    "case_id": case.case_id,
                    "case_fingerprint": benchmark_case_fingerprint(
                        case, record.row_number
                    ),
                    "terminal": True,
                    "evaluation": evaluation_artifact(cycle),
                    "judge_run": asdict(judge_run) if judge_run else None,
                    "judge_payload": judge_payload,
                    "efficiency_sample": sample,
                },
            )
            card = {
                "case_id": case.case_id,
                "row_number": record.row_number,
                "partition": split["assignments"][case.case_id],
                "tags": list(case.tags),
                "route_signature": split["case_family_signatures"][case.case_id],
                "baseline_repeat_count": 1,
                "certified_repeat_count": int(
                    decision.get("certified_correct") is True
                ),
                "certified_correct": decision.get("certified_correct") is True,
                "samples": [sample],
            }
            card["has_efficiency_signal"] = case_has_efficiency_signal(card)
            write_json(result["case_dir"] / "efficiency_card.json", card)
            return card

    comparison_tasks = [
        asyncio.create_task(compare_completed_answer(result))
        for result in answer_results_list
    ]
    try:
        cards = list(await asyncio.gather(*comparison_tasks))
    except BaseException:
        for task in comparison_tasks:
            if not task.done():
                task.cancel()
        await asyncio.gather(*comparison_tasks, return_exceptions=True)
        delete_unverified_batch_artifacts(
            output_dir=output_dir,
            baseline_dir=baseline_dir,
            phase="comparison_wave",
        )
        raise
    cards.sort(key=lambda card: (int(card["row_number"]), str(card["case_id"])))

    correct_cards = [card for card in cards if card["certified_correct"]]
    rejected_cards = [card for card in cards if not card["certified_correct"]]
    rejected_tombstones: list[dict[str, Any]] = []
    for card in rejected_cards:
        sample = card.get("samples", [{}])[0]
        correctness = sample.get("correctness", {})
        deleted_path = delete_rejected_case_artifacts(
            baseline_dir=baseline_dir,
            row_number=int(card["row_number"]),
            case_id=str(card["case_id"]),
        )
        rejected_tombstones.append(
            {
                "case_id": card["case_id"],
                "row_number": card["row_number"],
                "partition": card["partition"],
                "status": "rejected_and_deleted",
                "evaluator_score": correctness.get("evaluator_score"),
                "judge_score": correctness.get("judge_score"),
                "blockers": string_list(correctness.get("blockers")),
                "artifact_directory": deleted_path,
                "artifacts_deleted": True,
            }
        )

    write_jsonl_atomic(output_dir / "efficiency_cards.jsonl", correct_cards)
    write_jsonl_atomic(output_dir / "correct_cases.jsonl", correct_cards)
    write_jsonl_atomic(output_dir / "rejected_cases.jsonl", rejected_tombstones)
    write_correct_cases_table(
        output_path=output_dir / "correct_cases.csv",
        records=records,
        cards=correct_cards,
        answer_results=answer_results,
        answer_model=answer_model,
        answer_reasoning_effort=answer_reasoning_effort,
    )
    write_json(
        output_dir / "filter_cleanup.json",
        {
            "answer_runs_per_case": 1,
            "total_case_count": len(cards),
            "retained_correct_case_count": len(correct_cards),
            "deleted_rejected_case_count": len(rejected_cards),
            "wrong_answer_or_trajectory_content_retained": False,
        },
    )
    return cards


async def run_certified_regression_suite(
    *,
    records: list[CaseRecord],
    repeats: int,
    output_dir: Path,
    timeout_seconds: int,
    answer_model: str,
    answer_reasoning_effort: str,
    evaluation_model: str,
    evaluation_reasoning_effort: str,
    judge_model: str,
    judge_reasoning_effort: str,
    scoring_rubric: dict[str, Any],
    score_threshold: float,
    runner_config: RunnerConfig,
    candidate_workspace: Path,
    neutral_workspace: Path,
) -> dict[str, Any]:
    suite_dir = output_dir / "regression" / "candidate_before_promotion"
    decisions: list[dict[str, Any]] = []
    for record in records:
        for repeat_index in range(1, repeats + 1):
            sample_dir = (
                suite_dir
                / f"{record.row_number:03d}_{safe_id(record.case.case_id)}"
                / f"repeat_{repeat_index:02d}"
            )
            sample = await run_ab_sample(
                case=record.case,
                case_role="regression",
                variant="candidate",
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
                answer_workspace=candidate_workspace,
                neutral_judge_workspace=neutral_workspace,
            )
            decisions.append(
                certify_ab_sample(sample, score_threshold=score_threshold)
            )
    result = {
        "passed": bool(decisions)
        and all(decision["certified_correct"] for decision in decisions),
        "case_count": len(records),
        "repeat_count": repeats,
        "sample_count": len(decisions),
        "decisions": decisions,
    }
    result_path = suite_dir / "certified_regression.final.json"
    write_json(result_path, result)
    return {**result, "result_path": str(result_path)}


def _summary(
    *,
    run_id: str,
    status: str,
    records: list[CaseRecord],
    cards: list[dict[str, Any]],
    learning_correct: list[dict[str, Any]],
    holdout_correct: list[dict[str, Any]],
    started_at: float,
    extra: dict[str, Any] | None = None,
) -> dict[str, Any]:
    return {
        "run_id": run_id,
        "status": status,
        "total_case_count": len(records),
        "certified_correct_count": sum(
            1 for card in cards if card.get("certified_correct") is True
        ),
        "rejected_case_count": sum(
            1 for card in cards if card.get("certified_correct") is not True
        ),
        "learning_correct_count": len(learning_correct),
        "holdout_correct_count": len(holdout_correct),
        "learning_efficiency_signal_count": sum(
            1 for card in learning_correct if card.get("has_efficiency_signal") is True
        ),
        "elapsed_seconds": round(time.monotonic() - started_at, 1),
        **(extra or {}),
    }


async def run_efficiency_loop(args: argparse.Namespace) -> Path:
    if args.isolation != "docker":
        raise SystemExit(
            "正确轨迹提速 loop 必须使用 --isolation docker，"
            "process 模式无法形成可信 holdout 隔离与只读查数环境"
        )
    if args.case_concurrency < 1 or args.case_concurrency > MAX_CASE_CONCURRENCY:
        raise SystemExit(
            f"--case-concurrency 必须在 1 到 {MAX_CASE_CONCURRENCY} 之间"
        )
    if args.baseline_repeats != 1:
        raise SystemExit("--baseline-repeats 必须为 1：初筛时每个 case 只允许归因一次")
    if args.ab_repeats < 2:
        raise SystemExit("效率 A/B 的 --ab-repeats 必须大于等于 2，建议保持默认 3")
    if not 0 < args.holdout_ratio < 1:
        raise SystemExit("--holdout-ratio 必须在 0 和 1 之间")
    if not 0 < args.family_similarity_threshold <= 1:
        raise SystemExit("--family-similarity-threshold 必须在 0 和 1 之间")
    if not 0 < args.elapsed_max_ratio < 1:
        raise SystemExit("--elapsed-max-ratio 必须在 0 和 1 之间")
    if args.holdout_max_regression_ratio < 1:
        raise SystemExit("--holdout-max-regression-ratio 不能小于 1")
    if not 0 < args.minimum_candidate_pass_rate <= 1:
        raise SystemExit("--minimum-candidate-pass-rate 必须在 0 和 1 之间")
    if not 0 <= args.correctness_score_threshold <= 1:
        raise SystemExit("--correctness-score-threshold 必须在 0 和 1 之间")
    if min(
        args.minimum_learning_correct,
        args.minimum_holdout_correct,
        args.minimum_pattern_support,
        args.minimum_route_signatures,
        args.maximum_optimization_points,
    ) < 1:
        raise SystemExit("正确样本、模式支持数和优化点上限都必须大于等于 1")
    if args.apply and args.regression_limit < 1:
        raise SystemExit("--apply 时 --regression-limit 必须大于等于 1")
    if args.regression_repeats < 1:
        raise SystemExit("--regression-repeats 必须大于等于 1")
    if args.allow_pending_correct:
        raise SystemExit(
            "正确轨迹 loop 只保留 confirmed 且双判定通过的 case，"
            "不允许 --allow-pending-correct"
        )
    validate_separate_case_answer_files(
        args.csv,
        args.answers_csv,
        label="主集",
    )
    if args.regression_csv:
        validate_separate_case_answer_files(
            args.regression_csv,
            args.regression_answers_csv,
            label="独立回归集",
        )
    elif args.regression_answers_csv:
        raise SystemExit("提供 --regression-answers-csv 时必须同时提供 --regression-csv")

    run_id = args.run_id or f"case_efficiency_{dt.datetime.now():%Y%m%d_%H%M%S}"
    output_dir = args.output_dir / run_id
    if output_dir.exists() and any(output_dir.iterdir()):
        raise SystemExit(f"run-id 已存在且目录非空：{output_dir}")
    output_dir.mkdir(parents=True, exist_ok=True)
    started_at = time.monotonic()

    records = read_case_records(
        args.csv,
        limit=args.limit,
        answers_path=args.answers_csv,
        skip_optimized=False,
    )
    if not records:
        raise SystemExit("CSV 中没有可执行 case")
    validate_unique_case_ids(records)
    explicit_families = load_explicit_case_families(args.csv)
    split = split_records_for_holdout(
        records,
        holdout_ratio=args.holdout_ratio,
        seed=args.split_seed,
        explicit_families=explicit_families,
        similarity_threshold=args.family_similarity_threshold,
    )
    if not split["holdout_case_ids"]:
        raise SystemExit("无法形成独立 holdout；请增加 case 数或降低近重复样本比例")
    if split["cross_partition_near_duplicates"]:
        raise SystemExit("近重复 case 跨越 learning/holdout，拒绝启动")

    regression_records: list[CaseRecord] = []
    if args.regression_csv:
        regression_records = read_case_records(
            args.regression_csv,
            limit=args.regression_limit,
            answers_path=args.regression_answers_csv,
            skip_optimized=False,
        )
        validate_unique_case_ids(regression_records)
    if args.apply and not regression_records:
        raise SystemExit("--apply 必须配置非空 --regression-csv")
    overlap = sorted(
        {record.case.case_id for record in records}
        & {record.case.case_id for record in regression_records}
    )
    if args.apply and overlap:
        raise SystemExit("主集与独立回归集 case_id 重复：" + ", ".join(overlap))
    if args.apply:
        dirty_policy_files = dirty_allowed_policy_files()
        if dirty_policy_files:
            raise SystemExit(
                "apply 前存在未提交的 agent policy/test 改动："
                + ", ".join(dirty_policy_files)
            )

    validate_default_output_schemas()
    load_and_validate_output_schema(DEFAULT_PLAN_SCHEMA)
    resolved_baseline_commit = resolve_git_commit(args.baseline_commit)
    write_json(output_dir / "case_split.json", split)
    write_json(
        output_dir / "case_manifest.json",
        {
            "cases": [
                {
                    "row_number": record.row_number,
                    "case_id": record.case.case_id,
                    "fingerprint": benchmark_case_fingerprint(
                        record.case, record.row_number
                    ),
                    "partition": split["assignments"][record.case.case_id],
                }
                for record in records
            ],
            "regression_case_ids": [
                record.case.case_id for record in regression_records
            ],
        },
    )
    write_json(
        output_dir / "run_config.json",
        {
            "run_id": run_id,
            "csv": str(args.csv),
            "answers_csv": str(args.answers_csv),
            "limit": args.limit,
            "baseline_repeats": args.baseline_repeats,
            "ab_repeats": args.ab_repeats,
            "holdout_ratio": args.holdout_ratio,
            "family_similarity_threshold": args.family_similarity_threshold,
            "split_seed": args.split_seed,
            "minimum_pattern_support": args.minimum_pattern_support,
            "minimum_route_signatures": args.minimum_route_signatures,
            "correctness_score_threshold": args.correctness_score_threshold,
            "elapsed_max_ratio": args.elapsed_max_ratio,
            "holdout_max_regression_ratio": args.holdout_max_regression_ratio,
            "minimum_candidate_pass_rate": args.minimum_candidate_pass_rate,
            "regression_repeats": args.regression_repeats,
            "apply": args.apply,
            "baseline_commit": resolved_baseline_commit,
            "answer_model": args.model,
            "answer_reasoning_effort": args.answer_reasoning_effort,
            "evaluation_model": args.evaluation_model,
            "evaluation_reasoning_effort": args.evaluation_reasoning_effort,
            "judge_model": args.judge_model or args.evaluation_model,
            "judge_reasoning_effort": (
                args.judge_reasoning_effort or args.evaluation_reasoning_effort
            ),
            "improvement_model": args.improvement_model,
            "improvement_reasoning_effort": args.improvement_reasoning_effort,
            "isolation": args.isolation,
        },
    )
    write_json(output_dir / "run_state.json", {"phase": "collecting", "run_id": run_id})

    run_lock = RunDirectoryLock(output_dir, label="correct-case efficiency run")
    csv_lock: RunDirectoryLock | None = None
    policy_lock: RunDirectoryLock | None = None
    query_proxy: ReadonlyQueryProxy | None = None
    baseline_workspace: Path | None = None
    candidate_workspace: Path | None = None
    neutral_workspace: Path | None = None
    run_lock.acquire()
    try:
        csv_lock = shared_loop_lock("case CSV", str(args.csv.resolve()))
        csv_lock.acquire()
        if args.apply:
            policy_lock = shared_loop_lock("repository policy", str(REPO_ROOT.resolve()))
            policy_lock.acquire()
            dirty_policy_files = dirty_allowed_policy_files()
            if dirty_policy_files:
                raise SystemExit(
                    "取得 policy lock 后发现未提交的 agent policy/test 改动："
                    + ", ".join(dirty_policy_files)
                )

        initial_evaluation_state = evaluation_state_id(REPO_ROOT)
        write_json(
            output_dir / "evaluation_state.json",
            {
                "initial_evaluation_state_id": initial_evaluation_state,
                "paths": list(EVALUATION_STATE_PATHS),
                "excluded_files": sorted(EVALUATION_STATE_EXCLUDED_FILES),
            },
        )
        runner_config = runner_config_from_args(args)
        if runner_config.isolation == "docker":
            ensure_docker_codex_auth(runner_config)
            ensure_docker_available()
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

        scoring_rubric = await run_scoring_rubric(
            output_dir=output_dir,
            timeout_seconds=args.timeout_seconds,
            evaluation_model=args.evaluation_model,
            evaluation_reasoning_effort=args.evaluation_reasoning_effort,
            runner_config=runner_config,
        )
        cards = await collect_correct_trajectory_cards(
            records=records,
            split=split,
            output_dir=output_dir,
            baseline_repeats=args.baseline_repeats,
            case_concurrency=args.case_concurrency,
            timeout_seconds=args.timeout_seconds,
            answer_model=args.model,
            answer_reasoning_effort=args.answer_reasoning_effort,
            evaluation_model=args.evaluation_model,
            evaluation_reasoning_effort=args.evaluation_reasoning_effort,
            judge_model=args.judge_model or args.evaluation_model,
            judge_reasoning_effort=(
                args.judge_reasoning_effort or args.evaluation_reasoning_effort
            ),
            scoring_rubric=scoring_rubric,
            runner_config=runner_config,
            score_threshold=args.correctness_score_threshold,
            allow_pending=args.allow_pending_correct,
        )
        learning_correct = [
            card
            for card in cards
            if card["certified_correct"] and card["partition"] == "learning_visible"
        ]
        holdout_correct = [
            card
            for card in cards
            if card["certified_correct"] and card["partition"] == "holdout_sealed"
        ]
        signal_count = sum(
            1 for card in learning_correct if card["has_efficiency_signal"]
        )
        if (
            len(learning_correct) < args.minimum_learning_correct
            or len(holdout_correct) < args.minimum_holdout_correct
            or signal_count < args.minimum_pattern_support
        ):
            summary = _summary(
                run_id=run_id,
                status="insufficient_certified_efficiency_signal",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={
                    "minimum_learning_correct": args.minimum_learning_correct,
                    "minimum_holdout_correct": args.minimum_holdout_correct,
                    "minimum_pattern_support": args.minimum_pattern_support,
                },
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            return output_dir

        dossier = build_efficiency_dossier(learning_correct)
        write_json(output_dir / "efficiency_dossier.json", dossier)
        workspace_base = (
            runner_config.docker_workspace_root
            / safe_id(run_id)
            / "correct_case_efficiency"
        )
        baseline_workspace = workspace_base / "baseline"
        prepare_docker_workspace(
            baseline_workspace,
            role="a_answer",
            case_payload=None,
            query_proxy_url=runner_config.query_proxy_url,
        )
        strip_case_catalog_for_intervention(baseline_workspace)
        baseline_policy_state = policy_state_id(baseline_workspace)
        if baseline_policy_state != policy_state_id(REPO_ROOT):
            raise SystemExit("效率 loop baseline 与当前 agent policy 状态不一致")
        if (
            evaluation_state_id(REPO_ROOT) != initial_evaluation_state
            or evaluation_state_id(baseline_workspace) != initial_evaluation_state
        ):
            raise SystemExit("baseline 收集期间评测输入发生变化，拒绝继续")

        plan_run = await run_codex_exec(
            prompt=efficiency_plan_prompt(
                dossier=dossier,
                minimum_support=args.minimum_pattern_support,
                minimum_route_signatures=args.minimum_route_signatures,
                maximum_points=args.maximum_optimization_points,
            ),
            sandbox="read-only",
            output_schema=DEFAULT_PLAN_SCHEMA,
            output_dir=output_dir / "intervention" / "planner",
            stem="efficiency_plan",
            timeout_seconds=args.timeout_seconds,
            model=args.improvement_model,
            reasoning_effort=args.improvement_reasoning_effort,
            role="b_improve",
            runner_config=runner_config,
            workspace=baseline_workspace,
            workspace_read_only=True,
        )
        raw_plan = parse_json_response(plan_run.final_text)
        write_json(output_dir / "efficiency_plan.raw.json", raw_plan)
        validated_plan = validate_efficiency_plan(
            raw_plan,
            dossier=dossier,
            minimum_support=args.minimum_pattern_support,
            minimum_route_signatures=args.minimum_route_signatures,
        )
        validated_plan = apply_planner_run_gate(validated_plan, plan_run)
        write_json(output_dir / "efficiency_plan.json", validated_plan)
        if not validated_plan["ready"]:
            summary = _summary(
                run_id=run_id,
                status="no_safe_common_optimization",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={"plan_validation": str(output_dir / "efficiency_plan.json")},
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            return output_dir
        if not args.apply:
            summary = _summary(
                run_id=run_id,
                status="plan_ready_not_applied",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={
                    "selected_optimization_key": validated_plan[
                        "selected_point"
                    ]["optimization_key"],
                    "plan_validation": str(output_dir / "efficiency_plan.json"),
                },
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            return output_dir

        write_json(output_dir / "run_state.json", {"phase": "intervening", "run_id": run_id})
        selected_point = validated_plan["selected_point"]
        candidate_workspace = workspace_base / "candidate"
        clone_prepared_workspace(baseline_workspace, candidate_workspace)
        neutral_workspace = workspace_base / "neutral_evaluator"
        prepare_fixed_baseline_workspace(
            neutral_workspace,
            baseline_commit=resolved_baseline_commit,
            role="b_evaluation",
            query_proxy_url=None,
        )
        intervention_dir = output_dir / "intervention"
        worker_dir = intervention_dir / "worker"
        before_patch_contents = capture_text_files(
            allowed_improvement_existing_files(repo_root=baseline_workspace),
            repo_root=baseline_workspace,
        )
        improve_run = await run_codex_exec(
            prompt=efficiency_improvement_prompt(
                selected_point=selected_point,
                dossier=dossier,
                apply_changes=True,
            ),
            sandbox="workspace-write",
            output_schema=DEFAULT_IMPROVEMENT_SCHEMA,
            output_dir=worker_dir,
            stem="efficiency_intervention",
            timeout_seconds=args.timeout_seconds,
            model=args.improvement_model,
            reasoning_effort=args.improvement_reasoning_effort,
            role="b_improve",
            runner_config=runner_config,
            workspace=candidate_workspace,
            workspace_read_only=False,
        )
        improve_payload = parse_json_response(improve_run.final_text)
        change_audit = audit_workspace_changes(
            candidate_workspace,
            improve_payload,
            repo_root=baseline_workspace,
        )
        patch_path = intervention_dir / "candidate.patch"
        write_patch_from_snapshot(
            patch_path,
            before_patch_contents,
            change_audit.allowed_changed_files,
            repo_root=candidate_workspace,
        )
        patch_text = patch_path.read_text("utf-8") if patch_path.exists() else ""
        hardcode_audit = audit_hardcode_leaks(
            patch_text,
            gold_answer="\n".join(
                record.case.gold_answer for record in records + regression_records
            ),
            case_specific_terms=[
                term
                for card in learning_correct
                for sample in card.get("samples", [])
                for term in sample.get("case_specific_do_not_learn", [])
            ],
        )
        planned_targets = set(string_list(selected_point.get("target_files")))
        changed_behavior_files = sorted(
            path
            for path in change_audit.allowed_changed_files
            if path.startswith(("skills/case-attribution/", "src/caseagent/attribution/"))
        )
        changed_planned_behavior_files = sorted(
            set(changed_behavior_files) & planned_targets
        )
        unexpected_scope_files = sorted(
            path
            for path in change_audit.allowed_changed_files
            if path not in planned_targets and not path.startswith("tests/")
        )
        scope_audit = {
            "passed": (
                not unexpected_scope_files
                and bool(changed_behavior_files)
                and bool(changed_planned_behavior_files)
            ),
            "planned_target_files": sorted(planned_targets),
            "changed_behavior_files": changed_behavior_files,
            "changed_planned_behavior_files": changed_planned_behavior_files,
            "unexpected_changed_files": unexpected_scope_files,
            "test_changes_allowed_as_validation": True,
        }
        reported_representatives = set(
            string_list(improve_payload.get("representative_cases"))
        )
        expected_representatives = set(
            string_list(selected_point.get("supporting_case_ids"))
        )
        raw_expected_metrics = improve_payload.get("expected_metric_changes")
        expected_metrics = {
            str(item.get("metric") or "")
            for item in (
                raw_expected_metrics if isinstance(raw_expected_metrics, list) else []
            )
            if isinstance(item, dict)
        }
        improvement_contract_audit = {
            "gap_type_matches": improve_payload.get("gap_type") == "path_efficiency",
            "cluster_key_matches": (
                improve_payload.get("cluster_key")
                == selected_point.get("optimization_key")
            ),
            "intervention_id_matches": (
                improve_payload.get("intervention_id")
                == selected_point.get("optimization_key")
            ),
            "representative_cases_match": (
                reported_representatives == expected_representatives
            ),
            "elapsed_metric_declared": "elapsed_seconds" in expected_metrics,
            "deposit_target_active": improve_payload.get("deposit_target")
            in {"skill_rule", "review_gate", "route_hint"},
        }
        improvement_contract_audit["passed"] = all(
            improvement_contract_audit.values()
        )
        candidate_policy_state = policy_state_id(candidate_workspace)
        candidate_evaluation_state = evaluation_state_id(candidate_workspace)
        audit_payload = {
            "improvement_run": asdict(improve_run),
            "improvement_payload": improve_payload,
            "change_audit": asdict(change_audit),
            "hardcode_audit": asdict(hardcode_audit),
            "scope_audit": scope_audit,
            "improvement_contract_audit": improvement_contract_audit,
            "baseline_policy_state_id": baseline_policy_state,
            "candidate_policy_state_id": candidate_policy_state,
            "initial_evaluation_state_id": initial_evaluation_state,
            "candidate_evaluation_state_id": candidate_evaluation_state,
            "patch": str(patch_path),
        }
        write_json(intervention_dir / "change_audit.json", audit_payload)
        effective = is_effective_improvement(
            improve_run,
            improve_payload,
            apply_changes=True,
            change_audit=change_audit,
        ) and hardcode_audit.passed and scope_audit["passed"] and improvement_contract_audit["passed"]
        if not effective:
            summary = _summary(
                run_id=run_id,
                status="candidate_rejected_by_change_audit",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={"change_audit": str(intervention_dir / "change_audit.json")},
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            return output_dir

        record_by_id = {record.case.case_id: record for record in records}
        supporting_ids = string_list(selected_point.get("supporting_case_ids"))
        representative_cases = [
            record_by_id[case_id].case
            for case_id in supporting_ids
            if case_id in record_by_id
            and split["assignments"].get(case_id) == "learning_visible"
            and next(
                (
                    card.get("certified_correct")
                    for card in learning_correct
                    if card.get("case_id") == case_id
                ),
                False,
            )
        ]
        holdout_case_ids = {card["case_id"] for card in holdout_correct}
        holdout_cases = [
            record.case for record in records if record.case.case_id in holdout_case_ids
        ]
        synthetic_cluster = {
            "cluster_id": f"correct-efficiency-{safe_id(selected_point['optimization_key'])}",
            "cluster_key": selected_point["optimization_key"],
        }
        effect = await run_intervention_ab_evaluation(
            cluster=synthetic_cluster,
            representative_cases=representative_cases,
            holdout_cases=holdout_cases,
            cluster_dir=intervention_dir / "ab_attempt_00",
            baseline_commit=resolved_baseline_commit,
            repeats=args.ab_repeats,
            efficiency_max_ratio=args.elapsed_max_ratio,
            holdout_max_regression_ratio=args.holdout_max_regression_ratio,
            timeout_seconds=args.timeout_seconds,
            answer_model=args.model,
            answer_reasoning_effort=args.answer_reasoning_effort,
            evaluation_model=args.evaluation_model,
            evaluation_reasoning_effort=args.evaluation_reasoning_effort,
            judge_model=args.judge_model or args.evaluation_model,
            judge_reasoning_effort=(
                args.judge_reasoning_effort or args.evaluation_reasoning_effort
            ),
            scoring_rubric=scoring_rubric,
            runner_config=runner_config,
            baseline_workspace=baseline_workspace,
            candidate_workspace=candidate_workspace,
            neutral_evaluation_workspace=neutral_workspace,
            baseline_policy_state_id=baseline_policy_state,
            candidate_policy_state_id=candidate_policy_state,
        )
        speed_gate = strict_speed_gate(
            effect,
            minimum_candidate_pass_rate=args.minimum_candidate_pass_rate,
            score_threshold=args.correctness_score_threshold,
        )
        write_json(intervention_dir / "speed_gate.json", speed_gate)
        if not speed_gate["passed"]:
            summary = _summary(
                run_id=run_id,
                status="candidate_rejected_by_speed_gate",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={"speed_gate": str(intervention_dir / "speed_gate.json")},
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            return output_dir

        regression = await run_certified_regression_suite(
            records=regression_records,
            repeats=args.regression_repeats,
            output_dir=output_dir,
            timeout_seconds=args.timeout_seconds,
            answer_model=args.model,
            answer_reasoning_effort=args.answer_reasoning_effort,
            evaluation_model=args.evaluation_model,
            evaluation_reasoning_effort=args.evaluation_reasoning_effort,
            judge_model=args.judge_model or args.evaluation_model,
            judge_reasoning_effort=(
                args.judge_reasoning_effort or args.evaluation_reasoning_effort
            ),
            scoring_rubric=scoring_rubric,
            score_threshold=args.correctness_score_threshold,
            runner_config=runner_config,
            candidate_workspace=candidate_workspace,
            neutral_workspace=neutral_workspace,
        )
        if not regression["passed"]:
            summary = _summary(
                run_id=run_id,
                status="candidate_rejected_by_regression",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={"regression_result": regression["result_path"]},
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            return output_dir

        candidate_test_path = intervention_dir / "candidate_test_gate.json"
        candidate_test_gate = run_host_candidate_tests(
            workspace=candidate_workspace,
            output_path=candidate_test_path,
            timeout_seconds=args.timeout_seconds,
            docker_image=runner_config.docker_image,
            trusted_tests_source=baseline_workspace / "tests",
        )
        candidate_state_after_tests = candidate_test_gate.get(
            "evaluation_state_id_after"
        )
        candidate_test_gate["candidate_state_unchanged"] = (
            candidate_state_after_tests == candidate_evaluation_state
        )
        candidate_test_gate["passed"] = (
            candidate_test_gate.get("passed") is True
            and candidate_test_gate["candidate_state_unchanged"]
        )
        write_json(candidate_test_path, candidate_test_gate)
        if not candidate_test_gate["passed"]:
            summary = _summary(
                run_id=run_id,
                status="candidate_rejected_by_host_tests",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={"candidate_test_gate": str(candidate_test_path)},
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            return output_dir
        if (
            policy_state_id(REPO_ROOT) != baseline_policy_state
            or evaluation_state_id(REPO_ROOT) != initial_evaluation_state
        ):
            raise SystemExit("A/B 期间 live 评测输入发生变化，拒绝覆盖")

        before_snapshot = capture_git_snapshot(repo_root=REPO_ROOT)
        rollback_paths = tuple(
            sorted(
                set(before_snapshot.dirty_files)
                | set(change_audit.allowed_changed_files)
            )
        )
        rollback_contents = capture_file_bytes(
            rollback_paths,
            repo_root=REPO_ROOT,
        )
        rollback_snapshot = GitSnapshot(
            dirty_files=rollback_paths,
            digests={
                path: (
                    hashlib.sha256(payload).hexdigest()
                    if payload is not None
                    else None
                )
                for path, payload in rollback_contents.items()
            },
        )
        transaction_path = output_dir / "promotion_transaction.json"
        write_json(
            transaction_path,
            {
                "status": "applying",
                "before_policy_state_id": baseline_policy_state,
                "candidate_policy_state_id": candidate_policy_state,
                "changed_files": list(change_audit.allowed_changed_files),
                "preimage_paths": list(rollback_paths),
            },
        )
        applied_files: tuple[str, ...] = ()
        try:
            applied_files = apply_workspace_changes(
                candidate_workspace,
                change_audit.allowed_changed_files,
                repo_root=REPO_ROOT,
            )
            if policy_state_id(REPO_ROOT) != candidate_policy_state:
                raise RuntimeError("candidate apply 后 policy 指纹不一致")
            if evaluation_state_id(REPO_ROOT) != candidate_evaluation_state:
                raise RuntimeError("candidate apply 后完整评测输入指纹不一致")
            summary = _summary(
                run_id=run_id,
                status="optimization_accepted",
                records=records,
                cards=cards,
                learning_correct=learning_correct,
                holdout_correct=holdout_correct,
                started_at=started_at,
                extra={
                    "selected_optimization_key": selected_point["optimization_key"],
                    "applied_files": list(applied_files),
                    "speed_gate": str(intervention_dir / "speed_gate.json"),
                    "regression_result": regression["result_path"],
                    "promotion_transaction": str(transaction_path),
                },
            )
            write_json(output_dir / "loop_summary.json", summary)
            write_json(output_dir / "run_state.json", {"phase": "complete", **summary})
            write_json(
                transaction_path,
                {
                    "status": "committed",
                    "before_policy_state_id": baseline_policy_state,
                    "after_policy_state_id": policy_state_id(REPO_ROOT),
                    "changed_files": list(applied_files),
                },
            )
        except BaseException as exc:
            restore = restore_rejected_changes(
                before_snapshot=rollback_snapshot,
                before_contents=rollback_contents,
                changed_files=applied_files or change_audit.allowed_changed_files,
                repo_root=REPO_ROOT,
            )
            rollback_verification_error = ""
            try:
                restored_policy_state = policy_state_id(REPO_ROOT)
                restored_evaluation_state = evaluation_state_id(REPO_ROOT)
            except Exception as verification_exc:  # pragma: no cover - defensive
                restored_policy_state = ""
                restored_evaluation_state = ""
                rollback_verification_error = str(verification_exc)
            rollback_policy_matches = restored_policy_state == baseline_policy_state
            rollback_evaluation_matches = (
                restored_evaluation_state == initial_evaluation_state
            )
            rollback_succeeded = (
                not restore.restore_errors
                and not rollback_verification_error
                and rollback_policy_matches
                and rollback_evaluation_matches
            )
            write_json(
                transaction_path,
                {
                    "status": "rolled_back" if rollback_succeeded else "rollback_failed",
                    "error_type": type(exc).__name__,
                    "error": str(exc),
                    "restore_result": asdict(restore),
                    "rollback_policy_matches": rollback_policy_matches,
                    "rollback_evaluation_matches": rollback_evaluation_matches,
                    "rollback_verification_error": rollback_verification_error,
                    "restored_policy_state_id": restored_policy_state,
                    "restored_evaluation_state_id": restored_evaluation_state,
                },
            )
            try:
                rollback_summary = _summary(
                    run_id=run_id,
                    status=(
                        "promotion_rolled_back"
                        if rollback_succeeded
                        else "promotion_rollback_failed"
                    ),
                    records=records,
                    cards=cards,
                    learning_correct=learning_correct,
                    holdout_correct=holdout_correct,
                    started_at=started_at,
                    extra={
                        "promotion_error_type": type(exc).__name__,
                        "promotion_transaction": str(transaction_path),
                    },
                )
                write_json(output_dir / "loop_summary.json", rollback_summary)
                write_json(
                    output_dir / "run_state.json",
                    {
                        "phase": "complete" if rollback_succeeded else "rollback_failed",
                        **rollback_summary,
                    },
                )
            except OSError:
                pass
            raise
        return output_dir
    finally:
        if query_proxy:
            query_proxy.__exit__(None, None, None)
        keep_workspaces = bool(getattr(args, "keep_docker_workspaces", False))
        if not keep_workspaces:
            for workspace in (candidate_workspace, baseline_workspace, neutral_workspace):
                if workspace is not None:
                    shutil.rmtree(workspace, ignore_errors=True)
        if policy_lock:
            policy_lock.release()
        if csv_lock:
            csv_lock.release()
        run_lock.release()


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "Learn shorter attribution paths only from independently certified "
            "correct cases, then promote only zero-regression wall-clock gains."
        )
    )
    parser.add_argument("--csv", type=Path, required=True)
    parser.add_argument(
        "--answers-csv",
        type=Path,
        required=True,
        help="独立标准答案 CSV；不得与 --csv 相同或包含 case 内容列。",
    )
    parser.add_argument("--limit", type=int, default=DEFAULT_CASE_LIMIT)
    parser.add_argument("--run-id")
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_RESULTS_ROOT)
    parser.add_argument("--baseline-repeats", type=int, default=DEFAULT_BASELINE_REPEATS)
    parser.add_argument("--case-concurrency", type=int, default=MAX_CASE_CONCURRENCY)
    parser.add_argument("--holdout-ratio", type=float, default=DEFAULT_HOLDOUT_RATIO)
    parser.add_argument(
        "--family-similarity-threshold",
        type=float,
        default=DEFAULT_FAMILY_SIMILARITY_THRESHOLD,
    )
    parser.add_argument("--split-seed", default="correct-path-efficiency-v1")
    parser.add_argument(
        "--minimum-learning-correct",
        type=int,
        default=DEFAULT_MIN_LEARNING_CORRECT,
    )
    parser.add_argument(
        "--minimum-holdout-correct",
        type=int,
        default=DEFAULT_MIN_HOLDOUT_CORRECT,
    )
    parser.add_argument(
        "--minimum-pattern-support",
        type=int,
        default=DEFAULT_MIN_PATTERN_SUPPORT,
    )
    parser.add_argument(
        "--minimum-route-signatures",
        type=int,
        default=DEFAULT_MIN_ROUTE_SIGNATURES,
    )
    parser.add_argument(
        "--maximum-optimization-points",
        type=int,
        default=DEFAULT_MAX_OPTIMIZATION_POINTS,
    )
    parser.add_argument(
        "--correctness-score-threshold",
        type=float,
        default=DEFAULT_CORRECTNESS_SCORE_THRESHOLD,
    )
    parser.add_argument(
        "--allow-pending-correct",
        action="store_true",
        help="Deprecated safety escape hatch; rejected by this strict loop.",
    )
    parser.add_argument("--ab-repeats", type=int, default=DEFAULT_AB_REPEATS)
    parser.add_argument(
        "--elapsed-max-ratio",
        type=float,
        default=DEFAULT_ELAPSED_MAX_RATIO,
        help="Required candidate/baseline median and p95 answer wall-clock ratio.",
    )
    parser.add_argument(
        "--holdout-max-regression-ratio",
        type=float,
        default=DEFAULT_HOLDOUT_MAX_REGRESSION_RATIO,
    )
    parser.add_argument(
        "--minimum-candidate-pass-rate",
        type=float,
        default=DEFAULT_MIN_CANDIDATE_PASS_RATE,
    )
    parser.add_argument("--baseline-commit", default="HEAD")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--regression-csv", type=Path)
    parser.add_argument("--regression-answers-csv", type=Path)
    parser.add_argument("--regression-limit", type=int, default=10)
    parser.add_argument("--regression-repeats", type=int, default=1)
    parser.add_argument("--model", default=DEFAULT_ANSWER_MODEL)
    parser.add_argument(
        "--answer-reasoning-effort",
        default=DEFAULT_ANSWER_REASONING_EFFORT,
        choices=("low", "medium", "high", "xhigh", "max"),
    )
    parser.add_argument("--evaluation-model", default=DEFAULT_EVALUATION_MODEL)
    parser.add_argument(
        "--evaluation-reasoning-effort",
        default=DEFAULT_EVALUATION_REASONING_EFFORT,
        choices=("low", "medium", "high", "xhigh", "max"),
    )
    parser.add_argument("--judge-model")
    parser.add_argument(
        "--judge-reasoning-effort",
        choices=("low", "medium", "high", "xhigh", "max"),
    )
    parser.add_argument("--improvement-model", default=DEFAULT_IMPROVEMENT_MODEL)
    parser.add_argument(
        "--improvement-reasoning-effort",
        default=DEFAULT_IMPROVEMENT_REASONING_EFFORT,
        choices=("low", "medium", "high", "xhigh", "max"),
    )
    parser.add_argument("--timeout-seconds", type=int, default=DEFAULT_CODEX_TIMEOUT_SECONDS)
    parser.add_argument(
        "--isolation",
        choices=("docker", "process"),
        default="docker",
    )
    parser.add_argument("--docker-image", default=DEFAULT_DOCKER_IMAGE)
    parser.add_argument("--docker-base-image", default=DEFAULT_DOCKER_BASE_IMAGE)
    parser.add_argument("--skip-docker-build", action="store_true")
    parser.add_argument("--codex-home", type=Path)
    parser.add_argument("--keep-docker-workspaces", action="store_true")
    parser.add_argument(
        "--docker-workspace-root",
        type=Path,
        default=DEFAULT_DOCKER_WORKSPACE_ROOT,
    )
    return parser


def main() -> None:
    args = build_parser().parse_args()
    output_dir = asyncio.run(run_efficiency_loop(args))
    print(f"wrote correct-case efficiency artifacts to {output_dir}")


if __name__ == "__main__":
    main()
