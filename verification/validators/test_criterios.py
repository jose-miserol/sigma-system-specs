"""Conservar el detalle operativo que se puede defender contra las fuentes."""

import hashlib
import re

import pytest

from verification.validators.check_referential_integrity import _parse_dbml
from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import BASE, CANON
from verification.validators.test_continuidad import transitions as transitions
from verification.validators.test_normalizacion import db_enum

IDENTIFIER = re.compile(r"\b(?:[a-z]+:[a-z_]+|[A-Za-z]+_[a-zA-Z_0-9]+|(?:HU|EP)-[A-Z]+-\w+)\b")
RETIRED = {
    "HU-TR-01.C3": {"MODULO_FASE2_DESHABILITADO"},
    "HU-TR-01.C6": {"COLECCION_APROBADA_INMUTABLE"},
    "HU-TR-06B.C2": {"escalafon:sancionar_traslado"},
    "HU-OPO-02.C2": {
        "TITULO_DOCTORADO",
        "TITULO_MAESTRIA",
        "ESPECIALIZACION_CON_TRABAJO_GRADO",
    },
}


@pytest.fixture(scope="module")
def revised():
    return {
        c["id"]: c
        for h in load(CANON / "stories.yaml")["stories"]
        for c in h["acceptance_criteria"]
        if "baseline_text" in c
    }


def test_preservacion_identificadores(revised):
    original = (BASE / "sigma-epicas.md").read_text(encoding="utf8").splitlines()
    assert len(revised) >= 51
    for key, row in revised.items():
        assert row["baseline_text"] == original[row["source_line"] - 1]
        assert row["text"] != row["baseline_text"]
        retired = RETIRED.get(key, set())
        inherited = set(IDENTIFIER.findall(row["baseline_text"]))
        assert inherited - set(IDENTIFIER.findall(row["text"])) == retired, key
        assert row["normalization_note"]
        assert all(item in row["normalization_note"] for item in retired)
    assert "contrato:sancionar_cu" in revised["HU-TR-06B.C2"]["text"]
    assert "permite_exoneracion_postgrado = false" in revised["HU-OPO-02.C2"]["text"]
    assert "fn_iniciar_administracion" in revised["HU-TR-01.C2"]["text"]


def test_referencias_operativas(revised, transitions):
    rb = load(CANON / "rbac.yaml")
    grants = {a["id"] for t in ("roles", "permissions") for a in rb[t]}
    enums, tables, _, _ = _parse_dbml((CANON / "schema.dbml").read_text(encoding="utf8"))
    for key, row in revised.items():
        s = row["text"]
        assert set(re.findall(r"\b(?:ROLE_\w+|[a-z_]+:[a-z_]+)\b", s)) <= grants, key
        assert set(re.findall(r"\b(?:ASC|CONV|INSC)-T\d+[A-Z]?\b", s)) <= transitions.keys()
        for name, field in re.findall(r"\b([a-z]+_\w+|tramite|jurado|defensa|veredicto)\.(\w+)", s):
            if name == "sigma_sec":
                assert field == "fn_iniciar_administracion"
            elif name in enums:
                assert field in db_enum(name), key
            else:
                assert field in tables[name], (key, name, field)
    nomination = revised["HU-OPO-17.C2"]["text"]
    for term in (
        "oposicion:sancionar_nombrar",
        "academico_ordinario",
        "modalidad_ingreso = CONCURSO_OPOSICION",
        "historial_categoria.via = INGRESO",
        "concurso_oposicion.numero_cargos",
    ):
        assert term in nomination


def test_firmeza_en_historia_y_pantalla(revised, transitions):
    routes = load(CANON / "ux-routes.yaml")
    policy = routes["screen_policy"]["opposition_verdict"]
    (screen,) = [s for s in routes["screens"] if s["path"] == policy["path"]]
    assert policy["operation_id"] in screen["operation_ids"]
    assert set(policy["labels"]) <= set(db_enum("estado_inscripcion_concurso"))
    assert len(set(policy["labels"].values())) == 3
    states = {transitions[t]["target_state"] for t in policy["transition_ids"]}
    assert states == set(policy["labels"]) | {"DEFENSA_CONVOCADA"}
    for key in ("HU-OPO-13A.C1", "HU-OPO-13B.C1", "HU-OPO-14.C1", "HU-OPO-14.C2", "HU-OPO-14.C4"):
        assert "RECHAZADO_IMPUGNABLE" in revised[key]["text"]
    assert "INSC-T11B" in revised["HU-OPO-14.C2"]["text"]


def test_guia_lectura():
    guide = load(CANON / "stories.yaml")["reading_guide"]
    source = BASE / "sigma-roles-y-permisos.md"
    assert hashlib.sha256(source.read_bytes()).hexdigest() == guide["sha256"]
    original = source.read_text(encoding="utf8").splitlines()
    rules = {r["rule_id"] for r in load(CANON / "rule-matrix.yaml")["rules"]}
    decisions = load(CANON / "fsm.yaml")["decision_registry"]["projection"]
    glossary = guide["glossary"]
    assert len(glossary) == len({x["term"] for x in glossary}) == 35
    for x in glossary:
        assert original[x["source_line"] - 1].startswith("| **" + x["term"] + "** |")
        assert x["meaning"] and set(x["rule_ids"]) <= rules
    juries = guide["jury_comparison"]
    assert {row["source_line"] for row in juries} == {527, *range(531, 539)}
    for row in juries:
        assert set(row["decision_refs"]) <= decisions.keys()
        for key in ("ASCENSO_RPA", "OPOSICION_RCO", "OPOSICION_ICO"):
            field = row[key]
            assert field["text"] and field["rule_ids"] and set(field["rule_ids"]) <= rules
    citations = {d for row in juries for d in row["decision_refs"]}
    assert {"DEC-01", "DEC-05", "DEC-06", "DEC-09", "DEC-14", "DEC-15", "DEC-18"} <= citations
