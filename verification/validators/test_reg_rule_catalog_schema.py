"""Pruebas adversariales para reg-rule-catalog.v1 schema."""

from __future__ import annotations

import copy
import hashlib
import shutil
from pathlib import Path
from typing import Any

import pytest
from ruamel.yaml import YAML

from verification.validators.check_normative_corpus import (
    NormativeCorpusError,
    load_yaml_strict,
    run_corpus_checks,
    validate_catalog_schema,
    validate_rules_and_sequences,
)

DOC = {
    "doc_id": "RPA",
    "doc_version_id": "RPA_2022_CU-O-11-249",
    "resolution_ref": "RESOLUCIÓN Nº CU-O-11-249",
    "issuing_body": "Consejo Universitario UNEG",
    "enactment_date": "2022-06-20",
    "version_status": "ENACTED",
    "supersedes_doc_version_id": None,
    "title": "Reglamento del Personal Académico",
    "pdf_path": "docs/normativa/pdfs/RPA_2022_CU-O-11-249.pdf",
    "sha256": "f6cc44ca07ba2ffc23017325f9978940c6ec18b77b1bf351c7111ceeccfef4f3",
    "physical_pages": 59,
    "scope_phase": "SPRINT_0",
    "expected_primary_units": 202,
    "scanned_pages": 0,
    "active": True,
}

RULE = {
    "rule_id": "REG-RPA-ART-001",
    "doc_version_id": "RPA_2022_CU-O-11-249",
    "unit_sequence": 1,
    "unit_label": "Art. 1",
    "scope_classification": "IN_SCOPE_S0",
    "source_origin": {
        "sha256": "a" * 64,
        "page_start": 1,
        "page_end": 1,
        "official_authenticity_confirmed": True,
        "official_provenance_evidence": "Gaceta Universitaria UNEG",
    },
    "transcription": {
        "method": "NATIVE_PDF_TEXT",
        "status": "NATIVE_EXTRACTED",
        "transcriber": "QA",
        "visual_reviewer": None,
        "open_discrepancies": None,
        "text": "Artículo 1: texto nativo extraído",
    },
    "validity_analysis": {
        "validity_status": "IN_FORCE",
        "amendments_and_diff": None,
        "scope_impact": None,
    },
    "interpretation_and_automation": {
        "summary": "Regla operativa para personal académico",
        "is_operational_extension": False,
        "institutional_decision_id": None,
        "external_law_refs": [],
    },
    "approvals": {"scope_reviewer": "LT", "approved_at": "2026-12-26T12:00:00Z"},
}


def _cat() -> dict[str, Any]:
    return {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "active_scope_phase": "SPRINT_0",
        "documents": [copy.deepcopy(DOC)],
        "rules": [copy.deepcopy(RULE)],
    }


def test_valid_minimal() -> None:
    validate_catalog_schema(_cat())


def test_valid_operational_extension() -> None:
    cat = _cat()
    cat["rules"][0]["interpretation_and_automation"]["is_operational_extension"] = True
    cat["rules"][0]["interpretation_and_automation"]["institutional_decision_id"] = "DEC-01"
    validate_catalog_schema(cat)


def test_valid_repealed_by_resolution() -> None:
    cat = _cat()
    cat["rules"][0]["scope_classification"] = "REPEALED_BY_RESOLUTION"
    cat["rules"][0]["validity_analysis"]["validity_status"] = "REPEALED"
    cat["rules"][0]["validity_analysis"]["amendments_and_diff"] = "Derogada por RPA Art. 198"
    validate_catalog_schema(cat)


def test_real_catalog_loads_and_validates() -> None:
    catalog = load_yaml_strict(Path(__file__).parents[2] / "docs/normativa/rule-catalog.yaml")
    validate_catalog_schema(catalog)


@pytest.mark.parametrize("field,value", [("schema_version", "2.0"), ("repository", "otro-repo")])
def test_invalid_root_fields(field: str, value: str) -> None:
    cat = _cat()
    cat[field] = value
    with pytest.raises(NormativeCorpusError):
        validate_catalog_schema(cat)


def test_extra_property_root_rejected() -> None:
    cat = _cat()
    cat["campo_extra"] = "valor"
    with pytest.raises(NormativeCorpusError):
        validate_catalog_schema(cat)


