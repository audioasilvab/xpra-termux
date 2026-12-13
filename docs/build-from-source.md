# Compilar Xpra nativo en Termux (sin proot-distro)

> Volver a la portada: [`README.md`](../README.md).

Guía para ejecutar **Xpra** de forma nativa en Termux y abrir aplicaciones X11
desde el **cliente HTML5 oficial de Xpra** en el navegador.

No se usa `proot-distro`, ni una distro Linux dentro de Android, ni
`termux-x11`: Xpra arranca su propio servidor X virtual (`Xvfb`) y sirve el
cliente web desde el mismo proceso.

> Si ya tienes Xpra compilado y quieres distribuirlo sin que otros tengan que
> compilar, consulta [`xpra-portable.md`](../xpra-portable.md).
>
> Si quieres publicar el proyecto en GitHub con releases y binarios
> precompilados, consulta [`xpra-termux-repo.md`](../xpra-termux-repo.md).

> Probado en Termux aarch64, Android 11, Python 3.14, Xpra 7.0.1 y
> `xpra-html5` (rama master). El cliente HTML5 actual requiere Xpra 7.0 o
> superior.
>
> Reserva al menos **1 GB libre** para descargar el código, compilar y guardar
> el entorno virtual.

---

## 1. Qué se va a instalar

- Xpra 7.0.1 compilado desde el código fuente con `pip`.
- El cliente HTML5 oficial (`xpra-html5`) copiado dentro del entorno de Xpra.
- `Xvfb` como servidor X sin pantalla física.
- Pillow como codificador de imágenes (PNG / WebP / JPEG).

El cliente nativo GTK de Xpra no se compila: para este caso solo hace falta el
servidor y el cliente HTML5.

### Limitaciones de esta instalación

- Sin SHM de X11 (Android no expone `libandroid_shmctl`): funciona, pero con
  menos rendimiento.
- Sin audio, impresión, webcam ni notificaciones.
- Sin códecs de vídeo H.264/VP9; se usan PNG/WebP/JPEG de Pillow.
- El build usa como objetivo Android API 26, así que se recomienda
  **Android 8.0 o superior**.

---

## 2. Instalar dependencias en Termux

Actualiza Termux e instala el repositorio X11 y las dependencias:

```bash
pkg update -y && pkg upgrade -y
pkg install -y x11-repo
pkg install -y \
  python python-pip clang make pkg-config binutils git curl \
  xorg-server-xvfb xorg-xauth xorg-xdpyinfo xorg-setxkbmap xorg-xrdb xorg-xsetroot \
  xkeyboard-config openbox aterm \
  libx11 libxext libxcomposite libxdamage libxfixes libxrandr libxtst libxi \
  libxres libxkbfile libxcursor glib gtk3 xorgproto pygobject \
  lz4 xxhash python-pillow python-cryptography
```

Notas:

- `libxres` es importante: sin su archivo `xres.pc` falla la compilación de los
  bindings X11 de Xpra.
- `pygobject` es obligatorio en tiempo de ejecución: `xpra start` llama a
  `verify_gir()` y necesita `gi.repository`, aunque el cliente GTK no se compile.
- `lz4` es necesario para que el cliente nativo de Windows negocie compresión.
- `xxhash` proporciona `libxxhash`, necesario para `xpra.buffers.xxh`.
- `python-pillow` y `python-cryptography` se usarán desde el entorno virtual.
- `aterm` es el terminal de ejemplo; puedes usar otra app X11 si la tienes.

Si tu Termux no tiene seleccionado un mirror, ejecuta antes:

```bash
termux-change-repo
```

---

## 3. Crear el entorno virtual de Python

Se crea con `--system-site-packages` para que Xpra vea los paquetes Python
instalados por Termux (Pillow, cryptography, etc.):

```bash
python -m venv --system-site-packages "$HOME/.xpra-venv"
source "$HOME/.xpra-venv/bin/activate"
python -m pip install --upgrade pip setuptools wheel 'cython>=3.1,<3.2'
```

Comprueba que Cython está en el `PATH` del entorno:

```bash
which cython
cython --version
```

---

## 4. Compilar e instalar Xpra

Descarga el código fuente de la versión 7.0.1 y compílalo dentro del entorno
virtual.

