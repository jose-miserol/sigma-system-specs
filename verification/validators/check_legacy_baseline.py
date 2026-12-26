"""Validador determinista de integridad para docs/normativa/baseline/ (tarea 1.1)."""

from __future__ import annotations

import hashlib
import re
import sys
import unicodedata
from pathlib import Path


class LegacyBaselineError(ValueError):
    """Error lanzado cuando falla la integridad de docs/normativa/baseline/."""


_EXPECTED_LEGACY_DIGESTS: tuple[tuple[str, str], ...] = (
    ("f0fd603b2449e83c0c44d1423c86696847cc2da3ce973f2dd933d38cd1b06eb5", "sigma-datamodel.dbml"),
    ("944b8c73b39eef2f79f4194a6fc401bb6475f2c0a7744392321d3d43bdafec82", "sigma-epicas.md"),
    (
        "91c34be817018c4e30a04068604cc4fe2d95cfec021e932e12a0e65711c894d7",
        "sigma-roles-y-permisos.md",
    ),
    ("fe8e219260e461b0fcbe6afdc3b4df11786d29e7c8929ce613c104493d36f675", "sigma-ux-api.md"),
)
EXPECTED_LEGACY_SHA256: dict[str, str] = {name: digest for digest, name in _EXPECTED_LEGACY_DIGESTS}
EXPECTED_BASELINE_FILES: tuple[str, ...] = (
    "REGULARIZATION.md",
    "sigma-datamodel.dbml",
    "sigma-epicas.md",
    "sigma-roles-y-permisos.md",
    "sigma-ux-api.md",
)
_MANIFEST_NAME = "SHA256SUMS.txt"
_MANIFEST_LINE = re.compile(r"^([a-f0-9]{64})  ([^\s/\\][^\r\n]*)$")
_ALIAS_SHA256 = EXPECTED_LEGACY_SHA256["sigma-datamodel.dbml"]


def _parse_baseline_manifest(sums_path: Path) -> dict[str, str]:
    if not sums_path.is_file() or sums_path.is_symlink():
        raise LegacyBaselineError("falta docs/normativa/baseline/SHA256SUMS.txt")
    raw = sums_path.read_bytes()
    if raw.startswith(b"\xef\xbb\xbf"):
        raise LegacyBaselineError("SHA256SUMS.txt no debe contener BOM UTF-8")
    if b"\r" in raw:
        raise LegacyBaselineError("SHA256SUMS.txt debe usar finales de linea LF")
    if not raw.endswith(b"\n"):
        raise LegacyBaselineError("SHA256SUMS.txt debe terminar con salto de linea LF")
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise LegacyBaselineError(f"SHA256SUMS.txt no es UTF-8 valido: {exc}") from exc

    declared: dict[str, str] = {}
    ordered_keys: list[str] = []
    for raw_line in text.splitlines():
        match = _MANIFEST_LINE.match(raw_line)
        if not match:
            raise LegacyBaselineError(f"linea invalida en SHA256SUMS.txt: {raw_line!r}")
        digest, rel = match.groups()
        if rel == _MANIFEST_NAME:
            raise LegacyBaselineError("SHA256SUMS.txt no puede referenciarse a si mismo")
        if rel.startswith("/") or "\\" in rel or ".." in Path(rel).parts or "/" in rel:
            raise LegacyBaselineError(f"ruta insegura en SHA256SUMS.txt: {rel!r}")
        if rel in declared:
            raise LegacyBaselineError(f"entrada duplicada en SHA256SUMS.txt: {rel!r}")
        declared[rel] = digest
        ordered_keys.append(rel)

    if ordered_keys != sorted(ordered_keys):
        raise LegacyBaselineError("SHA256SUMS.txt debe estar ordenado lexicograficamente por ruta")
    return declared


def _fold_spanish(text: str) -> str:
    decomposed = unicodedata.normalize("NFKD", text)
    return "".join(ch for ch in decomposed if not unicodedata.combining(ch)).lower()