@pytest.mark.parametrize(
    "path,value",
    [
        (("documents", 0, "enactment_date"), "2026-02-31"),
        (("rules", 0, "approvals", "approved_at"), "2026-02-31T25:99:99Z"),
        (("rules", 0, "unit_label"), "   "),
        (("rules", 0, "interpretation_and_automation", "summary"), "   "),
        (
            ("rules", 0, "interpretation_and_automation", "external_law_refs"),
            ["LOTTT", "LOTTT"],
        ),
    ],
)
def test_invalid_schema_values(path: tuple, value: Any) -> None:
    cat = _cat()
    obj = cat
    for key in path[:-1]:
        obj = obj[key]
    obj[path[-1]] = value
    with pytest.raises(NormativeCorpusError):
        validate_catalog_schema(cat)


def test_authenticity_true_without_evidence_rejected() -> None:
    cat = _cat()
    cat["rules"][0]["source_origin"]["official_authenticity_confirmed"] = True
    cat["rules"][0]["source_origin"]["official_provenance_evidence"] = None
    with pytest.raises(NormativeCorpusError):
        validate_catalog_schema(cat)


@pytest.mark.parametrize(
    ("field", "value"),
    [
        pytest.param("visual_reviewer", None, id="missing_visual_reviewer"),
        pytest.param("text", "  PENDING_PHASE_1_VERIFICATION  ", id="pending_marker_in_text"),
        pytest.param("open_discrepancies", 1, id="nonzero_open_discrepancies"),
    ],
)
def test_visually_verified_constraints_rejected(field: str, value: Any) -> None:
    cat = _cat()
    trans = cat["rules"][0]["transcription"]
    trans["status"] = "VISUALLY_VERIFIED"
    trans["visual_reviewer"] = "LT"
    trans["open_discrepancies"] = 0
    trans[field] = value
    with pytest.raises(NormativeCorpusError, match="catalogo invalido"):
        validate_catalog_schema(cat)


def test_partially_amended_without_diff_rejected() -> None:
    cat = _cat()
    cat["rules"][0]["validity_analysis"]["validity_status"] = "PARTIALLY_AMENDED"
    cat["rules"][0]["validity_analysis"]["amendments_and_diff"] = None
    with pytest.raises(NormativeCorpusError):
        validate_catalog_schema(cat)


@pytest.mark.parametrize(
    "scope,validity", [("REPEALED_BY_RESOLUTION", "IN_FORCE"), ("IN_SCOPE_S0", "REPEALED")]
)
def test_biconditional_broken(scope: str, validity: str) -> None:
    cat = _cat()
    cat["rules"][0]["scope_classification"] = scope
    cat["rules"][0]["validity_analysis"]["validity_status"] = validity
    with pytest.raises(NormativeCorpusError):
        validate_catalog_schema(cat)


@pytest.mark.parametrize("extension,decision_id", [(True, None), (False, "DEC-01")])
def test_operational_extension_mismatch(extension: bool, decision_id: str | None) -> None:
    cat = _cat()
    cat["rules"][0]["interpretation_and_automation"]["is_operational_extension"] = extension
    cat["rules"][0]["interpretation_and_automation"]["institutional_decision_id"] = decision_id
    with pytest.raises(NormativeCorpusError):
        validate_catalog_schema(cat)


def test_duplicate_yaml_key_rejected(tmp_path: Path) -> None:
    yaml_file = tmp_path / "duplicate.yaml"
    yaml_file.write_text("schema_version: '1.0'\nschema_version: '2.0'\n", encoding="utf-8")
    with pytest.raises(NormativeCorpusError, match="YAML invalido"):
        load_yaml_strict(yaml_file)


def test_unknown_institutional_decision_id_rejected() -> None:
    cat = _cat()
    cat["rules"][0]["interpretation_and_automation"]["is_operational_extension"] = True
    cat["rules"][0]["interpretation_and_automation"]["institutional_decision_id"] = "DEC-01"
    docs_by_ver = {"RPA_2022_CU-O-11-249": DOC}
    with pytest.raises(NormativeCorpusError, match="desconocida"):
        validate_rules_and_sequences(cat, docs_by_ver, known_decision_ids={"DEC-02"})


def test_scope_reviewer_equals_transcriber_rejected() -> None:
    cat = _cat()
    cat["rules"][0]["scope_classification"] = "EXCLUDED_S0_SCOPE"
    cat["rules"][0]["approvals"]["scope_reviewer"] = "QA"
    cat["rules"][0]["transcription"]["transcriber"] = "QA"
    docs_by_ver = {"RPA_2022_CU-O-11-249": DOC}
    with pytest.raises(NormativeCorpusError, match="scope_reviewer no debe coincidir"):
        validate_rules_and_sequences(cat, docs_by_ver)


