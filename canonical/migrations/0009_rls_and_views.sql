-- sigma-migration: id=0009_rls_and_views | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0009_rls_and_views.sql
BEGIN;
SET LOCAL lock_timeout = '5s';

-- 1. Tipo compuesto y función SECURITY DEFINER de contexto RLS (STABLE + statement_timestamp)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'sigma_sec' AND t.typname = 'contexto_sesion'
  ) THEN
    CREATE TYPE sigma_sec.contexto_sesion AS (
      tipo_principal text,
      id_usuario uuid,
      id_usuario_rol uuid,
      rol_o_agente_activo text,
      ambito_tipo text,
      ambito_id uuid
    );
  END IF;
END
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_contexto_actual()
RETURNS sigma_sec.contexto_sesion
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, sigma_core, sigma_sec, pg_temp
AS $$
DECLARE
  v_jti_hash text;
  v_ctx sigma_sec.contexto_sesion;
BEGIN
  v_jti_hash := NULLIF(pg_catalog.current_setting('app.sesion_jti_hash', true), '');
  IF v_jti_hash IS NULL THEN
    RETURN NULL;
  END IF;

  SELECT
    'HUMAN'::text,
    s.id_usuario,
    ur.id_usuario_rol,
    rs.codigo::text,
    CASE
      WHEN ur.id_sede IS NOT NULL THEN 'SEDE'
      WHEN ur.id_departamento_academico IS NOT NULL THEN 'DEPARTAMENTO'
      WHEN ur.id_area_conocimiento IS NOT NULL THEN 'AREA'
      WHEN ur.id_unidad_organizativa IS NOT NULL THEN 'UNIDAD'
      ELSE 'GLOBAL'
    END,
    COALESCE(ur.id_sede, ur.id_departamento_academico, ur.id_area_conocimiento, ur.id_unidad_organizativa)
  INTO v_ctx
  FROM sigma_sec.sesion_usuario s
  JOIN sigma_sec.usuario u ON u.id_usuario = s.id_usuario AND u.activo = true
  LEFT JOIN sigma_sec.usuario_rol ur
    ON ur.id_usuario = s.id_usuario AND ur.activo = true AND ur.es_principal = true
  LEFT JOIN sigma_sec.rol_sistema rs ON rs.id_rol_sistema = ur.id_rol_sistema
  WHERE s.jti_hash = v_jti_hash
    AND s.revocada_en IS NULL
    AND s.expira_en > pg_catalog.statement_timestamp()
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;
  RETURN v_ctx;
END;
$$;

ALTER FUNCTION sigma_sec.fn_contexto_actual() OWNER TO sigma_migrator;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_contexto_actual() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_contexto_actual() TO sigma_app, sigma_agent, sigma_auditor_ro;

