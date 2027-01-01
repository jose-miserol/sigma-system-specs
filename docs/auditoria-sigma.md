# Auditoría de SIGMA · UNEG

> Corte histórico anterior a las reparaciones. Véase el [resultado actualizado](resultado-continuidad.md) con las dieciocho migraciones.

## 1. Resumen ejecutivo

**GANA VERSIÓN A CON MEJORAS DE B**. Si el equipo solo recibe una versión, A explica mejor quién hace qué y qué debe ocurrir ante un incumplimiento. La diferencia se aprecia en `sigma-epicas.md` HU-ASC-12, HU-ASC-18 y HU-OPO-17 frente a `canonical/fsm.yaml` ASC-T10, ASC-T36 e INSC-T17. Conservaría las migraciones y los controles comprobables de B. Ninguna versión está lista para desplegar decisiones académicas sin revisión.

**Corte.** A incluye los cuatro archivos de [REGULARIZATION.md](normativa/baseline/REGULARIZATION.md), con sus cuatro huellas verificadas. B es el contenido local de `main@bfddafc826ec2dafb0a0ffd5908f6a01f8cd1539` antes del parche, incluidas las catorce migraciones y `canonical/rule-matrix.yaml`. Es el corte identificado por `sigma-canonical-vs-base-normativa.md`. Se excluyeron `canonical.zip` (huella inicial `278311f3`) y la rama abierta en `34683cf` para no mezclar cortes. Las recomendaciones del adjunto se trataron como hipótesis.

**Método.** Pesos iguales. Un 10 exige evidencia suficiente para implementar la dimensión sin decisiones críticas abiertas. Un 5 indica cobertura parcial con ambigüedades sustantivas. Las notas son juicio técnico, no porcentajes de conformidad. Se contaron tablas y columnas por nombre cualificado, operaciones por método y ruta literal, pantallas por rutas en la primera celda de las tablas y criterios por líneas numeradas que empiezan con «Dado». Véase el [índice de rescate](rescate-sigma.md).

Los artículos se citan según `RPA_2022_CU-O-11-249.pdf`, `RCO_2006_CU-E-03-168.pdf` e `ICO_2006_CU-O-04-182.pdf`. Las dos transcripciones `page-002.txt` se distinguen por el directorio de cada resolución en `docs/normativa/transcripts/`. Los nombres SQL remiten a `canonical/migrations/`.

**Límites.** Las huellas de los cinco PDF coinciden con los objetos de Git LFS del corte. La revisión normativa es selectiva. La vigencia oficial independiente es **no verificable** (`docs/normativa/rule-catalog.yaml`, REG-RPA-ART-071, `official_authenticity_confirmed: false`). Tampoco se verificó el comportamiento de un servidor ni se ejecutaron migraciones contra PostgreSQL. Se excluyeron del puntaje el endurecimiento futuro de RLS, pgTAP, CI/CD, orquestación y pruebas de extremo a extremo.

## 2. Comparación

Dimensión | Nota A | Nota B | Ganador | Evidencia clave
---|---:|---:|---|---
Completitud funcional y de datos | 9 | 7 | A | `sigma-epicas.md` HU-ASC-18.1–5 y `sigma-ux-api.md` §§2.2–2.4 frente a `canonical/stories.yaml` HU-ASC-18 y `canonical/ux-routes.yaml` /ascensos. B mejora `notificacion` en `canonical/schema.dbml`.
Consistencia interna | 6 | 7 | B | `sigma-ux-api.md` §8 declara 181 permisos y 128 iniciales. `sigma-roles-y-permisos.md` líneas 8 y 13 y `canonical/rbac.yaml` permissions coinciden en 188 y 135. B aún deja ambigua ASC-T10.
Precisión para implementar | 8 | 6 | A | `sigma-ux-api.md` §§3.1 y 7.7 define rotación y parámetros. `canonical/openapi.yaml` postAuthRefresh y ParametroInstitucionalPatchRequest pierden condiciones.
Fidelidad normativa y aislamiento | 7 | 6 | A | `sigma-epicas.md` HU-ASC-19.3 y HU-OPO-16B.3 frente a `canonical/fsm.yaml` ASC-T22 y ASC-T37. B aísla `sigma_fase2` en `0010_phase2_isolation.sql`.
Trazabilidad y verificabilidad | 5 | 8 | B | `sigma-epicas.md` HU-TR-04.1 cita RCO e ICO. B permite seguir `canonical/rule-matrix.yaml` REG-RPA-ART-070 hasta ASC-T20 y HU-ASC-18, y comprobar huellas en `canonical/traceability.yaml` TRC-004.
**Media** | **7,0** | **6,8** | **A** | La ventaja depende de entregar una sola especificación al equipo. El riesgo de negar un ascenso impide autorizar producción por promedio.

