#!/bin/sh
set -eu
export LC_ALL=C

ERRORS=0
MAX_AGENTS_LINES=60

# 1. Verificar existencia y límite de líneas de AGENTS.md
if [ ! -f "AGENTS.md" ]; then
  echo "[ERROR] Falta AGENTS.md en la raíz del repositorio." >&2
  ERRORS=$((ERRORS + 1))
else
  LINES=$(wc -l < "AGENTS.md" | tr -d ' ')
  if [ "$LINES" -gt "$MAX_AGENTS_LINES" ]; then
    echo "[ERROR] AGENTS.md tiene $LINES líneas (máximo permitido: $MAX_AGENTS_LINES). Mueve flujos largos a .agents/skills/." >&2
    ERRORS=$((ERRORS + 1))
  fi
fi

# 2. Bloquear archivos y carpetas duplicadas acopladas a un solo proveedor IA
# Dentro de Git usa git ls-files (--cached --others --exclude-standard) para respetar .gitignore
# y no bloquear archivos personales ignorados como CLAUDE.local.md.
VENDOR_REGEX='(^|/)(CLAUDE\.md|CLAUDE\.local\.md|GEMINI\.md|AGENT\.md|QWEN\.md|\.cursorrules|\.windsurfrules|\.clinerules|\.continuerules|\.aider\.conf\.yml|\.claude/settings\.json|\.claude/settings\.local\.json|\.claude/CLAUDE\.md|\.claude/rules(/|$)|\.cursor/rules(/|$)|\.windsurf/rules(/|$)|\.roo/rules(/|$)|\.kiro/steering(/|$)|\.amazonq/rules(/|$)|\.junie/guidelines\.md|\.github/copilot-instructions\.md|\.github/instructions(/|$)|\.github/prompts(/|$))$'

IN_GIT=0
if command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then IN_GIT=1; fi

if [ "$IN_GIT" -eq 1 ]; then
  GIT_FILES=$(git -c core.quotePath=false ls-files --cached --others --exclude-standard)
  FOUND_VENDOR=$(printf '%s\n' "$GIT_FILES" | tr -d '\r' | grep -E "$VENDOR_REGEX" || true)
else
  FOUND_VENDOR=$(find . \
    \( -type d \( -name '.git' -o -name 'node_modules' -o -name '.venv' -o -name 'vendor' -o -name 'target' -o -name 'dist' -o -name 'build' \) \) -prune -o \
    -print 2>/dev/null | sed 's|^\./||' | tr -d '\r' | grep -E "$VENDOR_REGEX" || true)
fi

if [ -n "$FOUND_VENDOR" ]; then
  echo "[ERROR] Rutas propietarias de proveedor IA detectadas:" >&2
  printf '%s\n' "$FOUND_VENDOR" >&2
  echo "        Usa AGENTS.md y .agents/skills/ como única fuente de verdad agnóstica." >&2
  ERRORS=$((ERRORS + 1))
fi

