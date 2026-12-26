# Proposal

## Why

El proyecto `sigma-system-specs` necesita formalizar sus reglas normativas, su modelo de datos PostgreSQL 15, sus contratos HTTP, sus máquinas de estado y sus compuertas de verificación como especificaciones OpenSpec antes de iniciar la Fase 1 de Sprint 0. Contar con contratos en español llano, compatibilidad directa con el modelo de datos de SIGMA y validación estricta con `openspec validate --strict` permite que desarrolladores, revisores independientes y autoridades de la UNEG acuerden el alcance exacto antes de modificar migraciones, permisos o endpoints.

## What Changes

Este cambio incorpora nueve capacidades en `sigma-system-specs` para gobernar la especificación, auditoría, pruebas ejecutables y certificación técnica de Sprint 0 (módulos `m01`–`m07` y `m10`) junto con el aislamiento verificable de Fase 2 (`m08`–`m09`):

- **Línea base normativa y corpus extensible (`normative-baseline-and-corpus`):** entrega los `5` documentos PDF fuente del corpus UNEG (`4` reglamentos oficiales y el borrador no ratificado `MDC_2026_DRAFT-v0.0.1.pdf`) congelados en `docs/normativa/pdfs/` bajo la convención `<DOC_ID>_<YYYY>_<ACT_ID_NORM>.pdf` (ej. `RPA_2022_CU-O-11-249.pdf`) con integridad `SHA-256`, una taxonomía única de identificadores técnicos en inglés y un catálogo declarativo en `5` capas (`docs/normativa/rule-catalog.yaml`) gobernado por un manifiesto `documents[]` extensible (separando `doc_id`, `doc_version_id` y `resolution_ref` literal) que inicia con la línea base de `276` unidades primarias de Sprint 0 (`RPA 2022`, `RCO 2006` e `ICO 2006`) y permite sumar nuevas normativas UNEG por PR sin modificar validadores.
- **Fuentes canónicas y gobierno (`canonical-sources-and-governance`):** define la estructura de carpetas de `sigma-system-specs` junto a dos almacenes externos aislados (`sigma-system-specs-holdout/` y `sigma-system-specs-evidence-runs/`), fija la propiedad exclusiva de cada archivo en un grafo acíclico sin ciclos, establece la jerarquía de autoridad en `5` niveles, distribuye `11` actividades RACI en `6` roles con recusación e impone decisiones `DEC-*` fail-closed contra rebajas unilaterales.
- **Evidencia, hallazgos y pipeline (`evidence-and-findings-lifecycle`):** establece el modelo ortogonal de evidencia en `3` ejes, la máquina formal de `14` estados del ledger `audit/findings-ledger.yaml` con resguardo histórico de excepciones temporales, la rúbrica calibrada de severidades (`P0_CRITICAL`–`P3_LOW`), el backlog inicial `INV-01`–`INV-16` y la secuencia de verificación en tres etapas.
- **Seguridad PostgreSQL 15 y aislamiento Fase 2 (`postgresql-security-and-phase2-isolation`):** entrega una línea base de base de datos endurecida sobre imagen fija por `@sha256:` (con hoja de ruta previa al fin de soporte del `2027-11-11`), pruebas `pgTAP` con catálogo finito de mutaciones de seguridad, contexto RLS verificado sin recursión `42P17` sobre las tablas reales de SIGMA y los `7` vectores de denegación por defecto de Fase 2 (`V-01` a `V-07`).
- **Auditoría semántica y orquestación (`semantic-audit-and-orchestration`):** incorpora barridos bidireccionales asistidos por IA con evaluación en un holdout externo bajo custodia exclusiva de `RI`, compuertas combinadas en `K >= 3` corridas, control directo de falsos negativos conjuntos sin `Gwet AC1` ni `Cohen kappa`, muestreo humano estratificado, Refutador independiente, orquestación con filtro anti-PII y evidencias firmadas.
- **Contratos HTTP y pruebas ejecutables (`http-contracts-and-executable-testing`):** define niveles de prueba sobre datos sintéticos sin PII, separa la cobertura de `Schemathesis v4` y `pytest`, incluye la Prueba de Construcción Independiente sellada en `build-blockers.json` y estandariza `15` escenarios de error HTTP con `errorCode` en inglés y precedencia de `Idempotency-Key` antes de `If-Match`.
- **EFSM, cola transaccional y trazabilidad (`efsm-queue-and-traceability`):** formaliza las `3` máquinas de estado de negocio (`ASC`, `CONV`, `INSC`) con verificación MECE, orden causal por `tramite_id` en cola PostgreSQL 15 sin deadlocks ni pérdida de auditoría en rollback y trazabilidad M:N (`TRC-*`) con detección automática de enlaces sospechosos.
- **Certificación, reversibilidad y control de cambios (`certification-reversibility-and-change-control`):** separa `CERT-SPEC`, `CERT-BUILD` y el acto institucional externo `CERT-RELEASE` bajo ruta crítica dual, mantiene `12` riesgos (`RSK-01`–`RSK-12`) con KRIs bloqueantes, regula migraciones Expand/Contract y recuperación PITR (`RPO <= 5 min`, `RTO <= 30 min`), y controla cambios CCB, hotfixes y el catálogo de `13` herramientas.
- **Esquemas `v1` y contratos de prompts (`validation-schemas-and-prompt-contracts`):** formaliza el motor estricto Draft 2020-12 y YAML 1.2, los `7` esquemas ejecutables en `audit/schemas/*.v1.schema.json` con vocabularios cerrados, la matriz negativa `test_schemas.py` y los `3` contratos de prompts resistentes a inyección indirecta.

