<p align="center">
  <img src="logo-xpra-temux.png" alt="Xpra para Termux" width="260">
</p>

<h1 align="center">Xpra para Termux</h1>

<p align="center">
  Xpra nativo en Termux con cliente HTML5 y soporte para el cliente nativo de
  Windows. Sin <code>proot-distro</code> y sin una distribución Linux dentro de
  Android.
</p>

<p align="center">
  <a href="#instalación-rápida">Instalación</a> ·
  <a href="docs/build-from-source.md">Compilar</a> ·
  <a href="xpra-portable.md">Bundle portable</a> ·
  <a href="docs/troubleshooting.md">Problemas</a>
</p>

---

## Qué es esto

Este repositorio empaqueta **Xpra** para ejecutarlo de forma nativa en Termux.
Xpra arranca su propio servidor X virtual (`Xvfb`) y sirve el **cliente HTML5
oficial** desde el mismo proceso, además de permitir el uso del cliente nativo
de Windows.

Este repositorio usa la **Opción B**: el bundle portable precompilado se
commitea dentro de `dist/`, así que no necesitas compilar Xpra ni descargar un
release. Al clonar el repositorio ya tienes todo lo necesario.

Incluye:

- El bundle portable `dist/xpra-portable-7.0.1-termux-aarch64-py314.tar.gz`.
- Scripts para instalar dependencias, extraer el bundle y arrancar Xpra.
- Scripts para compilar Xpra 7.0.1 desde el código fuente en Termux.
- Documentación de los problemas conocidos y sus soluciones.

## Requisitos

- Termux en Android 8.0 o superior.
- Arquitectura `aarch64`.
- Python 3.14 para el bundle precompilado.
- Al menos 200 MB libres para el bundle y las dependencias (1 GB si compilas).
- Conexión a internet la primera vez.

## Instalación rápida

Con el bundle incluido en `dist/` no necesitas compilar Xpra ni descargar un
release. Clonas el repositorio, instalas las dependencias nativas de Termux y
extraes el bundle local:

```bash
pkg update -y
pkg install -y git curl

git clone https://github.com/audioasilvab/xpra-termux.git
cd xpra-termux

./scripts/install-deps.sh
./scripts/bootstrap.sh
./scripts/run.sh
```

`bootstrap.sh` verifica el checksum y extrae el bundle que ya está en `dist/`.
No descarga nada desde GitHub Releases.

Abre el cliente HTML5 en el navegador del mismo dispositivo:

```text
http://127.0.0.1:10000/
```

Para acceder desde otro equipo de la red local:

```bash
XPRA_BIND=0.0.0.0 ./scripts/run.sh
```

Y abre `http://IP_DEL_DISPOSITIVO:10000/`.

Para detener la sesión:

```bash
./scripts/stop.sh
```

## Compilar desde cero

Si prefieres compilar Xpra en tu propio Termux y generar un bundle nuevo:

```bash
./scripts/build-from-source.sh
```

El bundle se genera en `dist/` junto con su checksum SHA-256. La guía completa,
con los flags de compilación y el parche obligatorio de `getloadavg`, está en
[`docs/build-from-source.md`](docs/build-from-source.md).

## Bundle portable

El flujo de usuario final es:

1. `./scripts/install-deps.sh` instala Xvfb, X11, `pygobject`, `lz4`, etc.
2. `./scripts/bootstrap.sh` verifica el checksum y extrae el bundle local.
3. `./scripts/run.sh` arranca Xpra y sirve el cliente HTML5.

El bundle y su `.sha256` viven en `dist/` y se commitean con el repositorio. Para
regenerarlos después de un cambio:

```bash
./scripts/build-from-source.sh
git add dist/
git commit -m "Actualizar bundle portable"
```

La guía para crear el bundle desde una instalación ya compilada está en
[`xpra-portable.md`](xpra-portable.md).

## Por qué la Opción B

- El bundle viaja en el clon: no dependes de GitHub Releases ni de su API.
- El `.tar.gz` actual ronda los 9 MB; descomprimido ocupa unos 30 MB.
- Si el `.tar.gz` supera los 50 MB, considera Git LFS.
- Para actualizar, regenera el bundle, actualiza el `.sha256` y commitea ambos.

## Cliente nativo de Windows

El bundle incluye soporte `lz4`. Si el cliente de Windows muestra
`invalid compression: lz4 is not available`, el bundle se compiló sin `lz4`;
usa un bundle correcto o vuelve a compilar con
`./scripts/build-from-source.sh`.

Para conectarte desde Windows, arranca con `XPRA_BIND=0.0.0.0 ./scripts/run.sh`
(o usa un túnel SSH o Tailscale) y apunta el cliente a
`IP_DEL_DISPOSITIVO:10000`. En redes no confiables, no expongas el puerto sin
autenticación.

## Seguridad

- Por defecto `run.sh` escucha solo en `127.0.0.1`.
- No expongas `0.0.0.0` sin autenticación ni en redes no confiables.
- No publiques tokens, contraseñas, claves SSH ni rutas personales.

## Estructura del repositorio

```text
.
├── README.md
├── logo-xpra-temux.png
├── xpra-portable.md
├── xpra-termux-repo.md
├── LICENSE
├── SOURCE.md
├── CHANGELOG.md
├── VERSION
├── PYTHON_VERSION
├── docs/
│   ├── build-from-source.md
│   └── troubleshooting.md
├── scripts/
│   ├── install-deps.sh
│   ├── bootstrap.sh
│   ├── run.sh
│   ├── stop.sh
│   └── build-from-source.sh
├── portable/
│   ├── xpra-launcher.py
│   ├── run.sh
│   └── stop.sh
├── .github/
│   └── workflows/
│       └── release.yml
└── dist/
    ├── xpra-portable-7.0.1-termux-aarch64-py314.tar.gz
    └── xpra-portable-7.0.1-termux-aarch64-py314.tar.gz.sha256
```

> El workflow `release.yml` es opcional. Solo publica un release a partir del
> bundle que ya está commiteado en `dist/`; no compila nada.

## Documentación

- [Compilación desde cero](docs/build-from-source.md)
- [Crear bundle portable](xpra-portable.md)
- [Publicar el repositorio y los releases](xpra-termux-repo.md)
- [Problemas conocidos](docs/troubleshooting.md)

## Licencia

Xpra es GPL-2.0-or-later. El cliente HTML5 es MPL-2.0. Consulta
[`LICENSE`](LICENSE) y [`SOURCE.md`](SOURCE.md) para los detalles de las
fuentes y las licencias de terceros.
