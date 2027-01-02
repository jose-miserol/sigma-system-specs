-- sigma-migration: id=0031_vencimientos_acreditados | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0031_vencimientos_acreditados.sql
BEGIN;
SET LOCAL lock_timeout='5s';

-- RCO artículos 8 y 9, ICO normas 8 y 9 y pasos 5 a 8. La convocatoria comunica
-- la ventana. La cantidad histórica de PLAZO_ICO_APERTURA no determina las fechas.
-- El registro reservado apunta al aviso vigente y a su primera comprobación.
-- En una rectificación se conservan los eventos y las ejecuciones precedentes.
CREATE TABLE sigma_resguardo.ventana_inscripcion (
  id_tramite uuid PRIMARY KEY REFERENCES sigma_core.concurso_oposicion(id_tramite),
  id_plazo_tramite uuid NOT NULL REFERENCES sigma_core.plazo_tramite,
  id_evento_tramite uuid NOT NULL, fecha_evento timestamptz NOT NULL,
  id_ejecucion_agente uuid REFERENCES sigma_sec.ejecucion_agente,
  FOREIGN KEY (id_evento_tramite,fecha_evento) REFERENCES sigma_audit.evento_tramite
);
ALTER TABLE sigma_resguardo.ventana_inscripcion OWNER TO sigma_migrator;
REVOKE ALL ON sigma_resguardo.ventana_inscripcion FROM PUBLIC,sigma_app,sigma_agent;
GRANT SELECT ON sigma_resguardo.ventana_inscripcion TO sigma_auditor_ro,sigma_backup;

-- La comprobación previa evita que un dato del cliente produzca un error de conversión.
CREATE FUNCTION sigma_sec.fn_id_plazo_entrada(datos jsonb) RETURNS uuid
LANGUAGE plpgsql IMMUTABLE SET search_path=pg_catalog AS $$
BEGIN
  IF jsonb_typeof(datos->'idPlazoTramite') IS DISTINCT FROM 'string'
     OR datos->>'idPlazoTramite' !~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' THEN
    RAISE EXCEPTION 'Identificador de plazo inválido' USING ERRCODE='22023';
  END IF;
  RETURN (datos->>'idPlazoTramite')::uuid;
END;
$$;
ALTER FUNCTION sigma_sec.fn_id_plazo_entrada(jsonb) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_id_plazo_entrada(jsonb) FROM PUBLIC,sigma_agent,sigma_app;

-- Leer la última sanción del concurso, aun si la más reciente dejó de ser favorable.
-- Tanto al publicar como al vencer deben coincidir la convocatoria y el plazo.
CREATE FUNCTION sigma_sec.fn_datos_convocatoria(expediente uuid, lapso uuid) RETURNS jsonb
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,pg_temp AS $$
DECLARE datos jsonb;
BEGIN
  SELECT jsonb_build_object('idTramite',c.id_tramite,'idPlazoTramite',p.id_plazo_tramite,
      'idAreaConocimiento',c.id_area_conocimiento,'idDepartamentoAcademico',ar.id_departamento_academico,
      'anio',c.anio,'numeroConvocatoria',c.numero_convocatoria,
      'idDecisionInstancia',d.id_decision_instancia,'idActoAdministrativo',a.id_acto_administrativo,
      'fechaPublicacion',c.fecha_publicacion,'fechaAperturaInscripciones',c.fecha_inicio_inscripcion,
      'fechaCierreInscripciones',c.fecha_fin_inscripcion,'idReglaPlazo',r.id_regla_plazo,
      'origen','CONVOCATORIA_PUBLICADA','idActoProrroga',p.id_acto_prorroga)
    INTO datos FROM concurso_oposicion c JOIN area_conocimiento ar USING(id_area_conocimiento)
      JOIN plazo_tramite p USING(id_tramite) JOIN regla_plazo r USING(id_regla_plazo)
      JOIN decision_instancia d USING(id_tramite) JOIN acto_administrativo a ON a.id_acto_administrativo=d.id_acto_administrativo
      JOIN instancia i USING(id_instancia)
    WHERE c.id_tramite=expediente AND p.id_plazo_tramite=lapso
      AND c.estado IN ('EN_CONSEJO_UNIVERSITARIO','PUBLICADO')
      AND r.codigo='PLAZO_ICO_APERTURA' AND r.activa AND r.tipo_tramite=c.tipo_tramite
      AND p.estado IN ('EN_CURSO','VENCIDO') AND p.fecha_cumplimiento IS NULL
      AND p.fecha_inicio_computo=c.fecha_inicio_inscripcion AND p.fecha_vencimiento=c.fecha_fin_inscripcion
      AND isfinite(c.fecha_publicacion) AND isfinite(c.fecha_inicio_inscripcion) AND isfinite(c.fecha_fin_inscripcion)
      AND c.fecha_publicacion<=current_date AND c.fecha_publicacion<=c.fecha_inicio_inscripcion
      AND d.tipo_decision='SANCION_CONSEJO_UNIVERSITARIO' AND d.resultado='APROBADO'
      AND d.secuencia=(SELECT max(s.secuencia) FROM decision_instancia s
                       WHERE s.id_tramite=expediente AND s.tipo_decision=d.tipo_decision)
      AND i.tipo='CONSEJO_UNIVERSITARIO' AND i.activa AND isfinite(a.fecha_emision)
      AND a.fecha_emision<=c.fecha_publicacion
    FOR SHARE OF c,ar,p,r,d,a,i;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Falta una apertura aprobada o no coinciden las fechas comunicadas y el plazo'
      USING ERRCODE='23514';
  END IF;
  RETURN datos;
