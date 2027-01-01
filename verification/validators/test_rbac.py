"""Pruebas adversariales para canonical/rbac.yaml (rbac.v1)."""

from __future__ import annotations

import copy

import pytest

from verification.validators.check_rbac import (
    DEFAULT_RBAC_PATH,
    RbacError,
    load_yaml_strict,
    run_checks,
    validate_rules,
    validate_schema,
    validate_source,
)


@pytest.fixture
def data() -> dict:
    return copy.deepcopy(load_yaml_strict(DEFAULT_RBAC_PATH))


def _rules(d: dict) -> None:
    validate_rules(d, require_grants=True)


def test_canonical_rbac_pasa_todas_las_comprobaciones():
    run_checks(require_grants=True)


def test_conteos_de_la_linea_base(data):
    assert len(data["roles"]) == 33
    assert len(data["agents"]) == 9
    assert sum("extension_story" not in p for p in data["permissions"]) == 188
    assert sum(p["status"] == "blocked" for p in data["permissions"]) == 53
    assert [a["id"] for a in data["agents"] if a["status"] == "deferred"] == [
        "CALCULADOR_DE_BAREMO"
    ]


def test_esquema_rechaza_clave_desconocida(data):
    data["roles"][0]["extra"] = 1
    with pytest.raises(RbacError, match="rbac invalido"):
        validate_schema(data)


def test_esquema_permite_anclajes_y_rechaza_claves_arbitrarias_en_permiso(data):
    perm = next(p for p in data["permissions"] if p["phase"] == "sprint0")
    perm["normative_refs"] = ["REG-RPA-ART-041", "OPERATIONAL_EXTENSION"]
    perm["decision_refs"] = ["DEC-01"]
    perm["adr_refs"] = ["ADR-0002"]
    validate_schema(data)
    perm["clave_arbitraria"] = True
    with pytest.raises(RbacError, match="rbac invalido"):
        validate_schema(data)


def test_esquema_rechaza_revision_no_sha1(data):
    data["source"]["revision"] = "main"
    with pytest.raises(RbacError, match="rbac invalido"):
        validate_schema(data)


def test_rol_fase2_debe_estar_bloqueado(data):
    rol = next(r for r in data["roles"] if r["phase"] == "fase2")
    rol["status"] = "active"
    with pytest.raises(RbacError, match="Fase 2 debe estar bloqueada"):
        _rules(data)


def test_agente_diferido_unico(data):
    agente = next(a for a in data["agents"] if a["id"] == "ORQUESTADOR")
    agente["status"] = "deferred"
    with pytest.raises(RbacError, match="solo CALCULADOR_DE_BAREMO"):
        _rules(data)


def test_permiso_duplicado(data):
    data["permissions"].append(dict(data["permissions"][0]))
    with pytest.raises(RbacError, match="duplicados"):
        _rules(data)


def test_permiso_fase2_activo_es_rechazado(data):
    permiso = next(p for p in data["permissions"] if p["phase"] == "fase2")
    permiso["status"] = "active"
    with pytest.raises(RbacError):
        _rules(data)


def test_actor_no_mapeado_no_puede_ser_rol(data):
    data["unmapped_actors"].append(
        {"name": data["roles"][0]["id"], "reason": "x", "source_refs": [1]}
    )
    with pytest.raises(RbacError, match="actor no mapeado"):
        _rules(data)


def test_grant_con_rol_inexistente(data):
    data["grants"].append(
        {"role": "ROLE_FANTASMA", "permission": data["permissions"][0]["id"], "source_refs": [1]}
    )
    with pytest.raises(RbacError, match="rol inexistente"):
        validate_rules(data, require_grants=False)


def test_grant_con_permiso_inexistente(data):
    data["grants"].append(
        {"role": data["roles"][0]["id"], "permission": "no:existe", "source_refs": [1]}
    )
    with pytest.raises(RbacError, match="permiso inexistente"):
        validate_rules(data, require_grants=False)


