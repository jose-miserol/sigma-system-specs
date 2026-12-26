# Spec Delta: Línea base normativa y corpus verificable

## Purpose

Establece cómo `sigma-system-specs` congela los reglamentos PDF y especificaciones de partida en `docs/normativa/`, nombra cada entidad con identificadores uniformes en inglés sin colisiones, gobierna el corpus normativo en 5 capas mediante un manifiesto extensible `documents[]` (línea base de 276 unidades en Sprint 0) y separa Sprint 0 de exclusiones y leyes externas.

## ADDED Requirements

### Requirement: Taxonomía única de identificadores en inglés y separación entre certificación técnica y acto jurídico
Todos los artefactos de `sigma-system-specs` MUST usar identificadores técnicos en inglés sin colisiones para certificaciones, etapas, pruebas, decisiones, capas de reproducibilidad y registros operativos, dejando claro que el equipo técnico nunca emite dictámenes jurídicos ni firmas institucionales de la UNEG.

#### Scenario: Uso de identificadores canónicos en inglés en cualquier artefacto del proyecto
- **GIVEN** un documento normativo, archivo técnico o reporte de prueba dentro de `sigma-system-specs`
- **WHEN** `[AUTOMATIZADO: CI]` valida una certificación, etapa, prueba, decisión, capa de reproducibilidad o entidad operativa registrada por un autor o validador
- **THEN** usa `CERT-SPEC`, `CERT-BUILD` y `CERT-RELEASE` para los actos de certificación
- **AND** usa `QA-STAGE-1` a `QA-STAGE-3` para etapas del pipeline y `TEST-CONTRACT-STATIC`, `TEST-CONTRACT-MOCK`, `TEST-INTEGRATION` y `TEST-SYSTEM` para niveles de prueba
- **AND** clasifica decisiones con `CLASS_1_OPERATIONAL_NEUTRAL`, `CLASS_2_PROVISIONAL_APPROVAL` y `CLASS_3_FLOW_BLOCKING`
- **AND** nombra capas de reproducibilidad como `REPRO-ENV`, `REPRO-DATA` y `REPRO-MODEL`, y registros operativos con `REG-*`, `DEC-*`, `FND-*`, `TMP-*`, `BLK-*`, `TRC-*`, `RSK-*`, `INV-*` y `GLD-*`

#### Scenario: Límites explícitos sobre cifras heredadas y validez probatoria
- **GIVEN** una cifra o parámetro tomado de archivos heredados o PDFs que todavía no se recalculó físicamente en Fase 1
- **WHEN** `[MANUAL: AN/LT/QA]` registra la cifra en tablas de inventario, especificaciones o reportes de `sigma-system-specs`
- **THEN** conserva la marca `PENDING_SOURCE_VERIFICATION` o `PENDING_PHASE_1_CALCULATION` hasta cerrarse con evidencia verificable y dueño registrado en `design.md`
- **AND** ninguna validación estática ni salida de agente IA se presenta como prueba de comportamiento en ejecución ni como resolución legal de la UNEG

### Requirement: Congelamiento de línea base en baseline/v0 e integridad criptográfica
Antes de modificar cualquier especificación de SIGMA, el equipo MUST congelar los `5` documentos PDF fuente del corpus UNEG (`4` reglamentos oficiales y el borrador no ratificado `MDC_2026_DRAFT-v0.0.1.pdf`) en `docs/normativa/pdfs/` y las especificaciones de entrada en `docs/normativa/baseline/` sobre la rama protegida `baseline/v0` con manifiestos `SHA256SUMS.txt`.

