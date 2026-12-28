-- sigma-migration: id=0010_phase2_isolation | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0010_phase2_isolation.sql
BEGIN;
SET LOCAL lock_timeout = '5s';

-- 1. Vector V-05: revocaciones separadas por tipo de objeto en sigma_fase2
REVOKE ALL PRIVILEGES ON SCHEMA sigma_fase2 FROM PUBLIC, sigma_app, sigma_agent;
REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA sigma_fase2 FROM PUBLIC, sigma_app, sigma_agent;
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA sigma_fase2 FROM PUBLIC, sigma_app, sigma_agent;
REVOKE ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA sigma_fase2 FROM PUBLIC, sigma_app, sigma_agent;

ALTER DEFAULT PRIVILEGES FOR ROLE sigma_migrator IN SCHEMA sigma_fase2
  REVOKE ALL ON TABLES FROM PUBLIC, sigma_app, sigma_agent;
ALTER DEFAULT PRIVILEGES FOR ROLE sigma_migrator IN SCHEMA sigma_fase2
  REVOKE ALL ON SEQUENCES FROM PUBLIC, sigma_app, sigma_agent;

-- 2. RLS default-deny en todas las tablas de sigma_fase2 (solo backfill sigma_migrator)
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN SELECT tablename FROM pg_tables WHERE schemaname = 'sigma_fase2' LOOP
    EXECUTE format('ALTER TABLE sigma_fase2.%I ENABLE ROW LEVEL SECURITY', r.tablename);
    EXECUTE format('ALTER TABLE sigma_fase2.%I FORCE ROW LEVEL SECURITY', r.tablename);
    EXECUTE format('DROP POLICY IF EXISTS p_fase2_deny_all ON sigma_fase2.%I', r.tablename);
    EXECUTE format(
      'CREATE POLICY p_fase2_deny_all ON sigma_fase2.%I AS RESTRICTIVE FOR ALL ' ||
      'USING (SESSION_USER = ''sigma_migrator'' AND CURRENT_USER = ''sigma_migrator'' ' ||
      'AND NULLIF(pg_catalog.current_setting(''sigma.migration_mode'', true), '''') = ''on'') ' ||
      'WITH CHECK (SESSION_USER = ''sigma_migrator'' AND CURRENT_USER = ''sigma_migrator'' ' ||
      'AND NULLIF(pg_catalog.current_setting(''sigma.migration_mode'', true), '''') = ''on'')',
      r.tablename
    );
  END LOOP;
END
$$;

-- 3. Vector V-03: bloqueo en BD de asignación de roles exclusivos de Fase 2 y SoD
CREATE OR REPLACE FUNCTION sigma_sec.fn_enforce_rbac_sod_usuario_rol()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, sigma_sec, pg_temp
AS $$
DECLARE
  v_codigo text;
  v_fase2_roles text[] := ARRAY[
    'ROLE_PERSONAL_ADMINISTRATIVO',
    'ROLE_PERSONAL_OBRERO',
    'ROLE_SUPERVISOR_UNIDAD',
    'ROLE_JEFE_SELECCION_CLASIF',
    'ROLE_ANALISTA_PERSONAL',
    'ROLE_PLANIFICACION_EVALUACION',
    'ROLE_VICERRECTOR_ADMINISTRATIVO',
    'ROLE_SECRETARIO',
    'ROLE_SECRETARIA_ACTAS'
  ];
BEGIN
  IF NEW.id_usuario_asignador IS NOT NULL AND NEW.id_usuario_asignador = NEW.id_usuario THEN
    RAISE EXCEPTION 'Violación SoD: autoasignación de rol prohibida' USING ERRCODE = '42501';
  END IF;

  SELECT codigo INTO v_codigo
  FROM sigma_sec.rol_sistema
  WHERE id_rol_sistema = NEW.id_rol_sistema;

  IF v_codigo = ANY (v_fase2_roles) THEN
    RAISE EXCEPTION 'Vector V-03: rol exclusivo de Fase 2 (%) bloqueado en Sprint 0', v_codigo
      USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

ALTER FUNCTION sigma_sec.fn_enforce_rbac_sod_usuario_rol() OWNER TO sigma_migrator;

DROP TRIGGER IF EXISTS trg_enforce_rbac_sod_usuario_rol ON sigma_sec.usuario_rol;
CREATE TRIGGER trg_enforce_rbac_sod_usuario_rol
  BEFORE INSERT OR UPDATE ON sigma_sec.usuario_rol
  FOR EACH ROW EXECUTE FUNCTION sigma_sec.fn_enforce_rbac_sod_usuario_rol();
COMMIT;
