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
