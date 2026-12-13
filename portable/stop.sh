#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
PY="$BASE/venv/bin/python"
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"

export PATH="$PREFIX/bin:$PATH"
export TMPDIR="${TMPDIR:-$PREFIX/tmp}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-$PREFIX/tmp/xpra-runtime}"

DISPLAY_NUM="${XPRA_DISPLAY:-100}"

exec "$PY" "$BASE/bin/xpra-launcher.py" stop ":$DISPLAY_NUM"
