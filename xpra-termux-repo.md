# Xpra Termux en GitHub: repositorio, binarios y compilación

Esta guía explica cómo llevar este proyecto a GitHub para que otras personas
puedan:

1. **Solo ejecutarlo**: clonar el repositorio, extraer el bundle incluido,
   instalar dependencias nativas y arrancar Xpra sin compilar.
2. **Compilarlo desde cero**: reproducir la compilación completa en Termux con
   un script y generar un nuevo bundle portable.

La idea es separar claramente:

- El **código, los scripts y el bundle portable** viven en el repositorio Git.
- El bundle se commitea en `dist/` (Opción B), así que no dependes de GitHub
  Releases para instalar.
- La documentación explica cómo extraerlo, actualizarlo y, opcionalmente,
  publicar un release.

---

## 1. Estructura recomendada del repositorio

```text
xpra-termux/
├── README.md                       # Portada y guía rápida para usuarios finales
├── logo-xpra-temux.png             # Logo de la portada
├── xpra-portable.md                # Cómo crear la carpeta portable
├── xpra-termux-repo.md             # Esta guía de repositorio y releases
├── LICENSE                         # Licencia del proyecto y notas de terceros
├── SOURCE.md                       # Enlaces y versiones del código fuente upstream
├── CHANGELOG.md                    # Historial de versiones
├── VERSION                         # Versión de Xpra empaquetada, ej: 7.0.1
├── PYTHON_VERSION                  # Versión menor de Python, ej: 3.14
├── .gitignore
│
├── docs/
│   ├── build-from-source.md        # Guía manual de compilación (el README actual)
│   └── troubleshooting.md          # Problemas conocidos y soluciones
│
├── scripts/
│   ├── bootstrap.sh                # Verifica y extrae el bundle local de dist/
│   ├── install-deps.sh             # Instala dependencias nativas de Termux
│   ├── run.sh                      # Arranca el Xpra portable
│   ├── stop.sh                     # Detiene la sesión
│   └── build-from-source.sh        # Compila Xpra y genera el bundle
│
├── portable/
│   ├── xpra-launcher.py            # Lanzador que usa el Python del bundle
│   ├── run.sh                      # Script de arranque dentro del bundle
│   └── stop.sh                     # Script de parada dentro del bundle
│
├── dist/
│   ├── xpra-portable-7.0.1-termux-aarch64-py314.tar.gz
│   └── xpra-portable-7.0.1-termux-aarch64-py314.tar.gz.sha256
│
└── .github/
    └── workflows/
        └── release.yml             # Opcional: publicar el bundle commiteado
```

### Qué va en cada carpeta

- `README.md`: debe ser la portada. Explica qué es, cómo se instala rápido y
  enlaza a la documentación avanzada.
- `docs/build-from-source.md`: la guía larga de compilación. Puedes mover ahí el
  `README.md` actual y dejar la portada nueva en la raíz.
- `xpra-portable.md`: explica cómo convertir una instalación ya compilada en
  una carpeta portable.
- `scripts/`: scripts que el usuario ejecuta desde el repositorio.
- `portable/`: archivos que se copian dentro del bundle final.
- `dist/`: bundle portable y su checksum. En la Opción B se commitean ambos y
  `bootstrap.sh` los usa directamente.
- `.github/workflows/release.yml`: opcional. Solo publica un release a partir
  del bundle ya commiteado; no compila nada.

---

## 2. Archivos que debes subir

### Sí subir

| Archivo | Motivo |
| --- | --- |
| `README.md` | Portada y guía rápida |
| `logo-xpra-temux.png` | Logo de la portada |
| `docs/build-from-source.md` | Compilación manual reproducible |
| `xpra-portable.md` | Creación del bundle portable |
| `xpra-termux-repo.md` | Guía de publicación y estructura del repo |
| `docs/troubleshooting.md` | Soporte y errores comunes |
| `scripts/bootstrap.sh` | Verifica y extrae el bundle local |
| `scripts/install-deps.sh` | Dependencias nativas sin compilar |
| `scripts/run.sh` | Arranque desde el repo |
| `scripts/stop.sh` | Parada desde el repo |
| `scripts/build-from-source.sh` | Compilación automatizada |
| `portable/xpra-launcher.py` | Lanzador del bundle |
| `portable/run.sh` | Arranque dentro del bundle |
| `portable/stop.sh` | Parada dentro del bundle |
| `VERSION` | Versión de Xpra |
| `PYTHON_VERSION` | Versión de Python requerida |
| `LICENSE` | Licencia y cumplimiento GPL/MPL |
| `SOURCE.md` | Fuentes upstream y versiones exactas |
| `CHANGELOG.md` | Cambios por versión |
| `.gitignore` | Evitar subir basura |
| `dist/xpra-portable-*.tar.gz` | Bundle portable (Opción B) |
| `dist/xpra-portable-*.tar.gz.sha256` | Checksum del bundle (Opción B) |

