# Spec Delta: Seguridad PostgreSQL 15 y aislamiento de Fase 2

## Purpose

Especifica la imagen inmutable y el plan de soporte de PostgreSQL 15, las pruebas pgTAP diferenciadas con catálogo de mutaciones de seguridad, el modelo de amenazas con RLS verificado sin recursión sobre el modelo SIGMA y los 7 vectores de aislamiento de Fase 2 en Sprint 0.

## ADDED Requirements

### Requirement: Imagen inmutable de PostgreSQL 15, paridad glibc y plan frente a EOL
CI y los entornos de prueba MUST usar una imagen PostgreSQL 15 fijada por parche exacto, arquitectura `linux/amd64` y digest `@sha256:` sobre `glibc` igual a producción, con un plan explícito antes del fin de soporte comunitario del `2027-11-11`.

#### Scenario: Contenedor PostgreSQL 15 fijado por digest y paridad de colaciones
- **GIVEN** la configuración de base de datos para `QA-STAGE-1` y `QA-STAGE-3`
- **WHEN** `[AUTOMATIZADO: CI]` levanta PostgreSQL 15 en pruebas o integración
- **THEN** usa `postgres:15.<approved_patch>-bookworm@sha256:<digest_64hex>` en `linux/amd64` con el mismo proveedor de colaciones (`glibc` o ICU) que producción
- **AND** rechaza etiquetas flotantes (`15.x`) e imágenes `-alpine` (`musl`), salvo que producción también corra sobre `musl` con colaciones ICU fijadas

#### Scenario: Migración planificada ante el EOL de PostgreSQL 15
- **GIVEN** el fin de soporte comunitario de PostgreSQL 15 el `2027-11-11`
- **WHEN** `[MANUAL: DBA/LT]` recibe la decisión de TI UNEG en Fase 1 o el calendario llega a `2027-Q3`
- **THEN** `DBA` y `LT` tramitan un RFC en CCB para migrar a PostgreSQL 16 o 17
- **AND** vuelven a ejecutar toda la suite `pgTAP` más el ensayo cronometrado PITR antes de promover la nueva versión

### Requirement: Pruebas pgTAP diferenciadas y catálogo finito de mutaciones de seguridad
La suite `pgTAP` MUST verificar `SQLSTATE` exacto en restricciones con error y cero filas sin error en políticas `RLS USING`, además de detectar el `100 %` de las mutaciones en `verification/pgtap/security_mutations/`.

#### Scenario: Aserciones positivas y negativas según el tipo de control SQL
- **GIVEN** restricciones `CHECK`, `UNIQUE`, `EXCLUDE USING gist`, `FK`, triggers `fn_*` y políticas `RLS` definidos en `canonical/migrations/*.sql`
- **WHEN** `[AUTOMATIZADO: pgTAP]` corre en `QA-STAGE-1`
- **THEN** toda restricción, trigger o política `RLS WITH CHECK` (`INSERT`/`UPDATE`) tiene al menos `1` prueba positiva y `1` negativa comprobando el `SQLSTATE` exacto (`23514`, `23505`, `23P01`, `23503`, `42501`, entre otros)
- **AND** toda política `RLS USING` (`SELECT`/`UPDATE`/`DELETE`) tiene al menos `1` prueba positiva y `1` negativa comprobando `0` filas visibles o afectadas sin emitir error `SQLSTATE`

#### Scenario: Detección total sobre el catálogo finito de mutaciones de seguridad
- **GIVEN** las mutaciones no equivalentes versionadas en `verification/pgtap/security_mutations/` sobre `RLS`, `SECURITY DEFINER`, `security_invoker`, `sigma_fase2`, las `8` tablas prohibidas a agentes y triggers SoD
- **WHEN** `[AUTOMATIZADO: CI]` inyecta cada mutación en un contenedor efímero de PostgreSQL 15
- **THEN** el `100 %` de las mutaciones hace fallar `pgTAP`
- **AND** cualquier mutación sobreviviente bloquea `CERT-SPEC`

### Requirement: Matriz de 6 roles PostgreSQL 15, lista blanca pg_roles y esquemas confiables
La base de datos MUST aplicar la matriz exacta de `6` roles (`postgres`, `sigma_migrator`, `sigma_app`, `sigma_agent`, `sigma_auditor_ro` y `sigma_backup`) con `scram-sha-256`, `hostssl`, `sslmode=verify-full`, privilegios por defecto globales revocados y vistas seguras.

