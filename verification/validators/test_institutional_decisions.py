"""Suite adversarial para institutional-decisions.v1 y frontera externa.

Cubre vectores positivos y negativos del Builder ``check_institutional_decisions``:
esquema JSON Draft 2020-12, reglas de negocio por clase de decisión, re-clasificación,
carga YAML 1.2 estricta, validación de frontera externa y orquestación ``run_decisions_checks``.
"""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

import pytest
from ruamel.yaml import YAML

from verification.validators.check_institutional_decisions import (
    InstitutionalDecisionsError,
    load_yaml_strict,
    run_decisions_checks,
    validate_decisions_rules,
    validate_decisions_schema,
    validate_external_boundary,
)

# ──────────────────────────────────────────────
# Constantes y fixtures de base
# ──────────────────────────────────────────────

SCHEMA_PATH = (
    Path(__file__).resolve().parents[2]
    / "audit"
    / "schemas"
    / ("institutional-decisions.v1.schema.json")
)

RECLASS_ENTRY: dict[str, Any] = {
    "previous_class": "CLASS_3_FLOW_BLOCKING",
    "new_class": "CLASS_2_PROVISIONAL_APPROVAL",
    "normative_justification": "Resolución UNEG autoriza rebaja con firma triple",
    "an_signer": "AN",
    "qa_signer": "QA",
    "ri_reviewer": "RI",
    "reclassified_at": "2026-06-15T10:00:00Z",
}


def _decision_class1() -> dict[str, Any]:
    """Decisión CLASS_1: operativa neutral, sin bloqueo, ingeniería definida."""
    return {
        "decision_id": "DEC-01",
        "title": "Definición de parámetros operativos neutros",
        "summary": "Clasificación operativa sin impacto en flujo ni certificación",
        "decision_class": "CLASS_1_OPERATIONAL_NEUTRAL",
        "conflict_type": "OPERATIONAL_EXTENSION",
        "ratification_status": "ENGINEERING_DEFINED",
        "blocking_gate_active": False,
        "conflicting_rules": [],
        "endorsement_expiry_date": None,
        "uneg_minutes_ref": None,
        "reclassification_history": [],
    }


def _decision_class2_pending() -> dict[str, Any]:
    """Decisión CLASS_2: aprobación provisional en PENDING_UNEG, con bloqueo activo."""
    return {
        "decision_id": "DEC-02",
        "title": "Interpretación provisional de RPA Art. 45",
        "summary": "Aprobación provisional pendiente de ratificación UNEG",
        "decision_class": "CLASS_2_PROVISIONAL_APPROVAL",
        "conflict_type": "NORMATIVE_ANTINOMY",
        "ratification_status": "PENDING_UNEG",
        "blocking_gate_active": True,
        "conflicting_rules": ["REG-RPA-ART-045"],
        "endorsement_expiry_date": None,
        "uneg_minutes_ref": None,
        "reclassification_history": [],
    }


def _decision_class2_endorsed() -> dict[str, Any]:
    """Decisión CLASS_2: provisionalmente endosada con aval vigente y acta UNEG."""
    return {
        "decision_id": "DEC-03",
        "title": "Extensión operativa de licencia académica",
        "summary": "Endoso provisional con acta UNEG y fecha de vencimiento futura",
        "decision_class": "CLASS_2_PROVISIONAL_APPROVAL",
        "conflict_type": "LEGAL_HIERARCHY_CONFLICT",
        "ratification_status": "PROVISIONALLY_ENDORSED",
        "blocking_gate_active": False,
        "conflicting_rules": ["REG-RPA-ART-143"],
        "endorsement_expiry_date": "2027-12-31",
        "uneg_minutes_ref": "ACTA-UNEG-2026-015",
        "reclassification_history": [],
    }


