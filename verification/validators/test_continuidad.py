from pathlib import Path

import pytest

from verification.validators.rule_matrix_index import load_yaml_strict

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "docs/normativa/baseline"
CANON = ROOT / "canonical"


@pytest.fixture(scope="module")
def api():
    return load_yaml_strict(CANON / "openapi.yaml")


@pytest.fixture(scope="module")
def transitions():
    machines = load_yaml_strict(CANON / "fsm.yaml")["machines"]
    return {t["transition_id"]: t for m in machines.values() for t in m["transitions"]}


def test_expiry_is_not_a_verdict(transitions):
    for tid in ("ASC-T34", "ASC-T35"):
        checks = transitions[tid]["db_preconditions"]
        assert "intervencion_confirmada = true" in checks
        assert "DEC-11.ratification_status = UNEG_RATIFIED" in checks
        assert "DEC-11.blocking_gate_active = false" in checks
    insc = load_yaml_strict(CANON / "fsm.yaml")["machines"]["INSC"]
    assert insc["deadline_notices"][0]["expiry_rule"] == "PLAZO_RCO_DEFENSA"
    assert not any(
        t["target_state"] == "TRABAJO_RECHAZADO" and t["source_state"] == "DEVUELTA_PARA_MEJORAS"
        for t in insc["transitions"]
    )
    assert transitions["INSC-T07"]["target_state"] == "DEFENSA_CONVOCADA"


def test_refresh_needs_origin_and_cookie(api):
    op = api["paths"]["/api/v1/auth/refresh"]["post"]
    assert op["security"] == [{"refreshCookie": []}]
    assert api["components"]["securitySchemes"]["refreshCookie"]["in"] == "cookie"
    headers = {p["name"]: p["schema"] for p in op["parameters"] if p["required"]}
    assert headers["Sec-Fetch-Site"]["const"] == "same-origin"
    assert "Origin" in headers and "429" in op["responses"]
    assert "revocar la familia" in op["description"]


def test_agregado_pending(api, transitions):
    import jsonschema

    decisions = load_yaml_strict(ROOT / "docs/normativa/institutional-decisions.yaml")
    d = next(x for x in decisions["decisions"] if x["decision_id"] == "DEC-23")
    assert d["blocking_gate_active"] and d["ratification_status"] == "PENDING_UNEG"
    assert "DEC-23" in transitions["INSC-T16"]["decision_refs"]
    rule = api["components"]["schemas"]["UbicacionEscalafonRequest"]["allOf"][1]
    jsonschema.validate({"categoria": "ASISTENTE"}, rule)
    for name in ("AGREGADO", "ASOCIADO", "TITULAR"):
        with pytest.raises(jsonschema.ValidationError):
            jsonschema.validate({"categoria": name}, rule)


def test_effective_dates_and_vacancies(transitions):
    asc = transitions["ASC-T22"]
    assert "fecha_inicio=veredicto.fecha_acta" in str(asc["atomic_effects"])
    entry = transitions["INSC-T17"]
    assert "via=INGRESO" in str(entry["atomic_effects"])
    assert "DEC-08.blocking_gate_active = false" in entry["db_preconditions"]
    assert "inscripciones_activas_no_terminales = 0" in transitions["CONV-T12"]["db_preconditions"]


