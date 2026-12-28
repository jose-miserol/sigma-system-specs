-- sigma-migration: id=0008_roles_and_schemas | class=TRANSACTIONAL | backward_compatible=true | loss_risk=LOW | recovery=canonical/migrations/0008_roles_and_schemas.sql
BEGIN;
SET LOCAL lock_timeout = '5s';

-- 1. Matriz exacta de 6 roles PostgreSQL 15 (postgres + 5 roles dedicados)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sigma_migrator') THEN
    CREATE ROLE sigma_migrator LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS NOREPLICATION CONNECTION LIMIT 5;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sigma_app') THEN
    CREATE ROLE sigma_app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS NOREPLICATION CONNECTION LIMIT 50;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sigma_agent') THEN
    CREATE ROLE sigma_agent LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS NOREPLICATION CONNECTION LIMIT 20;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sigma_auditor_ro') THEN
    CREATE ROLE sigma_auditor_ro LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS NOREPLICATION CONNECTION LIMIT 10;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sigma_backup') THEN
    CREATE ROLE sigma_backup LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT BYPASSRLS REPLICATION CONNECTION LIMIT 4;
  END IF;
END
$$;

ALTER ROLE sigma_migrator SET statement_timeout = '300s';
ALTER ROLE sigma_migrator SET lock_timeout = '5s';
ALTER ROLE sigma_migrator SET idle_in_transaction_session_timeout = '60s';

ALTER ROLE sigma_app SET statement_timeout = '30s';
ALTER ROLE sigma_app SET lock_timeout = '5s';
ALTER ROLE sigma_app SET idle_in_transaction_session_timeout = '30s';

ALTER ROLE sigma_agent SET statement_timeout = '30s';
ALTER ROLE sigma_agent SET lock_timeout = '5s';
ALTER ROLE sigma_agent SET idle_in_transaction_session_timeout = '30s';

ALTER ROLE sigma_auditor_ro SET default_transaction_read_only = on;
ALTER ROLE sigma_auditor_ro SET statement_timeout = '60s';
ALTER ROLE sigma_auditor_ro SET lock_timeout = '5s';
ALTER ROLE sigma_auditor_ro SET idle_in_transaction_session_timeout = '30s';

ALTER ROLE sigma_backup SET default_transaction_read_only = on;
ALTER ROLE sigma_backup SET statement_timeout = '0';
ALTER ROLE sigma_backup SET lock_timeout = '5s';
ALTER ROLE sigma_backup SET idle_in_transaction_session_timeout = '60s';

-- 2. Endurecimiento de esquema public y creación de 4 esquemas confiables
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

CREATE SCHEMA IF NOT EXISTS sigma_core AUTHORIZATION sigma_migrator;
CREATE SCHEMA IF NOT EXISTS sigma_audit AUTHORIZATION sigma_migrator;
CREATE SCHEMA IF NOT EXISTS sigma_sec AUTHORIZATION sigma_migrator;
CREATE SCHEMA IF NOT EXISTS sigma_fase2 AUTHORIZATION sigma_migrator;

-- Privilegios por defecto globales (sin cláusula IN SCHEMA)
ALTER DEFAULT PRIVILEGES FOR ROLE sigma_migrator REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

-- 3. Reubicación de tablas en sus esquemas de dominio (propiedad de sigma_migrator)
DO $$
DECLARE
  tbl text;
  sec_tables text[] := ARRAY[
    'usuario', 'sesion_usuario', 'rol_sistema', 'permiso_sistema',
    'rol_permiso', 'usuario_rol', 'agente', 'ejecucion_agente', 'mensaje_agente'
  ];
  audit_tables text[] := ARRAY['auditoria_cambio', 'evento_tramite'];
  fase2_tables text[] := ARRAY[
    'grupo_ocupacional', 'serie_ocupacional', 'nivel_tabulador_salarial', 'clase_cargo',
    'funcion_cargo', 'requisito_cargo', 'competencia_cargo', 'transicion_cargo',
    'grupo_transferencia', 'empleado_administrativo', 'plaza_rac', 'asignacion_cargo',
    'evaluacion_desempeno_administrativo', 'solicitud_personal', 'candidatura',
    'etapa_seleccion', 'factor_baremo', 'puntaje_baremo', 'registro_elegible', 'punto_cuenta'
  ];
  r record;
