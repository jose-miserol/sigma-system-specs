# Spec Delta: Contratos HTTP y verificación ejecutable

## Purpose

Establece los niveles de prueba ejecutables de `sigma-system-specs` usando solo datos sintéticos, el reparto entre Schemathesis v4 y pytest, la Prueba de Construcción Independiente y la política HTTP con 15 escenarios conforme a RFC 9110, 6585, 7396 y 9457.

## ADDED Requirements

### Requirement: Niveles de prueba ejecutables, datos sintéticos y criterios de campaña
Las campañas de `QA-STAGE-1` y `QA-STAGE-3` MUST ejecutarse únicamente sobre fixtures sintéticos sin datos personales reales y aplicar criterios explícitos de entrada, suspensión y reanudación separando validación estática, mock opcional, integración real y pruebas de sistema.

#### Scenario: Reglas de entrada, suspensión y reanudación en QA-STAGE-3
- **GIVEN** una campaña de `TEST-INTEGRATION` y `TEST-SYSTEM` contra la API real conectada a PostgreSQL 15 real
- **WHEN** `[MANUAL: QA]` evalúa si iniciar, detener o retomar la ejecución
- **THEN** inicia solo si existe `CERT-SPEC` vigente (o `QA-STAGE-1` al `100 %` en verde en ese commit), PostgreSQL 15 está migrado limpiamente, hay fixtures sintéticos por semilla y `0` bloqueos `P0_CRITICAL` de arranque o `SAST`/`SCA`/secretos
- **AND** suspende la campaña si falla una migración DDL, cae el entorno, falla la autenticación global o aparecen `> 1` defectos `P0_CRITICAL` de seguridad o corrupción
- **AND** reanuda la campaña solo tras fusionar un PR con `QA-STAGE-1` en verde y volver a pasar las pruebas fallidas junto con su bloque de regresión

#### Scenario: Rol acotado de Prism y prohibición de datos productivos o PII real
- **GIVEN** el servidor mock opcional `Prism` (`TEST-CONTRACT-MOCK`) y los datos de entrada para pruebas y agentes IA
- **WHEN** `[MANUAL: QA/RI]` recopilan evidencias para `CERT-SPEC` o `CERT-BUILD`
- **THEN** `Prism` sirve solo como apoyo opcional para desarrollo frontend y nunca sustituye pruebas contra la API y PostgreSQL 15 reales
- **AND** el proyecto prohíbe utilizar volcados productivos o expedientes reales de docentes en CI, pruebas o llamadas a modelos externos

### Requirement: Reparto entre Schemathesis v4 (st run) y pytest en TEST-INTEGRATION
`TEST-INTEGRATION` MUST ejecutar `Schemathesis v4` (`st run --seed`) contra la aplicación real para fuzzing contractual multi-perfil y delegar en `pytest` la matriz exhaustiva de permisos RBAC, el reinicio limpio de PostgreSQL 15, el reloj inyectable, `Idempotency-Key` y los casos combinados `412`/`409`.

#### Scenario: Configuración de schemathesis.toml sin falsos fallos ST201
- **GIVEN** el archivo `verification/contract/schemathesis.toml` ejecutado con `st run --seed <integer>` iterando en CI sobre una matriz acotada de perfiles JWT representativos
- **WHEN** `[AUTOMATIZADO: Schemathesis v4]` envía entradas inválidas y recorre endpoints activos de Sprint 0
- **THEN** `checks.negative_data_rejection.expected-statuses` lista exactamente los `11` códigos `4xx` documentados `["400", "401", "403", "404", "405", "409", "413", "415", "422", "428", "429"]` (excluyendo `2xx`, `3xx`, `5xx`, y dejando `412` fuera del fuzzing por cubrirse de forma determinista en `pytest` con control de `ETag` e idempotencia)
- **AND** activa `not_a_server_error` y `status_code_conformance` exigiendo `0` errores `5xx` no planificados y rechazando cualquier `2xx` o `5xx` ante datos inválidos
- **AND** excluye las rutas stub de Fase 2 mediante `--exclude-path-regex '^/api/v1/admin-rsi/'`

#### Scenario: Pruebas deterministas con estado y RBAC completo en pytest
- **GIVEN** la suite `pytest` en `verification/integration-e2e/` conectada a la API real y PostgreSQL 15 real
- **WHEN** `[AUTOMATIZADO: pytest]` ejecuta `TEST-INTEGRATION`
- **THEN** comprueba la matriz completa de autorización para todos los roles activos de Sprint 0 definidos en `canonical/rbac.yaml`
- **AND** reinicia el esquema efímero entre secuencias con estado y utiliza un reloj de servidor inyectable para vencimientos de plazos
- **AND** valida todos los casos de `Idempotency-Key`, combinaciones de `ETag` obsoleto con transición inválida (`412`/`409`) y los vectores `V-01`/`V-02` (`501` con `Cache-Control: no-store`)

