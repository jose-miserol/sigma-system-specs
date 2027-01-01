"""Validador estático EFSM para canonical/fsm.yaml (grafo, terminales y guardas MECE).

Comprueba por cada máquina declarada (ASC, CONV, INSC):
1. Tuplas completas de 12 elementos en cada transición y tipos estrictos.
2. Estados terminales absorbentes (0 transiciones salientes).
3. Salidas de espera o avisos sin cierre para los artículos 70 y 71 del RPA.
4. Alcanzabilidad del 100 % desde initial_state mediante transiciones satisfacibles.
5. Cero estados trampa ni ciclos sin salida dirigida hacia algún estado terminal.
6. Propiedad MECE (exclusión mutua y cobertura completa) en todo par (source_state, event).
"""

from __future__ import annotations

import itertools
import re
import sys
from collections import defaultdict, deque
from pathlib import Path
from typing import Any

from ruamel.yaml import YAML

from verification.validators.efsm_guards import (
    EfsmError,
    build_domains,
    collect_vars,
    eval_guard,
    parse_guard,
)

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_FSM_PATH = REPO_ROOT / "canonical" / "fsm.yaml"
DEFAULT_MIGRATIONS_DIR = REPO_ROOT / "canonical" / "migrations"
REQUIRED_MACHINES = ("ASC", "CONV", "INSC")
EXPIRY_STATES = frozenset({"EXPIRADA", "CANCELADA"})
MAX_DOMAIN_PRODUCT = 4096


def load_sql_enums(migrations_dir: Path) -> dict[str, set[str]]:
    """Extrae los valores de cada tipo ENUM definidos en canonical/migrations/*.sql."""
    enums: dict[str, set[str]] = {}
    if not migrations_dir.is_dir():
        return enums
    create_re = re.compile(
        r'CREATE\s+TYPE\s+"?(?:[a-zA-Z0-9_]+\.)?([a-zA-Z0-9_]+)"?\s+AS\s+ENUM\s*\((.*?)\);',
        re.S | re.I,
    )
    alter_re = re.compile(
        r'ALTER\s+TYPE\s+"?(?:[a-zA-Z0-9_]+\.)?([a-zA-Z0-9_]+)"?\s+ADD\s+VALUE\s+'
        r"(?:IF\s+NOT\s+EXISTS\s+)?'([^']+)'",
        re.I,
    )
    for sql_file in sorted(migrations_dir.glob("*.sql")):
        text = sql_file.read_text(encoding="utf-8")
        for m in create_re.finditer(text):
            enums[m.group(1)] = set(re.findall(r"'([^']+)'", m.group(2)))
        for m in alter_re.finditer(text):
            enums.setdefault(m.group(1), set()).add(m.group(2))
    return enums


TRANSITION_FIELDS: dict[str, tuple[type, ...]] = {
    "transition_id": (str,),
    "machine": (str,),
    "source_state": (str,),
    "event": (str,),
    "guard_expression": (str,),
    "required_permissions": (list,),
    "db_preconditions": (list,),
    "target_state": (str,),
    "atomic_effects": (list,),
    "emitted_events": (list,),
    "expiry_rule": (str, type(None)),
    "retry_policy": (str, type(None)),
}


