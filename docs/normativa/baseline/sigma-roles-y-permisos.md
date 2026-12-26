---
title: Roles y permisos
description: "Roles humanos y agentes del sistema en SIGMA (UNEG), alineados con RPA 2022, RCO, ICO, RSI, MDC y el esquema sigma-datamodel.dbml (versión T11)."
---

# Roles y permisos del sistema

Este documento define los **33 roles humanos** (`188` permisos atómicos) y los **9 agentes autónomos** (`8` activos en Sprint 0 y `1` diferido a Fase 2) de **SIGMA** (*Sistema de Gestión Automatizado basado en Multiagentes para el Proceso de Ascenso Universitario* de la UNEG), junto con su alcance de datos, permisos atómicos y plazos reglamentarios.

> [!NOTE]
> **Alcance de implementación (Sprint 0 — MVP Académico frente a Fase 2)**
>
> El **Sprint 0 (MVP Académico)** implementa los `24` roles humanos, `135` permisos atómicos y `8` agentes autónomos activos de los módulos `m01–m07` y `m10`, trazados al 100 % en [sigma-epicas.md](./sigma-epicas.md). Los `9` roles exclusivos (`37` permisos) más los `16` permisos heredados en `5` roles compartidos (`37 + 16 = 53` permisos administrativos y obreros, `§6` y `§8.3`, módulos `m08–m09`) y el agente `CALCULADOR_DE_BAREMO` permanecen sincronizados a nivel de modelo de datos (`D09`) y catálogo para **Fase 2**, **bloqueados tanto para asignación operativa en `usuario_rol` (los `9` roles exclusivos) como para ejecución en tiempo de ejecución (los `53` permisos bajo `/api/v1/admin-rsi/*`, incluidos los `16` heredados en los `5` roles compartidos)** mientras `SIGMA_MODULE_RSI_MDC_ENABLED=false`, hasta que el Consejo Universitario sancione definitivamente el `MDC` y se redacte su backlog de épicas.

Toda regla, competencia y término se fundamenta en cinco instrumentos institucionales verificados y sincronizados con [sigma-datamodel.dbml](./sigma-datamodel.dbml):

1. **RPA (2022):** Reglamento del Personal Académico, Reimpresión Oficial según `Res. CU-O-11-249` (20-06-2022, Arts. 1–201). Cuando existe trazabilidad histórica respecto a la versión 2004 (`Res. CU-O-13-622`), se anota `[RPA 2004: Art. X]`.
2. **RCO:** Reglamento de Concurso de Oposición (`Res. CU-E-03-168`, Arts. 1–26), aplicable al ingreso al escalafón ordinario.
3. **ICO:** Instructivo Procedimental de la Apertura de Concursos de Oposición (`Res. CU-O-04-182`, 13-03-2006, Normas 1–26 y Sección V Pasos 1–18).
4. **RSI:** Manuales de Procedimientos de Reclutamiento, Selección e Ingreso de Personal Administrativo y Obrero (`Res. CU-O-04-196`, 13-03-2006), normativa **vigente** sancionada por el Consejo Universitario.
5. **MDC:** Manual Descriptivo de Cargos y Rutas de Promoción del Personal Administrativo y Técnico (`Borrador v0.0.1`, 2026), clasificador técnico en fase de validación institucional.

Las remisiones a la **Ley Orgánica del Trabajo, los Trabajadores y las Trabajadoras (LOTTT)**, las convenciones colectivas vigentes y la **Ley del Estatuto de la Función Pública (LEFP)** aplican de forma complementaria exclusivamente para escalas salariales monetarias, clasificador de oficios obreros, beneficios socioeconómicos y régimen disciplinario administrativo u obrero.

> [!NOTE]
> **Qué significa la etiqueta [extensión operativa]**
>
> Verás la etiqueta `[extensión operativa]` cuando SIGMA automatiza un canal, formulario o validación auxiliar que los reglamentos no prohíben pero tampoco asignan de forma expresa a una autoridad específica. Un ejemplo claro es la canalización por el Consejo Asesor Departamental de la solicitud docente para excluir tiempo en funciones administrativas del límite de permanencia (`Art. 53, Parágrafo Primero del RPA`). En cambio, toda atribución con mandato expreso —como la publicación de la apertura del Concurso de Oposición por el Departamento Académico (`Paso 6 de la Sección V del ICO`) o la recepción de solicitudes de ascenso por la Jefatura de Área (`Art. 46 del RPA`)— se documenta con su fundamento legal directo.

## Resumen de roles del sistema

El catálogo unificado distingue entre **actores humanos** con capacidad de decisión jurídica o gestión operativa y **agentes autónomos** sujetos a compuertas de intervención humana (*Human-in-the-Loop*, HITL). Todos los códigos `ROLE_*` respetan el límite máximo de `40` caracteres definido en `rol_sistema.codigo`.

| # | Rol o actor | Identificador | Tipo | Ámbito normativo |
|:-:|:---|:---|:---:|:---|
| 1 | Profesor ordinario | `ROLE_PROFESOR_ORDINARIO` | Humano | RPA (Ascenso y desempeño) |
| 2 | Profesor contratado y especiales | `ROLE_PROFESOR_CONTRATADO` | Humano | RPA / RCO / ICO |
| 3 | Auxiliar académico | `ROLE_AUXILIAR_ACADEMICO` | Humano | RPA (Arts. 76–81) |
| 4 | Profesor-Tutor | `ROLE_PROFESOR_TUTOR` | Humano | RPA / RCO / ICO |
| 5 | Miembro honorario | `ROLE_HONORARIO` | Humano | RPA (Arts. 7 y 93) |
| 6 | Miembro jubilado | `ROLE_JUBILADO` | Humano | RPA (Arts. 8 y 93) |
| 7 | Jefe de Área de Conocimiento | `ROLE_JEFE_AREA` | Humano | RPA / RCO / ICO |
| 8 | Jefe de Departamento | `ROLE_JEFE_DEPARTAMENTO` | Humano | RPA / RCO / ICO |
| 9 | Consejo Asesor Departamental (CAD) | `ROLE_CAD` | Humano | RPA / RCO / ICO |
| 10 | Coordinador de Proyecto de Carrera | `ROLE_COORD_PROYECTO_CARRERA` | Humano | RPA (Art. 178) |
| 11 | Unidad de Publicaciones Periódicas | `ROLE_UNIDAD_PUBLICACIONES` | Humano | RPA (Art. 70) |
| 12 | Consejo Académico (CA) | `ROLE_CONSEJO_ACADEMICO` | Humano | RPA / RCO / ICO |
| 13 | Consejo Universitario (CU) | `ROLE_CONSEJO_UNIVERSITARIO` | Humano | RPA / RCO / ICO / RSI / MDC |
| 14 | Vicerrector Académico | `ROLE_VICERRECTOR_ACADEMICO` | Humano | RPA / RCO / ICO / RSI |
| 15 | Comisión Clasificadora | `ROLE_COMISION_CLASIFICADORA` | Humano | RPA / RCO / ICO |
| 16 | Jurado evaluador | `ROLE_JURADO` | Humano | RPA / RCO / ICO |
| 17 | Presidente del jurado | `ROLE_PRESIDENTE_JURADO` | Humano | RPA / RCO / ICO |
| 18 | Rector | `ROLE_RECTOR` | Humano | RPA / RSI / MDC |
| 19 | Instructor de averiguación | `ROLE_INSTRUCTOR_AVERIGUACION` | Humano | RPA Cap. XIII (externo) |
| 20 | Consultoría Jurídica | `ROLE_CONSULTORIA_JURIDICA` | Humano | RPA Cap. XIII (externo) |
| 21 | Consejo de Apelaciones | `ROLE_CONSEJO_APELACIONES` | Humano | RPA Cap. XIII (externo) |
| 22 | Personal administrativo y técnico | `ROLE_PERSONAL_ADMINISTRATIVO` | Humano | RSI / MDC |
| 23 | Personal obrero | `ROLE_PERSONAL_OBRERO` | Humano | RSI / LOTTT |
| 24 | Supervisor de unidad solicitante | `ROLE_SUPERVISOR_UNIDAD` | Humano | RSI / MDC |
| 25 | Dirección de Personal | `ROLE_DIRECCION_PERSONAL` | Humano | RSI / MDC / RPA |
| 26 | Jefe de Selección, Desarrollo y Clasificación | `ROLE_JEFE_SELECCION_CLASIF` | Humano | RSI / MDC |
| 27 | Analista de personal | `ROLE_ANALISTA_PERSONAL` | Humano | RSI / MDC |
| 28 | Departamento de Formulación Presupuestaria | `ROLE_FORMULACION_PRESUPUESTO` | Humano | RSI / ICO |
| 29 | Dirección de Planificación y Evaluación | `ROLE_PLANIFICACION_EVALUACION` | Humano | RSI / MDC |
| 30 | Vicerrector Administrativo | `ROLE_VICERRECTOR_ADMINISTRATIVO` | Humano | RSI / MDC |
| 31 | Secretario | `ROLE_SECRETARIO` | Humano | RSI / CU |
| 32 | Secretaría de Actas | `ROLE_SECRETARIA_ACTAS` | Humano | RSI / Actos CU |
| 33 | Administrador del sistema | `ROLE_ADMIN_SISTEMA` | Humano | Seguridad RBAC y catálogos |
| 34 | Orquestador multiagente | `ORQUESTADOR` | Agente (no humano) | `Enum tipo_agente` |
| 35 | Verificador de recaudos | `VERIFICADOR_DE_RECAUDOS` | Agente (no humano) | `Enum tipo_agente` |
| 36 | Calculador de antigüedad | `CALCULADOR_DE_ANTIGUEDAD` | Agente (no humano) | `Enum tipo_agente` |
| 37 | Evaluador de elegibilidad | `EVALUADOR_DE_ELEGIBILIDAD` | Agente (no humano) | `Enum tipo_agente` |
| 38 | Gestor de jurado | `GESTOR_DE_JURADO` | Agente (no humano) | `Enum tipo_agente` |
| 39 | Gestor de plazos | `GESTOR_DE_PLAZOS` | Agente (no humano) | `Enum tipo_agente` |
| 40 | Calculador de baremo | `CALCULADOR_DE_BAREMO` | Agente (no humano) | `Enum tipo_agente` |
| 41 | Notificador institucional | `NOTIFICADOR` | Agente (no humano) | `Enum tipo_agente` |
| 42 | Auditor normativo RAG | `AUDITOR_NORMATIVO` | Agente (no humano) | `Enum tipo_agente` |

> [!NOTE]
> **Perfiles especiales agrupados e instancias fuera de flujo activo**
>
> Los investigadores y docentes libres (`Art. 6, Art. 9 y Art. 73 del RPA`) y los asesores académicos (`Art. 74 del RPA`) pertenecen al personal académico especial y utilizan el perfil `ROLE_PROFESOR_CONTRATADO`, diferenciados en base de datos mediante `academico_especial.tipo_especial`. Por otra parte, el **Consejo de Investigación y Postgrado** (`CONSEJO_INVESTIGACION_POSTGRADO`) queda fuera de flujos decisorios activos en SIGMA porque su competencia principal recae en procesos excluidos (`Art. 130 del RPA`) y apoyo consultivo al PIFA (`Art. 95`).

---

## Límites de alcance (procesos excluidos y parcialmente excluidos)

SIGMA restringe su automatización de flujos de trabajo a la carrera ordinaria (ingreso por oposición, traslado, reincorporación, evaluación de desempeño y ascenso) y a la cobertura administrativa y obrera bajo RSI y MDC. Ningún rol humano ni agente del sistema posee permisos de aprobación activa ni alertas en `notificacion` o `plazo_tramite` para los siguientes procesos:

| Proceso | Tipo | Artículos RPA (2022) | Regla de persistencia y cómputo en SIGMA |
|:---|:---:|:---:|:---|
| Concursos de credenciales | Excluido | `Arts. 16–25, 27` (`Art. 18 a`) | Ingreso de personal académico especial fuera del alcance actual; solo registro histórico del contrato resultante en `contrato_academico`. |
| Becas de postgrado | Excluido | `Arts. 100–113` `[2004: 98–111]` | Sin solicitud, aprobación ni supervisión activa; solo registro histórico en `situacion_administrativa` para trazabilidad de antigüedad. |
| Año sabático | Excluido | `Arts. 114–123` `[2004: 112–122]` | Sin concesión, disfrute ni reincorporación automatizada; solo registro histórico en `situacion_administrativa`. |
| Asistencia a congresos, viajes, entrenamiento y postdoctorados | Excluido | `Arts. 124–142` `[2004: 123–141]` | Participación y financiamiento (Cap. XI del RPA) excluidos; solo registro histórico cuando corresponda. |
| Obvenciones (Dedicación Exclusiva) | Excluido | `Art. 11 PU; Art. 93.12` | Pagos adicionales por proyectos, patentes o asistencia técnica. No impactan escalafón ni antigüedad, por lo que **no se persisten** en base de datos. |
| Comisiones de servicio | Parcialmente excluido | `Arts. 155–160` `[2004: 154–159]` | Impactan el cómputo de antigüedad en el escalafón (`Art. 56, Parágrafo Único del RPA` `[2004: Art. 55 P2]`). Sin flujos de aprobación ni alertas en SIGMA. |
| Permisos y licencias | Parcialmente excluido | `Arts. 143–154` `[2004: 142–153]` | Computan los permisos para estudios de postgrado, comisiones o misiones académicas con aprobación del CU (`Art. 56, Parágrafo Único`); **no** computa la separación total para actividades no académicas (`Art. 53, Parágrafo Segundo`). Mantiene estados de ciclo de vida (`SOLICITADO`, `APROBADO`, `EN_CURSO`, `CULMINADO`) en `situacion_administrativa.estado`. |
| Excedencias | Parcialmente excluido | `Arts. 161–167` `[2004: 160–166]` | Impactan la antigüedad efectiva. `fn_enforce_excedencia_pasiva_limit` valida el tope de **6 años** por designación (`Art. 165 b)`) y el máximo de **12 años** acumulados en excedencia pasiva (`Art. 167`), y `fn_validate_computo_antiguedad_situacion` impide computar antigüedad en excedencia pasiva o permisos no académicos (`Art. 53 P2`). Sin flujos ni alertas automatizadas. |

Además, de acuerdo con la arquitectura de [sigma-datamodel.dbml](./sigma-datamodel.dbml), el régimen disciplinario (`Cap. XIII del RPA, Arts. 168–196`) opera con **frontera externa**: los agentes detectan faltas vinculadas al escalafón (`falta_disciplinaria`), la sustanciación procesal (`Arts. 179–191`) ocurre fuera de línea (`estado = EN_INSTRUCCION`) y la resolución firme se asienta en `sancion_disciplinaria` para descontar suspensiones e inhabilitar cargos de cogobierno (`Art. 172, Parágrafo Segundo`).

> [!WARNING]
> **Mantenimiento de datos en procesos parcialmente excluidos**
>
> Los procesos parcialmente excluidos se tramitan fuera de SIGMA, pero sus registros y estados de ciclo de vida en `situacion_administrativa` deben mantenerse actualizados por Dirección de Personal para que el agente calculador determine con exactitud la antigüedad efectiva y la fecha de elegibilidad para ascensos (`Arts. 53 y 56 del RPA`).

---

## 1. Personal académico y sus subdivisiones

De conformidad con los `Arts. 4 al 8 del RPA`, el personal académico de la UNEG se clasifica en miembros ordinarios, miembros especiales, miembros honorarios y miembros jubilados.

### 1.1 Personal académico ordinario

El personal ordinario comprende a quienes ingresan al escalafón mediante Concurso de Oposición, traslado o incorporación especial y ascienden por méritos y antigüedad.

- **Identificador de rol:** `ROLE_PROFESOR_ORDINARIO`
- **Base normativa:** `Arts. 4, 5, 28–35, 45–71, 82–87 y 93 del RPA`.
- **Alcance de datos:** Puede consultar su expediente personal, historial de categorías y evaluaciones, iniciar trámites propios de ascenso, traslado, reincorporación o cambio de dedicación, y consignar recursos administrativos sobre sus expedientes o contra nombramientos irregulares de ingreso.

El acceso ordinario se organiza en cinco categorías sucesivas (`Art. 5 del RPA`): **Instructor**, **Asistente**, **Agregado**, **Asociado** y **Titular**. Toda promoción exige permanencia efectiva a Tiempo Completo (`TC`), Dedicación Exclusiva (`DE`) o su tiempo equivalente en Medio Tiempo (`MT`) o Tiempo Convencional (`TCV`):

- **Instructor a Asistente (`Art. 49`):** mínimo de 2 años de servicio en la categoría, cumplimiento del Plan Individual de Formación Académica (`Art. 98`) y presentación de un trabajo de ascenso.
- **Asistente a Agregado (`Art. 50`):** mínimo de 4 años de servicio en la categoría, título de Doctor, Magíster o **Especialista con trabajo de grado** y presentación de un trabajo de mérito.
- **Agregado a Asociado (`Art. 51`):** mínimo de 4 años de servicio en la categoría, título de Doctor y presentación de un trabajo de ascenso.
- **Asociado a Titular (`Art. 52`):** mínimo de 5 años de servicio en la categoría y presentación de un trabajo de ascenso.

#### Reglas de validez de los trabajos de ascenso

Las obras presentadas para promoverse en el escalafón están sujetas a las condiciones de autoría, vigencia y revisión establecidas en los `Arts. 48, 54 y 55 del RPA`:

1. **Correspondencia de trabajos de grado (`Art. 55`):** se aceptan los trabajos de grado de **Especialización, Maestría o Doctorado** para ascender a Profesor Agregado, y únicamente tesis de **Doctorado** para Asociado o Titular. Deben consignarse ante el Consejo Departamental junto con el veredicto aprobatorio del jurado.
2. **Ventana de elaboración (`Art. 54, Parágrafo Único`):** el trabajo de ascenso debe producirse y presentarse durante el período de permanencia en la categoría inmediata inferior a la que se aspira.
3. **Vigencia y reserva institucional (`Art. 48 PU y Art. 55 P1–P2`):** todo trabajo de grado o tesis utilizado como mérito tiene una vigencia máxima de dos (2) años contados desde su defensa y aprobación, y la UNEG se reserva el derecho de revisar el programa académico de origen.

#### Límites de permanencia y modalidades de ingreso

El cómputo del tiempo de servicio y las vías de acceso al escalafón ordinario siguen reglas taxativas del RPA:

- **Límite de permanencia (`Art. 53`):** permanecer en una categoría por más del doble del tiempo reglamentario constituye **falta grave** (excepto para Profesores Titulares).
- **Exclusión de lapsos (`Art. 53 P1–P2`):** el tiempo dedicado a funciones administrativas puede excluirse a solicitud del interesado (canalizada por el CAD como `[extensión operativa]`), mientras que la separación total del cargo para actividades no académicas se descuenta de forma automática sin requerir solicitud.
- **No arrastre de antigüedad (`Art. 56`):** los años de servicio de cada categoría se cumplen de manera separada y sucesiva; el excedente no se transfiere a la categoría superior.
- **Vías de ingreso al escalafón (`Arts. 29–35`):** además del Concurso de Oposición (`Art. 29 literal a)`), la UNEG contempla el traslado o prestación simultánea de servicios de ordinarios provenientes de **otra Universidad Nacional** (`Arts. 29 b), 30 y 35`) y el ingreso directo como Instructor (mínimo `TC`) para egresados del Sistema Nacional de Universidades con mención **Magna Cum Laude o Summa Cum Laude** a requerimiento institucional (`Art. 29 literal c)`). Las categorías de Asociado y Titular solo se obtienen por ascenso o traslado (`Art. 31, Parágrafo Único`).