#### Scenario: Sellado de PDFs fuente del corpus UNEG e insumos originales en docs/normativa
- **GIVEN** las especificaciones heredadas (`sigma-datamodel.md` `0.5-remediado-D09`, `sigma-roles-y-permisos.md` `T11`, `sigma-epicas.md` `B3_v4`, `sigma-ux-api.md`) y los `5` documentos PDF fuente del corpus UNEG nombrados como `<DOC_ID>_<YYYY>_<ACT_ID_NORM>.pdf` (`4` reglamentos oficiales: `RPA_2022_CU-O-11-249.pdf`, `RCO_2006_CU-E-03-168.pdf`, `ICO_2006_CU-O-04-182.pdf` y `RSI_2006_CU-O-04-196.pdf`, más el borrador no ratificado `MDC_2026_DRAFT-v0.0.1.pdf`)
- **WHEN** `[MANUAL: QA/LT]` congela los PDFs en `docs/normativa/pdfs/` (vía Git LFS) y las copias originales en `docs/normativa/baseline/` durante la Fase 1
- **THEN** genera `docs/normativa/SHA256SUMS.txt` y `docs/normativa/baseline/SHA256SUMS.txt` sobre los bytes íntegros de los archivos sin editarlos (nunca sobre punteros LFS)
- **AND** registra la regularización de la discrepancia entre `sigma-datamodel.dbml` y `sigma-datamodel.md`, la ausencia de `./sigma-diagramas/` y el estado borrador sin resolución (`DRAFT_UNRATIFIED`, diferido a Fase 2) de `MDC_2026_DRAFT-v0.0.1.pdf`

#### Scenario: Rechazo cuando cambia un archivo ya congelado
- **GIVEN** la rama `baseline/v0` sellada con `docs/normativa/SHA256SUMS.txt` y `docs/normativa/baseline/SHA256SUMS.txt`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `sha256sum -c` y detecta que un PDF oficial o un insumo congelado cambió de hash `SHA-256`
- **THEN** la comprobación de integridad falla y bloquea el avance a Fase 2 o la emisión de cualquier acta de certificación

### Requirement: Manifiesto extensible de documentos, conteo físico inicial de 276 unidades y cotejo visual OCR
El catálogo `docs/normativa/rule-catalog.yaml` MUST declarar un manifiesto `documents[]` extensible que gobierne el denominador normativo de forma dinámica (iniciando con `276` unidades primarias y `15` páginas escaneadas en Sprint 0), verificando cada unidad contra imágenes PNG sin saltos numéricos y con doble lectura visual OCR.

#### Scenario: Cierre determinista del denominador desde el manifiesto documents[] en Sprint 0
- **GIVEN** la sección `documents[]` de `docs/normativa/rule-catalog.yaml` separando `doc_id` (serie lógica), `doc_version_id` (`<DOC_ID>_<YYYY>_<ACT_ID_NORM>`, más sufijo opcional `_rev<N>` solo para re-escaneos sin cambio jurídico), `resolution_ref` (acto oficial literal sin normalización destructiva, o `null` en borrador), `issuing_body`, `enactment_date` (`YYYY-MM-DD` o `null`), `version_status` (`ENACTED`, `DRAFT_UNRATIFIED`, `SUPERSEDED` o `REPEALED`), `supersedes_doc_version_id`, `title`, `pdf_path`, `sha256`, `scope_phase`, `expected_primary_units`, `scanned_pages` y `active`, inicializada en Sprint 0 con `RPA_2022_CU-O-11-249` (`202`: `1` bloque de considerandos y resoluciones modificatorias + `201` artículos, incluidos transitorios `197–201`), `RCO_2006_CU-E-03-168` (`27`: `1` bloque encabezado/Resuelve + `26` artículos) e `ICO_2006_CU-O-04-182` (`47`: `3` secciones preliminares I–III + `26` normas en IV + `18` pasos en V), más `RSI_2006_CU-O-04-196` y `MDC_2026_DRAFT-v0.0.1` (`DRAFT_UNRATIFIED`) en `PHASE_2`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `verification/validators/check_referential_integrity.py` contra `docs/normativa/images/<doc_version_id>/`
- **THEN** calcula dinámicamente el denominador esperado como la suma de `expected_primary_units` de los documentos activos de la fase vigente (`276` = `271` disposiciones + `5` bloques preliminares en Sprint 0) sin fijar el número `276` en código
- **AND** comprueba `0` huecos numéricos por versión, `0` colisiones de `doc_version_id` y valida que cada entrada `REG-<DOC>-*` referencie explícitamente un `doc_version_id` declarado cuyo `doc_id` coincida con `<DOC>`
- **AND** mantiene parágrafos, numerales y literales anidados dentro de su unidad padre sin alterar `expected_primary_units`, anotando vigencias parciales en `amendments_and_diff` y `scope_impact`

