# Spec Delta: Formalización EFSM, cola transaccional PG15 y trazabilidad M:N

## Purpose

Define cómo se especifican las máquinas de estado de negocio con guardas decidibles y verificación MECE, cómo procesa eventos la cola transaccional de PostgreSQL 15 en orden causal por trámite y cómo se controla la trazabilidad semántica M:N con enlaces sospechosos.

## ADDED Requirements

### Requirement: Modelo formal EFSM con alcanzabilidad total y cero estados trampa
Cada máquina de estados en `canonical/fsm.yaml` (`ASC`, `CONV` e `INSC`) MUST declararse con tuplas completas de `12` elementos, estado inicial, valores iniciales y estados terminales absorbentes, garantizando alcanzabilidad del `100 %`, cero ciclos sin salida y rechazo `409` en celdas no definidas.

#### Scenario: Verificación estática de grafo en check_efsm.py
- **GIVEN** cada transición definida como `(transition_id, machine, source_state, event, guard_expression, required_permissions[], db_preconditions[], target_state, atomic_effects[], emitted_events[], expiry_rule, retry_policy)`
- **WHEN** `[AUTOMATIZADO: check_efsm.py]` analiza las máquinas en `QA-STAGE-1`
- **THEN** comprueba que el `100 %` de los estados es alcanzable desde el estado inicial y que los estados terminales tienen `0` transiciones salientes
- **AND** comprueba que desde todo estado no terminal existe al menos un camino dirigido hacia un estado terminal considerando transiciones y vencimientos
- **AND** verifica que toda espera humana (HITL) o presupuestaria declara salidas explícitas para `EXPIRADA` y `CANCELADA`, y que cualquier par `(source_state, event)` fuera de tabla o con guarda falsa responde `409 INVALID_EFSM_TRANSITION` sin efectos secundarios

#### Scenario: Bloqueo de máquinas con ciclos sin salida a estado terminal
- **GIVEN** una edición en `canonical/fsm.yaml` que introduce un grupo de estados no terminales atrapados en un ciclo sin salida ni vencimiento hacia un terminal
- **WHEN** `[AUTOMATIZADO: check_efsm.py]` corre en CI
- **THEN** la comprobación falla y bloquea la integración del PR

### Requirement: Gramática decidible de guardas y verificación estática MECE
Cada `guard_expression` en `canonical/fsm.yaml` MUST limitarse a una gramática acotada para que `verification/validators/check_efsm.py` demuestre exclusión mutua y cobertura completa (MECE) en todo par `(source_state, event)`.

#### Scenario: Comprobación MECE de guardas y axiomas entre predicados encapsulados
- **GIVEN** guardas construidas con `AND`, `OR` y `NOT` sobre variables de dominio finito (booleanos y enums) y comparaciones lineales de una variable contra constantes (`<`, `<=`, `=`, `>=`, `>`) sobre enteros o plazos de rango acotado, junto a predicados booleanos encapsulados en código con axiomas explícitos de exclusión mutua
- **WHEN** `[AUTOMATIZADO: check_efsm.py]` evalúa las transiciones salientes de cada `(source_state, event)` mediante tablas de verdad y análisis de intervalos
- **THEN** garantiza que como máximo una transición sea aplicable por combinación del dominio (incluso si dos transiciones llegan al mismo `target_state`)
- **AND** garantiza cobertura completa del dominio válido, rechazando con `409` cualquier combinación fuera de dominio
- **AND** los axiomas entre predicados encapsulados quedan respaldados por pruebas unitarias en `TEST-INTEGRATION`

### Requirement: Cola transaccional ACID en PostgreSQL 15 con orden causal por tramite_id
En Sprint 0, cada transición EFSM MUST guardar en una misma transacción ACID de PostgreSQL 15 el nuevo estado, el incremento monotónico de `version_estado`, el registro en `sigma_audit.evento_tramite` y el evento asíncrono pendiente, procesando cada trámite en orden causal estricto.

#### Scenario: Exclusión mutua por tramite_id entre trabajadores concurrentes
- **GIVEN** dos trabajadores concurrentes tomando trabajo de la cola de eventos en PostgreSQL 15 (sin broker distribuido ni CDC) cuando existen los eventos `1` y `2` pendientes para el mismo `tramite_id`
- **WHEN** `[AUTOMATIZADO: pytest/PG15]` ejecuta ambos trabajadores intentando reclamar eventos al mismo tiempo
- **THEN** los trabajadores adquieren exclusión mutua por `tramite_id` bloqueando la fila padre en `tramite` con `SELECT ... FOR UPDATE SKIP LOCKED` (o mediante `pg_try_advisory_xact_lock` sobre `tramite_id`, usando `SKIP LOCKED` solo para repartir trámites distintos) y procesan siempre el evento pendiente más antiguo (`ORDER BY id_evento ASC LIMIT 1` comprobando `NOT EXISTS` de eventos anteriores sin completar), o bien operan con un único trabajador secuencial
- **AND** el evento `2` nunca se procesa antes de completar el evento `1`
- **AND** los consumidores garantizan idempotencia por `event_id` (con tabla de procesados y purga periódica), envían fallos agotados a DLQ y rechazan comandos con `version_estado` menor al vigente mediante `409 INVALID_EFSM_TRANSITION`

