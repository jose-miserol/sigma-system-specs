"""Pruebas positivas y matriz negativa completa para check_rule_matrix.py."""

from __future__ import annotations

import shutil
from pathlib import Path
from typing import Any

import pytest
from ruamel.yaml import YAML

from verification.validators.check_rule_matrix import validate_rule_matrix
from verification.validators.rule_matrix_index import RuleMatrixError

REPO_ROOT = Path(__file__).resolve().parents[2]
_R41 = "REG-RPA-ART-041"
_KEYS = (
    "tables", "columns", "stories", "openapi_operations", "fsm_transitions",
    "rbac_permissions", "ux_routes", "decision_refs", "external_refs",
)  # fmt: skip
_P1 = f"{{id: 'ascenso:crear', phase: sprint0, status: active, normative_refs: [{_R41}]}}"
_SQL = (
    "-- sigma-migration: id=0001_init | class=TRANSACTIONAL | "
    "backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0001_init.sql\n"
    "BEGIN;\nSET LOCAL lock_timeout = '5s';\n"
    'CREATE TABLE "solicitud_ascenso" (\n  "id" uuid PRIMARY KEY,\n  "cat" varchar\n);\n'
    'CREATE TABLE "historial_antiguedad" (\n  "id" uuid PRIMARY KEY\n);\n'
    'CREATE TABLE "cargo_rsi" (\n  "id" uuid PRIMARY KEY\n);\nCOMMIT;\n'
)
_CAT = (
    "documents: [{doc_version_id: RPA_2022_T, active: true}]\nrules:\n"
    "  - {rule_id: REG-RPA-ART-041, doc_version_id: RPA_2022_T, scope_classification: IN_SCOPE_S0, validity_analysis: {validity_status: IN_FORCE}, interpretation_and_automation: {external_law_refs: []}}\n"  # noqa: E501
    "  - {rule_id: REG-RPA-ART-005, doc_version_id: RPA_2022_T, scope_classification: IN_SCOPE_S0, validity_analysis: {validity_status: IN_FORCE}, interpretation_and_automation: {external_law_refs: []}}\n"  # noqa: E501
    "  - {rule_id: REG-RPA-ART-088, doc_version_id: RPA_2022_T, scope_classification: IN_SCOPE_S0, validity_analysis: {validity_status: IN_FORCE}, interpretation_and_automation: {external_law_refs: [EXT-CRBV]}}\n"  # noqa: E501
    "  - {rule_id: REG-RPA-ART-143, doc_version_id: RPA_2022_T, scope_classification: PARTIALLY_EXCLUDED_SENIORITY_ONLY, validity_analysis: {validity_status: IN_FORCE}, interpretation_and_automation: {external_law_refs: []}}\n"  # noqa: E501
    "  - {rule_id: REG-RPA-ART-106, doc_version_id: RPA_2022_T, scope_classification: EXCLUDED_S0_SCOPE, validity_analysis: {validity_status: IN_FORCE}, interpretation_and_automation: {external_law_refs: []}}\n"  # noqa: E501
)
_FILES = {
    "docs/adr/ADR-0001.md": "# ADR-0001\n",
    "docs/normativa/rule-catalog.yaml": _CAT,
    "canonical/migrations/0001_init.sql": _SQL,
    "canonical/schema.dbml": (
        f"Table solicitud_ascenso {{\n  id uuid [pk]\n  cat varchar\n  Note: '[{_R41}]'\n}}\n"
        "Table historial_antiguedad {\n  id uuid [pk]\n  Note: '[REG-RPA-ART-143]'\n}\n"
        "Table cargo_rsi {\n  id uuid [pk]\n  Note: 'F2'\n}\nTableGroup m08_fase2 {\n  cargo_rsi\n}\n"  # noqa: E501
    ),
    "canonical/stories.yaml": f"stories:\n  - {{story_id: HU-ASC-01, phase: sprint0, normative_refs: [{_R41}]}}\n",  # noqa: E501
    "canonical/openapi.yaml": (
        "openapi: '3.1.0'\npaths:\n  /api/v1/ascensos:\n    post:\n"
        f"      {{operationId: crearAscenso, x-phase: sprint0, x-normative-refs: [{_R41}]}}\n"
        "  /api/v1/admin-rsi/cargos:\n    get: {operationId: listarRsi, x-phase: fase2}\n"
    ),
    "canonical/fsm.yaml": f"machines:\n  ASC:\n    transitions:\n      - {{transition_id: ASC-T01, normative_refs: [{_R41}]}}\n",  # noqa: E501
    "canonical/rbac.yaml": f"permissions:\n  - {_P1}\n  - {{id: 'rsi:ver', phase: fase2, status: locked}}\n",  # noqa: E501
    "canonical/ux-routes.yaml": f"routes:\n  - {{route: /ascenso, phase: sprint0, normative_refs: [{_R41}]}}\n",  # noqa: E501
    "docs/normativa/institutional-decisions.yaml": (
        "decisions:\n"
        "  - {decision_id: DEC-01, decision_class: CLASS_3_FLOW_BLOCKING, "
        "blocking_gate_active: true, conflicting_rules: [REG-RPA-ART-005]}\n"
        "  - {decision_id: DEC-02, decision_class: CLASS_3_FLOW_BLOCKING, "
        "blocking_gate_active: true, conflicting_rules: [REG-RPA-ART-005]}\n"
        "  - {decision_id: DEC-16, decision_class: CLASS_2_PROVISIONAL_APPROVAL, "
        "blocking_gate_active: true, conflicting_rules: [REG-RPA-ART-041]}\n"
        "  - {decision_id: DEC-17, decision_class: CLASS_2_PROVISIONAL_APPROVAL, "
        "blocking_gate_active: true, conflicting_rules: [REG-RPA-ART-005]}\n"
    ),
    "docs/normativa/external-boundary.yaml": "external_sources:\n  - {law_id: EXT-CRBV, cited_by_rules: [REG-RPA-ART-088]}\n",  # noqa: E501
}


