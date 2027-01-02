"""Índice inverso entre la máquina de estados y las operaciones del contrato."""

import csv
from io import StringIO
from pathlib import Path

from verification.validators.rule_matrix_index import load_yaml_strict as load

ROOT = Path(__file__).resolve().parents[2]
INDEX = ROOT / "docs/generated/operaciones-por-transicion.csv"
CLASES = {
    "x-transitions": "directa",
    "x-expiry-transitions": "vencimiento",
    "x-conditional-transitions": "respuesta",
    "x-aggregate-transitions": "conclusión",
}


def indice(operaciones, transiciones):
    enlaces = {}
    for nombre, operacion in operaciones.items():
        for campo, clase in CLASES.items():
            for clave in operacion.get(campo, []):
                if clave in enlaces or clave not in transiciones:
                    raise ValueError(f"Transición repetida o inexistente {clave}")
                anteriores = operacion.get("x-prior-operations", {}).get(clave, [])
                enlaces[clave] = {
                    "operation_id": nombre,
                    "prior_operation_ids": anteriores,
                    "clase": clase,
                }
    if faltan := transiciones.keys() - enlaces.keys():
        raise ValueError(f"Transiciones sin operación {sorted(faltan)}")
    return enlaces


def tabla(operaciones, transiciones):
    enlaces = indice(operaciones, transiciones)
    salida = StringIO(newline="")
    filas = csv.writer(salida, lineterminator="\n")
    filas.writerow(
        [
            "transicion",
            "evento",
            "origen",
            "destino",
            "clase",
            "operationId",
            "operaciones_previas",
            "permisos_conjuntos",
            "alternativas",
            "decisiones",
        ]
    )
    for clave, paso in transiciones.items():
        dato = enlaces[clave]
        filas.writerow(
            [
                clave,
                paso["event"],
                paso["source_state"],
                paso["target_state"],
                dato["clase"],
                dato["operation_id"],
                " ".join(dato["prior_operation_ids"]),
                " ".join(paso["required_permissions"] + paso.get("additional_permissions", [])),
                " ".join(paso.get("required_permission_alternatives", [])),
                " ".join(paso.get("decision_refs", [])),
            ]
        )
    return salida.getvalue()


if __name__ == "__main__":
    directorio = ROOT / "canonical"
    contrato = load(directorio / "openapi.yaml")
    maquinas = load(directorio / "fsm.yaml")["machines"]
    operaciones = {
        v["operationId"]: v
        for path in contrato["paths"].values()
        for v in path.values()
        if isinstance(v, dict) and "operationId" in v
    }
    transiciones = {t["transition_id"]: t for m in maquinas.values() for t in m["transitions"]}
    INDEX.write_text(tabla(operaciones, transiciones), encoding="utf8", newline="\n")
