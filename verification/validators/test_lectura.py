"""Regresiones de extracción y pérdida de texto entre unidades."""

import csv
import re

import pytest

from verification.validators import cotejo as cote
from verification.validators.rule_matrix_index import load_yaml_strict as load


@pytest.fixture
def muestra():
    rules = {
        "a": {
            "rule_id": "a",
            "transcription": {"text": "MEMBRETE\nEl monto es 2,5.\nMEMBRETE\nCAPÍTULO II"},
            "unit_sequence": 1,
            "doc_version_id": "doc",
            "source_origin": {"page_start": 1, "page_end": 2},
        },
        "b": {
            "rule_id": "b",
            "transcription": {"text": "Se exige acta."},
            "unit_sequence": 2,
            "doc_version_id": "doc",
            "source_origin": {"page_start": 2, "page_end": 2},
        },
    }
    pages = {
        "doc": [
            "MEMBRETE\nEl monto es 2,5.",
            "MEMBRETE\nCAPÍTULO II\nSECCIÓN I\nSe exige acta.\nComuníquese.",
        ]
    }
    analysis = {
        "editorial": {
            "page_header": {"doc": "MEMBRETE"},
            "titles_in_previous_unit": {"b": "CAPÍTULO II"},
            "titles_between_units": {"b": "SECCIÓN I"},
            "closing_sha256": {"b": cote.digest("Comuníquese.".encode())},
        },
        "closing_units": {"rule_ids": ["b"]},
    }
    return rules, pages, analysis


def test_sin_arrastrar_el_titulo_ni_la_pagina_siguiente(muestra):
    assert cote.lectura(*muestra) == {
        "a": [1, 1, "", "El monto es 2,5."],
        "b": [2, 2, "CAPÍTULO II SECCIÓN I", "Se exige acta."],
    }


@pytest.mark.parametrize(
    "old, new",
    [
        ("2,5", "25"),
        ("2,5", "2,6"),
        ("2,5", "2.5"),
        ("MEMBRETE", "Membrete distinto"),
        ("SECCIÓN I", "SECCION I"),
        ("Se exige", "Salvo excepción. Se exige"),
        ("Se exige", "Se exige Se exige"),
        ("Comuníquese.", "Falta texto. Comuníquese."),
        ("Comuníquese.", "Comuníquese. Anexo nuevo."),
    ],
)
def test_discontinuidades_visibles(muestra, old, new):
    rules, pages, analysis = muestra
    pages["doc"] = [s.replace(old, new) for s in pages["doc"]]
    with pytest.raises(ValueError):
        cote.lectura(rules, pages, analysis)


def test_orden_origen_y_titulos(muestra):
    rules, pages, analysis = muestra
    with pytest.raises(ValueError, match="Orden"):
        cote.lectura(dict(reversed(rules.items())), pages, analysis)
    rules["b"]["source_origin"]["page_end"] = 1
    with pytest.raises(ValueError, match="fuera"):
        cote.lectura(*muestra)
    analysis["editorial"]["titles_between_units"]["ausente"] = "TÍTULO"
    with pytest.raises(ValueError, match="Título"):
        cote.lectura(*muestra)


@pytest.mark.parametrize("glyph", ["\x02", "\ufffe", "-"])
def test_retiene_el_nombre_institucional_y_solo_corrige_guiones_documentados(glyph):
    institution = "UNIVERSIDAD NACIONAL EXPERIMENTAL DE GUAYANA"
    body = f"RESOLUCIÓN Nº CU-O-11-249\n{institution}\ndocente{glyph}investigador"
    assert cote.cuerpo_rpa(institution + "\n" + body, 45) == body.replace(glyph, "-")
    with pytest.raises(ValueError, match="no identificado"):
        cote.cuerpo_rpa(body + "\nOtro\ufffecontexto", 45)


def test_vista_completa_conserva_contenido_y_origen():
    catalog = load(cote.BASE / "rule-catalog.yaml")
    entries = cote.indexar(catalog["rules"], "rule_id")
    analysis = load(cote.BASE / "analisis-normalizado.yaml")
    editorial = analysis["editorial"]
    with (cote.OUT / "cotejo-normativo.csv").open(encoding="utf8", newline="") as data:
        rows = cote.indexar(list(csv.DictReader(data)), "rule_id")
    assert rows.keys() == entries.keys()
    assert len(rows) == 276
    assert len(editorial["titles_in_previous_unit"]) == 43
    assert len(editorial["titles_between_units"]) == 17
    for key, row in rows.items():
        rule = entries[key]
        text = row["texto_para_analisis"]
        assert text and not re.search(r"\ufffe|\x02|CAP[IÍ]TULO |SECCI[OÓ]N ", text)
        assert row["sha256_cuerpo_sin_espacios"] == cote.digest(cote.literal(text).encode())
        assert row["sha256_pdf"] == rule["source_origin"]["sha256"]
        assert int(row["primera_pagina"]) <= int(row["inicio_del_cuerpo"])
        assert int(row["inicio_del_cuerpo"]) <= int(row["fin_del_cuerpo"])
        assert int(row["fin_del_cuerpo"]) <= int(row["ultima_pagina"])
    assert (
        rows["REG-RPA-PRE-001"]["texto_para_analisis"].count(
            "UNIVERSIDAD NACIONAL EXPERIMENTAL DE GUAYANA"
        )
        == 2
    )
    assert rows["REG-RPA-ART-008"]["fin_del_cuerpo"] == "3"
    assert rows["REG-RPA-ART-025"]["titulo_previo"].endswith("SECCIÓN PRIMERA DE LOS REQUISITOS")
    assert rows["REG-RCO-ART-026"]["titulo_previo"] == "CAPÍTULO VII DEL INGRESO AL ESCALAFÓN"
