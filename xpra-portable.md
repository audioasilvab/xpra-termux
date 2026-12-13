# Xpra Portable para Termux

Esta guía explica cómo convertir una instalación de Xpra **ya compilada** en
Termux en una carpeta portable que puedes copiar a otro dispositivo, sin volver
a compilar Xpra ni clonar el cliente HTML5.

Está pensada para usuarios que solo quieren ejecutar Xpra y abrir sus
aplicaciones X11 desde el navegador o desde el cliente nativo, no para quienes
van a modificar el código.

> Para compilar Xpra desde cero, consulta [`README.md`](README.md). Para
> publicar el proyecto en GitHub con releases, consulta
> [`xpra-termux-repo.md`](xpra-termux-repo.md).

> **Importante:** “portable” aquí significa que el binario de Xpra y el cliente
> HTML5 viajan dentro de una carpeta. Sigues necesitando Termux y los paquetes
> nativos de X11/Xvfb, pero esos se instalan precompilados con `pkg install`.
> No se compila Xpra en el dispositivo destino.

---

## 1. Qué incluye la carpeta portable

La estructura recomendada es:

```text
~/xpra-portable/
├── bin/
│   ├── xpra-launcher.py
│   ├── run.sh
│   └── stop.sh
├── venv/
│   ├── bin/python          -> Python de Termux
│   ├── lib/python3.14/site-packages/xpra/
│   └── share/xpra/html5/   -> cliente HTML5 oficial
├── install-deps.sh
└── LEEME.txt
```

Incluye:

- El paquete `xpra` ya compilado, con sus extensiones `.so`.
- El cliente HTML5 en `venv/share/xpra/html5`.
- Un lanzador que calcula su propia ruta y funciona aunque muevas la carpeta.
- Un script para instalar las dependencias nativas de Termux.

No incluye:

- Termux ni Python (se instalan con `pkg install python`).
- `Xvfb`, bibliotecas X11, `pygobject`, `lz4`, etc. (se instalan con
  `install-deps.sh`).
- Una aplicación X11 como `aterm` (se instala con `install-deps.sh`).

---

## 2. Requisitos

- Termux en Android 8.0 o superior.
- Arquitectura `aarch64` (arm64), la misma para la que se compiló Xpra.
- Python de Termux en la misma versión menor usada al compilar. En esta guía,
  Python 3.14. Las extensiones `.so` no funcionan con otra versión menor.
- Prefijo estándar de Termux: `/data/data/com.termux/files/usr`.
- Haber compilado Xpra previamente con la guía principal, incluyendo `lz4` y el
  parche de `getloadavg`.

Si el dispositivo destino tiene otra arquitectura o Python 3.15, hay que
recompilar Xpra y volver a crear la carpeta portable.

---

## 3. Crear la carpeta portable

Partimos de una instalación funcional en `~/.xpra-venv` y del cliente HTML5 ya
copiado dentro de ese entorno.

```bash
mkdir -p "$HOME/xpra-portable/bin"
cp -a "$HOME/.xpra-venv" "$HOME/xpra-portable/venv"
```

Comprueba que existe el Python del entorno y el cliente HTML5:

```bash
ls -l "$HOME/xpra-portable/venv/bin/python"
ls "$HOME/xpra-portable/venv/share/xpra/html5" | head
```

---

## 4. Crear el lanzador de Xpra

Crea `~/xpra-portable/bin/xpra-launcher.py`:

```python
import sys

from xpra.platform import init, set_default_name

set_default_name("Xpra")
init()

from xpra.scripts.main import main

sys.exit(main(sys.argv[0], sys.argv))
```

Este archivo hace lo mismo que el comando `xpra` del entorno virtual, pero sin
depender de una ruta fija en el shebang.

---

## 5. Crear el script de arranque

Crea `~/xpra-portable/bin/run.sh`:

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

Variables opcionales:

| Variable | Valor por defecto | Uso |
| --- | --- | --- |
| `XPRA_DISPLAY` | `100` | Display X11 y sesión de Xpra |
| `XPRA_PORT` | `10000` | Puerto TCP/HTTP |
| `XPRA_BIND` | `127.0.0.1` | `0.0.0.0` para acceso desde la red |
| `XPRA_START` | `aterm` | Aplicación X11 inicial |
| `XPRA_DAEMON` | `no` | `yes` para dejarlo en segundo plano |

Ejemplos:

