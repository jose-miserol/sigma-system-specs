"""Validador determinista de canonical/rule-matrix.yaml y simetría bidireccional."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Any

from verification.validators.check_referential_integrity import (
    ReferentialIntegrityError,
    check_dag_no_cycles,
)
from verification.validators.rule_matrix_index import (
    RuleMatrixError,
    load_canonical_index,
    load_yaml_strict,
    validate_matrix_schema,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
ARTIFACT_FIELDS = (
    "tables",
    "columns",
    "stories",
    "openapi_operations",
    "fsm_transitions",
    "rbac_permissions",
    "ux_routes",
)


def _check_inline(
    kind: str,
    eid: str,
    refs: tuple[list[str], list[str], list[str]],
    is_f2: bool,
    ctx: tuple[set[str], set[str], set[str], set[str]],
    pairs: set[tuple[str, str, str]],
) -> None:
    nrefs, drefs, arefs = refs
    in_scope, active, known_decs, known_adrs = ctx
    regs = [r for r in nrefs if r != "OPERATIONAL_EXTENSION"]
    for r in regs:
        if r not in active:
            raise RuleMatrixError(f"{kind} '{eid}' cita regla inexistente '{r}'")
        if is_f2 and r in in_scope:
            raise RuleMatrixError(f"Elemento Fase 2 {kind} '{eid}' mapeado a IN_SCOPE_S0 '{r}'")
        if not is_f2:
            pairs.add((r, kind, eid))
    if is_f2:
        return
    has_op = "OPERATIONAL_EXTENSION" in nrefs
    if not regs and not has_op:
        raise RuleMatrixError(f"Elemento Sprint 0 {kind} '{eid}' sin respaldo normativo")
    if has_op and not (any(d in known_decs for d in drefs) or any(a in known_adrs for a in arefs)):
        raise RuleMatrixError(f"{kind} '{eid}': OPERATIONAL_EXTENSION sin DEC-* ni ADR-* válido")
    if any(d not in known_decs for d in drefs) or any(a not in known_adrs for a in arefs):
        raise RuleMatrixError(f"{kind} '{eid}' cita decisión o ADR inexistente")


def _check_entry_refs(
    entry: dict[str, Any], is_s0: bool, idx: dict[str, Any], pairs: set[tuple[str, str, str]]
) -> None:
    rid = entry["rule_id"]
    for t in entry["tables"]:
        if t not in idx["dbml_tables"] or t not in idx["sql_tables"]:
            raise RuleMatrixError(f"{rid}: tabla inexistente '{t}'")
        if is_s0 and t in idx["fase2_tables"]:
            raise RuleMatrixError(f"{rid} referencia tabla Fase 2 '{t}'")
        pairs.add((rid, "table", t))
    for tc in entry["columns"]:
        t, c = tc.split(".", 1)
        if c not in idx["dbml_tables"].get(t, {}) or c not in idx["sql_tables"].get(t, {}):
            raise RuleMatrixError(f"{rid}: columna inexistente '{tc}'")
        if is_s0 and t in idx["fase2_tables"]:
            raise RuleMatrixError(f"{rid} referencia columna Fase 2 '{tc}'")
        pairs.add((rid, "table", t))
    for fld, kind, pool in (
        ("stories", "story", idx["stories"]),
        ("openapi_operations", "openapi", idx["ops"]),
        ("fsm_transitions", "fsm", idx["transitions"]),
        ("rbac_permissions", "rbac", idx["perms"]),
        ("ux_routes", "ux", idx["routes"]),
    ):
        for eid in entry[fld]:
            if eid not in pool:
                raise RuleMatrixError(f"{rid}: {kind} inexistente '{eid}'")
            if is_s0 and (pool[eid].get("x-phase") == "fase2" or pool[eid].get("phase") == "fase2"):
                raise RuleMatrixError(f"{rid} referencia {kind} Fase 2 '{eid}'")
            pairs.add((rid, kind, eid))


def _check_precedence(
    entry: dict[str, Any],
    cat_rule: dict[str, Any],
    class3: dict[str, set[str]],
    class2: dict[str, set[str]],
    ext_cited: dict[str, set[str]],
    decs: dict[str, Any],
) -> None:
    rid, status = entry["rule_id"], entry["coverage_status"]
    scope = cat_rule.get("scope_classification")
    validity = (cat_rule.get("validity_analysis") or {}).get("validity_status")
    cat_ext = (cat_rule.get("interpretation_and_automation") or {}).get("external_law_refs") or []
    has_art = any(entry[f] for f in ARTIFACT_FIELDS)
    drefs = set(entry["decision_refs"])
    if validity == "PARTIALLY_AMENDED" and not entry.get("amendment_note"):
        raise RuleMatrixError(f"{rid} es PARTIALLY_AMENDED y requiere amendment_note")
    out_scopes = {"EXCLUDED_S0_SCOPE", "PHASE_2_DEFERRED", "REPEALED_BY_RESOLUTION"}
    if scope in out_scopes or validity == "REPEALED":
        if status != "OUT_OF_SPRINT0_SCOPE":
            raise RuleMatrixError(f"{rid} ({scope}/{validity}) debe ser OUT_OF_SPRINT0_SCOPE")
    elif scope == "PARTIALLY_EXCLUDED_SENIORITY_ONLY":
        if status != "PARTIALLY_IMPLEMENTED_SENIORITY_ONLY":
            raise RuleMatrixError(f"{rid} debe ser PARTIALLY_IMPLEMENTED_SENIORITY_ONLY")
    elif rid in class3:
        if status != "BLOCKED_BY_DECISION":
            raise RuleMatrixError(f"{rid} tiene decisión CLASS_3 y debe ser BLOCKED_BY_DECISION")
        missing_c3 = sorted(class3[rid] - drefs)
        if missing_c3:
            raise RuleMatrixError(f"{rid}: faltan CLASS_3 sin reciprocidad: {missing_c3}")
    elif cat_ext and not has_art:
        if status != "EXTERNAL_LAW_BOUNDARY":
            raise RuleMatrixError(f"{rid} tiene frontera externa y debe ser EXTERNAL_LAW_BOUNDARY")
        if not set(cat_ext).issubset(set(entry["external_refs"])):
            raise RuleMatrixError(f"{rid}: EXTERNAL_LAW_BOUNDARY exige external_refs completo")
    elif status == "EXTERNAL_LAW_BOUNDARY":
        raise RuleMatrixError(f"{rid}: EXTERNAL_LAW_BOUNDARY inválido")
    elif status in {"IMPLEMENTED", "MODELADA"}:
        if not has_art:
            raise RuleMatrixError(f"{rid}: {status} exige >= 1 artefacto")
    elif status == "DECLARATIVE_NO_SOFTWARE_FLOW":
        if has_art:
            raise RuleMatrixError(f"{rid}: DECLARATIVE_NO_SOFTWARE_FLOW no admite artefactos")
    else:
        raise RuleMatrixError(f"{rid} ({scope}) no admite coverage_status='{status}'")
    if rid in class2:
        missing_c2 = sorted(class2[rid] - drefs)
        if missing_c2:
            raise RuleMatrixError(f"{rid}: faltan CLASS_2 sin reciprocidad: {missing_c2}")
    for did in entry["decision_refs"]:
        dec = decs.get(did)
        if not dec:
            raise RuleMatrixError(f"{rid}: decisión inexistente '{did}'")
        if dec.get("decision_class") in {
            "CLASS_2_PROVISIONAL_APPROVAL",
            "CLASS_3_FLOW_BLOCKING",
        } and rid not in (dec.get("conflicting_rules") or []):
            raise RuleMatrixError(f"{rid}: decisión {did} sin reciprocidad en conflicting_rules")
    if any(eid not in ext_cited or rid not in ext_cited[eid] for eid in entry["external_refs"]):
        raise RuleMatrixError(f"{rid}: fuente externa inexistente o sin reciprocidad")


def _load_normative_context(
    repo_root: Path,
) -> tuple[Any, Any, dict[str, set[str]], dict[str, set[str]], Any]:
    cat = load_yaml_strict(repo_root / "docs/normativa/rule-catalog.yaml")
    active = {d["doc_version_id"] for d in cat.get("documents", []) if d.get("active")}
    cat_rules = {r["rule_id"]: r for r in cat.get("rules", []) if r.get("doc_version_id") in active}
    dec_doc = load_yaml_strict(repo_root / "docs/normativa/institutional-decisions.yaml")
    decs = {d["decision_id"]: d for d in dec_doc.get("decisions", [])}
    class3: dict[str, set[str]] = {}
    class2: dict[str, set[str]] = {}
    for did, dec in decs.items():
        if not dec.get("blocking_gate_active"):
            continue
        target = (
            class3
            if dec.get("decision_class") == "CLASS_3_FLOW_BLOCKING"
            else class2
            if dec.get("decision_class") == "CLASS_2_PROVISIONAL_APPROVAL"
            else None
        )
        if target is not None:
            for rid in dec.get("conflicting_rules") or []:
                target.setdefault(rid, set()).add(did)
    for rid, r in cat_rules.items():
        did = (r.get("interpretation_and_automation") or {}).get("institutional_decision_id")
        dec = decs.get(did)
        if not dec or not dec.get("blocking_gate_active"):
            continue
        if dec.get("decision_class") == "CLASS_3_FLOW_BLOCKING":
            class3.setdefault(rid, set()).add(did)
        elif dec.get("decision_class") == "CLASS_2_PROVISIONAL_APPROVAL":
            class2.setdefault(rid, set()).add(did)
    ext_doc = load_yaml_strict(repo_root / "docs/normativa/external-boundary.yaml")
    ext_cited = {
        e["law_id"]: set(e.get("cited_by_rules") or []) for e in ext_doc.get("external_sources", [])
    }
    return cat_rules, decs, class3, class2, ext_cited


def _verify_inline_symmetry(
    idx: dict[str, Any],
    ctx: tuple[set[str], set[str], set[str], set[str]],
    m_pairs: set[tuple[str, str, str]],
) -> None:
    i_pairs: set[tuple[str, str, str]] = set()
    for t, inf in idx["dbml_notes"].items():
        nr = sorted(inf["regs"]) + (["OPERATIONAL_EXTENSION"] if inf["op_ext"] else [])
        _check_inline(
            "table",
            t,
            (nr, sorted(inf["decs"]), sorted(inf["adrs"])),
            t in idx["fase2_tables"],
            ctx,
            i_pairs,
        )
    sources = (
        ("story", idx["stories"], "normative_refs", "decision_refs", "adr_refs"),
        ("openapi", idx["ops"], "x-normative-refs", "x-decision-refs", "x-adr-refs"),
        ("fsm", idx["transitions"], "normative_refs", "decision_refs", "adr_refs"),
        ("rbac", idx["perms"], "normative_refs", "decision_refs", "adr_refs"),
        ("ux", idx["routes"], "normative_refs", "decision_refs", "adr_refs"),
    )
    for kind, pool, rk, dk, ak in sources:
        for eid, obj in pool.items():
            is_f2 = (
                obj.get("phase") == "fase2"
                or obj.get("x-phase") == "fase2"
                or (kind == "rbac" and obj.get("status") != "active")
            )
            refs = (list(obj.get(rk) or []), list(obj.get(dk) or []), list(obj.get(ak) or []))
            _check_inline(kind, eid, refs, is_f2, ctx, i_pairs)
    if m_pairs != i_pairs:
        om, oi = sorted(m_pairs - i_pairs)[:5], sorted(i_pairs - m_pairs)[:5]
        raise RuleMatrixError(f"Asimetría bidireccional: solo_matriz={om} solo_inline={oi}")


def validate_rule_matrix(
    repo_root: Path = REPO_ROOT, *, check_inline: bool = True
) -> dict[str, Any]:
    """Valida canonical/rule-matrix.yaml, integridad referencial, precedencia, simetría y DAG."""
    try:
        check_dag_no_cycles(repo_root)
    except ReferentialIntegrityError as exc:
        raise RuleMatrixError(f"DAG canónico inválido: {exc}") from exc
    matrix = load_yaml_strict(repo_root / "canonical/rule-matrix.yaml")
    validate_matrix_schema(repo_root, matrix)
    cat_rules, decs, class3, class2, ext_cited = _load_normative_context(repo_root)
    in_scope = {k for k, v in cat_rules.items() if v.get("scope_classification") == "IN_SCOPE_S0"}
    idx = load_canonical_index(repo_root)
    seen, m_pairs = set(), set()
    for entry in matrix["rules"]:
        rid = entry["rule_id"]
        if rid in seen or rid not in cat_rules:
            raise RuleMatrixError(f"rule_id duplicado o fuera de catálogo activo: {rid}")
        seen.add(rid)
        _check_precedence(entry, cat_rules[rid], class3, class2, ext_cited, decs)
        _check_entry_refs(entry, rid in in_scope, idx, m_pairs)
    missing = sorted(set(cat_rules) - seen)
    if missing:
        raise RuleMatrixError(f"Faltan {len(missing)} reglas activas: {missing[:5]}")
    if check_inline:
        _verify_inline_symmetry(idx, (in_scope, set(cat_rules), set(decs), idx["adrs"]), m_pairs)
    return {"active_rules": len(cat_rules), "checked_inline": check_inline}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Valida canonical/rule-matrix.yaml y simetría.")
    parser.add_argument("--matrix-only", action="store_true", help="Omite simetría inline.")
    try:
        res = validate_rule_matrix(REPO_ROOT, check_inline=not parser.parse_args(argv).matrix_only)
        print(f"[OK] rule-matrix ({res['active_rules']} reglas, inline={res['checked_inline']})")
        return 0
    except RuleMatrixError as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
