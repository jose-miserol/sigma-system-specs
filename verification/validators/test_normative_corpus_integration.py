"""Suite de pruebas de integración adversariales para corpus normativo y decisiones."""

from __future__ import annotations

import copy
import re
import shutil
from pathlib import Path
from typing import Any

import pytest
from ruamel.yaml import YAML

from verification.validators.check_institutional_decisions import (
    InstitutionalDecisionsError,
    run_decisions_checks,
)
from verification.validators.check_institutional_decisions import (
    load_yaml_strict as load_decisions_yaml_strict,
)
from verification.validators.check_investigation_backlog import run_backlog_checks
from verification.validators.check_normative_corpus import (
    NormativeCorpusError,
    load_yaml_strict,
    run_corpus_checks,
)
from verification.validators.check_uneg_dossier import run_dossier_checks

REPO_ROOT = Path(__file__).resolve().parents[2]
CATALOG_PATH = REPO_ROOT / "docs" / "normativa" / "rule-catalog.yaml"
DECISIONS_PATH = REPO_ROOT / "docs" / "normativa" / "institutional-decisions.yaml"
BOUNDARY_PATH = REPO_ROOT / "docs" / "normativa" / "external-boundary.yaml"

# Documentos activos de Sprint 0 y su conteo de páginas físicas (PNG renderizados).
ACTIVE_DOC_PAGES = {
    "RPA_2022_CU-O-11-249": 59,
    "RCO_2006_CU-E-03-168": 7,
    "ICO_2006_CU-O-04-182": 8,
}
_PNG_MAGIC = b"\x89PNG\r\n\x1a\n"


def _load_catalog() -> dict[str, Any]:
    data = load_yaml_strict(CATALOG_PATH)
    assert isinstance(data, dict)
    return copy.deepcopy(data)


def _load_decisions() -> dict[str, Any]:
    data = load_decisions_yaml_strict(DECISIONS_PATH)
    assert isinstance(data, dict)
    return copy.deepcopy(data)


def _load_boundary() -> dict[str, Any]:
    data = load_decisions_yaml_strict(BOUNDARY_PATH)
    assert isinstance(data, dict)
    return copy.deepcopy(data)


def _write_png_stubs(tmp_docs: Path) -> None:
    """Genera stubs PNG de 40 bytes (solo firma mágica) para las páginas activas."""
    for doc_version_id, pages in ACTIVE_DOC_PAGES.items():
        img_dir = tmp_docs / "images" / doc_version_id
        img_dir.mkdir(parents=True, exist_ok=True)
        for page_num in range(1, pages + 1):
            (img_dir / f"page-{page_num:03d}.png").write_bytes(_PNG_MAGIC + b"\x00" * 32)


# ═════════════════════════════════════════════════
# 1. Integridad completa del catálogo real
# ════════════════════════════════════════════════


def test_real_corpus_full_integrity_with_assets() -> None:
    """Verifica integridad completa: 276 reglas, assets y cobertura total."""
    result = run_corpus_checks(
        REPO_ROOT, require_rendered_assets=True, require_complete_coverage=True
    )
    assert result["active_denominator"] == 276
    assert result["rules_count"] == 276
    assert result["assets"] == {"png_pages": 74, "ocr_pages": 15}


# ════════════════════════════════════════════════
# 2. Integridad completa de decisiones y frontera externa reales
# ════════════════════════════════════════════════


def test_real_decisions_and_boundary_full_integrity() -> None:
    """Valida decisiones institucionales y frontera externa reales con cross-check."""
    result = run_decisions_checks(REPO_ROOT, require_files=True, require_rule_cross_check=True)
    assert result["decisions"] == 22
    assert result["external_sources"] == 11


def test_real_investigation_backlog_full_integrity() -> None:
    """Valida el backlog real de investigaciones INV-01..INV-16 contra la línea base."""
    result = run_backlog_checks(REPO_ROOT, require_file=True)
    assert result == {"tickets": 16}


def test_real_uneg_consultation_dossier_full_integrity() -> None:
    """Valida el dossier temprano UNEG real contra decisiones y frontera externa."""
    result = run_dossier_checks(REPO_ROOT, require_file=True)
    assert result == {
        "class3_blocking": 13,
        "class2_provisional": 8,
        "class1_neutral": 1,
        "external_sources": 11,
    }


