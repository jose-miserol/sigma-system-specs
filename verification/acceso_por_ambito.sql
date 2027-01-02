-- Instalación limpia, datos sintéticos y transacción reversible.
BEGIN;
SET LOCAL search_path=pg_catalog,sigma_core,sigma_sec,pg_temp;
DO $$
DECLARE
  cuenta text; administradores uuid[]; personas uuid[]; titular uuid; acto uuid;
  docente uuid; jefatura uuid; departamento uuid; area uuid; solicitante uuid; evaluador uuid; tribunal uuid;
  expediente uuid; propio uuid; ajeno uuid; apertura uuid; tipo uuid; documento uuid;
  tarea uuid; otra uuid; referencia uuid; alterna uuid; filas integer;
BEGIN
  IF EXISTS (SELECT FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname IN ('sigma_sec','sigma_core','sigma_audit')
      AND EXISTS (SELECT FROM unnest(p.proconfig) ajuste
        WHERE ajuste LIKE 'search_path=%public%' AND ajuste NOT LIKE '%, pg_temp')) THEN
    RAISE EXCEPTION 'Ruta de funciones heredadas con orden incorrecto';
  END IF;
  FOREACH cuenta IN ARRAY ARRAY['sigma_app','sigma_agent','sigma_auditor_ro'] LOOP
    IF has_column_privilege(cuenta,'sigma_sec.usuario','hash_credencial','SELECT')
      OR has_column_privilege(cuenta,'sigma_sec.usuario','mfa_secreto_cifrado','SELECT')
      OR has_column_privilege(cuenta,'sigma_sec.sesion_usuario','jti_hash','SELECT')
      OR has_schema_privilege(cuenta,'sigma_fase2','USAGE')
      OR EXISTS (SELECT FROM pg_class WHERE relnamespace='sigma_fase2'::regnamespace AND relkind='r'
        AND has_any_column_privilege(cuenta,oid,'SELECT,INSERT,UPDATE')) THEN
      RAISE EXCEPTION 'Exposición de material reservado a %',cuenta;
    END IF;
  END LOOP;
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'ACTA','RAS',current_date,'Prueba' FROM instancia org
      WHERE org.tipo='CONSEJO_UNIVERSITARIO' RETURNING id_acto_administrativo INTO acto;
  FOR i IN 1..5 LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES ('V','RAS'||i,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO titular;
    personas:=array_append(personas,titular);
  END LOOP;
  administradores:=ARRAY(SELECT fn_iniciar_administracion(acto,personas[1:2],
    ARRAY['prueba.1','prueba.2'],'ensayo',ARRAY[gen_random_uuid()::text,gen_random_uuid()::text]));
  INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad)
    VALUES(personas[3],'prueba.3','ensayo') RETURNING id_usuario INTO docente;
  INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad)
    VALUES(personas[4],'prueba.4','ensayo') RETURNING id_usuario INTO jefatura;
  INSERT INTO usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador)
    SELECT docente,id_rol_sistema,current_date,administradores[1] FROM rol_sistema WHERE codigo='ROLE_PROFESOR_ORDINARIO';
  INSERT INTO sesion_usuario(id_usuario,jti_hash,expira_en) VALUES
    (docente,repeat('3',64),now()+interval '10 minutes'),(jefatura,repeat('4',64),now()+interval '10 minutes'),
    (administradores[1],repeat('1',64),now()+interval '10 minutes');
  INSERT INTO tipo_recaudo(codigo,nombre) VALUES ('RAS','Prueba') RETURNING id_tipo_recaudo INTO tipo;
  FOR i IN 1..2 LOOP
    solicitante:=personas[i+2];
    INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
      VALUES(solicitante,'D'||i,'SOLICITUD_ASCENSO') RETURNING id_tramite INTO expediente;
    INSERT INTO recaudo_tramite(id_tramite,id_tipo_recaudo,nombre_archivo,uri_archivo,hash_sha256)
      VALUES(expediente,tipo,'prueba','urn:prueba',repeat(i::text,64)) RETURNING id_recaudo_tramite INTO titular;
    INSERT INTO trabajo_merito(id_tramite,titulo,resumen,modalidad,fecha_consignacion,uri_documento,
      hash_sha256,declaracion_originalidad)
      VALUES(expediente,'Prueba','Prueba','TRABAJO_ORIGINAL',current_date,'urn:prueba',repeat(i::text,64),true);
    INSERT INTO departamento_academico(codigo,nombre) VALUES('RAS'||i,'Prueba '||i)
      RETURNING id_departamento_academico INTO departamento;
    INSERT INTO area_conocimiento(id_departamento_academico,codigo,nombre)
      VALUES(departamento,'RAS'||i,'Prueba '||i) RETURNING id_area_conocimiento INTO area;
    INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
      VALUES(personas[5],'C'||i,'APERTURA_CONCURSO_OPOSICION') RETURNING id_tramite INTO apertura;
    INSERT INTO concurso_oposicion(id_tramite,id_area_conocimiento,id_dedicacion_ofertada,anio,
      numero_convocatoria,justificacion_necesidad) SELECT apertura,area,id_dedicacion,2026,i,'Ensayo'
      FROM dedicacion WHERE codigo='TC';
    IF i=1 THEN
      propio:=expediente; documento:=titular;
      INSERT INTO usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador,id_departamento_academico)
        SELECT jefatura,id_rol_sistema,current_date,administradores[1],departamento FROM rol_sistema
        WHERE codigo='ROLE_JEFE_DEPARTAMENTO';
    ELSE ajeno:=expediente; END IF;
  END LOOP;

  SET LOCAL ROLE sigma_app;
  PERFORM set_config('app.sesion_jti_hash','',true);
  IF EXISTS (SELECT id_usuario FROM usuario) THEN RAISE EXCEPTION 'Directorio sin sesión'; END IF;
  PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
  IF (SELECT count(id_usuario) FROM usuario)<>4 OR EXISTS (SELECT FROM tramite) THEN
    RAISE EXCEPTION 'Administración técnica fuera de alcance';
  END IF;
  PERFORM set_config('app.sesion_jti_hash',repeat('3',64),true);
  IF (SELECT count(id_usuario) FROM usuario)<>1 OR NOT EXISTS (SELECT FROM usuario WHERE id_usuario=docente)
    OR (SELECT count(*) FROM tramite)<>1 OR NOT EXISTS (SELECT FROM v_tramites_activos WHERE id_tramite=propio)
    OR (SELECT count(*) FROM recaudo_tramite)<>1 OR (SELECT count(*) FROM trabajo_merito)<>1 THEN
    RAISE EXCEPTION 'No se respetó el ámbito personal';
  END IF;
  UPDATE tramite SET observacion='Propia' WHERE id_tramite=propio;
  IF NOT FOUND THEN RAISE EXCEPTION 'No pudo actualizar su trámite'; END IF;
  UPDATE tramite SET observacion='Ajena' WHERE id_tramite=ajeno;
  IF FOUND THEN RAISE EXCEPTION 'Se modificó un trámite ajeno'; END IF;
  INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite) VALUES(personas[3],'P1','TRASLADO');
  BEGIN
    INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite) VALUES(personas[4],'P2','TRASLADO');
    RAISE EXCEPTION 'Alta de un trámite ajeno';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
      VALUES(personas[3],'P3','SOLICITUD_PERSONAL_ADMINISTRATIVO');
    RAISE EXCEPTION 'Alta reservada';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('app.sesion_jti_hash',repeat('4',64),true);
  IF (SELECT count(*) FROM tramite)<>1 OR NOT EXISTS (SELECT FROM tramite WHERE codigo_expediente='C1') THEN
    RAISE EXCEPTION 'La jefatura accede a un departamento distinto o pierde el suyo';
  END IF;

  PERFORM set_config('app.sesion_jti_hash','',true);
  SELECT e.ejecucion,e.referencia INTO STRICT tarea,referencia FROM fn_abrir_ejecucion(
    'VERIFICADOR_DE_RECAUDOS','recaudo',propio,'EVENTO',
    jsonb_build_object('idRecaudoTramite',documento,'numeroVersion',1),now()+interval '2 minutes') e;
  SELECT e.ejecucion,e.referencia INTO STRICT otra,alterna FROM fn_abrir_ejecucion(
    'ORQUESTADOR','ciclo',propio,'EVENTO','{"disparador":"EVENTO"}',now()+interval '2 minutes') e;
  SET LOCAL ROLE sigma_agent;
  IF has_any_column_privilege(current_user,'sigma_core.persona','SELECT')
    OR has_any_column_privilege(current_user,'sigma_core.decision_instancia','SELECT')
    OR has_column_privilege(current_user,'sigma_core.recaudo_tramite','uri_archivo','SELECT')
    OR EXISTS (SELECT FROM trabajo_merito) THEN RAISE EXCEPTION 'Lectura técnica excesiva'; END IF;
  PERFORM set_config('app.referencia_ejecucion',referencia::text,true);
  UPDATE trabajo_merito SET cumple_normas_apa=true;
  GET DIAGNOSTICS filas=ROW_COUNT;
  IF filas<>1 OR NOT EXISTS (SELECT FROM trabajo_merito WHERE id_tramite=propio)
    THEN RAISE EXCEPTION 'El verificador no quedó limitado al encargo'; END IF;
  UPDATE recaudo_tramite SET verificado=true,fecha_verificacion=now(),id_ejecucion_agente_auditor=tarea;
  GET DIAGNOSTICS filas=ROW_COUNT;
  IF filas<>1 THEN RAISE EXCEPTION 'No se limitó la verificación al documento'; END IF;
  BEGIN
    UPDATE recaudo_tramite SET id_ejecucion_agente_auditor=otra;
    RAISE EXCEPTION 'Se atribuyó otra ejecución';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM set_config('app.referencia_ejecucion',alterna::text,true);
  IF EXISTS (SELECT FROM trabajo_merito) OR EXISTS (SELECT FROM recaudo_tramite)
    THEN RAISE EXCEPTION 'El orquestador asumió las lecturas del verificador'; END IF;
  BEGIN
    INSERT INTO solicitud_intervencion_humana(id_ejecucion_agente,nombre_senal) VALUES(tarea,'prueba');
    RAISE EXCEPTION 'Se abrió una señal para otra tarea';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  INSERT INTO solicitud_intervencion_humana(id_ejecucion_agente,nombre_senal) VALUES(otra,'prueba');
  SET LOCAL ROLE sigma_app;
  UPDATE trabajo_merito SET titulo='Intenta cambiarlo';
  IF FOUND THEN RAISE EXCEPTION 'El trabajador modificó directamente el expediente'; END IF;
  SET LOCAL ROLE sigma_auditor_ro;
  IF (SELECT count(id_sesion_usuario) FROM sesion_usuario)<>3 OR (SELECT count(id_usuario) FROM usuario)<>4
    OR (SELECT count(*) FROM tramite)<>5 THEN RAISE EXCEPTION 'Auditor sin la proyección prevista'; END IF;
  RESET ROLE;
  PERFORM set_config('app.referencia_ejecucion','',true);
  INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad)
    VALUES(personas[5],'prueba.5','ensayo') RETURNING id_usuario INTO evaluador;
  INSERT INTO usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador)
    SELECT evaluador,id_rol_sistema,current_date,administradores[1] FROM rol_sistema WHERE codigo='ROLE_JURADO';
  INSERT INTO sesion_usuario(id_usuario,jti_hash,expira_en) VALUES(evaluador,repeat('5',64),now()+interval '10 minutes');
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'ACTA','RAS2',current_date,'Prueba' FROM instancia org
      WHERE org.tipo='CONSEJO_ACADEMICO' RETURNING id_acto_administrativo INTO acto;
  INSERT INTO jurado(id_trabajo_merito,id_acto_designacion,regimen)
    SELECT id_trabajo_merito,acto,'ASCENSO_RPA' FROM trabajo_merito WHERE id_tramite=propio
    RETURNING id_jurado INTO tribunal;
  INSERT INTO miembro_jurado(id_jurado,id_persona,id_categoria_escalafon,tipo,origen_designacion)
    SELECT tribunal,personas[5],id_categoria_escalafon,'PRINCIPAL','CA_DESDE_PROPUESTA_CAD'
      FROM categoria_escalafon WHERE codigo='ASISTENTE';
  SET LOCAL ROLE sigma_app;
  PERFORM set_config('app.sesion_jti_hash',repeat('5',64),true);
  IF (SELECT count(*) FROM tramite)<>1 OR NOT EXISTS (SELECT FROM trabajo_merito WHERE id_tramite=propio)
    THEN RAISE EXCEPTION 'El jurado no lee su único expediente'; END IF;
  UPDATE trabajo_merito SET titulo='Intenta cambiarlo';
  IF FOUND THEN RAISE EXCEPTION 'El jurado modificó el trabajo'; END IF;
  RESET ROLE;
  UPDATE miembro_jurado SET estado='EXCUSADO' WHERE id_jurado=tribunal;
  SET LOCAL ROLE sigma_app;
  IF EXISTS (SELECT FROM tramite) OR EXISTS (SELECT FROM trabajo_merito)
    THEN RAISE EXCEPTION 'El jurado excusado retuvo acceso'; END IF;
  RESET ROLE;
