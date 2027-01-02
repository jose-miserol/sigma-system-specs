"""Contratos vigentes y discrepancias de la segunda comparación canónica."""

import hashlib
import re

import pytest
from jsonschema import Draft202012Validator, FormatChecker

from verification.validators.check_referential_integrity import _parse_dbml
from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import CANON, ROOT
from verification.validators.test_continuidad import api as api
from verification.validators.test_normalizacion import DAY, UID, db_enum, validate


@pytest.fixture(scope="module")
def ops(api):
    return {
        v["operationId"]: v
        for path in api["paths"].values()
        for v in path.values()
        if isinstance(v, dict) and "operationId" in v
    }


def request_name(op):
    body = next(iter(op["requestBody"]["content"].values()))
    return body["schema"]["$ref"].split("/")[-1]


def test_transporte_y_contexto(api, ops):
    comp = api["components"]
    schemes = comp["securitySchemes"]
    access = schemes["bearerAuth"]
    assert access["x-allowed-algorithms"] == ["RS256", "EdDSA"]
    assert access["x-ttl-seconds"] == 900
    assert schemes["serviceJwt"]["x-max-ttl-seconds"] == 300
    assert (
        schemes["agentCertificate"]["x-spiffe-id"]
        == "spiffe://sigma.uneg.edu.ve/ns/agents/sa/<agent>"
    )
    assert comp["parameters"]["IdempotencyKeyHeader"]["x-min-retention-hours"] == 24
    claims = Draft202012Validator(access["x-claims-schema"], format_checker=FormatChecker())
    data = dict(
        iss="prueba",
        aud="sigma-api",
        sub=UID,
        jti="prueba",
        iat=0,
        exp=900,
        personaId=UID,
        rolActivo="ROLE_CAD",
        esPrincipal=True,
        idUsuarioSuplido=None,
        ambito=dict(tipo="INSTITUCIONAL", id=None),
        permisos=[],
    )
    claims.validate(data)
    for key in data:
        assert not claims.is_valid({k: v for k, v in data.items() if k != key})
    for patch in [
        dict(aud="sigma-internal"),
        dict(ambito=dict(tipo="SEDE", id=None)),
        dict(idUsuarioSuplido=UID),
        dict(esPrincipal=False),
    ]:
        assert not claims.is_valid(data | patch)
    for name, op in ops.items():
        if name.startswith("delete"):
            assert "IdempotencyKeyHeader" not in str(op.get("parameters"))
        upload = op.get("requestBody", {}).get("content", {}).get("multipart/form-data")
        if upload:
            assert upload["encoding"]["archivo"]["contentType"] == "application/pdf"
            schema = comp["schemas"][request_name(op)]
            if "properties" not in schema:
                schema = comp["schemas"][schema["allOf"][0]["$ref"].split("/")[-1]]
            field = schema["properties"]["archivo"]
            assert field["x-max-size-mb"] == 25 and field["x-magic-bytes"] == "%PDF-"
            assert (
                field["x-sanitize-before-analysis"]
                and field["contentMediaType"] == "application/pdf"
            )
    rule = validate(api, "ProblemDetails")
    for status, code, extra in [
        (
            403,
            "ACCESO_DENEGADO",
            dict(auditoriaCambioId=UID, operacionRegistrada="ACCESO_DENEGADO"),
        ),
        (409, "INVALID_EFSM_TRANSITION", dict(estadoActual="X", transicionesPermitidas=[])),
        (412, "ETAG_CONFLICT", dict(etagEsperado="v")),
    ]:
        error = dict(
            type="urn:prueba", status=status, title="Prueba", errorCode=code, requestId="x"
        )
        rule.validate(error | extra)
        assert not rule.is_valid(error)


def test_entrega_de_trabajo_y_candidatos(api, ops):
    rule = validate(api, "TrabajoMeritoMultipartRequest")
    original = dict(
        titulo="Título",
        resumen="Resumen del documento",
        archivo="prueba",
        declaracionOriginalidad=True,
        modalidad="TRABAJO_ORIGINAL",
    )
    for enfoque in db_enum("enfoque_metodologico"):
        rule.validate(dict(original, enfoque=enfoque))
    assert not rule.is_valid(dict(original, idTituloAcademico=UID))
    for mode in set(db_enum("modalidad_trabajo_merito")) - {"TRABAJO_ORIGINAL"}:
        data = dict(original, modalidad=mode)
        assert not rule.is_valid(data)
        rule.validate(dict(data, idTituloAcademico=UID))
    author = dict(
        idPersona=UID,
        porcentajeParticipacion=35,
        descripcionAporte="Análisis",
        uriDocumentoDeslinde="urn:prueba",
    )
    rule.validate(dict(original, coautores=[author]))
    for pct in (0, 100):
        assert not rule.is_valid(
            dict(original, coautores=[dict(author, porcentajeParticipacion=pct)])
        )
    asc = validate(api, request_name(ops["postAscensosTramiteidTrabajos"]))
    assert not asc.is_valid(original)
    asc.validate(dict(original, producidoEnCategoriaVigente=True))
    cad = validate(api, request_name(ops["postAscensosTramiteidCandidatosJurado"]))
    assert not cad.is_valid(dict(candidatos=[dict(idPersona=UID)]))
    cad.validate(dict(candidatos=[dict(idPersona=UID, sintesisCurricular="Experiencia docente")]))


