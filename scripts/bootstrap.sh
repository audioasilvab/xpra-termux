#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(cat "$BASE/VERSION" 2>/dev/null || echo "7.0.1")"
PYVER="$(cat "$BASE/PYTHON_VERSION" 2>/dev/null || echo "3.14")"
ARCH="$(uname -m)"
BUNDLE="xpra-portable-${VERSION}-termux-${ARCH}-py${PYVER//./}.tar.gz"
TARGET="$BASE/xpra-portable"

INSTALLED_PYVER="$(python -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")' 2>/dev/null || true)"
if [ -n "$INSTALLED_PYVER" ] && [ "$INSTALLED_PYVER" != "$PYVER" ]; then
  echo "Advertencia: este bundle requiere Python $PYVER y tienes $INSTALLED_PYVER." >&2
  echo "Puede que las extensiones .so no carguen; recompila para tu versión." >&2
fi

if [ -x "$TARGET/bin/run.sh" ]; then
  echo "Ya existe $TARGET; no se extrae de nuevo."
  exit 0
fi

if [ ! -f "$BASE/dist/$BUNDLE" ]; then
  echo "No se encontró dist/$BUNDLE." >&2
  echo "Asegúrate de haber clonado el repositorio completo (Opción B)." >&2
  exit 1
fi

if [ -f "$BASE/dist/$BUNDLE.sha256" ]; then
  echo "==> Verificando checksum"
  ( cd "$BASE/dist" && sha256sum -c "$BUNDLE.sha256" )
fi

echo "==> Extrayendo bundle incluido en el repositorio: dist/$BUNDLE"
tar xzf "$BASE/dist/$BUNDLE" -C "$BASE"

echo "Listo. Ahora ejecuta:"
echo "  ./scripts/run.sh"
