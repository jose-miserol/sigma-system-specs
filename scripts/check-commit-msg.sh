#!/bin/sh
set -eu

if [ "$#" -lt 1 ] || [ ! -f "$1" ]; then
  echo "[ERROR] Uso: sh scripts/check-commit-msg.sh <archivo-mensaje-commit>" >&2
  exit 1
fi

FIRST_LINE=$(tr -d '\r' < "$1" | awk '!/^[[:space:]]*$/ && !/^#/ { print; exit }')

# Permitir commits automáticos estándar de Git
case "$FIRST_LINE" in
  "Merge "*|"Revert "*|"fixup! "*|"squash! "*|"amend! "*)
    exit 0
    ;;
esac

PATTERN='^(feat|fix|refactor|perf|docs|test|build|ci|chore|revert)(\([a-z0-9._/-]+\))?!?: [^[:space:]].{0,99}$'
if ! printf '%s\n' "$FIRST_LINE" | grep -Eq "$PATTERN"; then
  echo "[ERROR] Mensaje de commit inválido según Conventional Commits:" >&2
  echo "  Recibido: $FIRST_LINE" >&2
  echo "  Esperado: <tipo>(<alcance opcional>)[!]: <descripción corta>" >&2
  echo "  Tipos: feat, fix, refactor, perf, docs, test, build, ci, chore, revert" >&2
  exit 1
fi
