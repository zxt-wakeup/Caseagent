from __future__ import annotations

import pytest

from caseagent.attribution import fifo_coverage as fifo


def test_actual_deduction_includes_sales_collect_and_discard():
    result = fifo.evaluate_fifo_coverage(
        expiry_qty=7,
        preceding_qty=2,
        expired_qty=1,
        sales_deduction=3.65,
        collect_deduction=0,
        discard_deduction=3.51318,
        reported_actual_deduction=7.16318,
        reported_coverage_sufficient=False,
    )

    assert result["actual_deduction"] == pytest.approx(7.16318)
    assert result["fifo_coverage_sufficient"] is False
    assert result["fifo_not_followed"] is False
    assert result["reason_code"] == "insufficient_deduction_not_fifo_proof"


def test_insufficient_total_deduction_is_not_fifo_proof():
    result = fifo.evaluate_fifo_coverage(
        expiry_qty=7,
        preceding_qty=2,
        expired_qty=1,
        sales_deduction=3,
        collect_deduction=1,
        discard_deduction=0.5,
    )

    assert result["fifo_coverage_sufficient"] is False
    assert result["fifo_not_followed"] is False
    assert result["reason_code"] == "insufficient_deduction_not_fifo_proof"


def test_coverage_without_expired_remainder_stays_unconfirmed():
    result = fifo.evaluate_fifo_coverage(
        expiry_qty=7,
        preceding_qty=0,
        sales_deduction=7,
        collect_deduction=0,
        discard_deduction=0,
    )

    assert result["fifo_coverage_sufficient"] is True
    assert result["fifo_not_followed"] is None
    assert result["reason_code"] == "coverage_sufficient_needs_expired_remainder"


def test_validator_rejects_reported_total_that_omits_components():
    with pytest.raises(fifo.FifoCoverageError, match="must equal"):
        fifo.validate_evidence(
            {
                "rows": [
                    {
                        "expiry_date": "20260715",
                        "expiry_qty": 7,
                        "preceding_qty": 0,
                        "expired_qty": 1,
                        "sales_deduction": 3.65,
                        "collect_deduction": 1,
                        "discard_deduction": 2.51318,
                        "actual_deduction": 3.65,
                        "fifo_coverage_sufficient": False,
                    }
                ]
            }
        )