#### Scenario: Verificación de lista blanca pg_roles y atributos mínimos de privilegio
- **GIVEN** los seis roles creados con `NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT` (excepto `postgres`), `CONNECTION LIMIT` acotado y límites `statement_timeout`, `lock_timeout` e `idle_in_transaction_session_timeout`
- **WHEN** `[AUTOMATIZADO: pgTAP]` audita `pg_roles` y los `GRANT` vigentes
- **THEN** solo `postgres` tiene `rolsuper = true`
- **AND** solo `postgres` y el rol no operativo `sigma_backup` (`rolcanlogin = true`, `rolreplication = true`, `default_transaction_read_only = on` y sin `GRANT` de escritura) tienen `rolbypassrls = true`
- **AND** `sigma_migrator`, `sigma_app`, `sigma_agent` y `sigma_auditor_ro` confirman `rolcanlogin = true` y `false` en `rolsuper`, `rolbypassrls`, `rolcreatedb`, `rolcreaterole` y `rolreplication`
- **AND** cualquier rol auxiliar de agrupación futuro usa `NOLOGIN`, y tanto `sigma_auditor_ro` como `sigma_backup` tienen revocados `INSERT`, `UPDATE`, `DELETE` y `TRUNCATE`

#### Scenario: Endurecimiento de esquemas, privilegios globales, vistas y funciones privilegiadas
- **GIVEN** los cuatro esquemas propiedad exclusiva de `sigma_migrator` (`sigma_core`, `sigma_audit`, `sigma_sec` y `sigma_fase2`)
- **WHEN** se aplican las migraciones iniciales y `[AUTOMATIZADO: pgTAP]` audita el catálogo
- **THEN** `public` mantiene `REVOKE CREATE ON SCHEMA public FROM PUBLIC`
- **AND** rige a nivel global `ALTER DEFAULT PRIVILEGES FOR ROLE sigma_migrator REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;` (sin cláusula `IN SCHEMA`)
- **AND** toda vista sobre tablas con RLS se crea `WITH (security_invoker = true, security_barrier = true)`
- **AND** toda función `SECURITY DEFINER` fija `SET search_path = pg_catalog, sigma_core, sigma_sec, pg_temp` con nombres cualificados y sin `EXECUTE` para `PUBLIC`, y existen `0` funciones personalizadas `sigma_*` con `proleakproof = true` en `pg_proc`

### Requirement: Contexto RLS verificado por sesión sin recursión ni evasión en backfills
Las políticas `FORCE ROW LEVEL SECURITY` sobre tablas de negocio segmentadas MUST derivar la identidad activa mediante `(SELECT sigma_sec.fn_contexto_actual())` con `statement_timestamp()`, prohibir acceso directo a `sigma_sec` y componer políticas `PERMISSIVE` y `RESTRICTIVE` compatibles con backfills de `sigma_migrator`.

#### Scenario: Validación de sesión por sentencia y prevención de recursión 42P17
- **GIVEN** una transacción de `sigma_app` (vía `PgBouncer` transaccional) o `sigma_agent` que fija `SET LOCAL app.sesion_jti_hash = '<sha256_active_token>'`
- **WHEN** `[AUTOMATIZADO: PG15/pgTAP]` evalúa `(SELECT sigma_sec.fn_contexto_actual())` (`InitPlan`, `SECURITY DEFINER`, `STABLE`) en las políticas RLS
- **THEN** `sigma_app` y `sigma_agent` mantienen `REVOKE ALL ON sigma_sec.sesion_usuario, sigma_sec.usuario_rol`
- **AND** `fn_contexto_actual()` verifica `revocada_en IS NULL AND expira_en > statement_timestamp()` y devuelve `(tipo_principal, id_usuario, id_usuario_rol, rol_o_agente_activo, ambito_tipo, ambito_id)` con `tipo_principal` en `HUMAN`, `AGENT` o `WORKER`
- **AND** `sigma_sec.sesion_usuario` y `sigma_sec.usuario_rol` no llevan políticas `FORCE RLS` dependientes de `fn_contexto_actual()`, evitando recursión infinita (`SQLSTATE 42P17`)
- **AND** las funciones `fn_crear_sesion`, `fn_revocar_sesion`, `fn_perfil_actual` y `fn_gestionar_usuario_rol` se otorgan únicamente a `sigma_app` (nunca a `sigma_agent`)
- **AND** la frontera residual frente a compromiso del backend combina consultas parametrizadas, revocación inmediata en `sesion_usuario` y `TTL JWT = 15 min` (valor temporal `PENDING_SOURCE_VERIFICATION`, dueño `LT`, cierre en Fase 1)

#### Scenario: Sintaxis por comando y composición PERMISSIVE + RESTRICTIVE con rama de backfill
- **GIVEN** cualquier tabla de negocio segmentada por ámbito territorial, departamental o régimen de jurado (`ASCENSO_RPA` frente a `OPOSICION_RCO`)
- **WHEN** `[AUTOMATIZADO: PG15/pgTAP]` evalúa las políticas RLS declaradas mientras `sigma_migrator` ejecuta un backfill bajo `FORCE ROW LEVEL SECURITY`
- **THEN** `FOR SELECT` y `FOR DELETE` usan solo `USING`, `FOR INSERT` usa solo `WITH CHECK` y `FOR UPDATE`/`FOR ALL` declaran ambos, combinando al menos una política `PERMISSIVE` base con políticas `AS RESTRICTIVE`
- **AND** las políticas `RESTRICTIVE` y la `PERMISSIVE` de mantenimiento incluyen `(SESSION_USER = 'sigma_migrator' AND CURRENT_USER = 'sigma_migrator' AND NULLIF(current_setting('sigma.migration_mode', true), '') = 'on')`
- **AND** esa condición permite backfills sin `BYPASSRLS` mientras devuelve `0` filas ajenas si `sigma_app` intenta abusar de una función `SECURITY DEFINER`

