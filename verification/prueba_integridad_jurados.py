"""Base local efímera recién migrada. Confirma únicamente expedientes sintéticos."""

import os
import time
from concurrent.futures import ThreadPoolExecutor

import psycopg

PREPARAR = """
INSERT INTO division_territorial(nivel,codigo,nombre) VALUES ('ESTADO','JU','Ensayo');
INSERT INTO sede(id_division_territorial,codigo,nombre)
  SELECT id_division_territorial,'JU','Ensayo' FROM division_territorial WHERE codigo='JU';
INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
  SELECT id_instancia,'ACTA','JU',current_date-50,'Ensayo'
  FROM instancia WHERE tipo='CONSEJO_ACADEMICO';
INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
  SELECT 'V','J'||n||i,'ENSAYO','SINTETICO','FEMENINO'
  FROM generate_series(1,2) n CROSS JOIN generate_series(0,4) i;
INSERT INTO personal_academico(id_persona,codigo_ficha,clasificacion_vigente,fecha_ingreso_uneg)
  SELECT id_persona,numero_documento,'ORDINARIO','1999-01-01'
  FROM persona WHERE right(numero_documento,1)='0';
INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
  SELECT id_persona,left(codigo_ficha,2),
    (CASE WHEN codigo_ficha='J10' THEN 'SOLICITUD_ASCENSO'
          ELSE 'INSCRIPCION_CONCURSO' END)::tipo_tramite
  FROM personal_academico;
INSERT INTO trabajo_merito(id_tramite,titulo,resumen,modalidad,
  fecha_consignacion,uri_documento,hash_sha256)
  SELECT id_tramite,codigo_expediente,'Ensayo','TRABAJO_ORIGINAL',current_date-55,'urn:ensayo',
    repeat(right(codigo_expediente,1),64) FROM tramite;
INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
  SELECT id_trabajo_merito,id_acto_administrativo,
    (CASE WHEN titulo='J1' THEN 'ASCENSO_RPA' ELSE 'OPOSICION_RCO' END)::regimen_jurado
  FROM trabajo_merito CROSS JOIN acto_administrativo WHERE numero='JU';
INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,
  tipo,origen_designacion,estado)
  SELECT id_jurado,id_persona,id_categoria_escalafon,
    (CASE WHEN right(numero_documento,1)='4' THEN 'SUPLENTE'
          ELSE 'PRINCIPAL' END)::tipo_miembro_jurado,
    (CASE WHEN numero_documento='J13' THEN 'CA_DESDE_TERNA_ASPIRANTE'
          WHEN numero_documento='J23' THEN 'TUTOR_NATO_OPOSICION'
          ELSE 'CA_DESDE_PROPUESTA_CAD' END)::origen_designacion_miembro_jurado,
    (CASE WHEN right(numero_documento,1)='3' THEN 'ACEPTADO'
          ELSE 'DESIGNADO' END)::estado_miembro_jurado
  FROM jurado JOIN trabajo_merito USING(id_trabajo_merito)
    JOIN persona ON left(numero_documento,2)=titulo CROSS JOIN categoria_escalafon
  WHERE codigo='ASISTENTE' AND right(numero_documento,1)<>'0';
INSERT INTO defensa(id_trabajo_merito,id_sede,fecha_anuncio_publico,fecha_hora_programada,
    fecha_hora_realizacion,lugar,duracion_exposicion_min,estado)
  SELECT id_trabajo_merito,id_sede,current_date-22,current_date-12,current_date-12,
    'Ensayo',35,'REALIZADA'
    FROM trabajo_merito CROSS JOIN sede WHERE codigo='JU';
-- La aplicación consulta el trabajo con una asignación vigente del mismo jurado.
INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
  SELECT id_instancia,'ACTA','JA',current_date-55,'Ensayo'
  FROM instancia WHERE tipo='CONSEJO_UNIVERSITARIO';
INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
  SELECT 'V','JA'||n,'ENSAYO','SINTETICO','FEMENINO' FROM generate_series(1,2) n;
SELECT sigma_sec.fn_iniciar_administracion(
  (SELECT id_acto_administrativo FROM acto_administrativo WHERE numero='JA'),
  ARRAY(SELECT id_persona FROM persona WHERE numero_documento LIKE 'JA%' ORDER BY numero_documento),
  ARRAY['admin.jurado.a','admin.jurado.b'],'ensayo',
  ARRAY[gen_random_uuid()::text,gen_random_uuid()::text]);
INSERT INTO sigma_sec.usuario(id_persona,nombre_usuario,proveedor_identidad)
  SELECT id_persona,'cuenta_jurado'||numero_documento,'ensayo' FROM persona
  WHERE numero_documento IN ('J11','J21');
INSERT INTO sigma_sec.usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador)
  SELECT u.id_usuario,r.id_rol_sistema,current_date,autor.id_usuario
  FROM sigma_sec.usuario u CROSS JOIN sigma_sec.usuario autor CROSS JOIN sigma_sec.rol_sistema r
  WHERE autor.nombre_usuario='admin.jurado.a' AND r.codigo='ROLE_JURADO'
    AND u.nombre_usuario IN ('cuenta_juradoJ11','cuenta_juradoJ21');
INSERT INTO sigma_sec.sesion_usuario(id_usuario,jti_hash,expira_en)
  SELECT id_usuario,repeat(substr(nombre_usuario,length(nombre_usuario)-1,1),64),
         now()+interval '10 minutes'
  FROM sigma_sec.usuario WHERE nombre_usuario IN ('cuenta_juradoJ11','cuenta_juradoJ21');
INSERT INTO situacion_administrativa(id_persona,tipo,estado,fecha_inicio,fecha_fin_prevista)
  SELECT id_persona,'EXCEDENCIA','APROBADO',inicio,
    (inicio+CASE WHEN codigo_ficha='J10' THEN interval '7 years' ELSE interval '5 years' END)::date
    FROM personal_academico
    CROSS JOIN (VALUES (DATE '2001-01-01'),(DATE '2010-01-01')) fechas(inicio);
INSERT INTO excedencia(id_situacion_administrativa,tipo,causal,cargo_o_actividad)
  SELECT id_situacion_administrativa,'PASIVA','CARGO_DE_ELECCION_POPULAR','Ensayo'
    FROM situacion_administrativa JOIN personal_academico USING(id_persona)
    WHERE codigo_ficha='J20';
WITH nueva AS (
  INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES('V','X30','ENSAYO','SINTETICO','FEMENINO') RETURNING id_persona
), titular AS (
  INSERT INTO personal_academico(id_persona,codigo_ficha,clasificacion_vigente,fecha_ingreso_uneg)
    SELECT id_persona,'X30','ORDINARIO','1999-01-01' FROM nueva RETURNING id_persona
), peticiones AS (
  INSERT INTO situacion_administrativa(id_persona,tipo,estado,fecha_inicio,fecha_fin_prevista)
    SELECT id_persona,'EXCEDENCIA','SOLICITADO',inicio,(inicio+interval '7 years')::date
    FROM titular CROSS JOIN (VALUES (DATE '2001-01-01'),(DATE '2010-01-01')) fechas(inicio)
    RETURNING id_situacion_administrativa
)
INSERT INTO excedencia(id_situacion_administrativa,tipo,causal,cargo_o_actividad)
  SELECT id_situacion_administrativa,'PASIVA','CARGO_DE_ELECCION_POPULAR','Ensayo' FROM peticiones;
"""