def test_firmas_y_observacion(api, ops):
    patch = validate(api, request_name(ops["patchDesempenoInformesEvaluacionid"]))
    patch.validate(dict(firmadoPorTutor=True))
    assert not patch.is_valid(dict(firmadoPorJefeDepartamento=True, firmadoPorTutor=True))
    assert not patch.is_valid(dict(estado="CERRADO"))
    new = ops["postDesempenoInformesEvaluacionidObservacion"]
    assert "x-etag-source" not in new and "IfMatchHeader" not in str(new["parameters"])
    assert "IdempotencyKeyHeader" in str(new["parameters"])
    validator = validate(api, request_name(new))
    data = dict(
        fechaInicio=DAY, fechaFin="2027-05-12", planEspecialTrabajo="Plan", idActoAdministrativo=UID
    )
    validator.validate(data)
    for k in data:
        assert not validator.is_valid({a: b for a, b in data.items() if a != k})
    close = validate(api, request_name(ops["patchDesempenoInformesEvaluacionidObservacionCierre"]))
    for value in db_enum("resultado_observacion_desempeno"):
        assert close.is_valid(dict(resultado=value)) == (value != "EN_CURSO")


def test_subtipos_y_actividades(api):
    rule = validate(api, "SituacionAdministrativaRegistroRequest")
    for kind, name, detail in [
        (
            "PERMISO_LICENCIA",
            "permisoLicencia",
            dict(finalidad="OTRA", remunerado=True, instanciaOtorgante="JEFE_DEPARTAMENTO"),
        ),
        (
            "COMISION_SERVICIO",
            "comisionServicio",
            dict(objeto="a", organismoReceptor="b", lugar="c", cargoOFuncion="d"),
        ),
        (
            "EXCEDENCIA",
            "excedencia",
            dict(tipo="PASIVA", causal="CARGO_DE_ELECCION_POPULAR", cargoOActividad="a"),
        ),
    ]:
        base = dict(idPersona=UID, tipo=kind, fechaInicio=DAY, idActoAdministrativo=UID)
        rule.validate(base | {name: detail})
        assert not rule.is_valid(base)
        assert not rule.is_valid(dict(base, tipo="ANIO_SABATICO") | {name: detail})
        for key in detail:
            assert not rule.is_valid(base | {name: {k: v for k, v in detail.items() if k != key}})
    activity = validate(api, "AuxiliarActividadRequest")
    ex = dict(fechaActividad=DAY, descripcion="Taller", horasDedicadas=0.5)
    assert not activity.is_valid(ex)
    for kind in db_enum("tipo_actividad_auxiliar"):
        activity.validate(dict(ex, tipoActividad=kind))
    assert not activity.is_valid(dict(ex, tipoActividad="TALLER", horasDedicadas=0))


def test_aprobaciones_y_actos(api, ops):
    for name in [
        "postAdminUsuariosUsuarioidRolesUsuariorolidAprobacion",
        "postAdminColeccionesNormativasColeccionidAprobacion",
    ]:
        rule = validate(api, request_name(ops[name]))
        rule.validate(dict(idActoAdministrativo=UID))
        for key in ("actoAdministrativo", "decision", "idUsuarioAprobador"):
            assert not rule.is_valid(dict(idActoAdministrativo=UID) | {key: UID})
    for name in [
        "postOposicionesConcursoidElevacionCa",
        "postOposicionesConcursoidPresentacionCu",
        "postAscensosTramiteidElevacionCu",
        "postOposicionesConcursoidRequerimientoPresupuesto",
    ]:
        assert "hitl:responder_intervencion" not in ops[name].get("x-additional-permissions", [])
        schema = api["components"]["schemas"][request_name(ops[name])]
        assert "decision" not in schema["properties"] and schema["additionalProperties"] is False
    for name, schema in api["components"]["schemas"].items():
        if "examples" in schema or "x-invalid-examples" in schema:
            rule = validate(api, name)
            for data in schema.get("examples", []):
                rule.validate(data)
            for data in schema.get("x-invalid-examples", []):
                assert not rule.is_valid(data), name