> El flag `--target=aarch64-linux-android26` es necesario porque el Python de
> Termux apunta a Android API 24 y Cython genera una llamada a `cpow` que solo
> está declarada a partir de API 26. Si tu dispositivo es Android 8.0 o
> superior, no hay problema.

```bash
mkdir -p "$HOME/xpra-build"
cd "$HOME/xpra-build"

# Descarga directa del sdist: no ejecuta el build ni instala dependencias.
curl -LO https://files.pythonhosted.org/packages/17/af/be87b900a50a577ab1b6eff957b1ce8e55f721cda9bccc45d7189773fb2d/xpra-7.0.1.tar.gz
tar xf xpra-7.0.1.tar.gz
cd xpra-7.0.1
```

> No uses `pip download` para este paso. Intenta ejecutar el backend de build
> con aislamiento y opciones por defecto: instala Cython 3.3.x y busca
> `pygobject-3.0`, por lo que falla antes de guardar el `.tar.gz`. La descarga
> directa evita ese problema y garantiza que se use el Cython del venv.

Define las variables de compilación:

```bash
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
```

> No añadas `--without-lz4`: el cliente nativo de Windows pide `lz4` y falla
> con `invalid compression: lz4 is not available` si no está compilado.

Compila e instala:

```bash
pip install --no-build-isolation --no-deps .
```

Verifica la instalación:

```bash
xpra --version
```

Debe mostrar algo como:

```text
xpra v7.0.1-r0
```

### Parche obligatorio en Android: `getloadavg`

En Android, `os.getloadavg()` no existe. Cuando el cliente HTML5 envía su primer
ping, Xpra llama a `getloadavg()`, lanza `AttributeError`, el servidor cierra
la conexión y el cliente se reconecta en bucle. Aplica este parche **antes de
arrancar**:

```bash
python - <<'PY'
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
    print("No se encontró el patrón (quizá ya está parcheado).")
PY
```

Comprueba que ya no lanza la excepción:

```bash
python -c "from xpra.util.system import getloadavg; print(getloadavg())"
```

Debe imprimir `(0, 0, 0)`. Si el servidor ya estaba corriendo, reinícialo para
que cargue el parche.

Si el comando `xpra` no aparece, asegúrate de tener activado el entorno:

```bash
source "$HOME/.xpra-venv/bin/activate"
```

---

## 5. Instalar el cliente HTML5 oficial

Xpra sirve el cliente web desde `share/xpra/html5` dentro de su prefijo. Copia
ahí el cliente oficial:

```bash
cd "$HOME"
git clone --depth 1 https://github.com/Xpra-org/xpra-html5.git

mkdir -p "$HOME/.xpra-venv/share/xpra"
rm -rf "$HOME/.xpra-venv/share/xpra/html5"
cp -a "$HOME/xpra-html5/html5" "$HOME/.xpra-venv/share/xpra/"
```

Comprueba que existen los archivos:

```bash
ls "$HOME/.xpra-venv/share/xpra/html5" | head
```

Debe aparecer, entre otros, `index.html` y `connect.html`.

---

## 6. Preparar el entorno de ejecución

Xpra necesita un directorio temporal y un `XDG_RUNTIME_DIR` escribibles. En
Termux se usan rutas dentro de `$PREFIX`:

```bash
export TMPDIR="$PREFIX/tmp"
export XDG_RUNTIME_DIR="$PREFIX/tmp/xpra-runtime"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
```

Evita que Android suspenda Termux mientras usas la sesión:

```bash
termux-wake-lock
```

Opcional: añádelo a tu `~/.bashrc` para no repetirlo:

```bash
cat >> "$HOME/.bashrc" <<'EOF'
export TMPDIR="$PREFIX/tmp"
export XDG_RUNTIME_DIR="$PREFIX/tmp/xpra-runtime"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
EOF
```

---

## 7. Arrancar Xpra

Activa el entorno y arranca una sesión en el display `:100`, escuchando solo en
`127.0.0.1` (recomendado) y con el servidor web HTML5 activado:

```bash
source "$HOME/.xpra-venv/bin/activate"

xpra start :100 \
  --xvfb=Xvfb \
  --start=aterm \
  --bind-tcp=127.0.0.1:10000 \
  --html=on \
  --daemon=no \
  --dpi=96 \
  --mdns=no \
  --audio=no \
  --notifications=no \
  --webcam=no \
  --printing=no
```

