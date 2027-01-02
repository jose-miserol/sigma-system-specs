## ADDED Requirements

### Requirement: Contratos operativos
SIGMA SHALL expresar las condiciones de transporte y persistencia en los contratos vigentes, con procedencia separada.

#### Scenario: Sesión, idempotencia y documentos
- **WHEN** un cliente presenta una sesión, una petición repetida o un documento
- **THEN** el contrato indica identidad, vigencia, alcance, política del archivo y respuesta de error aplicable

#### Scenario: Datos por actuación
- **WHEN** se registra una actuación o se resuelve un recurso
- **THEN** las variantes y campos exigibles corresponden al acto y al modelo, sin pedir la versión de un recurso inexistente

### Requirement: Autoridad y efectos
SIGMA SHALL distinguir la actuación por rol, el expediente y la evidencia previa de un acto institucional.

#### Scenario: Tutor y presidente
- **WHEN** un tutor actúa como jurado nato de oposición
- **THEN** solo se admiten las actuaciones de su régimen y membresía, sin concederle la presidencia ni acceso a ascenso

#### Scenario: Separación de funciones
- **WHEN** un administrador aprueba una operación que requiere acto previo
- **THEN** solo puede referenciar un acto competente ya emitido y debe ser distinto del solicitante

#### Scenario: Precondición y ratificación
- **WHEN** una transición requiere una condición derivada o una decisión institucional
- **THEN** se identifica su fuente de comprobación y se exige respaldo de la ratificación para ejecutar el efecto disputado

#### Scenario: Evidencia reservada
- **WHEN** se conserva una referencia heredada de la segunda fase
- **THEN** la cita conserva su procedencia sin activar contratos, permisos ni coberturas de esa fase

### Requirement: Vías de acceso y prueba del alcance
SIGMA SHALL enlazar los permisos vigentes con sus actores, pantallas y fuentes, e identificar las condiciones de escritura autorizadas a cada agente.

#### Scenario: Postulación de un auxiliar académico
- **WHEN** el aspirante se identifica como auxiliar
- **THEN** la vía que le corresponde exige el título y la antigüedad reglamentaria y la de profesores contratados rechaza su postulación

#### Scenario: Sanción de un contrato
- **WHEN** el Consejo Universitario resuelve sobre un contrato
- **THEN** la autorización distingue la consideración previa del Consejo Académico, la sanción contractual y el traslado de personal

#### Scenario: Evidencia de una notificación
- **WHEN** una notificación cita un expediente disciplinario
- **THEN** el modelo y la migración declaran el mismo índice y las mismas acciones para la relación opcional

#### Scenario: Recuperación de detalle funcional
- **WHEN** se consulta una pantalla o una historia
- **THEN** se puede comprobar su contexto de rol, agrupación, regla aplicable y los límites de cualquier decisión pendiente
