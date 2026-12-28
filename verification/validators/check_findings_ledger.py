"""Validador de la máquina formal de 14 estados de findings-ledger.yaml y calibración de rúbrica."""

from __future__ import annotations

from datetime import date
from pathlib import Path
from typing import Any

from ruamel.yaml import YAML

ACTIVE_STATES = frozenset(
    {
        "DETECTED",
        "VALIDATING_EVIDENCE",
        "IN_REFUTATION",
        "INSTITUTIONAL_DECISION",
        "INCONCLUSIVE",
        "CONFIRMED",
        "TEMPORARY_EXCEPTION",
        "IN_REMEDIATION",
        "REMEDIATED_PENDING_VERIFICATION",
        "REOPENED",
    }
)
CLOSED_REOPENABLE_STATES = frozenset({"REFUTED", "CLOSED_VERIFIED"})
TERMINAL_ABSORBING_STATES = frozenset({"DISCARDED_NO_EVIDENCE", "DUPLICATE"})
ALL_STATES = ACTIVE_STATES | CLOSED_REOPENABLE_STATES | TERMINAL_ABSORBING_STATES

DIRECT_REMEDIATION_REASONS = frozenset({"VERIFICATION_FAILURE", "REGRESSION", "EXCEPTION_EXPIRED"})
REVALIDATION_REASONS = frozenset({"SOURCE_CHANGED", "NEW_EVIDENCE"})

ALLOWED_TRANSITIONS: dict[tuple[str, str], frozenset[str]] = {
    ("DETECTED", "START_VALIDATION"): frozenset({"VALIDATING_EVIDENCE"}),
    ("DETECTED", "MARK_DUPLICATE"): frozenset({"DUPLICATE"}),
    ("DETECTED", "DISCARD_NO_EVIDENCE"): frozenset({"DISCARDED_NO_EVIDENCE"}),
    ("VALIDATING_EVIDENCE", "SEND_TO_REFUTATION"): frozenset({"IN_REFUTATION"}),
    ("VALIDATING_EVIDENCE", "ESCALATE_DECISION"): frozenset({"INSTITUTIONAL_DECISION"}),
    ("VALIDATING_EVIDENCE", "CONFIRM_DIRECT"): frozenset({"CONFIRMED"}),
    ("VALIDATING_EVIDENCE", "DISCARD_NO_EVIDENCE"): frozenset({"DISCARDED_NO_EVIDENCE"}),
    ("IN_REFUTATION", "REFUTER_CONFIRMED"): frozenset({"CONFIRMED"}),
    ("IN_REFUTATION", "REFUTER_REFUTED"): frozenset({"REFUTED"}),
    ("IN_REFUTATION", "REFUTER_INCONCLUSIVE"): frozenset({"INCONCLUSIVE"}),
    ("IN_REFUTATION", "MAX_TOOL_TURNS_EXCEEDED"): frozenset({"INCONCLUSIVE"}),
    ("INCONCLUSIVE", "HUMAN_CONFIRM"): frozenset({"CONFIRMED"}),
    ("INCONCLUSIVE", "HUMAN_REFUTE"): frozenset({"REFUTED"}),
    ("INCONCLUSIVE", "ESCALATE_DECISION"): frozenset({"INSTITUTIONAL_DECISION"}),
    ("INSTITUTIONAL_DECISION", "UNEG_RATIFIED"): frozenset({"CONFIRMED", "REFUTED"}),
    ("INSTITUTIONAL_DECISION", "UNEG_PROVISIONALLY_ENDORSED"): frozenset({"CONFIRMED", "REFUTED"}),
    ("INSTITUTIONAL_DECISION", "UNEG_REVOKED"): frozenset({"CONFIRMED"}),
    ("CONFIRMED", "START_REMEDIATION"): frozenset({"IN_REMEDIATION"}),
    ("CONFIRMED", "GRANT_TEMPORARY_EXCEPTION"): frozenset({"TEMPORARY_EXCEPTION"}),
    ("TEMPORARY_EXCEPTION", "START_REMEDIATION"): frozenset({"IN_REMEDIATION"}),
    ("TEMPORARY_EXCEPTION", "RENEW_EXCEPTION"): frozenset({"TEMPORARY_EXCEPTION"}),
    ("TEMPORARY_EXCEPTION", "EXCEPTION_EXPIRED"): frozenset({"REOPENED"}),
    ("IN_REMEDIATION", "SUBMIT_REMEDIATION"): frozenset({"REMEDIATED_PENDING_VERIFICATION"}),
    ("IN_REMEDIATION", "ABANDON_REMEDIATION"): frozenset({"TEMPORARY_EXCEPTION", "CONFIRMED"}),
    ("IN_REMEDIATION", "EXCEPTION_EXPIRED"): frozenset({"REOPENED"}),
    ("REMEDIATED_PENDING_VERIFICATION", "VERIFY_CLOSE"): frozenset({"CLOSED_VERIFIED"}),
    ("REMEDIATED_PENDING_VERIFICATION", "VERIFICATION_FAILED"): frozenset({"REOPENED"}),
    ("REMEDIATED_PENDING_VERIFICATION", "EXCEPTION_EXPIRED"): frozenset({"REOPENED"}),
    ("CLOSED_VERIFIED", "REOPEN"): frozenset({"REOPENED"}),
    ("REFUTED", "REOPEN"): frozenset({"REOPENED"}),
    ("REOPENED", "RESUME_REMEDIATION"): frozenset({"IN_REMEDIATION"}),
    ("REOPENED", "REVALIDATE_EVIDENCE"): frozenset({"VALIDATING_EVIDENCE"}),
}