def load_yaml_strict(path: Path) -> dict[str, Any]:
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        raise EfsmError(f"No se puede leer {path}: {exc}") from exc
    yaml = YAML(typ="safe", pure=True)
    yaml.version = (1, 2)
    yaml.allow_duplicate_keys = False
    try:
        data = yaml.load(text)
    except Exception as exc:
        raise EfsmError(f"YAML 1.2 inválido en {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise EfsmError(f"{path}: la raíz debe ser un mapeo")
    return data


def _validate_expiry_alerts(
    name: str, machine: dict[str, Any], transitions: list[dict[str, Any]]
) -> set[str]:
    """Los plazos posteriores al veredicto no son causas de denegación."""
    alerts = machine.get("expiry_alerts", {})
    articles = {"APROBADA_POR_JURADO": 70, "DEPOSITADA_PUBLICACIONES": 71}
    expected = articles if name == "ASC" else {}
    if not isinstance(alerts, dict) or alerts.keys() != expected.keys():
        raise EfsmError(f"{name}: estados con avisos de vencimiento incorrectos")
    for state, article in expected.items():
        rule = f"PLAZO_RPA_ART_{article}"
        if alerts[state] != {
            "expiry_rule": rule,
            "normative_ref": f"REG-RPA-ART-{article:03}",
            "notify_roles": ["ROLE_VICERRECTOR_ACADEMICO", "ROLE_CONSEJO_UNIVERSITARIO"],
        }:
            raise EfsmError(f"{name}: aviso de vencimiento inválido para {state}")
        outgoing = [t for t in transitions if t["source_state"] == state]
        if not outgoing or any(
            t["expiry_rule"] is not None
            or t["target_state"] in machine["terminal_states"]
            or t["event"] == "CIERRE_EXCEPCIONAL"
            for t in outgoing
        ):
            raise EfsmError(f"{name}: {state} requiere avance ordinario sin cierre por demora")
    return set(alerts)


def _validate_machine_structure(
    name: str, m: dict[str, Any]
) -> tuple[set[str], set[str], list[dict[str, Any]]]:
    for field in (
        "initial_state",
        "initial_values",
        "state_column",
        "table",
        "terminal_states",
        "transitions",
    ):
        if field not in m:
            raise EfsmError(f"{name}: falta campo obligatorio '{field}'")
    initial = m["initial_state"]
    terminals = m["terminal_states"]
    transitions = m["transitions"]
    if not isinstance(initial, str) or not initial.strip():
        raise EfsmError(f"{name}: 'initial_state' debe ser cadena no vacía")
    if (
        not isinstance(terminals, list)
        or not terminals
        or not all(isinstance(s, str) and s.strip() for s in terminals)
    ):
        raise EfsmError(f"{name}: 'terminal_states' debe ser lista no vacía de cadenas")
    if not isinstance(transitions, list) or not transitions:
        raise EfsmError(f"{name}: 'transitions' debe ser lista no vacía")

    terminal_set = set(terminals)
    declared_states = set(m["states"]) if isinstance(m.get("states"), list) else None
    seen_ids: set[str] = set()
    all_states: set[str] = {initial, *terminal_set}
    if declared_states is not None:
        all_states |= declared_states

    for idx, t in enumerate(transitions):
        if not isinstance(t, dict):
            raise EfsmError(f"{name}: transitions[{idx}] debe ser un mapeo")
        for field, types in TRANSITION_FIELDS.items():
            if field not in t or not isinstance(t[field], types):
                raise EfsmError(
                    f"{name}: transición #{idx} campo '{field}' ausente o tipo inválido"
                )
        tid = t["transition_id"]
        if not tid.strip() or tid in seen_ids:
            raise EfsmError(f"{name}: transition_id vacío o duplicado: {tid!r}")
        seen_ids.add(tid)
        perms = t["required_permissions"]
        if t["event"] in {"VENCER_IMPUGNACION", "CERRAR_INSCRIPCIONES", "VENCER_PLAZO_IMPUGNACION"}:
            if t.get("actor_type") != "AGENT" or t.get("agent") != "ORQUESTADOR" or perms:
                raise EfsmError(f"{tid}: ejecución técnica no autorizada")
        elif t.get("actor_type", "HUMAN") != "HUMAN" or t.get("agent"):
            raise EfsmError(f"{tid}: ejecución técnica no autorizada")
        elif not perms or "calendario:configurar_plazos" in perms:
            raise EfsmError(f"{tid}: se requiere permiso funcional del ejecutor")
        if t["machine"] != name:
            raise EfsmError(f"{name}: {tid} declara machine={t['machine']!r} != {name!r}")
        if not t["guard_expression"].strip():
            raise EfsmError(f"{name}: {tid} tiene guard_expression vacía")
        if declared_states is not None and (
            t["source_state"] not in declared_states or t["target_state"] not in declared_states
        ):
            raise EfsmError(f"{name}: {tid} referencia estado no declarado")
        all_states.add(t["source_state"])
        all_states.add(t["target_state"])

    outgoing_from_terminal = {
        t["source_state"] for t in transitions if t["source_state"] in terminal_set
    }
    if outgoing_from_terminal:
        raise EfsmError(
            f"{name}: estados terminales con transiciones salientes: "
            f"{sorted(outgoing_from_terminal)}"
        )

    waiting = m.get("waiting_states")
    if waiting is None:
        waiting_set = all_states - terminal_set - {initial}
    else:
        if not isinstance(waiting, list):
            raise EfsmError(f"{name}: 'waiting_states' debe ser una lista")
        waiting_set = set(waiting)
    waiting_set -= _validate_expiry_alerts(name, m, transitions)
    ordinary = {
        ("CONV", "AVALADO_CONSEJO_DEPARTAMENTAL"): {"EN_CONSEJO_ACADEMICO", "PROPUESTO"},
        ("INSC", "TRABAJO_APROBADO"): {"TRABAJO_DEPOSITADO", "UBICADA_POR_COMISION"},
        ("INSC", "TRABAJO_DEPOSITADO"): {"UBICADA_POR_COMISION"},
        ("INSC", "UBICADA_POR_COMISION"): {"INGRESO_SANCIONADO"},
    }
    for (machine, state), allowed in ordinary.items():
        if machine == name and state in all_states:
            targets = {t["target_state"] for t in transitions if t["source_state"] == state}
            if targets != allowed:
                raise EfsmError(f"{name}: continuación inválida desde {state}")
            waiting_set.discard(state)
    raw_expiry = m.get("expiry_exit_states")
    if raw_expiry is not None:
        if not isinstance(raw_expiry, list) or not raw_expiry:
            raise EfsmError(f"{name}: 'expiry_exit_states' debe ser lista no vacía")
        req_expiry = set(raw_expiry)
        for wstate in sorted(waiting_set):
            targets = {t["target_state"] for t in transitions if t["source_state"] == wstate}
            if not (targets & req_expiry):
                raise EfsmError(
                    f"{name}: estado de espera '{wstate}' sin salida explícita hacia "
                    f"ningún estado de cierre/expiración {sorted(req_expiry)}"
                )
    else:
        for wstate in sorted(waiting_set):
            targets = {t["target_state"] for t in transitions if t["source_state"] == wstate}
            missing = EXPIRY_STATES - targets
            if missing:
                raise EfsmError(
                    f"{name}: estado de espera '{wstate}' sin salidas explícitas hacia "
                    f"{sorted(missing)}"
                )
    return all_states, terminal_set, transitions


def _validate_mece_and_graph(
    name: str,
    m: dict[str, Any],
    all_states: set[str],
    terminal_set: set[str],
    transitions: list[dict[str, Any]],
) -> None:
    grouped: dict[tuple[str, str], list[tuple[dict[str, Any], tuple[Any, ...]]]] = defaultdict(list)
    guard_vars: set[str] = set()
    consts: dict[str, set[Any]] = {}
    for t in transitions:
        ast = parse_guard(t["guard_expression"])
        collect_vars(ast, guard_vars, consts)
        grouped[(t["source_state"], t["event"])].append((t, ast))

    domains, axioms = build_domains(name, m, guard_vars, consts)
    satisfiable: list[dict[str, Any]] = []

    for (src, event), pairs in sorted(grouped.items()):
        local_vars: set[str] = set()
        for _, ast in pairs:
            collect_vars(ast, local_vars, {})
        ordered_vars = sorted(local_vars)
        value_lists = [domains[v] for v in ordered_vars]
        total = 1
        for vals in value_lists:
            total *= len(vals)
        if total > MAX_DOMAIN_PRODUCT:
            raise EfsmError(
                f"{name}: espacio de dominio excede límite ({total}) en ({src}, {event})"
            )

        sat_count = [0] * len(pairs)
        valid_combos = 0
        for combo in itertools.product(*value_lists) if ordered_vars else [()]:
            env = dict(zip(ordered_vars, combo, strict=True))
            if any(sum(1 for p in group if env.get(p) is True) > 1 for group in axioms):
                continue
            valid_combos += 1
            matched = [i for i, (_, ast) in enumerate(pairs) if eval_guard(ast, env)]
            if len(matched) > 1:
                ids = [pairs[i][0]["transition_id"] for i in matched]
                raise EfsmError(
                    f"{name}: guardas solapadas (no MECE) en ({src}, {event}) para {env}: {ids}"
                )
            if len(matched) == 0:
                raise EfsmError(
                    f"{name}: cobertura incompleta (no MECE) en ({src}, {event}) para {env}"
                )
            sat_count[matched[0]] += 1
        if valid_combos == 0:
            raise EfsmError(f"{name}: dominio vacío tras axiomas en ({src}, {event})")
        for idx, (t, _) in enumerate(pairs):
            if sat_count[idx] == 0:
                raise EfsmError(
                    f"{name}: transición {t['transition_id']} tiene guarda insatisfacible"
                )
            satisfiable.append(t)

    adj: dict[str, set[str]] = defaultdict(set)
    rev_adj: dict[str, set[str]] = defaultdict(set)
    for t in satisfiable:
        adj[t["source_state"]].add(t["target_state"])
        rev_adj[t["target_state"]].add(t["source_state"])

    reachable: set[str] = {m["initial_state"]}
    queue: deque[str] = deque([m["initial_state"]])
    while queue:
        cur = queue.popleft()
        for nxt in adj.get(cur, ()):
            if nxt not in reachable:
                reachable.add(nxt)
                queue.append(nxt)
    unreachable = all_states - reachable
    if unreachable:
        raise EfsmError(
            f"{name}: estados inalcanzables desde {m['initial_state']}: {sorted(unreachable)}"
        )

    can_terminate: set[str] = set(terminal_set)
    rqueue: deque[str] = deque(terminal_set)
    while rqueue:
        cur = rqueue.popleft()
        for prev in rev_adj.get(cur, ()):
            if prev not in can_terminate:
                can_terminate.add(prev)
                rqueue.append(prev)
    trapped = all_states - can_terminate
    if trapped:
        raise EfsmError(
            f"{name}: estados atrapados o ciclo sin salida hacia estado terminal: {sorted(trapped)}"
        )


def validate_fsm_data(
    data: dict[str, Any], *, sql_enums: dict[str, set[str]] | None = None
) -> dict[str, int]:
    machines = data.get("machines")
    if not isinstance(machines, dict) or not machines:
        raise EfsmError("canonical/fsm.yaml debe declarar mapeo no vacío 'machines'")
    missing = [name for name in REQUIRED_MACHINES if name not in machines]
    if missing:
        raise EfsmError(f"Faltan máquinas EFSM requeridas: {missing}")
    summary: dict[str, int] = {}
    for name, machine in machines.items():
        if not isinstance(machine, dict):
            raise EfsmError(f"Máquina '{name}' debe ser un mapeo")
        all_states, terminal_set, transitions = _validate_machine_structure(name, machine)
        state_enum = machine.get("state_enum")
        if state_enum is not None and sql_enums is not None:
            if state_enum not in sql_enums:
                raise EfsmError(
                    f"{name}: state_enum '{state_enum}' no existe en canonical/migrations/*.sql"
                )
            sql_vals = sql_enums[state_enum]
            extra = sorted(all_states - sql_vals)
            omitted = sorted(sql_vals - all_states)
            if extra or omitted:
                raise EfsmError(
                    f"{name}: desalineación entre fsm.yaml y enum SQL '{state_enum}' "
                    f"(inventados={extra}, omitidos={omitted})"
                )
        _validate_mece_and_graph(name, machine, all_states, terminal_set, transitions)
        summary[name] = len(transitions)
    return summary


def run_checks(
    fsm_path: Path = DEFAULT_FSM_PATH,
    migrations_dir: Path = DEFAULT_MIGRATIONS_DIR,
) -> dict[str, int]:
    return validate_fsm_data(
        load_yaml_strict(fsm_path),
        sql_enums=load_sql_enums(migrations_dir),
    )


def main() -> int:
    try:
        summary = run_checks()
    except EfsmError as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1
    print(f"[OK] canonical/fsm.yaml verificado (EFSM + MECE + 0 ciclos trampa): {summary}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
