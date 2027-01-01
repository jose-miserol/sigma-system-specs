# SIGMA · Resultado de la reparación de la especificación

> Informe histórico. Véase la [comparación vigente](generated/informe-normalizacion.md).

## 1. Veredicto

**GANA VERSIÓN B** para construir el sistema. Esta conclusión se refiere a la copia reparada en `fix/auditoria-sigma`. El [diagnóstico inicial](auditoria-sigma.md) evaluó las catorce migraciones y contratos de `main@bfddafc` antes de los rescates. A sigue siendo la [línea base congelada](normativa/baseline/REGULARIZATION.md). B conserva la evidencia de A y permite probar condiciones que antes dependían de interpretar la prosa.

**La puesta en producción sigue pendiente.** El alcance es la especificación y las migraciones en una base vacía. Un contrato de pantalla o de operación no acredita la ejecución de una interfaz o un servidor. La vigencia oficial independiente de los documentos es **no verificable** en este corpus, tal como advierte `docs/normativa/rule-catalog.yaml` en REG-RPA-ART-071. No se ha supuesto ratificación institucional.

## 2. Comparación después de los cambios

Se mantienen las notas de A, la escala y los pesos iguales de la auditoría inicial. Cada nota expresa juicio técnico sobre la evidencia, sin premiar volumen ni formato. Quedan fuera las fases posteriores de endurecimiento, orquestación y pruebas de extremo a extremo.

Dimensión | Nota A | Nota B | Ganador | Evidencia clave
---|---:|---:|---|---
Completitud funcional y de datos | 9 | 9 | Empate | `sigma-epicas.md` HU-ASC-18 y `sigma-ux-api.md` §§2.2–2.4 quedan recuperados en `canonical/stories.yaml` y `canonical/ux-routes.yaml` en acceptance_criteria y screens. La igualdad de inventarios no acredita equivalencia semántica completa.
Consistencia interna | 6 | 8 | B | Para HU-ASC-12, `canonical/fsm.yaml` ASC-T10 separa ascenso:cargar_mejoras del permiso ejecutor ascenso:reconvocar_defensa. La prueba test_single_executor_and_prior_evidence cruza las tres máquinas con `canonical/rbac.yaml` grants.
Precisión para implementar | 8 | 8 | Empate | `sigma-ux-api.md` §§3.1 y 7.7 se reflejan en `canonical/openapi.yaml` postAuthRefresh y ParametroInstitucionalPatchRequest. ASC-T22 e INSC-T17 especifican efectos que todavía necesitan consumidores transaccionales.
Fidelidad normativa y aislamiento | 7 | 8 | B | `sigma-epicas.md` HU-ASC-18.5 y HU-OPO-16B.3 conservan propuestas y discrepancias. `canonical/fsm.yaml` expiry_alerts y DEC-23 evitan inferir una negativa por plazo o la prevalencia de RPA 33.c. `canonical/ux-routes.yaml` screen_policy.fase2 mantiene la fase diferida desactivada.
Trazabilidad y verificabilidad | 5 | 8 | B | Frente a las citas en `sigma-epicas.md` HU-TR-04.1, `canonical/rule-matrix.yaml` REG-RPA-ART-012 identifica el control y su alcance. Los enlaces TRC-001 a TRC-007 en `canonical/traceability.yaml` aún esperan revisión.
**Media** | **7,0** | **8,2** | **B** | La nota anterior de B era 6,8. El promedio no autoriza actuaciones académicas.

## 3. Pérdidas de B y tratamiento aplicado

Los nombres SQL remiten a `canonical/migrations/`. Los cuatro archivos `sigma-*` de A están en `docs/normativa/baseline/`. El [índice de rescate](rescate-sigma.md) documenta las carencias del corte inicial.

### Críticas