def test_fuentes_de_guarda():
    fsm = load(CANON / "fsm.yaml")
    reg = fsm["decision_registry"]
    source = ROOT / reg["source"]
    assert reg["sha256"] == hashlib.sha256(source.read_bytes()).hexdigest()
    decisions = {d["decision_id"]: d for d in load(source)["decisions"]}
    assert decisions.keys() == reg["projection"].keys()
    for name, fields in reg["projection"].items():
        assert fields.items() <= decisions[name].items()
    tables = _parse_dbml((CANON / "schema.dbml").read_text(encoding="utf8"))[1]
    services = fsm["service_predicates"]
    used = set()
    for predicate in services.values():
        assert predicate["inputs"] and predicate["evaluation"]
        for path in predicate["inputs"]:
            table, column = path.split(".")
            assert column in tables[table]
    for machine in fsm["machines"].values():
        for step in machine["transitions"]:
            for cond in step["db_preconditions"]:
                for token in re.findall(r"\b[a-zA-Z_][\w-]*(?:\.\w+)?", cond):
                    if token in ("true", "false") or token.isupper():
                        continue
                    if token in services:
                        used.add(token)
                        continue
                    table, column = token.split(".")
                    if table.startswith("DEC-"):
                        assert column in reg["projection"][table] and table in step["decision_refs"]
                    else:
                        assert column in tables[table]
    assert used == services.keys()


def test_transiciones_y_roles(api, ops):
    machines = load(CANON / "fsm.yaml")["machines"]
    steps = {t["transition_id"]: t for m in machines.values() for t in m["transitions"]}
    tutor = load(CANON / "rbac.yaml")["tutor_equivalence"]
    assigned = set()
    for op in ops.values():
        alt = op.get("x-required-permission-alternatives", [])
        if tutor["permission"] in alt:
            assert op["x-rbac-equivalence"] == "tutor_equivalence"
            assigned.add(op["x-required-permission"])
        for key in op.get("x-transitions", []):
            t = steps[key]
            assert t["required_permissions"] == [op["x-required-permission"]]
            assert t.get("required_permission_alternatives", []) == alt
            assert t.get("additional_permissions", []) == op.get("x-additional-permissions", [])
            assert t.get("allowed_roles") == op.get("x-allowed-roles")
    assert assigned == set(tutor["substitutes"])
    assert {k for k, t in steps.items() if t.get("rbac_equivalence")} == {
        "INSC-T04",
        "INSC-T05",
        "INSC-T09",
        "INSC-T10",
    }
    targets = {t["target_state"] for k, t in steps.items() if k.startswith("ASC-T16")}
    schema = api["components"]["schemas"]["ResolucionImpugnacionAscensoRequest"]
    assert targets == set(schema["properties"]["estadoReposicion"]["enum"])
    for target in targets:
        assert "reposicion_acreditada = true" in next(
            t["db_preconditions"]
            for k, t in steps.items()
            if k.startswith("ASC-T16") and t["target_state"] == target
        )
    assert len({steps[f"CONV-T0{i}"]["event"] for i in range(6, 10)}) == 4


def test_actos_y_parametros(api):
    codes = api["info"]["x-institutional-configuration"]["codes"]
    patch = validate(api, "ParametroInstitucionalPatchRequest")
    answer = api["components"]["schemas"]["ParametrosInstitucionalesResponse"]["properties"]
    info = answer["gobierno"]["properties"]["parametros"]["properties"]
    assert codes.keys() == info.keys()
    for code, key in codes.items():
        assert info[code]["properties"]["decisionRefs"]["const"] == answer[key]["x-decision-refs"]
    p8 = dict(trabajoGradoAsistente=False, suplentesCad=None, diasContinuosArt62=None)
    data = dict(idActoAdministrativo=UID, clave=codes["P-08"], valorObjeto=p8)
    patch.validate(data)
    for override in [
        dict(trabajoGradoAsistente=True),
        dict(suplentesCad=2),
        dict(diasContinuosArt62=True),
    ]:
        assert not patch.is_valid(dict(data, valorObjeto=p8 | override))
    assert not patch.is_valid(dict(data, estado="RATIFICADO"))
    assert "HU-OPO-20D.C3" in answer[codes["P-11"]]["x-consumer"]
    rule = Draft202012Validator(info["P-02"])
    meta = dict(clave=codes["P-02"], decisionRefs=["DEC-02"], idActoAdministrativo=None)
    rule.validate(dict(meta, estado="PENDIENTE"))
    assert not rule.is_valid(dict(meta, estado="RATIFICADO"))
    assert not rule.is_valid(dict(meta, estado="AVAL_PROVISIONAL", idActoAdministrativo=UID))
    rule.validate(dict(meta, estado="RATIFICADO", idActoAdministrativo=UID))
    user = validate(api, "UsuarioAdminRequest")
    base = dict(idPersona=UID, nombreUsuario="prueba", correoInstitucional="prueba@example.invalid")
    assert not user.is_valid(base)
    user.validate(dict(base, proveedorIdentidad="institucional"))
    assert not user.is_valid(dict(base, proveedorIdentidad=""))
