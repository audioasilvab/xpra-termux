#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
PY="$BASE/venv/bin/python"

if [ ! -x "$PY" ]; then
  echo "Error: no se encontró $PY" >&2
  exit 1
fi

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
export PATH="$PREFIX/bin:$PATH"
export TMPDIR="${TMPDIR:-$PREFIX/tmp}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-$PREFIX/tmp/xpra-runtime}"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

DISPLAY_NUM="${XPRA_DISPLAY:-100}"
PORT="${XPRA_PORT:-10000}"
BIND="${XPRA_BIND:-127.0.0.1}"
START="${XPRA_START:-aterm}"
DAEMON="${XPRA_DAEMON:-no}"

command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock || true

exec "$PY" "$BASE/bin/xpra-launcher.py" start ":$DISPLAY_NUM" \
  --xvfb=Xvfb \
  --start="$START" \
  --bind-tcp="$BIND:$PORT" \
  --html=on \
  --daemon="$DAEMON" \
  --dpi=96 \
  --mdns=no \
  --audio=no \
  --notifications=no \
  --webcam=no \
  --printing=no \
  "$@"
