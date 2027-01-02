# SIGMA · Contraste de la tercera auditoría

**Candidato para revisión independiente.** Se contrastaron las afirmaciones del informe de 404 líneas con la revisión `7ca15c9`. Las correcciones técnicas llegan a `49b789d`. La guía de los paquetes personales identifica el commit de entrega. Los resultados de la revisión de origen y los del candidato corresponden a cortes distintos.

## Cómo interpretar la evidencia

La primera lectura produjo 107 entradas de contraste. Se confirmaron 25 afirmaciones, 60 resultaron parciales, 6 se refutaron y una carecía de prueba suficiente. Se incorporaron otros 15 puntos. Una entrada puede abarcar varias afirmaciones del informe. Estos totales describen el diagnóstico de partida. La revisión humana de la entrega sigue abierta.

Se compararon las copias del repositorio y las publicadas por la Universidad Nacional Experimental de Guayana. Coincidieron los bytes del [Reglamento del Personal Académico](https://uneg.edu.ve/storage/reglamentos/200707019.pdf), el [Reglamento de Concursos de Oposición](https://uneg.edu.ve/storage/reglamentos/200901003.pdf), el [instructivo](https://uneg.edu.ve/storage/documents/apertura_concursos_oposicion.pdf) y el [reglamento de selección e ingreso](https://uneg.edu.ve/storage/documents/reclutamiento_interno_externo_personal_adm_obrero.pdf). La coincidencia acredita identidad documental. Determinar vigencia exhaustiva, actos posteriores y régimen transitorio requiere confirmación institucional. El manual de cargos es un borrador y el reglamento de selección se examinó de forma parcial.

El [cotejo por unidad](cotejo-normativo.csv) identifica 201 artículos de personal académico, 26 del concurso y los dos preámbulos. El instructivo aporta 26 normas, 18 pasos y 3 secciones. Los textos escaneados se contrastan con la imagen de página. Una coincidencia textual no equivale a una interpretación jurídica ni a la implementación de la regla. El [análisis normalizado](../normativa/analisis-normalizado.yaml) separa la fuente, la condición de aplicación y el límite de cada caso.

## Qué cambió y dónde comprobarlo

| Bloque | Evidencia para el auditor | Límite que se mantiene |
| --- | --- | --- |
| Aplicabilidad y autoridad | [Casos por decisión](casos-por-decision.csv) y [catálogo de decisiones](../normativa/institutional-decisions.yaml) | El artículo 200 exige comprobar los presupuestos de aplicación. Una fuente externa o un valor de ensayo no sustituye el acto correspondiente. |
| Ascenso, oposición y jurados | [Índice de operaciones por transición](operaciones-por-transicion.csv) y [pruebas de reposición](../../verification/historia_jurado.sql) | Se preservan integrantes, votos, defensas e impugnaciones. Un vencimiento pendiente de actuación humana no determina una negativa. |
| Plazos y elegibilidad | [Pruebas de vencimiento](../../verification/vencimientos.sql) y [contratos](../../verification/validators/test_operaciones.py) | La ventana acreditada prevalece sobre la duración supuesta. La primera consulta se separa del corte persistido. |
| Disciplina | [Registro y constancias](../../verification/continuidad.sql) y [contrato de operaciones](../../canonical/openapi.yaml) | La noticia y el auto tienen referencias propias. Deben contrastarse los plazos del [artículo 191](https://uneg.edu.ve/storage/reglamentos/200707019.pdf#page=57) y el [artículo 23 del reglamento de apelaciones](https://uneg.edu.ve/storage/reglamentos/201106001.pdf#page=4) sin elegir una regla por código. |
| Ámbitos, cuentas y reserva | [Acceso por ámbito](../../verification/acceso_por_ambito.sql), [continuidad administrativa](../../verification/continuidad_administrativa.sql) y [catálogo](../../canonical/rbac.yaml) | La fase reservada está deshabilitada. Los rótulos recuperados no conceden facultades. |
| Tiempo de servicio | [Casos de calendario](../../verification/excedencia.sql) | Las solicitudes pendientes se apartan del tiempo autorizado. La conversión de fracciones separadas y los factores de equivalencia sin respaldo siguen sujetos a criterio institucional. |
| Bitácora | [Comprobaciones mensuales](../../verification/cobertura_mensual.sql) y [mantenimiento](../architecture.md) | El despliegue prepara el mes en curso y los doce siguientes. La instalación debe mantener esa ventana. El ensayo local no verifica el programador ni el respaldo de producción. |

## Alcance medido del candidato

Se conservaron las 104 tablas del dominio, las 101 enumeraciones y las 158 restricciones de comprobación originales. El modelo declara 1.126 columnas, 172 restricciones de comprobación y 229 relaciones. Las estructuras técnicas y las particiones de resguardo se documentan aparte. La cobertura de índices por prefijo se evalúa con planes y cargas representativas. La existencia de una referencia sin índice específico no determina por sí sola una regresión.

La interfaz reúne 376 operaciones, incluidas las nueve internas. Las 79 transiciones se vinculan a operaciones directas, condicionales o de servicio. Se verificaron 78 ejemplos positivos y 114 negativos. Las 57 historias contienen 188 criterios. Las pruebas de PostgreSQL 15.20 se ejecutaron en bases locales desechables, con 35 migraciones, 13 guiones transaccionales, 86 comprobaciones de pgTAP y ensayos con sesiones concurrentes. Se comprobaron actualizaciones con datos previos, incluida la reversión ante una defensa sin jurado acreditado.

## Qué falta para la aprobación

La matriz distribuye las 276 unidades entre 138 modeladas, 49 bloqueadas por decisión, 50 fuera del alcance inicial, 25 con cobertura parcial de antigüedad, 10 declarativas y 4 de frontera externa. Hay 22 decisiones pendientes de la Universidad y una definición de ingeniería. Las condiciones de ratificación se mantienen en 35 transiciones. La [guía de revisión](guia-revision-enlaces.csv) conserva los 60 enlaces pendientes de revisión independiente, incluidos 58 críticos.

La instalación real debe acreditar la gestión de claves, la identidad de servicio, la recuperación, la planificación mensual y los controles de operación. No se certifican la vigencia integral, la revisión semántica independiente ni la preparación para producción.
