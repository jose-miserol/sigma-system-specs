"""Comprobar las direcciones, autoridades y efectos del catálogo de operaciones."""

from collections import Counter

import pytest

from verification.validators.operaciones import INDEX, indice, tabla
from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import CANON
from verification.validators.test_continuidad import api as api
from verification.validators.test_continuidad import transitions as transitions
from verification.validators.test_normalizacion import UID, validate


@pytest.fixture(scope="module")
def operaciones(api):
    return {
        v["operationId"]: v
        for path in api["paths"].values()
        for v in path.values()
        if isinstance(v, dict) and "operationId" in v
    }


@pytest.fixture(scope="module")
def vinculadas(operaciones, transitions):
    enlaces = indice(operaciones, transitions)
    return {k: t | enlaces[k] for k, t in transitions.items()}


def test_indice_actualizado(operaciones, transitions):
    assert INDEX.read_text(encoding="utf8") == tabla(operaciones, transitions)
    sin_una = dict(operaciones)
    sin_una.pop("postAscensosTramiteidConsignacion")
    with pytest.raises(ValueError, match="sin operación"):
        indice(sin_una, transitions)
    duplicada = operaciones | {"otra": {"x-transitions": ["ASC-T01"]}}
    with pytest.raises(ValueError, match="repetida"):
        indice(duplicada, transitions)


def test_origen_y_evidencia(operaciones, vinculadas):
    transitions = vinculadas
    clases = (
        "x-transitions",
        "x-expiry-transitions",
        "x-conditional-transitions",
        "x-aggregate-transitions",
    )
    encontrados = Counter()
    for nombre, operacion in operaciones.items():
        for clase in clases:
            for clave in operacion.get(clase, []):
                encontrados[clave] += 1
                paso = transitions[clave]
                assert paso["operation_id"] == nombre
                if clase == "x-expiry-transitions":
                    assert paso["actor_type"] == "AGENT" and paso["agent"] == "ORQUESTADOR"
                    continue
                assert operacion["x-required-permission"] in paso["required_permissions"]
                if clase == "x-transitions":
                    assert paso.get("additional_permissions", []) == operacion.get(
                        "x-additional-permissions", []
                    )
        if "x-transition-id" in operacion:
            assert operacion["x-transitions"] == [operacion["x-transition-id"]]
        for clave in operacion.get("x-prior-evidence-for", []):
            assert nombre in transitions[clave]["prior_operation_ids"]
    assert encontrados == Counter({nombre: 1 for nombre in transitions})
    assert len(encontrados) == 79
    for clave, paso in transitions.items():
        for nombre, grupo in zip(
            paso.get("prior_operation_ids", []), paso.get("prior_evidence", []), strict=True
        ):
            previa = operaciones[nombre]
            assert clave in previa["x-prior-evidence-for"]
            assert set(grupo["any_of"]) == {
                previa["x-required-permission"],
                *previa.get("x-required-permission-alternatives", []),
            }


def test_solicitar_no_equivale_a_resolver(operaciones, transitions, api):
    registro = load(CANON / "fsm.yaml")["decision_registry"]["projection"]
    assert registro["DEC-11"]["blocking_gate_active"]
    respuesta = operaciones["postHitlIntervencionesIntervencionidRespuesta"]
    efectos = respuesta["x-conditional-transitions"]
    assert len(efectos) == 14
    esquema = validate(api, "HitlRespuestaRequest")
    for clave, efecto in efectos.items():
        paso = transitions[clave]
        solicitud = operaciones[efecto["prior_operation_id"]]
        assert clave not in solicitud.get("x-transitions", [])
        assert paso["target_state"] in ("DESISTIDA", "RETIRADA")
        assert paso["requested_signal"] == efecto["signal"] == solicitud["x-requested-signal"]
        assert efecto["signal"] not in respuesta["x-deadline-review"]["signals"]
        assert efecto["stage_permission"] == "reglamento:resolver_no_previsto"
        assert set(paso["required_permissions"]) == {
            respuesta["x-required-permission"],
            efecto["stage_permission"],
        }
        assert {
            "peticion_autorizada = true",
            "intervencion_confirmada = true",
            "DEC-11.ratification_status = UNEG_RATIFIED",
            "DEC-11.blocking_gate_active = false",
        } <= set(paso["db_preconditions"])
        assert efecto["result"] == "APROBADO"
        campos = dict(
            nombreSenal=efecto["signal"],
            tipoDecision="RESOLUCION_CASO_NO_PREVISTO",
            idActoAdministrativo=UID,
            payloadRespuesta={"idTramite": UID},
        )
        for valor in ("APROBADO", "DEVUELTO", "NEGADO", "DIFERIDO"):
            esquema.validate(dict(campos, resultado=valor))
        assert not esquema.is_valid(dict(campos, resultado="APROBADO", payloadRespuesta={}))
        assert not esquema.is_valid(
            dict(campos, resultado="APROBADO", tipoDecision="DESIGNACION_JURADO")
        )


def test_efectos_condicionados(operaciones, vinculadas):
    transitions = vinculadas
    for clave in (
        "ASC-T34",
        "ASC-T35",
        "CONV-T13",
        "CONV-T14",
        "CONV-T15",
        "INSC-T15",
        "INSC-T16",
        "INSC-T17",
    ):
        paso = transitions[clave]
        assert operaciones[paso["operation_id"]]["x-transition-decision"] == "APROBADO"
        assert "decision_habilita_efecto = true" in paso["db_preconditions"]
    cierre = transitions["CONV-T12"]
    assert operaciones[cierre["operation_id"]]["x-aggregate-transitions"] == ["CONV-T12"]
    assert {
        "plazas_sancionadas >= 1",
        "plazas_sancionadas <= concurso_oposicion.numero_cargos",
        "inscripciones_activas_no_terminales = 0",
    } <= set(cierre["db_preconditions"])
    assert cierre["operation_id"] == transitions["INSC-T17"]["operation_id"]
