"""Validador estricto del dossier temprano de consulta institucional UNEG."""

from __future__ import annotations

import re
import sys
from pathlib import Path

from ruamel.yaml import YAML


class UnegDossierError(ValueError):
    """Error de validación del dossier de consulta institucional UNEG."""


_DEC_ID_RE = re.compile(r"^DEC-[0-9]{2,4}$")
_EXT_ID_RE = re.compile(r"^EXT-[A-Z0-9-]+$")
_BULLET_DEC_RE = re.compile(
    r"^- \*\*(DEC-[0-9]{2,4})\*\*: (.+?) \(`([^`]+)`, "
    r"`blocking_gate_active=(true|false)`(?:, reglas: ([^)]+))?\)\.$"
)
_BULLET_EXT_RE = re.compile(r"^- \*\*(EXT-[A-Z0-9-]+)\*\*: (.+)\.$")
_SEC_C3 = "## Decisiones bloqueantes de flujo pendientes de ratificación (CLASS_3_FLOW_BLOCKING)"
_SEC_C2 = (
    "## Decisiones provisionales pendientes de aval vigente o ratificación institucional "
    "(CLASS_2_PROVISIONAL_APPROVAL)"
)
_SEC_C1 = "## Decisiones operativas neutras informativas (CLASS_1_OPERATIONAL_NEUTRAL)"
_SEC_EXT = "## Fuentes externas citadas (UNAUDITED_EXTERNAL_SOURCE)"
_DECISION_CLASSES = {
    "CLASS_1_OPERATIONAL_NEUTRAL",
    "CLASS_2_PROVISIONAL_APPROVAL",
    "CLASS_3_FLOW_BLOCKING",
}


def _fail(message: str) -> None:
    raise UnegDossierError(message)


