"""Evaluador estadístico de benchmark QA-STAGE-2 (GLD-NNN, IC Wilson 95 %, FN conjuntos y OK)."""

from __future__ import annotations

import math
import random
from collections import defaultdict
from dataclasses import dataclass
from typing import Any

WILSON_Z_95 = 1.959963984540054
DEFAULT_OK_SEED = 20260415


@dataclass(frozen=True, slots=True)
class HoldoutCase:
    case_id: str  # GLD-NNN para positivos, NEG-NNN para controles negativos
    family: str
    has_defect: bool


@dataclass(frozen=True, slots=True)
class RunMetrics:
    run_index_k: int
    n_pos: int
    n_neg: int
    tp: int
    fp: int
    fn: int
    fp_neg: int
    e_neg: int
    e_structural: int
    recall: float
    precision: float
    tecn: float
    structural_failure_rate: float
    recall_wilson_95: tuple[float, float]


def wilson_ci_95(successes: int, n: int) -> tuple[float, float]:
    """Calcula IC Wilson 95 % sobre n casos independientes de una sola corrida (nunca K*N_pos)."""
    if n <= 0:
        raise ValueError("n debe ser positivo para calcular IC Wilson 95 %")
    if successes < 0 or successes > n:
        raise ValueError("successes fuera de rango [0, n]")
    z2 = WILSON_Z_95 * WILSON_Z_95
    phat = successes / n
    denom = 1.0 + z2 / n
    center = (phat + z2 / (2.0 * n)) / denom
    half = (WILSON_Z_95 / denom) * math.sqrt((phat * (1.0 - phat) + z2 / (4.0 * n)) / n)
    return max(0.0, center - half), min(1.0, center + half)


def evaluate_run(
    run_index_k: int,
    cases: list[HoldoutCase],
    predictions: dict[str, dict[str, Any]],
) -> RunMetrics:
    """Evalúa una corrida individual emparejando 1:1 por GLD-NNN sin AC1 ni kappa."""
    tp = fp = fn = fp_neg = e_neg = e_structural = 0
    n_pos = sum(1 for c in cases if c.has_defect)
    n_neg = len(cases) - n_pos

    for case in cases:
        pred = predictions.get(case.case_id) or {"structural_error": True}
        if pred.get("structural_error"):
            e_structural += 1
            if case.has_defect:
                fn += 1
            else:
                e_neg += 1
            continue
        matched_ids = list(pred.get("matched_gold_ids") or [])
        extra_findings = int(pred.get("extra_findings") or 0)
        if case.has_defect:
            if case.case_id in matched_ids:
                tp += 1
                fp += max(0, len(matched_ids) - 1) + max(0, extra_findings)
            else:
                fn += 1
                fp += len(matched_ids) + max(0, extra_findings)
        else:
            count = len(matched_ids) + max(0, extra_findings)
            if count > 0:
                fp_neg += 1
                fp += count

    recall = tp / n_pos if n_pos else 0.0
    precision = tp / (tp + fp) if (tp + fp) else 0.0
    tecn = (fp_neg + e_neg) / n_neg if n_neg else 0.0
    sfr = e_structural / len(cases) if cases else 0.0
    return RunMetrics(
        run_index_k=run_index_k,
        n_pos=n_pos,
        n_neg=n_neg,
        tp=tp,
        fp=fp,
        fn=fn,
        fp_neg=fp_neg,
        e_neg=e_neg,
        e_structural=e_structural,
        recall=recall,
        precision=precision,
        tecn=tecn,
        structural_failure_rate=sfr,
        recall_wilson_95=wilson_ci_95(tp, n_pos),
    )


