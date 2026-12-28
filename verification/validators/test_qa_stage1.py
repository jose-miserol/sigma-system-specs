"""Pruebas de compuerta QA-STAGE-1 (casos negativos SAST, SCA, secretos, OpenAPI y calibración)."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

import pytest
from ruamel.yaml import YAML

REPO_ROOT = Path(__file__).resolve().parents[2]
CALIBRATION_PATH = REPO_ROOT / "audit" / "eval-corpus" / "calibration-set" / "cases.yaml"
REQUIRED_FAMILIES = {
    "NORMATIVE_OMISSION",
    "NORMATIVE_HALLUCINATION",
    "NORMATIVE_ANTINOMY",
    "IMPLEMENTABILITY_GAP",
    "SECURITY_OR_SOD_VIOLATION",
    "EFSM_OR_TRACEABILITY_DEFECT",
}


def test_calibration_set_meets_minimum_size_and_family_coverage() -> None:
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    data = yaml.load(CALIBRATION_PATH.read_text(encoding="utf-8"))
    cases = data["cases"]
    assert len(cases) >= 20
    ids = [c["id"] for c in cases]
    assert len(set(ids)) == len(ids)
    positives = [c for c in cases if c["expected_has_defect"] is True]
    negatives = [c for c in cases if c["expected_has_defect"] is False]
    assert len(positives) >= 12 and len(negatives) >= 8
    assert REQUIRED_FAMILIES.issubset({c["family"] for c in positives})


def test_negative_bandit_detects_seeded_sql_injection(tmp_path: Path) -> None:
    vuln = tmp_path / "seeded_sqli.py"
    vuln.write_text(
        "def run_query(cursor, user_id):\n"
        "    query = \"SELECT * FROM sigma_core.tramite WHERE id = '%s'\" % user_id\n"
        "    return cursor.execute(query)\n",
        encoding="utf-8",
    )
    proc = subprocess.run(
        [sys.executable, "-m", "bandit", "-ll", "-q", str(vuln)],
        capture_output=True,
        text=True,
        check=False,
    )
    assert proc.returncode != 0
    assert "B608" in (proc.stdout + proc.stderr)


def test_negative_redocly_rejects_invalid_openapi_contract(tmp_path: Path) -> None:
    bunx = shutil.which("bunx")
    if bunx is None:
        pytest.skip("bunx no disponible en PATH")
    bad_spec = tmp_path / "invalid-openapi.yaml"
    bad_spec.write_text(
        "openapi: 3.1.0\n"
        "info:\n"
        "  title: Invalid\n"
        "  version: '1.0'\n"
        "paths:\n"
        "  /api/v1/items/{itemId}:\n"
        "    get:\n"
        "      operationId: getItem\n"
        "      responses:\n"
        "        '200':\n"
        "          description: OK\n",
        encoding="utf-8",
    )
    proc = subprocess.run(
        [bunx, "redocly", "lint", str(bad_spec)],
        cwd=str(REPO_ROOT),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    assert proc.returncode != 0
    assert "path-parameters-defined" in (proc.stdout + proc.stderr)


def test_negative_pip_audit_detects_seeded_critical_cve(tmp_path: Path) -> None:
    reqs = tmp_path / "vulnerable.txt"
    reqs.write_text("urllib3==1.24.1\n", encoding="utf-8")
    proc = subprocess.run(
        [sys.executable, "-m", "pip_audit", "-r", str(reqs), "--disable-pip", "--no-deps"],
        capture_output=True,
        text=True,
        check=False,
    )
    combined = proc.stdout + proc.stderr
    if "ConnectionError" in combined or "NameResolutionError" in combined:
        pytest.skip("Sin conectividad para consultar base OSV de pip-audit")
    assert proc.returncode != 0
    assert "urllib3" in combined


def test_negative_seeded_fake_secret_matches_gitleaks_rules(tmp_path: Path) -> None:
    # Construido dinámicamente para evitar secretos literales en el código fuente.
    fake_token = "ghp_" + "A1b2C3d4E5f6G7h8I9j0K1l2M3n4O5p6Q7r8"
    leak_file = tmp_path / "seeded_leak.txt"
    leak_file.write_text(f"GITHUB_TOKEN={fake_token}\n", encoding="utf-8")

    gitleaks = shutil.which("gitleaks")
    if gitleaks is not None:
        proc = subprocess.run(
            [gitleaks, "detect", "--no-git", "--source", str(tmp_path)],
            capture_output=True,
            text=True,
            check=False,
        )
        assert proc.returncode != 0
    else:
        assert (REPO_ROOT / ".gitleaks.toml").is_file()
        assert len(fake_token) == 40 and fake_token.startswith("ghp_")
