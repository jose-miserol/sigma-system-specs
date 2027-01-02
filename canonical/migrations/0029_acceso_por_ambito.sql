-- sigma-migration: id=0029_acceso_por_ambito | class=TRANSACTIONAL | backward_compatible=false | loss_risk=LOW | recovery=canonical/migrations/0029_acceso_por_ambito.sql
BEGIN;
SET LOCAL lock_timeout='5s';

-- El ámbito de esta configuración es la base actual. Los tipos de public se
-- referencian por nombre cualificado y pg_temp queda al final de la búsqueda.
DO $$
DECLARE cuenta text;
BEGIN
  FOREACH cuenta IN ARRAY ARRAY['sigma_app','sigma_agent','sigma_auditor_ro','sigma_migrator'] LOOP
    EXECUTE format('ALTER ROLE %I IN DATABASE %I SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp',
                   cuenta,current_database());
  END LOOP;
END;
$$;

-- Ni el material de autenticación ni las huellas que identifican sesiones
-- forman parte del perfil de una cuenta o de su consulta de auditoría.
REVOKE SELECT ON sigma_sec.usuario FROM sigma_app,sigma_auditor_ro;
REVOKE SELECT ON sigma_sec.sesion_usuario FROM sigma_auditor_ro;
GRANT SELECT (id_usuario,id_persona,nombre_usuario,estado_cuenta,mfa_habilitado,
              activo,ultimo_acceso,created_at,updated_at)
  ON sigma_sec.usuario TO sigma_app,sigma_auditor_ro;
GRANT SELECT (id_sesion_usuario,id_usuario,emitida_en,expira_en,revocada_en,motivo_revocacion)
  ON sigma_sec.sesion_usuario TO sigma_auditor_ro;
-- La resolución de sesión corre como propietario y no entra en la política
-- de sigma_app. sesion_usuario y usuario_rol siguen sin acceso directo.
ALTER TABLE sigma_sec.usuario ENABLE ROW LEVEL SECURITY;
ALTER TABLE sigma_sec.usuario FORCE ROW LEVEL SECURITY;
CREATE POLICY gestion_cuentas ON sigma_sec.usuario FOR ALL TO sigma_migrator
  USING (true) WITH CHECK (true);
CREATE POLICY consulta_cuentas ON sigma_sec.usuario FOR SELECT TO sigma_auditor_ro USING (true);
CREATE FUNCTION sigma_sec.fn_consultar_directorio() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp AS $$
  SELECT EXISTS (SELECT FROM sigma_sec.fn_contexto_actual() c JOIN sigma_sec.usuario u USING(id_usuario)
    JOIN sigma_sec.usuario_rol r ON r.id_usuario_rol=c.id_usuario_rol AND r.id_usuario=u.id_usuario
    JOIN sigma_sec.rol_permiso g USING(id_rol_sistema)
    JOIN sigma_sec.permiso_sistema p USING(id_permiso_sistema)
    WHERE c.tipo_principal='HUMAN' AND c.rol_o_agente_activo='ROLE_ADMIN_SISTEMA'
      AND u.mfa_habilitado AND sigma_sec.fn_texto_administrativo(u.mfa_secreto_cifrado) IS NOT NULL
      AND g.activo AND p.codigo='rbac:gestionar_usuarios_roles')
$$;
ALTER FUNCTION sigma_sec.fn_consultar_directorio() OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_consultar_directorio() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_consultar_directorio() TO sigma_app;
CREATE POLICY perfil_o_administracion ON sigma_sec.usuario FOR SELECT TO sigma_app
  USING (id_usuario=(SELECT (sigma_sec.fn_contexto_actual()).id_usuario)
    OR (SELECT sigma_sec.fn_consultar_directorio()));

