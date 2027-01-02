"""Validador de canonical/rbac.yaml (rbac.v1) frente a la linea base de roles y permisos."""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator
from ruamel.yaml import YAML

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_SCHEMA_PATH = Path(__file__).resolve().parent / "rbac.v1.schema.json"
DEFAULT_RBAC_PATH = ROOT / "canonical" / "rbac.yaml"

EXPECTED_HUMAN_ROLES = 33
EXPECTED_SPRINT0_ROLES = 24
EXPECTED_PHASE2_ROLES = 9
EXPECTED_AGENTS = 9
EXPECTED_PERMISSIONS = 188
EXPECTED_EXTENSIONS = 6
EXPECTED_PHASE2_PERMISSIONS = 53
EXPECTED_DEFERRED_AGENT = "CALCULADOR_DE_BAREMO"


class RbacError(ValueError):
    """Error lanzado cuando falla una invariante de canonical/rbac.yaml."""


def load_yaml_strict(path: Path) -> object:
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise RbacError(f"no se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        return yaml.load(text)
    except Exception as exc:
        raise RbacError(f"YAML invalido en {path}: {exc}") from exc


def validate_schema(data: object, schema_path: Path = DEFAULT_SCHEMA_PATH) -> None:
    try:
        schema = json.loads(schema_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        raise RbacError(f"esquema invalido o ilegible {schema_path}: {exc}") from exc
    errores = sorted(Draft202012Validator(schema).iter_errors(data), key=lambda e: list(e.path))
    if errores:
        detalle = "; ".join(
            f"{'/'.join(str(p) for p in e.path) or '(raiz)'}: {e.message}" for e in errores[:8]
        )
        raise RbacError(f"rbac invalido frente a {schema_path}: {detalle}")


def validate_rules(data: dict, *, require_grants: bool = True) -> None:
    roles = {r["id"]: r for r in data["roles"]}
    perms = {p["id"]: p for p in data["permissions"]}
    agents = {a["id"]: a for a in data["agents"]}
    for coleccion, items, clave in (
        ("roles", data["roles"], "id"),
        ("agents", data["agents"], "id"),
        ("permissions", data["permissions"], "id"),
    ):
        if len({i[clave] for i in items}) != len(items):
            raise RbacError(f"{coleccion}: identificadores duplicados")

    if len(roles) != EXPECTED_HUMAN_ROLES:
        raise RbacError(f"se esperaban {EXPECTED_HUMAN_ROLES} roles humanos, hay {len(roles)}")
    fase2 = [r for r in roles.values() if r["phase"] == "fase2"]
    sprint0 = [r for r in roles.values() if r["phase"] == "sprint0"]
    if len(sprint0) != EXPECTED_SPRINT0_ROLES or len(fase2) != EXPECTED_PHASE2_ROLES:
        raise RbacError("el reparto Sprint 0 / Fase 2 de roles no es 24/9")
    for r in roles.values():
        if (r["phase"] == "fase2") != (r["status"] == "blocked"):
            raise RbacError(f"rol {r['id']}: Fase 2 debe estar bloqueada y Sprint 0 activo")

    if len(agents) != EXPECTED_AGENTS:
        raise RbacError(f"se esperaban {EXPECTED_AGENTS} agentes, hay {len(agents)}")
    for a in agents.values():
        diferido = a["id"] == EXPECTED_DEFERRED_AGENT
        if diferido != (a["status"] == "deferred") or diferido != (a["phase"] == "fase2"):
            raise RbacError(
                f"agente {a['id']}: solo {EXPECTED_DEFERRED_AGENT} puede estar diferido en Fase 2"
            )

    if (
        len(perms) != EXPECTED_PERMISSIONS + EXPECTED_EXTENSIONS
        or sum("extension_story" in p for p in perms.values()) != EXPECTED_EXTENSIONS
    ):
        raise RbacError("inventario de permisos de base y extensiones incorrecto")
    bloqueados = [p for p in perms.values() if p["status"] == "blocked"]
    if len(bloqueados) != EXPECTED_PHASE2_PERMISSIONS:
        raise RbacError(f"se esperaban {EXPECTED_PHASE2_PERMISSIONS} permisos de Fase 2")
    for p in perms.values():
        if (p["phase"] == "fase2") != (p["status"] == "blocked"):
            raise RbacError(f"permiso {p['id']}: Fase 2 debe estar bloqueado")

    vistos: set[tuple[str, str, str | None]] = set()
    concedidos: set[str] = set()
    for g in data["grants"]:
        if g["role"] not in roles:
            raise RbacError(f"grant con rol inexistente: {g['role']}")
        if g["permission"] not in perms:
            raise RbacError(f"grant con permiso inexistente: {g['permission']}")
        clave = (g["role"], g["permission"], g.get("regime"))
        if clave in vistos:
            raise RbacError(f"grant duplicado: {clave}")
        vistos.add(clave)
        concedidos.add(g["permission"])
        if g["role"] in {"ROLE_JURADO", "ROLE_PRESIDENTE_JURADO"} and (
            g.get("regime") is None or g.get("applies_to") is None
        ):
            raise RbacError(
                f"grant de {g['role']} requiere regime y applies_to: "
                f"{g['permission']} @{g['source_refs']}"
            )
    if require_grants:
        sin_grant = sorted(set(perms) - concedidos)
        if sin_grant:
            raise RbacError(f"permisos sin ningun grant: {', '.join(sin_grant[:5])}")
        for r in roles.values():
            if not any(g["role"] == r["id"] for g in data["grants"]):
                raise RbacError(f"rol sin grants: {r['id']}")
    for actor in data["unmapped_actors"]:
        if actor["name"] in roles or actor["name"] in agents:
            raise RbacError(f"actor no mapeado ya modelado como rol o agente: {actor['name']}")


def validate_source(data: dict, root: Path = ROOT) -> None:
    baseline = root / data["source"]["path"]
    try:
        contenido = baseline.read_bytes()
    except OSError as exc:
        raise RbacError(f"no se puede leer la linea base {baseline}: {exc}") from exc
    if hashlib.sha256(contenido).hexdigest() != data["source"]["sha256"]:
        raise RbacError("sha256 de la linea base no coincide con source.sha256")
    lineas_lista = contenido.decode("utf-8").splitlines()
    lineas = len(lineas_lista)
    refs = [
        r
        for coleccion in ("roles", "agents", "permissions", "grants", "unmapped_actors")
        for item in data[coleccion]
        for r in item["source_refs"]
    ]
    fuera = sorted({r for r in refs if r > lineas})
    if fuera:
        raise RbacError(f"source_refs fuera de la linea base ({lineas} lineas): {fuera[:5]}")
    for p in data.get("permissions", []):
        refs_p = p.get("source_refs", [])
        if not refs_p:
            continue
        linea_idx = refs_p[0] - 1
        if 0 <= linea_idx < len(lineas_lista):
            texto = lineas_lista[linea_idx].lower()
            tiene_ext = "extensión operativa" in texto or "extension_story" in p
            if p.get("operational_extension") is not tiene_ext:
                raise RbacError(
                    f"permiso {p['id']}: operational_extension={p.get('operational_extension')} "
                    f"no coincide con marca de linea base {refs_p[0]}"
                )


def run_checks(
    rbac_path: Path = DEFAULT_RBAC_PATH,
    schema_path: Path = DEFAULT_SCHEMA_PATH,
    *,
    require_grants: bool = True,
) -> dict:
    data = load_yaml_strict(rbac_path)
    validate_schema(data, schema_path)
    validate_rules(data, require_grants=require_grants)
    validate_source(data)
    return data


def main() -> int:
    try:
        run_checks(require_grants="--allow-empty-grants" not in sys.argv)
    except RbacError as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1
    print("[OK] canonical/rbac.yaml cumple rbac.v1")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
