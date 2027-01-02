# SIGMA · Respuesta a la segunda auditoría

**Candidato para revisión independiente.** El corte de partida es `7be6f82`. Los cambios técnicos llegan a `dcc8d4e`. La guía de los paquetes personales identifica la revisión documental que los reúne y el manifiesto permite comprobar el contenido extraído. La [comparación anterior](informe-normalizacion.md) conserva los resultados de su propio corte.

Se comprobó la instalación en PostgreSQL 15.20, incluida la puesta en marcha con dos administradores sintéticos. **El cierre de un ascenso y el ingreso por oposición siguen condicionados a pronunciamientos de la Universidad Nacional Experimental de Guayana (UNEG).** Las pruebas acreditan el comportamiento de los contratos, las migraciones y los validadores. La aprobación humana, la autenticidad jurídica y la puesta en servicio quedan fuera de ese resultado.

## Cómo revisar primero las fuentes

1. En el [cotejo de las 276 unidades](cotejo-normativo.csv), localice el identificador, el instrumento, el título y el texto de análisis. Compare las páginas indicadas con el [documento de origen](../normativa/pdfs/) y la [transcripción](../normativa/transcripts/) cuando proceda.
2. Consulte el [catálogo](../normativa/rule-catalog.yaml) y el [análisis normalizado](../normativa/analisis-normalizado.yaml). El primero conserva el texto de procedencia. El segundo delimita 32 cláusulas y 41 casos seleccionados. Las 276 unidades tienen cotejo de texto, con distintos grados de modelado y de análisis funcional.
3. Verifique el supuesto, los actores, las condiciones, las excepciones y el efecto antes de examinar los [contratos canónicos](../../canonical/). El [índice de decisiones](casos-por-decision.csv) enumera referencias. El [análisis de recorridos](impacto-decisiones.md) distingue las condiciones generales de las que dependen del expediente.
4. Para cada enlace de la [guía de revisión](guia-revision-enlaces.csv), contraste la evidencia con la fuente y registre los hallazgos por separado. Las huellas permiten comprobar qué versión se leyó. Una coincidencia de huellas no acredita que la interpretación sea correcta.

### Qué cambió en la lectura

La extracción incluye de nuevo la denominación de la universidad en el preámbulo y el título del Reglamento del Personal Académico (RPA), páginas 1 y 2. Se restituyeron los guiones visibles en los artículos 139, 142 y 145, páginas 45 a 47. El [registro de procedencia](../normativa/analisis-normalizado.yaml) conserva las ubicaciones. Los documentos de base permanecen congelados.

El cotejo recorre el texto en orden y conserva cifras, tildes, mayúsculas y puntuación. Omite espacios para absorber diferencias de composición. En el RPA se coteja el texto digital. En el Reglamento de Concursos de Oposición (RCO) y su instructivo (ICO) se cotejan las transcripciones por página. El reconocimiento óptico y la interpretación de los originales requieren revisión visual independiente.

Se separaron 43 títulos que cerraban transcripciones anteriores y 17 encabezados situados entre unidades. Se conservan incluso los títulos repetidos, como los de los capítulos VI y VII del RCO en la página 7. En 43 unidades difieren las páginas del cuerpo y las de la extracción. En el artículo 8 del RPA, por ejemplo, la extracción llegaba hasta el encabezado de la página 4 y el cuerpo termina en la 3. Las tres clausuras editoriales se verifican por huella sin tratarlas como disposiciones.

## Contraste de las pérdidas señaladas

