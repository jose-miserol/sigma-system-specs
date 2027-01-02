import re

from verification.validators.rule_matrix_index import load_yaml_strict
from verification.validators.test_coherencia import ops as ops
from verification.validators.test_coherencia import request_name
from verification.validators.test_continuidad import CANON
from verification.validators.test_continuidad import api as api
from verification.validators.test_normalizacion import validate


def test_entradas_distintas_y_frontera_de_autoridad(api, ops):
    datos = {v["x-agent"]: v for v in ops.values() if "x-agent" in v}
    modelo = load_yaml_strict(CANON / "rbac.yaml")
    assert datos.keys() == {a["id"] for a in modelo["agents"]}
    assert len({request_name(v) for v in datos.values()}) == 9
    for agente, operacion in datos.items():
        nombre = request_name(operacion)
        esquema = api["components"]["schemas"][nombre]
        cuerpo = esquema["properties"]["entrada"]
        assert cuerpo["required"] and cuerpo["properties"] and not cuerpo["additionalProperties"]
        regla = validate(api, nombre)
        for ejemplo in esquema["examples"]:
            regla.validate(ejemplo)
            assert ejemplo["agentType"] == agente
            assert not regla.is_valid(dict(ejemplo, workflowRunId="x" * 121))
            assert not regla.is_valid(
                dict(ejemplo, entrada=dict(ejemplo["entrada"], estado="NEGADA"))
            )
            for otro in datos.keys() - {agente}:
                assert not regla.is_valid(dict(ejemplo, agentType=otro))
        assert all(not regla.is_valid(e) for e in esquema["x-invalid-examples"])
        assert "429" in operacion["responses"]
    assert "501" in datos["CALCULADOR_DE_BAREMO"]["responses"]
    auditor = datos["AUDITOR_NORMATIVO"]
    codigos = api["components"]["schemas"][request_name(auditor)]["properties"]["entrada"]
    matriz = load_yaml_strict(CANON / "rule-matrix.yaml")
    assert set(codigos["properties"]["reglas"]["items"]["enum"]) == {
        r["rule_id"] for r in matriz["rules"]
    }


def test_referencias_normalizadas_sin_perder_la_fuente(ops):
    historias = {h["story_id"] for h in load_yaml_strict(CANON / "stories.yaml")["stories"]}
    for v in ops.values():
        if not (texto := v.get("x-baseline-contract")):
            continue
        assert set(re.findall(r"HU-[A-Z]+-[0-9]+[A-Z]?", texto)) <= historias
        nombres = set(re.findall(r"`(\w+:\w+)`", texto.split("|")[0]))
        assert nombres <= {
            v.get("x-required-permission"),
            *v.get("x-required-permission-alternatives", []),
        }
        if "x-source-adjustment" in v:
            assert v["x-source-line"] > 0 and v["x-source-adjustment"]
