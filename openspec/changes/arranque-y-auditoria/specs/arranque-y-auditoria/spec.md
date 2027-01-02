## ADDED Requirements

### Requirement: Arranque verificable
SIGMA SHALL instalar los roles, permisos, concesiones y catálogos respaldados por sus fuentes.

#### Scenario: Instalación limpia
- **WHEN** se aplican las migraciones a una base de pruebas
- **THEN** el catálogo coincide con el modelo de acceso, distingue la fase reservada y no inventa sedes, autoridades locales ni cuentas

#### Scenario: Primeros administradores
- **WHEN** un operador autorizado inicializa dos administradores distintos
- **THEN** la operación es atómica, queda registrada y no habilita una segunda inicialización

### Requirement: Administración acotada
SIGMA SHALL comprobar la identidad, el ámbito, las suplencias, la separación de funciones y la vigencia de cada autorización.

#### Scenario: Alta y concesión
- **WHEN** se crea una cuenta o se propone una asignación crítica
- **THEN** una función acotada deriva al solicitante de la sesión y la aprobación exige otro administrador y un acto ya emitido

#### Scenario: Bloqueo y revocación
- **WHEN** se bloquea una cuenta o se revoca una asignación
- **THEN** las sesiones afectadas pierden su acceso y el registro conserva el motivo y al responsable

### Requirement: Evidencias e identidades técnicas
SIGMA SHALL verificar la integridad de los cambios por periodo y restringir los actores técnicos a sus propios recursos y operaciones.

#### Scenario: Concurrencia y cambio de mes
- **WHEN** se agregan cambios concurrentes o comienza otro mes
- **THEN** cada partición tiene un único orden verificable con huellas calculadas por el servidor y se conserva la evidencia preexistente

#### Scenario: Ejecución interna
- **WHEN** el servicio recibe una solicitud de agente
- **THEN** valida una entrada específica, limita la escritura y distingue el registro del agente de las transiciones autorizadas al servicio

### Requirement: Proyección del análisis
SIGMA SHALL hacer comprobable la relación entre las reglas, el detalle operativo y las decisiones pendientes.

#### Scenario: Jurado y régimen
- **WHEN** hay amistad manifiesta entre aspirante y miembro del jurado
- **THEN** la verificación distingue la oposición del ascenso incluso si la relación se registró en el sentido inverso

#### Scenario: Plazos y actos pendientes
- **WHEN** vencen las mejoras de oposición o los depósitos de ascenso
- **THEN** se registra el hecho y la intervención, se conserva la posibilidad de continuar y ningún vencimiento por sí mismo deniega la solicitud

#### Scenario: Evidencia institucional
- **WHEN** faltan decisiones ratificadas o se ensayan valores históricos
- **THEN** las simulaciones quedan fuera de la configuración operativa y no abren transiciones reservadas ni equivalen a una revisión

#### Scenario: Criterios y referencias
- **WHEN** se modifica un criterio respecto de la línea base
- **THEN** el contrato conserva los identificadores aplicables, documenta las diferencias, distingue el rechazo impugnable del firme y enlaza las fuentes de jurados y términos

#### Scenario: Autoridad y activación del ingreso
- **WHEN** se recibe la composición de un jurado de oposición o una propuesta de nombramiento
- **THEN** se conservan las evidencias y se controla por separado la designación de principales, la eventual presidencia o suplencia y la habilitación de la vigencia en el escalafón

#### Scenario: Ensayo de la línea base
- **WHEN** se comparan las alternativas históricas con las condiciones efectivas
- **THEN** el ensayo reproduce los parámetros históricos exclusivamente en desarrollo y pruebas, identifica los pasos pendientes y nunca modifica la configuración operativa

#### Scenario: Respuesta humana al vencimiento
- **WHEN** el gestor ha verificado el plazo de depósito de ascenso o el de defensa tras mejoras de oposición
- **THEN** el servicio registra una intervención por expediente, plazo y vencimiento, conserva el estado y comprueba la autoridad, la versión y el acto antes de aceptar una respuesta

#### Scenario: Reanudación sin sanción
- **WHEN** la autoridad documenta su pronunciamiento sobre la demora
- **THEN** se cierra únicamente la intervención, se conserva el seguimiento por la vía ordinaria y una prórroga del depósito exige acto, aprobación y nueva fecha expresa, sin aplicar esa extensión a oposición

### Requirement: Lectura personal y errores coherentes
SIGMA SHALL conservar el contenido funcional del historial, las precondiciones que corresponden a recursos existentes y los identificadores técnicos de error del contrato HTTP.

#### Scenario: Historial personal
- **WHEN** un titular autorizado consulta su historial personal
- **THEN** recibe su ficha, categorías, contratos y eventos en un único expediente de lectura sin parámetros de paginación ni acceso a personas ajenas

#### Scenario: Alta de terna
- **WHEN** el aspirante propone su terna por primera vez
- **THEN** se valida el trámite y la composición con clave de idempotencia sin exigir la versión de una terna que todavía no existe

#### Scenario: Errores de contrato
- **WHEN** el servicio emite un error
- **THEN** el código técnico en inglés corresponde al estado HTTP y a la pantalla, la operación de auditoría conserva el identificador del modelo y la ocultación de un recurso impide exponer detalles de su estado

### Requirement: Lectura continua de las fuentes
SIGMA SHALL mantener distinguibles la transcripción de origen, los títulos de sección, la identificación del instrumento y el texto destinado al análisis.

#### Scenario: Identidad institucional dentro del texto
- **WHEN** la misma denominación figura en el membrete y en el cuerpo de la resolución
- **THEN** el cotejo conserva cada mención que forma parte del cuerpo y descarta del análisis únicamente el encabezado repetido e identificado

#### Scenario: Intervalo entre unidades
- **WHEN** hay contenido entre dos disposiciones o al final de un instrumento
- **THEN** el cotejo localiza los títulos documentados y la clausura editorial, y denuncia todo hueco, solapamiento o cambio de orden sin explicación

#### Scenario: Vista para el análisis
- **WHEN** una sección comienza al final de la transcripción de la disposición anterior
- **THEN** la vista presenta su título junto a la unidad siguiente y permite volver al texto, la versión y las páginas de procedencia sin cambiar la cobertura ni el estado de revisión