En A, `sigma-ux-api.md` §§6.1–6.3 anuncia 40, 18 y 28 aristas mientras §8 indica 31, 16 y 22. Por eso no se infieren ocho pérdidas de restar las 78 transiciones de B a 86. Se comparan efectos concretos.

## 3. Pérdidas de B

### Críticas

- **Cierre y vigencia.** `sigma-epicas.md` HU-ASC-18.5 condiciona el cierre a intervención humana, admite prórroga documentada y marca la decisión pendiente. HU-ASC-19.2–3 exige actualizar la categoría con vigencia desde el acta. `canonical/fsm.yaml` ASC-T36 solo explicita el vencimiento como precondición de datos y ASC-T22 solo cambia el estado en `atomic_effects`. `0007_comments.sql` conserva la fecha en el comentario de `veredicto.fecha_acta`. Falta el efecto sobre `historial_categoria`.
- **Ingreso.** `sigma-epicas.md` HU-OPO-17.2–3 exige migrar a ordinario, crear el tramo INGRESO, preservar ambas fechas y evitar huérfanos en concursos con varias plazas. `canonical/fsm.yaml` INSC-T17 solo registra `set_estado=INGRESO_SANCIONADO` y emite el evento. El consumidor que materializaría los otros efectos es **no verificable**.
- **Autoridad de los agentes.** `sigma-ux-api.md` §5 BA-04 excluye ocho tablas. `canonical/rbac.yaml` agents.ORQUESTADOR no recoge la lista. `0008_roles_and_schemas.sql` líneas 124–128 concede INSERT y UPDATE sobre sigma_core a sigma_agent y revoca veredicto y acto_administrativo. Quedan permisos de tabla sobre decision_instancia, voto_jurado, impugnacion_veredicto y sancion_disciplinaria. Escritura efectiva por fila **no verificable**.
- **Sesión y administración.** `sigma-ux-api.md` §3.1 exige cookie, mismo origen, rotación y revocación de familia por reutilización. `canonical/openapi.yaml` postAuthRefresh declara `security: []` y AuthEmptyRequest. SetCookieRefresh solo describe la salida. `sigma-epicas.md` HU-TR-01.2 detalla dos administradores, emergencia y separación frente a los otros 32 roles. `canonical/stories.yaml` HU-TR-01 y `canonical/rbac.yaml` ROLE_ADMIN_SISTEMA no expresan esas condiciones.

### Moderadas

- **Aceptación.** `sigma-epicas.md` contiene 54 historias con 182 criterios. `canonical/stories.yaml` conserva los 54 identificadores y añade HU-TR-10, HU-TR-11 y HU-OPO-20E. Ninguna de las 57 entradas trae criterios propios. HU-ASC-12 pierde el versionado, los dos actores y los dos relojes de sus criterios 2–3.
- **Interfaz.** `sigma-ux-api.md` §§2.1–2.4 especifica 42 rutas iniciales, 9 diferidas y accesos por rol. `canonical/ux-routes.yaml` contiene 14 agrupaciones de Sprint 0 que enlazan las 57 historias y las 253 operaciones iniciales. /jurados agrupa lo que A separa en `/app/jurados/ascenso/:juradoId` y `/app/jurados/oposicion/:juradoId`, con error cruzado 403 REGIMEN_JURADO_INCOMPATIBLE. B sí distingue las operaciones en `canonical/openapi.yaml`, por ejemplo getJuradosAscensoJuradoid.
- **Operaciones.** De 313 en `sigma-ux-api.md` §§3–5 y 309 en `canonical/openapi.yaml`, 300 coinciden. Faltan los 9 POST internos, entre ellos `/internal/v1/plazos/calculos`, y 4 GET de admin-rsi para listas y detalles de solicitudes y puntos-cuenta. Uno de los nueve agentes está diferido (`canonical/rbac.yaml`, CALCULADOR_DE_BAREMO). Recuperar su contrato sin habilitarlo.
- **Datos de respuesta.** `sigma-ux-api.md` línea 257 requiere el expediente con solicitud_ascenso, trabajo_merito y plazo_tramite. En `canonical/openapi.yaml` getAscensosTramiteId conserva ETag pero solo tipa id, estado, resumen y actualizadoEn. 95 operaciones referencian directamente RecursoDetalleResponse en una respuesta JSON y 93 TramiteOperationResponse. El recuento no implica que todas precisen detalle.
- **Configuración.** De P-01 a P-13 en `sigma-ux-api.md` §7.7 solo P-01 coincide literalmente con las cuatro claves de `canonical/openapi.yaml` ParametroInstitucionalPatchRequest.clave. Faltan, por ejemplo, P-02 umbralUcInstructorOposicion y P-09 aplicarComplementosTutorIcoN12. El esquema exige clave y acto pero admite omitir el valor. A permite configuración aplicativa auditada en §3.11, sin exigir tabla única.