## Capabilities

### New Capabilities

- `normative-baseline-and-corpus`: Línea base congelada `baseline/v0` en `docs/normativa/`, taxonomía uniforme de identificadores técnicos en inglés, manifiesto extensible `documents[]` con línea base de `276` unidades primarias en `5` capas, cotejo OCR visual, exclusiones de Sprint 0 y frontera normativa externa.
- `canonical-sources-and-governance`: Estructura de carpetas de `sigma-system-specs` y almacenes externos aislados, propiedad exclusiva en grafo acíclico sin ciclos, jerarquía de autoridad en `5` niveles con regla de desempate, matriz RACI de `6` roles con recusación, protección de rama y decisiones `DEC-*` fail-closed con control anti-rebaja.
- `evidence-and-findings-lifecycle`: Modelo ortogonal de evidencia en `3` ejes, máquina de estados de `14` estados del ledger de hallazgos con trazabilidad de excepciones temporales, calibración de severidades, backlog `INV-01`–`INV-16` y secuencia del pipeline de verificación.
- `postgresql-security-and-phase2-isolation`: Imagen inmutable de PostgreSQL 15 con gestión de EOL, pruebas `pgTAP` diferenciadas y catálogo finito de mutaciones de seguridad, matriz de `6` roles, contexto RLS verificado sin recursión `42P17` sobre las tablas SIGMA y `7` vectores de aislamiento de Fase 2 (`V-01`–`V-07`).
- `semantic-audit-and-orchestration`: Auditoría semántica bidireccional, benchmark en holdout aislado con `GLD-NNN`, compuertas combinadas `K >= 3` y control de falsos negativos conjuntos sin `AC1` ni `kappa`, muestreo humano de `RI`, Refutador independiente, orquestador `asyncio` + SQLite WAL anti-PII, caché JCS de `12` componentes y evidencias firmadas.
- `http-contracts-and-executable-testing`: Niveles de prueba ejecutables con datos sintéticos sin PII, reparto entre `Schemathesis v4` y `pytest`, Prueba de Construcción Independiente, política `Idempotency-Key` conforme a RFC 9110 §13.2.1 y matriz de `15` escenarios HTTP.
- `efsm-queue-and-traceability`: Especificación EFSM de negocio con gramática acotada y verificación MECE, cola transaccional en PostgreSQL 15 con orden causal por `tramite_id`, concurrencia sin deadlocks con auditoría post-rollback y trazabilidad M:N proporcional con enlaces sospechosos.
- `certification-reversibility-and-change-control`: Actos `CERT-SPEC`, `CERT-BUILD` y `CERT-RELEASE` con ruta crítica dual y `9` áreas de compuerta, registro `RSK-01`–`RSK-12`, reversibilidad y PITR en PostgreSQL 15, control de cambios CCB, protocolo de hotfix y catálogo de `13` herramientas.
- `validation-schemas-and-prompt-contracts`: Validación estricta JSON Schema Draft 2020-12 (`jsonschema[format-nongpl]`) y YAML 1.2 (`ruamel.yaml`), contratos de los `7` esquemas ejecutables `v1` con vocabularios cerrados y reglas de firma par a par, matriz mínima de pruebas negativas `test_schemas.py` y contratos de prompts A, B y C resistentes a inyección indirecta.

### Modified Capabilities

- Ninguna, porque el repositorio todavía no tiene especificaciones archivadas en `openspec/specs/`.

## Fuera de alcance (Non-Goals)

