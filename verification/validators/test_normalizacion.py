"""Contraste de las proyecciones con las fuentes congeladas, sin conceder ratificaciones."""

import hashlib
import re

import pytest
from jsonschema import Draft202012Validator, FormatChecker

from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import BASE, CANON, ROOT
from verification.validators.test_continuidad import api as api

UID = "00000000-0000-4000-8000-000000000001"
DAY = "2026-05-12"


def validate(api, name):
    schema = {"components": api["components"], "$ref": "#/components/schemas/" + name}
    return Draft202012Validator(schema, format_checker=FormatChecker())


def db_enum(name):
    db = (CANON / "schema.dbml").read_text(encoding="utf8")
    return re.findall(r"^  (\w+)", db.split("Enum " + name + " {")[1].split("\n}")[0], re.M)


def test_clausulas_y_causales(api):
    analysis = load(BASE.parent / "analisis-normalizado.yaml")
    catalog = ROOT / analysis["catalog"]
    assert analysis["catalog_sha256"] == hashlib.sha256(catalog.read_bytes()).hexdigest()
    rules = {r["rule_id"]: r["transcription"]["text"] for r in load(catalog)["rules"]}
    source = ROOT / analysis["provenance"]["REG-RCO-ART-004"]["text_source"]
    text = source.read_text(encoding="utf8").split("Parágrafo Segundo:")[1].split("CAPÍTULO")[0]
    assert " ".join(text.split()) in " ".join(rules["REG-RCO-ART-004"].split())
    decisions = load(ROOT / analysis["sources"]["decisions"])["decisions"]
    covered = {d["decision_id"]: set() for d in decisions}
    for case in analysis["cases"]:
        assert set(case["rule_ids"]) <= rules.keys() and case["condition"] and case["limit"]
        for key in case["decision_refs"]:
            covered[key].update(case["rule_ids"])
    for entry in decisions:
        units = covered[entry["decision_id"]]
        assert units and set(entry["conflicting_rules"]) <= units
    schemas = api["components"]["schemas"]
    rule = validate(api, "DisciplinaAperturaRequest")
    valid = dict(
        idPersona=UID,
        gravedad="MUY_GRAVE",
        fechaConocimiento=DAY,
        descripcion="Hechos de prueba",
        causal="NOTORIA_MALA_CONDUCTA",
    )
    source = "REG-RPA-ART-012"
    (special,) = [cl for cl in analysis["clauses"] if cl["rule_id"] == source]
    assert "Parágrafo Segundo: " + special["text"] in " ".join(rules[source].split())
    expected = set()
    for article, labels in [(27, "abcdefg"), (169, range(1, 13)), (170, range(1, 11)), (171, "12")]:
        rid = f"REG-RPA-ART-{article:03}"
        clauses = [r for r in analysis["clauses"] if r["rule_id"] == rid]
        assert [r["clause"] for r in clauses] == list(map(str, labels))
        for row in clauses:
            prefix = row["clause"] + (") " if article == 27 else ". ")
            assert prefix + row["text"] in " ".join(rules[rid].split())
        codes = [code for row in clauses for code in row["codes"]]
        if article == 27:
            assert codes == db_enum("causal_contratacion_impostergable")
            continue
        if article == 170:
            codes.extend(special["codes"])
        assert not expected.intersection(codes)
        expected.update(codes)
        branch = schemas["DisciplinaAperturaRequest"]["oneOf"][article - 169]
        assert set(branch["properties"]["causal"]["enum"]) == set(codes)
        for code in codes:
            payload = valid | dict(gravedad=branch["properties"]["gravedad"]["const"], causal=code)
            rule.validate(payload)
            other = "LEVE" if payload["gravedad"] != "LEVE" else "GRAVE"
            assert not rule.is_valid(payload | dict(gravedad=other))
    actual = schemas["FichaFaltaDisciplinaria"]["properties"]["causal"]["enum"]
    historical = {"OTRA", "USO_INDEBIDO_O_NO_REINTEGRO_PERMISO"}
    assert expected | historical == set(actual) == set(db_enum("causal_falta"))
    assert historical.isdisjoint(expected)
    sql = (CANON / "migrations/0011_enum_extensions.sql").read_text(encoding="utf8")
    assert set(actual[7:]) == set(re.findall(r'"causal_falta".*?EXISTS \'(\w+)\'', sql))
    for patch in ({"causal": "PLAGIO_ACADEMICO"}, {"causal": "OTRA"}, {"gravedad": "LEVE"}):
        assert not rule.is_valid(valid | patch)
    assert not validate(api, "DenunciaLeveRequest").is_valid(valid)
    for name in ("FichaTramite", "ReglaPlazoAplicada"):
        assert schemas[name]["properties"]["tipoTramite"]["enum"] == db_enum("tipo_tramite")