# ════════════════════════════════════════════════
# 3. Reglas por documento real
# ════════════════════════════════════════════════


def test_rpa_2022_document_rules_complete() -> None:
    """RPA_2022_CU-O-11-249: exactamente 202 reglas con secuencia 1..202."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    rpa_rules = {r["rule_id"]: r for r in rules if r["doc_version_id"] == "RPA_2022_CU-O-11-249"}
    assert len(rpa_rules) == 202

    sequences = sorted(r["unit_sequence"] for r in rpa_rules.values())
    assert sequences == list(range(1, 203))

    for rule in rpa_rules.values():
        trans = rule["transcription"]
        assert trans["method"] == "NATIVE_PDF_TEXT"
        assert trans["status"] == "NATIVE_EXTRACTED"
        assert trans["open_discrepancies"] == 0


def test_rco_2006_document_rules_complete() -> None:
    """RCO_2006_CU-E-03-168: exactamente 27 reglas con secuencia 1..27 y OCR verificado."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    rco_rules = {r["rule_id"]: r for r in rules if r["doc_version_id"] == "RCO_2006_CU-E-03-168"}
    assert len(rco_rules) == 27

    sequences = sorted(r["unit_sequence"] for r in rco_rules.values())
    assert sequences == list(range(1, 28))

    for rule in rco_rules.values():
        trans = rule["transcription"]
        assert trans["method"] == "OCR_RAPIDOCR_V3"
        assert trans["status"] == "VISUALLY_VERIFIED"
        assert trans["transcriber"] != trans["visual_reviewer"]
        assert trans["open_discrepancies"] == 0


def test_ico_2006_document_rules_complete() -> None:
    """ICO_2006_CU-O-04-182: exactamente 47 reglas con secuencia 1..47 y OCR verificado."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    ico_rules = {r["rule_id"]: r for r in rules if r["doc_version_id"] == "ICO_2006_CU-O-04-182"}
    assert len(ico_rules) == 47

    sequences = sorted(r["unit_sequence"] for r in ico_rules.values())
    assert sequences == list(range(1, 48))

    for rule in ico_rules.values():
        trans = rule["transcription"]
        assert trans["method"] == "OCR_RAPIDOCR_V3"
        assert trans["status"] == "VISUALLY_VERIFIED"
        assert trans["transcriber"] != trans["visual_reviewer"]
        assert trans["open_discrepancies"] == 0


# ════════════════════════════════════════════════
# 4. Frontera exacta de exclusiones Sprint 0 en RPA
# ════════════════════════════════════════════════


def test_rpa_sprint0_exclusions_boundary_exact() -> None:
    """Valida clasificaciones exactas de exclusiones Sprint 0 en RPA."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    rpa_rules = {r["rule_id"]: r for r in rules if r["doc_version_id"] == "RPA_2022_CU-O-11-249"}

    # EXCLUDED_S0_SCOPE: Arts. 16, 19, 21-25 (Credenciales), 100-113, 114-123, 124-142
    # Arts. 17, 18 y 20 son IN_SCOPE_S0 por Comisión Clasificadora y contratación/renovación (D2)
    excluded_arts = (
        [16, 19]
        + list(range(21, 26))
        + list(range(100, 114))
        + list(range(114, 124))
        + list(range(124, 143))
    )
    for art in excluded_arts:
        rule_id = f"REG-RPA-ART-{art:03d}"
        assert rule_id in rpa_rules, f"{rule_id} debe existir en el catálogo"
        assert rpa_rules[rule_id]["scope_classification"] == "EXCLUDED_S0_SCOPE"
    for art in (17, 18, 20):
        assert rpa_rules[f"REG-RPA-ART-{art:03d}"]["scope_classification"] == "IN_SCOPE_S0"

    # PARTIALLY_EXCLUDED_SENIORITY_ONLY: Arts. 143-154, 155-160, 161-167
    partially_excluded = list(range(143, 155)) + list(range(155, 161)) + list(range(161, 168))
    for art in partially_excluded:
        rule_id = f"REG-RPA-ART-{art:03d}"
        assert rule_id in rpa_rules, f"{rule_id} debe existir en el catálogo"
        assert rpa_rules[rule_id]["scope_classification"] == "PARTIALLY_EXCLUDED_SENIORITY_ONLY"

    # Toda regla excluida o parcialmente excluida debe tener scope_reviewer != transcriber
    for rule in rpa_rules.values():
        scope = rule["scope_classification"]
        if scope in ("EXCLUDED_S0_SCOPE", "PARTIALLY_EXCLUDED_SENIORITY_ONLY"):
            approvals = rule.get("approvals", {})
            trans = rule.get("transcription", {})
            reviewer = approvals.get("scope_reviewer")
            transcriber = trans.get("transcriber")
            assert reviewer is not None and reviewer != transcriber

    # REG-RPA-ART-011: IN_SCOPE_S0 con documentación de exclusión del Parágrafo Único
    rule_id = "REG-RPA-ART-011"
    assert rule_id in rpa_rules, f"{rule_id} debe existir en el catálogo"
    art_011 = rpa_rules[rule_id]
    assert art_011["scope_classification"] == "IN_SCOPE_S0"
    validity = art_011.get("validity_analysis", {})
    scope_impact = validity.get("scope_impact", "")
    # Documenta la exclusión del Parágrafo Único (obvenciones)
    assert scope_impact and (
        "obvenciones" in scope_impact.lower() or "parágrafo" in scope_impact.lower()
    )


