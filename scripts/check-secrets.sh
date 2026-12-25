#!/bin/sh
set -eu

MODE="${1:---staged}"
SCRIPT_DIR=$(cd "$(dirname "$0")" 2>/dev/null && pwd) || SCRIPT_DIR="."

if ! command -v gitleaks >/dev/null 2>&1; then
  echo "[AVISO] 'gitleaks' no está instalado en esta máquina." >&2
  echo "        Instala gitleaks >= 8.25.0 (https://github.com/gitleaks/gitleaks/releases)." >&2
  if [ "${CI:-false}" = "true" ] || [ "${STRICT_SECRETS:-0}" = "1" ]; then
    echo "[ERROR] Escaneo de secretos obligatorio en modo estricto/CI." >&2
    exit 1
  fi
  exit 0
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "[INFO] No es un repositorio Git; ejecutando escaneo de directorio con Gitleaks."
  exec gitleaks dir . --config "${SCRIPT_DIR}/../.gitleaks.toml" --ignore-gitleaks-allow --redact --verbose
fi

REPO_ROOT=$(git rev-parse --show-toplevel)
CONFIG_FILE="${REPO_ROOT}/.gitleaks.toml"

case "$MODE" in
  --staged)
    exec gitleaks git --pre-commit --staged --config "$CONFIG_FILE" --ignore-gitleaks-allow --redact --verbose
    ;;
  --branch)
    # Si el repositorio aún no tiene commits (HEAD sin historial), no hay rango que escanear
    if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
      echo "[OK] Sin commits en el historial local para escanear."
      exit 0
    fi

    # Escaneo rápido para pre-push: solo commits nuevos respecto a upstream o rama base
    if UPSTREAM=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null); then
      RANGE="${UPSTREAM}..HEAD"
    elif ORIGIN_HEAD=$(git rev-parse --abbrev-ref --symbolic-full-name origin/HEAD 2>/dev/null); then
      RANGE="${ORIGIN_HEAD}..HEAD"
    elif git rev-parse --verify origin/main >/dev/null 2>&1; then
      RANGE="origin/main..HEAD"
    elif git rev-parse --verify main >/dev/null 2>&1 && [ "$(git rev-parse --abbrev-ref HEAD)" != "main" ]; then
      RANGE="main..HEAD"
    else
      RANGE=""
    fi

    if [ -n "$RANGE" ]; then
      if [ -z "$(git rev-list "$RANGE" 2>/dev/null || true)" ]; then
        echo "[OK] Sin commits nuevos en el rango ${RANGE} para escanear."
        exit 0
      fi
      exec gitleaks git "$REPO_ROOT" --log-opts="$RANGE" --config "$CONFIG_FILE" --ignore-gitleaks-allow --redact --verbose
    fi
    echo "[AVISO] Sin rama base/upstream detectable (p. ej. detached HEAD o main sin remoto); escaneando historial completo." >&2
    exec gitleaks git "$REPO_ROOT" --config "$CONFIG_FILE" --ignore-gitleaks-allow --redact --verbose
    ;;
  --repo)
    if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
      echo "[OK] Sin commits en el historial local para escanear."
      exit 0
    fi
    exec gitleaks git "$REPO_ROOT" --config "$CONFIG_FILE" --ignore-gitleaks-allow --redact --verbose
    ;;
  *)
    echo "[ERROR] Modo no reconocido: $MODE (usa --staged, --branch o --repo)." >&2
    exit 1
    ;;
esac
