"""Cotejo de procedencia, sin autenticar instrumentos ni inferir su vigencia."""

import argparse
import csv
import hashlib
import io
import re
import unicodedata
from contextlib import closing
from pathlib import Path

from verification.validators.rule_matrix_index import load_yaml_strict as yaml

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "docs/normativa"
OUT = ROOT / "docs/generated"


def digest(content):
    return hashlib.sha256(content).hexdigest()


def read(path):
    return path.read_text(encoding="utf-8")


def clean(text):
    return "".join(c for c in unicodedata.normalize("NFKD", text.lower()) if c.isalnum())


def source_pages(doc):
    if doc.startswith("RPA_"):
        import pypdfium2 as pdf

        with pdf.PdfDocument(BASE / "pdfs" / (doc + ".pdf")) as document:
            for page in document:
                with closing(page), closing(page.get_textpage()) as text:
                    body = text.get_text_bounded()
                    start = body.index("RESOLUCIÓN Nº CU-O-11-249")
                    yield re.sub(
                        r"(?m)^UNIVERSIDAD NACIONAL EXPERIMENTAL DE GUAYANA\s*$",
                        "",
                        body[start:],
                    )
    else:
        for i, path in enumerate(sorted((BASE / "transcripts" / doc).glob("page-*.txt"))):
            if path.name != f"page-{i + 1:03d}.txt":
                raise ValueError(f"Transcripción fuera de secuencia en {doc}")
            lines = read(path).splitlines()
            header = next(n for n, line in enumerate(lines) if "FECHA:" in line)
            end = next(n for n, line in enumerate(lines) if "Luz de Guayana" in line)
            yield "\n".join(lines[0 if i == 0 else header + 1 : end])


def save(path, rows, write):
    buf = io.StringIO()
    csv.writer(buf, lineterminator="\n").writerows(rows)
    data = buf.getvalue().encode("utf-8")
    if write:
        path.write_bytes(data)
    if data != path.read_bytes():
        raise ValueError(f"Actualizar {path} tras revisar el cambio de origen")
    print(path, len(rows) - 1, "filas verificadas")


def indexar(rows, key):
    entries = {row[key]: row for row in rows}
    if len(entries) != len(rows):
        raise ValueError(f"Identificador repetido en {key}")
    return entries


def procedencia(analysis, matrix):
    catalog = ROOT / analysis["catalog"]
    if digest(catalog.read_bytes()) != analysis["catalog_sha256"]:
        raise ValueError("La huella del catálogo cambió")
    data = yaml(catalog)
    rules = indexar(data["rules"], "rule_id")
    if len(rules) != 276 or rules.keys() != matrix.keys():
        raise ValueError("Diferencia entre unidades y filas de cobertura")
    docs = {r["doc_version_id"] for r in rules.values()}
    active = indexar([d for d in data["documents"] if d["active"]], "doc_version_id")
    if docs != active.keys() or any(not re.fullmatch(r"[A-Z0-9_-]+", d) for d in docs):
        raise ValueError("Desajuste entre fuentes y catálogo activo")
    pdf_hash = {doc: digest((BASE / "pdfs" / (doc + ".pdf")).read_bytes()) for doc in docs}
    pages = {}
    for doc in docs:
        if pdf_hash[doc] != active[doc]["sha256"]:
            raise ValueError(f"Huella de instrumento alterada en {doc}")
        pages[doc] = list(source_pages(doc))
        if len(pages[doc]) != active[doc]["physical_pages"]:
            raise ValueError(f"Páginas incompletas en {doc}")
    if any(c["rule_id"] not in rules for c in analysis["clauses"]):
        raise ValueError("Cláusula sin unidad de origen")
    rows = [
        [
            "rule_id",
            "documento",
            "primera_pagina",
            "ultima_pagina",
            "fuente_texto",
            "sha256_pdf",
            "sha256_texto_normalizado",
            "alcance",
            "resultado",
            "clausulas",
            "casos_analizados",
            "decisiones_matriz",
            "estado_cobertura",
        ]
    ]
    for key, rule in rules.items():
        src = rule["source_origin"]
        doc = rule["doc_version_id"]
        start, end = src["page_start"], src["page_end"]
        if not 1 <= start <= end <= len(pages[doc]) or src["sha256"] != pdf_hash[doc]:
            raise ValueError(f"Origen no válido en {key}")
        body = clean("".join(pages[doc][start - 1 : end]))
        phrase = clean(rule["transcription"]["text"])
        if not phrase or phrase not in body:
            raise ValueError(f"No coincide la unidad {key}")
        clauses = [x for x in analysis["clauses"] if x["rule_id"] == key]
        for clause in clauses:
            text = clean(clause["text"])
            if not text or text not in body or text not in phrase:
                raise ValueError(f"Revisar cláusula de {key}")
        cases = [c["subject"] for c in analysis["cases"] if key in c["rule_ids"]]
        closing = key in analysis["closing_units"]["rule_ids"]
        rows.append(
            [
                key,
                doc,
                start,
                end,
                "PDF" if doc.startswith("RPA_") else "transcripción OCR",
                pdf_hash[doc],
                digest(phrase.encode("utf-8")),
                "enunciado de cierre" if closing else "unidad",
                "coincide",
                " | ".join(x["clause"] for x in clauses),
                " | ".join(cases),
                " | ".join(matrix[key]["decision_refs"]),
                matrix[key]["coverage_status"],
            ]
        )
    return rows


