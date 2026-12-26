"""Validadores locales de gobernanza, catálogo de herramientas e integridad base."""

from __future__ import annotations

import hashlib
import re
import sys
from pathlib import Path

from ruamel.yaml import YAML


class BaselineValidationError(ValueError):
    """Error lanzado cuando falla una regla de gobernanza o línea base."""


_PDF_REL = re.compile(r"^pdfs/[A-Z]{3}_[0-9]{4}_[A-Za-z0-9._-]+\.pdf$")
_LFS_HEADER = b"version https://git-lfs.github.com/spec/v1"
_HEX64 = re.compile(r"^[a-f0-9]{64}$")
_ROLES = ("LT", "DBA", "AN", "QA", "RI", "UNEG")
_TOOL_ROLES = frozenset(_ROLES) - {"UNEG"}
_BASE_DIRS = (
    "docs/normativa/pdfs",
    "docs/certification",
    "docs/generated",
    "canonical",
    "verification",
    "audit",
)
_EXTERNAL_STORES = {"sigma-system-specs-holdout", "holdout", "sigma-system-specs-evidence-runs"}
_REQUIRED_CODEOWNER_PATHS = (
    "/openspec/",
    "/docs/governance.md",
    "/docs/normativa/",
    "/docs/certification/",
    "/canonical/",
    "/canonical/openapi.yaml",
    "/canonical/fsm.yaml",
    "/canonical/migrations/",
    "/canonical/schema.dbml",
    "/verification/",
    "/audit/",
)
_LT_CODEOWNER_PATHS = ("/canonical/openapi.yaml", "/canonical/fsm.yaml")
_DBA_CODEOWNER_PATHS = ("/canonical/migrations/", "/canonical/schema.dbml")
_OWNER_RE = re.compile(r"^@[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)?$")
_REQUIRED_TOOL_FIELDS = (
    "id",
    "name",
    "requirement_level",
    "version_pinning",
    "owner_roles",
    "approved_substitute",
    "acceptance_test_positive",
    "acceptance_test_negative",
)
_RACI_HEADER = ["#", "Actividad / Entregable", "LT", "DBA", "AN", "QA", "RI", "UNEG"]
_PRIMARY_ROLE = re.compile(r"^([RACI](?:/[RACI])*)")


