from __future__ import annotations

import asyncio
import csv
import sys
from pathlib import Path
from types import SimpleNamespace

import pytest


from caseagent_eval import probe_comparison as loop  # noqa: E402
from caseagent_eval.codex_case_loop import (  # noqa: E402
    ProbeCase,
    ProbeCaseRecord,
    RunnerConfig,
    append_codex_model_options,
)


def probe_record(row_number: int, case_id: str) -> ProbeCaseRecord:
    return ProbeCaseRecord(
        row_number=row_number,
        case=ProbeCase(case_id=case_id, case_prompt=f"prompt-{case_id}"),
    )


def test_read_gold_answers_requires_each_expected_case(tmp_path: Path) -> None:
    path = tmp_path / "answers.csv"
    path.write_text("case_id,gold_answer\na,answer-a\n", encoding="utf-8")

    with pytest.raises(SystemExit, match="缺少 case_id：b"):
        loop.read_gold_answers(path, ["a", "b"])


def test_default_attribution_uses_terra_high_and_fast_mode() -> None:
    args = loop.build_parser().parse_args([])
    command = ["codex", "exec"]

    append_codex_model_options(
        command,
        model=args.model,
        reasoning_effort=args.answer_reasoning_effort,
    )

    assert args.model == "gpt-5.6-terra"
    assert args.answer_reasoning_effort == "high"
    assert 'service_tier="fast"' in command
    assert "features.fast_mode=true" in command


def test_collect_answers_preserves_source_order_and_caps_concurrency(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    active = 0
    maximum_active = 0

    async def fake_run_answer_only_probe(*, case, **_kwargs):
        nonlocal active, maximum_active
        active += 1
        maximum_active = max(maximum_active, active)
        await asyncio.sleep(0.01 if case.case_id == "a" else 0)
        active -= 1
        return {
            "succeeded": True,
            "answer_payload": {"answer": f"answer-{case.case_id}"},
        }

    monkeypatch.setattr(loop, "run_answer_only_probe", fake_run_answer_only_probe)
    records = [probe_record(1, "a"), probe_record(2, "b"), probe_record(3, "c")]

    answers = asyncio.run(
        loop.collect_answers(
            records,
            artifact_root=tmp_path,
            timeout_seconds=10,
            model="test-model",
            reasoning_effort="low",
            runner_config=RunnerConfig(isolation="process"),
            concurrency=2,
        )
    )

    assert [answer.case_id for answer in answers] == ["a", "b", "c"]
    assert [answer.answer for answer in answers] == ["answer-a", "answer-b", "answer-c"]
    assert maximum_active == 2


def test_write_answers_csv_and_render_report(tmp_path: Path) -> None:
    comparison_csv = tmp_path / "testing" / "comparison.csv"
    answers = [
        loop.GeneratedAnswer(1, "a", "first\nanswer"),
        loop.GeneratedAnswer(2, "b", "second answer"),
    ]
    loop.write_answers_csv(comparison_csv, answers)

    with comparison_csv.open("r", encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle))
    assert rows == [
        {"case_id": "a", "answer": "first\nanswer"},
        {"case_id": "b", "answer": "second answer"},
    ]

    report = loop.render_score_report(
        {
            "cases": [
                {
                    "case_id": "a",
                    "score": 8.5,
                    "verdict": "good",
                    "matched_points": ["根因一致"],
                    "gaps": ["对象证据不足"],
                    "explanation": "主体正确",
                },
                {
                    "case_id": "b",
                    "score": 5,
                    "verdict": "partial",
                    "matched_points": [],
                    "gaps": [],
                    "explanation": "只命中部分原因",
                },
            ],
            "overall_assessment": "整体仍有提升空间。",
        },
        cases_csv=tmp_path / "cases.csv",
        comparison_csv=comparison_csv,
        gold_csv=tmp_path / "gold.csv",
    )

    assert "平均分：6.75 / 10" in report
    assert "baseline-only" in report
    assert "| 1 | a | 8.5 | 良好 | 主体正确 |" in report
    assert "- 无明确命中点" in report
    assert "- 无明显差距" in report


