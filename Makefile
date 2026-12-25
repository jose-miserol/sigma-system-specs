.PHONY: help setup lint format typecheck test build test-e2e contracts security audit policy-check spec-check verify analyze doctor

# Interfaz única del perfil Next.js 16 + Bun (Frontend-Only) sobre kit-sdlc-moderno v1.3.2.
# Conserva los 11 targets base + añade 5 targets frontend (format, build, test-e2e, audit, analyze).
# Extensión aditiva deliberada sobre kit/Makefile:71: `verify` incluye `build` para detectar errores RSC/Client/export antes de PR.
# CI arranca con STRICT_STACK=1 (fail-closed) para impedir verdes falsos.

help:
	@echo "Targets disponibles (11 base + 5 frontend Next.js 16 + Bun):"
	@echo "  make setup         Instala dependencias con Bun y hooks de Git (Lefthook)"
	@echo "  make lint          Ejecuta Biome v2 en modo CI (formato + lint + Next/React/a11y)"
	@echo "  make format        Aplica autofix local de Biome (nunca en CI ni pre-commit)"
	@echo "  make typecheck     Ejecuta next typegen + tsc --noEmit"
	@echo "  make test          Ejecuta pruebas unitarias y de componente con bun test (happy-dom)"
	@echo "  make build         Compila la aplicacion Next.js con bun --bun next build"
	@echo "  make test-e2e      Ejecuta Playwright E2E + axe-core sobre Node >= 22 (sin --bun)"
	@echo "  make contracts     Valida contratos API externos / esquemas (opt-in con STRICT_CONTRACTS=1)"
	@echo "  make security      Ejecuta escaneo completo de secretos del repositorio (Gitleaks)"
	@echo "  make audit         Ejecuta bun audit --prod --audit-level=high sobre bun.lock"
	@echo "  make policy-check  Valida reglas del kit (AGENTS.md <= 60, skills, sin duplicados)"
	@echo "  make spec-check    Valida deltas y archivos cerrados de OpenSpec (no interactivo)"
	@echo "  make verify        Ejecuta la suite completa previa a PR (incluye build)"
	@echo "  make analyze       Abre analisis interactivo de bundle con bunx next analyze"
	@echo "  make doctor        Comprueba herramientas y versiones minimas en el entorno local"

setup:
	@if [ -f package.json ]; then \
	  command -v bun >/dev/null 2>&1 || { echo "[ERROR] Falta bun (>= 1.2.0) para instalar dependencias." >&2; exit 1; }; \
	  if [ -f bun.lock ]; then bun install --frozen-lockfile; else bun install; fi; \
	else \
	  echo "[AVISO] Sin package.json todavia (ejecuta el scaffold de Next.js en carpeta temporal antes de 'make verify')."; \
	fi
	@if command -v lefthook >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then lefthook install; else echo "[INFO] Instala lefthook e inicializa git para activar los hooks locales."; fi

lint:
	@if [ ! -f package.json ]; then \
	  if [ "$(STRICT_STACK)" = "1" ]; then echo "[ERROR][STRICT_STACK=1] Falta package.json para ejecutar 'make lint'." >&2; exit 1; fi; \
	  echo "[AVISO] Sin package.json: omitiendo 'make lint'."; \
	elif [ ! -x node_modules/.bin/biome ]; then \
	  echo "[ERROR] Falta '@biomejs/biome' instalado localmente ('make setup') para 'make lint'." >&2; exit 1; \
	else \
	  bunx biome ci .; \
	fi

format:
	@if [ ! -f package.json ] || [ ! -x node_modules/.bin/biome ]; then \
	  echo "[ERROR] Requiere package.json y '@biomejs/biome' instalado ('make setup') para 'make format'." >&2; exit 1; \
	fi
	@bunx biome check --write .

typecheck:
	@if [ ! -f package.json ]; then \
	  if [ "$(STRICT_STACK)" = "1" ]; then echo "[ERROR][STRICT_STACK=1] Falta package.json para ejecutar 'make typecheck'." >&2; exit 1; fi; \
	  echo "[AVISO] Sin package.json: omitiendo 'make typecheck'."; \
	elif [ ! -x node_modules/.bin/next ] || [ ! -x node_modules/.bin/tsc ]; then \
	  echo "[ERROR] Faltan 'next' o 'typescript' instalados localmente ('make setup') para 'make typecheck'." >&2; exit 1; \
	else \
	  bunx next typegen && bunx tsc --noEmit; \
	fi

