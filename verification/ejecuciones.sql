-- Alcance técnico y de solo lectura. No se muestran referencias de ejecución.
BEGIN;
DO $$
DECLARE persona uuid; tramite1 uuid; tramite2 uuid; reservado uuid; tarea uuid; credencial uuid; envio uuid;
  contexto sigma_sec.contexto_sesion;
BEGIN
  INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES ('V','TEC1','PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO persona;
  INSERT INTO sigma_core.tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(persona,'T1','SOLICITUD_ASCENSO') RETURNING id_tramite INTO tramite1;
  INSERT INTO sigma_core.tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(persona,'T2','INSCRIPCION_CONCURSO') RETURNING id_tramite INTO tramite2;
  INSERT INTO sigma_core.tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(persona,'T3','SOLICITUD_PERSONAL_ADMINISTRATIVO') RETURNING id_tramite INTO reservado;
  SET LOCAL ROLE sigma_app;
  BEGIN
    PERFORM sigma_sec.fn_abrir_ejecucion('ORQUESTADOR','excluido',reservado,'EVENTO',
      '{"disparador":"EVENTO"}',clock_timestamp()+interval '1 minute');
    RAISE EXCEPTION 'Se admitió un trámite reservado';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM sigma_sec.fn_abrir_ejecucion('CALCULADOR_DE_BAREMO','caso',tramite1,'EVENTO',
      '{"disparador":"EVENTO"}',clock_timestamp()+interval '1 minute');
    RAISE EXCEPTION 'Se habilitó una tarea reservada';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM sigma_sec.fn_abrir_ejecucion('ORQUESTADOR','sesion-vencida',tramite1,'EVENTO',
      '{"disparador":"EVENTO"}',clock_timestamp()-interval '1 minute');
    RAISE EXCEPTION 'Se aceptó una autorización vencida';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  SELECT ejecucion,referencia INTO STRICT tarea,credencial
  FROM sigma_sec.fn_abrir_ejecucion('ORQUESTADOR','caso',tramite1,'EVENTO',
      '{"disparador":"EVENTO"}',clock_timestamp()+interval '1 minute');
  SET LOCAL ROLE sigma_agent;
  IF EXISTS (SELECT FROM sigma_core.tramite)
      OR has_table_privilege(current_user,'sigma_sec.ejecucion_agente','INSERT,UPDATE')
      OR has_table_privilege(current_user,'sigma_sec.mensaje_agente','UPDATE,INSERT') THEN
    RAISE EXCEPTION 'Acceso técnico fuera de contexto';
  END IF;
  PERFORM set_config('app.referencia_ejecucion',gen_random_uuid()::text,true);
  IF EXISTS (SELECT FROM sigma_core.tramite) THEN RAISE EXCEPTION 'Acceso sin asignación'; END IF;
  PERFORM set_config('app.referencia_ejecucion',credencial::text,true);
  contexto:=sigma_sec.fn_contexto_actual();
  IF contexto.tipo_principal IS DISTINCT FROM 'AGENT' OR contexto.id_usuario IS NOT NULL
    OR contexto.rol_o_agente_activo IS DISTINCT FROM 'ORQUESTADOR'
    OR (SELECT count(*) FROM sigma_core.tramite)<>1 OR EXISTS (
      SELECT FROM sigma_core.tramite WHERE id_tramite=tramite2) THEN
    RAISE EXCEPTION 'Lectura de otro expediente o identidad incorrecta';
  END IF;
  envio:=sigma_sec.fn_enviar_mensaje('GESTOR_DE_PLAZOS','REQUEST','{"accion":"verificar"}');
  BEGIN
    PERFORM sigma_sec.fn_finalizar_ejecucion(gen_random_uuid(),'COMPLETADA','{}');
    RAISE EXCEPTION 'Finalizó otra tarea';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  SET LOCAL ROLE sigma_app;
  IF (sigma_sec.fn_contexto_actual()).tipo_principal IS DISTINCT FROM 'WORKER'
     OR (SELECT count(*) FROM sigma_core.tramite)<>1 THEN RAISE EXCEPTION 'Servicio sin alcance'; END IF;
  PERFORM sigma_sec.fn_finalizar_ejecucion(tarea,'COMPLETADA','{"eventos":1}');
  IF EXISTS (SELECT FROM sigma_core.tramite) THEN RAISE EXCEPTION 'Acceso después del cierre'; END IF;
  SET LOCAL ROLE sigma_auditor_ro;
  IF (SELECT count(*) FROM sigma_core.tramite)<>3
     OR has_table_privilege(current_user,'sigma_core.tramite','INSERT,UPDATE,DELETE,TRUNCATE') THEN
    RAISE EXCEPTION 'Auditor sin acceso de lectura o con privilegios excesivos';
  END IF;
  RESET ROLE;
  IF NOT EXISTS (SELECT FROM sigma_sec.mensaje_agente WHERE id_mensaje_agente=envio
      AND id_ejecucion_emisora=tarea) THEN RAISE EXCEPTION 'Mensaje sin emisor válido'; END IF;
END;
$$;
ROLLBACK;
