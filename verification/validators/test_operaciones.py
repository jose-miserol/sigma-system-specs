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


def test_diagnostico_corte_y_bloqueo(api, operaciones):
    get = operaciones["getOposicionesConcursoidMiElegibilidad"]
    post = operaciones["postOposicionesConcursoidMiElegibilidadEvaluaciones"]
    assert post["x-etag-source"] == "getOposicionesConcursoId"
    assert {"412", "422", "428"} <= post["responses"].keys()
    for v in (get, post):
        assert "422 BLOCKED_PENDING_UNEG_RESOLUTION" in v["x-eligibility-condition"]
        assert "409 BLOCKED" not in v["x-eligibility-condition"]
        assert v["responses"]["422"]["$ref"] == "#/components/responses/ProblemError"
        error = dict(type="urn:sigma:pendiente", title="Decisión pendiente", requestId=UID)
        error.update(v["x-blocked-response"])
        rule = validate(api, "ProblemDetails")
        rule.validate(error)
        assert not rule.is_valid(dict(error, status=409))
    schemas = api["components"]["schemas"]
    name = "CorteElegibilidadOposicionResponse"
    result = schemas[name]["examples"][0]
    assert post["responses"]["201"]["content"]["application/json"]["schema"]["$ref"].endswith(name)
    first, stored = schemas["ElegibilidadOposicion"]["examples"]
    assert first["corte"] is None
    assert stored["corte"] == result["resultado"]
    validate(api, "ElegibilidadOposicion").validate(first)
    validate(api, name).validate(result)
    assert not validate(api, name).is_valid(dict(result, resultado=None))


def test_interesado_no_decide(api, operaciones):
    codigo = "postEscalafonFuncionesAdministrativasFuncionadministrativaidExclusion"
    solicitud = operaciones[codigo]["requestBody"]["content"]["application/json"]["schema"]
    rule = validate(api, solicitud["$ref"].split("/")[-1])
    rule.validate({})
    for campo in ("decision", "idActoAdministrativo", "actoAdministrativo", "aprobado"):
        assert not rule.is_valid({campo: UID})
    traslado = validate(api, "TrasladoMultipartRequest")
    assert not traslado.is_valid(dict(modalidadIngreso="REINCORPORACION", archivo="prueba.pdf"))
    retorno = validate(api, "ReincorporacionRequest")
    retorno.validate(
        dict(idPersona=UID, modalidadIngreso="REINCORPORACION", idCategoriaEscalafon=UID)
    )


def test_distribucion_y_rechazo(api, operaciones):
    nombre = "DistribucionActaAscensoRequest"
    normal, rechazo = api["components"]["schemas"][nombre]["examples"]
    rule = validate(api, nombre)
    rule.validate(normal)
    rule.validate(rechazo)
    assert not rule.is_valid(normal | rechazo)
    assert not rule.is_valid(dict(rechazo, fechaConsignacion=None))
    assert {a["destinatario"] for a in normal["actas"]}.isdisjoint({rechazo["destinatario"]})
    remitir = operaciones["postJuradosAscensoJuradoidVeredictoActas"]
    acuse = operaciones[remitir["x-acknowledgement-operation"]]
    assert acuse["x-required-permission"] != remitir["x-required-permission"]
    assert "REG-RPA-ART-067" in acuse["x-normative-refs"]


