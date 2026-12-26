# Spec Delta: Modelo de evidencia, ciclo de vida de hallazgos y pipeline de verificación

## Purpose

Define cómo se clasifican las evidencias técnicas y normativas en 3 ejes, cómo transita cada hallazgo FND-* por los 14 estados de `audit/findings-ledger.yaml`, cómo se calibran severidades y el backlog INV-01..16, y cómo se encadenan las etapas del pipeline.

## ADDED Requirements

### Requirement: Modelo ortogonal de evidencia en 3 ejes y control sobre evidence_status
Todo hallazgo o resultado de verificación en `sigma-system-specs` MUST clasificarse por `evidence_class`, `verification_method` y `execution_status`, reservando el estado `REPRODUCED` únicamente para corredores deterministas o `QA` y nunca para agentes LLM.

#### Scenario: Criterios de evidencia según clase y promoción a REPRODUCED o CORROBORATED
- **GIVEN** un defecto detectado durante `QA-STAGE-1`, `QA-STAGE-2` o `QA-STAGE-3`
- **WHEN** `[AUTOMATIZADO: CI/QA]` registra su bloque `evidence` con `evidence_class` (`NORMATIVE`, `STRUCTURAL`, `CONTRACTUAL`, `SECURITY` u `OPERATIONAL`), `verification_method` (`DOCUMENTARY`, `STATIC_ANALYSIS`, `COMPILATION`, `SQL_UNIT_TEST`, `MOCK_CONTRACT`, `REAL_INTEGRATION`, `E2E_SYSTEM` o `MANUAL_REVIEW`) y `execution_status` (`NOT_EXECUTED`, `PASSED`, `FAILED`, `BLOCKED` o `INCONCLUSIVE`)
- **THEN** solo `NORMATIVE` exige `normative_citation` literal verificable en `docs/normativa/`, mientras las otras cuatro clases exigen `technical_evidence` reproducible sin requerir cita jurídica
- **AND** `REPRODUCED` exige `execution_status = FAILED` en uno de los seis métodos automatizados con bloque `reproducibility` completo y asignación exclusiva por corredor determinista o `QA`
- **AND** `REPRODUCED` exige `test_id` no nulo en `SQL_UNIT_TEST`, `REAL_INTEGRATION` y `E2E_SYSTEM` (en `MOCK_CONTRACT` no es obligatorio)
- **AND** `CORROBORATED` se promueve por `QA` sin autoría únicamente tras veredicto `CONFIRMED` del Refutador con traza del orquestador o revisión manual independiente con `corroboration_reviewer != finding_author`

#### Scenario: Rechazo de evidencia REPRODUCED fabricada por un microauditor LLM
- **GIVEN** una respuesta de microauditor LLM que intenta marcar `evidence_status = REPRODUCED` o `verification_method = SQL_UNIT_TEST`
- **WHEN** `[AUTOMATIZADO: orquestador]` valida el sobre antes de crear un registro `FND-*`
- **THEN** rechaza el sobre sin registrar ningún hallazgo en `audit/findings-ledger.yaml`

### Requirement: Máquina de estados formal de 14 estados en audit/findings-ledger.yaml
El ledger `audit/findings-ledger.yaml` MUST gestionar cada hallazgo `FND-YYYY-NNNN` con `14` estados canónicos e historial inmutable `transition_history[]`, rechazando cualquier transición que no figure en la tabla formal.

