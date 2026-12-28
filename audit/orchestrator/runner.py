"""Orquestador asíncrono QA-STAGE-2 con semáforo, reintentos/DLQ, cortacircuitos y Refutador."""

from __future__ import annotations

import asyncio
import hashlib
import random
from collections.abc import Awaitable, Callable
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

from audit.orchestrator.jcs_cache import (
    CacheKeyComponents,
    assert_no_pii,
    compute_cache_key,
    wrap_untrusted_data,
)
from audit.orchestrator.store import OrchestratorStore


class CircuitBreakerOpenError(RuntimeError):
    """Error lanzado cuando el cortacircuitos 20/50 supera el 5 % de fallos estructurales."""


class QuotaExhaustedError(RuntimeError):
    """Error lanzado ante HTTP 429 de saldo o cuota agotada (pausa inmediata sin reintento)."""


class ProviderError(RuntimeError):
    """Error transitorio o estructural del proveedor LLM."""

    def __init__(
        self,
        message: str,
        *,
        status_code: int = 500,
        retry_after: float | None = None,
        structural: bool = False,
        quota_exhausted: bool = False,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.retry_after = retry_after
        self.structural = structural
        self.quota_exhausted = quota_exhausted


@dataclass(frozen=True, slots=True)
class OrchestratorConfig:
    max_concurrency: int = 10
    max_retries: int = 3
    max_tool_turns: int = 10
    cb_min_calls: int = 20
    cb_window_size: int = 50
    cb_max_failure_rate: float = 0.05
    base_backoff_s: float = 0.01


@dataclass(slots=True)
class RefutationResult:
    verdict: str
    executed_queries: list[str] = field(default_factory=list)
    inspected_files: list[str] = field(default_factory=list)
    verified_artifact_hashes: list[dict[str, str]] = field(default_factory=list)
    turns_used: int = 0
    reason: str | None = None


class Stage2Orchestrator:
    """Ejecuta unidades QA-STAGE-2 sobre asyncio + SQLite WAL con garantías fail-closed."""

    def __init__(self, store: OrchestratorStore, config: OrchestratorConfig | None = None) -> None:
        self.store = store
        self.config = config or OrchestratorConfig()
        self._sem = asyncio.Semaphore(self.config.max_concurrency)
        self.paused = False

    async def execute_unit(
        self,
        *,
        job_id: str,
        components: CacheKeyComponents,
        untrusted_payload: str,
        estimated_usd: float,
        provider_fn: Callable[[str, str], Awaitable[tuple[dict[str, Any], float]]],
        sleep_fn: Callable[[float], Awaitable[None]] = asyncio.sleep,
    ) -> dict[str, Any]:
        """Ejecuta una unidad con anti-PII pre-vuelo, caché JCS, reserva atómica y reintentos."""
        if self.paused:
            raise QuotaExhaustedError("Orquestador pausado por cuota agotada (429)")
        if self.store.is_circuit_breaker_open(
            self.config.cb_min_calls, self.config.cb_window_size, self.config.cb_max_failure_rate
        ):
            raise CircuitBreakerOpenError(
                "Cortacircuitos 20/50 abierto: tasa de fallos estructurales > 5 %"
            )

        # 1. Filtro anti-PII fail-closed ANTES de cualquier caché/reserva/llamada externa
        assert_no_pii(untrusted_payload)

        # 2. Caché RFC 8785 JCS de 12 componentes
        cache_key = compute_cache_key(components)
        cached = self.store.get_cache(cache_key)
        if cached is not None:
            return cached

        # 3. Envolver datos no confiables con escape + nonce por corrida
        wrapped, nonce, untrusted_hash = wrap_untrusted_data(untrusted_payload)

        # 4. Reserva atómica de presupuesto (idempotente por job_id)
        self.store.reserve_budget(job_id, estimated_usd)

        attempts = 0
        async with self._sem:
            while True:
                attempts += 1
                try:
                    response, actual_usd = await provider_fn(wrapped, nonce)
                    if not isinstance(response, dict):
                        raise ProviderError("Salida fuera de esquema", structural=True)
                    self.store.settle_budget(job_id, actual_usd)
                    self.store.record_outcome(structural_failure=False)
                    enriched = {
                        **response,
                        "_orchestrator": {
                            "cache_key": cache_key,
                            "nonce": nonce,
                            "untrusted_data_hash": untrusted_hash,
                        },
                    }
                    self.store.put_cache(cache_key, components.corpus_commit_sha, enriched)
                    return enriched
                except ProviderError as exc:
                    if exc.quota_exhausted:
                        self.paused = True
                        self.store.release_reservation(job_id)
                        raise QuotaExhaustedError(str(exc)) from exc
                    if exc.structural:
                        self.store.record_outcome(structural_failure=True)
                    if attempts > self.config.max_retries:
                        self.store.release_reservation(job_id)
                        self.store.enqueue_dlq(job_id, type(exc).__name__, str(exc), attempts)
                        raise
                    delay = (
                        exc.retry_after
                        if exc.retry_after is not None
                        else self.config.base_backoff_s * (2 ** (attempts - 1))
                        + random.uniform(0.0, self.config.base_backoff_s)  # nosec B311
                    )
                    await sleep_fn(delay)

    async def run_refuter_session(
        self,
        *,
        repo_root: Path,
        step_fn: Callable[[int, dict[str, Any] | None], Awaitable[dict[str, Any]]],
    ) -> RefutationResult:
        """Ejecuta sesión de Refutador en solo lectura con tope max_tool_turns y hashes propios."""
        executed_queries: list[str] = []
        inspected_files: list[str] = []
        seen_hashes: dict[str, str] = {}
        last_tool_output: dict[str, Any] | None = None
        root_resolved = repo_root.resolve()

        for turn in range(1, self.config.max_tool_turns + 1):
            action = await step_fn(turn, last_tool_output)
            if action.get("type") == "verdict":
                verdict = str(action.get("verdict", "INCONCLUSIVE"))
                return RefutationResult(
                    verdict=verdict,
                    executed_queries=executed_queries,
                    inspected_files=inspected_files,
                    verified_artifact_hashes=[
                        {"file": k, "sha256": v} for k, v in sorted(seen_hashes.items())
                    ],
                    turns_used=turn,
                )
            if action.get("type") == "read_file":
                rel = str(action.get("path", ""))
                candidate = (root_resolved / rel).resolve()
                candidate.relative_to(root_resolved)
                raw = candidate.read_bytes()
                digest = hashlib.sha256(raw).hexdigest()
                executed_queries.append(f"read_file:{rel}")
                if rel not in seen_hashes:
                    inspected_files.append(rel)
                    seen_hashes[rel] = digest
                last_tool_output = {"path": rel, "content": raw.decode("utf-8", errors="replace")}
            else:
                executed_queries.append(f"unknown:{action.get('type')}")
                last_tool_output = {"error": "unsupported_tool"}

        return RefutationResult(
            verdict="INCONCLUSIVE",
            executed_queries=executed_queries,
            inspected_files=inspected_files,
            verified_artifact_hashes=[
                {"file": k, "sha256": v} for k, v in sorted(seen_hashes.items())
            ],
            turns_used=self.config.max_tool_turns,
            reason="MAX_TOOL_TURNS_EXCEEDED",
        )