def _decision_class3_pending() -> dict[str, Any]:
    """Decisión CLASS_3: bloqueo de flujo, pendiente UNEG."""
    return {
        "decision_id": "DEC-04",
        "title": "Conflicto jerárquico LOPA vs RPA",
        "summary": "Bloqueo de flujo por conflicto de jerarquía normativa",
        "decision_class": "CLASS_3_FLOW_BLOCKING",
        "conflict_type": "LEGAL_HIERARCHY_CONFLICT",
        "ratification_status": "PENDING_UNEG",
        "blocking_gate_active": True,
        "conflicting_rules": ["REG-RPA-ART-001", "REG-LOPA-ART-010"],
        "endorsement_expiry_date": None,
        "uneg_minutes_ref": None,
        "reclassification_history": [],
    }


def _decision_class3_ratified() -> dict[str, Any]:
    """Decisión CLASS_3: ratificada por UNEG, bloqueo inactivo."""
    return {
        "decision_id": "DEC-05",
        "title": "Resolución de antinomia normativa RCO vs ICO",
        "summary": "Decisión ratificada por Consejo Universitario UNEG",
        "decision_class": "CLASS_3_FLOW_BLOCKING",
        "conflict_type": "NORMATIVE_SILENCE",
        "ratification_status": "UNEG_RATIFIED",
        "blocking_gate_active": False,
        "conflicting_rules": ["REG-RCO-ART-010", "REG-ICO-ART-005"],
        "endorsement_expiry_date": None,
        "uneg_minutes_ref": "ACTA-UNEG-2026-020",
        "reclassification_history": [],
    }


def _decision_reclassified() -> dict[str, Any]:
    """Decisión con rebaja CLASS_3 -> CLASS_2, con tres firmantes distintos."""
    return {
        "decision_id": "DEC-06",
        "title": "Rebaja de bloqueo de flujo a aprobación provisional",
        "summary": "Reclasificación auditada con firma triple AN/QA/RI",
        "decision_class": "CLASS_2_PROVISIONAL_APPROVAL",
        "conflict_type": "NORMATIVE_ANTINOMY",
        "ratification_status": "PROVISIONALLY_ENDORSED",
        "blocking_gate_active": False,
        "conflicting_rules": ["REG-RPA-ART-100"],
        "endorsement_expiry_date": "2027-06-30",
        "uneg_minutes_ref": "ACTA-UNEG-2026-025",
        "reclassification_history": [copy.deepcopy(RECLASS_ENTRY)],
    }


def _decisions_doc() -> dict[str, Any]:
    """Documento completo con decisiones de las tres clases."""
    return {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "decisions": [
            _decision_class1(),
            _decision_class2_pending(),
            _decision_class2_endorsed(),
            _decision_class3_pending(),
            _decision_class3_ratified(),
            _decision_reclassified(),
        ],
    }


def _external_boundary_doc() -> dict[str, Any]:
    """Documento de frontera externa válido."""
    return {
        "schema_version": "1.0",
        "repository": "sigma-system-specs",
        "external_sources": [
            {
                "law_id": "EXT-LOPA",
                "name": "Ley Orgánica de Procedimientos Administrativos (LOPA)",
                "status": "UNAUDITED_EXTERNAL_SOURCE",
                "verified_by_primary_source": False,
                "cited_by_rules": ["REG-RPA-ART-001"],
                "notes": "Ley externa citada por regla pero ausente del paquete normativo",
            },
        ],
    }


def _setup_repo(tmp_path: Path, *, with_files: bool = True) -> Path:
    """Prepara tmp_path con esquema, decisiones y frontera externa opcionales."""
    docs_dir = tmp_path / "docs" / "normativa"
    docs_dir.mkdir(parents=True, exist_ok=True)
    schemas_dir = tmp_path / "audit" / "schemas"
    schemas_dir.mkdir(parents=True, exist_ok=True)

    schema_src = (
        Path(__file__).resolve().parents[2]
        / "audit"
        / "schemas"
        / "institutional-decisions.v1.schema.json"
    )
    if schema_src.is_file():
        import shutil

        shutil.copy(schema_src, schemas_dir / "institutional-decisions.v1.schema.json")

    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False

    if with_files:
        dec_path = docs_dir / "institutional-decisions.yaml"
        with open(dec_path, "w", encoding="utf-8") as f:
            yaml.dump(_decisions_doc(), f)

        ext_path = docs_dir / "external-boundary.yaml"
        with open(ext_path, "w", encoding="utf-8") as f:
            yaml.dump(_external_boundary_doc(), f)

        cat_path = docs_dir / "rule-catalog.yaml"
        with open(cat_path, "w", encoding="utf-8") as f:
            yaml.dump(
                {
                    "schema_version": "1.0",
                    "repository": "sigma-system-specs",
                    "rules": [
                        {"rule_id": rid}
                        for rid in [
                            "REG-RPA-ART-045",
                            "REG-RPA-ART-143",
                            "REG-RPA-ART-001",
                            "REG-LOPA-ART-010",
                            "REG-RPA-ART-100",
                            "REG-RCO-ART-010",
                            "REG-ICO-ART-005",
                        ]
                    ],
                },
                f,
            )

    return tmp_path


