#!/usr/bin/env python3
"""Validate and evaluate FIFO coverage evidence for expiry cases."""

from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from typing import Any


DEFAULT_TOLERANCE = 1e-6
FIFO_FIELDS = (
    "expiry_date",
    "expiry_qty",
    "preceding_qty",
    "expired_qty",
    "sales_deduction",
    "collect_deduction",
    "discard_deduction",
    "actual_deduction",
    "fifo_coverage_sufficient",
)


class FifoCoverageError(ValueError):
    """Raised when FIFO coverage inputs are missing or internally inconsistent."""


def nonnegative_number(value: Any, *, field: str) -> float:
    if isinstance(value, bool):
        raise FifoCoverageError(f"{field} must be a non-negative number.")
    try:
        number = float(value)
    except (TypeError, ValueError) as exc:
        raise FifoCoverageError(f"{field} must be a non-negative number.") from exc
    if not math.isfinite(number) or number < 0:
        raise FifoCoverageError(f"{field} must be a non-negative number.")
    return number


def parse_bool(value: Any, *, field: str) -> bool:
    if isinstance(value, bool):
        return value
    text = str(value).strip().casefold()
    if text in {"1", "true", "y", "yes"}:
        return True
    if text in {"0", "false", "n", "no"}:
        return False
    raise FifoCoverageError(f"{field} must be a boolean.")


def evaluate_fifo_coverage(
    *,
    expiry_qty: Any,
    preceding_qty: Any | None = None,
    sales_deduction: Any,
    collect_deduction: Any,
    discard_deduction: Any,
    expired_qty: Any | None = None,
    reported_actual_deduction: Any | None = None,
    reported_coverage_sufficient: Any | None = None,
    tolerance: float = DEFAULT_TOLERANCE,
) -> dict[str, Any]:
    """Return the deterministic FIFO coverage decision for one expiry batch."""

    if tolerance < 0:
        raise FifoCoverageError("tolerance must be non-negative.")
    expiry = nonnegative_number(expiry_qty, field="expiry_qty")
    sales = nonnegative_number(sales_deduction, field="sales_deduction")
    collect = nonnegative_number(collect_deduction, field="collect_deduction")
    discard = nonnegative_number(discard_deduction, field="discard_deduction")
    actual = sales + collect + discard

    if reported_actual_deduction is not None:
        reported_actual = nonnegative_number(
            reported_actual_deduction, field="actual_deduction"
        )
        if not math.isclose(actual, reported_actual, abs_tol=tolerance, rel_tol=0):
            raise FifoCoverageError(
                "actual_deduction must equal sales_deduction + "
                "collect_deduction + discard_deduction."
            )

    preceding = (
        nonnegative_number(preceding_qty, field="preceding_qty")
        if preceding_qty is not None
        else None
    )
    required_deduction = preceding + expiry if preceding is not None else None
    coverage_sufficient = (
        actual + tolerance >= required_deduction
        if required_deduction is not None
        else False
    )
    if reported_coverage_sufficient is not None:
        reported_coverage = parse_bool(
            reported_coverage_sufficient, field="fifo_coverage_sufficient"
        )
        if reported_coverage != coverage_sufficient:
            raise FifoCoverageError(
                "fifo_coverage_sufficient does not match actual_deduction >= preceding_qty + expiry_qty."
            )

    expired = None
    fifo_not_followed = None
    reason_code = "missing_preceding_batch_qty" if preceding is None else (
        "coverage_sufficient_needs_expired_remainder"
        if coverage_sufficient
        else "insufficient_deduction_not_fifo_proof"
    )
    if expired_qty is not None:
        expired = nonnegative_number(expired_qty, field="expired_qty")
        fifo_not_followed = (
            coverage_sufficient and expired > tolerance if preceding is not None else None
        )
        if fifo_not_followed:
            reason_code = "fifo_not_followed"
        elif expired <= tolerance:
            reason_code = "no_expired_remainder"

    return {
        "expiry_qty": expiry,
        "preceding_qty": preceding,
        "required_deduction": required_deduction,
        "sales_deduction": sales,
        "collect_deduction": collect,
        "discard_deduction": discard,
        "actual_deduction": actual,
        "fifo_coverage_sufficient": coverage_sufficient,
        "expired_qty": expired,
        "fifo_not_followed": fifo_not_followed,
        "reason_code": reason_code,
    }


def validate_evidence(query_payload: dict[str, Any]) -> dict[str, Any]:
    """Validate standardized FIFO summary rows in a readonly query artifact."""

    rows = query_payload.get("rows")
    if not isinstance(rows, list) or not rows:
        raise FifoCoverageError("FIFO coverage evidence must contain at least one row.")

    evaluations: list[dict[str, Any]] = []
    for index, row in enumerate(rows):
        if not isinstance(row, dict):
            raise FifoCoverageError("FIFO coverage rows must be objects.")
        missing = [field for field in FIFO_FIELDS if field not in row]
        if missing:
            raise FifoCoverageError(
                f"FIFO coverage row {index} is missing fields: {', '.join(missing)}"
            )
        evaluation = evaluate_fifo_coverage(
            expiry_qty=row["expiry_qty"],
            preceding_qty=row["preceding_qty"],
            sales_deduction=row["sales_deduction"],
            collect_deduction=row["collect_deduction"],
            discard_deduction=row["discard_deduction"],
            expired_qty=row["expired_qty"],
            reported_actual_deduction=row["actual_deduction"],
            reported_coverage_sufficient=row["fifo_coverage_sufficient"],
        )
        evaluations.append(
            {
                "expiry_date": str(row["expiry_date"]),
                **evaluation,
            }
        )

    return {"ok": True, "rows": evaluations}


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Evaluate whether actual deductions covered the earliest expiry batch."
    )
    parser.add_argument("--expiry-qty", required=True)
    parser.add_argument("--preceding-qty")
    parser.add_argument("--sales-deduction", required=True)
    parser.add_argument("--collect-deduction", required=True)
    parser.add_argument("--discard-deduction", required=True)
    parser.add_argument("--expired-qty")
    parser.add_argument("--actual-deduction")
    parser.add_argument("--coverage-sufficient")
    parser.add_argument("--output")
    return parser


def main() -> int:
    args = build_parser().parse_args()
    result = evaluate_fifo_coverage(
        expiry_qty=args.expiry_qty,
        preceding_qty=args.preceding_qty,
        sales_deduction=args.sales_deduction,
        collect_deduction=args.collect_deduction,
        discard_deduction=args.discard_deduction,
        expired_qty=args.expired_qty,
        reported_actual_deduction=args.actual_deduction,
        reported_coverage_sufficient=args.coverage_sufficient,
    )
    rendered = json.dumps(result, ensure_ascii=False, indent=2)
    if args.output:
        Path(args.output).write_text(rendered + "\n", encoding="utf-8")
    else:
        print(rendered)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
