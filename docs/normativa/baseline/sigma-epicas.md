---
title: Épicas e historias de usuario (Ascenso y Concurso de Oposición)
description: "Backlog funcional del subsistema académico de SIGMA (UNEG, versión B3_v4) derivado de sigma-roles-y-permisos.md (T11) y sincronizado con sigma-datamodel.dbml (0.5-remediado-D09) para el Sprint 0 (Producto Mínimo Viable — MVP Académico, módulos m01–m07 y m10): flujo de ascenso ordinario (RPA) y concurso de oposición (RCO/ICO)."
---

# Épicas e historias de usuario de ascenso y concurso de oposición

Este documento traduce el catálogo de roles humanos, permisos atómicos y agentes autónomos del subsistema académico, disciplinario y de apoyo transversal (`24` de los `33` roles humanos, `135` de los `188` permisos atómicos y `8` agentes autónomos activos en Sprint 0 más `1` agente diferido a Fase 2, `CALCULADOR_DE_BAREMO`) definido en [sigma-roles-y-permisos.md](./sigma-roles-y-permisos.md) en un conjunto completo de **15 épicas** y **54 historias de usuario** verificables que especifican de principio a fin el **flujo de ascenso del personal académico ordinario** y el **flujo de concurso de oposición** en **SIGMA** (*Sistema de Gestión Automatizado basado en Multiagentes para el Proceso de Ascenso Universitario* de la UNEG).

Cada historia enlaza de forma trazable su actor principal (`ROLE_*`), los códigos de permiso exactos, los agentes autónomos de apoyo, las compuertas obligatorias de intervención humana (*Human-in-the-Loop*, HITL), el fundamento normativo (`RPA 2022`, `RCO`, `ICO`) y las entidades o estados correspondientes de [sigma-datamodel.dbml](./sigma-datamodel.dbml) (esquema en *Database Markup Language*, `DBML`, versión `0.5-remediado-D09`, cubriendo `84/84` tablas de los módulos `m01`–`m07` y `m10`).

### Glosario de siglas técnicas y normativas

| Sigla | Significado | Sigla | Significado |
|:---|:---|:---|:---|
| **CNU** | Consejo Nacional de Universidades | **PIFA** | Plan Individual de Formación Académica |
| **DBML** | *Database Markup Language* | **PPI** | Programa de Promoción del Investigador |
| **IES** | Instituciones de Educación Superior | **PU** | Parágrafo Único |
| **LOPA** | Ley Orgánica de Procedimientos Administrativos | **RAG** | Generación Aumentada por Recuperación (*Retrieval-Augmented Generation*) |
| **MFA** | Autenticación multifactor (*Multi-Factor Authentication*) | **RBAC** | Control de acceso basado en roles (*Role-Based Access Control*) |
| **MVP** | Producto Mínimo Viable (*Minimum Viable Product*) | **RLS** | Seguridad a nivel de fila (*Row-Level Security*) |
| **PEII** | Programa de Estímulo a la Innovación e Investigación (ONCTI) | **SHA-256** | Algoritmo de resumen criptográfico seguro de 256 bits (*Secure Hash Algorithm 256*) |
| **SoD** | Segregación de funciones (*Separation of Duties*) | **SSO** | Inicio de sesión único (*Single Sign-On*) |
| **UC** | Unidades de Crédito | **UPP** | Unidad de Publicaciones Periódicas |

> [!WARNING]
> **Separación normativa obligatoria entre RPA y RCO/ICO**
>
> SIGMA aplica un aislamiento estricto entre ambos regímenes jurídicos en las capas de aplicación, multiagente y base de datos:
>
> 1. **Ámbitos separados:** el **Reglamento del Personal Académico (RPA, Res. CU-O-11-249, 20-06-2022)** rige la permanencia, la evaluación de desempeño y los **ascensos** del personal ordinario. El **Reglamento de Concurso de Oposición (RCO, Res. CU-E-03-168, 24-02-2006)** y su **Instructivo Procedimental (ICO, Res. CU-O-04-182, 13-03-2006)** rigen exclusivamente el **ingreso** al escalafón.
> 2. **Composición de jurados incompatible:** en **ascenso** (`RPA Art. 58` `[2004: Art. 57]`), el Profesor-Tutor **no participa**; el Consejo Académico designa `2` miembros principales y suplentes a propuesta del CAD más `1` principal y `1` suplente elegidos de la **terna del aspirante**. En **concurso de oposición** (`RCO Art. 19`; `ICO Norma 19`; `RPA Art. 41`), el Profesor-Tutor es **miembro nato obligatorio** (`1` de los `3`), los otros `2` los propone el CAD y **no existe terna del aspirante**.
> 3. **Requisito de postgrado y parámetro de exoneración derogada en ingreso:** la validación de `20` Unidades de Crédito (`UC`), promedio `>= 8,00` y Metodología de la Investigación (`RCO Art. 4`; `ICO Norma 4`) **no aplica exoneración automática**, pues la `Res. CU-O-14-812` (`07-10-2013`, `RPA 2022` pág. 2) derogó expresamente el antiguo Parágrafo Tercero del `Art. 40` (`ex-Art. 37 P3 RPA 2004`) y ni dicho texto ni el Programa de Estímulo a la Innovación e Investigación (`PEII`) constan en la normativa vigente de `Base/`. En `D09`, **`regla_ingreso_escalafon.permite_exoneracion_postgrado` inicia desactivado (`false` por defecto)** `[VERIFICAR CON LA UNIVERSIDAD]` (valor provisional: `false`, exige `20 UC` + Metodología) y solo podría habilitarse mediante resolución expresa del Consejo Universitario, dejando siempre trazado el contraste cuantitativo frente a `RPA 2022 Art. 33` (`10 UC` Instructor vs `20 UC` Asistente).
> 4. **Autonomía humana absoluta:** ninguno de los `9` agentes del catálogo (`8` activos en Sprint 0 y `CALCULADOR_DE_BAREMO` diferido a Fase 2) escribe en las `8` tablas decisorias (`decision_instancia`, `veredicto`, `voto_jurado`, `impugnacion_veredicto`, `acto_administrativo`, `sancion_disciplinaria`, ni en `punto_cuenta` o `asignacion_cargo` del subsistema hermano administrativo en la misma base de datos). Todo acto resolutivo pausa la ejecución en `ESCALADA_A_HUMANO` hasta recibir señal firmada en `solicitud_intervencion_humana`.

> [!NOTE]
> **Frontera con el subsistema administrativo, técnico y obrero (RSI y MDC)**
>
> Los `9` roles humanos exclusivos (`37` permisos atómicos) más los `16` permisos administrativos heredados en `5` roles compartidos activos de Sprint 0 (`37 + 16 = 53` permisos de Fase 2) de Carrera Administrativa, Técnica y Obrera definidos en [sigma-roles-y-permisos.md](./sigma-roles-y-permisos.md) (`§6` y `§8.3`) —regidos por el **Manual de Procedimientos de Reclutamiento, Selección e Ingreso (RSI, Res. CU-O-04-196, 13-03-2006)** y el **Manual Descriptivo de Cargos y Rutas de Promoción (MDC, Borrador v0.0.1 en validación institucional)** sobre los módulos `m08` y `m09` de [sigma-datamodel.dbml](./sigma-datamodel.dbml) (`plaza_rac`, `asignacion_cargo`, `candidatura`, `puntaje_baremo`, `punto_cuenta`) junto con el agente `CALCULADOR_DE_BAREMO`— se reservan para la **Fase 2** en un backlog funcional separado. Mientras `SIGMA_MODULE_RSI_MDC_ENABLED=false`, SIGMA bloquea tanto la asignación en `usuario_rol` de los `9` roles exclusivos como la ejecución en tiempo de ejecución de los `53` permisos de Fase 2 (incluidos los `16` heredados en los `5` roles compartidos, encapsulados bajo `/api/v1/admin-rsi/*` con respuesta `501`), acotando el **Sprint 0** al **MVP Académico (`m01–m07` y `m10`)**.

---

## Mapa general de épicas y ciclo de vida

El backlog se organiza en tres bloques complementarios: dos épicas transversales que habilitan la gobernanza común, seis épicas que cubren las seis fases del proceso de ascenso ordinario (`RPA Cap. V`) y siete épicas que cubren las seis fases del concurso de oposición (`RCO`/`ICO`) junto con las vías complementarias de ingreso y la frontera disciplinaria externa.

```mermaid
flowchart LR
    subgraph TR["Bloque A · Base transversal"]
        T1["EP-TR-01: RBAC, HITL y exclusiones"]
        T2["EP-TR-02: Tutoría, PIFA y desempeño"]
    end

    subgraph ASC["Bloque B · Ascenso ordinario (RPA Arts. 45-71)"]
        A1["EP-ASC-01\nF1 Elegibilidad"] --> A2["EP-ASC-02\nF2 Solicitud"]
        A2 --> A3["EP-ASC-03\nF3 Jurado 2+1"]
        A3 --> A4["EP-ASC-04\nF4 Mejoras y defensa"]
        A4 --> A5["EP-ASC-05\nF5 Veredicto y rechazo"]
        A5 -->|"Aprobado"| A6["EP-ASC-06\nF6 Depósitos y CU"]
        A5 -.->|"1er rechazo <=6m"| A3
    end

    subgraph OPO["Bloque C · Concurso de oposición e ingreso (RCO/ICO)"]
        O1["EP-OPO-01\nF1 Elegibilidad y exoneración"] --> O2["EP-OPO-02\nF2 Apertura e inscripción"]
        O2 --> O3["EP-OPO-03\nF3 Jurado Tutor+2"]
        O3 --> O4["EP-OPO-04\nF4 Admisibilidad y defensa"]
        O4 --> O5["EP-OPO-05\nF5 Veredicto y reprobación"]
        O5 -->|"Aprobado"| O6["EP-OPO-06\nF6 Depósito, Clasif. y CU"]
        O7["EP-OPO-07\nTraslados y frontera disciplinaria"]
    end

    T1 --> A1
    T1 --> O1
    T2 --> A1
    T2 --> O1
```

La tabla siguiente resume el inventario de épicas, el número de historias contenidas y su cobertura normativa exacta.

| Código | Bloque | Nombre de la épica | Historias | Marco normativo principal |
|:---|:---:|:---|:---:|:---|
| `EP-TR-01` | Transversal | Control de acceso RBAC, catálogos base, fronteras de exclusión y orquestación HITL | `HU-TR-01` a `HU-TR-03`, `HU-TR-09` | Arquitectura SIGMA; `RPA Arts. 16–25, 100–167, 192` |
| `EP-TR-02` | Transversal | Tutoría académica, PIFA, desempeño anual y consultas históricas | `HU-TR-04`, `HU-TR-05`, `HU-TR-06A`, `HU-TR-06B`, `HU-TR-07`, `HU-TR-08` | `RPA Arts. 6–8, 20 P2, 26, 36, 76–77, 82–87, 93`; `ICO N12` |
| `EP-ASC-01` | Ascenso | Fase 1: elegibilidad, antigüedad, límites de permanencia y trabajo de mérito | `HU-ASC-01` a `HU-ASC-04` | `RPA Arts. 11–14, 20 P1, 45, 48–56, 93.9, 98` |
| `EP-ASC-02` | Ascenso | Fase 2: solicitud ante Jefatura de Área, consignación y Acuerdo del CAD | `HU-ASC-05` a `HU-ASC-07` | `RPA Arts. 46–48, 54, 58 y PU` |
| `EP-ASC-03` | Ascenso | Fase 3: designación del jurado de ascenso (sin Tutor) e impedimentos | `HU-ASC-08` a `HU-ASC-10` | `RPA Arts. 57–62` `[2004: Art. 57]` |
| `EP-ASC-04` | Ascenso | Fase 4: revisión previa, devolución para mejoras, plazos y defensa pública | `HU-ASC-11` a `HU-ASC-14` | `RPA Arts. 61, 63–65` |
| `EP-ASC-05` | Ascenso | Fase 5: veredicto, voto salvado, impugnación y ruta de rechazo | `HU-ASC-15` a `HU-ASC-17` | `RPA Arts. 66–69, 170.9` |
| `EP-ASC-06` | Ascenso | Fase 6: depósitos paralelos, elevación del VRA y sanción retroactiva del CU | `HU-ASC-18` a `HU-ASC-19` | `RPA Arts. 70–71` |
| `EP-OPO-01` | Oposición | Fase 1: elegibilidad, postgrado (parámetro de exoneración) y trabajo de mérito | `HU-OPO-01` a `HU-OPO-03` | `RCO Arts. 4–6, 10–17 (esp. 13 P3)`; `ICO N4 y Nota, N10–11, N13–13.3`; `RPA 2022 pág. 2 (Res. CU-O-14-812)` y `Arts. 29–33, 40, 81 PU` |
| `EP-OPO-02` | Oposición | Fase 2: apertura periódica (2 convocatorias anuales), presupuesto vinculante, convocatoria e inscripción | `HU-OPO-04` a `HU-OPO-07` | `RCO Arts. 1–2, 7–9`; `ICO Pasos 1–8`; `RPA Arts. 37–38` |
| `EP-OPO-03` | Oposición | Fase 3: cronograma y designación del jurado de oposición (con Tutor nato) | `HU-OPO-08` a `HU-OPO-10` | `RCO Arts. 19–21`; `ICO N19–21, Pasos 9–10`; `RPA Art. 41` |
| `EP-OPO-04` | Oposición | Fase 4: admisibilidad formal, mejoras previas y defensa pública | `HU-OPO-11` a `HU-OPO-12` | `RCO Arts. 3, 14–15, 17–18`; `ICO N3, N14–18, Pasos 11–12`; `RPA Art. 41` |
| `EP-OPO-05` | Oposición | Fase 5: veredicto razonado, 4 actas, impugnación y contingencia disciplinaria | `HU-OPO-13A`, `HU-OPO-13B`, `HU-OPO-14` | `RCO Arts. 22–24`; `ICO N22–24, N23 Nota, Paso 13`; `RPA Arts. 43–44, 169.11, 170.9` |
| `EP-OPO-06` | Oposición | Fase 6: depósito paralelo, Comisión Clasificadora, sanción del CU y recursos | `HU-OPO-15`, `HU-OPO-16A`, `HU-OPO-16B`, `HU-OPO-17`, `HU-OPO-18` | `RCO Arts. 5–6, 16, 25–26`; `ICO Pasos 14–18`; `RPA Arts. 17–18, 42, 93.4` |
| `EP-OPO-07` | Ingreso/Control | Traslados, reincorporaciones, mención honorífica y frontera disciplinaria | `HU-OPO-19`, `HU-OPO-20A` a `HU-OPO-20D` | `RPA Arts. 29 b–c, 30, 34–35, 73 PU, 80, 93.7, 168–196` |

---

## Bloque A · Épicas transversales de gobierno, desempeño y seguridad

Las dos épicas de este bloque establecen los cimientos operativos que ambos flujos académicos comparten: aislamiento RBAC, calendarios institucionales, exclusión física de procesos fuera de alcance, compuertas HITL y gestión previa de tutoría, PIFA y desempeño anual.

### EP-TR-01 · Control de acceso RBAC, fronteras de exclusión y orquestación HITL

Esta épica define las capacidades técnicas de seguridad, parametrización normativa y control humano que impiden accesos indebidos, alucinaciones decisorias o la activación de trámites excluidos.

#### HU-TR-01 · Administración RBAC, aislamiento de Fase 2, calendarios de plazos y colecciones normativas RAG

- **Actor principal:** Administrador del sistema (`ROLE_ADMIN_SISTEMA`).
- **Permisos:** `rbac:gestionar_usuarios_roles`, `calendario:configurar_plazos`, `rag:gestionar_colecciones`, `rag:aprobar_coleccion` `[extensión operativa]`, `auditoria:consultar_bitacora`.
- **Agentes de apoyo:** Ninguno (configuración consumida por `GESTOR_DE_PLAZOS` y `AUDITOR_NORMATIVO`).
- **Base técnica:** Esquema [sigma-datamodel.dbml](./sigma-datamodel.dbml) (`usuario`, `sesion_usuario`, `rol_sistema`, `permiso_sistema`, `rol_permiso`, `usuario_rol`, `regla_plazo`, `dia_no_habil`, `coleccion_normativa`, `auditoria_cambio`, `decision_instancia`, `veredicto`, `voto_jurado`, `impugnacion_veredicto`, `acto_administrativo`, `sancion_disciplinaria`, `punto_cuenta`, `asignacion_cargo`).

**Historia de usuario:** Como **Administrador del sistema**, quiero gestionar usuarios, asignaciones multi-rol auditables con aislamiento completo de Fase 2, reglas de plazos por sede y colecciones normativas vectorizadas con doble aprobación diferenciada, para que SIGMA aplique mínimo privilegio, compute lapsos con exactitud y recupere artículos vigentes sin exponer funciones decisorias ni endpoints administrativos deshabilitados.

**Criterios de aceptación:**

1. **Dado** un usuario autenticado con `ROLE_ADMIN_SISTEMA`, **cuando** gestiona cuentas en `usuario` (`estado_cuenta`, autenticación multifactor `MFA` / inicio de sesión único `SSO`, expiración de credenciales y bloqueo) o revoca sesiones activas en `sesion_usuario` (`jti_hash`, `revocada_en`), **entonces** el sistema aplica los cambios autorizados y asienta traza inmutable en `auditoria_cambio` con `tipo_actor = HUMANO`, `operacion` (`INSERT`, `UPDATE` o `DELETE`) y encadenamiento criptográfico `prev_hash`/`row_hash` por partición.
2. **Dado** una operación de asignación o revocación lógica en `usuario_rol` (con arranque inicial obligatorio en migración que siembra `>= 2` cuentas técnicas `ROLE_ADMIN_SISTEMA`, la instancia emisora y un acto semilla, exigiendo protocolo auditado *break-glass* respaldado por acto CU ante contingencia de un solo administrador activo), **cuando** `ROLE_ADMIN_SISTEMA` asigna o revoca un código `ROLE_*`, **entonces** el sistema hace cumplir: alcance exclusivo (`ck_usuario_rol_ambito_unico`: como máximo uno de `id_sede`, `id_departamento_academico`, `id_area_conocimiento` o `id_unidad_organizativa`), control de suplencia (`ck_usuario_rol_suplencia_xor`, `ck_usuario_rol_no_autosuplencia`), prohibición de autoasignación en tiempo de ejecución (`ck_usuario_rol_no_autoasignacion`: `id_usuario_asignador NOT NULL` y `<> id_usuario`, reservando `NULL` solo a siembra inicial), incompatibilidad de segregación de funciones (`SoD`) exhaustiva entre `ROLE_ADMIN_SISTEMA` y los `32` roles restantes incluidos disciplinarios y Fase 2 (`fn_enforce_rbac_sod_usuario_rol`), doble aprobación 4-eyes (`requiere_doble_aprobacion = true`, `id_usuario_aprobador <> id_usuario_asignador` y `<> id_usuario`, sobre asignación pendiente no revocada con `id_acto_autorizacion` correspondiente al rol crítico), exclusión de edición en tiempo de ejecución del catálogo `rol_permiso`/`permiso_sistema` y coherencia de revocación (`ck_usuario_rol_activo_revocado`).
3. **Dado** el despliegue de Sprint 0 con `SIGMA_MODULE_RSI_MDC_ENABLED=false`, **cuando** se intenta asignar cualquiera de los `9` roles exclusivos de Fase 2 en `usuario_rol` **o** cuando cualquiera de los `5` roles compartidos activos en Sprint 0 (`ROLE_CONSEJO_UNIVERSITARIO`, `ROLE_VICERRECTOR_ACADEMICO`, `ROLE_FORMULACION_PRESUPUESTO`, `ROLE_RECTOR`, `ROLE_DIRECCION_PERSONAL`) invoca en tiempo de ejecución cualquiera de sus `16` permisos heredados de Fase 2 (`rsi:*`, `mdc:*`, `presupuesto:certificar_rac`, `presupuesto:verificar_punto_cuenta`, `presupuesto:tramitar_traspaso`, `presupuesto:asentar_imputacion` —todos encapsulados bajo `/api/v1/admin-rsi/*` junto con los `37` permisos de roles exclusivos—), **entonces** el middleware deniega determinísticamente la solicitud con `501 Not Implemented` (`MODULO_FASE2_DESHABILITADO`) sin ejecutar ninguna mutación sobre `m08`–`m09`.
4. **Dado** el catálogo `regla_plazo` y la tabla `dia_no_habil` (clave subrogada `id_dia_no_habil` con unicidad `UNIQUE NULLS NOT DISTINCT (fecha, id_sede)` en PostgreSQL 15+ para admitir asuetos locales simultáneos en distintas sedes e impedir feriados nacionales duplicados), **cuando** el administrador registra un feriado nacional, asueto universitario, receso académico o suspensión de actividades para una sede específica, **entonces** `GESTOR_DE_PLAZOS` recalcula únicamente vencimientos expresados en `DIAS_HABILES` de esa sede sin alterar los lapsos en `DIAS_CONTINUOS`.
5. **Dado** una nueva versión de un reglamento en `coleccion_normativa`, **cuando** un administrador la indexa mediante `rag:gestionar_colecciones` (`hash_sha256` e `id_coleccion_anterior` opcional) con trazabilidad cruzada `RPA 2022 ↔ RPA 2004`, `RCO (2006)`, `ICO (2006)`, `RSI (2006)` y `MDC (Borrador v0.0.1)` marcado en validación institucional, **entonces** la colección nace inactiva (`activa = false`, registrando `id_usuario_indexador`), solo queda habilitada para consultas de Generación Aumentada por Recuperación (`RAG`) de `AUDITOR_NORMATIVO` (`activa = true`) tras aprobación 4-eyes ejecutada mediante el permiso diferenciado `rag:aprobar_coleccion` por un segundo usuario distinto (`id_usuario_aprobador <> id_usuario_indexador`) respaldada por `id_acto_aprobacion` del `CONSEJO_UNIVERSITARIO` (`ck_coleccion_activa_aprobada`, `ck_coleccion_sod_indexador_aprobador`), y una vez aprobada queda **inmutable** (`fn_enforce_coleccion_normativa_inmutable`: solo desactivable; toda modificación o nueva versión normativa exige crear un nuevo registro enlazado por `id_coleccion_anterior` en estado `activa = false` y aprobarlo nuevamente preservando historial), recuperando fragmentos con su identificador exacto de instrumento, artículo y parágrafo.
6. **Dado** un usuario con `ROLE_ADMIN_SISTEMA` (cuenta técnica dedicada incompatible por `SoD` con los `32` roles restantes), **cuando** intenta autoasignarse roles, acumular otro rol, modificar una colección RAG ya aprobada o invocar endpoints de creación o edición sobre `decision_instancia`, `veredicto`, `voto_jurado`, `impugnacion_veredicto`, `acto_administrativo`, `sancion_disciplinaria`, `punto_cuenta` o `asignacion_cargo`, **entonces** el middleware y los triggers rechazan la operación (`403` o `409 COLECCION_APROBADA_INMUTABLE`) y registran explícitamente el intento en `auditoria_cambio` con `operacion = ACCESO_DENEGADO` (`operacion_auditoria.ACCESO_DENEGADO`) y `tipo_actor` (`HUMANO` o `SISTEMA`), sin depender de triggers de mutación `OLD`/`NEW`.

#### HU-TR-02 · Bloqueo de procesos excluidos y mantenimiento histórico de situaciones administrativas

- **Actores:** Dirección de Personal (`ROLE_DIRECCION_PERSONAL`) y agentes `ORQUESTADOR`, `CALCULADOR_DE_ANTIGUEDAD`, `GESTOR_DE_PLAZOS` y `NOTIFICADOR`.
- **Permisos:** `antiguedad:mantener_situaciones`.
- **Base normativa:** `RPA Arts. 11 PU, 16–25, 53, 56, 93.12, 100–167`.
- **Entidades DBML:** `situacion_administrativa`, `permiso_licencia`, `comision_servicio`, `excedencia`, `contrato_academico`, `plazo_tramite`, `notificacion`.

**Historia de usuario:** Como **Dirección de Personal**, quiero registrar y actualizar los intervalos históricos y estados de situaciones administrativas tramitadas fuera de SIGMA —manteniendo bloqueados los flujos y alertas sobre procesos excluidos y parcialmente excluidos—, para que el cómputo de antigüedad efectiva sea exacto sin automatizar aprobaciones fuera de alcance.

**Criterios de aceptación:**

1. **Dado** una situación administrativa aprobada fuera de SIGMA (`PERMISO_LICENCIA`, `COMISION_SERVICIO`, `EXCEDENCIA`) o un registro histórico (`BECA_POSTGRADO`, `ANIO_SABATICO`, `EVENTO_ESTANCIA_ACADEMICA`), **cuando** `ROLE_DIRECCION_PERSONAL` actualiza sus fechas y su estado (`SOLICITADO`, `APROBADO`, `EN_CURSO`, `CULMINADO`) en `situacion_administrativa` mediante `antiguedad:mantener_situaciones` (permiso restringido a mantenimiento histórico que nunca autoriza aprobar permisos, conceder licencias, aprobar comisiones ni conceder excedencias en SIGMA), **entonces** el sistema exige soporte documental (`id_acto_administrativo` u `observacion`) ante toda modificación retroactiva, asienta traza inmutable `OLD`/`NEW` en `auditoria_cambio` y persiste el registro para lectura exclusiva de `CALCULADOR_DE_ANTIGUEDAD`.
2. **Dado** un docente con registros acumulados de `EXCEDENCIA` de tipo `PASIVA` (`RPA Arts. 165–167`, distinta de la `excedencia activa` remunerada de los `Arts. 161–164`), **cuando** un nuevo intervalo excede el tope de `6` años por designación (`RPA Art. 165 b)`) o el límite acumulado de `12` años —o se detecta no retorno al cumplirse dicho lapso (causal de exclusión de la Universidad y pérdida de todos los derechos conforme a `RPA 2022 Art. 167`)—, **entonces** el trigger `fn_enforce_excedencia_pasiva_limit` (especificado en `D09` para PostgreSQL 15+) bloquea el exceso o señala la causal `EXCLUSION_POR_EXCEDENCIA` sin iniciar workflow automatizado, y `fn_validate_computo_antiguedad_situacion` impide marcar `computa_antiguedad_escalafon = true` en excedencias pasivas o permisos `ACTIVIDAD_NO_ACADEMICA`.
3. **Dado** el conjunto de procesos excluidos o parcialmente excluidos (Concursos de Credenciales, Becas, Año Sabático, Congresos, Obvenciones, Permisos, Comisiones y Excedencias), **cuando** `ORQUESTADOR`, `GESTOR_DE_PLAZOS` o `NOTIFICADOR` intenta crear trámites, plazos en `plazo_tramite` o avisos en `notificacion` para cualquiera de ellos, **entonces** el sistema rechaza la operación por especialización disjunta en `tramite` (FKs compuestas `(id_tramite, tipo_tramite)` en los cuatro subtipos) y restricción indirecta de `tipo_tramite` a través de `tramite` o `plazo_tramite` (cuando ambas FKs en `notificacion` sean nulas, la regla de aplicación bloquea la creación para procesos excluidos).
4. **Dado** pagos por obvenciones de Dedicación Exclusiva (`RPA Art. 11 PU; Art. 93.12`), **cuando** se consulta el modelo de datos, **entonces** el sistema no solicita ni persiste registros de obvenciones por carecer de impacto en escalafón y antigüedad.

#### HU-TR-03 · Orquestación durable multiagente, compuertas HITL y respaldo normativo auditable