@pytest.mark.parametrize(("start", "end"), [(10, 5), (50, 100)])
def test_invalid_page_range(start: int, end: int) -> None:
    cat = _cat()
    cat["rules"][0]["source_origin"]["page_start"] = start
    cat["rules"][0]["source_origin"]["page_end"] = end
    docs_by_ver = {"RPA_2022_CU-O-11-249": DOC}
    with pytest.raises(NormativeCorpusError, match="paginas fuera de rango"):
        validate_rules_and_sequences(cat, docs_by_ver)


def test_missing_required_document_field_rejected() -> None:
    cat = _cat()
    del cat["documents"][0]["sha256"]
    with pytest.raises(NormativeCorpusError, match="catalogo invalido"):
        validate_catalog_schema(cat)


def test_missing_required_rule_field_rejected() -> None:
    cat = _cat()
    del cat["rules"][0]["unit_label"]
    with pytest.raises(NormativeCorpusError, match="catalogo invalido"):
        validate_catalog_schema(cat)


def test_authenticity_true_missing_sha256_rejected_schema() -> None:
    cat = _cat()
    cat["rules"][0]["source_origin"]["official_authenticity_confirmed"] = True
    cat["rules"][0]["source_origin"]["official_provenance_evidence"] = "Gaceta Universitaria UNEG"
    del cat["rules"][0]["source_origin"]["sha256"]
    with pytest.raises(NormativeCorpusError, match="catalogo invalido"):
        validate_catalog_schema(cat)


def test_sequence_tail_gap_rejected() -> None:
    cat = _cat()
    cat["documents"][0]["expected_primary_units"] = 3
    cat["rules"] = [
        {**copy.deepcopy(RULE), "rule_id": "REG-RPA-ART-001", "unit_sequence": 1},
        {**copy.deepcopy(RULE), "rule_id": "REG-RPA-ART-002", "unit_sequence": 2},
    ]
    docs_by_ver = {"RPA_2022_CU-O-11-249": DOC}
    with pytest.raises(NormativeCorpusError, match="cobertura completa"):
        validate_rules_and_sequences(cat, docs_by_ver, require_complete_coverage=True)


def test_exclusion_scope_requires_non_null_scope_reviewer() -> None:
    cat = _cat()
    cat["rules"][0]["scope_classification"] = "EXCLUDED_S0_SCOPE"
    cat["rules"][0]["approvals"]["scope_reviewer"] = None
    with pytest.raises(NormativeCorpusError, match="catalogo invalido"):
        validate_catalog_schema(cat)
    docs_by_ver = {"RPA_2022_CU-O-11-249": DOC}
    with pytest.raises(NormativeCorpusError, match="exclusion exige scope_reviewer"):
        validate_rules_and_sequences(cat, docs_by_ver)


