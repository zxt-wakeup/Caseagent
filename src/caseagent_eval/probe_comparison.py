from __future__ import annotations

import argparse
import asyncio
import csv
import json
import os
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from caseagent_eval.codex_case_loop import (
    DEFAULT_CODEX_TIMEOUT_SECONDS,
    DEFAULT_DOCKER_BASE_IMAGE,
    DEFAULT_DOCKER_IMAGE,
    DEFAULT_DOCKER_WORKSPACE_ROOT,
    DEFAULT_EVALUATION_MODEL,
    DEFAULT_EVALUATION_REASONING_EFFORT,
    DEFAULT_ISOLATION,
    MAX_CASE_CONCURRENCY,
    REPO_ROOT,
    ReadonlyQueryProxy,
    RunnerConfig,
    ensure_docker_codex_auth,
    ensure_docker_image,
    load_and_validate_output_schema,
    parse_json_response,
    read_probe_case_records,
    resolve_codex_home_for_docker,
    run_answer_only_probe,
    run_codex_exec,
    safe_id,
)


DEFAULT_CASES_CSV = REPO_ROOT / "benchmarks" / "supply_chain_probe_cases.csv"
DEFAULT_GOLD_ANSWERS_CSV = (
    REPO_ROOT / "benchmarks" / "supply_chain_probe_cases_answers.csv"
)
DEFAULT_TESTING_ROOT = REPO_ROOT / ".local" / "eval" / "testing"
DEFAULT_COMPARISON_CSV = (
    DEFAULT_TESTING_ROOT / "supply_chain_probe_cases_answers_comparison.csv"
)
DEFAULT_SCORE_REPORT = (
    DEFAULT_TESTING_ROOT / "supply_chain_probe_cases_answers_comparison_score.md"
)
DEFAULT_ARTIFACT_ROOT = DEFAULT_TESTING_ROOT / "supply_chain_probe_comparison_artifacts"
DEFAULT_COMPARISON_SCHEMA = (
    REPO_ROOT / "contracts" / "caseagent" / "supply_chain_probe_comparison.schema.json"
)
DEFAULT_ATTRIBUTION_MODEL = "gpt-5.6-terra"
DEFAULT_ATTRIBUTION_REASONING_EFFORT = "high"


@dataclass(frozen=True)
class GeneratedAnswer:
    row_number: int
    case_id: str
    answer: str


def read_gold_answers(path: Path, expected_case_ids: list[str]) -> dict[str, str]:
    if not path.is_file():
        raise SystemExit(f"标准答案 CSV 不存在：{path}")
    answers: dict[str, str] = {}
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        if not reader.fieldnames:
            raise SystemExit(f"标准答案 CSV 缺少表头：{path}")
        for row_number, row in enumerate(reader, 1):
            case_id = str(row.get("case_id") or row.get("id") or "").strip()
            gold_answer = str(
                row.get("gold_answer")
                or row.get("case_answer")
                or row.get("answer")
                or row.get("expected_answer")
                or ""
            ).strip()
            if not case_id:
                raise SystemExit(f"标准答案 CSV 第 {row_number} 行缺少 case_id/id")
            if case_id in answers:
                raise SystemExit(f"标准答案 CSV 存在重复 case_id：{case_id}")
            if not gold_answer:
                raise SystemExit(f"标准答案 CSV 第 {row_number} 行缺少标准答案")
            answers[case_id] = gold_answer

    missing = [case_id for case_id in expected_case_ids if case_id not in answers]
    if missing:
        raise SystemExit("标准答案 CSV 缺少 case_id：" + ", ".join(missing))
    return answers


def validate_unique_probe_ids(records: list[Any]) -> None:
    seen: set[str] = set()
    duplicates: set[str] = set()
    for record in records:
        case_id = record.case.case_id
        if case_id in seen:
            duplicates.add(case_id)
        seen.add(case_id)
    if duplicates:
        raise SystemExit("case CSV 的 case_id 必须唯一：" + ", ".join(sorted(duplicates)))