#### Scenario: Incorporación extensible de una nueva normativa o resolución UNEG sin modificar validadores
- **GIVEN** un nuevo reglamento oficial de la UNEG, una reforma del mismo año (con distinto `resolution_ref` y cadena `supersedes_doc_version_id`) o la ratificación de un borrador como `MDC` al activar Fase 2
- **WHEN** `[MANUAL: AN/CCB]` abre un PR que congela el nuevo PDF en `docs/normativa/pdfs/<doc_version_id>.pdf` con Git LFS y actualiza `docs/normativa/SHA256SUMS.txt` sin eliminar resoluciones previas (`RPA Art. 198`), añade su entrada en `documents[]` (con `doc_id`, `doc_version_id`, `resolution_ref` literal, `issuing_body`, `enactment_date`, `version_status`, `supersedes_doc_version_id`, `expected_primary_units`, `scanned_pages`, `sha256` y `official_provenance_evidence`), registra sus unidades `REG-<DOC>-*` enlazadas a `doc_version_id` y actualiza los vínculos `TRC-*`
- **THEN** `[AUTOMATIZADO: CI]` recalcula automáticamente el denominador total de unidades activas, valida los identificadores `REG-<DOC>-*`, la cadena acíclica `supersedes_doc_version_id` y el vínculo a `doc_version_id`, y dispara el análisis de impacto CCB (`SOURCE_CHANGED`) sin modificar código Python de los validadores ni los JSON Schemas `v1`
- **AND** exige cotejo visual OCR (`transcriber != visual_reviewer`) en `docs/normativa/images/<doc_version_id>/` y `docs/normativa/transcripts/<doc_version_id>/` si el nuevo documento declara `scanned_pages > 0`

#### Scenario: Doble lectura visual independiente sobre páginas escaneadas
- **GIVEN** las páginas escaneadas sin texto nativo declaradas en `documents[]` (`15` en la línea base de Sprint 0: `7` en `RCO_2006_CU-E-03-168` y `8` en `ICO_2006_CU-O-04-182`) procesadas con OCR (`CER <= 1 %` previo sobre `2` páginas patrón) y guardadas en `docs/normativa/transcripts/<doc_version_id>/`
- **WHEN** `[MANUAL: AN]` transcribe el texto y `[MANUAL: LT]` realiza el cotejo visual contra `docs/normativa/images/<doc_version_id>/`
- **THEN** una unidad pasa a `VISUALLY_VERIFIED` solo cuando `transcriber != visual_reviewer` y quedan `0` discrepancias abiertas
- **AND** toda exclusión de alcance es revisada por una persona distinta del transcriptor

#### Scenario: Fallo de validación por huecos numéricos, doc_id no declarado o autorrevisión OCR
- **GIVEN** un cambio en `docs/normativa/rule-catalog.yaml` que salta un número de artículo, introduce un prefijo `REG-<DOC>-*` ausente en `documents[]` o asigna el mismo identificador a `transcriber` y `visual_reviewer` en una regla `VISUALLY_VERIFIED`
- **WHEN** `[AUTOMATIZADO: CI]` ejecuta `verification/validators/check_referential_integrity.py`
- **THEN** el validador rechaza el cambio y bloquea el PR hasta restaurar el manifiesto, la numeración completa y la segregación de lectura

### Requirement: Exclusiones verificables de Sprint 0 y frontera normativa externa
Cada regla `REG-*` SHALL recibir exactamente una clasificación exhaustiva de alcance acoplada con su estado de vigencia, y toda ley externa citada pero ausente del paquete MUST quedar registrada en `docs/normativa/external-boundary.yaml` sin marcarse como verificada por fuente primaria.