-- Las políticas restrictivas de 0010 siguen vigentes, incluso para el
-- propietario. La misma sesión debe identificarse y activar el modo de carga.
DO $$
DECLARE tabla name;
BEGIN
  FOR tabla IN SELECT tablename FROM pg_catalog.pg_tables WHERE schemaname='sigma_fase2' LOOP
    EXECUTE format($p$
      CREATE POLICY carga_reservada ON sigma_fase2.%I AS PERMISSIVE FOR ALL TO sigma_migrator
        USING (session_user='sigma_migrator' AND current_user='sigma_migrator'
               AND nullif(current_setting('sigma.migration_mode',true),'')='on')
        WITH CHECK (session_user='sigma_migrator' AND current_user='sigma_migrator'
                    AND nullif(current_setting('sigma.migration_mode',true),'')='on')
    $p$,tabla);
  END LOOP;
END;
$$;

-- Límite de visibilidad de cabeceras. La operación concreta requiere además
-- el permiso y la evidencia del contrato. La suplencia conserva su identidad.
CREATE FUNCTION sigma_sec.fn_alcance_tramite(expediente uuid, solicitante uuid,
  clase public.tipo_tramite, escritura boolean) RETURNS boolean
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp AS $$
DECLARE ctx sigma_sec.contexto_sesion:=sigma_sec.fn_contexto_actual();
  rol text:=ctx.rol_o_agente_activo; persona uuid; area uuid; fase text; permisos text[];