Explicación de las opciones importantes:

- `--xvfb=Xvfb`: usa `Xvfb` en lugar de `Xdummy`/`Xorg`. En Termux no hay un
  `Xorg` utilizable y el `xorg.conf` que instala `pip` puede tener una ruta
  inválida. Con `Xvfb` funciona directamente.
- `--dpi=96`: evita el aviso `DPI set to 14 x 16` y el escalado extraño de
  fuentes en el cliente HTML5.
- `--start=aterm`: aplicación X11 que se lanza al iniciar la sesión.
- `--bind-tcp=127.0.0.1:10000`: puerto TCP para el cliente HTML5. Al ser
  `127.0.0.1`, solo es accesible desde el propio dispositivo.
- `--html=on`: activa el servidor web y el cliente HTML5.
- `--daemon=no`: mantiene el servidor en primer plano para ver los mensajes.
  Para uso normal puedes usar `--daemon=yes` o quitar esa opción.

Deja ese Termux abierto. En el log debe aparecer algo como:

```text
serving html content from '.../.xpra-venv/share/xpra/html5'
xpra is ready.
```

### Arrancar en segundo plano

Para que la sesión siga viva sin ocupar la terminal:

```bash
xpra start :100 \
  --xvfb=Xvfb \
  --start=aterm \
  --bind-tcp=127.0.0.1:10000 \
  --html=on \
  --daemon=yes \
  --dpi=96 \
  --mdns=no --audio=no --notifications=no --webcam=no --printing=no
```

---

## 8. Abrir la sesión en el navegador

En el mismo dispositivo, abre Chrome o Firefox y visita:

```text
http://127.0.0.1:10000/
```

También puedes usar:

```text
http://localhost:10000/
```

> En Android, el navegador y Termux comparten la misma interfaz de red local,
> así que `127.0.0.1` en el navegador llega al servidor que corre en Termux.

El cliente HTML5 se conecta automáticamente al servidor y muestra la ventana de
`aterm`. Si aparece la pantalla de conexión manual, usa:

- Host: `127.0.0.1`
- Puerto: `10000`
- Sin contraseña (para esta configuración local)

---

## 9. Lanzar más aplicaciones X11

Puedes arrancar varias apps en la misma sesión pasando varios `--start=`:

```bash
xpra start :100 \
  --xvfb=Xvfb \
  --start=aterm \
  --start=xfce4-terminal \
  --start=galculator \
  --bind-tcp=127.0.0.1:10000 \
  --html=on \
  --daemon=yes \
  --dpi=96 \
  --mdns=no --audio=no --notifications=no --webcam=no --printing=no
```

Instala las apps que quieras desde Termux, por ejemplo:

```bash
pkg install -y xfce4-terminal galculator pcmanfm mousepad
```

Cada ventana aparecerá de forma independiente en el navegador.

---

## 10. Detener y reiniciar la sesión

Parar la sesión:

```bash
xpra stop :100
```

Ver sesiones activas:

```bash
xpra list
```

Volver a arrancar:

```bash
source "$HOME/.xpra-venv/bin/activate"
xpra start :100 --xvfb=Xvfb --start=aterm \
  --bind-tcp=127.0.0.1:10000 --html=on --daemon=yes \
  --dpi=96 --mdns=no --audio=no --notifications=no --webcam=no --printing=no
```

Cuando termines:

```bash
termux-wake-unlock
```

---

## 11. Acceso desde otro dispositivo (opcional)

Por defecto el servidor escucha solo en `127.0.0.1`, que es lo más seguro. Si
quieres abrirlo desde otro equipo de tu red local, cambia el bind a `0.0.0.0`:

```bash
xpra start :100 --xvfb=Xvfb --start=aterm \
  --bind-tcp=0.0.0.0:10000 --html=on --daemon=yes \
  --dpi=96 --mdns=no --audio=no --notifications=no --webcam=no --printing=no
```

Y desde el otro equipo abre:

```text
http://IP_DEL_DISPOSITIVO:10000/
```

> **Importante:** `--bind-tcp=0.0.0.0` sin autenticación deja la sesión accesible
> a cualquiera en la red. Para uso remoto es preferible un túnel SSH o una VPN
> (por ejemplo Tailscale).

### Cliente nativo de Windows

