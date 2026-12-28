"""Pruebas positivas y negativas de invariantes cruzados para esquemas v1."""

from __future__ import annotations

import copy
import json
from pathlib import Path
from typing import Any

import pytest
from ruamel.yaml import YAML

from verification.validators.check_referential_integrity import (
    ReferentialIntegrityError,
    run_checks,
)
from verification.validators.check_schema_invariants import (
    SchemaInvariantError,
    validate_build_blockers_invariants,
    validate_findings_ledger_invariants,
    validate_refutation_verdict_invariants,
)
from verification.validators.test_referential_integrity import _seed_mini_repo
from verification.validators.test_schemas import (
    _valid_blockers,
    _valid_ledger,
    _valid_refutation,
)

ROLES = {"QA-01": "QA", "QA-02": "QA", "RI-01": "RI", "DEV-01": "LT"}


def test_cross_field_invariants_accept_valid_closures_and_payloads() -> None:
    for sev, reviewer in (
        ("P0_CRITICAL", "RI-01"),
        ("P1_HIGH", "RI-01"),
        ("P2_MEDIUM", "QA-02"),
        ("P3_LOW", "QA-02"),
    ):
        led = _valid_ledger()
        led["findings"][0].update(
            {
                "severity": sev,
                "patch_author": "DEV-01",
                "closure_reviewer": reviewer,
                "exception_approver": "QA-02",
            }
        )
        validate_findings_ledger_invariants(led, role_of=ROLES.__getitem__)
    validate_refutation_verdict_invariants(_valid_refutation(), served_files={"canonical/fsm.yaml"})
    validate_build_blockers_invariants(_valid_blockers(), known_decision_ids={"DEC-01"})


_LEDGER_INVARIANT_NEG: list[tuple[str, Any]] = [
    (
        "evidence-class-mismatch",
        lambda d: d["findings"][0]["evidence"].update({"evidence_class": "SECURITY"}),
    ),
    (
        "author-equals-corroborator",
        lambda d: d["findings"][0].update({"corroboration_reviewer": "QA-01"}),
    ),
    (
        "patch-equals-closure",
        lambda d: d["findings"][0].update(
            {"patch_author": "RI-01", "closure_reviewer": "RI-01", "severity": "P1_HIGH"}
        ),
    ),
    (
        "p0-closed-by-qa",
        lambda d: d["findings"][0].update(
            {"patch_author": "DEV-01", "closure_reviewer": "QA-02", "severity": "P0_CRITICAL"}
        ),
    ),
    (
        "p2-closed-by-ri",
        lambda d: d["findings"][0].update(
            {"patch_author": "DEV-01", "closure_reviewer": "RI-01", "severity": "P2_MEDIUM"}
        ),
    ),
    (
        "exception-approver-not-qa",
        lambda d: d["findings"][0].update({"exception_approver": "RI-01"}),
    ),
]


@pytest.mark.parametrize(
    ("cid", "mut"), _LEDGER_INVARIANT_NEG, ids=[c[0] for c in _LEDGER_INVARIANT_NEG]
)
def test_findings_ledger_invariants_reject_violations(cid: str, mut: Any) -> None:
    assert cid
    led = _valid_ledger()
    mut(led)
    with pytest.raises(SchemaInvariantError):
        validate_findings_ledger_invariants(led, role_of=ROLES.__getitem__)


def test_refutation_verdict_rejects_duplicate_paths_and_parity_drift() -> None:
    ref = _valid_refutation()
    ref_dup = copy.deepcopy(ref)
    ref_dup["verified_artifact_hashes"].append({"file": "canonical/fsm.yaml", "sha256": "d" * 64})
    with pytest.raises(SchemaInvariantError, match="duplicadas"):
        validate_refutation_verdict_invariants(ref_dup, served_files={"canonical/fsm.yaml"})
    with pytest.raises(SchemaInvariantError):
        validate_refutation_verdict_invariants(ref, served_files={"canonical/rbac.yaml"})
    ref_extra_inspected = copy.deepcopy(ref)
    ref_extra_inspected["context_audit_manifest"]["inspected_files"].append("canonical/rbac.yaml")
    with pytest.raises(SchemaInvariantError):
        validate_refutation_verdict_invariants(
            ref_extra_inspected, served_files={"canonical/fsm.yaml"}
        )


def test_run_checks_propagates_schema_invariants_and_rejects_unaccredited_qa(
    tmp_path: Path,
) -> None:
    repo = _seed_mini_repo(tmp_path)
    (repo / "docs/normativa/institutional-decisions.yaml").write_text(
        'schema_version: "1.0"\nrepository: "sigma-system-specs"\n'
        'decisions:\n  - decision_id: "DEC-01"\n',
        encoding="utf-8",
    )
    (repo / "verification/integration-e2e").mkdir(parents=True)
    (repo / "verification/integration-e2e/build-blockers.json").write_text(
        json.dumps(_valid_blockers()), encoding="utf-8"
    )
    (repo / "audit/refutations").mkdir(parents=True)
    (repo / "audit/accredited-roles.yaml").write_text(
        'actors:\n  QA-01: "QA"\n  QA-02: "QA"\n  RI-01: "RI"\n  DEV-01: "LT"\n',
        encoding="utf-8",
    )
    (repo / "traces").mkdir(parents=True)
    (repo / "traces/run-001.json").write_text(
        json.dumps({"served_files": ["canonical/fsm.yaml"]}), encoding="utf-8"
    )
    (repo / "audit/refutations/r1.json").write_text(
        json.dumps(_valid_refutation()), encoding="utf-8"
    )
    with (repo / "audit/findings-ledger.yaml").open("w", encoding="utf-8") as fh:
        YAML(typ="safe", pure=True).dump(_valid_ledger(), fh)
    run_checks(repo)

    impostor_led = _valid_ledger()
    impostor_led["findings"][0]["exception_approver"] = "QA-IMPOSTOR"
    with (repo / "audit/findings-ledger.yaml").open("w", encoding="utf-8") as fh:
        YAML(typ="safe", pure=True).dump(impostor_led, fh)
    with pytest.raises(ReferentialIntegrityError, match="acreditado como QA"):
        run_checks(repo)