PRESIDENCIA = """UPDATE miembro_jurado SET es_presidente=true WHERE id_persona=(
    SELECT id_persona FROM persona WHERE numero_documento='J1'||%s::text)"""
HUELLA = "UPDATE trabajo_merito SET hash_sha256=repeat('a',64) WHERE titulo='J'||%s::text"
PASIVA = """INSERT INTO excedencia(id_situacion_administrativa,tipo,causal,cargo_o_actividad)
    SELECT id_situacion_administrativa,'PASIVA','CARGO_DE_ELECCION_POPULAR','Ensayo'
    FROM situacion_administrativa JOIN personal_academico USING(id_persona)
    WHERE codigo_ficha='J10'
    AND extract(year FROM fecha_inicio)=CASE WHEN %s=1 THEN 2001 ELSE 2010 END"""
APROBAR = """UPDATE situacion_administrativa SET estado='APROBADO'
    FROM personal_academico p WHERE p.id_persona=situacion_administrativa.id_persona
    AND p.codigo_ficha='X30'
    AND extract(year FROM fecha_inicio)=CASE WHEN %s=1 THEN 2001 ELSE 2010 END"""
AMPLIAR = """UPDATE situacion_administrativa SET fecha_fin_prevista=fecha_inicio+interval '7 years'
    FROM personal_academico p WHERE p.id_persona=situacion_administrativa.id_persona
    AND p.codigo_ficha='J20'
    AND extract(year FROM fecha_inicio)=CASE WHEN %s=1 THEN 2001 ELSE 2010 END"""