def test_jury_composition_and_regime(api, transitions):
    import jsonschema

    schemas = api["components"]["schemas"]
    for tid in ["INSC-T15", "INSC-T16"]:
        assert "DEC-23" in transitions[tid]["decision_refs"]
    for regime, origin in [
        ("ASCENSO_RPA", "CA_DESDE_TERNA_ASPIRANTE"),
        ("OPOSICION_RCO", "TUTOR_NATO_OPOSICION"),
    ]:
        members = [
            {
                "tipo": "PRINCIPAL",
                "idPersona": str(i),
                "idCategoriaEscalafon": "c",
                "esPresidente": i == 0,
                "origenDesignacion": source,
            }
            for i, source in enumerate(["CA_DESDE_PROPUESTA_CAD"] * 2 + [origin])
        ]
        if regime == "ASCENSO_RPA":
            members.append(dict(members[2], tipo="SUPLENTE", idPersona="3"))
            members.append(dict(members[1], tipo="SUPLENTE", idPersona="4"))
        data = {"regimen": regime, "idActoDesignacion": "a", "miembros": members}
        validator = jsonschema.Draft202012Validator(schemas["JuradoDesignacionRequest"])
        validator.validate(data)
        if regime == "ASCENSO_RPA":
            assert not validator.is_valid(dict(data, miembros=members[:-1]))
        members[0]["origenDesignacion"] = origin
        assert not validator.is_valid(data)
        members[0]["origenDesignacion"] = "CA_DESDE_PROPUESTA_CAD"
        members[2]["origenDesignacion"] = "CA_DESDE_PROPUESTA_CAD"
        assert not validator.is_valid(data)


def test_single_executor_and_prior_evidence(transitions):
    from collections import defaultdict

    grants = defaultdict(set)
    for grant in load_yaml_strict(CANON / "rbac.yaml")["grants"]:
        grants[grant["permission"]].add(grant["role"])
    for t in transitions.values():
        if t["transition_id"] in {"ASC-T14", "ASC-T15", "CONV-T10", "INSC-T11B"}:
            assert t["actor_type"] == "AGENT" and t["agent"] == "ORQUESTADOR"
            assert t["required_permissions"] == []
        else:
            assert set.intersection(*(grants[p] for p in t["required_permissions"]))
        for group in t.get("prior_evidence", []):
            assert all(grants[p] for p in group["any_of"])
    assert transitions["ASC-T10"]["required_permissions"] == ["ascenso:reconvocar_defensa"]
    assert transitions["ASC-T10"]["prior_evidence"] == [{"any_of": ["ascenso:cargar_mejoras"]}]
    assert sum("prior_evidence" in t for t in transitions.values()) == 21


def test_catalog_projection(transitions):
    sql = (CANON / "migrations/0017_catalogo_transiciones.sql").read_text(encoding="utf8")
    rows = [line for line in sql.splitlines() if line.startswith("  ('")]
    pairs = {(t["machine"], t["source_state"], t["target_state"]) for t in transitions.values()}
    assert len(rows) == len(pairs)
    for tid, t in transitions.items():
        (row,) = [r for r in rows if tid in r.split("'")[-2].split()]
        assert f"'{t['source_state']}','{t['target_state']}'" in row
        if tid in {"ASC-T34", "ASC-T35", "INSC-T17", "ASC-T22"}:
            assert ",false)" in row
        if ",false)" in row:
            conditions = t["db_preconditions"]
            assert any(
                f"{d}.blocking_gate_active = false" in conditions
                and f"{d}.ratification_status = UNEG_RATIFIED" in conditions
                for d in t["decision_refs"]
            )


def test_every_criterion_preserved():
    import re

    source = (BASE / "sigma-epicas.md").read_text(encoding="utf8").splitlines()
    stories = load_yaml_strict(CANON / "stories.yaml")["stories"]
    found = {}
    for story in stories:
        assert story["acceptance_criteria"]
        for criterion in story["acceptance_criteria"]:
            if "source_line" in criterion:
                n = criterion["source_line"]
                assert n not in found
                found[n] = criterion.get("baseline_text", criterion["text"])
                if n in {654, 955, 1060}:
                    assert criterion["review_required"] and criterion["text"] != found[n]
    assert len(stories) == 57
    assert found == {n: s for n, s in enumerate(source, 1) if re.match(r"^\d+\. \*\*Dado", s)}