#### Scenario: Verificación adversarial de los 11 vectores de explotación en pgTAP
- **GIVEN** la suite adversarial en `verification/pgtap/`
- **WHEN** `[AUTOMATIZADO: pgTAP]` ejecuta los `11` escenarios de ataque (falsificación de `app.*`, sesión expirada intra-transacción, `REVOKE ALL` en `sigma_sec`, `ALTER DEFAULT PRIVILEGES` global en función nueva, sombreado `pg_temp`, `sigma.migration_mode = 'on'` desde `sigma_app`, `PERMISSIVE` + `RESTRICTIVE`, vistas `security_invoker` + `security_barrier`, variable vacía `''` en `PgBouncer`, autoasignación en `usuario_rol`, backfill válido `sigma_migrator` e inmutabilidad/hash-chain en `sigma_audit.auditoria_cambio`)
- **THEN** todos los intentos ilegítimos fallan con `0` filas en `USING` o `SQLSTATE 42501` en `WITH CHECK`/escritura
- **AND** se confirman `0` errores `42P17` y ejecución vía `InitPlan` en `EXPLAIN (ANALYZE, BUFFERS)`

### Requirement: Perímetro de aislamiento de Fase 2 mediante 7 vectores (V-01 a V-07)
En Sprint 0, el sistema MUST bloquear por defecto todo acceso a los módulos diferidos de Fase 2 (`m08`–`m09`, `sigma_fase2`, `/api/v1/admin-rsi/*` y roles o permisos de Fase 2 en `canonical/rbac.yaml`), comprobado de forma continua por los vectores `V-01` a `V-07`.

#### Scenario: Denegación en rutas stub, permisos compartidos, roles exclusivos y agentes (V-01 a V-04)
- **GIVEN** llamadas de prueba contra `/api/v1/admin-rsi/*` (`V-01`), permisos de Fase 2 desde roles compartidos o payloads `SOLICITUD_PERSONAL_ADMINISTRATIVO` en `POST /api/v1/tramites` (`V-02`), asignación de roles exclusivos de Fase 2 en `usuario_rol` (`V-03`), e invocación de `CALCULADOR_DE_BAREMO` vía `/internal/v1/*` o consulta directa de `sigma_agent` a `sigma_fase2.puntaje_baremo` (`V-04`)
- **WHEN** `[AUTOMATIZADO: pytest/pgTAP]` corre `verification/integration-e2e/test_phase2_isolation.py` y `pgTAP`
- **THEN** `V-01` responde `501 Not Implemented` (`PHASE2_MODULE_NOT_IMPLEMENTED`) con `Cache-Control: no-store` y registro de seguridad
- **AND** `V-02` responde `422` (`MODULE_NOT_ENABLED`) con `0` mutaciones en `sigma_fase2`
- **AND** `V-03` falla en `fn_enforce_rbac_sod_usuario_rol` y HTTP `422`
- **AND** `V-04` responde `403` en API sin tocar BD y `SQLSTATE 42501` en acceso SQL directo como `sigma_agent`

#### Scenario: Revocación separada por objeto PG15, bloqueo de tareas e inmutabilidad en runtime (V-05 a V-07)
- **GIVEN** intentos de acceso indirecto a `sigma_fase2` (`V-05`), disparo de eventos o cron sobre `SOLICITUD_PERSONAL_ADMINISTRATIVO` (`V-06`) y activación de `SIGMA_MODULE_RSI_MDC_ENABLED` desde `/api/v1/admin/parametros-institucionales` (`V-07`)
- **WHEN** se aplican las migraciones de aislamiento y `[AUTOMATIZADO: pgTAP/pytest/Playwright]` ejecuta `TEST-INTEGRATION` y `TEST-SYSTEM`
- **THEN** `V-05` aplica sentencias SQL separadas (`REVOKE ALL PRIVILEGES ON SCHEMA`, `ON ALL TABLES`, `ON ALL SEQUENCES` y `ON ALL FUNCTIONS IN SCHEMA sigma_fase2 FROM PUBLIC, sigma_app, sigma_agent;`, `ALTER DEFAULT PRIVILEGES FOR ROLE sigma_migrator REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;` global y revocación por defecto sobre `TABLES` y `SEQUENCES` en `sigma_fase2`) más RLS default-deny con `0` fugas
- **AND** `V-06` registra `0` tareas ejecutadas
- **AND** `V-07` responde `422` (`IMMUTABLE_RUNTIME_PARAMETER`), exigiendo un nuevo despliegue aprobado para habilitar Fase 2
