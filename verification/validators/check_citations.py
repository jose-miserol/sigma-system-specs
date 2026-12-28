"""Validador de citas, hashes SHA-256, enlaces sospechosos, SoD y cobertura en traceability.yaml.

Verifica:
1. Estructura de enlaces TRC-* y excepciones EXC-* conforme a traceability-matrix.v1.
2. Integridad SHA-256 de source_artifact y target_artifact (con anti-traversal) y detección
   de enlaces sospechosos: un enlace con hash desactualizado no puede permanecer VERIFIED
   (y puede revertirse automáticamente a UNREVIEWED vía detect_and_revert_suspect_links).
3. Clasificación obligatoria CRITICAL para enlaces que tocan REG-*, DEC-*, seguridad/RLS/SoD
   o Fase 2.
4. Independencia de revisión (author != independent_reviewer en VERIFIED/REJECTED) y SoD
   estricta en excepciones de cobertura (requester != approver, approver != author,
   approver != independent_reviewer).
5. Vínculos REJECTED: excluidos de cobertura y vinculados a un hallazgo P1_HIGH
   (IMPERTINENT_TRACEABILITY) en audit/findings-ledger.yaml.
6. Cobertura proporcional (cuando check_coverage=True): 100 % en CRITICAL sin excepción
   aprobada, muestreo estratificado por módulo >= 20 % en ROUTINE (escalado a 100 % si hay
   >= 1 REJECTED en el módulo) y test_ids no vacío en CERT-BUILD.
7. Igualdad bit a bit de docs/generated/traceability-matrix.{md,csv} frente a generate_docs.py.
"""

from __future__ import annotations

import argparse
import hashlib
import math
import random
import re
import sys
from collections import defaultdict
from datetime import datetime
from pathlib import Path
from typing import Any

from ruamel.yaml import YAML

from verification.validators.generate_docs import GenerateDocsError, verify_generated_docs

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_TRACE_PATH = REPO_ROOT / "canonical" / "traceability.yaml"
DEFAULT_GENERATED_DIR = REPO_ROOT / "docs" / "generated"
DEFAULT_LEDGER_PATH = REPO_ROOT / "audit" / "findings-ledger.yaml"

TRC_RE = re.compile(r"^TRC-[0-9]{3,}$")
EXC_RE = re.compile(r"^EXC-[A-Z0-9-]+$")
FND_RE = re.compile(r"^FND-[0-9]{4}-[0-9]{4}$")
SHA256_RE = re.compile(r"^[a-f0-9]{64}$")
CRITICALITIES = frozenset({"CRITICAL", "ROUTINE"})
REVIEW_STATUSES = frozenset({"UNREVIEWED", "VERIFIED", "REJECTED"})
EXCEPTION_TYPES = frozenset({"INTERNAL_NO_CRUD", "AGENT_ONLY", "EXCLUDED_WITH_BASIS"})

SAMPLING_SEED = 20260315
ROUTINE_SAMPLE_RATIO = 0.20

_CRITICAL_REGEX = re.compile(
    r"\b(?:REG-[A-Z0-9_-]+|DEC-[A-Z0-9_-]+|fase[\s_-]*2|phase[\s_-]*2)\b", re.IGNORECASE
)
_CRITICAL_TOKENS = (
    "rbac",
    "rule-catalog",
    "institutional-decisions",
    "sigma_sec",
    "rls",
    "sod",
    "security",
    "seguridad",
    "admin-rsi",
    "0008-mdc",
    "0009-reclutamiento",
)


class CitationsError(ValueError):
    """Error lanzado al detectar una violación en canonical/traceability.yaml."""


