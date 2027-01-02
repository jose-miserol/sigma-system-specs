# Modelo de Amenazas Ligero (Next.js 16 + Bun Frontend-Only + Agéntico)

> Plantilla viva (revisar cuando cambien integraciones externas, cabeceras CSP/CORS, cookies/sesión, Thin BFF o skills/MCP del SDLC). Complementa a `SECURITY.md` y `docs/architecture.md`.

- **Dueño de revisión:** `@jose-miserol`
- **Cadencia mínima:** Trimestral o en cada cambio estructural de fronteras/autenticación.

## 1. Clasificación de datos en el frontend
- **Públicos:** activos estáticos, variables `NEXT_PUBLIC_*` (inlined y congeladas en build).
- **Internos:** telemetría RUM/OTLP sin PII.
- **Confidenciales / PII:** perfiles y datos mostrados en sesión (nunca persistidos en `localStorage` ni volcados en logs/errores).
- **Restringidos (nunca en el cliente ni en `NEXT_PUBLIC_*`):** tokens privados, llaves de API/LLM/RAG, cookies `HttpOnly` de sesión.

## 2. Superficies de entrada no confiables
| Superficie | Exposición | Entrada no confiable |
| :--- | :--- | :--- |
| Navegador y URLs (`searchParams`, `next`/`callbackUrl`) | Internet | Parámetros manipulados, intentos de XSS y Open Redirect (`//host`, `/\host`, `javascript:`) |
| Respuestas de APIs / servicios RAG externos | Red saliente | Payloads inesperados, HTML malicioso o Prompt Injection indirecto (`ASI01`/`ASI06`) |
| Thin BFF (`src/app/api/*`, solo Modo A opcional) | Internet | Cuerpos grandes (DoS), peticiones cross-origin (CSRF), destinos SSRF |
| Contenido externo y Skills/MCP del SDLC | Issues, PRs, registros externos | Prompt injection (`ASI01`) y supply-chain de skills maliciosas (`ASI04`, p. ej. campaña `skills.sh` *"LeaderboardCoup"*) |

## 3. Fronteras de confianza
```mermaid
flowchart LR
  Browser[Navegador] -->|F1: HTTPS + CSP + Cookies HttpOnly| App[Next.js 16 / CDN]
  App -->|F2: Zod + AbortSignal.timeout + Allowlist hosts| API[API Backend / RAG Externo]
  Dev[Humano / Agente en Sandbox] -->|F3: Lefthook + Biome + Rulesets| CI[CI/CD Bun + Producción]
```

## 4. Riesgos principales y controles verificables
| Riesgo | Impacto | Control vigente | Brecha conocida / acción |
| :--- | :--- | :--- | :--- |
| Fuga de secretos en `NEXT_PUBLIC_*` o serialización RSC → Client | Crítico | Separación `env.ts` vs `src/server/env.server.ts` (`server-only`), DTOs mínimos, `experimental.taint: true` obligatorio con Thin BFF | Revisar `pr-review` y `nextjs-frontend-security` en cada PR |
| Omisión de AuthZ por confiar solo en `proxy.ts` (**CVE-2025-29927**) | Crítico | `proxy.ts` limitado a redirecciones/headers; AuthZ autoritativa 100% en API externo y Route Handlers del Thin BFF | Exigir pruebas negativas `401`/`403` en Playwright |
| XSS / DOM Injection / contenido RAG no confiable | Alto | Prohibido `dangerouslySetInnerHTML`/`eval`; CSP + `X-Content-Type-Options` + `Referrer-Policy` + `X-Frame-Options` (en `next.config.ts` Modo A o CDN Modo B) + Biome v2 (`security`/`a11y`) | Evaluar CSP con nonces en Modo A si la app es 100% dinámica; activar CodeQL si se habilita GHAS o repo público |
| Robo de sesión, CSRF o Open Redirect / SSRF | Alto | Prohibido JWT en `localStorage`/`sessionStorage`; same-site `SameSite=Lax` + guard `Sec-Fetch-Site`/`Origin` en Thin BFF; Modo B cross-site `SameSite=None; Secure` + CORS exacto + CSRF en API externo; validación de rutas relativas internas sin `//host` ni `/\host`; `images.remotePatterns` exactos; WAF/CDN rate limit + `proxyClientMaxBodySize` | Mantener unit tests del validador de URL y del guard CSRF |
| Fuga de secretos en commits o agentes IA | Crítico | Workspace *secretless*, `.devcontainer/`, Gitleaks v8.30.1 (`--ignore-gitleaks-allow`), E2E *secretless* (`mock-api.ts` + `page.route()`) | Gitleaks está en modo solo parches desde mayo 2026 (`kit/docs/threat-model.md:43`); evaluar migración a Betterleaks cuando corresponda |
| Cadena de suministro Bun/JS y Agent Skills (`ASI04`) | Crítico | `bun.lock` (`--frozen-lockfile`), `postinstall` bloqueado (`trustedDependencies` + `bun pm untrusted`), `minimumReleaseAge = 604800`, Dependabot `bun` (`cooldown: 7`), `bun audit --prod --audit-level=high`, SBOM CycloneDX (`paquetes > 0`), Actions fijadas por SHA-40, **prohibición de `skills.sh`** y protocolo sandbox SHA-40 + CODEOWNERS | Revisar periódicamente `bun audit --audit-level=high` (devDependencies) |

