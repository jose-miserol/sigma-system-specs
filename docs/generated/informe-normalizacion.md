# SIGMA · Comparación técnica y normalización normativa

> **Corte histórico.** Para revisar las correcciones posteriores y las pruebas del candidato actual, consulte la [respuesta a la segunda auditoría](respuesta-segunda-auditoria.md). Los recuentos que siguen corresponden a la comparación anterior.

**Segunda comparación del 2 de enero de 2027, en tiempo universal.** La rama `fix/proyecciones-normativas` incluye la corrección de contratos de `564935f` y parte de la versión auditada `e16ad46`.

La versión canónica supera la línea base en los aspectos técnicos comprobados. Conserva las estructuras y los contratos de origen que se enumeran abajo, separa los desacuerdos documentales de los permisos de operación y permite probar los límites con datos sintéticos. Conviene usarla para diseñar e implementar el sistema, conservando la [línea base congelada](../normativa/baseline/REGULARIZATION.md) como antecedente auditable.

**El corte sigue pendiente de revisión semántica independiente.** Las pruebas cubren la especificación y una instalación limpia de PostgreSQL. Quedan pendientes la autenticación independiente de los instrumentos, 22 pronunciamientos institucionales y las pruebas de una aplicación desplegada. Los informes de certificación y los manifiestos de cortes anteriores conservan su alcance histórico.

## Cómo verificar una decisión

1. Buscar el identificador de la disposición en el [cotejo de procedencia](cotejo-normativo.csv). La fila identifica instrumento, versión, páginas, huella del documento y texto normalizado.
2. Abrir la transcripción íntegra en el [catálogo](../normativa/rule-catalog.yaml) y contrastarla con las páginas citadas. El [análisis normalizado](../normativa/analisis-normalizado.yaml) separa supuesto, efecto, límite y fuentes que concurren en cada caso.
3. Consultar los [casos por decisión](casos-por-decision.csv), el [registro institucional](../normativa/institutional-decisions.yaml) y las [referencias externas](../normativa/external-boundary.yaml). Una referencia a una decisión indica que hay que estudiar su alcance. El bloqueo afecta al efecto controvertido.
4. Seguir la disposición en la [matriz canónica](../../canonical/rule-matrix.yaml) y en la [vista de cobertura](rule-coverage-matrix.md). La [trazabilidad](traceability-matrix.md) relaciona archivos y pruebas. Los campos de evidencia delimitan qué se comprobó.

### Un ejemplo de por qué importa el orden

En el artículo 4 del Reglamento de Concursos de Oposición (RCO), el segundo parágrafo del catálogo había perdido una línea sobre la permanencia en la Universidad Nacional Experimental de Guayana (UNEG) y el título de Maestría o grado equivalente. Se recuperó de la [transcripción de la página 2](../normativa/transcripts/RCO_2006_CU-E-03-168/page-002.txt) y se contrastó con la [imagen de la página](../normativa/images/RCO_2006_CU-E-03-168/page-002.png). El artículo 29.a del Reglamento del Personal Académico (RPA) menciona Maestría o Especialización. Se conservan ambas formulaciones sin declarar la equivalencia de títulos. El umbral para solicitar apertura del artículo 20 se distingue del requisito de ingreso del 29.

La comprobación mecánica encuentra las 276 transcripciones en las páginas declaradas. Se usó el texto digital del RPA y la transcripción por reconocimiento óptico de caracteres de los dos instrumentos de 2006 del alcance activo. Se compararon letras y cifras normalizadas, excluyendo cabeceras y pies editoriales. Las tres unidades finales terminan en su enunciado y las páginas originales conservan el resto. Esta comparación permite detectar omisiones del catálogo frente al texto de apoyo. No acredita puntuación, exactitud completa del reconocimiento óptico, autenticidad ni vigencia jurídica.

## Inventario que se conserva