def test_noticia_antes_del_auto(api, operaciones):
    alta = operaciones["postDisciplinaExpedientes"]
    auto = operaciones["postDisciplinaExpedientesFaltadisciplinariaidApertura"]
    for v in (alta, auto):
        assert v["x-required-permission"] == "disciplina:ordenar_apertura"
        assert v["x-allowed-roles"] == ["ROLE_RECTOR"]
        assert {"REG-RPA-ART-179", "REG-RPA-ART-180"} <= set(v["x-normative-refs"])
    assert [p["$ref"].split("/")[-1] for p in alta["parameters"]] == ["IdempotencyKeyHeader"]
    assert "Location" in alta["responses"]["201"]["headers"] and "409" in alta["responses"]
    assert auto["x-etag-source"] == "getDisciplinaExpedientesFaltaDisciplinariaId"
    assert alta["x-deadline-source"]["SOLICITUD_MOTIVADA"] == "fechaRecepcionSolicitud"
    assert alta["x-deadline-source"]["business_days"] == 15
    salida = validate(api, "DisciplinaDeteccionResponse")
    salida.validate(dict(idFaltaDisciplinaria=UID, estado="DETECTADA"))
    assert not salida.is_valid(dict(idFaltaDisciplinaria=UID, estado="EN_INSTRUCCION"))
    origen = validate(api, "DisciplinaDeteccionRequest")
    apertura = validate(api, "DisciplinaAutoAperturaRequest")
    hechos = dict(
        idPersona=UID,
        gravedad="MUY_GRAVE",
        causal="NOTORIA_MALA_CONDUCTA",
        descripcion="Hechos de prueba",
        fechaConocimiento="2026-05-12",
    )
    soporte = hechos | dict(referenciaNoticia="Constancia de recepción")
    for medio, detalle in [
        ("DE_OFICIO", {}),
        ("DENUNCIA", {}),
        ("SOLICITUD_MOTIVADA", dict(fechaRecepcionSolicitud="2026-05-10")),
        ("DERIVACION_LEVE", dict(idFaltaLeveOrigen=UID)),
    ]:
        noticia = soporte | dict(origenNoticia=medio)
        origen.validate(noticia | detalle)
        assert origen.is_valid(noticia) == (not detalle)
        assert not apertura.is_valid(noticia | detalle)
        for extra in [
            dict(fechaAcuerdoApertura="2026-05-13"),
            dict(sancion="AMONESTACION"),
            dict(gravedad="GRAVE"),
            dict(causal="OTRA"),
        ]:
            assert not origen.is_valid(noticia | detalle | extra)
    assert not origen.is_valid(soporte | dict(origenNoticia="DENUNCIA", idFaltaLeveOrigen=UID))
    acuerdo = hechos | dict(
        referenciaAuto="Auto acreditado", fechaAcuerdoApertura="2026-05-13", iniciativa="DE_OFICIO"
    )
    apertura.validate(acuerdo)
    assert not apertura.is_valid(acuerdo | dict(iniciativa="DENUNCIA"))
    assert not apertura.is_valid(hechos)
    assert not validate(api, "DenunciaLeveRequest").is_valid(acuerdo)


def test_constancias_separadas(api, operaciones):
    schemas = api["components"]["schemas"]
    alta = validate(api, "DisciplinaSeparacionCautelarRequest")
    medida = validate(api, "DisciplinaAcuerdoSeparacionRequest")
    solicitud = schemas["DisciplinaSeparacionCautelarRequest"]["examples"][0]
    acuerdo = schemas["DisciplinaAcuerdoSeparacionRequest"]["examples"][0]
    alta.validate(solicitud)
    medida.validate(acuerdo)
    assert not alta.is_valid(acuerdo)
    assert not medida.is_valid(solicitud)
    assert not validate(api, "UsuarioAdminPatchRequest").is_valid(
        dict(correoInstitucional="prueba@example.invalid")
    )
    assert (
        operaciones["patchAdminUsuariosUsuarioid"]["x-contact-change"]["permission"]
        == operaciones["patchPersona"]["x-required-permission"]
    )
    recaudo = validate(api, "RecaudoMultipartRequest")
    archivo = dict(idTipoRecaudo=UID, archivo="prueba")
    recaudo.validate(archivo)
    recaudo.validate(archivo | dict(numeroItem=2))
    for imposible in [0, -1, 32768]:
        assert not recaudo.is_valid(archivo | dict(numeroItem=imposible))
    for respuesta in schemas["RecaudoVersionResponse"]["oneOf"]:
        assert "numeroItem" in respuesta["required"]
    voto = validate(api, "VotoJuradoEmisionItem")
    decision = dict(idMiembroJurado=UID, sentido="APROBAR")
    voto.validate(decision | dict(firmaDigitalHash="a" * 64))
    assert not voto.is_valid(decision)
    assert not voto.is_valid(decision | dict(firmaDigitalHash="x" * 64))


def test_lecturas_y_destinos_de_ruta(api, operaciones):
    from verification.validators.check_referential_integrity import _parse_dbml

    tablas = _parse_dbml((CANON / "schema.dbml").read_text(encoding="utf8"))[1]
    nombres = {x["name"] for x in api["tags"]}
    declarados = api["info"]["x-path-parameters"]["columns"]
    ambitos = api["info"]["x-authorization"]["read_policy"]
    usados = {}
    lecturas = {}
    for ruta, metodos in api["paths"].items():
        for p in metodos.get("parameters", []):
            if p.get("in") != "path":
                continue
            identificador = p["name"]
            assert "{" + identificador + "}" in ruta and p["example"] is not None
            t, col = p["x-column"].split(".")
            assert col in tablas[t] and p["x-column"] == declarados[identificador]
            usados[identificador] = p["x-column"]
        if "get" in metodos:
            v = metodos["get"]
            politica = v["x-read-policy"]
            assert politica["authenticated"] and politica["filter_each_record"]
            assert politica["default"] == "deny" and politica["scope"] in ambitos
            if politica["scope"] == "autorizacion_explicita":
                assert v.get("x-required-permission") or v.get("x-allowed-roles")
            else:
                assert v["x-authorization-condition"]
            if v["x-phase"] == "fase2":
                assert politica["disabled_status"] == 501
            lecturas[v["operationId"]] = politica["scope"]
    assert declarados == usados and len(usados) == 42
    for v in operaciones.values():
        assert v["tags"] and set(v["tags"]) <= nombres
        recursos = v["x-data-resources"]
        assert recursos["tables"] and set(recursos["tables"]) <= tablas.keys()
        if recursos["mode"] == "reservado":
            assert "501" in v["responses"]
        elif v["operationId"] in lecturas:
            assert recursos["mode"] == "consulta"
        if "x-requested-signal" in v:
            assert recursos["mode"] == "solicitud"
    assert lecturas["getAuthMe"] == lecturas["getAuthSesiones"] == "cuenta_propia"
    assert lecturas["getNotificaciones"] == lecturas["getNotificacion"] == "destinatario"
    assert lecturas["getHitlIntervenciones"] == "intervencion_asignada"
    assert (
        lecturas["getDisciplinaExpedientes"]
        == lecturas["getDisciplinaExpedientesFaltaDisciplinariaId"]
        == "participacion_acreditada"
    )