> [!NOTE]
> **Divergencia sobre traslado y representación del veredicto en base de datos**
>
> Los traslados bajo `Arts. 29 b), 30 y 35 del RPA` se restringen a profesores ordinarios de otra Universidad Nacional, mientras `Art. 5, Parágrafo Único del RCO` alude a «otras Universidades Públicas» e `ICO Norma 5, Nota` a «otras instituciones universitarias públicas». En cuanto al resultado del jurado, la base de datos almacena únicamente `APROBADO` o `RECHAZADO` en `veredicto.resultado` (`Enum resultado_veredicto`) y la interfaz muestra «Rechazado» (ascenso, `Art. 67 RPA`) o «Reprobado» (oposición, `Art. 22 RCO`) según `jurado.regimen`.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `escalafon:consultar_propio` | Consultar escalafón y antigüedad | `Art. 93.1 (RPA)` | Lectura de perfil docente, historial de categorías y fecha proyectada de elegibilidad (`[extensión operativa]` derivada del derecho de petición). |
| `antiguedad:solicitar_exclusion_adm` | Solicitar exclusión de funciones administrativas | `Art. 53, P1 (RPA)` `[extensión operativa]` | Solicitud del docente ordinario para descontar el tiempo ejercido en cargos administrativos del límite de permanencia `> 2×`, canalizada por el CAD. |
| `ascenso:iniciar_solicitud` | Iniciar solicitud de ascenso | `Arts. 45–47 (RPA)` | Apertura de expediente digital ante la Jefatura de Área adjuntando la evaluación anual de desempeño del período (`Art. 47`). |
| `ascenso:consignar_trabajo` | Consignar trabajo de ascenso o mérito | `Arts. 48, 54, 55, 58 (RPA)` | Carga del trabajo en PDF ante la jefatura departamental de adscripción (inicia plazo de 30 días hábiles para designar jurado). |
| `ascenso:proponer_terna` | Proponer terna para 1 jurado | `Art. 58 (RPA)` `[2004: 57]` | Postulación de 3 candidatos ordinarios (`postulacion_jurado` con `TERNA_ASPIRANTE`) para que el CA elija 1 principal y 1 suplente. |
| `ascenso:recusar_jurado` | Recusar miembros del jurado | `Art. 60 (RPA); Art. 20 (RCO)` `[extensión operativa]` | Solicitud de exclusión por parentesco (4.º consanguinidad, 2.º afinidad), cónyuge o concubino, o enemistad manifiesta. |
| `ascenso:cargar_mejoras` | Cargar correcciones de mejoras | `Art. 63 (RPA)` | Carga de la versión mejorada en un plazo máximo de **30 días continuos** tras la devolución del jurado. |
| `ascenso:defender_trabajo` | Defender trabajo de ascenso en acto público | `Art. 65 (RPA)` | Participación en la defensa pública presencial con exposición oral resumida de hasta **45 minutos** y respuesta a preguntas del jurado y público presente. |
| `ascenso:reportar_demora_vra` | Reportar retraso en plazos del jurado | `Art. 64 (RPA)` `[extensión operativa]` | Alerta al Vicerrectorado Académico cuando vencen los lapsos de entrega, mejoras o defensa previstos en los `Arts. 61–63`. |
| `ascenso:consultar_veredicto` | Recibir notificación del veredicto | `Art. 66 (RPA)` | Acceso de lectura al ejemplar digital del acta veredicto emitida por el jurado en un máximo de 3 días hábiles. |
| `ascenso:apelar_forma` | Impugnar vicios de procedimiento o forma | `Art. 67, PU (RPA)` | Recurso ante el Consejo Académico dentro de los **3 días hábiles** siguientes; el veredicto de fondo es inapelable. |
| `ascenso:consignar_nuevo_trabajo` | Consignar nuevo trabajo tras 1.er rechazo | `Art. 68 (RPA)` | Carga de un nuevo trabajo ante el Departamento de adscripción en un lapso máximo de **6 meses** tras el primer rechazo firme. |
| `ascenso:registrar_depositos` | Registrar depósitos en Publicaciones y Dpto. | `Art. 70 (RPA)` | Consignación obligatoria en `<= 15 días continuos` de **1 ejemplar impreso encuadernado + 1 copia digital** tanto en Unidad de Publicaciones Periódicas como en el Departamento. |
| `clasificadora:recurrir_cu` | Recurrir decisión de la Comisión Clasificadora | `Art. 18, PU (RPA)` | Interposición de recurso ante el Consejo Universitario contra la clasificación de ingreso o traslado asignada por la Comisión. |
| `ingreso:solicitar_revocatoria` | Solicitar revocatoria de nombramiento | `Art. 93.4 (RPA)` | Solicitud dentro de los **20 días continuos** siguientes a la publicación de un nombramiento de ingreso efectuado sin requisitos legales. |
| `desempeno:cofirmar_informe` | Firmar y objetar informe anual de desempeño | `Art. 82 (RPA)` | Revisión, ingreso libre de observaciones (`pronunciamiento_del_evaluado`) y firma conjunta con el Jefe de Departamento y el Profesor-Tutor en `evaluacion_desempeno_academico` (`firmado_por_jefe_departamento`, `firmado_por_tutor`, `firmado_por_evaluado`, `sellado_y_elevado_cad`). |
| `disciplina:recibir_aviso_previo` | Ser informado previamente de expediente | `Art. 93.7 (RPA)` | Derecho a recibir notificación formal antes de sustanciarse un expediente disciplinario previo. |
| `dedicacion:solicitar_cambio` | Solicitar cambio de dedicación | `Art. 93.9 (RPA)` | Solicitud de modificación de dedicación (`DE`, `TC`, `MT`, `TCV`) para trámite CAD, CA y CU. |
| `escalafon:solicitar_traslado` | Solicitar traslado o reincorporación | `Arts. 29 b), 30, 34, 35 (RPA)` | Carga de los 6 recaudos ante el Consejo Académico para traslado desde otra Universidad Nacional o reincorporación. |

---

### 1.2 Personal académico especial (contratados, libres y asesores)

Los miembros especiales prestan servicios temporales de docencia, investigación o extensión sin pertenecer inicialmente al escalafón ordinario.

- **Identificador de rol:** `ROLE_PROFESOR_CONTRATADO`
- **Base normativa:** `Arts. 6, 9, 16, 20, 29 literal a), 33, 40 y 72–75 del RPA`; `Arts. 4, 9, 13, 16, 18, 20, 22 y 23 del RCO`; `Normas 4, 9, 13, 16, 18, 20, 22 y 23 del ICO`.
- **Alcance de datos:** Puede gestionar únicamente su propio expediente de contratación, seguimiento de formación, evaluación anual e inscripciones a Concursos de Oposición. Los subtipos `CONTRATADO`, `INVESTIGADOR_LIBRE`, `DOCENTE_LIBRE` y `ASESOR_ACADEMICO` se distinguen en `academico_especial.tipo_especial`.

La contratación temporal no excede de un (1) año (`Art. 20 del RPA`) y su renovación anual se efectúa durante el **mes de octubre** con base en el informe de desempeño elaborado por el Jefe de Departamento para consideración del CA y del CU (`Art. 20, Parágrafo Segundo`). El tiempo servido como contratado computa para ingreso al escalafón y jubilación, pero **nunca para ascensos** (`Art. 20, Parágrafo Primero`).

Para optar al Concurso de Oposición (convocado dos veces al año según `Art. 1 PU del RCO` e `ICO Norma 1 Nota`), deben cumplirse estos requisitos de permanencia según `dedicacion.codigo` (`Art. 29 literal a) del RPA`; `Art. 4 del RCO`):

1. **Dedicación Exclusiva (`DE`) o Tiempo Completo (`TC`):** más de 2 años de permanencia ininterrumpida en la UNEG.
2. **Medio Tiempo (`MT`):** más de 4 años de permanencia y título de Maestría o Especialización (`Art. 29 a) RPA`) o grado equivalente (`Art. 4 P2 RCO`).
3. **Tiempo Convencional (`TCV`):** más de 6 años de permanencia y título de Maestría o Especialización (`Art. 29 a) RPA`) o grado equivalente (`Art. 4 P1 RCO`).

> [!WARNING]
> **Exoneración de postgrado y vigencia reglamentaria en Oposición**
>
> En el `RPA 2022` (pág. 2), el antiguo Parágrafo Tercero sobre exoneración de postgrado (`Art. 40 P3`, equivalente histórico al `Art. 37 P3` de 2004) fue **derogado expresamente** por la `Resolución N.° CU-O-14-812` (`07-10-2013`), y ni dicha exoneración ni `PEII` constan en la normativa vigente de `Base/` (`PPI` solo se menciona en `RPA 2022 Art. 23 h)` para Concursos de Credenciales, proceso excluido). Mientras el `RCO (Art. 4)` y el `ICO (Norma 4)` exigen `20 UC` con promedio `>= 8,00` y Metodología de la Investigación, el `RPA 2022 Art. 33` fija `10 UC` para Instructor (`Art. 33 a)`) y `20 UC` para Asistente (`Art. 33 b)`) con promedio `>= 8,00` sin citar Metodología. En consecuencia, en `sigma-datamodel.dbml` el parámetro **`regla_ingreso_escalafon.permite_exoneracion_postgrado` inicia desactivado (`false` por defecto)** `[VERIFICAR CON LA UNIVERSIDAD]`: `EVALUADOR_DE_ELEGIBILIDAD` **no concede exoneraciones automáticas** mientras permanezca en `false` y únicamente podría habilitarse si el Consejo Universitario sanciona expresamente su reactivación (conservando soporte estructural opcional para títulos de postgrado recientes o credenciales `PPI`/`PEII` nivel I o superior). Asimismo, la renovación consecutiva de contratos anuales está regulada en `Art. 20 P2` (octubre), quedando pendiente solo definir institucionalmente un tope máximo de prórrogas.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `oposicion:consultar_elegibilidad` | Consultar diagnóstico de elegibilidad para oposición | `Art. 4 (RCO); Art. 29 a) (RPA)` `[extensión operativa]` | Consulta previa de permanencia por dedicación, créditos de postgrado (`20 UC >= 8,00` + Metodología), PIFA y desempeño anual antes de inscribirse. |
| `oposicion:solicitar_apertura` | Solicitar apertura de concurso | `Art. 37 c) (RPA)` `[extensión operativa]` | Petición escrita del aspirante canalizada a través del Jefe de Departamento para armonizar `Art. 37 c) RPA` y `Art. 8 RCO`. |
| `oposicion:inscribirse` | Inscribirse en el Concurso de Oposición | `Art. 9 (RCO); Norma 9 (ICO)` | Postulación ante el Jefe de Área adjuntando certificación de servicios, desempeño anual y notas certificadas de postgrado. |
| `oposicion:consignar_trabajo` | Consignar trabajo de mérito y recaudos | `Arts. 13–17 (RCO); Normas 13–17 (ICO); Art. 40 P2 (RPA)` | Carga de trabajo original elaborado en los **2 últimos años** desde su ingreso como contratado (`ICO 13.1`), o trabajo de grado aprobado en los últimos 2 años (`Art. 40 P2 RPA`: Esp./Mg./Dr.; `ICO 13.3`: Mg./Dr.). Para Agregado exige nivel Maestría/Doctorado y **no puede reutilizarse para ascenso** (`ICO 13.2`). |
| `oposicion:recusar_jurado` | Recusar miembros del jurado | `Art. 20 (RCO)` `[extensión operativa]` | Solicitud de exclusión por parentesco (4.ºC / 2.ºA), cónyuge/concubino, o **amistad o enemistad manifiesta**. |
| `oposicion:cargar_mejoras` | Cargar correcciones previas al veredicto | `Art. 41 (RPA)` | Carga de ajustes sugeridos por el jurado; la defensa pública se reprograma **1 mes después**. |
| `oposicion:defender_trabajo` | Defender trabajo de mérito en acto público | `Art. 18 (RCO); Norma 18 (ICO)` | Participación en defensa pública presencial con exposición máxima de **45 minutos** seguida de preguntas. |
| `oposicion:consultar_veredicto` | Recibir acta veredicto | `Art. 23 (RCO); Paso 13 (ICO)` | Lectura de la copia oficial emitida tras la deliberación en un solo acto por mayoría de votos. |
| `oposicion:apelar_forma` | Impugnar por vicios de forma o procedimiento | `Art. 22 PU (RCO); Norma 22 Nota (ICO)` | Recurso escrito en **3 días hábiles** tras el acto público. **Criterio provisional `[VERIFICAR CON LA UNIVERSIDAD]`:** se registra en `impugnacion_veredicto` con `criterio_normativo_aplicado = RCO_ART_22` (resuelve **Consejo Académico**), dejando trazada la divergencia con `ICO Norma 22 Nota` (comunicación escrita al **Departamento Académico**). |
| `oposicion:depositar_ejemplares` | Depositar ejemplares del trabajo aprobado | `Art. 16 (RCO); Norma 16 (ICO)` | Entrega en el Departamento correspondiente de **3 ejemplares impresos y 1 en formato electrónico** tras la aprobación. |
| `clasificadora:recurrir_cu` | Recurrir clasificación ante el CU | `Art. 18, PU (RPA)` | Recurso ante el Consejo Universitario contra la categoría inicial asignada por la Comisión Clasificadora. |
| `desempeno:cofirmar_informe` | Firmar informe anual de desempeño | `Art. 82 (RPA)` | Revisión, registro de observaciones y firma anual junto con el Jefe de Departamento y el Profesor-Tutor. |
| `disciplina:recibir_aviso_previo` | Ser informado previamente de expediente | `Arts. 43, 44, 93.7, 169.11, 170.9 (RPA)` | Derecho a recibir notificación formal previa ante expediente disciplinario aplicable al personal académico contratado. |

En la base de datos, los investigadores libres (`INVESTIGADOR_LIBRE`, `Arts. 9 y 73 RPA`), docentes libres (`DOCENTE_LIBRE`, `Arts. 9 y 73 RPA`) y asesores académicos (`ASESOR_ACADEMICO`, `Art. 74 RPA` — contratados sin Concurso de Credenciales previa autorización de CA y CU) comparten la tabla `academico_especial` y el rol operativo `ROLE_PROFESOR_CONTRATADO`.

---

### 1.3 Auxiliares académicos

Colaboran directamente en clases teóricas, laboratorios, talleres, material instruccional y proyectos de investigación bajo supervisión obligatoria de un profesor a `DE` o `TC` (`Arts. 76 y 77 del RPA`).

- **Identificador de rol:** `ROLE_AUXILIAR_ACADEMICO`
- **Base normativa:** `Arts. 6, 18 PU, 41 y 76–81 del RPA`; `Arts. 13–18, 20, 22 y 23 del RCO`; `Normas 13–18, 20, 22 y 23 del ICO`.
- **Alcance de datos:** Limitado a su propio expediente, registro de actividades de colaboración, cofirma de su informe anual de desempeño (`Arts. 6 y 82 RPA`), avisos disciplinarios propios (`Arts. 80 y 93.7 RPA`) y participación completa como aspirante en Concursos de Oposición bajo el `Art. 81, Parágrafo Único del RPA` (sin privilegios de profesor contratado como `oposicion:solicitar_apertura` ni `oposicion:inscribirse`).

Su contratación exige opinión del Consejo Departamental y aprobación del CA y del CU (`Art. 76`); su escalafón se rige por normas del CNU y resoluciones del CU (`Art. 78`), no teniendo ascenso interno directo a las categorías ordinarias. Con al menos **6 años de antigüedad académica en la UNEG** y título de **Licenciado o Ingeniero**, pueden optar al Concurso de Oposición con la categoría de **Profesor Instructor** como categoría máxima de ingreso (`Art. 81, Parágrafo Único del RPA`).

Para evitar vacíos de autorización tras la postulación, `ROLE_AUXILIAR_ACADEMICO` dispone explícitamente del diagnóstico previo (`oposicion:consultar_elegibilidad`), las `8` capacidades operativas post-inscripción del aspirante en oposición (`§8.1`), la cofirma de su informe anual de desempeño (`RPA Arts. 6 y 82`) y la recepción de avisos previos disciplinarios (`RPA Arts. 80 y 93.7`), manteniendo siempre la compuerta de elegibilidad específica de `oposicion:postular_auxiliar` (`>= 6` años y tope `Instructor`) sin heredar indiscriminadamente los permisos de `ROLE_PROFESOR_CONTRATADO`.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `auxiliar:registrar_actividades` | Registrar actividades de colaboración | `Art. 77 (RPA)` | Carga de horas y actividades en `actividad_auxiliar_academico` (`tipo_actividad_auxiliar`: clases teóricas, laboratorio, taller, material instruccional, supervisión, investigación o autoformación) para validación del supervisor (`DE`/`TC`). |
| `auxiliar:consultar_supervisor` | Visualizar profesor supervisor asignado | `Art. 76 (RPA)` | Lectura de la asignación vigente del docente ordinario a `DE` o `TC` responsable de su supervisión. |
| `oposicion:consultar_elegibilidad` | Consultar diagnóstico de elegibilidad para oposición | `Art. 81, PU (RPA)` `[extensión operativa]` | Verificación previa de `>= 6` años de antigüedad académica en la UNEG y título de pregrado (Licenciado o Ingeniero) con tope `Instructor`. |
| `oposicion:postular_auxiliar` | Postular a Concurso de Oposición | `Art. 81, PU (RPA)` | Inscripción al concurso para ingresar como **Profesor Instructor** (máximo) tras acreditar `>= 6` años de servicio y título universitario (`Licenciado` o `Ingeniero`). |
| `oposicion:consignar_trabajo` | Consignar trabajo de mérito y recaudos | `Arts. 13–17 (RCO); Normas 13–17 (ICO); Art. 81 PU (RPA)` | Carga del trabajo de mérito en PDF con huella `SHA-256` dentro de su inscripción de oposición vigente. |
| `oposicion:recusar_jurado` | Recusar miembros del jurado | `Art. 20 (RCO)` `[extensión operativa]` | Solicitud de exclusión por parentesco (4.ºC / 2.ºA), cónyuge/concubino, o amistad/enemistad manifiesta en su jurado de oposición. |
| `oposicion:cargar_mejoras` | Cargar correcciones previas al veredicto | `Art. 41 (RPA)` | Carga de ajustes sugeridos por el jurado de oposición; la defensa pública se reprograma **1 mes después**. |
| `oposicion:defender_trabajo` | Defender trabajo de mérito en acto público | `Art. 18 (RCO); Norma 18 (ICO)` | Participación en defensa pública presencial con exposición máxima de **45 minutos** seguida de preguntas. |
| `oposicion:consultar_veredicto` | Recibir acta veredicto | `Art. 23 (RCO); Paso 13 (ICO)` | Lectura de la copia oficial del acta veredicto emitida tras la deliberación en un solo acto por mayoría de votos. |
| `oposicion:apelar_forma` | Impugnar por vicios de forma o procedimiento | `Art. 22 PU (RCO); Norma 22 Nota (ICO)` | Recurso escrito en **3 días hábiles** tras el acto público bajo el parámetro institucional vigente (`RCO_ART_22` provisional `[VERIFICAR CON LA UNIVERSIDAD]`). |
| `oposicion:depositar_ejemplares` | Depositar ejemplares del trabajo aprobado | `Art. 16 (RCO); Norma 16 (ICO)` | Entrega en el Departamento correspondiente de **3 ejemplares impresos y 1 en formato electrónico** tras la aprobación. |
| `clasificadora:recurrir_cu` | Recurrir clasificación ante el CU | `Art. 18, PU (RPA)` | Recurso ante el Consejo Universitario contra la clasificación inicial emitida por la Comisión Clasificadora (respetando tope `Instructor` de `Art. 81 PU`). |
| `desempeno:cofirmar_informe` | Firmar y objetar informe anual de desempeño | `Arts. 6 y 82 (RPA)` | Revisión, pronunciamiento libre y cofirma del informe anual de desempeño aplicable a todo miembro del personal académico. |
| `disciplina:recibir_aviso_previo` | Ser informado previamente de expediente | `Arts. 80 y 93.7 (RPA)` | Derecho a recibir notificación formal previa ante expediente disciplinario bajo el régimen del RPA. |

---

### 1.4 Miembros honorarios y jubilados

No pertenecen al escalafón docente activo, pero conservan acceso de lectura histórica sobre su trayectoria y el escalafón general de la institución.

- **Identificador de rol:** `ROLE_HONORARIO` y `ROLE_JUBILADO`
- **Base normativa:** `Arts. 4, 7, 8 y 93 del RPA`.
- **Alcance de datos:** Lectura pasiva de su propio historial (`Art. 7` honorarios designados por méritos excepcionales sin obligaciones académicas impuestas en el artículo; `Art. 8` jubilados declarados por el CU).

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `expediente:consultar_historico` | Consultar propio expediente histórico | `Art. 93 (RPA)` | Lectura de historial de categorías, contratos y resoluciones académicas pasadas. |
| `escalafon:consultar_general` | Consultar listado de escalafón general | `Art. 93.1 (RPA)` `[extensión operativa]` | Consulta pasiva de la nómina escalafonaria ordinaria institucional. |

---

## 2. Profesor-Tutor

Es el profesor ordinario perteneciente al área de conocimiento respectiva designado por el CAD al momento de la contratación del personal especial para dirigir su Plan Individual de Formación Académica (PIFA) y su trabajo de mérito (`Art. 26 del RPA`; `Norma 12 del ICO`).

- **Identificador de rol:** `ROLE_PROFESOR_TUTOR`
- **Base normativa:** `Arts. 26, 39–41, 82 y 83 del RPA`; `Arts. 12 y 19 del RCO`; `Normas 12 y 19 del ICO`.
- **Alcance de datos:** Exclusivo sobre el PIFA, evaluaciones anuales y trabajos de mérito de sus tutelados asignados en `tutoria_academica`.

Su aceptación es obligatoria salvo impedimento por parentesco (4.º grado de consanguinidad, 2.º de afinidad), cónyuge o concubino, o amistad o enemistad manifiesta con cualquiera de los candidatos inscritos (`Norma 12.2 del ICO`, que emplea el vocablo «jurado» por errata textual al referirse al tutor). El CAD puede sustituirlo por enfermedad comprobada, incumplimiento de funciones del tutor, incumplimiento de metas del contratado o cualquier otra causa no contemplada (`Norma 12.3 del ICO`; `Art. 12 P3 del RCO`).

