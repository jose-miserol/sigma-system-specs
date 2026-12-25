# Postmortem Sin Culpas — INC-XXXX: Título corto

- **Fecha del incidente:** YYYY-MM-DD
- **Severidad:** SEV-1 (Crítica/Alta) | SEV-2 (Media) | SEV-3 (Baja)
- **Duración total:** Xh Ym (Detección: Xm · Mitigación: Xm)
- **Facilitador:** @usuario
- **Confidencialidad:** Si el incidente es de seguridad, manejar el borrador en canal privado/restringido hasta completar la remediación y la rotación de credenciales.

> **Principio blameless:** Buscamos debilidades en sistemas, procesos, automatizaciones y guardrails, nunca culpables individuales.

## 1. Resumen ejecutivo e impacto
Qué falló, a qué porcentaje de usuarios afectó y cuánto presupuesto de error (SLO) consumió.

## 2. Línea de tiempo (UTC)
| Hora (UTC) | Evento / acción |
| :--- | :--- |
| `HH:MM` | Inicio del síntoma / despliegue relacionado |
| `HH:MM` | Alerta recibida y comienzo del triage |
| `HH:MM` | Mitigación o rollback aplicado |
| `HH:MM` | Servicio verificado como estable |

## 3. Causa raíz y factores contribuyentes
Describe el mecanismo técnico que produjo el fallo y qué factores lo permitieron (falta de prueba negativa, brecha en alerta, fallo de dependencia, etc.).

## 4. Qué funcionó bien / Qué debemos mejorar
- **Funcionó bien:** ...
- **A mejorar:** ...

## 5. Acciones correctivas (con dueño y fecha)
| Acción | Tipo (Prevención / Detección / Mitigación) | Dueño | Fecha objetivo | Ticket |
| :--- | :--- | :--- | :---: | :--- |
| Añadir test de regresión o control en CI | Prevención | `@usuario` | YYYY-MM-DD | `#000` |