END;
$$;
ALTER FUNCTION sigma_sec.fn_datos_convocatoria(uuid,uuid) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_datos_convocatoria(uuid,uuid) FROM PUBLIC,sigma_agent,sigma_app;

CREATE FUNCTION sigma_sec.fn_acreditar_publicacion(expediente uuid, plazo uuid, medios text[]) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp
SET timezone='America/Caracas' AS $$
DECLARE ctx contexto_sesion:=fn_contexto_actual(); datos jsonb; vigente uuid; anterior text;
  instante timestamptz; evento uuid:=gen_random_uuid(); huella text; origen text;
BEGIN
  IF ctx.tipo_principal IS DISTINCT FROM 'HUMAN' OR ctx.rol_o_agente_activo<>'ROLE_JEFE_DEPARTAMENTO'
     OR ctx.ambito_tipo<>'DEPARTAMENTO' OR NOT EXISTS (
       SELECT FROM usuario_rol u JOIN rol_permiso g USING(id_rol_sistema) JOIN permiso_sistema p USING(id_permiso_sistema)
       WHERE u.id_usuario_rol=ctx.id_usuario_rol AND g.activo AND p.codigo='oposicion:publicar_convocatoria') THEN
    RAISE EXCEPTION 'Se requiere la jefatura del departamento convocante' USING ERRCODE='42501';
  END IF;
  IF coalesce(cardinality(medios),0)=0 OR array_ndims(medios)<>1 OR EXISTS (
       SELECT FROM unnest(medios) m WHERE fn_texto_administrativo(m) IS NULL) THEN
    RAISE EXCEPTION 'Faltan los medios de publicación' USING ERRCODE='22023';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(expediente::text,25));
  SELECT c.estado::text INTO origen FROM concurso_oposicion c JOIN area_conocimiento ar USING(id_area_conocimiento)
    JOIN tramite t USING(id_tramite) WHERE c.id_tramite=expediente AND ar.id_departamento_academico=ctx.ambito_id
    AND t.fecha_cierre IS NULL FOR UPDATE OF c;
  IF NOT FOUND THEN RAISE EXCEPTION 'Convocatoria fuera del ámbito' USING ERRCODE='42501'; END IF;
  datos:=jsonb_build_object('ventana',fn_datos_convocatoria(expediente,plazo),
    'idUsuarioRol',ctx.id_usuario_rol,'mediosPublicacion',medios);
  SELECT v.id_evento_tramite INTO vigente FROM sigma_resguardo.ventana_inscripcion v
    JOIN sigma_audit.evento_tramite a USING(id_evento_tramite,fecha_evento)
    WHERE v.id_tramite=expediente AND v.id_plazo_tramite=plazo AND a.detalle=datos FOR UPDATE OF v;
  IF FOUND THEN RETURN vigente; END IF;
  IF origen='EN_CONSEJO_UNIVERSITARIO' THEN
    UPDATE concurso_oposicion SET estado='PUBLICADO',updated_at=clock_timestamp() WHERE id_tramite=expediente;
  END IF;
  SELECT row_hash,fecha_evento INTO anterior,instante FROM sigma_audit.evento_tramite
    WHERE id_tramite=expediente ORDER BY fecha_evento DESC,id_evento_tramite DESC LIMIT 1;
  instante:=greatest(clock_timestamp(),instante+interval '1 microsecond');
  IF NOT isfinite(instante) THEN RAISE EXCEPTION 'Instante de evento no finito' USING ERRCODE='23514'; END IF;
  huella:=encode(sha256(convert_to(jsonb_build_array(anterior,expediente,evento,ctx.id_usuario,
    'concurso.publicado',origen,'PUBLICADO',datos,extract(epoch FROM instante))::text,'UTF8')),'hex');
  INSERT INTO sigma_audit.evento_tramite(id_evento_tramite,id_tramite,tipo_actor,id_usuario,
    tipo_evento,estado_anterior,estado_nuevo,detalle,prev_hash,row_hash,fecha_evento)
    VALUES(evento,expediente,'HUMANO',ctx.id_usuario,'concurso.publicado',origen,'PUBLICADO',
      datos,anterior,huella,instante);
  INSERT INTO sigma_resguardo.ventana_inscripcion(id_tramite,id_plazo_tramite,id_evento_tramite,fecha_evento)
    VALUES(expediente,plazo,evento,instante)
    ON CONFLICT(id_tramite) DO UPDATE SET id_plazo_tramite=excluded.id_plazo_tramite,
      id_evento_tramite=excluded.id_evento_tramite,fecha_evento=excluded.fecha_evento,id_ejecucion_agente=NULL;
  RETURN evento;