## 5. Controles de PostgreSQL 15, API y auditoría multiagente (`RSK-06` · ADR-0002 / ADR-0004)
| Dominio / Amenaza | Vector / Riesgo | Control verificable |
| :--- | :--- | :--- |
| Spoofing RLS y bypass `SECURITY DEFINER` en PG15 | `RSK-06`, `V-03`, `V-04`, `V-05` | `SET LOCAL app.sesion_jti_hash` validado por `(SELECT sigma_sec.fn_contexto_actual())` con `statement_timestamp()` e `InitPlan`; `FORCE RLS` (`PERMISSIVE` + `RESTRICTIVE` + rama `sigma_migrator`); vistas `security_invoker` + `security_barrier`; `35/35` pruebas `pgTAP` y `8/8` mutaciones detectadas en CI |
| Activación o fuga de módulos Fase 2 (`RSI`/`MDC`) | `V-01`, `V-02`, `V-06`, `V-07` | Stubs `501 PHASE2_MODULE_NOT_IMPLEMENTED` con `Cache-Control: no-store`, esquema `sigma_fase2` bloqueado (`0010_phase2_isolation.sql`) y `53` permisos Fase 2 deshabilitados en `canonical/rbac.yaml` |
| Fuga de PII real e inyección indirecta hacia LLMs | `RSK-06`, `ASI01` | Escáner pre-vuelo anti-PII fail-closed (`P0_CRITICAL`) en `audit/orchestrator/`; delimitación con escape/nonce en `<untrusted_data>` y ocultamiento de `remediation_hypothesis` para el Refutador B |
| Manipulación de evidencias y contaminación de *holdout* | `RSK-07`, `RSK-12` | Holdout aislado en `sigma-system-specs-holdout` (custodia exclusiva `RI`); evidencias promovidas a `sigma-system-specs-evidence-runs` con commits/tags SSH firmados (`git verify-tag`) y manifiestos `SHA256SUMS.txt` (`sha256sum -c`) |
| Deriva silenciosa de autorización RBAC/EFSM o de plazos normativos | `RSK-02`, `RSK-09` | Simetría bidireccional `1:1` en `check_rule_matrix` (bloqueo de elementos Fase 2 en `IN_SCOPE_S0`), extensión controlada de `rbac.v1.schema.json` con `additionalProperties: false`, catálogo `audit/hard-parameters-expected.yaml` (`test_hard_parameters.py`) y pruebas `pgTAP` (`03_hard_parameters_seeds.sql`) |

## Lectura de expedientes y datos de acceso

La sesión debe identificar una única asignación autorizada para el expediente y el régimen. El servicio contrasta la operación, la competencia y la relación de la persona con el expediente. La base limita la cabecera del trámite, los trabajos, los recaudos y los plazos a su ámbito de lectura. La aplicación debe comprobar los vínculos que aún carecen de representación estructurada, como la asignación de instructor o de proyecto de carrera. Una relación ausente no se sustituye por acceso general.

Los agentes reciben solo las columnas y el encargo que necesitan. La aplicación y el auditor carecen de lectura directa del material de autenticación. Un migrador debe iniciar su propia sesión y activar el modo de carga dentro de la transacción para operar sobre la fase reservada. La ruta de búsqueda se fija por base y las funciones heredadas buscan los objetos operativos antes de los temporales. Probar titular, jefatura, jurado, agentes, auditor y carga reservada mediante `verification/acceso_por_ambito.sql`.
