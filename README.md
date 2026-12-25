# sigma-system-specs

Aplicación web frontend en **Next.js 16 (App Router)** + **Bun**, estructurada sobre el **Kit SDLC Moderno v1.3.2** (arquitectura Frontend-Only, verificación determinista y gobernanza agnóstica de agentes IA).

> Completar esta descripción con el propósito de negocio de `sigma-system-specs` en la sección 1 de `docs/architecture.md`.

## Requisitos de entorno
- **Bun** `1.3.14` (fijado en `.bun-version` y `package.json#packageManager`)
- **Node.js** `>= 22` (recomendado 24 LTS para pruebas E2E con Playwright sin `--bun`)
- **Git**, **GNU Make**, y recomendados **Lefthook** + **Gitleaks >= 8.25.0** (en Windows se recomienda Git Bash, WSL2 o `.devcontainer/`)

## Comandos principales (`Makefile`)
- `make setup` — instala dependencias con `bun.lock` congelado y hooks locales de Lefthook
- `make doctor` — verifica herramientas y versiones del entorno local
- `make lint` / `make format` — comprobación CI y formateo local con Biome v2
- `make typecheck` — ejecuta `next typegen` + `tsc --noEmit`
- `make test` — pruebas unitarias y de componente con `bun test` (`happy-dom`)
- `make build` — compila el artefacto de producción (`bun --bun next build`)
- `make test-e2e` — pruebas E2E + cabeceras CSP + `@axe-core/playwright` sobre Node `>= 22`
- `make audit` — compuerta de vulnerabilidades de producción (`bun audit --prod --audit-level=high`)
- `make security` — escaneo local de secretos con Gitleaks
- `make verify` — verificación completa previa a PR (`policy-check`, `spec-check`, `contracts`, `lint`, `typecheck`, `test`, `build`)

## Documentación operativa
- Reglas de trabajo y contratos: `AGENTS.md`
- Seguridad e invariantes: `SECURITY.md` y `docs/threat-model.md`
- Arquitectura y calidad: `docs/architecture.md`, `docs/quality-map.md` y `docs/testing-and-release.md`
- Especificaciones y cambios: `openspec/` y `docs/adr/`
