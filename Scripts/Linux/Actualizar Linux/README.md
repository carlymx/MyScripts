# Actualizar Linux (Debian / Ubuntu)

`Actualiza_Linux_Debian.sh` actualiza y limpia un sistema basado en Debian (Ubuntu, Linux Mint, etc.) con `apt` y `dpkg`.

## Contenido

El script ejecuta, en orden:

| Paso | Comando | Efecto |
| --- | --- | --- |
| 1 | `sudo apt-get update` | actualiza la lista de paquetes |
| 2 | `sudo apt-get full-upgrade` | actualiza lo instalado (permite instalar/retirar dependencias) |
| 3 | `sudo apt-get install -f` | arregla dependencias rotas |
| 4 | `sudo dpkg --configure -a` | termina de configurar paquetes a medias |
| 5 | `sudo apt-get clean` + `sudo apt-get autoclean` | vacía la caché de paquetes |
| 6 | `sudo apt-get autoremove --purge` | quita dependencias huérfanas y sus configuraciones |
| 7 | `apt list --upgradable` | muestra si queda algo pendiente (informativo) |

`dist-upgrade` ya es un alias de `full-upgrade`, así que no se repite; y las antiguas líneas `apt-get remove` y `apt-get purge` sin paquetes (que fallaban) se sustituyeron por `apt-get autoremove --purge`.

## Uso

```bash
chmod +x Actualiza_Linux_Debian.sh
./Actualiza_Linux_Debian.sh      # o: bash Actualiza_Linux_Debian.sh
```

Opciones:

```bash
bash Actualiza_Linux_Debian.sh --help
```

Pide la contraseña de `sudo` la primera vez. Usa `set -euo pipefail`: si un paso falla, el script se detiene y devuelve código de error.

## Notas

- `full-upgrade` puede actualizar el kernel y retirar paquetes; revisa la lista de cambios antes de confirmar.
- `autoremove --purge` elimina paquetes que ya no necesita nada y sus archivos de configuración; si quieres conservarlos, usa `sudo apt-get autoremove` a mano.
- Para ejecutarlo desatendido (por ejemplo, en un cron) usa `sudo -v` antes o una regla `NOPASSWD` de `sudoers`.