# ══════════════════════════════════════════════
# 1. CASOS POSITIVOS — Esquema
# ══════════════════════════════════════════════


class TestPositiveSchema:
    """Validación positiva contra institutional-decisions.v1.schema.json."""

    def test_valid_full_document(self) -> None:
        validate_decisions_schema(_decisions_doc())

    def test_valid_class1(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        validate_decisions_schema(doc)

    def test_valid_class2_pending(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_pending()]
        validate_decisions_schema(doc)

    def test_valid_class2_endorsed(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_endorsed()]
        validate_decisions_schema(doc)

    def test_valid_class3_pending(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class3_pending()]
        validate_decisions_schema(doc)

    def test_valid_class3_ratified(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class3_ratified()]
        validate_decisions_schema(doc)

    def test_valid_reclassification_class3_to_class2(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        validate_decisions_schema(doc)

    def test_valid_empty_decisions_list(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = []
        validate_decisions_schema(doc)

    def test_valid_external_boundary(self) -> None:
        """La frontera externa se valida como esquema propio."""
        ext = _external_boundary_doc()
        assert validate_external_boundary(ext) == 1
        assert ext["schema_version"] == "1.0"
        assert ext["repository"] == "sigma-system-specs"
        assert len(ext["external_sources"]) == 1
        src = ext["external_sources"][0]
        assert src["law_id"] == "EXT-LOPA"
        assert src["status"] == "UNAUDITED_EXTERNAL_SOURCE"
        assert src["verified_by_primary_source"] is False
        assert src["cited_by_rules"] == ["REG-RPA-ART-001"]


# ══════════════════════════════════════════════
# 1b. CASOS POSITIVOS — Reglas de negocio
# ══════════════════════════════════════════════


class TestPositiveRules:
    """Validación positiva de reglas de negocio (validate_decisions_rules)."""

    def test_rules_full_document(self) -> None:
        assert validate_decisions_rules(_decisions_doc()) == 6

    def test_rules_class1_only(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        assert validate_decisions_rules(doc) == 1

    def test_rules_with_known_rule_ids(self) -> None:
        doc = _decisions_doc()
        known = {
            "REG-RPA-ART-001",
            "REG-RPA-ART-045",
            "REG-RPA-ART-100",
            "REG-RPA-ART-143",
            "REG-LOPA-ART-010",
            "REG-RCO-ART-010",
            "REG-ICO-ART-005",
        }
        assert validate_decisions_rules(doc, known_rule_ids=known) == 6

    def test_rules_reclassification_valid(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        assert validate_decisions_rules(doc) == 1

    def test_rules_empty_list(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = []
        assert validate_decisions_rules(doc) == 0


# ══════════════════════════════════════════════
# 1c. CASOS POSITIVOS — run_decisions_checks
# ══════════════════════════════════════════════


class TestPositiveRunChecks:
    """Validación positiva de run_decisions_checks en tmp_path."""

    def test_run_with_files(self, tmp_path: Path) -> None:
        repo = _setup_repo(tmp_path, with_files=True)
        result = run_decisions_checks(repo)
        assert result == {"decisions": 6, "external_sources": 1}

    def test_run_without_files_require_false(self, tmp_path: Path) -> None:
        """Con require_files=False no debe fallar si los archivos no existen."""
        repo = _setup_repo(tmp_path, with_files=False)
        result = run_decisions_checks(repo, require_files=False)
        assert result == {"decisions": 0, "external_sources": 0}

    def test_run_with_files_and_require_files_true(self, tmp_path: Path) -> None:
        """Con require_files=True y ambos archivos + esquema, retorna los conteos exactos."""
        repo = _setup_repo(tmp_path, with_files=True)
        result = run_decisions_checks(repo, require_files=True)
        assert result == {"decisions": 6, "external_sources": 1}

    def test_run_with_reference_date(self, tmp_path: Path) -> None:
        repo = _setup_repo(tmp_path, with_files=True)
        result = run_decisions_checks(repo, reference_date="2027-01-01")
        assert result == {"decisions": 6, "external_sources": 1}


# ══════════════════════════════════════════════
# 2. NEGATIVOS — Esquema institutional-decisions.v1
# ══════════════════════════════════════════════


class TestNegativeSchema:
    """Vectores negativos de esquema para institutional-decisions.v1."""

    @pytest.mark.parametrize(
        "field,value",
        [
            ("schema_version", "2.0"),
            ("schema_version", 1),
            ("repository", "otro-repositorio"),
            ("repository", ""),
        ],
    )
    def test_invalid_root_field(self, field: str, value: Any) -> None:
        doc = _decisions_doc()
        doc[field] = value
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_missing_required_field_root(self) -> None:
        doc = _decisions_doc()
        del doc["decisions"]
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_extra_property_root_rejected(self) -> None:
        doc = _decisions_doc()
        doc["campo_extra"] = "valor no permitido"
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_conflict_type_outside_closed_vocab(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        doc["decisions"][0]["conflict_type"] = "CUSTOM_CONFLICT"
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_missing_required_field_in_decision(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        del doc["decisions"][0]["decision_class"]
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_extra_property_in_decision_rejected(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        doc["decisions"][0]["campo_inesperado"] = True
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    # ── CLASS_1 constraints ──

    @pytest.mark.parametrize(
        "field,value,match_field",
        [
            ("blocking_gate_active", True, "blocking_gate_active"),
            ("ratification_status", "PENDING_UNEG", "ratification_status"),
            ("ratification_status", "UNEG_RATIFIED", "ratification_status"),
        ],
    )
    def test_class1_invalid_field(self, field: str, value: Any, match_field: str) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        dec = doc["decisions"][0]
        # Campo hermano valido para aislar la falla en el campo objetivo (regla 4).
        dec["uneg_minutes_ref"] = "ACTA-UNEG-01"
        dec[field] = value
        with pytest.raises(InstitutionalDecisionsError, match=match_field):
            validate_decisions_schema(doc)

    def test_class1_non_empty_conflicting_rules(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        doc["decisions"][0]["conflicting_rules"] = ["REG-RPA-ART-001"]
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    # ── CLASS_2 constraints ──

    @pytest.mark.parametrize(
        "status,gate",
        [
            ("PENDING_UNEG", False),
            ("REVOKED", False),
        ],
    )
    def test_class2_pending_or_revoked_gate_must_be_true(self, status: str, gate: bool) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_pending()]
        dec = doc["decisions"][0]
        dec["ratification_status"] = status
        dec["blocking_gate_active"] = gate
        if status == "REVOKED":
            dec["uneg_minutes_ref"] = "ACTA-UNEG-01"
        with pytest.raises(InstitutionalDecisionsError, match="blocking_gate_active"):
            validate_decisions_schema(doc)

    def test_class2_endorsed_without_expiry_date(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_endorsed()]
        doc["decisions"][0]["endorsement_expiry_date"] = None
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_class2_endorsed_impossible_date(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_endorsed()]
        doc["decisions"][0]["endorsement_expiry_date"] = "2026-02-31"
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_class2_endorsed_without_uneg_minutes(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_endorsed()]
        doc["decisions"][0]["uneg_minutes_ref"] = None
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    # ── CLASS_3 constraints ──

    @pytest.mark.parametrize(
        "status",
        [
            "PROVISIONALLY_ENDORSED",
            "ENGINEERING_DEFINED",
        ],
    )
    def test_class3_forbidden_status(self, status: str) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class3_pending()]
        doc["decisions"][0]["ratification_status"] = status
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    @pytest.mark.parametrize("status", ["PENDING_UNEG", "REVOKED"])
    def test_class3_unratified_gate_must_be_true(self, status: str) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class3_pending()]
        dec = doc["decisions"][0]
        dec["ratification_status"] = status
        dec["blocking_gate_active"] = False
        if status == "REVOKED":
            dec["uneg_minutes_ref"] = "ACTA-UNEG-01"
        with pytest.raises(InstitutionalDecisionsError, match="blocking_gate_active"):
            validate_decisions_schema(doc)

    @pytest.mark.parametrize(
        "status,decision_fn",
        [
            ("PROVISIONALLY_ENDORSED", _decision_class2_endorsed),
            ("UNEG_RATIFIED", _decision_class3_ratified),
            ("REVOKED", _decision_class3_pending),
        ],
    )
    def test_status_without_uneg_minutes(self, status: str, decision_fn: Any) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [decision_fn()]
        dec = doc["decisions"][0]
        dec["ratification_status"] = status
        dec["uneg_minutes_ref"] = None
        with pytest.raises(InstitutionalDecisionsError, match="uneg_minutes_ref"):
            validate_decisions_schema(doc)

    # ── reclassification_history ──

    def test_reclassification_ri_reviewer_null(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        doc["decisions"][0]["reclassification_history"][0]["ri_reviewer"] = None
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    def test_reclassification_short_justification(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        doc["decisions"][0]["reclassification_history"][0]["normative_justification"] = "Corta"
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)

    @pytest.mark.parametrize(
        "value",
        [
            pytest.param("                         a", id="leading_spaces_one_char"),
            pytest.param("a                  b", id="two_chars_with_inner_spaces"),
        ],
    )
    def test_reclassification_justification_spaces_only_schema(self, value: str) -> None:
        """Cadenas con menos de 20 caracteres no blancos fallan esquema y validador."""
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        doc["decisions"][0]["reclassification_history"][0]["normative_justification"] = value
        with pytest.raises(InstitutionalDecisionsError, match="normative_justification"):
            validate_decisions_schema(doc)
        with pytest.raises(InstitutionalDecisionsError, match="normative_justification"):
            validate_decisions_rules(doc)

    def test_reclassification_impossible_datetime(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        doc["decisions"][0]["reclassification_history"][0]["reclassified_at"] = (
            "2026-02-31T25:99:99Z"
        )
        with pytest.raises(InstitutionalDecisionsError, match="invalido|catalogo|schema"):
            validate_decisions_schema(doc)


# ══════════════════════════════════════════════
# 3. NEGATIVOS — Validador Python / Reglas
# ══════════════════════════════════════════════


class TestNegativeRules:
    """Vectores negativos de reglas de negocio (validate_decisions_rules)."""

    # ── Firmas par a par ──

    @pytest.mark.parametrize(
        "pair",
        [
            pytest.param(("an_signer", "qa_signer"), id="an_eq_qa"),
            pytest.param(("an_signer", "ri_reviewer"), id="an_eq_ri"),
            pytest.param(("qa_signer", "ri_reviewer"), id="qa_eq_ri"),
        ],
    )
    def test_reclassification_signers_not_distinct(self, pair: tuple[str, str]) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        reclass = doc["decisions"][0]["reclassification_history"][0]
        reclass[pair[1]] = reclass[pair[0]]
        with pytest.raises(InstitutionalDecisionsError, match="firma|distinto|par|repiti"):
            validate_decisions_rules(doc)

    def test_reclassification_previous_equals_new_class(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        doc["decisions"][0]["reclassification_history"][0]["new_class"] = "CLASS_3_FLOW_BLOCKING"
        with pytest.raises(InstitutionalDecisionsError, match="reclasi|previous|new|clase"):
            validate_decisions_rules(doc)

    def test_reclassification_justification_spaces_only(self) -> None:
        """25 espacios con una letra: len(strip()) < 20."""
        doc = _decisions_doc()
        doc["decisions"] = [_decision_reclassified()]
        doc["decisions"][0]["reclassification_history"][0]["normative_justification"] = (
            "                         a"
        )
        with pytest.raises(InstitutionalDecisionsError, match="justificacion|larga|corta|20"):
            validate_decisions_rules(doc)

    # ── decision_id duplicado ──

    def test_duplicate_decision_id(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class1()]
        d2 = _decision_class1()
        d2["decision_id"] = "DEC-01"
        doc["decisions"].append(d2)
        with pytest.raises(InstitutionalDecisionsError, match="duplicado|repetido|DEC"):
            validate_decisions_rules(doc)

    # ── Endorsement vencido ──

    def test_class2_endorsed_with_expired_date(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_endorsed()]
        doc["decisions"][0]["endorsement_expiry_date"] = "2025-01-01"
        with pytest.raises(InstitutionalDecisionsError, match="vencid|expir|fecha"):
            validate_decisions_rules(doc, reference_date="2027-01-01")

    def test_class2_endorsed_with_expired_date_default_reference_date(self) -> None:
        """Fail-closed: sin reference_date se usa dt.date.today()."""
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_endorsed()]
        doc["decisions"][0]["endorsement_expiry_date"] = "2020-01-01"
        with pytest.raises(InstitutionalDecisionsError, match="vencid|expir|fecha"):
            validate_decisions_rules(doc)

    # ── REG-* desconocido ──

    def test_conflicting_rules_with_unknown_rule_id(self) -> None:
        doc = _decisions_doc()
        doc["decisions"] = [_decision_class2_pending()]
        doc["decisions"][0]["conflicting_rules"] = ["REG-DESCONOCIDA-ART-999"]
        with pytest.raises(InstitutionalDecisionsError, match="desconocid|regla|REG"):
            validate_decisions_rules(doc, known_rule_ids={"REG-RPA-ART-001"})


# ══════════════════════════════════════════════
# 3b. NEGATIVOS — YAML 1.2 estricto
# ══════════════════════════════════════════════


class TestNegativeYaml:
    """Carga YAML 1.2 estricta con rechazo de claves duplicadas."""

    def test_duplicate_yaml_key_rejected(self, tmp_path: Path) -> None:
        yaml_file = tmp_path / "duplicate.yaml"
        yaml_file.write_text("schema_version: '1.0'\nschema_version: '2.0'\n", encoding="utf-8")
        with pytest.raises(InstitutionalDecisionsError, match="YAML|duplicad"):
            load_yaml_strict(yaml_file)

    def test_yaml_load_valid_file(self, tmp_path: Path) -> None:
        yaml_file = tmp_path / "valid.yaml"
        yaml_file.write_text("key: value\n", encoding="utf-8")
        result = load_yaml_strict(yaml_file)
        assert isinstance(result, dict)


# ══════════════════════════════════════════════
# 3c. NEGATIVOS — Frontera externa
# ══════════════════════════════════════════════


class TestNegativeExternalBoundary:
    """Vectores negativos para external-boundary.yaml."""

    def test_verified_by_primary_source_true(self) -> None:
        doc = _external_boundary_doc()
        doc["external_sources"][0]["verified_by_primary_source"] = True
        with pytest.raises(InstitutionalDecisionsError, match="primaria|verificad|boundary"):
            validate_external_boundary(doc)

    def test_invalid_status(self) -> None:
        doc = _external_boundary_doc()
        doc["external_sources"][0]["status"] = "VERIFIED_EXTERNAL_SOURCE"
        with pytest.raises(InstitutionalDecisionsError, match="status|boundary|audita"):
            validate_external_boundary(doc)

    def test_duplicate_law_id(self) -> None:
        doc = _external_boundary_doc()
        doc["external_sources"].append(
            {
                "law_id": "EXT-LOPA",
                "name": "Otra entrada con mismo law_id",
                "status": "UNAUDITED_EXTERNAL_SOURCE",
                "verified_by_primary_source": False,
                "cited_by_rules": ["REG-RPA-ART-002"],
                "notes": "Duplicado",
            }
        )
        with pytest.raises(InstitutionalDecisionsError, match="duplicad|law_id|EXT"):
            validate_external_boundary(doc)

    def test_empty_cited_by_rules(self) -> None:
        doc = _external_boundary_doc()
        doc["external_sources"][0]["cited_by_rules"] = []
        with pytest.raises(InstitutionalDecisionsError, match="cited|vac|regla"):
            validate_external_boundary(doc)

    def test_unknown_rule_in_cited_by_rules(self) -> None:
        doc = _external_boundary_doc()
        doc["external_sources"][0]["cited_by_rules"] = ["REG-INEXISTENTE-ART-001"]
        with pytest.raises(InstitutionalDecisionsError, match="desconocid|regla|REG"):
            validate_external_boundary(doc, known_rule_ids={"REG-RPA-ART-001"})


# ══════════════════════════════════════════════
# 3d. NEGATIVOS — run_decisions_checks
# ══════════════════════════════════════════════


class TestNegativeRunChecks:
    """run_decisions_checks con require_files=True falla si faltan archivos."""

    def test_require_files_true_missing_files(self, tmp_path: Path) -> None:
        _setup_repo(tmp_path, with_files=False)
        with pytest.raises(InstitutionalDecisionsError):
            run_decisions_checks(tmp_path, require_files=True)

    def test_require_files_true_missing_decisions_only(self, tmp_path: Path) -> None:
        repo = _setup_repo(tmp_path, with_files=False)
        ext_path = repo / "docs" / "normativa" / "external-boundary.yaml"
        ext_path.parent.mkdir(parents=True, exist_ok=True)
        yaml = YAML(typ="safe", pure=True)
        yaml.version = (1, 2)
        yaml.allow_duplicate_keys = False
        with open(ext_path, "w", encoding="utf-8") as f:
            yaml.dump(_external_boundary_doc(), f)
        with pytest.raises(InstitutionalDecisionsError):
            run_decisions_checks(repo, require_files=True)

    def test_run_with_expired_endorsement_default_reference_date(self, tmp_path: Path) -> None:
        """Fail-closed via run_decisions_checks sin reference_date (usa dt.date.today())."""
        repo = _setup_repo(tmp_path, with_files=True)
        dec_path = repo / "docs" / "normativa" / "institutional-decisions.yaml"
        data = load_yaml_strict(dec_path)
        data["decisions"] = [_decision_class2_endorsed()]
        data["decisions"][0]["endorsement_expiry_date"] = "2020-01-01"
        yaml = YAML(typ="safe", pure=True)
        yaml.version = (1, 2)
        yaml.allow_duplicate_keys = False
        with open(dec_path, "w", encoding="utf-8") as f:
            yaml.dump(data, f)
        with pytest.raises(InstitutionalDecisionsError, match="vencid|expir|fecha"):
            run_decisions_checks(repo)

    def test_require_rule_cross_check_empty_catalog_rejects_conflicting_rules(
        self, tmp_path: Path
    ) -> None:
        """rule-catalog.yaml con rules: [] => known_rule_ids vacio, fail-closed."""
        repo = _setup_repo(tmp_path, with_files=True)
        cat_path = repo / "docs" / "normativa" / "rule-catalog.yaml"
        yaml = YAML(typ="safe", pure=True)
        yaml.version = (1, 2)
        yaml.allow_duplicate_keys = False
        with open(cat_path, "w", encoding="utf-8") as f:
            yaml.dump({"schema_version": "1.0", "repository": "sigma-system-specs", "rules": []}, f)
        dec_path = repo / "docs" / "normativa" / "institutional-decisions.yaml"
        data = load_yaml_strict(dec_path)
        data["decisions"] = [_decision_class2_pending()]
        with open(dec_path, "w", encoding="utf-8") as f:
            yaml.dump(data, f)
        with pytest.raises(InstitutionalDecisionsError, match="desconocid|regla|REG"):
            run_decisions_checks(repo, require_rule_cross_check=True)