#### Scenario: Separación clara de procesos excluidos, antigüedad histórica y Fase 2
- **GIVEN** las disposiciones de procesos excluidos de Sprint 0 (Concursos de Credenciales `RPA Arts. 16–25`, Becas `Arts. 100–113`, Año Sabático `Arts. 114–123`, Congresos/Viajes/Entrenamiento/Postdoctorados `Arts. 124–142` y Obvenciones `Art. 11 PU`), procesos parcialmente excluidos solo para historial de antigüedad sin workflows ni alertas (Permisos y Licencias `Arts. 143–154`, Comisiones de Servicio `Arts. 155–160` y Excedencias `Arts. 161–167`) y Fase 2 diferida (`m08`–`m09`, `RSI 2006` y `MDC v0.0.1`)
- **WHEN** `[MANUAL: AN]` clasifica cada unidad en `docs/normativa/rule-catalog.yaml`
- **THEN** asigna exactamente un valor entre `IN_SCOPE_S0`, `EXCLUDED_S0_SCOPE`, `PARTIALLY_EXCLUDED_SENIORITY_ONLY`, `PHASE_2_DEFERRED` y `REPEALED_BY_RESOLUTION`
- **AND** restringe la certificación de Fase 2 en Sprint 0 exclusivamente al perímetro de denegación por defecto sobre `sigma_fase2`, los stubs `/api/v1/admin-rsi/*` y los roles y permisos de Fase 2 en `canonical/rbac.yaml`

#### Scenario: Control bicondicional entre alcance derogado y vigencia derogada
- **GIVEN** una regla `REG-*` con `scope_classification = REPEALED_BY_RESOLUTION` pero `validity_analysis.validity_status != REPEALED` (o el caso inverso)
- **WHEN** `[AUTOMATIZADO: CI]` valida `docs/normativa/rule-catalog.yaml`
- **THEN** el validador rechaza el archivo por romper la equivalencia obligatoria entre ambos campos

#### Scenario: Registro de leyes nacionales ausentes en external-boundary.yaml
- **GIVEN** una regla que depende total o parcialmente de normativa externa ausente del paquete (Constitución, Ley de Universidades, Reglamento General UNEG, LOPA, Reglamento de Jubilaciones y Pensiones, LEFP, LOTTT o CCU)
- **WHEN** `[MANUAL: AN]` registra esa dependencia en `docs/normativa/external-boundary.yaml`
- **THEN** queda etiquetada como `UNAUDITED_EXTERNAL_SOURCE`
- **AND** el validador impide declarar verificada por fuente primaria la porción dependiente hasta incorporar su texto oficial vigente

### Requirement: Separación de procedencia normativa en 5 capas
Cada entrada `REG-*` en `docs/normativa/rule-catalog.yaml` MUST mantener separadas sus cinco capas (`source_origin`, `transcription`, `validity_analysis`, `interpretation_and_automation` y `approvals`) para distinguir hechos documentales de decisiones técnicas.

#### Scenario: Confirmación de autenticidad oficial en source_origin
- **GIVEN** una entrada `REG-*` donde se marca `source_origin.official_authenticity_confirmed = true`
- **WHEN** `[AUTOMATIZADO: CI]` valida `docs/normativa/rule-catalog.yaml`
- **THEN** exige un `sha256` de `64` dígitos hexadecimales junto con una `official_provenance_evidence` no nula (referencia a Gaceta Universitaria, oficio de Secretaría de Actas o publicación oficial de la UNEG)
- **AND** rechaza confirmar autenticidad oficial si solo existe el hash del archivo sin evidencia documental de procedencia

#### Scenario: Enlace obligatorio entre extensiones operativas y decisiones DEC-*
- **GIVEN** una entrada `REG-*` con `interpretation_and_automation.is_operational_extension = true`
- **WHEN** `[AUTOMATIZADO: CI]` valida el catálogo normativo y la integridad referencial
- **THEN** exige que `institutional_decision_id` lleve un código `DEC-[0-9]{2,4}` existente en `docs/normativa/institutional-decisions.yaml`
- **AND** exige `institutional_decision_id = null` cuando `is_operational_extension = false`, porque las antinomias normativas se vinculan desde `conflicting_rules[]` de la ficha `DEC-*`
