"""Pruebas positivas y negativas para verification/validators/check_efsm.py."""

from __future__ import annotations

import copy
from pathlib import Path
from typing import Any

import pytest

from verification.validators.check_efsm import (
    DEFAULT_FSM_PATH,
    EfsmError,
    load_yaml_strict,
    run_checks,
    validate_fsm_data,
)


def _base_fsm() -> dict[str, Any]:
    return copy.deepcopy(load_yaml_strict(DEFAULT_FSM_PATH))


def _transition(
    tid: str,
    machine: str,
    src: str,
    event: str,
    guard: str,
    tgt: str,
    expiry: str | None = None,
) -> dict[str, Any]:
    return {
        "transition_id": tid,
        "machine": machine,
        "source_state": src,
        "event": event,
        "guard_expression": guard,
        "required_permissions": ["ascenso:consignar_trabajo"],
        "db_preconditions": ["ok = true"],
        "target_state": tgt,
        "atomic_effects": [f"set_estado={tgt}"],
        "emitted_events": [f"ev.{tid.lower()}"],
        "expiry_rule": expiry,
        "retry_policy": "IDEMPOTENT_NO_RETRY",
    }


def test_real_canonical_fsm_passes() -> None:
    summary = run_checks(DEFAULT_FSM_PATH)
    assert summary == {"ASC": 6, "CONV": 6, "INSC": 6}


def test_integer_enum_and_mutex_axioms_mece_pass() -> None:
    data = _base_fsm()
    data["machines"]["DEMO"] = {
        "initial_state": "INICIO",
        "initial_values": {"dias": 0, "modalidad": "A"},
        "domains": {
            "dias": {"type": "integer", "min": 0, "max": 60},
            "modalidad": {"type": "enum", "values": ["A", "B"]},
        },
        "mutex_axioms": [["es_valido", "es_invalido"]],
        "state_column": "estado",
        "table": "demo_tramite",
        "terminal_states": ["FIN", "EXPIRADA", "CANCELADA"],
        "transitions": [
            _transition(
                "D-1", "DEMO", "INICIO", "AVANZAR", "dias <= 30 AND modalidad = 'A'", "ESPERA"
            ),
            _transition("D-2", "DEMO", "INICIO", "AVANZAR", "dias > 30 OR modalidad = 'B'", "FIN"),
            _transition("D-3", "DEMO", "ESPERA", "EVAL", "es_valido", "FIN"),
            _transition("D-4", "DEMO", "ESPERA", "EVAL", "es_invalido", "CANCELADA"),
            _transition(
                "D-5", "DEMO", "ESPERA", "EVAL", "NOT es_valido AND NOT es_invalido", "EXPIRADA"
            ),
            _transition("D-6", "DEMO", "ESPERA", "VENCER", "true", "EXPIRADA", "PLAZO_DEMO"),
            _transition("D-7", "DEMO", "ESPERA", "CANCELAR", "true", "CANCELADA"),
        ],
    }
    summary = validate_fsm_data(data)
    assert summary["DEMO"] == 7


def test_rejects_overlapping_guards_even_with_same_target_state() -> None:
    data = _base_fsm()
    asc = data["machines"]["ASC"]
    asc["transitions"][1]["guard_expression"] = "true"
    asc["transitions"][1]["target_state"] = "EN_EVALUACION"
    with pytest.raises(EfsmError, match="solapadas"):
        validate_fsm_data(data)


def test_rejects_incomplete_guard_coverage() -> None:
    data = _base_fsm()
    asc = data["machines"]["ASC"]
    asc["transitions"] = [t for t in asc["transitions"] if t["transition_id"] != "ASC-T02"]
    with pytest.raises(EfsmError, match="cobertura incompleta"):
        validate_fsm_data(data)


def test_rejects_cycle_without_terminal_exit() -> None:
    data = _base_fsm()
    asc = data["machines"]["ASC"]
    asc["waiting_states"] = []
    asc["transitions"].extend(
        [
            _transition("ASC-T90", "ASC", "EN_EVALUACION", "ENTRAR_BUCLE", "true", "TRAMPA_A"),
            _transition("ASC-T91", "ASC", "TRAMPA_A", "CICLAR", "true", "TRAMPA_B"),
            _transition("ASC-T92", "ASC", "TRAMPA_B", "CICLAR", "true", "TRAMPA_A"),
        ]
    )
    with pytest.raises(EfsmError, match="ciclo sin salida"):
        validate_fsm_data(data)


def test_rejects_outgoing_transition_from_terminal_state() -> None:
    data = _base_fsm()
    data["machines"]["ASC"]["transitions"].append(
        _transition("ASC-T99", "ASC", "APROBADA", "REABRIR", "true", "BORRADOR")
    )
    with pytest.raises(EfsmError, match="terminales con transiciones salientes"):
        validate_fsm_data(data)


def test_rejects_unreachable_declared_state() -> None:
    data = _base_fsm()
    data["machines"]["ASC"]["states"] = [
        "BORRADOR",
        "EN_EVALUACION",
        "APROBADA",
        "RECHAZADA",
        "EXPIRADA",
        "CANCELADA",
        "HUERFANO",
    ]
    data["machines"]["ASC"]["waiting_states"] = ["EN_EVALUACION"]
    with pytest.raises(EfsmError, match="inalcanzables"):
        validate_fsm_data(data)


def test_rejects_waiting_state_missing_expiry_or_cancel() -> None:
    data = _base_fsm()
    asc = data["machines"]["ASC"]
    asc["transitions"] = [t for t in asc["transitions"] if t["transition_id"] != "ASC-T05"]
    with pytest.raises(EfsmError, match="salidas explícitas"):
        validate_fsm_data(data)


def test_rejects_var_vs_var_comparison_and_undeclared_variable() -> None:
    data = _base_fsm()
    data["machines"]["ASC"]["transitions"][0]["guard_expression"] = (
        "aprobado = requisitos_completos"
    )
    with pytest.raises(EfsmError, match="no lineal"):
        validate_fsm_data(data)

    data2 = _base_fsm()
    data2["machines"]["ASC"]["transitions"][0]["guard_expression"] = "variable_fantasma = true"
    with pytest.raises(EfsmError, match="no declarada"):
        validate_fsm_data(data2)


def test_rejects_duplicate_yaml_keys_and_missing_tuple_field(tmp_path: Path) -> None:
    bad = tmp_path / "dup.yaml"
    bad.write_text("machines:\n  ASC: {}\n  ASC: {}\n", encoding="utf-8")
    with pytest.raises(EfsmError, match="YAML 1.2"):
        run_checks(bad)

    data = _base_fsm()
    del data["machines"]["ASC"]["transitions"][0]["retry_policy"]
    with pytest.raises(EfsmError, match="retry_policy"):
        validate_fsm_data(data)