def _verify_regularization_doc(reg_path: Path) -> None:
    try:
        content = reg_path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise LegacyBaselineError(f"no se puede leer REGULARIZATION.md: {exc}") from exc
    folded = _fold_spanish(content)
    compact_digits = re.sub(r"[.\s,]", "", content)
    if (
        "sigma-datamodel.md" not in content
        or "NO_INCLUIDO_DUPLICADO" not in content
        or _ALIAS_SHA256 not in content
        or "266929" not in compact_digits
    ):
        raise LegacyBaselineError("REGULARIZATION.md debe documentar el alias sigma-datamodel.md")
    if "manifest_sha256.json" not in content or "2026-12-23T11:05:00Z" not in content:
        raise LegacyBaselineError("REGULARIZATION.md debe registrar manifiesto y fecha de origen")
    if "sigma-diagramas/" not in content or "PENDING_SOURCE_VERIFICATION" not in content:
        raise LegacyBaselineError("REGULARIZATION.md debe documentar sigma-diagramas/ pendiente")
    if (
        "integridad" not in folded
        or "autenticidad" not in folded
        or "semant" not in folded
        or "certific" not in folded
    ):
        raise LegacyBaselineError("REGULARIZATION.md debe separar integridad de autenticidad")


def verify_legacy_baseline(repo_root: Path) -> list[str]:
    """Valida integridad criptografica y regularizacion de docs/normativa/baseline/."""
    baseline_dir = Path(repo_root) / "docs" / "normativa" / "baseline"
    if not baseline_dir.is_dir() or baseline_dir.is_symlink():
        raise LegacyBaselineError("falta directorio docs/normativa/baseline/")

    declared = _parse_baseline_manifest(baseline_dir / _MANIFEST_NAME)
    expected_set = set(EXPECTED_BASELINE_FILES)
    if set(declared) != expected_set:
        missing = sorted(expected_set - set(declared))
        extra = sorted(set(declared) - expected_set)
        raise LegacyBaselineError(
            f"conjunto declarado invalido en SHA256SUMS.txt (faltan={missing}, sobran={extra})"
        )

    present_entries = sorted(p.name for p in baseline_dir.iterdir())
    allowed_entries = sorted((*EXPECTED_BASELINE_FILES, _MANIFEST_NAME))
    if present_entries != allowed_entries:
        missing = sorted(set(allowed_entries) - set(present_entries))
        extra = sorted(set(present_entries) - set(allowed_entries))
        raise LegacyBaselineError(
            f"archivos inesperados o ausentes en baseline/ (faltan={missing}, sobran={extra})"
        )

    verified: list[str] = []
    for name in EXPECTED_BASELINE_FILES:
        file_path = baseline_dir / name
        if file_path.is_symlink() or not file_path.is_file():
            raise LegacyBaselineError(f"archivo no regular o symlink en baseline/: {name}")
        actual_digest = hashlib.sha256(file_path.read_bytes()).hexdigest()
        if actual_digest != declared[name]:
            raise LegacyBaselineError(f"hash SHA-256 no coincide con SHA256SUMS.txt: {name}")
        expected_legacy = EXPECTED_LEGACY_SHA256.get(name)
        if expected_legacy is not None and actual_digest != expected_legacy:
            raise LegacyBaselineError(f"hash SHA-256 diverge del insumo aprobado: {name}")
        verified.append(f"docs/normativa/baseline/{name}")

    _verify_regularization_doc(baseline_dir / "REGULARIZATION.md")
    return sorted(verified)


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()
    try:
        checked = verify_legacy_baseline(target)
    except LegacyBaselineError as exc:
        print(f"FALLO: {exc}", file=sys.stderr)
        sys.exit(1)
    print(f"OK: linea base heredada verificada ({len(checked)} archivos)")
    sys.exit(0)
