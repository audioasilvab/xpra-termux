#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$BASE/xpra-portable/bin/stop.sh"

if [ ! -x "$TARGET" ]; then
  echo "No se encontró xpra-portable. Ejecuta primero: ./scripts/bootstrap.sh" >&2
  exit 1
fi

exec "$TARGET" "$@"
