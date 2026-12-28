"""Pruebas positivas y negativas para verification/validators/generate_docs.py."""

from __future__ import annotations

from pathlib import Path

import pytest

from verification.validators.generate_docs import (
    CSV_FILENAME,
    DEFAULT_GENERATED_DIR,
    DEFAULT_TRACE_PATH,
    MD_FILENAME,
    RULE_CSV_FILENAME,
    RULE_MD_FILENAME,
    GenerateDocsError,
    generate_matrix,
    generate_rule_matrix,
    main,
    verify_generated_docs,
    write_generated_docs,
)


def test_real_generated_docs_match_bit_for_bit() -> None:
    verify_generated_docs(DEFAULT_TRACE_PATH, DEFAULT_GENERATED_DIR)
    assert main(["--check"]) == 0


def test_generate_and_verify_with_links_and_exceptions(tmp_path: Path) -> None:
    trace = tmp_path / "traceability.yaml"
    trace.write_text(
        """schema_version: "1.0"
repository: sigma-system-specs
links:
  - link_id: TRC-002
    source_artifact: canonical/rbac.yaml
    target_artifact: canonical/fsm.yaml
    source_hash: "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    target_hash: "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    criticality: CRITICAL
    semantic_review_status: VERIFIED
    author: LT-01
    independent_reviewer: RI-01
    rejection_finding_id: null
    test_ids: ["T-01"]
    rationale: "Prueba con pipe | escapado"
coverage_exceptions:
  - exception_id: EXC-001
    target_artifact: canonical/internal.yaml
    exception_type: INTERNAL_NO_CRUD
    justification: "Solo uso interno"
    requester: LT-01
    approver: QA-01
    approved_at: "2026-12-28T10:00:00Z"
""",
        encoding="utf-8",
    )
    gen_dir = tmp_path / "generated"
    md_path, csv_path = write_generated_docs(trace, gen_dir)
    assert md_path.name == MD_FILENAME and csv_path.name == CSV_FILENAME
    assert "Prueba con pipe \\| escapado" in md_path.read_text(encoding="utf-8")
    assert "EXC-001" in csv_path.read_text(encoding="utf-8")
    verify_generated_docs(trace, gen_dir)


def test_detects_manual_edit_and_missing_generated_file(tmp_path: Path) -> None:
    gen_dir = tmp_path / "generated"
    md_path, csv_path = write_generated_docs(DEFAULT_TRACE_PATH, gen_dir)

    md_path.write_text(md_path.read_text(encoding="utf-8") + "<!-- edit -->\n", encoding="utf-8")
    with pytest.raises(GenerateDocsError, match="Edición manual"):
        verify_generated_docs(DEFAULT_TRACE_PATH, gen_dir)

    write_generated_docs(DEFAULT_TRACE_PATH, gen_dir)
    csv_path.unlink()
    with pytest.raises(GenerateDocsError, match="Falta"):
        verify_generated_docs(DEFAULT_TRACE_PATH, gen_dir)


def test_deterministic_sorting_by_record_id() -> None:
    data = {
        "links": [
            {"link_id": "TRC-010", "source_artifact": "a", "target_artifact": "b"},
            {"link_id": "TRC-001", "source_artifact": "c", "target_artifact": "d"},
        ],
        "coverage_exceptions": [],
    }
    md, csv_text = generate_matrix(data)
    assert md.index("TRC-001") < md.index("TRC-010")
    assert csv_text.index("TRC-001") < csv_text.index("TRC-010")


def test_generates_and_verifies_four_views_when_rule_matrix_exists(tmp_path: Path) -> None:
    trace = tmp_path / "traceability.yaml"
    trace.write_text(DEFAULT_TRACE_PATH.read_text(encoding="utf-8"), encoding="utf-8")
    rm = tmp_path / "rule-matrix.yaml"
    rm.write_text(
        """schema_version: "1.0"
repository: sigma-system-specs
rules:
  - rule_id: REG-RPA-ART-041
    coverage_status: IMPLEMENTED
    rationale: "Cubierta | completa"
    tables: ["solicitud_ascenso"]
    columns: []
    stories: ["HU-ASC-01"]
    openapi_operations: []
    fsm_transitions: ["ASC-T01"]
    rbac_permissions: []
    ux_routes: []
    decision_refs: []
    external_refs: []
    amendment_note: null
""",
        encoding="utf-8",
    )
    gen_dir = tmp_path / "generated"
    write_generated_docs(trace, gen_dir)
    assert (gen_dir / RULE_MD_FILENAME).is_file() and (gen_dir / RULE_CSV_FILENAME).is_file()
    verify_generated_docs(trace, gen_dir)
    md, csv_txt = generate_rule_matrix({"rules": [{"rule_id": "REG-B"}, {"rule_id": "REG-A"}]})
    assert md.index("REG-A") < md.index("REG-B") and csv_txt.index("REG-A") < csv_txt.index("REG-B")
    (gen_dir / RULE_MD_FILENAME).write_text("tampered\n", encoding="utf-8")
    with pytest.raises(GenerateDocsError, match="Edición manual"):
        verify_generated_docs(trace, gen_dir)