test:
	@if [ ! -f package.json ]; then \
	  if [ "$(STRICT_STACK)" = "1" ]; then echo "[ERROR][STRICT_STACK=1] Falta package.json para ejecutar 'make test'." >&2; exit 1; fi; \
	  echo "[AVISO] Sin package.json: omitiendo 'make test'."; \
	else \
	  bun test; \
	fi

build:
	@if [ ! -f package.json ]; then \
	  if [ "$(STRICT_STACK)" = "1" ]; then echo "[ERROR][STRICT_STACK=1] Falta package.json para ejecutar 'make build'." >&2; exit 1; fi; \
	  echo "[AVISO] Sin package.json: omitiendo 'make build'."; \
	elif [ ! -x node_modules/.bin/next ]; then \
	  echo "[ERROR] Falta 'next' instalado localmente ('make setup') para 'make build'." >&2; exit 1; \
	else \
	  bun --bun next build; \
	fi

test-e2e:
	@if [ ! -f package.json ] || [ ! -x node_modules/.bin/playwright ]; then \
	  echo "[ERROR] Requiere package.json y '@playwright/test' instalado ('make setup') para 'make test-e2e'." >&2; exit 1; \
	fi
	@if [ -f scripts/serve-static.ts ]; then \
	  [ -d out ] || { echo "[ERROR] Modo B (static) requiere build en 'out/'. Ejecuta 'make build' antes de 'make test-e2e'." >&2; exit 1; }; \
	else \
	  [ -d .next ] || { echo "[ERROR] Modo A (runtime) requiere build en '.next/'. Ejecuta 'make build' antes de 'make test-e2e'." >&2; exit 1; }; \
	fi
	@bunx playwright test

contracts:
	@if [ "$(STRICT_CONTRACTS)" = "1" ]; then \
	  echo "[ERROR][SIN CONFIGURAR] Define tu validador de contratos OpenAPI/Zod en Makefile (STRICT_CONTRACTS=1)." >&2; exit 1; \
	fi
	@echo "[INFO] Sin validador de contratos OpenAPI configurado (opcional: añade aquí openapi-typescript + git diff --exit-code si aplica)."

security:
	@STRICT_SECRETS="$(STRICT_SECRETS)" sh scripts/check-secrets.sh --repo

audit:
	@command -v bun >/dev/null 2>&1 || { echo "[ERROR] Falta 'bun' para ejecutar 'make audit'." >&2; exit 1; }
	@[ -f bun.lock ] || { echo "[ERROR] Falta 'bun.lock' para ejecutar 'make audit' (prohibido bun.lockb)." >&2; exit 1; }
	@bun audit --prod --audit-level=high

policy-check:
	@STRICT_PLACEHOLDERS="$(STRICT_PLACEHOLDERS)" sh scripts/check-agent-policy.sh

spec-check:
	@if command -v openspec >/dev/null 2>&1; then \
	  openspec validate --all --strict --no-interactive && \
	  if [ -d openspec/changes/archive ] && find openspec/changes/archive -mindepth 1 -maxdepth 1 -type d 2>/dev/null | grep -q .; then \
	    openspec validate --archived --no-interactive; \
	  fi; \
	else \
	  if find openspec/changes -mindepth 1 -maxdepth 1 -type d ! -name archive 2>/dev/null | grep -q . || \
	     find openspec/changes/archive -mindepth 1 -maxdepth 1 -type d 2>/dev/null | grep -q . || \
	     find openspec/specs -type f -name '*.md' 2>/dev/null | grep -q .; then \
	    echo "[ERROR] Existen especificaciones o cambios en openspec/ pero 'openspec' no está instalado." >&2; exit 1; \
	  else \
	    echo "[INFO] OpenSpec no instalado y sin especificaciones ni deltas en openspec/ (omitido)."; \
	  fi; \
	fi

verify: policy-check spec-check contracts lint typecheck test build
	@echo "[OK] Verificación completa finalizada."

analyze:
	@if [ ! -f package.json ] || [ ! -x node_modules/.bin/next ]; then \
	  echo "[ERROR] Requiere package.json y 'next' instalado ('make setup') para 'make analyze'." >&2; exit 1; \
	fi
	@bunx next analyze

