"""Suite integral de los 8 JSON Schemas Draft 2020-12 y matriz mínima negativa."""

from __future__ import annotations

import copy
import json
from pathlib import Path
from typing import Any

import pytest
from jsonschema import Draft202012Validator, FormatChecker
from referencing import Registry, Resource
from ruamel.yaml import YAML
from ruamel.yaml.constructor import DuplicateKeyError

from verification.validators.check_institutional_decisions import (
    InstitutionalDecisionsError,
    validate_decisions_rules,
)
from verification.validators.check_normative_corpus import (
    NormativeCorpusError,
    validate_documents_manifest,
    validate_rules_and_sequences,
)
from verification.validators.check_schema_invariants import (
    SchemaInvariantError,
    validate_build_blockers_invariants,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
SCHEMAS_DIR = REPO_ROOT / "audit/schemas"
EXPECTED_SCHEMAS = (
    "finding-envelope.v1.schema.json",
    "refutation-verdict.v1.schema.json",
    "findings-ledger.v1.schema.json",
    "build-blockers.v1.schema.json",
    "reg-rule-catalog.v1.schema.json",
    "institutional-decisions.v1.schema.json",
    "traceability-matrix.v1.schema.json",
    "rule-matrix.v1.schema.json",
)
HEX64 = "a" * 64
SHA40 = "b" * 40


def _validator(fname: str) -> Draft202012Validator:
    checker = FormatChecker()
    assert "date-time" in checker.checkers and "date" in checker.checkers
    reg = Registry()
    for name in EXPECTED_SCHEMAS:
        doc = json.loads((SCHEMAS_DIR / name).read_text(encoding="utf-8"))
        reg = reg.with_resource(doc["$id"], Resource.from_contents(doc))
    schema = json.loads((SCHEMAS_DIR / fname).read_text(encoding="utf-8"))
    return Draft202012Validator(schema, registry=reg, format_checker=checker)


def _run_meta(role: str = "MICROAUDITOR", trace: str | None = None) -> dict[str, Any]:
    return {
        "run_id": "run-001",
        "agent_role": role,
        "agent_instance_id": "worker-01",
        "prompt_template_id": "prompt-a",
        "prompt_version": "1.0",
        "executed_at": "2026-12-28T10:00:00Z",
        "corpus_commit_sha": SHA40,
        "source_corpus_sha256": HEX64,
        "ruleset_version": "1.0",
        "schema_version_validated": "1.0",
        "model_provider": "nvidia",
        "model_id": "nemotron-3.5-super",
        "input_artifact_count": 2,
        "output_artifact_count": 1,
        "token_estimate": 500,
        "latency_ms": 1200,
        "trace_id": "trace-001",
        "untrusted_data_hash": HEX64,
        "nonce": "nonce-abc",
        "tool_trace_ref": trace,
    }


def _evidence(
    cls: str = "NORMATIVE",
    method: str = "DOCUMENTARY",
    status: str = "NOT_EXECUTED",
    repro: dict[str, Any] | None = None,
    test_id: str | None = None,
) -> dict[str, Any]:
    return {
        "evidence_class": cls,
        "verification_method": method,
        "execution_status": status,
        "normative_citation": "RPA Art. 43" if cls == "NORMATIVE" else None,
        "technical_evidence": None if cls == "NORMATIVE" else "pgTAP failed",
        "reproducibility": repro,
        "test_id": test_id,
    }


def _valid_envelope() -> dict[str, Any]:
    item = {
        "target_artifact": "canonical/fsm.yaml",
        "defect_description": "Transición faltante",
        "evidence_status": "OBSERVED",
        "suggested_decision_class": "NOT_APPLICABLE",
        "evidence": _evidence(),
    }
    return {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "run_metadata": _run_meta("MICROAUDITOR", None),
        "envelope_status": "FINDINGS_DETECTED",
        "findings": [item],
    }


def _valid_refutation() -> dict[str, Any]:
    return {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "finding_id": "FND-2026-0001",
        "run_metadata": _run_meta("REFUTER", "traces/run-001.json"),
        "verdict": "CONFIRMED",
        "severity": "P1_HIGH",
        "decision_class": "NOT_APPLICABLE",
        "affected_owner_artifacts": ["canonical/fsm.yaml"],
        "rationale": "Verificado contra RPA Art. 43.",
        "evidence": _evidence(),
        "verified_artifact_hashes": [{"file": "canonical/fsm.yaml", "sha256": HEX64}],
        "context_audit_manifest": {
            "inspected_files": ["canonical/fsm.yaml"],
            "executed_queries": ["read"],
        },
    }


def _valid_ledger() -> dict[str, Any]:
    rec = {
        "finding_id": "FND-2026-0001",
        "state": "DETECTED",
        "severity": "PENDING_CALIBRATION",
        "evidence_class": "NORMATIVE",
        "evidence_status": "OBSERVED",
        "defect_description": "Posible antinomia",
        "finding_author": "QA-01",
        "corroboration_reviewer": None,
        "patch_author": None,
        "closure_reviewer": None,
        "remediation_pr": None,
        "closure_test_id": None,
        "reopen_reason": None,
        "is_deadlock_or_db_integrity": False,
        "decision_class": "NOT_APPLICABLE",
        "exception_granted_date": None,
        "exception_expiry_date": None,
        "exception_approver": None,
        "exception_renewal_count": 0,
        "evidence": _evidence(),
        "transition_history": [],
    }
    return {"schema_version": "1.0", "repository": "sigma-system-specs", "findings": [rec]}


def _valid_blockers() -> dict[str, Any]:
    blk = {
        "blocker_id": "BLK-001",
        "status": "DEFERRED_DEC",
        "severity": "P1_HIGH",
        "description": "Bloqueado hasta ratificación",
        "source_file": "canonical/fsm.yaml",
        "source_line": 12,
        "requires_institutional_decision": True,
        "institutional_decision_id": "DEC-01",
    }
    return {"schema_version": "1.0", "repository": "sigma-system-specs", "blockers": [blk]}


def test_format_checker_meta_schemas_and_v1_branding() -> None:
    assert {"date-time", "date"}.issubset(FormatChecker().checkers)
    for fname in EXPECTED_SCHEMAS:
        raw = (SCHEMAS_DIR / fname).read_text(encoding="utf-8")
        schema = json.loads(raw)
        Draft202012Validator.check_schema(schema)
        assert schema["$schema"] == "https://json-schema.org/draft/2020-12/schema"
        assert fname in schema["$id"]
        assert schema["properties"]["schema_version"]["const"] == "1.0"
        assert schema["properties"]["repository"]["const"] == "sigma-system-specs"
    assert (
        len(
            json.loads((SCHEMAS_DIR / EXPECTED_SCHEMAS[0]).read_text(encoding="utf-8"))["$defs"][
                "run_metadata"
            ]["properties"]
        )
        == 20
    )


def test_strict_yaml_1_2_rejects_duplicate_keys_and_validates_real_artifacts() -> None:
    y = YAML(typ="safe", pure=True)
    y.version = (1, 2)
    y.allow_duplicate_keys = False
    with pytest.raises(DuplicateKeyError):
        y.load('a: "1"\na: "2"\n')
    for schema_name, rel_path in (
        ("traceability-matrix.v1.schema.json", "canonical/traceability.yaml"),
        ("institutional-decisions.v1.schema.json", "docs/normativa/institutional-decisions.yaml"),
        ("reg-rule-catalog.v1.schema.json", "docs/normativa/rule-catalog.yaml"),
    ):
        payload = y.load((REPO_ROOT / rel_path).read_text(encoding="utf-8"))
        _validator(schema_name).validate(payload)


def test_positive_payloads_for_new_schemas() -> None:
    _validator("finding-envelope.v1.schema.json").validate(_valid_envelope())
    _validator("refutation-verdict.v1.schema.json").validate(_valid_refutation())
    _validator("findings-ledger.v1.schema.json").validate(_valid_ledger())
    _validator("build-blockers.v1.schema.json").validate(_valid_blockers())


_ENVELOPE_NEG: list[tuple[str, Any]] = [
    (
        "impossible-date",
        lambda d: d["run_metadata"].update({"executed_at": "2026-02-31T25:99:99Z"}),
    ),
    ("blank-desc", lambda d: d["findings"][0].update({"defect_description": "   "})),
    ("ok-with-findings", lambda d: d.update({"envelope_status": "OK"})),
    (
        "findings-with-class3",
        lambda d: d["findings"][0].update({"suggested_decision_class": "CLASS_3_FLOW_BLOCKING"}),
    ),
    (
        "inst-dec-without-class",
        lambda d: d.update({"envelope_status": "INSTITUTIONAL_DECISION_REQUIRED"}),
    ),
    ("llm-reproduced", lambda d: d["findings"][0].update({"evidence_status": "REPRODUCED"})),
    (
        "llm-sql-method",
        lambda d: d["findings"][0]["evidence"].update({"verification_method": "SQL_UNIT_TEST"}),
    ),
    (
        "normative-null-cite",
        lambda d: d["findings"][0]["evidence"].update({"normative_citation": None}),
    ),
    ("dup-findings", lambda d: d["findings"].append(copy.deepcopy(d["findings"][0]))),
]


@pytest.mark.parametrize(("cid", "mut"), _ENVELOPE_NEG, ids=[c[0] for c in _ENVELOPE_NEG])
def test_finding_envelope_negatives(cid: str, mut: Any) -> None:
    assert cid
    payload = _valid_envelope()
    mut(payload)
    assert list(_validator("finding-envelope.v1.schema.json").iter_errors(payload))


_REFUTATION_NEG: list[tuple[str, Any]] = [
    ("wrong-role", lambda d: d["run_metadata"].update({"agent_role": "MICROAUDITOR"})),
    ("null-trace", lambda d: d["run_metadata"].update({"tool_trace_ref": None})),
    ("confirmed-no-artifacts", lambda d: d.update({"affected_owner_artifacts": []})),
    (
        "refuted-with-artifacts",
        lambda d: d.update({"verdict": "REFUTED", "severity": "NOT_APPLICABLE"}),
    ),
    ("inconclusive-p1", lambda d: d.update({"verdict": "INCONCLUSIVE", "severity": "P1_HIGH"})),
    (
        "inst-dec-na",
        lambda d: d.update({"verdict": "INSTITUTIONAL_DECISION", "severity": "NOT_APPLICABLE"}),
    ),
]


@pytest.mark.parametrize(("cid", "mut"), _REFUTATION_NEG, ids=[c[0] for c in _REFUTATION_NEG])
def test_refutation_verdict_negatives(cid: str, mut: Any) -> None:
    assert cid
    payload = _valid_refutation()
    mut(payload)
    assert list(_validator("refutation-verdict.v1.schema.json").iter_errors(payload))


_LEDGER_NEG: list[tuple[str, Any]] = [
    ("reproduced-doc", lambda d: d["findings"][0].update({"evidence_status": "REPRODUCED"})),
    (
        "reproduced-sql-no-testid",
        lambda d: d["findings"][0].update(
            {
                "evidence_status": "REPRODUCED",
                "evidence": _evidence(
                    "STRUCTURAL",
                    "SQL_UNIT_TEST",
                    "FAILED",
                    {
                        "command": "pg_prove",
                        "environment": "pg15",
                        "expected_result": "0",
                        "actual_result": "1",
                    },
                    None,
                ),
            }
        ),
    ),
    (
        "invalid-reopen-reason",
        lambda d: d["findings"][0].update({"state": "REOPENED", "reopen_reason": "CUSTOM"}),
    ),
    (
        "temp-exc-security",
        lambda d: d["findings"][0].update(
            {
                "state": "TEMPORARY_EXCEPTION",
                "severity": "P1_HIGH",
                "evidence_class": "SECURITY",
                "exception_granted_date": "2026-12-01",
                "exception_expiry_date": "2026-12-15",
                "exception_approver": "QA-02",
            }
        ),
    ),
    ("temp-exc-renewal-2", lambda d: d["findings"][0].update({"exception_renewal_count": 2})),
    (
        "history-temp-exc-null-snapshot",
        lambda d: d["findings"][0]["transition_history"].append(
            {
                "previous_state": "TEMPORARY_EXCEPTION",
                "new_state": "IN_REMEDIATION",
                "event": "START_FIX",
                "actor": "LT-01",
                "timestamp": "2026-12-28T10:00:00Z",
                "exception_granted_date": None,
                "exception_expiry_date": None,
                "exception_approver": None,
            }
        ),
    ),
    ("detected-dirty-patch", lambda d: d["findings"][0].update({"patch_author": "DEV-01"})),
]


@pytest.mark.parametrize(("cid", "mut"), _LEDGER_NEG, ids=[c[0] for c in _LEDGER_NEG])
def test_findings_ledger_negatives(cid: str, mut: Any) -> None:
    assert cid
    payload = _valid_ledger()
    mut(payload)
    assert list(_validator("findings-ledger.v1.schema.json").iter_errors(payload))


def test_blockers_traceability_decisions_and_catalog_negatives() -> None:
    b1 = _valid_blockers()
    b1["blockers"][0]["institutional_decision_id"] = None
    assert list(_validator("build-blockers.v1.schema.json").iter_errors(b1))
    b2 = _valid_blockers()
    b2["blockers"][0]["status"] = "OPEN"
    assert list(_validator("build-blockers.v1.schema.json").iter_errors(b2))

    y = YAML(typ="safe", pure=True)
    trc = y.load((REPO_ROOT / "canonical/traceability.yaml").read_text(encoding="utf-8"))
    trc_bad = copy.deepcopy(trc)
    trc_bad["links"][0]["semantic_review_status"] = "UNREVIEWED"
    trc_bad["links"][0]["independent_reviewer"] = "RI-01"
    assert list(_validator("traceability-matrix.v1.schema.json").iter_errors(trc_bad))
    trc_rej = copy.deepcopy(trc)
    trc_rej["links"][0].update(
        {"semantic_review_status": "REJECTED", "independent_reviewer": "RI-01"}
    )
    assert list(_validator("traceability-matrix.v1.schema.json").iter_errors(trc_rej))

    decs_raw = y.load(
        (REPO_ROOT / "docs/normativa/institutional-decisions.yaml").read_text(encoding="utf-8")
    )
    known_decs = {d["decision_id"] for d in decs_raw["decisions"]}
    validate_build_blockers_invariants(_valid_blockers(), known_decision_ids=known_decs)
    b_missing = _valid_blockers()
    b_missing["blockers"][0]["institutional_decision_id"] = "DEC-999"
    with pytest.raises(SchemaInvariantError):
        validate_build_blockers_invariants(b_missing, known_decision_ids=known_decs)

    for an, qa, ri in (
        ("AN-01", "AN-01", "RI-01"),
        ("RI-01", "QA-01", "RI-01"),
        ("AN-01", "RI-01", "RI-01"),
    ):
        decs = copy.deepcopy(decs_raw)
        decs["decisions"][0]["reclassification_history"] = [
            {
                "previous_class": "CLASS_3_FLOW_BLOCKING",
                "new_class": "CLASS_2_PROVISIONAL_APPROVAL",
                "normative_justification": "Justificación normativa con más de veinte caracteres.",
                "an_signer": an,
                "qa_signer": qa,
                "ri_reviewer": ri,
            }
        ]
        with pytest.raises(InstitutionalDecisionsError):
            validate_decisions_rules(decs)

    cat = y.load((REPO_ROOT / "docs/normativa/rule-catalog.yaml").read_text(encoding="utf-8"))
    docs_index = validate_documents_manifest(cat)
    cat["rules"][0]["rule_id"] = "REG-ZZZ-ART-001"
    with pytest.raises(NormativeCorpusError):
        validate_rules_and_sequences(cat, docs_index)


def _rule_entry(rule_id: str = "REG-RPA-ART-041", **overrides: Any) -> dict[str, Any]:
    base: dict[str, Any] = {
        "rule_id": rule_id,
        "coverage_status": "IMPLEMENTED",
        "rationale": "Regla cubierta en modelo de datos y transición EFSM.",
        "tables": ["solicitud_ascenso"],
        "columns": ["solicitud_ascenso.categoria_destino"],
        "stories": ["HU-ASC-01"],
        "openapi_operations": ["postAscensosSolicitudes"],
        "fsm_transitions": ["ASC-T01"],
        "rbac_permissions": ["ascenso:registrar_solicitud"],
        "ux_routes": ["/ascenso"],
        "decision_refs": [],
        "external_refs": [],
        "amendment_note": None,
    }
    base.update(overrides)
    return base


def _valid_rule_matrix() -> dict[str, Any]:
    return {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "rules": [
            _rule_entry("REG-RPA-ART-041"),
            _rule_entry(
                "REG-RPA-ART-143",
                coverage_status="PARTIALLY_IMPLEMENTED_SENIORITY_ONLY",
                tables=["historial_situacion_docente"],
                columns=[],
                stories=[],
                openapi_operations=[],
                fsm_transitions=[],
                rbac_permissions=[],
                ux_routes=[],
            ),
            _rule_entry(
                "REG-RPA-ART-005",
                coverage_status="BLOCKED_BY_DECISION",
                tables=[],
                columns=[],
                stories=[],
                openapi_operations=[],
                fsm_transitions=[],
                rbac_permissions=[],
                ux_routes=[],
                decision_refs=["DEC-01"],
            ),
            _rule_entry(
                "REG-RPA-ART-088",
                coverage_status="EXTERNAL_LAW_BOUNDARY",
                tables=[],
                columns=[],
                stories=[],
                openapi_operations=[],
                fsm_transitions=[],
                rbac_permissions=[],
                ux_routes=[],
                external_refs=["EXT-CRBV"],
            ),
            _rule_entry(
                "REG-RPA-PRE-001",
                coverage_status="DECLARATIVE_NO_SOFTWARE_FLOW",
                tables=[],
                columns=[],
                stories=[],
                openapi_operations=[],
                fsm_transitions=[],
                rbac_permissions=[],
                ux_routes=[],
            ),
            _rule_entry(
                "REG-RPA-ART-106",
                coverage_status="OUT_OF_SPRINT0_SCOPE",
                tables=[],
                columns=[],
                stories=[],
                openapi_operations=[],
                fsm_transitions=[],
                rbac_permissions=[],
                ux_routes=[],
            ),
        ],
    }


def test_rule_matrix_schema_positive() -> None:
    _validator("rule-matrix.v1.schema.json").validate(_valid_rule_matrix())


_RULE_MATRIX_NEG: list[tuple[str, Any]] = [
    ("invalid-status", lambda d: d["rules"][0].update({"coverage_status": "UNKNOWN"})),
    (
        "implemented-empty-artifacts",
        lambda d: d["rules"][0].update(
            {
                "tables": [],
                "columns": [],
                "stories": [],
                "openapi_operations": [],
                "fsm_transitions": [],
                "rbac_permissions": [],
                "ux_routes": [],
            }
        ),
    ),
    ("seniority-with-fsm", lambda d: d["rules"][1].update({"fsm_transitions": ["ASC-T01"]})),
    ("blocked-without-dec", lambda d: d["rules"][2].update({"decision_refs": []})),
    ("external-without-ext", lambda d: d["rules"][3].update({"external_refs": []})),
    ("out-of-scope-with-table", lambda d: d["rules"][5].update({"tables": ["tramite"]})),
    ("qualified-table-rejected", lambda d: d["rules"][0].update({"tables": ["sigma_core.x"]})),
    ("bad-column-format", lambda d: d["rules"][0].update({"columns": ["solo_tabla"]})),
    ("extra-property", lambda d: d["rules"][0].update({"unexpected": True})),
    ("blank-amendment-note", lambda d: d["rules"][0].update({"amendment_note": "   "})),
]


@pytest.mark.parametrize(("cid", "mut"), _RULE_MATRIX_NEG, ids=[c[0] for c in _RULE_MATRIX_NEG])
def test_rule_matrix_schema_negatives(cid: str, mut: Any) -> None:
    assert cid
    payload = _valid_rule_matrix()
    mut(payload)
    assert list(_validator("rule-matrix.v1.schema.json").iter_errors(payload))
