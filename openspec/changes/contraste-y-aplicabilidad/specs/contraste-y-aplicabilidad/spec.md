## ADDED Requirements

### Requirement: Aplicabilidad documentada
SIGMA SHALL conservar la fuente, la condición de aplicación y el efecto sujeto a decisión sin atribuir vigencia, plazos o facultades por analogía.

#### Scenario: Evidencia incompleta
- **WHEN** falta acreditar el manual o la validación de instrumentos del artículo 200, una equivalencia de servicios o el órgano competente
- **THEN** se conservan los hechos y las fuentes, se señala el efecto pendiente y ningún valor de ensayo lo activa

#### Scenario: Convocatoria y vencimiento
- **WHEN** se solicita el cierre de una inscripción o se constata otra vez un plazo
- **THEN** se comprueba la ventana documentada del concurso, se conserva la evidencia previa y una demora no causa denegación automática

### Requirement: Integridad concurrente y actos repuestos
SIGMA SHALL comprobar la composición del jurado en cada actuación, respetar el historial y serializar las decisiones incompatibles.

#### Scenario: Simultaneidad
- **WHEN** coinciden dos presidencias, el mismo trabajo en trámites distintos o excedencias acumuladas de una persona
- **THEN** se mantiene la misma restricción que en operaciones sucesivas sin crear un nuevo umbral reglamentario

#### Scenario: Voto o reposición
- **WHEN** se registra un voto, cambia la composición del jurado o se repone un acto viciado
- **THEN** solo cuentan los principales habilitados al emitir el veredicto y se preservan las versiones anteriores sin conceder otro intento por el mero hecho de reponer

### Requirement: Administración y reserva
SIGMA SHALL limitar cada lectura y escritura a la identidad y ámbito acreditados y proteger la continuidad de los administradores.

#### Scenario: Contingencia
- **WHEN** una baja, una revocación o una sesión ambigua compromete la autoridad
- **THEN** se impide la autoexclusión y el ejercicio sin contexto inequívoco y se exige el acto y registro previstos para una contingencia

#### Scenario: Aislamiento
- **WHEN** la aplicación, un agente, un auditor o el migrador acceden a datos
- **THEN** se comprueban los permisos efectivos, se mantienen fuera de las lecturas ordinarias las credenciales y solo el modo autorizado permite la carga técnica reservada

#### Scenario: Registro mensual
- **WHEN** cambia el período o se referencia a un actor histórico
- **THEN** se puede comprobar la preparación y la integridad por mes y se preserva la identidad del actor

### Requirement: Contratos verificables
SIGMA SHALL enlazar operaciones, situaciones jurídicas, condiciones de autorización, datos y efectos observables.

#### Scenario: Actuación y solicitud
- **WHEN** se registra una solicitud, un recurso, una denuncia o una respuesta a una intervención
- **THEN** el solicitante no asume las facultades del decisor y solo la respuesta competente que corresponde al efecto produce la transición

#### Scenario: Lectura y elegibilidad
- **WHEN** una persona consulta su expediente, registra una evaluación o cambia de contexto
- **THEN** se separa el diagnóstico del corte persistido, se comprueba la versión pertinente y un efecto pendiente produce el error de bloqueo contractual

#### Scenario: Acciones y pantallas
- **WHEN** se genera la especificación para implementación
- **THEN** se identifican las operaciones de cada transición, la evidencia previa, los parámetros de ruta y las restricciones de las pantallas y de la fase reservada

#### Scenario: Rótulos y límites operativos
- **WHEN** se consulta un rol o se actualiza el catálogo inicial
- **THEN** se conserva el nombre de referencia y su fuente sin sustituir adaptaciones locales ni cambiar las concesiones, se distingue la segunda fase y se señalan los procesos fuera de alcance

#### Scenario: Duración de la excedencia
- **WHEN** se recibe una solicitud o se actualiza un período de excedencia pasiva
- **THEN** se distingue la solicitud del tiempo autorizado y del disfrutado, se verifican los aniversarios del intervalo continuo y se remite a revisión el cómputo incierto sin ordenar una exclusión automática