doctor:
	@MISSING=""; echo "Comprobando entorno local del kit SDLC v1.3.2 (perfil Next.js 16 + Bun)..."; \
	command -v git >/dev/null 2>&1 && echo "  [OK] git" || { echo "  [FALTA] git"; MISSING="$${MISSING}git "; }; \
	command -v make >/dev/null 2>&1 && echo "  [OK] make" || { echo "  [FALTA] make"; MISSING="$${MISSING}make "; }; \
	if command -v bun >/dev/null 2>&1; then \
	  BUN_VER=$$(bun --version 2>/dev/null | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 || true); \
	  if [ -n "$$BUN_VER" ] && awk -v v="$$BUN_VER" 'BEGIN{split(v,a,"."); exit !((a[1]>1)||(a[1]==1 && a[2]>=2))}'; then \
	    echo "  [OK] bun (v$$BUN_VER >= 1.2.0)"; \
	  else \
	    echo "  [AVISO] bun encontrado ($${BUN_VER:+v}$${BUN_VER:-desconocida}), pero se requiere >= 1.2.0."; \
	    MISSING="$${MISSING}bun(>=1.2.0) "; \
	  fi; \
	else \
	  echo "  [FALTA] bun >= 1.2.0 (https://bun.sh)"; \
	  MISSING="$${MISSING}bun(>=1.2.0) "; \
	fi; \
	if command -v node >/dev/null 2>&1; then \
	  NODE_VER=$$(node -v 2>/dev/null | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 || true); \
	  if [ -n "$$NODE_VER" ] && awk -v v="$$NODE_VER" 'BEGIN{split(v,a,"."); exit !(a[1]>=22)}'; then \
	    echo "  [OK] node (v$$NODE_VER >= 22.0.0 para Playwright E2E; recomendado 24 LTS / 26 LTS)"; \
	  else \
	    echo "  [AVISO] node encontrado ($${NODE_VER:+v}$${NODE_VER:-desconocida}), pero Playwright 1.65+ requiere >= 22.0.0 (recomendado 24 LTS)."; \
	    MISSING="$${MISSING}node(>=22.0.0) "; \
	  fi; \
	else \
	  echo "  [FALTA] node >= 22.0.0 (requerido por el perfil para Playwright E2E; recomendado 24 LTS)"; \
	  MISSING="$${MISSING}node(>=22.0.0) "; \
	fi; \
	command -v lefthook >/dev/null 2>&1 && echo "  [OK] lefthook" || { echo "  [RECOMENDADO] lefthook (https://github.com/evilmartians/lefthook)"; MISSING="$${MISSING}lefthook "; }; \
	if command -v gitleaks >/dev/null 2>&1; then \
	  GL_VER=$$(gitleaks version 2>/dev/null | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 || true); \
	  if [ -n "$$GL_VER" ] && awk -v v="$$GL_VER" 'BEGIN{split(v,a,"."); exit !((a[1]>8)||(a[1]==8 && a[2]>=25))}'; then \
	    echo "  [OK] gitleaks (v$$GL_VER >= 8.25.0)"; \
	  else \
	    echo "  [AVISO] gitleaks encontrado ($${GL_VER:+v}$${GL_VER:-versión desconocida}), pero se requiere >= 8.25.0 para 'gitleaks git' y '[[allowlists]]' (no usar apt en Ubuntu 24.04)."; \
	    MISSING="$${MISSING}gitleaks(>=8.25.0,$${GL_VER:-desconocida}) "; \
	  fi; \
	else \
	  echo "  [RECOMENDADO] gitleaks >= 8.25.0 (https://github.com/gitleaks/gitleaks/releases)"; \
	  MISSING="$${MISSING}gitleaks(>=8.25.0) "; \
	fi; \
	command -v openspec >/dev/null 2>&1 && echo "  [OK] openspec" || echo "  [OPCIONAL] openspec (ver docs/openspec-guia-rapida.md)"; \
	if [ "$(STRICT_DOCTOR)" = "1" ] && [ -n "$$MISSING" ]; then \
	  echo "[ERROR] Faltan o no cumplen versión requerida: $${MISSING}(STRICT_DOCTOR=1)." >&2; exit 1; \
	fi