En el **Concurso de Oposición**, el Profesor-Tutor es **miembro nato obligatorio** del jurado evaluador (`Art. 41 del RPA`; `Art. 19 del RCO`). En el proceso de **Ascenso**, la figura del Profesor-Tutor **no participa en el jurado** (`Art. 58 del RPA`); su presencia en la matriz de desempeño obedece únicamente a la cofirma obligatoria del informe anual (`Art. 82 del RPA`), resumida en [§8.2 Matriz de ascenso](#82-matriz-de-ascenso).

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `tutoria:aceptar_o_impedimento` | Aceptar tutoría o declarar impedimento | `Art. 12, P2 (RCO); Norma 12.2 (ICO)` | Confirmación obligatoria de la designación como Profesor-Tutor o registro justificado de impedimento en `impedimento_persona` para nueva designación por el CAD. |
| `pifa:formular` | Formular Plan de Formación (PIFA) | `Art. 26, PU (RPA)` | Elaboración conjunta con el CAD de metas de formación y asignaturas de postgrado del tutelado. |
| `pifa:registrar_seguimiento` | Registrar seguimiento del PIFA | `Art. 26 (RPA)` | Carga de avances periódicos, control de créditos de postgrado y cumplimiento de metas. |
| `pifa:aplicar_correctivos` | Aplicar correctivos formativos | `Art. 83 (RPA)` | Desarrollo e inscripción de estrategias y correctivos formativos antes de emitir el informe anual. |
| `desempeno:elaborar_informe` | Elaborar y cofirmar informe anual | `Art. 82 (RPA)` | Emisión y firma conjunta (con Jefe de Departamento y evaluado) del informe sumativo de desempeño. |
| `oposicion:integrar_jurado_nato` | Integrar como miembro nato el jurado de Oposición | `Art. 41 (RPA); Art. 19 (RCO); Norma 19 (ICO)` | Acceso obligatorio al trabajo de mérito, evaluación en defensa y firma del acta veredicto de su tutelado. |

> [!NOTE]
> **Equivalencia operativa de `oposicion:integrar_jurado_nato` y aislamiento de regímenes (`§4.5` y `sigma-ux-api.md §3.8`)**
>
> Para preservar la paridad exacta de `6` permisos de `ROLE_PROFESOR_TUTOR` en `rol_permiso` sin otorgarle privilegios genéricos de `ROLE_JURADO`, el permiso `oposicion:integrar_jurado_nato` autoriza —mediante disyunción explícita en [sigma-ux-api.md §3.8.2](./sigma-ux-api.md#382-jurados-de-oposición-apiv1juradosoposicionjuradoid--oposicion_rco) y validación ABAC estricta (`jurado.regimen = 'OPOSICION_RCO'`, `miembro_jurado.tipo = 'PRINCIPAL'`, `miembro_jurado.origen_designacion = 'TUTOR_NATO_OPOSICION'`)— exactamente las **8 operaciones de sustanciación del jurado de oposición**: `jurado:acceder_trabajo`, `oposicion:verificar_admisibilidad`, `jurado:declarar_impedimento`, `jurado:notificar_imposibilidad`, `oposicion:sugerir_mejoras`, `jurado:evaluar_defensa`, `jurado:emitir_veredicto` y `jurado:salvar_voto`. Bajo `jurado.regimen = 'ASCENSO_RPA'`, `ROLE_PROFESOR_TUTOR` queda estrictamente bloqueado (`403 REGIMEN_JURADO_INCOMPATIBLE` y trigger `fn_validate_impedimento_miembro_jurado`).

---

## 3. Estructura departamental, de área y publicaciones

La gestión departamental articula las unidades académicas de adscripción, los órganos asesores de departamento y la custodia editorial de trabajos aprobados.

### 3.1 Jefe de Departamento

Responsable operativo de la apertura de concursos, recepción de trabajos de ascenso, verificación de depósitos y evaluación de desempeño de su departamento.

- **Identificador de rol:** `ROLE_JEFE_DEPARTAMENTO`
- **Base normativa:** `Arts. 20 P2, 38, 58, 68, 70 PU, 82 y 178 del RPA`; `Normas 8, 22 Nota y Pasos 2, 6, 13 y 16 del ICO`; `Art. 8 del RCO`.
- **Alcance de datos:** Limitado al personal académico, concursos y solicitudes de ascenso adscritos a su departamento.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de decisión humana firmada en `solicitud_intervencion_humana` enlazada con el permiso decisorio de la etapa. |
| `oposicion:proponer_apertura` | Proponer apertura de Concurso de Oposición | `Art. 38 (RPA); Art. 8 (RCO); Paso 2 (ICO)` | Presentación escrita y razonada ante el Consejo Académico, oída la opinión o autorización del CAD (`Paso 1 ICO`). |
| `oposicion:publicar_convocatoria` | Publicar fecha y requisitos del concurso | `Paso 6, Sec. V (ICO)` | Publicación oficial de la fecha de apertura del Concurso de Oposición y requisitos por el Departamento Académico. |
| `ascenso:recibir_trabajo` | Recibir trabajo de ascenso y nuevo trabajo | `Arts. 58 y 68 (RPA)` | Registro de consignación ante jefatura departamental (`30 d.h.` para jurado, `Art. 58`) o de nuevo trabajo tras 1.er rechazo (`<= 6 meses`, `Art. 68`). |
| `ascenso:verificar_depositos` | Verificar depósitos de ascenso y notificar al VRA | `Art. 70, PU (RPA)` | Constatación física y digital en Unidad de Publicaciones Periódicas y Departamento, y notificación formal al Vicerrector Académico. |
| `oposicion:recibir_acta_deposito` | Recibir copia de acta y depósito de Oposición | `Normas 16 y 23; Paso 13 (ICO)` | Recepción de la 1.ª copia del acta de veredicto y de los **3 ejemplares impresos + 1 digital** del trabajo aprobado. |
| `oposicion:recibir_impugnacion` | Recibir comunicación escrita de impugnación en Oposición | `Norma 22 Nota (ICO)` | Recepción dentro de 3 días hábiles de la comunicación escrita por vicios de procedimiento o forma ante el Departamento Académico y registro/remisión según `impugnacion_veredicto.criterio_normativo_aplicado` (criterio provisional: resuelve el Consejo Académico bajo `RCO Art. 22 PU` `[VERIFICAR CON LA UNIVERSIDAD]`). |
| `desempeno:elaborar_informe` | Cofirmar informe anual de desempeño | `Art. 82 (RPA)` | Responsable conjunto con el Profesor-Tutor del informe anual, firmado junto al evaluado. |
| `contrato:informar_renovacion` | Elaborar informe anual de renovación (octubre) | `Art. 20, P2 (RPA)` | Emisión en el mes de **octubre** del informe de desempeño de contratados para someterlo a CA y CU. |
| `disciplina:reportar_falta_leve` | Reportar faltas leves al Rector | `Art. 178 (RPA)` | Remisión al Rector de denuncia documentada sobre faltas leves ocurridas en su departamento. |

---

### 3.2 Consejo Asesor Departamental (CAD)

Órgano colegiado departamental que avala aperturas, designa tutores, aprueba acuerdos de ascenso y propone candidatos a jurados. En la normativa y en [sigma-datamodel.dbml](./sigma-datamodel.dbml) equivale indistintamente a **Consejo Departamental** (`CONSEJO_DEPARTAMENTAL` en Caps. II–VI del RPA y **CAD** en Caps. VII–XII).

- **Identificador de rol:** `ROLE_CAD`
- **Base normativa:** `Arts. 11–14, 26, 38, 46, 58 PU, 83–87 y 93.9 del RPA`; `Arts. 2, 12 y 19 del RCO`; `Normas 2, 12, 19 y Pasos 1 y 9 del ICO`.
- **Alcance de datos:** Exclusivo sobre trámites, docentes, tutores y evaluaciones anuales de su departamento.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de decisión colegiada firmada en `solicitud_intervencion_humana` combinada con el permiso decisorio de la etapa. |
| `oposicion:autorizar_apertura` | Autorizar u opinar sobre apertura de oposición | `Paso 1 (ICO); Art. 38 (RPA)` | Emisión de autorización u opinión departamental sobre la necesidad del cargo permanente antes de elevar al CA. |
| `oposicion:elaborar_cronograma` | Elaborar cronograma de Concurso de Oposición | `Paso 9, Sec. V (ICO)` | Programación oficial de fechas de sustanciación de los concursos abiertos en el departamento. |
| `tutoria:designar_sustituir` | Designar y sustituir Profesores-Tutores | `Art. 26 (RPA); Norma 12 (ICO)` | Asignación inicial de tutor del área de conocimiento y sustitución por causales de `Norma 12.3 del ICO`. |
| `pifa:aprobar` | Co-formular y aprobar el PIFA | `Art. 26, PU (RPA)` | Aprobación conjunta con el Profesor-Tutor del Plan Individual de Formación Académica. |
| `ascenso:emitir_acuerdo` | Validar recaudos y aprobar Acuerdo de ascenso | `Art. 46 (RPA)` | Verificación de requisitos de ascenso y emisión del Acuerdo de aprobación departamental para elevar al CA. |
| `jurado:proponer_candidatos` | Proponer candidatos a jurado con síntesis curricular | `Art. 58 PU (RPA); Art. 19 (RCO); Paso 9 (ICO)` | Carga de candidatos ordinarios y su **síntesis curricular** obligatoria (ascenso: propuesta CAD + terna del aspirante; oposición: 2 ordinarios + Tutor nato). |
| `desempeno:conocer_elevar` | Conocer informes anuales y elevar a CA y CU | `Art. 83 (RPA)` | Conocimiento sumativo de los informes firmados (sin suplantar la función formativa del Tutor) y remisión al CA y al CU. |
| `desempeno:evaluar_aspectos` | Aplicar criterios y revisar evaluación anual | `Arts. 36, 84 y 87 (RPA)` | Revisión permanente del proceso de evaluación y recuperación del índice sobre los aspectos del `Art. 36` (conocimientos, habilidades, destrezas, credenciales, desempeño y comportamiento ético y moral). |
| `desempeno:activar_observacion` | Activar período de observación y recomendar remoción | `Arts. 85 y 86 (RPA)` | Plan especial de trabajo por 1 año si el índice cae bajo `7,5`; si persiste bajo `7,5`, eleva opinión de remoción al CA y CU (`Art. 170.2 RPA`). |
| `dedicacion:evaluar_cad` | Evaluar cambio de dedicación y exención adm. | `Arts. 11–14, 53 P1, 93.9 (RPA)` | Evaluación inicial de cambios de dedicación y canalización de solicitudes de exclusión administrativa (`[extensión operativa]`). |

---

### 3.3 Jefe de Área de Conocimiento

En la normativa aparece como «Responsable del Área de Conocimiento» (`Art. 145 literal a) del RPA`) o «Jefe del Área de Conocimiento» (`Art. 178 del RPA`); SIGMA adopta **Jefe de Área de Conocimiento**.

- **Identificador de rol:** `ROLE_JEFE_AREA`
- **Base normativa:** `Arts. 46, 145 literal a) y 178 del RPA`; `Art. 9 del RCO`; `Norma 9 y Paso 8 del ICO`.
- **Alcance de datos:** Limitado a solicitudes de ascenso, inscripciones a concurso e incidencias de su área de conocimiento.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de verificación humana firmada en `solicitud_intervencion_humana` combinada con el permiso de la etapa. |
| `ascenso:recibir_jefatura_area` | Recibir solicitud de ascenso y recaudos | `Art. 46 (RPA)` | Ventanilla de consignación obligatoria para iniciar el trámite y remitirlo al Consejo Departamental. |
| `oposicion:recibir_inscripciones` | Recibir inscripciones y chequear 3 recaudos | `Art. 9 (RCO); Norma 9 y Paso 8 (ICO)` | Recepción de postulaciones, chequeo de constancia de servicio, evaluación de desempeño y notas de postgrado, y presentación al CAD. |
| `disciplina:reportar_falta_leve` | Reportar faltas leves al Rector | `Art. 178 (RPA)` | Remisión al Rector de comunicación documentada sobre faltas leves ocurridas en su área. |

---

### 3.4 Coordinador de Proyecto de Carrera

Autoridad curricular habilitada expresamente junto al Jefe de Área y al Jefe de Departamento para denunciar faltas leves del personal docente.

- **Identificador de rol:** `ROLE_COORD_PROYECTO_CARRERA`
- **Base normativa:** `Art. 178 del RPA` (y referencia operativa en `Art. 145 PU`).
- **Alcance de datos:** Exclusivo sobre incidencias disciplinarias leves ocurridas en su proyecto de carrera.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `disciplina:reportar_falta_leve` | Reportar faltas leves al Rector | `Art. 178 (RPA)` | Envío formal al Rector de comunicación y documentación probatoria sobre faltas leves dentro del proyecto de carrera. |

---

### 3.5 Unidad de Publicaciones Periódicas

Dependencia receptora obligatoria del depósito paralelo editorial posterior a la aprobación de todo trabajo de ascenso (`deposito_trabajo_merito` con `instancia.tipo = UNIDAD_PUBLICACIONES`).

- **Identificador de rol:** `ROLE_UNIDAD_PUBLICACIONES`
- **Base normativa:** `Art. 70 del RPA`.
- **Alcance de datos:** Limitado al registro y validación documental de depósitos de trabajos de ascenso aprobados.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `ascenso:recibir_deposito_upp` | Recibir depósito editorial y emitir constancia | `Art. 70 (RPA)` | Recepción de **1 ejemplar impreso encuadernado + 1 copia digitalizada** en `<= 15 días continuos` y emisión del comprobante para verificación del Jefe de Departamento. |

---

## 4. Órganos colegiados y autoridades académicas

### 4.1 Consejo Académico (CA)

Órgano colegiado intermedio encargado de autorizar aperturas de concurso, designar jurados y presidentes, conocer votos salvados y rechazos razonados, resolver impugnaciones por vicios de forma y tramitar traslados y reincorporaciones.

- **Identificador de rol:** `ROLE_CONSEJO_ACADEMICO`
- **Base normativa:** `Arts. 11–14, 20, 34–35, 38, 41, 46, 48, 58, 61, 66–68, 73–76, 83–86 y 93 del RPA`; `Arts. 2, 19, 21–23 del RCO`; `Pasos 3, 10 y 13 del ICO`.
- **Alcance de datos:** Institucional sobre todos los expedientes académicos elevados por los departamentos.

En el flujo ordinario de ascenso (`RPA 2022`), el Consejo Académico **no vota ni aprueba el ascenso en Fase 6** (en el `RPA 2022` el veredicto lo emite el jurado, `Art. 66`, y el VRA eleva directamente al CU, `Art. 71`): tras designar jurado (`<= 30 días hábiles` desde la consignación del trabajo ante la jefatura departamental, `Art. 58`), solo vuelve a intervenir si el jurado salva voto (`<= 3 d.h.`, `Art. 66 PU`), consigna veredicto razonado de rechazo (`<= 15 d.c.`, `Art. 67`), se interpone reclamo por vicios de procedimiento (`Art. 67 PU`) o corresponde ratificar o designar nuevo jurado ante segundo intento (`Art. 68 PU`).

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de decisión colegiada firmada en `solicitud_intervencion_humana` combinada con el permiso decisorio de la etapa. |
| `oposicion:autorizar_apertura` | Aprobar apertura de Concurso de Oposición | `Art. 38 (RPA); Paso 3 (ICO)` | Votación de apertura propuesta por Jefe de Departamento y autorizada por el CAD. |
| `jurado:designar` | Designar jurados y Presidente del Jurado | `Arts. 48, 58, 61 (RPA); Art. 19 (RCO); Paso 10 (ICO)` | Designación formal (`<= 30 d.h.` en ascenso; parámetro supletorio de `30 d.h.` en oposición `[extensión operativa]`). |
| `jurado:ratificar_o_reemplazar` | Ratificar o designar nuevo jurado tras rechazo | `Art. 68, PU (RPA)` | Decisión colegiada ante consignación de nuevo trabajo en `<= 6 meses`, según su contenido. |
| `jurado:designar_suplente` | Designar jurado suplente por inasistencia justificada | `Art. 21 (RCO); Norma 21 (ICO)` `[extensión operativa]` | Reemplazo cuando un integrante justifica causal del `Art. 21 RCO` / `Norma 21 ICO`. |
| `veredicto:recibir_rechazo_voto` | Recibir voto salvado y rechazo razonado | `Arts. 66 PU y 67 (RPA); Art. 23 PU (RCO)` | Recepción de original del acta en oposición (`Paso 13 ICO`), voto salvado (`<= 3 d.h.`) y rechazo de ascenso (`<= 15 d.c.`). |
| `veredicto:resolver_impugnacion` | Resolver recursos por vicios de procedimiento | `Art. 67 PU (RPA); Art. 22 PU (RCO)` | Resolución sobre nulidad y repetición del acto ante vicios formales (`3 d.h.`; ver nota `ICO Norma 22`). |
| `desempeno:conocer_ponderar` | Conocer informes anuales y fijar ponderación | `Arts. 83 y 84 (RPA)` | Revisión de informes anuales elevados por el CAD y fijación conjunta con el CU de los criterios de ponderación. |
| `desempeno:opinar_remocion` | Opinar sobre remoción por índice bajo | `Art. 86 (RPA)` | Emisión de opinión previa a la decisión del CU cuando el índice persiste `< 7,5` tras observación. |
| `escalafon:aprobar_traslado` | Recibir y aprobar traslados y reincorporaciones | `Arts. 34 y 35 (RPA)` | Recepción de los 6 recaudos del aspirante de otra Universidad Nacional (`Art. 35`) y aprobación para elevar al CU. |
| `dedicacion:evaluar_ca` | Evaluar cambio de dedicación | `Arts. 11–14, 93.9 (RPA)` | Aprobación intermedia de cambios de dedicación antes de elevar al CU. |
| `contrato:considerar_renovacion_alta` | Considerar renovación anual y contratación especial | `Arts. 20, 20 P2, 74 y 76 (RPA)` | Evaluación y aprobación previa al CU de contrataciones de personal especial (incluidos asesores y auxiliares) e informes anuales de renovación de octubre. |
| `ingreso:procesar_revocatoria` | Procesar solicitud de revocatoria de ingreso | `Art. 93.4 (RPA)` `[extensión operativa]` | Sustanciación de la solicitud de revocatoria interpuesta dentro de 20 días continuos tras publicación. |

---

### 4.2 Consejo Universitario (CU)

Máxima autoridad colegiada de la UNEG. Sanciona definitivamente ingresos, ascensos, aperturas, recursos contra la Comisión Clasificadora, casos no previstos, separaciones cautelares disciplinarias y contratos administrativos temporales.

- **Identificador de rol:** `ROLE_CONSEJO_UNIVERSITARIO`
- **Base normativa:** `Arts. 11–14, 18 PU, 20, 34–35, 38, 42, 71, 83–86, 93.9, 189 y 201 del RPA`; `Arts. 2, 25 y 26 del RCO`; `Norma 26 y Pasos 5 y 18 del ICO`; `RSI-Ing. Normas 3, 5, 7 y Paso 16`; `MDC Introducción y §2.3`.
- **Alcance de datos:** Acceso institucional de lectura y sanción definitiva sobre todos los expedientes académicos, disciplinarios elevados y administrativos sometidos a su consideración, sin edición directa de recaudos ni actas de jurado.

> [!WARNING]
> **Tensión normativa sobre la fecha de ingreso al escalafón**
>
> El `Art. 42, Parágrafo Único del RPA` y la `Norma 25, Nota del ICO` fijan la fecha de ingreso al escalafón a partir del día en que el aspirante **cumpla con todos los requisitos** exigidos. En contraste, el `Art. 25, Parágrafo Único del RCO` la ubica desde la **aprobación de la defensa** del Trabajo de Mérito, condicionada al cumplimiento de dichos requisitos. SIGMA registra `inscripcion_concurso.fecha_cumplimiento_requisitos` permitiendo trazabilidad documental de la diferencia jurídica hasta que el Consejo Universitario unifique criterio.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de sanción o decisión colegiada firmada en `solicitud_intervencion_humana` combinada con el permiso decisorio de la etapa. |
| `oposicion:sancionar_apertura` | Sancionar apertura de Concurso de Oposición | `Art. 38 (RPA); Paso 5 (ICO)` | Aprobación definitiva de apertura propuesta por Departamento y aprobada por CA. |
| `oposicion:sancionar_nombrar` | Sancionar ingreso y emitir Resolución de nombramiento | `Art. 42 (RPA); Art. 25 (RCO); Norma 26 y Paso 18 (ICO)` | Sanción definitiva del ganador del concurso de oposición y expedición de la Resolución de nombramiento. |
| `ascenso:sancionar_cu` | Sancionar ascensos académicos con vigencia retroactiva | `Art. 71 (RPA)` | Sanción definitiva del ascenso elevado por el Vicerrector Académico; la categoría y remuneración rigen desde la **fecha del acta aprobatoria del jurado**. |
| `clasificadora:resolver_recurso` | Resolver recursos contra la Comisión Clasificadora | `Art. 18, PU (RPA)` | Decisión en última instancia institucional sobre impugnaciones a la ubicación asignada en el escalafón. |
| `reglamento:resolver_no_previsto` | Resolver casos no previstos | `Art. 26 (RCO); Art. 201 (RPA)` | Pronunciamiento normativo del CU ante supuestos no contemplados en los reglamentos (`RESOLUCION_CASO_NO_PREVISTO`). |
| `ingreso:revocar_nombramiento` | Decidir revocatoria de nombramiento irregular | `Arts. 42 y 93.4 (RPA)` `[extensión operativa]` | Resolución definitiva del Consejo Universitario como órgano emisor sobre la revocatoria de nombramientos de ingreso sustanciados por el CA dentro de `20 d.c.`. |
| `desempeno:ponderar_y_remover` | Fijar ponderación y decidir remoción por índice bajo | `Arts. 83, 84 y 86 (RPA)` | Aprobación conjunta con el CA de criterios de ponderación y decisión final de remoción si persiste índice `< 7,5` (oídos CAD y CA; ver antinomia en §5.1). |
| `disciplina:acordar_separacion` | Acordar separación temporal de funciones investigadas | `Art. 189 (RPA)` | Separación cautelar durante averiguación o auto de detención a solicitud del Rector, con reasignación de funciones (el CU **no** decide apelaciones disciplinarias). |
| `escalafon:sancionar_traslado` | Sancionar traslados, reincorporaciones y contratos | `Arts. 20, 34, 35, 74, 76 (RPA)` | Aprobación definitiva de contratos especiales, traslados y reincorporaciones aprobados por el CA. |
| `dedicacion:sancionar_cambio` | Aprobar cambios de dedicación | `Arts. 11–14, 93.9 (RPA)` | Otorgamiento definitivo de cambio de dedicación en el escalafón. |
| `rsi:sancionar_contratado` | Aprobar ingreso temporal o contratado (RSI) | `RSI-Ing. Normas 3, 5, 7 y Paso 16` | Instancia única para aprobar Puntos de Cuenta de ingreso `CONTRATADO` o autorización de pago temporal (`> 3 meses`) mediante Resolución del CU en Gaceta Universitaria. |
| `mdc:sancionar_estructura` | Sancionar estructura y clasificador de cargos | `MDC Introducción y §2.3` `[Borrador v0.0.1]` | Aprobación institucional de la estructura RAC y designaciones directivas de su competencia. |

---

### 4.3 Vicerrector Académico

Preside la Comisión Clasificadora, canaliza los expedientes de oposición hacia la Comisión y el CU, garantiza el cumplimiento de plazos en ascenso, recibe los originales de las actas de ascenso y eleva al CU para sanción definitiva.

- **Identificador de rol:** `ROLE_VICERRECTOR_ACADEMICO`
- **Base normativa:** `Arts. 17, 18 literal c), 37 b), 62, 64, 66, 70 PU y 71 del RPA`; `Art. 25 del RCO`; `Normas 7 b), 25, 26 y Pasos 4, 14 y 17 del ICO`; `RSI-Ing. Norma 8 y Pasos 15–16`.
- **Alcance de datos:** Institucional sobre Comisión Clasificadora, control de plazos de ascenso, expedientes de oposición elevados, solicitudes de ascenso listas para elevar al CU y Puntos de Cuenta adscritos a su despacho. No publica convocatorias de Concurso de Oposición (facultad atribuida al Departamento Académico en el `Paso 6 del ICO`; `Art. 21 del RPA` le asigna únicamente el Concurso de Credenciales, proceso excluido).

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de decisión o elevación firmada en `solicitud_intervencion_humana` combinada con el permiso de la etapa. |
| `clasificadora:presidir` | Convocar y presidir Comisión Clasificadora | `Art. 17 (RPA)` | Convocatoria y dirección de sesiones de los representantes departamentales y profesorales. |
| `clasificadora:gestionar_secretario` | Designar y remover al Secretario de la Comisión | `Art. 17, P2 (RPA)` | Libre nombramiento y remoción del secretario técnico de la Comisión Clasificadora. |
| `oposicion:presentar_apertura_cu` | Presentar solicitud de apertura ante el CU | `Paso 4, Sec. V (ICO)` | Elevación al Consejo Universitario de la apertura aprobada por el CA. |
| `oposicion:gestionar_presupuesto` | Gestionar informe vinculante presupuestario | `Art. 37 b) (RPA); Norma 7 b) (ICO)` `[extensión operativa]` | Requerimiento ante el Departamento de Formulación Presupuestaria para certificar viabilidad financiera del concurso. |
| `oposicion:presentar_clasificadora` | Recibir original de acta y pasar a Clasificadora | `Paso 14, Sec. V (ICO)` | Recepción del acta de veredicto aprobatoria en oposición y presentación ante la Comisión Clasificadora. |
| `oposicion:elevar_cu` | Presentar acta y clasificación ante CA y CU | `Art. 18 c) (RPA); Art. 25 (RCO); Norma 26 y Paso 17 (ICO)` | Elevación formal del expediente completo (acta veredicto y ubicación) para emisión de Resolución definitiva. |
| `ascenso:reasignar_presidencia` | Reasignar Presidencia del jurado de ascenso | `Art. 62 (RPA)` | Ante ausencia justificada del Presidente notificada `>= 15 días continuos` antes de la defensa, designa nuevo Presidente entre los otros 2 principales. |
| `ascenso:vigilar_plazos` | Garantizar cumplimiento de plazos en ascenso | `Art. 64 (RPA)` | Control y exigencia de cumplimiento de los lapsos establecidos en los `Arts. 61, 62 y 63 del RPA`. |
| `ascenso:recibir_acta_elevar_cu` | Recibir acta original y elevar ascenso al CU | `Arts. 66, 70 PU y 71 (RPA)` | Recepción del original del acta de ascenso (`<= 3 d.h.`), recepción del aviso de depósitos del Jefe de Dpto. y elevación al CU en `<= 30 días hábiles`. |
| `rsi:autorizar_punto_cuenta_vra` | Autorizar Punto de Cuenta de su adscripción | `RSI-Ing. Norma 8 y Pasos 15–16` | Autorización de Puntos de Cuenta del personal administrativo u obrero adscrito al Vicerrectorado Académico. |

---

### 4.4 Comisión Clasificadora

Órgano técnico integrado por el Vicerrector Académico (Presidente), un Secretario de libre designación, un representante por cada Departamento designado por su Consejo Departamental y un representante profesoral elegido por el Claustro, con categoría de Agregado o superior y período de dos (2) años con una reelección posible excepto Presidente y Secretario (`Art. 17 del RPA`).

- **Identificador de rol:** `ROLE_COMISION_CLASIFICADORA`
- **Base normativa:** `Arts. 17, 18 literales b), c), d), PU, 31, 33 y 73 PU del RPA`; `Art. 5 del RCO`; `Normas 5, 6, 25 y Pasos 15–16 del ICO`.
- **Alcance de datos:** Institucional para análisis de credenciales, aplicación de baremo de ubicación inicial en ingresos por oposición, clasificación de investigadores/docentes libres y dictamen técnico de traslados o reincorporaciones. Se excluyen los Concursos de Credenciales (`Art. 18 literal a)`).

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de dictamen colegiado firmado en `solicitud_intervencion_humana` combinado con el permiso de la etapa. |
| `clasificadora:evaluar_recaudos` | Evaluar recaudos y méritos de ingreso | `Art. 18 b) (RPA)` | Revisión de títulos de postgrado, equivalencias y años de servicio útil al ingreso ordinario. |
| `clasificadora:ubicar_postveredicto` | Ubicar categoría inicial vía baremo y remitir al VRA | `Art. 18 c) y 28–33 (RPA); Art. 5 (RCO); Norma 25 y Pasos 15–16 (ICO)` | Conocido el veredicto aprobatorio en oposición, determina ubicación (`Instructor`, `Asistente` o `Agregado` — nunca Asociado/Titular por oposición) y remite comunicación al **Vicerrector Académico**. |
| `clasificadora:clasificar_libres` | Determinar categoría de Investigador y Docente Libre | `Art. 73, PU (RPA)` | Asignación de categoría equivalente para personal especial de investigación o docencia libre. |
| `clasificadora:opinar_traslados` | Emitir dictamen técnico sobre traslados y reincorporaciones | `Art. 18 b) y Art. 35 (RPA)` `[extensión operativa]` | Apoyo técnico al Consejo Académico sobre los 6 recaudos presentados para traslado o reincorporación. |

---

### 4.5 Jurado evaluador y presidente del jurado

El tribunal evaluador está sujeto a dos regímenes estrictamente separados mediante `jurado.regimen` (`ASCENSO_RPA` frente a `OPOSICION_RCO`), verificados en la base de datos por triggers que impiden mezclar composición, plazos, distribución de actas y efectos disciplinarios.

- **Identificador de rol:** `ROLE_JURADO` y `ROLE_PRESIDENTE_JURADO`
- **Base normativa:** `Arts. 41, 43, 44, 57–69, 169.11 y 170.9 del RPA`; `Arts. 14–15, 17–25 del RCO`; `Normas 14–15, 17–25 y Pasos 11–13 del ICO`.
- **Alcance de datos:** Acceso estricto únicamente a los expedientes de `trabajo_merito` donde consten como miembros designados. Un jurado asignado a `ASCENSO_RPA` no accede a `OPOSICION_RCO` ni viceversa.

#### Comparativa normativa entre regímenes de jurado y divergencias RCO frente a ICO

Tanto en ascenso como en oposición, el jurado se integra por **3 miembros principales** (más suplentes) ordinarios de categoría igual o superior a la aspirada, de aceptación obligatoria (`Art. 59 RPA`; `Art. 20 RCO`), bajo presidencia designada por el CA (`Art. 61 RPA`, extendida por supletoriedad a oposición `[extensión operativa]`), con exposición pública máxima de **45 minutos** (`Art. 65 RPA`; `Art. 18 RCO`), decisión en un solo acto por mayoría y voto salvado razonado en **3 días hábiles** ante el CA (`Art. 66 PU RPA`; `Art. 23 PU RCO`). Las diferencias críticas son *(observación `[VERIFICAR CON LA UNIVERSIDAD]`: `RCO Art. 4.2` atribuye la designación del jurado al Vicerrectorado Académico, mientras `RCO Art. 19`, `ICO Norma 19 / Paso 10` y `RPA Art. 48` la asignan al Consejo Académico; SIGMA aplica estas últimas)*:

| Aspecto jurídico | Ascenso (`ASCENSO_RPA` — RPA 2022) | Oposición (`OPOSICION_RCO` — RCO `CU-E-03-168`) | Oposición (`OPOSICION_RCO` — ICO `CU-O-04-182`) |
|:---|:---|:---|:---|
| Composición (`RPA Art. 58; RCO Art. 19; ICO Norma 19`) | **Sin Tutor**: 2 principales/suplentes del CA (propuesta CAD) + 1 principal/suplente de **terna del aspirante** (`Art. 58`) | **Profesor-Tutor miembro nato obligatorio** + 2 ordinarios propuestos por CAD; **sin terna** (`Art. 19`; `Art. 41 RPA`) | Igual: Tutor miembro nato + 2 ordinarios propuestos por CAD (`Norma 19`) |
| Plazo de designación por CA | `<= 30 días hábiles` desde consignación ante jefatura departamental (`Art. 58`) | Sin plazo expreso; SIGMA usa `30 días hábiles` `[extensión operativa]` | Sin plazo expreso (`Paso 10`) |
| Impedimentos y recusación | Parentesco 4.ºC/2.ºA, cónyuge/concubino, enemistad manifiesta (`Art. 60`) | Añade **amistad manifiesta** a las causales anteriores (`Art. 20`) | Igual: amistad o enemistad manifiesta (`Norma 20`) |
| Ausencia / inasistencia justificada | Aviso `>= 15 días continuos` al Presidente o al VRA con reasignación de Presidencia (`Art. 62`) | Enfermedad comprobada, fuerza mayor o **funciones de interés público asignadas por el CU** (`Art. 21`) | Igual, ampliando lit. c) a funciones universitarias designadas por **CA o CU** (`Norma 21 c)`) |
| Mejoras previas a defensa | Devolución `30 días continuos`; nueva convocatoria en `1 mes` (`Art. 63`) | Sugerencia previa al veredicto; defensa `1 mes` después (`Art. 41 RPA`) | Se remite al RPA |
| Ejemplares y original del acta | **3 actas** (`<= 3 d.h.`): **VRA (original)**, aspirante, Presidente (`Art. 66`) | **4 actas**: **CA (original)**, Dpto. Académico, aspirante, Presidente (`Art. 23`); Pres. remite expediente al VRA (`Art. 25`) | Igual: 4 actas (`Norma 23, Paso 13`) y VRA recibe original (`Paso 14`) |
| Impugnación de forma (`3 d.h.`) | Ante **Consejo Académico** (`Art. 67 PU`); rechazo razonado en `<= 15 d.c.` (`Art. 67`) | Ante **Consejo Académico** desde acto público (`Art. 22 PU`) | Ante **Departamento Académico** (`Norma 22 Nota`) |
| Consecuencia del rechazo | Derecho a nuevo trabajo en `<= 6 meses`; **2.º rechazo = Falta Grave** (`Arts. 68–69`) | Reprobación = **Falta Grave** (`Art. 24`; `Arts. 43 y 170.9 RPA`) | Rechazo = **Falta Muy Grave** (`Norma 24`; `Arts. 44 y 169.11 RPA`) |

> [!WARNING]
> **Antinomia disciplinaria no automatizada en reprobación de Concurso de Oposición**
>
> Existe una contradicción directa no resuelta entre `Art. 24 del RCO` / `Arts. 43 y 170.9 del RPA` (califican la reprobación del trabajo de mérito como **falta grave**, sancionable con suspensión) y la `Norma 24 del ICO` / `Arts. 44 y 169.11 del RPA` (califican el rechazo o reprobación como **falta muy grave**, causal de destitución con notificación a las demás Instituciones de Educación Superior del país según `Art. 172 a) y P1`). **Criterio provisional `[VERIFICAR CON LA UNIVERSIDAD]`:** para alertas no sancionatorias en SIGMA se adopta provisionalmente la calificación de **falta grave** (`RPA Arts. 43 y 170.9`; `RCO Art. 24`), prohibiendo ejecutar sanciones o inhabilitaciones automáticas hasta que el Consejo Universitario unifique criterio frente a `ICO Norma 24` y `RPA Arts. 44 y 169.11`.

**Acciones y permisos en el sistema**

| Régimen | Código | Acción / Permiso | Fundamento normativo | Rol | Detalle operativo en SIGMA |
|:---|:---|:---|:---|:---:|:---|
| Común | `jurado:acceder_trabajo` | Acceder al trabajo digitalizado | `Arts. 48, 54 (RPA); Arts. 10–18 (RCO)` | Ambos | Descarga y lectura segura del documento PDF y su huella SHA-256. |
| Común | `jurado:evaluar_defensa` | Evaluar defensa pública (`<= 45 min`) | `Art. 65 (RPA); Art. 18 (RCO); Norma 18 (ICO)` | Ambos | Registro de asistencia, verificación de exposición oral resumida y preguntas. |
| Común | `jurado:emitir_veredicto` | Emitir veredicto por mayoría | `Arts. 66–67 (RPA); Art. 22 (RCO); Norma 22 (ICO)` | Ambos | Votación en un solo acto; en oposición exige razonamiento y cita expresa de artículos (`razonamiento` y `articulos_normativos_citados`) tanto en `APROBADO` como en `RECHAZADO` (`fn_validate_veredicto_oposicion_citas`). BD guarda `APROBADO` o `RECHAZADO`. |
| Común | `jurado:salvar_voto` | Cargar voto salvado razonado (`<= 3 d.h.`) | `Art. 66 PU (RPA); Art. 23 PU (RCO)` | Ambos | Consignación escrita del disenso ante el Consejo Académico en el acta o dentro de los `3 d.h.` posteriores a la defensa (`voto_jurado`, `ck_voto_salvado_motivado`). |
| Común | `jurado:declarar_impedimento` | Declarar impedimento o inhibición | `Art. 60 (RPA); Art. 20 (RCO); Norma 20 (ICO)` | Ambos | Registro en `impedimento_persona`; incluye amistad manifiesta solo en oposición. |
| Común | `jurado:notificar_imposibilidad` | Reportar imposibilidad o inasistencia justificada | `Art. 62 (RPA); Art. 21 (RCO); Norma 21 (ICO)` | Ambos | En ascenso: `IMPOSIBILIDAD_JUSTIFICADA_ASCENSO` (`>= 15 d.c.`) al `PRESIDENTE_JURADO` o `VICERRECTORADO_ACADEMICO`. En oposición: `ENFERMEDAD_COMPROBADA`, `FUERZA_MAYOR` o `FUNCIONES_INTERES_PUBLICO_O_UNIVERSITARIAS` (CU en `RCO Art. 21.3`; CA o CU en `ICO Norma 21 c)`). |
| Ascenso | `ascenso:fijar_defensa` | Fijar cronograma y defensa (`1 sem.` + `<= 2 m`) | `Art. 61 (RPA)` | Presidente | Fija fecha (`fecha_fijacion_cronograma`) y publica aviso al menos 1 semana antes, dentro de los 2 meses tras la entrega. |
| Ascenso | `ascenso:devolver_mejoras` | Devolver trabajo para mejoras (`30 d.c.`) | `Art. 63 (RPA)` | Ambos | Registra observaciones escritas y activa contador de 30 días continuos. |
| Ascenso | `ascenso:reconvocar_defensa` | Reconvocar acto público tras mejoras (`1 mes`) | `Art. 63 (RPA)` | Presidente | Programa la 2.ª convocatoria dentro del mes siguiente a la fecha de la primera convocatoria (`Art. 63 RPA`). |
| Ascenso | `ascenso:remitir_actas` | Remitir acta original al VRA y rechazo al CA | `Arts. 66 y 67 (RPA)` | Presidente | Remite original al **VRA** en `<= 3 d.h.` (`Art. 66`) o acta razonada de rechazo al **CA** en `<= 15 d.c.` (`Art. 67`). |
| Oposición | `oposicion:verificar_admisibilidad` | Verificar modalidad, APA y exclusiones previas | `Arts. 14, 15, 17 (RCO); Normas 14, 15, 17 (ICO)` | Ambos | Valida `enfoque_metodologico` (`DOCUMENTAL`, `CAMPO`, `EXPERIMENTAL`, `PROYECTO_FACTIBLE`, `MIXTO_OTRO`), `cumple_normas_apa` y ausencia de proyecto obligatorio sin deslinde, coautoría sin deslinde o reproducción previa (`INADMITIDO_ADMISIBILIDAD`). |
| Oposición | `oposicion:sugerir_mejoras` | Sugerir mejoras previas (`1 mes`) | `Art. 41 (RPA)` | Ambos | Observaciones previas al veredicto; defensa reprogramada 1 mes después. |
| Oposición | `oposicion:fijar_defensa` | Fijar fecha y hora de defensa pública | `Art. 61 (RPA)` `[extensión operativa]` | Presidente | Coordinación de fecha y recinto de defensa pública dentro del cronograma del CAD. |
| Oposición | `oposicion:remitir_expediente_vra` | Distribuir 4 actas y remitir expediente al VRA | `Arts. 23 y 25 (RCO); Paso 13 (ICO)` | Presidente | Entrega original al CA y copias a Dpto., aspirante y Presidente; remite expediente al **Vicerrectorado Académico** (`fecha_remision_expediente_vra`). |

---

## 5. Rector e instancias disciplinarias

El Rector ejerce la máxima autoridad ejecutiva administrativa (`RSI` y `MDC`) y la potestad sancionatoria disciplinaria de primera instancia en el `Capítulo XIII del RPA`, articulada con el Instructor de Averiguación, Consultoría Jurídica y el Consejo de Apelaciones.

### 5.1 Rector (autoridad ejecutiva y disciplinaria)

Autoriza los ingresos administrativos u obreros de carácter fijo y suplencias breves, refrenda resoluciones colegiadas y sustancia o decide los procedimientos disciplinarios conforme al RPA.

- **Identificador de rol:** `ROLE_RECTOR`
- **Base normativa:** `Arts. 86, 168–196 del RPA`; `RSI-Recl. Norma 7`; `RSI-Ing. Normas 4, 5, 6, 8, 9 y Pasos 15–16`; `MDC §2.3`.
- **Alcance de datos:** Institucional sobre expedientes disciplinarios docentes, nombramientos ejecutivos administrativos u obreros y Puntos de Cuenta adscritos al Rectorado.

En materia disciplinaria (`Arts. 168–196 del RPA`), el reglamento tipifica **12 faltas muy graves** (`Art. 169`, sancionadas con destitución y notificación a las demás Instituciones de Educación Superior del país según `Art. 172 a) y P1`), **10 faltas graves** (`Art. 170`, sancionadas con suspensión e inhabilitación temporal para cargos directivos, administrativos o de representación profesoral según `Art. 172 b) y P2`) y **2 faltas leves** (`Art. 171`, sancionadas con amonestación verbal o escrita según `Art. 172 c)`). La renuncia del profesor no interrumpe el procedimiento (`Art. 173 PU`), y la acción disciplinaria prescribe al año de la denuncia formal, salvo faltas contra el patrimonio nacional que son imprescriptibles (`Art. 174`).

La frontera entre faltas leves y graves o muy graves se resuelve expresamente en el `Art. 178, Parágrafo Único del RPA`: si tras oír al profesor la falta requiere una sanción superior a la amonestación, el Rector ordena instruir expediente formal (`Arts. 177, 179–186`). Toda sanción impuesta se hace efectiva desde su notificación (`Art. 187`); si conviene apartar cautelarmente al investigado durante la averiguación o ante auto de detención, el Rector solicita dicha separación temporal al Consejo Universitario (`Art. 189`), no existiendo suspensión cautelar unilateral por vía administrativa.

> [!WARNING]
> **Antinomia no automatizada: remoción por índice bajo (Art. 86) frente a suspensión (Arts. 170.2 y 172 b)**
>
> El `Art. 86 del RPA` dispone que la remoción por índice inferior a `7,5` tras el año de observación la decide el Consejo Universitario (oídos CAD y CA) y la expide el Rector. En cambio, el `Art. 170.2` tipifica esa misma conducta como falta grave sancionada por el Rector con suspensión (`Arts. 172 b) y 177`). Asimismo, la instrucción procesal disciplinaria (`Arts. 179–191`) cursa fuera de SIGMA (`estado = EN_INSTRUCCION` en [sigma-datamodel.dbml](./sigma-datamodel.dbml)), por lo que SIGMA no automatiza sanciones ni remociones por esta causal sin acto humano firme.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:exceptuar_seleccion` | Exceptuar selección para asesores y cargos especiales | `RSI-Recl. Norma 7; MDC §2.3` | Habilita `exceptuado_fases_seleccion_rectoral` para cargos administrativos de libre nombramiento o sola aprobación rectoral. **Nota normativa:** no aplica a la figura académica `ASESOR_ACADEMICO` (`Art. 74 RPA`, sujeta a autorización de CA y CU). |
| `rsi:autorizar_punto_cuenta_rect` | Autorizar Punto de Cuenta del Rectorado | `RSI-Ing. Norma 8 y Pasos 15–16` | Autoriza Puntos de Cuenta de personal administrativo u obrero adscrito al despacho rectoral. |
| `rsi:aprobar_ingreso_fijo` | Autorizar ingreso fijo y emitir Resolución Rectoral | `RSI-Ing. Normas 4, 5 y 6` | Potestad exclusiva para designaciones `FIJO` administrativas u obreras mediante Resolución Rectoral en Gaceta. |
| `rsi:aprobar_suplencia_corta` | Autorizar suplencia o eventualidad `<= 3 meses` | `RSI-Ing. Norma 9` | Autoriza directamente el Punto de Cuenta como autorización de pago para `SUPLENTE_EVENTUAL` `<= 3` meses, sin Resolución ni paso por CU. |
| `hitl:responder_intervencion` | Responder compuertas HITL asignadas | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de acto rectoral firmado en `solicitud_intervencion_humana` combinado con el permiso de la etapa. |
| `academico:refrendar_resolucion` | Refrendar resoluciones de ingreso y ascenso | `Ley de Universidades` `[extensión operativa sobre Arts. 42 y 71 RPA]` | Firma ejecutiva como Rector-Presidente del CU sobre las resoluciones sancionadas por el Consejo Universitario. |
| `disciplina:ordenar_apertura` | Ordenar apertura de averiguación (`<= 15 d.h.`) | `Art. 179 (RPA)` | Apertura de oficio, por denuncia o solicitud motivada dentro de los 15 días hábiles siguientes al conocimiento del hecho. |
| `disciplina:designar_instructor` | Designar Instructor de Averiguación | `Art. 180 (RPA)` | Nombramiento de profesor ordinario para sustanciar faltas graves o muy graves. |
| `disciplina:solicitar_separacion` | Solicitar al CU separación temporal cautelar | `Art. 189 (RPA)` | Solicitud motivada al CU para separar temporalmente al investigado de funciones afines al hecho y reasignarle otras. |
| `disciplina:sancionar_leve` | Sancionar faltas leves (`3d` + `3 d.h.`) o escalar | `Arts. 172 c) y 178 PU (RPA)` | Amonestación verbal o escrita tras denuncia de Jefe de Área, Coordinador de Carrera o Jefe de Departamento (3 días para descargos y 3 d.h. para decidir), o apertura de expediente si amerita sanción mayor. |
| `disciplina:sancionar_grave` | Registrar sanción por falta grave o muy grave (`<= 15 d.h.`) | `Arts. 172 a)–b), 177 y 186 (RPA)` | Registro de suspensión o destitución impuesta dentro de los 15 d.h. tras recibir el expediente e informe de Consultoría Jurídica. |
| `disciplina:decidir_reconsideracion` | Decidir recurso de reconsideración (`15d` / `15 d.h.`) | `Arts. 187 y 190 (RPA)` | Recepción del recurso interpuesto en 15 días y decisión en 15 d.h., sin suspender la ejecución inmediata de la sanción. |
| `desempeno:expedir_remocion` | Expedir remoción ordenada por el CU | `Art. 86 (RPA)` | Ejecución formal del acto de remoción acordado por el CU cuando persiste índice `< 7,5`. |

---

### 5.2 Instructor de averiguación

Profesor ordinario designado por el Rector (cargo irrenunciable salvo causales legales de inhibición o recusación de la LOPA, `Art. 180 PU del RPA`). En el RPA recibe el nombre de «Instructor»; SIGMA añade «de Averiguación» para diferenciarlo de la categoría inicial del escalafón (`Art. 5`). Su actividad se desarrolla fuera del flujo automatizado de SIGMA (`estado = EN_INSTRUCCION`), registrando únicamente hitos y resultados cuando corresponda.

- **Identificador de rol:** `ROLE_INSTRUCTOR_AVERIGUACION`
- **Base normativa:** `Arts. 180–185, 192 y 193 del RPA`.
- **Alcance de datos:** Exclusivo sobre los expedientes disciplinarios asignados para sustanciación externa.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `disciplina:sustanciar_sumario` | Abrir período de averiguación (`30 d.h.`) | `Art. 180 (RPA)` | Registro de apertura (30 días hábiles prorrogables una vez) o registro de inhibición o recusación bajo LOPA (`Art. 180 PU`). |
| `disciplina:formular_cargos` | Elaborar expediente y notificar cargos (`8 d.h.`) | `Arts. 181, 182, 192 y 193 (RPA)` | Registro de cargos y notificación personal o mediante 3 carteles en 15 d.h., con lapso de 8 días hábiles para contestar. |
| `disciplina:evacuar_pruebas` | Abrir lapso probatorio (`8 d.h.`) y evaluar defensas | `Arts. 183 y 184 (RPA)` | Recepción de descargos, negativa motivada de diligencias si procede (`Art. 183`) y control del lapso probatorio de 8 d.h. prorrogable una vez. |
| `disciplina:proponer_responsabilidad` | Formular propuesta (`<= 10 d.h.`) y remitir a Consultoría | `Art. 185 (RPA)` | Registro de propuesta fundamentada y envío del expediente a Consultoría Jurídica dentro de 10 d.h. tras vencer pruebas. |

---

### 5.3 Consultoría Jurídica

Órgano asesor jurídico que coopera en la instrucción del expediente y emite informe legal preceptivo antes de la decisión definitiva del Rector.

- **Identificador de rol:** `ROLE_CONSULTORIA_JURIDICA`
- **Base normativa:** `Arts. 179 y 185 del RPA`.
- **Alcance de datos:** Lectura e informe técnico únicamente sobre los expedientes disciplinarios sometidos a su opinión.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `disciplina:cooperar_instruccion` | Cooperar y auditar expediente en instrucción | `Art. 179 (RPA)` | Acompañamiento jurídico y consulta de piezas del expediente durante la sustanciación externa. |
| `disciplina:emitir_informe_legal` | Emitir informe jurídico (`<= 15 d.h.`) y remitir al Rector | `Art. 185 (RPA)` | Registro del dictamen jurídico dentro de los 15 días hábiles desde la recepción y traslado del expediente al Rector. |

---

### 5.4 Consejo de Apelaciones

Órgano colegiado autónomo distinto del Consejo Universitario que agota la vía administrativa sobre recursos contra sanciones impuestas por el Rector (incluyendo sanciones por faltas leves del `Art. 178`).

- **Identificador de rol:** `ROLE_CONSEJO_APELACIONES`
- **Base normativa:** `Arts. 178, 188, 191 y 196 del RPA`.
- **Alcance de datos:** Lectura de expedientes sancionatorios apelados y archivo de copias de resoluciones sancionatorias.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `disciplina:recibir_apelacion` | Recibir recurso de apelación (`<= 5 d.h.`) | `Art. 191 (RPA)` | Acceso al expediente apelado dentro de los 5 días hábiles posteriores a la notificación de improcedencia de reconsideración. |
| `disciplina:resolver_apelacion` | Confirmar, modificar o revocar sanción | `Arts. 178 y 188 (RPA)` | Registro de la decisión administrativa definitiva sobre sanciones disciplinarias del Rector. |
| `disciplina:archivar_copia_sancion` | Recibir copia de resolución sancionatoria | `Art. 196 (RPA)` | Recepción de la copia remitida por la Coordinación de Recursos Humanos (Dirección de Personal) para control del órgano. |

---

## 6. Carrera administrativa, técnica y obrera (RSI y MDC)

La cobertura de plazas vacantes o nuevas en el Registro de Asignación de Cargos (`RAC`) y la promoción interna del personal administrativo, técnico y obrero se rigen por los tres manuales **RSI** (`Res. CU-O-04-196`, 13-03-2006) —vigentes por resolución del Consejo Universitario— y por el clasificador técnico **MDC** (`Borrador v0.0.1`, 2026).

La operación completa está sujeta a plazos perentorios monitoreados por el agente `GESTOR_DE_PLAZOS` en [sigma-datamodel.dbml](./sigma-datamodel.dbml):

| Hito del procedimiento RSI | Plazo reglamentario | Norma aplicable |
|:---|:---:|:---|
| Proceso completo de reclutamiento y selección desde recepción de solicitud | `<= 8 días hábiles` | `RSI-Sel. Norma 12` |
| Envío de preseleccionados a unidad solicitante y devolución de CV por supervisor | Mismo día de la entrevista | `RSI-Sel. Normas 9 y 10` |
| Aplicación de pruebas psicotécnicas y exámenes médicos pre-empleo | `<= 6 días hábiles` tras selección | `RSI-Recl. Norma 10; RSI-Ing. Paso 3` |
| Verificación de referencias y resultados médicos | `<= 7 días hábiles` tras pruebas | `RSI-Recl. Norma 11` |
| Elaboración del Punto de Cuenta de ingreso tras culminar reclutamiento | `<= 2 días hábiles` | `RSI-Ing. Norma 14` |
| Suplencia o eventualidad autorizada solo con Punto de Cuenta rectoral | `<= 3 meses` | `RSI-Ing. Norma 9` |
| Período de prueba obligatorio al ingreso institucional | `3 meses` | `RSI-Ing. Norma 13` |

> [!WARNING]
> **Bifurcación decisoria en Ingreso (RSI-Ing. Normas 3–9 frente a Paso 16)**
>
> Aunque el `Paso 16 de RSI-Ing.` resume la elevación general del Punto de Cuenta al Consejo Universitario, las `Normas 3 a 9` establecen cuatro rutas excluyentes aplicadas en `punto_cuenta` (`ck_punto_cuenta_enrutamiento_exclusivo` en `D09`) según `condicion_ingreso` y `duracion_suplencia_meses` (`decimal(4,2)`): (1) `FIJO` lo aprueba únicamente el **Rector** mediante Resolución Rectoral (`Normas 4 y 6`); (2) `CONTRATADO` lo aprueba únicamente el **Consejo Universitario** mediante Resolución del CU (`Normas 3 y 7`); (3) `SUPLENTE_EVENTUAL` que no exceda de `3` meses (`0 < duracion_suplencia_meses <= 3,00`, incluyendo fracciones inferiores a un mes) lo autoriza directamente el **Rector** mediante Punto de Cuenta sin generar Resolución (`Norma 9`); y (4) `SUPLENTE_EVENTUAL` superior a `3` meses (`> 3,00`) lo aprueba el **Consejo Universitario** mediante Resolución del CU (`Norma 3`). **Criterio provisional `[VERIFICAR CON LA UNIVERSIDAD]`:** prevalece la diferenciación expresa de `Normas 3–9` frente a la síntesis del `Paso 16`.

<details>
<summary>Notas técnicas de vigencia y consistencia interna entre RSI y MDC v0.0.1</summary>

- **Contradicción RSI-Sel. Norma 7 frente a Paso 25 `[VERIFICAR CON LA UNIVERSIDAD]`:** la `Norma 7` ordena archivar a los rechazados en entrevista en el «registro no elegible» (`NO_ELEGIBLE`), mientras el `Paso 25` dice «Registros Elegibles». SIGMA aplica las `Normas 6 y 7`: sobrecalificados a `ELEGIBLE_INGRESO` y rechazados a `NO_ELEGIBLE` (con derecho a entrega ante reclamo).
- **Tensión RSI-Sel. Norma 11 frente a Paso 16 `[VERIFICAR CON LA UNIVERSIDAD]`:** la `Norma 11` exige notificación oportuna mediante **comunicación escrita**, mientras el `Paso 16` indica comunicar **verbalmente**. SIGMA exige notificación escrita complementada por aviso verbal.
- **Firmante en RSI-Sel. Paso 13 y errata de Paso 6:** quien firma el formulario «Selección de Personal» en el `Paso 13` es el Supervisor de la unidad solicitante (el acuse digital del candidato es `[extensión operativa]`). Además, el texto impreso original de `RSI-Sel.` omite el número «Paso 6» y salta del 5 al 7.
- **Estatus del MDC v0.0.1 y escala de desempeño administrativo `[VERIFICAR CON LA UNIVERSIDAD]`:** el MDC es un borrador técnico pendiente de sanción por el CU (`319` cargos regulares en `59` grupos en `§2.1` más `9` transitorios en `§2.2` = `328` códigos únicos, mientras `§3.3` declara `329` fichas y está en blanco). `D09` incorpora ya las cuatro escalas de `MDC §4.1.5` en `tramo_tabulador_ccu` (`APOYO`, `TECNICO`, `PROFESIONAL` y `SUPERVISION_JEFATURA`) y el mapeo `nivel_tabulador_salarial.nivel_equivalente_cuadro` (`1–9` frente al Tabulador CCU `1–15`), mantiene marcados los Grupos 31 (Citotecnología) y 58 (Agropecuario) como `[NO PUBLICADO POR LA ULA]`, y parametriza `evaluacion_desempeno_administrativo.escala_maxima` (`[extensión operativa]`) al no existir escala numérica fija en RSI/MDC.
- **Sincronización con `sigma-datamodel.dbml` y fases de despliegue:** todos los drifts previos del modelo de datos están cerrados en `D09` (`104` tablas, `101` enums, `158` CHECKs validados sin referencias rotas). El **Sprint 0 (MVP Académico)** opera sobre los módulos `m01–m07` y `m10`, mientras los módulos administrativos y obreros (`m08–m09`) quedan preparados para **Fase 2** tras la sanción definitiva del `MDC` por el CU y la redacción de su backlog de épicas.
- **Cobertura complementaria LOTTT, LEFP y CCU:** permanecen fuera de automatización monetaria las escalas salariales actuales, el clasificador de oficios obreros y el régimen disciplinario administrativo u obrero hasta completar la digitalización correspondiente.

</details>

### 6.1 Personal administrativo y técnico

Trabajadores administrativos y técnicos que consultan su cargo en el RAC, navegan las rutas de promoción del MDC y participan en reclutamientos internos preferentes o procesos de selección.

- **Identificador de rol:** `ROLE_PERSONAL_ADMINISTRATIVO`
- **Base normativa:** `RSI (Res. CU-O-04-196)`: `Recl. Normas 3, 5, 6, 8–11 y Pasos 11–11.4, 19–21`; `Sel. Normas 2–8, 11 y Pasos 4, 5, 12, 16, 17, 21`; `Ing. Normas 10, 12, 13 y Pasos 3, 21, 22`; `Reglamento General UNEG (Arts. 10, 11, 102)`; `LEFP (GO N.° 37.522)`; `MDC v0.0.1 [en validación]`.
- **Alcance de datos:** Estricto a su expediente laboral (`empleado_administrativo`, `asignacion_cargo`), evaluaciones de desempeño, candidaturas y registros de elegibles propios, más lectura del catálogo público de cargos y rutas MDC. Por principio de mínimo privilegio, este rol **no** otorga acceso de analista de talento humano ni secretaría de consejos; tales funciones requieren asignación adicional auditable en `usuario_rol`.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `admin:consultar_perfil_rac` | Consultar perfil, plaza RAC y evaluaciones | `RSI-Recl. Norma 8 d)–e); MDC §4.1.3` `[extensión operativa]` | Lectura de posición RAC, código OPSU (`GGCCD`), nivel salarial CCU, asignaciones y evaluaciones. |
| `mdc:consultar_rutas` | Consultar rutas de promoción MDC | `MDC §3.1 y §4.1–4.2` `[Borrador v0.0.1]` | Navegación de transiciones verticales, horizontales y transferencias entre grupos y requisitos Alternativa A o B. |
| `rsi:optar_ascenso_interno` | Optar por ascenso interno preferente | `RSI-Recl. Normas 3 y 8; MDC §4.1.1–4.1.2` | Postulación prioritaria a vacantes RAC evaluando los 5 factores del baremo interno. |
| `rsi:consultar_elegibilidad` | Consultar estado en Registro de Elegibles | `RSI-Recl. Norma 5; RSI-Sel. Normas 2 y 6` `[extensión operativa]` | Lectura de vigencia en `ELEGIBLE_ASCENSO` (exento de preselección inicial, `Sel. Norma 2`) o `ELEGIBLE_INGRESO`. |
| `rsi:consignar_oferta` | Consignar Oferta de Servicios y recaudos | `RSI-Recl. Norma 6, Pasos 20–21; RSI-Sel. Norma 3` | Carga del formulario y documentos básicos obligatorios para habilitar el trámite. |
| `rsi:atender_seleccion_pruebas` | Asistir a pruebas, entrevistas y recibir resultados | `RSI-Recl. Normas 10–11; RSI-Sel. Norma 11; RSI-Ing. Paso 3` | Consulta de citaciones (preselección, psicotécnicos, entrevista con Supervisor, oferta salarial, entrevista de ingreso, pre-empleo en `<= 6 d.h.`) y lectura de notificación escrita. |
| `rsi:cargar_soportes_prima` | Aportar soportes de Planilla Técnico/Profesional | `RSI-Ing. Norma 10` | Carga de título TSU o Profesional para liquidación de prima técnica o profesional. |
| `rsi:seguir_induccion_prueba` | Seguimiento de inducción y período de prueba (`3 m`) | `RSI-Ing. Normas 12–13, Pasos 21–22` | Constancia de inducción general (incluyendo LOPCYMAT), prueba de 3 meses y guía para Nómina y parasistemas (`CAUNEG`, `ATAUNEG`, `IPSTUNEG`). |

---

### 6.2 Personal obrero

Trabajadores obreros amparados expresamente en los tres manuales de reclutamiento, selección e ingreso (`Res. CU-O-04-196`), con vínculo hacia el clasificador MDC únicamente en rutas de transferencia autorizadas (por ejemplo hacia Grupo 12 desde `00 Oficios Base` y `11 Obreros / Talleres`). Su tabulador de oficios y cláusulas sindicales permanecen regidos por la LOTTT y su convención colectiva.

- **Identificador de rol:** `ROLE_PERSONAL_OBRERO`
- **Base normativa:** `RSI (Res. CU-O-04-196)` (`Recl. Normas 3, 5, 6, 8–11`; `Sel. Normas 2–8, 11`; `Ing. Normas 3–9, 12, 13 y Pasos 3, 21, 22`); `LOTTT / CCU Obrero`.
- **Alcance de datos:** Limitado a su propio expediente, adscripción a sede, candidaturas y registro de elegibles.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `obrero:consultar_perfil` | Consultar perfil, sede y condición laboral | `RSI-Ing. Normas 3–9; LOTTT / CCU` | Lectura de condición (`FIJO`, `CONTRATADO`, `SUPLENTE_EVENTUAL`), antigüedad y campus de adscripción. |
| `rsi:optar_ascenso_interno` | Optar a vacantes por reclutamiento interno preferente | `RSI-Recl. Normas 3 y 8` | Postulación prioritaria interna a vacantes obreras o transferencias elegibles de oficios. |
| `rsi:consignar_oferta` | Consignar Oferta de Servicios y recaudos básicos | `RSI-Recl. Norma 6, Pasos 20–21; RSI-Sel. Norma 3` | Carga digital de oferta y soportes mínimos exigidos. |
| `rsi:atender_seleccion_pruebas` | Consultar pruebas, entrevistas y notificaciones | `RSI-Recl. Normas 10–11; RSI-Sel. Normas 2, 7, 11; RSI-Ing. Paso 3` | Seguimiento de calendario de entrevistas, pruebas, exámenes pre-empleo y notificaciones escritas (incluyendo reclamo en `NO_ELEGIBLE`). |
| `rsi:seguir_induccion_prueba` | Seguimiento de inducción y prueba (`3 meses`) | `RSI-Ing. Normas 12–13 y Pasos 21–22` | Control de inducción, período de prueba de 3 meses y trámite ante Nómina y parasistemas (`CAUNEG`, `ATAUNEG`, `IPSTUNEG`). |

---

### 6.3 Supervisor de unidad solicitante

Jefe o coordinador inmediato de la dependencia donde existe una vacante o necesidad de nuevo cargo en el RAC.

- **Identificador de rol:** `ROLE_SUPERVISOR_UNIDAD`
- **Base normativa:** `RSI-Recl. Normas 2, 9 y Pasos 1–4`; `RSI-Sel. Norma 10 y Pasos 10–14`; `RSI-Ing. Norma 12`; `MDC §3.1 Bloque 3 y §4.1.3`.
- **Alcance de datos:** Exclusivo sobre plazas RAC, solicitudes de personal, ternas de selección y evaluaciones de desempeño de su unidad organizativa (`UNIDAD_SOLICITANTE`).

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:verificar_vacante_rac` | Evaluar disponibilidad de cargos y presupuesto | `RSI-Recl. Paso 1` | Verificación conjunta con Dirección de Personal y Formulación Presupuestaria antes de pedir cobertura. |
| `rsi:solicitar_personal` | Emitir y firmar Solicitud de Personal | `RSI-Recl. Normas 2, 8 y Pasos 2–4` | Creación de solicitud formal de cobertura de vacante o cargo nuevo y archivo de acuse de recibo. |
| `rsi:entrevistar_terna` | Analizar terna y aplicar entrevista de selección | `RSI-Sel. Pasos 10–12` | Revisión de currículos preseleccionados remitidos el mismo día y conducción de la entrevista de selección. |
| `rsi:seleccionar_ganador` | Decidir ganador y firmar «Selección de Personal» | `RSI-Recl. Norma 9; RSI-Sel. Norma 10 y Pasos 13–14` | Decisión entre `>= 2` internos elegibles o en terna, firma del formulario y devolución del CV el mismo día al Jefe de Selección. |
| `rsi:impartir_induccion_cargo` | Impartir inducción específica del cargo | `RSI-Ing. Norma 12` | Registro de orientación al nuevo trabajador sobre organización, jerarquía, deberes y manual de cargos. |
| `desempeno:evaluar_admin` | Evaluar desempeño administrativo o técnico | `RSI-Recl. Norma 8 d); MDC §4.1.3` | Registro de evaluación periódica del personal supervisado en `evaluacion_desempeno_administrativo` (sin autoevaluación). |