### Menores

- **Descripción de operación.** `canonical/openapi.yaml` getAscensosTramiteId.summary repite el verbo y la ruta. `sigma-ux-api.md` §3.5 indica qué expediente devuelve. Conservar esa intención permitiría distinguir una consulta completa de un resumen.

## 4. Mejoras comprobadas de B

- **Modelo.** `sigma-datamodel.dbml` y `canonical/schema.dbml` contienen 104 tablas y 101 enumeraciones cada uno. La comparación por nombre no detectó columnas desaparecidas y sí 15 añadidas. Los Ref pasan de 219 a 220. `0012_completeness_schema_and_seeds.sql` crea `notificacion.id_falta_disciplinaria` con fk_notificacion_falta_disciplinaria y `contrato_academico.monto_remuneracion`. La igualdad de nombres no acredita equivalencia de restricciones.
- **Reglas ejecutables.** La nota de `sigma-datamodel.dbml` voto_jurado describe la mayoría. `0014_triggers_pg15_constraints_and_seeds.sql` fn_check_veredicto_mayoria_votos comprueba tres votos de principales del jurado correcto y mayoría coherente. También incluye uq_historial_categoria_vigente y ex_historial_categoria_rango.
- **Ampliación funcional.** Entre las nueve operaciones nuevas de `canonical/openapi.yaml` están postSituacionesAdministrativasPermisosLaborExterna y GET /api/v1/auxiliares/dedicacion. `0012_completeness_schema_and_seeds.sql` añade permiso_licencia.horas_semanales_externas y `0013_hard_parameters_corrections.sql` distingue el tope local del agregado de horas que exige validación adicional.
- **Aislamiento.** A ya bloquea la navegación en `sigma-ux-api.md` §2.3 mediante SIGMA_MODULE_RSI_MDC_ENABLED. B lo complementa en almacenamiento con revocaciones sobre sigma_fase2 en `0010_phase2_isolation.sql` y clasifica 53 permisos diferidos en `canonical/rbac.yaml`, entre ellos rsi:asignar_solicitud. `docs/normativa/rule-catalog.yaml` agrupa 202 unidades RPA, 27 RCO y 47 ICO. Conformidad integral con `RSI_2006_CU-O-04-196.pdf` y `MDC_2026_DRAFT-v0.0.1.pdf` **no verificable**.
- **Decisiones.** `docs/normativa/institutional-decisions.yaml` registra 22 decisiones. DEC-02 separa los umbrales del ingreso como Instructor y DEC-10 identifica el conflicto de los artículos 18.c y 71 que A anota en `sigma-epicas.md` HU-ASC-19.1. Una decisión pendiente no equivale a autorización.

## 5. Contradicciones y errores propios de B