END;
$$;
ALTER FUNCTION sigma_sec.fn_acreditar_publicacion(uuid,uuid,text[]) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_acreditar_publicacion(uuid,uuid,text[]) FROM PUBLIC,sigma_agent;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_acreditar_publicacion(uuid,uuid,text[]) TO sigma_app;

-- Un aviso anterior no prueba una rectificación. El agente no puede proponer la ventana.
CREATE FUNCTION sigma_sec.fn_publicacion_vigente(expediente uuid, lapso uuid)
RETURNS sigma_resguardo.ventana_inscripcion LANGUAGE plpgsql SET search_path=pg_catalog,sigma_sec,pg_temp AS $$
DECLARE v sigma_resguardo.ventana_inscripcion; datos jsonb:=fn_datos_convocatoria(expediente,lapso);
BEGIN
  SELECT p.* INTO v FROM sigma_resguardo.ventana_inscripcion p
    JOIN sigma_audit.evento_tramite a USING(id_evento_tramite,fecha_evento)
    JOIN sigma_core.concurso_oposicion c ON c.id_tramite=p.id_tramite
    WHERE p.id_tramite=expediente AND p.id_plazo_tramite=lapso AND c.estado='PUBLICADO'
      AND a.id_tramite=expediente AND a.tipo_evento='concurso.publicado' AND a.detalle->'ventana'=datos
    FOR UPDATE OF p;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'El plazo carece de una publicación departamental vigente' USING ERRCODE='23514';
  END IF;
  RETURN v;
END;
$$;
ALTER FUNCTION sigma_sec.fn_publicacion_vigente(uuid,uuid) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_publicacion_vigente(uuid,uuid) FROM PUBLIC,sigma_agent,sigma_app;

-- Los permisos ordinarios de actualización no bastan para generar o sustituir estas evidencias.
CREATE FUNCTION sigma_core.fn_reservar_vencimiento() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $$
BEGIN
  RAISE EXCEPTION 'La operación requiere la función de publicación o vencimiento' USING ERRCODE='42501';
END;
$$;
ALTER FUNCTION sigma_core.fn_reservar_vencimiento() OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_core.fn_reservar_vencimiento() FROM PUBLIC,sigma_agent,sigma_app;
CREATE TRIGGER proteger_cierre_concurso BEFORE UPDATE OF estado ON sigma_core.concurso_oposicion
  FOR EACH ROW WHEN (current_user<>'sigma_migrator' AND NEW.estado IS DISTINCT FROM OLD.estado
    AND NEW.estado IN ('PUBLICADO','INSCRIPCIONES_CERRADAS')) EXECUTE FUNCTION sigma_core.fn_reservar_vencimiento();