def test_screens_and_role_scope():
    import re

    ux = load_yaml_strict(CANON / "ux-routes.yaml")
    source = (BASE / "sigma-ux-api.md").read_text(encoding="utf8").splitlines()
    for start, end, phase in [(71, 95, "sprint0"), (96, 106, "fase2")]:
        expected = {
            p
            for line in source[start - 1 : end]
            if line.startswith("|")
            for p in re.findall(r"`(/[^`]+)`", line.split("|")[1])
        }
        if phase == "sprint0":
            expected.update({"/app/admin/catalogos", "/app/personas"})
        assert {r["path"] for r in ux["screens"] if r["phase"] == phase} == expected
    assert not ux["screen_policy"]["fase2"]["default"]
    assert ux["screen_policy"]["cross_regime"]["status"] == 403
    roles = load_yaml_strict(CANON / "rbac.yaml")["roles"]
    assert set(ux["access_by_role"]) == {x["id"] for x in roles}
    for role, scope in ux["access_by_role"].items():
        assert role in source[scope["source_line"] - 1]


def test_baseline_api_and_separation(api):
    import re

    src = (BASE / "sigma-ux-api.md").read_text(encoding="utf8")
    expected = set(re.findall(r"\| `(GET|POST|PATCH|PUT|DELETE)` \| `([^`]+)`", src))
    expected.update(re.findall(r"`(POST) (/internal/v1/[^`]+)`", src))
    ops = {
        (m.upper(), path): op
        for path, item in api["paths"].items()
        for m, op in item.items()
        if isinstance(op, dict) and "operationId" in op
    }
    assert len(expected) == 313 and expected <= ops.keys()
    assert len(ops) == len({op["operationId"] for op in ops.values()}) == 376
    agents = {x["id"]: x["phase"] for x in load_yaml_strict(CANON / "rbac.yaml")["agents"]}
    internal = [op for (_, path), op in ops.items() if path.startswith("/internal/")]
    assert {op["x-agent"]: op["x-phase"] for op in internal} == agents
    for op in internal:
        assert op["security"] == [{"agentCertificate": [], "serviceJwt": []}]
        assert op["x-write-boundary"]
    for (_, path), op in ops.items():
        if "/admin-rsi/" in path:
            assert op["x-phase"] == "fase2" and "501" in op["responses"]
    for path in [
        "ascensos/{tramiteId}",
        "oposiciones/{concursoId}",
        "inscripciones-oposicion/{inscripcionId}",
    ]:
        res = ops["GET", "/api/v1/" + path]["responses"]["200"]
        ref = res["content"]["application/json"]["schema"]["$ref"].split("/")[-1]
        assert "plazos" in api["components"]["schemas"][ref]["required"]


def test_parameter_contract(api):
    import jsonschema

    schemas = api["components"]["schemas"]
    validator = jsonschema.Draft202012Validator(schemas["ParametroInstitucionalPatchRequest"])
    fields = schemas["ParametrosInstitucionalesResponse"]["properties"]
    names = {
        "boolean": "valorBooleano",
        "integer": "valorNumerico",
        "object": "valorObjeto",
        "string": "valorTexto",
    }
    assert {v["x-code"] for v in fields.values() if "x-code" in v} == {
        f"P-{i:02}" for i in range(1, 14)
    }
    for key, info in fields.items():
        if "x-code" not in info:
            continue
        data = {"idActoAdministrativo": "00000000-0000-4000-8000-000000000001", "clave": key}
        assert not validator.is_valid(data)
        data[names[info["type"]]] = (
            info["examples"][0] if info["x-code"] == "P-08" else info["x-baseline-value"]
        )
        validator.validate(data)
        assert not validator.is_valid(dict(data, valorAjeno=1))
        if info["x-code"] == "P-01":
            assert not validator.is_valid(dict(data, valorBooleano=True))


def test_reads_and_juror_scope(api):
    schemas = api["components"]["schemas"]
    for path, methods in api["paths"].items():
        if "get" in methods:
            assert "/RecursoDetalleResponse" not in str(methods["get"]["responses"]), path
    user = schemas["FichaUsuario"]["properties"]
    assert "hashCredencial" not in user and "mfaSecretoCifrado" not in user
    for kind, regime in [("Ascenso", "ASCENSO_RPA"), ("Oposicion", "OPOSICION_RCO")]:
        rules = schemas[f"FichaJurado{kind}Detalle"]["allOf"][1]
        assert rules["properties"]["regimen"]["const"] == regime
        assert "miembros" in rules["required"]


