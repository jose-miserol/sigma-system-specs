# Spec Delta: Matriz normativa atómica verificable en CI

## Purpose

Formaliza la trazabilidad atómica 1:1 desde cada unidad normativa activa del catálogo derivado de los documentos PDF hasta los artefactos exactos de `canonical/`, respaldada por `audit/schemas/rule-matrix.v1.schema.json` (Draft 2020-12), `check_rule_matrix.py`, el DAG acíclico y vistas derivadas reproducibles.

## ADDED Requirements

### Requirement: Partición atómica 1:1 y mapeo ordenado de coverage_status
El archivo `canonical/rule-matrix.yaml` MUST declarar exactamente una entrada por cada `rule_id` perteneciente a los documentos activos de `documents[]` en `docs/normativa/rule-catalog.yaml`, aplicando una tabla ordenada de precedencia sobre `scope_classification`, `validity_status`, `decisions[].conflicting_rules[]`, `external_law_refs[]` y artefactos declarados sin fijar un conteo estático en código.

#### Scenario: Cobertura completa y tabla ordenada por regla activa
- **GIVEN** `docs/normativa/rule-catalog.yaml` (`276` unidades activas en Sprint 0: `198 IN_SCOPE_S0`, `25 PARTIALLY_EXCLUDED_SENIORITY_ONLY`, `53 EXCLUDED_S0_SCOPE`; `245 IN_FORCE`, `31 PARTIALLY_AMENDED`) y `canonical/rule-matrix.yaml`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `verification/validators/check_rule_matrix.py` y `test_schemas.py`
- **THEN** comprueba igualdad exacta de conjuntos de `rule_id` activos y valida contra `audit/schemas/rule-matrix.v1.schema.json` (`Draft 2020-12`, `$id` oficial, `additionalProperties: false`, YAML 1.2 con `ruamel.yaml` y `allow_duplicate_keys=False`)
- **AND** evalúa en orden la primera rama aplicable: (1) `EXCLUDED_S0_SCOPE`/`PHASE_2_DEFERRED`/`REPEALED_BY_RESOLUTION` o `validity_status = REPEALED` → `OUT_OF_SPRINT0_SCOPE`; (2) `PARTIALLY_EXCLUDED_SENIORITY_ONLY` → `PARTIALLY_IMPLEMENTED_SENIORITY_ONLY`; (3) `IN_SCOPE_S0` en `decisions[].conflicting_rules[]` (o `institutional_decision_id`) de una `CLASS_3_FLOW_BLOCKING` con `blocking_gate_active = true` → `BLOCKED_BY_DECISION`; (4) `IN_SCOPE_S0` con `len(external_law_refs) > 0` y `artifacts = []` → `EXTERNAL_LAW_BOUNDARY`; (5) `IN_SCOPE_S0` con `>= 1` artefacto real → `IMPLEMENTED`; (6) `IN_SCOPE_S0` restante con `artifacts = []` → `DECLARATIVE_NO_SOFTWARE_FLOW` (con `rationale` revisado por `RI`)
- **AND** exige `amendment_note` no vacío en toda regla con `validity_status = PARTIALLY_AMENDED`

#### Scenario: Rechazo de regla faltante, duplicada, YAML inválido o mapeo incompatible
- **GIVEN** un PR que omite o duplica un `rule_id`, introduce claves YAML duplicadas, añade propiedades no declaradas o asigna `OUT_OF_SPRINT0_SCOPE` a una regla `IN_SCOPE_S0` (o `IMPLEMENTED` a `REPEALED_BY_RESOLUTION`)
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `check_rule_matrix.py` y `test_rule_matrix.py`
- **THEN** CI falla en rojo reportando el error de esquema o partición

### Requirement: Integridad referencial estricta y preservación del DAG sin ciclos
Toda referencia declarada en `canonical/rule-matrix.yaml` MUST resolverse contra elementos reales en `canonical/`, `docs/normativa/institutional-decisions.yaml` o `docs/normativa/external-boundary.yaml`, preservando el DAG acíclico en `check_referential_integrity.py`.

#### Scenario: Resolución de artefactos, columnas, DEC-* y EXT-* con reciprocidad
- **GIVEN** una entrada en `canonical/rule-matrix.yaml` validada según su `coverage_status`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `check_rule_matrix.py` y `check_referential_integrity.py`
- **THEN** exige `>= 1` artefacto real (`tables`, `columns`, `stories`, `openapi_operations`, `fsm_transitions`, `rbac_permissions`, `ux_routes`) en `IMPLEMENTED` y `>= 1` tabla/columna histórica de antigüedad (`0` workflows/alertas) en `PARTIALLY_IMPLEMENTED_SENIORITY_ONLY`
- **AND** exige `>= 1` `DEC-*` existente en `BLOCKED_BY_DECISION` con reciprocidad `rule_id ∈ conflicting_rules` (o `institutional_decision_id`), y `>= 1` `law_id` `EXT-*` existente en `external-boundary.yaml` con reciprocidad `rule_id ∈ cited_by_rules` en `EXTERNAL_LAW_BOUNDARY` (sin exigir `verified_by_primary_source: true` en Sprint 0)
- **AND** verifica toda `<tabla>` y `<tabla>.<columna>` sin calificar en `schema.dbml` y `migrations/*.sql`, y los demás IDs en sus fuentes canónicas
- **AND** comprueba en `check_dag_no_cycles()` que `rule-matrix.yaml` es nodo agregador acíclico (ningún otro archivo de `canonical/` lo importa) sin ciclos ni referencias `fsm -> openapi`

#### Scenario: Error ante referencia rota y autorización independiente de cambios en la matriz
- **GIVEN** un PR que apunta a un ID/columna/DEC/EXT inexistente o cuyo autor intenta aprobar su propio cambio en `canonical/rule-matrix.yaml`
- **WHEN** `[AUTOMATIZADO: CI]` y `[MANUAL: RI/CCB]` evalúan el PR
- **THEN** CI rechaza el PR indicando el `rule_id` roto y las reglas de gobierno impiden la aprobación sin recusación (`author != approver`)

### Requirement: Vistas derivadas reproducibles de las cuatro matrices en docs/generated/
El generador `verification/validators/generate_docs.py` MUST producir y comprobar bit a bit las `4` vistas derivadas (`traceability-matrix.{md,csv}` y `rule-coverage-matrix.{md,csv}`) manteniendo compatibilidad con `check_citations.py`.

#### Scenario: Comprobación bit a bit de vistas derivadas
- **GIVEN** `canonical/traceability.yaml` y `canonical/rule-matrix.yaml` válidos
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `generate_docs.py --check`
- **THEN** verifica las `4` vistas bit a bit y falla ante cualquier edición manual en `docs/generated/`
