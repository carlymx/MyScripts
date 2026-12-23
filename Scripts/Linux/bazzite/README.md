# Scripts para Bazzite

Colección de scripts para **Bazzite** (Fedora Atomic / imagen basada en ostree, con Flatpak y composefs).

## Contenido

| Archivo | Qué hace |
| --- | --- |
| `actualizar-bazzite.sh` | Actualizador visual: sistema base (`rpm-ostree upgrade`), Flatpak (`flatpak update --system`) y firmware opcional (`fwupdmgr`, pregunta antes). |
| `actualizar-bazzite.test.sh` | Banco de pruebas de `actualizar-bazzite.sh` (100 comprobaciones). No modifica el sistema. |
| `limpiar_grub_bazzite.sh` | Limpia configuraciones manuales de GRUB y fuerza la detección nativa de sistemas operativos (útil para arreglar el arranque dual con Windows 11). |
| `user_cloner/` | `user_cloner.sh`, asistente interactivo para clonar perfiles de usuario en Bazzite. Ver `user_cloner/AGENTS.md`. |

## Requisitos

- Bazzite / Fedora Atomic con `bash` (probado con bash 5.3).
- `rpm-ostree`, `flatpak` y `sudo` para el actualizador; `fwupdmgr` es opcional (si no está, el paso de firmware se omite).
- Opcional: `shellcheck` para validar los scripts.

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

## `limpiar_grub_bazzite.sh`

Limpia `/etc/grub.d/40_custom` y regenera la configuración de GRUB para que Bazzite detecte los sistemas operativos instalados. Requiere `sudo` al ejecutarlo. Revisa el contenido del script antes de usarlo.

## `user_cloner/`

Asistente interactivo (menús numerados) para clonar el perfil de un usuario de Bazzite. La documentación de desarrollo está en `user_cloner/AGENTS.md`.