- **Actores:** Jefe de Área (`ROLE_JEFE_AREA`), Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`), Consejo Asesor Departamental (`ROLE_CAD`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`), Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`), Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`), Comisión Clasificadora (`ROLE_COMISION_CLASIFICADORA`), Rector (`ROLE_RECTOR`) y Formulación Presupuestaria (`ROLE_FORMULACION_PRESUPUESTO`), junto con los agentes `ORQUESTADOR` y `AUDITOR_NORMATIVO`.
- **Permisos:** `hitl:responder_intervencion` `[extensión operativa]` (combinado con el permiso decisorio específico de la etapa sobre `decision_instancia`).
- **Base normativa:** Principio de autonomía humana de [sigma-roles-y-permisos.md](./sigma-roles-y-permisos.md#72-agentes-autónomos-de-sigma-no-humanos--hitl).
- **Entidades DBML:** `ejecucion_agente`, `mensaje_agente`, `solicitud_intervencion_humana`, `evidencia_normativa_ejecucion`, `evento_tramite`, `coleccion_normativa`, `decision_instancia`, `veredicto`, `voto_jurado`, `impugnacion_veredicto`, `acto_administrativo`, `sancion_disciplinaria`, `punto_cuenta`, `asignacion_cargo` (enum `estado_intervencion_humana`).

**Historia de usuario:** Como **integrante de un órgano colegiado o autoridad académica**, quiero recibir en mi bandeja HITL los dictámenes preliminares de los agentes acompañados de citas literales del reglamento y alertas de antinomias, para emitir decisiones jurídicas vinculantes con pleno control humano mientras la orquestación permanece pausada.

**Criterios de aceptación:**

1. **Dado** un trámite activo en `SOLICITUD_ASCENSO`, `APERTURA_CONCURSO_OPOSICION` o `INSCRIPCION_CONCURSO` (el cuarto valor del supertipo `tipo_tramite`, `SOLICITUD_PERSONAL_ADMINISTRATIVO`, corresponde al subsistema hermano RSI) que llega a un punto de decisión colegiada o unipersonal, **cuando** los agentes completan su pre-auditoría, **entonces** `ORQUESTADOR` cambia `ejecucion_agente.estado` a `ESCALADA_A_HUMANO`, crea un registro `PENDIENTE` en `solicitud_intervencion_humana` dirigido al rol humano competente y suspende el flujo.
2. **Dado** un dictamen o alerta emitido por `VERIFICADOR_DE_RECAUDOS`, `EVALUADOR_DE_ELEGIBILIDAD` o `AUDITOR_NORMATIVO` (quedando `CALCULADOR_DE_BAREMO` diferido a Fase 2 sobre `m09`), **cuando** se presenta en la bandeja HITL, **entonces** incluye cada artículo citado en `evidencia_normativa_ejecucion` con texto literal recuperado de `coleccion_normativa` y, si existe contradicción reglamentaria vigente, destaca la alerta sin ejecutar acciones sancionatorias ni resolutivas.
3. **Dado** una solicitud HITL en estado `PENDIENTE`, **cuando** el usuario humano autorizado ejecuta `hitl:responder_intervencion` junto con el permiso de la etapa registrando su decisión (`APROBADO`, `NEGADO`, `DIFERIDO` o `DEVUELTO`) con justificación auditable, **entonces** el sistema marca la compuerta como `RESPONDIDA` exigiendo `payload_respuesta` firmado (`ck_intervencion_respondida_completa`), persiste el enum `resultado_decision` en `decision_instancia` enlazado mediante `decision_instancia.id_intervencion_humana` (o el acto humano en la tabla decisoria correspondiente), asienta el rastro en `evento_tramite` (`tipo_actor`, `prev_hash`/`row_hash`) y reanuda el `ORQUESTADOR`.
4. **Dado** una solicitud HITL en estado `PENDIENTE` cuyo plazo límite vence sin respuesta humana o cuyo trámite asociado se cierra anticipadamente por desistimiento, retiro o anulación, **cuando** el sistema procesa el vencimiento o el cierre del trámite, **entonces** transiciona `solicitud_intervencion_humana.estado` a `EXPIRADA` (emitiendo alerta de escalamiento al órgano superior sin aprobar tácitamente) o a `CANCELADA` (anulando la compuerta pendiente y registrando el evento en `evento_tramite`).
5. **Dado** cualquier agente del enumerado `tipo_agente`, **cuando** intenta escribir directamente en `decision_instancia`, `veredicto`, `voto_jurado`, `impugnacion_veredicto`, `acto_administrativo`, `sancion_disciplinaria`, `punto_cuenta` o `asignacion_cargo`, **entonces** la capa de autorización de base de datos deniega la transacción de forma incondicional.

#### HU-TR-09 · Carga inicial y mantenimiento de catálogos académicos, estructura organizativa y expediente de persona

- **Actores:** Administrador del sistema (`ROLE_ADMIN_SISTEMA`) y Dirección de Personal (`ROLE_DIRECCION_PERSONAL`).
- **Permisos:** `rbac:gestionar_usuarios_roles`, `calendario:configurar_plazos`, `antiguedad:mantener_situaciones`, `disciplina:custodiar_domicilio_sancion`.
- **Agentes de apoyo:** Ninguno (catálogos base consumidos por los `8` agentes activos de Sprint 0).
- **Base normativa:** Arquitectura de datos `D09` (`m01`, `m02`, `m03`, `m06`); `RPA Arts. 5, 11–14, 192.2`.
- **Entidades DBML:** `division_territorial`, `sede`, `unidad_organizativa`, `departamento_academico`, `area_conocimiento`, `persona`, `persona_telefono`, `persona_correo`, `persona_direccion`, `experiencia_laboral`, `capacitacion_persona`, `categoria_escalafon`, `adscripcion_departamento`, `tipo_recaudo`.

**Historia de usuario:** Como **Administrador del sistema** y **Dirección de Personal**, quiero inicializar y mantener los catálogos institucionales (territorio, sedes, estructura académica, categorías escalafonarias y tipos de recaudo) junto con los datos de contacto, domicilio de notificación, adscripción y trayectoria de cada persona, para que el MVP Académico opere de extremo a extremo sin cargas manuales directas en base de datos.

**Criterios de aceptación:**

1. **Dado** la inicialización o actualización estructural de la UNEG, **cuando** `ROLE_ADMIN_SISTEMA` mantiene los catálogos de `division_territorial` (`UNIQUE NULLS NOT DISTINCT (id_division_padre, nombre)`), `sede`, `unidad_organizativa`, `departamento_academico`, `area_conocimiento`, `categoria_escalafon` (`Instructor` a `Titular`) y `tipo_recaudo` (consumido por `requisito_recaudo`), **entonces** el sistema preserva la integridad referencial en 3FN y habilita el scoping organizacional de `usuario_rol` y la parametrización de recaudos por trámite.
2. **Dado** el alta o actualización de un miembro del personal académico en `persona`, **cuando** `ROLE_DIRECCION_PERSONAL` registra o actualiza sus datos en `persona_telefono`, `persona_correo`, `persona_direccion` (exigiendo un único domicilio principal `es_domicilio_notificacion = true` para notificaciones del `RPA Art. 192.2`), `experiencia_laboral`, `capacitacion_persona` y `adscripcion_departamento` (una sola vigencia abierta sin solapamiento), **entonces** el sistema valida unicidades parciales y rangos sin solapamiento, asienta traza en `auditoria_cambio` y expone el expediente actualizado para elegibilidad, tutoría y disciplina.

---

### EP-TR-02 · Tutoría académica, PIFA, desempeño anual y consultas históricas

Esta épica agrupa los procesos académicos previos y recurrentes que alimentan tanto la elegibilidad de ascenso ordinario (evaluación anual y PIFA de Instructores) como la elegibilidad y conformación de jurado del concurso de oposición (Profesor-Tutor asignado desde la contratación).

#### HU-TR-04 · Designación, aceptación, impedimentos y sustitución del Profesor-Tutor

- **Actores:** Consejo Asesor Departamental (`ROLE_CAD`) y Profesor-Tutor (`ROLE_PROFESOR_TUTOR`).
- **Permisos:** `tutoria:designar_sustituir`, `tutoria:aceptar_o_impedimento`.
- **Agentes de apoyo:** `GESTOR_DE_JURADO` (verificación de `impedimento_persona`), `NOTIFICADOR`.
- **Base normativa:** `RPA Art. 26`; `RCO Art. 12, P1–P3`; `ICO Normas 12, 12.1, 12.2 y 12.3`.
- **Entidades DBML:** `tutoria_academica`, `impedimento_persona`, `academico_especial`, `academico_ordinario` (enums `causa_fin_tutoria`, `causal_impedimento`).

**Historia de usuario:** Como **Consejo Asesor Departamental** y **Profesor-Tutor**, quiero designar a un profesor ordinario del área de conocimiento como tutor, registrar su aceptación obligatoria o declaración de impedimento y gestionar su sustitución cuando exista causal justificada, para asegurar el acompañamiento obligatorio del PIFA y del futuro trabajo de mérito de oposición.

**Criterios de aceptación:**

1. **Dado** el alta de un docente en `academico_especial` (`CONTRATADO`) —aplicando la regla transitoria para contratados antes del `11 de octubre de 2004` (`RCO Art. 12 P1`; `ICO Norma 12.1`)—, **cuando** `ROLE_CAD` postula a un profesor ordinario de la misma área de conocimiento (`tutoria:designar_sustituir`), **entonces** el sistema valida que pertenezca a `academico_ordinario` y verifica en `impedimento_persona` la ausencia de vínculo conyugal o concubinario y parentesco hasta `4.º` grado de consanguinidad o `2.º` de afinidad (`RCO Art. 12 P2`), además de amistad o enemistad manifiesta según `ICO Norma 12.2` `[VERIFICAR CON LA UNIVERSIDAD: confirmar si ICO Norma 12.2 (13-03-2006) complementa válidamente al RCO Art. 12 P2 (24-02-2006), que no incluye amistad o enemistad manifiesta; valor provisional por defecto: habilitadas ambas causales de ICO Norma 12.2 con bandera paramétrica configurable]`.
2. **Dado** un profesor ordinario designado sin impedimento registrado, **cuando** recibe la notificación en SIGMA y ejecuta `tutoria:aceptar_o_impedimento` (`RCO Art. 12 P2`), **entonces** el sistema asienta la aceptación obligatoria de la tutoría; si declara un impedimento tipificado en `causal_impedimento`, registra el soporte y devuelve el caso al CAD para nueva designación.
3. **Dado** una tutoría activa en `tutoria_academica`, **cuando** `ROLE_CAD` solicita sustitución (`tutoria:designar_sustituir`) invocando las causales taxativas del `RCO Art. 12 P3` (`ENFERMEDAD_COMPROBADA`, `INCUMPLIMIENTO_DEL_TUTOR`, `INCUMPLIMIENTO_DEL_TUTORADO`) o `OTRA` prevista adicionalmente en `ICO Norma 12.3` `[VERIFICAR CON LA UNIVERSIDAD: confirmar validez de la 4.ª causal abierta de ICO Norma 12.3 frente a las 3 causales taxativas de RCO Art. 12 P3; valor provisional por defecto: admitida causal OTRA con justificación motivada obligatoria y aval del CAD]`, **entonces** el sistema cierra el registro previo con `causa_fin_tutoria`, vincula al nuevo tutor ordinario y conserva intacto el historial del PIFA.
4. **Dado** un `ROLE_PROFESOR_TUTOR` autenticado, **cuando** accede a SIGMA, **entonces** su alcance de datos queda restringido exclusivamente al PIFA, las evaluaciones anuales y el trabajo de mérito de sus tutelados activos en `tutoria_academica`.

#### HU-TR-05 · Formulación, aprobación, seguimiento y correctivos del PIFA

- **Actores:** Profesor-Tutor (`ROLE_PROFESOR_TUTOR`) y Consejo Asesor Departamental (`ROLE_CAD`).
- **Permisos:** `pifa:formular`, `pifa:aprobar`, `pifa:registrar_seguimiento`, `pifa:aplicar_correctivos`.
- **Agentes de apoyo:** `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 26 PU, 83, 94 y 98`; `RCO Art. 4`.
- **Entidades DBML:** `plan_formacion`, `actividad_plan_formacion`, vista `v_plan_formacion_cumplimiento` (enum `estado_plan_formacion`).

**Historia de usuario:** Como **Profesor-Tutor**, quiero formular junto con el CAD el Plan Individual de Formación Académica (PIFA), registrar el avance de créditos y cursos y aplicar correctivos formativos antes de la evaluación anual, para que el docente contratado o Instructor cumpla el requisito formativo exigido en oposición y en el ascenso a Asistente.

**Criterios de aceptación:**

1. **Dado** un tutelado con tutoría vigente, **cuando** `ROLE_PROFESOR_TUTOR` registra metas y actividades (`CURSO_POSTGRADO`, `CURSO_FORMACION_DOCENTE`, `ACTIVIDAD_INVESTIGACION`, `ACTIVIDAD_EXTENSION`) en `plan_formacion`, **entonces** el sistema persiste el registro inicial con `plan_formacion.estado = BORRADOR` (`estado_plan_formacion.BORRADOR` en `D09`) y lo remite al CAD (`ROLE_CAD`) para su co-formulación y aprobación formal (`pifa:aprobar`), transicionando a `VIGENTE` (si sustituye un plan previo vigente, marca el anterior como `SUSTITUIDO` preservando su historial).
2. **Dado** un PIFA en estado `VIGENTE`, **cuando** el tutor registra avances periódicos y aprobación de asignaturas de postgrado (`pifa:registrar_seguimiento`), **entonces** el sistema recalcula determinísticamente el porcentaje de cumplimiento mediante la vista `v_plan_formacion_cumplimiento` (`porcentaje_cumplimiento = (actividades_obligatorias_completadas / total_actividades_obligatorias) × 100`, con peso uniforme por actividad mientras el CAD no asigne pesos explícitos que sumen `100 %`), habilita el estado `CUMPLIDO` al alcanzar `100 %` de metas obligatorias y marca `INCUMPLIDO` si vence el período formativo aprobado con porcentaje `< 100 %`.
3. **Dado** un tutelado con rezagos detectados antes del cierre anual, **cuando** `ROLE_PROFESOR_TUTOR` registra estrategias y correctivos formativos (`pifa:aplicar_correctivos`, `RPA Art. 83`), **entonces** el sistema asienta la evidencia formativa en el expediente antes de emitir el informe anual sumativo, sin permitir que el CAD suplante la función formativa del tutor.

#### HU-TR-06A · Informe anual de desempeño cofirmado para todo miembro del personal académico

- **Actores:** Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`), Profesor-Tutor (`ROLE_PROFESOR_TUTOR`), Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Profesor contratado (`ROLE_PROFESOR_CONTRATADO`) y Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`).
- **Permisos:** `desempeno:elaborar_informe`, `desempeno:cofirmar_informe`.
- **Agentes de apoyo:** `NOTIFICADOR`, `ORQUESTADOR`.
- **Base normativa:** `RPA Arts. 6, 47 y 82`; `RCO Art. 4 y Art. 9.2` (recaudo de evaluación de desempeño para inscripción en oposición).
- **Entidades DBML:** `evaluacion_desempeno_academico`, `evaluacion_desempeno_detalle`.

**Historia de usuario:** Como **Jefe de Departamento** junto con el **Profesor-Tutor**, quiero elaborar y cofirmar con todo miembro evaluado del personal académico (ordinario, contratado o auxiliar académico) el informe anual de desempeño, para acreditar el cumplimiento anual exigido en ascenso y concurso de oposición.

**Criterios de aceptación:**

1. **Dado** el cierre de un período anual de evaluación, **cuando** `ROLE_JEFE_DEPARTAMENTO` y `ROLE_PROFESOR_TUTOR` (cuando exista tutor asignado) completan los indicadores de `evaluacion_desempeno_academico` (`desempeno:elaborar_informe`: docencia, investigación, extensión, gestión administrativa y formación), **entonces** el sistema habilita el informe para revisión de todo miembro evaluado del personal académico (`ROLE_PROFESOR_ORDINARIO`, `ROLE_PROFESOR_CONTRATADO` o `ROLE_AUXILIAR_ACADEMICO`, conforme a `RPA Arts. 6 y 82`).
2. **Dado** un informe anual disponible para revisión del evaluado, **cuando** el miembro evaluado ingresa observaciones u objeciones libres (`pronunciamiento_del_evaluado`) y ejecuta `desempeno:cofirmar_informe` (`RPA Art. 82`), **entonces** el sistema exige las firmas digitales auditables con marca de tiempo en `evaluacion_desempeno_academico` de las partes aplicables (`firmado_por_jefe_departamento`/`fecha_firma_jefe_departamento`, `firmado_por_tutor`/`fecha_firma_tutor` cuando exista tutor asignado y `firmado_por_evaluado`/`fecha_firma_evaluado`, validadas por `ck_eval_acad_firmas_fechas` y `ck_eval_acad_sellado_completo`) para activar `sellado_y_elevado_cad = true` y elevar el informe al CAD (respaldando además el recaudo de evaluación de desempeño exigido en `RCO Art. 9.2`).

#### HU-TR-06B · Informe y sanción de renovación contractual de profesores contratados en octubre

- **Actores:** Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`) y Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`).
- **Permisos:** `contrato:informar_renovacion`, `contrato:considerar_renovacion_alta`, `escalafon:sancionar_traslado`.
- **Agentes de apoyo:** `NOTIFICADOR`, `ORQUESTADOR`.
- **Base normativa:** `RPA Arts. 20 y 20 P2` *(el permiso `escalafon:sancionar_traslado` en `sigma-roles-y-permisos.md` ampara expresamente contratos especiales y prórrogas del `Art. 20 RPA`)*.
- **Entidades DBML:** `contrato_academico`, `evaluacion_desempeno_academico`, `acto_administrativo`.

**Historia de usuario:** Como **Jefe de Departamento, Consejo Académico y Consejo Universitario**, quiero emitir y sancionar en el mes de octubre el informe de renovación de miembros especiales contratados con base en su desempeño anual, para formalizar prórrogas contractuales auditables sin exceder el término anual reglamentario.

**Criterios de aceptación:**

1. **Dado** un profesor contratado con contrato anual (`<= 1` año, `RPA Art. 20`) y evaluación anual de desempeño sellada, **cuando** llega el mes de octubre, **entonces** `ROLE_JEFE_DEPARTAMENTO` emite el informe de renovación (`contrato:informar_renovacion`) vinculado al expediente de `contrato_academico`.
2. **Dado** el informe de renovación remitido por el departamento, **cuando** `ROLE_CONSEJO_ACADEMICO` lo considera (`contrato:considerar_renovacion_alta`) y `ROLE_CONSEJO_UNIVERSITARIO` lo sanciona (`escalafon:sancionar_traslado`), **entonces** el sistema registra la prórroga en `contrato_academico` con su `acto_administrativo` correspondiente (dejando trazada la consulta abierta sobre tope máximo de renovaciones consecutivas `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto sin tope fijo hasta definición del CU]`).

#### HU-TR-07 · Ponderación del desempeño, período de observación (`< 7,5`) y antinomia de remoción

- **Actores:** Consejo Asesor Departamental (`ROLE_CAD`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`), Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`) y Rector (`ROLE_RECTOR`).
- **Permisos:** `desempeno:conocer_elevar`, `desempeno:evaluar_aspectos`, `desempeno:activar_observacion`, `desempeno:conocer_ponderar`, `desempeno:opinar_remocion`, `desempeno:ponderar_y_remover`, `desempeno:expedir_remocion`.
- **Agentes de apoyo:** `AUDITOR_NORMATIVO`, `ORQUESTADOR`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 36, 83–87, 170.2 y 172 b)`.
- **Entidades DBML:** `evaluacion_desempeno_academico`, `periodo_observacion_desempeno`, `falta_disciplinaria`.

**Historia de usuario:** Como **Consejo Asesor Departamental**, quiero conocer los informes anuales firmados, activar el período de observación de un año cuando el índice caiga por debajo de `7,5` y elevar el expediente al CA y al CU si persiste la deficiencia, para garantizar la calidad académica con control humano explícito ante la antinomia reglamentaria de remoción frente a suspensión.

**Criterios de aceptación:**

1. **Dado** la fijación de criterios de evaluación sobre los aspectos del `Art. 36 del RPA` (conocimientos, habilidades, destrezas, credenciales, desempeño y comportamiento ético y moral), **cuando** `ROLE_CONSEJO_ACADEMICO` y `ROLE_CONSEJO_UNIVERSITARIO` aprueban conjuntamente la ponderación en escala de `1` a `10` por actividad académica (`RPA Art. 84`), **entonces** el sistema aplica esa tabla de pesos en el cálculo de índice anual.
2. **Dado** un informe anual cofirmado con índice `< 7,5`, **cuando** `ROLE_CAD` conoce el informe y lo eleva a CA y CU (`RPA Art. 83`), **entonces** activa un registro en `periodo_observacion_desempeno` con `resultado = EN_CURSO` (`resultado_observacion_desempeno`) y un plan especial de trabajo por `1` año (`RPA Art. 85`).
3. **Dado** un docente que concluye el año de observación con índice `>= 7,5`, **cuando** se cierra la evaluación del período, **entonces** `periodo_observacion_desempeno.resultado` pasa a `SUPERADO` y se restituye su elegibilidad ordinaria.
4. **Dado** un docente que mantiene índice `< 7,5` al concluir el año de observación (`PERSISTE_DEFICIENCIA`), **cuando** el caso escala al CAD, CA y CU, **entonces** `AUDITOR_NORMATIVO` adjunta en la bandeja HITL la alerta expresa de antinomia entre `RPA Art. 86` (remoción decidida por el CU y expedida por el Rector) y `RPA Arts. 170.2, 172 b) y 177` (falta grave tipificada en `170.2`, suspensión en `172 b)` y competencia sancionadora rectoral en `Art. 177`), impidiendo cualquier remoción o sanción automatizada sin acto humano firme.

#### HU-TR-08 · Consultas históricas del expediente, escalafón general y actividades de auxiliares académicos

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Miembro honorario (`ROLE_HONORARIO`), Miembro jubilado (`ROLE_JUBILADO`) y Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`).
- **Permisos:** `escalafon:consultar_propio` `[extensión operativa]`, `expediente:consultar_historico`, `escalafon:consultar_general` `[extensión operativa]`, `auxiliar:registrar_actividades`, `auxiliar:consultar_supervisor`.
- **Base normativa:** `RPA Arts. 4, 7, 8, 76–78 y 93`.
- **Entidades DBML:** `personal_academico`, `historial_categoria`, `historial_dedicacion`, `academico_especial` (`tipo_especial = AUXILIAR_ACADEMICO`), `actividad_auxiliar_academico` (`tipo_actividad_auxiliar`).

**Historia de usuario:** Como **miembro del personal académico (ordinario, auxiliar, honorario o jubilado)**, quiero consultar mi trayectoria institucional, la nómina escalafonaria general y —en el caso de auxiliares académicos— registrar mis actividades de colaboración bajo mi profesor supervisor, para ejercer el derecho de información y respaldar futuras postulaciones sin vulnerar la privacidad de terceros.

**Criterios de aceptación:**

1. **Dado** un usuario con `ROLE_HONORARIO` o `ROLE_JUBILADO`, **cuando** accede al portal, **entonces** puede leer únicamente su propio historial de categorías, contratos y resoluciones (`expediente:consultar_historico`) y el listado público del escalafón general (`escalafon:consultar_general`), sin botones ni permisos para iniciar ascensos, oposiciones o evaluaciones.
2. **Dado** un usuario con `ROLE_AUXILIAR_ACADEMICO` registrado en `academico_especial` (`tipo_especial = AUXILIAR_ACADEMICO`), **cuando** consulta su perfil, **entonces** visualiza al profesor de la Universidad a `DE` o `TC` asignado como supervisor (`auxiliar:consultar_supervisor`, `RPA Art. 76`) y registra sus horas y actividades de apoyo en `actividad_auxiliar_academico` (`auxiliar:registrar_actividades`, `RPA Art. 77`, `tipo_actividad_auxiliar`: `CLASE_TEORICA`, `LABORATORIO`, `TALLER`, `MATERIAL_INSTRUCCIONAL`, `SUPERVISION_ESTUDIANTES`, `INVESTIGACION_CAMPO_LAB` o `AUTOFORMACION`, con `horas_dedicadas > 0` y validación del supervisor `validado_por_supervisor`/`fecha_validacion`).
3. **Dado** un `ROLE_AUXILIAR_ACADEMICO` (`academico_especial` con `tipo_especial = AUXILIAR_ACADEMICO`), **cuando** intenta iniciar un trámite de `SOLICITUD_ASCENSO` directo hacia categorías ordinarias, **entonces** el sistema bloquea la acción y le indica que su única vía hacia el escalafón ordinario es el Concurso de Oposición bajo `RPA Art. 81 PU`.

---

## Bloque B · Flujo de ascenso del personal académico ordinario (RPA Cap. V, Arts. 45–71)

Este bloque modela de forma exhaustiva las **6 fases oficiales del proceso de ascenso ordinario** definidas en el `Capítulo V del RPA (2022)` y sincronizadas con [sigma-roles-y-permisos.md §8.2](./sigma-roles-y-permisos.md#82-matriz-de-ascenso), los diagramas de referencia de flujo del proceso de ascenso (disponibles en `./sigma-diagramas/UNEG - Diagramas de Flujo del Proceso de Ascenso (RPA)/`) y `estado_solicitud_ascenso` en [sigma-datamodel.dbml](./sigma-datamodel.dbml).

```mermaid
stateDiagram-v2
    [*] --> BORRADOR
    BORRADOR --> DESISTIDA: Desistimiento HITL/CU (Art. 201 [VERIFICAR])
    CONSIGNADA --> DESISTIDA: Desistimiento HITL/CU (Art. 201 [VERIFICAR])
    EN_CONSEJO_DEPARTAMENTAL --> DESISTIDA: Desistimiento HITL/CU previo a veredicto
    EN_CONSEJO_ACADEMICO --> DESISTIDA: Desistimiento HITL/CU previo a veredicto
    JURADO_DESIGNADO --> DESISTIDA: Desistimiento HITL/CU previo a veredicto
    EN_REVISION_JURADO --> DESISTIDA: Desistimiento HITL/CU previo a veredicto
    DEVUELTA_PARA_MEJORAS --> DESISTIDA: Desistimiento HITL/CU previo a veredicto
    DEFENSA_CONVOCADA --> DESISTIDA: Desistimiento HITL/CU previo a defensa
    ESPERANDO_NUEVO_TRABAJO --> DESISTIDA: Desistimiento HITL/CU previo a nuevo trabajo
    DESISTIDA --> [*]
    BORRADOR --> CONSIGNADA: Consigna ante Jefe Área (Art. 46)
    CONSIGNADA --> EN_CONSEJO_DEPARTAMENTAL: Remite a CAD
    EN_CONSEJO_DEPARTAMENTAL --> BORRADOR: Devuelta por CAD para subsanar (Art. 46)
    EN_CONSEJO_DEPARTAMENTAL --> NEGADA: Negación motivada CAD
    EN_CONSEJO_DEPARTAMENTAL --> EN_CONSEJO_ACADEMICO: Acuerdo CAD + candidatos (Arts. 46, 58 PU)
    EN_CONSEJO_ACADEMICO --> JURADO_DESIGNADO: CA designa 2+1 <=30 d.h. (Art. 58)
    JURADO_DESIGNADO --> EN_REVISION_JURADO: Entrega y cronograma Pres. (Art. 61)
    EN_REVISION_JURADO --> DEVUELTA_PARA_MEJORAS: Devuelve mejoras 30 d.c. (Art. 63)
    DEVUELTA_PARA_MEJORAS --> DEFENSA_CONVOCADA: Corrige y reconvoca <=1 mes desde 1.ª convocatoria (Art. 63)
    DEVUELTA_PARA_MEJORAS --> NEGADA: Vencimiento >30 d.c. sin mejoras / cierre HITL (Arts. 63, 201 [VERIFICAR])
    EN_REVISION_JURADO --> DEFENSA_CONVOCADA: Anuncio 1 sem antes <=2 meses (Art. 61)
    DEFENSA_CONVOCADA --> APROBADA_POR_JURADO: Mayoría aprueba / Acta <=3 d.h. VRA (Art. 66)
    DEFENSA_CONVOCADA --> RECHAZADA_POR_JURADO: Mayoría rechaza / Acta <=15 d.c. CA (Art. 67)
    RECHAZADA_POR_JURADO --> EN_IMPUGNACION_VEREDICTO: Reclamo forma <=3 d.h. ante CA (Art. 67 PU)
    EN_IMPUGNACION_VEREDICTO --> DEFENSA_CONVOCADA: Con lugar (destino típico; o fase previa según acto viciado)
    EN_IMPUGNACION_VEREDICTO --> ESPERANDO_NUEVO_TRABAJO: Sin lugar (1er rechazo firme)
    EN_IMPUGNACION_VEREDICTO --> NEGADA: Sin lugar (2do rechazo firme; Alerta Falta Grave Art. 69)
    RECHAZADA_POR_JURADO --> ESPERANDO_NUEVO_TRABAJO: 1er rechazo firme <=6 meses (Art. 68)
    ESPERANDO_NUEVO_TRABAJO --> EN_CONSEJO_ACADEMICO: Nuevo trabajo Dpto / CA ratifica o cambia jurado
    ESPERANDO_NUEVO_TRABAJO --> NEGADA: Vencimiento >6 meses sin nuevo trabajo (Art. 68)
    RECHAZADA_POR_JURADO --> NEGADA: 2do rechazo (Alerta Falta Grave Art. 69)
    APROBADA_POR_JURADO --> DEPOSITADA_PUBLICACIONES: Depósitos UPP + Dpto <=15 d.c. (Art. 70)
    APROBADA_POR_JURADO --> NEGADA: Incumplimiento depósito >15 d.c. / cierre excepcional (Art. 201)
    DEPOSITADA_PUBLICACIONES --> EN_CONSEJO_UNIVERSITARIO: VRA eleva <=30 d.h. sin voto CA (Art. 71)
    EN_CONSEJO_UNIVERSITARIO --> ASCENSO_SANCIONADO: Sanción CU retroactiva a fecha acta (Art. 71)
    EN_CONSEJO_UNIVERSITARIO --> DEPOSITADA_PUBLICACIONES: Devolución CU para subsanación administrativa
    EN_CONSEJO_UNIVERSITARIO --> NEGADA: Negación motivada CU (Art. 201 [VERIFICAR])
    NEGADA --> [*]
    ASCENSO_SANCIONADO --> [*]
```

### EP-ASC-01 · Fase 1: elegibilidad, antigüedad, límites de permanencia y trabajo de mérito

Esta épica automatiza el diagnóstico previo de elegibilidad del profesor ordinario antes de abrir una solicitud formal, asegurando cálculo determinista del tiempo de servicio, validación estricta de títulos y vigilancia no sancionatoria del límite de permanencia.

#### HU-ASC-01 · Cálculo determinista de antigüedad, equivalencias de dedicación y regla de no arrastre

- **Actor principal:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`).
- **Permisos:** `escalafon:consultar_propio` `[extensión operativa]`.
- **Agentes de apoyo:** `CALCULADOR_DE_ANTIGUEDAD` (determinista), `EVALUADOR_DE_ELEGIBILIDAD`.
- **Base normativa:** `RPA Arts. 20 P1, 45, 49–53, 53 P2, 56 y PU, 158 y 160 PU`.
- **Entidades DBML:** `historial_categoria`, `historial_dedicacion`, `situacion_administrativa`, `permiso_licencia`, `comision_servicio`, `contrato_academico`, `regla_ascenso`, `evaluacion_elegibilidad`.

**Historia de usuario:** Como **Profesor ordinario**, quiero consultar el cálculo exacto de mi antigüedad bruta, equivalente y efectiva en la categoría vigente junto con mi fecha proyectada de elegibilidad, para confirmar cuándo cumplo los años reglamentarios de ascenso sin errores manuales.

**Criterios de aceptación:**

1. **Dado** un profesor ordinario en categoría `Instructor`, `Asistente`, `Agregado` o `Asociado`, **cuando** consulta su estado escalafonario (`escalafon:consultar_propio`), **entonces** `CALCULADOR_DE_ANTIGUEDAD` evalúa el tiempo mínimo exigido a `DE` o `TC` (o su tiempo equivalente exacto en `MT` o `TCV`) según `regla_ascenso`: `2` años a Asistente (`Art. 49`), `4` años a Agregado (`Art. 50`), `4` años a Asociado (`Art. 51`) y `5` años a Titular (`Art. 52`).
2. **Dado** un docente con años previos servidos como profesor contratado, **cuando** el agente calcula la antigüedad para ascenso, **entonces** excluye el `100 %` del tiempo servido en `contrato_academico` (`RPA Art. 20 P1`).
3. **Dado** un docente que permaneció más tiempo del mínimo en una categoría anterior, **cuando** asciende a la categoría siguiente, **entonces** el sistema reinicia el contador en cero y bloquea cualquier transferencia de excedente (`RPA Art. 56`).
4. **Dado** registros en `situacion_administrativa` y `permiso_licencia` durante la categoría vigente, **cuando** se computa la antigüedad efectiva (permitiendo múltiples cortes inmutables en un mismo día mediante `evaluacion_elegibilidad.secuencia_corte`), **entonces** el sistema suma los permisos con `permiso_licencia.finalidad` en (`ESTUDIOS_POSTGRADO`, `MISION_INTERCAMBIO_ACADEMICO`) y las situaciones con `situacion_administrativa.tipo = COMISION_SERVICIO` (`comision_servicio`, hasta `1` año prorrogable por `1` año según `Art. 160 PU`) que cuenten con aprobación del `CONSEJO_UNIVERSITARIO` (`RPA Arts. 56 PU y 158`), y descuenta de forma automática toda separación con `permiso_licencia.finalidad = ACTIVIDAD_NO_ACADEMICA` (`RPA Art. 53 P2`).

#### HU-ASC-02 · Validación de títulos de postgrado, cumplimiento del PIFA y validez del trabajo de ascenso

- **Actor principal:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`).
- **Permisos:** `escalafon:consultar_propio` `[extensión operativa]`.
- **Agentes de apoyo:** `EVALUADOR_DE_ELEGIBILIDAD`, `VERIFICADOR_DE_RECAUDOS`, `AUDITOR_NORMATIVO`.
- **Base normativa:** `RPA Arts. 48 y PU, 49–52, 54 PU, 55 P1–P2 y 98`.
- **Entidades DBML:** `titulo_academico`, `plan_formacion`, `trabajo_merito`, `evaluacion_elegibilidad`.