# SOURCE_CHANGED: activos -> VALIDATING_EVIDENCE; cerrados reabribles -> REOPENED
for _st in ACTIVE_STATES:
    ALLOWED_TRANSITIONS[(_st, "SOURCE_CHANGED")] = frozenset({"VALIDATING_EVIDENCE"})
for _st in CLOSED_REOPENABLE_STATES:
    ALLOWED_TRANSITIONS[(_st, "SOURCE_CHANGED")] = frozenset({"REOPENED"})
ALLOWED_TRANSITIONS[("TEMPORARY_EXCEPTION", "SOURCE_CHANGED")] = frozenset({"REOPENED"})


class FindingsLedgerError(ValueError):
    """Error lanzado al violar la máquina formal de 14 estados o la calibración de rúbrica."""


def _parse_iso_date(val: Any, label: str) -> date:
    if not isinstance(val, str):
        raise FindingsLedgerError(f"{label}: fecha inválida ({val!r})")
    try:
        return date.fromisoformat(val)
    except ValueError as exc:
        raise FindingsLedgerError(f"{label}: fecha ISO inválida ({val!r})") from exc


def validate_finding_lifecycle(
    finding: dict[str, Any], *, reference_date: date | None = None
) -> None:
    """Valida transiciones, partición REOPENED y resguardo TEMPORARY_EXCEPTION."""
    fid = str(finding.get("finding_id", "<unknown>"))
    state = finding.get("state")
    if state not in ALL_STATES:
        raise FindingsLedgerError(f"{fid}: estado fuera del catálogo de 14 estados ({state!r})")

    history = finding.get("transition_history")
    if not isinstance(history, list):
        raise FindingsLedgerError(f"{fid}: 'transition_history' debe ser una lista")

    last_closed_before_reopen: str | None = None
    last_exception_expiry: date | None = None
    renewal_count = int(finding.get("exception_renewal_count") or 0)
    if renewal_count not in (0, 1):
        raise FindingsLedgerError(
            f"{fid}: exception_renewal_count debe ser 0 o 1 (actual={renewal_count})"
        )

    for idx, step in enumerate(history):
        if not isinstance(step, dict):
            raise FindingsLedgerError(f"{fid}: transition_history[{idx}] debe ser mapeo")
        prev_st = step.get("previous_state")
        new_st = step.get("new_state")
        event = step.get("event")
        if prev_st in TERMINAL_ABSORBING_STATES:
            raise FindingsLedgerError(
                f"{fid}: estado terminal absorbente '{prev_st}' no admite transiciones salientes"
            )
        allowed = ALLOWED_TRANSITIONS.get((str(prev_st), str(event)))
        if not allowed or new_st not in allowed:
            raise FindingsLedgerError(
                f"{fid}: transición fuera de tabla ({prev_st}, {event}) -> {new_st}"
            )
        if prev_st in CLOSED_REOPENABLE_STATES and new_st == "REOPENED":
            last_closed_before_reopen = str(prev_st)

        # Resguardo obligatorio de campos de excepción al salir de TEMPORARY_EXCEPTION
        if prev_st == "TEMPORARY_EXCEPTION":
            for req in ("exception_granted_date", "exception_expiry_date", "exception_approver"):
                if not step.get(req):
                    raise FindingsLedgerError(
                        f"{fid}: transición desde TEMPORARY_EXCEPTION sin resguardo de '{req}'"
                    )
            granted = _parse_iso_date(step["exception_granted_date"], f"{fid}.granted")
            expiry = _parse_iso_date(step["exception_expiry_date"], f"{fid}.expiry")
            if expiry < granted:
                raise FindingsLedgerError(f"{fid}: exception_expiry_date < exception_granted_date")
            last_exception_expiry = expiry

        # Partición obligatoria de REOPENED
        if prev_st == "REOPENED" and new_st == "IN_REMEDIATION":
            reason = step.get("reopen_reason") or finding.get("reopen_reason")
            if last_closed_before_reopen == "REFUTED":
                raise FindingsLedgerError(
                    f"{fid}: hallazgo reabierto desde REFUTED debe pasar a VALIDATING_EVIDENCE"
                )
            if reason not in DIRECT_REMEDIATION_REASONS:
                raise FindingsLedgerError(
                    f"{fid}: REOPENED -> IN_REMEDIATION requiere reopen_reason en "
                    f"{sorted(DIRECT_REMEDIATION_REASONS)} (actual={reason!r})"
                )

    if history and history[-1].get("new_state") != state:
        raise FindingsLedgerError(
            f"{fid}: estado actual '{state}' diverge del último transition_history "
            f"'{history[-1].get('new_state')}'"
        )

    # Control de excepción temporal en estado raíz y caducidad
    if state == "TEMPORARY_EXCEPTION":
        if finding.get("severity") != "P1_HIGH":
            raise FindingsLedgerError(f"{fid}: TEMPORARY_EXCEPTION solo permitida en P1_HIGH")
        if (
            finding.get("evidence_class") == "SECURITY"
            or finding.get("defect_type") == "DEADLOCK"
            or finding.get("decision_class") == "CLASS_3_FLOW_BLOCKING"
        ):
            raise FindingsLedgerError(
                f"{fid}: TEMPORARY_EXCEPTION prohibida en SECURITY/DEADLOCK/CLASS_3"
            )
        for req in ("exception_granted_date", "exception_expiry_date", "exception_approver"):
            if not finding.get(req):
                raise FindingsLedgerError(f"{fid}: TEMPORARY_EXCEPTION requiere '{req}' no nulo")
        granted_root = _parse_iso_date(finding["exception_granted_date"], f"{fid}.granted")
        last_exception_expiry = _parse_iso_date(finding["exception_expiry_date"], f"{fid}.expiry")
        max_days = 42 if renewal_count == 1 else 21
        if (last_exception_expiry - granted_root).days > max_days:
            raise FindingsLedgerError(
                f"{fid}: duración de TEMPORARY_EXCEPTION excede límite ({max_days} días)"
            )
    else:
        for field in ("exception_granted_date", "exception_expiry_date", "exception_approver"):
            if finding.get(field) is not None:
                raise FindingsLedgerError(
                    f"{fid}: '{field}' debe ser null fuera de TEMPORARY_EXCEPTION"
                )

    if (
        reference_date is not None
        and last_exception_expiry is not None
        and state in {"TEMPORARY_EXCEPTION", "IN_REMEDIATION", "REMEDIATED_PENDING_VERIFICATION"}
        and last_exception_expiry < reference_date
    ):
        raise FindingsLedgerError(
            f"{fid}: excepción vencida ({last_exception_expiry}) requiere transición "
            "EXCEPTION_EXPIRED -> REOPENED"
        )