```bash
# Uso local normal
~/xpra-portable/bin/run.sh

# Acceso desde otro equipo de la red
XPRA_BIND=0.0.0.0 ~/xpra-portable/bin/run.sh

# Otra app y otro puerto
XPRA_START=xterm XPRA_PORT=10001 ~/xpra-portable/bin/run.sh
```

---

## 6. Crear el script para detener la sesión

Crea `~/xpra-portable/bin/stop.sh`:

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

Haz ejecutables los scripts:

```bash
chmod +x "$HOME/xpra-portable/bin/run.sh" \
         "$HOME/xpra-portable/bin/stop.sh"
```

---

## 7. Instalar dependencias nativas sin compilar

Crea `~/xpra-portable/install-deps.sh`:

```bash
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

pkg install -y x11-repo
pkg install -y \
  python \
  xorg-server-xvfb xorg-xauth xorg-xdpyinfo xorg-setxkbmap \
  xorg-xrdb xorg-xsetroot xkeyboard-config \
  openbox aterm \
  libx11 libxext libxcomposite libxdamage libxfixes libxrandr \
  libxtst libxi libxres libxkbfile libxcursor \
  glib gtk3 xorgproto pygobject lz4 xxhash \
  python-pillow python-cryptography
```

Este script no compila nada: instala paquetes precompilados de los repos de
Termux. `pygobject` es obligatorio en tiempo de ejecución y `lz4` es necesario
para el cliente nativo de Windows.

Hazlo ejecutable:

```bash
chmod +x "$HOME/xpra-portable/install-deps.sh"
```

---

## 8. Aplicar el parche de `getloadavg` dentro de la carpeta portable

Si copiaste un entorno que ya tenía el parche, se conserva. Si no, aplícalo
ahora usando el Python de la carpeta portable:

```bash
"$HOME/xpra-portable/venv/bin/python" - <<'PY'
import importlib.util, pathlib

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
    print("Ya estaba parcheado o no se encontró el patrón.")
PY
```

Comprueba:

```bash
"$HOME/xpra-portable/venv/bin/python" -c \
  "from xpra.util.system import getloadavg; print(getloadavg())"
```

Debe imprimir `(0, 0, 0)`. Sin este parche, el cliente HTML5 se desconecta en
cada ping.

---

## 9. Reducir el tamaño de la carpeta (opcional)

La copia completa del entorno virtual puede ocupar unos 74 MB. Si quieres una
carpeta más pequeña, elimina las herramientas de compilación. Se ha probado que
Xpra sigue funcionando sin ellas:

```bash
SP="$HOME/xpra-portable/venv/lib/python3.14/site-packages"

rm -rf \
  "$SP"/pip "$SP"/pip-*.dist-info \
  "$SP"/setuptools "$SP"/setuptools-*.dist-info \
  "$SP"/_distutils_hack "$SP"/distutils-precedence.pth \
  "$SP"/wheel "$SP"/wheel-*.dist-info \
  "$SP"/Cython "$SP"/cython-*.dist-info \
  "$SP"/packaging "$SP"/packaging-*.dist-info

rm -f \
  "$HOME/xpra-portable/venv/bin/pip" \
  "$HOME/xpra-portable/venv/bin/pip3" \
  "$HOME/xpra-portable/venv/bin/pip3.14" \
  "$HOME/xpra-portable/venv/bin/cython" \
  "$HOME/xpra-portable/venv/bin/cygdb" \
  "$HOME/xpra-portable/venv/bin/cythonize" \
  "$HOME/xpra-portable/venv/bin/wheel"

find "$HOME/xpra-portable/venv" -name "__pycache__" -type d -prune \
  -exec rm -rf {} + 2>/dev/null || true
find "$HOME/xpra-portable/venv" -name "*.pyc" -delete 2>/dev/null || true
```

Resultado probado: unos 29 MB. Si tienes problemas, vuelve a copiar el entorno
sin borrar nada; el espacio no es crítico.

---

## 10. Probar la carpeta portable

Primero comprueba la versión:

```bash
"$HOME/xpra-portable/venv/bin/python" \
  "$HOME/xpra-portable/bin/xpra-launcher.py" --version
```

Debe mostrar `xpra v7.0.1-r0` o la versión que hayas empaquetado.

Arranca el servidor:

```bash
"$HOME/xpra-portable/bin/run.sh"
```

Abre en el navegador del mismo dispositivo:

```text
http://127.0.0.1:10000/
```

Para acceso desde otro equipo:

```bash
XPRA_BIND=0.0.0.0 "$HOME/xpra-portable/bin/run.sh"
```

Y abre `http://IP_DEL_DISPOSITIVO:10000/`.

