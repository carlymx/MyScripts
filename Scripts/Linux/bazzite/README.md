# Scripts para Bazzite

Colección de scripts para **Bazzite** (Fedora Atomic / imagen basada en ostree, con Flatpak y composefs).

## Contenido

| Archivo | Qué hace |
| --- | --- |
| `actualizar-bazzite.sh` | Actualizador visual: sistema base (`rpm-ostree upgrade`), Flatpak (`flatpak update --system`) y firmware opcional (`fwupdmgr`, pregunta antes). |
| `actualizar-bazzite.test.sh` | Banco de pruebas de `actualizar-bazzite.sh` (100 comprobaciones). No modifica el sistema. |
| `limpiar_bazzite.sh` | Limpieza segura de disco: Flatpak, contenedores (Podman/Distrobox), `~/.cache`, papelera, journal, descargas de Steam y sistema base (rpm-ostree/ostree). Pregunta antes de borrar y escribe informe con lo liberado. |
| `limpiar_grub_bazzite.sh` | Limpia configuraciones manuales de GRUB y fuerza la detección nativa de sistemas operativos (útil para arreglar el arranque dual con Windows 11). |
| `user_cloner/` | `user_cloner.sh`, asistente interactivo para clonar perfiles de usuario en Bazzite. Ver [`user_cloner/README.md`](user_cloner/README.md) y `user_cloner/AGENTS.md`. |

## Requisitos

- Bazzite / Fedora Atomic con `bash` (probado con bash 5.3).
- `rpm-ostree`, `flatpak` y `sudo` para el actualizador; `fwupdmgr` es opcional (si no está, el paso de firmware se omite).
- `sudo` para los pasos de sistema de `limpiar_bazzite.sh`; `flatpak`, `podman`, `distrobox`, `journalctl`, `rpm-ostree`, `ostree` y utilidades básicas (`du`, `df`, `find`, `numfmt`) son opcionales y se omiten si faltan.
- Opcional: `shellcheck` para validar los scripts.

## Permisos de ejecución

Al descargar o clonar el repositorio, los scripts pueden venir sin permiso de ejecución. Dáselo una vez antes de usarlos:

```bash
chmod +x *.sh user_cloner/user_cloner.sh
```

O solo al que vayas a usar (`chmod +x limpiar_bazzite.sh`, `chmod +x actualizar-bazzite.sh`). Si no les das permiso de ejecución, también funcionan invocándolos con `bash` (`bash actualizar-bazzite.sh`, `bash limpiar_bazzite.sh`).

## `actualizar-bazzite.sh`

```bash
bash actualizar-bazzite.sh           # actualización normal
bash actualizar-bazzite.sh --help    # ayuda
```

(También funciona `./actualizar-bazzite.sh` si el archivo tiene permiso de ejecución.)

Pasos:

1. **Sistema base** — `rpm-ostree upgrade`. Si ya está al día, lo indica; si descarga una versión nueva, avisa de que hace falta reiniciar.
2. **Flatpak** — `flatpak update --system -y --noninteractive` para las aplicaciones de sistema.
3. **Firmware (opcional)** — consulta `fwupdmgr get-updates` y pregunta antes de aplicar nada.

Al terminar muestra un **resumen** con lo que se ha hecho, los errores (si los hay), el espacio/estado, los logs y la pregunta de reinicio. Los logs de cada paso se guardan en `/tmp/bazzite-update.XXXXXX`.

Notas:

- **No es idéntico a `ujust update`**: el actualizador de Bazzite (`uupd`) también toca Brew y Distrobox según su configuración; este script no los toca.
- No se debe ejecutar como root: solo pide `sudo` en los pasos que lo necesitan.
- Para reiniciar tras una actualización del sistema base: `sudo systemctl reboot`.
- Para volver a la versión anterior: `sudo rpm-ostree rollback`.

## `actualizar-bazzite.test.sh`

```bash
bash actualizar-bazzite.test.sh
```