### No subir

- `build/`, `xpra-build/`, `.venv/`, `venv/`: se regeneran.
- `xpra-portable/`: se genera y se empaqueta en `.tar.gz`.
- `xpra-html5/`: se clona durante el build; si quieres fijarlo, documenta el
  commit y usa un tarball en el release.
- `*.log`, `__pycache__/`, `*.pyc`, `*.pyo`: basura de ejecución.
- Rutas personales, tokens, contraseñas o claves SSH.

> En la Opción B, `dist/*.tar.gz` y `dist/*.sha256` **sí** se commitean. Si el
> bundle supera los 50 MB, usa Git LFS para no inflar el historial.

### `.gitignore` recomendado

```gitignore
# Builds y entornos
build/
xpra-build/
.venv/
venv/
xpra-portable/
xpra-html5/

# Logs y cachés
*.log
__pycache__/
*.py[cod]
.pytest_cache/

# Dist: Opción B. El bundle y su checksum SÍ se commitean.
# No añadas dist/*.tar.gz ni dist/*.sha256 aquí.

# Sistema
.DS_Store
```

---

## 3. Estrategia para distribuir los binarios

> Este repositorio usa la **Opción B**: el bundle se commitea en `dist/`.
> GitHub Releases queda como alternativa opcional.

### Opción A: GitHub Releases (alternativa)

El repositorio queda pequeño y el bundle se descarga desde un release.

Ventajas:

- No se ensucia el historial de Git con binarios.
- Cada release tiene su versión y sus checksums.
- `bootstrap.sh` puede descargar siempre el asset correcto.

Nombre recomendado del asset:

```text
xpra-portable-7.0.1-termux-aarch64-py314.tar.gz
xpra-portable-7.0.1-termux-aarch64-py314.tar.gz.sha256
```

Tag recomendado:

```text
v7.0.1-termux
```

URL de descarga:

```text
https://github.com/audioasilvab/xpra-termux/releases/download/v7.0.1-termux/xpra-portable-7.0.1-termux-aarch64-py314.tar.gz
```

### Opción B: commitear `dist/xpra-portable-*.tar.gz` (la usada aquí)

Permite `git clone` y ejecutar sin conexión a Releases.

Ventajas:

- Todo está en el clon.
- No depende de la API de GitHub.

Desventajas:

- El repositorio crece con cada versión.
- Si el archivo supera los 50 MB, conviene Git LFS.

Si eliges esta opción, no ignores `dist/*.tar.gz` y sube también el `.sha256`.

### Opción C: Git LFS

Para binarios grandes o varias versiones:

```bash
git lfs install
git lfs track "dist/*.tar.gz"
git add .gitattributes
```

No es necesaria para un único bundle de ~9 MB comprimido (~30 MB
descomprimido), pero es la opción ordenada si el proyecto crece.

---

## 4. Preparar el repositorio y subirlo a GitHub

### 4.1 Crear el repositorio local

```bash
cd xpra-termux

git init
git add README.md logo-xpra-temux.png xpra-portable.md xpra-termux-repo.md
git add docs scripts portable dist VERSION PYTHON_VERSION LICENSE SOURCE.md CHANGELOG.md .gitignore
git commit -m "Xpra nativo para Termux con bundle portable"
```

### 4.2 Crear el repositorio en GitHub

Crea el repositorio vacío en GitHub (sin README, sin licencia, sin `.gitignore`)
y luego:

```bash
git branch -M main
git remote add origin https://github.com/audioasilvab/xpra-termux.git
git push -u origin main
```

### 4.3 Crear el primer release (opcional)

> En la Opción B el bundle ya está en `dist/`; crear un release no es
> necesario para instalar. Solo sirve como comodidad para quien prefiera
> descargar un asset suelto.

Si tienes el bundle generado:

```bash
VERSION="$(cat VERSION)"
BUNDLE="dist/xpra-portable-${VERSION}-termux-aarch64-py314.tar.gz"

gh release create "v${VERSION}-termux" \
  "$BUNDLE" \
  "$BUNDLE.sha256" \
  --title "Xpra ${VERSION} para Termux" \
  --notes-file CHANGELOG.md
```

También puedes hacerlo desde la web de GitHub: **Releases → Draft a new
release**, subir el `.tar.gz` y el `.sha256`, y publicar.

### 4.4 Temas y descripción del repositorio

