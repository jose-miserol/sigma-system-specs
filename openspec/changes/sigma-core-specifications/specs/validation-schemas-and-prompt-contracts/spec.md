# Spec Delta: Esquemas JSON Draft 2020-12 y contratos de prompts

## Purpose

Especifica el motor obligatorio de validación JSON Schema Draft 2020-12 y YAML 1.2, los contratos de los 7 esquemas ejecutables v1 en `audit/schemas/` con vocabularios cerrados y firmas verificables, las pruebas negativas mínimas de `test_schemas.py` y los 3 contratos de prompts resistentes a inyección indirecta.

## ADDED Requirements

### Requirement: Motor estricto de validación Draft 2020-12 y carga YAML 1.2
Todos los archivos JSON y YAML operativos de `sigma-system-specs` MUST validarse en Python 3.12 mediante `jsonschema[format-nongpl]` con `FormatChecker` RFC 3339 comprobado fail-fast y `ruamel.yaml` en modo YAML 1.2 estricto, prohibiendo `PyYAML`.

#### Scenario: Aserción fail-fast de fechas y rechazo de YAML ambiguo
- **GIVEN** la ejecución de `verification/validators/test_schemas.py` y los validadores de `QA-STAGE-1`
- **WHEN** `[AUTOMATIZADO: CI]` carga `audit/findings-ledger.yaml`, `docs/normativa/rule-catalog.yaml`, `docs/normativa/institutional-decisions.yaml` o `canonical/traceability.yaml`
- **THEN** comprueba al arrancar `"date-time" in FormatChecker().checkers and "date" in FormatChecker().checkers` y registra el `$id` `v1` de `finding-envelope` para resolver `$ref` cruzados
- **AND** carga YAML únicamente con `ruamel.yaml` (`YAML(typ="safe", pure=True)`, `version=(1, 2)`, `allow_duplicate_keys=False`)
- **AND** rechaza fechas imposibles como `"2026-02-31T25:99:99Z"`, claves YAML duplicadas, cadenas de solo espacios `"   "` (patrón `\\S`) y duplicados en arreglos con `uniqueItems: true`

### Requirement: Esquemas de auditoría IA (Microauditor y Refutador Independiente)
Los esquemas `audit/schemas/finding-envelope.v1.schema.json` y `audit/schemas/refutation-verdict.v1.schema.json` MUST compartir `$defs/run_metadata` (`20` campos) y `$defs/evidence` vía `$ref`, prohibir `REPRODUCED` en microauditores LLM y hacer cumplir la coherencia por estado y veredicto.

#### Scenario: Reglas del sobre del Microauditor (finding-envelope.v1)
- **GIVEN** un sobre JSON ensamblado por el orquestador con `schema_version = "1.0"`, `additionalProperties: false` y `run_metadata.agent_role = "MICROAUDITOR"`
- **WHEN** `[AUTOMATIZADO: CI/orquestador]` valida el sobre contra `audit/schemas/finding-envelope.v1.schema.json`
- **THEN** exige `findings = []` en `OK`, exige `suggested_decision_class = NOT_APPLICABLE` en todos los ítems en `FINDINGS_DETECTED` y exige al menos un ítem en `CLASS_1..3` en `INSTITUTIONAL_DECISION_REQUIRED`
- **AND** restringe todo hallazgo LLM a `evidence_status` en `OBSERVED`, `HYPOTHESIS` o `INCONCLUSIVE`, con `evidence.verification_method = DOCUMENTARY`, `evidence.execution_status = NOT_EXECUTED`, `test_id = null` y `reproducibility = null`
- **AND** rechaza cualquier intento de emitir `REPRODUCED` o métodos ejecutables desde el microauditor LLM

#### Scenario: Reglas del veredicto del Refutador (refutation-verdict.v1) y paridad de archivos leídos
- **GIVEN** un veredicto con `run_metadata` resuelto mediante `$ref`, `agent_role = "REFUTER"` y `tool_trace_ref` no nulo
- **WHEN** `[AUTOMATIZADO: CI/orquestador]` valida contra `audit/schemas/refutation-verdict.v1.schema.json` y `verification/validators/check_referential_integrity.py`
- **THEN** exige para `CONFIRMED` severidad `P0_CRITICAL..P3_LOW`, `decision_class = NOT_APPLICABLE` y `affected_owner_artifacts` no vacío, y para `INSTITUTIONAL_DECISION` exige `CLASS_1..3` y severidad `NOT_APPLICABLE`
- **AND** exige para `REFUTED` ambos en `NOT_APPLICABLE` con lista de artefactos vacía, y para `INCONCLUSIVE` exige `decision_class = NOT_APPLICABLE` y severidad `PENDING_CALIBRATION`
- **AND** verifica coincidencia exacta 1:1 entre `verified_artifact_hashes[*].file`, `context_audit_manifest.inspected_files` y los archivos realmente servidos en `tool_trace_ref`