def test_score_answers_uses_one_judge_session_and_validates_order(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    calls = []

    async def fake_run_codex_exec(**kwargs):
        calls.append(kwargs)
        final_path = tmp_path / "judge.final.json"
        final_path.write_text(
            '{"cases":['
            '{"case_id":"a","score":9,"verdict":"excellent",'
            '"matched_points":[],"gaps":[],"explanation":"ok"},'
            '{"case_id":"b","score":8,"verdict":"good",'
            '"matched_points":[],"gaps":[],"explanation":"ok"}'
            '],"overall_assessment":"ok"}',
            encoding="utf-8",
        )
        return SimpleNamespace(
            returncode=0,
            final_text=final_path.read_text(encoding="utf-8"),
            stderr_path=str(tmp_path / "judge.stderr"),
        )

    monkeypatch.setattr(loop, "run_codex_exec", fake_run_codex_exec)
    records = [probe_record(1, "a"), probe_record(2, "b")]
    answers = [
        loop.GeneratedAnswer(1, "a", "answer-a"),
        loop.GeneratedAnswer(2, "b", "answer-b"),
    ]

    payload = asyncio.run(
        loop.score_answers(
            records,
            answers,
            {"a": "gold-a", "b": "gold-b"},
            comparison_csv=tmp_path / "comparison.csv",
            gold_csv=tmp_path / "gold.csv",
            artifact_root=tmp_path / "artifacts",
            timeout_seconds=10,
            model="judge",
            reasoning_effort="high",
            runner_config=RunnerConfig(isolation="process"),
        )
    )

    assert [item["case_id"] for item in payload["cases"]] == ["a", "b"]
    assert len(calls) == 1
    assert calls[0]["role"] == "b_evaluation"
    assert "gold-a" in calls[0]["prompt"]


def test_run_loop_starts_judge_only_after_all_answers_and_csv_written(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    cases_csv = tmp_path / "cases.csv"
    cases_csv.write_text(
        "case_id,case_prompt\na,prompt-a\nb,prompt-b\n",
        encoding="utf-8",
    )
    gold_csv = tmp_path / "gold.csv"
    gold_csv.write_text(
        "case_id,gold_answer\na,gold-a\nb,gold-b\n",
        encoding="utf-8",
    )
    comparison_csv = tmp_path / "runtime" / "comparison.csv"
    report_path = tmp_path / "runtime" / "score.md"
    events: list[str] = []

    async def fake_collect_answers(records, **_kwargs):
        events.extend(["answer-a-complete", "answer-b-complete", "all-complete"])
        return [
            loop.GeneratedAnswer(
                record.row_number,
                record.case.case_id,
                f"answer-{record.case.case_id}",
            )
            for record in records
        ]

    async def fake_score_answers(records, answers, _gold_answers, **kwargs):
        assert events[-1] == "all-complete"
        assert kwargs["comparison_csv"].is_file()
        with kwargs["comparison_csv"].open(
            "r", encoding="utf-8", newline=""
        ) as handle:
            written_rows = list(csv.DictReader(handle))
        assert [row["case_id"] for row in written_rows] == ["a", "b"]
        assert [item.case_id for item in answers] == ["a", "b"]
        events.append("judge-started")
        return {
            "cases": [
                {
                    "case_id": record.case.case_id,
                    "score": 8,
                    "verdict": "good",
                    "matched_points": [],
                    "gaps": [],
                    "explanation": "ok",
                }
                for record in records
            ],
            "overall_assessment": "ok",
        }

    monkeypatch.setattr(loop, "collect_answers", fake_collect_answers)
    monkeypatch.setattr(loop, "score_answers", fake_score_answers)
    args = loop.build_parser().parse_args(
        [
            "--cases-csv",
            str(cases_csv),
            "--gold-answers-csv",
            str(gold_csv),
            "--comparison-csv",
            str(comparison_csv),
            "--score-report",
            str(report_path),
            "--artifact-root",
            str(tmp_path / "artifacts"),
            "--isolation",
            "process",
        ]
    )

    asyncio.run(loop.run_loop(args))

    assert events == [
        "answer-a-complete",
        "answer-b-complete",
        "all-complete",
        "judge-started",
    ]
    assert report_path.is_file()
