"""Evitar que el cotejo se confunda con la habilitación de un efecto jurídico."""

from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import BASE, CANON
from verification.validators.test_continuidad import api as api
from verification.validators.test_continuidad import transitions as transitions


def test_aplicabilidad_por_materia(api, transitions):
    analysis = load(BASE.parent / "analisis-normalizado.yaml")
    rule = analysis["applicability"]
    assert rule == api["info"]["x-applicability"] == load(CANON / "fsm.yaml")["applicability"]
    assert rule["rule_id"] == "REG-RPA-ART-200"
    assert set(rule["requirements"]) == {"manual_sancionado", "instrumentos_validados"}
    assert set(rule["subjects"]) == {"OPOSICION", "DESEMPENO_PROFESORAL"}
    for evidence in rule["subjects"].values():
        assert evidence == dict.fromkeys(rule["requirements"])
    assert "422 BLOCKED_PENDING_UNEG_RESOLUTION" in rule["pending_effect"]
    ops = {
        v["operationId"]: v
        for path in api["paths"].values()
        for v in path.values()
        if isinstance(v, dict) and "operationId" in v
    }
    for key, subject in [
        ("postPeticionesAperturaOposicion", "OPOSICION"),
        ("postOposicionesConcursoidSancionApertura", "OPOSICION"),
        ("postDesempenoInformes", "DESEMPENO_PROFESORAL"),
        ("postDesempenoInformesEvaluacionidObservacionDecisionCu", "DESEMPENO_PROFESORAL"),
    ]:
        assert ops[key]["x-applicability-subjects"] == [subject]
    assert transitions["INSC-T17"]["applicability_subjects"] == ["OPOSICION"]
    for op in ops.values():
        subjects = op.get("x-applicability-subjects", [])
        assert set(subjects) <= rule["subjects"].keys()
        if op["x-phase"] == "fase2":
            assert not subjects and rule["rule_id"] not in op.get("x-normative-refs", [])
        else:
            assert bool(subjects) == (rule["rule_id"] in op["x-normative-refs"])
    for step in transitions.values():
        applies = rule["rule_id"] in step["normative_refs"]
        assert step.get("applicability_subjects", []) == (["OPOSICION"] if applies else [])


def test_cotejo_sin_concesiones():
    analysis = load(BASE.parent / "analisis-normalizado.yaml")
    cases = {case["subject"]: case for case in analysis["cases"]}
    assert cases["Versión y procedimiento aplicable"]["rule_ids"] == [
        "REG-RPA-ART-197",
        "REG-RPA-ART-198",
        "REG-RPA-ART-199",
    ]
    stories = load(CANON / "stories.yaml")["stories"]
    texts = {c["id"]: c["text"] for h in stories for c in h["acceptance_criteria"]}
    assert "permite_exoneracion_postgrado = false" in texts["HU-OPO-02.C3"]
    assert "si el CU habilita" not in texts["HU-OPO-02.C3"]
    (appeal,) = analysis["external_contrasts"]
    assert appeal["law_id"] == "EXT-REGL-APELACIONES-UNEG"
    for source in (appeal["scope"], texts["HU-OPO-20C.C2"], texts["HU-OPO-20D.C3"]):
        assert "cinco (7)" in source and "191" in source
    decisions = load(BASE.parent / "institutional-decisions.yaml")["decisions"]
    by_id = {d["decision_id"]: d for d in decisions}
    assert "cuerpo" in by_id["DEC-07"]["summary"]
    assert "todos los requisitos" in by_id["DEC-08"]["summary"]
    assert "37.c" in by_id["DEC-16"]["summary"]
    assert "receptor" in by_id["DEC-05"]["summary"]
    for key in ("DEC-01", "DEC-02", "DEC-04", "DEC-05", "DEC-07", "DEC-08", "DEC-16"):
        assert by_id[key]["blocking_gate_active"] and not by_id[key]["uneg_minutes_ref"]


def test_tras_mejoras_se_revalida_el_jurado(transitions):
    for tid in ("ASC-T10", "INSC-T07"):
        checks = transitions[tid]["db_preconditions"]
        assert {"correccion_acreditada = true", "jurado_vigente = true"} <= set(checks)


def test_inscripcion_depende_de_la_publicacion(api):
    schemas = api["components"]["schemas"]
    result = schemas["ParametrosInstitucionalesResponse"]["properties"]
    changes = schemas["ParametroInstitucionalPatchRequest"]["oneOf"]
    fields = [branch["properties"]["clave"]["const"] for branch in changes]
    codes = api["info"]["x-institutional-configuration"]["codes"]
    assert len(fields) == len(codes) and set(fields) == set(codes.values())
    assert "diasHabilesInscripcionOposicion" not in result
    for rule in result["gobierno"]["properties"]["parametros"]["properties"].values():
        if "if" in rule:
            candidates = rule["if"]["properties"]["estado"]["enum"]
            assert set(candidates) <= set(rule["properties"]["estado"]["enum"])
    policy = load(CANON / "fsm.yaml")["service_predicates"]["fecha_fin_inscripcion_vencida"]
    assert "evento_tramite.detalle" in policy["inputs"]
    assert "plazo_tramite.id_ejecucion_agente" in policy["inputs"]