def load_yaml_strict(path: Path) -> dict[str, Any]:
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise CitationsError(f"No se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        data = yaml.load(text)
    except Exception as exc:
        raise CitationsError(f"YAML 1.2 inválido en {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise CitationsError(f"{path}: la raíz debe ser un mapeo")
    return data


def _resolve_repo_path(repo_root: Path, rel_path: str, label: str) -> Path:
    if not isinstance(rel_path, str) or not rel_path.strip():
        raise CitationsError(f"{label}: ruta vacía o inválida")
    candidate = Path(rel_path)
    if candidate.is_absolute() or ".." in candidate.parts:
        raise CitationsError(f"{label}: ruta fuera del repositorio prohibida ({rel_path!r})")
    root_resolved = repo_root.resolve()
    full = (root_resolved / candidate).resolve()
    try:
        full.relative_to(root_resolved)
    except ValueError as exc:
        raise CitationsError(
            f"{label}: ruta escapa de la raíz del repositorio ({rel_path!r})"
        ) from exc
    return full


def _sha256_file(path: Path) -> str:
    try:
        return hashlib.sha256(path.read_bytes()).hexdigest()
    except OSError as exc:
        raise CitationsError(f"No se puede leer {path} para calcular SHA-256: {exc}") from exc


def _requires_critical(source: str, target: str) -> bool:
    combined = f"{source} {target}"
    low = combined.lower()
    return any(tok in low for tok in _CRITICAL_TOKENS) or bool(_CRITICAL_REGEX.search(combined))


def _module_of(link: dict[str, Any]) -> str:
    explicit = link.get("module")
    if isinstance(explicit, str) and explicit.strip():
        return explicit.strip()
    return Path(str(link["target_artifact"])).stem


def _validate_links_structure(data: dict[str, Any]) -> list[dict[str, Any]]:
    raw_links = data.get("links")
    if not isinstance(raw_links, list) or not raw_links:
        raise CitationsError("canonical/traceability.yaml debe contener lista no vacía 'links'")
    seen: set[str] = set()
    links: list[dict[str, Any]] = []
    for idx, link in enumerate(raw_links):
        if not isinstance(link, dict):
            raise CitationsError(f"links[{idx}] debe ser un mapeo")
        lid = link.get("link_id")
        if not isinstance(lid, str) or not TRC_RE.match(lid):
            raise CitationsError(f"links[{idx}]: link_id inválido ({lid!r})")
        if lid in seen:
            raise CitationsError(f"link_id duplicado: {lid}")
        seen.add(lid)
        for field in ("source_artifact", "target_artifact", "author", "rationale"):
            val = link.get(field)
            if not isinstance(val, str) or not val.strip():
                raise CitationsError(f"{lid}: campo '{field}' requerido y no vacío")
        for hfield in ("source_hash", "target_hash"):
            hval = link.get(hfield)
            if not isinstance(hval, str) or not SHA256_RE.match(hval):
                raise CitationsError(f"{lid}: '{hfield}' debe ser SHA-256 hexadecimal de 64 chars")
        if link.get("criticality") not in CRITICALITIES:
            raise CitationsError(f"{lid}: criticality inválido ({link.get('criticality')!r})")
        if link.get("semantic_review_status") not in REVIEW_STATUSES:
            raise CitationsError(
                f"{lid}: semantic_review_status inválido ({link.get('semantic_review_status')!r})"
            )
        for req_key in ("independent_reviewer", "rejection_finding_id", "test_ids"):
            if req_key not in link:
                raise CitationsError(f"{lid}: falta clave obligatoria '{req_key}'")
        tids = link["test_ids"]
        if (
            not isinstance(tids, list)
            or not all(isinstance(t, str) and t.strip() for t in tids)
            or len(set(tids)) != len(tids)
        ):
            raise CitationsError(f"{lid}: 'test_ids' debe ser lista de cadenas únicas no vacías")
        if _requires_critical(link["source_artifact"], link["target_artifact"]) and (
            link["criticality"] != "CRITICAL"
        ):
            raise CitationsError(
                f"{lid}: enlace hacia REG/DEC/seguridad/Fase 2 debe tener criticality=CRITICAL"
            )
        links.append(link)
    return links


def find_suspect_links(links: list[dict[str, Any]], repo_root: Path) -> list[str]:
    """Devuelve link_ids cuyos archivos origen o destino cambiaron respecto al hash registrado."""
    suspects: list[str] = []
    for link in links:
        lid = link["link_id"]
        src_path = _resolve_repo_path(repo_root, link["source_artifact"], f"{lid}.source_artifact")
        tgt_path = _resolve_repo_path(repo_root, link["target_artifact"], f"{lid}.target_artifact")
        src_hash = _sha256_file(src_path)
        tgt_hash = _sha256_file(tgt_path)
        if src_hash != link["source_hash"] or tgt_hash != link["target_hash"]:
            suspects.append(lid)
    return suspects


def detect_and_revert_suspect_links(data: dict[str, Any], repo_root: Path = REPO_ROOT) -> list[str]:
    """Revierte en memoria a UNREVIEWED cualquier enlace sospechoso y devuelve sus link_ids."""
    links = _validate_links_structure(data)
    suspect_set = set(find_suspect_links(links, repo_root))
    for link in links:
        if link["link_id"] in suspect_set and link["semantic_review_status"] != "UNREVIEWED":
            link["semantic_review_status"] = "UNREVIEWED"
            link["independent_reviewer"] = None
            link["rejection_finding_id"] = None
    return sorted(suspect_set)


def _validate_review_independence(links: list[dict[str, Any]]) -> None:
    for link in links:
        lid = link["link_id"]
        status = link["semantic_review_status"]
        reviewer = link.get("independent_reviewer")
        if status == "UNREVIEWED":
            if reviewer is not None:
                raise CitationsError(f"{lid}: UNREVIEWED requiere independent_reviewer=null")
            continue
        if not isinstance(reviewer, str) or not reviewer.strip():
            raise CitationsError(f"{lid}: {status} requiere independent_reviewer no vacío")
        if reviewer == link["author"]:
            raise CitationsError(
                f"{lid}: viola independencia de revisión (author == independent_reviewer)"
            )


def _validate_exceptions(data: dict[str, Any], links: list[dict[str, Any]]) -> set[str]:
    raw_exc = data.get("coverage_exceptions")
    if raw_exc is None:
        return set()
    if not isinstance(raw_exc, list):
        raise CitationsError("'coverage_exceptions' debe ser una lista")
    by_target: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for link in links:
        by_target[link["target_artifact"]].append(link)

    seen_ids: set[str] = set()
    exempt_targets: set[str] = set()
    for idx, exc in enumerate(raw_exc):
        if not isinstance(exc, dict):
            raise CitationsError(f"coverage_exceptions[{idx}] debe ser un mapeo")
        eid = exc.get("exception_id")
        if not isinstance(eid, str) or not EXC_RE.match(eid):
            raise CitationsError(f"coverage_exceptions[{idx}]: exception_id inválido ({eid!r})")
        if eid in seen_ids:
            raise CitationsError(f"exception_id duplicado: {eid}")
        seen_ids.add(eid)
        etype = exc.get("exception_type")
        if etype not in EXCEPTION_TYPES:
            raise CitationsError(f"{eid}: exception_type inválido ({etype!r})")
        for field in ("target_artifact", "justification", "requester", "approver", "approved_at"):
            val = exc.get(field)
            if not isinstance(val, str) or not val.strip():
                raise CitationsError(f"{eid}: campo '{field}' requerido y no vacío")
        try:
            datetime.fromisoformat(exc["approved_at"].replace("Z", "+00:00"))
        except ValueError as err:
            raise CitationsError(f"{eid}: 'approved_at' no es date-time ISO válido") from err
        req, app = exc["requester"], exc["approver"]
        if req == app:
            raise CitationsError(f"{eid}: excepción viola SoD (requester == approver == {req})")
        for link in by_target.get(exc["target_artifact"], ()):
            if app == link["author"]:
                raise CitationsError(
                    f"{eid}: excepción viola SoD (approver == author en {link['link_id']})"
                )
            if link.get("independent_reviewer") and app == link["independent_reviewer"]:
                raise CitationsError(
                    f"{eid}: excepción viola SoD (approver == independent_reviewer)"
                )
        exempt_targets.add(exc["target_artifact"])
    return exempt_targets


def _validate_rejected_links(links: list[dict[str, Any]], ledger_path: Path | None) -> None:
    rejected = [link for link in links if link["semantic_review_status"] == "REJECTED"]
    if not rejected:
        return
    if ledger_path is None or not ledger_path.exists():
        raise CitationsError(
            "Existen vínculos REJECTED pero no se encontró audit/findings-ledger.yaml"
        )
    ledger_data = load_yaml_strict(ledger_path)
    findings = ledger_data.get("findings")
    if not isinstance(findings, list):
        raise CitationsError(f"{ledger_path}: 'findings' debe ser una lista")
    by_id = {f.get("finding_id") or f.get("id"): f for f in findings if isinstance(f, dict)}
    for link in rejected:
        lid = link["link_id"]
        fid = link.get("rejection_finding_id")
        if not isinstance(fid, str) or not FND_RE.match(fid):
            raise CitationsError(
                f"{lid}: REJECTED requiere rejection_finding_id válido (FND-YYYY-NNNN)"
            )
        finding = by_id.get(fid)
        if finding is None:
            raise CitationsError(f"{lid}: hallazgo {fid} no existe en {ledger_path}")
        if finding.get("severity") != "P1_HIGH":
            raise CitationsError(f"{lid}: hallazgo {fid} debe ser P1_HIGH")
        tag = finding.get("finding_type") or finding.get("type") or finding.get("category")
        desc = str(finding.get("defect_description") or "")
        if tag != "IMPERTINENT_TRACEABILITY" and "IMPERTINENT_TRACEABILITY" not in desc:
            raise CitationsError(
                f"{lid}: hallazgo {fid} no es IMPERTINENT_TRACEABILITY (actual={tag!r})"
            )


def _validate_coverage(
    links: list[dict[str, Any]], exempt_targets: set[str], cert_stage: str
) -> None:
    for link in links:
        if link["semantic_review_status"] == "REJECTED":
            continue
        if (
            link["criticality"] == "CRITICAL"
            and link["target_artifact"] not in exempt_targets
            and link["semantic_review_status"] != "VERIFIED"
        ):
            raise CitationsError(
                f"{link['link_id']}: enlace CRITICAL no está VERIFIED ni cubierto por excepción"
            )

    routine_by_mod: dict[str, list[dict[str, Any]]] = defaultdict(list)
    rejected_mods = {
        _module_of(link) for link in links if link["semantic_review_status"] == "REJECTED"
    }
    for link in links:
        if link["criticality"] == "ROUTINE" and link["semantic_review_status"] != "REJECTED":
            routine_by_mod[_module_of(link)].append(link)

    for mod, mod_links in sorted(routine_by_mod.items()):
        ordered = sorted(mod_links, key=lambda item: item["link_id"])
        n = len(ordered)
        required = n if mod in rejected_mods else max(1, math.ceil(ROUTINE_SAMPLE_RATIO * n))
        sample = random.Random(SAMPLING_SEED).sample(ordered, required)
        for link in sample:
            if link["semantic_review_status"] != "VERIFIED":
                raise CitationsError(
                    f"{link['link_id']}: enlace ROUTINE del módulo '{mod}' no está VERIFIED"
                )

    if cert_stage == "CERT-BUILD":
        for link in links:
            if link["semantic_review_status"] == "VERIFIED":
                tids = link.get("test_ids")
                if not isinstance(tids, list) or not tids:
                    raise CitationsError(
                        f"{link['link_id']}: CERT-BUILD exige test_ids no vacío en enlaces VERIFIED"
                    )


def run_checks(
    trace_path: Path = DEFAULT_TRACE_PATH,
    repo_root: Path = REPO_ROOT,
    generated_dir: Path = DEFAULT_GENERATED_DIR,
    check_generated: bool = True,
    check_coverage: bool = False,
    fail_on_suspect: bool = True,
    cert_stage: str = "CERT-SPEC",
    ledger_path: Path | None = DEFAULT_LEDGER_PATH,
) -> dict[str, Any]:
    data = load_yaml_strict(trace_path)
    links = _validate_links_structure(data)
    suspects = find_suspect_links(links, repo_root)
    suspect_set = set(suspects)
    for link in links:
        if link["link_id"] in suspect_set and link["semantic_review_status"] != "UNREVIEWED":
            raise CitationsError(
                f"{link['link_id']}: enlace sospechoso (hash desactualizado) no puede permanecer "
                f"en '{link['semantic_review_status']}'; debe revertirse a UNREVIEWED"
            )
    if fail_on_suspect and suspects:
        raise CitationsError(f"Enlaces sospechosos por cambio de hash SHA-256: {suspects}")
    _validate_review_independence(links)
    exempt_targets = _validate_exceptions(data, links)
    _validate_rejected_links(links, ledger_path)
    if check_coverage:
        _validate_coverage(links, exempt_targets, cert_stage)
    if check_generated:
        try:
            verify_generated_docs(trace_path=trace_path, generated_dir=generated_dir)
        except GenerateDocsError as exc:
            raise CitationsError(str(exc)) from exc
    return {"links": len(links), "suspects": suspects, "exempt_targets": len(exempt_targets)}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Valida canonical/traceability.yaml y docs/generated/."
    )
    parser.add_argument(
        "--require-coverage", action="store_true", help="Exige cobertura CERT-SPEC/BUILD."
    )
    parser.add_argument("--cert-stage", choices=("CERT-SPEC", "CERT-BUILD"), default="CERT-SPEC")
    args = parser.parse_args(argv)
    try:
        res = run_checks(check_coverage=args.require_coverage, cert_stage=args.cert_stage)
    except CitationsError as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1
    print(f"[OK] canonical/traceability.yaml y docs/generated/ verificados: {res}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