@pytest.fixture(scope="module")
def operations(api):
    return {
        v["operationId"]: v
        for item in api["paths"].values()
        for k, v in item.items()
        if k != "parameters"
    }


def test_alternativas_y_ambitos(operations):
    rb = load(CANON / "rbac.yaml")
    src = (BASE / "sigma-roles-y-permisos.md").read_text(encoding="utf8").splitlines()
    for role in rb["roles"]:
        scope = role["data_scope"]
        assert src[scope["source_line"] - 1] == "- **Alcance de datos:** " + scope["restriction"]
        assert role["id"] in src[scope["source_line"] - 3] and scope["any_of"]
    grants = {(g["role"], g["permission"]) for g in rb["grants"]}
    phases = {p["id"]: p["phase"] for p in rb["permissions"]}
    originals = {p["id"] for p in rb["permissions"] if "extension_story" not in p}
    assert originals == set(re.findall(r"`([a-z_]+:[a-z0-9_]+)`", "\n".join(src)))
    assert ("ROLE_CAD", "desempeno:opinar_remocion") not in grants
    for operation in operations.values():
        if not (perm := operation.get("x-required-permission")):
            continue
        choices = {perm, *operation.get("x-required-permission-alternatives", [])}
        original = operation.get("x-baseline-contract", "").split("|")[0]
        names = set(re.findall(r"`(\w+:\w+)`", original))
        if operation["operationId"] == "postOposicionesConcursoidInscripciones":
            aux = operations["postOposicionInscripcionesPostulacionAuxiliar"]
            assert choices == {"oposicion:inscribirse"}
            assert aux["x-required-permission"] == "oposicion:postular_auxiliar"
            assert operation["x-allowed-roles"] == ["ROLE_PROFESOR_CONTRATADO"]
            assert aux["x-allowed-roles"] == ["ROLE_AUXILIAR_ACADEMICO"]
            assert names == choices
            source = (BASE / "sigma-ux-api.md").read_text(encoding="utf8").splitlines()
            row = source[operation["x-source-line"] - 1].split("|")[4]
            inherited = set(re.findall(r"`(\w+:\w+)`", row))
            assert inherited == choices | {aux["x-required-permission"]}
        elif len(names) > 1:
            assert names == choices
        for name in choices:
            assert phases[name] == operation["x-phase"]
        for role in operation.get("x-allowed-roles", []):
            assert (role, perm) in grants
    opinion = "postDesempenoInformesEvaluacionidObservacionOpinion"
    for oid, actor in [
        ("postContratosNecesidadImpostergable", "VICERRECTOR_ACADEMICO"),
        (opinion + "Cad", "CAD"),
        (opinion + "Ca", "CONSEJO_ACADEMICO"),
    ]:
        assert operations[oid]["x-allowed-roles"] == ["ROLE_" + actor]
    aux = operations["getAuxiliaresActividades"]
    assert "auxiliar:validar_actividades" in aux["x-required-permission-alternatives"]