---

### 6.4 Dirección de Personal

Órgano rector operativo de talento humano adscrito al Vicerrectorado Administrativo. En la estructura normativa de la UNEG, **Dirección de Personal** (denominación en `RSI`, `MDC` y distribución de `Res. CU-O-11-249`) se asume equivalente a la **Coordinación de Recursos Humanos** mencionada en los `Arts. 192 y 196 del RPA` (`[extensión operativa]`; el RPA no declara expresamente la equivalencia).

- **Identificador de rol:** `ROLE_DIRECCION_PERSONAL`
- **Base normativa:** `RSI-Recl. Norma 1 y Pasos 1, 5, 6`; `RSI-Sel. Norma 1 y Pasos 1, 20–22`; `RSI-Ing. Normas 1, 8, 12 y Pasos 1, 10, 15, 20–22`; `MDC Introducción y §3.1`; `Arts. 192.2 y 196 del RPA`.
- **Alcance de datos:** Institucional sobre expedientes del personal académico y administrativo u obrero, RAC, Puntos de Cuenta, resoluciones de ingreso y clasificador MDC.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:recibir_tramitar_solicitud` | Verificar RAC, recibir solicitud y activar plazo | `RSI-Recl. Pasos 1, 5 y 6; RSI-Sel. Norma 12` | Validación conjunta de plaza, firma de acuse (inicia contador de 8 d.h.) y remisión al Jefe de Selección. |
| `rsi:entrevistar_ingreso` | Supervisar preselección y hacer Entrevista de Ingreso | `RSI-Sel. Pasos 1, 20–22` | Corroboración de CV, conducción de Entrevista de Ingreso y devolución al Jefe de Selección. |
| `rsi:cursar_punto_cuenta` | Remitir Punto de Cuenta a Presupuesto y Autoridad | `RSI-Ing. Norma 8 y Pasos 1, 10, 15` | Traslado del Punto de Cuenta (y traspaso) a Formulación Presupuestaria y luego a la máxima autoridad de adscripción. |
| `rsi:archivar_inducir_nomina` | Archivar expediente, inducción general y alta Nómina | `RSI-Ing. Norma 12 y Pasos 20–22` | Archivo permanente tras Resolución, inducción general, entrega de tríptico y notificación para Nómina y parasistemas (`CAUNEG`, `ATAUNEG`, `IPSTUNEG`). |
| `mdc:coaprobar_fichas` | Co-aprobar fichas descriptivas del MDC | `MDC §3.1 Control Documental` `[Borrador v0.0.1]` | Aprobación institucional conjunta con DPEI de nuevas clases de cargo y rutas de promoción. |
| `disciplina:custodiar_domicilio_sancion` | Custodiar domicilios, archivar sanciones y avisar CA | `Arts. 192.2 y 196 (RPA)` | Provisión de domicilio de habitación para notificaciones, archivo de sanciones en expediente y envío de copia al Consejo de Apelaciones. |
| `antiguedad:mantener_situaciones` | Mantener datos históricos de situaciones administrativas | `Arts. 53, 56 y 100–167 (RPA)` | Actualización en `situacion_administrativa` de registros históricos y estados de permisos, comisiones, excedencias y procesos excluidos únicamente para cómputo de antigüedad (`6` años por designación `Art. 165 b)` y `12` años acumulados de excedencia pasiva `Art. 167`). **Restricción estricta:** no autoriza aprobar permisos, conceder licencias, aprobar comisiones ni conceder excedencias en SIGMA; toda modificación retroactiva exige `id_acto_administrativo` u `observacion` justificativa con trazabilidad inmutable `OLD`/`NEW` en `auditoria_cambio`. |

---

### 6.5 Jefe de Selección, Desarrollo y Clasificación

Responsable técnico del departamento ejecutor de los procesos de reclutamiento, selección, clasificación y control de plazos SLA bajo la Dirección de Personal.

- **Identificador de rol:** `ROLE_JEFE_SELECCION_CLASIF`
- **Base normativa:** `RSI-Recl. Normas 1, 3–5, 10, 11 y Pasos 7, 8, 12–17`; `RSI-Sel. Normas 1, 9, 11, 12 y Pasos 3–5, 7–9, 15–19, 23`; `RSI-Ing. Normas 1, 14 y Pasos 1, 2, 4, 8, 9`; `MDC §3.1`.
- **Alcance de datos:** Institucional sobre solicitudes de personal, estrategias de reclutamiento, evaluaciones preselectivas, baremos, Puntos de Cuenta y borradores del MDC (`DPTO_SELECCION_DESARROLLO_CLASIFICACION`).

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:asignar_solicitud` | Verificar Solicitud de Personal y asignar Analista | `RSI-Recl. Pasos 7 y 8` | Control de conformidad inicial y asignación operativa al Analista de Personal. |
| `rsi:gestionar_reclutamiento_ext` | Ejecutar estrategia externa agotado el interno | `RSI-Recl. Normas 3–4 y Pasos 12–17` | Activación de fuentes externas (Fondos de Empleo, Institutos, Asociaciones, Prensa) solo si falla el reclutamiento interno y el Registro de Elegibles. |
| `rsi:preseleccionar_terna` | Aplicar preselección, psicotécnicos y armar terna | `RSI-Sel. Normas 8–9 y Pasos 3–5, 7–9` | Emisión de «Informe de Entrevista de Aspirante», conformación de terna y envío al Supervisor el mismo día. |
| `rsi:notificar_ofertar_sueldo` | Notificar decisión, ofertar sueldo y cursar ingreso | `RSI-Sel. Norma 11 y Pasos 15–19, 23` | Notificación verbal y escrita del resultado, entrevista de oferta salarial, envío del ganador a Dirección de Personal y rechazados al Analista. |
| `rsi:firmar_punto_cuenta` | Determinar condición laboral y firmar Punto de Cuenta | `RSI-Ing. Normas 1, 14 y Pasos 2, 4, 8, 9` | Fijación de condición (`FIJO`, `CONTRATADO`, `SUPLENTE_EVENTUAL`), firma del Punto de Cuenta (`<= 2 d.h.`) y Traspaso Presupuestario hacia Dirección de Personal. |
| `rsi:monitorear_sla` | Controlar plazos de selección, pruebas y referencias | `RSI-Recl. Normas 10–11; RSI-Sel. Norma 12; RSI-Ing. Norma 14` | Seguimiento de tableros de `8 d.h.`, `6 d.h.`, `7 d.h.` y `2 d.h.`. |
| `mdc:revisar_fichas` | Revisar fichas de cargos y rutas de promoción | `MDC §3.1` `[Borrador v0.0.1]` | Validación técnica de 2.º nivel previo a aprobación de Dirección de Personal y DPEI. |

