"""Separar el pronunciamiento sobre la demora de la decisión del expediente."""

import copy

from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import CANON
from verification.validators.test_continuidad import api as api
from verification.validators.test_continuidad import transitions as transitions
from verification.validators.test_normalizacion import operations as operations
from verification.validators.test_normalizacion import validate


def test_respuesta_restringida(api):
    schema = validate(api, "HitlRespuestaRequest")
    cases = api["components"]["schemas"]["HitlRespuestaRequest"]["examples"]
    for example in cases:
        schema.validate(example)
    delays = {
        case["nombreSenal"]: copy.deepcopy(case)
        for case in cases
        if case["nombreSenal"].startswith("demora_")
    }
    ordinary = delays["demora_mejoras_oposicion"]
    extension = delays["demora_deposito_ascenso"]
    assert schema.is_valid(ordinary) and schema.is_valid(extension)
    for name, value in (
        ("nombreSenal", ordinary["nombreSenal"]),
        ("observacion", " "),
        ("observacion", "a" * 301),
        ("resultado", "NEGADO"),
        ("resultado", "DIFERIDO"),
        ("tipoDecision", "SANCION_CONSEJO_UNIVERSITARIO"),
        ("actoAdministrativo", {}),
    ):
        assert not schema.is_valid(extension | {name: value})
    for name in ("idPlazoTramite", "nuevaFechaVencimiento", "actuacion"):
        incomplete = copy.deepcopy(extension)
        del incomplete["payloadRespuesta"][name]
        assert not schema.is_valid(incomplete)
    for item in (ordinary, extension):
        item["payloadRespuesta"]["estado"] = "NEGADA"
        assert not schema.is_valid(item)


def test_continuacion_de_demoras(api, operations, transitions):
    review = load(CANON / "fsm.yaml")["deadline_review"]
    policy = load(CANON / "ux-routes.yaml")["screen_policy"]["deadline_review"]
    post = operations["postHitlIntervencionesIntervencionidRespuesta"]
    cycle = operations["postInternalOrquestadorCiclos"]
    assert policy["operation_id"] == post["operationId"]
    assert post["x-etag-source"] == "getHitlIntervencionesIntervencionId"
    grants = load(CANON / "rbac.yaml")["grants"]
    assert set(review["requires"]) <= {
        g["permission"] for g in grants if g["role"] == review["role"]
    }
    assert post["x-deadline-review"]["required_permission"] == "reglamento:resolver_no_previsto"
    assert (
        set(policy["signals"])
        == set(review["signals"])
        == set(post["x-deadline-review"]["signals"])
    )
    matrix = {r["rule_id"]: r for r in load(CANON / "rule-matrix.yaml")["rules"]}
    for entry in review["signals"].values():
        step = transitions[entry["ordinary_continuation"]]
        assert step["source_state"] == entry["state"]
        assert step["target_state"] in {"DEPOSITADA_PUBLICACIONES", "DEFENSA_CONVOCADA"}
        assert step["expiry_rule"] is None
        for ref in entry["normative_refs"]:
            rule = matrix[ref]
            assert "DEC-11" in rule["decision_refs"]
            assert rule["coverage_status"] == "BLOCKED_BY_DECISION"
            assert policy["path"] in rule["ux_routes"]
            for endpoint in (post, cycle):
                assert endpoint["operationId"] in rule["openapi_operations"]
                assert ref in endpoint["x-normative-refs"]
                assert set(endpoint["x-deadline-review"]["signals"]) == set(review["signals"])