En GitHub, configura:

- Descripción: `Xpra nativo para Termux con cliente HTML5, sin proot-distro.`
- Topics: `termux`, `xpra`, `android`, `x11`, `html5`, `remote-desktop`.
- Website: opcional, puede ser la documentación o un release.

---

## 5. Guía para usuarios finales: solo ejecutar

Esta es la ruta para quien no quiere compilar nada.

### Requisitos

- Termux en Android 8.0 o superior.
- Arquitectura `aarch64`.
- Python 3.14 (el bundle está compilado para esa versión menor).
- Conexión a internet para el primer `pkg install` (el bundle ya viene en el
  repositorio).

### Paso a paso

```bash
pkg update -y
pkg install -y git curl

git clone https://github.com/audioasilvab/xpra-termux.git
cd xpra-termux

./scripts/install-deps.sh
./scripts/bootstrap.sh
./scripts/run.sh
```

Abre en el navegador del mismo dispositivo:

```text
http://127.0.0.1:10000/
```

Para acceso desde otro equipo de la red local:

```bash
XPRA_BIND=0.0.0.0 ./scripts/run.sh
```

Y abre `http://IP_DEL_DISPOSITIVO:10000/`.

Detener:

```bash
./scripts/stop.sh
```

### Si no quieres usar Git

Descarga el ZIP del repositorio desde GitHub y descomprímelo. El bundle ya
viaja dentro de `dist/`, así que no necesitas descargar un release:

```bash
# Tras descomprimir el ZIP del repositorio
cd xpra-termux
./scripts/install-deps.sh
./scripts/bootstrap.sh
./scripts/run.sh
```

### Notas para el usuario final

- La primera vez, `install-deps.sh` instala paquetes precompilados de Termux.
  No compila Xpra.
- Si `bootstrap.sh` no encuentra el bundle, revisa que `dist/` contenga el
  `.tar.gz` y que `VERSION` y `PYTHON_VERSION` coincidan con el nombre.
- Si el cliente nativo de Windows falla con `lz4 is not available`, el bundle
  no se compiló con `lz4`; usa un bundle correcto o recompila.
- Para acceso remoto, no expongas `0.0.0.0` sin autenticación. Usa SSH, Tailscale
  o una contraseña de Xpra.

---

## 6. Guía para compilar desde cero

Esta es la ruta para quien quiere reproducir el build y generar un nuevo bundle.

### Requisitos

- Termux actualizado.
- Arquitectura `aarch64`.
- Al menos 1.5 GB libres.
- Python 3.14.
- Paciencia: la compilación puede tardar varios minutos.

### Compilación automatizada

```bash
git clone https://github.com/audioasilvab/xpra-termux.git
cd xpra-termux

./scripts/build-from-source.sh
```

Al terminar, el bundle queda en:

```text
dist/xpra-portable-7.0.1-termux-aarch64-py314.tar.gz
dist/xpra-portable-7.0.1-termux-aarch64-py314.tar.gz.sha256
```

Pruébalo:

```bash
tar xzf dist/xpra-portable-7.0.1-termux-aarch64-py314.tar.gz -C "$HOME"
"$HOME/xpra-portable/install-deps.sh"
"$HOME/xpra-portable/bin/run.sh"
```

### Qué hace el script

1. Instala dependencias de compilación y ejecución.
2. Crea un entorno virtual con `--system-site-packages`.
3. Instala `pip`, `setuptools`, `wheel` y `cython>=3.1,<3.2`.
4. Descarga el sdist exacto de Xpra desde PyPI con `curl`.
5. Compila con:
   - `CFLAGS="--target=aarch64-linux-android26 -O1"`
   - `LDFLAGS="-lm"`
   - `XPRA_EXTRA_BUILD_ARGS` sin GTK, audio, códecs pesados, etc.
   - `--no-build-isolation --no-deps`
6. Aplica el parche obligatorio de `getloadavg`.
7. Clona el cliente HTML5 oficial y lo copia a `share/xpra/html5`.
8. Copia el entorno a `xpra-portable/venv`.
9. Añade los lanzadores `bin/xpra-launcher.py`, `bin/run.sh`, `bin/stop.sh`.
10. Recorta pip/Cython/setuptools para reducir tamaño.
11. Genera el `.tar.gz` y su checksum en `dist/`.
12. En la Opción B, commitea `dist/` para que el bundle viaje en el repo.

### Compilación manual

Si prefieres hacerlo paso a paso, la guía completa está en
`docs/build-from-source.md`. Los puntos críticos son:

- No uses `pip download`: ejecuta el backend de build con aislamiento y puede
  fallar con `pygobject-3.0`. Descarga el sdist directamente.
