"""Vistas de auditoría derivadas del mismo catálogo y de los contratos vigentes."""

import csv
from copy import deepcopy

import pytest

from verification.validators import cotejo as cote
from verification.validators.check_rule_matrix import validate_rule_matrix
from verification.validators.rule_matrix_index import load_yaml_strict as load
from verification.validators.test_continuidad import CANON
from verification.validators.test_continuidad import api as api
from verification.validators.test_continuidad import transitions as transitions


@pytest.fixture(scope="module")
def insumos():
    analysis = load(cote.BASE / "analisis-normalizado.yaml")
    matrix = load(CANON / "rule-matrix.yaml")
    return analysis, cote.indexar(matrix["rules"], "rule_id")


def test_indice_de_decisiones(insumos, api, transitions, tmp_path):
    rows = cote.referencias(*insumos, api, list(transitions.values()))
    cote.save(cote.OUT / "casos-por-decision.csv", rows, False)
    case = next(row for row in rows if row[0] == "DEC-11")
    operation = "postHitlIntervencionesIntervencionidRespuesta"
    assert operation in case[-2].split(" | ")
    assert "postInternalOrquestadorCiclos" in case[-2].split(" | ")
    sample = tmp_path / "muestra.csv"
    cote.save(sample, rows, True)
    old = sample.read_bytes().replace(operation.encode(), b"")
    sample.write_bytes(old)
    with pytest.raises(ValueError, match="Actualizar"):
        cote.save(sample, rows, False)
    assert sample.read_bytes() == old


def test_no_acepta_decisiones_o_reglas_desconocidas(insumos, api, transitions):
    analysis, matrix = insumos
    items = list(transitions.values())
    with pytest.raises(ValueError, match="Decisiones desconocidas"):
        cote.referencias(analysis, matrix, api, [*items, {"decision_refs": ["DEC-999"]}])
    other = deepcopy(analysis)
    other["cases"][0]["rule_ids"].append("REG-AUSENTE")
    with pytest.raises(ValueError, match="Caso sin unidad"):
        cote.referencias(other, matrix, api, items)
    with pytest.raises(ValueError, match="repetido"):
        cote.indexar([items[0], items[0]], "transition_id")


def test_transcripciones_en_orden(tmp_path, monkeypatch):
    monkeypatch.setattr(cote, "BASE", tmp_path)
    folder = tmp_path / "transcripts" / "ICO"
    folder.mkdir(parents=True)
    (folder / "page-002.txt").write_text("Segunda página", encoding="utf8")
    with pytest.raises(ValueError, match="fuera de secuencia"):
        list(cote.source_pages("ICO"))


def test_guia_de_revision_independiente():
    links = load(CANON / "traceability.yaml")["links"]
    with (cote.OUT / "guia-revision-enlaces.csv").open(encoding="utf8", newline="") as source:
        rows = list(csv.DictReader(source))
    for row, link in zip(rows, links, strict=True):
        assert row["enlace"] == link["link_id"]
        assert row["prioridad"] == link["criticality"]
        assert row["origen"] == link["source_artifact"]
        assert row["destino"] == link["target_artifact"]
        assert row["estado"] == link["semantic_review_status"]
        assert row["pruebas"].split(" · ") == link["test_ids"]
        assert row["comprobacion_tecnica"].strip()
        assert row["revision_independiente_pendiente"].strip()


def test_matriz_real_y_referencias_bidireccionales():
    assert validate_rule_matrix(cote.ROOT, check_inline=True)["active_rules"] == 276
