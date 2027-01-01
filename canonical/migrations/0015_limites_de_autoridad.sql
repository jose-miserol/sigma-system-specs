-- sigma-migration: id=0015_limites_de_autoridad | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0015_limites_de_autoridad.sql
BEGIN;
SET LOCAL lock_timeout = '5s';
-- sigma-ux-api.md §5, BA-04. El agente no administra el catálogo de estados.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON
  sigma_core.decision_instancia, sigma_core.veredicto, sigma_core.voto_jurado,
  sigma_core.impugnacion_veredicto, sigma_core.acto_administrativo,
  sigma_core.sancion_disciplinaria, sigma_fase2.punto_cuenta, sigma_fase2.asignacion_cargo,
  sigma_core.transicion_estado_permitida FROM sigma_agent;

-- Límite común de escritura de los agentes iniciales (sigma-ux-api.md §5).
-- Los servicios identifican al agente por certificado y restringen cada operación.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON ALL TABLES IN SCHEMA sigma_core FROM sigma_agent;
GRANT INSERT ON sigma_sec.ejecucion_agente, sigma_sec.mensaje_agente,
  sigma_core.solicitud_intervencion_humana, sigma_core.evidencia_normativa_ejecucion,
  sigma_core.evaluacion_elegibilidad, sigma_core.notificacion TO sigma_agent;
GRANT INSERT (id_persona,id_tramite,gravedad,causal,descripcion,fecha_conocimiento)
  ON sigma_core.falta_disciplinaria TO sigma_agent;
GRANT UPDATE (id_ejecucion_agente_auditor,verificado,fecha_verificacion,observacion,es_vigente)
  ON sigma_core.recaudo_tramite TO sigma_agent;
GRANT UPDATE (cumple_normas_apa,es_reproduccion_publicacion_previa,
  es_producto_proyecto_institucional_obligatorio) ON sigma_core.trabajo_merito TO sigma_agent;
GRANT UPDATE (fecha_suspension,dias_suspendidos_acumulados,id_acto_prorroga,id_ejecucion_agente)
  ON sigma_core.plazo_tramite TO sigma_agent;

CREATE FUNCTION sigma_core.fn_limitar_registro_agente() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog AS $$
BEGIN
  IF current_user = 'sigma_agent' THEN
    IF TG_TABLE_NAME = 'solicitud_intervencion_humana' THEN
      IF NEW.estado <> 'PENDIENTE' OR NEW.id_usuario_emisor IS NOT NULL
         OR NEW.fecha_respuesta IS NOT NULL OR NEW.payload_respuesta IS NOT NULL THEN
        RAISE EXCEPTION 'El agente solo abre intervenciones pendientes';
      END IF;
    ELSIF TG_TABLE_NAME = 'evento_tramite' THEN
      IF NEW.tipo_actor <> 'AGENTE' THEN RAISE EXCEPTION 'Actor de evento inválido'; END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_core.fn_limitar_registro_agente() OWNER TO sigma_migrator;
CREATE TRIGGER limitar_intervencion BEFORE INSERT ON sigma_core.solicitud_intervencion_humana
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_limitar_registro_agente();
CREATE TRIGGER limitar_evento BEFORE INSERT ON sigma_audit.evento_tramite
  FOR EACH ROW EXECUTE FUNCTION sigma_core.fn_limitar_registro_agente();