# ════════════════════════════════════════════════
# 5. Integridad de procedencia y vigencia
# ════════════════════════════════════════════════


def test_no_pending_phase1_verification_markers() -> None:
    """Ninguna regla real debe tener PENDING_PHASE_1_VERIFICATION en transcription.text."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    for rule in rules:
        trans = rule.get("transcription", {})
        text = trans.get("text", "")
        assert "PENDING_PHASE_1_VERIFICATION" not in text


def test_official_authenticity_requires_provenance_evidence() -> None:
    """Sin evidencia de procedencia, official_authenticity_confirmed debe ser False."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    for rule in rules:
        origin = rule.get("source_origin", {})
        evidence = origin.get("official_provenance_evidence")
        confirmed = origin.get("official_authenticity_confirmed")

        if evidence is None:
            assert confirmed is False


def test_reg_rpa_art_040_partially_amended_cites_cu_o_14_812() -> None:
    """REG-RPA-ART-040 debe tener validity_status PARTIALLY_AMENDED y citar CU-O-14-812."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    art_040 = next((r for r in rules if r["rule_id"] == "REG-RPA-ART-040"), None)
    assert art_040 is not None, "REG-RPA-ART-040 debe existir en el catálogo"

    validity = art_040.get("validity_analysis", {})
    assert validity.get("validity_status") == "PARTIALLY_AMENDED"

    amendments = validity.get("amendments_and_diff", "")
    assert amendments and "CU-O-14-812" in amendments


def test_repealed_biconditional_holds_for_all_rules() -> None:
    """Ninguna regla viola equivalencia entre scope y validity derogados."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    for rule in rules:
        scope = rule.get("scope_classification")
        validity = rule.get("validity_analysis", {})
        validity_status = validity.get("validity_status")

        if scope is not None and validity_status is not None:
            assert (scope == "REPEALED_BY_RESOLUTION") == (validity_status == "REPEALED")


# ════════════════════════════════════════════════
# 6. Coherencia bidireccional entre catálogo, decisiones y frontera externa
# ════════════════════════════════════════════════


def test_operational_extension_rules_reference_valid_decisions() -> None:
    """Toda regla con is_operational_extension=True referencia decision_id existente."""
    catalog = _load_catalog()
    decisions = _load_decisions()

    rules = catalog.get("rules", [])
    decisions_list = decisions.get("decisions", [])
    assert isinstance(rules, list)
    assert isinstance(decisions_list, list)

    decision_ids = {d["decision_id"] for d in decisions_list}

    for rule in rules:
        interp = rule.get("interpretation_and_automation", {})
        is_ext = interp.get("is_operational_extension")
        dec_id = interp.get("institutional_decision_id")

        if is_ext is True:
            assert dec_id is not None and dec_id in decision_ids
        elif is_ext is False:
            assert dec_id is None


