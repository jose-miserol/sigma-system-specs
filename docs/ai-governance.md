# Gobernanza de Agentes IA en el SDLC

Política agnóstica a proveedor para usar asistentes y agentes de código de forma segura, auditable y portátil.

## 1. Principio de responsabilidad humana
- Todo código, prueba, migración o documento integrado a `main` tiene un **autor y un revisor humanos responsables al 100%**.
- «Lo generó el agente» no es una justificación válida ante fallos de seguridad, regresión o incumplimiento de licencias.
- El PR debe dejar evidencia mínima de revisión humana: checklist completado y resultado de `make verify` adjunto en el PR.

## 2. Privacidad, propiedad intelectual y ZDR
- Solo se autorizan proveedores/planes con **Zero Data Retention (ZDR)** o cláusula contractual verificada de **no entrenamiento** con el código del repositorio (o modelos ejecutados en infraestructura propia/local).
- **Prohibido enviar a cualquier modelo externo:** secretos, tokens, llaves privadas, volcados de base de datos de producción, datos personales reales (PII) o información regulada de clientes.
- Verifica la compatibilidad de licencias antes de integrar código o dependencias sugeridas por IA.

## 3. Única fuente de verdad (anti-fragmentación)
- Las instrucciones del repositorio viven exclusivamente en `AGENTS.md` (<= 60 líneas) y `.agents/skills/*/SKILL.md` (estándar abierto AAIF).
- Está prohibido versionar archivos o carpetas de instrucciones duplicadas por proveedor en cualquier nivel del repositorio (`CLAUDE.md`, `CLAUDE.local.md`, `.claude/settings.json`, `.claude/settings.local.json`, `.claude/CLAUDE.md`, `.claude/rules/`, `.cursorrules`, `.cursor/rules/`, `.windsurfrules`, `.windsurf/rules/`, `.clinerules`, `GEMINI.md`, `.github/copilot-instructions.md`, `.github/instructions/`). Esta regla se verifica recursivamente en `scripts/check-agent-policy.sh` (hook local y CI).

### Compatibilidad real de `AGENTS.md` por herramienta (2026)
| Herramienta | Lectura de `AGENTS.md` | Nota operativa |
| :--- | :--- | :--- |
| **Codex, OpenCode, Cursor, Windsurf, Copilot** | Nativa por defecto | Leen `AGENTS.md` directamente desde la raíz. |
| **Claude Code (`>= 2.1.277`)** | Nativa condicional | Lee `AGENTS.md` solo si **no existe ningún `CLAUDE.md`** en el directorio del proyecto ni en sus directorios padres; un `~/.claude/CLAUDE.md` a nivel de usuario NO bloquea el fallback a `AGENTS.md` (entornos Bedrock/sin telemetría requieren `>= 2.1.281`). |
| **Gemini CLI** | Requiere configuración | Lee `GEMINI.md` por defecto. Para leer `AGENTS.md` sin crear `GEMINI.md`, añade `{"context": {"fileName": ["AGENTS.md", "GEMINI.md"]}}` en `~/.gemini/settings.json` (usuario) o `.gemini/settings.json`. |

## 4. Gobernanza de Skills (`SKILL.md`) y servidores MCP
Antes de incorporar una skill de terceros o un servidor MCP al equipo:
1. Fija la fuente a una versión inmutable o commit SHA auditable.
2. Inspecciona todo el contenido (`SKILL.md`, `scripts/`, permisos y destinos de red) buscando instrucciones ocultas o exfiltración (OWASP `ASI04`).
3. Asigna principio de mínimo privilegio: solo lectura por defecto y **cero credenciales de producción**.
4. Registra la aprobación mediante PR revisado por CODEOWNERS de seguridad/plataforma.
5. **Permisos por parámetro en herramientas MCP (mínimo privilegio):** restringe `allow`/`ask`/`deny` no solo por nombre de herramienta sino también por argumento o alcance (ej. repositorio, proyecto o ruta), aplicado en el proxy/servidor MCP o en el harness de ejecución. *(Nota opcional de ejemplo — no obligatoria ni vinculante al kit: en Claude Code v2.1.352 las reglas por parámetro como `mcp__github__create_pull_request(repo:acme*)` aplican solo a `deny`/`ask` (no a `allow`), evalúan campos top-level JSON y no coinciden si se omite un parámetro opcional.)*

## 5. Aislamiento de ejecución (defensa previa al commit)
- Los Git hooks (Lefthook) solo actúan al ejecutar `git commit` / `git push`; no impiden que un agente lea archivos locales durante la sesión.
- Por ello, mantén el workspace **libre de secretos reales** (usa datos ficticios en desarrollo o inyección en tiempo de ejecución) y ejecuta agentes con acceso a terminal preferiblemente dentro de `.devcontainer/` o un sandbox OCI (AAIF OpenSandbox) sin acceso a `~/.ssh`, `~/.aws` ni `~/.kube`.
- Ningún agente debe tener credenciales para hacer `git push --force`, publicar paquetes ni desplegar a producción.
- Al trabajar con `git worktree` en paralelo, verifica siempre que no se eliminen directorios montados o enlazados dentro del árbol antes de limpiar un worktree (`git worktree remove`).

## 6. Transparencia en Pull Requests
- Usa el checklist de `.github/PULL_REQUEST_TEMPLATE.md` para declarar verificación humana y áreas críticas tocadas.
- **Revisión de ramas apiladas (*stacked PRs*):** cuando una entrega se divide en PRs encadenados, soporta revisión secuencial por cada PR (con comentarios acotados a su diff) mediante flujo estándar de Git/CI (`gh`, scripts propios o herramientas como Graphite). *(Nota opcional de ejemplo: Claude Code v2.1.352 añade `/code-review --stack --comment`, que depende de un gestor de stack como Graphite o `git-town`; en otros agentes el flujo equivalente es manual o vía CLI `gh`.)*

## 7. Observabilidad sin exponer entradas sensibles
- En telemetría y OpenTelemetry (OTel), registra únicamente **nombres** de herramientas MCP, skills y plugins invocados, **sin payloads, prompts ni argumentos**, para evitar fugas de secretos o PII en plataformas de logs. *(Nota opcional de ejemplo: en Claude Code v2.1.352 este comportamiento se controla con `OTEL_LOG_TOOL_NAMES`.)*