def test_los_soportes_no_deciden(api):
    soporte = validate(api, "SoporteRespuestaHumana")
    interna = validate(api, "EjecucionInternaResponse")
    soporte.validate({"actuacion": "Prueba", "idTramite": UID})
    interna.validate(dict(idEjecucionAgente=UID, resultado={"diasEfectivosEquivalentes": 7}))
    for contenido in [
        {"resultado": "APROBADO"},
        {"autoriza": True},
        {"estado": "NEGADA"},
        {"bloqueo": False},
    ]:
        assert not soporte.is_valid(contenido)
        assert not interna.is_valid(dict(idEjecucionAgente=UID, resultado=contenido))
    tipos = api["components"]["schemas"]
    for nombre in [
        "ResolucionImpugnacionAscensoRequest",
        "ResolucionImpugnacionOposicionRequest",
        "InstitucionalActoDecisionRequest",
    ]:
        assert tipos[nombre]["properties"]["payloadRespuesta"]["$ref"].endswith(
            "/SoporteRespuestaHumana"
        )


def test_rotulos_y_accesos_por_actuacion(operaciones):
    roles = load(CANON / "rbac.yaml")
    ux = load(CANON / "ux-routes.yaml")
    fuente = (
        (CANON.parent / "docs/normativa/baseline/sigma-roles-y-permisos.md")
        .read_text(encoding="utf8")
        .splitlines()
    )
    sql = (CANON / "migrations/0033_rotulos_de_referencia.sql").read_text(encoding="utf8")
    for r in roles["roles"]:
        line = fuente[r["name_source_line"] - 1].split("|")
        assert r["id"] in line[3] and r["name"] == line[2].strip()
        assert r["reference_area"] == line[5].strip() and r["name"] in sql
    assert len(roles["process_boundaries"]) == 8
    for bound in roles["process_boundaries"]:
        assert bound["process"] == fuente[bound["source_line"] - 1].split("|")[1].strip()
    vinculos = ux["screen_policy"]["routing"]["reserved_actions"]
    assert {a["role"] for a in vinculos} == {
        "ROLE_PERSONAL_OBRERO",
        "ROLE_PERSONAL_ADMINISTRATIVO",
        "ROLE_SUPERVISOR_UNIDAD",
    }
    for a in vinculos:
        v = operaciones[a["operation_id"]]
        assert a["path"].split("/:")[0] in ux["access_by_role"][a["role"]]["access"]
        assert v["x-phase"] == "fase2" and v["x-required-permission"] == a["permission"]
        assert "501" in v["responses"]
    demora = ux["screen_policy"]["deadline_review"]
    v = operaciones[demora["operation_id"]]
    assert demora["role"] == v["x-deadline-review"]["role"]
    assert demora["required_permissions"] == [
        v["x-required-permission"],
        v["x-deadline-review"]["required_permission"],
    ]
    ruta = next(s for s in ux["screens"] if s["path"].startswith("/app/clasificadora/traslados/"))
    assert "getEscalafonTrasladosActoAdministrativoId" in ruta["shared_version_sources"]
    for screen in ux["screens"]:
        sources = set(screen["operation_ids"] + screen.get("shared_version_sources", []))
        for action in screen["operation_ids"]:
            if "x-etag-source" in operaciones[action]:
                assert operaciones[action]["x-etag-source"] in sources


def test_referencias_de_prueba_portables():
    from pathlib import PurePosixPath

    for enlace in load(CANON / "traceability.yaml")["links"]:
        for referencia in enlace["test_ids"]:
            ruta = PurePosixPath(referencia)
            assert chr(92) not in referencia
            assert not ruta.is_absolute() and ".." not in ruta.parts
            assert (CANON.parent / ruta).is_file(), referencia
