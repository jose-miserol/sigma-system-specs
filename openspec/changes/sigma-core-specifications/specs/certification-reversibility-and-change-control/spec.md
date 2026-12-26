# Spec Delta: Certificación, reversibilidad PITR y control de cambios

## Purpose

Establece los tres actos de certificación de `sigma-system-specs` bajo ruta crítica dual, el registro de 12 riesgos con umbrales medibles, la política de migraciones seguras y recuperación PITR en PostgreSQL 15, el control de cambios CCB y el catálogo de 13 herramientas.

## ADDED Requirements

### Requirement: Separación de CERT-SPEC, CERT-BUILD y CERT-RELEASE bajo ruta crítica dual
El proyecto MUST emitir `CERT-SPEC` y `CERT-BUILD` exclusivamente mediante `RI` sobre un `commit_sha` y un manifiesto `SHA-256` exactos, manteniendo `CERT-RELEASE` como acto externo de la UNEG y desacoplando los tiempos institucionales con un dossier temprano desde F2.

#### Scenario: Compuertas de las 9 áreas para emitir CERT-SPEC, CERT-BUILD y CERT-RELEASE
- **GIVEN** el cierre técnico de Fase 6 (`docs/certification/CERT-SPEC-MANIFEST.sha256`) o de Fase 7 (`docs/certification/CERT-BUILD-MANIFEST.sha256`)
- **WHEN** `[MANUAL: RI]` verifica las `9` áreas de compuerta (universo normativo, trazabilidad y docs, BD y migraciones, contratos API, EFSM, seguridad de app/PG15/Fase 2, auditoría IA y Construcción Independiente, incertidumbre normativa y manifiesto con evidencias firmadas)
- **THEN** `CERT-SPEC` exige `0` `P0_CRITICAL` abiertos, `0` `P1_HIGH` sin excepción válida y `100 %` de cierres `P0_CRITICAL`/`P1_HIGH` por `RI`
- **AND** `CERT-SPEC` exige el `100 %` de las unidades primarias activas declaradas en `documents[]` (`276` en la línea base de Sprint 0) clasificadas, `0` enlaces críticos pendientes, benchmark combinado y muestreo humano aprobados y `0` trazas sin promover en `sigma-system-specs-evidence-runs/`
- **AND** `CERT-BUILD` exige `CERT-SPEC` vigente, `Schemathesis v4`, `pytest`, `Playwright`, los `7` vectores de Fase 2, concurrencia sin deadlocks, ensayo PITR real (`RPO <= 5 min`, `RTO <= 30 min`) y `0` bloqueos `OPEN` en `P0_CRITICAL`, `P1_HIGH` o `PENDING_CALIBRATION` en `verification/integration-e2e/build-blockers.json`
- **AND** `CERT-RELEASE` se emite fuera del pipeline técnico exigiendo `0` decisiones `CLASS_3_FLOW_BLOCKING` pendientes y `100 %` de `CLASS_2_PROVISIONAL_APPROVAL` avaladas vigentes o ratificadas para los flujos liberados

#### Scenario: Desacoplamiento de la espera institucional con dossier temprano
- **GIVEN** decisiones `CLASS_3_FLOW_BLOCKING` sin respuesta de la UNEG al cerrar la Fase 2
- **WHEN** `[MANUAL: AN]` despacha el dossier temprano de consultas `DEC-*` prioritarias desde F2
- **THEN** el camino crítico técnico (`CERT-SPEC` hacia `CERT-BUILD`) continúa manteniendo esas ramas bloqueadas fail-closed, mientras el trámite institucional hacia `CERT-RELEASE` avanza en paralelo

### Requirement: Registro de riesgos residuales con KRIs medibles (RSK-01 a RSK-12)
El archivo `docs/certification/risk-register.yaml` MUST documentar los `12` riesgos (`RSK-01` a `RSK-12`) asignando dueño, indicador numérico de disparo (KRI), mitigación y criterio objetivo de aceptación del riesgo residual.