---

### 6.6 Analista de personal

Ejecuta el análisis de perfil, verificación de elegibles internos, aplicación del baremo, cotejo documental, gestión de exámenes pre-empleo y elaboración del Punto de Cuenta.

- **Identificador de rol:** `ROLE_ANALISTA_PERSONAL`
- **Base normativa:** `RSI-Recl. Normas 3–6, 8, 10, 11 y Pasos 9–11.4.5, 18–24`; `RSI-Sel. Normas 2–8 y Pasos 1, 2, 24, 25`; `RSI-Ing. Normas 2, 10, 11, 14 y Pasos 3–7`; `MDC §3.1 y §4.1`.
- **Alcance de datos:** Expedientes de solicitudes de personal, candidaturas, registros de elegibles, baremos y mantenimiento técnico de fichas MDC asignados dentro del departamento.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:determinar_perfil` | Determinar requisitos según Descripción de Cargos | `RSI-Recl. Paso 9; MDC §3.1` | Consulta de ficha (`clase_cargo`, `requisito_cargo`, `competencia_cargo`) para fijar perfil de búsqueda. |
| `rsi:evaluar_internos_baremo` | Verificar internos elegibles y calcular baremo | `RSI-Recl. Normas 3, 8 y Pasos 10–11.3; MDC §4.1.3` | Evaluación de los 5 factores del baremo (nivel, clasificación, aptitudes, desempeño UNEG y antigüedad) y exención de fase inicial para `ELEGIBLE_ASCENSO`. |
| `rsi:administrar_elegibles` | Administrar Registro de Elegibles y No Elegibles | `RSI-Recl. Norma 5 y Paso 11.4; RSI-Sel. Normas 6–7, Pasos 24–25` | Mantenimiento de `ELEGIBLE_ASCENSO`, `ELEGIBLE_INGRESO` (sobrecalificados) y `NO_ELEGIBLE` (rechazados en entrevista), o devolución al Jefe si no hay candidatos. |
| `rsi:cotejar_ofertas_externas` | Gestionar Ofertas de Servicios y análisis curricular | `RSI-Recl. Pasos 18–24; RSI-Sel. Normas 3–5, Pasos 1–2` | Cotejo original y copia («copia fiel del original»), rechazo de ofertas incompletas y preselección curricular. |
| `rsi:coordinar_preempleo` | Coordinar pre-empleo, referencias y armar expediente | `RSI-Recl. Normas 10–11; RSI-Ing. Pasos 3 y 5` | Citación a examen médico y prueba psicométrica (`<= 6 d.h.`), verificación de referencias (`<= 7 d.h.`) y armado de expediente. |
| `rsi:elaborar_punto_cuenta` | Elaborar Punto de Cuenta, Planilla TSU/Prof. y Traspaso | `RSI-Ing. Normas 2, 10, 11, 14 y Pasos 4, 6, 7` | Generación del Punto de Cuenta (`<= 2 d.h.`), Planilla de Evaluación Técnico/Profesional y Solicitud de Traspaso Presupuestario. |
| `mdc:elaborar_fichas` | Elaborar y actualizar fichas y rutas MDC | `MDC §3.1` `[Borrador v0.0.1]` | Carga y mantenimiento técnico de los 5 bloques descriptivos, grupos y transiciones de promoción. |

---

### 6.7 Departamento de Formulación Presupuestaria

Unidad responsable de certificar viabilidad financiera en plazas RAC, Puntos de Cuenta, traspasos presupuestarios e informes vinculantes para concursos académicos.

- **Identificador de rol:** `ROLE_FORMULACION_PRESUPUESTO`
- **Base normativa:** `RSI-Recl. Paso 1`; `RSI-Ing. Norma 11 y Pasos 11–14, 18`; `Art. 37 literal b) del RPA`; `Art. 7.2 del RCO`; `Norma 7 b) del ICO`.
- **Alcance de datos:** Institucional sobre disponibilidad financiera de plazas RAC, Puntos de Cuenta, traspasos presupuestarios e imputaciones contables; sin acceso a pruebas psicotécnicas ni datos médicos.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `hitl:responder_intervencion` | Responder compuertas HITL presupuestarias | `Arquitectura HITL SIGMA` `[extensión operativa]` | Registro de certificación presupuestaria firmada en `solicitud_intervencion_humana` combinada con `presupuesto:certificar_oposicion`. |
| `presupuesto:certificar_oposicion` | Emitir informe vinculante para Concurso de Oposición | `Art. 37 b) (RPA); Art. 7.2 (RCO); Norma 7 b) (ICO)` `[extensión operativa]` | Las tres normas exigen informe vinculante del «Departamento correspondiente» sin nombrarlo; SIGMA lo asigna a Formulación Presupuestaria para certificar disponibilidad financiera de los cargos permanentes convocados. |
| `presupuesto:certificar_rac` | Certificar disponibilidad de plaza RAC | `RSI-Recl. Paso 1; MDC §4.1.1` | Validación financiera conjunta previa a la Solicitud de Personal. |
| `presupuesto:verificar_punto_cuenta` | Verificar cobertura de sueldo y beneficios en Punto de Cuenta | `RSI-Ing. Pasos 11 y 12` | Comprobación de disponibilidad presupuestaria de sueldos y beneficios socioeconómicos del candidato. |
| `presupuesto:tramitar_traspaso` | Ejecutar traspaso presupuestario y recabar firmas | `RSI-Ing. Norma 11 y Pasos 13, 13.1, 14` | Registro del traspaso en sistema, emisión del formulario y obtención de firmas de DPEI y Vicerrectorado Administrativo. |
| `presupuesto:asentar_imputacion` | Asentar imputación presupuestaria definitiva | `RSI-Ing. Pasos 17 y 18` | Registro de `imputacion_presupuestaria` tras aprobación y devolución a Secretaría de Actas. |

---

### 6.8 Dirección de Planificación y Evaluación Institucional (DPEI)

Órgano co-aprobador de traspasos presupuestarios y de la estructura técnica del clasificador de cargos.

- **Identificador de rol:** `ROLE_PLANIFICACION_EVALUACION`
- **Base normativa:** `RSI-Ing. Norma 11 y Paso 13.1`; `MDC Introducción y §3.1`.
- **Alcance de datos:** Traspasos presupuestarios de ingreso y estructura organizativa o descriptores de cargos MDC.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `presupuesto:coaprobar_traspaso` | Co-aprobar Traspaso Presupuestario | `RSI-Ing. Norma 11 y Paso 13.1` | Firma aprobatoria conjunta del traspaso junto con Formulación Presupuestaria y Vicerrectorado Administrativo. |
| `mdc:coaprobar_estructura` | Co-aprobar fichas técnicas de cargos y estructura RAC | `MDC Introducción y §3.1` `[Borrador v0.0.1]` | Aprobación conjunta con Dirección de Personal de fichas descriptivas y su correspondencia organizacional. |

---

### 6.9 Vicerrector Administrativo

Máxima autoridad administrativa del subsistema de personal administrativo y obrero (`RSI` y `MDC`).

- **Identificador de rol:** `ROLE_VICERRECTOR_ADMINISTRATIVO`
- **Base normativa:** `RSI-Recl. Norma 1`; `RSI-Sel. Norma 1`; `RSI-Ing. Normas 1, 8, 11 y Pasos 13.1, 15, 16`; `MDC Introducción`.
- **Alcance de datos:** Institucional sobre tableros de gestión administrativa u obrera, aprobación de traspasos presupuestarios y autorización de Puntos de Cuenta de su adscripción.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:supervisar_gestion` | Supervisar reclutamiento, selección e ingreso | `RSI-Recl. N1; RSI-Sel. N1; RSI-Ing. N1` | Consulta gerencial de vacantes RAC, cumplimiento de plazos RSI y políticas del MDC. |
| `presupuesto:coaprobar_traspaso` | Co-aprobar Traspaso Presupuestario | `RSI-Ing. Norma 11 y Paso 13.1` | Firma aprobatoria obligatoria del traspaso antes de elevar a autorización del Punto de Cuenta. |
| `rsi:autorizar_punto_cuenta_vrad` | Autorizar Punto de Cuenta de su adscripción | `RSI-Ing. Norma 8 y Pasos 15–16` | Autorización (`AUTORIZACION_PUNTO_CUENTA`) para personal adscrito al Vicerrectorado Administrativo y elevación a CU o Rector. |

