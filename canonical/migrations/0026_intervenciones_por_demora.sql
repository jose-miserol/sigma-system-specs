-- sigma-migration: id=0026_intervenciones_por_demora | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0026_intervenciones_por_demora.sql
BEGIN;
SET LOCAL lock_timeout='5s';
-- Las señales de demora son actuaciones sobre un incidente, nunca estados terminales.
-- Proteger también la decisión asociada contra cambios que eludan la función de respuesta.
CREATE FUNCTION sigma_core.fn_proteger_demora() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE protegidas text[]:=ARRAY['demora_deposito_ascenso','demora_mejoras_oposicion'];
  reservada boolean;
BEGIN
  IF current_user<>'sigma_migrator' THEN
    IF TG_TABLE_NAME='solicitud_intervencion_humana' THEN
      reservada:=(TG_OP<>'INSERT' AND OLD.nombre_senal=ANY(protegidas))
               OR (TG_OP<>'DELETE' AND NEW.nombre_senal=ANY(protegidas));
    ELSE
      reservada:=EXISTS (SELECT FROM solicitud_intervencion_humana i
        WHERE i.nombre_senal=ANY(protegidas)
          AND (i.id_intervencion_humana=OLD.id_intervencion_humana
            OR i.id_intervencion_humana=NEW.id_intervencion_humana));
    END IF;
    IF reservada THEN
      RAISE EXCEPTION 'La demora requiere una actuación controlada' USING ERRCODE='42501';
    END IF;
  END IF;
  IF TG_OP='DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_proteger_demora() OWNER TO sigma_migrator;
CREATE TRIGGER proteger_intervencion_demora BEFORE INSERT OR UPDATE OR DELETE
  ON sigma_core.solicitud_intervencion_humana FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_proteger_demora();
CREATE TRIGGER proteger_decision_demora BEFORE INSERT OR UPDATE OR DELETE
  ON sigma_core.decision_instancia FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_proteger_demora();

-- Un expediente sometido al Consejo se asigna a un usuario con los dos permisos.
CREATE FUNCTION sigma_sec.fn_responsable_demora(responsable uuid, asignacion uuid, expediente uuid) RETURNS boolean
LANGUAGE sql STABLE SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
  SELECT EXISTS (
    SELECT FROM usuario u JOIN usuario_rol ur USING(id_usuario)
      JOIN rol_sistema r USING(id_rol_sistema) JOIN rol_permiso rp USING(id_rol_sistema)
      JOIN permiso_sistema p USING(id_permiso_sistema)
    WHERE u.id_usuario=responsable AND u.activo AND ur.activo AND ur.fecha_asignacion<=current_date
      AND (u.bloqueado_hasta IS NULL OR u.bloqueado_hasta<=statement_timestamp())
      AND (asignacion IS NULL OR ur.id_usuario_rol=asignacion) AND r.codigo='ROLE_CONSEJO_UNIVERSITARIO'
      AND ur.id_unidad_organizativa IS NULL
      AND (num_nonnulls(ur.id_sede,ur.id_departamento_academico,ur.id_area_conocimiento)=0
        OR EXISTS (SELECT FROM (
          SELECT id_area_conocimiento FROM sigma_core.solicitud_ascenso WHERE id_tramite=expediente
          UNION ALL SELECT o.id_area_conocimiento FROM sigma_core.inscripcion_concurso i
            JOIN sigma_core.concurso_oposicion o ON o.id_tramite=i.id_tramite_concurso
            WHERE i.id_tramite=expediente
        ) fase JOIN sigma_core.area_conocimiento ar USING(id_area_conocimiento)
          JOIN sigma_core.departamento_academico d USING(id_departamento_academico)
          WHERE ar.id_area_conocimiento=ur.id_area_conocimiento
            OR d.id_departamento_academico=ur.id_departamento_academico OR d.id_sede=ur.id_sede))
      AND rp.activo AND p.codigo IN ('reglamento:resolver_no_previsto','hitl:responder_intervencion')
    GROUP BY ur.id_usuario_rol HAVING count(DISTINCT p.codigo)=2)
$$;
ALTER FUNCTION sigma_sec.fn_responsable_demora(uuid,uuid,uuid) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_responsable_demora(uuid,uuid,uuid) FROM PUBLIC;