-- HU-TR-01.2. Las cuentas de arranque y su acto provienen de la institución.
CREATE FUNCTION sigma_sec.fn_separar_administracion() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog AS $$
DECLARE admin_id uuid; codigo_rol text;
BEGIN
  SELECT codigo INTO STRICT codigo_rol FROM sigma_sec.rol_sistema
    WHERE id_rol_sistema=NEW.id_rol_sistema;
  IF TG_OP='UPDATE' AND (NEW.id_usuario<>OLD.id_usuario OR NEW.id_rol_sistema<>OLD.id_rol_sistema
      OR NEW.id_usuario_asignador IS DISTINCT FROM OLD.id_usuario_asignador) THEN
    RAISE EXCEPTION 'Revocar y crear una asignación nueva para cambiar titular, rol o emisor';
  END IF;
  IF NEW.id_usuario_asignador IS NULL AND
     (TG_OP = 'INSERT' OR OLD.id_usuario_asignador IS NOT NULL) THEN
    IF NOT (TG_OP = 'INSERT' AND current_user = session_user
       AND current_user IN ('postgres','sigma_migrator')
       AND EXISTS (SELECT FROM sigma_core.acto_administrativo a
         JOIN sigma_core.instancia i USING(id_instancia)
         WHERE a.id_acto_administrativo=NEW.id_acto_autorizacion AND i.tipo='CONSEJO_UNIVERSITARIO')
       AND NOT EXISTS (SELECT FROM sigma_sec.usuario_rol WHERE id_usuario_asignador IS NOT NULL)
       AND EXISTS
       (SELECT FROM sigma_sec.rol_sistema WHERE id_rol_sistema = NEW.id_rol_sistema
         AND codigo = 'ROLE_ADMIN_SISTEMA')) THEN
      RAISE EXCEPTION 'Asignador obligatorio fuera de la siembra inicial';
    END IF;
  END IF;
  IF NEW.id_usuario_asignador IS NOT NULL AND NEW.fecha_revocacion IS NULL THEN
    IF TG_OP='INSERT' AND NOT EXISTS (
      SELECT FROM sigma_sec.usuario_rol a JOIN sigma_sec.rol_sistema r USING(id_rol_sistema)
      JOIN sigma_sec.usuario u USING(id_usuario)
      WHERE a.id_usuario=NEW.id_usuario_asignador AND a.activo AND u.activo
        AND r.codigo='ROLE_ADMIN_SISTEMA') THEN
      RAISE EXCEPTION 'Se requiere administrador activo para asignar roles';
    END IF;
    IF codigo_rol IN (
      'ROLE_ADMIN_SISTEMA',
      'ROLE_CONSEJO_UNIVERSITARIO',
      'ROLE_CONSEJO_ACADEMICO',
      'ROLE_RECTOR',
      'ROLE_VICERRECTOR_ACADEMICO',
      'ROLE_VICERRECTOR_ADMINISTRATIVO',
      'ROLE_CONSEJO_APELACIONES',
      'ROLE_SECRETARIO',
      'ROLE_DIRECCION_PERSONAL'
    ) THEN
      NEW.requiere_doble_aprobacion:=true;
      IF TG_OP='INSERT' THEN NEW.activo:=false; END IF;
      IF NEW.id_usuario_aprobador IS NOT NULL AND NOT EXISTS (
        SELECT FROM sigma_sec.usuario_rol a JOIN sigma_sec.rol_sistema r USING(id_rol_sistema)
        JOIN sigma_sec.usuario u USING(id_usuario)
        WHERE a.id_usuario=NEW.id_usuario_aprobador AND a.activo AND u.activo
          AND r.codigo='ROLE_ADMIN_SISTEMA') THEN
        RAISE EXCEPTION 'El segundo aprobador debe ser administrador activo';
      END IF;
    END IF;
  END IF;
  IF TG_OP = 'UPDATE' AND OLD.requiere_doble_aprobacion AND NOT NEW.requiere_doble_aprobacion THEN
    RAISE EXCEPTION 'No se puede suprimir la doble aprobación';
  END IF;
  IF NEW.fecha_revocacion IS NOT NULL THEN RETURN NEW; END IF;
  PERFORM 1 FROM sigma_sec.usuario WHERE id_usuario = NEW.id_usuario FOR UPDATE;
  SELECT id_rol_sistema INTO admin_id FROM sigma_sec.rol_sistema
    WHERE codigo = 'ROLE_ADMIN_SISTEMA';
  IF admin_id IS NOT NULL AND EXISTS (SELECT FROM sigma_sec.usuario_rol r
      WHERE r.id_usuario = NEW.id_usuario AND r.fecha_revocacion IS NULL
      AND r.id_usuario_rol <> NEW.id_usuario_rol
      AND (r.id_rol_sistema = admin_id) <> (NEW.id_rol_sistema = admin_id)) THEN
    RAISE EXCEPTION 'ROLE_ADMIN_SISTEMA incompatible con otros roles';
  END IF;
  IF NEW.requiere_doble_aprobacion AND NEW.fecha_aprobacion IS NOT NULL
     AND (TG_OP = 'INSERT' OR OLD.fecha_aprobacion IS NULL)
     AND (TG_OP = 'INSERT' OR OLD.fecha_revocacion IS NOT NULL
          OR NOT OLD.requiere_doble_aprobacion OR NEW.id_acto_autorizacion IS NULL
          OR OLD.id_usuario <> NEW.id_usuario OR OLD.id_rol_sistema <> NEW.id_rol_sistema
          OR OLD.id_usuario_asignador IS DISTINCT FROM NEW.id_usuario_asignador) THEN
    RAISE EXCEPTION 'Se requiere asignación pendiente y acto de autorización';
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION sigma_sec.fn_separar_administracion() OWNER TO sigma_migrator;
CREATE TRIGGER trg_sod_usuario_rol BEFORE INSERT OR UPDATE ON sigma_sec.usuario_rol
  FOR EACH ROW EXECUTE FUNCTION sigma_sec.fn_separar_administracion();
COMMIT;
