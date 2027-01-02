"""Ensayos locales de la base e impacto de decisiones. No escribe en el sistema."""

import argparse
import hashlib
import json
import re
from collections import deque
from pathlib import Path

from verification.validators.rule_matrix_index import load_yaml_strict as load

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "docs/normativa/baseline/sigma-ux-api.md"
DIGEST = "fe8e219260e461b0fcbe6afdc3b4df11786d29e7c8929ce613c104493d36f675"
REPORT = ROOT / "docs/generated/impacto-decisiones.md"
PARAM = re.compile(r"^\| `(P-\d{2})` \| `(\w+)` \| `(\w+)` \| `([^`]+)`")
RATIFIED = re.compile(r"(DEC-\d+)\.ratification_status = UNEG_RATIFIED")
TARGETS = {"ASC": "ASCENSO_SANCIONADO", "INSC": "INGRESO_SANCIONADO", "CONV": "CONCLUIDO"}
QUESTIONS = {
    "DEC-06": "¿Qué órgano designa al jurado de oposición y qué acto acredita la competencia?",
    "DEC-07": "¿Qué ruta siguen el acta y los recaudos, y dónde interviene la Comisión "
    "Clasificadora?",
    "DEC-08": "¿Qué hito fija la vigencia si el cumplimiento y la defensa ocurren en "
    "días distintos?",
    "DEC-10": "¿Cuándo interviene la Comisión Clasificadora en el ascenso y cómo se "
    "acredita el paso?",
    "DEC-23": "¿En qué supuestos se admite Agregado y con qué evidencia de categoría y dedicación?",
    "DEC-05": "¿Quién recibe y quién resuelve el escrito por vicios de forma de la oposición?",
    "DEC-11": "¿Qué autoridad, procedimiento, plazos y efectos corresponden a cada "
    "cierre excepcional?",
    "DEC-17": "¿Qué efecto tiene el refrendo y cuál es el alcance del seguimiento del "
    "depósito en oposición?",
    "DEC-18": "¿Cómo se designan la presidencia inicial y las suplencias del jurado de oposición?",
}


def historicos(entorno):
    """Leer solo el juego congelado. El resultado no es un parche de configuración."""
    if entorno not in ("desarrollo", "pruebas"):
        raise ValueError("El ensayo solo admite desarrollo o pruebas")
    raw = BASE.read_bytes()
    if hashlib.sha256(raw).hexdigest() != DIGEST:
        raise ValueError("La base difiere de la versión auditada")
    rows = {}
    for n, line in enumerate(raw.decode("utf8").splitlines(), 1):
        match = PARAM.match(line)
        if not match:
            continue
        code, key, kind, value = match.groups()
        val = json.loads(value)
        if (
            code in rows
            or type(val) is not dict(boolean=bool, integer=int, string=str, object=dict)[kind]
        ):
            raise ValueError(f"Parámetro duplicado o mal tipado en la línea {n}")
        rows[code] = {"clave": key, "linea": n, "tipo": kind, "valor_historico": val}
    if set(rows) != {f"P-{n:02}" for n in range(1, 14)}:
        raise ValueError("Serie de parámetros incompleta")
    return {"entorno": entorno, "solo_comparacion": True, "sha256": DIGEST, "casos": rows}


def condiciones(step):
    """Separar condiciones conjuntivas y alternativas sin ejecutar texto como código."""
    fijas, condicionales = set(), set()
    clauses = step["db_preconditions"]
    for clause in clauses:
        for key in RATIFIED.findall(clause):
            gate = f"{key}.blocking_gate_active = false"
            if key not in step["decision_refs"]:
                raise ValueError(f"Falta la referencia {key}")
            if RATIFIED.fullmatch(clause) and gate in clauses:
                fijas.add(key)
            elif " OR (" in clause and f" AND {gate})" in clause:
                condicionales.add(key)
            else:
                raise ValueError(f"Bloqueo incompleto para {key}")
    return fijas, condicionales


def ruta(machine, destino, omitidas=frozenset()):
    """Camino estructural. No concede permisos ni prueba guardas de los expedientes."""
    cola = deque([(machine["initial_state"], [])])
    vistos = set()
    while cola:
        estado, pasos = cola.popleft()
        if estado == destino:
            return pasos
        if estado in vistos:
            continue
        vistos.add(estado)
        for paso in machine["transitions"]:
            if paso["source_state"] == estado and not condiciones(paso)[0] & omitidas:
                cola.append((paso["target_state"], [*pasos, paso]))
    return None