def validate_ledger(payload: dict[str, Any], *, reference_date: date | None = None) -> int:
    findings = payload.get("findings")
    if not isinstance(findings, list):
        raise FindingsLedgerError("findings-ledger debe declarar lista 'findings'")
    for rec in findings:
        if not isinstance(rec, dict):
            raise FindingsLedgerError("Cada elemento de 'findings' debe ser un mapeo")
        validate_finding_lifecycle(rec, reference_date=reference_date)
    return len(findings)


def validate_rubric_calibration(
    rubric_path: Path, evaluations: dict[str, dict[str, str]]
) -> tuple[int, int]:
    """Verifica acuerdo exacto >= 9/10 entre QA, LT y DBA sobre los 10 casos ancla."""
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    rubric = yaml.load(rubric_path.read_text(encoding="utf-8"))
    gate = rubric["calibration_gate"]
    arbiters = list(gate["arbiters"])
    if "RI" in evaluations or any(a not in evaluations for a in arbiters):
        raise FindingsLedgerError(
            f"Calibración de rúbrica requiere exactamente árbitros {arbiters} (sin RI)"
        )
    anchors = rubric["anchors"]
    exact_matches = 0
    for anchor in anchors:
        aid = anchor["id"]
        votes = {evaluations[arb].get(aid) for arb in arbiters}
        if len(votes) == 1 and next(iter(votes)) == anchor["expected_severity"]:
            exact_matches += 1
    if exact_matches < int(gate["min_exact_agreement"]):
        raise FindingsLedgerError(
            f"Calibración insuficiente: {exact_matches}/{len(anchors)} "
            f"(requerido >= {gate['min_exact_agreement']}/{len(anchors)})"
        )
    return exact_matches, len(anchors)