**Historia de usuario:** Como **Profesor ordinario**, quiero verificar antes de consignar mi solicitud si mi titulación de postgrado, mi PIFA (si soy Instructor) y mi trabajo de ascenso o trabajo de grado alternativo cumplen los requisitos reglamentarios de mi categoría destino, para evitar rechazos prevenibles en Fase 2.

**Criterios de aceptación:**

1. **Dado** un Instructor que aspira a Asistente (`Art. 49`), **cuando** `EVALUADOR_DE_ELEGIBILIDAD` ejecuta el diagnóstico de `evaluacion_elegibilidad.tipo_proceso = ASCENSO`, **entonces** verifica `>= 2` años efectivos, `plan_formacion.estado = CUMPLIDO` (`Art. 98`) y disponibilidad de trabajo de ascenso.
2. **Dado** un Asistente que aspira a Agregado (`Art. 50`) o un Agregado que aspira a Asociado (`Art. 51`), **cuando** se evalúa la titulación en `titulo_academico`, **entonces** el sistema exige título de `DOCTORADO`, `MAESTRIA` o `ESPECIALIZACION` **con trabajo de grado** para Agregado, y estrictamente `DOCTORADO` para Asociado.
3. **Dado** que el aspirante selecciona una obra bajo `TRABAJO_GRADO_ESPECIALIZACION`, `TRABAJO_GRADO_MAESTRIA` o `TESIS_DOCTORAL` como alternativa de mérito (`RPA Art. 55`), **cuando** carga la fecha de defensa y el veredicto aprobatorio, **entonces** `VERIFICADOR_DE_RECAUDOS` valida que: (a) hayan transcurrido `<= 2` años desde su defensa y aprobación (`Art. 48 PU`), (b) la obra corresponda al nivel permitido (`RPA Art. 55` refiere textualmente el ascenso a `Agregado`, con aplicación extensiva trazada para `Asistente` `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: admitido para Asistente con bandera paramétrica configurable]`, mientras solo `TESIS_DOCTORAL` aplica para `Asociado` o `Titular`), y (c) se muestre la reserva de la UNEG para revisar el programa de origen (`Art. 55 P1–P2`).
4. **Dado** un `TRABAJO_ORIGINAL` elaborado por el aspirante, **cuando** registra su fecha de presentación/elaboración, **entonces** el sistema verifica que haya sido presentado durante el período de permanencia en la categoría inmediata inferior (`trabajo_merito.producido_en_categoria_vigente`, `Art. 54 PU`).

#### HU-ASC-03 · Exclusión de funciones administrativas y alerta de permanencia mayor al doble (`> 2×`)

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`) y Consejo Asesor Departamental (`ROLE_CAD`).
- **Permisos:** `antiguedad:solicitar_exclusion_adm` `[extensión operativa]`, `dedicacion:evaluar_cad` `[extensión operativa]`.
- **Agentes de apoyo:** `CALCULADOR_DE_ANTIGUEDAD`, `EVALUADOR_DE_ELEGIBILIDAD`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 53, 53 P1–P2 y 170.1`.
- **Entidades DBML:** `funcion_administrativa_academico`, `evaluacion_elegibilidad`, `falta_disciplinaria`, `sancion_disciplinaria`.

**Historia de usuario:** Como **Profesor ordinario**, quiero solicitar la exclusión del tiempo ejercido en funciones administrativas del cómputo de límite de permanencia y recibir alertas tempranas antes de superar el doble del tiempo reglamentario, para prevenir la configuración de falta grave sin exposición a sanciones automatizadas.

**Criterios de aceptación:**

1. **Dado** un profesor ordinario que ejerció cargos registrados en `funcion_administrativa_academico`, **cuando** solicita excluir ese intervalo del límite de permanencia mediante `antiguedad:solicitar_exclusion_adm` (`RPA Art. 53 P1`), **entonces** el sistema canaliza la solicitud al `ROLE_CAD` (`dedicacion:evaluar_cad` `[extensión operativa]`) y, tras validación humana, descuenta ese lapso del cálculo de exceso `> 2×`.
2. **Dado** un profesor ordinario distinto de `Titular` cuya permanencia neta en la categoría supera el doble del tiempo reglamentario (`> 4` años Instructor, `> 8` años Asistente, `> 8` años Agregado o `> 10` años Asociado), **cuando** `CALCULADOR_DE_ANTIGUEDAD` entrega el cómputo determinista de solo lectura (escribiendo únicamente en `ejecucion_agente`, sin generar alertas conforme a `§7.2`) y **`EVALUADOR_DE_ELEGIBILIDAD`** ejecuta la evaluación, **entonces** únicamente `EVALUADOR_DE_ELEGIBILIDAD` registra la alerta en `falta_disciplinaria` con causal `PERMANENCIA_MAYOR_AL_DOBLE` y estado `DETECTADA` (`RPA Arts. 53 y 170.1`), dejando registrada la instantánea histórica booleana `evaluacion_elegibilidad.excede_doble_del_tiempo = true` (registro de auditoría inmutable con soporte de múltiples cortes diarios vía `secuencia_corte` en `sigma-datamodel.dbml`).
3. **Dado** una alerta `PERMANENCIA_MAYOR_AL_DOBLE` en estado `DETECTADA`, **cuando** se notifica a las instancias humanas competentes, **entonces** SIGMA nunca crea una `sancion_disciplinaria` automática ni bloquea la intervención del Rector (`Art. 177`).
4. **Dado** un Profesor `Titular`, **cuando** se evalúa su permanencia en categoría, **entonces** el sistema lo exime permanentemente de la regla de doble tiempo (`RPA Art. 170.1`, concordado con `Art. 53`).

#### HU-ASC-04 · Solicitud y aprobación de cambio de dedicación del profesor ordinario

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Consejo Asesor Departamental (`ROLE_CAD`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`) y Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`).
- **Permisos:** `dedicacion:solicitar_cambio`, `dedicacion:evaluar_cad`, `dedicacion:evaluar_ca`, `dedicacion:sancionar_cambio`.
- **Agentes de apoyo:** `ORQUESTADOR`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 11–14 y 93.9`.
- **Entidades DBML:** `historial_dedicacion`, `dedicacion`, `decision_instancia`, `solicitud_intervencion_humana`.

**Historia de usuario:** Como **Profesor ordinario**, quiero tramitar mi solicitud de cambio de dedicación (`DE`, `TC`, `MT` o `TCV`) a través de CAD, CA y CU, para actualizar mi régimen de carga horaria y reflejar con exactitud las futuras equivalencias de antigüedad para ascenso.

**Criterios de aceptación:**

1. **Dado** un profesor ordinario activo, **cuando** registra una solicitud mediante `dedicacion:solicitar_cambio` seleccionando una dedicación destino válida (`TCV <= 7` horas semanales según `RPA Art. 14`), **entonces** `ORQUESTADOR` genera escalamientos secuenciales HITL para `ROLE_CAD` (`dedicacion:evaluar_cad`), `ROLE_CONSEJO_ACADEMICO` (`dedicacion:evaluar_ca`) y `ROLE_CONSEJO_UNIVERSITARIO` (`dedicacion:sancionar_cambio`).
2. **Dado** la sanción aprobatoria del CU en `decision_instancia`, **cuando** se asienta la resolución definitiva, **entonces** el sistema cierra la vigencia anterior en `historial_dedicacion`, abre el nuevo tramo con su fecha efectiva y recalcula la proyección de equivalencia de antigüedad en `CALCULADOR_DE_ANTIGUEDAD`.

---

### EP-ASC-02 · Fase 2: solicitud ante Jefatura de Área, consignación y Acuerdo del CAD

Esta épica cubre el arranque formal del expediente de ascenso desde la ventanilla obligatoria de la Jefatura de Área hasta la elevación del Acuerdo departamental y las propuestas de jurado hacia el Consejo Académico.

#### HU-ASC-05 · Apertura de solicitud de ascenso ante Jefatura de Área con recaudos y desempeño

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`) y Jefe de Área de Conocimiento (`ROLE_JEFE_AREA`).
- **Permisos:** `ascenso:iniciar_solicitud`, `ascenso:recibir_jefatura_area`.
- **Agentes de apoyo:** `VERIFICADOR_DE_RECAUDOS`, `ORQUESTADOR`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 45–47`.
- **Entidades DBML:** `tramite`, `solicitud_ascenso`, `requisito_recaudo`, `recaudo_tramite`, `evaluacion_desempeno_academico`, `decision_instancia`.

**Historia de usuario:** Como **Profesor ordinario**, quiero iniciar mi solicitud de ascenso y consignarla ante mi **Jefe de Área de Conocimiento** adjuntando mis recaudos de antigüedad, titulación y evaluaciones anuales de desempeño, para formalizar la apertura del expediente y activar su envío al Consejo Asesor Departamental.

**Criterios de aceptación:**

1. **Dado** un profesor ordinario con elegibilidad verificada en Fase 1, **cuando** crea una solicitud (`ascenso:iniciar_solicitud`) en estado `BORRADOR`, **entonces** el sistema permite guardar el borrador con `solicitud_ascenso.fecha_consignacion` nula (`ck_solicitud_ascenso_consignacion`) mientras exige adjuntar los recaudos parametrizados en `requisito_recaudo` y vincular las evaluaciones anuales de desempeño cofirmadas de toda la permanencia en la categoría ostentada (`RPA Art. 47`), consultadas por persona y vigencia desde `evaluacion_desempeno_academico` o adjuntadas como soportes en `recaudo_tramite` (respetando 3FN sin FK directa en `solicitud_ascenso`).
2. **Dado** un borrador con todos los recaudos cargados, **cuando** el docente lo consigna, **entonces** el sistema exige `fecha_consignacion` no nula (`ck_solicitud_ascenso_consignacion`), `VERIFICADOR_DE_RECAUDOS` audita completitud e integridad documental (formato PDF, huella `SHA-256` y versionado inmutable `numero_version`/`id_recaudo_anterior`/`es_vigente` ante subsanaciones en `recaudo_tramite`), cambia el estado a `CONSIGNADA` y notifica a la bandeja del `ROLE_JEFE_AREA` de su área de adscripción.
3. **Dado** una solicitud `CONSIGNADA` en su área, **cuando** `ROLE_JEFE_AREA` verifica la consignación y ejecuta `ascenso:recibir_jefatura_area`, **entonces** el sistema registra la decisión `RECEPCION_JEFATURA_AREA`, genera el comprobante de recepción y transiciona el expediente a `EN_CONSEJO_DEPARTAMENTAL`.
4. **Dado** un `ROLE_JEFE_AREA` de otra área de conocimiento, **cuando** consulta su bandeja, **entonces** no visualiza ni puede operar sobre solicitudes ajenas a su área.
5. **Dado** una solicitud de ascenso ordinario en cualquier etapa previa al veredicto firme (`BORRADOR`, `CONSIGNADA`, `EN_CONSEJO_DEPARTAMENTAL`, `EN_CONSEJO_ACADEMICO`, `JURADO_DESIGNADO`, `EN_REVISION_JURADO`, `DEVUELTA_PARA_MEJORAS`, `DEFENSA_CONVOCADA` o `ESPERANDO_NUEVO_TRABAJO`) y un vacío normativo total sobre desistimiento en `RPA 2022` (0 menciones en 59 páginas), **cuando** el aspirante solicita desistir del trámite `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: admitido antes del veredicto o defensa tras confirmación HITL/CU sin efectos sancionatorios]`, **entonces** el sistema registra la transición a `estado_solicitud_ascenso.DESISTIDA` únicamente tras confirmación humana en compuerta `ESCALADA_A_HUMANO` y conserva el expediente para pronunciamiento del Consejo Universitario por aplicación de `RPA 2022 Art. 201` (pág. 59), sin aplicar efectos sancionatorios ni reiniciar cómputos automáticos.

#### HU-ASC-06 · Consignación del trabajo de ascenso ante Jefatura de Departamento e inicio del lapso de 30 días hábiles

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`) y Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`).
- **Permisos:** `ascenso:consignar_trabajo`, `ascenso:recibir_trabajo`.
- **Agentes de apoyo:** `VERIFICADOR_DE_RECAUDOS`, `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 48, 54, 55 y 58`.
- **Entidades DBML:** `trabajo_merito`, `recaudo_tramite`, `plazo_tramite`, `dia_no_habil`, `solicitud_ascenso`.

**Historia de usuario:** Como **Profesor ordinario**, quiero consignar mi trabajo de ascenso en formato PDF ante mi **Jefe de Departamento**, para asegurar la cadena de custodia documental e iniciar formalmente el cómputo de los `30` días hábiles que tiene el Consejo Académico para designar al jurado.

**Criterios de aceptación:**

1. **Dado** una solicitud de ascenso activa, **cuando** `ROLE_PROFESOR_ORDINARIO` sube el archivo del trabajo mediante `ascenso:consignar_trabajo` indicando `trabajo_merito.modalidad` (`modalidad_trabajo_merito`), **entonces** el sistema verifica cabecera `magic bytes` `%PDF-` y tamaño `<= 25 MB`, calcula su hash criptográfico `SHA-256`, sanitiza la extracción de texto contra inyección de instrucciones aplicando reglas verificables (eliminación de caracteres de control no imprimibles, aislamiento del texto extraído como bloque de datos no confiables delimitado sin privilegios de sistema y validación en pruebas automatizadas contra vectores de inyección directa e indirecta antes de alimentar a los agentes) y crea el registro en `trabajo_merito` en estado `CONSIGNADO`.
2. **Dado** un trabajo de ascenso en estado `CONSIGNADO`, **cuando** `ROLE_JEFE_DEPARTAMENTO` registra la recepción formal (`ascenso:recibir_trabajo`), **entonces** `GESTOR_DE_PLAZOS` crea una instancia `EN_CURSO` en `plazo_tramite` por `30 DIAS_HABILES` (`RPA Art. 58`) tomando el calendario `dia_no_habil` de la sede correspondiente.
3. **Dado** un archivo que supera los límites permitidos, carece de formato PDF válido o corresponde a una tesis con más de `2` años desde su aprobación (`RPA Art. 48 PU`), **cuando** `VERIFICADOR_DE_RECAUDOS` lo analiza, **entonces** registra la observación técnica en `recaudo_tramite` y la eleva para verificación humana del departamento sin destruir el archivo cargado.

#### HU-ASC-07 · Emisión del Acuerdo de ascenso del CAD y propuesta de jurados con síntesis curricular

- **Actor principal:** Consejo Asesor Departamental (`ROLE_CAD`).
- **Permisos:** `ascenso:emitir_acuerdo`, `jurado:proponer_candidatos`.
- **Agentes de apoyo:** `ORQUESTADOR`, `GESTOR_DE_JURADO`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 46, 48 y 58 PU`.
- **Entidades DBML:** `decision_instancia`, `acto_administrativo`, `postulacion_jurado`, `solicitud_intervencion_humana`.

**Historia de usuario:** Como **Consejo Asesor Departamental**, quiero validar los recaudos de la solicitud recibida, aprobar el Acuerdo de ascenso y proponer candidatos ordinarios a jurado acompañados de su síntesis curricular, para elevar el expediente completo al Consejo Académico dentro del plazo reglamentario.

**Criterios de aceptación:**

1. **Dado** una solicitud en estado `EN_CONSEJO_DEPARTAMENTAL` y su compuerta HITL `PENDIENTE`, **cuando** `ROLE_CAD` aprueba el expediente mediante `ascenso:emitir_acuerdo`, **entonces** el sistema registra un `acto_administrativo` de tipo `ACUERDO` y una `decision_instancia` de tipo `AVAL_CONSEJO_DEPARTAMENTAL` con resultado `APROBADO`.
2. **Dado** la propuesta de candidatos a jurado del CAD (`jurado:proponer_candidatos`), **cuando** se cargan los postulados bajo `postulacion_jurado.origen = PROPUESTA_CONSEJO_DEPARTAMENTAL`, **entonces** el sistema exige adjuntar la síntesis curricular obligatoria que acredite experticia temática (`RPA Art. 58 PU`) y valida que sean profesores ordinarios de la UNEG u otra universidad oficial de categoría igual o superior a la aspirada (`RPA Art. 57`).
3. **Dado** el Acuerdo aprobado y los candidatos cargados con sus síntesis curriculares, **cuando** `ROLE_CAD` eleva el expediente, **entonces** la solicitud pasa a `EN_CONSEJO_ACADEMICO` y `NOTIFICADOR` avisa al aspirante (si aún no cargó su terna) y al Consejo Académico.
4. **Dado** que `ROLE_CAD` decide devolver o negar la solicitud con motivación escrita, **cuando** registra resultado `DEVUELTO` (transicionando la solicitud a `BORRADOR` para subsanación) o `NEGADO` (transicionando a `NEGADA`), **entonces** el sistema notifica los motivos exactos al docente y detiene la elevación al CA.

---

### EP-ASC-03 · Fase 3: designación del jurado de ascenso (sin Tutor) e impedimentos

Esta épica materializa la composición privativa del jurado de ascenso (`2 CA + 1 terna del aspirante`, sin Profesor-Tutor), el plazo perentorio de `30` días hábiles y las reglas de incompatibilidad y sustitución con aviso de `15` días continuos.

#### HU-ASC-08 · Postulación de la terna del aspirante para un jurado principal y un suplente

- **Actor principal:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`).
- **Permisos:** `ascenso:proponer_terna`.
- **Agentes de apoyo:** `GESTOR_DE_JURADO`.
- **Base normativa:** `RPA Arts. 57, 58 y PU` `[2004: Art. 57]`.
- **Entidades DBML:** `postulacion_jurado`, `impedimento_persona`.

**Historia de usuario:** Como **Profesor ordinario**, quiero postular una terna de tres candidatos ordinarios de categoría igual o superior a la que aspiro, para que el Consejo Académico elija de ella un jurado principal y un suplente conforme a mi derecho reglamentario en el proceso de ascenso.

**Criterios de aceptación:**

1. **Dado** una solicitud de ascenso en Fase 2 o Fase 3 previa a la designación del jurado, **cuando** `ROLE_PROFESOR_ORDINARIO` registra `3` candidatos mediante `ascenso:proponer_terna`, **entonces** el sistema guarda los registros en `postulacion_jurado` con `postulacion_jurado.origen = TERNA_ASPIRANTE`, exige su `postulacion_jurado.sintesis_curricular` obligatoria que evidencie experticia en el área (`RPA Art. 58 PU`) y verifica que todos sean ordinarios (UNEG u otra universidad oficial) de categoría `>=` a la aspirada.
2. **Dado** que alguno de los `3` candidatos de la terna presenta un impedimento activo en `impedimento_persona` (`CONYUGE_O_CONCUBINO`, `CONSANGUINIDAD` hasta 4.º grado, `AFINIDAD` hasta 2.º grado o `ENEMISTAD_MANIFIESTA`), **cuando** `GESTOR_DE_JURADO` ejecuta la prevalidación, **entonces** bloquea la inclusión del candidato inhabilitado y solicita su reemplazo inmediato antes de enviar la terna al CA.
3. **Dado** una terna incompleta (menos o más de `3` candidatos distintos) o que incluye al propio aspirante, **cuando** el docente intenta enviarla, **entonces** el sistema rechaza el envío con validación determinista.

#### HU-ASC-09 · Designación del jurado de ascenso (`2 + 1`, sin Tutor) y del Presidente en `<= 30` días hábiles

- **Actor principal:** Consejo Académico (`ROLE_CONSEJO_ACADEMICO`).
- **Permisos:** `jurado:designar`.
- **Agentes de apoyo:** `GESTOR_DE_JURADO`, `GESTOR_DE_PLAZOS`, `ORQUESTADOR`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 48, 57, 58, 59 y 61` `[2004: Art. 57]`.
- **Entidades DBML:** `jurado`, `miembro_jurado`, `solicitud_ascenso`, `decision_instancia`, `plazo_tramite`, `solicitud_intervencion_humana`.

**Historia de usuario:** Como **Consejo Académico**, quiero designar en un máximo de `30` días hábiles a los tres jurados principales, sus suplentes y al Presidente del Jurado —eligiendo dos a propuesta del CAD y uno de la terna del aspirante sin incorporar Profesor-Tutor—, para conformar un tribunal legalmente válido en ascenso.

**Criterios de aceptación:**

1. **Dado** una solicitud en `EN_CONSEJO_ACADEMICO` con propuestas del CAD y terna del aspirante, **cuando** `ROLE_CONSEJO_ACADEMICO` conforma el tribunal en `jurado` con `regimen = ASCENSO_RPA`, **entonces** el sistema exige exactamente: `2` principales y `2` suplentes (parametrizando *"los suplentes"* del `RPA Art. 58` `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: 2 suplentes del CAD + 1 de terna]`) con `origen_designacion = CA_DESDE_PROPUESTA_CAD` más `1` principal y `1` suplente con `origen_designacion = CA_DESDE_TERNA_ASPIRANTE`, además de marcar exactamente a `1` principal como Presidente (`RPA Art. 61`), creando cada registro en `miembro_jurado` con `estado = DESIGNADO` (`estado_miembro_jurado.DESIGNADO`).
2. **Dado** cualquier intento de registrar un integrante con `postulacion_jurado.origen = TUTOR_MIEMBRO_NATO` o `miembro_jurado.origen_designacion = TUTOR_NATO_OPOSICION` dentro de un jurado `ASCENSO_RPA`, **cuando** se valida la transacción, **entonces** `GESTOR_DE_JURADO` y el trigger de base de datos bloquean la operación por violación de régimen normativo.
3. **Dado** la firma colegiada de la designación (`DESIGNACION_JURADO`), **cuando** el sistema cierra la compuerta HITL, **entonces** marca como `CUMPLIDO` el plazo de `30 DIAS_HABILES` en `plazo_tramite`, cambia `solicitud_ascenso.estado` a `JURADO_DESIGNADO`, establece la aceptación obligatoria para miembros del personal académico de la UNEG salvo impedimento justificado (`RPA Art. 59`, actualizando `miembro_jurado.estado` de `DESIGNADO` a `ACEPTADO` al confirmarse), asigna permisos temporales de lectura del expediente a `ROLE_JURADO` y `ROLE_PRESIDENTE_JURADO` y dispara `DESIGNACION_COMO_JURADO` mediante `NOTIFICADOR`.
4. **Dado** que restan pocos días hábiles para vencer el plazo de `30` días desde la consignación ante Jefatura de Departamento (`RPA Art. 58`), **cuando** `GESTOR_DE_PLAZOS` evalúa el contador, **entonces** emite avisos `PLAZO_POR_VENCER` al CA y, de forma preventiva hacia el VRA (`[extensión operativa]`).

#### HU-ASC-10 · Inhibición, recusación y sustitución por imposibilidad (`>= 15 d.c.`) con reasignación de Presidencia