| Elemento | Línea base A | Versión canónica | Comprobación |
|---|---:|---:|---|
| Tablas y columnas | 104 y 1.084 | 104 y 1.105 | Se conservan las columnas, sus tipos y las claves primarias de A. Las columnas canónicas coinciden con PostgreSQL. |
| Enumeraciones y valores | 101 y 488 | 101 y 512 | Se mantienen todos los valores de A. Los nuevos identifican supuestos o estados diferenciados. |
| Claves foráneas | 219 | 220 | Comparación por nombre, tablas, columnas y orden de las claves compuestas. |
| Restricciones `CHECK` | 158 | 164 | Las 158 expresiones de A se conservan. Los 164 nombres constan en PostgreSQL. |
| Roles humanos y permisos | 33 y 188 | 33 y 194 | Los 188 identificadores originales se preservan. Hay seis extensiones operativas y 53 permisos de segunda fase bloqueados. |
| Historias y criterios | 54 y 182 | 57 y 188 | Los 182 textos originales se recuperan por línea. Hay 45 criterios con redacción operativa diferenciada y nueve títulos y narrativas con su versión histórica. |
| Pares de método y ruta | 313 | 375 | Están presentes los 313 pares. Hay 366 operaciones públicas y nueve de servicio. |
| Pantallas | 51 | 53 | Todas las operaciones públicas tienen una pantalla y las nueve internas permanecen aisladas. |

Los incrementos en el inventario se calculan frente a A. Incluyen trabajo de cortes anteriores. La comparación conserva el detalle documental de las alternativas descartadas o pendientes. No se mide la calidad por cantidad de líneas ni se asigna una calificación jurídica.

## Resultado de la segunda auditoría

La comparación externa favoreció la versión canónica y señaló rescates obligatorios. Las correcciones que siguen se contrastaron con los documentos congelados y con el [análisis de los supuestos](../normativa/analisis-normalizado.yaml). Las decisiones de diseño se distinguen de los requisitos de los reglamentos.

| Prioridad | Cambio y forma de comprobarlo |
|---|---|
| 1. Contrato transversal | [OpenAPI](../../canonical/openapi.yaml) describe los algoritmos RS256 y EdDSA, la sesión de quince minutos, sus atributos, la identidad certificada de agentes, la retención de claves de al menos 24 horas y las respuestas de error. Las cargas documentales declaran el tipo de archivo, el límite de 25 MB, la cabecera %PDF- y el saneamiento. Son controles que el servicio debe implementar. |
| 2. Solicitudes y respuestas | Las pruebas cubren el título según modalidad, los coautores, la síntesis curricular, las firmas de desempeño y el período de observación. Al crear este último se comprueba el informe existente. Las resoluciones distinguen el recurso del mérito. Se separan también los subtipos administrativos, actividades, reconsideración, cuenta, colección y reincorporación. |
| 3. Separación de funciones | Las dos aprobaciones administrativas solo reciben la referencia a un acto ya emitido. Se exige un aprobador distinto. La [prueba transaccional](../../verification/continuidad.sql) comprueba las restricciones de autoridad. |
| 4. Consistencia de estados | La [máquina](../../canonical/fsm.yaml) declara 34 predicados de servicio y 79 transiciones para 78 pares de estados. El contrato enlaza a la máquina en una dirección. El tutor actúa en su propio jurado de oposición sin adquirir presidencia. La reposición solo procede a una etapa acreditada del intento conforme al acto. Los 35 pares suspendidos coinciden con las guardas de ratificación. |
| 5. Gobierno institucional | El registro versionado conserva la clase, el estado y la evidencia de cada decisión. Los trece parámetros se exponen con estado y acto de soporte. La configuración auditada no altera el registro. P-08 mantiene pendientes la cifra de suplentes directos y el cómputo del aviso de la presidencia. P-11 remite a HU-OPO-20D.C3. |
| 6. Inscripciones y contratos | La inscripción del contratado y la postulación del auxiliar tienen permisos y datos propios. El retiro previo al veredicto conserva ambas vías bajo DEC-11. El permiso de sanción contractual corresponde exclusivamente al Consejo Universitario. Se distingue de la consideración académica y de los traslados. |
| 7. Remisiones | Las peticiones de apertura, consultas de presupuesto y remisiones entre autoridades usan sus propios datos. Se pide decisión e intervención humana en las actuaciones que las requieren. |
| 8. Detalle y procedencia | Se recuperaron las [15 épicas y 12 comparaciones de régimen](../../canonical/stories.yaml), agentes de las historias transversales, detalle de permisos, límites de escritura y [principios de navegación](../../canonical/ux-routes.yaml). Las referencias de la fase diferida se conservan en la sección reserved_sources de la matriz. Se identifican 47 permisos con citas del manual de reclutamiento, selección e ingreso y 13 con citas del borrador de cargos. Siete aparecen en ambos conjuntos. El bloqueo se mantiene. |
| 9. Modelo y metadatos | El [modelo](../../canonical/schema.dbml) declara seis tipos de trámite y cuatro tablas de subtipo, 165 entradas de índice y la relación opcional de notificación. La prueba de actualización y borrado conserva la notificación y comprueba su índice. Las descripciones de 104 tablas y 1.105 columnas se cotejaron con PostgreSQL, separando las etiquetas de procedencia. Las operaciones de borrado comparten la política de versiones. |
| 10. Evidencia | La [guía de los 37 enlaces](guia-revision-enlaces.csv) relaciona la comprobación técnica y la revisión que falta. Se mantienen abiertos 35 enlaces críticos y dos ordinarios. Las migraciones pertenecen a la entrega canónica. El registro, el catálogo y las pruebas están en el soporte separado. |

