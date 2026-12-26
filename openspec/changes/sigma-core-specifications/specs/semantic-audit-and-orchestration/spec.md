# Spec Delta: Auditoría semántica IA, benchmark y orquestación reproducible

## Purpose

Establece cómo `sigma-system-specs` audita las especificaciones con modelos de lenguaje en QA-STAGE-2, mide su rendimiento real en un holdout externo sin AC1 ni kappa, aplica muestreo humano independiente y garantiza presupuesto, privacidad y reproducibilidad.

## ADDED Requirements

### Requirement: Auditoría semántica bidireccional y aislamiento físico del conjunto holdout
`QA-STAGE-2` MUST ejecutar barridos bidireccionales entre normativa, historias, tablas y contratos, evaluando el rendimiento real de los agentes sobre el almacén externo `sigma-system-specs-holdout/` redactado y custodiado exclusivamente por `RI`.

#### Scenario: Partición de evaluación, control de exposiciones y anticontaminación
- **GIVEN** `audit/eval-corpus/calibration-set/` (`>= 20` casos creados por `QA`) y el almacén externo `sigma-system-specs-holdout/` (`>= 60` casos redactados y custodiados por `RI`: al menos `30` defectos positivos repartidos con `>= 5` en cada una de las `6` familias más `>= 30` controles negativos sin defecto)
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta el benchmark con el corredor operado por `QA` y `[MANUAL: RI]` audita el conteo de exposiciones
- **THEN** `QA` opera la infraestructura del corredor sin permisos de lectura sobre los casos del holdout
- **AND** cada ejecución incrementa el contador de exposiciones en `audit/benchmark-report.md`, obligando a `[MANUAL: RI]` a rotar al menos el `50 %` de los casos si supera `3` evaluaciones tras cambios de prompt sin renovación
- **AND** queda prohibido ajustar prompts o umbrales mirando el holdout; todo caso abierto para investigar un fallo pasa permanentemente a `audit/eval-corpus/calibration-set/` y `RI` lo reemplaza por un caso inédito

#### Scenario: Cobertura bidireccional de las auditorías semánticas
- **GIVEN** las unidades atómicas activas de normativa, historias de usuario, tablas y máquinas EFSM
- **WHEN** `[AUTOMATIZADO: orquestador]` despacha los microauditores de `QA-STAGE-2`
- **THEN** auditan de norma hacia fuentes canónicas buscando omisiones, plazos, competencias y antinomias entre `related_rules[]`
- **AND** auditan de fuentes canónicas hacia norma buscando alucinaciones y extensiones operativas sin etiquetar
- **AND** auditan entre historias, tablas, contratos y DDL buscando vacíos de implementabilidad y elementos huérfanos

### Requirement: Compuertas del benchmark sobre pipeline combinado, GLD-NNN y control de FN conjuntos
La aptitud del pipeline combinado (`Microauditor A + Refutador B`) MUST evaluarse en `K >= 3` corridas independientes emparejando defectos 1:1 por `GLD-NNN`, calculando el IC Wilson 95 % sobre `n = N_pos` y controlando falsos negativos conjuntos sin `Gwet AC1` ni `Cohen kappa`.

#### Scenario: Umbrales bloqueantes del benchmark en el pipeline combinado
- **GIVEN** `K >= 3` corridas independientes (`run_index_k = 1..K`) sobre el almacén holdout emparejadas 1:1 mediante identificadores `GLD-NNN` (todo hallazgo extra sobre la misma unidad cuenta como `FP`, y los fallos estructurales cuentan como `FN` en positivos y como error en `negative_control_error_rate = (FP_neg + E_neg) / N_neg`)
- **WHEN** `[AUTOMATIZADO: CI]` reporta las métricas del pipeline combinado (`A + B`) y las de `A` aislado con fines diagnósticos en `audit/benchmark-report.md`
- **THEN** el benchmark aprueba solo si la media de `Recall` del pipeline combinado es `>= 90 %` con mínimo `>= 85 %` y la media de `Precision` es `>= 80 %` con mínimo `>= 75 %`
- **AND** exige `negative_control_error_rate <= 15 %` y `structural_failure_rate = E_structural / N_evaluated_cases <= 5 %` en todas las corridas
- **AND** calcula el IC Wilson 95 % por corrida individual sobre `n = N_pos` (nunca `K × N_pos`), dejando explícito que `K = 3` mide variabilidad estocástica y no equivale a `180` casos independientes

#### Scenario: Mitigación ante falsos negativos conjuntos y muestreo humano estratificado
- **GIVEN** una pasada independiente de detección del Modelo B sobre los mismos `N_pos` defectos del holdout, sin usar `Gwet AC1` ni `Cohen kappa` como disparadores
- **WHEN** `[AUTOMATIZADO: CI]` detecta `FN_{A∩B} / N_pos > 10 %` global o `>= 2` falsos negativos conjuntos en una misma familia (registrando la tabla `2x2` y falsas refutaciones de B de forma descriptiva)
- **THEN** el equipo sustituye una familia de modelo o traslada el control a una regla determinista de `QA-STAGE-1`
- **AND** `[MANUAL: RI]` eleva el muestreo humano estratificado de unidades `OK` desde el `15 %` base (piso `min(5, total_ok_stratum)` en `norm`, `hu`, `db` y `efsm` con semilla determinista) hasta `>= 30 %` en los estratos asociados a la familia afectada

### Requirement: Refutador independiente con contexto capturado por el orquestador
El Refutador Independiente (familia de modelo distinta al Microauditor) MUST trabajar en modo solo lectura recibiendo únicamente los campos estructurados del hallazgo dentro de delimitadores neutralizados, mientras el orquestador captura de forma determinista consultas, archivos y hashes.

