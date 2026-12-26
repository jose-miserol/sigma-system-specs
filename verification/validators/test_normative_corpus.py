from __future__ import annotations

import copy
from pathlib import Path

import pytest

from verification.validators.check_normative_corpus import (
    NormativeCorpusError,
    load_yaml_strict,
    run_corpus_checks,
    validate_documents_manifest,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
CATALOG_PATH = REPO_ROOT / "docs" / "normativa" / "rule-catalog.yaml"


def _load_catalog() -> dict[str, object]:
    data = load_yaml_strict(CATALOG_PATH)
    assert isinstance(data, dict)
    return copy.deepcopy(data)


def test_real_rule_catalog_manifest_passes_with_dynamic_sprint0_totals() -> None:
    result = run_corpus_checks(REPO_ROOT)
    assert result["active_scope_phase"] == "SPRINT_0"
    assert result["active_denominator"] == 276
    assert result["active_scanned_pages"] == 15


def test_dynamic_denominator_recalculates_when_adding_document() -> None:
    catalog = _load_catalog()
    docs = catalog["documents"]
    assert isinstance(docs, list)
    docs.append(
        {
            "doc_id": "RNE",
            "doc_version_id": "RNE_2026_CU-O-01-010",
            "resolution_ref": "RESOLUCIÓN Nº CU-O-01-010",
            "issuing_body": "Consejo Universitario UNEG",
            "enactment_date": "2026-01-15",
            "version_status": "ENACTED",
            "supersedes_doc_version_id": None,
            "title": "Reglamento Normativo de Prueba",
            "pdf_path": "docs/normativa/pdfs/RNE_2026_CU-O-01-010.pdf",
            "sha256": "b" * 64,
            "physical_pages": 4,
            "scope_phase": "SPRINT_0",
            "expected_primary_units": 12,
            "scanned_pages": 2,
            "active": True,
        }
    )
    result = validate_documents_manifest(catalog)
    assert result["active_denominator"] == 288
    assert result["active_scanned_pages"] == 17


@pytest.mark.parametrize(
    ("mutate", "match"),
    [
        pytest.param(
            lambda c: c["documents"].append(copy.deepcopy(c["documents"][0])),
            "colision de doc_version_id",
            id="duplicate_doc_version_id",
        ),
        pytest.param(
            lambda c: c["documents"][0].__setitem__(
                "supersedes_doc_version_id", "RPA_2022_CU-O-11-249"
            ),
            "ciclo en supersedes_doc_version_id",
            id="self_cycle_in_supersedes",
        ),
        pytest.param(
            lambda c: (
                c["documents"][0].__setitem__("supersedes_doc_version_id", "RCO_2006_CU-E-03-168"),
                c["documents"][1].__setitem__("supersedes_doc_version_id", "RPA_2022_CU-O-11-249"),
            ),
            "ciclo en supersedes_doc_version_id",
            id="two_node_cycle_in_supersedes",
        ),
        pytest.param(
            lambda c: c["documents"][4].__setitem__("active", True),
            "DRAFT_UNRATIFIED no puede estar active=true",
            id="active_unratified_draft",
        ),
        pytest.param(
            lambda c: c["documents"][4].__setitem__("resolution_ref", "CU-O-01-001"),
            "DRAFT_UNRATIFIED requiere resolution_ref y enactment_date null",
            id="unratified_draft_with_resolution_ref",
        ),
        pytest.param(
            lambda c: c["documents"][0].__setitem__("enactment_date", "2026-02-31"),
            "fecha calendario invalida",
            id="impossible_enactment_date",
        ),
        pytest.param(
            lambda c: c["documents"][0].__setitem__("doc_id", "ZZZ"),
            "prefijo no coincide",
            id="doc_id_mismatch_with_version_id",
        ),
        pytest.param(
            lambda c: c["documents"][1].__setitem__("scanned_pages", 99),
            "scanned_pages fuera de rango",
            id="scanned_pages_exceeds_physical_pages",
        ),
    ],
)
def test_manifest_rejects_invalid_documents(mutate, match: str) -> None:
    catalog = _load_catalog()
    mutate(catalog)
    with pytest.raises(NormativeCorpusError, match=match):
        validate_documents_manifest(catalog)


def test_manifest_rejects_sha256_mismatch_against_disk_pdf() -> None:
    catalog = _load_catalog()
    docs = catalog["documents"]
    assert isinstance(docs, list)
    docs[0]["sha256"] = "0" * 64
    with pytest.raises(NormativeCorpusError, match="hash SHA-256"):
        validate_documents_manifest(catalog, repo_root=REPO_ROOT)
