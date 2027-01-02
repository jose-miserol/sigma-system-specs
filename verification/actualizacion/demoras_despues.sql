-- Aplicar después de todas las migraciones a la base sintética de demoras_antes_0014.sql.
BEGIN;
SET LOCAL search_path=sigma_core,sigma_sec,public;
SET LOCAL TIME ZONE 'America/Caracas';
DO $$
DECLARE usuario_prueba uuid; autorizado uuid; ref uuid; sesion text; ajena text; caso uuid; plazo uuid;
  admins uuid[]; titulares uuid[]; alterno uuid; externo uuid; bloqueado uuid; area_ajena uuid; rol uuid; propuesta uuid;
  t uuid; senal text; acto uuid; incorrecto uuid; version_actual timestamptz; respuesta uuid;
  fecha date; a uuid; etapa text; detalle jsonb; registro int;
BEGIN
  IF (SELECT count(*) FROM tramite WHERE codigo_expediente IN ('DM1','DM2'))<>2
    OR EXISTS (SELECT FROM transicion_estado_permitida WHERE base_normativa LIKE 'INSC-T03 %' AND activa) THEN
    RAISE EXCEPTION 'Faltan los expedientes históricos de prueba o se activó una decisión';
  END IF;
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'ACTA','ADMIN',current_date,'Ensayo' FROM instancia WHERE tipo='CONSEJO_UNIVERSITARIO'
    RETURNING id_acto_administrativo INTO acto;
  FOR j IN 1..2 LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','ADMIN'||j,'SINTETICA','PRUEBA','FEMENINO') RETURNING id_persona INTO a;
    titulares:=array_append(titulares,a);
  END LOOP;
  SELECT array_agg(s) INTO admins FROM fn_iniciar_administracion(acto,titulares,
    ARRAY['demora.a','demora.b'],'prueba',ARRAY[gen_random_uuid()::text,gen_random_uuid()::text]) s;
  SELECT id_rol_sistema INTO STRICT rol FROM rol_sistema WHERE codigo='ROLE_CONSEJO_UNIVERSITARIO';
  FOR j IN 1..2 LOOP
    PERFORM fn_crear_sesion(admins[j],repeat(j::text,64)::char(64),clock_timestamp()+interval '10 minutes');
  END LOOP;
  INSERT INTO area_conocimiento(id_departamento_academico,codigo,nombre)
    SELECT id_departamento_academico,'EX','Externa' FROM departamento_academico WHERE codigo='DM'
    RETURNING id_area_conocimiento INTO area_ajena;
  FOR j IN 1..4 LOOP
    INSERT INTO persona(tipo_documento,numero_documento,primer_nombre,primer_apellido,sexo)
      VALUES('V','DEMO'||j,'SINTETICA','PRUEBA','FEMENINO') RETURNING id_persona INTO a;
    INSERT INTO usuario(id_persona,nombre_usuario,proveedor_identidad)
      VALUES(a,'ensayo.'||j,'prueba') RETURNING id_usuario INTO usuario_prueba;
    SET LOCAL ROLE sigma_app;
    PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
    propuesta:=fn_asignar_rol(usuario_prueba,rol,'Prueba',area=>CASE WHEN j=3 THEN area_ajena END,acto=>acto);
    PERFORM set_config('app.sesion_jti_hash',repeat('2',64),true);
    PERFORM fn_aprobar_rol(usuario_prueba,propuesta,acto);
    RESET ROLE;
    IF j=3 THEN externo:=usuario_prueba; CONTINUE; END IF;
    IF j=4 THEN alterno:=usuario_prueba; bloqueado:=propuesta; CONTINUE; END IF;
    INSERT INTO sesion_usuario(id_usuario,jti_hash,expira_en)
      VALUES(usuario_prueba,encode(sha256(uuid_send(gen_random_uuid())),'hex'),now()+interval '10 minutes')
      RETURNING jti_hash INTO sesion;
    IF j=1 THEN ajena:=sesion; ELSE autorizado:=usuario_prueba; END IF;
  END LOOP;
  INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
    SELECT id_instancia,'ACTA','XX',current_date,'Ensayo' FROM instancia WHERE tipo='CONSEJO_ACADEMICO'
    RETURNING id_acto_administrativo INTO incorrecto;
  FOR k IN 1..2 LOOP
    INSERT INTO acto_administrativo(id_instancia,tipo_acto,numero,fecha_emision,asunto)
      SELECT id_instancia,'ACTA','DM'||k,current_date,'Ensayo' FROM instancia WHERE tipo='CONSEJO_UNIVERSITARIO'
      RETURNING id_acto_administrativo INTO acto;
    SELECT id_tramite,id_plazo_tramite INTO STRICT t,plazo FROM tramite JOIN plazo_tramite USING(id_tramite)
      WHERE codigo_expediente='DM'||k;
    PERFORM set_config('app.sesion_jti_hash','',true);
    SET LOCAL ROLE sigma_app;
    SELECT e.referencia INTO STRICT ref FROM fn_abrir_ejecucion('GESTOR_DE_PLAZOS','verifica'||k,t,'PROGRAMADO',
      jsonb_build_object('idPlazoTramite',plazo,'fechaCorte',current_date),now()+interval '2 minutes') e;
    SET LOCAL ROLE sigma_agent;
    PERFORM set_config('app.referencia_ejecucion',ref::text,true);
    PERFORM fn_constatar_vencimiento(plazo);
    SET LOCAL ROLE sigma_app;
    FOR n IN 1..2 LOOP
      SELECT e.referencia INTO STRICT ref FROM fn_abrir_ejecucion('ORQUESTADOR','demora'||k||n,t,'PROGRAMADO',
        jsonb_build_object('disparador','PROGRAMADO','idPlazoTramite',plazo),now()+interval '2 minutes') e;
      PERFORM set_config('app.referencia_ejecucion',ref::text,true);
      IF n=1 THEN
        BEGIN
          PERFORM fn_abrir_demora(gen_random_uuid());
          RAISE EXCEPTION 'Se asignó a una cuenta inexistente';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
        END;
        BEGIN
          PERFORM fn_abrir_demora(externo);
          RAISE EXCEPTION 'Se asignó una demora a otra área';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
        END;
        IF k=2 THEN
          caso:=fn_abrir_demora(alterno);
          PERFORM set_config('app.referencia_ejecucion','',true);
          PERFORM set_config('app.sesion_jti_hash',repeat('1',64),true);
          PERFORM fn_revocar_rol(alterno,bloqueado,'Traslado del responsable');
          PERFORM set_config('app.sesion_jti_hash','',true);
          SELECT e.referencia INTO STRICT ref FROM fn_abrir_ejecucion('ORQUESTADOR','reasignar',t,'PROGRAMADO',
            jsonb_build_object('disparador','PROGRAMADO','idPlazoTramite',plazo),now()+interval '2 minutes') e;
          PERFORM set_config('app.referencia_ejecucion',ref::text,true);
          PERFORM fn_abrir_demora(autorizado);
          IF NOT EXISTS (SELECT FROM solicitud_intervencion_humana
                        WHERE id_intervencion_humana=caso AND estado='CANCELADA') THEN
            RAISE EXCEPTION 'La señal anterior no se conservó como cancelada';
          END IF;
          SELECT id_intervencion_humana INTO STRICT caso FROM solicitud_intervencion_humana
            WHERE estado='PENDIENTE' AND id_usuario_responsable=autorizado;
        ELSE
          caso:=fn_abrir_demora(autorizado);
        END IF;
      ELSE
        BEGIN
          PERFORM fn_abrir_demora(autorizado);
          RAISE EXCEPTION 'Se duplicó la señal';
        EXCEPTION WHEN unique_violation THEN NULL;
        END;
      END IF;
    END LOOP;
    PERFORM set_config('app.referencia_ejecucion','',true);
    PERFORM set_config('app.sesion_jti_hash',ajena,true);
    SELECT updated_at,nombre_senal INTO STRICT version_actual,senal FROM solicitud_intervencion_humana
      WHERE id_intervencion_humana=caso AND estado='PENDIENTE' AND id_usuario_responsable=autorizado;
    IF senal<>(CASE WHEN k=1 THEN 'demora_deposito_ascenso' ELSE 'demora_mejoras_oposicion' END) THEN
      RAISE EXCEPTION 'Señal incorrecta';
    END IF;
    BEGIN
      PERFORM fn_responder_demora(caso,version_actual,senal,plazo,acto,'APROBADO','Prueba');
      RAISE EXCEPTION 'Se aceptó un consejero no asignado';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    PERFORM set_config('app.sesion_jti_hash',sesion,true);
    BEGIN
      UPDATE solicitud_intervencion_humana SET estado='CANCELADA' WHERE id_intervencion_humana=caso;
      RAISE EXCEPTION 'Se permitió cancelar la señal por escritura directa';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    FOR n IN 1..5 LOOP
      BEGIN
        PERFORM fn_responder_demora(caso,CASE WHEN n=1 THEN version_actual-interval '1 second' ELSE version_actual END,
          senal,CASE WHEN n=2 THEN gen_random_uuid() ELSE plazo END,CASE WHEN n=3 THEN incorrecto ELSE acto END,
          CASE WHEN k=1 AND n=4 THEN 'NEGADO' ELSE 'APROBADO' END::resultado_decision,
          'Prueba',CASE WHEN n=4 THEN current_date+10 WHEN n=5 THEN current_date END);
        RAISE EXCEPTION 'Se aceptó una respuesta incorrecta en el supuesto %',n;
      EXCEPTION WHEN check_violation THEN NULL;
      END;
    END LOOP;
    fecha:=CASE WHEN k=1 THEN current_date+10 END;
    respuesta:=fn_responder_demora(caso,version_actual,senal,plazo,acto,'APROBADO','Revisar la entrega',fecha);
    BEGIN
      PERFORM fn_responder_demora(caso,version_actual,senal,plazo,acto,'APROBADO','Repetir',fecha);
      RAISE EXCEPTION 'Se repitió la decisión';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
      UPDATE decision_instancia SET resultado='NEGADO' WHERE id_decision_instancia=respuesta;
      RAISE EXCEPTION 'Se alteró el pronunciamiento';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    RESET ROLE;
    SELECT i.payload_respuesta INTO STRICT detalle FROM solicitud_intervencion_humana i
      JOIN decision_instancia d USING(id_intervencion_humana) JOIN ejecucion_agente e USING(id_ejecucion_agente)
      WHERE i.id_intervencion_humana=caso AND i.estado='RESPONDIDA' AND i.id_usuario_emisor=autorizado
        AND d.id_decision_instancia=respuesta AND d.id_acto_administrativo=acto AND e.estado='ESCALADA_A_HUMANO';
    IF k=1 THEN
      SELECT estado::text INTO STRICT etapa FROM solicitud_ascenso WHERE id_tramite=t AND estado='APROBADA_POR_JURADO';
      PERFORM FROM plazo_tramite WHERE id_plazo_tramite=plazo AND estado='EN_CURSO'
        AND fecha_vencimiento=fecha AND id_acto_prorroga=acto AND detalle->>'actuacion'='PRORROGA_DOCUMENTADA';
    ELSE
      SELECT estado::text INTO STRICT etapa FROM inscripcion_concurso WHERE id_tramite=t AND estado='DEVUELTA_PARA_MEJORAS';
      PERFORM FROM plazo_tramite WHERE id_plazo_tramite=plazo AND estado='VENCIDO'
        AND id_acto_prorroga IS NULL AND detalle->>'actuacion'='REGISTRAR_PRONUNCIAMIENTO';
    END IF;
    IF NOT FOUND THEN RAISE EXCEPTION 'Cambio de plazo incorrecto'; END IF;
    SELECT count(*) INTO registro FROM sigma_audit.auditoria_cambio WHERE id_registro=caso::text;
    IF registro<>2 OR EXISTS (SELECT FROM veredicto) OR EXISTS (SELECT FROM sancion_disciplinaria)
       OR NOT EXISTS (SELECT FROM sigma_audit.evento_tramite WHERE id_tramite=t AND tipo_actor='HUMANO'
         AND estado_anterior=etapa AND estado_nuevo=etapa AND tipo_evento='demora.respondida') THEN
      RAISE EXCEPTION 'Evidencia o resultado incorrectos';
    END IF;
  END LOOP;
END;
$$;
ROLLBACK;
