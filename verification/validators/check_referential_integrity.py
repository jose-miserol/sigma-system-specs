"""Validador real de integridad referencial, paridad DBML↔DDL PG15 y DAG en canonical/."""

from __future__ import annotations

import hashlib
import re
import sys
from pathlib import Path

from ruamel.yaml import YAML

from verification.validators.check_schema_invariants import (
    SchemaInvariantError,
    run_repo_schema_invariants,
)


class ReferentialIntegrityError(ValueError):
    """Error lanzado al fallar paridad DBML↔DDL, cabeceras SQL, DAG o hashes de fuente."""


_MIG_HDR_RE = re.compile(
    r"^-- sigma-migration: id=[a-z0-9_-]+ \| "
    r"class=(TRANSACTIONAL|LOSSLESS_REVERSIBLE|FORWARD_COMPENSABLE|"
    r"EXPAND_CONTRACT|BACKUP_PITR_ONLY) \| "
    r"backward_compatible=(true|false) \| loss_risk=(LOW|MEDIUM|HIGH) \| recovery=\S+$"
)
_TYPE_NORM_MAP = {
    "int": "integer",
    "int4": "integer",
    "int2": "smallint",
    "int8": "bigint",
    "bool": "boolean",
    "timestamptz": "timestamptz",
    "timestamp with time zone": "timestamptz",
    "character varying": "varchar",
}


def _fail(msg: str) -> None:
    raise ReferentialIntegrityError(msg)


def _read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise ReferentialIntegrityError(f"no se puede leer {path}: {exc}") from exc


def _norm_type(raw: str) -> str:
    t = re.sub(r"\s+", " ", raw.strip().strip('"').lower())
    base = re.sub(r"\([^)]*\)", "", t).strip()
    return _TYPE_NORM_MAP.get(base, base)


def _split_blocks(text: str, keyword: str) -> list[tuple[str, str]]:
    out: list[tuple[str, str]] = []
    n = len(text)
    for m in re.finditer(rf"^\s*{keyword}\s+(\w+)\s*\{{", text, re.MULTILINE):
        name, pos, depth = m.group(1), m.end(), 1
        while pos < n and depth > 0:
            depth += (text[pos] == "{") - (text[pos] == "}")
            pos += 1
        if depth == 0:
            out.append((name, text[m.end() : pos - 1]))
    return out


_FkEndpoint = tuple[str, tuple[str, ...]]
_FkEntry = tuple[str, _FkEndpoint, _FkEndpoint]
_FkSet = set[_FkEntry]


def _norm_cols(raw: str) -> tuple[str, ...]:
    return tuple(c.strip().strip('"') for c in raw.strip("()").split(",") if c.strip())


def _parse_dbml(
    text: str,
) -> tuple[set[str], dict[str, dict[str, str]], dict[str, set[str]], _FkSet]:
    enums = {name for name, _ in _split_blocks(text, "Enum")}
    tables: dict[str, dict[str, str]] = {}
    pks: dict[str, set[str]] = {}
    fks: _FkSet = set()
    for tname, body in _split_blocks(text, "Table"):
        cols: dict[str, str] = {}
        pk_set: set[str] = set()
        in_nested = 0
        for raw_line in body.splitlines():
            line = raw_line.strip()
            if not line or line.startswith("//") or line.startswith("Note:"):
                continue
            if line.endswith("{"):
                in_nested += 1
                continue
            if line == "}":
                in_nested = max(0, in_nested - 1)
                continue
            if in_nested:
                pm = re.match(r"^\(([^)]+)\)\s*\[[^\]]*\bpk\b", line)
                if pm:
                    pk_set.update(c.strip() for c in pm.group(1).split(","))
                continue
            cm = re.match(r'^"?(\w+)"?\s+([a-zA-Z_][\w]*(?:\([^)]*\))?)', line)
            if cm:
                col, ctype = cm.group(1), _norm_type(cm.group(2))
                cols[col] = ctype
                if re.search(r"\[[^\]]*\bpk\b", line):
                    pk_set.add(col)
        tables[tname] = cols
        pks[tname] = pk_set
    for m in re.finditer(
        r"^\s*Ref(?:\s+(\w+))?:\s*(\w+)\.(\([^)]+\)|\w+)\s*([-<>]+)\s*(\w+)\.(\([^)]+\)|\w+)",
        text,
        re.MULTILINE,
    ):
        name, op = m.group(1) or "", m.group(4)
        left, right = (m.group(2), _norm_cols(m.group(3))), (m.group(5), _norm_cols(m.group(6)))
        child, parent = (left, right) if op == ">" else (right, left)
        fks.add((name, child, parent))
    return enums, tables, pks, fks