BEGIN
  IF ctx.tipo_principal IS DISTINCT FROM 'HUMAN' OR clase='SOLICITUD_PERSONAL_ADMINISTRATIVO'
     OR coalesce(nullif(current_setting('role',true),'none'),session_user)<>'sigma_app' THEN
    RETURN false;
  END IF;
  SELECT u.id_persona,array_agg(p.codigo) INTO persona,permisos
    FROM sigma_sec.usuario u JOIN sigma_sec.usuario_rol r USING(id_usuario)
    JOIN sigma_sec.rol_permiso g USING(id_rol_sistema)
    JOIN sigma_sec.permiso_sistema p USING(id_permiso_sistema)
    WHERE r.id_usuario_rol=ctx.id_usuario_rol AND u.id_usuario=ctx.id_usuario AND g.activo
    GROUP BY u.id_persona;
  IF NOT FOUND THEN RETURN false; END IF;
  -- El área del expediente prima sobre la adscripción actual del solicitante.
  IF clase='SOLICITUD_ASCENSO' THEN
    SELECT id_area_conocimiento,estado::text INTO area,fase FROM sigma_core.solicitud_ascenso
      WHERE id_tramite=expediente;
  ELSIF clase='APERTURA_CONCURSO_OPOSICION' THEN
    SELECT id_area_conocimiento,estado::text INTO area,fase FROM sigma_core.concurso_oposicion
      WHERE id_tramite=expediente;
  ELSIF clase='INSCRIPCION_CONCURSO' THEN
    SELECT c.id_area_conocimiento,i.estado::text INTO area,fase FROM sigma_core.inscripcion_concurso i
      JOIN sigma_core.concurso_oposicion c ON c.id_tramite=i.id_tramite_concurso
      WHERE i.id_tramite=expediente;
  END IF;
  IF ctx.ambito_tipo<>'GLOBAL' AND NOT EXISTS (
      SELECT FROM sigma_core.area_conocimiento a JOIN sigma_core.departamento_academico d
        USING(id_departamento_academico)
      WHERE (a.id_area_conocimiento=area OR (area IS NULL AND EXISTS (
        SELECT FROM sigma_core.adscripcion_departamento ad
        WHERE ad.id_area_conocimiento=a.id_area_conocimiento AND ad.id_persona=solicitante
          AND current_date BETWEEN ad.fecha_inicio AND coalesce(ad.fecha_fin,'infinity'::date))))
        AND CASE ctx.ambito_tipo WHEN 'AREA' THEN a.id_area_conocimiento=ctx.ambito_id
          WHEN 'DEPARTAMENTO' THEN d.id_departamento_academico=ctx.ambito_id
          WHEN 'SEDE' THEN d.id_sede=ctx.ambito_id ELSE false END) THEN
    RETURN false;
  END IF;

  IF rol IN ('ROLE_HONORARIO','ROLE_JUBILADO') THEN
    RETURN NOT escritura AND solicitante=persona AND 'expediente:consultar_historico'=ANY(permisos);
  ELSIF rol IN ('ROLE_PROFESOR_ORDINARIO','ROLE_PROFESOR_CONTRATADO','ROLE_AUXILIAR_ACADEMICO') THEN
    IF clase='EXPEDIENTE_DISCIPLINARIO' THEN
      RETURN NOT escritura AND 'disciplina:recibir_aviso_previo'=ANY(permisos) AND EXISTS (
        SELECT FROM sigma_core.falta_disciplinaria WHERE id_tramite=expediente AND id_persona=persona);
    END IF;
    RETURN solicitante=persona AND CASE clase
      WHEN 'SOLICITUD_ASCENSO' THEN 'ascenso:iniciar_solicitud'=ANY(permisos)
      WHEN 'TRASLADO' THEN 'escalafon:solicitar_traslado'=ANY(permisos)
      -- La petición de apertura del contratado no crea una convocatoria.
      WHEN 'INSCRIPCION_CONCURSO' THEN permisos && ARRAY['oposicion:inscribirse','oposicion:postular_auxiliar']
      ELSE false END;
  ELSIF rol IN ('ROLE_JURADO','ROLE_PRESIDENTE_JURADO','ROLE_PROFESOR_TUTOR') THEN
    RETURN NOT escritura AND EXISTS (
      SELECT FROM sigma_core.trabajo_merito t JOIN sigma_core.jurado j USING(id_trabajo_merito)
      JOIN sigma_core.miembro_jurado m USING(id_jurado)
      WHERE t.id_tramite=expediente AND m.id_persona=persona AND m.estado IN ('DESIGNADO','ACEPTADO')
        AND ((clase='SOLICITUD_ASCENSO' AND j.regimen='ASCENSO_RPA')
          OR (clase='INSCRIPCION_CONCURSO' AND j.regimen='OPOSICION_RCO'))
        AND CASE WHEN rol='ROLE_PROFESOR_TUTOR' THEN
          'oposicion:integrar_jurado_nato'=ANY(permisos) AND j.regimen='OPOSICION_RCO'
          AND m.tipo='PRINCIPAL' AND m.origen_designacion='TUTOR_NATO_OPOSICION'
          AND EXISTS (SELECT FROM sigma_core.tutoria_academica a
            WHERE a.id_tutoria_academica=t.id_tutoria_academica AND a.id_persona_tutor=persona
              AND a.id_persona_tutorado=solicitante AND a.fecha_designacion<=current_date
              AND (a.fecha_fin IS NULL OR a.fecha_fin>=current_date))
        ELSE 'jurado:acceder_trabajo'=ANY(permisos)
          AND (rol<>'ROLE_PRESIDENTE_JURADO' OR m.es_presidente) END);
  ELSIF rol IN ('ROLE_JEFE_AREA','ROLE_JEFE_DEPARTAMENTO','ROLE_CAD') THEN
    IF (rol='ROLE_JEFE_AREA' AND ctx.ambito_tipo<>'AREA')
       OR (rol<>'ROLE_JEFE_AREA' AND ctx.ambito_tipo<>'DEPARTAMENTO') THEN RETURN false; END IF;
    RETURN CASE clase
      WHEN 'SOLICITUD_ASCENSO' THEN permisos && ARRAY['ascenso:recibir_jefatura_area',
        'ascenso:recibir_trabajo','ascenso:emitir_acuerdo']
      WHEN 'APERTURA_CONCURSO_OPOSICION' THEN permisos && ARRAY['oposicion:proponer_apertura',
        'oposicion:autorizar_apertura']
      WHEN 'INSCRIPCION_CONCURSO' THEN permisos && ARRAY['oposicion:recibir_inscripciones',
        'oposicion:recibir_acta_deposito','oposicion:elaborar_cronograma']
      WHEN 'EXPEDIENTE_DISCIPLINARIO' THEN 'disciplina:reportar_falta_leve'=ANY(permisos)
        AND EXISTS (SELECT FROM sigma_core.falta_disciplinaria WHERE id_tramite=expediente AND gravedad='LEVE')
      ELSE false END;
  END IF;

  -- La señal nominativa acredita la remisión del expediente. La respuesta
  -- sigue sujeta a la función que comprueba la competencia y el acto.
  IF NOT escritura AND 'hitl:responder_intervencion'=ANY(permisos) AND EXISTS (
    SELECT FROM sigma_core.solicitud_intervencion_humana i
      JOIN sigma_sec.ejecucion_agente e USING(id_ejecucion_agente)
      WHERE e.id_tramite=expediente AND i.id_usuario_responsable=ctx.id_usuario AND i.estado='PENDIENTE'
        AND (i.nombre_senal NOT IN ('demora_deposito_ascenso','demora_mejoras_oposicion')
             OR rol='ROLE_CONSEJO_UNIVERSITARIO')) THEN RETURN true; END IF;
  RETURN CASE rol
    WHEN 'ROLE_UNIDAD_PUBLICACIONES' THEN 'ascenso:recibir_deposito_upp'=ANY(permisos) AND clase='SOLICITUD_ASCENSO'
      AND fase IN ('APROBADA_POR_JURADO','DEPOSITADA_PUBLICACIONES')
    WHEN 'ROLE_CONSEJO_ACADEMICO' THEN fase IN ('EN_CONSEJO_ACADEMICO','EN_IMPUGNACION_VEREDICTO')
    WHEN 'ROLE_CONSEJO_UNIVERSITARIO' THEN fase IN ('EN_CONSEJO_UNIVERSITARIO','UBICADA_POR_COMISION')
    WHEN 'ROLE_VICERRECTOR_ACADEMICO' THEN clase='SOLICITUD_ASCENSO'
      OR fase IN ('EN_CONSEJO_ACADEMICO','EN_CONSEJO_UNIVERSITARIO','TRABAJO_DEPOSITADO','UBICADA_POR_COMISION')
    WHEN 'ROLE_COMISION_CLASIFICADORA' THEN clase='TRASLADO'
      OR fase IN ('TRABAJO_DEPOSITADO','UBICADA_POR_COMISION')
    WHEN 'ROLE_RECTOR' THEN clase='EXPEDIENTE_DISCIPLINARIO' OR fase IN ('ASCENSO_SANCIONADO','INGRESO_SANCIONADO')
    WHEN 'ROLE_FORMULACION_PRESUPUESTO' THEN NOT escritura AND 'presupuesto:certificar_oposicion'=ANY(permisos)
      AND clase='APERTURA_CONCURSO_OPOSICION'
      AND fase='AVALADO_CONSEJO_DEPARTAMENTAL'
    ELSE false END;
