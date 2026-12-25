# Guía rápida de OpenSpec v2.x (Opcional y Multi-Agente)

> **Nota de portabilidad:** La fuente de verdad del proyecto son las especificaciones en Markdown (escenarios GIVEN/WHEN/THEN con palabras clave `SHALL`/`MUST` en inglés) bajo `openspec/specs/`. OpenSpec CLI es una herramienta opcional para automatizar deltas; si tu equipo decide no usarla, conserva la misma estructura de carpetas y escenarios Markdown.

## 1. Instalación (sin acoplarse a Node.js)
```bash
# Opción 1 (recomendada, agnóstica al stack — binario standalone macOS/Linux):
curl -fsSL https://openspec.dev/cli/install.sh | sh

# Opción 2 (si ya usas Node.js 22.20+):
npm install -g @fission-ai/openspec@latest
```

## 2. Inicialización única en el repositorio
`openspec/config.yaml` ya fija `skillsScope: project` y `githubCopilot.cloudAgent: false`. Para inicializar sin generar archivos de Copilot Cloud ejecuta:
```bash
openspec init --scope project --no-copilot-cloud --tools agents
```
*Importante:*
- El perfil `core` por defecto instala `explore`, `propose`, `apply`, `update`, `sync`, `archive` y la skill router `openspec`. Si quieres usar el flujo opcional `verify`, actívalo explícitamente con `openspec config profile && openspec update`.
- `openspec init --scope project` escribe las skills canónicas en `.agents/skills/` y, según los clientes seleccionados, puede crear enlaces simbólicos (o copias en Windows) en carpetas de skills como `.claude/skills/` o `.cursor/skills/`. Esos enlaces de skills **no** entran en conflicto con `scripts/check-agent-policy.sh` (que solo bloquea archivos/carpetas de instrucciones duplicadas como `CLAUDE.md`, `.claude/rules/`, `.cursor/rules/` o `.github/copilot-instructions.md`).

## 3. Invocación agnóstica por agente
La sintaxis del chat varía según el cliente de agente que use cada miembro del equipo:
| Cliente / agente | Cómo invocar una skill de OpenSpec |
| :--- | :--- |
| Clientes con slash commands (`/`) | `/openspec-propose <nombre-cambio>` |
| Clientes con prefijo `$` (ej. Codex CLI) | `$openspec-propose <nombre-cambio>` |
| Clientes con `/skill:` | `/skill:openspec-propose <nombre-cambio>` |
| Cualquier agente compatible con AAIF `SKILL.md` | Lenguaje natural invocando la skill router `openspec` (ej. *"Usa la skill openspec-propose para..."*) |

## 4. Flujo diario recomendado
1. **Explorar (`openspec-explore`):** Analizar el problema sin modificar archivos.
2. **Proponer (`openspec-propose <nombre-cambio>`):** Crea `openspec/changes/<nombre-cambio>/` con `proposal.md`, deltas, `design.md` y `tasks.md`.
3. **Revisión humana del delta:** Aprobar alcance y contratos antes de escribir código (usa `openspec-update-change` si hay ajustes).
4. **Implementar (`openspec-apply-change`):** Ejecutar tarea por tarea con pruebas.
5. **Validación determinista (local y CI, modo no interactivo):**
   ```bash
   make spec-check
   # Ejecuta: openspec validate --all --strict --no-interactive
   # y openspec validate --archived --no-interactive (si existen cambios archivados)
   ```
6. *(Opcional, si activaste el perfil)* **Verificar coherencia (`openspec-verify-change`)**.
7. **Archivar (`openspec-archive-change`):** Fusiona los deltas en `openspec/specs/` y archiva con fecha.

*Advertencia legacy:* No uses los comandos eliminados `/openspec:proposal` / `/openspec:apply` (eliminados en v1.0). `/opsx:propose` / `/opsx:apply` son sintaxis legacy v1.x mantenida solo como alias de compatibilidad; en v2.x preferir `/openspec-propose` y `/openspec-apply-change`.