def load_yaml_strict(path: Path) -> object:
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise BaselineValidationError(f"no se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        return yaml.load(text)
    except Exception as exc:
        raise BaselineValidationError(f"YAML invalido en {path}: {exc}") from exc


def _parse_sha256sums(sums_path: Path) -> dict[str, str]:
    if not sums_path.is_file():
        raise BaselineValidationError("falta docs/normativa/SHA256SUMS.txt")
    declared: dict[str, str] = {}
    for raw in sums_path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(None, 1)
        if len(parts) != 2:
            raise BaselineValidationError(f"linea mal formada en SHA256SUMS.txt: {raw!r}")
        digest, rel = parts
        if not _HEX64.match(digest):
            raise BaselineValidationError(f"SHA256 no hex64 en SHA256SUMS.txt: {rel!r}")
        if rel in declared:
            raise BaselineValidationError(f"entrada duplicada en SHA256SUMS.txt: {rel!r}")
        if not _PDF_REL.match(rel):
            raise BaselineValidationError(f"ruta invalida en SHA256SUMS.txt: {rel!r}")
        declared[rel] = digest
    return declared


def verify_normativa_integrity(repo_root: Path) -> list[str]:
    normativa = repo_root / "docs" / "normativa"
    try:
        attrs = (repo_root / ".gitattributes").read_text(encoding="utf-8")
    except OSError as exc:
        raise BaselineValidationError(f"no se puede leer .gitattributes: {exc}") from exc
    if (
        "filter=lfs" not in attrs
        or "docs/normativa/pdfs/*.pdf" not in attrs
        or "docs/normativa/images/**/*.png" not in attrs
    ):
        raise BaselineValidationError(".gitattributes: falta filter=lfs para PDFs o PNGs")

    declared = _parse_sha256sums(normativa / "SHA256SUMS.txt")
    pdfs_dir = normativa / "pdfs"
    if not pdfs_dir.is_dir():
        raise BaselineValidationError("falta docs/normativa/pdfs/")

    present = {p.name for p in pdfs_dir.glob("*.pdf") if p.is_file()}
    verified: list[str] = []
    for path in sorted(pdfs_dir.glob("*.pdf")):
        if not path.is_file():
            continue
        if ".." in path.name or "\\" in path.name:
            raise BaselineValidationError(f"ruta insegura en pdfs/: {path.name!r}")
        rel_norm = f"pdfs/{path.name}"
        if not _PDF_REL.match(rel_norm):
            raise BaselineValidationError(f"nombre invalido en disco: {rel_norm}")
        if rel_norm not in declared:
            raise BaselineValidationError(f"PDF sin entrada en SHA256SUMS.txt: {rel_norm}")
        data = path.read_bytes()
        if data.startswith(_LFS_HEADER):
            raise BaselineValidationError(f"PDF es puntero LFS: {rel_norm}")
        if hashlib.sha256(data).hexdigest() != declared[rel_norm]:
            raise BaselineValidationError(f"hash SHA-256 no coincide: {rel_norm}")
        verified.append(rel_norm)

    missing = {rel for rel in declared if rel[5:] not in present}
    if missing:
        raise BaselineValidationError(f"PDFs ausentes: {sorted(missing)}")
    if len(verified) != 5:
        raise BaselineValidationError(f"se esperan exactamente 5 PDFs, hay {len(verified)}")
    return sorted(f"docs/normativa/{rel}" for rel in verified)


def _primary_role(cell: str) -> str:
    match = _PRIMARY_ROLE.match(cell.strip())
    return match.group(1) if match else ""


def _validate_raci_row(row_num: int, cells: list[str], col: dict[str, int]) -> None:
    values = {role: _primary_role(cells[idx]) for role, idx in col.items()}
    a_roles = [role for role, val in values.items() if "A" in val]
    if len(a_roles) != 1:
        raise BaselineValidationError(f"fila {row_num}: debe haber exactamente 1 'A'")
    a_role = a_roles[0]
    if not any("R" in val for val in values.values()):
        raise BaselineValidationError(f"fila {row_num}: debe haber al menos un 'R'")
    if row_num in (1, 2, 3, 4, 7, 8) and "R" in values[a_role]:
        raise BaselineValidationError(f"fila {row_num}: A != R")
    if row_num <= 5 and ("R" in values["RI"] or "A" in values["RI"]):
        raise BaselineValidationError(f"fila {row_num}: RI no puede ser R ni A")
    if row_num == 7 and "A" in values["RI"]:
        raise BaselineValidationError("fila 7: RI no puede ser A")
    if 2 <= row_num <= 4 and ("R" in values["QA"] or "A" in values["QA"]):
        raise BaselineValidationError(f"fila {row_num}: QA no puede ser R ni A")
    if row_num == 8 and {values["LT"], values["DBA"]} != {"A", "R"}:
        raise BaselineValidationError("fila 8: LT y DBA deben ser A/R mutuamente excluyentes")
    if row_num == 6 and values["QA"] != "A/R":
        raise BaselineValidationError("fila 6: QA debe ser A/R")
    if row_num == 9:
        if values["RI"] != "A/R":
            raise BaselineValidationError("fila 9: RI debe ser A/R")
        if "R" in values["QA"] or "A" in values["QA"]:
            raise BaselineValidationError("fila 9: QA no puede ser R ni A")
        if "holdout" not in cells[col["QA"]].lower():
            raise BaselineValidationError(
                "fila 9: QA debe excluir explicitamente la lectura de holdout"
            )
    if row_num == 10 and values["RI"] != "A/R":
        raise BaselineValidationError("fila 10: RI debe ser A/R")
    if row_num == 11 and values["UNEG"] != "A/R":
        raise BaselineValidationError("fila 11: UNEG debe ser A/R")


def verify_governance_raci(governance_path: Path) -> list[dict[str, str]]:
    try:
        lines = governance_path.read_text(encoding="utf-8").splitlines()
    except OSError as exc:
        raise BaselineValidationError(f"no se puede leer {governance_path}: {exc}") from exc
    table = [line for line in lines if line.strip().startswith("|")]
    if len(table) < 13:
        raise BaselineValidationError("la tabla RACI debe tener encabezado, separador y 11 filas")
    header = [cell.strip() for cell in table[0].strip().strip("|").split("|")]
    if header != _RACI_HEADER:
        raise BaselineValidationError(f"encabezados RACI invalidos: {header}")
    rows = [[cell.strip() for cell in line.strip().strip("|").split("|")] for line in table[2:]]
    for row in rows:
        if len(row) != 8:
            raise BaselineValidationError(f"fila RACI con {len(row)} celdas (se esperan 8)")
    if len(rows) != 11 or [row[0] for row in rows] != [str(i) for i in range(1, 12)]:
        raise BaselineValidationError("se esperan exactamente 11 filas RACI numeradas del 1 al 11")
    col = {role: 2 + idx for idx, role in enumerate(_ROLES)}
    for row_num, cells in enumerate(rows, start=1):
        _validate_raci_row(row_num, cells, col)
    keys = ["#", "actividad", *_ROLES]
    return [dict(zip(keys, row, strict=True)) for row in rows]


def verify_tools_catalog(catalog_path: Path) -> list[dict[str, object]]:
    data = load_yaml_strict(catalog_path)
    if not isinstance(data, dict) or data.get("schema_version") != "1.0":
        raise BaselineValidationError('schema_version debe ser "1.0"')
    if data.get("repository") != "sigma-system-specs":
        raise BaselineValidationError('repository debe ser "sigma-system-specs"')
    tools = data.get("tools")
    if not isinstance(tools, list) or len(tools) != 13:
        raise BaselineValidationError("se requieren exactamente 13 herramientas")
    expected_ids = [f"TOOL-{i:02d}" for i in range(1, 14)]
    actual_ids = [tool.get("id") for tool in tools if isinstance(tool, dict)]
    if actual_ids != expected_ids:
        raise BaselineValidationError(
            "las herramientas deben ser TOOL-01..TOOL-13 sin duplicados ni fuera de orden"
        )
    for tool in tools:
        if not isinstance(tool, dict):
            raise BaselineValidationError("cada herramienta debe ser un mapeo")
        tool_id = tool.get("id")
        for field in _REQUIRED_TOOL_FIELDS:
            val = tool.get(field)
            if val is None or (isinstance(val, str) and not val.strip()):
                raise BaselineValidationError(f"{tool_id}: campo obligatorio vacio '{field}'")
        if tool["requirement_level"] not in ("MANDATORY", "OPTIONAL"):
            raise BaselineValidationError(f"{tool_id}: requirement_level invalido")
        roles = tool["owner_roles"]
        if not isinstance(roles, list) or not roles:
            raise BaselineValidationError(f"{tool_id}: owner_roles invalido")
        if any(not isinstance(role, str) or not role.strip() for role in roles):
            raise BaselineValidationError(
                f"{tool_id}: owner_roles con elementos no string o vacios"
            )
        if len(roles) != len(set(roles)):
            raise BaselineValidationError(f"{tool_id}: owner_roles con duplicados")
        if any(role not in _TOOL_ROLES for role in roles):
            raise BaselineValidationError(f"{tool_id}: owner_roles con rol invalido")
    tool01 = tools[0]
    if tool01.get("eol_date") != "2027-11-11":
        raise BaselineValidationError("TOOL-01 debe tener eol_date == 2027-11-11")
    eol_deadline = tool01.get("eol_rfc_deadline")
    if not isinstance(eol_deadline, str) or not eol_deadline.strip():
        raise BaselineValidationError("TOOL-01 debe tener eol_rfc_deadline no vacio")
    return tools


def verify_repo_isolation_and_structure(repo_root: Path) -> list[str]:
    """Guardia local de estructura y no-inclusión (no sustituye auditoría ACL remota)."""
    for rel in _BASE_DIRS:
        if not (repo_root / rel).is_dir():
            raise BaselineValidationError(f"falta directorio base: {rel}")
    for path in repo_root.rglob("*"):
        if {part.lower() for part in path.parts} & _EXTERNAL_STORES:
            raise BaselineValidationError(f"aislamiento roto: {path.relative_to(repo_root)}")
    return sorted(_BASE_DIRS)


def verify_codeowners(
    repo_root: Path, *, require_distinct_domain_owners: bool = False
) -> dict[str, list[str]]:
    path = repo_root / ".github" / "CODEOWNERS"
    if not path.is_file():
        raise BaselineValidationError("falta .github/CODEOWNERS")
    mapping: dict[str, list[str]] = {}
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) < 2:
            raise BaselineValidationError(f"regla CODEOWNERS sin propietario: {raw!r}")
        owners = parts[1:]
        if any(not _OWNER_RE.match(owner) for owner in owners):
            raise BaselineValidationError(
                f"propietario CODEOWNERS invalido en {parts[0]}: {owners}"
            )
        mapping[parts[0]] = owners
    missing = [req for req in _REQUIRED_CODEOWNER_PATHS if req not in mapping]
    if missing:
        raise BaselineValidationError(f"faltan rutas SIGMA en CODEOWNERS: {missing}")
    if require_distinct_domain_owners:
        lt_owners = {owner for route in _LT_CODEOWNER_PATHS for owner in mapping[route]}
        dba_owners = {owner for route in _DBA_CODEOWNER_PATHS for owner in mapping[route]}
        if lt_owners & dba_owners:
            raise BaselineValidationError(
                "CODEOWNERS multi-equipo exige propietarios disjuntos entre LT y DBA"
            )
    return mapping


