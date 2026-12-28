# Proposal

## Why

Tras certificar `CERT-SPEC v1.1.0`, los `3` reglamentos de Sprint 0 de la Universidad Nacional Experimental de Guayana (UNEG) están transcritos al `100 %` en `docs/normativa/rule-catalog.yaml` (`276` unidades activas), pero `canonical/traceability.yaml` solo registra `7` enlaces gruesos archivo→archivo (`TRC-001`–`TRC-007`) y los artefactos de `canonical/` tienen `0` referencias formales `REG-*`. Sin una matriz atómica máquina-verificable ni anclaje bidireccional, cualquier edición futura en especificaciones puede romper la correspondencia entre artículos de los documentos en formato de documento portátil (PDF) y las tablas, transiciones de máquina de estados finitos extendida (EFSM), contratos de interfaz abierta (OpenAPI), historias, permisos de control de acceso basado en roles (RBAC) o rutas de experiencia de usuario (UX). Además, repetir auditorías genéricas con modelos de lenguaje (LLM) produce rendimientos decrecientes frente a parámetros numéricos y autoridades firmantes.

## What Changes

Para que desarrolladores, aseguramiento de calidad (`QA`), el revisor independiente (`RI`) y las autoridades de la UNEG dispongan de trazabilidad auditable artículo por artículo en integración continua (CI), este cambio incorpora tres capacidades incrementales sobre Sprint 0:

- **Matriz normativa atómica (`atomic-normative-matrix`):** crea `canonical/rule-matrix.yaml`, su octavo esquema en notación de objetos de JavaScript (JSON Schema Draft 2020-12) en `audit/schemas/rule-matrix.v1.schema.json`, el validador determinista `verification/validators/check_rule_matrix.py` con su suite negativa `test_rule_matrix.py` y las vistas derivadas de solo lectura `docs/generated/rule-coverage-matrix.md` y `.csv`.
- **Anclaje canónico bidireccional (`bidirectional-canonical-anchoring`):** añade referencias normalizadas `REG-*`, `DEC-*` u `OPERATIONAL_EXTENSION` dentro de los `6` archivos de `canonical/` (`fsm.yaml`, `stories.yaml`, `openapi.yaml` vía `x-normative-refs`, `rbac.yaml` extendiendo `verification/validators/rbac.v1.schema.json`, `ux-routes.yaml` y `Note:` por tabla en `schema.dbml`), recalcula los `7` hashes `TRC-*` en `canonical/traceability.yaml` con nueva revisión `RI-01`, y verifica simetría en CI conservando el grafo acíclico dirigido (DAG) sin ciclos.
- **Verificación quirúrgica de parámetros duros (`hard-parameter-normative-verification`):** define un catálogo verificable `audit/hard-parameters-expected.yaml`, su suite determinista `verification/validators/test_hard_parameters.py` y una ronda dirigida de dos familias independientes de modelos contra el texto literal de `rule-catalog.yaml` y las páginas PNG, cerrando mediante control de cambios (CCB) con `CERT-SPEC v1.2.0`.

## Capabilities

### New Capabilities

- `atomic-normative-matrix`: Partición exacta 1:1 del `100 %` de los `rule_id` activos derivados de `documents[]` (`276` en Sprint 0) hacia artefactos reales o clasificaciones cerradas, validada por JSON Schema `v1` y CI con vistas derivadas reproducibles.
- `bidirectional-canonical-anchoring`: Anclaje explícito `REG-*`/`DEC-*`/`OPERATIONAL_EXTENSION` en los `6` artefactos de `canonical/` (excluyendo Fase 2), actualización de `rbac.v1.schema.json` y `canonical/traceability.yaml`, y simetría bidireccional en CI.
- `hard-parameter-normative-verification`: Auditoría especializada de plazos, porcentajes, puntajes, quórum, cantidades y órganos competentes respaldada por `audit/hard-parameters-expected.yaml`, `test_hard_parameters.py`, hallazgos en `audit/findings-ledger.yaml` y recertificación `CERT-SPEC v1.2.0`.

### Modified Capabilities

- Ninguna; las especificaciones fundacionales continúan activas en `openspec/changes/sigma-core-specifications/` sin reabrir sus tareas ya cerradas.

## Fuera de alcance (Non-Goals)

No modifica la capa frontend Next.js 16 + Bun (`src/`), no sustituye la ratificación externa de la UNEG para las `13` decisiones `CLASS_3_FLOW_BLOCKING` (`[ ] 2.2` ni `CERT-RELEASE`), no incorpora los `2` PDFs de Fase 2 (`RSI_2006_CU-O-04-196.pdf` y `MDC_2026_DRAFT-v0.0.1.pdf`) al alcance funcional de Sprint 0 ni altera `CERT-BUILD` (`7.1`–`7.3`).

## Plan de reversión

Los cambios declarativos y validadores se revierten mediante `git revert` en rama corta sin tocar `baseline/v0` ni el repositorio externo de evidencias. Si la auditoría de parámetros duros requiere corregir semillas o restricciones en base de datos ya aplicada, se avanza siempre hacia adelante (*roll-forward*) bajo `Expand/Contract` con migración numerada `0013+` usando `ON CONFLICT (codigo) DO UPDATE SET ...` (nunca `DO NOTHING`) y prueba `pgTAP` sobre datos precargados. Toda edición en `canonical/` invalida `CERT-SPEC v1.1.0` hasta emitir `CERT-SPEC v1.2.0`.

## Áreas sensibles

- **Autorización (RBAC/EFSM):** amplía `verification/validators/rbac.v1.schema.json` conservando `additionalProperties: false` y verifica que el órgano facultado en el PDF coincida con el rol autorizado sin alterar la línea base (`33` roles humanos, `9` agentes y `188` permisos) ni el bloqueo de Fase 2.
- **Contratos HTTP y esquemas de datos:** añade `x-normative-refs` en `openapi.yaml` (`Redocly CLI` con `0` errores y `0` advertencias) y el octavo esquema `audit/schemas/rule-matrix.v1.schema.json`.
- **Migraciones de base de datos:** solo se emiten migraciones `0013+` si la auditoría confirma una discrepancia real en `sigma_core.regla_plazo` (`0012_completeness_schema_and_seeds.sql`) o restricciones `CHECK`.
- **CI/CD y datos personales (PII):** exige **aprobación humana explícita** conforme a `AGENTS.md` regla 6 antes de editar `.github/workflows/ci.yml` para incorporar `check_rule_matrix.py`, `check_rbac.py`, `test_rule_matrix.py` y `test_hard_parameters.py` en `qa-stage-1`, manteniendo `0` secretos y `0` PII real.

## Impact

Alcanza `canonical/rule-matrix.yaml`, los `6` archivos de `canonical/`, `canonical/traceability.yaml`, `audit/schemas/rule-matrix.v1.schema.json`, `audit/hard-parameters-expected.yaml`, `audit/hard-parameters-audit-report.md`, `verification/validators/{rbac.v1.schema.json,test_rbac.py,check_rule_matrix.py,test_rule_matrix.py,test_hard_parameters.py,test_schemas.py,check_referential_integrity.py,generate_docs.py}`, `docs/generated/{traceability-matrix,rule-coverage-matrix}.{md,csv}`, `docs/adr/{ADR-0001.md,ADR-0005.md}`, `docs/{architecture,threat-model}.md`, `audit/findings-ledger.yaml`, `audit/runs-manifest.sha256`, `docs/certification/`, `.github/workflows/ci.yml` (previa aprobación humana) y `sigma-system-specs-evidence-runs/`.
