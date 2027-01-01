# SIGMA · Comparación técnica y normalización normativa

**Resultado del corte del 1 de enero de 2027** · Rama `fix/normalizacion-normativa` sobre `main` en `ed51eb7`.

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
| Roles humanos y permisos | 33 y 188 | 33 y 193 | Los 188 identificadores originales se preservan. Hay cinco extensiones operativas y 53 permisos de segunda fase bloqueados. |
| Historias y criterios | 54 y 182 | 57 y 188 | Los 182 textos originales se recuperan por línea. Hay 41 criterios con redacción operativa diferenciada y nueve títulos y narrativas con su versión histórica. |
| Pares de método y ruta | 313 | 375 | Están presentes los 313 pares. Hay 366 operaciones públicas y nueve de servicio. |
| Pantallas | 51 | 53 | Todas las operaciones públicas tienen una pantalla y las nueve internas permanecen aisladas. |

Los incrementos en el inventario se calculan frente a A. Incluyen trabajo de cortes anteriores. La comparación conserva el detalle documental de las alternativas descartadas o pendientes. No se mide la calidad por cantidad de líneas ni se asigna una calificación jurídica.

## Resultado por prioridad

| Prioridad de la auditoría | Resolución y prueba |
|---|---|
| 1. Datos y causales | El [modelo](../../canonical/schema.dbml) y las [18 migraciones](../../canonical/migrations/) mantienen cuatro subtipos de clave compartida y seis valores de trámite. Traslado y expediente disciplinario no implican dos tablas de subtipo nuevas. Se conservaron el rechazo impugnable, resarcimiento, carga semanal, vínculo y número de cartel, y la validación de horas por dedicación. |
| 2. Autorización | Se comprobaron las alternativas originales y la existencia de ejecutores por rol. El Vicerrector Académico propone la contratación por necesidad impostergable y el Consejo Universitario decide. Las opiniones departamental y académica sobre desempeño se registran por separado. |
| 3. Estados y funciones | La [máquina de estados](../../canonical/fsm.yaml) contiene 72 eventos para 71 pares distintos. Los eventos de vencimiento ASC-T14, ASC-T15, CONV-T10 e INSC-T11B corresponden al orquestador. La ratificación o sustitución del jurado usa ASC-T06B. Se retiraron CONV-T05 e INSC-T23 a T25. Los 35 pares inactivos coinciden con guardas explícitas de ratificación. |
| 4. Contratos | Los [esquemas de operación](../../canonical/openapi.yaml) distinguen la consignación de la solicitud y del trabajo, designación y ratificación, admisibilidad y evaluación, contrato y asesoría, y las distintas actuaciones disciplinarias. Se verifica la intervención humana, el acto en línea o existente y la coherencia de estados. |
| 5. Lecturas y concurrencia | Se recuperaron los filtros de once consultas. Los identificadores de ruta usan UUID, salvo el año entero. Hay respuestas de dominio y 202 lecturas de versión para `If-Match` con acceso compatible por rol. La prueba de permisos no sustituye la comprobación de identidad y expediente en un servidor. |
| 6. Alcance de datos | Los [33 ámbitos de rol](../../canonical/rbac.yaml) conservan la restricción y la línea de origen. Las condiciones delimitan titularidad, adscripción, tutoría o pertenencia al jurado y régimen. El servicio debe aplicar esas condiciones al expediente concreto. |
| 7. Historias | Las [57 historias](../../canonical/stories.yaml) incorporan actores, permisos, agentes y tablas. HU-OPO-16B.C3 conserva las restricciones de Asociado, Titular y auxiliares. Agregado por oposición sigue bloqueado por DEC-23. |
| 8. Navegación y mantenimiento | Las [pantallas](../../canonical/ux-routes.yaml) relacionan historias, operaciones y permisos. HU-TR-09 tiene 35 operaciones para siete catálogos y cuatro para consultar, crear o actualizar personas. El borrado físico de personas carece de respaldo en esa historia y quedó fuera del contrato. |
| 9. Procedencia | Se corrigieron los vínculos de los pasos 1, 5, 9 y 10 del Instructivo de Concursos de Oposición (ICO), el artículo 11 del RCO y los artículos 18 y 20 del RPA. Los parámetros fijos se excluyeron de la edición. Las referencias de línea base son históricas. |
| 10. Entrega y revisión | El paquete contiene las siete piezas YAML, el modelo, las 18 migraciones, las cinco fuentes PDF, las imágenes y transcripciones, los registros, las vistas, los esquemas y las pruebas. Los 37 enlaces tienen huellas vigentes. La revisión independiente de 35 enlaces críticos y dos ordinarios sigue abierta. |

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
| `make verify STRICT_STACK=1` | Políticas, seis cambios de OpenSpec, formato, tipos, dos pruebas de Bun y compilación correctos. El objetivo opcional de contratos del Makefile carece de validador configurado, por lo que se ejecutó Redocly por separado. |
| Python y OpenAPI | 413 pruebas aprobadas. Redocly sin advertencias. 363 esquemas verificados, 33 ejemplos positivos y 38 negativos. |
| PostgreSQL 15 | 18 migraciones sobre una base vacía, continuidad transaccional y 86 aserciones pgTAP aprobadas. Se contrastaron tipos de columnas, enumeraciones, claves foráneas y presencia de restricciones. |
| Causales y horas | 84 combinaciones de causal y gravedad en el contrato y la base, 26 aceptadas y 58 rechazadas. Se preservaron dos registros históricos sintéticos. En la prueba de carga hubo cuatro aceptaciones y siete rechazos, incluido el límite de cuarenta horas y su exceso por una centésima. |
| Integridad | Se comprobaron los cinco archivos de la línea base, los cinco PDF, las 276 filas, los vínculos bidireccionales y las huellas de los 37 enlaces. |
| Revisión independiente | `check_citations --require-coverage` se detiene en TRC-001. Los 37 enlaces se mantienen en `UNREVIEWED`, sin firmas ni excepciones añadidas. |
| Escaneo de secretos | `make security STRICT_SECRETS=1` señala dos apariciones históricas en la línea 19 de `check_legacy_baseline.py`. Ambas coinciden con la huella SHA-256 de `sigma-ux-api.md`, comprobada en los dos cortes señalados. El escaneo del contenido de entrega se realiza por separado. |

Para repetir los ensayos del paquete, consulte `LEEME.md` y el manifiesto `SHA256SUMS.txt` de su raíz. Se requiere una base de pruebas vacía. Las migraciones corregidas conservan su numeración de especificación. Antes de actualizar una instalación anterior se necesita un plan incremental, con revisión de los valores previamente almacenados y de los clientes afectados. Este corte no publica el sistema ni autoriza un despliegue.
