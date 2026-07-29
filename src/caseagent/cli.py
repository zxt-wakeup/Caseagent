#!/usr/bin/env python3
"""Stable command-line entrypoint for CaseAgent."""

from __future__ import annotations

import argparse
from collections.abc import Callable

from caseagent.attribution import (
    case_workflow,
    dispatch_case,
    evidence_ledger,
    phase_context_packet,
    readonly_query,
    route_hint,
    validate_case_profile,
    validate_knowledge_coverage,
)
from caseagent.integrations import feishu
from caseagent.integrations.dataworks import schedule as dataworks_schedule
from caseagent.integrations.dataworks import sync as dataworks_sync


Command = Callable[[list[str] | None], int]


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="caseagent",
        description="Run CaseAgent attribution workflows through stable commands.",
    )
    parser.add_argument(
        "component",
        choices=(
            "case",
            "dispatch",
            "profile",
            "route",
            "query",
            "evidence",
            "phase-context",
            "knowledge-check",
            "feishu",
            "dataworks-sync",
            "dataworks-schedule",
        ),
    )
    parser.add_argument("arguments", nargs=argparse.REMAINDER)
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    commands: dict[str, Command] = {
        "case": case_workflow.main,
        "dispatch": dispatch_case.main,
        "profile": validate_case_profile.main,
        "route": route_hint.main,
        "query": readonly_query.main,
        "evidence": evidence_ledger.main,
        "phase-context": phase_context_packet.main,
        "knowledge-check": validate_knowledge_coverage.main,
        "feishu": feishu.main,
        "dataworks-sync": dataworks_sync.main,
        "dataworks-schedule": dataworks_schedule.main,
    }
    return commands[args.component](args.arguments)


if __name__ == "__main__":
    raise SystemExit(main())