# 3. Validar frontmatter de cada skill en .agents/skills/*/SKILL.md (spec agentskills.io)
# Soporta UTF-8 BOM, CRLF y description multilínea YAML (|, >, |-, >- o continuación indentada).
if [ -d ".agents/skills" ]; then
  for skill_entry in .agents/skills/*; do
    [ -d "$skill_entry" ] || continue
    skill_file="$skill_entry/SKILL.md"
    if [ ! -f "$skill_file" ]; then
      echo "[ERROR] $skill_entry no contiene SKILL.md (requerido por spec agentskills.io)." >&2
      ERRORS=$((ERRORS + 1))
      continue
    fi
    skill_dir=$(basename "$skill_entry")
    if ! awk -v dir="$skill_dir" -v file="$skill_file" '
      function utf8_len(s, tmp) { tmp = s; gsub(/[\200-\277]/, "", tmp); return length(tmp) }
      function is_quoted(s, q) { if (length(s) < 2) return 0; q = substr(s, 1, 1); return ((q == "\"" || q == sq) && substr(s, length(s), 1) == q) }
      function strip_quotes(s) { return is_quoted(s) ? substr(s, 2, length(s) - 2) : s }
      BEGIN {
        in_fm = 0; closed = 0; name = ""; desc = ""; in_desc = 0; err = 0;
        sq = sprintf("%c", 39);
      }
      {
        sub(/\r$/, "")
        if (NR == 1) {
          sub(/^\357\273\277/, "")
          if ($0 != "---") {
            printf "[ERROR] %s debe iniciar con frontmatter YAML (---).\n", file > "/dev/stderr"
            err = 1; exit 1
          }
          in_fm = 1; next
        }
        if (in_fm && $0 == "---") {
          closed = 1; in_fm = 0; in_desc = 0; exit 0
        }
        if (in_fm) {
          if (in_desc) {
            if ($0 ~ /^[[:space:]]+/) {
              line = $0; sub(/^[[:space:]]+/, "", line)
              desc = (desc == "" ? line : desc " " line)
              next
            } else if ($0 ~ /^[[:space:]]*$/) {
              next
            } else {
              in_desc = 0
            }
          }
          if ($0 ~ /^name:([[:space:]]|$)/) {
            val = $0; sub(/^name:[[:space:]]*/, "", val); sub(/[[:space:]]+$/, "", val); name = strip_quotes(val)
          } else if ($0 ~ /^description:([[:space:]]|$)/) {
            val = $0; sub(/^description:[[:space:]]*/, "", val); sub(/[[:space:]]+$/, "", val)
            if (val == "" || val ~ /^[|>]([1-9][-+]?|[-+][1-9]?)?$/) {
              in_desc = 1
            } else if (is_quoted(val)) {
              desc = strip_quotes(val); in_desc = 0
            } else {
              desc = val; in_desc = 1
            }
          }
        }
      }
      END {
        if (err) exit 1
        if (!closed) {
          printf "[ERROR] %s no cierra el frontmatter YAML con ---.\n", file > "/dev/stderr"
          exit 1
        }
        if (name == "") {
          printf "[ERROR] %s no define el campo obligatorio name.\n", file > "/dev/stderr"
          exit 1
        }
        if (length(name) > 64 || name !~ /^[a-z0-9]+(-[a-z0-9]+)*$/) {
          printf "[ERROR] %s: name (%s) debe tener 1-64 caracteres en minúsculas, números y guiones simples (spec agentskills.io).\n", file, name > "/dev/stderr"
          exit 1
        }
        if (name != dir) {
          printf "[ERROR] %s: name (%s) debe coincidir exactamente con la carpeta (%s).\n", file, name, dir > "/dev/stderr"
          exit 1
        }
        dlen = utf8_len(desc)
        if (dlen < 1 || dlen > 1024) {
          printf "[ERROR] %s: description debe tener entre 1 y 1024 caracteres (actual: %d).\n", file, dlen > "/dev/stderr"
          exit 1
        }
      }
    ' "$skill_file"; then
      ERRORS=$((ERRORS + 1))
    fi
  done
fi

# 4. Evitar archivos .env reales versionados en Git (.env.example/.sample/.template permitidos)
if [ "$IN_GIT" -eq 1 ]; then
  TRACKED_FILES=$(git -c core.quotePath=false ls-files)
  TRACKED_ENV=$(printf '%s\n' "$TRACKED_FILES" | tr -d '\r' | grep -E '(^|/)\.env($|\.)' | grep -Ev '(^|/)\.env\.(example|sample|template)$' || true)
  if [ -n "$TRACKED_ENV" ]; then
    echo "[ERROR] Archivos .env sensibles detectados en Git:" >&2
    printf '%s\n' "$TRACKED_ENV" >&2
    ERRORS=$((ERRORS + 1))
  fi
fi

# 5. Avisar (o fallar con STRICT_PLACEHOLDERS=1) si quedan placeholders de plantilla sin personalizar
PLACEHOLDER_FOUND=0
for org_doc in .github/CODEOWNERS docs/architecture.md docs/threat-model.md docs/quality-map.md; do
  if [ -f "$org_doc" ] && grep -q '@tu-org/' "$org_doc"; then
    echo "[AVISO] $org_doc contiene placeholders '@tu-org/'. Reemplázalos por tu organización/equipos reales." >&2
    PLACEHOLDER_FOUND=1
  fi
done
if [ -f "SECURITY.md" ] && grep -q 'security@tu-dominio\.example' "SECURITY.md"; then
  echo "[AVISO] SECURITY.md contiene el correo de ejemplo 'security@tu-dominio.example'. Actualízalo antes de publicar." >&2
  PLACEHOLDER_FOUND=1
fi
if [ "$PLACEHOLDER_FOUND" -eq 1 ] && [ "${STRICT_PLACEHOLDERS:-0}" = "1" ]; then
  echo "[ERROR] Placeholders de plantilla detectados con STRICT_PLACEHOLDERS=1." >&2
  ERRORS=$((ERRORS + 1))
fi

if [ "$ERRORS" -gt 0 ]; then
  echo "[FALLO] Política del kit SDLC incumplida ($ERRORS errores)." >&2
  exit 1
fi

echo "[OK] Política agnóstica del kit verificada (AGENTS.md <= $MAX_AGENTS_LINES líneas, sin duplicados vendor, skills conformes a agentskills.io)."
