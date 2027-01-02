"""Ensayo local. Ambas sesiones confirman datos en una base sintética vacía."""

import os
import time
from concurrent.futures import ThreadPoolExecutor

import psycopg
from psycopg import sql


def conectar(nombre):
    host = os.environ.get("PGHOST")
    if (
        host not in ("127.0.0.1", "::1")
        or not nombre.isidentifier()
        or nombre in {"postgres", "template0", "template1"}
    ):
        raise ValueError("Solo se admite una base local efímera de pruebas")
    db = psycopg.connect(
        host=host, hostaddr=host, dbname=nombre, autocommit=True, connect_timeout=4
    )
    db.execute("SET statement_timeout='12s'")
    return db


def preparar(db):
    if db.execute(
        "SELECT EXISTS (SELECT FROM sigma_core.persona) OR EXISTS (SELECT FROM sigma_sec.usuario)"
    ).fetchone()[0]:
        raise RuntimeError("El ensayo requiere una base vacía recién migrada")
    db.execute("""
        INSERT INTO sigma_core.acto_administrativo(
            id_instancia,tipo_acto,numero,fecha_emision,asunto)
        SELECT id_instancia,'ACTA','CC',current_date,'Ensayo'
        FROM sigma_core.instancia WHERE tipo='CONSEJO_UNIVERSITARIO'""")
    db.execute("""
        INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,
                                      primer_apellido,sexo)
        SELECT 'V','CT'||n,'PRUEBA','SINTETICA','FEMENINO' FROM generate_series(1,3) n""")
    usuarios = [
        r[0]
        for r in db.execute("""
            SELECT sigma_sec.fn_iniciar_administracion(
                (SELECT id_acto_administrativo FROM sigma_core.acto_administrativo
                 WHERE numero='CC'),
                ARRAY(SELECT id_persona FROM sigma_core.persona ORDER BY numero_documento),
                ARRAY['prueba.a','prueba.b','prueba.c'],'prueba',
                ARRAY(SELECT gen_random_uuid()::text FROM generate_series(1,3)))""")
    ]
    rol = db.execute(
        "SELECT id_usuario_rol FROM sigma_sec.usuario_rol WHERE id_usuario=%s", (usuarios[2],)
    ).fetchone()[0]
    db.execute(
        "SELECT sigma_sec.fn_crear_sesion(%s,repeat('a',64)::char(64),now()+interval '10 minutes')",
        (usuarios[0],),
    )
    return usuarios, rol


def autenticar(db):
    db.execute("SET LOCAL ROLE sigma_app")
    db.execute("SELECT set_config('app.sesion_jti_hash',repeat('a',64),true)")


def revocar(db, titular, rol):
    try:
        db.execute("SELECT sigma_sec.fn_revocar_rol(%s,%s,'Segundo cambio')", (titular, rol))
        db.execute("COMMIT")
    except psycopg.Error as error:
        db.execute("ROLLBACK")
        return error.sqlstate
    return None


def competir(db, primera, segunda, usuarios, rol, nivel):
    for conexion in (primera, segunda):
        conexion.execute(sql.SQL("BEGIN ISOLATION LEVEL {}").format(sql.SQL(nivel)))
        autenticar(conexion)
    primera.execute(
        "SELECT sigma_sec.fn_estado_usuario(%s,'BLOQUEADA','Primer cambio')", (usuarios[1],)
    )
    with ThreadPoolExecutor(max_workers=1) as grupo:
        resultado = grupo.submit(revocar, segunda, usuarios[2], rol)
        try:
            for _ in range(150):
                if db.execute(
                    "SELECT %s=ANY(pg_blocking_pids(%s))",
                    (primera.info.backend_pid, segunda.info.backend_pid),
                ).fetchone()[0]:
                    break
                time.sleep(0.02)
            else:
                raise AssertionError("No se constató el bloqueo concurrente")
        finally:
            primera.execute("COMMIT")
        codigo = resultado.result(timeout=8)
    total = db.execute("SELECT sigma_sec.fn_titulares_administracion()").fetchone()[0]
    if total != 2 or codigo not in ("42501", "40001"):
        raise AssertionError("Fallo en el mínimo de titulares de administración")
    print(nivel, codigo, total, "titulares operativos")
    with db.transaction():
        autenticar(db)
        db.execute("SELECT sigma_sec.fn_estado_usuario(%s,'ACTIVA','Nueva prueba')", (usuarios[1],))


def verificar():
    nombre = os.environ.get("PGDATABASE", "")
    with conectar(nombre) as db:
        usuarios, rol = preparar(db)
        with db.transaction():
            db.execute("SET TRANSACTION READ ONLY")
            autenticar(db)
            if db.execute(
                "SELECT count(*) FROM sigma_sec.fn_asignaciones_usuario(%s)", (usuarios[1],)
            ).fetchone() != (1,):
                raise AssertionError("Asignación ausente en consulta de solo lectura")
        for nivel in ("READ COMMITTED", "REPEATABLE READ", "SERIALIZABLE"):
            with conectar(nombre) as primera, conectar(nombre) as segunda:
                competir(db, primera, segunda, usuarios, rol, nivel)


if __name__ == "__main__":
    verificar()