- **Actores:** Jurado evaluador (`ROLE_JURADO`), Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`) y Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`).
- **Permisos:** `jurado:declarar_impedimento`, `ascenso:recusar_jurado` `[extensión operativa]`, `jurado:notificar_imposibilidad`, `ascenso:reasignar_presidencia`.
- **Agentes de apoyo:** `GESTOR_DE_JURADO`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 59, 60 y 62`.
- **Entidades DBML:** `miembro_jurado`, `impedimento_persona` (enums `causa_inasistencia_jurado`, `destinatario_notificacion_imposibilidad`).

**Historia de usuario:** Como **miembro del jurado, aspirante o Vicerrector Académico**, quiero gestionar inhibiciones, recusaciones por incompatibilidad del `Art. 60` y avisos de imposibilidad con al menos `15` días continuos de anticipación —incluyendo la reasignación de la Presidencia—, para garantizar imparcialidad y continuidad sin paralizar la defensa.

**Criterios de aceptación:**

1. **Dado** un jurado designado en `ASCENSO_RPA` (cuya aceptación es obligatoria para el personal académico de la UNEG salvo impedimento justificado conforme al `RPA Art. 59`), **cuando** el integrante declara inhibición (`jurado:declarar_impedimento`) o el aspirante interpone recusación (`ascenso:recusar_jurado`), **entonces** el sistema admite únicamente las causales del `RPA Art. 60` (`CONYUGE_O_CONCUBINO`, `CONSANGUINIDAD` hasta 4.º grado, `AFINIDAD` hasta 2.º grado y `ENEMISTAD_MANIFIESTA`), excluyendo explícitamente `AMISTAD_MANIFIESTA` que rige solo en oposición.
2. **Dado** una incompatibilidad comprobada, **cuando** se marca `miembro_jurado.estado = INHABILITADO`, **entonces** el sistema convoca al suplente correspondiente manteniendo intacta la proporción `2 CA + 1 terna`.
3. **Dado** un miembro principal distinto del Presidente que reporta `IMPOSIBILIDAD_JUSTIFICADA_ASCENSO` mediante `jurado:notificar_imposibilidad`, **cuando** faltan `>= 15` días continuos para la defensa (`RPA Art. 62`), **entonces** el aviso se dirige a `PRESIDENTE_JURADO`, el principal pasa a `SUSTITUIDO` y se activa su suplente.
4. **Dado** el `ROLE_PRESIDENTE_JURADO` que reporta `IMPOSIBILIDAD_JUSTIFICADA_ASCENSO` con `>= 15` días continuos antes de la defensa (`RPA Art. 62`, armonizado a días continuos frente a los `"quince (15) días"` sin calificativo de la segunda oración `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: 15 días continuos]`), **cuando** el aviso llega a `VICERRECTORADO_ACADEMICO`, **entonces** `ROLE_VICERRECTOR_ACADEMICO` ejecuta `ascenso:reasignar_presidencia` asentando `miembro_jurado.id_acto_reasignacion_presidencia` (emitido por el Vicerrector Académico conforme al `RPA Art. 62`), seleccionando obligatoriamente al nuevo Presidente entre los otros `2` miembros principales y activando al suplente para completar el quórum de `3`.

---

### EP-ASC-04 · Fase 4: revisión previa, devolución para mejoras, plazos y defensa pública

Esta épica controla el intervalo comprendido entre la entrega del trabajo al jurado y la conclusión del acto oral de defensa, incluyendo la válvula de devolución para mejoras (`30` días continuos) y la vigilancia del Vicerrectorado Académico.

#### HU-ASC-11 · Entrega digital del trabajo, fijación de cronograma y anuncio público de defensa

- **Actores:** Presidente del jurado (`ROLE_PRESIDENTE_JURADO`) y Jurado evaluador (`ROLE_JURADO`).
- **Permisos:** `jurado:acceder_trabajo`, `ascenso:fijar_defensa`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RPA Art. 61`.
- **Entidades DBML:** `trabajo_merito`, `jurado`, `defensa`, `solicitud_ascenso`, `plazo_tramite`, `notificacion`.

**Historia de usuario:** Como **Presidente del jurado**, quiero entregar el trabajo digitalizado a los miembros del tribunal, fijar el cronograma de evaluación y publicar la convocatoria de defensa con al menos una semana de anticipación dentro de los dos meses siguientes, para cumplir estrictamente los tiempos del `Art. 61 del RPA`.

**Criterios de aceptación:**

1. **Dado** un jurado `ASCENSO_RPA` aceptado y constituido, **cuando** `ROLE_PRESIDENTE_JURADO` y `ROLE_JURADO` descargan el PDF mediante `jurado:acceder_trabajo`, **entonces** el sistema valida que el usuario esté asignado exclusivamente a ese expediente, muestra la huella `SHA-256` del documento, actualiza `trabajo_merito.estado` a `EN_REVISION` (`estado_trabajo_merito.EN_REVISION`) y cambia el estado del trámite a `EN_REVISION_JURADO`.
2. **Dado** la entrega formal del trabajo al jurado, **cuando** `ROLE_PRESIDENTE_JURADO` fija el cronograma (`jurado.fecha_fijacion_cronograma`) y la fecha del acto mediante `ascenso:fijar_defensa`, **entonces** `GESTOR_DE_PLAZOS` verifica que la defensa quede programada dentro de los `2` `MESES` posteriores a la entrega y exige que la publicación del anuncio a la comunidad universitaria ocurra al menos `1` semana (`unidad_plazo = SEMANAS`, validado determinísticamente en `defensa` por `ck_defensa_post_anuncio_7d` en zona horaria `America/Caracas`, `RPA Art. 61`).
3. **Dado** la fecha confirmada y el anuncio emitido, **cuando** el sistema crea el registro en `defensa` con estado `CONVOCADA`, **entonces** transiciona `solicitud_ascenso.estado` a `DEFENSA_CONVOCADA` y despacha notificaciones `CONVOCATORIA_A_DEFENSA` a los tres jurados, al aspirante y al departamento.

#### HU-ASC-12 · Devolución del trabajo para mejoras (`30 d.c.`), carga de correcciones y reconvocatoria (`1 mes`)

- **Actores:** Jurado evaluador (`ROLE_JURADO`), Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`) y Presidente del jurado (`ROLE_PRESIDENTE_JURADO`).
- **Permisos:** `ascenso:devolver_mejoras`, `ascenso:cargar_mejoras`, `ascenso:reconvocar_defensa`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RPA Art. 63`.
- **Entidades DBML:** `devolucion_mejora`, `trabajo_merito`, `defensa`, `solicitud_ascenso`, `plazo_tramite`.

**Historia de usuario:** Como **miembro del jurado**, quiero devolver el trabajo antes de la defensa con observaciones escritas para que el aspirante incorpore mejoras en `30` días continuos y el Presidente reconvoque el acto dentro del mes siguiente, para brindar la oportunidad de recuperación prevista en el `Art. 63 del RPA`.

**Criterios de aceptación:**

1. **Dado** un trabajo en estado `EN_REVISION_JURADO` previo a la defensa pública, **cuando** uno o más jurados registran observaciones escritas mediante `ascenso:devolver_mejoras`, **entonces** el sistema crea un registro en `devolucion_mejora`, pasa `solicitud_ascenso.estado` a `DEVUELTA_PARA_MEJORAS` y `trabajo_merito.estado` a `DEVUELTO_PARA_MEJORAS`, y `GESTOR_DE_PLAZOS` activa un contador de `30 DIAS_CONTINUOS` desde la entrega de las observaciones.
2. **Dado** el plazo de `30` días continuos vigente, **cuando** `ROLE_PROFESOR_ORDINARIO` carga la versión corregida (`ascenso:cargar_mejoras`), **entonces** el sistema conserva la versión anterior en cadena de custodia con su hash `SHA-256`, marca `trabajo_merito.estado = CORREGIDO`, cumple el plazo de `30 d.c.` y notifica al Presidente del Jurado.
3. **Dado** la versión corregida recibida, **cuando** `ROLE_PRESIDENTE_JURADO` ejecuta `ascenso:reconvocar_defensa`, **entonces** el sistema exige emitir una nueva convocatoria pública para el acto de defensa dentro del mes siguiente (`unidad_plazo = MESES`, valor `1`) a la fecha de la primera convocatoria (`RPA Art. 63`) y transiciona el trámite a `DEFENSA_CONVOCADA`.
4. **Dado** una solicitud en `DEVUELTA_PARA_MEJORAS` cuyo plazo de `30 DIAS_CONTINUOS` vence sin que el aspirante cargue la versión corregida (`plazo_tramite.estado = VENCIDO`), **cuando** `GESTOR_DE_PLAZOS` notifica el vencimiento y `ORQUESTADOR` escala a revisión humana `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: cierre excepcional a NEGADA por vencimiento tras confirmación HITL/CU o DESISTIDA si el aspirante desiste, bajo RPA Art. 201]`, **entonces** el sistema permite cerrar el expediente en `NEGADA` (o `DESISTIDA`) sin dejar el trámite atrapado indefinidamente.

#### HU-ASC-13 · Vigilancia y reporte de demoras en plazos del jurado al Vicerrectorado Académico

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`) y Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`).
- **Permisos:** `ascenso:reportar_demora_vra` `[extensión operativa]`, `ascenso:vigilar_plazos`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RPA Art. 64` (control legal sobre `Arts. 61–63`; monitoreo preventivo de `Art. 58` como `[extensión operativa]`).
- **Entidades DBML:** `plazo_tramite`, `evento_tramite`, `notificacion` (enum `estado_plazo`).

**Historia de usuario:** Como **Vicerrector Académico**, quiero monitorear en tiempo real los plazos de designación, entrega, devolución de mejoras y defensa —y recibir reportes formales del aspirante ante cualquier vencimiento—, para exigir el cumplimiento oportuno de los términos reglamentarios de ascenso.

**Criterios de aceptación:**

1. **Dado** un plazo bajo garantía expresa del `RPA Art. 64` (`2` meses de defensa `Art. 61`, `15 d.c.` de aviso de imposibilidad `Art. 62`, `30 d.c.` de mejoras o `1` mes de reconvocatoria `Art. 63`) —o el plazo de `30 d.h.` de designación del jurado (`Art. 58`) bajo monitoreo preventivo `[extensión operativa]`— próximo a vencer o en estado `VENCIDO`, **cuando** `GESTOR_DE_PLAZOS` detecta el umbral configurado, **entonces** dispara automáticamente avisos `PLAZO_POR_VENCER` o `PLAZO_VENCIDO` hacia el tablero de `ROLE_VICERRECTOR_ACADEMICO` (`ascenso:vigilar_plazos`), respetando toda suspensión formal (`plazo_tramite.estado = SUSPENDIDO` con `fecha_suspension`, `dias_suspendidos_acumulados`, `motivo_suspension_prorroga`, `id_acto_prorroga` e `id_ejecucion_agente`).
2. **Dado** un vencimiento comprobado de los plazos de los `Arts. 61–63`, **cuando** `ROLE_PROFESOR_ORDINARIO` emite una alerta formal mediante `ascenso:reportar_demora_vra`, **entonces** el sistema registra el incidente en `evento_tramite` y abre un aviso prioritario en la bandeja del VRA para gestión institucional.

#### HU-ASC-14 · Sustanciación de la defensa pública del trabajo de ascenso (`<= 45 min`)

- **Actores:** Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Jurado evaluador (`ROLE_JURADO`) y Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`).
- **Permisos:** `ascenso:defender_trabajo`, `jurado:evaluar_defensa`.
- **Base normativa:** `RPA Art. 65`.
- **Entidades DBML:** `defensa`, `trabajo_merito` (enum `estado_defensa`).

**Historia de usuario:** Como **Presidente, miembro del jurado y Profesor ordinario**, quiero instalar y sustanciar el acto público de defensa con exposición oral resumida de hasta `45` minutos, ronda de preguntas y manejo de diferimientos o suspensiones justificadas, para dejar constancia válida antes de la deliberación.

**Criterios de aceptación:**

1. **Dado** un registro en `defensa` en estado `CONVOCADA`, **cuando** se instala el acto público, **entonces** el sistema verifica la presencia de los `3` miembros principales (o suplentes habilitados) y no permite cerrar la defensa sin quórum completo (`RPA Art. 66`); ante ausencia justificada o fuerza mayor antes de iniciar o durante el acto, el Presidente puede marcar `defensa.estado` como `DIFERIDA` (reprogramando fecha) o `SUSPENDIDA` (dejando constancia motivada en el expediente).
2. **Dado** el desarrollo del acto público, **cuando** `ROLE_PROFESOR_ORDINARIO` ejecuta su presentación escrita y exposición oral resumida (`ascenso:defender_trabajo`, `<= 45` minutos) y `ROLE_PRESIDENTE_JURADO` junto con `ROLE_JURADO` ejecutan `jurado:evaluar_defensa`, **entonces** registran la duración de la exposición oral verificando el límite máximo de `45` minutos y documentan la ejecución de preguntas del jurado y del público presente (`RPA Art. 65`).
3. **Dado** el cierre del acto de defensa, **cuando** el Presidente confirma la finalización, **entonces** `defensa.estado` cambia a `REALIZADA`, `trabajo_merito.estado` pasa a `DEFENDIDO` y se habilita inmediatamente la pantalla de deliberación en un solo acto de Fase 5.

---

### EP-ASC-05 · Fase 5: veredicto, voto salvado, impugnación y ruta de rechazo

Esta épica define la deliberación en pleno, la emisión del acta por triplicado cuyo original recibe el Vicerrectorado Académico, el voto salvado ante el Consejo Académico y la ruta completa de rechazo, impugnación formal, nuevo trabajo en `6` meses y detección de falta grave ante un segundo rechazo.

#### HU-ASC-15 · Deliberación en pleno, acta aprobatoria por triplicado (`<= 3 d.h.`) y voto salvado (`<= 3 d.h.`)

- **Actores:** Jurado evaluador (`ROLE_JURADO`), Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`) y Consejo Académico (`ROLE_CONSEJO_ACADEMICO`).
- **Permisos:** `jurado:emitir_veredicto`, `ascenso:remitir_actas`, `ascenso:recibir_acta_elevar_cu`, `ascenso:consultar_veredicto`, `jurado:salvar_voto`, `veredicto:recibir_rechazo_voto`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RPA Art. 66 y PU`.
- **Entidades DBML:** `veredicto`, `voto_jurado`, `distribucion_acta_veredicto`, `solicitud_ascenso`, `plazo_tramite`.

**Historia de usuario:** Como **jurado evaluador en pleno**, quiero deliberar y votar por mayoría en un solo acto tras la defensa, emitir el acta por triplicado en máximo `3` días hábiles con original al VRA y permitir consignar un voto salvado razonado ante el CA en `3` días hábiles, para formalizar jurídicamente el resultado del ascenso.

**Criterios de aceptación:**

1. **Dado** una defensa en estado `REALIZADA`, **cuando** los `3` miembros principales registran su voto individual (`APROBAR` o `RECHAZAR`) en `voto_jurado` mediante `jurado:emitir_veredicto`, **entonces** el sistema determina el `veredicto.resultado` por mayoría (`APROBADO` o `RECHAZADO`) en un solo acto con asistencia plena (`RPA Art. 66`).
2. **Dado** un veredicto `APROBADO`, **cuando** `ROLE_PRESIDENTE_JURADO` emite y distribuye el acta (`ascenso:remitir_actas`) dentro de los `3 DIAS_HABILES` posteriores a la defensa, **entonces** el sistema genera exactamente `3` asientos en `distribucion_acta_veredicto` (garantizando un único `es_original = true` por veredicto mediante índice único parcial en PostgreSQL 15+): **original** para `VICERRECTORADO_ACADEMICO`, copia para `ASPIRANTE` (`ascenso:consultar_veredicto`) y copia para `PRESIDENTE_JURADO`, y cambia `solicitud_ascenso.estado` a `APROBADA_POR_JURADO` activando el plazo de `15` días continuos para depósitos (`Art. 70`).
3. **Dado** una votación `2–1` en la que un miembro disiente de la mayoría, **cuando** el jurado disidente registra inicialmente `voto_salvado = true` en el acta y consigna su disenso razonado por escrito (`jurado:salvar_voto`) dentro de los `3 DIAS_HABILES` posteriores a la defensa (`RPA Art. 66 PU`; `voto_jurado`, `ck_voto_salvado_motivado`), **entonces** el sistema dirige el voto salvado razonado exclusivamente a `ROLE_CONSEJO_ACADEMICO` (`veredicto:recibir_rechazo_voto`) sin paralizar la ruta aprobatoria si el fallo fue favorable.

#### HU-ASC-16 · Acta razonada de rechazo (`<= 15 d.c.`) e impugnación por vicios de procedimiento/forma (`<= 3 d.h.`)

- **Actores:** Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`) y Consejo Académico (`ROLE_CONSEJO_ACADEMICO`).
- **Permisos:** `ascenso:remitir_actas`, `veredicto:recibir_rechazo_voto`, `ascenso:apelar_forma`, `veredicto:resolver_impugnacion`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RPA Art. 67 y PU`.
- **Entidades DBML:** `veredicto`, `impugnacion_veredicto`, `decision_instancia`, `plazo_tramite`.

**Historia de usuario:** Como **Profesor ordinario** cuyo trabajo fue rechazado en ascenso, quiero recibir el veredicto razonado consignado ante el CA en máximo `15` días continuos y poder impugnar exclusivamente vicios de procedimiento o forma dentro de `3` días hábiles, para resguardar el debido proceso sin vulnerar la inapelabilidad del juicio académico.

**Criterios de aceptación:**

1. **Dado** un veredicto `RECHAZADO` en ascenso (`ASCENSO_RPA`), **cuando** se cierra la votación, **entonces** la interfaz muestra el resultado como «Rechazado», pasa el trámite a `RECHAZADA_POR_JURADO` y `GESTOR_DE_PLAZOS` abre un plazo de `15 DIAS_CONTINUOS` para que `ROLE_PRESIDENTE_JURADO` consigne el acta razonada ante `ROLE_CONSEJO_ACADEMICO` (`RPA Art. 67`).
2. **Dado** la notificación del veredicto de rechazo, **cuando** `ROLE_PROFESOR_ORDINARIO` interpone recurso escrito mediante `ascenso:apelar_forma` dentro de los `3 DIAS_HABILES` siguientes, **entonces** el sistema exige especificar vicios de procedimiento o forma (`RPA Art. 67 PU`), advierte que el juicio académico de fondo es inapelable, crea `impugnacion_veredicto` con `criterio_normativo_aplicado = RPA_ART_67` y cambia el estado a `EN_IMPUGNACION_VEREDICTO`.
3. **Dado** una impugnación en `EN_IMPUGNACION_VEREDICTO`, **cuando** `ROLE_CONSEJO_ACADEMICO` resuelve (`veredicto:resolver_impugnacion`) como `CON_LUGAR`, **entonces** declara la nulidad del acto viciado y repone el trámite al punto procedimental válido; si resuelve `SIN_LUGAR` (o vencen los `3 d.h.` sin recurso), el rechazo adquiere firmeza.

#### HU-ASC-17 · Nuevo trabajo tras primer rechazo (`<= 6 meses`), ratificación/cambio de jurado y falta grave por segundo rechazo

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`) y Consejo Académico (`ROLE_CONSEJO_ACADEMICO`).
- **Permisos:** `ascenso:consignar_nuevo_trabajo`, `ascenso:recibir_trabajo`, `jurado:ratificar_o_reemplazar`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `GESTOR_DE_JURADO`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 68, 68 PU, 69 y 170.9`.
- **Entidades DBML:** `solicitud_ascenso`, `trabajo_merito`, `jurado`, `plazo_tramite`, `falta_disciplinaria`.

**Historia de usuario:** Como **Profesor ordinario** con un primer rechazo firme, quiero consignar un nuevo trabajo de ascenso ante mi Departamento dentro de los `6` meses siguientes para que el Consejo Académico ratifique al jurado anterior o designe uno nuevo —y que el sistema alerte falta grave solo si ocurre un segundo rechazo—, para ejercer mi derecho reglamentario de segundo intento.

**Criterios de aceptación:**

1. **Dado** que el trámite alcanza su **primer** rechazo firme, **cuando** se asienta la firmeza, **entonces** `solicitud_ascenso.estado` pasa a `ESPERANDO_NUEVO_TRABAJO` y `GESTOR_DE_PLAZOS` inicia un lapso perentorio de `6 MESES` (`RPA Art. 68`).
2. **Dado** el plazo de `6` meses vigente, **cuando** `ROLE_PROFESOR_ORDINARIO` carga un nuevo documento mediante `ascenso:consignar_nuevo_trabajo` y `ROLE_JEFE_DEPARTAMENTO` acusa recibo (`ascenso:recibir_trabajo`), **entonces** el sistema registra un nuevo `trabajo_merito`, reabre una compuerta HITL en `EN_CONSEJO_ACADEMICO` y permite a `ROLE_CONSEJO_ACADEMICO` ejecutar `jurado:ratificar_o_reemplazar` (`RATIFICACION_JURADO` o nueva `DESIGNACION_JURADO`, `RPA Art. 68 PU`), regresando el flujo a Fase 3.
3. **Dado** que el segundo trabajo de ascenso resulta nuevamente rechazado con firmeza (`2.º` rechazo consecutivo), **cuando** se consolida el fallo, **entonces** el sistema marca la solicitud como `NEGADA`, impide un tercer intento y `AUDITOR_NORMATIVO` crea una alerta `DETECTADA` en `falta_disciplinaria` con causal `RECHAZO_TRABAJO_ASCENSO` (prevaleciendo el criterio garantista de dos (2) rechazos de `RPA 2022 Art. 69` pág. 21 sobre la redacción literal de `Art. 170.9` pág. 52 que omite `"en dos (2) oportunidades"` `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: aplica criterio garantista de 2 rechazos]`) sin emitir sanción automática.
4. **Dado** una solicitud en `ESPERANDO_NUEVO_TRABAJO` cuyo plazo de `6 MESES` (`RPA Art. 68`) vence sin consignación de nuevo trabajo ante el Departamento (`plazo_tramite.estado = VENCIDO`), **cuando** `GESTOR_DE_PLAZOS` registra el vencimiento y `ORQUESTADOR` escala a confirmación humana (`RPA Art. 201`), **entonces** la solicitud transiciona a `NEGADA` (sin generar alerta de segundo rechazo) cerrando el trámite sin dejarlo bloqueado.

---

### EP-ASC-06 · Fase 6: depósitos paralelos, elevación del VRA y sanción retroactiva del CU

Esta épica cierra el flujo de ascenso respetando dos reglas taxativas del `RPA 2022`: la verificación de los depósitos paralelos obligatorios (`Art. 70`) y la elevación directa del Vicerrector Académico al Consejo Universitario **sin voto intermedio del Consejo Académico** (`Art. 71`), con vigencia retroactiva a la fecha del acta del jurado.

#### HU-ASC-18 · Depósito paralelo (`<= 15 d.c.`) en UPP y Departamento, verificación y notificación al VRA

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Unidad de Publicaciones Periódicas (`ROLE_UNIDAD_PUBLICACIONES`) y Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`).
- **Permisos:** `ascenso:registrar_depositos`, `ascenso:recibir_deposito_upp`, `ascenso:verificar_depositos`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RPA Art. 70 y PU`.
- **Entidades DBML:** `deposito_trabajo_merito`, `plazo_tramite`, `solicitud_ascenso`.

**Historia de usuario:** Como **Profesor ordinario**, quiero consignar dentro de `15` días continuos un ejemplar impreso encuadernado y una copia digital tanto en la **Unidad de Publicaciones Periódicas** como en mi **Departamento**, para que el **Jefe de Departamento** verifique ambos depósitos y notifique al Vicerrector Académico.

**Criterios de aceptación:**

1. **Dado** un ascenso en estado `APROBADA_POR_JURADO`, **cuando** `ROLE_PROFESOR_ORDINARIO` registra las entregas mediante `ascenso:registrar_depositos`, **entonces** el sistema exige dos registros independientes en `deposito_trabajo_merito` dentro de `15 DIAS_CONTINUOS` (`RPA Art. 70`): uno dirigido a `UNIDAD_PUBLICACIONES` (`1` impreso encuadernado + `1` digital) y otro dirigido a `JEFATURA_DEPARTAMENTO` (`1` impreso encuadernado + `1` digital).
2. **Dado** la entrega editorial registrada, **cuando** `ROLE_UNIDAD_PUBLICACIONES` valida el ejemplar físico y la copia digital mediante `ascenso:recibir_deposito_upp`, **entonces** emite el comprobante digital verificable en el expediente.
3. **Dado** que solo uno de los dos depósitos consta verificado, **cuando** `ROLE_JEFE_DEPARTAMENTO` intenta ejecutar `ascenso:verificar_depositos`, **entonces** el sistema bloquea la notificación al VRA hasta que existan ambos comprobantes completos.
4. **Dado** ambos depósitos validados, **cuando** `ROLE_JEFE_DEPARTAMENTO` confirma `ascenso:verificar_depositos` (`RPA Art. 70 PU`), **entonces** el trámite pasa a `DEPOSITADA_PUBLICACIONES`, el trabajo pasa a `DEPOSITADO`, se cumple el plazo de `15 d.c.`, `GESTOR_DE_PLAZOS` abre el lapso de `30 DIAS_HABILES` para elevación al CU (`Art. 71`) y `NOTIFICADOR` avisa al Vicerrector Académico.
5. **Dado** una solicitud en `APROBADA_POR_JURADO` cuyo plazo de `15 DIAS_CONTINUOS` (`RPA Art. 70`) vence sin completarse ambos depósitos paralelos (`plazo_tramite.estado = VENCIDO`), **cuando** `GESTOR_DE_PLAZOS` registra el vencimiento, **entonces** `NOTIFICADOR` escala el incumplimiento al `ROLE_VICERRECTOR_ACADEMICO` y al `ROLE_CONSEJO_UNIVERSITARIO` para prórroga documentada (`plazo_tramite.id_acto_prorroga`) o cierre excepcional en `NEGADA` vía compuerta HITL (`RPA Art. 201` `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: escalamiento a VRA/CU para prórroga o cierre en NEGADA]`).

#### HU-ASC-19 · Elevación directa del VRA al CU (`<= 30 d.h.`), sanción retroactiva y refrendo rectoral