Las [pruebas de contratos](../../verification/validators/test_coherencia.py) y de [proyecciones](../../verification/validators/test_proyecciones.py) comprueban los casos positivos, las entradas incompatibles y el alcance. Las 201 lecturas de versión admiten los roles necesarios. La autorización efectiva requiere además comprobar el contexto y la pertenencia al expediente en el servicio.

### Diferencias que deben conservarse por régimen

| Actuación | Ascenso | Oposición |
|---|---|---|
| Jurado | Dos principales y suplencia directa, más un principal y un suplente de la terna. El Consejo Académico designa al presidente. El número exacto de suplentes directos queda en DEC-15. | Tutor nato y otros dos principales ordinarios. DEC-06 reserva la autoridad de designación. DEC-18 reserva la presidencia inicial y las suplencias. |
| Mejoras | Treinta días continuos desde las observaciones escritas y reconvocatoria dentro del mes siguiente a la primera convocatoria. | El artículo 41 del RPA sitúa la defensa un mes después. La expiración por sí sola no constituye un veredicto. |
| Acta | Original para el Vicerrectorado Académico y copias para el aspirante y el presidente. | Original para el Consejo Académico y copias para el Departamento, el aspirante y el presidente. |
| Depósito | Ejemplar impreso encuadernado y copia digital para los destinos del artículo 70, dentro de quince días continuos. | Tres impresos y un ejemplar electrónico para el Departamento. El seguimiento propuesto en DEC-17 carece de efecto normativo propio. |
| Efectos | El artículo 71 vincula categoría y remuneración al acta de aprobación. DEC-10 reserva la ruta con la Comisión Clasificadora. | Conservar defensa y cumplimiento de requisitos como fechas distintas. DEC-07 reserva la ruta y DEC-08 la fecha efectiva. |

La solicitud de exigir siempre un presidente inicial en oposición se contrastó con DEC-18. La referencia al presidente como destinatario del acta no determina quién lo designa ni cuándo. Se preservó esa función y se evitó imponer la condición inicial por analogía con ascenso.

## Qué demuestra la normalización

El análisis reúne 41 casos sobre 130 unidades y 32 cláusulas literales. Abarca las 86 referencias de conflicto del registro de decisiones. Las 276 unidades tienen fila de procedencia y cobertura. Los casos desarrollan interacciones seleccionadas, sin atribuir una interpretación exhaustiva a las demás.

- El artículo 27 se desglosa en siete literales. La propuesta conserva el motivo y la decisión se reserva al Consejo Universitario. Los objetivos de asesoría proceden del artículo 74.
- Los artículos 169, 170 y 171 contienen 24 numerales disciplinarios que producen 25 códigos al distinguir los dos trabajos del numeral 170.9. El artículo 12, parágrafo segundo, aporta otro supuesto grave con origen propio. El registro de una causal exige actuación humana. Un veredicto, un índice bajo o un vencimiento no generan por sí mismos una sanción.
- `OTRA` y `USO_INDEBIDO_O_NO_REINTEGRO_PERMISO` siguen disponibles para consultar el historial. El artículo 170.7 se limita al desvío de finalidad. El artículo 154 trata la instrucción por falta de reincorporación bajo sus propias condiciones. No se reclasificaron datos históricos.
- Para tiempo completo se conserva el total declarado de labor externa. El límite de cuarenta horas del artículo 12 se aplica a la suma de carga académica asignada y compromisos académicos externos. La compatibilidad de horario y las autorizaciones se comprueban aparte.

