from __future__ import annotations

import hashlib
from pathlib import Path

import pytest

from verification.validators.check_governance_and_baseline import (
    BaselineValidationError,
    load_yaml_strict,
    verify_normativa_integrity,
    verify_repo_isolation_and_structure,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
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
    assert verify_normativa_integrity(root)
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
