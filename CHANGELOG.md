# Changelog

## v7.0.1-termux - 2026-12-13

- Primer bundle portable para Termux aarch64.
- Bundle precompilado incluido en `dist/` (Opción B), con checksum SHA-256.
- Xpra 7.0.1 compilado con Pillow y `lz4`.
- Cliente HTML5 oficial incluido.
- Parche `getloadavg` aplicado para Android.
- Cliente nativo de Windows compatible con `lz4`.
- Scripts de instalación, arranque, parada y compilación.
- Dependencias: Python 3.14, Android 8.0+.

### Instalación

```bash
./scripts/install-deps.sh
./scripts/bootstrap.sh
./scripts/run.sh
```

### Notas

- El bundle requiere Termux aarch64 y Python 3.14.
- Si tu Termux usa otra versión menor de Python, recompila con
  `./scripts/build-from-source.sh`.