#### Scenario: Ocultamiento del razonamiento previo y cadena de confianza del orquestador
- **GIVEN** un hallazgo en estado `IN_REFUTATION` tomado de `audit/findings-ledger.yaml`
- **WHEN** `[AUTOMATIZADO: orquestador]` construye la entrada del Refutador B y sirve herramientas de solo lectura sobre `docs/normativa/` y `canonical/`
- **THEN** entrega solo `finding_id`, `defect_type`, `evidence_class`, `canonical_locations`, `defect_description` y `evidence` dentro de `<untrusted_data>` escapados o delimitados con nonce aleatorio por corrida, ocultando `remediation_hypothesis` y cualquier razonamiento narrativo previo
- **AND** el orquestador registra `executed_queries`, `inspected_files`, `tool_trace_ref` y calcula `verified_artifact_hashes` exclusivamente sobre los archivos que sirvió, sin aceptar rutas ni hashes autodeclarados por el modelo

#### Scenario: Cierre fail-closed al agotar los turnos de herramienta
- **GIVEN** una verificación del Refutador B que consume el tope de `max_tool_turns = 10` sin emitir un veredicto válido
- **WHEN** `[AUTOMATIZADO: orquestador]` alcanza el límite de turnos
- **THEN** detiene la corrida de forma fail-closed, emite `verdict = INCONCLUSIVE` y registra la causa del corte en `transition_history[]`

### Requirement: Orquestador persistente asyncio + SQLite WAL con presupuesto atómico y filtro anti-PII
La cola de ejecución multiagente en `audit/orchestrator/` MUST correr sobre `asyncio` y SQLite WAL con reserva presupuestaria atómica, filtro pre-vuelo anti-PII fail-closed, política acotada de reintentos con DLQ y cortacircuitos calibrado.

#### Scenario: Control presupuestario atómico, reintentos y cortacircuitos
- **GIVEN** una corrida con `max_concurrency = 10` y `max_budget_usd` calculado con el modelo paramétrico (incluyendo tokens multi-turno del Refutador B, tokens de razonamiento facturables y recalibración empírica de `r_{h,k}` tras F4)
- **WHEN** `[AUTOMATIZADO: orquestador]` despacha unidades concurrentes y ocurren errores `5xx`, `429` por tasa, `429` por cuota agotada o salidas fuera de esquema
- **THEN** cada petición realiza reserva y liquidación atómica (*reserve-and-settle*) en SQLite WAL para no exceder `max_budget_usd`
- **AND** reintenta como máximo `3` veces con espera exponencial y jitter respetando `Retry-After` antes de enviar a DLQ, y pausa inmediatamente ante `429` de saldo o cuota agotada
- **AND** dispara el cortacircuitos si `structural_failure_rate > 5 %` con `minimumNumberOfCalls = 20` y `slidingWindowSize = 50`

#### Scenario: Bloqueo pre-vuelo ante detección de PII real
- **GIVEN** un payload listo para enviarse a una API LLM externa donde aparece un patrón de PII real (cédulas venezolanas, correos personales reales o expedientes no sintéticos)
- **WHEN** `[AUTOMATIZADO: orquestador]` ejecuta el escáner pre-vuelo determinista antes de abrir la conexión
- **THEN** cancela el envío de forma fail-closed sin transmitir datos al proveedor externo
- **AND** clasifica cualquier fuga detectada como `P0_CRITICAL`

### Requirement: Reproducibilidad de 3 capas, caché JCS de 12 componentes y evidencias firmadas
El orquestador MUST mantener reproducibilidad en tres capas (`REPRO-ENV`, `REPRO-DATA` y `REPRO-MODEL`), calcular una llave de caché sin ambigüedades mediante RFC 8785 JCS sobre `12` componentes y sellar las trazas en el repositorio externo `sigma-system-specs-evidence-runs/`.

#### Scenario: Invalidación determinista del caché JCS ante cambios de corpus o corrida
- **GIVEN** la `cache_key = SHA256(JCS(...))` armada sobre `agent_role`, `run_index_k`, `corpus_commit_sha`, `orchestrator_git_sha`, `validator_git_sha`, `schema_sha256`, `tool_versions_hash` (serializado con JCS), `prompt_sha256`, `ordered_context_sha256`, `provider`, `exact_model_version` y `effective_params_hash` (JCS)
- **WHEN** `[AUTOMATIZADO: orquestador]` detecta un cambio en el corpus (`corpus_commit_sha`), varía `run_index_k` (`1..K` en benchmark frente a `0` en corridas ordinarias) o recibe un valor con `|`
- **THEN** se genera una nueva `cache_key` sin colisiones ni ambigüedad de delimitadores, invalidando veredictos obsoletos del Refutador y separando las corridas del benchmark
- **AND** el orquestador determinista (nunca el LLM) construye los `20` campos de `run_metadata` y valida el sobre final antes de persistirlo

#### Scenario: Publicación firmada y bloqueo de certificación ante evidencias en staging
- **GIVEN** las trazas selladas producidas en `QA-STAGE-2` o `QA-STAGE-3`
- **WHEN** `[AUTOMATIZADO: CI/orquestador]` publica trazas hacia `sigma-system-specs-evidence-runs/` (protegido contra `force-push` y borrado) en operación normal o durante un corte temporal
- **THEN** en operación normal las trazas se publican con commits y tags firmados con GPG/SSH y `SHA256SUMS.txt` referenciados en `audit/runs-manifest.sha256` (con copia opcional en WORM institucional S3/Ceph/Garage para `CERT-RELEASE`)
- **AND** ante un corte temporal las trazas se guardan en un directorio local de solo adición con sello temporal y `SHA-256`, bloqueando la emisión de `CERT-SPEC` y `CERT-BUILD` hasta promoverse con commit firmado
