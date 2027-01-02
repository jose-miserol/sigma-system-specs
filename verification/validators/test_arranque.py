from copy import deepcopy

import pytest

from verification.validators.rule_matrix_index import load_yaml_strict
from verification.validators.semillas import CANON, DESTINO, proyectar


def test_proyeccion_de_acceso_exacta_y_reproducible():
    modelo = load_yaml_strict(CANON / "rbac.yaml")
    resultado = proyectar(modelo)
    assert DESTINO.read_text(encoding="utf8") == resultado
    roles = {r["id"] for r in modelo["roles"] if r["phase"] == "fase2"}
    permisos = {p["id"] for p in modelo["permissions"] if p["phase"] == "fase2"}
    for concesion in modelo["grants"]:
        rol, permiso = concesion["role"], concesion["permission"]
        activa = "false" if rol in roles or permiso in permisos else "true"
        assert f"('{rol}','{permiso}',{activa})" in resultado


def test_concesion_ambigua_o_inexistente():
    modelo = load_yaml_strict(CANON / "rbac.yaml")
    for permiso in (modelo["grants"][0]["permission"], "ausente"):
        otro = deepcopy(modelo)
        otro["grants"].append(dict(otro["grants"][0], permission=permiso))
        with pytest.raises(ValueError, match="Concesiones"):
            proyectar(otro)