ESTADO = """UPDATE miembro_jurado SET estado=%s WHERE id_persona=(
    SELECT id_persona FROM persona WHERE numero_documento='J13')"""


def intercalar(primera, segunda, iniciar, competir, codigos):
    """La segunda escritura debe esperar al primer COMMIT y luego fallar."""

    def intentar():
        with segunda.transaction():
            competir(segunda)

    with ThreadPoolExecutor(max_workers=1) as grupo:
        with primera.transaction():
            iniciar(primera)
            tarea = grupo.submit(intentar)
            limite = time.monotonic() + 5
            while True:
                bloqueos = primera.execute(
                    "SELECT pg_blocking_pids(%s)", (segunda.info.backend_pid,)
                ).fetchone()[0]
                if primera.info.backend_pid in bloqueos:
                    break
                if tarea.done():
                    tarea.result()
                    raise AssertionError("La segunda escritura se confirmó sin esperar")
                if time.monotonic() > limite:
                    raise AssertionError("No se observó la espera entre las sesiones")
                time.sleep(0.01)
        try:
            tarea.result()
        except psycopg.Error as error:
            if error.sqlstate not in codigos:
                raise
        else:
            raise AssertionError("Se confirmaron ambas escrituras")


def emitir(db, acta="J1", votantes=("J11", "J12", "J13"), aprobado=True):
    db.execute("SET LOCAL ROLE sigma_app")
    db.execute("SELECT set_config('app.sesion_jti_hash',repeat(%s,64),true)", (acta[-1],))
    if db.execute("SELECT titulo FROM trabajo_merito").fetchall() != [(acta,)]:
        raise AssertionError("El jurado debe ver solo el trabajo que se le asignó")
    fallo = db.execute(
        """INSERT INTO veredicto(id_defensa,resultado,numero_acta,fecha_acta,
               razonamiento,articulos_normativos_citados)
           SELECT id_defensa,%s,titulo,current_date-11,'Ensayo','Prueba'
           FROM defensa JOIN trabajo_merito USING(id_trabajo_merito)
           WHERE titulo=%s RETURNING id_veredicto""",
        ("APROBADO" if aprobado else "RECHAZADO", acta),
    ).fetchone()[0]
    for i, votante in enumerate(votantes):
        cambiar(
            db,
            """INSERT INTO voto_jurado
               (id_veredicto,id_miembro_jurado,sentido,voto_salvado,firma_digital_hash)
               SELECT %s,id_miembro_jurado,%s,%s,repeat('b',64)
               FROM miembro_jurado JOIN persona USING(id_persona)
               WHERE numero_documento=%s""",
            (fallo, "RECHAZAR" if i == 0 else "APROBAR", i == 0, votante),
        )


def cambiar(db, consulta, parametros=()):
    if db.execute(consulta, parametros).rowcount != 1:
        raise AssertionError("Se esperaba una sola escritura")


def rechazar(db, consulta=None, parametros=(), **opciones):
    try:
        with db.transaction(force_rollback=True):
            if consulta:
                cambiar(db, consulta, parametros)
            if opciones:
                emitir(db, **opciones)
            db.execute("SET CONSTRAINTS ALL IMMEDIATE")
    except psycopg.errors.CheckViolation as error:
        if error.diag.constraint_name:
            raise
    else:
        raise AssertionError(f"Operación inadmisible aceptada {consulta} {opciones}")