- **Actores:** Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`), Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`) y Rector (`ROLE_RECTOR`).
- **Permisos:** `ascenso:recibir_acta_elevar_cu`, `ascenso:sancionar_cu`, `academico:refrendar_resolucion` `[extensión operativa]`.
- **Agentes de apoyo:** `ORQUESTADOR`, `GESTOR_DE_PLAZOS`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 18 c), 66, 70 PU y 71`; Ley de Universidades (`[extensión operativa]`).
- **Entidades DBML:** `solicitud_ascenso`, `decision_instancia`, `acto_administrativo`, `historial_categoria`, `solicitud_intervencion_humana`.

**Historia de usuario:** Como **Vicerrector Académico**, quiero elevar directamente al **Consejo Universitario** el acta veredicto original una vez verificados los depósitos en máximo `30` días hábiles —sin paso ni votación previa del Consejo Académico—, para que el CU sancione el ascenso con efectividad académica y salarial retroactiva desde la fecha del acta del jurado.

**Criterios de aceptación:**

1. **Dado** una solicitud en `DEPOSITADA_PUBLICACIONES` y el acta original recibida en el despacho del VRA (`Art. 66`), **cuando** `ROLE_VICERRECTOR_ACADEMICO` ejecuta `ascenso:recibir_acta_elevar_cu` dentro de los `30 DIAS_HABILES` (`RPA Art. 71`), **entonces** el sistema registra `ELEVACION_VICERRECTORADO`, transiciona directamente a `EN_CONSEJO_UNIVERSITARIO` **sin enrutar ni solicitar voto del Consejo Académico ni intervención previa de la Comisión Clasificadora** —dejando trazada por `AUDITOR_NORMATIVO` la antinomia interna entre `RPA 2022 Art. 18 c)` (que alude a opinión sobre trabajos de mérito de ingreso o ascenso) y la norma especial del `RPA Art. 71` `[VERIFICAR CON LA UNIVERSIDAD: confirmar prevalencia de elevación directa Art. 71 sin Comisión Clasificadora en ascensos; valor provisional por defecto: prevalece Art. 71]`— y crea la compuerta HITL para el CU.
2. **Dado** el expediente en `EN_CONSEJO_UNIVERSITARIO`, **cuando** `ROLE_CONSEJO_UNIVERSITARIO` sanciona el ascenso mediante `ascenso:sancionar_cu`, **entonces** emite la `RESOLUCION` definitiva (`SANCION_CONSEJO_UNIVERSITARIO`), cierra el trámite en `ASCENSO_SANCIONADO` y habilita la compuerta de refrendo ejecutivo de `ROLE_RECTOR` (`academico:refrendar_resolucion`), condicionando la publicación/vigencia efectiva en nómina y la consolidación final de `historial_categoria` (`via = ASCENSO`) al parámetro institucional sobre el alcance del refrendo `[VERIFICAR CON LA UNIVERSIDAD: definir si academico:refrendar_resolucion es hito documental posterior a la sanción o compuerta previa a vigencia en escalafón/nómina; valor provisional por defecto: compuerta obligatoria previa a activación efectiva de historial_categoria, con trazabilidad de demora u observación rectoral]`.
3. **Dado** la actualización de `historial_categoria` tras la sanción del CU y refrendo aplicable, **cuando** se determina la fecha de inicio de vigencia de la nueva categoría y remuneración, **entonces** el sistema asigna obligatoriamente la **fecha del acta aprobatoria del jurado** (retroactiva conforme al `RPA Art. 71`), nunca la fecha posterior de sesión del CU.
4. **Dado** un expediente en `EN_CONSEJO_UNIVERSITARIO` sobre el cual el CU decide objetar o devolver por defectos administrativos, **cuando** `ROLE_CONSEJO_UNIVERSITARIO` registra `DEVUELTO` o `NEGADO` con motivación escrita en la compuerta HITL (`RPA Art. 201`), **entonces** el trámite retorna a `DEPOSITADA_PUBLICACIONES` (para subsanación) o cierra en `NEGADA`, evitando bloqueos sin salida.

---

## Bloque C · Flujo de concurso de oposición e ingreso al escalafón (RCO, ICO y RPA)

Este bloque modela integralmente las **6 fases oficiales del Concurso de Oposición** regidas por el `RCO (Res. CU-E-03-168, 24-02-2006, Arts. 1–26)`, el `ICO (Res. CU-O-04-182, 13-03-2006, Normas 1–26 y Sec. V Pasos 1–18)` y las disposiciones concordantes del `RPA (Arts. 17–18, 26, 29–44, 81 PU y 93.4)`, además de las vías complementarias de ingreso ordinario y la frontera disciplinaria externa. Todas las transiciones están sincronizadas con [sigma-roles-y-permisos.md §8.1](./sigma-roles-y-permisos.md#81-proceso-de-ingreso-al-escalafón-oposición-traslado-y-reincorporación), los diagramas de referencia de flujo de concurso de oposición (disponibles en `./sigma-diagramas/UNEG - Diagramas de Flujo del Concurso de Oposición (RCO)/`) y los enumerados `estado_concurso_oposicion` y `estado_inscripcion_concurso`.

```mermaid
stateDiagram-v2
    state "Ciclo de convocatoria (concurso_oposicion)" as CONV {
        [*] --> PROPUESTO
        PROPUESTO --> AVALADO_CONSEJO_DEPARTAMENTAL: Aval CAD (ICO P1)
        PROPUESTO --> NEGADO: Negación motivada CAD
        AVALADO_CONSEJO_DEPARTAMENTAL --> PROPUESTO: Devolución para ajuste
        AVALADO_CONSEJO_DEPARTAMENTAL --> EN_CONSEJO_ACADEMICO: Propuesta Jefe Dpto (ICO P2)
        EN_CONSEJO_ACADEMICO --> EN_CONSEJO_UNIVERSITARIO: Aprobación CA + Presup. + VRA (ICO P3-P4)
        EN_CONSEJO_ACADEMICO --> NEGADO: Negación CA
        EN_CONSEJO_UNIVERSITARIO --> PUBLICADO: Sanción CU + Publica Dpto (ICO P5-P6)
        EN_CONSEJO_UNIVERSITARIO --> NEGADO: Negación CU
        NEGADO --> [*]
        PUBLICADO --> INSCRIPCIONES_CERRADAS: Cierre lapso
        PUBLICADO --> DECLARADO_DESIERTO: Sin inscripciones válidas (Art. 201 / RCO A26)
        INSCRIPCIONES_CERRADAS --> EN_EVALUACION: Sustanciación (ICO P8-P16)
        INSCRIPCIONES_CERRADAS --> DECLARADO_DESIERTO: Sin aspirantes elegibles
        EN_EVALUACION --> CONCLUIDO: Todas las inscripciones/plazas terminales con >=1 nombramiento CU (ICO P18)
        EN_EVALUACION --> DECLARADO_DESIERTO: Sin aprobados
        CONCLUIDO --> [*]
        DECLARADO_DESIERTO --> [*]
    }

    state "Ciclo individual (inscripcion_concurso)" as INSC {
        [*] --> INSCRITA: Postulación Jefe Área (RCO A9)
        INSCRITA --> RETIRADA: Retiro HITL/CU previo a veredicto (Art. 201 / RCO A26)
        RECAUDOS_VERIFICADOS --> RETIRADA: Retiro HITL/CU previo a veredicto
        JURADO_DESIGNADO --> RETIRADA: Retiro HITL/CU previo a veredicto
        DEVUELTA_PARA_MEJORAS --> RETIRADA: Retiro HITL/CU previo a veredicto
        DEFENSA_CONVOCADA --> RETIRADA: Retiro HITL/CU previo a defensa
        RETIRADA --> [*]
        INSCRITA --> RECAUDOS_VERIFICADOS: Chequeo 3 recaudos + CAD (ICO P8)
        INSCRITA --> NO_ADMITIDA: Recaudos o elegibilidad incumplidos
        NO_ADMITIDA --> [*]
        RECAUDOS_VERIFICADOS --> JURADO_DESIGNADO: CA designa Tutor nato + 2 CAD (RCO A19)
        JURADO_DESIGNADO --> INADMITIDA_ADMISIBILIDAD: Exclusión previa sin veredicto (RCO A17)
        INADMITIDA_ADMISIBILIDAD --> [*]
        JURADO_DESIGNADO --> DEVUELTA_PARA_MEJORAS: Mejoras previas 1 mes (RPA A41)
        DEVUELTA_PARA_MEJORAS --> DEFENSA_CONVOCADA: Corrige y convoca defensa (RPA A41)
        DEVUELTA_PARA_MEJORAS --> TRABAJO_RECHAZADO: Vencimiento sin entregar mejoras / cierre HITL (RPA A41, RCO A26 [VERIFICAR])
        JURADO_DESIGNADO --> DEFENSA_CONVOCADA: Admisible + fecha (RCO A14-18)
        DEFENSA_CONVOCADA --> TRABAJO_APROBADO: Mayoría aprueba / 4 actas (RCO A22-23)
        DEFENSA_CONVOCADA --> TRABAJO_RECHAZADO: Reprobado / Alerta antinomia (RCO A24 / ICO N24)
        TRABAJO_RECHAZADO --> EN_IMPUGNACION_VEREDICTO: Forma <=3 d.h. (RCO A22 / ICO N22)
        EN_IMPUGNACION_VEREDICTO --> DEFENSA_CONVOCADA: Con lugar (repone acto)
        EN_IMPUGNACION_VEREDICTO --> TRABAJO_RECHAZADO: Sin lugar (firme sin 2do intento)
        TRABAJO_RECHAZADO --> [*]
        TRABAJO_APROBADO --> UBICADA_POR_COMISION: Remisión inmediata al VRA + Ubicación Clasificadora (RCO A25; ICO P14-16)
        TRABAJO_APROBADO --> TRABAJO_DEPOSITADO: Depósito paralelo 3 imp + 1 dig en Dpto (RCO A16)
        TRABAJO_DEPOSITADO --> UBICADA_POR_COMISION: Ubicación Clasificadora tras depósito anticipado (ICO P15-16)
        UBICADA_POR_COMISION --> INGRESO_SANCIONADO: VRA eleva + Sanción CU (ICO P17-18; verifica/registra depósito RCO A16)
        INGRESO_SANCIONADO --> [*]
    }
```

### EP-OPO-01 · Fase 1: elegibilidad, requisito de postgrado y trabajo de mérito

Esta épica verifica las condiciones previas que habilitan a profesores contratados y auxiliares académicos para postularse al Concurso de Oposición, validando el requisito de postgrado con parámetro institucional desactivado por defecto para la exoneración derogada en 2013 y la prevalidación formal del trabajo de mérito.

#### HU-OPO-01 · Evaluación de permanencia por dedicación y elegibilidad especial de auxiliares académicos

- **Actores:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`) y Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`).
- **Permisos:** `oposicion:consultar_elegibilidad` `[extensión operativa]`.
- **Agentes de apoyo:** `CALCULADOR_DE_ANTIGUEDAD`, `EVALUADOR_DE_ELEGIBILIDAD`, `AUDITOR_NORMATIVO`.
- **Base normativa:** `RPA Arts. 29 a), 81 PU y 85`; `RCO Art. 4, P1–P2`; `ICO Norma 4 y Nota`.
- **Entidades DBML:** `academico_especial`, `contrato_academico`, `dedicacion`, `regla_ingreso_escalafon`, `evaluacion_desempeno_academico`, `plan_formacion`, `evaluacion_elegibilidad`.

**Historia de usuario:** Como **Profesor contratado o Auxiliar académico**, quiero consultar mi diagnóstico automatizado de elegibilidad para Concurso de Oposición según mi dedicación, desempeño y PIFA, para confirmar si cumplo los requisitos mínimos antes de inscribirme.

**Criterios de aceptación:**

1. **Dado** un usuario con `ROLE_PROFESOR_CONTRATADO` (`tipo_especial = CONTRATADO`), **cuando** `CALCULADOR_DE_ANTIGUEDAD` y `EVALUADOR_DE_ELEGIBILIDAD` evalúan `evaluacion_elegibilidad.tipo_proceso = OPOSICION`, **entonces** validan la permanencia en la UNEG (`"ininterrumpidos"` según `RPA Art. 29 a)`) conforme a `dedicacion.codigo`: `> 2` años en `DE` o `TC`, `> 4` años en `MT` y `> 6` años en `TCV`; además, `AUDITOR_NORMATIVO` deja constancia expresa de la divergencia de titulación para `MT` y `TCV` entre `RPA 2022 Art. 29 a)` (admite `Maestría o Especialización`) y `RCO Art. 4 P1–P2` / `ICO Norma 4 Nota` (exigen `Maestría o grado equivalente`).
2. **Dado** un profesor contratado en evaluación de elegibilidad, **cuando** se revisan sus prerrequisitos académicos, **entonces** el sistema comprueba la existencia de evaluación anual de desempeño vigente con índice `>= 7,5` (`RPA Art. 85`) y cursos del PIFA aprobados (`RCO Art. 4`).
3. **Dado** un usuario con `ROLE_AUXILIAR_ACADEMICO`, **cuando** solicita su diagnóstico de elegibilidad para oposición (`RPA Art. 81 PU`), **entonces** el sistema verifica `>= 6` años de antigüedad académica en la UNEG y título de `PREGRADO` (Licenciado o Ingeniero), y fija obligatoriamente `Instructor` como categoría máxima de ingreso.
4. **Dado** un `INVESTIGADOR_LIBRE`, `DOCENTE_LIBRE` o `ASESOR_ACADEMICO` diferenciado en `academico_especial.tipo_especial`, **cuando** se evalúa su elegibilidad, **entonces** el sistema aplica las reglas de su subtipo sin equipararlo automáticamente a contratado ordinario de oposición.

#### HU-OPO-02 · Validación de postgrado (`20 UC >= 8,00` + Metodología) y parámetro institucional de exoneración (derogada en 2013)

- **Actor principal:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`).
- **Permisos:** `oposicion:consultar_elegibilidad` `[extensión operativa]`.
- **Agentes de apoyo:** `EVALUADOR_DE_ELEGIBILIDAD`, `AUDITOR_NORMATIVO`.
- **Base normativa:** `RCO Art. 4`; `ICO Norma 4`; `RPA 2022` pág. 2 (`Res. CU-O-14-812`, `07-10-2013`, que derogó el Parágrafo Tercero del `Art. 40`) y `RPA 2022 Art. 33` (`10 UC` Instructor en `Art. 33 a)` frente a `20 UC` Asistente en `Art. 33 b)`).
- **Entidades DBML:** `regla_ingreso_escalafon`, `inscripcion_concurso`, `credito_postgrado`, `titulo_academico`, `credencial_investigador`, `evaluacion_elegibilidad`, `evidencia_normativa_ejecucion` (enum `causal_exoneracion_postgrado`).

**Historia de usuario:** Como **Profesor contratado**, quiero que el sistema valide mis `20` unidades de crédito de postgrado (promedio `>= 8,00` y Metodología de la Investigación) sin aplicar automáticamente la exoneración derogada en 2013 —salvo habilitación expresa por parámetro institucional del CU—, para obtener un dictamen de elegibilidad jurídicamente vigente y trazable.

**Criterios de aceptación:**

1. **Dado** la configuración vigente por defecto (`regla_ingreso_escalafon.permite_exoneracion_postgrado = false` tras la derogación expresa por `Res. CU-O-14-812`, `07-10-2013`), **cuando** `ROLE_PROFESOR_CONTRATADO` ejecuta `oposicion:consultar_elegibilidad` y `EVALUADOR_DE_ELEGIBILIDAD` revisa `credito_postgrado`, **entonces** exige `>= 20` UC aprobadas, promedio `>= 8,00` sobre `10` o su equivalente y aprobación de la asignatura de Metodología de la Investigación (`RCO Art. 4.1`; `ICO Norma 4`; concordante con Asistente en `RPA 2022 Art. 33 b)` pág. 13, frente al umbral de `10 UC` para Instructor en `RPA 2022 Art. 33 a)` pág. 12 `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: 20 UC + Metodología según RCO Art. 4.1]`), asentando `inscripcion_concurso.exonerado_requisito_postgrado = false` y `inscripcion_concurso.causal_exoneracion = NINGUNA`.
2. **Dado** un aspirante que alega un título de `DOCTORADO`, `MAESTRIA` o `ESPECIALIZACION` con trabajo de grado obtenido durante los `2` años de contratación en `titulo_academico`, **cuando** `EVALUADOR_DE_ELEGIBILIDAD` ejecuta el chequeo, **entonces** si `permite_exoneracion_postgrado = false` **no concede exoneración automática** y solo anota el soporte para revisión humana si se eleva al CU (`Art. 201`); únicamente si el Consejo Universitario habilita expresamente `permite_exoneracion_postgrado = true` `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: false]`, aplica `TITULO_DOCTORADO`, `TITULO_MAESTRIA` o `ESPECIALIZACION_CON_TRABAJO_GRADO` exigiendo `id_titulo_exoneracion` no nulo e `id_credencial_exoneracion` nulo (`ck_inscripcion_exoneracion_coherente`).
3. **Dado** un aspirante que registra una acreditación en `credencial_investigador` (`PPI` o `PEII_ONCTI`), **cuando** se evalúa la regla vigente, **entonces** mientras `permite_exoneracion_postgrado = false` no otorga exoneración automática (advirtiendo que `PEII` no consta en `Base/` y `PPI` solo aparece en `RPA Art. 23 h)` para Concursos de Credenciales excluidos); únicamente si el CU habilita el parámetro institucional y el `nivel` es `NIVEL_I` a `NIVEL_V` o `EMERITO` (nunca `CANDIDATO`), aplica `PPI_PEII_NIVEL_I_O_SUPERIOR` exigiendo `id_credencial_exoneracion` no nulo e `id_titulo_exoneracion` nulo (`ck_inscripcion_exoneracion_coherente`).
4. **Dado** cualquier dictamen de elegibilidad en oposición sobre créditos de postgrado, **cuando** se guarda `evaluacion_elegibilidad` (con soporte de re-evaluación diaria vía `secuencia_corte`), **entonces** `AUDITOR_NORMATIVO` adjunta en `evidencia_normativa_ejecucion` la derogación expresa de la `Res. CU-O-14-812` (`07-10-2013`, `RPA 2022` pág. 2) y el contraste cuantitativo entre `RPA 2022 Art. 33 a)` (`10 UC` para Instructor), `Art. 33 b)` (`20 UC` para Asistente, sin Metodología) y `RCO Art. 4.1` / `ICO Norma 4` (`20 UC` + Metodología) `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: 20 UC + Metodología, exoneración desactivada]`.

#### HU-OPO-03 · Prevalidación de vigencia, modalidad y restricciones del trabajo de mérito de oposición

- **Actores:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`) y Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`).
- **Permisos:** `oposicion:consignar_trabajo`.
- **Agentes de apoyo:** `VERIFICADOR_DE_RECAUDOS`, `AUDITOR_NORMATIVO`.
- **Base normativa:** `RCO Arts. 10–11, 13 (esp. P1–P3), 14–17`; `ICO Normas 10–11, 13, 13 b), 13.1, 13.2, 13.3 y 14–17`; `RPA Arts. 40 P2 y 81 PU`.
- **Entidades DBML:** `trabajo_merito`, `coautor_trabajo_merito`, `recaudo_tramite` (enum `modalidad_trabajo_merito`).

**Historia de usuario:** Como **Profesor contratado o Auxiliar académico**, quiero cargar mi trabajo de mérito junto con sus metadatos de elaboración, autoría y enfoque metodológico para recibir una auditoría preliminar de vigencia, formato APA y no reutilización, antes de que el jurado evalúe su admisibilidad formal.

**Criterios de aceptación:**

1. **Dado** un trabajo de tipo `TRABAJO_ORIGINAL` cargado mediante `oposicion:consignar_trabajo`, **cuando** `VERIFICADOR_DE_RECAUDOS` verifica la fecha de elaboración respecto al ingreso como contratado junto con los metadatos de originalidad, esfuerzo intelectual y pertinencia temática al área de conocimiento o interés institucional (`RCO Arts. 10 y 13.1–13.2`; `ICO Norma 13 b)`), **entonces** valida que se haya elaborado dentro de los `2` últimos años desde su ingreso como contratado (`RCO Art. 13 P1`; `ICO Norma 13.1`, advirtiendo la ambigüedad literal para `MT` y `TCV` con más años), y genera su huella criptográfica `SHA-256`.
2. **Dado** un trabajo presentado como alternativa de grado (`TRABAJO_GRADO_ESPECIALIZACION`, `TRABAJO_GRADO_MAESTRIA` o `TESIS_DOCTORAL`), **cuando** se evalúa su fecha de aprobación, **entonces** el sistema valida vigencia `<= 2` años respecto a la inscripción (`RPA Art. 40 P2`; `RCO Art. 13 P3`; `ICO Norma 13.3`) y señala al evaluador humano la diferencia de alcance cuando se postule Especialización (`RPA Art. 40 P2` frente a `RCO Art. 13 P3` e `ICO Norma 13.3`, que aceptan solo maestría y tesis doctoral).
3. **Dado** un aspirante que opta a ingresar como `Agregado`, **cuando** consigna el trabajo de mérito, **entonces** el sistema exige nivel de Maestría o Doctorado y marca la bandera de no reutilización para futuros ascensos (`RCO Art. 13 P2`; `ICO Norma 13.2`).
4. **Dado** la extracción de texto del PDF cargado, **cuando** `VERIFICADOR_DE_RECAUDOS` verifica el formato estructural APA (`RCO Art. 15`, comprobando verificablemente presencia de portada/título, resumen, citas en texto con patrón autor-año, sección de referencias bibliográficas, correspondencia `>= 95 %` entre citas en cuerpo y referencias listadas y presencia de año/fuente) junto con posibles señales de proyecto institucional obligatorio (salvo derivados), coautoría sin deslinde en `coautor_trabajo_merito` o reproducción total o parcial de trabajos dados a la publicidad, aunque esta sea limitada (`RCO Art. 17`; `ICO Norma 17`), **entonces** registra únicamente una bandera técnica preliminar (`trabajo_merito.cumple_normas_apa` y observaciones) sin inadmitir de forma autónoma el documento.

---

### EP-OPO-02 · Fase 2: apertura periódica (2 convocatorias anuales), presupuesto vinculante, convocatoria e inscripción

Esta épica coordina la cadena institucional que autoriza la apertura periódica de un Concurso de Oposición (`2` veces al año) —integrando el aval presupuestario vinculante y la publicación por el Departamento Académico— y cierra con la inscripción individual de aspirantes ante la Jefatura de Área.

#### HU-OPO-04 · Solicitud del aspirante, aval del CAD y propuesta razonada del Jefe de Departamento

- **Actores:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`), Consejo Asesor Departamental (`ROLE_CAD`) y Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`).
- **Permisos:** `oposicion:solicitar_apertura` `[extensión operativa]`, `oposicion:autorizar_apertura`, `oposicion:proponer_apertura`.
- **Agentes de apoyo:** `ORQUESTADOR`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 37 c) y 38`; `RCO Arts. 1 PU, 2, 7.1 y 8`; `ICO Normas 1 Nota, 2, 7 a), 8 y Pasos 1–2`.
- **Entidades DBML:** `tramite`, `concurso_oposicion`, `decision_instancia`, `solicitud_intervencion_humana`.

**Historia de usuario:** Como **Jefe de Departamento**, quiero recibir peticiones de apertura o detectar necesidades de cargo permanente, someterlas a la autorización del **CAD** y presentar una propuesta razonada al **Consejo Académico**, para habilitar formalmente la apertura periódica del Concurso de Oposición.

**Criterios de aceptación:**

1. **Dado** un profesor contratado que cumple requisitos de permanencia, **cuando** registra una petición escrita mediante `oposicion:solicitar_apertura` (`RPA Art. 37 c)` `[extensión operativa]`), **entonces** el sistema la canaliza a la bandeja de su `ROLE_JEFE_DEPARTAMENTO` sin abrir directamente el concurso.
2. **Dado** la detección de necesidad de crear o suplir uno o más cargos permanentes (`concurso_oposicion.numero_cargos > 0`) dentro de las `2` convocatorias anuales (`RCO Art. 1 PU`) y en atención a las políticas de desarrollo institucional definidas por el Consejo Universitario y el Consejo Académico (`RCO Art. 7.1`; `ICO Norma 7 a)`), **cuando** `ROLE_JEFE_DEPARTAMENTO` abre un expediente `APERTURA_CONCURSO_OPOSICION` en estado `PROPUESTO`, **entonces** `ORQUESTADOR` crea una compuerta HITL para `ROLE_CAD`.
3. **Dado** la propuesta en bandeja del departamento, **cuando** `ROLE_CAD` emite su opinión favorable o autorización (`oposicion:autorizar_apertura`, `RCO Art. 2`; `ICO Paso 1`), **entonces** el sistema registra `AVAL_CONSEJO_DEPARTAMENTAL` y pasa el concurso a `AVALADO_CONSEJO_DEPARTAMENTAL`; si el CAD niega motivadamente la necesidad (`NEGADO`), el concurso cierra en `NEGADO`, o si solicita ajustes antes de elevar, retorna a `PROPUESTO`.
4. **Dado** el aval del CAD registrado, **cuando** `ROLE_JEFE_DEPARTAMENTO` eleva la presentación escrita y razonada (`oposicion:proponer_apertura`, `ICO Paso 2`; `RPA Art. 38`), **entonces** `concurso_oposicion.estado` cambia a `EN_CONSEJO_ACADEMICO`.

#### HU-OPO-05 · Aprobación en CA, informe presupuestario vinculante, elevación del VRA y sanción del CU

- **Actores:** Consejo Académico (`ROLE_CONSEJO_ACADEMICO`), Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`), Departamento de Formulación Presupuestaria (`ROLE_FORMULACION_PRESUPUESTO`) y Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`).
- **Permisos:** `oposicion:autorizar_apertura`, `oposicion:gestionar_presupuesto` `[extensión operativa]`, `presupuesto:certificar_oposicion` `[extensión operativa]`, `oposicion:presentar_apertura_cu`, `oposicion:sancionar_apertura`.
- **Agentes de apoyo:** `ORQUESTADOR`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 37 b) y 38`; `RCO Arts. 2 y 7.2`; `ICO Norma 7 b) y Pasos 3–5`.
- **Entidades DBML:** `concurso_oposicion`, `decision_instancia`, `acto_administrativo`, `solicitud_intervencion_humana`.

**Historia de usuario:** Como **Consejo Académico, Vicerrector Académico, Formulación Presupuestaria y Consejo Universitario**, quiero aprobar la apertura, emitir el informe financiero vinculante y sancionar definitivamente el Concurso de Oposición, para asegurar cobertura presupuestaria y validez institucional antes de convocar a los aspirantes.

**Criterios de aceptación:**

1. **Dado** un concurso en `EN_CONSEJO_ACADEMICO`, **cuando** `ROLE_CONSEJO_ACADEMICO` vota favorablemente mediante `oposicion:autorizar_apertura` (`ICO Paso 3`), **entonces** el sistema registra `APROBACION_CONSEJO_ACADEMICO` y habilita la gestión presupuestaria y elevación por parte del VRA.
2. **Dado** el requerimiento cursado por `ROLE_VICERRECTOR_ACADEMICO` (`oposicion:gestionar_presupuesto`), **cuando** `ROLE_FORMULACION_PRESUPUESTO` (asignado operativamente en SIGMA al *"Departamento correspondiente"* referido en `RPA Art. 37 b)`, `RCO Art. 7.2` e `ICO Norma 7 b)`) evalúa la disponibilidad financiera y ejecuta `presupuesto:certificar_oposicion`, **entonces** el sistema registra una `decision_instancia` de tipo `VERIFICACION_PRESUPUESTARIA` y un `acto_administrativo` de tipo `INFORME` con carácter vinculante.
3. **Dado** que falta el informe presupuestario aprobatorio o resultó `NEGADO`, **cuando** el VRA intenta ejecutar `oposicion:presentar_apertura_cu`, **entonces** el sistema bloquea la elevación al CU hasta acreditar viabilidad financiera.
4. **Dado** la elevación formal por `ROLE_VICERRECTOR_ACADEMICO` (`ICO Paso 4`) hacia `EN_CONSEJO_UNIVERSITARIO`, **cuando** `ROLE_CONSEJO_UNIVERSITARIO` sanciona la apertura (`oposicion:sancionar_apertura`, `ICO Paso 5`), **entonces** emite la `RESOLUCION` de apertura y notifica al Jefe de Departamento para publicación.
5. **Dado** un concurso de oposición sometido a consideración del Consejo Académico o del Consejo Universitario en apertura o cierre, y un vacío normativo expreso sobre las causales y efectos jurídicos de la negativa `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: cierre terminal en NEGADO permitiendo nueva propuesta de apertura en la misma u otra convocatoria]`, **cuando** la instancia colegiada competente registra una decisión desfavorable firme, **entonces** el sistema transiciona `concurso_oposicion.estado` a `NEGADO` (`estado_concurso_oposicion.NEGADO`), detiene la publicación o el cierre del concurso y remite el caso a criterio institucional del Consejo Universitario conforme a `RPA 2022 Art. 201` / `RCO Art. 26` sin inventar consecuencias automáticas.

#### HU-OPO-06 · Publicación oficial de fecha de apertura y requisitos por el Departamento Académico