- **Plazos y efectos.** En `canonical/fsm.yaml` se retiraron ASC-T36, ASC-T37 e INSC-T08 como resoluciones por vencimiento. Los avisos de ascenso y de defensa quedan separados de los veredictos. ASC-T34/35 exigen confirmación humana y ratificación de DEC-11. Escalar avisos a las autoridades es una propuesta operativa de HU-ASC-18.5, sin atribuirla al art. 71 del [RPA](normativa/pdfs/RPA_2022_CU-O-11-249.pdf). ASC-T22 documenta la vigencia desde veredicto.fecha_acta de HU-ASC-19. INSC-T17 y CONV-T12 recuperan historial de ingreso y control de plazas de HU-OPO-17. DEC-08 conserva la discrepancia entre fechas.
- **Autoridad.** `sigma-ux-api.md` BA-04 y `sigma-roles-y-permisos.md` línea 941 se corresponden con `canonical/rbac.yaml` separation_of_duties y `0015_limites_de_autoridad.sql`. Se restringieron escrituras de sigma_agent y se exige separación de administradores en los nueve roles críticos. HU-TR-01.2 sigue requiriendo identidades y acta reales. La protección de postAuthRefresh exige origen, cookie, rotación y revocación de familia ante reutilización. El nombre de cookie refresh es una elección técnica.

### Moderadas

- **Historias.** `canonical/stories.yaml` reúne 57 historias y 188 criterios. Los 182 enunciados numerados «Dado» de las 54 historias de `sigma-epicas.md` se verifican por línea y texto. Seis se preservan en baseline_text junto a la formulación corregida, en las líneas 545, 630, 654, 955, 1060 y 1076. Hay 29 criterios con review_required. HU-TR-10, HU-TR-11 y HU-OPO-20E incorporan dos criterios cada una.
- **Acceso y contratos.** `canonical/ux-routes.yaml` screens recoge 42 rutas iniciales y 9 diferidas de `sigma-ux-api.md` §§2.2–2.3. access_by_role vincula los 33 roles. `canonical/openapi.yaml` recupera nueve POST internos y cuatro GET de /api/v1/admin-rsi/. Cada operación interna exige agentCertificate y serviceJwt. Las operaciones diferidas conservan su fase. En getAscensosTramiteId se identifica el recurso. Los parámetros P-01 a P-13 tienen alternativas tipadas.

### Menores

- **Procedencia.** En `canonical/stories.yaml`, HU-TR-10, HU-TR-11 y HU-OPO-20E dejan de depender de líneas ajenas a la materia. `canonical/openapi.yaml` identifica procedencia con x-source-line y, cuando procede, x-source-file. Una tabla fuente acredita el origen de los datos, sin convertir el diseño del endpoint en mandato legal.

## 4. Mejoras comprobables

- **Datos conservados.** La prueba test_dbml_preserves_baseline_structure compara `sigma-datamodel.dbml` y `canonical/schema.dbml`. Los 104 nombres de tabla, 1.084 columnas con sus tipos normalizados, claves primarias, 219 relaciones y 488 valores de 101 enumeraciones de A permanecen en B. B tiene 1.099 columnas y 220 relaciones. Una de las adiciones es notificacion.id_falta_disciplinaria con fk_notificacion_falta_disciplinaria. La comparación no demuestra equivalencia de todas las restricciones ni de todas las notas.
- **Cobertura de operaciones.** test_baseline_api_and_separation y test_operation_provenance_and_results en [test_continuidad.py](../verification/validators/test_continuidad.py) comprueban la inclusión de los 313 pares método y ruta de A, los identificadores únicos de las 322 operaciones de B y la línea de procedencia. 261 corresponden a sprint0 y 61 a fase2. Los parámetros, la autorización de cada invocación y las respuestas todavía necesitan validación en un servidor.
- **Estados y jurados.** `0017_catalogo_transiciones.sql` proyecta 75 transiciones de `canonical/fsm.yaml`, 38 activas y 37 desactivadas. fn_exigir_arista impide saltos ausentes o desactivados. En 24 transiciones se distingue evidencia previa y autoridad ejecutora. `0016_designacion_y_ubicacion.sql` fn_validar_designacion controla la categoría y composición al entrar en JURADO_DESIGNADO según el régimen. Véanse REG-RPA-ART-057/058, REG-RCO-ART-019 y REG-ICO-NOR-019 en `docs/normativa/rule-catalog.yaml`.
- **Dedicación.** `0018_horas_dedicacion.sql` y `canonical/schema.dbml` ck_horas_por_dedicacion vinculan DE, TC, MT y TCV con 38, 34, 17 y entre 1 y 7 horas respectivamente. DE excluye actividad externa. El alcance probado se detalla por artículo en [la matriz](generated/rule-coverage-matrix.md), REG-RPA-ART-011 a REG-RPA-ART-014. DEC-22 permanece pendiente.

## 5. Contradicciones resueltas y límites pendientes

