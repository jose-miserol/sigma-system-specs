-- sigma-migration: id=0024_contexto_ejecuciones | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0024_contexto_ejecuciones.sql
BEGIN;
SET LOCAL lock_timeout='5s';
-- El registro de agentes describe la versión del contrato, no un modelo ni una credencial.
INSERT INTO sigma_sec.agente(codigo,nombre,tipo,version,activo)
SELECT tipo::text,replace(initcap(tipo::text),'_',' '),tipo,'1.0.0',tipo<>'CALCULADOR_DE_BAREMO'
FROM unnest(enum_range(NULL::public.tipo_agente)) tipo
ON CONFLICT (codigo) DO NOTHING;

-- Una referencia opaca por ejecución. La emite el servicio después de autenticar
-- certificado y token. Solo la huella queda persistida y caduca con la autorización.
CREATE TABLE sigma_resguardo.acceso_ejecucion (
  id_ejecucion_agente uuid PRIMARY KEY REFERENCES sigma_sec.ejecucion_agente,
  huella bytea UNIQUE NOT NULL, vence timestamptz NOT NULL,
  agente public.tipo_agente NOT NULL, corrida varchar(120) NOT NULL,
  UNIQUE(agente,corrida)
);
ALTER TABLE sigma_resguardo.acceso_ejecucion OWNER TO sigma_migrator;
REVOKE INSERT ON sigma_sec.ejecucion_agente,sigma_sec.mensaje_agente FROM sigma_agent;

CREATE FUNCTION sigma_sec.fn_abrir_ejecucion(tipo_agente public.tipo_agente, corrida text,
  expediente uuid, modo public.disparador_ejecucion, datos jsonb, vence timestamptz,
  padre uuid DEFAULT NULL)
RETURNS TABLE(ejecucion uuid, referencia uuid)
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE identidad uuid; referencia_anterior text:=current_setting('app.referencia_ejecucion',true);
BEGIN
  IF tipo_agente='CALCULADOR_DE_BAREMO' OR coalesce(length(btrim(corrida)),0) NOT BETWEEN 1 AND 120
     OR jsonb_typeof(datos) IS DISTINCT FROM 'object' OR datos='{}'::jsonb
     OR (expediente IS NULL AND tipo_agente NOT IN
         ('CALCULADOR_DE_ANTIGUEDAD','EVALUADOR_DE_ELEGIBILIDAD','AUDITOR_NORMATIVO','NOTIFICADOR'))
     OR vence IS NULL OR vence<=clock_timestamp() OR vence>clock_timestamp()+interval '300 seconds'
     OR (modo='DELEGACION' AND padre IS NULL)
     OR (padre IS NOT NULL AND NOT EXISTS (SELECT FROM ejecucion_agente e
         WHERE e.id_ejecucion_agente=padre AND e.id_tramite IS NOT DISTINCT FROM expediente)) THEN
    RAISE EXCEPTION 'La tarea no pertenece al contrato habilitado' USING ERRCODE='42501';
  END IF;
  SELECT a.id_agente INTO STRICT identidad FROM agente a WHERE a.activo
    AND a.codigo=tipo_agente::text AND a.tipo=tipo_agente;
  INSERT INTO ejecucion_agente(id_agente,id_tramite,id_ejecucion_padre,workflow_run_id,disparador,estado,entrada)
    VALUES(identidad,expediente,padre,corrida,modo,'EN_EJECUCION',datos)
    RETURNING id_ejecucion_agente INTO ejecucion;
  referencia:=gen_random_uuid();
  INSERT INTO sigma_resguardo.acceso_ejecucion VALUES
    (ejecucion,sha256(uuid_send(referencia)),vence,tipo_agente,corrida);
  IF expediente IS NOT NULL THEN
    PERFORM set_config('app.referencia_ejecucion',referencia::text,true);
    IF NOT EXISTS (SELECT FROM sigma_core.tramite t WHERE t.id_tramite=expediente
       AND t.fecha_cierre IS NULL AND t.tipo_tramite<>'SOLICITUD_PERSONAL_ADMINISTRATIVO') THEN
      RAISE EXCEPTION 'Expediente cerrado o sin acceso técnico' USING ERRCODE='42501';
    END IF;
    PERFORM set_config('app.referencia_ejecucion',coalesce(referencia_anterior,''),true);
  END IF;
  RETURN NEXT;
