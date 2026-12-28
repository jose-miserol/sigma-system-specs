-- Suite pgTAP 01: Matriz de 6 roles, esquemas confiables, vistas seguras y funciones privilegiadas
BEGIN;

SELECT plan(14);

-- 1. Solo postgres tiene rolsuper = true
SELECT is(
  (SELECT array_agg(rolname::text ORDER BY rolname) FROM pg_roles WHERE rolsuper = true),
  ARRAY['postgres'],
  'Solo postgres posee rolsuper = true'
);

-- 2. Solo postgres y sigma_backup tienen rolbypassrls = true
SELECT is(
  (SELECT array_agg(rolname::text ORDER BY rolname) FROM pg_roles WHERE rolbypassrls = true),
  ARRAY['postgres', 'sigma_backup'],
  'Solo postgres y sigma_backup poseen rolbypassrls = true'
);

-- 3. Atributos exactos de sigma_backup (solo lectura + replicación)
SELECT is(
  (SELECT count(*)::int FROM pg_roles
   WHERE rolname = 'sigma_backup'
     AND rolcanlogin = true AND rolreplication = true
     AND rolsuper = false AND rolcreatedb = false AND rolcreaterole = false AND rolinherit = false),
  1,
  'sigma_backup cumple atributos minimos con replicacion'
);

-- 4. Atributos de los 4 roles operativos sin privilegios elevados
SELECT is(
  (SELECT count(*)::int FROM pg_roles
   WHERE rolname IN ('sigma_migrator', 'sigma_app', 'sigma_agent', 'sigma_auditor_ro')
     AND rolcanlogin = true AND rolsuper = false AND rolbypassrls = false
     AND rolcreatedb = false AND rolcreaterole = false AND rolreplication = false AND rolinherit = false),
  4,
  'Roles operativos cumplen NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE NOREPLICATION NOINHERIT'
);

-- 5. sigma_auditor_ro y sigma_backup no poseen privilegios de escritura ni TRUNCATE
SELECT is(
  (SELECT count(*)::int FROM information_schema.role_table_grants
   WHERE grantee IN ('sigma_auditor_ro', 'sigma_backup')
     AND privilege_type IN ('INSERT', 'UPDATE', 'DELETE', 'TRUNCATE')),
  0,
  'sigma_auditor_ro y sigma_backup tienen revocados INSERT/UPDATE/DELETE/TRUNCATE'
);

-- 6. public tiene CREATE revocado a PUBLIC
SELECT is(
  has_schema_privilege('public', 'public', 'CREATE'),
  false,
  'Esquema public tiene REVOKE CREATE FROM PUBLIC'
);

-- 7. Los 4 esquemas existen y pertenecen a sigma_migrator
SELECT is(
  (SELECT count(*)::int FROM pg_namespace n
   JOIN pg_roles r ON r.oid = n.nspowner
   WHERE n.nspname IN ('sigma_core', 'sigma_audit', 'sigma_sec', 'sigma_fase2')
     AND r.rolname = 'sigma_migrator'),
  4,
  'Los 4 esquemas confiables son propiedad de sigma_migrator'
);

-- 8. Cero funciones personalizadas sigma_* con proleakproof = true
SELECT is(
  (SELECT count(*)::int FROM pg_proc p
   JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname LIKE 'sigma_%' AND p.proleakproof = true),
  0,
  'Existen 0 funciones personalizadas sigma_* con proleakproof = true'
);

-- 9. Toda funcion SECURITY DEFINER en sigma_* fija search_path y no otorga EXECUTE a PUBLIC
SELECT is(
  (SELECT count(*)::int FROM pg_proc p
   JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname LIKE 'sigma_%' AND p.prosecdef = true
     AND (p.proconfig IS NULL OR NOT EXISTS (
       SELECT 1 FROM unnest(p.proconfig) cfg WHERE cfg LIKE 'search_path=%'
     ))),
  0,
  'Toda funcion SECURITY DEFINER fija search_path explicito'
);

SELECT is(
  (SELECT count(*)::int FROM pg_proc p
   JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname LIKE 'sigma_%' AND p.prosecdef = true
     AND has_function_privilege('public', p.oid, 'EXECUTE')),
  0,
  'Ninguna funcion SECURITY DEFINER otorga EXECUTE a PUBLIC'
);

-- 10. Funciones de gestion otorgadas solo a sigma_app (nunca a sigma_agent)
SELECT is(
  (SELECT bool_and(has_function_privilege('sigma_app', p.oid, 'EXECUTE'))
   FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'sigma_sec'
     AND p.proname IN ('fn_crear_sesion', 'fn_revocar_sesion', 'fn_perfil_actual', 'fn_gestionar_usuario_rol')),
  true,
  'sigma_app tiene EXECUTE sobre funciones de gestion de sesiones y roles'
);

SELECT is(
  (SELECT bool_or(has_function_privilege('sigma_agent', p.oid, 'EXECUTE'))
   FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'sigma_sec'
     AND p.proname IN ('fn_crear_sesion', 'fn_revocar_sesion', 'fn_perfil_actual', 'fn_gestionar_usuario_rol')),
  false,
  'sigma_agent NO tiene EXECUTE sobre funciones de gestion de sesiones y roles'
);

-- 11. Vista sobre tablas con RLS usa security_invoker = true y security_barrier = true
SELECT is(
  (SELECT count(*)::int FROM pg_class c
   JOIN pg_namespace n ON n.oid = c.relnamespace
   WHERE n.nspname = 'sigma_core' AND c.relname = 'v_tramites_activos'
     AND 'security_invoker=true' = ANY (c.reloptions)
     AND 'security_barrier=true' = ANY (c.reloptions)),
  1,
  'Vista sigma_core.v_tramites_activos declara security_invoker y security_barrier'
);

-- 12. sigma_sec.sesion_usuario y sigma_sec.usuario_rol no tienen FORCE RLS (evita 42P17)
SELECT is(
  (SELECT count(*)::int FROM pg_class c
   JOIN pg_namespace n ON n.oid = c.relnamespace
   WHERE n.nspname = 'sigma_sec' AND c.relname IN ('sesion_usuario', 'usuario_rol')
     AND c.relforcerowsecurity = true),
  0,
  'sesion_usuario y usuario_rol sin FORCE RLS para evitar recursion 42P17'
);

SELECT * FROM finish();
ROLLBACK;
