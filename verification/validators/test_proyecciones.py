"""Proyecciones de las fuentes sin habilitar alcances reservados."""

import csv
import hashlib
import re

from verification.validators.check_referential_integrity import _parse_dbml
from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import BASE, CANON, ROOT
from verification.validators.test_continuidad import api as api
from verification.validators.test_normalizacion import UID, db_enum, validate
from verification.validators.test_normalizacion import operations as operations


def test_inscripcion_y_sancion(api, operations):
    rb = load(CANON / "rbac.yaml")
    routes = load(CANON / "ux-routes.yaml")
    grants = {(g["permission"], g["role"]) for g in rb["grants"]}
    withdrawal = "postInscripcionesOposicionInscripcionidRetiro"
    for perm, role in [
        ("contrato:sancionar_cu", "ROLE_CONSEJO_UNIVERSITARIO"),
        ("contrato:considerar_renovacion_alta", "ROLE_CONSEJO_ACADEMICO"),
        ("oposicion:inscribirse", "ROLE_PROFESOR_CONTRATADO"),
        ("oposicion:postular_auxiliar", "ROLE_AUXILIAR_ACADEMICO"),
    ]:
        assert {r for p, r in grants if p == perm} == {role}
        actions = [
            v
            for key, v in operations.items()
            if v.get("x-required-permission") == perm and key != withdrawal
        ]
        assert actions and all(v["x-allowed-roles"] == [role] for v in actions)
    sign = operations["postContratosContratoacademicoidSancionCu"]
    assert sign["x-required-permission"] == "contrato:sancionar_cu"
    (screen,) = [s for s in routes["screens"] if sign["operationId"] in s["operation_ids"]]
    assert sign["x-required-permission"] in screen["permissions"]
    assert screen["path"] in routes["access_by_role"]["ROLE_CONSEJO_UNIVERSITARIO"]["access"]
    shared = {
        k
        for k, v in operations.items()
        if "oposicion:postular_auxiliar" in v.get("x-required-permission-alternatives", [])
    }
    assert shared == {withdrawal}
    assert operations[withdrawal]["x-decision-refs"] == ["DEC-11"]
    assert "Inscripción propia" in operations[withdrawal]["x-authorization-condition"]
    data = dict(
        idTramiteConcurso=UID,
        idPersonaAuxiliar=UID,
        aniosAntiguedad=6,
        exoneradoRequisitoPostgrado=False,
        causalExoneracion="NINGUNA",
        archivo="prueba",
        idTituloAcademico=UID,
    )
    rule = validate(api, "AuxiliarPostulacionRequest")
    rule.validate(data)
    assert not rule.is_valid(dict(data, aniosAntiguedad=5.99))
    assert not rule.is_valid({k: v for k, v in data.items() if k != "idTituloAcademico"})
    assert not validate(api, "OposicionInscripcionMultipartRequest").is_valid(data)


def test_procedencia_y_frontera(operations):
    rb = load(CANON / "rbac.yaml")
    lines = (BASE / "sigma-roles-y-permisos.md").read_text(encoding="utf8").splitlines()
    blocked = {}
    for item in rb["permissions"]:
        assert item["name"] and item["operational_detail"]
        if "extension_story" in item:
            continue
        line = lines[item["source_refs"][0] - 1]
        assert item["id"] in line
        assert item["baseline_citation"] in line.replace(r"\|", "|")
        if item["phase"] == "fase2":
            blocked[item["id"]] = item["baseline_citation"]
    matrix = load(CANON / "rule-matrix.yaml")
    deferred = matrix["reserved_sources"]
    assert deferred["status"] == "blocked" and len(blocked) == 53
    reserved = {k: v for k, v in operations.items() if v["x-phase"] == "fase2"}
    assert len(reserved) == 65
    for label, source in deferred["sources"].items():
        assert (
            hashlib.sha256((ROOT / source["document"]).read_bytes()).hexdigest() == source["sha256"]
        )
        assert set(source["permissions"]) == {k for k, v in blocked.items() if label in v}
        assert set(source["operations"]) == {
            k
            for k, v in reserved.items()
            if source["version"] in v["x-reserved-evidence"]["documents"]
        }
    for v in reserved.values():
        refs = v["x-reserved-evidence"]
        assert "501" in v["responses"] and refs["status"] == "blocked"
        for ref in refs["references"]:
            assert ref["citation"] == blocked[ref["permission"]]
        if "x-required-permission" in v:
            assert refs["references"][0]["permission"] == v["x-required-permission"]
        else:
            assert refs["scope"] and not refs["references"]
    assert not any(r["rule_id"].startswith(("REG-RSI-", "REG-MDC-")) for r in matrix["rules"])