def informe():
    fsm = load(ROOT / "canonical/fsm.yaml")
    registry = fsm["decision_registry"]
    path = ROOT / registry["source"]
    if hashlib.sha256(path.read_bytes()).hexdigest() != registry["sha256"]:
        raise ValueError("Registro institucional distinto del proyectado")
    decisions = {d["decision_id"]: d for d in load(path)["decisions"]}
    blocked = {
        k
        for k, d in decisions.items()
        if d["blocking_gate_active"]
        or d["ratification_status"] != "UNEG_RATIFIED"
        or not d["uneg_minutes_ref"]
    }
    steps = {
        t["transition_id"]: condiciones(t)
        for machine in fsm["machines"].values()
        for t in machine["transitions"]
    }
    unconditional = sum(bool(fijas & blocked) for fijas, _ in steps.values())
    lines = [
        "# Decisiones y alcance de los flujos",
        "",
        "El [registro](../normativa/institutional-decisions.yaml) conserva la "
        "autoridad de cada decisión. "
        "El análisis usa las condiciones de la [máquina de estados](../../canonical/fsm.yaml). "
        "Citar una decisión no bloquea todas las actuaciones de un expediente.",
        "",
        f"De {len(steps)} transiciones, {unconditional} exigen una ratificación pendiente "
        "para todo el paso. Las condiciones especiales se enumeran aparte y pueden "
        "coexistir con las anteriores.",
        "",
        "## Alcance estructural",
        "",
        "| Resultado | Con bloqueos vigentes | Primera barrera del recorrido ilustrado "
        "| Recorrido sin filtrar por decisiones |",
        "|---|---|---|---|",
    ]
    for machine_id, target in TARGETS.items():
        machine = fsm["machines"][machine_id]
        path_all = ruta(machine, target)
        if not path_all:
            raise ValueError(f"Falta recorrido hacia {target}")
        status = "Sin ruta" if ruta(machine, target, blocked) is None else "Con ruta estructural"
        ids = [step["transition_id"] for step in path_all]
        first = next((k for k in ids if steps[k][0] & blocked), "Ninguna")
        lines.append(f"| {target} | {status} | {first} | {' → '.join(ids)} |")
    lines.extend(
        [
            "",
            "El recorrido ilustra una secuencia posible del grafo si se omite el "
            "filtro de ratificación. "
            "No simula un acta válida ni comprueba personas, plazos, permisos, datos, "
            "vínculos entre máquinas o actos particulares. "
            "El cierre de una convocatoria exige además al menos un ingreso "
            "sancionado, respetar las plazas y resolver todas las inscripciones activas.",
            "",
            "## Cuestiones para el órgano competente",
            "",
            "Registrar el órgano, acta y fecha, alcance, vigencia, reglas y "
            "procedimiento de cada respuesta. "
            "Revisar el efecto sobre cada contrato y repetir las pruebas antes de habilitarlo. "
            "Las demás cuestiones constan en la [relación de casos](casos-por-decision.csv).",
            "",
            "| Decisión | Pregunta | Paso completo | Solo en ciertos casos | Fuentes |",
            "|---|---|---|---|---|",
        ]
    )
    for key, question in QUESTIONS.items():
        direct = ", ".join(t for t, (all_of, _) in steps.items() if key in all_of)
        conditional = ", ".join(t for t, (_, some) in steps.items() if key in some)
        refs = ", ".join(decisions[key]["conflicting_rules"])
        lines.append(f"| {key} | {question} | {direct or '—'} | {conditional or '—'} | {refs} |")
    lines.extend(
        [
            "",
            "La presidencia inicial o una suplencia activan la condición de DEC-18. "
            "Solicitar Agregado activa la de DEC-23. El alta y la vigencia en INSC-T17 "
            "son atómicas. "
            "Resolver el efecto del refrendo en DEC-17 no implica exigirlo por defecto "
            "ni imponer el plazo de seguimiento del depósito.",
            "",
            "## Ensayos de la base",
            "",
            "Ejecutar `python -m verification.validators.escenarios --entorno pruebas` "
            "o elegir `desarrollo`. "
            "La salida contiene los trece casos originales con su línea, tipo de dato "
            "y valor histórico. "
            "El ensayo no escribe archivos de configuración, no cambia decisiones y no "
            "se carga en la aplicación. "
            "P-08 conserva deliberadamente los supuestos históricos para comprobar que "
            "el contrato vigente los rechaza. "
            "P-13 mantiene deshabilitada la fase reservada.",
            "",
            "Regenerar este informe con `python -m verification.validators.escenarios --informe`.",
            "",
        ]
    )
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--entorno", choices=("desarrollo", "pruebas"))
    mode.add_argument("--informe", action="store_true")
    args = parser.parse_args()
    if args.informe:
        REPORT.write_text(informe(), encoding="utf8", newline="\n")
    else:
        print(json.dumps(historicos(args.entorno), ensure_ascii=False, indent=2))
