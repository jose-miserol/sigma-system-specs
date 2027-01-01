"""Generador determinista de vistas derivadas en docs/generated/.

Lee canonical/traceability.yaml y produce de forma reproducible bit a bit:
- docs/generated/traceability-matrix.md
- docs/generated/traceability-matrix.csv

Las vistas generadas son de solo lectura y nunca deben editarse manualmente.
"""

from __future__ import annotations

import argparse
import csv
import io
import sys
from pathlib import Path
from typing import Any

from ruamel.yaml import YAML

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_TRACE_PATH = REPO_ROOT / "canonical" / "traceability.yaml"
DEFAULT_RULE_MATRIX_PATH = REPO_ROOT / "canonical" / "rule-matrix.yaml"
DEFAULT_GENERATED_DIR = REPO_ROOT / "docs" / "generated"
MD_FILENAME = "traceability-matrix.md"
CSV_FILENAME = "traceability-matrix.csv"
RULE_MD_FILENAME = "rule-coverage-matrix.md"
RULE_CSV_FILENAME = "rule-coverage-matrix.csv"

RULE_COLUMNS = (
    "rule_id",
    "coverage_status",
    "evidence",
    "tables",
    "columns",
    "stories",
    "openapi_operations",
    "fsm_transitions",
    "rbac_permissions",
    "ux_routes",
    "decision_refs",
    "external_refs",
    "amendment_note",
    "rationale",
)

COLUMNS = (
    "record_type",
    "record_id",
    "source_artifact",
    "target_artifact",
    "criticality_or_type",
    "status",
    "author_or_requester",
    "reviewer_or_approver",
    "source_hash",
    "target_hash",
    "test_ids",
    "rejection_finding_id",
    "rationale",
)


class GenerateDocsError(ValueError):
    """Error lanzado al cargar trazabilidad o verificar artefactos derivados."""


