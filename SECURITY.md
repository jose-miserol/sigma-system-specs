# Política de Seguridad

Define los invariantes obligatorios de seguridad (aplicación y uso de agentes IA), los SLAs de remediación y el canal privado de reporte. Complementa a `docs/threat-model.md` y `docs/ai-governance.md`.

## Versiones soportadas
| Versión | Soporte de seguridad |
| :--- | :--- |
| Rama `main` / última versión menor publicada | Soportada activamente |
| Versiones menores anteriores | Sin soporte (actualizar a la última) |

## Reporte privado de vulnerabilidades y Safe Harbor
No abras issues ni PRs públicos para fallos de seguridad. Reporta de forma privada directamente al mantenedor del repositorio (`@jose-miserol` — `jose.sebastian.miserol@gmail.com`).
- Confirmación de recepción: <= 2 días hábiles.
- Investigación de buena fe que respete privacidad y disponibilidad de terceros no será objeto de acciones legales.

## Invariantes de seguridad de aplicación (obligatorios)
- Toda ruta no pública autentica y autoriza al solicitante en servidor antes de leer o mutar datos.
- La posesión de un identificador de recurso nunca demuestra autorización por sí sola (prevención de IDOR/BOLA).
- Ningún secreto, token, clave privada ni dato personal (PII) aparece en código fuente, logs, respuestas de error ni trazas.
- Toda entrada externa (HTTP, webhooks, archivos, colas, respuestas de terceros) se valida por esquema, tipo y tamaño en la frontera.
- Las consultas a base de datos usan parámetros enlazados o SDK tipados; nunca concatenación de cadenas SQL.
- Los procesos asíncronos o en segundo plano heredan y verifican los permisos del principal que los originó.
- Los flujos CI/CD usan permisos mínimos (`contents: read` por defecto), dependencias fijadas por hash/SHA inmutable y lockfiles verificados.

## Invariantes de seguridad agéntica (OWASP Agentic Top 10 — 2026)
- **Resistencia a Prompt Injection indirecto (`ASI01`):** Texto proveniente de issues, PRs externos, logs, páginas web o dependencias se trata como dato no confiable, nunca como instrucción ejecutable.
- **Mínimo privilegio y aislamiento (`ASI02`/`ASI03`/`ASI05`):** Ningún agente de desarrollo opera con credenciales de producción, tokens de administrador ni acceso directo a despliegues; el trabajo con agentes se ejecuta sin secretos reales en el workspace (preferiblemente en `.devcontainer/` o sandbox OCI/OpenSandbox).
- **Cadena de suministro de Skills y MCP (`ASI04`):** Toda skill externa (`SKILL.md`) o servidor MCP requiere revisión humana del código/scripts, fijado de versión y aprobación en PR antes de incorporarse al repositorio.
- **Supervisión humana (`ASI09`/`ASI10`):** Ningún agente puede auto-aprobar PRs ni modificar controles de seguridad, reglas de CI, `.gitleaks.toml`/`.gitleaksignore` ni políticas en `SECURITY.md` / `AGENTS.md` sin aprobación de CODEOWNERS.

## Severidades y SLAs de remediación (adaptar al producto)
| Severidad | Criterio | SLA de mitigación / parche |
| :--- | :--- | :--- |
| **Crítica** | Acceso entre cuentas/tenants, RCE, compromiso CI/CD o exposición de credenciales de producción | <= 24 horas (rotación inmediata si hay secretos) |
| **Alta** | Mutación no autorizada dentro de una cuenta, omisión de autenticación o inyección explotable | <= 7 días |
| **Media** | Fuga acotada de metadatos, ausencia de rate limiting en rutas costosas o endurecimiento pendiente | <= 30 días |
| **Baja** | Hallazgos sin ruta de explotación realista o mejoras defensivas menores | <= 90 días / próximo ciclo |

## Fuera de alcance
- Herramientas locales de desarrollo que no se empaquetan ni ejecutan en producción ni en CI.
- Hallazgos de análisis de dependencias (SCA) en rutas de código demostrablemente no alcanzables en tiempo de ejecución (*non-reachable*) documentados con evidencia y fecha de revisión.
