# RecompLauncher

[RecompLauncher](https://github.com/elripalda/RecompLauncher) catalogues fan-made console ports (static recompilations) and
downloads and starts them.

The image installs the pinned `.deb` release at build time (`--build-arg RECOMP_VERSION=0.95.0-beta.1`).

## Data

Downloaded ports and settings live in the profile's persistent home. Ports that need game files expect your own dumps in
that home; nothing is baked into the image.

## Notes

- Extra flags go in the `RECOMPLAUNCHER_STARTUP_FLAGS` environment variable.
- Ports need a GPU: pass the render device to the app as for the other GoW apps.
- Window controls: same managed taskbar as the GDLauncher image (`build/configs/`, rewritten on every start). Super+F fullscreen, Super+Shift+Space float, Alt+F4 close.