def test_grant_duplicado(data):
    grant = {
        "role": data["roles"][0]["id"],
        "permission": data["permissions"][0]["id"],
        "source_refs": [1],
    }
    data["grants"] = [grant, dict(grant)]
    with pytest.raises(RbacError, match="grant duplicado"):
        validate_rules(data, require_grants=False)


def test_exige_grants_cuando_se_pide(data):
    data["grants"] = []
    with pytest.raises(RbacError, match="sin ningun grant"):
        validate_rules(data, require_grants=True)


def test_sha256_de_la_fuente_debe_coincidir(data):
    data["source"]["sha256"] = "0" * 64
    with pytest.raises(RbacError, match="sha256"):
        validate_source(data)


def test_source_refs_fuera_de_rango(data):
    data["roles"][0]["source_refs"] = [10**6]
    with pytest.raises(RbacError, match="fuera de la linea base"):
        validate_source(data)


def test_operational_extension_debe_coincidir_con_baseline(data):
    permiso = next(p for p in data["permissions"] if p["id"] == "dedicacion:evaluar_cad")
    permiso["operational_extension"] = False
    with pytest.raises(RbacError, match="no coincide con marca de linea base"):
        validate_source(data)


def test_grant_jurado_exige_regime_y_applies_to(data):
    data["grants"] = [
        g for g in data["grants"] if g["role"] not in {"ROLE_JURADO", "ROLE_PRESIDENTE_JURADO"}
    ]
    data["grants"].append(
        {
            "role": "ROLE_JURADO",
            "permission": data["permissions"][0]["id"],
            "source_refs": [1],
        }
    )
    with pytest.raises(RbacError, match="requiere regime y applies_to"):
        validate_rules(data, require_grants=False)


def test_load_yaml_strict_rechaza_utf8_invalido(tmp_path):
    bad = tmp_path / "bad.yaml"
    bad.write_bytes(b"\xff\xfe\x00")
    with pytest.raises(RbacError, match="no se puede leer"):
        load_yaml_strict(bad)


def test_esquema_permite_anclajes_en_roles_y_grants_y_rechaza_invalidos(data):
    rol = next(r for r in data["roles"] if r["phase"] == "sprint0")
    rol["normative_refs"] = ["REG-RPA-ART-017"]
    rol["decision_refs"] = ["DEC-10"]
    grant = data["grants"][0]
    grant["normative_refs"] = ["REG-RPA-ART-083"]
    grant["adr_refs"] = ["ADR-0002"]
    validate_schema(data)
    rol["normative_refs"] = ["INVALIDO-1"]
    with pytest.raises(RbacError, match="rbac invalido"):
        validate_schema(data)
    rol["normative_refs"] = ["REG-RPA-ART-017"]
    grant["clave_invalida"] = 1
    with pytest.raises(RbacError, match="rbac invalido"):
        validate_schema(data)


def test_sprint0_roles_grants_anclados_y_cu_desempeno_art_83_84(data):
    perms = {p["id"]: p for p in data["permissions"]}
    for rol in data["roles"]:
        if rol["phase"] == "sprint0":
            assert rol.get("normative_refs") or rol.get("decision_refs") or rol.get("adr_refs"), (
                f"Rol Sprint 0 sin anclaje normativo: {rol['id']}"
            )
    for grant in data["grants"]:
        if perms[grant["permission"]]["phase"] == "sprint0":
            assert (
                grant.get("normative_refs") or grant.get("decision_refs") or grant.get("adr_refs")
            ), f"Grant Sprint 0 sin anclaje normativo: {grant['role']} -> {grant['permission']}"
    assert any(
        g["role"] == "ROLE_CONSEJO_UNIVERSITARIO"
        and g["permission"] == "desempeno:conocer_ponderar"
        for g in data["grants"]
    )
    assert any(
        g["role"] == "ROLE_CONSEJO_UNIVERSITARIO"
        and g["permission"] == "contrato:considerar_renovacion_alta"
        for g in data["grants"]
    )
    assert any(
        g["role"] == "ROLE_CAD" and g["permission"] == "desempeno:opinar_remocion_cad"
        for g in data["grants"]
    )