#### Scenario: Bloqueo de certificación cuando se supera un umbral KRI
- **GIVEN** cualquiera de los `12` indicadores KRI (discrepancias OCR `> 0`, `CLASS_3_FLOW_BLOCKING` activas sin ratificar `> 0`, calibración `< 9/10`, fallos en benchmark o muestreo `OK`, FN conjuntos `> 10 %` o `>= 2`/familia, fallos `pg_roles`/`RLS`/`SAST`/`SCA`/PII, fallo `SHA256SUMS`/GPG, `RTO > 30 min`, `RPO > 5 min` o `failed_count > 0` en `pg_stat_archiver`, enlace crítico pendiente, deriva de proveedor IA `> 5 %`, fallo en pruebas negativas de herramientas o conflicto de recusación/fuga del holdout)
- **WHEN** `[AUTOMATIZADO: CI]` o una auditoría detecta que se superó el umbral
- **THEN** activa la mitigación registrada y bloquea `CERT-SPEC` o `CERT-BUILD` hasta recuperar el criterio de aceptación residual

### Requirement: Política de migraciones seguras, Expand/Contract y reversibilidad PG15
Cada archivo en `canonical/migrations/` MUST incluir una cabecera `-- sigma-migration:` verificada en `QA-STAGE-1`, manejar `lock_timeout` según si corre dentro o fuera de transacción y aplicar Expand/Contract diferenciado por tipo de cambio en PostgreSQL 15.

#### Scenario: Cabecera estructurada, manejo de lock_timeout, cero índices INVALID y split de ENUM
- **GIVEN** archivos SQL con `-- sigma-migration: id=<id> | class=<TRANSACTIONAL|LOSSLESS_REVERSIBLE|FORWARD_COMPENSABLE|EXPAND_CONTRACT|BACKUP_PITR_ONLY> | backward_compatible=<bool> | loss_risk=<LOW|MEDIUM|HIGH> | recovery=<path>`
- **WHEN** `[AUTOMATIZADO: CI]` aplica migraciones transaccionales y no transaccionales (`CREATE/DROP/REINDEX CONCURRENTLY`, `VACUUM` o `ALTER TYPE ... ADD VALUE`)
- **THEN** los archivos transaccionales usan `SET LOCAL lock_timeout` y se revierten si fallan antes del `COMMIT`
- **AND** las operaciones no transaccionales viven en archivos dedicados usando `SET lock_timeout` al inicio y `RESET lock_timeout` al cierre (nunca `SET LOCAL`)
- **AND** tras cada migración concurrente CI comprueba `0` filas en `pg_index WHERE indisvalid = false`, y todo `ALTER TYPE ... ADD VALUE` se divide en dos migraciones consecutivas para confirmar el nuevo valor antes de referenciarlo

#### Scenario: Estrategias Expand/Contract diferenciadas y roll-forward ante defectos en producción
- **GIVEN** alteraciones de esquema sobre tablas ya pobladas en PostgreSQL 15
- **WHEN** `[AUTOMATIZADO: CI/PG15]` aplica alteraciones de `CHECK`/`FK`, restricciones `NOT NULL`, llaves `UNIQUE`/`PK` o renombrados y borrados de columnas
- **THEN** `CHECK` y `FK` usan `ADD CONSTRAINT ... NOT VALID` seguido de `VALIDATE CONSTRAINT`
- **AND** `NOT NULL` añade `CHECK (columna IS NOT NULL) NOT VALID`, valida, ejecuta `SET NOT NULL` y elimina el `CHECK` auxiliar
- **AND** `UNIQUE`/`PK` construyen `CREATE UNIQUE INDEX CONCURRENTLY` y lo adjuntan con `USING INDEX`, mientras renombrados o eliminaciones mantienen convivencia `vN`/`vN+1` aprobando `Contract` por RFC solo con `0` réplicas `vN` activas
- **AND** ante un defecto descubierto tras recibir tráfico real el equipo no usa `git revert` sobre migraciones aplicadas; aplica una migración compensatoria hacia adelante (*roll-forward*) preservando los datos escritos

### Requirement: Respaldo físico, archivado WAL monitoreado y ensayos cronometrados PITR
PostgreSQL 15 MUST operar con archivado WAL durable y monitoreo continuo sobre `pg_stat_archiver`, demostrando mediante ensayos cronometrados PITR antes de cada `CERT-BUILD` y trimestralmente un `RPO <= 5 min` y `RTO <= 30 min` reales observados.