### Requirement: Prueba de Construcción Independiente sellada por el arnés
Durante `TEST-SYSTEM` (recomendado desde la primera iteración de F7), un constructor sin historial previo MUST implementar un flujo vertical completo usando solo `canonical/` y `docs/normativa/institutional-decisions.yaml`, dejando los vacíos detectados sellados por el arnés en `verification/integration-e2e/build-blockers.json`.

#### Scenario: Sellado automático de build-blockers.json y compuerta para CERT-BUILD
- **GIVEN** un desarrollador o agente sin contexto previo implementando migraciones, RBAC/ABAC/RLS, EFSM, endpoints y pruebas (con `docs/generated/` solo como índice visual y aplicando bloqueo fail-closed `422` más guarda BD/flag en ramas `CLASS_3_FLOW_BLOCKING`)
- **WHEN** `[MANUAL: Independent Builder]` detiene una subtarea por falta de especificación y emite los `6` campos de observación (`blocker_id`, `canonical_location`, `gap_type`, `description`, `implementation_impact` y `requires_institutional_decision`)
- **THEN** el arnés inyecta `schema_version`, `evaluated_commit_sha`, `implemented_flow`, `builder_id` y `utc_timestamp`, inicializando `institutional_decision_id = null`, `severity = PENDING_CALIBRATION` y `status = OPEN`
- **AND** `[AUTOMATIZADO: CI]` valida `verification/integration-e2e/build-blockers.json` contra `audit/schemas/build-blockers.v1.schema.json` verificando `evaluated_commit_sha == commit_sha`
- **AND** `CERT-BUILD` exige `0` bloqueos `OPEN` en `P0_CRITICAL`, `P1_HIGH` o `PENDING_CALIBRATION`, y exige que todo bloqueo `DEFERRED_DEC` apunte a un `DEC-*` existente en `docs/normativa/institutional-decisions.yaml` con compuerta activa si es `CLASS_3_FLOW_BLOCKING` no ratificada

### Requirement: Reglas HTTP transversales, errores RFC 9457 y PATCH RFC 7396
Toda respuesta de error HTTP `4xx` o `5xx` MUST usar `Content-Type: application/problem+json` (RFC 9457) con `requestId` sin exponer trazas ni detalles internos de PostgreSQL, todo `201 Created` MUST devolver `Location` y `ETag` en recursos mutables, y `PATCH` MUST aplicar exclusivamente JSON Merge Patch (RFC 7396).

#### Scenario: Formato uniforme de creación de recursos (201) y actualizaciones PATCH
- **GIVEN** peticiones HTTP `POST` de creación o `PATCH` sobre los endpoints `/api/v1/*`
- **WHEN** `[AUTOMATIZADO: API/pytest]` crea un recurso mutable (`201 Created`) o procesa un `PATCH`
- **THEN** `201 Created` incluye la cabecera `Location` con la URI canónica y un `ETag` fuerte cuando el recurso es mutable
- **AND** `PATCH` acepta exclusivamente `application/merge-patch+json` (RFC 7396: un atributo `null` borra el campo si es anulable y cualquier arreglo JSON se reemplaza completo; RFC 6902 queda fuera de Sprint 0)

#### Scenario: Formato uniforme de errores RFC 9457 sin fugas internas
- **GIVEN** cualquier error HTTP `4xx` o `5xx` producido en los endpoints `/api/v1/*`
- **WHEN** `[AUTOMATIZADO: API/pytest]` construye la respuesta de error
- **THEN** responde con `Content-Type: application/problem+json` (RFC 9457) e incluye `requestId`
- **AND** prohíbe envolver fallos en `200 OK` o filtrar stack traces, códigos `SQLSTATE`, nombres de constraints o consultas SQL internas

### Requirement: Política de Idempotency-Key y precedencia RFC 9110 §13.2.1
En operaciones `POST` que crean recursos o disparan transiciones, el servidor MUST exigir `Idempotency-Key` con retención mínima de `24 h` y evaluarla antes de `If-Match`, respetando RFC 9110 §13.2.1 al ordenar comprobaciones previas, presencia de precondición (`428`), `412` y conflictos `409`.

#### Scenario: Manejo de Idempotency-Key y reintentos seguros tras un éxito previo
- **GIVEN** un `POST` protegido por `Idempotency-Key` (UUID o token imprimible de `16` a `128` caracteres) indexado por `(actor_id, method, route, idempotency_key)` con huella `SHA-256` del cuerpo canónico
- **WHEN** `[AUTOMATIZADO: API/pytest]` recibe una petición sin cabecera o con formato inválido, repite una clave ya completada con el mismo cuerpo (incluso enviando el `If-Match` anterior ya obsoleto), repite mientras la primera solicitud sigue en vuelo o la reutiliza con otro payload
- **THEN** la ausencia o formato inválido responde `400 INVALID_IDEMPOTENCY_KEY`
- **AND** repetir tras éxito con la misma huella devuelve la respuesta original almacenada sin disparar `412`
- **AND** repetir mientras sigue en vuelo responde `409 IDEMPOTENCY_IN_PROGRESS`
- **AND** reutilizar la misma clave con una huella distinta responde `422 IDEMPOTENCY_PAYLOAD_MISMATCH`