| Hallazgo | Resultado de este corte | Evidencia para repetir la revisión |
|---|---|---|
| R1 · Flujos condicionados | **Pendiente de la UNEG.** Se identifican las 35 transiciones de 79 que requieren ratificación para todo el paso. Las condiciones especiales se evalúan aparte. Los trece parámetros históricos son casos de comparación exclusivos de desarrollo y pruebas. | [Registro de decisiones](../normativa/institutional-decisions.yaml), [recorridos](impacto-decisiones.md) y [ensayos negativos](../../verification/validators/test_escenarios.py). |
| R2 · Detalle operativo | Se revisaron los 45 criterios señalados y otros seis. El cotejo confronta identificadores, tablas, campos, permisos, estados y las sustituciones expresas con la línea original. En `HU-OPO-17.C2` constan el nombramiento, el alta de ordinario, la modalidad de ingreso y la vía de historial. | [Historias](../../canonical/stories.yaml) y [pruebas de conservación](../../verification/validators/test_criterios.py). |
| R3 · Depósito vencido | El vencimiento verificado permite abrir una intervención, registrar el pronunciamiento y dar seguimiento al depósito. Una prórroga requiere el acto y la nueva fecha. Se conserva la vía de depósito `ASC-T20`. | [Intervenciones](../../canonical/migrations/0026_intervenciones_por_demora.sql) y [prueba de expedientes anteriores](../../verification/actualizacion/demoras_despues.sql). |
| R4 · Mejoras vencidas | La respuesta documentada cierra el incidente. La inscripción puede continuar por `INSC-T07`. No se extiende a oposición la prórroga del depósito de ascenso. | [Máquina de estados](../../canonical/fsm.yaml) y [pruebas de demora](../../verification/validators/test_demoras.py). |
| R5 · Jurados y términos | La guía de lectura de las historias contiene nueve comparaciones de régimen y 35 términos. Las referencias remiten a unidades del catálogo. Los impedimentos se prueban en ambos sentidos de la relación. | [Guía de lectura](../../canonical/stories.yaml), [pruebas de jurado](../../verification/jurados.sql). |
| R6 · Referencias históricas | Las operaciones emplean los identificadores de historias y permisos vigentes y conservan la línea de procedencia. | [Pruebas de agentes y referencias](../../verification/validators/test_agentes.py). |

**Límite común de R3, R4 y E4.** Resolver una intervención deja constancia de la actuación humana. El cierre excepcional del expediente sigue sujeto a `DEC-11`. El transcurso del plazo por sí solo no deniega el ascenso ni rechaza la oposición. Forzar un cierre para hacer simétricos los diagramas introduciría una consecuencia pendiente de decisión.

## Contraste de los defectos de la versión canónica

| Hallazgo | Resultado de este corte | Evidencia |
|---|---|---|
| E1 · Datos de arranque | La migración instala 33 roles, 194 permisos y 237 concesiones. Quedan activas 179 y diferidas 58. Se incluyen cinco categorías, dos dedicaciones y seis tipos de instancia central. Las sedes, titulares, divisiones locales y factores sin confirmar quedan pendientes de datos reales. | [Proyección de autorizaciones](../../verification/validators/semillas.py), [catálogos](../../canonical/migrations/0020_catalogos_y_jurados.sql), [ensayo inicial](../../verification/arranque.sql). |
| E2 · Administración | El operador inicia una sola vez con personas distintas y acto existente. El servicio deriva la identidad de la sesión y comprueba ámbitos, suplencia, segunda aprobación, bloqueo, revocación e invalidación de sesiones. | [Funciones de administración](../../canonical/migrations/0023_administracion_cuentas.sql), [pruebas de administración](../../verification/administracion.sql) y [arquitectura](../architecture.md). |
| E3 · Bitácora | Particiones mensuales en tiempo universal, huella calculada por el servidor, orden serializado y verificación por mes. Los registros anteriores se conservan aparte sin certificación retroactiva. El operador debe preparar los meses siguientes. | [Migración de auditoría](../../canonical/migrations/0022_auditoria_mensual.sql), [prueba de cambio de mes](../../verification/auditoria.sql), [concurrencia](../../verification/prueba_concurrencia.py) y [archivo anterior](../../verification/actualizacion/bitacora_despues.sql). |
| E4 · Salidas asimétricas | Se ensayaron ambos pronunciamientos y la continuidad ordinaria. La posibilidad de cierre excepcional sigue pendiente en los términos indicados arriba. | [Casos de actualización](../../verification/actualizacion/). |
| E5 · Rechazo impugnable | Las historias distinguen `RECHAZADO_IMPUGNABLE` de `TRABAJO_RECHAZADO` y conservan el paso de impugnación. | [Contraste de criterios](../../verification/validators/test_criterios.py). |
| E6 · Entradas internas | Las nueve operaciones tienen entradas específicas. Se rechazan campos ajenos, actores incompatibles y ejecuciones sin el contexto requerido. El servicio contrasta trámite y vencimiento antes de actuar. | [OpenAPI](../../canonical/openapi.yaml), [pruebas de ejecución](../../verification/ejecuciones.sql) y [vencimientos](../../verification/vencimientos.sql). |
| E7 · Segunda fase | Las funciones de ocupación de plaza y máximo de baremo existen. Se ensayaron casos límite y el módulo sigue deshabilitado. | [Controles reservados](../../canonical/migrations/0021_controles_reservados.sql), [pruebas](../../verification/arranque.sql). |
| E8 · Revisión independiente | **Pendiente.** Se verificaron los archivos, pruebas y huellas de 50 enlaces, 48 críticos y dos rutinarios. Los 50 conservan `UNREVIEWED`, sin revisor ni excepción. | [Trazabilidad](../../canonical/traceability.yaml) y [guía de revisión](guia-revision-enlaces.csv). |