En Windows, instala el cliente oficial de Xpra y abre el **Session Launcher**.
Usa los mismos datos que en el navegador, pero conexión TCP:

- Host: `IP_DEL_DISPOSITIVO` (por ejemplo `192.168.31.xxx`)
- Puerto: `10000`
- Compresión: `lz4`
- Encoding: automático

El servidor debe estar compilado con `lz4` (por defecto en esta guía). Si ves
`invalid compression: lz4 is not available`, recompila sin `--without-lz4` y
reinicia la sesión.

### Opción recomendada: túnel SSH

En Termux:

```bash
pkg install -y openssh
sshd
```

En el equipo cliente (sustituye `<usuario>` por el usuario de Termux, que puedes
ver con `whoami`):

```bash
ssh -p 8022 -L 10000:127.0.0.1:10000 <usuario>@IP_DEL_DISPOSITIVO
```

Después abre en el navegador del equipo cliente:

```text
http://127.0.0.1:10000/
```

Así el cliente HTML5 viaja cifrado por SSH y Xpra no queda expuesto a la red.

---

## 12. Problemas conocidos y soluciones

### `Xorg configuration file ... xorg.conf not found`

Usa siempre `--xvfb=Xvfb` al arrancar. El `xorg.conf` que instala `pip` puede
tener una ruta de compilación inválida, pero `Xvfb` no lo necesita.

### `cannot locate symbol "libandroid_shmctl"`

Es un aviso de que Xpra no puede usar SHM de X11 en Android. La sesión funciona
igual, con algo menos de rendimiento. Se puede ignorar.

### `module 'os' has no attribute 'getloadavg'` (desconexiones del cliente)

En Android no existe `os.getloadavg()`. Cada ping del cliente HTML5 llama a
`getloadavg()`, la excepción corta la conexión y el cliente se reconecta. **No
es un aviso inofensivo**: aplica el mismo parche obligatorio de la sección 4
después de instalar Xpra.

```bash
python - <<'PY'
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
    print("No se encontró el patrón (quizá ya está parcheado).")
PY
```

### `invalid compression: lz4 is not available`

El cliente nativo de Windows solicita `lz4` por defecto. Si compilaste con
`--without-lz4`, el servidor rechaza la conexión. Instala `lz4` y recompila sin
ese flag:

```bash
pkg install -y lz4
# vuelve a ejecutar el build de la sección 4 sin --without-lz4
```

### `compression disabled, no matching compressor found`

Aparece si el servidor no tiene ningún compresor habilitado (por ejemplo, si
compilaste con `--without-lz4`). En localhost no afecta, pero el cliente nativo
de Windows puede rechazar la conexión. Instala `lz4` y recompila sin
`--without-lz4`.

### `plain rgb encoder is missing` / `Error importing enc_rgb`

Se debe a que el build desactiva el codificador `argb`. No es un problema:
Pillow proporciona `png`, `webp` y `jpeg`, que el cliente HTML5 usa
correctamente. Si quieres evitarlo, recompila quitando `--without-argb` de
`XPRA_EXTRA_BUILD_ARGS`.

### `missing modules: gstreamer, dbus, opengl`

Son módulos opcionales que no se compilan en esta guía. No afectan a Xpra
seamless ni al cliente HTML5.

### `No module named 'xdg'` o `cannot load menu data`

Aviso opcional sobre el menú de aplicaciones. Puedes ignorarlo. Si lo quieres
quitar:

```bash
source "$HOME/.xpra-venv/bin/activate"
pip install pyxdg
```

### `pip download` falla con `Package pygobject-3.0 was not found`

`pip download` ejecuta el backend de build para obtener metadatos, con
aislamiento y todas las opciones por defecto. Por eso instala Cython 3.3.x y
busca GTK/pygobject aunque no lo necesites; además, si falla, no guarda el
`.tar.gz`. Descarga el sdist directamente:

```bash
cd "$HOME/xpra-build"
rm -f xpra-7.0.1.tar.gz
curl -LO https://files.pythonhosted.org/packages/17/af/be87b900a50a577ab1b6eff957b1ce8e55f721cda9bccc45d7189773fb2d/xpra-7.0.1.tar.gz
tar xf xpra-7.0.1.tar.gz
cd xpra-7.0.1
```

Los errores posteriores de `tar: Cannot open` y `cd: No such file or directory`
son consecuencia de que `pip download` no llegó a crear el archivo.

