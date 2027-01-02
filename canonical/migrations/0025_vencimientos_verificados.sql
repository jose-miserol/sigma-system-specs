-- sigma-migration: id=0025_vencimientos_verificados | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0025_vencimientos_verificados.sql
BEGIN;
SET LOCAL lock_timeout='5s';
-- El verificador contrasta el plazo oficial después del cálculo de suspensiones y prórrogas.
CREATE FUNCTION sigma_sec.fn_constatar_vencimiento(plazo uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,pg_temp SET timezone='America/Caracas' AS $$
DECLARE e ejecucion_agente:=fn_ejecucion_actual(); fecha date;
BEGIN
  IF NOT EXISTS (SELECT FROM agente WHERE id_agente=e.id_agente AND tipo='GESTOR_DE_PLAZOS')
    OR e.entrada->>'idPlazoTramite' IS DISTINCT FROM plazo::text
    OR (e.entrada->>'fechaCorte')::date IS DISTINCT FROM current_date THEN
    RAISE EXCEPTION 'El gestor debe comprobar el plazo asignado al corte' USING ERRCODE='42501';
  END IF;
  UPDATE sigma_core.plazo_tramite p SET estado='VENCIDO',id_ejecucion_agente=e.id_ejecucion_agente,
    updated_at=clock_timestamp() FROM sigma_core.regla_plazo r
    WHERE p.id_plazo_tramite=plazo AND p.id_tramite=e.id_tramite AND p.id_regla_plazo=r.id_regla_plazo
      AND r.activa AND p.estado IN ('EN_CURSO','VENCIDO') AND p.fecha_cumplimiento IS NULL
      AND p.fecha_vencimiento<current_date RETURNING p.fecha_vencimiento INTO STRICT fecha;
  PERFORM fn_finalizar_ejecucion(e.id_ejecucion_agente,'COMPLETADA',
    jsonb_build_object('idPlazoTramite',plazo,'vencido',true,'fechaVencimiento',fecha));
END;
$$;
ALTER FUNCTION sigma_sec.fn_constatar_vencimiento(uuid) OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_constatar_vencimiento(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_constatar_vencimiento(uuid) TO sigma_agent;

-- Servicio de estados. Nunca aceptar un destino ni una ratificación del llamante.
CREATE FUNCTION sigma_sec.fn_aplicar_vencimiento() RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp
SET timezone='America/Caracas' AS $$
DECLARE
  e ejecucion_agente:=fn_ejecucion_actual(); arista transicion_estado_permitida;
  expediente uuid:=e.id_tramite; plazo plazo_tramite; clave text:=e.entrada->>'transicionSolicitada';
  intento int; fallo uuid; vencimiento date; previa text; huella text; evento text;
  fecha_evento_nueva timestamptz; evento_id uuid:=gen_random_uuid();
BEGIN
  IF (fn_contexto_actual()).tipo_principal IS DISTINCT FROM 'WORKER'
     OR NOT EXISTS (SELECT FROM agente WHERE id_agente=e.id_agente AND tipo='ORQUESTADOR')
     OR clave IS NULL OR clave NOT IN ('ASC-T14','ASC-T15','CONV-T10','INSC-T11B')
     OR NOT EXISTS (SELECT FROM tramite WHERE id_tramite=expediente AND fecha_cierre IS NULL) THEN
    RAISE EXCEPTION 'La ejecución no puede aplicar esta transición' USING ERRCODE='42501';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(expediente::text,25));
  SELECT * INTO arista FROM transicion_estado_permitida
    WHERE split_part(base_normativa,' ',1)=clave AND activa AND NOT requiere_intervencion_humana FOR SHARE;
  IF NOT FOUND OR clave='INSC-T11B' THEN
    RAISE EXCEPTION 'Transición inactiva o sujeta a ratificación de DEC-05' USING ERRCODE='42501';
  END IF;
  SELECT p.* INTO STRICT plazo FROM plazo_tramite p JOIN regla_plazo r USING(id_regla_plazo)
    JOIN ejecucion_agente g ON g.id_ejecucion_agente=p.id_ejecucion_agente
    JOIN agente a ON a.id_agente=g.id_agente
    WHERE p.id_tramite=expediente AND p.id_plazo_tramite=(e.entrada->>'idPlazoTramite')::uuid
      AND r.activa AND r.tipo_tramite=arista.tipo_tramite
      AND r.codigo=CASE WHEN clave='CONV-T10' THEN 'PLAZO_ICO_APERTURA'
                        ELSE 'PLAZO_RPA_ART_67_IMPUGNACION_3DH' END
      AND p.estado='VENCIDO' AND p.fecha_vencimiento<current_date AND p.fecha_cumplimiento IS NULL
      AND g.id_tramite=expediente AND a.tipo='GESTOR_DE_PLAZOS' AND g.estado='COMPLETADA'
      AND g.entrada->>'idPlazoTramite'=p.id_plazo_tramite::text
      AND g.salida @> jsonb_build_object('vencido',true,'idPlazoTramite',p.id_plazo_tramite,
                                         'fechaVencimiento',p.fecha_vencimiento)
    FOR UPDATE OF p;
  IF clave='CONV-T10' THEN
    UPDATE concurso_oposicion SET estado=arista.estado_destino::public.estado_concurso_oposicion,
      updated_at=clock_timestamp() WHERE id_tramite=expediente AND estado='PUBLICADO'
      AND estado::text=arista.estado_origen AND fecha_fin_inscripcion=plazo.fecha_vencimiento;
    evento:='concurso.inscripciones_cerradas';
  ELSE
    SELECT w.numero_intento,v.id_veredicto,v.fecha_acta INTO STRICT intento,fallo,vencimiento
      FROM trabajo_merito w JOIN defensa d USING(id_trabajo_merito) JOIN veredicto v USING(id_defensa)
      WHERE w.id_tramite=expediente AND v.resultado='RECHAZADO'
        AND w.numero_intento=(SELECT max(numero_intento) FROM trabajo_merito WHERE id_tramite=expediente)
      ORDER BY d.fecha_hora_realizacion DESC NULLS LAST LIMIT 1 FOR UPDATE OF v;
    IF plazo.fecha_vencimiento<vencimiento
       OR EXISTS (SELECT FROM impugnacion_veredicto WHERE id_veredicto=fallo)
       OR (clave='ASC-T14' AND intento<>1) OR (clave='ASC-T15' AND (intento<>2 OR NOT EXISTS (
          SELECT FROM trabajo_merito anterior JOIN defensa da USING(id_trabajo_merito)
          JOIN veredicto va USING(id_defensa)
          LEFT JOIN impugnacion_veredicto recurso USING(id_veredicto)
          WHERE anterior.id_tramite=expediente AND anterior.numero_intento=1
            AND va.resultado='RECHAZADO' AND va.fecha_acta<=vencimiento
            AND (recurso.id_veredicto IS NULL OR recurso.decision='SIN_LUGAR')
       ))) THEN
      RAISE EXCEPTION 'El intento, el acta o la impugnación impiden la transición' USING ERRCODE='23514';
    END IF;
    evento:=CASE WHEN intento=1 THEN 'ascenso.habilitado_reintento' ELSE 'ascenso.negado_segundo_rechazo' END;
    UPDATE solicitud_ascenso SET estado=arista.estado_destino::public.estado_solicitud_ascenso,
      updated_at=clock_timestamp() WHERE id_tramite=expediente AND estado='RECHAZADA_POR_JURADO'
      AND estado::text=arista.estado_origen;
  END IF;
  IF NOT FOUND THEN RAISE EXCEPTION 'El estado o la fecha cambiaron' USING ERRCODE='23514'; END IF;
  -- Cada efecto declarado deja su evento. La alerta no impone una sanción.
  FOR k IN 1..(CASE WHEN clave='ASC-T15' THEN 2 ELSE 1 END) LOOP
  IF k=2 THEN
    evento:='ascenso.rechazos_pendientes_revision_disciplinaria';
    evento_id:=gen_random_uuid();
  END IF;
  SELECT row_hash INTO previa FROM sigma_audit.evento_tramite WHERE id_tramite=expediente
    ORDER BY fecha_evento DESC,id_evento_tramite DESC LIMIT 1;
  fecha_evento_nueva:=greatest(clock_timestamp(),fecha_evento_nueva+interval '1 microsecond');
  huella:=encode(sha256(convert_to(jsonb_build_array(previa,expediente,evento_id,e.id_ejecucion_agente,
    evento,arista.estado_origen,arista.estado_destino,plazo.id_plazo_tramite,extract(epoch FROM fecha_evento_nueva))::text,
    'UTF8')),'hex');
  INSERT INTO sigma_audit.evento_tramite(id_evento_tramite,id_tramite,tipo_actor,id_ejecucion_agente,
    tipo_evento,estado_anterior,estado_nuevo,detalle,prev_hash,row_hash,fecha_evento)
  VALUES(evento_id,expediente,'AGENTE',e.id_ejecucion_agente,evento,arista.estado_origen,
    arista.estado_destino,jsonb_build_object('idPlazoTramite',plazo.id_plazo_tramite),previa,huella,fecha_evento_nueva);
  END LOOP;
  PERFORM fn_finalizar_ejecucion(e.id_ejecucion_agente,'COMPLETADA',
    jsonb_build_object('transicion',clave,'idEventoTramite',evento_id,'estado',arista.estado_destino));
  RETURN arista.estado_destino;
END;
$$;
ALTER FUNCTION sigma_sec.fn_aplicar_vencimiento() OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_aplicar_vencimiento() FROM PUBLIC,sigma_agent;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_aplicar_vencimiento() TO sigma_app;
COMMIT;
