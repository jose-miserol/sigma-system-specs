"""Solo para una base efímera recién migrada. Confirma eventos sintéticos en esa base."""

import os
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier

import psycopg


def verificar():
    if os.environ.get("PGHOST") not in {"127.0.0.1", "::1"}:
        raise ValueError("Use PGHOST local en un clúster de ensayo")
    base = os.environ.get("PGDATABASE")
    if not base or base in {"postgres", "template0", "template1"}:
        raise ValueError("Indicar una base de ensayo independiente")
    trabajadores, eventos = 4, 10
    barrera = Barrier(trabajadores, timeout=15)

    def escribir(n):
        with psycopg.connect(dbname=base) as conexion:
            conexion.execute("SET LOCAL ROLE sigma_app")
            conexion.execute("SET LOCAL lock_timeout='10s'")
            barrera.wait()
            for k in range(eventos):
                conexion.execute(
                    """INSERT INTO sigma_audit.auditoria_cambio
                       (tipo_actor,nombre_tabla,id_registro,operacion)
                       VALUES ('SISTEMA','ensayo',%s,'INSERT')""",
                    (f"prueba-{n}-{k}",),
                )

    with psycopg.connect(dbname=base, autocommit=True) as conexion:
        for tabla in (
            "sigma_audit.auditoria_cambio",
            "sigma_core.persona",
            "sigma_resguardo.auditoria_previa",
        ):
            if conexion.execute(f"SELECT EXISTS (SELECT FROM {tabla})").fetchone()[0]:
                raise RuntimeError("Se necesita una base de ensayo vacía")
        with ThreadPoolExecutor(max_workers=trabajadores) as grupo:
            list(grupo.map(escribir, range(trabajadores)))
        resultado = conexion.execute(
            """SELECT count(*),count(*) FILTER (WHERE prev_hash IS NULL),
                 count(DISTINCT row_hash),
                 sigma_audit.fn_verificar_mes((now() AT TIME ZONE 'UTC')::date)
               FROM sigma_audit.auditoria_cambio"""
        ).fetchone()
        esperados = trabajadores * eventos
        if resultado != (esperados, 1, esperados, True):
            raise RuntimeError(f"Cadena mensual inconsistente {resultado}")
        print(f"{trabajadores} conexiones, {esperados} eventos, una raíz y cadena válida")


if __name__ == "__main__":
    verificar()