END;
$$;
ALTER FUNCTION sigma_sec.fn_alcance_tramite(uuid,uuid,public.tipo_tramite,boolean) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_alcance_tramite(uuid,uuid,public.tipo_tramite,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_alcance_tramite(uuid,uuid,public.tipo_tramite,boolean) TO sigma_app;

-- Los trabajadores y agentes solo leen el expediente activo de su ejecución
-- mediante consulta_ejecucion. El propietario ejecuta las funciones delegadas.
ALTER POLICY p_tramite_select ON sigma_core.tramite TO sigma_app,sigma_migrator
  USING (sigma_sec.fn_alcance_tramite(id_tramite,id_persona_solicitante,tipo_tramite,false)
    OR (session_user='sigma_migrator' AND current_user='sigma_migrator'
        AND nullif(current_setting('sigma.migration_mode',true),'')='on'));
ALTER POLICY p_tramite_insert ON sigma_core.tramite TO sigma_app,sigma_migrator
  WITH CHECK (sigma_sec.fn_alcance_tramite(id_tramite,id_persona_solicitante,tipo_tramite,true)
    OR (session_user='sigma_migrator' AND current_user='sigma_migrator'
        AND nullif(current_setting('sigma.migration_mode',true),'')='on'));
ALTER POLICY p_tramite_update ON sigma_core.tramite TO sigma_app,sigma_migrator
  USING (sigma_sec.fn_alcance_tramite(id_tramite,id_persona_solicitante,tipo_tramite,true)
    OR (session_user='sigma_migrator' AND current_user='sigma_migrator'
        AND nullif(current_setting('sigma.migration_mode',true),'')='on'))
  WITH CHECK (sigma_sec.fn_alcance_tramite(id_tramite,id_persona_solicitante,tipo_tramite,true)
    OR (session_user='sigma_migrator' AND current_user='sigma_migrator'
        AND nullif(current_setting('sigma.migration_mode',true),'')='on'));
REVOKE UPDATE,DELETE ON sigma_core.tramite FROM sigma_app;
GRANT UPDATE (observacion,fecha_cierre,recaudos_traslado_completos,updated_at)
  ON sigma_core.tramite TO sigma_app;

-- La identidad técnica se resuelve desde la referencia opaca de 0024. Las
-- condiciones de la operación se cotejan con el encargo emitido por el servicio.
CREATE FUNCTION sigma_sec.fn_alcance_agente(agentes text[], expediente uuid DEFAULT NULL,
  ejecucion uuid DEFAULT NULL, datos jsonb DEFAULT '{}'::jsonb, titular uuid DEFAULT NULL) RETURNS boolean
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp AS $$
DECLARE ctx sigma_sec.contexto_sesion:=sigma_sec.fn_contexto_actual();
  tarea sigma_sec.ejecucion_agente;
BEGIN
  IF ctx.tipo_principal IS DISTINCT FROM 'AGENT' THEN RETURN false; END IF;
  tarea:=sigma_sec.fn_ejecucion_actual();
  RETURN ctx.rol_o_agente_activo=ANY(agentes)
    AND (ejecucion IS NULL OR ejecucion=tarea.id_ejecucion_agente)
    AND (expediente IS NULL OR expediente=tarea.id_tramite)
    AND (tarea.id_tramite IS NULL OR EXISTS (
      SELECT FROM sigma_core.tramite WHERE id_tramite=tarea.id_tramite
        AND (titular IS NULL OR id_persona_solicitante=titular)))
    AND tarea.entrada @> datos;
END;
$$;
ALTER FUNCTION sigma_sec.fn_alcance_agente(text[],uuid,uuid,jsonb,uuid) OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_sec.fn_alcance_agente(text[],uuid,uuid,jsonb,uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_alcance_agente(text[],uuid,uuid,jsonb,uuid) TO sigma_agent;

REVOKE SELECT ON ALL TABLES IN SCHEMA sigma_core FROM sigma_agent;
GRANT SELECT (id_tramite,tipo_tramite,fecha_apertura,fecha_cierre) ON sigma_core.tramite TO sigma_agent;
GRANT SELECT (id_recaudo_tramite,id_tramite,id_tipo_recaudo,numero_version,es_vigente,verificado)
  ON sigma_core.recaudo_tramite TO sigma_agent;
GRANT SELECT (id_trabajo_merito,id_tramite,hash_sha256,modalidad,fecha_consignacion)
  ON sigma_core.trabajo_merito TO sigma_agent;
GRANT SELECT (id_plazo_tramite,id_tramite,id_regla_plazo,fecha_inicio_computo,fecha_vencimiento,
  fecha_cumplimiento,estado,fecha_suspension,dias_suspendidos_acumulados) ON sigma_core.plazo_tramite TO sigma_agent;
GRANT SELECT (id_situacion_administrativa,id_persona,tipo,estado,fecha_inicio,fecha_fin_prevista,
  fecha_fin_real,computa_antiguedad_escalafon) ON sigma_core.situacion_administrativa TO sigma_agent;
GRANT SELECT (id_situacion_administrativa,tipo) ON sigma_core.excedencia TO sigma_agent;
GRANT SELECT (id_persona,id_dedicacion,fecha_inicio,fecha_fin) ON sigma_core.historial_dedicacion TO sigma_agent;
GRANT SELECT (id_persona_aspirante,id_persona_relacionada,causal,grado_parentesco)
  ON sigma_core.impedimento_persona TO sigma_agent;
GRANT SELECT (id_coleccion_normativa,codigo,reglamento_fuente,version_reglamento,hash_sha256,activa)
  ON sigma_core.coleccion_normativa TO sigma_agent;
GRANT SELECT ON sigma_core.dedicacion,sigma_core.regla_plazo,sigma_core.dia_no_habil,
  sigma_core.regla_ascenso,sigma_core.regla_ingreso_escalafon,sigma_core.requisito_recaudo TO sigma_agent;

-- Separar las lecturas del agente sin ampliar los privilegios de los demás
-- roles. El propietario resuelve las funciones de sesión y los vínculos de jurado.
DO $$
DECLARE tabla name;
BEGIN
  FOREACH tabla IN ARRAY ARRAY['recaudo_tramite','trabajo_merito','plazo_tramite',
    'situacion_administrativa','excedencia','historial_dedicacion','impedimento_persona','coleccion_normativa'] LOOP
    EXECUTE format('ALTER TABLE sigma_core.%I ENABLE ROW LEVEL SECURITY',tabla);
    EXECUTE format('ALTER TABLE sigma_core.%I FORCE ROW LEVEL SECURITY',tabla);
    EXECUTE format('CREATE POLICY servicio ON sigma_core.%I FOR ALL TO sigma_migrator USING (true) WITH CHECK (true)',tabla);
    EXECUTE format('CREATE POLICY auditor ON sigma_core.%I FOR SELECT TO sigma_auditor_ro USING (true)',tabla);
    IF tabla IN ('recaudo_tramite','trabajo_merito','plazo_tramite') THEN
      EXECUTE format($p$
        CREATE POLICY expediente ON sigma_core.%1$I FOR SELECT TO sigma_app
          USING (EXISTS (SELECT FROM sigma_core.tramite t WHERE t.id_tramite=%1$I.id_tramite))
      $p$,tabla);
      EXECUTE format($p$
        CREATE POLICY editar_expediente ON sigma_core.%1$I FOR ALL TO sigma_app
          USING (EXISTS (SELECT FROM sigma_core.tramite t WHERE t.id_tramite=%1$I.id_tramite
            AND sigma_sec.fn_alcance_tramite(t.id_tramite,t.id_persona_solicitante,t.tipo_tramite,true)
            AND (SELECT (sigma_sec.fn_contexto_actual()).rol_o_agente_activo)<>'ROLE_CONSEJO_UNIVERSITARIO'))
          WITH CHECK (EXISTS (SELECT FROM sigma_core.tramite t WHERE t.id_tramite=%1$I.id_tramite
            AND sigma_sec.fn_alcance_tramite(t.id_tramite,t.id_persona_solicitante,t.tipo_tramite,true)
            AND (SELECT (sigma_sec.fn_contexto_actual()).rol_o_agente_activo)<>'ROLE_CONSEJO_UNIVERSITARIO'))
      $p$,tabla);
    ELSE
      EXECUTE format('CREATE POLICY aplicacion ON sigma_core.%I FOR ALL TO sigma_app USING (true) WITH CHECK (true)',tabla);
    END IF;
  END LOOP;
END;
$$;

CREATE POLICY verificacion_recaudo ON sigma_core.recaudo_tramite FOR ALL TO sigma_agent
  USING (sigma_sec.fn_alcance_agente(ARRAY['VERIFICADOR_DE_RECAUDOS'],id_tramite,NULL,
    jsonb_build_object('idRecaudoTramite',id_recaudo_tramite,'numeroVersion',numero_version)))
  WITH CHECK (sigma_sec.fn_alcance_agente(ARRAY['VERIFICADOR_DE_RECAUDOS'],id_tramite,id_ejecucion_agente_auditor,
    jsonb_build_object('idRecaudoTramite',id_recaudo_tramite,'numeroVersion',numero_version)));
CREATE POLICY verificacion_trabajo ON sigma_core.trabajo_merito FOR ALL TO sigma_agent
  USING (sigma_sec.fn_alcance_agente(ARRAY['VERIFICADOR_DE_RECAUDOS'],id_tramite))
  WITH CHECK (sigma_sec.fn_alcance_agente(ARRAY['VERIFICADOR_DE_RECAUDOS'],id_tramite));
CREATE POLICY gestion_plazo ON sigma_core.plazo_tramite FOR ALL TO sigma_agent
  USING (sigma_sec.fn_alcance_agente(ARRAY['GESTOR_DE_PLAZOS'],id_tramite,NULL,
    jsonb_build_object('idPlazoTramite',id_plazo_tramite)))
  WITH CHECK (sigma_sec.fn_alcance_agente(ARRAY['GESTOR_DE_PLAZOS'],id_tramite,id_ejecucion_agente,
    jsonb_build_object('idPlazoTramite',id_plazo_tramite)));
CREATE POLICY calculo_situacion ON sigma_core.situacion_administrativa FOR SELECT TO sigma_agent
  USING (sigma_sec.fn_alcance_agente(ARRAY['CALCULADOR_DE_ANTIGUEDAD'],datos=>jsonb_build_object('idPersona',id_persona)));
CREATE POLICY calculo_excedencia ON sigma_core.excedencia FOR SELECT TO sigma_agent
  USING (EXISTS (SELECT FROM sigma_core.situacion_administrativa s
    WHERE s.id_situacion_administrativa=excedencia.id_situacion_administrativa));
CREATE POLICY calculo_dedicacion ON sigma_core.historial_dedicacion FOR SELECT TO sigma_agent
  USING (sigma_sec.fn_alcance_agente(ARRAY['CALCULADOR_DE_ANTIGUEDAD'],datos=>jsonb_build_object('idPersona',id_persona)));
CREATE POLICY comprobacion_jurado ON sigma_core.impedimento_persona FOR SELECT TO sigma_agent
  USING (sigma_sec.fn_alcance_agente(ARRAY['GESTOR_DE_JURADO'],datos=>jsonb_build_object(
    'idPersonaAspirante',id_persona_aspirante,'idPersonaCandidata',id_persona_relacionada)));
CREATE POLICY consulta_normativa ON sigma_core.coleccion_normativa FOR SELECT TO sigma_agent
  USING (activa AND sigma_sec.fn_alcance_agente(ARRAY['AUDITOR_NORMATIVO'],
    datos=>jsonb_build_object('idColeccionNormativa',id_coleccion_normativa)));

-- Los INSERT directos permitidos por 0015 se vinculan al agente y ejecución
-- en curso. Los demás roles conservan sus controles de origen y de trámite.
CREATE FUNCTION sigma_core.fn_autorizar_registro_agente() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,sigma_core,sigma_sec,pg_temp AS $$
DECLARE permitido boolean;
BEGIN
  IF current_user<>'sigma_agent' THEN RETURN NEW; END IF;
  CASE TG_TABLE_NAME
    WHEN 'solicitud_intervencion_humana' THEN
      permitido:=sigma_sec.fn_alcance_agente(ARRAY['ORQUESTADOR'],ejecucion=>NEW.id_ejecucion_agente);
    WHEN 'evento_tramite' THEN
      permitido:=NEW.id_ejecucion_agente IS NOT NULL AND sigma_sec.fn_alcance_agente(
        ARRAY['ORQUESTADOR'],NEW.id_tramite,NEW.id_ejecucion_agente);
    WHEN 'evidencia_normativa_ejecucion' THEN
      permitido:=sigma_sec.fn_alcance_agente(ARRAY['VERIFICADOR_DE_RECAUDOS','EVALUADOR_DE_ELEGIBILIDAD',
        'GESTOR_DE_JURADO','AUDITOR_NORMATIVO'],ejecucion=>NEW.id_ejecucion_agente);
    WHEN 'evaluacion_elegibilidad' THEN
      permitido:=NEW.id_ejecucion_agente IS NOT NULL AND sigma_sec.fn_alcance_agente(
        ARRAY['EVALUADOR_DE_ELEGIBILIDAD'],NULL,NEW.id_ejecucion_agente,
        jsonb_build_object('idPersona',NEW.id_persona,'fechaCorte',NEW.fecha_corte,'tipoProceso',NEW.tipo_proceso));
    WHEN 'notificacion' THEN
      permitido:=NEW.id_ejecucion_agente IS NOT NULL AND sigma_sec.fn_alcance_agente(
        ARRAY['NOTIFICADOR'],NEW.id_tramite,NEW.id_ejecucion_agente,
        jsonb_build_object('idPersonaDestinatario',NEW.id_persona_destinatario,'tipo',NEW.tipo,'canal',NEW.canal));
    WHEN 'falta_disciplinaria' THEN
      permitido:=sigma_sec.fn_alcance_agente(ARRAY['EVALUADOR_DE_ELEGIBILIDAD'],NEW.id_tramite,
        datos=>jsonb_build_object('idPersona',NEW.id_persona))
        OR (NEW.id_tramite IS NOT NULL AND sigma_sec.fn_alcance_agente(ARRAY['AUDITOR_NORMATIVO'],
          NEW.id_tramite,titular=>NEW.id_persona));
  END CASE;
  IF permitido IS NOT TRUE THEN
    RAISE EXCEPTION 'Registro ajeno al encargo del agente' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_autorizar_registro_agente() OWNER TO sigma_migrator;
REVOKE ALL ON FUNCTION sigma_core.fn_autorizar_registro_agente() FROM PUBLIC;
DO $$
DECLARE tabla regclass;
BEGIN
  FOREACH tabla IN ARRAY ARRAY['sigma_core.solicitud_intervencion_humana','sigma_audit.evento_tramite',
    'sigma_core.evidencia_normativa_ejecucion','sigma_core.evaluacion_elegibilidad',
    'sigma_core.notificacion','sigma_core.falta_disciplinaria']::regclass[] LOOP
    EXECUTE format('CREATE TRIGGER verificar_encargo BEFORE INSERT ON %s
                    FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_autorizar_registro_agente()',tabla);
  END LOOP;
END;
$$;

-- Mantener los tipos enumerados de public tras los objetos de la aplicación.
-- El esquema temporal no debe preceder a las tablas operativas.
ALTER FUNCTION sigma_core.fn_validate_composicion_jurado() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_impedimento_miembro_jurado() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_veredicto_oposicion_citas() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_veredicto_mayoria_votos() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_prevent_mutacion_defensa_o_jurado_con_veredicto() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_transicion_solicitud_ascenso() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_prevent_reuso_trabajo_merito() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_computo_antiguedad_situacion() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_permiso_licencia_antiguedad() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_enforce_excedencia_pasiva_limit() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_enforce_coleccion_normativa_inmutable() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_deposito_ejemplares() SET search_path=pg_catalog,sigma_core,public,pg_temp;
ALTER FUNCTION sigma_core.fn_validate_tramite_reclasificacion_depositos() SET search_path=pg_catalog,sigma_core,public,pg_temp;
COMMIT;