#### Scenario: Validación real de RPO y RTO mediante ensayo PITR cronometrado
- **GIVEN** PostgreSQL 15 configurado con `wal_level = replica`, `archive_mode = on`, `archive_command` o `archive_library` con escritura durable externa (código `0` solo tras sincronizar) y `archive_timeout <= 180s`, usando `pg_basebackup` (o `pgBackRest`) con el rol `sigma_backup` (`LOGIN` + `REPLICATION` + `hostssl replication`)
- **WHEN** `[MANUAL: DBA]` ejecuta el ensayo cronometrado de recuperación PITR antes de `CERT-BUILD` y al menos una vez por trimestre en preproducción
- **THEN** el monitoreo alerta ante `failed_count > 0`, `last_failed_time` o retraso entre `pg_current_wal_lsn()` y `last_archived_wal` en `pg_stat_archiver`
- **AND** el ensayo registra logs auditables, verificación íntegra de filas y mediciones reales observadas de `RPO <= 5 min` y `RTO <= 30 min` (o el SLA institucional fijado en F1), prohibiendo darlos por cumplidos solo por la configuración

### Requirement: Control de cambios CCB, invalidación en cascada, hotfix y catálogo de herramientas
Todo cambio detectado por `SHA-256` en `docs/normativa/` o `canonical/` MUST invalidar certificaciones previas y actualizar el estado de los hallazgos afectados, sujetar los hotfixes a auditoría post-hoc de `RI` y validar actualizaciones del catálogo de `13` herramientas.

#### Scenario: Invalidación automática en cascada ante cambios de fuentes
- **GIVEN** un cambio de `SHA-256` en `docs/normativa/` o `canonical/`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta el análisis de impacto CCB
- **THEN** reabre a `REOPENED` (`reopen_reason = SOURCE_CHANGED`) los hallazgos afectados en `CLOSED_VERIFIED`, `REFUTED` y `TEMPORARY_EXCEPTION`, y enruta los hallazgos activos afectados hacia `VALIDATING_EVIDENCE` sin reabrir nunca `DISCARDED_NO_EVIDENCE` ni `DUPLICATE`
- **AND** invalida automáticamente para el nuevo commit toda acta previa de `CERT-SPEC`, `CERT-BUILD` y `CERT-RELEASE`
- **AND** toda nueva resolución o reglamento UNEG agrega una versión `doc_version_id` y un PDF nuevo en `docs/normativa/pdfs/<doc_version_id>.pdf` (enlazado mediante `supersedes_doc_version_id` en `documents[]`) sin borrar la versión anterior para respetar `RPA Art. 198`

#### Scenario: Protocolo de emergencia (hotfix) y consecuencias de rechazo post-hoc por RI
- **GIVEN** un hotfix aprobado con `author != approver` entre `LT` y `DBA` (más `UNEG` si cambia una regla de negocio), verificado con pruebas rápidas por `QA` y auditado post-hoc por `RI` en `<= 48` horas hábiles
- **WHEN** `[MANUAL: RI]` rechaza el hotfix durante la auditoría post-hoc
- **THEN** abre un hallazgo en `audit/findings-ledger.yaml` calibrando su severidad según la rúbrica determinista (sin marcar `P0_CRITICAL` automático) y suspende de inmediato `CERT-BUILD` y `CERT-RELEASE` del build afectado
- **AND** si califica como `P0_CRITICAL` o `P1_HIGH` de seguridad o integridad BD exige migración compensatoria o reversión controlada en `<= 24` horas hábiles; si es `P1_HIGH` no crítico o `P2_MEDIUM` exige remediación por PR ordinario antes de reemitir `CERT-BUILD`

#### Scenario: Actualización controlada del catálogo de 13 herramientas
- **GIVEN** `docs/certification/tools-catalog.yaml` con las `13` herramientas fijadas por `@sha256:`, `uv.lock`, `package-lock.json` o SHA-40 de Git
- **WHEN** `[MANUAL: CCB]` propone actualizar una herramienta o cambiarla por su sustituto aprobado
- **THEN** el cambio exige un RFC en CCB y pasar en verde la prueba de aceptación positiva y negativa definida para esa herramienta antes de fusionarse