#### Scenario: Transiciones válidas, cierre por severidad y partición de REOPENED
- **GIVEN** los `14` estados canónicos: `10` activos o transitorios (`DETECTED`, `VALIDATING_EVIDENCE`, `IN_REFUTATION`, `INSTITUTIONAL_DECISION`, `INCONCLUSIVE`, `CONFIRMED`, `TEMPORARY_EXCEPTION`, `IN_REMEDIATION`, `REMEDIATED_PENDING_VERIFICATION` y `REOPENED`), `2` cerrados reabribles (`REFUTED` y `CLOSED_VERIFIED`) y `2` terminales absorbentes (`DISCARDED_NO_EVIDENCE` y `DUPLICATE`)
- **WHEN** `[AUTOMATIZADO: CI]` valida una transición del ciclo de vida disparada por un actor autorizado (incluida la salida desde `INSTITUTIONAL_DECISION` tras `UNEG_RATIFIED`, `PROVISIONALLY_ENDORSED`, `REVOKED` o `ENGINEERING_DEFINED`)
- **THEN** el cierre verificado de hallazgos `P0_CRITICAL` y `P1_HIGH` corresponde exclusivamente a `RI`, y el de `P2_MEDIUM` y `P3_LOW` a `QA`, siempre con `patch_author != closure_reviewer`
- **AND** desde `REOPENED` solo se pasa directo a `IN_REMEDIATION` cuando `reopen_reason` es `VERIFICATION_FAILURE`, `REGRESSION` o `EXCEPTION_EXPIRED` con evidencia vigente y sin provenir de `REFUTED`
- **AND** ante `reopen_reason` en `SOURCE_CHANGED` o `NEW_EVIDENCE`, o ante cualquier reapertura desde `REFUTED`, el hallazgo pasa obligatoriamente a `VALIDATING_EVIDENCE`

#### Scenario: Rechazo de transiciones fuera de tabla o desde estados terminales absorbentes
- **GIVEN** un hallazgo en `DISCARDED_NO_EVIDENCE` o `DUPLICATE`, o un intento de aplicar un par `(source_state, event)` ausente de la tabla de transiciones
- **WHEN** `[AUTOMATIZADO: CI]` valida `audit/findings-ledger.yaml`
- **THEN** el validador rechaza el cambio sin alterar el ledger

#### Scenario: Revalidación automática de hallazgos activos tras cambio en fuentes
- **GIVEN** un hallazgo activo en `IN_REFUTATION`, `INSTITUTIONAL_DECISION`, `INCONCLUSIVE`, `CONFIRMED`, `IN_REMEDIATION` o `REMEDIATED_PENDING_VERIFICATION` afectado por un cambio `SHA-256` en `docs/normativa/` o `canonical/`
- **WHEN** `[AUTOMATIZADO: CI]` procesa el evento `SOURCE_CHANGED`
- **THEN** transiciona el registro a `VALIDATING_EVIDENCE` conservando el rastro previo dentro de `transition_history[]`
- **AND** restablece a `null` los campos `reopen_reason`, `patch_author`, `closure_reviewer`, `remediation_pr` y `closure_test_id`

### Requirement: Otorgamiento, resguardo histórico y caducidad de excepciones temporales
El estado `TEMPORARY_EXCEPTION` MUST aplicarse solo a hallazgos `P1_HIGH` no críticos durante un máximo de `15 d.h.` renovable `1` sola vez (`30 d.h.` acumulados), copiando siempre los datos de la excepción en `transition_history[]` al salir o renovar.

#### Scenario: Resguardo de snapshot al salir de TEMPORARY_EXCEPTION y abandono de PR
- **GIVEN** un hallazgo `CONFIRMED` con `severity = P1_HIGH` ajeno a seguridad, integridad de base de datos y decisiones `CLASS_3_FLOW_BLOCKING`
- **WHEN** `[MANUAL: LT/DBA/QA]` gestiona la propuesta y aprobación sin autoría (con dictamen consultivo de `RI`) y el hallazgo pasa después a `IN_REMEDIATION` o renueva su plazo único (`exception_renewal_count` pasa de `0` a `1`)
- **THEN** toda transición cuyo `previous_state` sea `TEMPORARY_EXCEPTION` copia `exception_granted_date`, `exception_expiry_date` y `exception_approver` dentro de la entrada de `transition_history[]`
- **AND** limpia los tres campos raíz a `null` al salir de `TEMPORARY_EXCEPTION`
- **AND** si el PR se abandona antes de la fecha límite, el hallazgo vuelve a `TEMPORARY_EXCEPTION` restaurando los tres campos sin reiniciar `exception_renewal_count`