async def collect_answers(
    records: list[Any],
    *,
    artifact_root: Path,
    timeout_seconds: int,
    model: str,
    reasoning_effort: str,
    runner_config: RunnerConfig,
    concurrency: int = MAX_CASE_CONCURRENCY,
) -> list[GeneratedAnswer]:
    if not 1 <= concurrency <= MAX_CASE_CONCURRENCY:
        raise SystemExit(
            f"--case-concurrency 必须在 1 到 {MAX_CASE_CONCURRENCY} 之间"
        )
    semaphore = asyncio.Semaphore(concurrency)

    async def run_one(index: int, record: Any) -> GeneratedAnswer:
        async with semaphore:
            case = record.case
            case_dir = artifact_root / "answers" / (
                f"{index:03d}_{safe_id(case.case_id)}"
            )
            case_dir.mkdir(parents=True, exist_ok=True)
            result = await run_answer_only_probe(
                case=case,
                case_dir=case_dir,
                stem_prefix="comparison",
                timeout_seconds=timeout_seconds,
                answer_model=model,
                answer_reasoning_effort=reasoning_effort,
                runner_config=runner_config,
            )
            payload = result.get("answer_payload")
            answer = (
                str(payload.get("answer") or "").strip()
                if isinstance(payload, dict)
                else ""
            )
            if result.get("succeeded") is not True or not answer:
                raise RuntimeError(
                    f"case {case.case_id} 归因失败或没有返回 answer；"
                    f"请检查 {case_dir} 下的事件和 stderr 日志"
                )
            return GeneratedAnswer(
                row_number=record.row_number,
                case_id=case.case_id,
                answer=answer,
            )

    tasks = [
        asyncio.create_task(run_one(index, record))
        for index, record in enumerate(records, 1)
    ]
    try:
        # asyncio.gather preserves task-list order even when workers finish out of order.
        return list(await asyncio.gather(*tasks))
    except BaseException:
        for task in tasks:
            if not task.done():
                task.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)
        raise