def load_yaml_strict(path: Path) -> object:
    """Carga YAML 1.2 en modo seguro rechazando claves duplicadas y errores de codificación."""
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise UnegDossierError(f"no se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        return yaml.load(text)
    except Exception as exc:
        raise UnegDossierError(f"YAML inválido en {path}: {exc}") from exc


def _split_sections(text: str) -> dict[str, list[str]]:
    sections: dict[str, list[str]] = {}
    current: str | None = None
    for line in text.splitlines():
        if line.startswith("## "):
            current = line.strip()
            if current in sections:
                _fail(f"sección duplicada en dossier: {current}")
            sections[current] = []
        elif current is not None:
            sections[current].append(line)
    return sections


def _parse_bullets(
    lines: list[str], pattern: re.Pattern[str], sec: str
) -> dict[str, tuple[str, ...]]:
    parsed: dict[str, tuple[str, ...]] = {}
    for line in lines:
        if not line.strip():
            continue
        match = pattern.fullmatch(line)
        if not match:
            _fail(f"{sec}: línea o viñeta fuera de formato canónico ({line!r})")
        key = match.group(1)
        if key in parsed:
            _fail(f"{sec}: identificador duplicado ({key})")
        parsed[key] = tuple((g.strip() if g is not None else "") for g in match.groups()[1:])
    return parsed


def _check_gate_invariants(
    dec_id: str, dec_class: str, status: str, gate: object, rules: list[str]
) -> None:
    if not isinstance(gate, bool):
        _fail(f"{dec_id}: blocking_gate_active debe ser booleano")
    if dec_class == "CLASS_3_FLOW_BLOCKING" and status != "UNEG_RATIFIED" and gate is not True:
        _fail(f"{dec_id}: CLASS_3 no ratificada exige blocking_gate_active=True")
    if (
        dec_class == "CLASS_2_PROVISIONAL_APPROVAL"
        and status in {"PENDING_UNEG", "REVOKED"}
        and gate is not True
    ):
        _fail(f"{dec_id}: CLASS_2 en {status} exige blocking_gate_active=True")
    if dec_class == "CLASS_1_OPERATIONAL_NEUTRAL" and (gate is not False or rules):
        _fail(f"{dec_id}: CLASS_1 exige blocking_gate_active=False y conflicting_rules vacío")


def validate_uneg_dossier(
    dossier_text: str,
    *,
    decisions: list[dict[str, object]],
    external_sources: list[dict[str, object]],
) -> dict[str, int]:
    """Verifica correspondencia exacta 1:1 entre dossier, decisiones y frontera externa."""
    if not isinstance(dossier_text, str) or not dossier_text.strip():
        _fail("dossier_text debe ser una cadena no vacía")
    for marker in ("BLOCKED_PENDING_UNEG_RESOLUTION", "UNAUDITED_EXTERNAL_SOURCE"):
        if marker not in dossier_text:
            _fail(f"el dossier omite el marcador obligatorio {marker}")
    sections = _split_sections(dossier_text)
    for req in (_SEC_C3, _SEC_C2, _SEC_C1, _SEC_EXT):
        if req not in sections:
            _fail(f"falta la sección obligatoria: {req}")
    maps = {
        "CLASS_3_FLOW_BLOCKING": _parse_bullets(sections[_SEC_C3], _BULLET_DEC_RE, _SEC_C3),
        "CLASS_2_PROVISIONAL_APPROVAL": _parse_bullets(sections[_SEC_C2], _BULLET_DEC_RE, _SEC_C2),
        "CLASS_1_OPERATIONAL_NEUTRAL": _parse_bullets(sections[_SEC_C1], _BULLET_DEC_RE, _SEC_C1),
    }
    all_keys = [k for m in maps.values() for k in m]
    if len(all_keys) != len(set(all_keys)):
        _fail("decisiones repetidas entre secciones del dossier")
    expected: dict[str, dict[str, tuple[str, str, str, str]]] = {
        cls: {} for cls in _DECISION_CLASSES
    }
    seen_ids: set[str] = set()
    for dec in decisions:
        if not isinstance(dec, dict):
            _fail("decisions[]: cada entrada debe ser un mapeo")
        dec_id, dec_class = dec.get("decision_id"), dec.get("decision_class")
        title, status = dec.get("title"), dec.get("ratification_status")
        rules = dec.get("conflicting_rules")
        if not isinstance(dec_id, str) or not _DEC_ID_RE.fullmatch(dec_id) or dec_id in seen_ids:
            _fail(f"decision_id inválido o duplicado ({dec_id!r})")
        if not isinstance(dec_class, str) or dec_class not in _DECISION_CLASSES:
            _fail(f"{dec_id}: decision_class inválida ({dec_class!r})")
        if not isinstance(title, str) or not title.strip() or not isinstance(status, str):
            _fail(f"{dec_id}: title y ratification_status deben ser cadenas válidas")
        if not isinstance(rules, list) or not all(isinstance(r, str) and r.strip() for r in rules):
            _fail(f"{dec_id}: conflicting_rules debe ser una lista de identificadores")
        _check_gate_invariants(dec_id, dec_class, status, dec.get("blocking_gate_active"), rules)
        seen_ids.add(dec_id)
        gate_str = str(dec["blocking_gate_active"]).lower()
        expected[dec_class][dec_id] = (title.strip(), status, gate_str, ", ".join(rules))
    for cls, actual in maps.items():
        if actual != expected[cls]:
            _fail(f"{cls}: decisiones, compuertas o reglas en dossier divergen del catálogo")
    ext_map = {
        k: v[0] for k, v in _parse_bullets(sections[_SEC_EXT], _BULLET_EXT_RE, _SEC_EXT).items()
    }
    expected_ext: dict[str, str] = {}
    for src in external_sources:
        if not isinstance(src, dict):
            _fail("external_sources[]: cada entrada debe ser un mapeo")
        law_id, law_name = src.get("law_id"), src.get("name")
        if (
            not isinstance(law_id, str)
            or not _EXT_ID_RE.fullmatch(law_id)
            or law_id in expected_ext
        ):
            _fail(f"law_id inválido o duplicado ({law_id!r})")
        if not isinstance(law_name, str) or not law_name.strip():
            _fail(f"{law_id}: name vacío")
        expected_ext[law_id] = law_name.strip()
    if ext_map != expected_ext:
        _fail("fuentes externas en dossier no coinciden 1:1 con external-boundary.yaml")
    return {
        "class3_blocking": len(maps["CLASS_3_FLOW_BLOCKING"]),
        "class2_provisional": len(maps["CLASS_2_PROVISIONAL_APPROVAL"]),
        "class1_neutral": len(maps["CLASS_1_OPERATIONAL_NEUTRAL"]),
        "external_sources": len(ext_map),
    }


def run_dossier_checks(repo_root: Path, *, require_file: bool = False) -> dict[str, int]:
    """Ejecuta la validación integral del dossier contra decisiones y frontera externa."""
    decisions_data = load_yaml_strict(repo_root / "docs/normativa/institutional-decisions.yaml")
    boundary_data = load_yaml_strict(repo_root / "docs/normativa/external-boundary.yaml")
    if not isinstance(decisions_data, dict) or not isinstance(
        decisions_data.get("decisions"), list
    ):
        _fail("institutional-decisions.yaml debe declarar decisions[]")
    if not isinstance(boundary_data, dict) or not isinstance(
        boundary_data.get("external_sources"), list
    ):
        _fail("external-boundary.yaml debe declarar external_sources[]")
    dossier_path = repo_root / "docs/certification/uneg-consultation-dossier.md"
    if not dossier_path.is_file():
        if require_file:
            _fail(f"archivo requerido ausente: {dossier_path}")
        return {
            "class3_blocking": 0,
            "class2_provisional": 0,
            "class1_neutral": 0,
            "external_sources": 0,
        }
    try:
        dossier_text = dossier_path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise UnegDossierError(f"no se puede leer {dossier_path}: {exc}") from exc
    return validate_uneg_dossier(
        dossier_text,
        decisions=decisions_data["decisions"],
        external_sources=boundary_data["external_sources"],
    )


if __name__ == "__main__":
    require_file = "--require-file" in sys.argv[1:]
    positional = [arg for arg in sys.argv[1:] if arg != "--require-file"]
    target = Path(positional[0]) if positional else Path.cwd()
    try:
        res = run_dossier_checks(target, require_file=require_file)
    except UnegDossierError as exc:
        print(f"FALLO: {exc}", file=sys.stderr)
        sys.exit(1)
    print(
        f"OK: dossier UNEG verificado (class3={res['class3_blocking']}, "
        f"class2={res['class2_provisional']}, class1={res['class1_neutral']}, "
        f"external={res['external_sources']})",
        file=sys.stderr,
    )
    sys.exit(0)
