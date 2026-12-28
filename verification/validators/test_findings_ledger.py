"""Pruebas positivas y negativas de la máquina de 14 estados y calibración de rúbrica."""

from __future__ import annotations

from datetime import date
from pathlib import Path
from typing import Any

import pytest

from verification.validators.check_findings_ledger import (
    ALL_STATES,
    FindingsLedgerError,
    validate_finding_lifecycle,
    validate_ledger,
    validate_rubric_calibration,
)
from verification.validators.check_schema_invariants import _load_accredited_roles

REPO_ROOT = Path(__file__).resolve().parents[2]
RUBRIC_PATH = REPO_ROOT / "audit" / "severity-rubric.yaml"


def _base_finding(state: str, history: list[dict[str, Any]], **extra: Any) -> dict[str, Any]:
    rec: dict[str, Any] = {
        "finding_id": "FND-2026-0001",
        "state": state,
        "severity": "P1_HIGH",
        "evidence_class": "NORMATIVE",
        "exception_renewal_count": 0,
        "exception_granted_date": None,
        "exception_expiry_date": None,
        "exception_approver": None,
        "reopen_reason": None,
        "transition_history": history,
    }
    rec.update(extra)
    return rec


def test_accredited_roles_and_14_states_catalog() -> None:
    roles = _load_accredited_roles(REPO_ROOT)
    assert roles["RI-01"] == "RI" and roles["QA-01"] == "QA"
    assert len(ALL_STATES) == 14


def test_valid_temporary_exception_snapshot_and_remediation_passes() -> None:
    rec = _base_finding(
        "IN_REMEDIATION",
        [
            {
                "previous_state": "DETECTED",
                "new_state": "VALIDATING_EVIDENCE",
                "event": "START_VALIDATION",
            },
            {
                "previous_state": "VALIDATING_EVIDENCE",
                "new_state": "CONFIRMED",
                "event": "CONFIRM_DIRECT",
            },
            {
                "previous_state": "CONFIRMED",
                "new_state": "TEMPORARY_EXCEPTION",
                "event": "GRANT_TEMPORARY_EXCEPTION",
            },
            {
                "previous_state": "TEMPORARY_EXCEPTION",
                "new_state": "IN_REMEDIATION",
                "event": "START_REMEDIATION",
                "exception_granted_date": "2026-12-01",
                "exception_expiry_date": "2026-12-20",
                "exception_approver": "QA-01",
            },
        ],
    )
    assert validate_ledger({"findings": [rec]}, reference_date=date(2026, 12, 15)) == 1


def test_rejects_out_of_table_transition_and_terminal_exit() -> None:
    bad_jump = _base_finding(
        "CLOSED_VERIFIED",
        [{"previous_state": "DETECTED", "new_state": "CLOSED_VERIFIED", "event": "VERIFY_CLOSE"}],
    )
    with pytest.raises(FindingsLedgerError, match="fuera de tabla"):
        validate_finding_lifecycle(bad_jump)

    terminal_exit = _base_finding(
        "REOPENED",
        [{"previous_state": "DUPLICATE", "new_state": "REOPENED", "event": "REOPEN"}],
    )
    with pytest.raises(FindingsLedgerError, match="terminal absorbente"):
        validate_finding_lifecycle(terminal_exit)


def test_rejects_missing_exception_snapshot_and_expired_exception() -> None:
    missing_snap = _base_finding(
        "IN_REMEDIATION",
        [
            {
                "previous_state": "TEMPORARY_EXCEPTION",
                "new_state": "IN_REMEDIATION",
                "event": "START_REMEDIATION",
                "exception_granted_date": "2026-12-01",
                "exception_expiry_date": None,
                "exception_approver": "QA-01",
            }
        ],
    )
    with pytest.raises(FindingsLedgerError, match="sin resguardo"):
        validate_finding_lifecycle(missing_snap)

    expired = _base_finding(
        "IN_REMEDIATION",
        [
            {
                "previous_state": "TEMPORARY_EXCEPTION",
                "new_state": "IN_REMEDIATION",
                "event": "START_REMEDIATION",
                "exception_granted_date": "2026-12-01",
                "exception_expiry_date": "2026-12-10",
                "exception_approver": "QA-01",
            }
        ],
    )
    with pytest.raises(FindingsLedgerError, match="excepción vencida"):
        validate_finding_lifecycle(expired, reference_date=date(2026, 12, 15))


def test_rejects_reopened_from_refuted_or_source_changed_jumping_to_remediation() -> None:
    from_refuted = _base_finding(
        "IN_REMEDIATION",
        [
            {"previous_state": "REFUTED", "new_state": "REOPENED", "event": "REOPEN"},
            {
                "previous_state": "REOPENED",
                "new_state": "IN_REMEDIATION",
                "event": "RESUME_REMEDIATION",
                "reopen_reason": "REGRESSION",
            },
        ],
    )
    with pytest.raises(FindingsLedgerError, match="REFUTED"):
        validate_finding_lifecycle(from_refuted)

    source_changed = _base_finding(
        "IN_REMEDIATION",
        [
            {
                "previous_state": "CLOSED_VERIFIED",
                "new_state": "REOPENED",
                "event": "SOURCE_CHANGED",
            },
            {
                "previous_state": "REOPENED",
                "new_state": "IN_REMEDIATION",
                "event": "RESUME_REMEDIATION",
                "reopen_reason": "SOURCE_CHANGED",
            },
        ],
    )
    with pytest.raises(FindingsLedgerError, match="reopen_reason"):
        validate_finding_lifecycle(source_changed)


def test_rubric_calibration_requires_9_of_10_without_ri() -> None:
    perfect = {
        f"ANC-{i:02d}": sev
        for i, sev in enumerate(
            [
                "P0_CRITICAL",
                "P0_CRITICAL",
                "P0_CRITICAL",
                "P1_HIGH",
                "P1_HIGH",
                "P1_HIGH",
                "P1_HIGH",
                "P2_MEDIUM",
                "P2_MEDIUM",
                "P3_LOW",
            ],
            start=1,
        )
    }
    evals = {"QA": dict(perfect), "LT": dict(perfect), "DBA": dict(perfect)}
    assert validate_rubric_calibration(RUBRIC_PATH, evals) == (10, 10)

    evals["DBA"]["ANC-08"] = "P1_HIGH"
    evals["DBA"]["ANC-09"] = "P1_HIGH"
    with pytest.raises(FindingsLedgerError, match="Calibración insuficiente"):
        validate_rubric_calibration(RUBRIC_PATH, evals)

    with pytest.raises(FindingsLedgerError, match="sin RI"):
        validate_rubric_calibration(RUBRIC_PATH, {**evals, "RI": dict(perfect)})


def test_repo_findings_ledger_is_valid_against_fsm_and_schema() -> None:
    from ruamel.yaml import YAML

    from verification.validators.check_schema_invariants import run_repo_schema_invariants

    repo_root = Path(__file__).resolve().parents[2]
    ledger_path = repo_root / "audit/findings-ledger.yaml"
    assert ledger_path.is_file()
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    payload = yaml.load(ledger_path.read_text(encoding="utf-8"))
    assert validate_ledger(payload) >= 1
    run_repo_schema_invariants(repo_root)