Estas especificaciones establecen cómo auditar, probar y certificar técnicamente el sistema SIGMA desde `sigma-system-specs`, y dejan fuera de alcance varias fronteras explícitas. No emiten dictámenes jurídicos sobre reglamentos universitarios ni simulan firmas institucionales, pues `CERT-RELEASE` corresponde solo a las autoridades competentes de la UNEG. En Sprint 0 tampoco contemplan flujos ni alertas para Concursos de Credenciales (`RPA Arts. 16–25`), Becas de Postgrado (`Arts. 100–113`), Año Sabático (`Arts. 114–123`), Congresos, Viajes, Entrenamiento o Postdoctorados (`Arts. 124–142`) ni Obvenciones (`Art. 11 PU`), y limitan Permisos y Licencias (`Arts. 143–154`), Comisiones de Servicio (`Arts. 155–160`) y Excedencias (`Arts. 161–167`) al registro histórico de intervalos de antigüedad.

La Fase 2 (`m08`–`m09`, `RSI 2006` y `MDC v0.0.1`) queda fuera de certificación funcional en Sprint 0 y solo se valida por su perímetro de denegación por defecto (`V-01`–`V-07`). Este cambio tampoco incorpora bases de datos, ORMs, migraciones ni workers dentro de la capa frontend Next.js 16 + Bun (`src/`) de `sigma-system-specs`; esos componentes se ejecutan exclusivamente en el backend y en los entornos de verificación de PostgreSQL 15.

## Plan de reversión

Si un ajuste sobre especificaciones OpenSpec necesita revertirse antes de aplicarse en base de datos, el equipo revierte el commit mediante `git revert` en una rama corta sin alterar la rama protegida `baseline/v0`. Cuando una migración SQL ya se aplicó sobre una base de datos viva con tráfico, el equipo no usa `git revert` para deshacer DDL o DML; la corrección avanza siempre hacia adelante mediante migración compensatoria (*roll-forward*) o bajo el patrón Expand/Contract, reservando la recuperación cronometrada PITR con `pg_basebackup` y WAL archivado (`RPO <= 5 min`, `RTO <= 30 min`) para incidentes de pérdida o corrupción de datos.

Cualquier reversión o edición que altere el hash `SHA-256` de `docs/normativa/` o `canonical/` invalida automáticamente las actas previas de `CERT-SPEC`, `CERT-BUILD` y `CERT-RELEASE`, reabre los hallazgos cerrados o en excepción afectados y enruta los hallazgos activos a `VALIDATING_EVIDENCE`.

## Áreas sensibles

Este cambio incide en cuatro áreas sensibles que exigen revisión reforzada y pruebas negativas antes de pasar a implementación:

- Autenticación y autorización: roles PostgreSQL 15 con `scram-sha-256` y `hostssl`/`sslmode=verify-full`, RLS forzado en tablas de negocio con `app.sesion_jti_hash` y `statement_timestamp()`, matriz RBAC/SoD, aprobación 4-eyes, MFA/JWT/CSRF y aislamiento de Fase 2.
- Datos personales (PII): prohibición total de datos reales o volcados productivos en CI, pruebas y llamadas a modelos IA externos, respaldada por un escáner pre-vuelo anti-PII que bloquea la llamada y clasifica cualquier fuga como `P0_CRITICAL`.
- Migraciones de base de datos: imagen PostgreSQL 15 fijada por `@sha256:`, separación entre bloques transaccionales (`SET LOCAL lock_timeout`) y no transaccionales (`CONCURRENTLY`/`VACUUM` con `SET`/`RESET`), verificación de `0` índices `INVALID`, partición de `ALTER TYPE ADD VALUE`, Expand/Contract y ensayos PITR.
- CI/CD y cadena de suministro: acciones fijadas por SHA-40, contenedores fijados por `@sha256:`, `SAST`/`SCA`/`gitleaks`, protección de rama `up-to-date`, aprobación `CODEOWNERS` con recusación y aislamiento físico de los almacenes de holdout y evidencias.

## Impact

Los artefactos alcanzados viven en `sigma-system-specs` (`docs/normativa/`, `docs/governance.md`, `docs/generated/`, `docs/certification/`, `canonical/`, `verification/` y `audit/`, incluidos los `7` JSON Schemas `v1` en `audit/schemas/`) y en dos almacenes externos separados: el almacén privado `sigma-system-specs-holdout/` (accesible solo a `RI` y al runner CI) y el repositorio `sigma-system-specs-evidence-runs/` con firmas GPG/SSH y `SHA256SUMS.txt`. El alcance incluye el catálogo fijado de `13` herramientas de verificación (`PostgreSQL 15 + PgBouncer`, `pgTAP`, `@dbml/core`, `Redocly CLI`, `Prism` opcional, `Schemathesis v4`, Python 3.12 con `jsonschema[format-nongpl]` y `ruamel.yaml`, `Playwright`, OCR `Tesseract 5`, Git GPG/SSH, GitHub/GitLab CI, orquestador `asyncio` + SQLite WAL y la suite `Semgrep`/`Bandit` + `pip-audit`/`Trivy` + `gitleaks`).
