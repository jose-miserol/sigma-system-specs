"""Pruebas deterministas en CI de audit/hard-parameters-expected.yaml y evidencias."""

from __future__ import annotations

import re
from pathlib import Path
from typing import Any

import pytest

from verification.validators.rule_matrix_index import load_yaml_strict

REPO_ROOT = Path(__file__).resolve().parents[2]
EXPECTED_PATH = REPO_ROOT / "audit/hard-parameters-expected.yaml"
REPORT_PATH = REPO_ROOT / "audit/hard-parameters-audit-report.md"
_ALLOWED_UNITS = {
    "DIAS_HABILES",
    "DIAS_CONTINUOS",
    "MESES",
    "ANOS",
    "PORCENTAJE",
    "CANTIDAD",
    "PUNTAJE",
}
_SEED_RE = re.compile(
    r"\(\s*'([^']+)'\s*,\s*'[^']+'\s*,\s*'[^']+'\s*,\s*(\d+)\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*true\s*\)",
    re.S,
)


def _norm(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip().lower()


def _effective_regla_plazo(repo_root: Path) -> dict[str, tuple[int, str, str]]:
    seeds: dict[str, tuple[int, str, str]] = {}
    for mig in ("0012_completeness_schema_and_seeds.sql", "0013_hard_parameters_corrections.sql"):
        p = repo_root / "canonical/migrations" / mig
        sql = p.read_text(encoding="utf-8")
        for code, qty, unit, base in _SEED_RE.findall(sql):
            seeds[code] = (int(qty), unit, base)
    return seeds


def verify_hard_parameters(
    repo_root: Path = REPO_ROOT,
    expected_path: Path | None = None,
    report_path: Path | None = None,
) -> int:
    exp_p = expected_path or (repo_root / "audit/hard-parameters-expected.yaml")
    rep_p = report_path or (repo_root / "audit/hard-parameters-audit-report.md")
    if not exp_p.is_file() or not rep_p.is_file():
        raise AssertionError(
            "Falta audit/hard-parameters-expected.yaml o audit/hard-parameters-audit-report.md"
        )
    expected: dict[str, Any] = load_yaml_strict(exp_p)
    params = expected.get("parameters") or []
    assert params, "audit/hard-parameters-expected.yaml sin parámetros"

    cat = load_yaml_strict(repo_root / "docs/normativa/rule-catalog.yaml")
    cat_text = {
        r["rule_id"]: _norm((r.get("transcription") or {}).get("text") or "") for r in cat["rules"]
    }
    rbac = load_yaml_strict(repo_root / "canonical/rbac.yaml")
    s0_roles = {
        r["id"]
        for r in rbac["roles"]
        if r.get("phase") == "sprint0" and r.get("status") == "active"
    }
    seeds = _effective_regla_plazo(repo_root)
    sql_0012 = (
        repo_root / "canonical/migrations/0012_completeness_schema_and_seeds.sql"
    ).read_text(encoding="utf-8")
    sql_0007 = (repo_root / "canonical/migrations/0007_comments.sql").read_text(encoding="utf-8")

    for item in params:
        rid = item["rule_id"]
        assert item["unit"] in _ALLOWED_UNITS, f"{rid}: unidad inválida {item['unit']}"
        assert item["authority_role"] in s0_roles, f"{rid}: rol inválido {item['authority_role']}"
        png = repo_root / item["source_page"]
        assert png.is_file(), f"{rid}: falta evidencia PNG {png}"
        assert _norm(item["verbatim_quote"]) in cat_text.get(rid, ""), (
            f"{rid}: cita no hallada en catálogo"
        )
        if "seed_code" in item:
            code = item["seed_code"]
            assert code in seeds, f"{rid}: falta semilla {code}"
            qty, unit, base = seeds[code]
            exp_tuple = (item["expected_value"], item["unit"], item["base_normativa"])
            assert (qty, unit, base) == exp_tuple, (
                f"{rid}/{code}: esperado {exp_tuple}, real {(qty, unit, base)}"
            )
        if item["parameter_type"] == "CHECK_BOUND":
            assert item["check_name"] in sql_0012 and str(item["expected_value"]) in sql_0012
        if item["parameter_type"] == "SENIORITY_YEARS":
            assert str(item["expected_value"]) in sql_0007
    return len(params)


def test_real_hard_parameters_match_pdf_and_canonical() -> None:
    assert verify_hard_parameters(REPO_ROOT) == 18


def test_rejects_drifted_deadline_missing_png_and_missing_report(tmp_path: Path) -> None:
    with pytest.raises(AssertionError, match="Falta audit/hard-parameters"):
        verify_hard_parameters(REPO_ROOT, report_path=tmp_path / "missing.md")

    bad_png = tmp_path / "bad_png.yaml"
    bad_png.write_text(
        EXPECTED_PATH.read_text(encoding="utf-8").replace("page-020.png", "page-999.png"),
        encoding="utf-8",
    )
    with pytest.raises(AssertionError, match="PNG"):
        verify_hard_parameters(REPO_ROOT, expected_path=bad_png)

    bad_val = tmp_path / "bad_val.yaml"
    bad_val.write_text(
        EXPECTED_PATH.read_text(encoding="utf-8").replace(
            "expected_value: 30\n    unit: DIAS_CONTINUOS",
            "expected_value: 45\n    unit: DIAS_CONTINUOS",
            1,
        ),
        encoding="utf-8",
    )
    with pytest.raises(AssertionError, match="PLAZO_RPA_ART_63"):
        verify_hard_parameters(REPO_ROOT, expected_path=bad_val)