También se corrigieron el historial de honorarios y jubilados, las respuestas de error, las referencias recíprocas y las versiones exigibles en la creación de ternas y asignaciones. Los [casos de contrato](../../verification/validators/test_historial_http.py) y el [cotejo de la matriz completa](../../verification/validators/test_cotejo.py) cubren esas diferencias.

## Resultados reproducibles

| Comprobación | Resultado técnico |
|---|---|
| Repositorio | `make verify STRICT_STACK=1` y ocho cambios de OpenSpec comprobados. La validación opcional de contratos del proyecto no está configurada. Se ejecutó Redocly por separado porque el archivo OpenAPI supera el tamaño que procesa el formateador. |
| Contratos | 472 pruebas de Python. OpenAPI válido, 375 operaciones únicas, 391 esquemas, 59 ejemplos aceptados y 85 rechazados según su contrato. En 200 operaciones se comprobó que los roles pueden obtener la versión exigida. |
| Modelo | 104 tablas lógicas, 1.105 columnas, 101 enumeraciones con 512 valores y 220 claves foráneas. Los 164 controles con nombre conservan las 158 expresiones de la base. Las particiones, el archivo anterior y la fila de control son infraestructura física adicional. |
| PostgreSQL 15.20 | 26 migraciones, ocho guiones transaccionales y 86 aserciones pgTAP. Cuatro conexiones registraron 40 eventos con una sola raíz y una cadena mensual válida. Una segunda base permitió comprobar los expedientes y la bitácora anteriores. |
| Normativa y límites | La [matriz de cobertura](rule-coverage-matrix.md) conserva 137 unidades modeladas, 49 bloqueadas por decisión, 25 limitadas a antigüedad, 50 fuera del alcance inicial, 11 declarativas y cuatro de frontera externa. En 84 pares de causal y gravedad se aceptaron 26 y se rechazaron 58 sin inferir sanciones. |

## Qué requiere decisión

El [registro institucional](../normativa/institutional-decisions.yaml) contiene 22 asuntos pendientes y una decisión técnica, `DEC-20`. Para desbloquear los recorridos conviene revisar primero `DEC-06`, `DEC-07`, `DEC-08`, `DEC-10` y el supuesto de Agregado en `DEC-23`. El ingreso también depende del alcance de `DEC-17`. La presidencia o suplencia del jurado exige revisar `DEC-18`. Las impugnaciones, cierres excepcionales y factores de dedicación remiten a `DEC-05`, `DEC-11` y `DEC-22`, respectivamente. La [frontera externa](../normativa/external-boundary.yaml) identifica once fuentes adicionales.

`python -m verification.validators.check_citations --require-coverage` se detiene en `TRC-001` hasta disponer de evidencia independiente. La [gobernanza](../ai-governance.md) exige revisión humana antes de integrar. Este corte no autoriza un despliegue ni sustituye las pruebas de una aplicación operativa.
