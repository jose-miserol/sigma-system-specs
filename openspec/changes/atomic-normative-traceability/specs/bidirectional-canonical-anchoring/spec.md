# Spec Delta: Anclaje normativo bidireccional en fuentes canónicas

## Purpose

Exige que los `6` archivos de `canonical/` anclen explícitamente el respaldo normativo o de extensión operativa de cada elemento de Sprint 0, resincronicen los hashes `TRC-*` en `canonical/traceability.yaml`, preserven el aislamiento de Fase 2 y verifiquen simetría estricta contra `canonical/rule-matrix.yaml`.

## ADDED Requirements

### Requirement: Anclaje explícito en el dominio Sprint 0 de los seis artefactos canónicos
Todo elemento activo de Sprint 0 en `fsm.yaml`, `stories.yaml`, `openapi.yaml`, `rbac.yaml`, `ux-routes.yaml` y `schema.dbml` MUST declarar su respaldo normalizado (`REG-*` o `OPERATIONAL_EXTENSION` con `DEC-*`/`ADR-*`), manteniendo fuera de dominio a Fase 2 y conservando las compuertas vigentes de `check_rbac.py` y `check_efsm.py` más la línea base (`33` roles humanos, `9` agentes y `188` permisos) mediante la extensión controlada de `rbac.v1.schema.json`.

#### Scenario: Formato compatible, extensión de rbac.v1.schema.json y resincronización TRC-*
- **GIVEN** el dominio Sprint 0 activo (`135` permisos en `rbac.yaml`, `207` operaciones `x-phase: sprint0` en `openapi.yaml`, `84` tablas Sprint 0 en `schema.dbml`, `57` historias en `stories.yaml`, `13` rutas en `ux-routes.yaml` y `77` transiciones sobre los `41` valores de estado SQL `17 ASC / 10 CONV / 14 INSC` en `fsm.yaml`)
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `check_rule_matrix.py`, `check_rbac.py`, `check_efsm.py`, `check_referential_integrity.py`, `check_citations.py --require-coverage` y `Redocly CLI`
- **THEN** `verification/validators/rbac.v1.schema.json` admite las propiedades opcionales `normative_refs`, `decision_refs` y `adr_refs` conservando `additionalProperties: false` y la línea base (`33` roles humanos, `9` agentes y `188` permisos)
- **AND** toda transición, historia, permiso activo Sprint 0 y ruta UX declara `normative_refs[]`; toda operación Sprint 0 en `openapi.yaml` declara `x-normative-refs[]` (`Redocly CLI` con `0` errores/`0` advertencias); y toda tabla Sprint 0 en `schema.dbml` registra `[REG-*]` o `[OPERATIONAL_EXTENSION]` en su bloque `Note:`
- **AND** toda etiqueta `OPERATIONAL_EXTENSION` exige `>= 1` referencia `^DEC-[0-9]{2,4}$` en `decision_refs[]` o `^ADR-[0-9]{4}$` en `adr_refs[]`, reconciliada con `operational_extension: true` en `rbac.yaml`
- **AND** `canonical/traceability.yaml` recalcula `source_hash`/`target_hash` de `TRC-001`–`TRC-007` (actualizando `TRC-007` a `57` historias), regenera `docs/generated/traceability-matrix.{md,csv}` y completa revisión independiente `RI-01`

#### Scenario: Rechazo de elemento Sprint 0 sin respaldo o de fuga de Fase 2
- **GIVEN** un PR que deja un elemento Sprint 0 sin respaldo, declara `OPERATIONAL_EXTENSION` sin `DEC-*`/`ADR-*`, o asigna `normative_refs` de `IN_SCOPE_S0` a cualquiera de los elementos de Fase 2 (`56` operaciones `/api/v1/admin-rsi/*`, `53` permisos bloqueados o `20` tablas `m08`–`m09`)
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `check_rule_matrix.py` y `test_rule_matrix.py`
- **THEN** CI falla en rojo protegiendo la trazabilidad inversa y el aislamiento `V-01`–`V-07`

### Requirement: Simetría bidireccional estricta entre anclajes inline y rule-matrix.yaml
Toda pareja `(rule_id, elemento_canónico)` del dominio Sprint 0 MUST coincidir exactamente entre los anclajes inline de `canonical/*` y `canonical/rule-matrix.yaml`, resolviendo las referencias `columns[]` a través del anclaje `Note:` de su tabla contenedora.

#### Scenario: Detección de asimetría forward o backward en tabla, columna o transición
- **GIVEN** un anclaje `REG-X` en `fsm.yaml`, `stories.yaml`, `openapi.yaml`, `rbac.yaml`, `ux-routes.yaml` o `Note:` de tabla en `schema.dbml`
- **WHEN** `[AUTOMATIZADO: CI]` compara el grafo inline contra `canonical/rule-matrix.yaml`
- **THEN** confirma coincidencia 1:1 en ambos sentidos (considerando satisfecha toda referencia `columns[]` `<tabla>.<columna>` sin calificar cuando su tabla contenedora porta `[REG-X]`)
- **AND** falla en rojo si la relación existe solo en uno de los dos lados

### Requirement: Segregación de funciones en cambios de anclaje de autorización
Todo cambio sobre anclajes o permisos en `canonical/rbac.yaml` o `canonical/fsm.yaml` MUST superar revisión independiente (`author != approver`) y pruebas negativas de autorización.

#### Scenario: Protección de cambios sobre RBAC y EFSM
- **GIVEN** un PR que edita `normative_refs` o `required_permissions` en `canonical/rbac.yaml` o `canonical/fsm.yaml`
- **WHEN** `[AUTOMATIZADO: CI]` y `[MANUAL: revisor independiente]` evalúan el cambio
- **THEN** `test_rbac.py` rechaza claves arbitrarias, `check_rule_matrix.py` confirma `0` permisos Fase 2 en `IN_SCOPE_S0` y se bloquea la autoaprobación