-- 2. Funciones SECURITY DEFINER de gestión otorgadas exclusivamente a sigma_app
CREATE OR REPLACE FUNCTION sigma_sec.fn_crear_sesion(
  p_id_usuario uuid,
  p_jti_hash char(64),
  p_expira_en timestamptz,
  p_direccion_ip varchar(45) DEFAULT NULL,
  p_user_agent varchar(300) DEFAULT NULL
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, sigma_core, sigma_sec, pg_temp
AS $$
DECLARE
  v_id uuid;
BEGIN
  INSERT INTO sigma_sec.sesion_usuario (id_usuario, jti_hash, expira_en, direccion_ip, user_agent)
  VALUES (p_id_usuario, p_jti_hash, p_expira_en, p_direccion_ip, p_user_agent)
  RETURNING id_sesion_usuario INTO v_id;
  RETURN v_id;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_revocar_sesion(
  p_jti_hash char(64),
  p_motivo varchar(120) DEFAULT 'REVOCADA'
) RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, sigma_core, sigma_sec, pg_temp
AS $$
BEGIN
  UPDATE sigma_sec.sesion_usuario
  SET revocada_en = pg_catalog.statement_timestamp(),
      motivo_revocacion = p_motivo,
      updated_at = pg_catalog.statement_timestamp()
  WHERE jti_hash = p_jti_hash AND revocada_en IS NULL;
  RETURN FOUND;
END;
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_perfil_actual()
RETURNS sigma_sec.contexto_sesion
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, sigma_core, sigma_sec, pg_temp
AS $$
  SELECT sigma_sec.fn_contexto_actual();
$$;

CREATE OR REPLACE FUNCTION sigma_sec.fn_gestionar_usuario_rol(
  p_id_usuario uuid,
  p_id_rol_sistema uuid,
  p_id_asignador uuid,
  p_fecha_asignacion date DEFAULT CURRENT_DATE
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, sigma_core, sigma_sec, pg_temp
AS $$
DECLARE
  v_id uuid;
BEGIN
  IF p_id_asignador IS NULL OR p_id_asignador = p_id_usuario THEN
    RAISE EXCEPTION 'Autoasignación prohibida en usuario_rol' USING ERRCODE = '42501';
  END IF;
  INSERT INTO sigma_sec.usuario_rol (
    id_usuario, id_rol_sistema, fecha_asignacion, id_usuario_asignador
  ) VALUES (
    p_id_usuario, p_id_rol_sistema, p_fecha_asignacion, p_id_asignador
  ) RETURNING id_usuario_rol INTO v_id;
  RETURN v_id;
END;
$$;

ALTER FUNCTION sigma_sec.fn_crear_sesion(uuid, char, timestamptz, varchar, varchar) OWNER TO sigma_migrator;
ALTER FUNCTION sigma_sec.fn_revocar_sesion(char, varchar) OWNER TO sigma_migrator;
ALTER FUNCTION sigma_sec.fn_perfil_actual() OWNER TO sigma_migrator;
ALTER FUNCTION sigma_sec.fn_gestionar_usuario_rol(uuid, uuid, uuid, date) OWNER TO sigma_migrator;

REVOKE EXECUTE ON FUNCTION sigma_sec.fn_crear_sesion(uuid, char, timestamptz, varchar, varchar) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_revocar_sesion(char, varchar) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_perfil_actual() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION sigma_sec.fn_gestionar_usuario_rol(uuid, uuid, uuid, date) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION sigma_sec.fn_crear_sesion(uuid, char, timestamptz, varchar, varchar) TO sigma_app;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_revocar_sesion(char, varchar) TO sigma_app;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_perfil_actual() TO sigma_app;
GRANT EXECUTE ON FUNCTION sigma_sec.fn_gestionar_usuario_rol(uuid, uuid, uuid, date) TO sigma_app;

-- 3. RLS (PERMISSIVE + RESTRICTIVE + rama de backfill sigma_migrator) sobre tablas de negocio
ALTER TABLE sigma_core.tramite ENABLE ROW LEVEL SECURITY;
ALTER TABLE sigma_core.tramite FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS p_tramite_restrictive_ctx ON sigma_core.tramite;
CREATE POLICY p_tramite_restrictive_ctx ON sigma_core.tramite
  AS RESTRICTIVE
  FOR ALL
  USING (
    (SELECT (sigma_sec.fn_contexto_actual()).tipo_principal) IN ('HUMAN', 'AGENT', 'WORKER')
    OR (
      SESSION_USER = 'sigma_migrator'
      AND CURRENT_USER = 'sigma_migrator'
      AND NULLIF(pg_catalog.current_setting('sigma.migration_mode', true), '') = 'on'
    )
  )
  WITH CHECK (
    (SELECT (sigma_sec.fn_contexto_actual()).tipo_principal) IN ('HUMAN', 'AGENT', 'WORKER')
    OR (
      SESSION_USER = 'sigma_migrator'
      AND CURRENT_USER = 'sigma_migrator'
      AND NULLIF(pg_catalog.current_setting('sigma.migration_mode', true), '') = 'on'
    )
  );

DROP POLICY IF EXISTS p_tramite_select ON sigma_core.tramite;
CREATE POLICY p_tramite_select ON sigma_core.tramite
  AS PERMISSIVE
  FOR SELECT
  USING (
    (SELECT (sigma_sec.fn_contexto_actual()).id_usuario) IS NOT NULL
    OR (
      SESSION_USER = 'sigma_migrator'
      AND CURRENT_USER = 'sigma_migrator'
      AND NULLIF(pg_catalog.current_setting('sigma.migration_mode', true), '') = 'on'
    )
  );

DROP POLICY IF EXISTS p_tramite_insert ON sigma_core.tramite;
CREATE POLICY p_tramite_insert ON sigma_core.tramite
  AS PERMISSIVE
  FOR INSERT
  WITH CHECK (
    (SELECT (sigma_sec.fn_contexto_actual()).id_usuario) IS NOT NULL
    OR (
      SESSION_USER = 'sigma_migrator'
      AND CURRENT_USER = 'sigma_migrator'
      AND NULLIF(pg_catalog.current_setting('sigma.migration_mode', true), '') = 'on'
    )
  );

DROP POLICY IF EXISTS p_tramite_update ON sigma_core.tramite;
CREATE POLICY p_tramite_update ON sigma_core.tramite
  AS PERMISSIVE
  FOR UPDATE
  USING (
    (SELECT (sigma_sec.fn_contexto_actual()).id_usuario) IS NOT NULL
    OR (
      SESSION_USER = 'sigma_migrator'
      AND CURRENT_USER = 'sigma_migrator'
      AND NULLIF(pg_catalog.current_setting('sigma.migration_mode', true), '') = 'on'
    )
  )
  WITH CHECK (
    (SELECT (sigma_sec.fn_contexto_actual()).id_usuario) IS NOT NULL
    OR (
      SESSION_USER = 'sigma_migrator'
      AND CURRENT_USER = 'sigma_migrator'
      AND NULLIF(pg_catalog.current_setting('sigma.migration_mode', true), '') = 'on'
    )
  );

DROP POLICY IF EXISTS p_tramite_delete ON sigma_core.tramite;
CREATE POLICY p_tramite_delete ON sigma_core.tramite
  AS PERMISSIVE
  FOR DELETE
  USING (
    SESSION_USER = 'sigma_migrator'
    AND CURRENT_USER = 'sigma_migrator'
    AND NULLIF(pg_catalog.current_setting('sigma.migration_mode', true), '') = 'on'
  );

-- 4. Vistas seguras con security_invoker + security_barrier
CREATE OR REPLACE VIEW sigma_core.v_tramites_activos
WITH (security_invoker = true, security_barrier = true) AS
SELECT id_tramite, codigo_expediente, tipo_tramite, fecha_apertura, fecha_cierre
FROM sigma_core.tramite
WHERE fecha_cierre IS NULL;

ALTER VIEW sigma_core.v_tramites_activos OWNER TO sigma_migrator;
GRANT SELECT ON sigma_core.v_tramites_activos TO sigma_app, sigma_auditor_ro;

-- 5. Inmutabilidad y cadena hash-chain en sigma_audit.auditoria_cambio
CREATE OR REPLACE FUNCTION sigma_audit.fn_auditoria_inmutable()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, sigma_audit, pg_temp
AS $$
BEGIN
  RAISE EXCEPTION 'sigma_audit.auditoria_cambio es inmutable (append-only)' USING ERRCODE = '42501';
END;
$$;

CREATE OR REPLACE FUNCTION sigma_audit.fn_auditoria_hash_chain()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, sigma_audit, pg_temp
AS $$
DECLARE
  v_last_hash char(64);
BEGIN
  SELECT row_hash INTO v_last_hash
  FROM sigma_audit.auditoria_cambio
  ORDER BY fecha_operacion DESC, id_auditoria_cambio DESC
  LIMIT 1;

  IF v_last_hash IS NOT NULL AND NEW.prev_hash IS DISTINCT FROM v_last_hash THEN
    RAISE EXCEPTION 'Ruptura de hash-chain en sigma_audit.auditoria_cambio' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$$;

ALTER FUNCTION sigma_audit.fn_auditoria_inmutable() OWNER TO sigma_migrator;
ALTER FUNCTION sigma_audit.fn_auditoria_hash_chain() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_auditoria_inmutable ON sigma_audit.auditoria_cambio;
CREATE TRIGGER trg_auditoria_inmutable
  BEFORE UPDATE OR DELETE ON sigma_audit.auditoria_cambio
  FOR EACH ROW EXECUTE FUNCTION sigma_audit.fn_auditoria_inmutable();

DROP TRIGGER IF EXISTS trg_auditoria_hash_chain ON sigma_audit.auditoria_cambio;
CREATE TRIGGER trg_auditoria_hash_chain
  BEFORE INSERT ON sigma_audit.auditoria_cambio
  FOR EACH ROW EXECUTE FUNCTION sigma_audit.fn_auditoria_hash_chain();
COMMIT;