Para el cliente nativo de Windows, usa host `IP_DEL_DISPOSITIVO`, puerto
`10000` y compresión `lz4`.

Detener la sesión:

```bash
"$HOME/xpra-portable/bin/stop.sh"
```

---

## 11. Empaquetar y distribuir

Crea un archivo comprimido con la carpeta portable:

```bash
cd "$HOME"
tar czf xpra-portable-aarch64.tar.gz xpra-portable
```

En el dispositivo destino:

```bash
cd "$HOME"
tar xzf xpra-portable-aarch64.tar.gz
chmod +x xpra-portable/bin/run.sh xpra-portable/bin/stop.sh
chmod +x xpra-portable/install-deps.sh
./xpra-portable/install-deps.sh
./xpra-portable/bin/run.sh
```

No hace falta compilar Xpra, clonar `xpra-html5` ni crear un entorno virtual.

---

## 12. Crear una `LEEME.txt` para el usuario final

Puedes incluir este archivo dentro de la carpeta para que el usuario sepa qué
hacer:

```text
Xpra Portable para Termux
=========================

1. Instala dependencias (solo la primera vez):
   ./install-deps.sh

2. Arranca el servidor:
   ./bin/run.sh

3. Abre en el navegador:
   http://127.0.0.1:10000/

4. Para acceso desde otro equipo:
   XPRA_BIND=0.0.0.0 ./bin/run.sh

5. Para detenerlo:
   ./bin/stop.sh
```

---

## 13. Problemas frecuentes

### `invalid compression: lz4 is not available`

El cliente nativo pide `lz4` y el Xpra empaquetado no lo tiene. Asegúrate de
haber compilado sin `--without-lz4` y de tener `lz4` instalado:

```bash
pkg install -y lz4
```

### `the python gobject introspection bindings are missing`

Falta `pygobject`:

```bash
pkg install -y pygobject
```

### `module 'os' has no attribute 'getloadavg'` y reconexiones

Aplica el parche de la sección 8 usando el Python de la carpeta portable.

### `No module named 'xpra'`

Estás usando el Python equivocado. Ejecuta siempre con
`~/xpra-portable/venv/bin/python` o con `run.sh`.

### `venv/bin/python: No such file or directory`

El enlace simbólico apunta al Python de Termux y no existe en el destino.
Instala Python 3.14:

```bash
pkg install -y python
```

Si el destino tiene otra versión menor, recompila Xpra.

### `cannot import name 'repository' from 'gi'`

`pygobject` está incompleto o no está instalado:

```bash
pkg install -y pygobject
```

### Los scripts no se ejecutan

Dales permisos:

```bash
chmod +x ~/xpra-portable/bin/run.sh \
         ~/xpra-portable/bin/stop.sh \
         ~/xpra-portable/install-deps.sh
```

---

## 14. Limitaciones y notas

- No es un binario ELF autocontenido: es un entorno Python relocalizable con
  Xpra compilado. Necesita Termux y las bibliotecas nativas.
- Debe ser la misma arquitectura (`aarch64`) y la misma versión menor de Python
  con la que se compiló (3.14 en esta guía).
- El prefijo de Termux debe ser el estándar. Si cambiaste `$PREFIX`, edita
  `venv/pyvenv.cfg` y verifica que `home` apunte al `bin` correcto.
- Para acceso por red, no expongas `0.0.0.0` sin autenticación. Usa un túnel
  SSH, Tailscale o una contraseña de Xpra.
- Si actualizas Termux y cambia la versión de Python, las extensiones `.so`
  dejarán de cargar. En ese caso hay que recompilar Xpra y regenerar la carpeta
  portable.

---

## 15. Resumen de comandos

Desde la instalación ya compilada:

```bash
mkdir -p "$HOME/xpra-portable/bin"
cp -a "$HOME/.xpra-venv" "$HOME/xpra-portable/venv"

# Crea bin/xpra-launcher.py, bin/run.sh y bin/stop.sh
# con el contenido de las secciones 4, 5 y 6.

# Crea install-deps.sh con el contenido de la sección 7.
chmod +x "$HOME/xpra-portable/bin/run.sh" \
         "$HOME/xpra-portable/bin/stop.sh" \
         "$HOME/xpra-portable/install-deps.sh"

# Parche getloadavg (sección 8), si hace falta.

# Prueba
"$HOME/xpra-portable/bin/run.sh"

# Empaqueta
cd "$HOME"
tar czf xpra-portable-aarch64.tar.gz xpra-portable
```
