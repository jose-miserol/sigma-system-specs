"""Pruebas unitarias del evaluador de benchmark 4.2 (Wilson 95 %, FN conjuntos y muestreo OK)."""

from __future__ import annotations

import pytest

from audit.orchestrator.benchmark import (
    HoldoutCase,
    check_benchmark_gates,
    evaluate_joint_fn,
    evaluate_run,
    recalibrate_r_hk,
    select_stratified_ok_sample,
    wilson_ci_95,
)

FAMILIES = (
    "NORMATIVE_OMISSION",
    "NORMATIVE_HALLUCINATION",
    "NORMATIVE_ANTINOMY",
    "IMPLEMENTABILITY_GAP",
    "SECURITY_OR_SOD_VIOLATION",
    "EFSM_OR_TRACEABILITY_DEFECT",
)


def _synthetic_holdout_60() -> list[HoldoutCase]:
    cases: list[HoldoutCase] = []
    idx = 1
    for fam in FAMILIES:
        for _ in range(5):
            cases.append(HoldoutCase(case_id=f"GLD-{idx:03d}", family=fam, has_defect=True))
            idx += 1
    for neg in range(1, 31):
        cases.append(
            HoldoutCase(case_id=f"NEG-{neg:03d}", family="NEGATIVE_CONTROL", has_defect=False)
        )
    return cases


def test_wilson_ci_95_uses_single_run_n_pos_and_passes_benchmark_gates() -> None:
    lo_30, hi_30 = wilson_ci_95(27, 30)
    lo_90, hi_90 = wilson_ci_95(81, 90)
    # Con n=30 el intervalo es más ancho que con K*N_pos=90 (previene inflación artificial)
    assert (hi_30 - lo_30) > (hi_90 - lo_90)

    cases = _synthetic_holdout_60()
    preds_ok = {
        c.case_id: (
            {"matched_gold_ids": [c.case_id]}
            if c.has_defect and c.case_id not in {"GLD-001", "GLD-006"}
            else {"matched_gold_ids": []}
        )
        for c in cases
    }
    runs = [evaluate_run(k, cases, preds_ok) for k in (1, 2, 3)]
    assert all(r.n_pos == 30 and r.n_neg == 30 for r in runs)
    assert all(r.recall == pytest.approx(28 / 30) for r in runs)

    all_pos = {c.case_id for c in cases if c.has_defect}
    joint = evaluate_joint_fn(cases, all_pos - {"GLD-001"}, all_pos - {"GLD-001"})
    assert joint["rsk05_triggered"] is False
    assert joint["required_ok_sampling_ratio"] == 0.15

    gate = check_benchmark_gates(runs, joint, exposure_count=1)
    assert gate["passed"] is True
    assert gate["holdout_rotation_required"] is False
    assert recalibrate_r_hk(33, 60) == 0.55


def test_rsk05_triggers_on_two_joint_fn_in_same_family_and_exposure_rotation() -> None:
    cases = _synthetic_holdout_60()
    all_pos = {c.case_id for c in cases if c.has_defect}
    missed_same_fam = {"GLD-001", "GLD-002"}  # 2 en NORMATIVE_OMISSION -> dispara RSK-05
    joint = evaluate_joint_fn(cases, all_pos - missed_same_fam, all_pos - missed_same_fam)
    assert joint["rsk05_triggered"] is True
    assert joint["breached_families"] == ["NORMATIVE_OMISSION"]
    assert joint["required_ok_sampling_ratio"] == 0.30

    preds = {c.case_id: {"matched_gold_ids": [c.case_id] if c.has_defect else []} for c in cases}
    runs = [evaluate_run(k, cases, preds) for k in (1, 2, 3)]
    gate = check_benchmark_gates(runs, joint, exposure_count=4)
    assert gate["passed"] is False
    assert gate["holdout_rotation_required"] is True


def test_stratified_ok_sampling_respects_floor_and_rsk05_escalation() -> None:
    strata = {
        "norm": [f"N-{i:03d}" for i in range(40)],
        "hu": [f"H-{i:02d}" for i in range(10)],
        "db": [f"D-{i:02d}" for i in range(20)],
        "efsm": ["ASC", "CONV", "INSC"],
    }
    sample = select_stratified_ok_sample(strata, base_ratio=0.15, escalated_strata={"norm"})
    assert len(sample["norm"]) == 12  # 30 % de 40 por escalado RSK-05
    assert len(sample["hu"]) == 5  # piso min(5, 10)
    assert len(sample["db"]) == 5  # piso min(5, 20)
    assert len(sample["efsm"]) == 3  # piso min(5, 3)
    # Determinista con la misma semilla
    assert sample == select_stratified_ok_sample(strata, base_ratio=0.15, escalated_strata={"norm"})