- No compiles con `--without-lz4`: el cliente nativo de Windows lo necesita.
- Aplica el parche de `getloadavg` después de instalar Xpra.
- Asegúrate de tener `pygobject` instalado para el arranque.
- Usa `--xvfb=Xvfb` y `--dpi=96` al arrancar.

### Verificación rápida

```bash
source "$HOME/xpra-portable/venv/bin/activate"
python -c "from xpra.util.system import getloadavg; print(getloadavg())"
python -c "from xpra.net.lz4.lz4 import compress; print('lz4 OK')"

"$HOME/xpra-portable/bin/xpra-launcher.py" --version
"$HOME/xpra-portable/bin/run.sh"
```

Debe imprimir `(0, 0, 0)`, `lz4 OK`, `xpra v7.0.1-r0` y arrancar el servidor.

En la Opción B, commitea el bundle recién generado:

```bash
git add dist/
git commit -m "Actualizar bundle portable"
```

---

## 7. Scripts del repositorio

Crea estos archivos con el contenido indicado y dales permisos de ejecución.

### `scripts/install-deps.sh`

```bash
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

pkg update -y
pkg install -y x11-repo
pkg install -y \
  python git curl \
  xorg-server-xvfb xorg-xauth xorg-xdpyinfo xorg-setxkbmap \
  xorg-xrdb xorg-xsetroot xkeyboard-config \
  openbox aterm \
  libx11 libxext libxcomposite libxdamage libxfixes libxrandr \
  libxtst libxi libxres libxkbfile libxcursor \
  glib gtk3 xorgproto pygobject lz4 xxhash \
  python-pillow python-cryptography
```

### `scripts/bootstrap.sh`

```bash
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
```

### `scripts/run.sh`

```bash
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$BASE/xpra-portable/bin/run.sh"

if [ ! -x "$TARGET" ]; then
  echo "No se encontró xpra-portable. Ejecuta primero: ./scripts/bootstrap.sh" >&2
  exit 1
fi

exec "$TARGET" "$@"
```

### `scripts/stop.sh`

```bash
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$BASE/xpra-portable/bin/stop.sh"

if [ ! -x "$TARGET" ]; then
  echo "No se encontró xpra-portable. Ejecuta primero: ./scripts/bootstrap.sh" >&2
  exit 1
fi

exec "$TARGET" "$@"
```

### `portable/xpra-launcher.py`

```python
import sys

from xpra.platform import init, set_default_name

set_default_name("Xpra")
init()

from xpra.scripts.main import main

sys.exit(main(sys.argv[0], sys.argv))
```

### `portable/run.sh`

```bash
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
```

### `portable/stop.sh`

```bash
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
```

### `scripts/build-from-source.sh`

```bash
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
```

Haz ejecutables los scripts:

```bash
chmod +x scripts/*.sh portable/*.sh
```

---

## 8. Plantilla para el `README.md` de portada

El `README.md` de la raíz debe ser corto y claro. Puedes usar esta estructura:

````markdown
# Xpra para Termux (precompilado)

Xpra nativo en Termux, sin proot-distro, con cliente HTML5 y soporte para el
cliente nativo de Windows.

## Instalación rápida

```bash
pkg update -y
pkg install -y git curl

git clone https://github.com/audioasilvab/xpra-termux.git
cd xpra-termux

./scripts/install-deps.sh
./scripts/bootstrap.sh
./scripts/run.sh
```

Abre `http://127.0.0.1:10000/`.

Para acceso desde la red local:

```bash
XPRA_BIND=0.0.0.0 ./scripts/run.sh
```

## Compilar desde cero

```bash
./scripts/build-from-source.sh
```

## Documentación

- [Compilación manual](docs/build-from-source.md)
- [Crear bundle portable](xpra-portable.md)
- [Problemas conocidos](docs/troubleshooting.md)

## Compatibilidad

- Termux aarch64
- Android 8.0+
- Python 3.14
- Xpra 7.0.1

## Licencia

Xpra: GPL-2.0-or-later. Cliente HTML5: MPL-2.0. Consulta `LICENSE` y `SOURCE.md`.
````

Ajusta los enlaces y el usuario de GitHub.

---

## 9. Release notes y checksums

> En la Opción B el release es opcional: el bundle ya está en el repositorio.
> Esta sección sirve si además quieres publicar un asset suelto.

Plantilla de `CHANGELOG.md`:

````markdown
# Changelog

## v7.0.1-termux - 2026-12-12