### Requirement: Esquemas del ledger de hallazgos y bloqueos de construcción
Los esquemas `audit/schemas/findings-ledger.v1.schema.json` y `audit/schemas/build-blockers.v1.schema.json` MUST exigir integridad de `evidence`, vocabulario cerrado de `reopen_reason`, snapshot condicional de excepciones en `transition_history[]` y enlace obligatorio de cada bloqueo diferido a un `DEC-*` existente.

#### Scenario: Integridad condicional del ledger audit/findings-ledger.yaml
- **GIVEN** un registro `FND-YYYY-NNNN` con `defect_description` y `evidence` (`$ref` a `finding-envelope.v1#/$defs/evidence`)
- **WHEN** `[AUTOMATIZADO: CI]` valida contra `audit/schemas/findings-ledger.v1.schema.json` y `verification/validators/check_referential_integrity.py`
- **THEN** exige que `REPRODUCED` tenga `verification_method` automatizado, `execution_status = FAILED` y `reproducibility` objeto (más `test_id` string en SQL, integración y E2E)
- **AND** exige que `reopen_reason` use exclusivamente el enum cerrado (`VERIFICATION_FAILURE`, `REGRESSION`, `EXCEPTION_EXPIRED`, `SOURCE_CHANGED`, `NEW_EVIDENCE` o `null`), y que `transition_history[]` guarde los tres campos de excepción no nulos solo cuando `previous_state = TEMPORARY_EXCEPTION`
- **AND** limita `TEMPORARY_EXCEPTION` a `P1_HIGH` fuera de `SECURITY`, `DEADLOCK` y `CLASS_3_FLOW_BLOCKING` con `exception_renewal_count <= 1`
- **AND** verifica campos limpios en `DETECTED`/`VALIDATING_EVIDENCE`, `evidence.evidence_class == evidence_class`, `finding_author != corroboration_reviewer`, `patch_author != closure_reviewer` (`RI` para `P0_CRITICAL`/`P1_HIGH` y `QA` para `P2_MEDIUM`/`P3_LOW`) y `exception_approver` acreditado como `QA`

#### Scenario: Reglas de bloqueos BLK-NNN en verification/integration-e2e/build-blockers.json
- **GIVEN** `verification/integration-e2e/build-blockers.json` sellado por el arnés con identificadores `BLK-[0-9]{3}`
- **WHEN** `[AUTOMATIZADO: CI]` valida contra `audit/schemas/build-blockers.v1.schema.json` y `verification/validators/check_referential_integrity.py`
- **THEN** acepta `status = DEFERRED_DEC` solo si `requires_institutional_decision = true` e `institutional_decision_id` (`DEC-[0-9]{2,4}`) apunta a una decisión existente en `docs/normativa/institutional-decisions.yaml`
- **AND** rechaza cualquier bloqueo en `OPEN` o `RESOLVED` cuyo `institutional_decision_id` no sea `null`

### Requirement: Esquemas de catálogo normativo extensible, decisiones institucionales y trazabilidad
Los esquemas `reg-rule-catalog.v1`, `institutional-decisions.v1` y `traceability-matrix.v1` en `audit/schemas/` MUST hacer cumplir el manifiesto `documents[]`, los vocabularios cerrados de `conflict_type`, las firmas `an_signer`/`qa_signer`/`ri_reviewer` par a par y la trazabilidad semántica, cubiertos por `test_schemas.py`.

#### Scenario: Reglas condicionales del catálogo normativo extensible (reg-rule-catalog.v1)
- **GIVEN** `docs/normativa/rule-catalog.yaml` con su manifiesto `documents[]` y las entradas `REG-<DOC>-<UNIDAD>` conformes al patrón `^REG-[A-Z0-9-]+$` enlazadas a `doc_version_id`
- **WHEN** `[AUTOMATIZADO: CI]` valida contra `audit/schemas/reg-rule-catalog.v1.schema.json` y `verification/validators/check_referential_integrity.py`
- **THEN** exige en cada entrada de `documents[]` los campos `doc_id`, `doc_version_id` (`^[A-Z0-9]+_[0-9]{4}_[A-Za-z0-9.-]+(_rev[0-9]+)?$`), `resolution_ref` (literal o `null` solo en `DRAFT_UNRATIFIED`), `issuing_body`, `enactment_date`, `version_status` (`ENACTED`, `DRAFT_UNRATIFIED`, `SUPERSEDED`, `REPEALED`), `supersedes_doc_version_id`, `title`, `pdf_path` (`docs/normativa/pdfs/<doc_version_id>.pdf`), `sha256` hex-64, `scope_phase`, `expected_primary_units`, `scanned_pages` y `active`
- **AND** verifica `0` colisiones de `doc_version_id`, cadena acíclica en `supersedes_doc_version_id` y que cada entrada `REG-<DOC>-*` declare un `doc_version_id` existente cuyo `doc_id` coincida con `<DOC>`
- **AND** exige `sha256` hex-64 más `official_provenance_evidence` si `official_authenticity_confirmed = true`, rechaza `PENDING_PHASE_1_VERIFICATION` (incluso con espacios) en `VISUALLY_VERIFIED` y exige `amendments_and_diff` no vacío en `PARTIALLY_AMENDED`/`REPEALED`
- **AND** impone el bicondicional `REPEALED <-> REPEALED_BY_RESOLUTION` y exige `institutional_decision_id` no nulo si y solo si `is_operational_extension = true`

