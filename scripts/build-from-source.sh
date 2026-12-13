#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
XPRA_VERSION="${XPRA_VERSION:-$(cat "$BASE/VERSION" 2>/dev/null || echo "7.0.1")}"
PYVER="$(python -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
ARCH="$(uname -m)"
BUILD="$BASE/build"
VENV="$BUILD/venv"
SRC="$BUILD/xpra-$XPRA_VERSION"
DIST="$BASE/dist"
BUNDLE="xpra-portable-${XPRA_VERSION}-termux-${ARCH}-py${PYVER//./}.tar.gz"

printf '%s\n' "$XPRA_VERSION" > "$BASE/VERSION"
printf '%s\n' "$PYVER" > "$BASE/PYTHON_VERSION"

if [ "$ARCH" != "aarch64" ]; then
  echo "Arquitectura no soportada: $ARCH (se espera aarch64)" >&2
  exit 1
fi

if ! command -v pkg >/dev/null 2>&1; then
  echo "Este script debe ejecutarse en Termux." >&2
  exit 1
fi

echo "==> Instalando dependencias"
"$BASE/scripts/install-deps.sh"
pkg install -y python-pip clang make pkg-config binutils

echo "==> Creando entorno virtual"
rm -rf "$BUILD"
mkdir -p "$BUILD" "$DIST"
python -m venv --system-site-packages "$VENV"
source "$VENV/bin/activate"
pip install --upgrade pip setuptools wheel 'cython>=3.1,<3.2'

echo "==> Descargando Xpra $XPRA_VERSION"
SDIST_URL="$(XPRA_VERSION="$XPRA_VERSION" python - <<'PY'
import json, os, urllib.request

version = os.environ["XPRA_VERSION"]
with urllib.request.urlopen(f"https://pypi.org/pypi/xpra/{version}/json") as response:
    data = json.load(response)

for item in data["urls"]:
    if item["packagetype"] == "sdist":
        print(item["url"])
        break
else:
    raise SystemExit("No se encontró el sdist de Xpra")
PY
)"
curl -L --fail -o "$BUILD/xpra-$XPRA_VERSION.tar.gz" "$SDIST_URL"
tar xf "$BUILD/xpra-$XPRA_VERSION.tar.gz" -C "$BUILD"

echo "==> Compilando Xpra"
export CFLAGS="--target=aarch64-linux-android26 -O1"
export LDFLAGS="-lm"
export XPRA_EXTRA_BUILD_ARGS="\
--without-gtk3 --without-gtk_x11 --without-cairo --without-opengl \
--without-audio --without-printing --without-webcam --without-mdns \
--without-notifications --without-dbus --without-xinput --without-uinput \
--without-pam --without-landlock --without-seccomp --without-zstd \
--without-brotli --without-qrencode --without-vsock --without-netdev --without-proc \
--without-wayland_client --without-wayland_server \
--without-enc_x264 --without-openh264 --without-nvidia --without-vpx \
--without-webp --without-jpeg_encoder --without-jpeg_decoder --without-avif \
--without-jph --without-de265 --without-argb --without-csc_cython \
--without-csc_libyuv --without-pytorch --without-gstreamer --without-dmabuf \
--without-pipewire --without-amf --without-vt --without-vpl --without-libva \
--without-mf_encoder --without-mf_decoder --without-v4l2 --without-evdi \
--without-drm --without-dav1d"
cd "$SRC"
pip install --no-build-isolation --no-deps .

echo "==> Aplicando parche getloadavg"
python - <<'PY'
import importlib.util
import pathlib

spec = importlib.util.find_spec("xpra.util.system")
path = pathlib.Path(spec.origin)
src = path.read_text()
old = "    if POSIX:\n        return tuple(int(v) for v in os.getloadavg())\n"
new = (
    "    if POSIX:\n"
    "        try:\n"
    "            return tuple(int(v) for v in os.getloadavg())\n"
    "        except (AttributeError, OSError):\n"
    "            pass\n"
)
if old in src:
    path.write_text(src.replace(old, new))
    print("Parcheado:", path)
else:
    print("Ya parcheado o patrón no encontrado")
PY

python -c "from xpra.util.system import getloadavg; print('getloadavg:', getloadavg())"

echo "==> Instalando cliente HTML5"
rm -rf "$BUILD/xpra-html5"
git clone --depth 1 https://github.com/Xpra-org/xpra-html5.git "$BUILD/xpra-html5"
mkdir -p "$VENV/share/xpra"
rm -rf "$VENV/share/xpra/html5"
cp -a "$BUILD/xpra-html5/html5" "$VENV/share/xpra/"

echo "==> Creando bundle portable"
PORTABLE="$BUILD/xpra-portable"
rm -rf "$PORTABLE"
mkdir -p "$PORTABLE/bin"
cp -a "$VENV" "$PORTABLE/venv"
cp "$BASE/portable/xpra-launcher.py" "$PORTABLE/bin/xpra-launcher.py"
cp "$BASE/portable/run.sh" "$PORTABLE/bin/run.sh"
cp "$BASE/portable/stop.sh" "$PORTABLE/bin/stop.sh"
cp "$BASE/scripts/install-deps.sh" "$PORTABLE/install-deps.sh"
chmod +x "$PORTABLE/bin/run.sh" "$PORTABLE/bin/stop.sh" "$PORTABLE/install-deps.sh"

echo "==> Reduciendo tamaño"
SP="$PORTABLE/venv/lib/python$PYVER/site-packages"
rm -rf \
  "$SP"/pip "$SP"/pip-*.dist-info \
  "$SP"/setuptools "$SP"/setuptools-*.dist-info \
  "$SP"/_distutils_hack "$SP"/distutils-precedence.pth \
  "$SP"/wheel "$SP"/wheel-*.dist-info \
  "$SP"/Cython "$SP"/cython-*.dist-info \
  "$SP"/packaging "$SP"/packaging-*.dist-info
rm -f \
  "$PORTABLE/venv/bin/pip" \
  "$PORTABLE/venv/bin/pip3" \
  "$PORTABLE/venv/bin/pip3.14" \
  "$PORTABLE/venv/bin/cython" \
  "$PORTABLE/venv/bin/cygdb" \
  "$PORTABLE/venv/bin/cythonize" \
  "$PORTABLE/venv/bin/wheel"
find "$PORTABLE/venv" -name "__pycache__" -type d -prune \
  -exec rm -rf {} + 2>/dev/null || true
find "$PORTABLE/venv" -name "*.pyc" -delete 2>/dev/null || true

echo "==> Empaquetando"
tar czf "$DIST/$BUNDLE" -C "$BUILD" xpra-portable
( cd "$DIST" && sha256sum "$BUNDLE" > "$BUNDLE.sha256" )

echo "Listo:"
echo "  $DIST/$BUNDLE"
echo "  $DIST/$BUNDLE.sha256"
echo
echo "Prueba:"
echo "  tar xzf \"$DIST/$BUNDLE\" -C \"\$HOME\""
echo "  \"\$HOME/xpra-portable/install-deps.sh\""
echo "  \"\$HOME/xpra-portable/bin/run.sh\""
echo
echo "Commitear el bundle (Opción B):"
echo "  git add dist/"
echo "  git commit -m \"Actualizar bundle portable\""
echo
echo "Opcional, publicar un release:"
echo "  gh release create \"v$XPRA_VERSION-termux\" \"$DIST/$BUNDLE\" \"$DIST/$BUNDLE.sha256\""