def test_external_law_refs_bidirectional_consistency() -> None:
    """Coherencia bidireccional exacta entre external_law_refs y cited_by_rules."""
    catalog = _load_catalog()
    boundary = _load_boundary()

    rules = catalog.get("rules", [])
    sources = boundary.get("external_sources", [])
    assert isinstance(rules, list)
    assert isinstance(sources, list)

    # Mapear qué reglas citan cada ley externa
    cited_by: dict[str, set[str]] = {}
    for source in sources:
        law_id = source["law_id"]
        cited_rules = source.get("cited_by_rules", [])
        cited_by[law_id] = set(cited_rules)

    # Mapear qué leyes externas cita cada regla
    refs_by_rule: dict[str, set[str]] = {}
    for rule in rules:
        interp = rule.get("interpretation_and_automation", {})
        external_refs = interp.get("external_law_refs", [])
        refs_by_rule[rule["rule_id"]] = set(external_refs)

    # Dirección 1: toda ley externa declarada por una regla debe existir en boundary
    # y listar esa regla en cited_by_rules.
    for rule in rules:
        rule_id = rule["rule_id"]
        for ext_ref in refs_by_rule[rule_id]:
            assert ext_ref in cited_by, (
                f"Ley externa {ext_ref} citada por {rule_id} no existe en boundary"
            )
            assert rule_id in cited_by[ext_ref], f"{ext_ref} no lista {rule_id} en cited_by_rules"

    # Dirección 2: toda entrada de external_sources debe ser citada por al menos una regla
    # y el conjunto de reglas citantes debe coincidir exactamente con external_law_refs.
    for source in sources:
        law_id = source["law_id"]
        assert law_id in {ref for refs in refs_by_rule.values() for ref in refs}, (
            f"Fuente externa {law_id} no es citada por ninguna regla"
        )
        reverse_refs = {rule_id for rule_id, refs in refs_by_rule.items() if law_id in refs}
        assert cited_by[law_id] == reverse_refs, (
            f"Coherencia bidireccional rota para {law_id}: "
            f"cited_by_rules={sorted(cited_by[law_id])} != external_law_refs={sorted(reverse_refs)}"
        )


def test_external_boundary_all_unaudited_and_unverified() -> None:
    """Toda entrada en external-boundary.yaml debe ser UNAUDITED_EXTERNAL_SOURCE y no verificada."""
    boundary = _load_boundary()
    sources = boundary.get("external_sources", [])
    assert isinstance(sources, list)

    for source in sources:
        assert source["status"] == "UNAUDITED_EXTERNAL_SOURCE"
        assert source["verified_by_primary_source"] is False


def test_class3_decisions_not_ratified_must_have_blocking_gate_active() -> None:
    """Toda decisión CLASS_3_FLOW_BLOCKING no UNEG_RATIFIED debe tener blocking_gate_active=True."""
    decisions = _load_decisions()
    decisions_list = decisions.get("decisions", [])
    assert isinstance(decisions_list, list)

    for decision in decisions_list:
        dec_class = decision.get("decision_class")
        rat_status = decision.get("ratification_status")
        blocking_gate = decision.get("blocking_gate_active")

        if dec_class == "CLASS_3_FLOW_BLOCKING" and rat_status != "UNEG_RATIFIED":
            assert blocking_gate is True


def test_decisions_cover_all_three_classes_and_four_conflict_types() -> None:
    """institutional-decisions.yaml debe cubrir las 3 clases y los 4 conflict_type."""
    decisions = _load_decisions()
    decisions_list = decisions.get("decisions", [])
    assert isinstance(decisions_list, list)

    classes = {d["decision_class"] for d in decisions_list}
    conflict_types = {d["conflict_type"] for d in decisions_list}

    assert classes == {
        "CLASS_1_OPERATIONAL_NEUTRAL",
        "CLASS_2_PROVISIONAL_APPROVAL",
        "CLASS_3_FLOW_BLOCKING",
    }
    assert conflict_types == {
        "LEGAL_HIERARCHY_CONFLICT",
        "NORMATIVE_ANTINOMY",
        "OPERATIONAL_EXTENSION",
        "NORMATIVE_SILENCE",
    }