def test_transiciones_y_efectos():
    from verification.validators.check_efsm import EfsmError, validate_fsm_data

    fsm = load(CANON / "fsm.yaml")
    tx = {t["transition_id"]: t for m in fsm["machines"].values() for t in m["transitions"]}
    assert tx["ASC-T06B"]["required_permissions"] == ["jurado:ratificar_o_reemplazar"]
    assert tx["CONV-T11"]["normative_refs"] == ["REG-ICO-PAS-009"]
    assert "REG-ICO-PAS-010" in tx["INSC-T03"]["normative_refs"]
    assert not {"INSC-T23", "INSC-T24", "INSC-T25", "CONV-T05"} & tx.keys()
    for tid, t in tx.items():
        if tid.startswith("ASC-"):
            assert not {"DEC-17", "DEC-18"}.intersection(t.get("decision_refs", []))
    tx["INSC-T15"]["target_state"] = "RETIRADA"
    with pytest.raises(EfsmError, match="continuación"):
        validate_fsm_data(fsm)
    tx["INSC-T15"]["target_state"] = "UBICADA_POR_COMISION"
    tx["ASC-T14"]["required_permissions"] = ["calendario:configurar_plazos"]
    with pytest.raises(EfsmError, match="técnica"):
        validate_fsm_data(fsm)


def test_formularios_y_decisiones(api):
    schemas = api["components"]["schemas"]
    for name, field, domain in [
        ("PifaSeguimientoPatchRequest", "estado", "estado_plan_formacion"),
        ("SituacionAdministrativaPatchRequest", "estado", "estado_situacion_administrativa"),
        ("UsuarioAdminPatchRequest", "estadoCuenta", "estado_cuenta_usuario"),
        ("HitlRespuestaResponse", "resultado", "resultado_decision"),
    ]:
        assert schemas[name]["properties"][field]["enum"] == db_enum(domain)
    for branch in schemas["HitlRespuestaRequest"]["oneOf"]:
        assert branch["properties"]["resultado"]["enum"] == db_enum("resultado_decision")
    for key in ("maxConcursosAnuales", "diasHabilesImpugnacion"):
        assert key not in str(schemas["ParametroInstitucionalPatchRequest"])
    for name, schema in schemas.items():
        if "examples" in schema:
            rule = validate(api, name)
            for example in schema["examples"]:
                rule.validate(example)
            for example in schema.get("x-invalid-examples", []):
                assert not rule.is_valid(example), name
    forms = (
        "InstitucionalActoDecision",
        "DefensaEvaluacion",
        "TutoriaDesignacion",
        "RbacRolAsignacion",
        "PifaFormular",
        "AdmisibilidadOposicion",
        "DesempenoEvaluacion",
    )
    cases = {k: schemas[k]["examples"][0] for k in (f + "Request" for f in forms)}
    for name, valid in cases.items():
        rule = validate(api, name)
        for key in valid:
            assert not rule.is_valid({k: v for k, v in valid.items() if k != key}), (name, key)
    for name, patch in [
        ("RbacRolAsignacionRequest", dict(idSede=UID, idUnidadOrganizativa=UID)),
        ("DefensaEvaluacionRequest", dict(duracionExposicionMin=46)),
        ("InstitucionalActoDecisionRequest", dict(decision="RESUELTO")),
    ]:
        assert not validate(api, name).is_valid(cases[name] | patch)
    for regime, first in [
        ("Ascenso", ["VICERRECTORADO_ACADEMICO"]),
        ("Oposicion", ["CONSEJO_ACADEMICO", "DEPARTAMENTO_ACADEMICO"]),
    ]:
        rule = validate(api, f"DistribucionActa{regime}Request")
        targets = first + ["ASPIRANTE", "PRESIDENTE_JURADO"]
        actas = [dict(destinatario=t, esOriginal=i == 0) for i, t in enumerate(targets)]
        rule.validate(dict(actas=actas, fechaRecepcion=DAY))
        actas[-1]["esOriginal"] = True
        assert not rule.is_valid(dict(actas=actas, fechaRecepcion=DAY))


