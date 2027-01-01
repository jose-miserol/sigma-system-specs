## ADDED Requirements

### Requirement: Decisiones explícitas
SIGMA SHALL separar actos humanos, evidencia previa, plazos y efectos de escalafón.

#### Scenario: Vencimiento de mejoras
- **WHEN** vence el plazo sin veredicto
- **THEN** no se deduce reprobación, falta ni sanción y se conserva la revisión pendiente

#### Scenario: Ingreso como Agregado
- **WHEN** hay discrepancia de RPA 33.c, RCO 6 e ICO 6 sin decisión institucional
- **THEN** se bloquea la ubicación automática como Agregado sin resolver la prevalencia por código

#### Scenario: Jurado y sanción
- **WHEN** se constituye un tribunal o se sanciona un trámite
- **THEN** se exige la composición del régimen y se distinguen la sanción y sus efectos según HU-ASC-09/19 y HU-OPO-09/17

### Requirement: Contratos de la línea base
Los contratos SHALL preservar criterios y referencias de origen sin activar excepciones pendientes.

#### Scenario: Autorización y sesión
- **WHEN** se usan los contratos de agentes, administración o renovación
- **THEN** se exige BA-04, HU-TR-01.2 y el contrato de renovación de sigma-ux-api.md §3.1 según corresponda

#### Scenario: Cobertura funcional
- **WHEN** se contrasta la base congelada con los artefactos de implementación
- **THEN** los criterios, pantallas, matriz por rol, operaciones y parámetros tienen trazabilidad comprobable
- **AND** se mantienen aisladas las operaciones internas y la Fase 2
