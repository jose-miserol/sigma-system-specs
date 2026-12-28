"""Caché determinista RFC 8785 JCS (12 componentes), escape <untrusted_data> y filtro anti-PII."""

from __future__ import annotations

import hashlib
import json
import math
import re
import secrets
from dataclasses import dataclass
from typing import Any

# Patrones de PII real (cédulas venezolanas, correos no sintéticos y teléfonos venezolanos).
_CEDULA_RE = re.compile(r"\b[VEJPvejp]-?\d{6,9}\b")
_EMAIL_RE = re.compile(r"\b[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})\b")
_VE_PHONE_RE = re.compile(r"\b(?:\+58|0)(?:412|414|416|424|426|286)[-\s]?\d{3}[-\s]?\d{4}\b")
_SYNTHETIC_DOMAINS = frozenset({"example.com", "example.org", "example.net", "test.invalid"})


class PiiLeakError(ValueError):
    """Error fail-closed (P0_CRITICAL) lanzado cuando el escáner pre-vuelo detecta PII real."""

    severity = "P0_CRITICAL"


@dataclass(frozen=True, slots=True)
class CacheKeyComponents:
    """Los 12 componentes obligatorios para calcular cache_key = SHA256(JCS(...))."""

    agent_role: str
    run_index_k: int
    corpus_commit_sha: str
    orchestrator_git_sha: str
    validator_git_sha: str
    schema_sha256: str
    tool_versions: dict[str, str]
    prompt_sha256: str
    ordered_context_sha256: str
    provider: str
    exact_model_version: str
    effective_params: dict[str, Any]


def _utf16_sort_key(text: str) -> bytes:
    """Orden lexicográfico por unidades de código UTF-16 conforme a RFC 8785 §3.2.3."""
    return text.encode("utf-16-be")


def canonicalize_jcs(value: Any) -> str:
    """Serializa cualquier estructura JSON-compatible conforme a RFC 8785 (JCS)."""
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        if not math.isfinite(value):
            raise ValueError("JCS prohíbe NaN e Infinity")
        if value == 0.0:
            return "0"
        return repr(value)
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False, separators=(",", ":"))
    if isinstance(value, (list, tuple)):
        return "[" + ",".join(canonicalize_jcs(item) for item in value) + "]"
    if isinstance(value, dict):
        items = sorted(value.items(), key=lambda kv: _utf16_sort_key(str(kv[0])))
        parts = [
            f"{json.dumps(str(k), ensure_ascii=False)}:{canonicalize_jcs(v)}" for k, v in items
        ]
        return "{" + ",".join(parts) + "}"
    raise TypeError(f"Tipo no serializable en JCS: {type(value).__name__}")


def _sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def compute_cache_key(comp: CacheKeyComponents) -> str:
    """Calcula SHA256(JCS(payload)) sobre los 12 componentes sin ambigüedad de delimitadores."""
    if not isinstance(comp.run_index_k, int) or isinstance(comp.run_index_k, bool):
        raise ValueError(
            "run_index_k debe ser entero (0 en corridas ordinarias, 1..K en benchmark)"
        )
    if comp.run_index_k < 0:
        raise ValueError("run_index_k no puede ser negativo")
    payload = {
        "agent_role": comp.agent_role,
        "run_index_k": comp.run_index_k,
        "corpus_commit_sha": comp.corpus_commit_sha,
        "orchestrator_git_sha": comp.orchestrator_git_sha,
        "validator_git_sha": comp.validator_git_sha,
        "schema_sha256": comp.schema_sha256,
        "tool_versions_hash": _sha256_text(canonicalize_jcs(comp.tool_versions)),
        "prompt_sha256": comp.prompt_sha256,
        "ordered_context_sha256": comp.ordered_context_sha256,
        "provider": comp.provider,
        "exact_model_version": comp.exact_model_version,
        "effective_params_hash": _sha256_text(canonicalize_jcs(comp.effective_params)),
    }
    return _sha256_text(canonicalize_jcs(payload))


def wrap_untrusted_data(raw_text: str, nonce: str | None = None) -> tuple[str, str, str]:
    """Neutraliza delimitadores embebidos y envuelve datos no confiables con nonce por corrida.

    Devuelve (bloque_envuelto, nonce_usado, untrusted_data_hash_sha256).
    """
    run_nonce = nonce or secrets.token_hex(16)
    escaped = raw_text.replace("<untrusted_data", "&lt;untrusted_data").replace(
        "</untrusted_data", "&lt;/untrusted_data"
    )
    wrapped = (
        f'<untrusted_data nonce="{run_nonce}">\n{escaped}\n</untrusted_data nonce="{run_nonce}">'
    )
    return wrapped, run_nonce, _sha256_text(raw_text)


def scan_for_pii(payload: Any) -> list[str]:
    """Escáner pre-vuelo anti-PII determinista; devuelve categorías detectadas."""
    text = payload if isinstance(payload, str) else canonicalize_jcs(payload)
    findings: list[str] = []
    if _CEDULA_RE.search(text):
        findings.append("VENEZUELAN_ID_CEDULA")
    for match in _EMAIL_RE.finditer(text):
        domain = match.group(1).lower()
        if domain not in _SYNTHETIC_DOMAINS:
            findings.append("NON_SYNTHETIC_EMAIL")
            break
    if _VE_PHONE_RE.search(text):
        findings.append("VENEZUELAN_PHONE_NUMBER")
    return findings


def assert_no_pii(payload: Any) -> None:
    """Falla cerrado (P0_CRITICAL) si el payload contiene patrones de PII real."""
    detected = scan_for_pii(payload)
    if detected:
        raise PiiLeakError(
            f"Bloqueo pre-vuelo anti-PII (P0_CRITICAL): patrones detectados={detected}"
        )
