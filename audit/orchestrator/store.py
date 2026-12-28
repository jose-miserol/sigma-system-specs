"""Almacén SQLite WAL con reserva atómica de presupuesto, caché, DLQ y cortacircuitos."""

from __future__ import annotations

import json
import sqlite3
import time
from pathlib import Path
from typing import Any


class BudgetExceededError(RuntimeError):
    """Error lanzado cuando una reserva excedería max_budget_usd."""


class OrchestratorStore:
    """Capa de persistencia transaccional sobre SQLite en modo WAL."""

    def __init__(self, db_path: Path, max_budget_usd: float) -> None:
        if max_budget_usd <= 0:
            raise ValueError("max_budget_usd debe ser positivo")
        self.db_path = db_path
        self.max_budget_usd = float(max_budget_usd)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self._init_schema()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(str(self.db_path), timeout=10.0, isolation_level=None)
        conn.execute("PRAGMA journal_mode=WAL;")
        conn.execute("PRAGMA synchronous=FULL;")
        conn.execute("PRAGMA busy_timeout=5000;")
        return conn

    def _init_schema(self) -> None:
        with self._connect() as conn:
            conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS budget_ledger (
                    job_id TEXT PRIMARY KEY,
                    status TEXT NOT NULL CHECK (status IN ('RESERVED', 'SETTLED', 'RELEASED')),
                    reserved_usd REAL NOT NULL,
                    actual_usd REAL NOT NULL DEFAULT 0.0,
                    updated_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS jcs_cache (
                    cache_key TEXT PRIMARY KEY,
                    corpus_commit_sha TEXT NOT NULL,
                    payload_json TEXT NOT NULL,
                    created_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS dead_letter_queue (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    job_id TEXT NOT NULL,
                    error_type TEXT NOT NULL,
                    error_message TEXT NOT NULL,
                    attempts INTEGER NOT NULL,
                    created_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS call_outcomes (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    is_structural_failure INTEGER NOT NULL CHECK (is_structural_failure IN (0, 1)),
                    created_at REAL NOT NULL
                );
                """
            )

    def journal_mode(self) -> str:
        with self._connect() as conn:
            row = conn.execute("PRAGMA journal_mode;").fetchone()
            return str(row[0]).lower() if row else ""

    def budget_totals(self) -> tuple[float, float]:
        """Devuelve (reserved_active_usd, settled_usd)."""
        with self._connect() as conn:
            row = conn.execute(
                """
                SELECT
                    COALESCE(
                        SUM(CASE WHEN status = 'RESERVED' THEN reserved_usd ELSE 0.0 END), 0.0
                    ),
                    COALESCE(SUM(CASE WHEN status = 'SETTLED' THEN actual_usd ELSE 0.0 END), 0.0)
                FROM budget_ledger
                """
            ).fetchone()
            return float(row[0]), float(row[1])

    def reserve_budget(self, job_id: str, estimated_usd: float) -> bool:
        """Reserva presupuesto atómicamente (idempotente por job_id frente a cortes abruptos).

        Devuelve True si creó/reutilizó reserva activa, False si el job ya estaba SETTLED.
        """
        if estimated_usd < 0:
            raise ValueError("estimated_usd no puede ser negativo")
        with self._connect() as conn:
            conn.execute("BEGIN IMMEDIATE;")
            try:
                existing = conn.execute(
                    "SELECT status FROM budget_ledger WHERE job_id = ?", (job_id,)
                ).fetchone()
                if existing:
                    status = existing[0]
                    if status == "SETTLED":
                        conn.execute("COMMIT;")
                        return False
                    if status == "RESERVED":
                        conn.execute("COMMIT;")
                        return True
                    # Si estaba RELEASED, permitimos nueva reserva verificando saldo disponible.
                row = conn.execute(
                    """
                    SELECT
                        COALESCE(
                            SUM(CASE WHEN status = 'RESERVED' THEN reserved_usd ELSE 0.0 END), 0.0
                        )
                        + COALESCE(
                            SUM(CASE WHEN status = 'SETTLED' THEN actual_usd ELSE 0.0 END), 0.0
                        )
                    FROM budget_ledger
                    """
                ).fetchone()
                committed = float(row[0])
                if committed + estimated_usd > self.max_budget_usd + 1e-12:
                    conn.execute("ROLLBACK;")
                    raise BudgetExceededError(
                        f"Presupuesto insuficiente para {job_id}: "
                        f"comprometido={committed:.6f}, estimado={estimated_usd:.6f}, "
                        f"limite={self.max_budget_usd:.6f}"
                    )
                now = time.time()
                conn.execute(
                    """
                    INSERT INTO budget_ledger (job_id, status, reserved_usd, actual_usd, updated_at)
                    VALUES (?, 'RESERVED', ?, 0.0, ?)
                    ON CONFLICT(job_id) DO UPDATE SET
                        status = 'RESERVED',
                        reserved_usd = excluded.reserved_usd,
                        updated_at = excluded.updated_at
                    """,
                    (job_id, estimated_usd, now),
                )
                conn.execute("COMMIT;")
                return True
            except Exception:
                if conn.in_transaction:
                    conn.execute("ROLLBACK;")
                raise

    def settle_budget(self, job_id: str, actual_usd: float) -> None:
        """Liquida el costo real de forma atómica e idempotente (sin doble cobro)."""
        if actual_usd < 0:
            raise ValueError("actual_usd no puede ser negativo")
        with self._connect() as conn:
            conn.execute("BEGIN IMMEDIATE;")
            try:
                existing = conn.execute(
                    "SELECT status FROM budget_ledger WHERE job_id = ?", (job_id,)
                ).fetchone()
                if not existing or existing[0] == "SETTLED":
                    conn.execute("COMMIT;")
                    return
                conn.execute(
                    """
                    UPDATE budget_ledger
                    SET status = 'SETTLED', actual_usd = ?, updated_at = ?
                    WHERE job_id = ? AND status = 'RESERVED'
                    """,
                    (actual_usd, time.time(), job_id),
                )
                conn.execute("COMMIT;")
            except Exception:
                if conn.in_transaction:
                    conn.execute("ROLLBACK;")
                raise

    def release_reservation(self, job_id: str) -> None:
        """Libera una reserva activa ante fallo no facturable."""
        with self._connect() as conn:
            conn.execute("BEGIN IMMEDIATE;")
            try:
                conn.execute(
                    """
                    UPDATE budget_ledger
                    SET status = 'RELEASED', updated_at = ?
                    WHERE job_id = ? AND status = 'RESERVED'
                    """,
                    (time.time(), job_id),
                )
                conn.execute("COMMIT;")
            except Exception:
                if conn.in_transaction:
                    conn.execute("ROLLBACK;")
                raise

    def get_cache(self, cache_key: str) -> dict[str, Any] | None:
        with self._connect() as conn:
            row = conn.execute(
                "SELECT payload_json FROM jcs_cache WHERE cache_key = ?", (cache_key,)
            ).fetchone()
            return json.loads(row[0]) if row else None

    def put_cache(self, cache_key: str, corpus_commit_sha: str, payload: dict[str, Any]) -> None:
        with self._connect() as conn:
            conn.execute("BEGIN IMMEDIATE;")
            try:
                conn.execute(
                    """
                    INSERT OR REPLACE INTO jcs_cache
                        (cache_key, corpus_commit_sha, payload_json, created_at)
                    VALUES (?, ?, ?, ?)
                    """,
                    (
                        cache_key,
                        corpus_commit_sha,
                        json.dumps(payload, ensure_ascii=False),
                        time.time(),
                    ),
                )
                conn.execute("COMMIT;")
            except Exception:
                if conn.in_transaction:
                    conn.execute("ROLLBACK;")
                raise

    def enqueue_dlq(self, job_id: str, error_type: str, error_message: str, attempts: int) -> None:
        with self._connect() as conn:
            conn.execute("BEGIN IMMEDIATE;")
            try:
                conn.execute(
                    """
                    INSERT INTO dead_letter_queue
                        (job_id, error_type, error_message, attempts, created_at)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                    (job_id, error_type, error_message, attempts, time.time()),
                )
                conn.execute("COMMIT;")
            except Exception:
                if conn.in_transaction:
                    conn.execute("ROLLBACK;")
                raise

    def list_dlq(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT job_id, error_type, error_message, attempts "
                "FROM dead_letter_queue ORDER BY id"
            ).fetchall()
            return [
                {"job_id": r[0], "error_type": r[1], "error_message": r[2], "attempts": r[3]}
                for r in rows
            ]

    def record_outcome(self, structural_failure: bool) -> None:
        with self._connect() as conn:
            conn.execute("BEGIN IMMEDIATE;")
            try:
                conn.execute(
                    "INSERT INTO call_outcomes (is_structural_failure, created_at) VALUES (?, ?)",
                    (1 if structural_failure else 0, time.time()),
                )
                conn.execute("COMMIT;")
            except Exception:
                if conn.in_transaction:
                    conn.execute("ROLLBACK;")
                raise

    def is_circuit_breaker_open(
        self, min_calls: int = 20, window_size: int = 50, max_failure_rate: float = 0.05
    ) -> bool:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT is_structural_failure FROM call_outcomes ORDER BY id DESC LIMIT ?",
                (window_size,),
            ).fetchall()
        if len(rows) < min_calls:
            return False
        failures = sum(int(r[0]) for r in rows)
        return (failures / len(rows)) > max_failure_rate