CREATE TRIGGER proteger_alta_vencida BEFORE INSERT ON sigma_core.plazo_tramite
  FOR EACH ROW WHEN (current_user<>'sigma_migrator' AND NEW.estado='VENCIDO')
  EXECUTE FUNCTION sigma_core.fn_reservar_vencimiento();
CREATE TRIGGER proteger_constatacion BEFORE UPDATE ON sigma_core.plazo_tramite
  FOR EACH ROW WHEN (current_user<>'sigma_migrator' AND (OLD.estado='VENCIDO' OR NEW.estado='VENCIDO'))
  EXECUTE FUNCTION sigma_core.fn_reservar_vencimiento();
CREATE TRIGGER proteger_baja_vencida BEFORE DELETE ON sigma_core.plazo_tramite
  FOR EACH ROW WHEN (current_user<>'sigma_migrator' AND OLD.estado='VENCIDO')
  EXECUTE FUNCTION sigma_core.fn_reservar_vencimiento();
CREATE TRIGGER proteger_evento_concurso BEFORE INSERT ON sigma_audit.evento_tramite
  FOR EACH ROW WHEN (current_user<>'sigma_migrator' AND NEW.tipo_evento IN ('concurso.publicado','concurso.inscripciones_cerradas'))
  EXECUTE FUNCTION sigma_core.fn_reservar_vencimiento();