#### Scenario: Caducidad de excepción durante remediación o verificación pendiente
- **GIVEN** un hallazgo en `TEMPORARY_EXCEPTION`, `IN_REMEDIATION` o `REMEDIATED_PENDING_VERIFICATION` cuya `exception_expiry_date` (en raíz o en `transition_history[]`) ha vencido sin cierre verificado
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta la comprobación diaria o de despliegue
- **THEN** transiciona el hallazgo a `REOPENED` con `reopen_reason = EXCEPTION_EXPIRED`
- **AND** bloquea cualquier despliegue o emisión de acta

#### Scenario: Rechazo de excepción en defectos críticos o en una segunda renovación
- **GIVEN** un hallazgo `P0_CRITICAL`, un defecto de `SECURITY`, `DEADLOCK`, integridad BD o `CLASS_3_FLOW_BLOCKING`, o una excepción que ya tiene `exception_renewal_count = 1`
- **WHEN** `[AUTOMATIZADO: CI]` evalúa un intento de asignar o renovar `TEMPORARY_EXCEPTION`
- **THEN** el esquema `v1` y el validador rechazan la operación

### Requirement: Calibración determinista de severidades y gestión del backlog INV-01..16
La severidad definitiva (`P0_CRITICAL` a `P3_LOW`) MUST asignarse solo tras alcanzar `REPRODUCED` o `CORROBORATED` y luego de calibrar la rúbrica entre árbitros, manteniendo los `16` tickets `INV-01`–`INV-16` en `PENDING_CALIBRATION` hasta su verificación.

#### Scenario: Calibración bloqueante sobre 10 casos ancla y regla de desempate
- **GIVEN** `[MANUAL: QA, LT, DBA]` evaluando `10` casos ancla antes de habilitar `QA-STAGE-2`
- **WHEN** `[MANUAL: QA/LT/DBA]` compara la severidad asignada por los tres árbitros
- **THEN** la calibración aprueba solo con un acuerdo exacto `>= 9/10` (`90 %`), obligando a ajustar la rúbrica y repetir con un lote nuevo si queda por debajo
- **AND** en operación normal, ante empate prevalece la severidad más alta, el autor del artefacto se recusa y resuelve `QA` manteniendo a `RI` fuera del triaje operativo

#### Scenario: Prohibición de parches automáticos sobre INV-01 a INV-16
- **GIVEN** los `16` tickets iniciales `INV-01` a `INV-16` registrados como `OBSERVED` o `HYPOTHESIS` en `PENDING_CALIBRATION`
- **WHEN** `[MANUAL: AN/LT/DBA]` revisa la línea base durante F2 y F3
- **THEN** ningún ticket autoriza modificar `canonical/` sin ejecutar antes su verificación normativa o técnica requerida (lectura íntegra del reglamento correspondiente, prueba real en PostgreSQL 15 o apertura de ficha `DEC-*` ante silencio normativo)

### Requirement: Secuencia obligatoria del pipeline de verificación con retorno por PR
El pipeline de verificación MUST avanzar secuencialmente de `QA-STAGE-1` a `QA-STAGE-2`, `CERT-SPEC`, `QA-STAGE-3`, `CERT-BUILD` y finalmente `CERT-RELEASE` externo, devolviendo cualquier fallo como PR correctivo sobre `canonical/`.

#### Scenario: Encadenamiento de etapas y precondición de CERT-SPEC
- **GIVEN** un cambio abierto sobre `canonical/` bajo protección de rama `up-to-date`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta las etapas de verificación del repositorio
- **THEN** `QA-STAGE-1` actúa como compuerta rápida determinista de PR (migraciones PG15, paridad `schema.dbml`, `pgTAP`, `Redocly CLI`, `test_schemas.py`, `SAST`/`SCA`/secretos, `check_efsm.py`, DAG y `generate_docs.py`)
- **AND** todo fallo en cualquier etapa exige un PR correctivo sobre `canonical/` que vuelve a pasar por `QA-STAGE-1`
- **AND** el pipeline impide emitir `CERT-BUILD` sin `CERT-SPEC` vigente y mantiene `CERT-RELEASE` fuera de la automatización técnica