def test_consultas_y_concurrencia(api, operations):
    uuid = {"type": "string", "format": "uuid"}
    for path, item in api["paths"].items():
        params = {p["name"]: p["schema"] for p in item.get("parameters", [])}
        for name in re.findall(r"{(\w+)}", path):
            assert params[name] == ({"type": "integer"} if name == "anio" else uuid)
    for oid, v in operations.items():
        if "IfMatchHeader" in str(v.get("parameters")):
            source = operations[v["x-etag-source"]]
            assert source["operationId"].startswith("get")
            assert "ETag" in source["responses"]["200"]["headers"]
        if oid.startswith("get") and v["x-phase"] == "sprint0":
            assert "ColeccionPaginadaResponse" not in str(v["responses"])
            filters = re.findall(r"[?&](\w+)=", v.get("x-baseline-contract", ""))
            query = {p["name"]: p for p in v.get("parameters", []) if p.get("in") == "query"}
            assert set(filters) <= query.keys()
            if oid == "getNormativaBusqueda":
                assert query["q"]["required"] and "instrumento" in query
    for oid in ("postOposicionesConcursoidInscripciones", "postAscensosTramiteidRecaudos"):
        assert "IfMatchHeader" not in str(operations[oid]["parameters"])
        assert "IdempotencyKeyHeader" in str(operations[oid]["parameters"])


def test_justificacion_y_notificacion(api):
    necesidad = validate(api, "ContratoNecesidadRequest")
    contrato = dict(
        idPersona=UID,
        idAreaConocimiento=UID,
        idCategoriaEquivalente=UID,
        idDedicacion=UID,
        fechaInicio=DAY,
        fechaFin="2026-11-30",
    )
    for code in db_enum("causal_contratacion_impostergable"):
        necesidad.validate(contrato | dict(causalNecesidadImpostergable=code))
    assert not necesidad.is_valid(contrato)
    assert not necesidad.is_valid(contrato | dict(causalNecesidadImpostergable="OTRA"))
    aviso = validate(api, "DisciplinaNotificacionCartelRequest")
    familiar = dict(modalidad="DOMICILIO_FAMILIAR", receptorIdentificacion="TEST", fechaEmision=DAY)
    aviso.validate(familiar | dict(copiaFirmada=True))
    assert not aviso.is_valid(familiar | dict(copiaFirmada=False))
    cartel = dict(modalidad="CARTEL_UNEG", fechaEmision=DAY, notificacionPersonalFallida=True)
    for n in (1, 2, 3):
        aviso.validate(cartel | dict(numeroCartel=n))
    for bad in ({}, dict(numeroCartel=4), dict(numeroCartel=1, notificacionPersonalFallida=False)):
        assert not aviso.is_valid(cartel | bad)


def test_proyeccion_y_trazabilidad(operations):
    stories = {s["story_id"]: s for s in load(CANON / "stories.yaml")["stories"]}
    for story in stories.values():
        assert all(story[k] for k in ("actors", "permissions", "tables", "narrative"))
        assert isinstance(story["agents"], list)
    ux = load(CANON / "ux-routes.yaml")
    screens = ux["screens"]
    assert "routes" not in ux and {s for p in screens for s in p["story_ids"]} == stories.keys()
    assert all(s["story_ids"] and s["operation_ids"] for s in screens if s["phase"] == "sprint0")
    public = {k for k, op in operations.items() if "x-agent" not in op}
    assert sorted(k for s in screens for k in s["operation_ids"]) == sorted(public)
    linked = {v["target_artifact"] for v in load(CANON / "traceability.yaml")["links"]}
    assert {p.relative_to(ROOT).as_posix() for p in (CANON / "migrations").glob("*.sql")} <= linked
