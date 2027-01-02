-- Verificación del ciclo de convocatoria y las fronteras del servicio.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
DO $$
DECLARE t uuid; dep uuid; area uuid; plazo uuid; sesion uuid; ciclo uuid; referencia uuid;
  nueva uuid; codigo text; resultado text; solicitante uuid; id_ejec uuid;
  acto uuid; personas uuid[]; admins uuid[]; jefe uuid; publicacion uuid; invalido jsonb;
  repetida uuid; segundo uuid; aviso timestamptz; anterior timestamptz:=now()+interval '1 day';
BEGIN
  INSERT INTO sigma_core.departamento_academico(codigo,nombre) VALUES ('TEST','Prueba')
    RETURNING id_departamento_academico INTO dep;
  INSERT INTO sigma_core.area_conocimiento(id_departamento_academico,codigo,nombre)
    VALUES(dep,'TE','Prueba') RETURNING id_area_conocimiento INTO area;
  INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
    VALUES ('V','TEC2','PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO solicitante;
  INSERT INTO sigma_core.acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'RESOLUCION','TC1',current_date-30,'Ensayo' FROM sigma_core.instancia
    WHERE tipo='CONSEJO_UNIVERSITARIO' RETURNING id_acto_administrativo INTO acto;
  FOR k IN 1..2 LOOP
    INSERT INTO sigma_core.persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','PC'||k,'PRUEBA','SINTETICA','FEMENINO') RETURNING id_persona INTO jefe;
    personas:=array_append(personas,jefe);
  END LOOP;
  admins:=ARRAY(SELECT sigma_sec.fn_iniciar_administracion(acto,personas,ARRAY['prueba.1','prueba.2'],
      'ensayo',ARRAY[gen_random_uuid()::text,gen_random_uuid()::text]));
  INSERT INTO sigma_sec.usuario(id_persona,nombre_usuario,proveedor_identidad)
    VALUES(solicitante,'prueba.3','ensayo') RETURNING id_usuario INTO jefe;
  INSERT INTO sigma_sec.usuario_rol(id_usuario,id_rol_sistema,fecha_asignacion,id_usuario_asignador,id_departamento_academico)
    SELECT jefe,id_rol_sistema,current_date,admins[1],dep FROM sigma_sec.rol_sistema r WHERE r.codigo='ROLE_JEFE_DEPARTAMENTO';
  PERFORM sigma_sec.fn_crear_sesion(jefe,repeat('1',64)::char(64),now()+interval '10 minutes');
  INSERT INTO sigma_core.tramite(id_persona_solicitante,codigo_expediente,tipo_tramite)
    VALUES(solicitante,'C1','APERTURA_CONCURSO_OPOSICION') RETURNING id_tramite INTO t;
  INSERT INTO sigma_core.concurso_oposicion(id_tramite,id_area_conocimiento,id_dedicacion_ofertada,
    anio,numero_convocatoria,justificacion_necesidad,fecha_publicacion,
    fecha_inicio_inscripcion,fecha_fin_inscripcion)
    SELECT t,area,id_dedicacion,2026,1,'Prueba',current_date-3,current_date-2,current_date-1
      FROM sigma_core.dedicacion d WHERE d.codigo='TC';
  FOREACH codigo IN ARRAY ARRAY['AVALADO_CONSEJO_DEPARTAMENTAL','EN_CONSEJO_ACADEMICO',
                                'EN_CONSEJO_UNIVERSITARIO'] LOOP
    UPDATE sigma_core.concurso_oposicion SET estado=codigo::public.estado_concurso_oposicion WHERE id_tramite=t;
  END LOOP;
  INSERT INTO sigma_core.plazo_tramite(id_tramite,id_regla_plazo,fecha_inicio_computo,fecha_vencimiento)
    SELECT t,id_regla_plazo,current_date-2,current_date-1 FROM sigma_core.regla_plazo r
      WHERE r.codigo='PLAZO_ICO_APERTURA' RETURNING id_plazo_tramite INTO plazo;
  -- El intervalo breve es una muestra, nunca un mínimo reglamentario.
  INSERT INTO sigma_audit.evento_tramite(id_tramite,tipo_actor,tipo_evento,estado_nuevo,row_hash,fecha_evento)
    VALUES(t,'SISTEMA','ensayo.previo','EN_CONSEJO_UNIVERSITARIO',repeat('a',64),anterior);
  SET LOCAL ROLE sigma_app;
  BEGIN
    PERFORM sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY['Cartelera']);
    RAISE EXCEPTION 'Se publicó sin jefatura de departamento';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
  BEGIN
    PERFORM sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY['Cartelera']);
    RAISE EXCEPTION 'Se publicó sin sanción del Consejo Universitario';
  EXCEPTION WHEN check_violation THEN NULL; END;
  RESET ROLE;
  INSERT INTO sigma_core.decision_instancia(id_tramite,id_acto_administrativo,secuencia,tipo_decision,resultado)
    VALUES(t,acto,1,'SANCION_CONSEJO_UNIVERSITARIO','APROBADO');
  SET LOCAL ROLE sigma_app;
  BEGIN
    PERFORM sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY[E' \t ']);
    RAISE EXCEPTION 'Se aceptó un medio vacío';
  EXCEPTION WHEN invalid_parameter_value THEN NULL; END;
  BEGIN
    UPDATE sigma_core.concurso_oposicion SET estado='PUBLICADO' WHERE id_tramite=t;
    RAISE EXCEPTION 'Se publicó por escritura directa';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  BEGIN
    UPDATE sigma_core.concurso_oposicion SET fecha_inicio_inscripcion=current_date-3 WHERE id_tramite=t;
    PERFORM sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY['Cartelera']);
    RAISE EXCEPTION 'Se publicó con fechas incompatibles';
  EXCEPTION WHEN check_violation THEN NULL; END;
  publicacion:=sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY['Cartelera']);
  IF sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY['Cartelera']) IS DISTINCT FROM publicacion THEN
    RAISE EXCEPTION 'Se duplicó la publicación';
  END IF;
  BEGIN
    UPDATE sigma_core.concurso_oposicion SET estado='INSCRIPCIONES_CERRADAS' WHERE id_tramite=t;
    RAISE EXCEPTION 'Se cerró por escritura directa';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  PERFORM set_config('app.sesion_jti_hash','',true);
  FOREACH invalido IN ARRAY ARRAY['null'::jsonb,'17'::jsonb,'"ayer"'::jsonb,'"2026-02-29"'::jsonb] LOOP
    SELECT e.referencia INTO STRICT nueva FROM sigma_sec.fn_abrir_ejecucion('GESTOR_DE_PLAZOS',
      'fecha'||invalido::text,t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',plazo,'fechaCorte',invalido),
      clock_timestamp()+interval '2 minutes') e;
    SET LOCAL ROLE sigma_agent;
    PERFORM set_config('app.referencia_ejecucion',nueva::text,true);
    BEGIN
      PERFORM sigma_sec.fn_constatar_vencimiento(plazo);
      RAISE EXCEPTION 'El gestor aceptó una fecha incorrecta';
    EXCEPTION WHEN invalid_parameter_value THEN NULL; END;
    SET LOCAL ROLE sigma_app;
  END LOOP;
  SELECT e.referencia INTO STRICT nueva FROM sigma_sec.fn_abrir_ejecucion('ORQUESTADOR','id erroneo',t,
    'PROGRAMADO',jsonb_build_object('idPlazoTramite',17,'transicionSolicitada','CONV-T10'),
    clock_timestamp()+interval '2 minutes') e;
  PERFORM set_config('app.referencia_ejecucion',nueva::text,true);
  BEGIN
    PERFORM sigma_sec.fn_aplicar_vencimiento();
    RAISE EXCEPTION 'El servicio aceptó un identificador de plazo inválido';
  EXCEPTION WHEN invalid_parameter_value THEN NULL; END;
  PERFORM set_config('app.referencia_ejecucion','',true);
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
  BEGIN
    RESET ROLE;
    UPDATE sigma_core.concurso_oposicion SET fecha_publicacion=NULL WHERE id_tramite=t;
    SET LOCAL ROLE sigma_agent;
    PERFORM sigma_sec.fn_constatar_vencimiento(plazo);
    RAISE EXCEPTION 'El gestor omitió la publicación';
  EXCEPTION WHEN check_violation THEN NULL; END;
  PERFORM sigma_sec.fn_constatar_vencimiento(plazo);
  SET LOCAL ROLE sigma_app;
  SELECT e.ejecucion,e.referencia INTO STRICT segundo,repetida FROM sigma_sec.fn_abrir_ejecucion(
    'GESTOR_DE_PLAZOS','segunda',t,'PROGRAMADO',jsonb_build_object('idPlazoTramite',plazo,
    'fechaCorte',current_date),clock_timestamp()+interval '2 minutes') e;
  IF current_setting('app.referencia_ejecucion',true) IS DISTINCT FROM sesion::text THEN
    RAISE EXCEPTION 'La apertura reemplazó el contexto previo';
  END IF;
  PERFORM set_config('app.referencia_ejecucion',repetida::text,true);
  SET LOCAL ROLE sigma_agent;
  BEGIN
    UPDATE sigma_core.plazo_tramite SET id_ejecucion_agente=segundo WHERE id_plazo_tramite=plazo;
    RAISE EXCEPTION 'El gestor sustituyó la primera constatación';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;
  PERFORM sigma_sec.fn_constatar_vencimiento(plazo);
  SET LOCAL ROLE sigma_app;
  PERFORM set_config('app.referencia_ejecucion',referencia::text,true);
  BEGIN
    UPDATE sigma_core.concurso_oposicion SET fecha_publicacion=current_date-4 WHERE id_tramite=t;
    PERFORM sigma_sec.fn_aplicar_vencimiento();
    RAISE EXCEPTION 'Se cerró con un aviso que no corresponde a la convocatoria';
  EXCEPTION WHEN check_violation THEN NULL; END;
  BEGIN
    PERFORM set_config('app.referencia_ejecucion','',true);
    PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
    PERFORM sigma_sec.fn_acreditar_publicacion(t,plazo,ARRAY['Boletín']);
    PERFORM set_config('app.sesion_jti_hash','',true);
    PERFORM set_config('app.referencia_ejecucion',referencia::text,true);
    PERFORM sigma_sec.fn_aplicar_vencimiento();
    RAISE EXCEPTION 'Se reutilizó la constatación de otro aviso';
  EXCEPTION WHEN check_violation THEN NULL; END;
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
  SELECT fecha_evento INTO STRICT aviso FROM sigma_audit.evento_tramite WHERE id_tramite=t
    AND id_evento_tramite=publicacion AND prev_hash=repeat('a',64) AND tipo_actor='HUMANO'
    AND id_usuario=jefe AND detalle->'ventana'->>'idActoAdministrativo'=acto::text;
  IF aviso<>anterior+interval '1 microsecond' OR NOT EXISTS (
    SELECT FROM sigma_audit.evento_tramite a JOIN sigma_audit.evento_tramite e ON e.prev_hash=a.row_hash
      WHERE a.id_evento_tramite=publicacion AND e.id_ejecucion_agente=ciclo
        AND e.fecha_evento=aviso+interval '1 microsecond' AND e.detalle->>'idEjecucionGestor'=id_ejec::text
        AND e.detalle->>'idEventoPublicacion'=publicacion::text) THEN
    RAISE EXCEPTION 'El evento previo, la hora o la constancia no coinciden';
  END IF;
  IF NOT EXISTS (SELECT FROM sigma_core.plazo_tramite WHERE id_plazo_tramite=plazo AND id_ejecucion_agente=id_ejec)
     OR (SELECT count(*) FROM sigma_sec.ejecucion_agente WHERE id_ejecucion_agente IN (segundo,id_ejec)
       AND estado='COMPLETADA' AND salida->>'idPrimeraConstatacion'=id_ejec::text)<>2 THEN
    RAISE EXCEPTION 'Se perdió la referencia inicial o el reintento';
  END IF;
  IF (SELECT count(*) FROM sigma_audit.evento_tramite WHERE id_tramite=t AND id_ejecucion_agente=ciclo
      AND tipo_evento='concurso.inscripciones_cerradas')<>1
    OR (SELECT count(*) FROM sigma_sec.ejecucion_agente WHERE id_ejecucion_agente IN (ciclo,id_ejec)
      AND estado='COMPLETADA')<>2 THEN RAISE EXCEPTION 'Evidencia incompleta'; END IF;
END;
$$;
ROLLBACK;