- **Actor principal:** Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`).
- **Permisos:** `oposicion:publicar_convocatoria`.
- **Agentes de apoyo:** `NOTIFICADOR`, `GESTOR_DE_PLAZOS`.
- **Base normativa:** `ICO Paso 6, Sec. V` (con distinción explícita respecto al `RPA Art. 21`, que asigna al VRA solo Concursos de Credenciales excluidos).
- **Entidades DBML:** `concurso_oposicion`, `decision_instancia`, `notificacion`, `plazo_tramite`.

**Historia de usuario:** Como **Jefe de Departamento**, quiero publicar oficialmente la fecha de apertura, los requisitos y el cronograma de inscripción del Concurso de Oposición sancionado por el CU, para abrir formalmente el período de postulaciones en mi departamento.

**Criterios de aceptación:**

1. **Dado** un concurso con sanción del CU en `decision_instancia`, **cuando** `ROLE_JEFE_DEPARTAMENTO` registra fechas de apertura y cierre de inscripciones mediante `oposicion:publicar_convocatoria` (`ICO Paso 6`), **entonces** `concurso_oposicion.estado` cambia a `PUBLICADO`, el concurso aparece visible para contratados y auxiliares del departamento y `NOTIFICADOR` difunde el aviso institucional.
2. **Dado** un usuario con `ROLE_VICERRECTOR_ACADEMICO`, **cuando** consulta un concurso pendiente de publicación, **entonces** no dispone del permiso `oposicion:publicar_convocatoria`, preservando la competencia expresa del Departamento Académico.
3. **Dado** el vencimiento de la fecha de cierre de inscripciones configurada, **cuando** `GESTOR_DE_PLAZOS` marca `plazo_tramite.estado = VENCIDO` (dentro de su lista blanca `§7.2`) y notifica el vencimiento, **entonces** el motor de transiciones coordinado por `ORQUESTADOR` actualiza `concurso_oposicion.estado` a `INSCRIPCIONES_CERRADAS` y bloquea nuevas postulaciones.

#### HU-OPO-07 · Inscripción de contratados y auxiliares ante Jefatura de Área y chequeo de los 3 recaudos

- **Actores:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`), Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`) y Jefe de Área de Conocimiento (`ROLE_JEFE_AREA`).
- **Permisos:** `oposicion:inscribirse`, `oposicion:postular_auxiliar`, `oposicion:recibir_inscripciones`.
- **Agentes de apoyo:** `VERIFICADOR_DE_RECAUDOS`, `EVALUADOR_DE_ELEGIBILIDAD`, `ORQUESTADOR`.
- **Base normativa:** `RCO Arts. 8–9`; `ICO Norma 9 y Pasos 7–8`; `RPA Arts. 37 y 81 PU`.
- **Entidades DBML:** `inscripcion_concurso`, `recaudo_tramite`, `decision_instancia`.

**Historia de usuario:** Como **Profesor contratado o Auxiliar académico**, quiero inscribirme ante mi **Jefe de Área de Conocimiento** adjuntando mis recaudos obligatorios para que verifique su conformidad y presente las postulaciones admitidas ante el Consejo Asesor Departamental.

**Criterios de aceptación:**

1. **Dado** un concurso en estado `PUBLICADO` (abierto por necesidad institucional conforme a `RPA Art. 37 a)` / `RCO Art. 8`, sin bloquear la inscripción a quienes no hayan promovido una solicitud individual previa en `HU-OPO-04`, dejando trazada la redacción literal de `ICO Paso 7` *"e hicieron su solicitud"* `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: inscripción abierta a todo contratado o auxiliar elegible sin exigir solicitud previa de apertura]`), **cuando** `ROLE_PROFESOR_CONTRATADO` ejecuta `oposicion:inscribirse` o `ROLE_AUXILIAR_ACADEMICO` ejecuta `oposicion:postular_auxiliar`, **entonces** el sistema exige adjuntar los `3` recaudos del `RCO Art. 9`: (a) certificación de años de servicio en la UNEG, (b) evaluación de desempeño académico y (c) notas certificadas de postgrado con promedio (o soporte de causal de exoneración validada en `HU-OPO-02` / título universitario para auxiliar), creando un registro `INSCRITA` en `inscripcion_concurso`.
2. **Dado** una inscripción en estado `INSCRITA`, **cuando** `VERIFICADOR_DE_RECAUDOS` y `EVALUADOR_DE_ELEGIBILIDAD` ejecutan la pre-auditoría, **entonces** presentan el reporte técnico y el estado de exoneración en la bandeja del `ROLE_JEFE_AREA` del área correspondiente.
3. **Dado** el chequeo documental por `ROLE_JEFE_AREA` (`oposicion:recibir_inscripciones`, `ICO Paso 8`), **cuando** valida los recaudos, **entonces** registra `RECEPCION_JEFATURA_AREA`, cambia el estado de la inscripción a `RECAUDOS_VERIFICADOS` y la eleva al CAD; si faltan requisitos esenciales y el Jefe de Área decide rechazar la admisión, pasa a `NO_ADMITIDA` con notificación motivada.
4. **Dado** un concurso de oposición en estado `PUBLICADO`, `INSCRIPCIONES_CERRADAS` o `EN_EVALUACION` sin inscripciones válidas o sin aspirantes elegibles/aprobados, y considerando que `RPA 2022 Art. 25 PU` (pág. 10) y `Art. 27.e` (pág. 11) solo regulan la declaratoria de desierto para Concurso de Credenciales `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: cierre terminal en DECLARADO_DESIERTO habilitando nueva convocatoria del cargo]`, **cuando** la autoridad competente solicita cerrar el concurso sin ganador tras compuerta HITL, **entonces** el sistema registra `concurso_oposicion.estado = DECLARADO_DESIERTO` (`estado_concurso_oposicion.DECLARADO_DESIERTO`) y remite la definición de efectos, lapsos y nueva convocatoria al Consejo Universitario conforme a `RPA 2022 Art. 201` / `RCO Art. 26`.
5. **Dado** una inscripción registrada en `inscripcion_concurso` en etapa previa a la emisión del veredicto (`INSCRITA`, `RECAUDOS_VERIFICADOS`, `JURADO_DESIGNADO`, `DEVUELTA_PARA_MEJORAS` o `DEFENSA_CONVOCADA`) y un vacío normativo total en `RPA 2022` (que solo contempla renuncia al cargo en `Arts. 27.a, 32, 35, 173 PU` y no el retiro voluntario de una inscripción) `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: retiro permitido antes del acto de defensa/veredicto tras confirmación HITL/CU sin equipararlo a renuncia al cargo]`, **cuando** el aspirante solicita retirar voluntariamente su postulación antes del acto definitivo, **entonces** el sistema escala la petición a revisión humana (`ESCALADA_A_HUMANO`), registra `inscripcion_concurso.estado = RETIRADA` (`estado_inscripcion_concurso.RETIRADA`) únicamente tras decisión aprobatoria y remite el criterio normativo al Consejo Universitario por `RPA 2022 Art. 201` / `RCO Art. 26` sin equipararlo a renuncia al cargo.

---

### EP-OPO-03 · Fase 3: cronograma y designación del jurado de oposición (con Tutor nato)

Esta épica asegura la regla estructural distintiva del Concurso de Oposición: el **Profesor-Tutor es miembro nato obligatorio** del tribunal junto con `2` profesores ordinarios propuestos por el CAD, sin terna del aspirante y con ampliación de incompatibilidades a la amistad manifiesta.

#### HU-OPO-08 · Elaboración del cronograma departamental y propuesta de 2 jurados ordinarios más Profesor-Tutor nato

- **Actor principal:** Consejo Asesor Departamental (`ROLE_CAD`).
- **Permisos:** `oposicion:elaborar_cronograma`, `jurado:proponer_candidatos`.
- **Agentes de apoyo:** `GESTOR_DE_JURADO`, `ORQUESTADOR`.
- **Base normativa:** `RCO Art. 19`; `ICO Norma 19 y Paso 9`; `RPA Art. 41`.
- **Entidades DBML:** `concurso_oposicion`, `postulacion_jurado`, `tutoria_academica`, `impedimento_persona`.

**Historia de usuario:** Como **Consejo Asesor Departamental**, quiero fijar el cronograma oficial de sustanciación de los concursos abiertos y proponer ante el Consejo Académico a dos profesores ordinarios (con síntesis curricular) junto al Profesor-Tutor obligatorio del concursante, para habilitar una conformación de jurado ajustada al `Art. 19 del RCO`.

**Criterios de aceptación:**

1. **Dado** inscripciones en estado `RECAUDOS_VERIFICADOS` dentro de un concurso en `EN_EVALUACION`, **cuando** `ROLE_CAD` registra las fechas de sustanciación (`oposicion:elaborar_cronograma`, `ICO Paso 9`), **entonces** el sistema publica el cronograma oficial para los actores involucrados.
2. **Dado** la propuesta de jurados de una inscripción de oposición (`jurado:proponer_candidatos`), **cuando** `ROLE_CAD` genera la nómina, **entonces** `GESTOR_DE_JURADO` precarga automáticamente al tutor vigente en `tutoria_academica` con `postulacion_jurado.origen = TUTOR_MIEMBRO_NATO`, exige exactamente `2` candidatos ordinarios de categoría igual o superior a la aspirada bajo `postulacion_jurado.origen = PROPUESTA_CONSEJO_DEPARTAMENTAL` con síntesis curricular y **prohíbe** habilitar o registrar cualquier registro de tipo `TERNA_ASPIRANTE`.
3. **Dado** que alguno de los candidatos propuestos presenta impedimento en `impedimento_persona` (incluyendo `AMISTAD_MANIFIESTA` o `ENEMISTAD_MANIFIESTA`), **cuando** `GESTOR_DE_JURADO` valida la propuesta, **entonces** bloquea la inclusión del postulado y exige reemplazarlo antes de elevar al Consejo Académico.

#### HU-OPO-09 · Designación del jurado de oposición (`Tutor nato + 2 CAD`) y del Presidente por el Consejo Académico

- **Actores:** Consejo Académico (`ROLE_CONSEJO_ACADEMICO`) y Profesor-Tutor (`ROLE_PROFESOR_TUTOR`).
- **Permisos:** `jurado:designar` `[extensión operativa: parámetro supletorio 30 d.h. en oposición]`, `oposicion:integrar_jurado_nato`.
- **Agentes de apoyo:** `GESTOR_DE_JURADO`, `GESTOR_DE_PLAZOS`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RCO Arts. 4(2), 19 y 20`; `ICO Norma 19 y Paso 10`; `RPA Arts. 41 y 61` (`30 d.h.` `[extensión operativa]`).
- **Entidades DBML:** `jurado`, `miembro_jurado`, `decision_instancia`, `plazo_tramite`, `inscripcion_concurso`.

**Historia de usuario:** Como **Consejo Académico**, quiero designar a los tres miembros ordinarios del jurado de oposición —integrando obligatoriamente al Profesor-Tutor como miembro nato— y nombrar a su Presidente, para constituir el tribunal evaluador de cada concursante.

**Criterios de aceptación:**

1. **Dado** la propuesta validada del CAD en bandeja HITL, **cuando** `ROLE_CONSEJO_ACADEMICO` crea el registro en `jurado` con `regimen = OPOSICION_RCO` (`jurado:designar`, `ICO Paso 10`), **entonces** el sistema exige exactamente: `1` principal con `origen_designacion = TUTOR_NATO_OPOSICION` más `2` principales (`y suplentes` `[extensión operativa]`) con `origen_designacion = CA_DESDE_PROPUESTA_CAD`, todos ordinarios de categoría `>=` a la aspirada, y la designación inicial de `1` Presidente (`[extensión operativa]`), dejando `AUDITOR_NORMATIVO` constancia de la antinomia interna entre `RCO Art. 4(2)` (designación por VRA) y `RCO Art. 19` / `ICO Paso 10` (prevalece el Consejo Académico).
2. **Dado** cualquier intento de registrar `CA_DESDE_TERNA_ASPIRANTE` o de omitir al `TUTOR_NATO_OPOSICION` dentro de un jurado `OPOSICION_RCO`, **cuando** se intenta guardar el jurado, **entonces** `GESTOR_DE_JURADO` y la restricción de base de datos bloquean la operación de inmediato.
3. **Dado** la designación sancionada (`DESIGNACION_JURADO`), **cuando** el sistema cierra la compuerta HITL dentro del parámetro supletorio de `30 DIAS_HABILES` (`[extensión operativa]`), **entonces** crea cada registro en `miembro_jurado` con `estado = DESIGNADO` (`estado_miembro_jurado.DESIGNADO`), cambia `inscripcion_concurso.estado` a `JURADO_DESIGNADO`, fija la aceptación obligatoria para profesores ordinarios (`RCO Art. 20`, actualizando `miembro_jurado.estado` a `ACEPTADO` al confirmarse) salvo impedimento justificado, habilita `oposicion:integrar_jurado_nato` para `ROLE_PROFESOR_TUTOR` (con equivalencia ABAC sobre las 8 operaciones de sustanciación en `OPOSICION_RCO` sin asignar `ROLE_JURADO`, conforme a `sigma-roles-y-permisos.md §2`), otorga acceso restringido al trabajo a los `3` jurados y envía notificaciones `DESIGNACION_COMO_JURADO`.

#### HU-OPO-10 · Incompatibilidades (incluida amistad manifiesta), recusación y designación de suplente por inasistencia

- **Actores:** Jurado evaluador (`ROLE_JURADO`), Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Profesor-Tutor (`ROLE_PROFESOR_TUTOR`), Profesor contratado (`ROLE_PROFESOR_CONTRATADO`), Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`) y Consejo Académico (`ROLE_CONSEJO_ACADEMICO`).
- **Permisos:** `jurado:declarar_impedimento`, `oposicion:recusar_jurado` `[extensión operativa]`, `jurado:notificar_imposibilidad`, `jurado:designar_suplente` `[extensión operativa]`, `oposicion:integrar_jurado_nato` *(equivalencia ABAC en `OPOSICION_RCO` para `ROLE_PROFESOR_TUTOR` conforme a `sigma-roles-y-permisos.md §2`, sin asignación dual de `ROLE_JURADO`)*.
- **Agentes de apoyo:** `GESTOR_DE_JURADO`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RCO Arts. 20 y 21`; `ICO Normas 20 y 21`.
- **Entidades DBML:** `miembro_jurado`, `impedimento_persona` (enum `causa_inasistencia_jurado`).

**Historia de usuario:** Como **integrante del jurado, aspirante o Consejo Académico**, quiero tramitar inhibiciones, recusaciones por causales del `Art. 20 del RCO` (incluida amistad manifiesta) y sustituciones por inasistencia justificada del `Art. 21`, para mantener un tribunal imparcial y con quórum reglamentario.

**Criterios de aceptación:**

1. **Dado** un jurado en régimen `OPOSICION_RCO` (con aceptación obligatoria para profesores ordinarios conforme al `RCO Art. 20`), **cuando** un integrante declara inhibición (`jurado:declarar_impedimento` u `oposicion:integrar_jurado_nato` en el caso del Tutor) o el concursante presenta recusación (`oposicion:recusar_jurado`), **entonces** el sistema habilita las cinco causales de `causal_impedimento` respecto a **cualquiera de los candidatos inscritos en el concurso**: `CONYUGE_O_CONCUBINO`, `CONSANGUINIDAD` (hasta 4.º grado), `AFINIDAD` (hasta 2.º grado), `ENEMISTAD_MANIFIESTA` y **`AMISTAD_MANIFIESTA`** (`RCO Art. 20.3`; `ICO Norma 20 c)`); si el Profesor-Tutor nato (`Art. 19`) invoca `AMISTAD_MANIFIESTA`, `AUDITOR_NORMATIVO` alerta al CA sobre el cruce con `RCO Art. 12 P2`.
2. **Dado** un miembro del jurado que no puede asistir al acto, **cuando** registra su excusa mediante `jurado:notificar_imposibilidad` (u `oposicion:integrar_jurado_nato` para el Tutor), **entonces** el sistema admite únicamente las causales taxativas de `RCO Art. 21` e `ICO Norma 21`: `ENFERMEDAD_COMPROBADA`, `FUERZA_MAYOR` o `FUNCIONES_INTERES_PUBLICO_O_UNIVERSITARIAS` —dejando trazada por `AUDITOR_NORMATIVO` la divergencia entre `RCO Art. 21.3` (*"funciones de interés público, oficialmente designadas por el Consejo Universitario"*) e `ICO Norma 21 c)` (*"funciones universitarias, oficialmente designadas por el Consejo Académico o por el Consejo Universitario"*) `[VERIFICAR CON LA UNIVERSIDAD: confirmar si las designaciones del Consejo Académico bajo ICO Norma 21 c) complementan válidamente a RCO Art. 21.3; valor provisional por defecto: admitidas ambas designaciones con acto oficial de respaldo]`—, acompañadas de documento probatorio.
3. **Dado** un integrante marcado como `INHABILITADO` o `EXCUSADO`, **cuando** el caso escala al `ROLE_CONSEJO_ACADEMICO`, **entonces** el CA ejecuta `jurado:designar_suplente` para incorporar un reemplazante válido de igual o superior categoría sin afectar la validez de las demás actuaciones.

---

### EP-OPO-04 · Fase 4: admisibilidad formal, mejoras previas y defensa pública

Esta épica separa de forma nítida la compuerta previa de admisibilidad del trabajo (`Art. 17 del RCO`, cuya inadmisión difiere jurídicamente de la reprobación en defensa), las sugerencias previas de mejora (`Art. 41 del RPA`) y la presentación escrita y defensa oral en acto público (`Art. 18 del RCO`; `ICO Pasos 11–12`).

#### HU-OPO-11 · Verificación de enfoque metodológico, normas APA y causales previas de exclusión (`Art. 17`)

- **Actores:** Jurado evaluador (`ROLE_JURADO`), Presidente del jurado (`ROLE_PRESIDENTE_JURADO`) y Profesor-Tutor (`ROLE_PROFESOR_TUTOR`).
- **Permisos:** `jurado:acceder_trabajo`, `oposicion:verificar_admisibilidad`, `oposicion:integrar_jurado_nato` *(equivalencia ABAC en `OPOSICION_RCO` para `ROLE_PROFESOR_TUTOR` conforme a `sigma-roles-y-permisos.md §2`)*.
- **Agentes de apoyo:** `VERIFICADOR_DE_RECAUDOS`, `AUDITOR_NORMATIVO`.
- **Base normativa:** `RCO Arts. 10, 13.1–13.2, 14, 15 y 17`; `ICO Normas 10, 13, 14, 15 y 17`.
- **Entidades DBML:** `trabajo_merito`, `coautor_trabajo_merito`, `inscripcion_concurso` (enums `enfoque_metodologico`, `estado_trabajo_merito`, `estado_inscripcion_concurso`).

**Historia de usuario:** Como **miembro del jurado de oposición (incluido el Profesor-Tutor)**, quiero verificar el enfoque metodológico, el ajuste a normas APA y la ausencia de causales de exclusión del `Art. 17 del RCO`, para admitir a defensa únicamente trabajos originales y conformes antes del acto público.

**Criterios de aceptación:**

1. **Dado** un jurado `OPOSICION_RCO` constituido, **cuando** los tres integrantes acceden al trabajo (`jurado:acceder_trabajo` u `oposicion:integrar_jurado_nato` para el Tutor) —actualizando `trabajo_merito.estado` a `EN_REVISION` (`estado_trabajo_merito.EN_REVISION`)— y ejecutan `oposicion:verificar_admisibilidad`, **entonces** revisan el informe preliminar de `VERIFICADOR_DE_RECAUDOS` y registran su validación humana sobre originalidad, aporte académico y pertinencia al área o interés universitario (`RCO Arts. 10 y 13.1–13.2`; `ICO Norma 13 b)`), `trabajo_merito.enfoque` (`DOCUMENTAL`, `CAMPO`, `EXPERIMENTAL`, `PROYECTO_FACTIBLE` o `MIXTO_OTRO`, parametrización SIGMA sobre `RCO Art. 14` / `ICO Norma 14`) y `cumple_normas_apa` (`RCO Art. 15`).
2. **Dado** la constatación humana por el jurado de cualquiera de las tres exclusiones del `RCO Art. 17` (producto de proyecto exigido por la Institución sin carácter derivado, trabajo en coautoría sin deslinde preciso de participación o reproducción total o parcial de trabajos dados a la publicidad, aunque esta sea limitada), **cuando** el jurado asienta la inadmisión previa, **entonces** el sistema cambia `trabajo_merito.estado` a `INADMITIDO_ADMISIBILIDAD` y transiciona `inscripcion_concurso.estado` a `INADMITIDA_ADMISIBILIDAD` (`estado_inscripcion_concurso.INADMITIDA_ADMISIBILIDAD` en `D09`), cerrando la inscripción sin generar veredicto de defensa ni disparar el flujo de reprobación del `Art. 24`.
3. **Dado** un trabajo que supera la verificación previa sin exclusiones, **cuando** el jurado confirma la admisibilidad, **entonces** habilita la programación de la defensa pública o la formulación de mejoras previas.

#### HU-OPO-12 · Fijación de defensa, sugerencia de mejoras previas (`1 mes`) y defensa pública (`<= 45 min`)

- **Actores:** Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Jurado evaluador (`ROLE_JURADO`), Profesor-Tutor (`ROLE_PROFESOR_TUTOR`), Profesor contratado (`ROLE_PROFESOR_CONTRATADO`) y Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`).
- **Permisos:** `oposicion:fijar_defensa` `[extensión operativa]`, `oposicion:sugerir_mejoras`, `oposicion:cargar_mejoras`, `oposicion:defender_trabajo`, `jurado:evaluar_defensa`, `oposicion:integrar_jurado_nato` *(equivalencia ABAC en `OPOSICION_RCO` para `ROLE_PROFESOR_TUTOR` conforme a `sigma-roles-y-permisos.md §2`)*.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RCO Arts. 3 y 18`; `ICO Normas 3, 18 y Pasos 11–12`; `RPA Art. 41` (y `Art. 61` `[extensión operativa]`).
- **Entidades DBML:** `devolucion_mejora`, `trabajo_merito`, `defensa`, `inscripcion_concurso`, `plazo_tramite` (enum `estado_defensa`).

**Historia de usuario:** Como **Presidente y jurado de oposición**, quiero fijar la defensa pública dentro del cronograma del CAD, permitir sugerencias de mejora previas con reprogramación a un mes y conducir la presentación escrita y exposición oral resumida de hasta `45` minutos, para evaluar la idoneidad académica del concursante en acto abierto.

**Criterios de aceptación:**

1. **Dado** un trabajo admitido en `OPOSICION_RCO`, **cuando** el jurado decide sugerir mejoras antes del veredicto (`oposicion:sugerir_mejoras` u `oposicion:integrar_jurado_nato`, `RPA Art. 41`), **entonces** registra las observaciones en `devolucion_mejora`, pasa `trabajo_merito.estado` a `DEVUELTO_PARA_MEJORAS` e `inscripcion_concurso.estado` a `DEVUELTA_PARA_MEJORAS` (`estado_inscripcion_concurso.DEVUELTA_PARA_MEJORAS` en `D09`), habilita la carga corregida por el aspirante (`oposicion:cargar_mejoras`) y `GESTOR_DE_PLAZOS` crea el plazo de `1` mes (`unidad_plazo = MESES`) para que el Presidente reprograme la defensa pública (`oposicion:fijar_defensa`), transicionando a `DEFENSA_CONVOCADA`.
2. **Dado** un trabajo listo para sustanciación, **cuando** `ROLE_PRESIDENTE_JURADO` ejecuta `oposicion:fijar_defensa` dentro del cronograma departamental, **entonces** crea `defensa` en estado `CONVOCADA`, pasa `inscripcion_concurso.estado` a `DEFENSA_CONVOCADA` y despacha `CONVOCATORIA_A_DEFENSA`; ante inasistencia justificada (`RCO Art. 21`) o fuerza mayor, el Presidente puede actualizar `defensa.estado` a `DIFERIDA` (reprogramando) o `SUSPENDIDA` (con motivación escrita).
3. **Dado** el acto público en curso con asistencia plena de los `3` miembros (incluido el Profesor-Tutor), **cuando** el concursante realiza su presentación escrita y exposición oral resumida (`oposicion:defender_trabajo`) y el tribunal registra la evaluación (`jurado:evaluar_defensa` u `oposicion:integrar_jurado_nato`), **entonces** el sistema valida la duración oral máxima de `45` minutos (`RCO Art. 18`; `ICO Norma 18`), documenta la ronda de preguntas del jurado **y del público presente** (`ICO Paso 11`, precisando que `RCO Art. 18` no prevé fase de preguntas) junto con la evaluación según los criterios del Reglamento y Normativas (`ICO Paso 12`), marca `defensa.estado = REALIZADA` y `trabajo_merito.estado = DEFENDIDO`, y habilita inmediatamente la deliberación en un solo acto.
4. **Dado** una inscripción en `DEVUELTA_PARA_MEJORAS` cuyo término de `1` mes vence sin que el concursante cargue la versión mejorada ni solicite retiro (`plazo_tramite.estado = VENCIDO`), **cuando** `GESTOR_DE_PLAZOS` reporta el vencimiento y `ORQUESTADOR` escala la compuerta HITL `[VERIFICAR CON LA UNIVERSIDAD: consecuencia de no consignar mejoras antes del mes de defensa en oposición; valor provisional por defecto: cierre HITL hacia TRABAJO_RECHAZADO o RETIRADA bajo RCO Art. 26]`, **entonces** el sistema permite cerrar la inscripción sin dejarla atrapada indefinidamente.

---

### EP-OPO-05 · Fase 5: veredicto razonado, 4 actas, impugnación y contingencia disciplinaria

Esta épica formaliza la emisión inmediata del fallo razonado con cita expresa de artículos, la distribución de cuatro actas cuyo original recibe el Consejo Académico, la impugnación de forma en `3` días hábiles (con trazabilidad de la divergencia `RCO` frente a `ICO`) y el tratamiento no automatizado de la antinomia disciplinaria ante reprobación.

#### HU-OPO-13A · Deliberación en un solo acto, veredicto con cita obligatoria de artículos y voto salvado (`<= 3 d.h.`)

- **Actores:** Jurado evaluador (`ROLE_JURADO`), Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Profesor-Tutor (`ROLE_PROFESOR_TUTOR`) y Consejo Académico (`ROLE_CONSEJO_ACADEMICO`).
- **Permisos:** `jurado:emitir_veredicto`, `jurado:salvar_voto`, `veredicto:recibir_rechazo_voto`, `oposicion:integrar_jurado_nato` *(equivalencia ABAC en `OPOSICION_RCO` para `ROLE_PROFESOR_TUTOR` conforme a `sigma-roles-y-permisos.md §2`)*.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RCO Arts. 22, 23 y 23 PU`; `ICO Normas 22–23 y 23 Nota`.
- **Entidades DBML:** `veredicto`, `voto_jurado`, `inscripcion_concurso`.

**Historia de usuario:** Como **jurado de oposición en pleno (incluido el Profesor-Tutor)**, quiero deliberar en un solo acto por mayoría de votos, emitir un fallo razonado con cita expresa de artículos y consignar votos salvados dentro de `3` días hábiles ante el Consejo Académico, para documentar con validez jurídica la aprobación o rechazo del concurso.

**Criterios de aceptación:**

1. **Dado** una defensa de oposición en estado `REALIZADA`, **cuando** los `3` miembros principales (incluido el Tutor mediante `oposicion:integrar_jurado_nato`) registran su voto en `voto_jurado` (`jurado:emitir_veredicto`), **entonces** el sistema exige `razonamiento` escrito y `articulos_normativos_citados` obligatorios **tanto en veredicto `APROBADO` como en `RECHAZADO`** (`RCO Art. 22`; `ICO Norma 22`, validados por `fn_validate_veredicto_oposicion_citas` en `D09`), persiste `APROBADO` o `RECHAZADO` en `veredicto.resultado` y documenta la variante léxica entre `RCO Arts. 22 y 24` («Aprobado» / «Reprobado») e `ICO Normas 22, 24 y Paso 13` («Aprobado» / «Rechazado») conforme a `jurado.regimen = OPOSICION_RCO`.
2. **Dado** un voto disidente de alguno de los `3` jurados, **cuando** registra `voto_salvado = true` en el acta y consigna su voto salvado razonado por escrito (`jurado:salvar_voto` u `oposicion:integrar_jurado_nato`) dentro de `3 DIAS_HABILES` posteriores a la defensa (`RCO Art. 23 PU`; `ICO Norma 23 Nota`; `voto_jurado`, `ck_voto_salvado_motivado`), **entonces** el sistema lo consigna ante `ROLE_CONSEJO_ACADEMICO` (`veredicto:recibir_rechazo_voto`).

#### HU-OPO-13B · Emisión y distribución de las 4 actas del veredicto (`RCO Art. 23` / `ICO Paso 13`)

- **Actores:** Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`), Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`), Profesor contratado (`ROLE_PROFESOR_CONTRATADO`) y Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`).
- **Permisos:** `oposicion:remitir_expediente_vra`, `veredicto:recibir_rechazo_voto`, `oposicion:recibir_acta_deposito`, `oposicion:consultar_veredicto`.
- **Agentes de apoyo:** `NOTIFICADOR`.
- **Base normativa:** `RCO Arts. 23 y 25`; `ICO Norma 23 y Pasos 13–14`.
- **Entidades DBML:** `veredicto`, `distribucion_acta_veredicto`, `inscripcion_concurso`.

**Historia de usuario:** Como **Presidente del jurado**, quiero emitir y distribuir el acta del veredicto en original y tres copias a las instancias reglamentarias y notificar el resultado, para habilitar de inmediato la remisión al Vicerrectorado Académico (en aprobación) o el lapso de impugnación (en rechazo).

**Criterios de aceptación:**

1. **Dado** el fallo emitido y el acta levantada con los pormenores del acto (`RCO Art. 23`), **cuando** `ROLE_PRESIDENTE_JURADO` ejecuta la distribución (`oposicion:remitir_expediente_vra`, `ICO Paso 13`), **entonces** el sistema crea exactamente `4` asientos en `distribucion_acta_veredicto` (garantizando un único `es_original = true` por veredicto mediante índice único parcial en PostgreSQL 15+): **original** para `CONSEJO_ACADEMICO` (`veredicto:recibir_rechazo_voto`, habilitando su tránsito inmediato al VRA en `ICO Paso 14` / `RCO Art. 25`), primera copia para `DEPARTAMENTO_ACADEMICO` (`oposicion:recibir_acta_deposito`), copia para `ASPIRANTE` (`oposicion:consultar_veredicto`) y copia para `PRESIDENTE_JURADO`.
2. **Dado** un fallo `APROBADO`, **cuando** se cierra la emisión y distribución del acta, **entonces** `inscripcion_concurso.estado` cambia a `TRABAJO_APROBADO`, habilitando de inmediato tanto la remisión del acta y recaudos al VRA y la Comisión Clasificadora (`RCO Art. 25`; `ICO Pasos 14–16`, `HU-OPO-16B`) como el registro paralelo del depósito de ejemplares (`RCO Art. 16`, `HU-OPO-15`).

#### HU-OPO-14 · Impugnación de forma (`<= 3 d.h.`), divergencia de órgano receptor y alerta de antinomia por reprobación

- **Actores:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`), Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`) y Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`).
- **Permisos:** `oposicion:apelar_forma`, `veredicto:resolver_impugnacion`, `oposicion:recibir_impugnacion`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RCO Arts. 22 PU y 24`; `ICO Norma 22 Nota y Norma 24`; `RPA Arts. 43, 44, 169.11 y 170.9`.
- **Entidades DBML:** `impugnacion_veredicto`, `inscripcion_concurso`, `decision_instancia`, `falta_disciplinaria`, `sancion_disciplinaria`, `evidencia_normativa_ejecucion`.

