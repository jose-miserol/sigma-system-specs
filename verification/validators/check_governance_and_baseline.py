"""Validadores locales de gobernanza, catálogo de herramientas e integridad base."""

from __future__ import annotations

import hashlib
import re
import sys
from pathlib import Path

from ruamel.yaml import YAML


class BaselineValidationError(ValueError):
    """Error lanzado cuando falla una regla de gobernanza o línea base."""


_PDF_REL = re.compile(r"^pdfs/[A-Z]{3}_[0-9]{4}_[A-Za-z0-9._-]+\.pdf$")
_LFS_HEADER = b"version https://git-lfs.github.com/spec/v1"
_HEX64 = re.compile(r"^[a-f0-9]{64}$")
_BASE_DIRS = (
    "docs/normativa/pdfs",
    "docs/certification",
    "docs/generated",
    "canonical",
    "verification",
    "audit",
)
_EXTERNAL_STORES = {"sigma-system-specs-holdout", "holdout", "sigma-system-specs-evidence-runs"}


def load_yaml_strict(path: Path) -> object:
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise BaselineValidationError(f"no se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        return yaml.load(text)
    except Exception as exc:
        raise BaselineValidationError(f"YAML invalido en {path}: {exc}") from exc


def _parse_sha256sums(sums_path: Path) -> dict[str, str]:
    if not sums_path.is_file():
        raise BaselineValidationError("falta docs/normativa/SHA256SUMS.txt")
    declared: dict[str, str] = {}
    for raw in sums_path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(None, 1)
        if len(parts) != 2:
            raise BaselineValidationError(f"linea mal formada en SHA256SUMS.txt: {raw!r}")
        digest, rel = parts
        if not _HEX64.match(digest):
            raise BaselineValidationError(f"SHA256 no hex64 en SHA256SUMS.txt: {rel!r}")
        if rel in declared:
            raise BaselineValidationError(f"entrada duplicada en SHA256SUMS.txt: {rel!r}")
        if not _PDF_REL.match(rel):
            raise BaselineValidationError(f"ruta invalida en SHA256SUMS.txt: {rel!r}")
        declared[rel] = digest
    return declared


def verify_normativa_integrity(repo_root: Path) -> list[str]:
    normativa = repo_root / "docs" / "normativa"
    try:
        attrs = (repo_root / ".gitattributes").read_text(encoding="utf-8")
    except OSError as exc:
        raise BaselineValidationError(f"no se puede leer .gitattributes: {exc}") from exc
    if (
        "filter=lfs" not in attrs
        or "docs/normativa/pdfs/*.pdf" not in attrs
        or "docs/normativa/images/**/*.png" not in attrs
    ):
        raise BaselineValidationError(".gitattributes: falta filter=lfs para PDFs o PNGs")

    declared = _parse_sha256sums(normativa / "SHA256SUMS.txt")
    pdfs_dir = normativa / "pdfs"
    if not pdfs_dir.is_dir():
        raise BaselineValidationError("falta docs/normativa/pdfs/")

    present = {p.name for p in pdfs_dir.glob("*.pdf") if p.is_file()}
    verified: list[str] = []
    for path in sorted(pdfs_dir.glob("*.pdf")):
        if not path.is_file():
            continue
        if ".." in path.name or "\\" in path.name:
            raise BaselineValidationError(f"ruta insegura en pdfs/: {path.name!r}")
        rel_norm = f"pdfs/{path.name}"
        if not _PDF_REL.match(rel_norm):
            raise BaselineValidationError(f"nombre invalido en disco: {rel_norm}")
        if rel_norm not in declared:
            raise BaselineValidationError(f"PDF sin entrada en SHA256SUMS.txt: {rel_norm}")
        data = path.read_bytes()
        if data.startswith(_LFS_HEADER):
            raise BaselineValidationError(f"PDF es puntero LFS: {rel_norm}")
        if hashlib.sha256(data).hexdigest() != declared[rel_norm]:
            raise BaselineValidationError(f"hash SHA-256 no coincide: {rel_norm}")
        verified.append(rel_norm)

    missing = {rel for rel in declared if rel[5:] not in present}
    if missing:
        raise BaselineValidationError(f"PDFs ausentes: {sorted(missing)}")
    if len(verified) != 5:
        raise BaselineValidationError(f"se esperan exactamente 5 PDFs, hay {len(verified)}")
    return sorted(f"docs/normativa/{rel}" for rel in verified)


def verify_repo_isolation_and_structure(repo_root: Path) -> list[str]:
    """Guardia local de estructura y no-inclusión (no sustituye auditoría ACL remota)."""
    for rel in _BASE_DIRS:
        if not (repo_root / rel).is_dir():
            raise BaselineValidationError(f"falta directorio base: {rel}")
    for path in repo_root.rglob("*"):
        if {part.lower() for part in path.parts} & _EXTERNAL_STORES:
            raise BaselineValidationError(f"aislamiento roto: {path.relative_to(repo_root)}")
    return sorted(_BASE_DIRS)


def run_all_checks(repo_root: Path) -> dict[str, object]:
    root = Path(repo_root)
    summary: dict[str, object] = {"repo_root": str(root), "ok": True, "checks": {}}
    checks = (
        ("normativa_integrity", lambda: verify_normativa_integrity(root)),
        ("repo_isolation", lambda: verify_repo_isolation_and_structure(root)),
    )
    results = summary["checks"]
    assert isinstance(results, dict)
    for name, fn in checks:
        try:
            items = fn()
            results[name] = {"ok": True, "count": len(items)}
        except BaselineValidationError as exc:
            summary["ok"] = False
            results[name] = {"ok": False, "error": str(exc)}
    return summary


if __name__ == "__main__":
    target_root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()
    report = run_all_checks(target_root)
    checks_map = report["checks"]
    assert isinstance(checks_map, dict)
    failed = [name for name, item in checks_map.items() if not item["ok"]]
    if failed:
        print(f"FALLO: {', '.join(failed)}", file=sys.stderr)
        sys.exit(1)
    print("OK: verificaciones de gobernanza y linea base aprobadas")
    sys.exit(0)