---

### 6.10 Secretario

Autoridad universitaria que autoriza Puntos de Cuenta de personal adscrito a Secretaría y refrenda resoluciones colegiadas del Consejo Universitario.

- **Identificador de rol:** `ROLE_SECRETARIO`
- **Base normativa:** `RSI-Ing. Norma 8, Pasos 15, 16 y pág. 14` (`Res. CU-O-04-196`).
- **Alcance de datos:** Puntos de Cuenta adscritos a Secretaría y refrendo de resoluciones del Consejo Universitario.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:autorizar_punto_cuenta_sec` | Autorizar Punto de Cuenta adscrito a Secretaría | `RSI-Ing. Norma 8 y Paso 15` | Emisión de `AUTORIZACION_PUNTO_CUENTA` para ingresos o ascensos administrativos u obreros bajo Secretaría. |
| `cu:refrendar_resolucion` | Presentar Punto de Cuenta al CU y refrendar resoluciones | `RSI-Ing. Paso 16` `[extensión operativa]` | Elevación al CU de Puntos de Cuenta aprobados en su despacho (`Paso 16`: «Rector/Vicerrectores/Secretario»); el refrendo como Secretario del CU se infiere de la firma del documento (`pág. 14`), sin regulación procedimental expresa en el RSI. |

---

### 6.11 Secretaría de Actas

Oficina encargada de comunicar la aprobación del Punto de Cuenta para imputación presupuestaria y emitir o numerar las resoluciones de ingreso en Gaceta Universitaria.

- **Identificador de rol:** `ROLE_SECRETARIA_ACTAS`
- **Base normativa:** `RSI-Ing. Normas 5–7 y Pasos 17, 19`.
- **Alcance de datos:** Institucional limitado a tramitación documental posterior a la sanción (imputación presupuestaria y emisión de resoluciones), sin evaluación de candidatos ni modificación de montos.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento normativo | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rsi:notificar_imputacion` | Notificar aprobación a Presupuesto para imputación | `RSI-Ing. Paso 17` | Comunicación formal al Dpto. de Formulación Presupuestaria y envío del Punto de Cuenta tras sanción. |
| `rsi:emitir_resolucion_ingreso` | Emitir Resolución de Ingreso y remitir a Personal | `RSI-Ing. Normas 5–7 y Paso 19` | Numeración de la Resolución de Ingreso en Gaceta (del CU o Rectoral, omitida en suplencias `<= 3` meses de `Norma 9`) y envío a Dirección de Personal. |

---

### 6.12 Entes mencionados sin rol transaccional propio

Ciertas unidades citadas en los manuales no ejecutan pasos decisorios dentro del flujo operativo de SIGMA:

- **Departamento de Ejecución Presupuestaria (`RSI-Ing. Alcance`):** no tiene acciones asignadas en los Pasos 1–22; solo recibe consulta pasiva de imputaciones ejecutadas.
- **Dirección de Auditoría Interna (`RSI-Ing. Alcance` y pie de distribución):** órgano de control posterior sin pasos de aprobación; puede recibir acceso de solo lectura sobre bitácoras, Puntos de Cuenta y resoluciones (`[extensión operativa]`).
- **Departamento de Nómina y parasistemas (`CAUNEG`, `ATAUNEG`, `IPSTUNEG`, `RSI-Ing. Paso 22`):** entes externos notificados tras el ingreso; Dirección de Personal actualiza el indicador `afiliado_parasistemas` sin crear usuarios externos.

---

## 7. Administración técnica y agentes autónomos (HITL)

Esta sección documenta la gobernanza técnica del sistema RBAC y el contrato operacional de los **9 agentes autónomos** modelados en `Enum tipo_agente` de [sigma-datamodel.dbml](./sigma-datamodel.dbml), garantizando el principio de autonomía humana establecido al cierre de este documento.

### 7.1 Administrador del sistema

Rol técnico encargado de mantener usuarios, asignaciones `usuario_rol`, reglas parametrizadas de plazos, calendario institucional de días no hábiles e indexación técnica de colecciones vectoriales normativas (`RAG`), con prohibición absoluta de emitir o modificar actos académicos, presupuestarios o jurídicos y sujeto a segregación estricta de funciones (SoD).

- **Identificador de rol:** `ROLE_ADMIN_SISTEMA`
- **Base normativa:** Arquitectura RBAC de [sigma-datamodel.dbml](./sigma-datamodel.dbml) (`usuario`, `sesion_usuario`, `rol_sistema`, `permiso_sistema`, `rol_permiso`, `usuario_rol`, `regla_plazo`, `dia_no_habil`, `coleccion_normativa`, `auditoria_cambio`).
- **Alcance de datos:** Exclusivo sobre configuración técnica, catálogos paramétricos, telemetría de agentes y bitácoras de auditoría.