#### Scenario: Orden exacto de evaluación entre validaciones previas, 428, Idempotency-Key, 412 y 409
- **GIVEN** una solicitud mutante que presenta simultáneamente varias causas posibles de rechazo
- **WHEN** `[AUTOMATIZADO: API/pytest]` ejecuta la cadena de validación
- **THEN** evalúa primero autenticación (`401`), autorización/RBAC/SoD (`403`), método/existencia/ámbito (`405`/`404`) y sintaxis/MIME/tamaño/esquema (`400`/`413`/`415`/`422`)
- **AND** evalúa en segundo lugar la presencia obligatoria de `If-Match` cuando el endpoint la exige (`428 IF_MATCH_REQUIRED`, RFC 6585)
- **AND** evalúa en tercer lugar `Idempotency-Key` (reintento idempotente, en vuelo o discrepancia de payload)
- **AND** evalúa en cuarto lugar rechazos estáticos irreversibles previos (`409 IMMUTABLE_APPROVED_COLLECTION` o evento inexistente)
- **AND** evalúa finalmente `If-Match` (`412 ETAG_CONFLICT`, RFC 9110 §13.2.1) al adquirir `FOR UPDATE`, justo antes de las guardas transaccionales EFSM y `version_estado` (`409 INVALID_EFSM_TRANSITION`)

### Requirement: Matriz definitiva de 15 escenarios HTTP y control de fugas de información
Todos los endpoints MUST mapear sus errores a los `15` códigos HTTP canónicos (`400`, `401`, `403`, `404`, `405`, `409`, `412`, `413`, `415`, `422`, `428`, `429`, `500`, `501` y `503`) con `errorCode` uniformes en inglés, emitiendo las cabeceras normativas exigidas y evitando revelar datos ajenos.

#### Scenario: Rechazo 400 ante cuerpo JSON, tipos primitivos o parámetros de consulta malformados
- **GIVEN** una petición HTTP dirigida a cualquier endpoint de `/api/v1/*`
- **WHEN** `[AUTOMATIZADO: API/pytest]` recibe JSON malformado, un tipo primitivo inválido o un parámetro de consulta mal construido
- **THEN** el servidor responde `400 Bad Request` (`MALFORMED_REQUEST`) con `Content-Type: application/problem+json`, `requestId` y el detalle del campo afectado en log técnico
- **AND** no expone trazas de pila ni mensajes internos de la base de datos

#### Scenario: Códigos canónicos, cabeceras obligatorias y ocultamiento de recursos fuera de ámbito
- **GIVEN** los `15` escenarios de error del contrato HTTP (incorporando `502` y `504` solo si existe API Gateway o proxy inverso, y manteniendo `TTL JWT = 15 min` y límite de adjunto `25 MB` como valores temporales `PENDING_SOURCE_VERIFICATION`, dueño `LT`, cierre en Fase 1)
- **WHEN** `[AUTOMATIZADO: API/pytest]` procesa un fallo mapeado a `401` (`UNAUTHENTICATED`), `403` (`ACCESS_DENIED`/`INCOMPATIBLE_JURY_REGIME`/`SOD_CONFLICT`), `404` (`RESOURCE_NOT_FOUND`), `405` (`METHOD_NOT_ALLOWED`), `409` (`INVALID_EFSM_TRANSITION`/`IDEMPOTENCY_IN_PROGRESS`/`IMMUTABLE_APPROVED_COLLECTION`), `412` (`ETAG_CONFLICT`), `413` (`PAYLOAD_TOO_LARGE`), `415` (`UNSUPPORTED_MEDIA_TYPE`), `422` (`MODULE_NOT_ENABLED`/`EXCLUDED_PROCESS`/`NORMATIVE_VALIDATION_ERROR`/`IMMUTABLE_RUNTIME_PARAMETER`/`BLOCKED_PENDING_UNEG_RESOLUTION`/`INVALID_FILE`/`IDEMPOTENCY_PAYLOAD_MISMATCH`), `428` (`IF_MATCH_REQUIRED`), `429` (`RATE_LIMIT_EXCEEDED`), `500` (`INTERNAL_SERVER_ERROR`), `501` (`PHASE2_MODULE_NOT_IMPLEMENTED`) o `503` (`SERVICE_UNAVAILABLE`)
- **THEN** `401` envía `WWW-Authenticate: Bearer` sin revelar si el usuario existe, y `405` envía la cabecera `Allow`
- **AND** `404` oculta recursos fuera de ámbito auditando `ACCESS_DENIED` si existían, `412` incluye el `ETag` vigente solo si el actor puede leer el recurso y `409` muestra `currentState` solo si el actor posee permiso de lectura
- **AND** `429` y `503` incluyen `Retry-After`
- **AND** `501` (`PHASE2_MODULE_NOT_IMPLEMENTED`) envía obligatoriamente `Cache-Control: no-store` para prevenir cacheo heurístico conforme a RFC 9110 §15.6.2