-- El gestor contrasta la fecha ya calculada. No recompone el calendario.
CREATE OR REPLACE FUNCTION sigma_sec.fn_constatar_vencimiento(plazo uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp
SET timezone='America/Caracas' AS $$
DECLARE e ejecucion_agente:=fn_ejecucion_actual(); corte date; p plazo_tramite; regla text;
  primera uuid; evidencia jsonb; aviso sigma_resguardo.ventana_inscripcion;
BEGIN
  IF NOT EXISTS (SELECT FROM agente WHERE id_agente=e.id_agente AND tipo='GESTOR_DE_PLAZOS') THEN
    RAISE EXCEPTION 'Se requiere la ejecución del gestor de plazos' USING ERRCODE='42501';
  END IF;
  IF jsonb_typeof(e.entrada->'fechaCorte') IS DISTINCT FROM 'string'
     OR e.entrada->>'fechaCorte' !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN
    RAISE EXCEPTION 'Fecha de corte inválida' USING ERRCODE='22023';
  END IF;
  BEGIN
    corte:=(e.entrada->>'fechaCorte')::date;
  EXCEPTION WHEN datetime_field_overflow OR invalid_datetime_format THEN
    RAISE EXCEPTION 'Fecha de corte inexistente' USING ERRCODE='22023';
  END;
  IF fn_id_plazo_entrada(e.entrada) IS DISTINCT FROM plazo OR corte<>current_date THEN
    RAISE EXCEPTION 'El gestor debe comprobar el plazo asignado al corte' USING ERRCODE='42501';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended(e.id_tramite::text,25));
  SELECT t.* INTO STRICT p FROM plazo_tramite t JOIN regla_plazo r USING(id_regla_plazo)
    JOIN tramite m ON m.id_tramite=t.id_tramite AND m.tipo_tramite=r.tipo_tramite
    WHERE t.id_plazo_tramite=plazo AND t.id_tramite=e.id_tramite AND m.fecha_cierre IS NULL
      AND r.activa AND t.estado IN ('EN_CURSO','VENCIDO') AND t.fecha_cumplimiento IS NULL
      AND isfinite(t.fecha_vencimiento) AND t.fecha_vencimiento<corte FOR UPDATE OF t FOR SHARE OF r;
  SELECT codigo INTO STRICT regla FROM regla_plazo WHERE id_regla_plazo=p.id_regla_plazo;
  IF regla='PLAZO_ICO_APERTURA' THEN
    aviso:=fn_publicacion_vigente(e.id_tramite,plazo);
  END IF;
  evidencia:=jsonb_build_object('idPlazoTramite',plazo,'vencido',true,'fechaVencimiento',p.fecha_vencimiento);
  IF p.estado='VENCIDO' AND p.id_ejecucion_agente IS NOT NULL THEN
    -- Un reintento no sustituye ni certifica por omisión una referencia histórica.
    SELECT g.id_ejecucion_agente INTO primera FROM ejecucion_agente g JOIN agente a USING(id_agente)
      WHERE g.id_ejecucion_agente=p.id_ejecucion_agente AND g.id_tramite=e.id_tramite
        AND g.estado='COMPLETADA' AND a.tipo='GESTOR_DE_PLAZOS'
        AND lower(g.entrada->>'idPlazoTramite')=plazo::text AND g.salida @> evidencia;
    IF NOT FOUND THEN RAISE EXCEPTION 'Revisar la constatación previa' USING ERRCODE='23514'; END IF;
  ELSE
    primera:=e.id_ejecucion_agente;
    UPDATE plazo_tramite SET estado='VENCIDO',id_ejecucion_agente=primera,
      updated_at=clock_timestamp() WHERE id_plazo_tramite=plazo;
    IF p.id_ejecucion_agente IS NOT NULL THEN
      evidencia:=evidencia||jsonb_build_object('idEjecucionAnterior',p.id_ejecucion_agente);
    END IF;
  END IF;
  IF aviso.id_evento_tramite IS NOT NULL THEN
    UPDATE sigma_resguardo.ventana_inscripcion SET id_ejecucion_agente=e.id_ejecucion_agente
      WHERE id_tramite=e.id_tramite AND id_ejecucion_agente IS NULL;
    evidencia:=evidencia||jsonb_build_object('idEventoPublicacion',aviso.id_evento_tramite);
  END IF;
  PERFORM fn_finalizar_ejecucion(e.id_ejecucion_agente,'COMPLETADA',
    evidencia||jsonb_build_object('idPrimeraConstatacion',primera));
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_aplicar_vencimiento() RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,sigma_sec,sigma_core,pg_temp
SET timezone='America/Caracas' AS $$
DECLARE
  e ejecucion_agente:=fn_ejecucion_actual(); arista transicion_estado_permitida;
  expediente uuid:=e.id_tramite; plazo plazo_tramite; clave text:=e.entrada->>'transicionSolicitada';
  intento int; fallo uuid; vencimiento date; previa text; huella text; evento text;
  lapso uuid; aviso sigma_resguardo.ventana_inscripcion; detalle_evento jsonb;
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
  lapso:=fn_id_plazo_entrada(e.entrada);
  SELECT p.* INTO STRICT plazo FROM plazo_tramite p JOIN regla_plazo r USING(id_regla_plazo)
    JOIN ejecucion_agente g ON g.id_ejecucion_agente=p.id_ejecucion_agente
    JOIN agente a ON a.id_agente=g.id_agente
    WHERE p.id_tramite=expediente AND p.id_plazo_tramite=lapso
      AND r.activa AND r.tipo_tramite=arista.tipo_tramite
      AND r.codigo=CASE WHEN clave='CONV-T10' THEN 'PLAZO_ICO_APERTURA'
                        ELSE 'PLAZO_RPA_ART_67_IMPUGNACION_3DH' END
      AND p.estado='VENCIDO' AND p.fecha_vencimiento<current_date AND p.fecha_cumplimiento IS NULL
      AND g.id_tramite=expediente AND a.tipo='GESTOR_DE_PLAZOS' AND g.estado='COMPLETADA'
      AND lower(g.entrada->>'idPlazoTramite')=p.id_plazo_tramite::text
      AND g.salida @> jsonb_build_object('vencido',true,'idPlazoTramite',p.id_plazo_tramite,
                                         'fechaVencimiento',p.fecha_vencimiento)
    FOR UPDATE OF p FOR SHARE OF r;
  detalle_evento:=jsonb_build_object('idPlazoTramite',lapso);
  IF clave='CONV-T10' THEN
    aviso:=fn_publicacion_vigente(expediente,lapso);
    IF NOT EXISTS (SELECT FROM ejecucion_agente g JOIN agente a USING(id_agente)
        WHERE g.id_ejecucion_agente=aviso.id_ejecucion_agente AND g.id_tramite=expediente
          AND a.tipo='GESTOR_DE_PLAZOS' AND g.estado='COMPLETADA'
          AND g.salida @> jsonb_build_object('idEventoPublicacion',aviso.id_evento_tramite,'vencido',true,
            'idPlazoTramite',lapso,'idPrimeraConstatacion',plazo.id_ejecucion_agente,
            'fechaVencimiento',plazo.fecha_vencimiento)) THEN
      RAISE EXCEPTION 'El gestor no ha verificado la publicación vigente' USING ERRCODE='23514';
    END IF;
    detalle_evento:=detalle_evento||jsonb_build_object('idEventoPublicacion',aviso.id_evento_tramite,
      'idEjecucionGestor',aviso.id_ejecucion_agente);
    UPDATE concurso_oposicion SET estado=arista.estado_destino::public.estado_concurso_oposicion,
      updated_at=clock_timestamp() WHERE id_tramite=expediente AND estado='PUBLICADO'
      AND estado::text=arista.estado_origen AND fecha_fin_inscripcion=plazo.fecha_vencimiento;
    evento:='concurso.inscripciones_cerradas';
  ELSE
    SELECT w.numero_intento,v.id_veredicto,v.fecha_acta INTO STRICT intento,fallo,vencimiento
      FROM trabajo_merito w JOIN defensa d USING(id_trabajo_merito) JOIN veredicto v USING(id_defensa)
      WHERE w.id_tramite=expediente AND d.vigente AND v.resultado='RECHAZADO'
        AND w.numero_intento=(SELECT max(numero_intento) FROM trabajo_merito WHERE id_tramite=expediente)
      ORDER BY d.fecha_hora_realizacion DESC NULLS LAST LIMIT 1 FOR UPDATE OF v;
    IF plazo.fecha_vencimiento<vencimiento
       OR EXISTS (SELECT FROM impugnacion_veredicto WHERE id_veredicto=fallo)
       OR (clave='ASC-T14' AND intento<>1) OR (clave='ASC-T15' AND (intento<>2 OR NOT EXISTS (
          SELECT FROM trabajo_merito anterior JOIN defensa da USING(id_trabajo_merito)
          JOIN veredicto va USING(id_defensa)
          LEFT JOIN impugnacion_veredicto recurso USING(id_veredicto)
          WHERE anterior.id_tramite=expediente AND anterior.numero_intento=1
            AND da.vigente AND va.resultado='RECHAZADO' AND va.fecha_acta<=vencimiento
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
    SELECT row_hash,fecha_evento INTO previa,fecha_evento_nueva FROM sigma_audit.evento_tramite WHERE id_tramite=expediente
      ORDER BY fecha_evento DESC,id_evento_tramite DESC LIMIT 1;
    fecha_evento_nueva:=greatest(clock_timestamp(),fecha_evento_nueva+interval '1 microsecond');
    IF NOT isfinite(fecha_evento_nueva) THEN RAISE EXCEPTION 'Instante de evento no finito' USING ERRCODE='23514'; END IF;
    huella:=encode(sha256(convert_to(jsonb_build_array(previa,expediente,evento_id,e.id_ejecucion_agente,
      evento,arista.estado_origen,arista.estado_destino,
      CASE WHEN clave='CONV-T10' THEN detalle_evento ELSE to_jsonb(plazo.id_plazo_tramite) END,
      extract(epoch FROM fecha_evento_nueva))::text,
      'UTF8')),'hex');
    INSERT INTO sigma_audit.evento_tramite(id_evento_tramite,id_tramite,tipo_actor,id_ejecucion_agente,
      tipo_evento,estado_anterior,estado_nuevo,detalle,prev_hash,row_hash,fecha_evento)
    VALUES(evento_id,expediente,'AGENTE',e.id_ejecucion_agente,evento,arista.estado_origen,
      arista.estado_destino,detalle_evento,previa,huella,fecha_evento_nueva);
  END LOOP;
  PERFORM fn_finalizar_ejecucion(e.id_ejecucion_agente,'COMPLETADA',
    jsonb_build_object('transicion',clave,'idEventoTramite',evento_id,'estado',arista.estado_destino));
  RETURN arista.estado_destino;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_abrir_demora(responsable uuid) RETURNS uuid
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
  p:=fn_plazo_demora(e.id_tramite,fn_id_plazo_entrada(e.entrada));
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

COMMIT;