def write_answers_csv(path: Path, answers: list[GeneratedAnswer]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(
        f".{path.name}.{os.getpid()}.{time.time_ns()}.tmp"
    )
    try:
        with temporary.open("w", encoding="utf-8", newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=["case_id", "answer"])
            writer.writeheader()
            for item in answers:
                writer.writerow({"case_id": item.case_id, "answer": item.answer})
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
    finally:
        temporary.unlink(missing_ok=True)


def comparison_prompt(
    records: list[Any],
    answers: list[GeneratedAnswer],
    gold_answers: dict[str, str],
    *,
    comparison_csv: Path,
    gold_csv: Path,
) -> str:
    candidate_by_id = {item.case_id: item.answer for item in answers}
    rows = [
        {
            "case_id": record.case.case_id,
            "case_prompt": record.case.case_prompt,
            "candidate_answer": candidate_by_id[record.case.case_id],
            "gold_answer": gold_answers[record.case.case_id],
        }
        for record in records
    ]
    payload = json.dumps(rows, ensure_ascii=False, indent=2)
    return f"""
你是 HDL 供应链 case 单次归因效果的独立评分 worker。

任务：
- 对比候选答案文件 `{comparison_csv}` 与标准答案文件 `{gold_csv}`。
- 下方 payload 是宿主机按 case_id 对齐后的两个文件内容，并补充了原始 case_prompt；它是本次评分的完整输入。
- 每个 case 满分 10 分，必须逐个独立评分，并且只输出 schema 要求的 JSON。

统一评分标准（总分 10 分）：
- 关键业务根因与标准答案语义一致：6 分。根因相反、落错业务链路或只复述现象时，本项不得分。
- “源头事实 -> 传导机制 -> 最终影响”因果链完整：2 分。
- 对象值、代码机制、confirmed/pending 边界与标准答案支持程度匹配：1 分。不得因答案写得更长就额外加分，也不得把标准答案没有支持的推测当命中。
- 对业务方表达清楚、能回答用户实际疑问：1 分。

判分约束：
- 以标准答案的业务语义为基准，不做简单关键词匹配；允许同义表达和更完整但不冲突的解释。
- 标准答案没有覆盖、候选答案也缺少可核验证据的新增结论，必须作为 gap 或 unsupported 扣分。
- `excellent` 对应 9-10 分，`good` 对应 7-8.99 分，`partial` 对应 4-6.99 分，`incorrect` 对应 0-3.99 分。
- 输出 cases 必须与输入顺序相同，每个 case_id 恰好出现一次，不得遗漏或新增。
- matched_points、gaps 和 explanation 使用中文，简洁说明评分依据。
- overall_assessment 只总结本次 candidate probe 的表现；不得把它描述为 strict regression、已认证收益或 agent 优化效果。

对齐后的评分输入：
{payload}
""".strip()


async def score_answers(
    records: list[Any],
    answers: list[GeneratedAnswer],
    gold_answers: dict[str, str],
    *,
    comparison_csv: Path,
    gold_csv: Path,
    artifact_root: Path,
    timeout_seconds: int,
    model: str,
    reasoning_effort: str,
    runner_config: RunnerConfig,
) -> dict[str, Any]:
    judge_dir = artifact_root / "judge"
    judge_run = await run_codex_exec(
        prompt=comparison_prompt(
            records,
            answers,
            gold_answers,
            comparison_csv=comparison_csv,
            gold_csv=gold_csv,
        ),
        sandbox="read-only",
        output_schema=DEFAULT_COMPARISON_SCHEMA,
        output_dir=judge_dir,
        stem="comparison_score",
        timeout_seconds=timeout_seconds,
        model=model,
        reasoning_effort=reasoning_effort,
        role="b_evaluation",
        runner_config=runner_config,
        workspace_read_only=True,
    )
    if judge_run.returncode != 0:
        raise RuntimeError(
            f"评分 Codex 会话失败；请检查 {judge_run.stderr_path}"
        )
    payload = parse_json_response(judge_run.final_text)
    raw_cases = payload.get("cases")
    if not isinstance(raw_cases, list):
        raise RuntimeError("评分结果缺少 cases 数组")

    expected_ids = [record.case.case_id for record in records]
    received_ids = [
        str(item.get("case_id") or "")
        for item in raw_cases
        if isinstance(item, dict)
    ]
    if received_ids != expected_ids:
        raise RuntimeError(
            "评分结果 case_id 顺序或集合不正确："
            f"expected={expected_ids}, received={received_ids}"
        )
    return payload


def markdown_cell(value: Any) -> str:
    return str(value or "").replace("|", "\\|").replace("\n", "<br>")


def score_text(value: Any) -> str:
    number = float(value)
    return f"{number:.2f}".rstrip("0").rstrip(".")


def render_score_report(
    payload: dict[str, Any],
    *,
    cases_csv: Path,
    comparison_csv: Path,
    gold_csv: Path,
) -> str:
    cases = payload["cases"]
    scores = [float(item["score"]) for item in cases]
    average = sum(scores) / len(scores) if scores else 0.0
    verdict_labels = {
        "excellent": "优秀",
        "good": "良好",
        "partial": "部分命中",
        "incorrect": "未命中",
    }
    lines = [
        "# 供应链 Probe 单次归因答案对比评分",
        "",
        "> 本报告是候选 probe 的 baseline-only 对比结果，仅衡量本次单次归因答案与标准答案的接近程度，不构成 strict regression 或优化收益认证。",
        "",
        "## 汇总",
        "",
        f"- Case 数：{len(cases)}",
        f"- 平均分：{score_text(average)} / 10",
        f"- 原始 case：`{cases_csv}`",
        f"- 候选答案：`{comparison_csv}`",
        f"- 标准答案：`{gold_csv}`",
        "",
        str(payload.get("overall_assessment") or "").strip(),
        "",
        "| 序号 | case_id | 得分（满分 10） | 结论 | 简评 |",
        "| ---: | --- | ---: | --- | --- |",
    ]
    for index, item in enumerate(cases, 1):
        lines.append(
            "| "
            + " | ".join(
                [
                    str(index),
                    markdown_cell(item["case_id"]),
                    score_text(item["score"]),
                    verdict_labels.get(str(item["verdict"]), str(item["verdict"])),
                    markdown_cell(item["explanation"]),
                ]
            )
            + " |"
        )

    lines.extend(["", "## 逐 Case 明细", ""])
    for item in cases:
        lines.extend(
            [
                f"### {item['case_id']} — {score_text(item['score'])} / 10",
                "",
                str(item["explanation"]).strip(),
                "",
                "命中点：",
                "",
            ]
        )
        matched_points = item.get("matched_points") or []
        lines.extend(
            f"- {point}" for point in (matched_points or ["无明确命中点"])
        )
        lines.extend(["", "主要差距：", ""])
        gaps = item.get("gaps") or []
        lines.extend(f"- {gap}" for gap in (gaps or ["无明显差距"]))
        lines.append("")
    return "\n".join(lines).rstrip() + "\n"


def write_text_atomic(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(
        f".{path.name}.{os.getpid()}.{time.time_ns()}.tmp"
    )
    try:
        with temporary.open("w", encoding="utf-8") as handle:
            handle.write(text)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary, path)
    finally:
        temporary.unlink(missing_ok=True)


def runner_config_from_args(args: argparse.Namespace) -> RunnerConfig:
    return RunnerConfig(
        isolation=args.isolation,
        docker_image=args.docker_image,
        docker_base_image=args.docker_base_image,
        skip_docker_build=args.skip_docker_build,
        codex_home=resolve_codex_home_for_docker(args.codex_home, args.isolation),
        keep_docker_workspaces=args.keep_docker_workspaces,
        docker_workspace_root=args.docker_workspace_root,
    )


async def run_loop(args: argparse.Namespace) -> tuple[Path, Path]:
    if args.limit is not None and args.limit < 1:
        raise SystemExit("--limit 必须大于等于 1")
    if not 1 <= args.case_concurrency <= MAX_CASE_CONCURRENCY:
        raise SystemExit(
            f"--case-concurrency 必须在 1 到 {MAX_CASE_CONCURRENCY} 之间"
        )
    if args.timeout_seconds < 1:
        raise SystemExit("--timeout-seconds 必须大于等于 1")
    resolved_outputs = {
        args.comparison_csv.resolve(): "候选答案 CSV",
        args.score_report.resolve(): "评分报告",
    }
    if len(resolved_outputs) != 2:
        raise SystemExit("--comparison-csv 与 --score-report 必须是不同文件")
    input_paths = {
        args.cases_csv.resolve(): "case CSV",
        args.gold_answers_csv.resolve(): "标准答案 CSV",
    }
    overlap = set(resolved_outputs) & set(input_paths)
    if overlap:
        conflict = next(iter(overlap))
        raise SystemExit(
            f"输出文件不能覆盖输入文件：{resolved_outputs[conflict]} 与 "
            f"{input_paths[conflict]} 都指向 {conflict}"
        )
    if not args.cases_csv.is_file():
        raise SystemExit(f"case CSV 不存在：{args.cases_csv}")
    records = read_probe_case_records(args.cases_csv, limit=args.limit)
    if not records:
        raise SystemExit(f"case CSV 中没有可执行 case：{args.cases_csv}")
    validate_unique_probe_ids(records)
    expected_ids = [record.case.case_id for record in records]
    gold_answers = read_gold_answers(args.gold_answers_csv, expected_ids)
    load_and_validate_output_schema(DEFAULT_COMPARISON_SCHEMA)

    runner_config = runner_config_from_args(args)
    query_proxy: ReadonlyQueryProxy | None = None
    try:
        if runner_config.isolation == "docker":
            ensure_docker_codex_auth(runner_config)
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

        answers = await collect_answers(
            records,
            artifact_root=args.artifact_root,
            timeout_seconds=args.timeout_seconds,
            model=args.model,
            reasoning_effort=args.answer_reasoning_effort,
            runner_config=runner_config,
            concurrency=args.case_concurrency,
        )
        # Hard phase barrier: collect_answers awaits every case task.  The
        # comparison judge must never start from a partial answer set.
        write_answers_csv(args.comparison_csv, answers)
        score_payload = await score_answers(
            records,
            answers,
            gold_answers,
            comparison_csv=args.comparison_csv,
            gold_csv=args.gold_answers_csv,
            artifact_root=args.artifact_root,
            timeout_seconds=args.timeout_seconds,
            model=args.judge_model,
            reasoning_effort=args.judge_reasoning_effort,
            runner_config=runner_config,
        )
        report = render_score_report(
            score_payload,
            cases_csv=args.cases_csv,
            comparison_csv=args.comparison_csv,
            gold_csv=args.gold_answers_csv,
        )
        write_text_atomic(args.score_report, report)
        return args.comparison_csv, args.score_report
    finally:
        if query_proxy is not None:
            query_proxy.__exit__(None, None, None)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "用最多四个独立 Codex 会话并发归因 supply-chain probe，"
            "再用一个独立会话对比标准答案并生成评分报告。"
        )
    )
    parser.add_argument("--cases-csv", type=Path, default=DEFAULT_CASES_CSV)
    parser.add_argument(
        "--gold-answers-csv", type=Path, default=DEFAULT_GOLD_ANSWERS_CSV
    )
    parser.add_argument(
        "--comparison-csv", type=Path, default=DEFAULT_COMPARISON_CSV
    )
    parser.add_argument("--score-report", type=Path, default=DEFAULT_SCORE_REPORT)
    parser.add_argument("--artifact-root", type=Path, default=DEFAULT_ARTIFACT_ROOT)
    parser.add_argument("--limit", type=int, help="仅运行前 N 个 case；默认运行全部")
    parser.add_argument(
        "--case-concurrency",
        type=int,
        default=MAX_CASE_CONCURRENCY,
        help=f"归因会话并发数，默认且最大为 {MAX_CASE_CONCURRENCY}",
    )
    parser.add_argument(
        "--model",
        default=DEFAULT_ATTRIBUTION_MODEL,
        help="单次归因模型，默认 gpt-5.6-terra",
    )
    parser.add_argument(
        "--answer-reasoning-effort",
        choices=("low", "medium", "high", "xhigh", "max"),
        default=DEFAULT_ATTRIBUTION_REASONING_EFFORT,
        help="单次归因推理强度，默认 high",
    )
    parser.add_argument("--judge-model", default=DEFAULT_EVALUATION_MODEL)
    parser.add_argument(
        "--judge-reasoning-effort",
        choices=("low", "medium", "high", "xhigh", "max"),
        default=DEFAULT_EVALUATION_REASONING_EFFORT,
    )
    parser.add_argument(
        "--timeout-seconds", type=int, default=DEFAULT_CODEX_TIMEOUT_SECONDS
    )
    parser.add_argument(
        "--isolation",
        choices=("docker", "process"),
        default=DEFAULT_ISOLATION,
        help="默认 docker，确保归因会话看不到标准答案文件",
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
    comparison_csv, score_report = asyncio.run(run_loop(args))
    print(f"候选答案已写入：{comparison_csv}")
    print(f"评分报告已写入：{score_report}")


if __name__ == "__main__":
    main()
