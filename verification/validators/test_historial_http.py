"""Errores de transporte y lectura personal frente a las reglas del repositorio."""

import re

from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import CANON, ROOT
from verification.validators.test_continuidad import api as api
from verification.validators.test_normalizacion import operations as operations
from verification.validators.test_normalizacion import validate


def test_codigo_estado_y_auditoria(api, operations):
    contract = ROOT / "openspec/changes/sigma-core-specifications/specs"
    text = (contract / "http-contracts-and-executable-testing/spec.md").read_text(encoding="utf8")
    problem = api["components"]["schemas"]["ProblemDetails"]
    codes = {
        branch["properties"]["status"]["const"]: set(branch["properties"]["errorCode"]["enum"])
        for branch in problem["oneOf"]
    }
    assert len(codes) == 15
    published = problem["properties"]["errorCode"]["enum"]
    assert set(published) == set.union(*codes.values())
    assert len(published) == sum(map(len, codes.values()))
    lines = [s for s in text.splitlines() if "procesa un fallo mapeado" in s]
    for status, alternatives in re.findall(r"`(\d{3})` \(([^)]+)\)", lines[0]):
        assert set(re.findall(r"`([A-Z_0-9]+)`", alternatives)) <= codes[int(status)]
    assert {"EXCLUDED_PROCESS", "NORMATIVE_VALIDATION_ERROR"} <= codes[422]
    policy = load(CANON / "ux-routes.yaml")["screen_policy"]
    assert codes[501] == {"PHASE2_MODULE_NOT_IMPLEMENTED"} == {policy["fase2"]["disabled_code"]}
    assert policy["cross_regime"]["code"] == "INCOMPATIBLE_JURY_REGIME"
    assert policy["cross_regime"]["code"] in codes[403]
    assert policy["cross_regime"]["audit"] == "ACCESO_DENEGADO"
    criteria = load(CANON / "stories.yaml")["stories"][0]["acceptance_criteria"]
    assert policy["fase2"]["disabled_code"] in criteria[2]["text"]
    assert "IMMUTABLE_APPROVED_COLLECTION" in criteria[5]["text"]
    assert "ACCESS_DENIED" in criteria[5]["text"]
    assert "ACCESO_DENEGADO" not in published
    assert all(x not in published for x in ("PROCESO_EXCLUIDO", "MODULO_FASE2_DESHABILITADO"))
    for op in operations.values():
        assert "500" in op["responses"]
        for code in ("429", "503"):
            response = op["responses"][code]["$ref"].split("/")[-1]
            headers = api["components"]["responses"][response]["headers"]
            assert headers["Retry-After"]["required"]


def test_sin_detalles_ajenos(api):
    rule = validate(api, "ProblemDetails")
    example = dict(
        status=404,
        errorCode="RESOURCE_NOT_FOUND",
        title="Recurso no encontrado",
        type="urn:prueba",
        requestId="ejemplo",
    )
    rule.validate(example)
    for k, v in (
        ("etagEsperado", "v"),
        ("estadoActual", "estado"),
        ("detail", "detalle"),
        ("transicionesPermitidas", []),
        ("errorCode", "ACCESS_DENIED"),
        ("auditoriaCambioId", "00000000-0000-4000-8000-000000000001"),
    ):
        assert not rule.is_valid(example | {k: v})
    assert not rule.is_valid(example | {"status": 403})
    assert not rule.is_valid(example | {"status": 422, "errorCode": "NORMATIVE_VALIDATION_ERROR"})


def test_historial_personal(api, operations):
    for op in (
        "getAdminParametrosInstitucionales",
        "getAuxiliaresMiSupervisor",
        "getOposicionesConcursoidMiElegibilidad",
        "getEscalafonMiExpediente",
        "getExpedientesMiHistorico",
    ):
        params = str(operations[op].get("parameters", []))
        assert not any(k + "QueryParam" in params for k in ["Limit", "Cursor", "Sort"])
    personal = operations["getExpedientesMiHistorico"]
    assert set(personal["x-allowed-roles"]) == {"ROLE_HONORARIO", "ROLE_JUBILADO"}
    assert personal["x-required-permission"] == "expediente:consultar_historico"
    result = personal["responses"]["200"]["content"]["application/json"]["schema"]
    assert result["$ref"].endswith("/ExpedienteHistoricoPropio")
    history = api["components"]["schemas"]["ExpedienteHistoricoPropio"]
    assert set(history["required"]) == {
        "academico",
        "categorias",
        "contratos",
        "resoluciones",
        "eventos",
    }
    rule = validate(api, "ExpedienteHistoricoPropio")
    example = history["examples"][0]
    rule.validate(example)
    for field in history["required"]:
        assert not rule.is_valid({k: v for k, v in example.items() if k != field})
    assert not rule.is_valid(example | {"resoluciones": [{"tipoActo": "OFICIO"}]})
    assert not rule.is_valid(example | {"votos": []})
    matrix = {x["rule_id"]: x for x in load(CANON / "rule-matrix.yaml")["rules"]}
    assert personal["operationId"] not in matrix["REG-RPA-ART-092"]["openapi_operations"]
    for ref in ("REG-RPA-ART-007", "REG-RPA-ART-008"):
        assert ref in personal["x-normative-refs"]
        assert personal["operationId"] in matrix[ref]["openapi_operations"]
        assert "HU-TR-08" in matrix[ref]["stories"]


def test_alta_y_recursos_ya_versionados(operations):
    for key in (
        "postAscensosTramiteidTerna",
        "postAscensosTramiteidRecaudos",
        "postOposicionesConcursoidInscripciones",
    ):
        op = operations[key]
        assert "201" in op["responses"] and "IdempotencyKeyHeader" in str(op["parameters"])
        assert "x-etag-source" not in op and "IfMatchHeader" not in str(op["parameters"])
        assert {"428", "412"}.isdisjoint(op["responses"])
    grants = operations["postAdminUsuariosUsuarioidRoles"]
    assert grants["x-etag-source"] == "getAdminUsuariosUsuarioid"
    assert "usuario.updated_at" in grants["x-version-effect"]
    assert grants["responses"]["501"]["$ref"].endswith("/ModuloDeshabilitado")
    closing = operations["postAscensosTramiteidCierreExcepcional"]
    assert "APROBADA_POR_JURADO -> NEGADA" not in str(closing)
    assert "DEC-11" in closing["x-decision-refs"]