> [!WARNING]
> **Segregación de funciones (SoD) y endurecimiento RBAC / RAG de `ROLE_ADMIN_SISTEMA`**
>
> 1. **Prohibición de autoasignación (`ck_usuario_rol_no_autoasignacion`):** además de prohibir autosuplencias (`ck_usuario_rol_no_autosuplencia`), ningún administrador puede asignarse roles a sí mismo (`id_usuario_asignador <> id_usuario`, `403 AUTOASIGNACION_PROHIBIDA`); la excepción `id_usuario_asignador IS NULL` aplica exclusivamente en siembra inicial de migración y nunca en operaciones runtime de API.
> 2. **Incompatibilidad SoD exhaustiva con los 32 roles restantes (`fn_enforce_rbac_sod_usuario_rol`):** `ROLE_ADMIN_SISTEMA` opera como cuenta técnica dedicada e incompatible con todos los demás roles del sistema (`32/32`) —cubriendo expresamente órganos colegiados y autoridades MVP (`ROLE_CONSEJO_UNIVERSITARIO`, `ROLE_CONSEJO_ACADEMICO`, `ROLE_RECTOR`, `ROLE_VICERRECTOR_ACADEMICO`, `ROLE_CAD`, `ROLE_COMISION_CLASIFICADORA`, `ROLE_JURADO`, `ROLE_PRESIDENTE_JURADO`), instancias y actores disciplinarios (`ROLE_INSTRUCTOR_AVERIGUACION`, `ROLE_CONSULTORIA_JURIDICA`, `ROLE_CONSEJO_APELACIONES`), jefaturas y roles académicos (`ROLE_JEFE_AREA`, `ROLE_JEFE_DEPARTAMENTO`, `ROLE_COORD_PROYECTO_CARRERA`, `ROLE_UNIDAD_PUBLICACIONES`, `ROLE_PROFESOR_TUTOR`, `ROLE_PROFESOR_ORDINARIO`, `ROLE_PROFESOR_CONTRATADO`, `ROLE_AUXILIAR_ACADEMICO`), presupuesto/RRHH transversales (`ROLE_FORMULACION_PRESUPUESTO`, `ROLE_DIRECCION_PERSONAL`), los `9` roles exclusivos de Fase 2 RSI/MDC (`ROLE_PERSONAL_ADMINISTRATIVO`, `ROLE_PERSONAL_OBRERO`, `ROLE_SUPERVISOR_UNIDAD`, `ROLE_JEFE_SELECCION_CLASIF`, `ROLE_ANALISTA_PERSONAL`, `ROLE_PLANIFICACION_EVALUACION`, `ROLE_VICERRECTOR_ADMINISTRATIVO`, `ROLE_SECRETARIO`, `ROLE_SECRETARIA_ACTAS`) y roles históricos (`ROLE_HONORARIO`, `ROLE_JUBILADO`)— rechazando cualquier acumulación con `403 SOD_CONFLICT`.
> 3. **Doble autorización (4-eyes) en roles críticos:** toda asignación o modificación de roles críticos (`ROLE_ADMIN_SISTEMA`, `ROLE_CONSEJO_UNIVERSITARIO`, `ROLE_CONSEJO_ACADEMICO`, `ROLE_RECTOR`, `ROLE_VICERRECTOR_ACADEMICO`, `ROLE_VICERRECTOR_ADMINISTRATIVO`, `ROLE_CONSEJO_APELACIONES`, `ROLE_SECRETARIO`, `ROLE_DIRECCION_PERSONAL`) nace con `requiere_doble_aprobacion = true` y `activo = false` hasta aprobación sobre la asignación pendiente no revocada (`fecha_aprobacion IS NULL AND fecha_revocacion IS NULL`) por un segundo administrador distinto (`id_usuario_aprobador <> id_usuario_asignador` y `<> id_usuario`) respaldada por `id_acto_autorizacion` válido correspondiente al rol (`ck_usuario_rol_doble_aprobacion_sod`, `ck_usuario_rol_critico_acto`).
> 4. **Separación administración de usuarios frente a catálogo de permisos:** `rbac:gestionar_usuarios_roles` opera sobre `usuario`, `sesion_usuario` y `usuario_rol`; la modificación del catálogo `rol_sistema`, `permiso_sistema` y `rol_permiso` queda excluida de tiempo de ejecución y reservada a migraciones controladas con aprobación dual.
> 5. **Bloqueo operativo de Fase 2 (roles exclusivos y permisos heredados en roles compartidos):** mientras `SIGMA_MODULE_RSI_MDC_ENABLED=false`, se bloquea tanto la asignación operativa en `usuario_rol` de los `9` roles exclusivos de Fase 2 (`m08–m09`) como la ejecución en tiempo de ejecución de los `53` permisos de Fase 2 (`37` de roles exclusivos + `16` heredados en los `5` roles compartidos activos: `ROLE_CONSEJO_UNIVERSITARIO`, `ROLE_VICERRECTOR_ACADEMICO`, `ROLE_FORMULACION_PRESUPUESTO`, `ROLE_RECTOR` y `ROLE_DIRECCION_PERSONAL`), respondiendo `501 MODULO_FASE2_DESHABILITADO` bajo `/api/v1/admin-rsi/*`.
> 6. **Separación indexación frente a publicación e inmutabilidad RAG (`coleccion_normativa`):** la indexación técnica (`rag:gestionar_colecciones`) crea colecciones únicamente con `activa = false` (`id_usuario_indexador`, `hash_sha256`, `id_coleccion_anterior`); habilitar su uso por `AUDITOR_NORMATIVO` (`activa = true`) exige aprobación 4-eyes mediante el permiso diferenciado `rag:aprobar_coleccion` por usuario distinto (`id_usuario_aprobador <> id_usuario_indexador`) respaldada por `id_acto_aprobacion` emitido por `CONSEJO_UNIVERSITARIO` (`ck_coleccion_activa_aprobada`, `ck_coleccion_sod_indexador_aprobador`). Una vez aprobada (`fecha_aprobacion IS NOT NULL`), la colección es **inmutable** (`fn_enforce_coleccion_normativa_inmutable`): solo admite desactivación (`activa: true -> false`), y cualquier corrección o nueva versión normativa exige crear un nuevo registro enlazado por `id_coleccion_anterior` con `activa = false` y someterlo a nueva aprobación institucional, preservando íntegro el historial anterior.

**Acciones y permisos en el sistema**

| Código | Acción / Permiso | Fundamento técnico | Detalle operativo en SIGMA |
|:---|:---|:---|:---|
| `rbac:gestionar_usuarios_roles` | Administrar usuarios, sesiones y asignaciones `usuario_rol` | `usuario`, `sesion_usuario`, `usuario_rol` | Alta, estado de cuenta (`ACTIVA`, `BLOQUEADA`, `SUSPENDIDA`, `REVOCADA`), MFA/SSO, revocación de sesiones (`sesion_usuario`) y asignación multi-rol auditable con alcance exclusivo (`id_sede`, `id_departamento_academico`, `id_area_conocimiento` o `id_unidad_organizativa`), suplencia formal (`id_usuario_suplido`), prohibición de autoasignación, SoD con roles decisorios, doble aprobación (4-eyes) para roles críticos (bootstrap inicial con `>= 2` cuentas técnicas `ROLE_ADMIN_SISTEMA` en migración y *break-glass* auditado por acto CU) y bloqueo operativo de Fase 2 mientras `SIGMA_MODULE_RSI_MDC_ENABLED=false` (sin edición runtime de `rol_permiso`). |
| `calendario:configurar_plazos` | Configurar `regla_plazo` y `dia_no_habil` | `regla_plazo`, `dia_no_habil` | Parametría de días hábiles o continuos y feriados o asuetos institucionales por sede (`id_dia_no_habil` con unicidad `UNIQUE NULLS NOT DISTINCT (fecha, id_sede)` en PostgreSQL 15+) para el motor de plazos. |
| `rag:gestionar_colecciones` | Indexar colecciones normativas RAG en estado borrador | `coleccion_normativa` | Registro y versionado vectorial inmutable (`hash_sha256`, `id_coleccion_anterior`) de RPA 2022, RCO, ICO, RSI y MDC en estado inicial `activa = false` (`id_usuario_indexador`), así como desactivación posterior (`activa: true -> false`). |
| `rag:aprobar_coleccion` | Aprobar y publicar colecciones normativas RAG (4-eyes) | `coleccion_normativa`, `acto_administrativo` `[extensión operativa]` | Aprobación institucional 4-eyes (`id_usuario_aprobador <> id_usuario_indexador`) respaldada por `id_acto_aprobacion` del `CONSEJO_UNIVERSITARIO` para habilitar `activa = true` y congelar inmutabilidad (`fn_enforce_coleccion_normativa_inmutable`). |
| `auditoria:consultar_bitacora` | Consultar `auditoria_cambio` y telemetría de agentes | `auditoria_cambio`, `ejecucion_agente` | Lectura inmutable (solo lectura) de trazas forenses (`tipo_actor` en `HUMANO`, `AGENTE`, `SISTEMA`; operaciones `INSERT`, `UPDATE`, `DELETE`, `ACCESO_DENEGADO` con encadenamiento `prev_hash`/`row_hash`) y ejecuciones multiagente. |

---

### 7.2 Agentes autónomos de SIGMA (no humanos / HITL)

Los agentes operan bajo la tabla `agente` y registran cada corrida en `ejecucion_agente` con citas normativas literales en `evidencia_normativa_ejecucion`. Ningún agente puede escribir en las **8 tablas decisorias** reservadas exclusivamente a humanos (`decision_instancia`, `veredicto`, `voto_jurado`, `impugnacion_veredicto`, `acto_administrativo`, `sancion_disciplinaria`, `punto_cuenta` ni `asignacion_cargo`).

Cuando un flujo requiere aprobación colegiada o rectoral, `ejecucion_agente.estado` cambia a `ESCALADA_A_HUMANO` y crea una compuerta `PENDIENTE` en `solicitud_intervencion_humana` asignada a un `id_usuario_responsable` con el rol humano competente; la orquestación permanece pausada hasta recibir la señal firmada (`RESPONDIDA` con `payload_respuesta` obligatorio, enlazada mediante `decision_instancia.id_intervencion_humana`, por ejemplo `aval_cad`, `designacion_ca` o `sancion_cu`).

| Identificador (`Enum tipo_agente`) | Rol funcional en SIGMA | Tablas de escritura autorizadas | Restricciones de negocio y compuerta HITL |
|:---|:---|:---|:---|
| `ORQUESTADOR` | Coordina el ciclo de vida de trámites activos y transiciones de estado. | `ejecucion_agente`, `mensaje_agente`, `solicitud_intervencion_humana` (solo `INSERT` en `PENDIENTE`), `evento_tramite` (solo anexar) | Escala obligatoriamente a humano ante toda decisión colegiada o unipersonal; prohibido activar procesos Excluidos o Parcialmente Excluidos. |
| `VERIFICADOR_DE_RECAUDOS` | Audita completitud documental, versionado de subsanaciones, vigencia 2 años de tesis y normas APA (`RCO Art. 15`). | `ejecucion_agente`, `evidencia_normativa_ejecucion`, `recaudo_tramite` (`id_ejecucion_agente_auditor`, `verificado`, `fecha_verificacion`, `observacion`, `es_vigente`), `trabajo_merito` (solo `cumple_normas_apa`, `es_reproduccion_publicacion_previa`, `es_producto_proyecto_institucional_obligatorio`; nunca `trabajo_merito.estado`) | Propone rechazo o subsanación preliminar preservando historial (`numero_version`, `id_recaudo_anterior`); la inadmisión formal de `trabajo_merito` requiere validación humana. |
| `CALCULADOR_DE_ANTIGUEDAD` | Calcula antigüedad bruta, equivalente (`MT`/`TCV`) y neta descontando permisos no académicos y topes. | `ejecucion_agente` (solo lectura sobre `situacion_administrativa`, `excedencia` y antigüedad) | Lee `situacion_administrativa` y `excedencia` (incluyendo Parcialmente Excluidos, tope de `6` años por designación `Art. 165 b)` y límite de `12` años de excedencia pasiva `Art. 167 RPA`) sin mutar situaciones ni generar alertas. |
| `EVALUADOR_DE_ELEGIBILIDAD` | Emite dictámenes de elegibilidad en Fase 1 de Ascenso (`ASCENSO`) y Oposición (`OPOSICION`) con soporte de cortes múltiples (`secuencia_corte`). | `ejecucion_agente`, `evaluacion_elegibilidad`, `evidencia_normativa_ejecucion`, `falta_disciplinaria` (solo `INSERT` de alerta con `estado_expediente = DETECTADA`) | En Oposición valida `20 UC >= 8,00` + Metodología (`RCO Art. 4`; contrastando `10 UC` Instructor en `RPA Art. 33 a)` `[VERIFICAR CON LA UNIVERSIDAD]`) y desempeño `>= 7,5` (`Art. 85 RPA`). **No aplica exoneración automática de postgrado** mientras `regla_ingreso_escalafon.permite_exoneracion_postgrado = false` (derogación `Res. CU-O-14-812`), salvo habilitación expresa del CU. Alerta `> 2×` (`Art. 53 RPA`) sin sancionar automáticamente. |
| `GESTOR_DE_JURADO` | Verifica incompatibilidades de `impedimento_persona` (incluyendo amistad en oposición) y composición por régimen. | `ejecucion_agente`, `evidencia_normativa_ejecucion` (sin escritura en `postulacion_jurado`, `jurado` ni `miembro_jurado`) | Bloquea postulaciones con `TUTOR_MIEMBRO_NATO` en Ascenso o `TERNA_ASPIRANTE` en Oposición (`RPA Art. 58; RCO Art. 19; ICO Norma 19`); la designación formal corresponde exclusivamente al CA (`ROLE_CONSEJO_ACADEMICO`). |
| `GESTOR_DE_PLAZOS` | Monitorea términos hábiles y continuos (`30 d.h.`, `15 d.c.`, `6 m`, `8 d.h.`, `2 d.h.`), suspensiones y prórrogas auditadas en trámites activos. | `ejecucion_agente`, `plazo_tramite` (solo trámites activos) | **Prohibición estricta:** no crea instancias ni dispara vencimientos sobre procesos Excluidos o Parcialmente Excluidos (`regla_plazo` restringida a `tipo_tramite`). Toda suspensión o prórroga se respalda en `fecha_suspension`, `dias_suspendidos_acumulados` e `id_acto_prorroga`. |
| `CALCULADOR_DE_BAREMO` | *(Diferido a Fase 2 · `m09`)* Calcula puntajes asistidos de baremo interno administrativo (`RSI`, módulo `m09`); no opera activamente en Sprint 0. | `ejecucion_agente`, `evidencia_normativa_ejecucion`, `puntaje_baremo` (exclusivo para `candidatura` en `m09` RSI) | **Aislamiento de módulo:** en Sprint 0 permanece diferido a Fase 2 y en Concurso de Oposición (`m07`) **nunca escribe** en `puntaje_baremo` (tabla exclusiva de `candidatura` en `m09`). Toda ubicación o terna final requiere aprobación humana (`ROLE_COMISION_CLASIFICADORA` o `ROLE_JEFE_SELECCION_CLASIF`). |
| `NOTIFICADOR` | Despacha avisos institucionales de hitos y plazos próximos a vencer. | `ejecucion_agente`, `notificacion` | **Prohibición estricta:** bloqueado para procesos Excluidos y Parcialmente Excluidos (`Table notificacion`). |
| `AUDITOR_NORMATIVO` | Recupera artículos literales de `coleccion_normativa` y detecta tensiones normativas antes de escalar a humano. | `ejecucion_agente`, `evidencia_normativa_ejecucion`, `falta_disciplinaria` (solo `INSERT` de alerta con `estado_expediente = DETECTADA` ante antinomias) | Señala antinomias vigentes (como reprobación de oposición o `Art. 86` frente a `Art. 170.2 RPA`) para decisión humana informada, sin emitir nunca sanciones en `sancion_disciplinaria`. |

---

## 8. Matrices resumen de permisos

En las matrices siguientes, el símbolo **✓** indica permiso formal sustentado en la normativa vigente; el símbolo **✓\*** identifica una `[extensión operativa]` o regla del borrador técnico `MDC v0.0.1`; y el símbolo **—** indica que el rol no posee dicha acción.

### 8.1 Proceso de ingreso al escalafón (oposición, traslado y reincorporación)

Esta matriz sintetiza el ciclo completo alineado con `RCO (Res. CU-E-03-168)`, `ICO (Res. CU-O-04-182, Sec. V Pasos 1–18)` y `RPA 2022 (Arts. 17, 18, 26, 29–44, 81–82, 93)`.

| Acción | Aspirante | Tutor | Jefe Área | Jefe Dpto. | CAD | Presup. | CA | VRA | Com. Clasif. | Jurado | Pres. Jurado | CU | Rector |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| Solicitar apertura de concurso (`Art. 37 c RPA`) | **✓\*** | — | — | — | — | — | — | — | — | — | — | — | — |
| Proponer apertura de concurso (`Art. 38 RPA; ICO P2`) | — | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Autorizar u opinar apertura (`ICO P1; Art. 38 RPA`) | — | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Aprobar apertura de oposición (`Art. 38 RPA; ICO P3`) | — | — | — | — | — | — | **✓** | — | — | — | — | — | — |
| Presentar apertura al CU y gestionar presupuesto (`ICO P4, N7b`) | — | — | — | — | — | **✓\*** | — | **✓\*** | — | — | — | — | — |
| Sancionar apertura de oposición (`Art. 38 RPA; ICO P5`) | — | — | — | — | — | — | — | — | — | — | — | **✓** | — |
| Publicar fecha de apertura y requisitos (`ICO Paso 6`, órgano: Departamento Académico) | — | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Inscribirse y consignar trabajo o recaudos (`RCO A9, A13`) | **✓** | — | — | — | — | — | — | — | — | — | — | — | — |
| Recibir inscripciones, chequear 3 recaudos y elevar al CAD (`ICO P8`) | — | — | **✓** | — | — | — | — | — | — | — | — | — | — |
| Designar o sustituir Profesor-Tutor (`Art. 26 RPA; ICO N12`) | — | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Co-formular y aprobar PIFA (`Art. 26 PU RPA`) | — | **✓** | — | — | **✓** | — | — | — | — | — | — | — | — |
| Seguimiento PIFA y correctivos formativos (`Arts. 26, 83 RPA`) | — | **✓** | — | — | — | — | — | — | — | — | — | — | — |
| Elaborar cronograma y proponer 2 jurados (`ICO P9; RCO A19`) | — | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Designar jurado (Tutor nato + 2 CAD) y Presidente (`ICO P10`) | — | — | — | — | — | — | **✓** | — | — | — | — | — | — |
| Recusar miembros del jurado (`RCO A20`) | **✓\*** | — | — | — | — | — | — | — | — | — | — | — | — |
| Designar jurado suplente por inasistencia (`RCO A21; ICO N21`) | — | — | — | — | — | — | **✓\*** | — | — | — | — | — | — |
| Acceder al trabajo, verificar APA y exclusiones (`RCO A14–17`) | — | **✓** | — | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Fijar fecha y hora de defensa pública (`Art. 61 RPA`) | — | — | — | — | — | — | — | — | — | — | **✓\*** | — | — |
| Sugerir mejoras previas al veredicto (`Art. 41 RPA`) | — | **✓** | — | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Cargar trabajo corregido (`1 mes`, `Art. 41 RPA`) | **✓** | — | — | — | — | — | — | — | — | — | — | — | — |
| Defender trabajo de mérito en acto público (`RCO A18`) | **✓** | — | — | — | — | — | — | — | — | — | — | — | — |
| Evaluar defensa, emitir veredicto y salvar voto (`RCO A22–23`) | — | **✓** | — | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Inhibirse o reportar inasistencia justificada (`RCO A20–21`) | — | **✓** | — | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Recibir 4 actas (`CA orig., Dpto., Asp., Pres.`) y voto salvado (`ICO P13; N23 Nota`) | **✓** | — | — | **✓** | — | — | **✓** | — | — | — | **✓** | — | — |
| Remitir expediente al VRA (`RCO A25`) y pasar a Clasificadora (`ICO P14`) | — | — | — | — | — | — | — | **✓** | — | — | **✓** | — | — |
| Apelar por vicios de forma o procedimiento (`3 d.h.`) | **✓** | — | — | — | — | — | — | — | — | — | — | — | — |
| Recibir/resolver impugnación de forma (`CA` resuelve bajo `RCO A22`; `Dpto.` recibe escrito bajo `ICO N22 Nota`) | — | — | — | **✓** | — | — | **✓** | — | — | — | — | — | — |
| Depositar `3` impresos + `1` digital en Dpto. (`RCO A16; ICO N16`) | **✓** | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Analizar credenciales y ubicar categoría vía baremo post-veredicto (`ICO P15–16`, *nota: desfase visual en PDF P08 Paso 16*) | — | — | — | — | — | — | — | — | **✓** | — | — | — | — |
| Convocar Comisión Clasificadora y elevar acta + ubicación a CA/CU (`ICO N26 / P17` — *pendiente revisión con la Universidad: CA+CU vs solo CU*) | — | — | — | — | — | — | — | **✓** | — | — | — | — | — |
| Sancionar ingreso definitivo y emitir Resolución de nombramiento (`ICO P18`) | — | — | — | — | — | — | — | — | — | — | — | **✓** | **✓\*** |
| Recurrir decisión de Comisión Clasificadora ante el CU (`Art. 18 PU RPA`) | **✓** | — | — | — | — | — | — | — | — | — | — | **✓** | — |
| Solicitar revocatoria de nombramiento irregular (`20 d.c.`, `Art. 93.4`) | **✓** | — | — | — | — | — | **✓\*** | — | — | — | — | — | — |
| Solicitar, opinar, aprobar y sancionar traslado o reincorporación (`Arts. 34–35`) | **✓** | — | — | — | — | — | **✓** | — | **✓\*** | — | — | **✓** | — |

<details>
<summary>Notas normativas de la matriz de ingreso al escalafón</summary>

1. La columna **Aspirante** agrupa al profesor contratado (`Art. 29 a) RPA`), al auxiliar académico (`Art. 81 PU RPA`, con `oposicion:postular_auxiliar` y las `8` capacidades operativas post-inscripción de `§1.3`, siempre hasta categoría máxima de Profesor Instructor y sin `oposicion:solicitar_apertura` ni `oposicion:inscribirse`) y al profesor ordinario solicitante de traslado o reincorporación (`Arts. 34–35 RPA`). La solicitud de revocatoria (`Art. 93.4 RPA`, marcada con `✓`) corresponde únicamente a profesores ordinarios contra nombramientos irregulares de ingreso, mientras su sustanciación ante el CA se marca con `✓*` (`[extensión operativa]`).
2. El **Profesor-Tutor** figura con columna propia porque co-formula el PIFA (`Art. 26 PU`), aplica correctivos formativos (`Art. 83`) e integra obligatoriamente el jurado de oposición como miembro nato (`Art. 19 RCO`; `Norma 19 ICO`), sin terna propuesta por el aspirante.
3. En la fila de presupuesto y presentación al CU (`ICO Paso 4` y `Norma 7 b)`), **Presup.** (`ROLE_FORMULACION_PRESUPUESTO`) emite el informe financiero vinculante (`[extensión operativa]`: `RPA Art. 37 b)`, `RCO Art. 7.2` e `ICO Norma 7 b)` dicen «Departamento correspondiente») y el **VRA** gestiona su requerimiento (`[extensión operativa]`) y presenta la solicitud de apertura al CU.
4. En el nombramiento final (`ICO Paso 18`; `Art. 42 RPA`), el **CU** dicta y emite la Resolución de nombramiento, mientras **Rector** aparece marcado con `✓*` exclusivamente por su firma refrendaria como Presidente del CU.

</details>

---

### 8.2 Matriz de ascenso

Esta matriz consolida el ciclo de vida del ascenso en el escalafón bajo el `Capítulo V del RPA (Arts. 45–71)` y los 8 diagramas oficiales de Ascenso, sin participación del Profesor-Tutor en el jurado y sin voto del Consejo Académico en Fase 6.