def _setup_repo_for_run_corpus(
    tmp_path: Path,
    decisions: list[dict[str, Any]] | None = None,
    rules: list[dict[str, Any]] | None = None,
    expected_primary_units: int = 0,
) -> Path:
    pdfs_dir = tmp_path / "docs" / "normativa" / "pdfs"
    pdfs_dir.mkdir(parents=True, exist_ok=True)
    schemas_dir = tmp_path / "audit" / "schemas"
    schemas_dir.mkdir(parents=True, exist_ok=True)

    schema_src = (
        Path(__file__).resolve().parents[2]
        / "audit"
        / "schemas"
        / "reg-rule-catalog.v1.schema.json"
    )
    shutil.copy(schema_src, schemas_dir / "reg-rule-catalog.v1.schema.json")

    pdf_src = (
        Path(__file__).resolve().parents[2]
        / "docs"
        / "normativa"
        / "pdfs"
        / "RPA_2022_CU-O-11-249.pdf"
    )
    pdf_bytes = pdf_src.read_bytes()
    pdf_dst = pdfs_dir / "RPA_2022_CU-O-11-249.pdf"
    pdf_dst.write_bytes(pdf_bytes)
    pdf_sha = hashlib.sha256(pdf_bytes).hexdigest()

    doc: dict[str, Any] = {
        "doc_id": "RPA",
        "doc_version_id": "RPA_2022_CU-O-11-249",
        "resolution_ref": "RESOLUCIÓN Nº CU-O-11-249",
        "issuing_body": "Consejo Universitario UNEG",
        "enactment_date": "2022-06-20",
        "version_status": "ENACTED",
        "supersedes_doc_version_id": None,
        "title": "Reglamento del Personal Académico",
        "pdf_path": "docs/normativa/pdfs/RPA_2022_CU-O-11-249.pdf",
        "sha256": pdf_sha,
        "physical_pages": 59,
        "scope_phase": "SPRINT_0",
        "expected_primary_units": expected_primary_units,
        "scanned_pages": 0,
        "active": True,
    }
    catalog: dict[str, Any] = {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "active_scope_phase": "SPRINT_0",
        "documents": [doc],
        "rules": rules or [],
    }
    cat_path = tmp_path / "docs" / "normativa" / "rule-catalog.yaml"
    cat_path.parent.mkdir(parents=True, exist_ok=True)
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    with open(cat_path, "w", encoding="utf-8") as f:
        yaml.dump(catalog, f)

    if decisions is not None:
        dec_path = tmp_path / "docs" / "normativa" / "institutional-decisions.yaml"
        dec_path.parent.mkdir(parents=True, exist_ok=True)
        dec_data: dict[str, Any] = {"decisions": decisions}
        with open(dec_path, "w", encoding="utf-8") as f:
            yaml.dump(dec_data, f)

    return tmp_path


def test_run_corpus_rejects_dec_99_when_only_dec_01_exists(tmp_path: Path) -> None:
    rule = {
        **copy.deepcopy(RULE),
        "rule_id": "REG-RPA-ART-001",
        "interpretation_and_automation": {
            "summary": "Extensión operativa",
            "is_operational_extension": True,
            "institutional_decision_id": "DEC-99",
            "external_law_refs": [],
        },
    }
    repo = _setup_repo_for_run_corpus(
        tmp_path,
        decisions=[{"decision_id": "DEC-01"}],
        rules=[rule],
        expected_primary_units=1,
    )
    with pytest.raises(NormativeCorpusError, match="DEC-99"):
        run_corpus_checks(repo)


def test_run_corpus_rejects_when_institutional_decisions_missing(tmp_path: Path) -> None:
    rule = {
        **copy.deepcopy(RULE),
        "rule_id": "REG-RPA-ART-001",
        "interpretation_and_automation": {
            "summary": "Extensión operativa",
            "is_operational_extension": True,
            "institutional_decision_id": "DEC-01",
            "external_law_refs": [],
        },
    }
    repo = _setup_repo_for_run_corpus(tmp_path, rules=[rule], expected_primary_units=1)
    with pytest.raises(NormativeCorpusError, match="DEC-01"):
        run_corpus_checks(repo)


def test_run_corpus_accepts_dec_01_when_declared(tmp_path: Path) -> None:
    rule = {
        **copy.deepcopy(RULE),
        "rule_id": "REG-RPA-ART-001",
        "interpretation_and_automation": {
            "summary": "Extensión operativa",
            "is_operational_extension": True,
            "institutional_decision_id": "DEC-01",
            "external_law_refs": [],
        },
    }
    repo = _setup_repo_for_run_corpus(
        tmp_path,
        decisions=[{"decision_id": "DEC-01"}],
        rules=[rule],
        expected_primary_units=1,
    )
    run_corpus_checks(repo)


def test_run_corpus_rejects_missing_document_coverage(tmp_path: Path) -> None:
    rule = {**copy.deepcopy(RULE), "rule_id": "REG-RPA-ART-001"}
    repo = _setup_repo_for_run_corpus(
        tmp_path,
        rules=[rule],
        expected_primary_units=2,
    )
    with pytest.raises(NormativeCorpusError, match="cobertura completa"):
        run_corpus_checks(repo, require_complete_coverage=True)


def test_complete_coverage_skips_inactive_document_in_active_phase() -> None:
    cat = _cat()
    cat["documents"][0]["active"] = False
    cat["documents"][0]["expected_primary_units"] = 2
    docs_by_ver = {"RPA_2022_CU-O-11-249": cat["documents"][0]}
    assert validate_rules_and_sequences(cat, docs_by_ver, require_complete_coverage=True) == 1
    cat["rules"] = []
    assert validate_rules_and_sequences(cat, docs_by_ver, require_complete_coverage=True) == 0