CREATE FUNCTION sigma_sec.fn_plazo_demora(expediente uuid, lapso uuid)
RETURNS sigma_core.plazo_tramite LANGUAGE plpgsql
SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp AS $$
DECLARE p plazo_tramite; regla text;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended(expediente::text,25));
  SELECT t.* INTO STRICT p FROM plazo_tramite t JOIN tramite m USING(id_tramite)
    JOIN regla_plazo r ON r.id_regla_plazo=t.id_regla_plazo AND r.tipo_tramite=m.tipo_tramite
    JOIN ejecucion_agente g ON g.id_ejecucion_agente=t.id_ejecucion_agente
    JOIN agente a ON a.id_agente=g.id_agente
    WHERE t.id_tramite=expediente AND t.id_plazo_tramite=lapso AND m.fecha_cierre IS NULL
      AND r.activa AND r.codigo IN ('PLAZO_RPA_ART_70','PLAZO_RCO_DEFENSA')
      AND t.estado='VENCIDO' AND t.fecha_vencimiento<current_date AND t.fecha_cumplimiento IS NULL
      AND g.id_tramite=expediente AND a.tipo='GESTOR_DE_PLAZOS' AND g.estado='COMPLETADA'
      AND g.entrada->>'idPlazoTramite'=lapso::text
      AND g.salida @> jsonb_build_object('vencido',true,'idPlazoTramite',lapso,'fechaVencimiento',t.fecha_vencimiento)
    FOR UPDATE OF t FOR SHARE OF r;
  SELECT codigo INTO STRICT regla FROM regla_plazo WHERE id_regla_plazo=p.id_regla_plazo;
  IF regla='PLAZO_RPA_ART_70' THEN
    PERFORM FROM solicitud_ascenso WHERE id_tramite=expediente AND estado='APROBADA_POR_JURADO' FOR SHARE;
  ELSE
    PERFORM FROM inscripcion_concurso WHERE id_tramite=expediente AND estado='DEVUELTA_PARA_MEJORAS' FOR SHARE;
  END IF;
  IF NOT FOUND THEN RAISE EXCEPTION 'La demora no corresponde a la fase actual' USING ERRCODE='23514'; END IF;
  RETURN p;
END;
$$;
ALTER FUNCTION sigma_sec.fn_plazo_demora(uuid,uuid) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_plazo_demora(uuid,uuid) FROM PUBLIC;

CREATE FUNCTION sigma_sec.fn_abrir_demora(responsable uuid) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp
SET timezone='America/Caracas' AS $$
DECLARE
  e ejecucion_agente:=fn_ejecucion_actual(); p plazo_tramite; senal text; caso uuid; datos jsonb;
BEGIN
  IF (fn_contexto_actual()).tipo_principal IS DISTINCT FROM 'WORKER'
     OR NOT EXISTS (SELECT FROM agente WHERE id_agente=e.id_agente AND tipo='ORQUESTADOR')
     OR e.entrada ? 'transicionSolicitada' OR NOT fn_responsable_demora(responsable,NULL,e.id_tramite) THEN
    RAISE EXCEPTION 'Se requiere una ejecución del servicio y un responsable habilitado' USING ERRCODE='42501';
  END IF;
  p:=fn_plazo_demora(e.id_tramite,(e.entrada->>'idPlazoTramite')::uuid);
  SELECT CASE WHEN codigo='PLAZO_RPA_ART_70' THEN 'demora_deposito_ascenso'
              ELSE 'demora_mejoras_oposicion' END INTO STRICT senal
    FROM regla_plazo WHERE id_regla_plazo=p.id_regla_plazo;
  datos:=jsonb_build_object('idTramite',e.id_tramite,'idPlazoTramite',p.id_plazo_tramite,
                            'fechaVencimiento',p.fecha_vencimiento);
  -- Un cambio de responsable por pérdida de autoridad deja la señal anterior sin poder de respuesta.
  FOR caso IN SELECT i.id_intervencion_humana FROM solicitud_intervencion_humana i
    WHERE i.nombre_senal=senal AND i.payload_requerido=datos AND i.estado='PENDIENTE'
      AND NOT fn_responsable_demora(i.id_usuario_responsable,NULL,e.id_tramite) FOR UPDATE LOOP
    UPDATE solicitud_intervencion_humana SET estado='CANCELADA',updated_at=clock_timestamp(),
      observacion='Nueva asignación por pérdida de autoridad' WHERE id_intervencion_humana=caso;
    INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,id_ejecucion_agente,nombre_tabla,id_registro,operacion,datos_nuevos)
      VALUES('AGENTE',e.id_ejecucion_agente,'solicitud_intervencion_humana',caso::text,'UPDATE',
        datos||jsonb_build_object('estado','CANCELADA','causa','RESPONSABLE_SIN_AUTORIZACION'));
  END LOOP;
  IF EXISTS (SELECT FROM solicitud_intervencion_humana i WHERE i.nombre_senal=senal
       AND i.payload_requerido=datos AND i.estado IN ('PENDIENTE','RESPONDIDA')) THEN
    RAISE EXCEPTION 'La incidencia ya fue registrada' USING ERRCODE='23505';
  END IF;
  INSERT INTO solicitud_intervencion_humana(id_ejecucion_agente,id_usuario_responsable,nombre_senal,payload_requerido)
    VALUES(e.id_ejecucion_agente,responsable,senal,datos) RETURNING id_intervencion_humana INTO caso;
  INSERT INTO sigma_audit.auditoria_cambio(tipo_actor,id_ejecucion_agente,nombre_tabla,id_registro,operacion,datos_nuevos)
    VALUES('AGENTE',e.id_ejecucion_agente,'solicitud_intervencion_humana',caso::text,'INSERT',
      datos||jsonb_build_object('nombreSenal',senal,'idUsuarioResponsable',responsable,'estado','PENDIENTE'));
  PERFORM fn_finalizar_ejecucion(e.id_ejecucion_agente,'ESCALADA_A_HUMANO',
    jsonb_build_object('idIntervencionHumana',caso,'nombreSenal',senal));
  RETURN caso;