END;
$$;
ALTER FUNCTION sigma_sec.fn_abrir_ejecucion(public.tipo_agente,text,uuid,public.disparador_ejecucion,jsonb,timestamptz,uuid)
  OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_abrir_ejecucion(public.tipo_agente,text,uuid,public.disparador_ejecucion,jsonb,timestamptz,uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_abrir_ejecucion(public.tipo_agente,text,uuid,public.disparador_ejecucion,jsonb,timestamptz,uuid) TO sigma_app;

CREATE FUNCTION sigma_sec.fn_ejecucion_actual() RETURNS sigma_sec.ejecucion_agente
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE ref uuid; fila ejecucion_agente;
BEGIN
  ref:=nullif(current_setting('app.referencia_ejecucion',true),'')::uuid;
  IF ref IS NULL THEN RETURN NULL; END IF;
  SELECT e.* INTO fila FROM sigma_resguardo.acceso_ejecucion d
    JOIN ejecucion_agente e USING(id_ejecucion_agente) JOIN agente a USING(id_agente)
    WHERE d.huella=sha256(uuid_send(ref)) AND d.vence>statement_timestamp()
      AND e.estado='EN_EJECUCION' AND a.activo AND a.tipo=d.agente
      AND a.tipo<>'CALCULADOR_DE_BAREMO' AND d.corrida=e.workflow_run_id;
  RETURN fila;
EXCEPTION WHEN invalid_text_representation THEN RETURN NULL;
END;
$$;
ALTER FUNCTION sigma_sec.fn_ejecucion_actual() OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_ejecucion_actual() FROM PUBLIC;

CREATE OR REPLACE FUNCTION sigma_sec.fn_contexto_actual()
RETURNS sigma_sec.contexto_sesion LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE rol_bd text:=coalesce(nullif(current_setting('role',true),'none'),session_user);
  ctx contexto_sesion; tarea ejecucion_agente; asignacion uuid;
BEGIN
  IF rol_bd='sigma_auditor_ro' THEN
    RETURN ('AUDITOR',NULL,NULL,'sigma_auditor_ro','GLOBAL',NULL)::contexto_sesion;
  END IF;
  IF rol_bd='sigma_agent' OR nullif(current_setting('app.referencia_ejecucion',true),'') IS NOT NULL THEN
    IF rol_bd NOT IN ('sigma_agent','sigma_app') THEN RETURN NULL; END IF;
    tarea:=fn_ejecucion_actual();
    IF tarea.id_ejecucion_agente IS NULL THEN RETURN NULL; END IF;
    ctx.tipo_principal:=CASE WHEN rol_bd='sigma_agent' THEN 'AGENT' ELSE 'WORKER' END;
    SELECT tipo::text INTO ctx.rol_o_agente_activo FROM agente WHERE id_agente=tarea.id_agente;
    ctx.ambito_tipo:='TRAMITE';
    ctx.ambito_id:=tarea.id_tramite;
    RETURN ctx;
  END IF;
  asignacion:=nullif(current_setting('app.usuario_rol',true),'')::uuid;
  SELECT 'HUMAN',s.id_usuario,r.id_usuario_rol,rs.codigo,
      CASE WHEN r.id_sede IS NOT NULL THEN 'SEDE'
           WHEN r.id_departamento_academico IS NOT NULL THEN 'DEPARTAMENTO'
           WHEN r.id_area_conocimiento IS NOT NULL THEN 'AREA'
           WHEN r.id_unidad_organizativa IS NOT NULL THEN 'UNIDAD' ELSE 'GLOBAL' END,
      coalesce(r.id_sede,r.id_departamento_academico,r.id_area_conocimiento,r.id_unidad_organizativa)
    INTO STRICT ctx
    FROM sesion_usuario s JOIN usuario u USING(id_usuario) JOIN usuario_rol r USING(id_usuario)
    JOIN rol_sistema rs USING(id_rol_sistema)
    WHERE s.jti_hash=nullif(current_setting('app.sesion_jti_hash',true),'')
      AND s.revocada_en IS NULL AND s.emitida_en<=statement_timestamp() AND s.expira_en>statement_timestamp()
      AND u.activo AND (u.bloqueado_hasta IS NULL OR u.bloqueado_hasta<=statement_timestamp())
      AND r.activo AND r.fecha_asignacion<=current_date
      AND (asignacion IS NULL OR r.id_usuario_rol=asignacion)
      AND (r.es_principal OR EXISTS (
        SELECT FROM usuario_rol t JOIN usuario su USING(id_usuario)
        WHERE t.id_usuario=r.id_usuario_suplido AND t.id_rol_sistema=r.id_rol_sistema
          AND t.activo AND t.es_principal AND t.fecha_asignacion<=current_date AND su.activo
          AND (t.id_sede,t.id_departamento_academico,t.id_area_conocimiento,t.id_unidad_organizativa)
            IS NOT DISTINCT FROM (r.id_sede,r.id_departamento_academico,r.id_area_conocimiento,r.id_unidad_organizativa)));
  RETURN ctx;
EXCEPTION WHEN no_data_found OR too_many_rows OR invalid_text_representation THEN RETURN NULL;
END;
$$;

-- El auditor solo tiene SELECT. Ninguna identidad técnica se interpreta como usuario humano.
ALTER POLICY p_tramite_restrictive_ctx ON sigma_core.tramite
  USING ((SELECT (sigma_sec.fn_contexto_actual()).tipo_principal) IN ('HUMAN','AGENT','WORKER','AUDITOR')
     OR (session_user='sigma_migrator' AND current_user='sigma_migrator'
         AND nullif(current_setting('sigma.migration_mode',true),'')='on'));
CREATE POLICY consulta_auditor ON sigma_core.tramite FOR SELECT TO sigma_auditor_ro
  USING ((SELECT (sigma_sec.fn_contexto_actual()).tipo_principal)='AUDITOR');
CREATE POLICY consulta_ejecucion ON sigma_core.tramite FOR SELECT TO sigma_agent,sigma_app,sigma_migrator
  USING ((SELECT (sigma_sec.fn_contexto_actual()).tipo_principal) IN ('AGENT','WORKER')
     AND id_tramite=(SELECT (sigma_sec.fn_contexto_actual()).ambito_id)
     AND tipo_tramite<>'SOLICITUD_PERSONAL_ADMINISTRATIVO' AND fecha_cierre IS NULL);
CREATE FUNCTION sigma_sec.fn_finalizar_ejecucion(ejecucion uuid, estado_final public.estado_ejecucion_agente,
  resultado jsonb) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE tarea ejecucion_agente:=fn_ejecucion_actual();
BEGIN
  IF tarea.id_ejecucion_agente IS DISTINCT FROM ejecucion
      OR estado_final NOT IN ('COMPLETADA','FALLIDA','ESCALADA_A_HUMANO')
      OR jsonb_typeof(resultado) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'Finalización sin autorización o resultado' USING ERRCODE='42501';
  END IF;
  UPDATE ejecucion_agente SET estado=estado_final,salida=resultado,fecha_fin=clock_timestamp(),
    updated_at=clock_timestamp() WHERE id_ejecucion_agente=ejecucion AND estado='EN_EJECUCION';
  IF NOT FOUND THEN RAISE EXCEPTION 'Ejecución no vigente' USING ERRCODE='42501'; END IF;
END;
$$;
ALTER FUNCTION sigma_sec.fn_finalizar_ejecucion(uuid,public.estado_ejecucion_agente,jsonb) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_finalizar_ejecucion(uuid,public.estado_ejecucion_agente,jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_finalizar_ejecucion(uuid,public.estado_ejecucion_agente,jsonb)
  TO sigma_app,sigma_agent;

CREATE FUNCTION sigma_sec.fn_enviar_mensaje(receptor public.tipo_agente,
  accion public.performativa_mensaje, contenido jsonb) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE tarea ejecucion_agente:=fn_ejecucion_actual(); mensaje uuid;
BEGIN
  IF NOT EXISTS (SELECT FROM agente WHERE id_agente=tarea.id_agente AND tipo='ORQUESTADOR')
      OR receptor='CALCULADOR_DE_BAREMO' OR jsonb_typeof(contenido) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'Mensaje fuera del alcance de ejecución' USING ERRCODE='42501';
  END IF;
  PERFORM 1 FROM ejecucion_agente WHERE id_ejecucion_agente=tarea.id_ejecucion_agente
     AND estado='EN_EJECUCION' FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Ejecución cerrada' USING ERRCODE='42501'; END IF;
  INSERT INTO mensaje_agente(id_ejecucion_emisora,id_agente_receptor,performativa,contenido)
    SELECT tarea.id_ejecucion_agente,id_agente,accion,contenido FROM agente
    WHERE tipo=receptor AND codigo=receptor::text AND activo
    RETURNING id_mensaje_agente INTO STRICT mensaje;
  RETURN mensaje;
END;
$$;
ALTER FUNCTION sigma_sec.fn_enviar_mensaje(public.tipo_agente,public.performativa_mensaje,jsonb) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_enviar_mensaje(public.tipo_agente,public.performativa_mensaje,jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_enviar_mensaje(public.tipo_agente,public.performativa_mensaje,jsonb) TO sigma_agent;
COMMIT;
