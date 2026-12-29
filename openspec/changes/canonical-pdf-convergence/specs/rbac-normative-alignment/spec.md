# Especificación: Alineación Normativa de RBAC, Matriz Atómica y EFSM

## ADDED Requirements

### Requirement: Anclaje normativo veraz de roles, permisos y asignaciones en Sprint 0

The canonical RBAC model in `canonical/rbac.yaml` SHALL anchor every active Sprint 0 role, permission, and grant to the exact verbatim articles of the RPA, RCO, and ICO regulations without shifted references, while keeping Fase 2 roles and permissions strictly blocked.

#### Scenario: Permisos de la Comisión Clasificadora y evaluación de desempeño respaldados por sus artículos literales
- GIVEN `docs/normativa/rule-catalog.yaml` con `REG-RPA-ART-017` y `REG-RPA-ART-018` clasificados como `IN_SCOPE_S0`
- WHEN se ejecuta `python -m verification.validators.check_rbac` y `python -m verification.validators.check_rule_matrix`
- THEN los diez permisos previamente desplazados citan únicamente los artículos literales que les otorgan competencia, `ROLE_CONSEJO_UNIVERSITARIO` posee `desempeno:conocer_ponderar` conforme a RPA Arts. 83 y 84, y todos los `roles[]` y `grants[]` activos de Sprint 0 declaran `normative_refs` o `decision_refs`/`adr_refs` válidos.

#### Scenario: Rechazo ante referencia normativa inválida en rol o asignación
- GIVEN un documento `rbac.yaml` de prueba con un `role` o `grant` que declara un identificador fuera del patrón `REG-*` o un campo no autorizado
- WHEN se valida contra `verification/validators/rbac.v1.schema.json`
- THEN el validador MUST rechazar el archivo en modo cerrado (`fail-closed`).

### Requirement: Coherencia de decisiones activas y depuración de falsos verdes en EFSM y Matriz

The artifacts `canonical/fsm.yaml` and `canonical/rule-matrix.yaml` MUST reflect active institutional decisions (`DEC-11`, `DEC-14`, `DEC-15`) inline and SHALL NOT retain shifted column mappings or unbacked classifications.

#### Scenario: Decisiones activas propagadas y referencias depuradas
- GIVEN `canonical/fsm.yaml` y `canonical/rule-matrix.yaml` actualizados
- WHEN se ejecutan `check_efsm`, `check_rule_matrix`, `check_citations --require-coverage` y `generate_docs --check`
- THEN todas las transiciones gobernadas por `DEC-11` declaran `decision_refs: [DEC-11]`, las reglas bajo `DEC-14` y `DEC-15` incluyen sus `decision_refs`, `REG-RPA-ART-168` no referencia `personal_academico.fecha_egreso`, y los cuatro artefactos derivados coinciden bit a bit.
