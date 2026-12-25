# Runbook-0000: Nombre del escenario operativo o alerta

- **Servicio / dominio:** Nombre del servicio
- **Dueño:** `@jose-miserol`
- **Severidad típica:** SEV-1 | SEV-2 | SEV-3
- **Última verificación:** YYYY-MM-DD

## 1. Síntomas y alertas
- Qué alerta dispara este runbook (nombre exacto en el sistema de monitoreo).
- Impacto observable para usuarios finales o SLOs.

## 2. Telemetría y diagnóstico rápido (OpenTelemetry)
- **Paneles / métricas:** Tasa de error 5xx, latencia p95, saturación CPU/BD/colas.
- **Trazas y logs estructurados:** Filtros recomendados (sin imprimir PII ni secretos).
- **Comprobación de cambios recientes:** Últimos despliegues, migraciones y *feature flags* modificados en las últimas 2 horas.

## 3. Mitigación inmediata
1. Paso concreto 1 (ej. desactivar *feature flag* `X`).
2. Paso concreto 2 (ej. ejecutar rollback al último release estable según `docs/testing-and-release.md`).
3. Confirmar recuperación de métricas y *smoke tests*.

## 4. Escalado y cierre
- A quién escalar si la mitigación falla tras 15 minutos.
- Si hubo impacto en usuarios o SLOs, iniciar `docs/postmortem-template.md`.