| Clasificación de la matriz | Unidades |
|---|---:|
| Modelada | 137 |
| Con decisión de bloqueo | 49 |
| Fuera del alcance inicial | 50 |
| Limitada a antigüedad | 25 |
| Declarativa sin flujo | 11 |
| Frontera jurídica externa | 4 |
| **Total** | **276** |

Hay 13 evidencias marcadas como probadas y dos como impuestas, cada una limitada al alcance indicado en la fila. El estado modelado describe correspondencia entre artefactos. De las 23 decisiones, 22 continúan como `PENDING_UNEG` con bloqueo activo y DEC-20 es una decisión de ingeniería. Las once fuentes externas conservan su estado de verificación original.

## Resultados y límites de las pruebas

| Prueba | Resultado |
|---|---|
| `make verify STRICT_STACK=1` | Políticas, siete cambios de OpenSpec, formato, tipos, dos pruebas de Bun y compilación correctos. El objetivo opcional de contratos del Makefile carece de validador configurado, por lo que se ejecutó Redocly por separado. |
| Python y OpenAPI | 427 pruebas aprobadas. Redocly sin advertencias. 382 esquemas verificados, 45 ejemplos positivos y 57 negativos. |
| PostgreSQL 15 | 18 migraciones sobre una base vacía, continuidad transaccional y 86 aserciones pgTAP aprobadas. Se contrastaron tipos de columnas, enumeraciones, claves foráneas y presencia de restricciones. |
| Causales y horas | 84 combinaciones de causal y gravedad en el contrato y la base, 26 aceptadas y 58 rechazadas. Se preservaron dos registros históricos sintéticos. En la prueba de carga hubo cuatro aceptaciones y siete rechazos, incluido el límite de cuarenta horas y su exceso por una centésima. |
| Integridad | Se comprobaron los cinco archivos de la línea base, los cinco PDF, las 276 filas, los vínculos bidireccionales y las huellas de los 37 enlaces. |
| Revisión independiente | `check_citations --require-coverage` se detiene en TRC-001. Los 37 enlaces se mantienen en `UNREVIEWED`, sin firmas ni excepciones añadidas. |
| Escaneo de secretos | `make security STRICT_SECRETS=1` señala dos apariciones históricas en la línea 19 de `check_legacy_baseline.py`. Ambas coinciden con la huella SHA-256 de `sigma-ux-api.md` en el inventario congelado. Los dos commits están fuera de la historia de esta rama. Se examinó la historia de la rama por separado. |

Para repetir los ensayos, extraiga los tres paquetes en una misma carpeta. Consulte `LEEME.md` y el manifiesto `SHA256SUMS.txt` del soporte. Los cuatro documentos base y las transcripciones se conservan con los reglamentos. El manual de cargos se identifica como borrador en el soporte. Se requiere una base de pruebas vacía. Las migraciones corregidas conservan su numeración de especificación. Antes de actualizar una instalación anterior se necesita un plan incremental, con revisión de los valores previamente almacenados y de los clientes afectados. Este corte no publica el sistema ni autoriza un despliegue.

## Ampliación tras el cotejo de aplicabilidad

A los casos de la entrega anterior se añaden el régimen transitorio, la aplicabilidad por materia y la competencia residual. Los 44 casos abarcan 135 unidades distintas del catálogo. El contraste parcial del artículo 23 del [reglamento de apelaciones](https://uneg.edu.ve/storage/reglamentos/201106001.pdf#page=4) se conserva separado. Las dos constancias del [artículo 200](https://uneg.edu.ve/storage/reglamentos/200707019.pdf#page=59) siguen pendientes de acreditación para cada materia. La comprobación documental no equivale a una certificación jurídica.