END;
$$;
ROLLBACK;

-- Una sesión de carga genuina verifica tanto el perímetro como los disparadores.
BEGIN;
SET LOCAL search_path=pg_catalog,sigma_core,sigma_sec,sigma_fase2,pg_temp;
SET LOCAL ROLE sigma_migrator;
SET LOCAL sigma.migration_mode='on';
DO $$
BEGIN
  BEGIN
    INSERT INTO factor_baremo(codigo,nombre,puntaje_maximo) VALUES('F','Prueba',5);
    RAISE EXCEPTION 'SET ROLE permitió una carga reservada';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END;
$$;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION sigma_migrator;
DO $$
DECLARE titular uuid; division uuid; campus uuid; unidad uuid; grupo uuid; serie uuid; clase uuid;
  plaza uuid; solicitud uuid; postulacion uuid; factor uuid; ordinario uuid;
BEGIN
  IF EXISTS (SELECT FROM pg_class c WHERE c.relnamespace='sigma_fase2'::regnamespace AND c.relkind='r'
    AND (NOT c.relrowsecurity OR NOT c.relforcerowsecurity OR NOT EXISTS (
      SELECT FROM pg_policy WHERE polrelid=c.oid AND polpermissive AND polname='carga_reservada')
      OR NOT EXISTS (SELECT FROM pg_policy WHERE polrelid=c.oid AND NOT polpermissive
        AND polname='p_fase2_deny_all'))) THEN RAISE EXCEPTION 'Políticas incompletas de Fase 2'; END IF;
  INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES ('V','CARGA','PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO titular;
  INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(titular,'RS','SOLICITUD_PERSONAL_ADMINISTRATIVO') RETURNING id_tramite INTO solicitud;
  INSERT INTO tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(titular,'RA','SOLICITUD_ASCENSO') RETURNING id_tramite INTO ordinario;
  INSERT INTO division_territorial(nivel,codigo,nombre) VALUES('ESTADO','PR','Prueba')
    RETURNING id_division_territorial INTO division;
  INSERT INTO sede(id_division_territorial,codigo,nombre) VALUES(division,'PR','Prueba') RETURNING id_sede INTO campus;
  INSERT INTO unidad_organizativa(id_sede,codigo,nombre,tipo) VALUES(campus,'PR','Prueba','RECTORADO')
    RETURNING id_unidad_organizativa INTO unidad;
  INSERT INTO grupo_ocupacional(codigo,nombre) VALUES('1','Prueba') RETURNING id_grupo_ocupacional INTO grupo;
  INSERT INTO serie_ocupacional(id_grupo_ocupacional,codigo,nombre) VALUES(grupo,'1','Prueba')
    RETURNING id_serie_ocupacional INTO serie;
  INSERT INTO nivel_tabulador_salarial(nivel_salarial,codigo_escala_ccu,tramo,descripcion)
    VALUES(1,'PR','APOYO','Prueba');
  INSERT INTO clase_cargo(id_serie_ocupacional,nivel_salarial,grado_correlativo,titulo_oficial_opsu,puntos_valoracion)
    VALUES(serie,1,'1','Prueba',1) RETURNING id_clase_cargo INTO clase;
  INSERT INTO plaza_rac(id_clase_cargo,id_unidad_organizativa,codigo_plaza,fecha_creacion)
    VALUES(clase,unidad,'PR',current_date) RETURNING id_plaza_rac INTO plaza;
  INSERT INTO empleado_administrativo(id_persona,codigo_empleado,tipo_personal,condicion,fecha_ingreso)
    VALUES(titular,'PR','ADMINISTRATIVO','FIJO',current_date);
  INSERT INTO asignacion_cargo(id_persona,id_plaza_rac,tipo_movimiento,fecha_inicio)
    VALUES(titular,plaza,'INGRESO',current_date);
  BEGIN
    INSERT INTO asignacion_cargo(id_persona,id_plaza_rac,tipo_movimiento,fecha_inicio)
      VALUES(titular,plaza,'INGRESO',current_date);
    RAISE EXCEPTION 'Plaza ocupada dos veces';
  EXCEPTION WHEN unique_violation THEN
    IF SQLERRM<>'La plaza ya tiene ocupante activo' THEN RAISE; END IF;
  END;
  INSERT INTO solicitud_personal(id_tramite,id_plaza_rac,motivo_vacante,fecha_comunicacion)
    VALUES(solicitud,plaza,'PROMOCION',current_date);
  INSERT INTO candidatura(id_tramite,id_persona,origen) VALUES(solicitud,titular,'RECLUTAMIENTO_EXTERNO')
    RETURNING id_candidatura INTO postulacion;
  INSERT INTO factor_baremo(codigo,nombre,puntaje_maximo) VALUES('F','Prueba',5) RETURNING id_factor_baremo INTO factor;
  INSERT INTO puntaje_baremo(id_candidatura,id_factor_baremo,puntaje) VALUES(postulacion,factor,4);
  BEGIN
    UPDATE puntaje_baremo SET puntaje=6 WHERE id_factor_baremo=factor;
    RAISE EXCEPTION 'Se superó el máximo del factor';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    UPDATE factor_baremo SET puntaje_maximo=3 WHERE id_factor_baremo=factor;
    RAISE EXCEPTION 'Se redujo el máximo por debajo del puntaje';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  PERFORM fn_abrir_ejecucion('ORQUESTADOR','carga',ordinario,'EVENTO','{"disparador":"EVENTO"}',now()+interval '1 minute');
  SET LOCAL sigma.migration_mode='off';
  IF EXISTS (SELECT FROM puntaje_baremo) OR EXISTS (SELECT FROM tramite)
    THEN RAISE EXCEPTION 'El dueño lee fuera de la ventana de carga'; END IF;
  BEGIN
    INSERT INTO factor_baremo(codigo,nombre,puntaje_maximo) VALUES('F2','Prueba',5);
    RAISE EXCEPTION 'Se escribió sin modo de carga';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM fn_abrir_ejecucion('ORQUESTADOR','sin-modo',ordinario,'EVENTO','{"disparador":"EVENTO"}',now()+interval '1 minute');
    RAISE EXCEPTION 'Apertura de ejecución fuera del modo de carga';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END;
$$;
ROLLBACK;
