"""Validaciones de invariantes cruzados para esquemas v1 de auditoría y bloqueos."""

from __future__ import annotations

import json
from collections.abc import Callable
from pathlib import Path
from typing import Any

from ruamel.yaml import YAML


class SchemaInvariantError(ValueError):
    """Error lanzado al violar un invariante cruzado no expresable en JSON Schema."""


def _fail(msg: str) -> None:
    raise SchemaInvariantError(msg)


def _load_accredited_roles(repo_root: Path) -> dict[str, str]:
    roster_path = repo_root / "audit/accredited-roles.yaml"
    if not roster_path.is_file():
        _fail("falta registro de roles acreditados audit/accredited-roles.yaml")
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    data = yaml.load(roster_path.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or not isinstance(data.get("actors"), dict):
        _fail("audit/accredited-roles.yaml debe declarar actors{}")
    return {
        str(k): str(v)
        for k, v in data["actors"].items()
        if isinstance(k, str) and isinstance(v, str)
    }


def validate_findings_ledger_invariants(
    payload: dict[str, Any], *, role_of: Callable[[str], str]
) -> None:
    """Valida coherencia de evidencia, recusación y roles RI/QA en findings-ledger.v1."""
    for rec in payload.get("findings", []):
        fid = rec.get("finding_id", "<unknown>")
        if rec["evidence"]["evidence_class"] != rec["evidence_class"]:
            _fail(f"{fid}: evidence.evidence_class diverge de evidence_class")
        corr = rec.get("corroboration_reviewer")
        if corr is not None and corr == rec.get("finding_author"):
            _fail(f"{fid}: finding_author no puede ser corroboration_reviewer")
        patch_author = rec.get("patch_author")
        closure_rev = rec.get("closure_reviewer")
        if closure_rev is not None:
            if patch_author is not None and closure_rev == patch_author:
                _fail(f"{fid}: patch_author no puede ser closure_reviewer")
            sev = rec.get("severity")
            expected_role = "RI" if sev in {"P0_CRITICAL", "P1_HIGH"} else "QA"
            if (
                sev in {"P0_CRITICAL", "P1_HIGH", "P2_MEDIUM", "P3_LOW"}
                and role_of(closure_rev) != expected_role
            ):
                _fail(f"{fid}: cierre de {sev} exige rol {expected_role}")
        exc_approver = rec.get("exception_approver")
        if exc_approver is not None and role_of(exc_approver) != "QA":
            _fail(f"{fid}: exception_approver debe estar acreditado como QA")


def validate_refutation_verdict_invariants(
    payload: dict[str, Any], *, served_files: set[str]
) -> None:
    """Verifica paridad 1:1 sin rutas repetidas entre hashes, inspeccionados y trace."""
    hashed_list = [entry["file"] for entry in payload.get("verified_artifact_hashes", [])]
    hashed = set(hashed_list)
    if len(hashed_list) != len(hashed):
        _fail("verified_artifact_hashes contiene rutas duplicadas")
    inspected = set(payload.get("context_audit_manifest", {}).get("inspected_files", []))
    if hashed != inspected or hashed != served_files:
        _fail(
            "paridad 1:1 falló entre verified_artifact_hashes, "
            "context_audit_manifest.inspected_files y tool_trace_ref"
        )


def validate_build_blockers_invariants(
    payload: dict[str, Any], *, known_decision_ids: set[str]
) -> None:
    """Verifica que todo bloqueo DEFERRED_DEC apunte a una decisión DEC-* existente."""
    for blk in payload.get("blockers", []):
        if blk.get("status") == "DEFERRED_DEC":
            dec_id = blk.get("institutional_decision_id")
            if dec_id not in known_decision_ids:
                _fail(f"{blk.get('blocker_id')}: {dec_id!r} no existe en institutional-decisions")


def run_repo_schema_invariants(repo_root: Path) -> None:
    """Ejecuta los invariantes cruzados sobre artefactos presentes en el repositorio."""
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    dec_path = repo_root / "docs/normativa/institutional-decisions.yaml"
    known_decs: set[str] = set()
    if dec_path.is_file():
        dec_data = yaml.load(dec_path.read_text(encoding="utf-8"))
        if isinstance(dec_data, dict):
            known_decs = {
                d["decision_id"]
                for d in dec_data.get("decisions", [])
                if isinstance(d, dict) and isinstance(d.get("decision_id"), str)
            }
    blockers_path = repo_root / "verification/integration-e2e/build-blockers.json"
    if blockers_path.is_file():
        validate_build_blockers_invariants(
            json.loads(blockers_path.read_text(encoding="utf-8")), known_decision_ids=known_decs
        )
    ledger_path = repo_root / "audit/findings-ledger.yaml"
    if ledger_path.is_file():
        roles = _load_accredited_roles(repo_root)
        validate_findings_ledger_invariants(
            yaml.load(ledger_path.read_text(encoding="utf-8")),
            role_of=lambda actor: roles.get(actor, "UNKNOWN"),
        )
    ref_dir = repo_root / "audit/refutations"
    if ref_dir.is_dir():
        for ref_file in sorted(ref_dir.glob("*.json")):
            ref_data = json.loads(ref_file.read_text(encoding="utf-8"))
            trace_rel = ref_data.get("run_metadata", {}).get("tool_trace_ref")
            if not isinstance(trace_rel, str) or not (repo_root / trace_rel).is_file():
                _fail(f"{ref_file.name}: tool_trace_ref ausente o inexistente ({trace_rel!r})")
            trace_data = json.loads((repo_root / trace_rel).read_text(encoding="utf-8"))
            served = set(trace_data.get("served_files", []))
            validate_refutation_verdict_invariants(ref_data, served_files=served)
