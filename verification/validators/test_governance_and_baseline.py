from __future__ import annotations

import ast
import hashlib
import tomllib
from pathlib import Path

import pytest

from verification.validators.check_governance_and_baseline import (
    BaselineValidationError,
    load_yaml_strict,
    verify_codeowners,
    verify_governance_raci,
    verify_normativa_integrity,
    verify_repo_isolation_and_structure,
    verify_tools_catalog,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
CATALOG = REPO_ROOT / "docs" / "certification" / "tools-catalog.yaml"
LFS_ATTRS = (
    "docs/normativa/pdfs/*.pdf filter=lfs diff=lfs merge=lfs -text\n"
    "docs/normativa/images/**/*.png filter=lfs diff=lfs merge=lfs -text\n"
)
PDF_NAMES = (
    "RPA_2022_CU-O-11-249",
    "RCO_2006_CU-E-03-168",
    "ICO_2006_CU-O-04-182",
    "RSI_2006_CU-O-04-196",
    "MDC_2026_DRAFT-v0.0.1",
)
BASE_RACI = (
    "\n".join(
        [
            "| # | Actividad / Entregable | LT | DBA | AN | QA | RI | UNEG |",
            "|---|---|---|---|---|---|---|---|",
            "| 1 | Congelamiento | A | I | C | R | I (audita) | I |",
            "| 2 | Transcripcion | A (calidad) | I | R | C (valida) | I (audita) | C |",
            "| 3 | Migraciones | A (CODEOWNER) | R | I | C | I (audita) | I |",
            "| 4 | OpenAPI | R | A (CODEOWNER) | C | C | I (audita) | I |",
            "| 5 | Verificacion | C | C (pgTAP) | C | A/R | I (audita) | I |",
            "| 6 | Ledger | C | C | C | A/R (!= author) | I (audita) | I |",
            "| 7 | Excepciones | R | R | C | A (sin autoria) | C (nunca A) | I |",
            (
                "| 8 | Hotfix | A (autor != LT) / R (autor = LT) "
                "| R (autor = DBA) / A (autor = LT) | I | C | C | C |"
            ),
            "| 9 | Holdout | C | C | C | I (sin lectura de holdout) | A/R (!= author) | I |",
            "| 10 | CERT | C | C | C | C | A/R | I |",
            "| 11 | DEC | I | I | C (dossier) | I | I | A/R |",
        ]
    )
    + "\n"
)
TOOLS_2_TO_13 = "".join(
    f'  - id: "TOOL-{i:02d}"\n'
    '    name: "t"\n'
    "    requirement_level: MANDATORY\n"
    '    version_pinning: "p"\n'
    '    owner_roles: ["LT"]\n'
    '    approved_substitute: "s"\n'
    '    acceptance_test_positive: "p"\n'
    '    acceptance_test_negative: "n"\n'
    for i in range(2, 14)
)


def _write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def _base_repo(tmp_path: Path) -> Path:
    root = tmp_path / "repo"
    pdfs = root / "docs" / "normativa" / "pdfs"
    pdfs.mkdir(parents=True)
    (root / ".gitattributes").write_text(LFS_ATTRS, encoding="utf-8")
    src = REPO_ROOT / "docs" / "normativa" / "pdfs"
    sum_lines: list[str] = []
    for name in PDF_NAMES:
        raw = (src / f"{name}.pdf").read_bytes()
        (pdfs / f"{name}.pdf").write_bytes(raw)
        sum_lines.append(f"{hashlib.sha256(raw).hexdigest()}  pdfs/{name}.pdf")
    (root / "docs" / "normativa" / "SHA256SUMS.txt").write_text(
        "\n".join(sum_lines) + "\n", encoding="utf-8"
    )
    for rel in ("docs/certification", "docs/generated", "canonical", "verification", "audit"):
        (root / rel).mkdir(parents=True, exist_ok=True)
    return root


def _catalog_yaml(
    level: str = "MANDATORY",
    roles: str = '["LT"]',
    neg: str = '"n"',
    extra: str = "",
    include_tool01: bool = True,
) -> str:
    tool01 = ""
    if include_tool01:
        tool01 = (
            '  - id: "TOOL-01"\n'
            '    name: "t"\n'
            f"    requirement_level: {level}\n"
            '    version_pinning: "p"\n'
            f"    owner_roles: {roles}\n"
            '    approved_substitute: "s"\n'
            '    acceptance_test_positive: "p"\n'
            f"    acceptance_test_negative: {neg}\n"
            f"{extra}"
        )
    return (
        'schema_version: "1.0"\n'
        'repository: "sigma-system-specs"\n'
        'change_control: "x"\n'
        "tools:\n"
        f"{tool01}{TOOLS_2_TO_13}"
    )


def _mutate_integrity(root: Path, case: str) -> None:
    pdfs = root / "docs" / "normativa" / "pdfs"
    sums = root / "docs" / "normativa" / "SHA256SUMS.txt"
    attrs = root / ".gitattributes"
    if case == "corrupted_pdf_byte":
        target = pdfs / "RPA_2022_CU-O-11-249.pdf"
        data = bytearray(target.read_bytes())
        data[0] ^= 0xFF
        target.write_bytes(bytes(data))
    elif case == "unresolved_lfs_pointer":
        pointer = (
            b"version https://git-lfs.github.com/spec/v1\noid sha256:" + b"0" * 64 + b"\nsize 42\n"
        )
        (pdfs / "ICO_2006_CU-O-04-182.pdf").write_bytes(pointer)
    elif case == "unexpected_pdf_filename":
        (pdfs / "mal_nombre.pdf").write_bytes(b"%PDF-1.4 sin listar")
    elif case == "missing_gitattributes_lfs_rules":
        attrs.write_text("* text=auto eol=lf\n", encoding="utf-8")
    elif case == "non_hex64_sha256_entry":
        sums.write_text("zzz  pdfs/RPA_2022_CU-O-11-249.pdf\n", encoding="utf-8")
    elif case == "duplicate_sha256sums_entry":
        content = sums.read_text(encoding="utf-8")
        sums.write_text(content + content.splitlines()[0] + "\n", encoding="utf-8")
    elif case == "empty_pdfs_directory":
        for path in pdfs.glob("*.pdf"):
            path.unlink()


def test_valid_synthetic_baseline_fixtures_pass(tmp_path: Path) -> None:
    root = _base_repo(tmp_path)
    _write(root / "docs" / "governance.md", BASE_RACI)
    assert verify_normativa_integrity(root)
    assert verify_governance_raci(root / "docs" / "governance.md")
    assert verify_tools_catalog(CATALOG)
    assert verify_repo_isolation_and_structure(root)


@pytest.mark.parametrize(
    ("case", "match"),
    [
        pytest.param("corrupted_pdf_byte", "hash SHA-256 no coincide", id="corrupted_pdf_byte"),
        pytest.param("unresolved_lfs_pointer", "PDF es puntero LFS", id="unresolved_lfs_pointer"),
        pytest.param("unexpected_pdf_filename", "nombre invalido", id="unexpected_pdf_filename"),
        pytest.param(
            "missing_gitattributes_lfs_rules", "filter=lfs", id="missing_gitattributes_lfs_rules"
        ),
        pytest.param("non_hex64_sha256_entry", "SHA256 no hex64", id="non_hex64_sha256_entry"),
        pytest.param(
            "duplicate_sha256sums_entry", "entrada duplicada", id="duplicate_sha256sums_entry"
        ),
        pytest.param("empty_pdfs_directory", "PDFs", id="empty_pdfs_directory"),
    ],
)
def test_normative_integrity_rejects_invalid_state(tmp_path: Path, case: str, match: str) -> None:
    root = _base_repo(tmp_path)
    _mutate_integrity(root, case)
    with pytest.raises(BaselineValidationError, match=match):
        verify_normativa_integrity(root)


@pytest.mark.parametrize(
    ("mutate", "match"),
    [
        pytest.param(
            lambda ls: ls.__setitem__(2, "| 1 | x | A | A | C | R | I (audita) | I |"),
            "exactamente 1 'A'",
            id="multiple_accountable_roles",
        ),
        pytest.param(
            lambda ls: ls.__delitem__(slice(12, None)), "11 filas", id="fewer_than_11_rows"
        ),
        pytest.param(
            lambda ls: ls.__setitem__(9, "| 8 | Hotfix | A | C | R | C | C | C |"),
            "mutuamente excluyentes",
            id="row8_lt_dba_not_mutually_exclusive",
        ),
        pytest.param(
            lambda ls: ls.__setitem__(11, "| 10 | CERT | C | C | C | C | A | R |"),
            "RI debe ser A/R",
            id="row10_ri_not_accountable_responsible",
        ),
    ],
)
def test_governance_raci_rejects_structural_violations(tmp_path: Path, mutate, match: str) -> None:
    root = _base_repo(tmp_path)
    lines = BASE_RACI.splitlines()
    mutate(lines)
    _write(root / "docs" / "governance.md", "\n".join(lines) + "\n")
    with pytest.raises(BaselineValidationError, match=match):
        verify_governance_raci(root / "docs" / "governance.md")


@pytest.mark.parametrize(
    ("row", "md_row", "match"),
    [
        pytest.param(
            7,
            "| 7 | Excepciones | R | R | C | C | A | I |",
            "RI no puede ser A",
            id="row7_ri_cannot_approve_exceptions",
        ),
        pytest.param(
            7,
            "| 7 | Excepciones | R | R | C | A/R | I | I |",
            "fila 7: A != R",
            id="row7_qa_cannot_be_both_a_and_r",
        ),
        pytest.param(
            2,
            "| 2 | Transcripcion | A | I | R | C | R | C |",
            "RI no puede ser R ni A",
            id="row2_ri_cannot_author_normative_catalog",
        ),
        pytest.param(
            3,
            "| 3 | Migraciones | A | R | I | R | I (audita) | I |",
            "QA no puede ser R ni A",
            id="row3_qa_cannot_author_migrations",
        ),
        pytest.param(
            9,
            "| 9 | Holdout | C | C | C | R | A/R | I |",
            "QA no puede ser R ni A",
            id="row9_qa_cannot_access_holdout",
        ),
    ],
)
def test_governance_raci_rejects_role_segregation_violations(
    tmp_path: Path, row: int, md_row: str, match: str
) -> None:
    lines = BASE_RACI.splitlines()
    lines[row + 1] = md_row
    root = _base_repo(tmp_path)
    _write(root / "docs" / "governance.md", "\n".join(lines) + "\n")
    with pytest.raises(BaselineValidationError, match=match):
        verify_governance_raci(root / "docs" / "governance.md")


@pytest.mark.parametrize(
    ("yaml_text", "match"),
    [
        pytest.param(
            _catalog_yaml(include_tool01=False),
            "se requieren exactamente 13 herramientas",
            id="missing_tool_count_not_13",
        ),
        pytest.param(
            _catalog_yaml(level='"REQUIRED"'),
            "requirement_level invalido",
            id="invalid_requirement_level",
        ),
        pytest.param(
            _catalog_yaml(
                roles='["LT", "LT"]',
                extra='    eol_date: "2027-11-11"\n    eol_rfc_deadline: "2027-Q3"\n',
            ),
            "owner_roles con duplicados",
            id="duplicate_owner_roles",
        ),
        pytest.param(
            _catalog_yaml(neg='"   "'), "campo obligatorio vacio", id="blank_required_field"
        ),
        pytest.param(_catalog_yaml(), "TOOL-01 debe tener eol_date", id="missing_pg15_eol_date"),
    ],
)
def test_tools_catalog_rejects_invalid_entries(tmp_path: Path, yaml_text: str, match: str) -> None:
    root = _base_repo(tmp_path)
    path = root / "docs" / "certification" / "tools-catalog.yaml"
    _write(path, yaml_text)
    with pytest.raises(BaselineValidationError, match=match):
        verify_tools_catalog(path)


@pytest.mark.parametrize(
    "folder", ["sigma-system-specs-holdout", "sigma-system-specs-evidence-runs"]
)
def test_repository_isolation_rejects_external_store_directory(tmp_path: Path, folder: str) -> None:
    root = _base_repo(tmp_path)
    (root / folder).mkdir()
    with pytest.raises(BaselineValidationError, match="aislamiento roto"):
        verify_repo_isolation_and_structure(root)


def test_strict_yaml_loader_rejects_duplicate_keys(tmp_path: Path) -> None:
    path = tmp_path / "duplicate-keys.yaml"
    path.write_text('schema_version: "1.0"\nschema_version: "2.0"\n', encoding="utf-8")
    with pytest.raises(BaselineValidationError, match="YAML invalido"):
        load_yaml_strict(path)


def _imports_pyyaml(source: str) -> bool:
    tree = ast.parse(source)
    for node in ast.walk(tree):
        if isinstance(node, ast.Import) and any(
            alias.name == "yaml" or alias.name.startswith("yaml.") for alias in node.names
        ):
            return True
        if (
            isinstance(node, ast.ImportFrom)
            and node.module
            and (node.module == "yaml" or node.module.startswith("yaml."))
        ):
            return True
    return False


def test_validators_and_core_dependencies_never_use_pyyaml() -> None:
    pyproject = tomllib.loads((REPO_ROOT / "pyproject.toml").read_text(encoding="utf-8"))
    core_deps = [dep.lower() for dep in pyproject["project"]["dependencies"]]
    assert not any(dep.startswith("pyyaml") for dep in core_deps)
    validator_files = sorted((REPO_ROOT / "verification" / "validators").glob("*.py"))
    assert validator_files
    offenders = [
        path.name for path in validator_files if _imports_pyyaml(path.read_text(encoding="utf-8"))
    ]
    assert offenders == []


@pytest.mark.parametrize(
    "snippet",
    [
        pytest.param("import yaml\n", id="direct_import_yaml"),
        pytest.param("from yaml import safe_load\n", id="from_yaml_import"),
        pytest.param("import yaml.loader\n", id="submodule_import_yaml"),
    ],
)
def test_pyyaml_import_guard_detects_forbidden_imports(snippet: str) -> None:
    assert _imports_pyyaml(snippet) is True


def test_real_codeowners_covers_sigma_governance_paths() -> None:
    mapping = verify_codeowners(REPO_ROOT)
    assert "/canonical/openapi.yaml" in mapping
    assert "/canonical/migrations/" in mapping


@pytest.mark.parametrize(
    ("content", "match"),
    [
        pytest.param(None, "falta .github/CODEOWNERS", id="missing_codeowners_file"),
        pytest.param(
            "/docs/governance.md @jose-miserol\n", "faltan rutas SIGMA", id="missing_paths"
        ),
        pytest.param("/docs/governance.md\n", "sin propietario", id="missing_owner"),
        pytest.param(
            "/docs/governance.md jose-miserol\n",
            "propietario CODEOWNERS invalido",
            id="invalid_owner_handle",
        ),
    ],
)
def test_codeowners_rejects_invalid_configurations(
    tmp_path: Path, content: str | None, match: str
) -> None:
    if content is not None:
        _write(tmp_path / ".github" / "CODEOWNERS", content)
    with pytest.raises(BaselineValidationError, match=match):
        verify_codeowners(tmp_path)


def test_codeowners_distinct_domain_owners_guard(tmp_path: Path) -> None:
    with pytest.raises(BaselineValidationError, match="propietarios disjuntos entre LT y DBA"):
        verify_codeowners(REPO_ROOT, require_distinct_domain_owners=True)
    org_codeowners = "\n".join(
        [
            "/openspec/ @org/sigma-lt",
            "/docs/governance.md @org/sigma-lt",
            "/docs/normativa/ @org/sigma-an",
            "/docs/certification/ @org/sigma-ri",
            "/canonical/ @org/sigma-lt",
            "/canonical/openapi.yaml @org/sigma-lt",
            "/canonical/fsm.yaml @org/sigma-lt",
            "/canonical/migrations/ @org/sigma-dba",
            "/canonical/schema.dbml @org/sigma-dba",
            "/verification/ @org/sigma-qa",
            "/audit/ @org/sigma-qa",
        ]
    )
    _write(tmp_path / ".github" / "CODEOWNERS", org_codeowners + "\n")
    mapping = verify_codeowners(tmp_path, require_distinct_domain_owners=True)
    assert mapping["/canonical/openapi.yaml"] == ["@org/sigma-lt"]
    assert mapping["/canonical/migrations/"] == ["@org/sigma-dba"]