def _parse_sql(
    sql_files: list[Path],
) -> tuple[set[str], dict[str, dict[str, str]], dict[str, set[str]], _FkSet]:
    enums: set[str] = set()
    tables: dict[str, dict[str, str]] = {}
    pks: dict[str, set[str]] = {}
    fks: _FkSet = set()
    for path in sql_files:
        text = _read_text(path)
        lines = text.splitlines()
        if not lines or not _MIG_HDR_RE.fullmatch(lines[0]):
            _fail(f"{path.name}: falta cabecera estructurada -- sigma-migration:")
        if "SET LOCAL lock_timeout" not in text and "SET lock_timeout" not in text:
            _fail(f"{path.name}: falta guarda lock_timeout")
        for m in re.finditer(r'CREATE TYPE\s+"?(\w+)"?\s+AS ENUM', text, re.IGNORECASE):
            enums.add(m.group(1))
        for m in re.finditer(
            r'CREATE TABLE\s+"?(\w+)"?\s*\((.*?)\n\);', text, re.DOTALL | re.IGNORECASE
        ):
            tname, body = m.group(1), m.group(2)
            if tname in tables:
                _fail(f"tabla duplicada en migraciones SQL: {tname}")
            cols: dict[str, str] = {}
            pk_set: set[str] = set()
            for raw_line in body.splitlines():
                line = raw_line.strip().rstrip(",")
                if not line:
                    continue
                pm = re.match(r"^PRIMARY KEY\s*\(([^)]+)\)", line, re.IGNORECASE)
                if pm:
                    pk_set.update(c.strip().strip('"') for c in pm.group(1).split(","))
                    continue
                if re.match(r"^(CONSTRAINT|FOREIGN|UNIQUE|CHECK)\b", line, re.IGNORECASE):
                    continue
                cm = re.match(
                    r'^"?(\w+)"?\s+"?([a-zA-Z_][\w]*(?:\s+with\s+time\s+zone)?)"?',
                    line,
                    re.IGNORECASE,
                )
                if cm:
                    col = cm.group(1)
                    cols[col] = _norm_type(cm.group(2))
                    if re.search(r"\bPRIMARY KEY\b", line, re.IGNORECASE):
                        pk_set.add(col)
            tables[tname] = cols
            pks[tname] = pk_set
        for m in re.finditer(
            r'ALTER TABLE\s+(?:[a-zA-Z0-9_]+\.)?"?(\w+)"?\s+ADD\s+COLUMN\s+'
            r'(?:IF\s+NOT\s+EXISTS\s+)?"?(\w+)"?\s+'
            r'"?([a-zA-Z_][\w]*(?:\s+with\s+time\s+zone)?)"?',
            text,
            re.IGNORECASE,
        ):
            tname, col, ctype = m.group(1), m.group(2), _norm_type(m.group(3))
            if tname in tables:
                tables[tname][col] = ctype
        for m in re.finditer(
            r'ALTER TABLE\s+(?:[a-zA-Z0-9_]+\.)?"?(\w+)"?\s+ADD\s+(?:CONSTRAINT\s+"?(\w+)"?\s+)?'
            r'FOREIGN KEY\s*\(([^)]+)\)\s+REFERENCES\s+(?:[a-zA-Z0-9_]+\.)?"?(\w+)"?\s*\(([^)]+)\)',
            text,
            re.IGNORECASE,
        ):
            name = m.group(2) or ""
            child = (m.group(1), _norm_cols(m.group(3)))
            parent = (m.group(4), _norm_cols(m.group(5)))
            fks.add((name, child, parent))
    return enums, tables, pks, fks


def check_dbml_ddl_parity(repo_root: Path) -> None:
    """Verifica paridad 1:1 de enums, tablas, columnas, tipos base, PK y FK entre DBML y DDL."""
    schema_path = repo_root / "canonical/schema.dbml"
    mig_dir = repo_root / "canonical/migrations"
    sql_files = sorted(mig_dir.glob("*.sql")) if mig_dir.is_dir() else []
    if not schema_path.is_file() or not sql_files:
        _fail("faltan canonical/schema.dbml o archivos SQL en canonical/migrations/")
    d_enums, d_tables, d_pks, d_fks = _parse_dbml(_read_text(schema_path))
    s_enums, s_tables, s_pks, s_fks = _parse_sql(sql_files)
    if d_enums != s_enums:
        _fail(f"paridad de enums falló: dbml={len(d_enums)} sql={len(s_enums)}")
    if set(d_tables) != set(s_tables):
        _fail(f"paridad de tablas falló: dbml={len(d_tables)} sql={len(s_tables)}")
    for tname in sorted(d_tables):
        if d_tables[tname] != s_tables[tname]:
            _fail(f"tabla '{tname}': columnas/tipos divergen entre DBML y SQL")
        if d_pks[tname] != s_pks[tname]:
            _fail(f"tabla '{tname}': PK DBML={sorted(d_pks[tname])} != SQL={sorted(s_pks[tname])}")
    if d_fks != s_fks:
        _fail(f"paridad de FK falló: diff_dbml={len(d_fks - s_fks)}, diff_sql={len(s_fks - d_fks)}")