# ════════════════════════════════════════════════
# 7. Pruebas negativas adicionales en tmp_path
# ════════════════════════════════════════════════


def test_deleting_one_rule_breaks_complete_coverage(tmp_path: Path) -> None:
    """Mutación: borrar 1 regla del catálogo real hace fallar run_corpus_checks."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list) and len(rules) == 276

    # Borrar la primera regla
    catalog["rules"] = rules[:-1]

    # Escribir catálogo mutado
    tmp_docs = tmp_path / "docs" / "normativa"
    tmp_docs.mkdir(parents=True)
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    with open(tmp_docs / "rule-catalog.yaml", "w", encoding="utf-8") as f:
        yaml.dump(catalog, f)

    # Copiar PDFs (hash completo requerido) y generar stubs PNG ligeros (40 bytes).
    shutil.copytree(REPO_ROOT / "docs" / "normativa" / "pdfs", tmp_docs / "pdfs")
    _write_png_stubs(tmp_docs)
    shutil.copytree(REPO_ROOT / "docs" / "normativa" / "transcripts", tmp_docs / "transcripts")
    shutil.copytree(REPO_ROOT / "audit" / "schemas", tmp_path / "audit" / "schemas")

    shutil.copy(DECISIONS_PATH, tmp_docs / "institutional-decisions.yaml")
    shutil.copy(BOUNDARY_PATH, tmp_docs / "external-boundary.yaml")

    # Verificar que falla por cobertura incompleta
    with pytest.raises(NormativeCorpusError, match="cobertura completa de secuencias requerida"):
        run_corpus_checks(tmp_path, require_rendered_assets=True, require_complete_coverage=True)


def test_class3_pending_uneg_with_blocking_gate_false_fails(tmp_path: Path) -> None:
    """Mutación: CLASS_3 PENDING_UNEG con gate false falla validación."""
    decisions = _load_decisions()
    decisions_list = decisions.get("decisions", [])
    assert isinstance(decisions_list, list)

    # Buscar una decisión CLASS_3 PENDING_UNEG y mutarla
    mutated = False
    for decision in decisions_list:
        if (
            decision.get("decision_class") == "CLASS_3_FLOW_BLOCKING"
            and decision.get("ratification_status") == "PENDING_UNEG"
        ):
            decision["blocking_gate_active"] = False
            mutated = True
            break

    assert mutated, "Debe existir una decisión CLASS_3_FLOW_BLOCKING PENDING_UNEG para mutar"

    # Escribir decisiones mutadas
    tmp_docs = tmp_path / "docs" / "normativa"
    tmp_docs.mkdir(parents=True)
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    with open(tmp_docs / "institutional-decisions.yaml", "w", encoding="utf-8") as f:
        yaml.dump(decisions, f)

    # Copiar catálogo y esquema
    shutil.copy(CATALOG_PATH, tmp_docs / "rule-catalog.yaml")
    shutil.copytree(REPO_ROOT / "audit" / "schemas", tmp_path / "audit" / "schemas")

    shutil.copy(BOUNDARY_PATH, tmp_docs / "external-boundary.yaml")

    # Verificar que falla por gate de bloqueo inválido
    with pytest.raises(InstitutionalDecisionsError, match="blocking_gate_active"):
        run_decisions_checks(tmp_path, require_files=True)


def test_external_boundary_verified_by_primary_source_true_fails(tmp_path: Path) -> None:
    """Mutación: external-boundary con verified_by_primary_source=True hace fallar validación."""
    boundary = _load_boundary()
    sources = boundary.get("external_sources", [])
    assert isinstance(sources, list) and len(sources) > 0

    # Mutar la primera fuente externa
    sources[0]["verified_by_primary_source"] = True

    # Escribir boundary mutado
    tmp_docs = tmp_path / "docs" / "normativa"
    tmp_docs.mkdir(parents=True)
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    with open(tmp_docs / "external-boundary.yaml", "w", encoding="utf-8") as f:
        yaml.dump(boundary, f)

    # Copiar catálogo, decisiones y esquema
    shutil.copy(CATALOG_PATH, tmp_docs / "rule-catalog.yaml")
    shutil.copy(DECISIONS_PATH, tmp_docs / "institutional-decisions.yaml")
    shutil.copytree(REPO_ROOT / "audit" / "schemas", tmp_path / "audit" / "schemas")

    # Verificar que falla por fuente verificada
    with pytest.raises(
        InstitutionalDecisionsError, match="verified_by_primary_source debe ser false"
    ):
        run_decisions_checks(tmp_path, require_files=True)


def test_duplicate_yaml_key_in_catalog_fails_load_yaml_strict(tmp_path: Path) -> None:
    """Mutación: clave YAML duplicada en catálogo hace fallar load_yaml_strict."""
    catalog_text = CATALOG_PATH.read_text(encoding="utf-8")

    # Insertar clave duplicada al inicio
    mutated_text = "schema_version: '1.0'\nschema_version: '2.0'\n" + catalog_text

    yaml_file = tmp_path / "duplicate_key.yaml"
    yaml_file.write_text(mutated_text, encoding="utf-8")

    # Verificar que falla por clave duplicada
    with pytest.raises(NormativeCorpusError, match="schema_version"):
        load_yaml_strict(yaml_file)


# ═══════════════════════════════════════════════
# 8. Pruebas integradas de limpieza de transcripciones y summaries (F03/F06/F09)
# ════════════════════════════════════════════════


def test_no_repeated_page_footer_outside_preliminaries() -> None:
    """(a) Ninguna regla fuera de PRE-001/SEC-001 contiene pies/encabezados repetidos del PDF."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    preliminaries = {"REG-RCO-PRE-001", "REG-ICO-SEC-001"}
    forbidden = ("FECHA: 24-02-06", "FECHA: 13-03-06", "ACTA Nº E-03", "ACTA Nº O-04")
    for rule in rules:
        rule_id = rule["rule_id"]
        if rule_id in preliminaries:
            continue
        text = rule.get("transcription", {}).get("text", "")
        for tok in forbidden:
            assert tok not in text, f"{rule_id} contiene pie repetido '{tok}'"