def verificar():
    host, base = os.getenv("PGHOST"), os.getenv("PGDATABASE")
    if (
        host not in {"127.0.0.1", "::1"}
        or not base
        or not base.isidentifier()
        or base in {"postgres", "template0", "template1"}
    ):
        raise ValueError("Indicar una base local efímera en PGHOST y PGDATABASE")
    config = dict(hostaddr=host, dbname=base, autocommit=True)
    with psycopg.connect(**config) as a, psycopg.connect(**config) as b:
        for db in (a, b):
            db.execute("SET search_path=sigma_core,public")
            db.execute("SET default_transaction_isolation='read committed'")
            db.execute("SET statement_timeout='12s'")
        if a.execute("SELECT EXISTS (SELECT FROM persona)").fetchone()[0]:
            raise RuntimeError("Se necesita una base vacía recién migrada")
        a.execute(PREPARAR)
        for consulta, codigos in (
            (PRESIDENCIA, {"23505", "P0001"}),
            (HUELLA, {"23P01"}),
            (PASIVA, {"P0001"}),
            (AMPLIAR, {"P0001"}),
            (APROBAR, {"P0001"}),
        ):
            intercalar(
                a,
                b,
                lambda c, q=consulta: cambiar(c, q, (1,)),
                lambda c, q=consulta: cambiar(c, q, (2,)),
                codigos,
            )
        with a.transaction(force_rollback=True):
            cambiar(
                a,
                """INSERT INTO trabajo_merito(id_tramite,numero_intento,titulo,resumen,modalidad,
                fecha_consignacion,uri_documento,hash_sha256)
                SELECT id_tramite,2,titulo,resumen,modalidad,fecha_consignacion,
                  uri_documento,hash_sha256
                FROM trabajo_merito WHERE titulo='J1'""",
            )
        for estado in ("EXCUSADO", "INHABILITADO", "SUSTITUIDO"):
            rechazar(a, ESTADO, (estado,), acta="J1")
        for votos in (("J11", "J12"), ("J11", "J14", "J13"), ("J11", "J12", "J23")):
            rechazar(a, votantes=votos)
        rechazar(a, aprobado=False)
        rechazar(
            a,
            """UPDATE miembro_jurado SET tipo='PRINCIPAL' WHERE id_persona=(
            SELECT id_persona FROM persona WHERE numero_documento='J14')""",
            acta="J1",
        )
        intercalar(a, b, emitir, lambda c: cambiar(c, ESTADO, ("EXCUSADO",)), {"23514"})
        rechazar(a, ESTADO, ("EXCUSADO",))
        rechazar(a, "UPDATE voto_jurado SET sentido='APROBAR' WHERE voto_salvado")
        rechazar(a, "UPDATE voto_jurado SET firma_digital_hash=repeat('c',64) WHERE voto_salvado")
        rechazar(a, "DELETE FROM voto_jurado WHERE voto_salvado")
        rechazar(a, "UPDATE veredicto SET razonamiento='Otro'")
        rechazar(a, "UPDATE jurado SET es_ratificacion=true WHERE regimen='ASCENSO_RPA'")
        cambiar(a, "UPDATE veredicto SET uri_acta='urn:ensayo:acta'")
        rechazar(a, "UPDATE veredicto SET uri_acta='urn:ensayo:cambio'")
        cambiar(
            a,
            """UPDATE voto_jurado SET razonamiento_voto_salvado='Escrito',
            fecha_consignacion_voto_salvado=current_date-10 WHERE voto_salvado""",
        )
        rechazar(a, "UPDATE voto_jurado SET razonamiento_voto_salvado='Otro' WHERE voto_salvado")
        with a.transaction():
            emitir(a, "J2", ("J21", "J22", "J23"))
        print("Actas de ascenso y oposición verificadas y seis intercalaciones protegidas")


if __name__ == "__main__":
    verificar()