def load_yaml_strict(path: Path) -> dict[str, Any]:
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise GenerateDocsError(f"No se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        data = yaml.load(text)
    except Exception as exc:
        raise GenerateDocsError(f"YAML 1.2 inválido en {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise GenerateDocsError(f"{path}: la raíz debe ser un mapeo")
    return data


def _escape_md(value: Any) -> str:
    text = "" if value is None else str(value)
    return text.replace("\r\n", " ").replace("\n", " ").replace("|", "\\|")


def _build_rows(data: dict[str, Any]) -> list[dict[str, str]]:
    rows: list[dict[str, str]] = []
    links = sorted(
        (item for item in (data.get("links") or []) if isinstance(item, dict)),
        key=lambda item: str(item.get("link_id", "")),
    )
    for link in links:
        test_ids = link.get("test_ids") or []
        rows.append(
            {
                "record_type": "LINK",
                "record_id": str(link.get("link_id", "")),
                "source_artifact": str(link.get("source_artifact", "")),
                "target_artifact": str(link.get("target_artifact", "")),
                "criticality_or_type": str(link.get("criticality", "")),
                "status": str(link.get("semantic_review_status", "")),
                "author_or_requester": str(link.get("author", "")),
                "reviewer_or_approver": str(link.get("independent_reviewer") or ""),
                "source_hash": str(link.get("source_hash", "")),
                "target_hash": str(link.get("target_hash", "")),
                "test_ids": ";".join(str(t) for t in test_ids),
                "rejection_finding_id": str(link.get("rejection_finding_id") or ""),
                "rationale": str(link.get("rationale", "")),
            }
        )

    exceptions = sorted(
        (item for item in (data.get("coverage_exceptions") or []) if isinstance(item, dict)),
        key=lambda item: str(item.get("exception_id", "")),
    )
    for exc in exceptions:
        rows.append(
            {
                "record_type": "EXCEPTION",
                "record_id": str(exc.get("exception_id", "")),
                "source_artifact": "",
                "target_artifact": str(exc.get("target_artifact", "")),
                "criticality_or_type": str(exc.get("exception_type", "")),
                "status": "APPROVED",
                "author_or_requester": str(exc.get("requester", "")),
                "reviewer_or_approver": str(exc.get("approver", "")),
                "source_hash": "",
                "target_hash": "",
                "test_ids": "",
                "rejection_finding_id": "",
                "rationale": str(exc.get("justification", "")),
            }
        )
    return rows


def generate_matrix(data: dict[str, Any]) -> tuple[str, str]:
    """Devuelve (markdown, csv_text) deterministas a partir de canonical/traceability.yaml."""
    rows = _build_rows(data)
    md_lines = [
        "# Matriz de Trazabilidad SIGMA",
        "",
        "Vista derivada de solo lectura generada automáticamente por "
        "`verification/validators/generate_docs.py`.",
        "No editar manualmente; regenerar tras cualquier cambio en `canonical/traceability.yaml`.",
        "",
        "| " + " | ".join(COLUMNS) + " |",
        "| " + " | ".join("---" for _ in COLUMNS) + " |",
    ]
    for row in rows:
        md_lines.append("| " + " | ".join(_escape_md(row[col]) for col in COLUMNS) + " |")
    markdown = "\n".join(md_lines) + "\n"

    buf = io.StringIO()
    writer = csv.DictWriter(buf, fieldnames=COLUMNS, lineterminator="\n")
    writer.writeheader()
    for row in rows:
        writer.writerow(row)
    return markdown, buf.getvalue()


def generate_rule_matrix(data: dict[str, Any]) -> tuple[str, str]:
    """Devuelve (markdown, csv_text) deterministas a partir de canonical/rule-matrix.yaml."""
    rules = sorted(
        (item for item in (data.get("rules") or []) if isinstance(item, dict)),
        key=lambda item: str(item.get("rule_id", "")),
    )
    rows: list[dict[str, str]] = []
    list_fields = (
        "tables",
        "columns",
        "stories",
        "openapi_operations",
        "fsm_transitions",
        "rbac_permissions",
        "ux_routes",
        "decision_refs",
        "external_refs",
    )
    for item in rules:
        row = {
            "rule_id": str(item.get("rule_id", "")),
            "coverage_status": str(item.get("coverage_status", "")),
            "evidence": " · ".join(str(v) for v in item.get("evidence", {}).values()),
            "amendment_note": str(item.get("amendment_note") or ""),
            "rationale": str(item.get("rationale", "")).rstrip(),
        }
        for fld in list_fields:
            row[fld] = ";".join(str(v) for v in (item.get(fld) or []))
        rows.append(row)
    md_lines = [
        "# Matriz de Cobertura Normativa Atómica SIGMA",
        "",
        "Vista derivada de solo lectura generada automáticamente por "
        "`verification/validators/generate_docs.py`.",
        "No editar manualmente; regenerar tras cualquier cambio en `canonical/rule-matrix.yaml`.",
        "",
        "| " + " | ".join(RULE_COLUMNS) + " |",
        "| " + " | ".join("---" for _ in RULE_COLUMNS) + " |",
    ]
    for row in rows:
        md_lines.append("| " + " | ".join(_escape_md(row[col]) for col in RULE_COLUMNS) + " |")
    buf = io.StringIO()
    writer = csv.DictWriter(buf, fieldnames=RULE_COLUMNS, lineterminator="\n")
    writer.writeheader()
    for row in rows:
        writer.writerow(row)
    return "\n".join(md_lines) + "\n", buf.getvalue()


def write_generated_docs(
    trace_path: Path = DEFAULT_TRACE_PATH,
    generated_dir: Path = DEFAULT_GENERATED_DIR,
    rule_matrix_path: Path | None = None,
) -> tuple[Path, Path]:
    data = load_yaml_strict(trace_path)
    markdown, csv_text = generate_matrix(data)
    generated_dir.mkdir(parents=True, exist_ok=True)
    md_path = generated_dir / MD_FILENAME
    csv_path = generated_dir / CSV_FILENAME
    md_path.write_text(markdown, encoding="utf-8", newline="\n")
    csv_path.write_text(csv_text, encoding="utf-8", newline="\n")
    rm_path = (
        rule_matrix_path if rule_matrix_path is not None else trace_path.parent / "rule-matrix.yaml"
    )
    if rm_path.is_file():
        rm_md, rm_csv = generate_rule_matrix(load_yaml_strict(rm_path))
        (generated_dir / RULE_MD_FILENAME).write_text(rm_md, encoding="utf-8", newline="\n")
        (generated_dir / RULE_CSV_FILENAME).write_text(rm_csv, encoding="utf-8", newline="\n")
    return md_path, csv_path


def verify_generated_docs(
    trace_path: Path = DEFAULT_TRACE_PATH,
    generated_dir: Path = DEFAULT_GENERATED_DIR,
    rule_matrix_path: Path | None = None,
) -> None:
    data = load_yaml_strict(trace_path)
    expected_md, expected_csv = generate_matrix(data)
    checks: list[tuple[str, str]] = [(MD_FILENAME, expected_md), (CSV_FILENAME, expected_csv)]
    rm_path = (
        rule_matrix_path if rule_matrix_path is not None else trace_path.parent / "rule-matrix.yaml"
    )
    if rm_path.is_file():
        rm_md, rm_csv = generate_rule_matrix(load_yaml_strict(rm_path))
        checks.extend([(RULE_MD_FILENAME, rm_md), (RULE_CSV_FILENAME, rm_csv)])
    for filename, expected in checks:
        path = generated_dir / filename
        try:
            actual = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError) as exc:
            raise GenerateDocsError(
                f"Falta o es ilegible el artefacto derivado {path}; ejecute generate_docs.py"
            ) from exc
        if actual != expected:
            raise GenerateDocsError(
                f"Edición manual o desfase detectado en {path} frente a generate_docs.py"
            )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Genera o verifica vistas en docs/generated/.")
    parser.add_argument(
        "--check", action="store_true", help="Verifica igualdad bit a bit sin escribir."
    )
    args = parser.parse_args(argv)
    try:
        if args.check:
            verify_generated_docs()
            print("[OK] docs/generated/ coincide bit a bit con generate_docs.py")
        else:
            md_path, csv_path = write_generated_docs()
            print(f"[OK] generados {md_path} y {csv_path}")
    except GenerateDocsError as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