def test_escritura_por_agente(operations):
    rb = load(CANON / "rbac.yaml")
    tables = _parse_dbml((CANON / "schema.dbml").read_text(encoding="utf8"))[1]
    denied = set(rb["separation_of_duties"]["forbidden_agent_writes"])
    dl = (CANON / "migrations/0015_limites_de_autoridad.sql").read_text(encoding="utf8")
    columns = {
        (t, act): set(names.replace(" ", "").replace("\n", "").split(","))
        for act, names, t in re.findall(
            r"GRANT (INSERT|UPDATE) \(([^)]+)\)\s+ON sigma_core\.(\w+) TO sigma_agent", dl
        )
    }
    found = set()
    for index, agent in enumerate(rb["agents"]):
        (action,) = [v for v in operations.values() if v.get("x-agent") == agent["id"]]
        assert action["x-agent-policy"] == f"rbac.yaml#/agents/{index}/allowed_writes"
        writes = agent["allowed_writes"]
        assert bool(writes) == (agent["status"] == "active")
        for w in writes:
            table = w["table"]
            assert table in tables and table not in denied
            pair = (table, w["action"])
            if pair in columns:
                found.add(pair)
                assert set(w["columns"]) == columns[pair] <= tables[table].keys()
            else:
                assert w["action"] == "INSERT"
                assert table in {
                    "ejecucion_agente",
                    "mensaje_agente",
                    "solicitud_intervencion_humana",
                    "evento_tramite",
                    "evidencia_normativa_ejecucion",
                    "evaluacion_elegibilidad",
                    "notificacion",
                }
        if agent["id"] == "CALCULADOR_DE_ANTIGUEDAD":
            assert [w["table"] for w in writes] == ["ejecucion_agente"]
    assert found == columns.keys()


def test_epicas_y_pantallas(operations):
    data = load(CANON / "stories.yaml")
    stories = {s["story_id"]: s for s in data["stories"]}
    src = (BASE / "sigma-epicas.md").read_text(encoding="utf8").splitlines()
    assert len(data["epics"]) == 15 and len(data["regime_invariants"]) == 12
    assert sorted(k for e in data["epics"] for k in e["story_ids"]) == sorted(stories)
    for epic in data["epics"]:
        assert epic["title"] in src[epic["source_line"] - 1]
        assert epic["baseline_description"] == src[epic["source_line"] + 1]
        assert all(stories[k]["epic_id"] == epic["epic_id"] for k in epic["story_ids"])
    for entry in data["regime_invariants"]:
        assert entry["baseline_text"] == src[entry["source_line"] - 1]
        assert entry["ASCENSO_RPA"] and entry["OPOSICION_RCO"]
        assert set(entry["story_ids"]) <= stories.keys()
    for code, i, size in [("HU-TR-02", 2, 4), ("HU-TR-03", 0, 2)]:
        s = stories[code]
        assert len(set(s["agents"])) == size
        assert all(a in src[s["agent_source_line"] - 1] for a in s["agents"])
        assert all(k in s["acceptance_criteria"][i]["text"] for k in db_enum("tipo_tramite"))
    ux = load(CANON / "ux-routes.yaml")
    assert (
        "/app/situaciones-administrativas"
        in ux["access_by_role"]["ROLE_PROFESOR_ORDINARIO"]["access"]
    )
    policy = ux["screen_policy"]["routing"]
    assert policy["role_switch"]["preserve_resource_url"]
    assert all(policy[k]["operation_id"] in operations for k in ["role_switch", "jury"])
    assert set(policy["read_only_notice"]["paths"]) == {"/app/mi-expediente", "/app/normativa"}
    assert set(policy["institutional_badge"]["fields"]) == {"valor", "estado"}


def test_reincorporacion_y_colecciones(api, operations):
    response = operations["postEscalafonReincorporaciones"]["responses"]["201"]
    name = response["content"]["application/json"]["schema"]["$ref"].split("/")[-1]
    result = validate(api, name)
    payload = dict(id=UID, estado="RECIBIDA", actualizadoEn="2027-01-01T12:00:00Z")
    result.validate(payload)
    assert not result.is_valid(dict(payload, id=None))
    collection = validate(api, "RagColeccionRequest")
    record = dict(
        codigo="prueba",
        reglamentoFuente="prueba",
        versionReglamento="01",
        hashSha256="0" * 64,
        modeloEmbeddings="prueba",
        dimensionVector=10,
    )
    for prior in [None, UID]:
        collection.validate(dict(record, idColeccionAnterior=prior))
    assert not collection.is_valid(dict(record, idColeccionAnterior="otra"))
    assert not collection.is_valid(dict(record, activa=True))


def test_guia_de_revision():
    guide = ROOT / "docs/generated/guia-revision-enlaces.csv"
    with guide.open(encoding="utf8", newline="") as stream:
        rows = list(csv.DictReader(stream))
    links = load(CANON / "traceability.yaml")["links"]
    assert len(rows) == len(links)
    for row, link in zip(rows, links, strict=True):
        assert row["enlace"] == link["link_id"]
        assert row["origen"] == link["source_artifact"]
        assert row["destino"] == link["target_artifact"]
        assert row["estado"] == link["semantic_review_status"]
        assert row["pruebas"].split(" · ") == link["test_ids"]
        assert row["comprobacion_tecnica"] and row["revision_independiente_pendiente"]
