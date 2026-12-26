from __future__ import annotations

import copy
from pathlib import Path

import pytest

from verification.validators.check_normative_corpus import (
    NormativeCorpusError,
    load_yaml_strict,
    run_corpus_checks,
    validate_documents_manifest,
    validate_rendered_assets,
    validate_rules_and_sequences,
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


def _sample_rule(rule_id: str, doc_ver: str, seq: int) -> dict[str, object]:
    return {
        "rule_id": rule_id,
        "doc_version_id": doc_ver,
        "unit_sequence": seq,
        "scope_classification": "IN_SCOPE_S0",
        "source_origin": {
            "sha256": "a" * 64,
            "official_authenticity_confirmed": True,
            "official_provenance_evidence": "Gaceta Universitaria UNEG 2006",
        },
        "transcription": {
            "status": "VISUALLY_VERIFIED",
            "transcriber": "AN",
            "visual_reviewer": "LT",
            "open_discrepancies": 0,
            "text": "Articulo verificado.",
        },
        "validity_analysis": {"validity_status": "ACTIVE"},
    }


def test_rules_validator_accepts_contiguous_verified_rules() -> None:
    catalog = _load_catalog()
    docs_by_ver = validate_documents_manifest(catalog)["docs_by_version"]
    assert isinstance(docs_by_ver, dict)
    catalog["rules"] = [
        _sample_rule("REG-RCO-ART-001", "RCO_2006_CU-E-03-168", 1),
        _sample_rule("REG-RCO-ART-002", "RCO_2006_CU-E-03-168", 2),
    ]
    assert validate_rules_and_sequences(catalog, docs_by_ver) == 2


@pytest.mark.parametrize(
    ("rules", "match"),
    [
        pytest.param(
            [
                _sample_rule("REG-RCO-ART-001", "RCO_2006_CU-E-03-168", 1),
                _sample_rule("REG-RCO-ART-003", "RCO_2006_CU-E-03-168", 3),
            ],
            "huecos o duplicados numericos",
            id="numeric_gap_in_unit_sequence",
        ),
        pytest.param(
            [_sample_rule("REG-ZZZ-ART-001", "RCO_2006_CU-E-03-168", 1)],
            "prefijo REG-<DOC> no coincide",
            id="undeclared_doc_prefix_in_rule_id",
        ),
        pytest.param(
            [
                {
                    **_sample_rule("REG-RCO-ART-001", "RCO_2006_CU-E-03-168", 1),
                    "transcription": {
                        "status": "VISUALLY_VERIFIED",
                        "transcriber": "AN",
                        "visual_reviewer": "AN",
                        "open_discrepancies": 0,
                        "text": "ok",
                    },
                }
            ],
            "autorrevision OCR prohibida",
            id="ocr_self_review_rejected",
        ),
        pytest.param(
            [
                {
                    **_sample_rule("REG-RCO-ART-001", "RCO_2006_CU-E-03-168", 1),
                    "source_origin": {
                        "sha256": "a" * 64,
                        "official_authenticity_confirmed": True,
                        "official_provenance_evidence": None,
                    },
                }
            ],
            "autenticidad oficial exige sha256 y evidencia",
            id="official_authenticity_without_provenance",
        ),
        pytest.param(
            [
                {
                    **_sample_rule("REG-RCO-ART-001", "RCO_2006_CU-E-03-168", 1),
                    "scope_classification": "REPEALED_BY_RESOLUTION",
                }
            ],
            "bicondicional REPEALED roto",
            id="repealed_biconditional_mismatch",
        ),
    ],
)
def test_rules_validator_rejects_invalid_rules(rules: list[dict[str, object]], match: str) -> None:
    catalog = _load_catalog()
    docs_by_ver = validate_documents_manifest(catalog)["docs_by_version"]
    assert isinstance(docs_by_ver, dict)
    catalog["rules"] = rules
    with pytest.raises(NormativeCorpusError, match=match):
        validate_rules_and_sequences(catalog, docs_by_ver)


def _setup_assets(
    tmp_path: Path, manifest_body: str, png_bytes: bytes = b"\x89PNG\r\n\x1a\nX"
) -> dict[str, dict[str, object]]:
    ver = "RCO_2006_CU-E-03-168"
    img_dir = tmp_path / "docs" / "normativa" / "images" / ver
    tr_dir = tmp_path / "docs" / "normativa" / "transcripts" / ver
    img_dir.mkdir(parents=True)
    tr_dir.mkdir(parents=True)
    for idx in (1, 2):
        (img_dir / f"page-{idx:03d}.png").write_bytes(png_bytes)
        (tr_dir / f"page-{idx:03d}.txt").write_text("Articulo verificado", encoding="utf-8")
    (tr_dir / "ocr-manifest.yaml").write_text(manifest_body, encoding="utf-8")
    return {
        ver: {
            "active": True,
            "scope_phase": "SPRINT_0",
            "physical_pages": 2,
            "scanned_pages": 2,
        }
    }


def test_rendered_assets_validator_accepts_valid_pngs_and_ocr_manifest(tmp_path: Path) -> None:
    manifest = (
        'doc_version_id: "RCO_2006_CU-E-03-168"\n'
        'ocr_engine: "rapidocr==3.10.1"\n'
        'models:\n  - name: "latin_PP-OCRv5_rec_mobile.onnx"\n'
        f'    sha256: "{"b" * 64}"\n'
        'cer_percent: 0.299\nreview_status: "VISUALLY_VERIFIED"\n'
        'transcriber: "AN"\nvisual_reviewer: "LT"\nopen_discrepancies: 0\n'
    )
    docs = _setup_assets(tmp_path, manifest)
    assert validate_rendered_assets(docs, "SPRINT_0", tmp_path) == {"png_pages": 2, "ocr_pages": 2}


@pytest.mark.parametrize(
    ("manifest", "png_bytes", "match"),
    [
        pytest.param(
            'doc_version_id: "RCO_2006_CU-E-03-168"\nocr_engine: "rapidocr"\n'
            f'models:\n  - name: "m.onnx"\n    sha256: "{"b" * 64}"\n'
            'cer_percent: 1.5\nreview_status: "VISUALLY_VERIFIED"\n'
            'transcriber: "AN"\nvisual_reviewer: "LT"\nopen_discrepancies: 0\n',
            b"\x89PNG\r\n\x1a\nX",
            "cer_percent fuera de rango",
            id="cer_above_one_percent",
        ),
        pytest.param(
            'doc_version_id: "RCO_2006_CU-E-03-168"\nocr_engine: "rapidocr"\n'
            f'models:\n  - name: "m.onnx"\n    sha256: "{"b" * 64}"\n'
            'cer_percent: 0.3\nreview_status: "VISUALLY_VERIFIED"\n'
            'transcriber: "AN"\nvisual_reviewer: "AN"\nopen_discrepancies: 0\n',
            b"\x89PNG\r\n\x1a\nX",
            "autorrevision OCR prohibida",
            id="ocr_manifest_self_review",
        ),
        pytest.param(
            'doc_version_id: "RCO_2006_CU-E-03-168"\nocr_engine: "rapidocr"\n'
            f'models:\n  - name: "m.onnx"\n    sha256: "{"b" * 64}"\n'
            'cer_percent: 0.3\nreview_status: "OCR_DRAFT_PENDING_VISUAL_REVIEW"\n'
            'transcriber: "AN"\nvisual_reviewer: null\nopen_discrepancies: 0\n',
            b"version https://git-lfs.github.com/spec/v1\noid sha256:" + b"0" * 64,
            "PNG invalido o puntero LFS",
            id="unresolved_lfs_pointer_png",
        ),
        pytest.param(
            'doc_version_id: "RCO_2006_CU-E-03-168"\nocr_engine: "rapidocr"\n'
            f'models:\n  - name: "m.onnx"\n    sha256: "{"b" * 64}"\n'
            'cer_percent: 0.3\nreview_status: "VISUALLY_VERIFIED"\n'
            'transcriber: "AN"\nvisual_reviewer: "LT"\nopen_discrepancies: 1\n',
            b"\x89PNG\r\n\x1a\nX",
            "discrepancias OCR abiertas",
            id="ocr_manifest_open_discrepancies",
        ),
    ],
)
def test_rendered_assets_validator_rejects_invalid_assets(
    tmp_path: Path, manifest: str, png_bytes: bytes, match: str
) -> None:
    docs = _setup_assets(tmp_path, manifest, png_bytes=png_bytes)
    with pytest.raises(NormativeCorpusError, match=match):
        validate_rendered_assets(docs, "SPRINT_0", tmp_path)


def test_real_rendered_pngs_and_ocr_transcripts_pass_full_validation() -> None:
    result = run_corpus_checks(REPO_ROOT, require_rendered_assets=True)
    assert result["assets"] == {"png_pages": 74, "ocr_pages": 15}
    for ver_id in ("RCO_2006_CU-E-03-168", "ICO_2006_CU-O-04-182"):
        manifest = load_yaml_strict(
            REPO_ROOT / "docs" / "normativa" / "transcripts" / ver_id / "ocr-manifest.yaml"
        )
        assert isinstance(manifest, dict)
        assert manifest["review_status"] == "VISUALLY_VERIFIED"
        assert manifest["transcriber"] != manifest["visual_reviewer"]
        assert manifest["open_discrepancies"] == 0