BEGIN
  FOREACH tbl IN ARRAY sec_tables LOOP
    IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = tbl) THEN
      EXECUTE format('ALTER TABLE public.%I SET SCHEMA sigma_sec', tbl);
    END IF;
    IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'sigma_sec' AND tablename = tbl) THEN
      EXECUTE format('ALTER TABLE sigma_sec.%I OWNER TO sigma_migrator', tbl);
    END IF;
  END LOOP;

  FOREACH tbl IN ARRAY audit_tables LOOP
    IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = tbl) THEN
      EXECUTE format('ALTER TABLE public.%I SET SCHEMA sigma_audit', tbl);
    END IF;
    IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'sigma_audit' AND tablename = tbl) THEN
      EXECUTE format('ALTER TABLE sigma_audit.%I OWNER TO sigma_migrator', tbl);
    END IF;
  END LOOP;

  FOREACH tbl IN ARRAY fase2_tables LOOP
    IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = tbl) THEN
      EXECUTE format('ALTER TABLE public.%I SET SCHEMA sigma_fase2', tbl);
    END IF;
    IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname = 'sigma_fase2' AND tablename = tbl) THEN
      EXECUTE format('ALTER TABLE sigma_fase2.%I OWNER TO sigma_migrator', tbl);
    END IF;
  END LOOP;

  FOR r IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' LOOP
    EXECUTE format('ALTER TABLE public.%I SET SCHEMA sigma_core', r.tablename);
    EXECUTE format('ALTER TABLE sigma_core.%I OWNER TO sigma_migrator', r.tablename);
  END LOOP;
END
$$;

-- 4. Privilegios mínimos por rol y esquema
REVOKE ALL ON SCHEMA sigma_core, sigma_audit, sigma_sec, sigma_fase2 FROM PUBLIC;
GRANT USAGE ON SCHEMA sigma_core, sigma_audit, sigma_sec TO sigma_app, sigma_auditor_ro, sigma_backup;
GRANT USAGE ON SCHEMA sigma_core, sigma_audit TO sigma_agent;
GRANT USAGE ON SCHEMA sigma_sec TO sigma_agent;

REVOKE ALL ON ALL TABLES IN SCHEMA sigma_core, sigma_audit, sigma_sec FROM PUBLIC;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA sigma_core TO sigma_app;
GRANT SELECT, INSERT ON ALL TABLES IN SCHEMA sigma_audit TO sigma_app;
GRANT SELECT ON sigma_sec.rol_sistema, sigma_sec.permiso_sistema, sigma_sec.rol_permiso, sigma_sec.usuario TO sigma_app;

-- Agentes: acceso operativo acotado con 8 tablas sensibles prohibidas explícitamente
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA sigma_core TO sigma_agent;
GRANT INSERT ON sigma_audit.evento_tramite TO sigma_agent;
REVOKE ALL ON sigma_sec.usuario, sigma_sec.sesion_usuario, sigma_sec.usuario_rol, sigma_sec.rol_permiso FROM sigma_agent;
REVOKE ALL ON sigma_audit.auditoria_cambio FROM sigma_agent;
REVOKE ALL ON sigma_core.veredicto, sigma_core.acto_administrativo FROM sigma_agent;

-- Prohibición de acceso directo a tablas sensibles de sesión/rol para sigma_app y sigma_agent
REVOKE ALL ON sigma_sec.sesion_usuario, sigma_sec.usuario_rol FROM sigma_app, sigma_agent;

-- Auditor y backup estrictamente solo lectura (sin escritura ni TRUNCATE)
GRANT SELECT ON ALL TABLES IN SCHEMA sigma_core, sigma_audit, sigma_sec TO sigma_auditor_ro, sigma_backup;
GRANT USAGE ON SCHEMA sigma_fase2 TO sigma_backup;
GRANT SELECT ON ALL TABLES IN SCHEMA sigma_fase2 TO sigma_backup;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON ALL TABLES IN SCHEMA sigma_core, sigma_audit, sigma_sec, sigma_fase2 FROM sigma_auditor_ro, sigma_backup;
COMMIT;
