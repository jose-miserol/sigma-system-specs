from __future__ import annotations

import hashlib
from pathlib import Path

import pytest

from verification.validators.check_legacy_baseline import (
    EXPECTED_BASELINE_FILES,
    EXPECTED_LEGACY_SHA256,
    LegacyBaselineError,
    verify_legacy_baseline,
)

_ALIAS_SHA256 = EXPECTED_LEGACY_SHA256["sigma-datamodel.dbml"]
VALID_REGULARIZATION = (
    "# Regularización de línea base heredada\n\n"
    "- Alias `sigma-datamodel.md`: `NO_INCLUIDO_DUPLICADO` "
    f"(266.929 bytes, SHA-256 `{_ALIAS_SHA256}`).\n"
    "- Origen: `manifest_sha256.json` (`2026-12-23T11:05:00Z`) lista solo `sigma-datamodel.dbml`.\n"
    "- Carpeta `sigma-diagramas/`: `PENDING_SOURCE_VERIFICATION`.\n"
    "- Límite: integridad criptográfica no equivale a autenticidad oficial "
    "ni a certificación semántica.\n"
)


def _sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _build_synthetic_baseline(
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
    *,
    regularization_text: str = VALID_REGULARIZATION,
) -> Path:
    root = tmp_path / "repo"
    baseline = root / "docs" / "normativa" / "baseline"
    baseline.mkdir(parents=True)

    payloads: dict[str, bytes] = {
        "REGULARIZATION.md": regularization_text.encode("utf-8"),
        "sigma-datamodel.dbml": b"Table tramite {\n  id int [pk]\n}\n",
        "sigma-epicas.md": b"# Epicas SIGMA\n",
        "sigma-roles-y-permisos.md": b"# Roles y permisos\n",
        "sigma-ux-api.md": b"# UX y API\n",
    }
    synthetic_expected = {name: _sha256_bytes(payloads[name]) for name in EXPECTED_LEGACY_SHA256}
    monkeypatch.setattr(
        "verification.validators.check_legacy_baseline.EXPECTED_LEGACY_SHA256",
        synthetic_expected,
    )

    lines: list[str] = []
    for name in sorted(EXPECTED_BASELINE_FILES):
        data = payloads[name]
        (baseline / name).write_bytes(data)
        lines.append(f"{_sha256_bytes(data)}  {name}")
    (baseline / "SHA256SUMS.txt").write_bytes(("\n".join(lines) + "\n").encode("utf-8"))
    return root


