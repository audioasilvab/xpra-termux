# Problemas conocidos y soluciones

Esta página recoge los errores más frecuentes al compilar o arrancar Xpra en
Termux. Para la guía completa de compilación, consulta
[`build-from-source.md`](build-from-source.md).

## El cliente HTML5 se desconecta en bucle

### `module 'os' has no attribute 'getloadavg'`

Android no implementa `os.getloadavg()`. Si Xpra no está parcheado, el primer
ping del cliente HTML5 lanza `AttributeError`, el servidor cierra la conexión y
el cliente se reconecta continuamente.

Aplica el parche dentro del entorno que uses:

```bash
PY="$HOME/xpra-portable/venv/bin/python"   # o ~/.xpra-venv/bin/python

"$PY" - <<'PY'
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
    print("Ya parcheado o patrón no encontrado.")
PY
```

Comprueba:

```bash
"$PY" -c "from xpra.util.system import getloadavg; print(getloadavg())"
```

Debe imprimir `(0, 0, 0)`. Reinicia Xpra después de aplicar el parche.

## `invalid compression: lz4 is not available`

El cliente nativo de Windows necesita `lz4`. Si aparece este error, el bundle se
compiló con `--without-lz4` o falta la librería nativa.

```bash
pkg install -y lz4
```

Después, recompila sin el flag `--without-lz4`. El script del repositorio ya
incluye soporte:

```bash
./scripts/build-from-source.sh
```

Comprueba que el módulo carga:

```bash
"$HOME/xpra-portable/venv/bin/python" -c "from xpra.net.lz4.lz4 import compress; print('lz4 OK')"
```

## `the python gobject introspection bindings are missing`

Aunque no compiles el cliente GTK, `xpra start` llama a `verify_gir()` y
necesita `gi.repository`:

```bash
pkg install -y pygobject
```

El entorno virtual debe crearse con `--system-site-packages` para ver el
`pygobject` del sistema:

```bash
python -m venv --system-site-packages "$HOME/.xpra-venv"
```

## `pip download` falla con `Package pygobject-3.0 was not found`

No uses `pip download` para obtener Xpra. El backend de build se ejecuta con
aislamiento, usa Cython 3.3.x y busca `pygobject-3.0`, que no existe como
paquete de Termux.

Descarga el sdist directamente o usa el script:

```bash
./scripts/build-from-source.sh
```

## `pip install` falla al compilar bindings

Comprueba que:

- Tienes `pygobject` instalado: `pkg install -y pygobject`.
- Estás usando Cython `>=3.1,<3.2`.
- Instalas con `--no-build-isolation --no-deps`.
- Tienes `libxres` instalado (`xres.pc`).

```bash
pip install 'cython>=3.1,<3.2'
pip install --no-build-isolation --no-deps .
```

## `cannot locate symbol "libandroid_shmctl"`

Es un aviso no fatal. Android no expone la librería de memoria compartida de
X11; Xpra continúa sin SHM, con algo menos de rendimiento.

## `plain rgb encoder is missing` / `Error importing enc_rgb`

Es un aviso no fatal cuando se compila con `--without-argb`. El cliente HTML5
sigue funcionando con los codificadores de Pillow. Solo afecta a modos RGB
concretos del cliente nativo.

Si necesitas ese modo, recompila sin `--without-argb` y asegúrate de tener
Pillow instalado.

## `Xorg configuration file ... xorg.conf not found`

En Termux no hay un `Xorg` utilizable. Arranca con `Xvfb`:

```bash
xpra start :100 --xvfb=Xvfb ...
```

Los scripts `run.sh` ya usan `--xvfb=Xvfb`.

## El DPI se ve raro o las fuentes cambian de tamaño

Añade `--dpi=96` al arranque. Los scripts ya lo incluyen.

## `No module named 'xdg'` o `cannot load menu data`

Es un aviso no fatal del menú de aplicaciones. Puedes ignorarlo si no usas el
menú de Xpra.

## El navegador no conecta

Comprueba:

1. Que el servidor sigue corriendo y el log dice `xpra is ready.`
2. Que arrancaste con `--html=on` y `--bind-tcp=127.0.0.1:10000`.
3. Que abres `http://127.0.0.1:10000/` en el mismo dispositivo.
4. Para otro equipo, usa `XPRA_BIND=0.0.0.0` y abre
   `http://IP_DEL_DISPOSITIVO:10000/`.
5. Que el puerto no está ocupado.

```bash
./scripts/stop.sh
XPRA_PORT=10001 ./scripts/run.sh
```

## `bootstrap.sh` no encuentra el bundle

En la Opción B el bundle debe estar commiteado en `dist/`:

```bash
ls -l dist/xpra-portable-*.tar.gz*
sha256sum -c dist/xpra-portable-*.tar.gz.sha256
```

Si falta o el checksum no coincide, clona el repositorio completo o regenera el
bundle con `./scripts/build-from-source.sh`.

## El puerto 10000 ya está ocupado

Detén la sesión anterior o cambia el puerto:

```bash
./scripts/stop.sh
XPRA_PORT=10001 ./scripts/run.sh
```

## `xpra: command not found`

Activa el entorno o usa el lanzador del bundle:

```bash
source "$HOME/.xpra-venv/bin/activate"
# o
"$HOME/xpra-portable/bin/xpra-launcher.py" --version
```

## `aterm` no aparece o no arranca

Instala el terminal de ejemplo:

```bash
pkg install -y aterm
```

O instala otro terminal X11 y arranca con él:

```bash
pkg install -y xterm
XPRA_START=xterm ./scripts/run.sh
```

## Limpiar una instalación rota

```bash
./scripts/stop.sh 2>/dev/null || true
rm -rf "$HOME/xpra-portable"
```

Para una instalación compilada manualmente, elimina también
`$HOME/.xpra-venv` y `$HOME/xpra-build`.
