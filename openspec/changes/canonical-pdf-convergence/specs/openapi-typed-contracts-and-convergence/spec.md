# Especificación: Contratos OpenAPI 3.1.0 Tipados, Flujos Sprint 0 y Convergencia Dual

## ADDED Requirements

### Requirement: Cobertura de flujos Sprint 0 y contratos de entrada y salida tipados en OpenAPI 3.1.0

Every active Sprint 0 operation in `canonical/openapi.yaml` SHALL declare explicit JSON Schema definitions for its `requestBody` (all `POST`, `PUT`, and `PATCH` operations) and `2xx` responses via `components.schemas`, and SHALL maintain exact alignment with `canonical/rbac.yaml`, `canonical/stories.yaml`, `canonical/ux-routes.yaml`, and `canonical/rule-matrix.yaml`.

#### Scenario: Cobertura completa de notificaciones disciplinarias, reincorporación, auxiliar académico y autenticación
- GIVEN `canonical/openapi.yaml`, `canonical/stories.yaml`, `canonical/ux-routes.yaml` y `canonical/rule-matrix.yaml`
- WHEN se validan con Redocly CLI, `check_rule_matrix` y `check_citations --require-coverage`
- THEN `HU-OPO-20E` y el endpoint de notificaciones/carteles citan `REG-RPA-ART-192` y `REG-RPA-ART-193`, `REG-RPA-ART-034` cuenta con operaciones explícitas de reincorporación, `oposicion:postular_auxiliar` está referenciado por un endpoint Sprint 0, `postAuthMfaVerificacion` está mapeado en `ux-routes.yaml`, no existen operaciones Sprint 0 con `x-source-line: 0`, y el `100 %` de escrituras y respuestas `2xx` de Sprint 0 tienen esquema tipado con `0` errores y `0` advertencias en Redocly CLI.

#### Scenario: Exclusión estricta de Fase 2 en contratos activos
- GIVEN las operaciones de Sprint 0 en `canonical/openapi.yaml` y las rutas en `canonical/ux-routes.yaml`
- WHEN se ejecuta `check_rule_matrix` y `test_qa_stage1.py`
- THEN ninguna operación ni ruta activa de Sprint 0 exige permisos Fase 2 ni referencia reglas exclusivas de RSI o MDC.

### Requirement: Convergencia iterativa dual antes de recertificar

Before emitting `CERT-SPEC v1.3.0`, the repository MUST pass an iterative dual-family verification loop (Familia A auditing + Familia B adversarial refutation) across all `canonical/*` artifacts against the verbatim PDFs until zero true `P0`, `P1`, or `P2` technical defects remain.

#### Scenario: Cierre de convergencia sin hallazgos verdaderos pendientes
- GIVEN los artefactos canónicos remediados e integrados en `main`
- WHEN se ejecuta una ola completa de auditoría dual y refutación adversarial sobre los cuatro bloques canónicos
- THEN el conteo consolidado de hallazgos técnicos verdaderos confirmados es `P0=0`, `P1=0` y `P2=0`, habilitando la emisión y firma de `CERT-SPEC v1.3.0`.
