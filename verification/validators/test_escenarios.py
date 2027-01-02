"""Aislar los datos de ensayo y comprobar el alcance de cada condición institucional."""

import copy

import pytest
from jsonschema import Draft202012Validator

from verification.validators import escenarios as esc
from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import CANON
from verification.validators.test_continuidad import api as api
from verification.validators.test_continuidad import transitions as transitions


@pytest.mark.parametrize(
    "environment", [None, "", "prod", "produccion", "Producción", "staging", 1]
)
def test_no_hay_modo_produccion(environment):
    with pytest.raises(ValueError, match="desarrollo o pruebas"):
        esc.historicos(environment)


def test_cambio_en_fuente(tmp_path, monkeypatch):
    source = tmp_path / "copia.md"
    source.write_bytes(esc.BASE.read_bytes().replace(b"P-08", b"P-09"))
    monkeypatch.setattr(esc, "BASE", source)
    with pytest.raises(ValueError, match="versión auditada"):
        esc.historicos("pruebas")


def test_valores_solo_de_ensayo(api):
    fixture = esc.historicos("desarrollo")
    assert fixture["solo_comparacion"] is True
    data = fixture["casos"]
    assert data == esc.historicos("pruebas")["casos"]
    schemas = api["components"]["schemas"]
    props = schemas["ParametrosInstitucionalesResponse"]["properties"]
    assert {v["x-code"] for v in props.values() if "x-code" in v} == set(data)
    for key, item in data.items():
        prop = props[item["clave"]]
        assert prop["x-code"] == key
        if key != "P-08":
            assert prop["x-baseline-value"] == item["valor_historico"]
        else:
            assert "x-baseline-value" not in prop
            test = Draft202012Validator(prop)
            assert not test.is_valid(item["valor_historico"])
            assert test.is_valid(prop["examples"][0])
    payload = {
        "components": api["components"],
        "$ref": "#/components/schemas/ParametroInstitucionalPatchRequest",
    }
    assert not Draft202012Validator(payload).is_valid(fixture)
    assert data["P-13"]["valor_historico"]["moduloRsiMdcHabilitado"] is False


def test_condiciones_de_oposicion(transitions):
    for key, direct, partial in (
        ("INSC-T03", {"DEC-06"}, {"DEC-18"}),
        ("INSC-T10", set(), set()),
        ("INSC-T11B", {"DEC-05"}, set()),
        ("INSC-T14", set(), set()),
        ("INSC-T15", {"DEC-07"}, {"DEC-23"}),
        ("INSC-T16", {"DEC-07"}, {"DEC-23"}),
        ("INSC-T17", {"DEC-07", "DEC-08", "DEC-17"}, set()),
        ("CONV-T12", {"DEC-07", "DEC-08"}, set()),
    ):
        assert esc.condiciones(transitions[key]) == (direct, partial)
    step = copy.deepcopy(transitions["INSC-T17"])
    step["db_preconditions"].remove("DEC-17.blocking_gate_active = false")
    with pytest.raises(ValueError, match="DEC-17"):
        esc.condiciones(step)


def test_recorridos_sin_suplantar_actas(transitions):
    fsm = load(CANON / "fsm.yaml")
    before = copy.deepcopy(fsm)
    gates = {
        k for k, d in fsm["decision_registry"]["projection"].items() if d["blocking_gate_active"]
    }
    for key, target in esc.TARGETS.items():
        machine = fsm["machines"][key]
        assert esc.ruta(machine, target, gates) is None
        assert esc.ruta(machine, target)[-1]["target_state"] == target
    admission = fsm["machines"]["INSC"]
    for gate in ("DEC-06", "DEC-07", "DEC-08", "DEC-17"):
        assert esc.ruta(admission, "INGRESO_SANCIONADO", {gate}) is None
    assert esc.ruta(admission, "RECHAZADO_IMPUGNABLE", {"DEC-05"})
    assert esc.ruta(admission, "TRABAJO_RECHAZADO", {"DEC-05"}) is None
    assert fsm == before
    assert len(transitions) == 79
    assert sum(bool(esc.condiciones(t)[0]) for t in transitions.values()) == 35
    assert esc.informe() == esc.REPORT.read_text(encoding="utf8")
