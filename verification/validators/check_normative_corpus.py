"""Validador del manifiesto declarativo documents[] en docs/normativa/rule-catalog.yaml."""

from __future__ import annotations

import datetime as dt
import hashlib
import json
import re
import sys
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker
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
_RULE_ID_RE = re.compile(r"^REG-([A-Z0-9]+)-[A-Z0-9-]+$")
_HEX64_RE = re.compile(r"^[a-f0-9]{64}$")
_ISO_DATE_RE = re.compile(r"^[0-9]{4}-[0-9]{2}-[0-9]{2}$")
_LFS_HEADER = b"version https://git-lfs.github.com/spec/v1"
_PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
_VALID_STATUSES = frozenset({"ENACTED", "DRAFT_UNRATIFIED", "SUPERSEDED", "REPEALED"})
_OCR_REVIEW_STATUSES = frozenset({"OCR_DRAFT_PENDING_VISUAL_REVIEW", "VISUALLY_VERIFIED"})
_DEC_ID_RE = re.compile(r"^DEC-[0-9]{2,4}$")
_EXCLUSION_SCOPES = frozenset(
    {
        "EXCLUDED_S0_SCOPE",
        "PARTIALLY_EXCLUDED_SENIORITY_ONLY",
        "PHASE_2_DEFERRED",
        "REPEALED_BY_RESOLUTION",
    }
)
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