def _dump(path: Path, data: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    y = YAML(typ="safe", pure=True)
    y.version = (1, 2)
    with path.open("w", encoding="utf-8", newline="\n") as fh:
        y.dump(data, fh)


def _rule(rid: str, status: str, **kw: Any) -> dict[str, Any]:
    return {
        "rule_id": rid,
        "coverage_status": status,
        "rationale": f"OK {rid}",
        "amendment_note": None,
        **{k: [] for k in _KEYS},
        **kw,
    }


def _seed(tmp_path: Path) -> Path:
    dst = tmp_path / "audit/schemas/rule-matrix.v1.schema.json"
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(REPO_ROOT / "audit/schemas/rule-matrix.v1.schema.json", dst)
    for rel, txt in _FILES.items():
        p = tmp_path / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(txt, encoding="utf-8")
    rules = [
        _rule(
            _R41,
            "IMPLEMENTED",
            tables=["solicitud_ascenso"],
            columns=["solicitud_ascenso.cat"],
            stories=["HU-ASC-01"],
            openapi_operations=["crearAscenso"],
            fsm_transitions=["ASC-T01"],
            rbac_permissions=["ascenso:crear"],
            ux_routes=["/ascenso"],
            decision_refs=["DEC-16"],
        ),
        _rule(
            "REG-RPA-ART-005",
            "BLOCKED_BY_DECISION",
            decision_refs=["DEC-01", "DEC-02", "DEC-17"],
        ),
        _rule("REG-RPA-ART-088", "EXTERNAL_LAW_BOUNDARY", external_refs=["EXT-CRBV"]),
        _rule(
            "REG-RPA-ART-143",
            "PARTIALLY_IMPLEMENTED_SENIORITY_ONLY",
            tables=["historial_antiguedad"],
        ),  # noqa: E501
        _rule("REG-RPA-ART-106", "OUT_OF_SPRINT0_SCOPE"),
    ]
    _dump(
        tmp_path / "canonical/rule-matrix.yaml",
        {"schema_version": "1.0", "repository": "sigma-system-specs", "rules": rules},
    )
    return tmp_path


def test_mini_repo_passes_and_rejects_all_negative_cases(tmp_path: Path) -> None:
    assert validate_rule_matrix(_seed(tmp_path / "ok"), check_inline=True)["active_rules"] == 5
    y, out = YAML(typ="safe", pure=True), _rule(_R41, "OUT_OF_SPRINT0_SCOPE")
    for name, mut, match in (
        ("orphan", lambda m: m["rules"].pop(), "Faltan"),
        ("dup", lambda m: m["rules"].append(dict(m["rules"][0])), "rule-matrix.v1"),
        ("col", lambda m: m["rules"][0]["columns"].append("solicitud_ascenso.no"), "columna"),
        ("dec", lambda m: m["rules"][1].update({"decision_refs": ["DEC-99"]}), "reciprocidad"),
        (
            "c3_partial",
            lambda m: m["rules"][1].update({"decision_refs": ["DEC-01", "DEC-17"]}),
            "CLASS_3",
        ),
        ("c2_missing", lambda m: m["rules"][0].update({"decision_refs": []}), "CLASS_2"),
        (
            "c2_unrecip",
            lambda m: m["rules"][0].update({"decision_refs": ["DEC-16", "DEC-17"]}),
            "conflicting_rules",
        ),
        (
            "ext",
            lambda m: m["rules"][2].update({"external_refs": ["EXT-NO"]}),
            "EXTERNAL_LAW_BOUNDARY",
        ),
        (
            "ext_down",
            lambda m: m["rules"][2].update(
                {"coverage_status": "DECLARATIVE_NO_SOFTWARE_FLOW", "external_refs": []}
            ),
            "EXTERNAL_LAW_BOUNDARY",
        ),
        ("out", lambda m: m["rules"].__setitem__(0, out), "no admite"),
    ):
        repo = _seed(tmp_path / name)
        mpath = repo / "canonical/rule-matrix.yaml"
        data = y.load(mpath.read_text(encoding="utf-8"))
        mut(data)
        _dump(mpath, data)
        with pytest.raises(RuleMatrixError, match=match):
            validate_rule_matrix(repo, check_inline=False)
    p2 = f"{{id: 'rsi:ver', phase: fase2, status: locked, normative_refs: [{_R41}]}}"
    asym_yml = "machines:\n  ASC:\n    transitions:\n      - {transition_id: ASC-T01, normative_refs: [OPERATIONAL_EXTENSION], adr_refs: [ADR-0001]}\n"  # noqa: E501
    opext_yml = (
        "routes:\n  - {route: /ascenso, phase: sprint0, normative_refs: [OPERATIONAL_EXTENSION]}\n"  # noqa: E501
    )
    for name, rel, txt, chk, match in (
        ("asym", "canonical/fsm.yaml", asym_yml, True, "Asimetría"),
        ("opext", "canonical/ux-routes.yaml", opext_yml, True, "OPERATIONAL_EXTENSION"),
        ("fase2", "canonical/rbac.yaml", f"permissions:\n  - {_P1}\n  - {p2}\n", True, "Fase 2"),
        ("dupyaml", "canonical/rule-matrix.yaml", "a: 1\na: 2\n", False, "YAML 1.2"),
        ("dag", "canonical/fsm.yaml", "ref: rule-matrix.yaml\n", False, "DAG"),
    ):
        repo = _seed(tmp_path / name)
        (repo / rel).write_text(txt, encoding="utf-8")
        with pytest.raises(RuleMatrixError, match=match):
            validate_rule_matrix(repo, check_inline=chk)