- Usa dobles de prueba (`fakes`) en un `PATH` temporal para `rpm-ostree`, `flatpak`, `fwupdmgr`, `sudo`, etc.; **solo lee** del sistema real y no lo modifica.
- El `sudo` falso evita que el banco llegue a elevarse de verdad (en escritorios con `SUDO_ASKPASS` configurado, un `sudo` real podría autenticarse sin contraseña).
- Comprueba estructura, ayuda, utilidades, `preguntar`, `correr`, lecturas reales con dobles, manejo de errores, resumen y limpieza.
- Al terminar muestra un resumen por secciones con las que pasan/fallan y el entorno probado; termina con código 0 solo si todo pasa.
- Es relativo a su propia ubicación: puede ejecutarse desde cualquier directorio.

## `limpiar_bazzite.sh`

```bash
bash limpiar_bazzite.sh                 # normal: pregunta [s/N] antes de cada borrado
bash limpiar_bazzite.sh --dry-run       # solo enseña qué haría y cuánto liberaría (recomendado la 1.ª vez)
bash limpiar_bazzite.sh --yes           # responde «sí» a todo (¡úsalo con cuidado!)
bash limpiar_bazzite.sh --informe RUTA  # guarda el informe final en otra ruta
bash limpiar_bazzite.sh --help
```

Pasos (8):

1. **Flatpak** — `flatpak repair --user` y `flatpak uninstall --unused` (usuario y sistema).
2. **Temporales del repo Flatpak** — vacía `~/.local/share/flatpak/repo/tmp`.
3. **Contenedores** — `podman system prune -f` y, si hay cajas, `distrobox rm --all --force` (con confirmación previa).
4. **Caché de usuario** — vacía `~/.cache` (incluye navegadores, shaders, `uv`, `pip`, `brew`; muestra los mayores subdirectorios antes).
5. **Papelera** — vacía `~/.local/share/Trash/{files,info,expunged}` conservando la estructura.
6. **Journal** — `journalctl --vacuum-time=7d`.
7. **Steam** — descargas parciales (`steamapps/downloading`); se omite si Steam está abierto.
8. **Sistema base** — `rpm-ostree cleanup -b -m` y `ostree prune --refs-only --keep-younger-than='1 month'`.

Seguridad y funcionamiento:

- **Nada se borra sin preguntar** ([s/N], no por defecto); con `--yes` no pregunta.
- **Se niega a ejecutarse como root**: usa `sudo` solo en los pasos que lo necesitan (si lo lanzas con `sudo`, `~` sería `/root`).
- Comprueba que el sistema es Bazzite (`ID=bazzite` en `/etc/os-release`); si no, avisa y pide confirmación.
- **Mide los datos liberados** por concepto (`du -s -B1` antes/después; para journal, `journalctl --disk-usage`; para los pasos con `sudo`, tamaño de `/var/cache/rpm-ostree`, `/sysroot/ostree/repo/tmp` y `/sysroot/ostree/repo`) y muestra el **total liberado**.
- Al terminar escribe un **informe** en `~/Documentos/informe-limpieza-bazzite-AAAAMMDD-HHMMSS.txt` (o en la ruta de `--informe`) con fecha, sistema, estado, espacio antes/después, datos liberados por concepto y lista de acciones.
- Guarda un log por comando en `/tmp/limpiar-bazzite.XXXXXX` (en `--dry-run` no crea ni logs ni informe ni borra nada).
- Marca cada paso con `✔/✖`, informa de los fallos (con las últimas líneas del log) y termina con código 1 si algún paso falla.
- Recomendaciones: cierra navegadores/Steam antes de vaciar cachés o descargas; en la primera ejecución usa `--dry-run`.

## `limpiar_grub_bazzite.sh`

Limpia `/etc/grub.d/40_custom` y regenera la configuración de GRUB para que Bazzite detecte los sistemas operativos instalados. Requiere `sudo` al ejecutarlo. Revisa el contenido del script antes de usarlo.

## `user_cloner/`

Asistente interactivo (menús numerados) para clonar el perfil de un usuario de Bazzite. La documentación de desarrollo está en `user_cloner/AGENTS.md`.