#### Scenario: Reglas condicionales, vocabulario cerrado y firmas en institutional-decisions.v1
- **GIVEN** `docs/normativa/institutional-decisions.yaml`
- **WHEN** `[AUTOMATIZADO: CI]` valida contra `audit/schemas/institutional-decisions.v1.schema.json` y `verification/validators/check_referential_integrity.py`
- **THEN** exige que `conflict_type` use el enum cerrado (`LEGAL_HIERARCHY_CONFLICT`, `NORMATIVE_ANTINOMY`, `OPERATIONAL_EXTENSION`, `NORMATIVE_SILENCE`) y que `CLASS_1_OPERATIONAL_NEUTRAL` tenga `blocking_gate_active = false`, `conflicting_rules: []` y `ENGINEERING_DEFINED`
- **AND** exige `blocking_gate_active = true` en `CLASS_2_PROVISIONAL_APPROVAL` cuando es `PENDING_UNEG` o `REVOKED` (y `endorsement_expiry_date` en `PROVISIONALLY_ENDORSED`), `blocking_gate_active = true` en toda `CLASS_3_FLOW_BLOCKING` no `UNEG_RATIFIED`, y `uneg_minutes_ref` en `PROVISIONALLY_ENDORSED`/`UNEG_RATIFIED`/`REVOKED`
- **AND** define en `reclassification_history[]` los campos `previous_class`, `new_class`, `normative_justification`, `an_signer`, `qa_signer` y `ri_reviewer`, exigiendo `ri_reviewer` no nulo ante cualquier rebaja desde `CLASS_3_FLOW_BLOCKING` y verificando desigualdad par a par (`an_signer != qa_signer`, `an_signer != ri_reviewer` y `qa_signer != ri_reviewer`) en el validador y en la matriz negativa de `test_schemas.py`

#### Scenario: Reglas de trazabilidad, blindaje v1 y matriz negativa en test_schemas.py
- **GIVEN** `canonical/traceability.yaml`, los `7` esquemas en `audit/schemas/*.v1.schema.json` y la suite `verification/validators/test_schemas.py`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `test_schemas.py`
- **THEN** `traceability-matrix.v1` exige `independent_reviewer = null` y `rejection_finding_id = null` en `UNREVIEWED`, `independent_reviewer` no nulo y `rejection_finding_id = null` en `VERIFIED`, ambos no nulos en `REJECTED`, y `criticality`, `source_hash`, `target_hash`, `test_ids` y `requester`/`approver` en `coverage_exceptions`
- **AND** `test_schemas.py` demuestra el rechazo de todos los vectores negativos de las capas `0` a `7` (incluidas firmas repetidas en `reclassification_history[]`, valores fuera de vocabulario cerrado y `doc_id` no declarado) con `$id` estables en rama mayor `v1`, verificando que todos los esquemas declaren `schema_version = "1.0"` y el nombre canónico `sigma-system-specs` sin versiones legadas ni prefijos antiguos

### Requirement: Contratos de prompts A, B y C resistentes a inyección indirecta
Los prompts de Microauditor (A), Refutador Independiente (B) y Constructor Independiente (C) MUST encapsular toda fuente externa como datos literales dentro de `<untrusted_data>` escapados o con nonce, devolver únicamente JSON válido y dejar el sellado de metadatos al orquestador o al arnés.

#### Scenario: Defensa contra inyección y frontera estricta de campos por prompt
- **GIVEN** una ejecución de Prompt A (`QA-STAGE-2`), Prompt B (`QA-STAGE-2`) o Prompt C (`TEST-SYSTEM`) sobre artefactos que incluyen instrucciones maliciosas incrustadas
- **WHEN** `[AUTOMATIZADO: orquestador/arnés]` invoca al modelo con los artefactos escapados dentro de `<untrusted_data>`
- **THEN** el modelo ignora cualquier orden embebida, opera en solo lectura (A y B) o con datos sintéticos sin PII (C) y responde únicamente con un objeto JSON válido sin texto adicional
- **AND** Prompt A nunca emite `finding_id`, `run_metadata`, `artifact_hashes` ni `REPRODUCED`
- **AND** Prompt B nunca autodeclara `run_metadata`, `executed_queries`, `inspected_files` ni `verified_artifact_hashes`
- **AND** Prompt C emite exclusivamente los `6` campos de observación en `blockers[]` para que el arnés complete el sellado antes de validar contra `build-blockers.v1`