### Requirement: Concurrencia sin deadlocks, auditoría post-rollback y congelación de reglas
Toda transición concurrente MUST fijar `SET LOCAL lock_timeout`, bloquear múltiples filas en orden canónico, registrar intentos rechazados fuera del `ROLLBACK` y congelar la versión de reglas vigente al abrir cada trámite conforme a `RPA Art. 198`.

#### Scenario: Orden de bloqueo determinista, carreras con plazos y auditoría fuera de rollback
- **GIVEN** una acción humana simultánea a un vencimiento de `GESTOR_DE_PLAZOS` o dos mutaciones concurrentes sobre las mismas tablas
- **WHEN** `[AUTOMATIZADO: pytest/Playwright]` ejecuta las transacciones EFSM en `TEST-INTEGRATION` y `TEST-SYSTEM`
- **THEN** cada transacción fija `SET LOCAL lock_timeout`, resuelve `Idempotency-Key`, adquiere `SELECT ... FOR UPDATE` en orden canónico ascendente `(table, id)` produciendo `0` deadlocks SQL y valida `If-Match` (`412`) antes de las guardas EFSM (`409`)
- **AND** la auditoría de todo rechazo (`409 INVALID_EFSM_TRANSITION`, `412 ETAG_CONFLICT` y `403 ACCESS_DENIED`) persiste en una transacción independiente tras el `ROLLBACK` (o registro fuera de banda)
- **AND** al abrir un expediente se congela la versión de reglas y parámetros aplicable (`RPA Art. 198`), de modo que cambios posteriores no alteran trámites en curso salvo mandato expreso de retroactividad

### Requirement: Trazabilidad semántica M:N proporcional con enlaces sospechosos
El archivo `canonical/traceability.yaml` MUST registrar vínculos M:N (`TRC-*`) con hashes `SHA-256` de sus extremos para marcar enlaces sospechosos ante cambios, exigir segregación de funciones en excepciones de cobertura y verificar pertinencia semántica según criticidad.

#### Scenario: Reversión automática a UNREVIEWED ante cambios en origen o destino
- **GIVEN** vínculos `TRC-*` en `canonical/traceability.yaml` con `source_hash`, `target_hash`, `criticality` (`CRITICAL` si toca `REG-*`, `DEC-*`, seguridad/RLS/SoD o Fase 2; `ROUTINE` en mapeos técnicos ordinarios) y `semantic_review_status = VERIFIED`
- **WHEN** un PR altera el artefacto origen o destino referenciado por alguno de esos vínculos y `[AUTOMATIZADO: CI]` ejecuta `check_citations.py`
- **THEN** CI marca el enlace como sospechoso revirtiendo su estado a `UNREVIEWED` hasta que `[MANUAL: independent_reviewer]` realice una nueva revisión independiente (`author != independent_reviewer`)
- **AND** `verification/validators/generate_docs.py` regenera las vistas derivadas de solo lectura `docs/generated/traceability-matrix.md` y `docs/generated/traceability-matrix.csv`

#### Scenario: Revisión proporcional por criticidad, hallazgo P1 ante rechazo y SoD en excepciones
- **GIVEN** la evaluación de cobertura de trazabilidad para `CERT-SPEC` y `CERT-BUILD`
- **WHEN** `[AUTOMATIZADO: CI]` audita los vínculos revisados por `[MANUAL: independent_reviewer]` y las excepciones tipadas (`INTERNAL_NO_CRUD`, `AGENT_ONLY`, `EXCLUDED_WITH_BASIS`)
- **THEN** exige `100 %` de los enlaces `CRITICAL` en `VERIFIED` y muestreo aleatorio estratificado por módulo `>= 20 %` en `ROUTINE` (con semilla determinista), escalando al `100 %` del módulo si aparece `>= 1` enlace `REJECTED`
- **AND** todo enlace `REJECTED` deja de computar para cobertura y crea un hallazgo `P1_HIGH` (`IMPERTINENT_TRACEABILITY`) en `audit/findings-ledger.yaml` vinculado por `rejection_finding_id`
- **AND** toda excepción exige `requester != approver` (y que `approver` no sea `author` ni `independent_reviewer` de ese elemento), y en `CERT-BUILD` cada vínculo verificable declara `test_ids` no vacío