def test_valid_synthetic_legacy_baseline_passes(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    root = _build_synthetic_baseline(tmp_path, monkeypatch)
    verified = verify_legacy_baseline(root)
    assert len(verified) == 5
    assert verified[0] == "docs/normativa/baseline/REGULARIZATION.md"


def _rewrite_regularization(baseline: Path, sums_path: Path, body: bytes) -> None:
    (baseline / "REGULARIZATION.md").write_bytes(body)
    new_hash = _sha256_bytes(body)
    updated = [
        f"{new_hash}  REGULARIZATION.md" if ln.endswith("  REGULARIZATION.md") else ln
        for ln in sums_path.read_text(encoding="utf-8").splitlines()
    ]
    sums_path.write_bytes(("\n".join(updated) + "\n").encode())


def _mutate_baseline(root: Path, case: str, monkeypatch: pytest.MonkeyPatch) -> None:
    baseline = root / "docs" / "normativa" / "baseline"
    sums_path = baseline / "SHA256SUMS.txt"
    if case == "corrupted_file_byte":
        target = baseline / "sigma-datamodel.dbml"
        data = bytearray(target.read_bytes())
        data[0] ^= 0xFF
        target.write_bytes(bytes(data))
    elif case == "missing_declared_file":
        (baseline / "sigma-ux-api.md").unlink()
    elif case == "unexpected_extra_file":
        (baseline / "borrador.md").write_text("# extra\n", encoding="utf-8")
    elif case == "parent_traversal_path":
        text = sums_path.read_text(encoding="utf-8")
        sums_path.write_bytes((text + f"{'a' * 64}  ../escape.md\n").encode())
    elif case == "absolute_path_in_manifest":
        text = sums_path.read_text(encoding="utf-8")
        sums_path.write_bytes((text + f"{'a' * 64}  /etc/passwd\n").encode())
    elif case == "backslash_path_in_manifest":
        text = sums_path.read_text(encoding="utf-8")
        sums_path.write_bytes((text + f"{'a' * 64}  sub\\evil.md\n").encode())
    elif case == "non_hex64_hash_entry":
        sums_path.write_bytes(b"zzz  sigma-datamodel.dbml\n")
    elif case == "mismatched_approved_legacy_digest":
        target = baseline / "sigma-epicas.md"
        mutated = b"# Epicas alteradas\n"
        target.write_bytes(mutated)
        new_hash = _sha256_bytes(mutated)
        updated = [
            f"{new_hash}  sigma-epicas.md" if ln.endswith("  sigma-epicas.md") else ln
            for ln in sums_path.read_text(encoding="utf-8").splitlines()
        ]
        sums_path.write_bytes(("\n".join(updated) + "\n").encode())
    elif case == "duplicate_manifest_entry":
        text = sums_path.read_text(encoding="utf-8")
        first = text.splitlines()[0]
        sums_path.write_bytes((text + first + "\n").encode())
    elif case == "unsorted_manifest_entries":
        lines = list(reversed(sums_path.read_text(encoding="utf-8").splitlines()))
        sums_path.write_bytes(("\n".join(lines) + "\n").encode())
    elif case == "self_referential_manifest_entry":
        text = sums_path.read_text(encoding="utf-8")
        sums_path.write_bytes((text + f"{'b' * 64}  SHA256SUMS.txt\n").encode())
    elif case == "crlf_manifest_line_endings":
        text = sums_path.read_text(encoding="utf-8").replace("\n", "\r\n")
        sums_path.write_bytes(text.encode())
    elif case == "missing_trailing_lf_in_manifest":
        sums_path.write_bytes(sums_path.read_bytes().rstrip(b"\n"))
    elif case == "utf8_bom_in_manifest":
        sums_path.write_bytes(b"\xef\xbb\xbf" + sums_path.read_bytes())
    elif case == "missing_manifest_file":
        sums_path.unlink()
    elif case == "symlink_in_baseline_directory":
        monkeypatch.setattr(Path, "is_symlink", lambda self: self.name == "sigma-ux-api.md")
    elif case == "regularization_missing_duplicate_alias":
        _rewrite_regularization(
            baseline,
            sums_path,
            b"# Reg\nmanifest_sha256.json 2026-12-23T11:05:00Z\n"
            b"sigma-diagramas/ PENDING_SOURCE_VERIFICATION\n"
            b"integridad autenticidad certificacion semantica\n",
        )
    elif case == "regularization_missing_origin_metadata":
        _rewrite_regularization(
            baseline,
            sums_path,
            f"# Reg\nsigma-datamodel.md NO_INCLUIDO_DUPLICADO 266.929 {_ALIAS_SHA256}\n"
            "sigma-diagramas/ PENDING_SOURCE_VERIFICATION\n"
            "integridad autenticidad certificacion semantica\n".encode(),
        )
    elif case == "regularization_missing_diagrams_status":
        _rewrite_regularization(
            baseline,
            sums_path,
            f"# Reg\nsigma-datamodel.md NO_INCLUIDO_DUPLICADO 266.929 {_ALIAS_SHA256}\n"
            "manifest_sha256.json 2026-12-23T11:05:00Z\n"
            "integridad autenticidad certificacion semantica\n".encode(),
        )
    elif case == "regularization_missing_authenticity_separation":
        _rewrite_regularization(
            baseline,
            sums_path,
            f"# Reg\nsigma-datamodel.md NO_INCLUIDO_DUPLICADO 266.929 {_ALIAS_SHA256}\n"
            "manifest_sha256.json 2026-12-23T11:05:00Z\n"
            "sigma-diagramas/ PENDING_SOURCE_VERIFICATION\n".encode(),
        )


@pytest.mark.parametrize(
    ("case", "match"),
    [
        pytest.param("corrupted_file_byte", "hash SHA-256 no coincide", id="corrupted_file_byte"),
        pytest.param(
            "missing_declared_file", "archivos inesperados o ausentes", id="missing_declared_file"
        ),
        pytest.param(
            "unexpected_extra_file", "archivos inesperados o ausentes", id="unexpected_extra_file"
        ),
        pytest.param("parent_traversal_path", "ruta insegura", id="parent_traversal_path"),
        pytest.param("absolute_path_in_manifest", "linea invalida", id="absolute_path_in_manifest"),
        pytest.param(
            "backslash_path_in_manifest", "ruta insegura", id="backslash_path_in_manifest"
        ),
        pytest.param("non_hex64_hash_entry", "linea invalida", id="non_hex64_hash_entry"),
        pytest.param(
            "mismatched_approved_legacy_digest",
            "diverge del insumo aprobado",
            id="mismatched_approved_legacy_digest",
        ),
        pytest.param(
            "duplicate_manifest_entry", "entrada duplicada", id="duplicate_manifest_entry"
        ),
        pytest.param(
            "unsorted_manifest_entries",
            "ordenado lexicograficamente",
            id="unsorted_manifest_entries",
        ),
        pytest.param(
            "self_referential_manifest_entry",
            "referenciarse a si mismo",
            id="self_referential_manifest_entry",
        ),
        pytest.param(
            "crlf_manifest_line_endings", "finales de linea LF", id="crlf_manifest_line_endings"
        ),
        pytest.param(
            "missing_trailing_lf_in_manifest",
            "salto de linea LF",
            id="missing_trailing_lf_in_manifest",
        ),
        pytest.param("utf8_bom_in_manifest", "BOM UTF-8", id="utf8_bom_in_manifest"),
        pytest.param(
            "missing_manifest_file",
            "falta docs/normativa/baseline/SHA256SUMS.txt",
            id="missing_manifest_file",
        ),
        pytest.param(
            "symlink_in_baseline_directory",
            "archivo no regular o symlink",
            id="symlink_in_baseline_directory",
        ),
        pytest.param(
            "regularization_missing_duplicate_alias",
            "documentar el alias sigma-datamodel.md",
            id="regularization_missing_duplicate_alias",
        ),
        pytest.param(
            "regularization_missing_origin_metadata",
            "manifiesto y fecha de origen",
            id="regularization_missing_origin_metadata",
        ),
        pytest.param(
            "regularization_missing_diagrams_status",
            "documentar sigma-diagramas/ pendiente",
            id="regularization_missing_diagrams_status",
        ),
        pytest.param(
            "regularization_missing_authenticity_separation",
            "separar integridad de autenticidad",
            id="regularization_missing_authenticity_separation",
        ),
    ],
)
def test_legacy_baseline_rejects_invalid_state(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch, case: str, match: str
) -> None:
    root = _build_synthetic_baseline(tmp_path, monkeypatch)
    _mutate_baseline(root, case, monkeypatch)
    with pytest.raises(LegacyBaselineError, match=match):
        verify_legacy_baseline(root)