def referencias(analysis, matrix, api, transitions):
    decisions = indexar(yaml(ROOT / analysis["sources"]["decisions"])["decisions"], "decision_id")
    operations = [
        op
        for item in api["paths"].values()
        for op in item.values()
        if isinstance(op, dict) and "operationId" in op
    ]
    for items, field in (
        (operations, "x-decision-refs"),
        (transitions, "decision_refs"),
        (analysis["cases"], "decision_refs"),
        (matrix.values(), "decision_refs"),
    ):
        for item in items:
            unknown = set(item.get(field, [])) - decisions.keys()
            if unknown:
                raise ValueError(f"Decisiones desconocidas en {field} {sorted(unknown)}")
    if any(set(case["rule_ids"]) - matrix.keys() for case in analysis["cases"]):
        raise ValueError("Caso sin unidad de origen")

    review = [
        [
            "decision_id",
            "situacion",
            "bloqueo_activo",
            "asunto",
            "reglas_en_disputa",
            "casos_que_explican_el_alcance",
            "operaciones_referenciadas",
            "transiciones_referenciadas",
        ]
    ]
    for key, row in decisions.items():
        touched = [x for x in analysis["cases"] if key in x["decision_refs"]]
        covered = {r for c in touched for r in c["rule_ids"]}
        required = set(row["conflicting_rules"])
        if not covered or required - covered:
            raise ValueError(f"Falta contraste para {key}")
        for rule_id in required:
            if key not in matrix[rule_id]["decision_refs"]:
                raise ValueError(f"{key} ausente en {rule_id}")
        review.append(
            [
                key,
                row["ratification_status"],
                "sí" if row["blocking_gate_active"] else "no",
                row["title"],
                " | ".join(sorted(required)),
                " | ".join(c["subject"] for c in touched),
                " | ".join(
                    sorted(
                        v["operationId"] for v in operations if key in v.get("x-decision-refs", [])
                    )
                ),
                " | ".join(
                    sorted(
                        v["transition_id"] for v in transitions if key in v.get("decision_refs", [])
                    )
                ),
            ]
        )
    return review


def main(write=False):
    analysis = yaml(BASE / "analisis-normalizado.yaml")
    matrix = indexar(yaml(ROOT / analysis["sources"]["projection"])["rules"], "rule_id")
    api = yaml(ROOT / "canonical/openapi.yaml")
    machines = yaml(ROOT / "canonical/fsm.yaml")["machines"].values()
    transitions = [t for m in machines for t in m["transitions"]]
    review = referencias(analysis, matrix, api, transitions)
    rows = procedencia(analysis, matrix)
    save(OUT / "cotejo-normativo.csv", rows, write)
    save(OUT / "casos-por-decision.csv", review, write)
    print(len(analysis["clauses"]), "cláusulas y", len(analysis["cases"]), "casos cotejados")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--escribir", action="store_true", help="Regenerar ambas vistas tras revisión"
    )
    main(parser.parse_args().escribir)
