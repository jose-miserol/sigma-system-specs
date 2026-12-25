#!/bin/sh
set -eu

# Instala gitleaks v8.30.1 y lefthook v2.2.2 verificados por SHA-256 (x86_64 y arm64)
# Diseñado para .devcontainer/devcontainer.json (Ubuntu 24.04) sin depender de versiones antiguas de apt.

if [ "$(uname -s)" != "Linux" ]; then
  echo "[ERROR] bootstrap-devcontainer.sh está diseñado solo para Linux (detectado: $(uname -s))." >&2
  exit 1
fi

ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64)
    GL_ARCH="x64"
    GL_SHA256="551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb"
    LH_ARCH="x86_64"
    LH_SHA256="2b8d7fd52771f26d7a50260ef10cd6fe704d66f60102e566362b84da09884ab7"
    ;;
  aarch64|arm64)
    GL_ARCH="arm64"
    GL_SHA256="e4a487ee7ccd7d3a7f7ec08657610aa3606637dab924210b3aee62570fb4b080"
    LH_ARCH="aarch64"
    LH_SHA256="5e11944542e9889078d2300495882aa854d63854a664d09c5637df0bbc21c0e1"
    ;;
  *)
    echo "[ERROR] Arquitectura no soportada por bootstrap-devcontainer.sh: $ARCH" >&2
    exit 1
    ;;
esac

SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
  SUDO="sudo"
fi

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

# 1. Gitleaks v8.30.1 (MIT): instalar si falta o si la versión instalada es < 8.25.0 (o desconocida)
GL_NEEDS_INSTALL=0
if ! command -v gitleaks >/dev/null 2>&1; then
  GL_NEEDS_INSTALL=1
else
  GL_CURRENT=$(gitleaks version 2>/dev/null | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 || true)
  if [ -n "$GL_CURRENT" ]; then
    GL_MEETS_MIN=$(printf '%s\n' "$GL_CURRENT" | awk -F. '{ print ($1 > 8 || ($1 == 8 && $2 >= 25)) ? 1 : 0 }')
    [ "$GL_MEETS_MIN" -eq 1 ] || GL_NEEDS_INSTALL=1
  else
    GL_NEEDS_INSTALL=1
  fi
fi

if [ "$GL_NEEDS_INSTALL" -eq 1 ]; then
  GL_URL="https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_${GL_ARCH}.tar.gz"
  curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --retry-all-errors "$GL_URL" -o "$TMP_DIR/gitleaks.tar.gz"
  echo "${GL_SHA256}  $TMP_DIR/gitleaks.tar.gz" | sha256sum -c -
  tar -xzf "$TMP_DIR/gitleaks.tar.gz" -C "$TMP_DIR" gitleaks
  $SUDO install -m 0755 "$TMP_DIR/gitleaks" /usr/local/bin/gitleaks
fi

# 2. Lefthook v2.2.2 (MIT)
if ! command -v lefthook >/dev/null 2>&1; then
  LH_URL="https://github.com/evilmartians/lefthook/releases/download/v2.2.2/lefthook_2.2.2_Linux_${LH_ARCH}.gz"
  curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --retry-all-errors "$LH_URL" -o "$TMP_DIR/lefthook.gz"
  echo "${LH_SHA256}  $TMP_DIR/lefthook.gz" | sha256sum -c -
  gzip -dc "$TMP_DIR/lefthook.gz" > "$TMP_DIR/lefthook"
  $SUDO install -m 0755 "$TMP_DIR/lefthook" /usr/local/bin/lefthook
fi

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  lefthook install
fi

echo "[OK] DevContainer inicializado con gitleaks v8.30.1 y lefthook v2.2.2 verificados por SHA-256."