def run_all_checks(repo_root: Path) -> dict[str, object]:
    root = Path(repo_root)
    summary: dict[str, object] = {"repo_root": str(root), "ok": True, "checks": {}}
    checks = (
        ("normativa_integrity", lambda: verify_normativa_integrity(root)),
        ("governance_raci", lambda: verify_governance_raci(root / "docs" / "governance.md")),
        (
            "tools_catalog",
            lambda: verify_tools_catalog(root / "docs" / "certification" / "tools-catalog.yaml"),
        ),
        ("repo_isolation", lambda: verify_repo_isolation_and_structure(root)),
        ("codeowners", lambda: verify_codeowners(root)),
    )
    results = summary["checks"]
    assert isinstance(results, dict)
    for name, fn in checks:
        try:
            items = fn()
            results[name] = {"ok": True, "count": len(items)}
        except BaselineValidationError as exc:
            summary["ok"] = False
            results[name] = {"ok": False, "error": str(exc)}
    return summary


if __name__ == "__main__":
    target_root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()
    report = run_all_checks(target_root)
    checks_map = report["checks"]
    assert isinstance(checks_map, dict)
    failed = [name for name, item in checks_map.items() if not item["ok"]]
    if failed:
        print(f"FALLO: {', '.join(failed)}", file=sys.stderr)
        sys.exit(1)
    print("OK: verificaciones de gobernanza y linea base aprobadas")
    sys.exit(0)
