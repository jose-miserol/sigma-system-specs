# Estrategia de Pruebas, Contratos API, Despliegue y Rollback (Next.js 16 + Bun Frontend-Only)

Cubre las fases de flujo Git, Testing, Contratos externos, Web Vitals, Release y Rollback para aplicaciones frontend standalone.

## 0. Flujo Git (Trunk-Based Development)
- **Rama única permanente:** `main` (siempre verde y desplegable). Sin Git Flow ni ramas de larga duración (`develop`).
- **Ramas efímeras cortas:** `<tipo>/<slug>` (`feat/`, `fix/`, `refactor/`, `docs/`, `chore/`, `hotfix/` con título de PR `fix:`), vida útil `< 1–2 días`, `<= 400` líneas netas excluyendo `bun.lock` y borrado automático tras merge.
- **Integración por Squash and Merge + título Conventional Commits:** validado por `.github/workflows/pr-title.yml`. Activar *Default to pull request title* y *Automatically delete head branches* en GitHub.
- **Paralelismo con agentes IA:** usar `git worktree` para tareas concurrentes sin conflictos ni `git stash`.

## 1. Estrategia de pruebas (pirámide rápida y *secretless*)
- **Estática (`make lint`, `make typecheck`, `make build`):** Biome v2 (formato, lint, dominios Next/React, `a11y`, `noRestrictedImports`), `bunx next typegen && bunx tsc --noEmit` y `bun --bun next build`.
- **Unitarias y componente (`make test`, `< 15s`):** `bun test` con `[test] environment = "happy-dom"` y `pathIgnorePatterns = ["tests/e2e/**"]` sobre lógica pura (`src/features/*/model/`), validadores Zod, guards de seguridad y componentes síncronos con React Testing Library.
- **E2E, seguridad y accesibilidad (`make test-e2e`, 3–5 flujos críticos):** Playwright `>= 1.65` sobre Node `>= 22` (`bunx playwright test` sin `--bun`) contra el build compilado (Modo A: `bun --bun next start -p 3000`; Modo B: `bun run scripts/serve-static.ts` sobre `out/`), nunca contra `next dev`. Incluye `async` Server Components, negativos AuthZ (`401`/`403`), verificación de cabeceras CSP y `@axe-core/playwright` (0 violaciones `critical`/`serious`).
- **Política *secretless* y datos sintéticos:** prohibido inyectar credenciales reales o dumps con PII en CI o entornos de agentes. Usar stub HTTP local (`tests/e2e/mock-api.ts` con `Bun.serve`) para peticiones RSC/Thin BFF y `page.route()` para llamadas del navegador.

## 2. Contratos API Frontend-Backend (compatibilidad hacia atrás y adelante)
Al no existir base de datos propia en este repositorio, la compatibilidad se gestiona en la frontera HTTP:
1. Toda respuesta externa se valida en frontera con esquemas **Zod** (`src/features/<f>/api/`), tolerando campos aditivos nuevos del backend sin romper el cliente.
2. Si el backend publica OpenAPI, generar tipos deterministas en `make contracts` (`openapi-typescript` + `git diff --exit-code`) y registrar deltas en `openspec/changes/`.
3. Ante cambios rupturistas de API externa, el backend despliega primero soporte dual (versión compatible), luego se actualiza el frontend y finalmente el backend retira el campo legado.

## 3. Presupuestos de rendimiento y despliegue progresivo
1. **Core Web Vitals (monitoreo RUM/OTel, no bloqueante en CI):** `LCP <= 2.5s`, `INP <= 200ms`, `CLS <= 0.1`; auditoría de bundle bajo demanda con `make analyze` (`bunx next analyze`).
2. Toda liberación a producción parte de un artefacto construido en CI desde `main` con versión SemVer en `package.json` (`release-please`) y SBOM CycloneDX verificado (`paquetes > 0`) archivado 90 días y adjunto al Release.
3. Promoción: Preview Deployment por PR → `staging` (verificando cabeceras CSP/CDN reales en Modo B + *smoke tests*) → `production`.
4. Verificar durante 15 minutos tras desplegar: errores cliente/servidor, latencia p95, Web Vitals y trazas OTLP.

## 4. Procedimiento de rollback (objetivo <= 15 minutos)
1. **Mitigación inmediata:** desactivar *feature flag* si aplica.
2. **Reversión inmutable:** promocionar el despliegue anterior estable en Vercel/CDN (Modo B) o re-desplegar la imagen de contenedor `vX.Y.Z-anterior` (Modo A).
3. **Verificación y seguimiento:** confirmar *smoke tests* + métricas y, si hubo impacto a usuarios/SLOs, abrir postmortem con `docs/postmortem-template.md` en `<= 48h`.

## Ensayo concurrente del jurado

Ejecute `python verification/prueba_integridad_jurados.py` en una base local efímera, vacía y recién migrada. Requiere `psycopg` y las variables de conexión de PostgreSQL con `PGHOST` en la dirección local numérica y `PGDATABASE` propia del ensayo. La prueba confirma datos sintéticos para observar los bloqueos entre dos conexiones, por lo que cada ejecución requiere una base nueva. Comprueba las presidencias, las huellas, el acumulado de excedencias, la composición del jurado y la conservación de las actas en ambos regímenes.

## Continuidad de las cuentas

Ejecute `verification/administracion.sql` y `verification/continuidad_administrativa.sql` en una instalación de prueba. Ambos revierten sus datos y el segundo simula la identidad de la sesión de migración. En otra base local recién migrada ejecute `python verification/prueba_continuidad_administrativa.py` con la misma configuración local indicada para jurados. Dos conexiones intentan bloquear y revocar a dos de los tres titulares con cada nivel de aislamiento. Se exige que la segunda espere a la primera y se preserven al menos dos titulares operativos.
