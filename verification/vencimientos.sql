-- Verificación del ciclo de convocatoria y las fronteras del servicio.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
DO $$
DECLARE t uuid; dep uuid; area uuid; plazo uuid; sesion uuid; ciclo uuid; referencia uuid;
  nueva uuid; codigo text; resultado text; solicitante uuid; id_ejec uuid;
BEGIN
  INSERT INTO sigma_core.departamento_academico(codigo,nombre) VALUES ('TEST','Prueba')
    RETURNING id_departamento_academico INTO dep;
  INSERT INTO sigma_core.area_conocimiento(id_departamento_academico,codigo,nombre)
    VALUES(dep,'TE','Prueba') RETURNING id_area_conocimiento INTO area;
  INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES ('V','TEC2','PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO solicitante;
  INSERT INTO sigma_core.tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(solicitante,'C1','APERTURA_CONCURSO_OPOSICION') RETURNING id_tramite INTO t;
  INSERT INTO sigma_core.concurso_oposicion(id_tramite,id_area_conocimiento,id_dedicacion_ofertada,
    anio,numero_convocatoria,justificacion_necesidad,fecha_publicacion,
    fecha_inicio_inscripcion,fecha_fin_inscripcion)
    SELECT t,area,id_dedicacion,2026,1,'Prueba',current_date-26,current_date-25,current_date-1
      FROM sigma_core.dedicacion d WHERE d.codigo='TC';
  FOREACH codigo IN ARRAY ARRAY['AVALADO_CONSEJO_DEPARTAMENTAL','EN_CONSEJO_ACADEMICO',
                                'EN_CONSEJO_UNIVERSITARIO','PUBLICADO'] LOOP
    UPDATE sigma_core.concurso_oposicion SET estado=codigo::public.estado_concurso_oposicion WHERE id_tramite=t;
  END LOOP;
  INSERT INTO sigma_core.plazo_tramite(id_tramite,id_regla_plazo,fecha_inicio_computo,fecha_vencimiento)
    SELECT t,id_regla_plazo,current_date-25,current_date-1 FROM sigma_core.regla_plazo r
      WHERE r.codigo='PLAZO_ICO_APERTURA' RETURNING id_plazo_tramite INTO plazo;
  SET LOCAL ROLE sigma_app;
  SELECT e.ejecucion,e.referencia INTO STRICT id_ejec,sesion FROM sigma_sec.fn_abrir_ejecucion(
    'GESTOR_DE_PLAZOS','verificar',t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',plazo,
    'fechaCorte',current_date),clock_timestamp()+interval '2 minutes') e;
  SELECT e.ejecucion,e.referencia INTO STRICT ciclo,referencia FROM sigma_sec.fn_abrir_ejecucion(
    'ORQUESTADOR','aplicar',t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',plazo,
    'disparador','PROGRAMADO','transicionSolicitada','CONV-T10'),clock_timestamp()+interval '2 minutes') e;
  PERFORM set_config('app.referencia_ejecucion',referencia::text,true);
  BEGIN
    PERFORM sigma_sec.fn_aplicar_vencimiento();
    RAISE EXCEPTION 'El servicio omitió la confirmación del gestor';
  EXCEPTION WHEN no_data_found THEN NULL;
  END;
  SET LOCAL ROLE sigma_agent;
  IF has_function_privilege(current_user,'sigma_sec.fn_aplicar_vencimiento()','EXECUTE') THEN
    RAISE EXCEPTION 'El agente puede aplicar la transición directamente';
  END IF;
  PERFORM set_config('app.referencia_ejecucion',sesion::text,true);
  BEGIN
    PERFORM sigma_sec.fn_constatar_vencimiento(gen_random_uuid());
    RAISE EXCEPTION 'Se confirmó un plazo ajeno a la tarea';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  PERFORM sigma_sec.fn_constatar_vencimiento(plazo);
  SET LOCAL ROLE sigma_app;
  PERFORM set_config('app.referencia_ejecucion',referencia::text,true);
  resultado:=sigma_sec.fn_aplicar_vencimiento();
  IF resultado IS DISTINCT FROM 'INSCRIPCIONES_CERRADAS' THEN RAISE EXCEPTION 'Cierre inesperado'; END IF;
  BEGIN
    PERFORM sigma_sec.fn_aplicar_vencimiento();
    RAISE EXCEPTION 'Repetición de una tarea terminada';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  FOREACH codigo IN ARRAY ARRAY['INSC-T11B','ASC-T21'] LOOP
    SELECT e.referencia INTO STRICT nueva FROM sigma_sec.fn_abrir_ejecucion(
      'ORQUESTADOR',codigo,t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',plazo,
      'disparador','PROGRAMADO','transicionSolicitada',codigo),clock_timestamp()+interval '2 minutes') e;
    PERFORM set_config('app.referencia_ejecucion',nueva::text,true);
    BEGIN
      PERFORM sigma_sec.fn_aplicar_vencimiento();
      RAISE EXCEPTION 'El servicio aplicó una decisión pendiente o humana';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
  END LOOP;
  RESET ROLE;
  IF (SELECT count(*) FROM sigma_audit.evento_tramite WHERE id_tramite=t AND id_ejecucion_agente=ciclo
      AND tipo_evento='concurso.inscripciones_cerradas')<>1
    OR (SELECT count(*) FROM sigma_sec.ejecucion_agente WHERE id_ejecucion_agente IN (ciclo,id_ejec)
      AND estado='COMPLETADA')<>2 THEN RAISE EXCEPTION 'Evidencia incompleta'; END IF;
END;
$$;
ROLLBACK;