def test_evidence_is_scoped_and_resolves():
    rules = load_yaml_strict(CANON / "rule-matrix.yaml")["rules"]
    assert len(rules) == 276
    for rule in rules:
        assert rule["coverage_status"] != "IMPLEMENTED"
        if not (proof := rule.get("evidence")):
            continue
        assert rule["columns"] and proof["scope"]
        fields = ["control"]
        if proof["level"] == "PROBADA":
            fields.extend(["positive", "negative"])
            assert proof["positive"] != proof["negative"]
        for field in fields:
            path, symbol = proof[field].split("#")
            assert path.startswith(("canonical/", "verification/")) and ".." not in path
            assert symbol in (ROOT / path).read_text(encoding="utf8")


def test_separation_matches_baseline():
    import re

    controls = load_yaml_strict(CANON / "rbac.yaml")["separation_of_duties"]
    original = (BASE / "sigma-roles-y-permisos.md").read_text(encoding="utf8").splitlines()
    assert controls["dual_approval_roles"] == re.findall(r"ROLE_\w+", original[940])
    sql = (CANON / "migrations/0015_limites_de_autoridad.sql").read_text(encoding="utf8")
    for name in controls["dual_approval_roles"] + controls["forbidden_agent_writes"]:
        assert name in sql
    assert len(controls["forbidden_agent_writes"]) == 8


def test_operation_provenance_and_results(api):
    files = {}
    schemas = api["components"]["schemas"]
    for path, methods in api["paths"].items():
        for method, op in methods.items():
            if not isinstance(op, dict) or "operationId" not in op:
                continue
            origin = op.get("x-source-file", "docs/normativa/baseline/sigma-ux-api.md")
            assert origin in {
                "canonical/schema.dbml",
                "docs/normativa/rule-catalog.yaml",
                "docs/normativa/baseline/sigma-ux-api.md",
            }
            if origin not in files:
                files[origin] = (ROOT / origin).read_text(encoding="utf8").splitlines()
            line = files[origin][op["x-source-line"] - 1]
            if origin.endswith("sigma-ux-api.md"):
                assert path in line and method.upper() in line
            elif origin.endswith("rule-catalog.yaml"):
                assert any(f"rule_id: {ref}" in line for ref in op["x-normative-refs"])
            else:
                assert origin.endswith("schema.dbml")
                assert line == "Table " + op["x-source-table"] + " {"
            for status, response in op["responses"].items():
                if not str(status).startswith("2"):
                    continue
                data = response.get("content", {}).get("application/json")
                if data:
                    name = data["schema"]["$ref"].split("/")[-1]
                    assert name in schemas
                    assert name not in {"RecursoDetalleResponse", "TramiteOperationResponse"}


def test_dbml_preserves_baseline_structure():
    import re

    from verification.validators.check_referential_integrity import _parse_dbml, _split_blocks

    def enum_values(text):
        return {
            (name, value)
            for name, body in _split_blocks(text, "Enum")
            for value in re.findall(r"^\s*(\w+)", body, re.MULTILINE)
        }

    baseline = (BASE / "sigma-datamodel.dbml").read_text(encoding="utf8")
    canonical = (CANON / "schema.dbml").read_text(encoding="utf8")
    enums, tables, keys, refs = _parse_dbml(baseline)
    actual_enums, actual_tables, actual_keys, actual_refs = _parse_dbml(canonical)
    assert (len(tables), len(enums), len(refs)) == (104, 101, 219)
    assert sum(map(len, tables.values())) == 1084
    assert len(enum_values(baseline)) == 488
    assert enums <= actual_enums and enum_values(baseline) <= enum_values(canonical)
    assert refs <= actual_refs
    for table, columns in tables.items():
        assert keys[table] == actual_keys[table]
        assert columns.items() <= actual_tables[table].items(), table
