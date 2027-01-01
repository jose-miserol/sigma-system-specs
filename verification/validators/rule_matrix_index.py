"""Carga YAML 1.2, validación rule-matrix.v1 e indexación canónica."""

from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

from jsonschema import Draft202012Validator, FormatChecker
from ruamel.yaml import YAML

from verification.validators.check_referential_integrity import (
    ReferentialIntegrityError,
    _parse_dbml,
    _parse_sql,
    _split_blocks,
)

_REG_PAT = re.compile(r"REG-[A-Z0-9-]+")
_DEC_PAT = re.compile(r"DEC-[0-9]{2,4}")
_ADR_PAT = re.compile(r"ADR-[0-9]{4}")


class RuleMatrixError(ValueError):
    """Error de validación de la matriz normativa atómica o anclaje bidireccional."""


def load_yaml_strict(path: Path) -> dict[str, Any]:
    """Carga un archivo YAML 1.2 estricto prohibiendo claves duplicadas."""
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise RuleMatrixError(f"No se puede leer {path}: {exc}") from exc
    y = YAML(typ="safe", pure=True)
    y.version, y.allow_duplicate_keys = (1, 2), False
    try:
        data = y.load(text)
    except Exception as exc:
        raise RuleMatrixError(f"YAML 1.2 inválido en {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise RuleMatrixError(f"{path}: la raíz debe ser un objeto YAML")
    return data


def validate_matrix_schema(repo_root: Path, matrix: dict[str, Any]) -> None:
    """Valida el documento de matriz contra audit/schemas/rule-matrix.v1.schema.json."""
    checker = FormatChecker()
    if not {"date-time", "date"}.issubset(checker.checkers):
        raise RuleMatrixError("FormatChecker sin soporte date/date-time")
    sp = repo_root / "audit/schemas/rule-matrix.v1.schema.json"
    try:
        schema = json.loads(sp.read_text(encoding="utf-8"))
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise RuleMatrixError(f"No se puede cargar {sp}: {exc}") from exc
    errs = sorted(
        Draft202012Validator(schema, format_checker=checker).iter_errors(matrix),
        key=lambda e: list(e.absolute_path),
    )
    if errs:
        raise RuleMatrixError(f"rule-matrix.v1 en {list(errs[0].absolute_path)}: {errs[0].message}")


def load_canonical_index(repo_root: Path) -> dict[str, Any]:
    """Construye el índice completo de artefactos de canonical/ y docs/adr/."""
    try:
        dbml_text = (repo_root / "canonical/schema.dbml").read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise RuleMatrixError(f"No se puede leer canonical/schema.dbml: {exc}") from exc
    _, d_tables, _, _ = _parse_dbml(dbml_text)
    sql_files = sorted((repo_root / "canonical/migrations").glob("*.sql"))
    try:
        _, s_tables, _, _ = _parse_sql(sql_files) if sql_files else ({}, d_tables, {}, set())
    except ReferentialIntegrityError as exc:
        raise RuleMatrixError(f"Migraciones SQL inválidas: {exc}") from exc
    fase2 = {
        ln.strip()
        for m in re.finditer(r"TableGroup\s+(\w+)[^{]*\{([^}]*)\}", dbml_text)
        if m.group(1).startswith(("m08_", "m09_"))
        for ln in m.group(2).splitlines()
        if ln.strip() and not ln.strip().startswith("//")
    }
    notes: dict[str, dict[str, set[str]]] = {}
    for tname, body in _split_blocks(dbml_text, "Table"):
        regs, decs, adrs, op_ext = set(), set(), set(), set()
        for ln in (x.strip() for x in body.splitlines() if x.strip().startswith("Note:")):
            regs.update(_REG_PAT.findall(ln))
            decs.update(_DEC_PAT.findall(ln))
            adrs.update(_ADR_PAT.findall(ln))
            if "OPERATIONAL_EXTENSION" in ln:
                op_ext.add("YES")
        notes[tname] = {"regs": regs, "decs": decs, "adrs": adrs, "op_ext": op_ext}
    ops = {
        op["operationId"]: op
        for item in (
            load_yaml_strict(repo_root / "canonical/openapi.yaml").get("paths") or {}
        ).values()
        if isinstance(item, dict)
        for meth, op in item.items()
        if meth in {"get", "post", "put", "patch", "delete"}
        and isinstance(op, dict)
        and isinstance(op.get("operationId"), str)
    }
    trs = {
        tr["transition_id"]: tr
        for m in (load_yaml_strict(repo_root / "canonical/fsm.yaml").get("machines") or {}).values()
        for tr in (m or {}).get("transitions") or []
    }
    adr_dir = repo_root / "docs/adr"
    return {
        "dbml_tables": d_tables,
        "sql_tables": s_tables,
        "fase2_tables": fase2,
        "dbml_notes": notes,
        "stories": {
            s["story_id"]: s
            for s in load_yaml_strict(repo_root / "canonical/stories.yaml").get("stories", [])
        },
        "ops": ops,
        "transitions": trs,
        "perms": {
            p["id"]: p
            for p in load_yaml_strict(repo_root / "canonical/rbac.yaml").get("permissions", [])
        },
        "routes": {
            r["path"]: r
            for r in load_yaml_strict(repo_root / "canonical/ux-routes.yaml").get("screens", [])
        },
        "adrs": {p.stem for p in adr_dir.glob("ADR-*.md")} if adr_dir.is_dir() else set(),
    }