### `the python gobject introspection bindings are missing`

Falta `pygobject`. Aunque hayas compilado con `--without-gtk3`, `xpra start`
ejecuta `verify_gir()` y necesita `gi.repository` en tiempo de ejecución:

```bash
pkg install -y pygobject
```

Comprueba que el venv lo ve (usa `--system-site-packages`):

```bash
source "$HOME/.xpra-venv/bin/activate"
python -c "from gi import repository; print('gi OK')"
```

### El navegador no conecta

- Comprueba que Xpra sigue corriendo: `xpra list`.
- Revisa que el puerto esté escuchando: `curl -I http://127.0.0.1:10000/`.
- Usa `http://127.0.0.1:10000/` (no `https://`).
- Si cambiaste el puerto, usa el mismo en el navegador.
- En algunos navegadores móviles puede ayudar desactivar el "modo escritorio"
  o usar Chrome.

### El puerto 10000 ya está ocupado

Para la sesión anterior y usa otro display/puerto:

```bash
xpra stop :100
xpra start :101 --xvfb=Xvfb --start=aterm \
  --bind-tcp=127.0.0.1:10001 --html=on --daemon=yes \
  --dpi=96 --mdns=no --audio=no --notifications=no --webcam=no --printing=no
```

---

## 13. Desinstalar / limpiar

```bash
xpra stop :100
source "$HOME/.xpra-venv/bin/activate"
pip uninstall -y xpra
deactivate

rm -rf "$HOME/.xpra-venv" "$HOME/xpra-build" "$HOME/xpra-html5" "$HOME/.xpra"
```

---

## Resumen rápido

```bash
# 1. Dependencias
pkg install -y x11-repo
pkg install -y python python-pip clang make pkg-config binutils git curl \
  xorg-server-xvfb xorg-xauth xorg-xdpyinfo xorg-setxkbmap xorg-xrdb xorg-xsetroot \
  xkeyboard-config openbox aterm libx11 libxext libxcomposite libxdamage \
  libxfixes libxrandr libxtst libxi libxres libxkbfile libxcursor glib gtk3 \
  xorgproto pygobject lz4 xxhash python-pillow python-cryptography

# 2. Entorno
python -m venv --system-site-packages "$HOME/.xpra-venv"
source "$HOME/.xpra-venv/bin/activate"
pip install --upgrade pip setuptools wheel 'cython>=3.1,<3.2'

# 3. Compilar Xpra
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
mkdir -p "$HOME/xpra-build" && cd "$HOME/xpra-build"
curl -LO https://files.pythonhosted.org/packages/17/af/be87b900a50a577ab1b6eff957b1ce8e55f721cda9bccc45d7189773fb2d/xpra-7.0.1.tar.gz
tar xf xpra-7.0.1.tar.gz && cd xpra-7.0.1
pip install --no-build-isolation --no-deps .

# 3b. Parche obligatorio en Android: getloadavg
python - <<'PY'
import importlib.util, pathlib
p = pathlib.Path(importlib.util.find_spec("xpra.util.system").origin)
s = p.read_text()
old = "    if POSIX:\n        return tuple(int(v) for v in os.getloadavg())\n"
new = "    if POSIX:\n        try:\n            return tuple(int(v) for v in os.getloadavg())\n        except (AttributeError, OSError):\n            pass\n"
if old in s:
    p.write_text(s.replace(old, new))
PY

# 4. Cliente HTML5
cd "$HOME"
git clone --depth 1 https://github.com/Xpra-org/xpra-html5.git
mkdir -p "$HOME/.xpra-venv/share/xpra"
rm -rf "$HOME/.xpra-venv/share/xpra/html5"
cp -a "$HOME/xpra-html5/html5" "$HOME/.xpra-venv/share/xpra/"

# 5. Arrancar
export TMPDIR="$PREFIX/tmp"
export XDG_RUNTIME_DIR="$PREFIX/tmp/xpra-runtime"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
termux-wake-lock
xpra start :100 --xvfb=Xvfb --start=aterm \
  --bind-tcp=127.0.0.1:10000 --html=on --daemon=yes \
  --dpi=96 --mdns=no --audio=no --notifications=no --webcam=no --printing=no

# 6. Navegador
# http://127.0.0.1:10000/
```