def test_no_structural_suffix_at_rule_end() -> None:
    """(b) Ninguna regla termina con encabezados estructurales del capítulo/sección siguiente."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    chapter_re = re.compile(r"^(CAP[IÍ]TULO|SECCI[OÓ]N)\b", re.IGNORECASE)
    subtitle_re = re.compile(
        r"^DEL\s+(CONCURSO|TRABAJO DE M[EÉ]RITO|JURADO DEL TRABAJO DE M[EÉ]RITO"
        r"|VEREDICTO|INGRESO AL ESCALAF[OÓ]N)\s*$",
        re.IGNORECASE,
    )
    for rule in rules:
        text = rule.get("transcription", {}).get("text", "")
        lines = [line for line in text.split("\n") if line.strip()]
        assert lines, f"{rule['rule_id']} no debe quedar vacío"
        last = lines[-1].strip()
        assert not chapter_re.match(last), (
            f"{rule['rule_id']} termina con encabezado de capítulo/sección: {last!r}"
        )
        assert not subtitle_re.match(last), (
            f"{rule['rule_id']} termina con subtítulo estructural: {last!r}"
        )


def test_summaries_single_line_no_truncation() -> None:
    """(c) Ningún summary tiene saltos de línea, truncamiento, puntuación colgante o texto vacío."""
    catalog = _load_catalog()
    rules = catalog.get("rules", [])
    assert isinstance(rules, list)

    for rule in rules:
        summary = rule.get("interpretation_and_automation", {}).get("summary", "")
        assert "\n" not in summary, f"{rule['rule_id']} summary contiene salto de línea"
        assert not summary.endswith("..."), f"{rule['rule_id']} summary termina en truncamiento"
        assert len(summary) >= 25, f"{rule['rule_id']} summary demasiado corto: {summary!r}"
        assert not summary.endswith((",.", ";.", ":.", ": 1.")), (
            f"{rule['rule_id']} summary tiene puntuación colgante: {summary!r}"
        )