**Historia de usuario:** Como **aspirante reprobado en oposición**, quiero interponer reclamo escrito por vicios de procedimiento o forma dentro de `3` días hábiles —con trazabilidad de la divergencia normativa sobre el órgano receptor— y que ante reprobación firme el sistema señale la antinomia disciplinaria sin aplicar sanciones automáticas, para garantizar seguridad jurídica y control humano.

**Criterios de aceptación:**

1. **Dado** un veredicto `RECHAZADO` («Reprobado» en `RCO` / «Rechazado» en `ICO`) tras el acto público, **cuando** el aspirante (`ROLE_PROFESOR_CONTRATADO` o `ROLE_AUXILIAR_ACADEMICO`) interpone recurso mediante `oposicion:apelar_forma` dentro de los `3 DIAS_HABILES` siguientes contados *"a partir del acto público de defensa"* (`RCO Art. 22 PU`), **entonces** el sistema limita el motivo a vicios de procedimiento o forma (el fondo es inapelable), cambia el estado a `EN_IMPUGNACION_VEREDICTO` y registra en `impugnacion_veredicto.criterio_normativo_aplicado` el parámetro institucional vigente (criterio provisional `RCO_ART_22`: resuelve `ROLE_CONSEJO_ACADEMICO` vía `veredicto:resolver_impugnacion`; dejando trazada la divergencia con `ICO_NORMA_22`, que solo faculta comunicar por escrito al Departamento Académico vía `ROLE_JEFE_DEPARTAMENTO` / `oposicion:recibir_impugnacion` `[VERIFICAR CON LA UNIVERSIDAD]`).
2. **Dado** una resolución `CON_LUGAR` en `impugnacion_veredicto`, **cuando** se asienta la decisión, **entonces** el sistema anula el acto viciado y repone la sustanciación; si resulta `SIN_LUGAR` o transcurren los `3 d.h.` sin recurso, el rechazo/reprobación queda firme sin habilitar segundo intento de `6` meses (exclusivo de ascenso).
3. **Dado** una reprobación o rechazo firme en Concurso de Oposición, **cuando** `AUDITOR_NORMATIVO` evalúa las consecuencias reglamentarias, **entonces** registra en `falta_disciplinaria` (estado `DETECTADA`) la alerta explícita de antinomia entre **falta grave** (`RCO Art. 24`; `RPA Arts. 43 y 170.9`, suspensión) y **falta muy grave** (`ICO Norma 24`; `RPA Arts. 44 y 169.11`, destitución con notificación a IES), **prohibiendo** generar cualquier `sancion_disciplinaria` automática hasta pronunciamiento humano competente.
4. **Dado** una inscripción cuyo trabajo de mérito resulta rechazado o reprobado de forma firme (`estado_inscripcion_concurso.TRABAJO_RECHAZADO`) `[VERIFICAR CON LA UNIVERSIDAD]`, **cuando** el sistema asienta el cierre del expediente tras decisión humana, **entonces** expone de forma obligatoria la contradicción interna de `RPA 2022` (`Arts. 43` pág. 16 y `170.9` pág. 52 = **falta grave**, suspensión de `1` período lectivo a `3` años según `Art. 172.b` pág. 53; frente a `Arts. 44` pág. 16 y `169.11` pág. 52 = **falta muy grave**, destitución según `Art. 172.a` pág. 53), advierte que `RPA 2022` eliminó la cláusula de rescisión y `4` años de `RPA 2004 Art. 43` y no regula prohibición permanente de volver a concursar, contrasta `RCO Art. 24` (**falta grave**) con `ICO Norma 24` (**falta muy grave**) y **prohíbe automatizar sanciones o inhabilitaciones** hasta pronunciamiento del Consejo Universitario.

---

### EP-OPO-06 · Fase 6: depósito paralelo, Comisión Clasificadora, sanción del CU y recursos

Esta épica completa el ingreso al escalafón ordinario articulando la remisión inmediata del expediente al VRA y la ubicación inicial por la Comisión Clasificadora (`RCO Art. 25`, `ICO Pasos 14–16`), el depósito paralelo de ejemplares en el Departamento (`RCO Art. 16` sin bloquear a la Comisión Clasificadora), la sanción definitiva del Consejo Universitario y los recursos administrativos posteriores.

#### HU-OPO-15 · Depósito paralelo de 3 ejemplares impresos y 1 digital en el Departamento tras aprobación

- **Actores:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`), Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`) y Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`).
- **Permisos:** `oposicion:depositar_ejemplares`, `oposicion:recibir_acta_deposito`.
- **Agentes de apoyo:** `NOTIFICADOR`.
- **Base normativa:** `RCO Art. 16`; `ICO Norma 16`.
- **Entidades DBML:** `deposito_trabajo_merito`, `trabajo_merito`, `inscripcion_concurso`.

**Historia de usuario:** Como **aspirante aprobado en Concurso de Oposición**, quiero entregar `3` ejemplares impresos y `1` copia en formato electrónico de mi trabajo en mi Departamento para que el **Jefe de Departamento** certifique el depósito requerido en paralelo al trámite ante la Comisión Clasificadora y previo a la resolución definitiva.

**Criterios de aceptación:**

1. **Dado** una inscripción aprobada por jurado (`TRABAJO_APROBADO` o `UBICADA_POR_COMISION`), **cuando** `ROLE_PROFESOR_CONTRATADO` o `ROLE_AUXILIAR_ACADEMICO` registra la entrega mediante `oposicion:depositar_ejemplares`, **entonces** el sistema crea el asiento en `deposito_trabajo_merito` dirigido a `JEFATURA_DEPARTAMENTO` exigiendo cantidad impresa igual a `3` y `1` copia digital (`RCO Art. 16`; `ICO Norma 16`), sin exigir el depósito paralelo en UPP propio del `Art. 70` de ascenso ni bloquear la remisión inmediata del acta al VRA y a la Comisión Clasificadora (`RCO Art. 25`; `ICO Pasos 14–16`) `[VERIFICAR CON LA UNIVERSIDAD: confirmar orden y plazo máximo del depósito Art. 16 en oposición; valor provisional por defecto: obligación paralela no bloqueante para la Comisión Clasificadora, verificable antes de sanción CU con plazo paramétrico de seguimiento de 15 días continuos]`.
2. **Dado** la entrega registrada por el aspirante, **cuando** `ROLE_JEFE_DEPARTAMENTO` valida los ejemplares mediante `oposicion:recibir_acta_deposito`, **entonces** cambia `trabajo_merito.estado` a `DEPOSITADO` (actualizando `inscripcion_concurso.estado` a `TRABAJO_DEPOSITADO` si aún no fue ubicada por la Comisión, o dejando el depósito certificado sobre `UBICADA_POR_COMISION`) y notifica al VRA y al expediente de ingreso.

#### HU-OPO-16A · Gobierno interno de la Comisión Clasificadora (presidencia y gestión del Secretario)

- **Actor principal:** Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`).
- **Permisos:** `clasificadora:presidir`, `clasificadora:gestionar_secretario`.
- **Agentes de apoyo:** `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 17 y 17 P2`.
- **Entidades DBML:** `instancia`, `integrante_instancia`, `acto_administrativo`.

**Historia de usuario:** Como **Vicerrector Académico**, quiero convocar y presidir las sesiones de la Comisión Clasificadora y designar o remover libremente a su Secretario técnico, para mantener vigente la gobernanza orgánica del órgano clasificador de ingreso.

**Criterios de aceptación:**

1. **Dado** una convocatoria de sesión ordinaria o extraordinaria de la Comisión Clasificadora, **cuando** `ROLE_VICERRECTOR_ACADEMICO` ejecuta `clasificadora:presidir` (`RPA Art. 17`), **entonces** el sistema registra la sesión de `instancia` (`tipo = COMISION_CLASIFICADORA`), valida quórum de sus integrantes vigentes en `integrante_instancia` y notifica la agenda a sus miembros.
2. **Dado** la necesidad de nombrar o sustituir al Secretario técnico de la Comisión Clasificadora, **cuando** `ROLE_VICERRECTOR_ACADEMICO` ejecuta `clasificadora:gestionar_secretario` (`RPA Art. 17 P2`), **entonces** el sistema registra el `acto_administrativo` correspondiente y actualiza `integrante_instancia` preservando el historial de designaciones.

#### HU-OPO-16B · Remisión inmediata del expediente al VRA y ubicación en categoría inicial por Comisión Clasificadora

- **Actores:** Presidente del jurado (`ROLE_PRESIDENTE_JURADO`), Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`) y Comisión Clasificadora (`ROLE_COMISION_CLASIFICADORA`).
- **Permisos:** `oposicion:remitir_expediente_vra`, `oposicion:presentar_clasificadora`, `clasificadora:evaluar_recaudos`, `clasificadora:ubicar_postveredicto`.
- **Agentes de apoyo:** `EVALUADOR_DE_ELEGIBILIDAD`, `AUDITOR_NORMATIVO`, `ORQUESTADOR`, `NOTIFICADOR` *(en Sprint 0 `CALCULADOR_DE_BAREMO` permanece diferido a Fase 2 sobre `m09`)*.
- **Base normativa:** `RPA Arts. 17, 18 b)–c), 28–33 (esp. 31 PU y 33 c) y PU) y 81 PU`; `RCO Arts. 5, 5 PU, 6 y 25`; `ICO Normas 5 y Nota, 6, 25 y Pasos 13–16`.
- **Entidades DBML:** `inscripcion_concurso`, `jurado`, `regla_ingreso_escalafon`, `evaluacion_elegibilidad`, `titulo_academico`, `decision_instancia`, `acto_administrativo`, `solicitud_intervencion_humana`.

**Historia de usuario:** Como **Presidente del jurado, Vicerrector Académico y Comisión Clasificadora**, quiero remitir de inmediato el acta aprobatoria y los recaudos del ganador al VRA, analizar sus credenciales con evaluación normativa y dictaminar su categoría inicial de ingreso sin quedar bloqueados por el depósito físico de ejemplares, para elevar oportunamente la ubicación al Consejo Universitario.

**Criterios de aceptación:**

1. **Dado** un trabajo aprobado por el jurado (`TRABAJO_APROBADO` o `TRABAJO_DEPOSITADO`, sin condicionar la remisión al depósito del `RCO Art. 16`), **cuando** `ROLE_PRESIDENTE_JURADO` remite el expediente al VRA (`oposicion:remitir_expediente_vra`, `jurado.fecha_remision_expediente_vra`, `RCO Art. 25`) articulando el tránsito del acta original consignada ante el CA (`ICO Paso 13`) hacia el despacho del VRA (`ICO Paso 14`), **entonces** `ROLE_VICERRECTOR_ACADEMICO` presenta de inmediato el acta original y los recaudos ante la Comisión Clasificadora (`oposicion:presentar_clasificadora`, `ICO Paso 14`).
2. **Dado** el expediente sometido a la Comisión, **cuando** `EVALUADOR_DE_ELEGIBILIDAD` contrasta títulos, equivalencias y años de servicio útil contra `regla_ingreso_escalafon` y `evaluacion_elegibilidad` y `ROLE_COMISION_CLASIFICADORA` revisa los recaudos (`clasificadora:evaluar_recaudos`, `RPA Art. 18 b)`), **entonces** la decisión final permanece bloqueada hasta confirmación humana en compuerta HITL (sin invocar ni escribir en `puntaje_baremo`, tabla exclusiva de `candidatura` en el subsistema hermano administrativo `m09`).
3. **Dado** la votación de `ROLE_COMISION_CLASIFICADORA` (`clasificadora:ubicar_postveredicto`, `ICO Pasos 15–16`), **cuando** determina la ubicación en escalafón (`UBICACION_EN_ESCALAFON`), **entonces** el sistema permite únicamente las categorías `Instructor`, `Asistente` o `Agregado`: para `Agregado` valida conforme a `RCO Art. 6` / `ICO Norma 6` título de Maestría o grado equivalente de universidad autorizada por el CNU o internacional de reconocido prestigio y `>= 6` años a `DE`/`TC` en Universidades Nacionales Públicas o Privadas / IES, mientras `AUDITOR_NORMATIVO` deja constancia del contraste con `RPA 2022 Art. 33 c) y PU` (que admite además Especialización con trabajo de grado, exige `>= 6` años en categoría III con mínimo `4` en UNEG o `6` años en categoría II en UNEG y reconoce equivalencia para `MT`/`TCV`); **bloquea** asignar `Asociado` o `Titular` por concurso (`RCO Art. 5 PU`; `ICO Norma 5 Nota`; `RPA Art. 31 PU`), limita a `Instructor` si el ganador es `AUXILIAR_ACADEMICO` (`RPA Art. 81 PU`) y remite la comunicación al VRA cambiando el estado a `UBICADA_POR_COMISION`.

#### HU-OPO-17 · Elevación al CU, sanción del ingreso, cierre de concurso multi-plaza y casos no previstos

- **Actores:** Vicerrector Académico (`ROLE_VICERRECTOR_ACADEMICO`), Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`) y Rector (`ROLE_RECTOR`).
- **Permisos:** `oposicion:elevar_cu`, `oposicion:sancionar_nombrar`, `reglamento:resolver_no_previsto`, `academico:refrendar_resolucion` `[extensión operativa]`.
- **Agentes de apoyo:** `ORQUESTADOR`, `AUDITOR_NORMATIVO`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 18 c), 42 y PU y 201`; `RCO Arts. 16, 25, 25 PU y 26`; `ICO Normas 25 Nota, 26 y Pasos 17–18`.
- **Entidades DBML:** `inscripcion_concurso`, `concurso_oposicion`, `decision_instancia`, `acto_administrativo`, `academico_ordinario`, `historial_categoria` (enum `modalidad_ingreso_escalafon`).

**Historia de usuario:** Como **Vicerrector Académico y Consejo Universitario**, quiero elevar el acta veredicto junto con la ubicación de la Comisión Clasificadora, sancionar definitivamente cada nombramiento como Personal Académico Ordinario —cerrando la convocatoria únicamente cuando concluyan todas las inscripciones o plazas— y resolver cualquier caso no previsto, para formalizar el ingreso con trazabilidad exacta de su vigencia.

**Criterios de aceptación:**

1. **Dado** una inscripción en estado `UBICADA_POR_COMISION`, **cuando** `ROLE_VICERRECTOR_ACADEMICO` eleva el expediente completo (acta veredicto, dictamen de ubicación y estado del depósito paralelo del `RCO Art. 16`) al **Consejo Universitario** mediante `oposicion:elevar_cu` (`RCO Art. 25`; `ICO Paso 17`), **entonces** el sistema crea la compuerta HITL final para `ROLE_CONSEJO_UNIVERSITARIO` y `AUDITOR_NORMATIVO` deja constancia visible de la divergencia respecto a `ICO Norma 26` (que menciona presentación ante Consejo Académico y Consejo Universitario, habilitable como conocimiento informativo al CA sin duplicar sanción).
2. **Dado** la sanción favorable de `ROLE_CONSEJO_UNIVERSITARIO` (`oposicion:sancionar_nombrar`, `ICO Paso 18`), **cuando** se emite la `RESOLUCION` de nombramiento y se habilita el refrendo ejecutivo de `ROLE_RECTOR` (`academico:refrendar_resolucion`, sujeto al parámetro institucional de efecto previo/posterior `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: compuerta obligatoria previa a activación definitiva de historial_categoria]`), **entonces** el sistema cambia `inscripcion_concurso.estado` a `INGRESO_SANCIONADO`, migra el perfil a `academico_ordinario` (`ROLE_PROFESOR_ORDINARIO`, `modalidad_ingreso = CONCURSO_OPOSICION`), crea el primer tramo en `historial_categoria` con `historial_categoria.via = INGRESO`, y **únicamente** actualiza `concurso_oposicion.estado` a `CONCLUIDO` cuando **todas** las inscripciones activas del concurso hayan alcanzado un estado terminal (con `>= 1` en `INGRESO_SANCIONADO`) o cuando se hayan cubierto íntegramente todas las vacantes de `concurso_oposicion.numero_cargos` sin dejar inscripciones pendientes huérfanas.
3. **Dado** la tensión reglamentaria sobre la fecha exacta de ingreso al escalafón (`RPA Art. 42 PU` e `ICO Norma 25 Nota`: fecha de cumplimiento de todos los requisitos; frente a `RCO Art. 25 PU`: fecha de aprobación de la defensa condicionada al cumplimiento), **cuando** se asienta el nombramiento, **entonces** SIGMA persiste ambos hitos (`fecha_cumplimiento_requisitos` y fecha de defensa aprobatoria) y `AUDITOR_NORMATIVO` deja constancia visible de la diferencia jurídica para criterio del CU.
4. **Dado** un supuesto no contemplado expresamente en el `RCO` o en el `RPA`, **cuando** el caso se somete al CU, **entonces** `ROLE_CONSEJO_UNIVERSITARIO` puede registrar una decisión `RESOLUCION_CASO_NO_PREVISTO` (`reglamento:resolver_no_previsto`, `RCO Art. 26`; `RPA Art. 201`) con trazabilidad en el expediente.

#### HU-OPO-18 · Recurso contra la Comisión Clasificadora ante el CU y revocatoria de nombramiento irregular (`<= 20 d.c.`)

- **Actores:** Profesor contratado (`ROLE_PROFESOR_CONTRATADO`), Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`), Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`) y Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`).
- **Permisos:** `clasificadora:recurrir_cu`, `clasificadora:resolver_recurso`, `ingreso:solicitar_revocatoria`, `ingreso:procesar_revocatoria` `[extensión operativa]`, `ingreso:revocar_nombramiento` `[extensión operativa]`.
- **Agentes de apoyo:** `GESTOR_DE_PLAZOS`, `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 18 PU, 42 y 93.4`.
- **Entidades DBML:** `decision_instancia`, `acto_administrativo`, `historial_categoria`, `plazo_tramite`, `evento_tramite`.

**Historia de usuario:** Como **ganador clasificado o profesor ordinario**, quiero recurrir ante el Consejo Universitario la ubicación asignada por la Comisión Clasificadora o solicitar en `20` días continuos la revocatoria de un nombramiento de ingreso irregular para sustanciación por el CA y decisión definitiva del CU, para proteger la legalidad del escalafón universitario.

**Criterios de aceptación:**

1. **Dado** un dictamen de ubicación emitido por la Comisión Clasificadora, **cuando** el aspirante o docente ordinario interpone recurso mediante `clasificadora:recurrir_cu` (`RPA Art. 18 PU`), **entonces** el sistema eleva el expediente al CU y `ROLE_CONSEJO_UNIVERSITARIO` decide en última instancia institucional (`clasificadora:resolver_recurso`), actualizando `historial_categoria` si modifica la ubicación.
2. **Dado** la publicación oficial de un nombramiento de ingreso al escalafón, **cuando** un `ROLE_PROFESOR_ORDINARIO` solicita su revocatoria mediante `ingreso:solicitar_revocatoria` dentro de los `20 DIAS_CONTINUOS` siguientes (`RPA Art. 93.4`), **entonces** `GESTOR_DE_PLAZOS` verifica vigencia del término, bloquea peticiones extemporáneas y enruta la sustanciación técnica a `ROLE_CONSEJO_ACADEMICO` (`ingreso:procesar_revocatoria` `[extensión operativa]`), quien eleva el expediente sustanciado al **`ROLE_CONSEJO_UNIVERSITARIO`** para que dicte la resolución definitiva de revocatoria o confirmación del nombramiento que emitió (`ingreso:revocar_nombramiento` `[extensión operativa]`, `RPA Arts. 42 y 93.4`).

---

### EP-OPO-07 · Vías complementarias de ingreso ordinario y frontera disciplinaria externa

Esta épica completa la cobertura de los roles académicos de [sigma-roles-y-permisos.md](./sigma-roles-y-permisos.md) cubriendo las vías de ingreso ordinario alternativas al Concurso de Oposición (traslado, prestación simultánea de servicios, reincorporación, mención honorífica y clasificación de personal libre) y la integración de frontera externa del régimen disciplinario (`RPA Cap. XIII`).

#### HU-OPO-19 · Traslado o prestación simultánea desde otra Universidad Nacional, reincorporación, mención honorífica y clasificación de libres

