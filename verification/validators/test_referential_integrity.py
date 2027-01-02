"""Pruebas reales (positivas y negativas) para check_referential_integrity.py."""

from __future__ import annotations

import hashlib
from pathlib import Path

import pytest

from verification.validators.check_referential_integrity import (
    ReferentialIntegrityError,
    _parse_dbml,
    _parse_sql,
    _read_text,
    run_checks,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
_HDR = (
    "-- sigma-migration: id=0001_init | class=TRANSACTIONAL | "
    "backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0001_init.sql\n"
)


def _seed_mini_repo(tmp_path: Path) -> Path:
    base = tmp_path / "docs/normativa/baseline/ref.md"
    base.parent.mkdir(parents=True, exist_ok=True)
    base.write_text("linea base\n", encoding="utf-8")
    sha = hashlib.sha256(base.read_bytes()).hexdigest()
    mig_dir = tmp_path / "canonical/migrations"
    mig_dir.mkdir(parents=True, exist_ok=True)
    (tmp_path / "canonical/schema.dbml").write_text(
        "Enum estado_t {\n  ACTIVO\n}\n"
        "Table padre {\n  id uuid [pk]\n}\n"
        "Table hijo {\n  id uuid [pk]\n  id_padre uuid\n  estado estado_t\n}\n"
        "Ref: hijo.id_padre > padre.id\n",
        encoding="utf-8",
    )
    (mig_dir / "0001_init.sql").write_text(
        f"{_HDR}BEGIN;\nSET LOCAL lock_timeout = '5s';\n"
        "CREATE TYPE \"estado_t\" AS ENUM ('ACTIVO');\n"
        'CREATE TABLE "padre" (\n  "id" uuid PRIMARY KEY\n);\n'
        'CREATE TABLE "hijo" (\n'
        '  "id" uuid PRIMARY KEY,\n  "id_padre" uuid,\n  "estado" estado_t\n);\n'
        'ALTER TABLE "hijo" ADD FOREIGN KEY ("id_padre") REFERENCES "padre" ("id");\n'
        "COMMIT;\n",
        encoding="utf-8",
    )
    (tmp_path / "canonical/rbac.yaml").write_text(
        'schema_version: "1.0"\nsource:\n'
        f'  path: "docs/normativa/baseline/ref.md"\n  sha256: "{sha}"\n',
        encoding="utf-8",
    )
    (tmp_path / "canonical/fsm.yaml").write_text(
        "schema_version: '1.0'\nstates: [ACTIVO]\n", encoding="utf-8"
    )
    (tmp_path / "canonical/openapi.yaml").write_text(
        "openapi: '3.1.0'\npaths:\n  /api/v1/ascensos:\n"
        "    post:\n      operationId: crearAscenso\n",
        encoding="utf-8",
    )
    return tmp_path


def test_real_repository_passes_referential_integrity() -> None:
    run_checks(REPO_ROOT)
    _, _, _, d_fks = _parse_dbml(_read_text(REPO_ROOT / "canonical/schema.dbml"))
    _, _, _, s_fks = _parse_sql(sorted((REPO_ROOT / "canonical/migrations").glob("*.sql")))
    assert len(d_fks) == 229
    assert len(s_fks) == 229


def test_rejects_composite_fk_drift(tmp_path: Path) -> None:
    repo = _seed_mini_repo(tmp_path)
    (repo / "canonical/schema.dbml").write_text(
        "Enum estado_t {\n  ACTIVO\n}\n"
        "Table padre {\n  id uuid [pk]\n  tipo varchar\n}\n"
        "Table hijo {\n  id uuid [pk]\n  id_padre uuid\n  tipo varchar\n  estado estado_t\n}\n"
        "Ref fk_comp: padre.(id, tipo) - hijo.(id_padre, tipo)\n",
        encoding="utf-8",
    )
    (repo / "canonical/migrations/0001_init.sql").write_text(
        f"{_HDR}BEGIN;\nSET LOCAL lock_timeout = '5s';\n"
        "CREATE TYPE \"estado_t\" AS ENUM ('ACTIVO');\n"
        'CREATE TABLE "padre" (\n  "id" uuid PRIMARY KEY,\n  "tipo" varchar\n);\n'
        'CREATE TABLE "hijo" (\n'
        '  "id" uuid PRIMARY KEY,\n  "id_padre" uuid,\n  "tipo" varchar,\n  "estado" estado_t\n);\n'
        'ALTER TABLE "hijo" ADD CONSTRAINT "fk_comp" '
        'FOREIGN KEY ("tipo", "id_padre") REFERENCES "padre" ("id", "tipo");\n'
        "COMMIT;\n",
        encoding="utf-8",
    )
    with pytest.raises(ReferentialIntegrityError, match="FK"):
        run_checks(repo)


def test_rejects_reversed_fk_direction(tmp_path: Path) -> None:
    repo = _seed_mini_repo(tmp_path)
    sql = repo / "canonical/migrations/0001_init.sql"
    sql.write_text(
        sql.read_text(encoding="utf-8").replace(
            'ALTER TABLE "hijo" ADD FOREIGN KEY ("id_padre") REFERENCES "padre" ("id");',
            'ALTER TABLE "padre" ADD FOREIGN KEY ("id") REFERENCES "hijo" ("id_padre");',
        ),
        encoding="utf-8",
    )
    with pytest.raises(ReferentialIntegrityError, match="FK"):
        run_checks(repo)


def test_mini_repo_passes_referential_integrity(tmp_path: Path) -> None:
    run_checks(_seed_mini_repo(tmp_path))


def test_rejects_missing_migration_header_or_lock_timeout(tmp_path: Path) -> None:
    repo = _seed_mini_repo(tmp_path / "nohdr")
    sql = repo / "canonical/migrations/0001_init.sql"
    sql.write_text(sql.read_text(encoding="utf-8").replace(_HDR, ""), encoding="utf-8")
    with pytest.raises(ReferentialIntegrityError, match="cabecera"):
        run_checks(repo)
    repo2 = _seed_mini_repo(tmp_path / "nolock")
    sql2 = repo2 / "canonical/migrations/0001_init.sql"
    sql2.write_text(
        sql2.read_text(encoding="utf-8").replace("SET LOCAL lock_timeout = '5s';", ""),
        encoding="utf-8",
    )
    with pytest.raises(ReferentialIntegrityError, match="lock_timeout"):
        run_checks(repo2)


def test_rejects_table_column_type_pk_fk_and_enum_drift(tmp_path: Path) -> None:
    for case, needle, repl, expected in (
        ("table", 'CREATE TABLE "padre"', 'CREATE TABLE "padre_x"', "tablas"),
        ("type", '"id_padre" uuid', '"id_padre" text', "columnas/tipos"),
        ("pk", '"id" uuid PRIMARY KEY', '"id" uuid', "PK"),
        (
            "fk",
            'ALTER TABLE "hijo" ADD FOREIGN KEY ("id_padre") REFERENCES "padre" ("id");',
            "",
            "FK",
        ),
        ("enum", "CREATE TYPE \"estado_t\" AS ENUM ('ACTIVO');", "", "enums"),
    ):
        repo = _seed_mini_repo(tmp_path / case)
        sql = repo / "canonical/migrations/0001_init.sql"
        sql.write_text(sql.read_text(encoding="utf-8").replace(needle, repl, 1), encoding="utf-8")
        with pytest.raises(ReferentialIntegrityError, match=expected):
            run_checks(repo)


def test_rejects_real_fsm_to_openapi_cycle(tmp_path: Path) -> None:
    repo = _seed_mini_repo(tmp_path)
    (repo / "canonical/fsm.yaml").write_text(
        "schema_version: '1.0'\nlink: crearAscenso\n", encoding="utf-8"
    )
    with pytest.raises(ReferentialIntegrityError, match="ciclo detectado"):
        run_checks(repo)


def test_rejects_canonical_import_of_rule_matrix_cycle(tmp_path: Path) -> None:
    repo = _seed_mini_repo(tmp_path)
    (repo / "canonical/fsm.yaml").write_text(
        "schema_version: '1.0'\nref: rule-matrix.yaml\n", encoding="utf-8"
    )
    with pytest.raises(ReferentialIntegrityError, match="ciclo detectado"):
        run_checks(repo)


def test_rejects_tampered_source_sha256(tmp_path: Path) -> None:
    repo = _seed_mini_repo(tmp_path)
    (repo / "canonical/rbac.yaml").write_text(
        'schema_version: "1.0"\nsource:\n  path: "docs/normativa/baseline/ref.md"\n  sha256: "'
        + "0" * 64
        + '"\n',
        encoding="utf-8",
    )
    with pytest.raises(ReferentialIntegrityError, match="sha256"):
        run_checks(repo)
