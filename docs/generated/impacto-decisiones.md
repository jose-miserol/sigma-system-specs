# Decisiones y alcance de los flujos

El [registro](../normativa/institutional-decisions.yaml) conserva la autoridad de cada decisión. El análisis usa las condiciones de la [máquina de estados](../../canonical/fsm.yaml). Citar una decisión no bloquea todas las actuaciones de un expediente.

De 79 transiciones, 35 exigen una ratificación pendiente para todo el paso. Las condiciones especiales se enumeran aparte y pueden coexistir con las anteriores.

## Alcance estructural

| Resultado | Con bloqueos vigentes | Primera barrera del recorrido ilustrado | Recorrido sin filtrar por decisiones |
|---|---|---|---|
| ASCENSO_SANCIONADO | Sin ruta | ASC-T21 | ASC-T01 → ASC-T02 → ASC-T03 → ASC-T06 → ASC-T07 → ASC-T09 → ASC-T11 → ASC-T20 → ASC-T21 → ASC-T22 |
| INGRESO_SANCIONADO | Sin ruta | INSC-T03 | INSC-T01 → INSC-T03 → INSC-T06 → INSC-T09 → INSC-T15 → INSC-T17 |
| CONCLUIDO | Sin ruta | CONV-T12 | CONV-T01 → CONV-T03 → CONV-T06 → CONV-T08 → CONV-T10 → CONV-T11 → CONV-T12 |

El recorrido ilustra una secuencia posible del grafo si se omite el filtro de ratificación. No simula un acta válida ni comprueba personas, plazos, permisos, datos, vínculos entre máquinas o actos particulares. El cierre de una convocatoria exige además al menos un ingreso sancionado, respetar las plazas y resolver todas las inscripciones activas.

## Cuestiones para el órgano competente

Registrar el órgano, acta y fecha, alcance, vigencia, reglas y procedimiento de cada respuesta. Revisar el efecto sobre cada contrato y repetir las pruebas antes de habilitarlo. Las demás cuestiones constan en la [relación de casos](casos-por-decision.csv).

| Decisión | Pregunta | Paso completo | Solo en ciertos casos | Fuentes |
|---|---|---|---|---|
| DEC-06 | ¿Qué órgano designa al jurado de oposición y qué acto acredita la competencia? | INSC-T03 | — | REG-RCO-ART-004, REG-RCO-ART-019, REG-ICO-NOR-019, REG-ICO-PAS-010 |
| DEC-07 | ¿Qué ruta siguen el acta y los recaudos, y dónde interviene la Comisión Clasificadora? | CONV-T12, INSC-T15, INSC-T16, INSC-T17 | — | REG-RPA-ART-031, REG-RCO-ART-025, REG-ICO-NOR-025, REG-ICO-NOR-026, REG-ICO-PAS-014, REG-ICO-PAS-017 |
| DEC-08 | ¿Qué hito fija la vigencia si el cumplimiento y la defensa ocurren en días distintos? | CONV-T12, INSC-T17 | — | REG-RPA-ART-042, REG-RCO-ART-025, REG-ICO-NOR-025 |
| DEC-10 | ¿Cuándo interviene la Comisión Clasificadora en el ascenso y cómo se acredita el paso? | ASC-T21, ASC-T22, ASC-T23, ASC-T24 | — | REG-RPA-ART-018, REG-RPA-ART-071 |
| DEC-23 | ¿En qué supuestos se admite Agregado y con qué evidencia de categoría y dedicación? | — | INSC-T15, INSC-T16 | REG-RPA-ART-033, REG-RCO-ART-006, REG-ICO-NOR-006 |
| DEC-05 | ¿Quién recibe y quién resuelve el escrito por vicios de forma de la oposición? | INSC-T11, INSC-T11B, INSC-T12, INSC-T13 | — | REG-RCO-ART-022, REG-ICO-NOR-022 |
| DEC-11 | ¿Qué autoridad, procedimiento, plazos y efectos corresponden a cada cierre excepcional? | ASC-T25, ASC-T26, ASC-T27, ASC-T28, ASC-T29, ASC-T30, ASC-T31, ASC-T32, ASC-T33, ASC-T34, ASC-T35, CONV-T02, CONV-T07, CONV-T09, CONV-T13, CONV-T14, CONV-T15, INSC-T18, INSC-T19, INSC-T20, INSC-T21, INSC-T22 | — | REG-RPA-ART-041, REG-RPA-ART-063, REG-RPA-ART-070, REG-RPA-ART-201, REG-RCO-ART-026 |
| DEC-17 | ¿Qué efecto tiene el refrendo y cuál es el alcance del seguimiento del depósito en oposición? | INSC-T17 | — | REG-RPA-ART-042, REG-RCO-ART-016, REG-ICO-NOR-016 |
| DEC-18 | ¿Cómo se designan la presidencia inicial y las suplencias del jurado de oposición? | — | INSC-T03 | REG-RPA-ART-061, REG-RCO-ART-019, REG-ICO-NOR-019 |

La presidencia inicial o una suplencia activan la condición de DEC-18. Solicitar Agregado activa la de DEC-23. El alta y la vigencia en INSC-T17 son atómicas. Resolver el efecto del refrendo en DEC-17 no implica exigirlo por defecto ni imponer el plazo de seguimiento del depósito.

## Ensayos de la base

Ejecutar `python -m verification.validators.escenarios --entorno pruebas` o elegir `desarrollo`. La salida contiene los trece casos originales con su línea, tipo de dato y valor histórico. El ensayo no escribe archivos de configuración, no cambia decisiones y no se carga en la aplicación. P-08 conserva deliberadamente los supuestos históricos para comprobar que el contrato vigente los rechaza. P-13 mantiene deshabilitada la fase reservada.

Regenerar este informe con `python -m verification.validators.escenarios --informe`.