- **Actores:** Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Comisión Clasificadora (`ROLE_COMISION_CLASIFICADORA`), Consejo Académico (`ROLE_CONSEJO_ACADEMICO`) y Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`).
- **Permisos:** `escalafon:solicitar_traslado`, `clasificadora:opinar_traslados` `[extensión operativa]`, `clasificadora:clasificar_libres`, `escalafon:aprobar_traslado`, `escalafon:sancionar_traslado`.
- **Agentes de apoyo:** `VERIFICADOR_DE_RECAUDOS`, `AUDITOR_NORMATIVO`, `ORQUESTADOR`.
- **Base normativa:** `RPA Arts. 29 b)–c), 30, 31 PU, 32 b), 34, 35 y 73 PU`.
- **Entidades DBML:** `academico_ordinario`, `institucion_educativa`, `recaudo_tramite`, `decision_instancia`, `historial_categoria` (enums `modalidad_ingreso_escalafon`, `via_cambio_categoria`, `tipo_institucion_educativa`).

**Historia de usuario:** Como **Profesor ordinario, Comisión Clasificadora, Consejo Académico y Consejo Universitario**, quiero tramitar solicitudes de traslado o prestación simultánea de servicios desde otra Universidad Nacional con sus `6` recaudos taxativos, reincorporaciones, ingresos por mención honorífica y clasificación de investigadores o docentes libres, para cubrir todas las modalidades de acceso previstas en el RPA sin mezclarlas con el Concurso de Oposición.

**Criterios de aceptación:**

1. **Dado** un profesor ordinario proveniente de otra **Universidad Nacional** (`institucion_educativa.tipo = NACIONAL_PUBLICA`) que ingresa **a requerimiento de la Universidad** por traslado (`academico_ordinario.modalidad_ingreso = TRASLADO`, `RPA Art. 35`) o **prestación simultánea de servicios** (`academico_ordinario.modalidad_ingreso = PRESTACION_SIMULTANEA`, `RPA Art. 30`), **cuando** consigna ante el Consejo Académico (`escalafon:solicitar_traslado`) los `6` recaudos taxativos del `RPA Art. 35` —(1) título universitario original o copia certificada, (2) copias de títulos, diplomados o certificados de postgrado, (3) currículum vitae y credenciales justificativas, (4) certificación de la Secretaría de la universidad de origen indicando funciones, cargos, categoría, títulos de trabajos de ascenso, veredictos y antigüedad, (5) copia de los trabajos de ascenso y veredictos de jurados, y (6) constancia de conducta, responsabilidad y rendimiento expedida por las unidades académicas donde prestó servicios—, **entonces** `VERIFICADOR_DE_RECAUDOS` verifica los `6` soportes, `ROLE_COMISION_CLASIFICADORA` puede emitir dictamen técnico (`clasificadora:opinar_traslados`), `ROLE_CONSEJO_ACADEMICO` aprueba (`escalafon:aprobar_traslado`) y `ROLE_CONSEJO_UNIVERSITARIO` sanciona (`escalafon:sancionar_traslado`), conservando íntegramente su categoría previa (incluso si corresponde a `Asociado` o `Titular`, `RPA Art. 31 PU`), **tiempo de dedicación y años de servicios** (`RPA Art. 30`).
2. **Dado** una solicitud de reincorporación (`academico_ordinario.modalidad_ingreso = REINCORPORACION`, `RPA Art. 34`) tramitada **a requerimiento de la Universidad**, **cuando** el sistema valida la trayectoria previa del ex-ordinario, **entonces** exige haber egresado con categoría `>= Asistente` (`RPA Art. 32 b)`) y acreditar el cumplimiento de los **requisitos vigentes establecidos en el reglamento para esa categoría** (`RPA Art. 34`).
3. **Dado** un ingreso directo a requerimiento institucional por `MAGNA_CUM_LAUDE` o `SUMMA_CUM_LAUDE` egresado del Sistema Nacional de Universidades (`academico_ordinario.modalidad_ingreso = MENCION_HONORIFICA`, `RPA Art. 29 c)`), **cuando** el CU lo sanciona (`escalafon:sancionar_traslado`), **entonces** el sistema asigna categoría `Instructor` con dedicación mínima `TC` (`TC` o `DE`).
4. **Dado** la incorporación de un `INVESTIGADOR_LIBRE` o `DOCENTE_LIBRE` (`RPA Art. 73 PU`), **cuando** `ROLE_COMISION_CLASIFICADORA` ejecuta `clasificadora:clasificar_libres`, **entonces** registra la categoría equivalente en su expediente sin integrarlo a `academico_ordinario`.

#### HU-OPO-20A · Denuncia de faltas leves, aviso previo a todo el personal académico y sanción o escalamiento rectoral

- **Actores:** Jefe de Área (`ROLE_JEFE_AREA`), Jefe de Departamento (`ROLE_JEFE_DEPARTAMENTO`), Coordinador de Proyecto de Carrera (`ROLE_COORD_PROYECTO_CARRERA`), Profesor ordinario (`ROLE_PROFESOR_ORDINARIO`), Profesor contratado (`ROLE_PROFESOR_CONTRATADO`), Auxiliar académico (`ROLE_AUXILIAR_ACADEMICO`) y Rector (`ROLE_RECTOR`).
- **Permisos:** `disciplina:reportar_falta_leve`, `disciplina:recibir_aviso_previo`, `disciplina:sancionar_leve`.
- **Agentes de apoyo:** `NOTIFICADOR`.
- **Base normativa:** `RPA Arts. 43, 44, 80, 93.7, 171, 172 c) y 178 y PU`.
- **Entidades DBML:** `falta_disciplinaria`, `sancion_disciplinaria`, `acto_administrativo`, `notificacion`.

**Historia de usuario:** Como **autoridad de área, departamento o proyecto de carrera** y **Rector**, quiero denunciar faltas leves garantizando el aviso previo a todo miembro del personal académico (ordinario, contratado o auxiliar académico), y aplicar amonestación o escalar a expediente formal si amerita sanción mayor, para asegurar el debido proceso desde la primera instancia.

**Criterios de aceptación:**

1. **Dado** una falta leve ocurrida en área, departamento o proyecto de carrera, **cuando** `ROLE_JEFE_AREA`, `ROLE_JEFE_DEPARTAMENTO` o `ROLE_COORD_PROYECTO_CARRERA` remite denuncia documentada al Rector (`disciplina:reportar_falta_leve`, `RPA Art. 178`), **entonces** el sistema garantiza el derecho de aviso previo (`disciplina:recibir_aviso_previo`, `RPA Arts. 80 y 93.7`) al investigado —ya sea `ROLE_PROFESOR_ORDINARIO`, `ROLE_PROFESOR_CONTRATADO` o `ROLE_AUXILIAR_ACADEMICO`— antes de sustanciar el expediente.
2. **Dado** la denuncia recibida y el plazo de `3` días para descargos del investigado, **cuando** `ROLE_RECTOR` decide dentro de `3 d.h.` mediante `disciplina:sancionar_leve`, **entonces** registra amonestación verbal o escrita (`tipo_sancion`, con trazabilidad de recursos de reconsideración y apelación ante el Consejo de Apelaciones según `Art. 178`) o escala el caso a apertura formal (`HU-OPO-20B`) si amerita una sanción superior (`Art. 178 PU`).

#### HU-OPO-20B · Apertura formal de averiguación, separación cautelar y frontera externa del sumario (`EN_INSTRUCCION`)

- **Actores:** Rector (`ROLE_RECTOR`), Consejo Universitario (`ROLE_CONSEJO_UNIVERSITARIO`), Instructor de averiguación (`ROLE_INSTRUCTOR_AVERIGUACION`), Consultoría Jurídica (`ROLE_CONSULTORIA_JURIDICA`) y Dirección de Personal (`ROLE_DIRECCION_PERSONAL`).
- **Permisos:** `disciplina:ordenar_apertura`, `disciplina:designar_instructor`, `disciplina:solicitar_separacion`, `disciplina:acordar_separacion`, `disciplina:sustanciar_sumario`, `disciplina:formular_cargos`, `disciplina:evacuar_pruebas`, `disciplina:proponer_responsabilidad`, `disciplina:cooperar_instruccion`, `disciplina:emitir_informe_legal`, `disciplina:custodiar_domicilio_sancion`.
- **Agentes de apoyo:** `AUDITOR_NORMATIVO`.
- **Base normativa:** `RPA Arts. 174, 179–185, 189, 192 y 193`; `LOPA`.
- **Entidades DBML:** `falta_disciplinaria`, `persona_direccion`, `acto_administrativo`.

**Historia de usuario:** Como **Rector, Consejo Universitario, Instructor de averiguación, Consultoría Jurídica y Dirección de Personal**, quiero registrar la apertura formal de averiguación, la separación cautelar y los hitos externos del sumario disciplinario sin automatizar el procedimiento sancionatorio, para mantener trazabilidad normativa hasta el informe legal preceptivo.

**Criterios de aceptación:**

1. **Dado** una falta grave o muy grave detectada o denunciada (`PERMANENCIA_MAYOR_AL_DOBLE`, `INDICE_ACADEMICO_INSUFICIENTE`, `RECHAZO_TRABAJO_ASCENSO` o reprobación de oposición) no prescrita (`1` año desde la denuncia formal, o imprescriptible si afecta el patrimonio nacional, `Art. 174 y PU`), **cuando** `ROLE_RECTOR` ordena apertura (`<= 15 d.h.`, `disciplina:ordenar_apertura`) y designa a un Instructor de designación irrenunciable (`disciplina:designar_instructor`, `Arts. 179–180`, sujeto a inhibición o recusación según `LOPA` conforme a `Art. 180 PU`), **entonces** el expediente pasa a estado `EN_INSTRUCCION` (frontera externa) y permite gestionar separación cautelar solicitada al CU (`disciplina:solicitar_separacion` / `disciplina:acordar_separacion`, obligatoria también ante **auto de detención**, `Art. 189`).
2. **Dado** un expediente en `EN_INSTRUCCION`, **cuando** `ROLE_INSTRUCTOR_AVERIGUACION` registra los hitos externos (`disciplina:sustanciar_sumario`: `30 d.h.` prorrogables una sola vez; `disciplina:formular_cargos`: `8 d.h.` o `3` carteles en `15 d.h.` usando el domicilio principal en `persona_direccion` provisto por `ROLE_DIRECCION_PERSONAL` vía `disciplina:custodiar_domicilio_sancion`, `Arts. 192–193`; `disciplina:evacuar_pruebas`: apertura automática ante silencio en `8 d.h.` según `Art. 182`, pruebas `8 d.h.` prorrogables una vez según `Art. 184`; `disciplina:proponer_responsabilidad`: `<= 10 d.h.`) y `ROLE_CONSULTORIA_JURIDICA` acompaña la instrucción (`disciplina:cooperar_instruccion`) y emite el informe jurídico preceptivo (`<= 15 d.h.`, `disciplina:emitir_informe_legal`, `Art. 185`), **entonces** SIGMA asienta únicamente hitos y actos administrativos sin automatizar diligencias probatorias ni fallos.

#### HU-OPO-20C · Sanción de faltas graves o muy graves, reconsideración rectoral y apelación ante el Consejo de Apelaciones

- **Actores:** Rector (`ROLE_RECTOR`) y Consejo de Apelaciones (`ROLE_CONSEJO_APELACIONES`).
- **Permisos:** `disciplina:sancionar_grave`, `disciplina:decidir_reconsideracion`, `disciplina:recibir_apelacion`, `disciplina:resolver_apelacion`.
- **Agentes de apoyo:** `AUDITOR_NORMATIVO`.
- **Base normativa:** `RPA Arts. 172 a)–b), 177, 178, 186–188, 190 y 191`; `LOPA`.
- **Entidades DBML:** `falta_disciplinaria`, `sancion_disciplinaria`, `acto_administrativo`.

**Historia de usuario:** Como **Rector** y **Consejo de Apelaciones**, quiero registrar la resolución sancionatoria por falta grave o muy grave, decidir la reconsideración sin efectos suspensivos y resolver el recurso de apelación ante el órgano autónomo competente, para agotar la vía administrativa con pleno control humano.

**Criterios de aceptación:**

1. **Dado** el informe jurídico recibido de Consultoría Jurídica, **cuando** `ROLE_RECTOR` asienta la sanción (`<= 15 d.h.`, `disciplina:sancionar_grave`, `Art. 186`) y, de interponerse reconsideración (`15` días para interponer y `15 d.h.` para decidir, `disciplina:decidir_reconsideracion`, sin suspender la ejecución inmediata conforme a `Art. 187`/`LOPA`, `Arts. 186–187, 190`), **entonces** el sistema registra la resolución firme o en trámite de recurso en `sancion_disciplinaria`.
2. **Dado** la notificación de improcedencia de la reconsideración (o sanción leve apelada del `Art. 178`), **cuando** el interesado apela dentro de los `5` días hábiles siguientes (`RPA Art. 191`) ante `ROLE_CONSEJO_APELACIONES` (`disciplina:recibir_apelacion`, órgano autónomo distinto del CU), **entonces** `ROLE_CONSEJO_APELACIONES` registra la confirmación, modificación o revocación definitiva (`disciplina:resolver_apelacion`, `Arts. 178 y 188`) conforme a su reglamento respectivo.

#### HU-OPO-20D · Archivo de resoluciones, prescripción/desestimación, efectos escalafonarios y alertas del Capítulo XIII

- **Actores:** Dirección de Personal (`ROLE_DIRECCION_PERSONAL`) y Consejo de Apelaciones (`ROLE_CONSEJO_APELACIONES`).
- **Permisos:** `disciplina:custodiar_domicilio_sancion`, `disciplina:archivar_copia_sancion`.
- **Agentes de apoyo:** `CALCULADOR_DE_ANTIGUEDAD` (lee `sancion_disciplinaria` firme), `AUDITOR_NORMATIVO`.
- **Base normativa:** `RPA Arts. 172 a)–b), P1–P2, 173 PU, 174 y PU y 196`.
- **Entidades DBML:** `falta_disciplinaria`, `sancion_disciplinaria`, `acto_administrativo` (enums `estado_expediente_disciplinario`, `tipo_sancion`).

**Historia de usuario:** Como **Dirección de Personal** y **Consejo de Apelaciones**, quiero archivar copias de resoluciones sancionatorias, cerrar expedientes como sancionados, desestimados o prescritos y reflejar los efectos firmes en el cómputo de antigüedad y notificaciones a otras IES, para preservar la integridad del escalafón y la seguridad jurídica.

**Criterios de aceptación:**

1. **Dado** una resolución definitiva recaída en un expediente disciplinario, **cuando** `ROLE_DIRECCION_PERSONAL` archiva la resolución y remite copia al Consejo de Apelaciones (`disciplina:custodiar_domicilio_sancion`, `Art. 196`) y `ROLE_CONSEJO_APELACIONES` acusa archivo (`disciplina:archivar_copia_sancion`, `Art. 196`), **entonces** el sistema actualiza `falta_disciplinaria.estado_expediente` al estado terminal correspondiente: `SANCIONADA` (con sanción firme), `DESESTIMADA` (absolución o archivo motivado sin sanción) o `PRESCRITA` (cuando transcurrió `> 1` año desde la denuncia formal sin afectación al patrimonio nacional, `Art. 174`).
2. **Dado** un registro firme en `sancion_disciplinaria`, **cuando** es `SUSPENSION` (`1` período lectivo a `3` años), **entonces** `CALCULADOR_DE_ANTIGUEDAD` descuenta el período suspendido del escalafón e inhabilita al docente para cargos directivos, administrativos y de cogobierno (`Art. 172 b) y P2`); si es `DESTITUCION`, marca la notificación obligatoria a las demás IES del país (`Art. 172 a) y P1`); y si el investigado renuncia, nunca interrumpe el expediente y ordena remitir comunicación a las demás IES con el proceso y la decisión (`Art. 173 PU`).
3. **Dado** el tratamiento de expedientes bajo el `Capítulo XIII del RPA 2022` `[VERIFICAR CON LA UNIVERSIDAD: valor provisional por defecto: exponer advertencias informativas sin automatizar sanciones hasta aclaración reglamentaria del CU]`, **cuando** `AUDITOR_NORMATIVO` muestra la alerta HITL asociada a faltas y recursos, **entonces** explicita sin automatizar sanciones las contradicciones y remisiones erróneas internas del capítulo: (a) discrepancia de plazo de descargos entre `Art. 178` (`3` días) y `Art. 182` (`8 d.h.`); (b) remisión errónea del `Art. 182` al `"Art. 188"` cuando el lapso de pruebas corresponde al `Art. 184`; (c) remisión del `Art. 196` al `"PU del Art. 174"` con alcance ambiguo; y (d) divergencia competencial y procedimental entre el `Art. 188` y los `Arts. 190–191` sobre reconsideración y apelación.

---

## Matriz comparativa de invariantes críticas (Ascenso frente a Oposición)

Esta tabla sintetiza las diferencias normativas deterministas que las pruebas automatizadas y los agentes (`EVALUADOR_DE_ELEGIBILIDAD`, `GESTOR_DE_JURADO`, `GESTOR_DE_PLAZOS` y `AUDITOR_NORMATIVO`) deben hacer cumplir sin contaminación cruzada.

| Dimensión | Flujo de Ascenso (`ASCENSO_RPA` · RPA 2022) | Flujo de Concurso de Oposición (`OPOSICION_RCO` · RCO / ICO) | Historias que lo garantizan |
|:---|:---|:---|:---|
| **Destinatario** | Personal académico ordinario (`ROLE_PROFESOR_ORDINARIO`) | Contratados (`ROLE_PROFESOR_CONTRATADO`) y Auxiliares (`ROLE_AUXILIAR_ACADEMICO`) | `HU-ASC-01`, `HU-OPO-01` |
| **Tiempo previo** | `2`, `4`, `4` y `5` años por categoría (sin tiempo contratado ni arrastre) | `> 2` años `DE`/`TC`; `> 4` años `MT` y `> 6` años `TCV` con Maestría o Especialización (`RPA Art. 29 a)`) vs. Maestría o grado equivalente (`RCO Art. 4 P1–P2`; `ICO N4 Nota`); Auxiliar `>= 6` años | `HU-ASC-01`, `HU-OPO-01` |
| **Postgrado y exoneración** | Título obligatorio en Agregado (`Esp. c/TG`, `Mg.`, `Dr.`) y Asociado (`Dr.`) | `20 UC >= 8,00` + Metodología (`RCO Art. 4`; contraste `10 UC` Instructor en `RPA Art. 33 a)`); **`regla_ingreso_escalafon.permite_exoneracion_postgrado = false` por defecto** tras derogación `Res. CU-O-14-812` `[VERIFICAR CON LA UNIVERSIDAD]` | `HU-ASC-02`, `HU-OPO-02` |
| **Composición de jurado** | **Sin Profesor-Tutor**: `2` CA (propuesta CAD) + `1` de **terna del aspirante** (`Art. 58` `[2004: 57]`) | **Profesor-Tutor miembro nato obligatorio** + `2` propuestos por CAD; **sin terna** (`RCO Art. 19`; equivalencia ABAC de `oposicion:integrar_jurado_nato` sin asignar `ROLE_JURADO`) | `HU-ASC-08`, `HU-ASC-09`, `HU-OPO-08`, `HU-OPO-09` |
| **Incompatibilidades** | Cónyuge/concubino, 4.ºC/2.ºA, **enemistad manifiesta** (`Art. 60`) | Mismas causales **más amistad manifiesta** (`RCO Art. 20`) | `HU-ASC-10`, `HU-OPO-10` |
| **Ausencia del jurado** | Aviso `>= 15 d.c.` al Presidente o al VRA (reasigna Presidencia, `Art. 62`) | Enfermedad, fuerza mayor, funciones de interés público por CU (`RCO Art. 21.3`) o funciones universitarias por CA o CU (`ICO N21 c)`) `[VERIFICAR]` | `HU-ASC-10`, `HU-OPO-10` |
| **Compuerta previa y mejoras** | Devolución para mejoras `30 d.c.` y reconvocatoria `1 mes` desde 1.ª convocatoria (`Art. 63`) | Admisibilidad previa `Art. 17` (`INADMITIDO_ADMISIBILIDAD` / `INADMITIDA_ADMISIBILIDAD`) + mejoras previas `1 mes` (`DEVUELTA_PARA_MEJORAS`, `RPA Art. 41`) | `HU-ASC-12`, `HU-OPO-11`, `HU-OPO-12` |
| **Ejemplares y original de acta** | **3 actas** (`<= 3 d.h.`): **original VRA**, aspirante, Presidente (`Art. 66`) | **4 actas** con cita de artículos: **original CA**, Dpto., aspirante, Presidente (`RCO Arts. 22–23`) | `HU-ASC-15`, `HU-OPO-13A`, `HU-OPO-13B` |
| **Impugnación de forma (`3 d.h.`)** | Ante **Consejo Académico** (`Art. 67 PU`) | Divergencia trazada: **CA** (`RCO Art. 22 PU`) frente a **Departamento** (`ICO Norma 22 Nota`) | `HU-ASC-16`, `HU-OPO-14` |
| **Efecto del rechazo / reprobación** | 1.er rechazo: nuevo trabajo `<= 6 meses` (`Art. 68`); 2.º rechazo: Falta Grave (`Art. 69`) | Sin segundo intento de 6 meses; variante léxica «Reprobado» (`RCO`) / «Rechazado» (`ICO`) y antinomia sin sanción automática (`RCO Art. 24` Grave vs `ICO N24` Muy Grave) | `HU-ASC-17`, `HU-OPO-14` |
| **Depósito tras aprobación** | `<= 15 d.c.` bloqueante previo a elevación (`Art. 71`): `1` impreso + `1` digital en **UPP** y **Departamento** (`Art. 70`) | `3` impresos + `1` digital solo en **Departamento** (`RCO Art. 16`) en **paralelo** sin bloquear a la Comisión Clasificadora (`RCO Art. 25`; `ICO P14–P16`) | `HU-ASC-18`, `HU-OPO-15`, `HU-OPO-16B` |
| **Cierre y fecha de vigencia** | VRA eleva directo al CU (`<= 30 d.h.`, **sin voto CA**; contraste `Art. 18 c)` `[VERIFICAR]`); vigencia retroactiva a fecha acta jurado (`Art. 71`) | Comisión Clasificadora ubica (`Instructor`, `Asistente` o `Agregado`), VRA eleva al CU (`RCO Art. 25` / `ICO P17`, contraste `ICO N26`); concurso `CONCLUIDO` solo al cerrar todas las inscripciones/plazas (`numero_cargos`); vigencia trazada (`RPA Art. 42 PU` vs `RCO Art. 25 PU`) | `HU-ASC-19`, `HU-OPO-16B`, `HU-OPO-17` |

---

## Matriz de trazabilidad por rol, permisos e historias de usuario

Esta matriz confirma la cobertura del `100 %` de los `24` roles humanos (`135` permisos atómicos) y los **`8` agentes autónomos activos en Sprint 0** (quedando `1` agente, `CALCULADOR_DE_BAREMO`, reservado para Fase 2 en `m09`) del subsistema académico, disciplinario y de apoyo transversal de [sigma-roles-y-permisos.md](./sigma-roles-y-permisos.md); los `9` roles exclusivos (`37` permisos) más los `16` permisos heredados en `5` roles compartidos de Carrera Administrativa, Técnica y Obrera (`37 + 16 = 53` permisos de `RSI`/`MDC`, `§6` y `§8.3`, módulos `m08`–`m09`) permanecen bloqueados en tiempo de ejecución mientras `SIGMA_MODULE_RSI_MDC_ENABLED=false` y se gestionan en su backlog dedicado de Fase 2.

| Rol (`ROLE_*`) | Permisos cubiertos de `sigma-roles-y-permisos.md` | Historias de usuario |
|:---|:---|:---|
| `ROLE_PROFESOR_ORDINARIO` | `escalafon:consultar_propio`, `antiguedad:solicitar_exclusion_adm`, `ascenso:iniciar_solicitud`, `ascenso:consignar_trabajo`, `ascenso:proponer_terna`, `ascenso:recusar_jurado`, `ascenso:cargar_mejoras`, `ascenso:defender_trabajo`, `ascenso:reportar_demora_vra`, `ascenso:consultar_veredicto`, `ascenso:apelar_forma`, `ascenso:consignar_nuevo_trabajo`, `ascenso:registrar_depositos`, `clasificadora:recurrir_cu`, `ingreso:solicitar_revocatoria`, `desempeno:cofirmar_informe`, `disciplina:recibir_aviso_previo`, `dedicacion:solicitar_cambio`, `escalafon:solicitar_traslado` | `HU-TR-06A`, `HU-TR-08`, `HU-ASC-01`–`06`, `HU-ASC-08`, `HU-ASC-10`, `HU-ASC-12`–`18`, `HU-OPO-18`–`19`, `HU-OPO-20A` |
| `ROLE_PROFESOR_CONTRATADO` | `oposicion:consultar_elegibilidad`, `oposicion:solicitar_apertura`, `oposicion:inscribirse`, `oposicion:consignar_trabajo`, `oposicion:recusar_jurado`, `oposicion:cargar_mejoras`, `oposicion:defender_trabajo`, `oposicion:consultar_veredicto`, `oposicion:apelar_forma`, `oposicion:depositar_ejemplares`, `clasificadora:recurrir_cu`, `desempeno:cofirmar_informe`, `disciplina:recibir_aviso_previo` | `HU-TR-06A`, `HU-OPO-01`–`04`, `HU-OPO-07`, `HU-OPO-10`, `HU-OPO-12`, `HU-OPO-13B`, `HU-OPO-14`–`15`, `HU-OPO-18`, `HU-OPO-20A` |
| `ROLE_AUXILIAR_ACADEMICO` | `auxiliar:registrar_actividades`, `auxiliar:consultar_supervisor`, `oposicion:consultar_elegibilidad`, `oposicion:postular_auxiliar`, `oposicion:consignar_trabajo`, `oposicion:recusar_jurado`, `oposicion:cargar_mejoras`, `oposicion:defender_trabajo`, `oposicion:consultar_veredicto`, `oposicion:apelar_forma`, `oposicion:depositar_ejemplares`, `clasificadora:recurrir_cu`, `desempeno:cofirmar_informe`, `disciplina:recibir_aviso_previo` | `HU-TR-06A`, `HU-TR-08`, `HU-OPO-01`, `HU-OPO-03`, `HU-OPO-07`, `HU-OPO-10`, `HU-OPO-12`, `HU-OPO-13B`, `HU-OPO-14`–`15`, `HU-OPO-18`, `HU-OPO-20A` |
| `ROLE_HONORARIO` / `ROLE_JUBILADO` | `expediente:consultar_historico`, `escalafon:consultar_general` | `HU-TR-08` |
| `ROLE_PROFESOR_TUTOR` | `tutoria:aceptar_o_impedimento`, `pifa:formular`, `pifa:registrar_seguimiento`, `pifa:aplicar_correctivos`, `desempeno:elaborar_informe`, `oposicion:integrar_jurado_nato` *(equivalencia ABAC `OPOSICION_RCO`, sin `ROLE_JURADO`)* | `HU-TR-04`–`05`, `HU-TR-06A`, `HU-OPO-09`–`12`, `HU-OPO-13A` |
| `ROLE_JEFE_AREA` | `hitl:responder_intervencion`, `ascenso:recibir_jefatura_area`, `oposicion:recibir_inscripciones`, `disciplina:reportar_falta_leve` | `HU-TR-03`, `HU-ASC-05`, `HU-OPO-07`, `HU-OPO-20A` |
| `ROLE_JEFE_DEPARTAMENTO` | `hitl:responder_intervencion`, `oposicion:proponer_apertura`, `oposicion:publicar_convocatoria`, `ascenso:recibir_trabajo`, `ascenso:verificar_depositos`, `oposicion:recibir_acta_deposito`, `oposicion:recibir_impugnacion`, `desempeno:elaborar_informe`, `contrato:informar_renovacion`, `disciplina:reportar_falta_leve` | `HU-TR-03`, `HU-TR-06A`–`06B`, `HU-ASC-06`, `HU-ASC-17`–`18`, `HU-OPO-04`, `HU-OPO-06`, `HU-OPO-13B`, `HU-OPO-14`–`15`, `HU-OPO-20A` |
| `ROLE_CAD` | `hitl:responder_intervencion`, `oposicion:autorizar_apertura`, `oposicion:elaborar_cronograma`, `tutoria:designar_sustituir`, `pifa:aprobar`, `ascenso:emitir_acuerdo`, `jurado:proponer_candidatos`, `desempeno:conocer_elevar`, `desempeno:evaluar_aspectos`, `desempeno:activar_observacion`, `dedicacion:evaluar_cad` | `HU-TR-03`–`05`, `HU-TR-07`, `HU-ASC-03`–`04`, `HU-ASC-07`, `HU-OPO-04`, `HU-OPO-08` |
| `ROLE_COORD_PROYECTO_CARRERA` | `disciplina:reportar_falta_leve` | `HU-OPO-20A` |
| `ROLE_UNIDAD_PUBLICACIONES` | `ascenso:recibir_deposito_upp` | `HU-ASC-18` |
| `ROLE_CONSEJO_ACADEMICO` | `hitl:responder_intervencion`, `oposicion:autorizar_apertura`, `jurado:designar`, `jurado:ratificar_o_reemplazar`, `jurado:designar_suplente`, `veredicto:recibir_rechazo_voto`, `veredicto:resolver_impugnacion`, `desempeno:conocer_ponderar`, `desempeno:opinar_remocion`, `escalafon:aprobar_traslado`, `dedicacion:evaluar_ca`, `contrato:considerar_renovacion_alta`, `ingreso:procesar_revocatoria` | `HU-TR-03`, `HU-TR-06B`, `HU-TR-07`, `HU-ASC-04`, `HU-ASC-09`, `HU-ASC-15`–`17`, `HU-OPO-05`, `HU-OPO-09`–`10`, `HU-OPO-13A`–`13B`, `HU-OPO-14`, `HU-OPO-18`–`19` |
| `ROLE_CONSEJO_UNIVERSITARIO` *(ámbito académico/disciplinario; `2` permisos RSI/MDC en §6 bloqueados con `SIGMA_MODULE_RSI_MDC_ENABLED=false`)* | `hitl:responder_intervencion`, `oposicion:sancionar_apertura`, `oposicion:sancionar_nombrar`, `ascenso:sancionar_cu`, `clasificadora:resolver_recurso`, `reglamento:resolver_no_previsto`, `ingreso:revocar_nombramiento`, `desempeno:ponderar_y_remover`, `disciplina:acordar_separacion`, `escalafon:sancionar_traslado`, `dedicacion:sancionar_cambio` | `HU-TR-03`, `HU-TR-06B`, `HU-TR-07`, `HU-ASC-04`, `HU-ASC-19`, `HU-OPO-05`, `HU-OPO-17`–`19`, `HU-OPO-20B` |
| `ROLE_VICERRECTOR_ACADEMICO` *(ámbito académico; `1` permiso RSI en §6 bloqueado con `SIGMA_MODULE_RSI_MDC_ENABLED=false`)* | `hitl:responder_intervencion`, `clasificadora:presidir`, `clasificadora:gestionar_secretario`, `oposicion:presentar_apertura_cu`, `oposicion:gestionar_presupuesto`, `oposicion:presentar_clasificadora`, `oposicion:elevar_cu`, `ascenso:reasignar_presidencia`, `ascenso:vigilar_plazos`, `ascenso:recibir_acta_elevar_cu` | `HU-TR-03`, `HU-ASC-10`, `HU-ASC-13`, `HU-ASC-15`, `HU-ASC-19`, `HU-OPO-05`, `HU-OPO-16A`–`16B`, `HU-OPO-17` |
| `ROLE_COMISION_CLASIFICADORA` | `hitl:responder_intervencion`, `clasificadora:evaluar_recaudos`, `clasificadora:ubicar_postveredicto`, `clasificadora:clasificar_libres`, `clasificadora:opinar_traslados` | `HU-TR-03`, `HU-OPO-16B`, `HU-OPO-19` |
| `ROLE_JURADO` / `ROLE_PRESIDENTE_JURADO` | `jurado:acceder_trabajo`, `jurado:evaluar_defensa`, `jurado:emitir_veredicto`, `jurado:salvar_voto`, `jurado:declarar_impedimento`, `jurado:notificar_imposibilidad`, `ascenso:fijar_defensa`, `ascenso:devolver_mejoras`, `ascenso:reconvocar_defensa`, `ascenso:remitir_actas`, `oposicion:verificar_admisibilidad`, `oposicion:sugerir_mejoras`, `oposicion:fijar_defensa`, `oposicion:remitir_expediente_vra` | `HU-ASC-10`–`12`, `HU-ASC-14`–`16`, `HU-OPO-10`–`12`, `HU-OPO-13A`–`13B`, `HU-OPO-16B` |
| `ROLE_FORMULACION_PRESUPUESTO` *(ámbito académico/oposición; `4` permisos presupuesto Fase 2 en §6 bloqueados con `SIGMA_MODULE_RSI_MDC_ENABLED=false`)* | `hitl:responder_intervencion`, `presupuesto:certificar_oposicion` | `HU-TR-03`, `HU-OPO-05` |
| `ROLE_RECTOR` *(ámbito académico/disciplinario; `4` permisos RSI en §6 bloqueados con `SIGMA_MODULE_RSI_MDC_ENABLED=false`)* | `hitl:responder_intervencion`, `academico:refrendar_resolucion`, `disciplina:ordenar_apertura`, `disciplina:designar_instructor`, `disciplina:solicitar_separacion`, `disciplina:sancionar_leve`, `disciplina:sancionar_grave`, `disciplina:decidir_reconsideracion`, `desempeno:expedir_remocion` | `HU-TR-03`, `HU-TR-07`, `HU-ASC-19`, `HU-OPO-17`, `HU-OPO-20A`–`20C` |
| `ROLE_INSTRUCTOR_AVERIGUACION`, `ROLE_CONSULTORIA_JURIDICA`, `ROLE_CONSEJO_APELACIONES` | `disciplina:sustanciar_sumario`, `disciplina:formular_cargos`, `disciplina:evacuar_pruebas`, `disciplina:proponer_responsabilidad`, `disciplina:cooperar_instruccion`, `disciplina:emitir_informe_legal`, `disciplina:recibir_apelacion`, `disciplina:resolver_apelacion`, `disciplina:archivar_copia_sancion` | `HU-OPO-20B`–`20D` |
| `ROLE_DIRECCION_PERSONAL` *(ámbito académico/disciplinario; `5` permisos RSI/MDC en §6 bloqueados con `SIGMA_MODULE_RSI_MDC_ENABLED=false`)* | `antiguedad:mantener_situaciones`, `disciplina:custodiar_domicilio_sancion` | `HU-TR-02`, `HU-TR-09`, `HU-OPO-20B`, `HU-OPO-20D` |
| `ROLE_ADMIN_SISTEMA` | `rbac:gestionar_usuarios_roles`, `calendario:configurar_plazos`, `rag:gestionar_colecciones`, `rag:aprobar_coleccion`, `auditoria:consultar_bitacora` | `HU-TR-01`, `HU-TR-09` |
| **8 Agentes activos en Sprint 0 (+ 1 diferido a Fase 2)** | **Activos Sprint 0 (`8`):** `ORQUESTADOR`, `VERIFICADOR_DE_RECAUDOS`, `CALCULADOR_DE_ANTIGUEDAD`, `EVALUADOR_DE_ELEGIBILIDAD`, `GESTOR_DE_JURADO`, `GESTOR_DE_PLAZOS`, `NOTIFICADOR`, `AUDITOR_NORMATIVO`. **Diferido a Fase 2 (`1`):** `CALCULADOR_DE_BAREMO` (`m09`) | `HU-TR-02`–`03` y distribuidos en `HU-ASC-01`–`19` y `HU-OPO-01`–`20D` |

## Próximos pasos sugeridos

Con este backlog consolidado (`B3_v4`, sincronizado con `D09` y `T11`) puedes: (1) traducir [sigma-datamodel.dbml](./sigma-datamodel.dbml) (`84/84` tablas Sprint 0 cubiertas) y redactar como migraciones SQL DDL ejecutables (`001_schema.sql`–`004_rls_views.sql`) los contratos PostgreSQL 15+ documentados hoy como notas técnicas en el esquema (índices únicos parciales, `UNIQUE NULLS NOT DISTINCT`, `EXCLUDE USING gist`, triggers `fn_*`, `transicion_estado_permitida`, políticas `RLS`, matriz `SoD` y `v_plan_formacion_cumplimiento`) para el **Sprint 0 (MVP Académico `m01–m07` y `m10`)**; (2) parametrizar con sus valores provisionales por defecto las `25` consultas institucionales distintas `[VERIFICAR CON LA UNIVERSIDAD]` (incluidas las tensiones normativas de `HU-OPO-07`, `HU-OPO-10`, `HU-OPO-15`, `HU-ASC-19`, vencimientos de plazos y refrendo rectoral) hasta pronunciamiento formal del CU; y (3) planificar la **Fase 2 (`m08–m09`, `9` roles exclusivos + `16` permisos en `5` roles compartidos = `53` permisos y agente `CALCULADOR_DE_BAREMO`)** una vez sancionado el `MDC` y redactado su backlog de épicas administrativo/obrero.