def check_dag_no_cycles(repo_root: Path) -> None:
    """Construye el grafo real de canonical/ y detecta ciclos (incluyendo fsm -> openapi)."""
    cdir = repo_root / "canonical"
    edges: dict[str, set[str]] = {
        "migrations": set(),
        "schema.dbml": {"migrations"},
        "rbac.yaml": {"schema.dbml"},
        "fsm.yaml": {"schema.dbml", "rbac.yaml"},
        "openapi.yaml": {"fsm.yaml", "rbac.yaml"},
        "ux-routes.yaml": {"openapi.yaml", "rbac.yaml"},
        "stories.yaml": {"ux-routes.yaml", "openapi.yaml", "rbac.yaml"},
        "traceability.yaml": {
            "migrations",
            "schema.dbml",
            "rbac.yaml",
            "fsm.yaml",
            "openapi.yaml",
            "ux-routes.yaml",
            "stories.yaml",
        },
        "rule-matrix.yaml": {
            "migrations",
            "schema.dbml",
            "rbac.yaml",
            "fsm.yaml",
            "openapi.yaml",
            "ux-routes.yaml",
            "stories.yaml",
        },
    }
    for fname in (
        "schema.dbml",
        "rbac.yaml",
        "fsm.yaml",
        "openapi.yaml",
        "ux-routes.yaml",
        "stories.yaml",
    ):
        fpath = cdir / fname
        if fpath.is_file() and "rule-matrix.yaml" in _read_text(fpath):
            edges[fname].add("rule-matrix.yaml")
    fsm_path, oapi_path = cdir / "fsm.yaml", cdir / "openapi.yaml"
    if fsm_path.is_file():
        fsm_text = _read_text(fsm_path)
        if re.search(r"\boperationId\b|openapi\.yaml|/api/v1/", fsm_text):
            edges["fsm.yaml"].add("openapi.yaml")
        elif oapi_path.is_file():
            op_ids = re.findall(
                r"operationId:\s*['\"]?([A-Za-z0-9_-]+)['\"]?", _read_text(oapi_path)
            )
            if any(re.search(rf"\b{re.escape(oid)}\b", fsm_text) for oid in op_ids):
                edges["fsm.yaml"].add("openapi.yaml")
    state: dict[str, int] = {}

    def dfs(node: str, trail: list[str]) -> None:
        state[node] = 1
        trail.append(node)
        for nxt in sorted(edges.get(node, ())):
            if state.get(nxt) == 1:
                cycle = " -> ".join(trail[trail.index(nxt) :] + [nxt])
                _fail(f"ciclo detectado en el DAG canónico: {cycle}")
            if state.get(nxt, 0) == 0:
                dfs(nxt, trail)
        trail.pop()
        state[node] = 2

    for node in sorted(edges):
        if state.get(node, 0) == 0:
            dfs(node, [])


def check_canonical_source_hashes(repo_root: Path) -> None:
    """Verifica source.path y source.sha256 en todo canonical/*.yaml que declare bloque source."""
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    for yfile in sorted((repo_root / "canonical").glob("*.yaml")):
        try:
            data = yaml.load(_read_text(yfile))
        except Exception as exc:
            _fail(f"YAML inválido en {yfile.name}: {exc}")
        if not isinstance(data, dict) or "source" not in data:
            continue
        src = data["source"]
        if (
            not isinstance(src, dict)
            or not isinstance(src.get("path"), str)
            or not isinstance(src.get("sha256"), str)
        ):
            _fail(f"{yfile.name}: bloque source incompleto")
        target = repo_root / src["path"]
        if not target.is_file() or hashlib.sha256(target.read_bytes()).hexdigest() != src["sha256"]:
            _fail(f"{yfile.name}: source.sha256 o source.path inválido ({src['path']})")


def run_checks(repo_root: Path) -> None:
    check_dbml_ddl_parity(repo_root)
    check_dag_no_cycles(repo_root)
    check_canonical_source_hashes(repo_root)
    try:
        run_repo_schema_invariants(repo_root)
    except SchemaInvariantError as exc:
        _fail(str(exc))


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2]
    try:
        run_checks(target)
    except ReferentialIntegrityError as exc:
        print(f"FALLO: {exc}", file=sys.stderr)
        sys.exit(1)
    print(
        "OK: integridad referencial, paridad DBML-DDL PG15 y DAG sin ciclos verificados",
        file=sys.stderr,
    )
    sys.exit(0)