1. **Vencimiento y denegación.** [RPA, página 22](normativa/pdfs/RPA_2022_CU-O-11-249.pdf#page=22), artículos 70 y 71, fija quince días continuos para depositar y treinta hábiles para elevar. Ninguno dispone la denegación por demora. `canonical/fsm.yaml` ASC-T36 y ASC-T37 admiten NEGADA desde APROBADA_POR_JURADO y DEPOSITADA_PUBLICACIONES. Ambas requieren reglamento:resolver_no_previsto. Sus referencias a DEC-11 y DEC-10 y el bloqueo en `canonical/rule-matrix.yaml` REG-RPA-ART-070/071 impiden afirmar ejecución automática. A también propone el primer cierre en `sigma-ux-api.md` línea 281. No adoptarlo sin resolución.
2. **Ambigüedad de actores.** En 24 de 78 transiciones de `canonical/fsm.yaml` ningún rol de `canonical/rbac.yaml` reúne simultáneamente todos los permisos. ASC-T10 combina ascenso:cargar_mejoras del ROLE_PROFESOR_ORDINARIO y ascenso:reconvocar_defensa del ROLE_PRESIDENTE_JURADO. A separa las operaciones en `sigma-ux-api.md` líneas 273 y 365. La imposibilidad de ejecución es **no verificable** sin definir la semántica de la lista.
3. **Rechazo sin veredicto.** `canonical/fsm.yaml` INSC-T08 usa TRABAJO_RECHAZADO por vencer mejoras. INSC-T11B usa el mismo estado tras rechazo impugnable. Solo el segundo emite alerta disciplinaria en esas dos transiciones. `RPA_2022_CU-O-11-249.pdf` art. 43 y `RCO_2006_CU-E-03-168.pdf` art. 24 (`rule-catalog.yaml` REG-RPA-ART-043 y REG-RCO-ART-024) exigen reprobación del jurado para esa falta. Inferirla del estado sería incorrecto.
4. **Jurado insuficientemente validado.** RPA arts. 57–58, RCO art. 19 e ICO norma 19 (`rule-catalog.yaml` REG-RPA-ART-057/058, REG-RCO-ART-019 y REG-ICO-NOR-019) exigen categoría suficiente y composición diferenciada. En `0014_triggers_pg15_constraints_and_seeds.sql`, fn_validate_composicion_jurado impide orígenes cruzados y dos presidentes activos. fn_check_veredicto_mayoria_votos solo exige al menos uno de terna o tutor en la votación. Esos controles no prueban la proporción exacta ni la categoría en la designación.
5. **Ingreso como Agregado.** [RPA art. 33.c](normativa/pdfs/RPA_2022_CU-O-11-249.pdf#page=13) distingue categoría III con seis años y cuatro en UNEG o seis en II en UNEG. [RCO art. 6](normativa/transcripts/RCO_2006_CU-E-03-168/page-002.txt) y [ICO norma 6](normativa/transcripts/ICO_2006_CU-O-04-182/page-002.txt) describen seis años con distinto universo institucional. A registra la discrepancia en `sigma-epicas.md` HU-OPO-16B.3. En `canonical/rule-matrix.yaml` REG-RCO-ART-006 y REG-ICO-NOR-006 quedan IMPLEMENTED sin decisión. REG-RPA-ART-033 remite a DEC-02 y DEC-22, sobre créditos y equivalencias. La prevalencia es **no verificable**.
6. **Cobertura declarada.** De 139 filas IMPLEMENTED en `canonical/rule-matrix.yaml`, 139 tienen columns vacío y 104 carecen de transición. No toda regla requiere ambos. REG-RPA-ART-012 exige 34 horas a tiempo completo, pero `0002_tables_part1.sql` ck_dedicacion_horas admite 1 a 40. Los siete enlaces de `canonical/traceability.yaml`, como TRC-001 entre catálogo y modelo, no demuestran esa restricción.
7. **Transiciones sin catálogo activo.** En `0014_triggers_pg15_constraints_and_seeds.sql` fn_validate_transicion_solicitud_ascenso solo rechaza cambios si v_catalogo_activo es verdadero. No se localizó INSERT ni COPY de transicion_estado_permitida en las catorce migraciones. El contenido de una instalación real es **no verificable**.
8. **Referencias equivocadas.** `canonical/stories.yaml` declara como fuente `sigma-epicas.md`. HU-TR-10 apunta a las líneas 12 y 15 del glosario. HU-OPO-20E apunta a las líneas 192 y 193 de tutoría. No acreditan labor externa ni carteles disciplinarios.

## 6. Acciones priorizadas

1. Revisar los avisos que sustituyen ASC-T36 y ASC-T37. Mantener DEC-10 y DEC-11 pendientes. Impedir que INSC-T08 produzca los efectos de un veredicto y revisar ASC-T34/35.
2. Aplicar BA-04 a sigma_agent y restablecer HU-TR-01.2 y postAuthRefresh. Probar acceso denegado, autoasignación y reutilización de sesión.
3. Registrar la discrepancia de HU-OPO-16B.3 y bloquear la asignación automática de Agregado hasta obtener decisión institucional.
4. Completar ASC-T22 e INSC-T17 con historial, fechas y cierre de plazas de HU-ASC-19 y HU-OPO-17. Separar la decisión pendiente sobre refrendo de la fecha efectiva.
5. Validar al designar el jurado HU-ASC-09 y HU-OPO-09, incluida categoría. Confirmar los suplentes provisionales. Probar terna duplicada, tutor ausente y categoría insuficiente.
6. Separar evidencia previa y permiso ejecutor en las 24 transiciones del índice. Cargar y validar el catálogo antes de admitir cambios de estado.
7. Recuperar los 182 criterios del índice tras revisión normativa, redactar los de las tres historias nuevas y corregir sus source_refs.
8. Restituir la matriz de pantallas de §§2.2–2.4 y las 13 operaciones ausentes, manteniendo contratos internos y Fase 2 aislados. Tipar primero getAscensosTramiteId y P-01 a P-13.
9. Distinguir requisito descrito, control que lo impone y prueba positiva y negativa. Empezar por REG-RPA-ART-012 y REG-RPA-ART-057.

**Parche posterior al corte.** En la rama `fix/auditoria-sigma`, `canonical/fsm.yaml` sustituye ASC-T36/37 por expiry_alerts y conserva ASC-T20/21. Avisar al Vicerrectorado Académico y al Consejo Universitario para ambos vencimientos es una propuesta operativa. El artículo 71 no impone esos avisos. Se modificó la especificación y su validador estático, sin implementar notificaciones ni modificar la base. TRC-004 queda UNREVIEWED hasta revisión independiente.