| Acción | Prof. Ordinario | Jefe Área | Jefe Dpto. | CAD | Unid. Pub. | CA | VRA | Jurado | Pres. Jurado | CU | Rector |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| Iniciar solicitud de ascenso con recaudos (`Arts. 46–47`) | **✓** | — | — | — | — | — | — | — | — | — | — |
| Recibir solicitud de ascenso y remitir al CAD (`Art. 46`) | — | **✓** | — | — | — | — | — | — | — | — | — |
| Validar requisitos y aprobar Acuerdo de ascenso (`Art. 46`) | — | — | — | **✓** | — | — | — | — | — | — | — |
| Consignar trabajo ante jefatura dptal. (`30 d.h.`, `Art. 58`) | **✓** | — | **✓** | — | — | — | — | — | — | — | — |
| Proponer terna de 3 candidatos para 1 jurado (`Art. 58`) | **✓** | — | — | — | — | — | — | — | — | — | — |
| Proponer candidatos a jurado con síntesis curricular (`Art. 58 PU`) | — | — | — | **✓** | — | — | — | — | — | — | — |
| Designar jurados (`2 CA + 1 terna`, `<= 30 d.h.`) y Presidente (`Arts. 58, 61`) | — | — | — | — | — | **✓** | — | — | — | — | — |
| Recusar miembros o declarar impedimento (`Art. 60`) | **✓\*** | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Notificar imposibilidad (`>= 15 d.c.`) y reasignar Presidencia (`Art. 62`) | — | — | — | — | — | — | **✓** | **✓** | **✓** | — | — |
| Acceder al trabajo, fijar cronograma y defensa (`1 sem.` + `<= 2 m`, `Art. 61`) | — | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Vigilar y reportar demora en plazos `Arts. 61–63` (`Art. 64`) | **✓\*** | — | — | — | — | — | **✓** | — | — | — | — |
| Devolver para mejoras (`30 d.c.`), cargar correcciones y reconvocar (`1 m`, `Art. 63`) | **✓** | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Evaluar defensa (`<= 45 min`), emitir veredicto y salvar voto (`Arts. 65–66`) | — | — | — | — | — | — | — | **✓** | **✓** | — | — |
| Remitir acta original al VRA (`<= 3 d.h.`) y copias a aspirante y Pres. (`Art. 66`) | **✓** | — | — | — | — | — | **✓** | — | **✓** | — | — |
| Recibir voto salvado (`<= 3 d.h.`) y rechazo razonado (`<= 15 d.c.`, `Arts. 66 PU, 67`) | — | — | — | — | — | **✓** | — | — | **✓** | — | — |
| Impugnar vicios de forma (`3 d.h.`) y resolver recurso (`Art. 67 PU`) | **✓** | — | — | — | — | **✓** | — | — | — | — | — |
| Consignar nuevo trabajo (`<= 6 m`, `Art. 68`) y ratificar o cambiar jurado (`Art. 68 PU`) | **✓** | — | **✓** | — | — | **✓** | — | — | — | — | — |
| Depositar `1` impreso + `1` digital en UPP y Dpto. (`<= 15 d.c.`, `Art. 70`) | **✓** | — | **✓** | — | **✓** | — | — | — | — | — | — |
| Verificar depósitos paralelos y notificar al VRA (`Art. 70 PU`) | — | — | **✓** | — | — | — | **✓** | — | — | — | — |
| Elevar acta veredicto al CU (`<= 30 d.h.`, previo `Art. 70`, `Art. 71`) | — | — | — | — | — | — | **✓** | — | — | — | — |
| Sancionar ascenso con vigencia desde acta aprobatoria del jurado (`Art. 71`) | — | — | — | — | — | — | — | — | — | **✓** | **✓\*** |
| Solicitar, evaluar y aprobar cambio de dedicación (`Arts. 11–14, 93.9`) | **✓** | — | — | **✓** | — | **✓** | — | — | — | **✓** | — |

<details>
<summary>Notas normativas de la matriz de ascenso</summary>

1. **Ausencia de Profesor-Tutor:** conforme al `Art. 58 del RPA`, el Profesor-Tutor no forma parte del jurado de ascenso ni interviene en Fase 3–6.
2. **Original del acta y cierre Fase 6:** el original del acta aprobatoria de ascenso (`<= 3 d.h.`) ingresa al **Vicerrectorado Académico** (`Art. 66`) y es el **VRA** quien eleva al **CU** dentro de los **30 días hábiles** posteriores a la verificación de los dos depósitos paralelos (`Arts. 70–71`). El **CA** interviene en Fase 5 únicamente para recibir votos salvados (`Art. 66 PU`), actas razonadas de rechazo (`Art. 67`), resolver impugnaciones de forma (`Art. 67 PU`) o ratificar/renovar jurados (`Art. 68 PU`).
3. **Segundo rechazo:** si el nuevo trabajo consignado en `<= 6` meses vuelve a ser rechazado, el autor incurre en **Falta Grave** (`Art. 69 RPA`).

</details>

---

### 8.3 Proceso de carrera administrativa y obrera (RSI y MDC)

Esta matriz refleja las 33 acciones secuenciales de los manuales **RSI** (`Res. CU-O-04-196`) y el clasificador **MDC** (`Borrador v0.0.1`). Columnas abreviadas: **Emp/Asp** (`ROLE_PERSONAL_ADMINISTRATIVO` / `ROLE_PERSONAL_OBRERO`), **Sup.** (`ROLE_SUPERVISOR_UNIDAD`), **Analista** (`ROLE_ANALISTA_PERSONAL`), **Jefe Sel.** (`ROLE_JEFE_SELECCION_CLASIF`), **Dir. Pers.** (`ROLE_DIRECCION_PERSONAL`), **Presup.** (`ROLE_FORMULACION_PRESUPUESTO`), **DPEI** (`ROLE_PLANIFICACION_EVALUACION`), **V. Adm.** (`ROLE_VICERRECTOR_ADMINISTRATIVO`), **VRA/Sec.** (`ROLE_VICERRECTOR_ACADEMICO` / `ROLE_SECRETARIO`), **Rector** (`ROLE_RECTOR`), **CU** (`ROLE_CONSEJO_UNIVERSITARIO`) y **Sec. Actas** (`ROLE_SECRETARIA_ACTAS`).

| Acción | Emp/Asp | Sup. | Analista | Jefe Sel. | Dir. Pers. | Presup. | DPEI | V. Adm. | VRA/Sec. | Rector | CU | Sec. Actas |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| Consultar perfil, plaza RAC y rutas de promoción MDC | **✓\*** | — | **✓\*** | **✓\*** | **✓\*** | — | — | — | — | — | — | — |
| Elaborar, revisar y co-aprobar fichas de cargo (`MDC §3.1`) | — | — | **✓\*** | **✓\*** | **✓\*** | — | **✓\*** | — | — | — | — | — |
| Verificar disponibilidad de plaza RAC y presupuesto (`Recl. P1`) | — | **✓** | — | — | **✓** | **✓** | — | — | — | — | — | — |
| Emitir Solicitud de Personal por vacante o cargo nuevo (`Recl. N2, P2–3`) | — | **✓** | — | — | — | — | — | — | — | — | — | — |
| Recibir solicitud, firmar acuse (inicia `8 d.h.`) y remitir (`Recl. P5–6`) | — | — | — | — | **✓** | — | — | — | — | — | — | — |
| Verificar solicitud y asignar al Analista (`Recl. P7–8`) | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Exceptuar fases de selección para asesores o especiales (`Recl. N7`) | — | — | — | — | — | — | — | — | — | **✓** | — | — |
| Fijar perfil de cargo y evaluar internos elegibles / Baremo (`Recl. N3, N8, P9–11.3`) | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Consultar y administrar Registro de Elegibles (`Recl. N5, P11.4`) | **✓\*** | — | **✓** | — | — | — | — | — | — | — | — | — |
| Definir y ejecutar reclutamiento externo agotado el interno (`Recl. N4, P12–17`) | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Consignar Oferta de Servicios y recaudos básicos (`Recl. N6, P20–21; Sel. N3`) | **✓** | — | — | — | — | — | — | — | — | — | — | — |
| Cotejar recaudos («copia fiel») y preselección curricular (`Recl. P22–24; Sel. N4–5`) | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Aplicar entrevista preselectiva, psicotécnicos y armar terna (`Sel. P3–5, P7–9`) | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Entrevistar terna, elegir ganador y firmar «Selección de Personal» (`Sel. P10–14`) | — | **✓** | — | — | — | — | — | — | — | — | — | — |
| Notificar resultado (verbal y escrito) y ofertar sueldo (`Sel. N11, P15–18`) | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Archivar sobrecalificados (`ELEGIBLE_INGRESO`) y rechazados (`NO_ELEGIBLE`, `Sel. N6–7`) | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Efectuar Entrevista de Ingreso y corroborar CV (`Sel. P20–22`) | — | — | — | — | **✓** | — | — | — | — | — | — | — |
| Determinar condición laboral (`FIJO`, `CONTRATADO`, `SUPLENTE_EVENTUAL`, `Ing. P2`) | — | — | — | **✓** | — | — | — | — | — | — | — | — |
| Coordinar pre-empleo (`<= 6 d.h.`), referencias (`<= 7 d.h.`) y armar expediente (`Ing. P3, P5`) | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Elaborar Punto de Cuenta (`<= 2 d.h.`), Planilla TSU/Prof. y Traspaso (`Ing. N10, N14, P4–7`) | — | — | **✓** | — | — | — | — | — | — | — | — | — |
| Revisar y firmar Punto de Cuenta y remitir a Presupuesto (`Ing. P8–10`) | — | — | — | **✓** | **✓** | — | — | — | — | — | — | — |
| Verificar cobertura financiera y emitir Traspaso (`Ing. N11, P11–14`) | — | — | — | — | — | **✓** | — | — | — | — | — | — |
| Co-aprobar Traspaso Presupuestario (`Ing. P13.1`) | — | — | — | — | — | **✓** | **✓** | **✓** | — | — | — | — |
| Autorizar Punto de Cuenta según unidad de adscripción (`Ing. N8, P15–16`) | — | — | — | — | — | — | — | **✓** | **✓** | **✓** | — | — |
| Aprobar ingreso `FIJO` (Resolución Rectoral) o `SUPLENTE_EVENTUAL <= 3 m` (`Ing. N4, N6, N9`) | — | — | — | — | — | — | — | — | — | **✓** | — | — |
| Aprobar ingreso `CONTRATADO` o `SUPLENTE_EVENTUAL > 3 m` (`Ing. N3, N7, P16`) | — | — | — | — | — | — | — | — | — | — | **✓** | — |
| Sancionar estructura organizativa y clasificador de cargos (`MDC Intr. y §2.3`) | — | — | — | — | — | — | — | — | — | — | **✓\*** | — |
| Refrendar resoluciones del Consejo Universitario (`Ing. pág. 14`, firma del documento) | — | — | — | — | — | — | — | — | **✓\*** | **✓\*** | — | — |
| Notificar aprobación a Presupuesto para imputación (`Ing. P17`) | — | — | — | — | — | — | — | — | — | — | — | **✓** |
| Asentar imputación presupuestaria definitiva (`Ing. P18`) | — | — | — | — | — | **✓** | — | — | — | — | — | — |
| Emitir Resolución de Ingreso en Gaceta y remitir (`Ing. N5–7, P19`) | — | — | — | — | — | — | — | — | — | — | — | **✓** |
| Archivar expediente, inducción general y remitir a Nómina/parasistemas (`Ing. N12, P20–22`) | — | — | — | — | **✓** | — | — | — | — | — | — | — |
| Impartir inducción específica, cumplir prueba (`3 m`) y evaluar desempeño (`Ing. N12–13`) | **✓** | **✓** | — | — | — | — | — | — | — | — | — | — |

<details>
<summary>Notas normativas de la matriz de carrera administrativa y obrera</summary>

1. Los permisos marcados con `✓*` corresponden a capacidades respaldadas por el borrador técnico `MDC v0.0.1` (sujeto a aprobación formal por el Consejo Universitario) o a consultas pasivas derivadas de `RSI`.
2. Las suplencias y eventualidades `<= 3` meses autorizadas por el Rector bajo `RSI-Ing. Norma 9` se formalizan únicamente con el Punto de Cuenta, sin generar Resolución en `Secretaría de Actas`.
3. En la fila de refrendo de resoluciones (`Ing. pág. 14`), la marca `✓*` en `VRA/Sec.` corresponde exclusivamente a `ROLE_SECRETARIO` (`[extensión operativa]`: el RSI no regula expresamente el refrendo), y la marca `✓*` en `Rector` refleja su firma como Rector-Presidente del CU.

</details>

---

### 8.4 Evaluación de desempeño, roles pasivos y frontera disciplinaria

Esta matriz resume las atribuciones transversales de evaluación anual (`Arts. 82–87 RPA`, más `MDC §4.1.3`), consulta pasiva (`Art. 93 RPA`) y frontera externa del régimen disciplinario (`Arts. 168–196 RPA`). Columnas abreviadas: **Doc.** (`ROLE_PROFESOR_ORDINARIO` / `ROLE_PROFESOR_CONTRATADO`), **Tutor** (`ROLE_PROFESOR_TUTOR`), **J. Área/Carr.** (`ROLE_JEFE_AREA` / `ROLE_COORD_PROYECTO_CARRERA`), **J. Dpto.** (`ROLE_JEFE_DEPARTAMENTO`), **CAD** (`ROLE_CAD`), **CA** (`ROLE_CONSEJO_ACADEMICO`), **CU** (`ROLE_CONSEJO_UNIVERSITARIO`), **Rector** (`ROLE_RECTOR`), **Instr.** (`ROLE_INSTRUCTOR_AVERIGUACION`), **C. Jur.** (`ROLE_CONSULTORIA_JURIDICA`), **RRHH** (`ROLE_DIRECCION_PERSONAL`), **C. Apel.** (`ROLE_CONSEJO_APELACIONES`) y **Hon./Jub.** (`ROLE_HONORARIO` / `ROLE_JUBILADO`).

| Acción | Doc. | Tutor | J. Área/Carr. | J. Dpto. | CAD | CA | CU | Rector | Instr. | C. Jur. | RRHH | C. Apel. | Hon./Jub. |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| Cofirmar informe anual de desempeño (`Art. 82 RPA`) | **✓** | **✓** | — | **✓** | — | — | — | — | — | — | — | — | — |
| Elaborar informe de renovación de contratado en octubre (`Art. 20 P2`) | — | — | — | **✓** | — | **✓** | **✓** | — | — | — | — | — | — |
| Conocer informes anuales, ponderar criterios y revisar evaluación (`Arts. 83, 84, 87`) | — | — | — | — | **✓** | **✓** | **✓** | — | — | — | — | — | — |
| Activar período de observación (`< 7,5`), opinar y decidir remoción (`Arts. 85–86`) | — | — | — | — | **✓** | **✓** | **✓** | **✓** | — | — | — | — | — |
| Consultar propio expediente histórico (`Art. 93`) | **✓\*** | — | — | — | — | — | — | — | — | — | — | — | **✓** |
| Consultar listado de escalafón general (`Art. 93.1`) | — | — | — | — | — | — | — | — | — | — | — | — | **✓\*** |
| Reportar faltas leves con pruebas al Rector (`Art. 178`) | — | — | **✓** | **✓** | — | — | — | — | — | — | — | — | — |
| Sancionar falta leve o escalar a expediente (`Arts. 172 c), 178 PU`) | — | — | — | — | — | — | — | **✓** | — | — | — | — | — |
| Ordenar apertura (`15 d.h.`) y designar Instructor (`Arts. 179–180`) | — | — | — | — | — | — | — | **✓** | — | — | — | — | — |
| Solicitar y acordar separación temporal cautelar (`Art. 189`) | — | — | — | — | — | — | **✓** | **✓** | — | — | — | — | — |
| Sustanciar sumario externo, cargos, pruebas y propuesta (`Arts. 180–185`) | — | — | — | — | — | — | — | — | **✓** | **✓** | — | — | — |
| Emitir opinión jurídica preceptiva (`<= 15 d.h.`, `Art. 185`) | — | — | — | — | — | — | — | — | — | **✓** | — | — | — |
| Sancionar falta grave o muy grave (`<= 15 d.h.`) y reconsiderar (`Arts. 186, 190`) | — | — | — | — | — | — | — | **✓** | — | — | — | — | — |
| Resolver apelación (`<= 5 d.h.`, `Arts. 178, 188, 191`) | — | — | — | — | — | — | — | — | — | — | — | **✓** | — |
| Proveer domicilio, archivar sanción y remitir copia a Apelaciones (`Arts. 192, 196`) | — | — | — | — | — | — | — | — | — | — | **✓** | **✓** | — |

Las acciones individuales sin flujo colegiado (`auxiliar:registrar_actividades`, `auxiliar:consultar_supervisor`, `clasificadora:clasificar_libres`, `antiguedad:mantener_situaciones` y `disciplina:recibir_aviso_previo`) se detallan en sus fichas correspondientes (`§1–§6`).

---

## 9. Glosario

Las siglas utilizadas en este documento corresponden a las denominaciones oficiales de la normativa de la UNEG y del esquema de datos de SIGMA.

| Sigla | Significado |
|:---|:---|
| **ATAUNEG** | Asociación de Trabajadores Administrativos de la Universidad Nacional Experimental de Guayana |
| **CA** | Consejo Académico |
| **CAD** | Consejo Asesor Departamental (equivalente a Consejo Departamental en RPA Caps. II–VI) |
| **CAUNEG** | Caja de Ahorros de la Universidad Nacional Experimental de Guayana |
| **CCU** | Convención Colectiva Única de los Trabajadores Universitarios (Tabulador CCU) |
| **CNU** | Consejo Nacional de Universidades |
| **CU** | Consejo Universitario |
| **DE** | Dedicación Exclusiva (`dedicacion.codigo`) |
| **DPEI** | Dirección de Planificación y Evaluación Institucional |
| **HITL** | *Human-in-the-Loop* (compuerta obligatoria de intervención humana) |
| **ICO** | Instructivo Procedimental de la Apertura de Concursos de Oposición (`Res. CU-O-04-182`, 13-03-2006) |
| **IPSTUNEG** | Instituto de Previsión Social de los Trabajadores de la Universidad Nacional Experimental de Guayana |
| **LEFP** | Ley del Estatuto de la Función Pública (`GO N.° 37.522`, 06-09-2002) |
| **LOPA** | Ley Orgánica de Procedimientos Administrativos |
| **LOPCYMAT** | Ley Orgánica de Prevención, Condiciones y Medio Ambiente de Trabajo |
| **LOTTT** | Ley Orgánica del Trabajo, los Trabajadores y las Trabajadoras |
| **MDC** | Manual Descriptivo de Cargos y Rutas de Promoción del Personal Administrativo y Técnico (`Borrador v0.0.1`, 2026) |
| **MT** | Medio Tiempo (`dedicacion.codigo`) |
| **OPSU** | Oficina de Planificación del Sector Universitario (codificación de cargos `GGCCD`) |
| **PEII** | Programa de Estímulo a la Innovación e Investigación *(referencia histórica opcional; no vigente en `Base/` tras `Res. CU-O-14-812`)* |
| **PIFA** | Plan Individual de Formación Académica |
| **PPI** | Programa de Promoción al Investigador |
| **RAC** | Registro de Asignación de Cargos |
| **RAG** | *Retrieval-Augmented Generation* (generación aumentada por recuperación normativa) |
| **RBAC** | *Role-Based Access Control* (control de acceso basado en roles) |
| **RCO** | Reglamento de Concurso de Oposición (`Res. CU-E-03-168`) |
| **RPA** | Reglamento del Personal Académico (Reimpresión Oficial `Res. CU-O-11-249`, 20-06-2022) |
| **RSI** | Manuales de Procedimientos de Reclutamiento, Selección e Ingreso de Personal Administrativo y Obrero (`Res. CU-O-04-196`, 13-03-2006) |
| **SIGMA** | Sistema de Gestión Automatizado basado en Multiagentes para el Proceso de Ascenso Universitario (UNEG) |
| **TC** | Tiempo Completo (`dedicacion.codigo`) |
| **TCV** | Tiempo Convencional (`dedicacion.codigo`) |
| **TSU** | Técnico Superior Universitario |
| **UPP** | Unidad de Publicaciones Periódicas |
| **VRA** | Vicerrectorado Académico |
| **VRAD** | Vicerrectorado Administrativo |

> [!WARNING]
> **Validez legal, autonomía humana y vigencia documental**
>
> 1. **Autonomía humana absoluta:** los agentes autónomos de SIGMA nunca adoptan decisiones jurídicas vinculantes. Toda aprobación, rechazo, reprobación, designación de jurado, Punto de Cuenta, sanción o resolución recae exclusivamente en autoridades humanas autorizadas (`CAD`, `CA`, `CU`, `Comisión Clasificadora`, `Jurado`, `Supervisor`, `Dirección de Personal`, `Formulación Presupuestaria`, `Vicerrectorados`, `Secretario` y `Rector`) mediante actas o plantillas deterministas.
> 2. **Evaluación de desempeño (`Arts. 36 y 82–87 del RPA`):** el `Art. 84` remite a los aspectos considerados en el `Art. 36` (conocimientos, habilidades, destrezas, credenciales, desempeño y comportamiento ético y moral), por lo que SIGMA se atiene al texto vigente del `Art. 36` sin criterios adicionales.
> 3. **Estatus normativo diferenciado:** el `RPA (Res. CU-O-11-249)`, el `RCO (Res. CU-E-03-168)`, el `ICO (Res. CU-O-04-182)` y el `RSI (Res. CU-O-04-196)` son resoluciones vigentes; el `MDC (v0.0.1)` rige como borrador técnico en validación sujeto a sanción definitiva del Consejo Universitario y eventual homologación salarial.