def evaluate_joint_fn(
    cases: list[HoldoutCase],
    model_a_detected: set[str],
    model_b_detected: set[str],
) -> dict[str, Any]:
    """Calcula tabla 2x2 y falsos negativos conjuntos FN_{A∩B} global y por familia (RSK-05)."""
    positives = [c for c in cases if c.has_defect]
    both_hit = a_only = b_only = both_miss = 0
    joint_fn_by_family: dict[str, int] = defaultdict(int)
    for case in positives:
        a_ok = case.case_id in model_a_detected
        b_ok = case.case_id in model_b_detected
        if a_ok and b_ok:
            both_hit += 1
        elif a_ok and not b_ok:
            a_only += 1
        elif not a_ok and b_ok:
            b_only += 1
        else:
            both_miss += 1
            joint_fn_by_family[case.family] += 1

    n_pos = len(positives)
    global_rate = both_miss / n_pos if n_pos else 0.0
    breached_families = sorted(fam for fam, cnt in joint_fn_by_family.items() if cnt >= 2)
    rsk05_triggered = global_rate > 0.10 or bool(breached_families)
    return {
        "n_pos": n_pos,
        "table_2x2": {
            "both_detected": both_hit,
            "a_only": a_only,
            "b_only": b_only,
            "joint_fn": both_miss,
        },
        "joint_fn_rate": global_rate,
        "joint_fn_by_family": dict(joint_fn_by_family),
        "breached_families": breached_families,
        "rsk05_triggered": rsk05_triggered,
        "required_ok_sampling_ratio": 0.30 if rsk05_triggered else 0.15,
    }


def check_benchmark_gates(
    runs: list[RunMetrics],
    joint_fn_report: dict[str, Any],
    *,
    exposure_count: int = 1,
) -> dict[str, Any]:
    """Evalúa todas las compuertas bloqueantes de la Tarea 4.2."""
    if len(runs) < 3:
        raise ValueError("El benchmark exige K >= 3 corridas independientes")
    mean_recall = sum(r.recall for r in runs) / len(runs)
    min_recall = min(r.recall for r in runs)
    mean_precision = sum(r.precision for r in runs) / len(runs)
    min_precision = min(r.precision for r in runs)
    max_tecn = max(r.tecn for r in runs)
    max_sfr = max(r.structural_failure_rate for r in runs)

    failures: list[str] = []
    if mean_recall < 0.90 or min_recall < 0.85:
        failures.append(f"Recall insuficiente: media={mean_recall:.3f}, min={min_recall:.3f}")
    if mean_precision < 0.80 or min_precision < 0.75:
        failures.append(
            f"Precision insuficiente: media={mean_precision:.3f}, min={min_precision:.3f}"
        )
    if max_tecn > 0.15:
        failures.append(f"TECN excede 15 %: max={max_tecn:.3f}")
    if max_sfr > 0.05:
        failures.append(f"structural_failure_rate excede 5 %: max={max_sfr:.3f}")
    if joint_fn_report["rsk05_triggered"]:
        failures.append(
            f"RSK-05 disparado: FN_conjuntos={joint_fn_report['joint_fn_rate']:.3f}, "
            f"familias={joint_fn_report['breached_families']}"
        )
    rotation_required = exposure_count > 3
    return {
        "passed": len(failures) == 0,
        "failures": failures,
        "mean_recall": mean_recall,
        "min_recall": min_recall,
        "mean_precision": mean_precision,
        "min_precision": min_precision,
        "max_tecn": max_tecn,
        "max_sfr": max_sfr,
        "exposure_count": exposure_count,
        "holdout_rotation_required": rotation_required,
    }


def recalibrate_r_hk(observed_findings: int, total_units: int) -> float:
    """Recalibra empíricamente r_{h,k} tras F4 para presupuestar F5 (valor base 0.55)."""
    if total_units <= 0:
        raise ValueError("total_units debe ser positivo")
    return round(observed_findings / total_units, 4)


def select_stratified_ok_sample(
    ok_units_by_stratum: dict[str, list[str]],
    *,
    base_ratio: float = 0.15,
    escalated_strata: set[str] | None = None,
    seed: int = DEFAULT_OK_SEED,
) -> dict[str, list[str]]:
    """Muestreo humano estratificado de unidades OK por RI (norm, hu, db, efsm)."""
    rng = random.Random(seed)  # nosec B311
    escalated = escalated_strata or set()
    selected: dict[str, list[str]] = {}
    for stratum in sorted(ok_units_by_stratum):
        units = sorted(ok_units_by_stratum[stratum])
        total = len(units)
        if total == 0:
            selected[stratum] = []
            continue
        ratio = 0.30 if stratum in escalated else base_ratio
        floor = min(5, total)
        target = min(total, max(floor, math.ceil(ratio * total)))
        selected[stratum] = sorted(rng.sample(units, target))
    return selected