DEFAULT_CATALOG_SCHEMA_PATH = (
    Path(__file__).resolve().parents[2] / "audit" / "schemas" / "reg-rule-catalog.v1.schema.json"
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


def validate_catalog_schema(
    catalog: object, schema_path: Path = DEFAULT_CATALOG_SCHEMA_PATH
) -> None:
    try:
        schema = json.loads(schema_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        raise NormativeCorpusError(f"esquema invalido o ilegible {schema_path}: {exc}") from exc
    checker = FormatChecker()
    if "date-time" not in checker.checkers or "date" not in checker.checkers:
        raise NormativeCorpusError("FormatChecker carece de validadores date/date-time")
    validator = Draft202012Validator(schema, format_checker=checker)
    errores = sorted(validator.iter_errors(catalog), key=lambda e: list(e.path))
    if errores:
        detalle = "; ".join(
            f"{'/'.join(str(p) for p in e.path) or '(raiz)'}: {e.message}" for e in errores[:8]
        )
        raise NormativeCorpusError(f"catalogo invalido frente a {schema_path}: {detalle}")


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


def validate_rules_and_sequences(
    catalog: dict[str, object],
    docs_by_ver: dict[str, dict[str, object]],
    known_decision_ids: set[str] | None = None,
    require_complete_coverage: bool = False,
) -> int:
    rules = catalog.get("rules", [])
    if not isinstance(rules, list):
        raise NormativeCorpusError("rules debe ser una lista")
    seen_ids: set[str] = set()
    seqs_by_ver: dict[str, list[int]] = {}
    for rule in rules:
        if not isinstance(rule, dict):
            raise NormativeCorpusError("cada regla REG-* debe ser un mapeo")
        rid = rule.get("rule_id")
        match = _RULE_ID_RE.match(rid) if isinstance(rid, str) else None
        if not match or rid in seen_ids:
            raise NormativeCorpusError(f"rule_id invalido o duplicado: {rid!r}")
        seen_ids.add(rid)
        ver_id = rule.get("doc_version_id")
        if not isinstance(ver_id, str) or ver_id not in docs_by_ver:
            raise NormativeCorpusError(f"{rid}: doc_version_id no declarado ({ver_id!r})")
        if match.group(1) != docs_by_ver[ver_id]["doc_id"]:
            raise NormativeCorpusError(f"{rid}: prefijo REG-<DOC> no coincide con {ver_id}")
        seq = rule.get("unit_sequence")
        if not _is_int(seq) or seq < 1:
            raise NormativeCorpusError(f"{rid}: unit_sequence debe ser entero >= 1")
        seqs_by_ver.setdefault(ver_id, []).append(seq)

        origin = rule.get("source_origin")
        if isinstance(origin, dict) and origin.get("official_authenticity_confirmed") is True:
            sha = origin.get("sha256")
            if not (isinstance(sha, str) and _HEX64_RE.match(sha)) or not _is_non_blank(
                origin.get("official_provenance_evidence")
            ):
                raise NormativeCorpusError(f"{rid}: autenticidad oficial exige sha256 y evidencia")
        trans = rule.get("transcription")
        if isinstance(trans, dict) and trans.get("status") == "VISUALLY_VERIFIED":
            t_user, r_user = trans.get("transcriber"), trans.get("visual_reviewer")
            if not (_is_non_blank(t_user) and _is_non_blank(r_user)) or t_user == r_user:
                raise NormativeCorpusError(
                    f"{rid}: autorrevision OCR prohibida (transcriber != reviewer)"
                )
            if trans.get("open_discrepancies") != 0:
                raise NormativeCorpusError(
                    f"{rid}: VISUALLY_VERIFIED exige 0 discrepancias abiertas"
                )
            if "PENDING_PHASE_1_VERIFICATION" in str(trans.get("text", "")):
                raise NormativeCorpusError(
                    f"{rid}: texto con marcador pendiente en VISUALLY_VERIFIED"
                )
        scope, validity = rule.get("scope_classification"), rule.get("validity_analysis")
        if (
            scope is not None
            and isinstance(validity, dict)
            and "validity_status" in validity
            and (scope == "REPEALED_BY_RESOLUTION") != (validity["validity_status"] == "REPEALED")
        ):
            raise NormativeCorpusError(f"{rid}: bicondicional REPEALED roto")

        interp = rule.get("interpretation_and_automation")
        if isinstance(interp, dict):
            ioe = interp.get("is_operational_extension")
            idec = interp.get("institutional_decision_id")
            if ioe is True and not (isinstance(idec, str) and _DEC_ID_RE.match(idec)):
                raise NormativeCorpusError(f"{rid}: extension operativa exige decision DEC-*")
            if ioe is False and idec is not None:
                raise NormativeCorpusError(f"{rid}: sin extension operativa decision debe ser nula")
            if (
                known_decision_ids is not None
                and idec is not None
                and idec not in known_decision_ids
            ):
                raise NormativeCorpusError(f"{rid}: decision institucional desconocida ({idec})")
        origin = rule.get("source_origin")
        if (
            isinstance(origin, dict)
            and _is_int(origin.get("page_start"))
            and _is_int(origin.get("page_end"))
        ):
            doc = docs_by_ver.get(ver_id)
            if isinstance(doc, dict) and _is_int(doc.get("physical_pages")):
                paginas = int(doc["physical_pages"])
                if not (1 <= origin["page_start"] <= origin["page_end"] <= paginas):
                    ps = origin["page_start"]
                    pe = origin["page_end"]
                    raise NormativeCorpusError(f"{rid}: paginas fuera de rango ({ps}-{pe})")
        if scope in _EXCLUSION_SCOPES:
            approvals = rule.get("approvals")
            trans = rule.get("transcription")
            if isinstance(approvals, dict) and isinstance(trans, dict):
                revisor = approvals.get("scope_reviewer")
                transcriptor = trans.get("transcriber")
                if not _is_non_blank(revisor):
                    raise NormativeCorpusError(
                        f"{rid}: exclusion exige scope_reviewer distinto de transcriber"
                    )
                if revisor == transcriptor:
                    raise NormativeCorpusError(
                        f"{rid}: scope_reviewer no debe coincidir con transcriber"
                    )

    for ver_id, seqs in seqs_by_ver.items():
        expected = int(docs_by_ver[ver_id]["expected_primary_units"])
        if expected == 0 and seqs:
            raise NormativeCorpusError(f"{ver_id}: expected_primary_units=0 no admite reglas")
        if len(seqs) != len(set(seqs)) or sorted(seqs) != list(range(1, max(seqs) + 1)):
            raise NormativeCorpusError(f"{ver_id}: huecos o duplicados numericos en unit_sequence")
        if expected > 0 and max(seqs) > expected:
            raise NormativeCorpusError(f"{ver_id}: unit_sequence excede expected_primary_units")

    if require_complete_coverage:
        active_phase = catalog.get("active_scope_phase")
        for ver_id, doc in docs_by_ver.items():
            is_active = doc.get("active") is True and (
                active_phase is None or doc.get("scope_phase") == active_phase
            )
            if not is_active:
                continue
            expected = int(doc.get("expected_primary_units", 0))
            if expected <= 0:
                continue
            seqs = seqs_by_ver.get(ver_id, [])
            if sorted(seqs) != list(range(1, expected + 1)):
                raise NormativeCorpusError(
                    f"{ver_id}: cobertura completa de secuencias requerida (1..{expected})"
                )
    return len(rules)


def _validate_ocr_manifest(ver_id: str, manifest_path: Path) -> None:
    manifest = load_yaml_strict(manifest_path)
    if not isinstance(manifest, dict) or manifest.get("doc_version_id") != ver_id:
        raise NormativeCorpusError(
            f"{ver_id}: ocr-manifest.yaml invalido o doc_version_id distinto"
        )
    if not _is_non_blank(manifest.get("ocr_engine")):
        raise NormativeCorpusError(f"{ver_id}: ocr_engine obligatorio en ocr-manifest.yaml")
    models = manifest.get("models")
    if not isinstance(models, list) or not models:
        raise NormativeCorpusError(f"{ver_id}: models[] obligatorio en ocr-manifest.yaml")
    for model in models:
        if not isinstance(model, dict) or not _is_non_blank(model.get("name")):
            raise NormativeCorpusError(f"{ver_id}: entrada invalida en models[]")
        m_sha = model.get("sha256")
        if not isinstance(m_sha, str) or not _HEX64_RE.match(m_sha):
            raise NormativeCorpusError(f"{ver_id}: sha256 invalido en models[]")
    cer = manifest.get("cer_percent")
    if not isinstance(cer, (int, float)) or isinstance(cer, bool) or cer < 0 or cer > 1.0:
        raise NormativeCorpusError(f"{ver_id}: cer_percent fuera de rango [0, 1.0]")
    review_status = manifest.get("review_status")
    if review_status not in _OCR_REVIEW_STATUSES:
        raise NormativeCorpusError(f"{ver_id}: review_status invalido ({review_status!r})")
    t_user, r_user = manifest.get("transcriber"), manifest.get("visual_reviewer")
    if not _is_non_blank(t_user):
        raise NormativeCorpusError(f"{ver_id}: transcriber obligatorio en ocr-manifest.yaml")
    if review_status == "VISUALLY_VERIFIED":
        if not _is_non_blank(r_user) or t_user == r_user:
            raise NormativeCorpusError(
                f"{ver_id}: autorrevision OCR prohibida en ocr-manifest.yaml"
            )
        if manifest.get("open_discrepancies") != 0:
            raise NormativeCorpusError(f"{ver_id}: discrepancias OCR abiertas en ocr-manifest.yaml")


def validate_rendered_assets(
    docs_by_ver: dict[str, dict[str, object]], active_phase: str, repo_root: Path
) -> dict[str, int]:
    png_total, ocr_total = 0, 0
    for ver_id, doc in docs_by_ver.items():
        if not (doc["active"] and doc["scope_phase"] == active_phase):
            continue
        img_dir = repo_root / "docs" / "normativa" / "images" / ver_id
        for page_num in range(1, int(doc["physical_pages"]) + 1):
            png = img_dir / f"page-{page_num:03d}.png"
            if not png.is_file():
                raise NormativeCorpusError(f"{ver_id}: falta PNG {png.name}")
            header = png.read_bytes()[:40]
            if header.startswith(_LFS_HEADER) or not header.startswith(_PNG_MAGIC):
                raise NormativeCorpusError(f"{ver_id}: PNG invalido o puntero LFS ({png.name})")
            png_total += 1
        scanned = int(doc["scanned_pages"])
        if scanned > 0:
            tr_dir = repo_root / "docs" / "normativa" / "transcripts" / ver_id
            _validate_ocr_manifest(ver_id, tr_dir / "ocr-manifest.yaml")
            for page_num in range(1, scanned + 1):
                txt = tr_dir / f"page-{page_num:03d}.txt"
                if not txt.is_file() or not txt.read_text(encoding="utf-8").strip():
                    raise NormativeCorpusError(f"{ver_id}: falta transcripcion OCR {txt.name}")
                ocr_total += 1
    return {"png_pages": png_total, "ocr_pages": ocr_total}


def _load_known_decision_ids(repo_root: Path) -> set[str]:
    decisions_path = repo_root / "docs" / "normativa" / "institutional-decisions.yaml"
    if not decisions_path.is_file():
        return set()
    decisions_doc = load_yaml_strict(decisions_path)
    if not isinstance(decisions_doc, dict):
        raise NormativeCorpusError("institutional-decisions.yaml invalido")
    decisions = decisions_doc.get("decisions")
    if not isinstance(decisions, list):
        raise NormativeCorpusError("decisions[] debe ser una lista en institutional-decisions.yaml")
    ids: set[str] = set()
    for entry in decisions:
        if isinstance(entry, dict) and isinstance(entry.get("decision_id"), str):
            ids.add(entry["decision_id"])
    return ids


def run_corpus_checks(
    repo_root: Path,
    require_rendered_assets: bool = False,
    require_complete_coverage: bool = False,
) -> dict[str, object]:
    catalog = load_yaml_strict(repo_root / "docs" / "normativa" / "rule-catalog.yaml")
    validate_catalog_schema(
        catalog, repo_root / "audit" / "schemas" / "reg-rule-catalog.v1.schema.json"
    )
    summary = validate_documents_manifest(catalog, repo_root=repo_root)
    assert isinstance(catalog, dict)
    docs_by_ver = summary["docs_by_version"]
    assert isinstance(docs_by_ver, dict)
    known_ids = _load_known_decision_ids(repo_root)
    summary["rules_count"] = validate_rules_and_sequences(
        catalog,
        docs_by_ver,
        known_decision_ids=known_ids,
        require_complete_coverage=require_complete_coverage,
    )
    if require_rendered_assets:
        summary["assets"] = validate_rendered_assets(
            docs_by_ver, str(summary["active_scope_phase"]), repo_root
        )
    return summary


if __name__ == "__main__":
    require_assets = "--require-assets" in sys.argv[1:]
    require_complete_coverage = "--require-complete-coverage" in sys.argv[1:]
    flags = {"--require-assets", "--require-complete-coverage"}
    args = [a for a in sys.argv[1:] if a not in flags]
    target = Path(args[0]) if args else Path.cwd()
    try:
        res = run_corpus_checks(
            target,
            require_rendered_assets=require_assets,
            require_complete_coverage=require_complete_coverage,
        )
    except NormativeCorpusError as exc:
        print(f"FALLO: {exc}", file=sys.stderr)
        sys.exit(1)
    print(
        f"OK: corpus normativo verificado (denominador activo={res['active_denominator']}, "
        f"paginas OCR={res['active_scanned_pages']})"
    )
    sys.exit(0)