- Primer bundle portable para Termux aarch64.
- Xpra 7.0.1 compilado con Pillow y lz4.
- Cliente HTML5 oficial incluido.
- Parche `getloadavg` aplicado.
- Cliente nativo de Windows compatible con lz4.
- Dependencias: Python 3.14, Android 8.0+.

### Instalación

```bash
./scripts/install-deps.sh
./scripts/bootstrap.sh
./scripts/run.sh
```
````

Genera y publica (opcional en la Opción B):

```bash
VERSION="$(cat VERSION)"
BUNDLE="xpra-portable-${VERSION}-termux-aarch64-py314.tar.gz"

( cd dist && sha256sum "$BUNDLE" > "$BUNDLE.sha256" )

gh release create "v${VERSION}-termux" \
  "dist/$BUNDLE" \
  "dist/$BUNDLE.sha256" \
  --title "Xpra ${VERSION} para Termux" \
  --notes-file CHANGELOG.md
```

Comprueba el checksum en el dispositivo destino:

```bash
( cd dist && sha256sum -c xpra-portable-7.0.1-termux-aarch64-py314.tar.gz.sha256 )
```

---

## 10. Seguridad y licencias

- Por defecto, `run.sh` escucha en `127.0.0.1`. Para LAN, `XPRA_BIND=0.0.0.0`.
- No expongas `0.0.0.0` sin autenticación. Recomienda SSH, Tailscale o una
  contraseña de Xpra.
- Xpra es GPL-2.0-or-later. Al distribuir el bundle binario, incluye:
  - `LICENSE` con el texto de GPL.
  - `SOURCE.md` con las URLs y versiones exactas de Xpra y xpra-html5.
  - Enlace al repositorio upstream y a este repositorio.
- `xpra-html5` es MPL-2.0. Incluye su licencia o un enlace al upstream.
- No subas secretos, tokens, contraseñas, claves SSH ni rutas personales.

Contenido sugerido de `SOURCE.md`:

```markdown
# Código fuente de los binarios distribuidos

Este bundle incluye:

- Xpra 7.0.1
  https://github.com/Xpra-org/xpra/tree/v7.0.1
  Licencia: GPL-2.0-or-later

- xpra-html5 (cliente HTML5)
  https://github.com/Xpra-org/xpra-html5
  Licencia: MPL-2.0

Los scripts de compilación y empaquetado están en este repositorio.
```

---

## 11. Checklist antes de publicar

- [ ] El repositorio se clona limpio y no incluye `build/`, `venv/`, logs ni
      rutas personales.
- [ ] `scripts/install-deps.sh` funciona en un Termux limpio.
- [ ] `scripts/bootstrap.sh` verifica el checksum y extrae el bundle local.
- [ ] `dist/` contiene el `.tar.gz` y el `.sha256` commiteados.
- [ ] `scripts/run.sh` arranca Xpra y sirve el cliente HTML5.
- [ ] `scripts/stop.sh` detiene la sesión.
- [ ] El cliente nativo de Windows conecta con `lz4`.
- [ ] `getloadavg()` devuelve `(0, 0, 0)` en el bundle.
- [ ] El bundle incluye `share/xpra/html5`.
- [ ] El checksum `.sha256` coincide.
- [ ] `VERSION`, `PYTHON_VERSION`, tag y nombre del asset son consistentes.
- [ ] `LICENSE` y `SOURCE.md` están incluidos.
- [ ] El `README.md` de portada tiene la guía rápida probada.
- [ ] Se probó en un dispositivo/disco limpio, no solo en el entorno de build.

---

## 12. Orden recomendado de trabajo

1. Mueve la guía larga actual a `docs/build-from-source.md`.
2. Revisa `xpra-portable.md` y enlázalo desde el README.
3. Crea los scripts de las secciones 7.
4. Añade `VERSION`, `PYTHON_VERSION`, `LICENSE`, `SOURCE.md` y `.gitignore`.
5. Genera el primer bundle con `./scripts/build-from-source.sh`.
6. Prueba el bundle en una copia limpia.
7. Commitea `dist/` con el `.tar.gz` y el `.sha256`. Opcional: crea también un
   release en GitHub.
8. Prueba el flujo de usuario final desde un Termux limpio:
   ```bash
   git clone ...
   cd xpra-termux
   ./scripts/install-deps.sh
   ./scripts/bootstrap.sh
   ./scripts/run.sh
   ```
9. Ajusta el `README.md` de portada con los enlaces reales.
10. Publica el repositorio; el bundle ya viaja commiteado en `dist/`.

Con esto tienes una estructura clara para que el usuario común solo clone,
ejecute dos scripts y use Xpra, mientras que los colaboradores pueden compilar
y regenerar el bundle con un solo comando.
