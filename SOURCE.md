# Código fuente de los binarios distribuidos

Este repositorio y los bundles publicados en GitHub Releases incluyen software
de terceros. Las fuentes y licencias son las siguientes.

## Xpra

- Versión empaquetada: `7.0.1`
- Repositorio: <https://github.com/Xpra-org/xpra/tree/v7.0.1>
- Licencia: GPL-2.0-or-later
- Uso: servidor Xpra, herramientas de línea de comandos y módulos Python.

Los scripts de compilación descargan el sdist oficial desde PyPI:

```text
https://pypi.org/project/xpra/7.0.1/
```

## xpra-html5

- Repositorio: <https://github.com/Xpra-org/xpra-html5>
- Licencia: MPL-2.0
- Uso: cliente HTML5 servido por Xpra.
- Versión: rama `master` en el momento de generar el bundle. Anota el commit
  exacto en las notas del release.

## Dependencias nativas de Termux

Las dependencias de X11, Xvfb, Python, Pillow, `pygobject`, `lz4` y `xxhash` se
instalan con `pkg install` desde los repositorios de Termux. No se copian al
repositorio; `scripts/install-deps.sh` las instala en el dispositivo destino.

## Scripts de este repositorio

Los scripts de instalación, compilación y empaquetado se distribuyen bajo
GPL-2.0-or-later, igual que el proyecto. Consulta [`LICENSE`](LICENSE).

## Cómo regenerar el bundle

```bash
./scripts/build-from-source.sh
```

El script descarga Xpra 7.0.1 desde PyPI, clona `xpra-html5`, compila y genera
`dist/xpra-portable-7.0.1-termux-aarch64-py314.tar.gz` con su checksum.