1. **Ingreso como Agregado.** [RPA art. 33.c](normativa/pdfs/RPA_2022_CU-O-11-249.pdf#page=13), [RCO art. 6](normativa/transcripts/RCO_2006_CU-E-03-168/page-002.txt) e [ICO norma 6](normativa/transcripts/ICO_2006_CU-O-04-182/page-002.txt) difieren en las condiciones aplicables. En `docs/normativa/institutional-decisions.yaml` DEC-23 conserva la discrepancia. `canonical/fsm.yaml` INSC-T15/16, `canonical/openapi.yaml` UbicacionEscalafonRequest y la migración 0016 impiden asignar automáticamente Agregado. La precedencia normativa es **no verificable**.
2. **Alcance de las pruebas.** De 276 filas en `canonical/rule-matrix.yaml`, 137 son MODELADA, 49 BLOCKED_BY_DECISION, 25 parciales, 50 fuera del alcance inicial, 11 declarativas y 4 externas. Solo diez tienen evidence.scope, siete con nivel PROBADA y tres IMPUESTA. Una prueba de categoría en REG-RPA-ART-057 cubre ese control concreto. La conformidad de todo el artículo es **no verificable**.
3. **Ejecución.** `canonical/openapi.yaml` postAuthRefresh define la reutilización de sesión y `canonical/fsm.yaml` ASC-T22 e INSC-T17 definen efectos. Permanecen sin verificar el servidor, la identidad individual de los agentes, las escrituras de historial y la interfaz completa. Las respuestas que comparten envoltorios y campos opcionales todavía admiten variaciones. Un par de estados activo no sustituye permisos, evidencia ni demás precondiciones.

## 6. Acciones restantes en orden de prioridad

1. Obtener revisión independiente de TRC-001 a TRC-007 y repetir la validación estricta. No registrar aprobaciones sin evidencia.
2. Tramitar las 14 decisiones de clase 3 y las 8 de clase 2 del [expediente de consulta](certification/uneg-consultation-dossier.md). Priorizar DEC-23, DEC-08, DEC-10, DEC-11 y DEC-17. Conservar las restricciones hasta que se documenten las respuestas de la UNEG.
3. Contrastar los 29 criterios review_required de `canonical/stories.yaml` con las respuestas y actualizar únicamente los efectos y rutas autorizados. Verificar el acta y administradores de HU-TR-01.2 antes de la activación.
4. Probar en la aplicación la revocación de familia de postAuthRefresh, BA-04 por identidad, los efectos atómicos de ASC-T22 e INSC-T17 y la ausencia de huérfanos de CONV-T12, incluidos reintentos y fallos parciales.
5. Ampliar evidence.scope por control con casos positivos y negativos. Empezar por las proporciones y suplencias de REG-RPA-ART-058, REG-RCO-ART-019 y REG-ICO-NOR-019. Revisar la compatibilidad de datos preexistentes con ck_horas_por_dedicacion antes de migrar instalaciones existentes.

## Registro de verificación

Comprobación | Resultado local
---|---
`make spec-check` y `make verify` | Cinco cambios OpenSpec, compilación, verificación de tipos y dos pruebas Bun correctos.
`python -m pytest -q --tb=short` | 406 pruebas aprobadas. Incluye los controles de regresión de `verification/validators/test_continuidad.py`.
PostgreSQL 15.20 | Se aplicaron en orden las 18 migraciones sobre una base de prueba vacía y se ejecutó [continuidad.sql](../verification/continuidad.sql). Las pruebas usan datos sintéticos y revierten las operaciones. Se aislaron funciones de designación y ubicación según [arquitectura](architecture.md).
`bunx --no-install redocly lint canonical/openapi.yaml --format summary` | Contrato válido.
`verification.validators` | check_rule_matrix, check_referential_integrity, check_uneg_dossier y check_citations correctos. Las huellas de los cinco PDF y los cinco archivos registrados en la línea base coinciden con sus respectivos SHA256SUMS.txt.
`python -m verification.validators.check_citations --require-coverage` | **Pendiente**. Se detiene en TRC-001. Los siete enlaces están UNREVIEWED, sin excepciones.
`git diff --check` | Sin errores en los cambios rastreados.

La copia ZIP reúne los contratos, las fuentes locales, las vistas y una selección de pruebas para revisión. La suite completa se ejecutó en el árbol de trabajo del proyecto. El archivo SHA256SUMS.txt de la raíz del ZIP permite verificar cada entrada extraída.