END;
$$;
ALTER FUNCTION sigma_sec.fn_abrir_demora(uuid) OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_abrir_demora(uuid) FROM PUBLIC,sigma_agent;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_abrir_demora(uuid) TO sigma_app;

-- La referencia al acto y la versión corresponden a la intervención, no a una sentencia del agente.
CREATE FUNCTION sigma_sec.fn_responder_demora(caso uuid, version_esperada timestamptz, senal text,
  lapso uuid, acto uuid, respuesta public.resultado_decision, motivo text, nueva_fecha date DEFAULT NULL)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp
SET timezone='America/Caracas' AS $$
DECLARE
  ctx contexto_sesion:=fn_contexto_actual(); i solicitud_intervencion_humana; expediente uuid; p plazo_tramite;
  pronunciamiento uuid; datos jsonb; etapa text; evento uuid:=gen_random_uuid(); anterior text;
  instante timestamptz; huella text;
BEGIN
  IF ctx.tipo_principal IS DISTINCT FROM 'HUMAN' OR ctx.rol_o_agente_activo IS DISTINCT FROM 'ROLE_CONSEJO_UNIVERSITARIO'
     OR ctx.id_usuario IS NULL THEN
    RAISE EXCEPTION 'Se requiere responsable del Consejo con ambos permisos' USING ERRCODE='42501';
  END IF;
  SELECT e.id_tramite INTO expediente FROM solicitud_intervencion_humana h
    JOIN ejecucion_agente e USING(id_ejecucion_agente)
    WHERE h.id_intervencion_humana=caso AND h.id_usuario_responsable=ctx.id_usuario;
  IF expediente IS NULL OR NOT fn_responsable_demora(ctx.id_usuario,ctx.id_usuario_rol,expediente) THEN
    RAISE EXCEPTION 'Intervención ajena o fuera de ámbito' USING ERRCODE='42501';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(expediente::text,25));
  SELECT * INTO i FROM solicitud_intervencion_humana WHERE id_intervencion_humana=caso
    AND id_usuario_responsable=ctx.id_usuario AND nombre_senal=senal
    AND nombre_senal IN ('demora_deposito_ascenso','demora_mejoras_oposicion') FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Intervención ajena o señal incorrecta' USING ERRCODE='42501'; END IF;
  IF i.estado<>'PENDIENTE' OR i.updated_at IS DISTINCT FROM version_esperada
     OR i.payload_requerido->>'idPlazoTramite' IS DISTINCT FROM lapso::text THEN
    RAISE EXCEPTION 'La intervención o su versión no coinciden' USING ERRCODE='23514';
  END IF;
  SELECT id_tramite INTO STRICT expediente FROM ejecucion_agente
    WHERE id_ejecucion_agente=i.id_ejecucion_agente AND estado='ESCALADA_A_HUMANO'
      AND salida->>'idIntervencionHumana'=caso::text;
  p:=fn_plazo_demora(expediente,lapso);
  IF i.payload_requerido->>'fechaVencimiento' IS DISTINCT FROM to_char(p.fecha_vencimiento,'YYYY-MM-DD')
     OR respuesta IS NULL OR coalesce(length(motivo),0) NOT BETWEEN 1 AND 400 OR btrim(motivo)=''
     OR NOT EXISTS (SELECT FROM acto_administrativo a JOIN instancia b USING(id_instancia)
       WHERE a.id_acto_administrativo=acto AND b.tipo='CONSEJO_UNIVERSITARIO' AND b.activa
         AND a.fecha_emision BETWEEN p.fecha_vencimiento AND current_date FOR SHARE OF a,b) THEN
    RAISE EXCEPTION 'Revisar el vencimiento, la motivación y el acto del Consejo' USING ERRCODE='23514';
  END IF;
  datos:=jsonb_build_object('idPlazoTramite',lapso,'actuacion','REGISTRAR_PRONUNCIAMIENTO');
  IF nueva_fecha IS NOT NULL THEN
    IF senal<>'demora_deposito_ascenso' OR respuesta<>'APROBADO' OR nueva_fecha<=current_date
       OR NOT isfinite(nueva_fecha) OR length(motivo)>300 THEN
      RAISE EXCEPTION 'Prórroga sin aprobación, fecha futura o supuesto aplicable' USING ERRCODE='23514';
    END IF;
    datos:=datos||jsonb_build_object('actuacion','PRORROGA_DOCUMENTADA','nuevaFechaVencimiento',nueva_fecha);
    UPDATE plazo_tramite SET estado='EN_CURSO', fecha_vencimiento=nueva_fecha,
      motivo_suspension_prorroga=motivo,id_acto_prorroga=acto,id_ejecucion_agente=NULL,
      updated_at=clock_timestamp() WHERE id_plazo_tramite=lapso;
    PERFORM fn_bitacora_admin(ctx.id_usuario,'plazo_tramite',lapso,i.payload_requerido,
      datos||jsonb_build_object('idActoProrroga',acto));
  END IF;
  UPDATE solicitud_intervencion_humana SET estado='RESPONDIDA',id_usuario_emisor=ctx.id_usuario,
    fecha_respuesta=clock_timestamp(),observacion=motivo,payload_respuesta=datos,
    updated_at=clock_timestamp() WHERE id_intervencion_humana=caso;
  INSERT INTO decision_instancia(id_tramite,id_intervencion_humana,id_acto_administrativo,
    secuencia,tipo_decision,resultado,observacion)
  SELECT expediente,caso,acto,coalesce(max(secuencia),0)+1,'RESOLUCION_CASO_NO_PREVISTO',respuesta,motivo
    FROM decision_instancia WHERE id_tramite=expediente RETURNING id_decision_instancia INTO pronunciamiento;
  datos:=datos||jsonb_build_object('idIntervencionHumana',caso,'idActoAdministrativo',acto,
    'idDecisionInstancia',pronunciamiento,'resultado',respuesta,'estado','RESPONDIDA');
  PERFORM fn_bitacora_admin(ctx.id_usuario,'solicitud_intervencion_humana',caso,i.payload_requerido,datos);
  PERFORM fn_bitacora_admin(ctx.id_usuario,'decision_instancia',pronunciamiento,NULL,datos);
  etapa:=CASE WHEN senal='demora_deposito_ascenso' THEN 'APROBADA_POR_JURADO' ELSE 'DEVUELTA_PARA_MEJORAS' END;
  SELECT row_hash,fecha_evento INTO anterior,instante FROM sigma_audit.evento_tramite
    WHERE id_tramite=expediente ORDER BY fecha_evento DESC,id_evento_tramite DESC LIMIT 1;
  instante:=greatest(clock_timestamp(),instante+interval '1 microsecond');
  huella:=encode(sha256(convert_to(jsonb_build_array(anterior,expediente,evento,ctx.id_usuario,
    'demora.respondida',etapa,etapa,datos,extract(epoch FROM instante))::text,'UTF8')),'hex');
  INSERT INTO sigma_audit.evento_tramite(id_evento_tramite,id_tramite,tipo_actor,id_usuario,
    tipo_evento,estado_anterior,estado_nuevo,detalle,prev_hash,row_hash,fecha_evento)
  VALUES(evento,expediente,'HUMANO',ctx.id_usuario,'demora.respondida',etapa,etapa,
         datos,anterior,huella,instante);
  RETURN pronunciamiento;
END;
$$;
ALTER FUNCTION sigma_sec.fn_responder_demora(uuid,timestamptz,text,uuid,uuid,public.resultado_decision,text,date) OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_responder_demora(uuid,timestamptz,text,uuid,uuid,public.resultado_decision,text,date) FROM PUBLIC,sigma_agent;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_responder_demora(uuid,timestamptz,text,uuid,uuid,public.resultado_decision,text,date) TO sigma_app;
COMMIT;
