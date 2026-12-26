"""Validador del manifiesto declarativo documents[] en docs/normativa/rule-catalog.yaml."""

from __future__ import annotations

import datetime as dt
import hashlib
import re
import sys
from pathlib import Path

from ruamel.yaml import YAML


class NormativeCorpusError(ValueError):
    """Error lanzado cuando falla una invariante del corpus normativo."""


def load_yaml_strict(path: Path) -> object:
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise NormativeCorpusError(f"no se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        return yaml.load(text)
    except Exception as exc:
        raise NormativeCorpusError(f"YAML invalido en {path}: {exc}") from exc


_DOC_ID_RE = re.compile(r"^[A-Z0-9]+$")
_DOC_VER_RE = re.compile(r"^[A-Z0-9]+_[0-9]{4}_[A-Za-z0-9.-]+(_rev[0-9]+)?$")
_HEX64_RE = re.compile(r"^[a-f0-9]{64}$")
_ISO_DATE_RE = re.compile(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}$")
_LFS_HEADER = b"version https://git-lfs.github.com/spec/v1"
_VALID_STATUSES = frozenset({"ENACTED", "DRAFT_UNRATIFIED", "SUPERSEDED", "REPEALED"})
_REQ_DOC_FIELDS = (
    "doc_id",
    "doc_version_id",
    "resolution_ref",
    "issuing_body",
    "enactment_date",
    "version_status",
    "supersedes_doc_version_id",
    "title",
    "pdf_path",
    "sha256",
    "physical_pages",
    "scope_phase",
    "expected_primary_units",
    "scanned_pages",
    "active",
)


def _is_non_blank(value: object) -> bool:
    return isinstance(value, str) and bool(value.strip())


def _is_int(value: object) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _validate_iso_date(value: object, ctx: str) -> None:
    if not isinstance(value, str) or not _ISO_DATE_RE.match(value):
        raise NormativeCorpusError(f"{ctx}: enactment_date invalida ({value!r})")
    try:
        dt.date.fromisoformat(value)
    except ValueError as exc:
        raise NormativeCorpusError(f"{ctx}: fecha calendario invalida ({value!r})") from exc


def _check_acyclic_supersedes(docs_by_ver: dict[str, dict[str, object]]) -> None:
    for start_id in docs_by_ver:
        seen: set[str] = set()
        curr: object = start_id
        while isinstance(curr, str):
            if curr in seen:
                raise NormativeCorpusError(f"ciclo en supersedes_doc_version_id: {curr}")
            seen.add(curr)
            nxt = docs_by_ver[curr]["supersedes_doc_version_id"]
            if nxt is not None and nxt not in docs_by_ver:
                raise NormativeCorpusError(f"{curr}: supersedes_doc_version_id inexistente ({nxt})")
            curr = nxt


def validate_documents_manifest(
    catalog: object, repo_root: Path | None = None
) -> dict[str, object]:
    if not isinstance(catalog, dict) or catalog.get("schema_version") != "1.0":
        raise NormativeCorpusError('schema_version debe ser "1.0"')
    if catalog.get("repository") != "sigma-system-specs":
        raise NormativeCorpusError('repository debe ser "sigma-system-specs"')
    active_phase = catalog.get("active_scope_phase")
    if not _is_non_blank(active_phase):
        raise NormativeCorpusError("active_scope_phase obligatorio")
    docs = catalog.get("documents")
    if not isinstance(docs, list) or not docs:
        raise NormativeCorpusError("documents[] debe ser una lista no vacia")

    docs_by_ver: dict[str, dict[str, object]] = {}
    for entry in docs:
        if not isinstance(entry, dict):
            raise NormativeCorpusError("cada entrada de documents[] debe ser un mapeo")
        missing = [f for f in _REQ_DOC_FIELDS if f not in entry]
        if missing:
            raise NormativeCorpusError(f"faltan campos en documents[]: {missing}")
        doc_id, ver_id = entry["doc_id"], entry["doc_version_id"]
        if not isinstance(doc_id, str) or not _DOC_ID_RE.match(doc_id):
            raise NormativeCorpusError(f"doc_id invalido: {doc_id!r}")
        if not isinstance(ver_id, str) or not _DOC_VER_RE.match(ver_id):
            raise NormativeCorpusError(f"doc_version_id invalido: {ver_id!r}")
        if not ver_id.startswith(f"{doc_id}_"):
            raise NormativeCorpusError(f"{ver_id}: prefijo no coincide con doc_id {doc_id}")
        if ver_id in docs_by_ver:
            raise NormativeCorpusError(f"colision de doc_version_id: {ver_id}")

        status = entry["version_status"]
        if status not in _VALID_STATUSES:
            raise NormativeCorpusError(f"{ver_id}: version_status invalido ({status!r})")
        if status == "DRAFT_UNRATIFIED":
            if entry["resolution_ref"] is not None or entry["enactment_date"] is not None:
                raise NormativeCorpusError(
                    f"{ver_id}: DRAFT_UNRATIFIED requiere resolution_ref y enactment_date null"
                )
            if entry["active"] is True:
                raise NormativeCorpusError(f"{ver_id}: DRAFT_UNRATIFIED no puede estar active=true")
        else:
            if not _is_non_blank(entry["resolution_ref"]):
                raise NormativeCorpusError(f"{ver_id}: resolution_ref obligatorio en {status}")
            _validate_iso_date(entry["enactment_date"], ver_id)

        if not _is_non_blank(entry["issuing_body"]) or not _is_non_blank(entry["title"]):
            raise NormativeCorpusError(f"{ver_id}: issuing_body y title obligatorios")
        if not isinstance(entry["active"], bool) or not _is_non_blank(entry["scope_phase"]):
            raise NormativeCorpusError(f"{ver_id}: active y scope_phase invalidos")
        if entry["pdf_path"] != f"docs/normativa/pdfs/{ver_id}.pdf":
            raise NormativeCorpusError(f"{ver_id}: pdf_path no coincide con doc_version_id")
        sha = entry["sha256"]
        if not isinstance(sha, str) or not _HEX64_RE.match(sha):
            raise NormativeCorpusError(f"{ver_id}: sha256 debe ser hex64")

        pages, units, scanned = (
            entry["physical_pages"],
            entry["expected_primary_units"],
            entry["scanned_pages"],
        )
        if not (_is_int(pages) and pages >= 1 and _is_int(units) and units >= 0):
            raise NormativeCorpusError(
                f"{ver_id}: physical_pages o expected_primary_units invalido"
            )
        if not (_is_int(scanned) and 0 <= scanned <= pages):
            raise NormativeCorpusError(f"{ver_id}: scanned_pages fuera de rango [0, {pages}]")
        if repo_root is not None:
            pdf_file = repo_root / str(entry["pdf_path"])
            if not pdf_file.is_file():
                raise NormativeCorpusError(f"{ver_id}: PDF ausente en disco ({entry['pdf_path']})")
            raw = pdf_file.read_bytes()
            if raw.startswith(_LFS_HEADER) or hashlib.sha256(raw).hexdigest() != sha:
                raise NormativeCorpusError(f"{ver_id}: hash SHA-256 o contenido LFS invalido")
        docs_by_ver[ver_id] = entry

    _check_acyclic_supersedes(docs_by_ver)
    active_docs = [
        d for d in docs_by_ver.values() if d["active"] and d["scope_phase"] == active_phase
    ]
    return {
        "docs_by_version": docs_by_ver,
        "active_scope_phase": active_phase,
        "active_denominator": sum(int(d["expected_primary_units"]) for d in active_docs),
        "active_scanned_pages": sum(int(d["scanned_pages"]) for d in active_docs),
    }


def run_corpus_checks(repo_root: Path) -> dict[str, object]:
    catalog = load_yaml_strict(repo_root / "docs" / "normativa" / "rule-catalog.yaml")
    return validate_documents_manifest(catalog, repo_root=repo_root)


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()
    try:
        res = run_corpus_checks(target)
    except NormativeCorpusError as exc:
        print(f"FALLO: {exc}", file=sys.stderr)
        sys.exit(1)
    print(
        f"OK: manifiesto normativo verificado (denominador activo={res['active_denominator']}, "
        f"paginas OCR={res['active_scanned_pages']})"
    )
    sys.exit(0)
