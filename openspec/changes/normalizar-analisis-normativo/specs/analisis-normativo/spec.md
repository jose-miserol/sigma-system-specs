## ADDED Requirements

### Requirement: Procedencia y límites
SIGMA SHALL distinguir texto normativo, decisión pendiente, antecedente funcional y diseño técnico.

#### Scenario: Clasificación disciplinaria
- **WHEN** se abre una actuación o se consulta su causal
- **THEN** el catálogo, el modelo, la migración y el contrato identifican el numeral aplicable sin crear causales ni calificar automáticamente una conducta

#### Scenario: Declaración de labor externa
- **WHEN** se declaran compromisos académicos, administrativos o profesionales
- **THEN** se distingue la dedicación y se contrasta solo el componente académico externo con la carga asignada para el límite del artículo 12, preservando la declaración completa y la exigencia de autorización

#### Scenario: Discrepancia
- **WHEN** falta pronunciamiento institucional
- **THEN** se conservan los hechos y las restricciones indiscutidas, sin habilitar el efecto controvertido

### Requirement: Continuidad comprobable
SIGMA SHALL conservar la funcionalidad trazable según actor, ámbito, régimen y fase.

#### Scenario: Autoridad
- **WHEN** se ejecuta una operación o vence un plazo
- **THEN** se separan alternativas de autorización, evidencia previa, ejecución técnica y decisión humana

#### Scenario: Proyección del análisis
- **WHEN** se proyecta una historia en datos, operaciones y pantallas
- **THEN** se verifican sus actores, permisos, filtros, entradas, respuestas, concurrencia y referencias frente a la fuente y las restricciones de persistencia

#### Scenario: Contratos reservados
- **WHEN** se consulta la definición de una operación de la segunda fase
- **THEN** se conserva el contrato de referencia y el bloqueo con estado 501 tiene precedencia sobre cualquier efecto o respuesta de éxito
