# Actualizar Linux (Debian / Ubuntu)

`Actualiza_Linux_Debian.sh` es un lote de comandos `apt`/`dpkg` para actualizar y limpiar un sistema basado en Debian (Ubuntu, Linux Mint, etc.).

## Contenido

```bash
sudo apt-get update
sudo apt-get full-upgrade
sudo apt-get install -f
sudo dpkg --configure -a
sudo apt-get clean && sudo apt-get autoclean
sudo apt-get remove && sudo apt-get autoremove
sudo apt-get purge
sudo apt-get dist-upgrade
```

## Uso

El archivo no tiene shebang; se ejecuta con `bash`:

```bash
chmod +x Actualiza_Linux_Debian.sh
./Actualiza_Linux_Debian.sh      # o: bash Actualiza_Linux_Debian.sh
```

Pide la contraseña de `sudo` la primera vez. Revisa la salida: como no hay `set -e`, si un paso falla el resto sigue ejecutándose.

## Qué hace cada paso

| Paso | Comando | Efecto |
| --- | --- | --- |
| 1 | `apt-get update` | actualiza la lista de paquetes |
| 2 | `apt-get full-upgrade` | actualiza lo instalado (permite instalar/retirar dependencias) |
| 3 | `apt-get install -f` | arregla dependencias rotas |
| 4 | `dpkg --configure -a` | termina de configurar paquetes a medias |
| 5 | `apt-get clean && apt-get autoclean` | vacía la caché de paquetes |
| 6 | `apt-get remove && apt-get autoremove` | ver nota |
| 7 | `apt-get purge` | ver nota |
| 8 | `apt-get dist-upgrade` | alias de `full-upgrade` |

## Limitaciones conocidas

- `apt-get remove` y `apt-get purge` **sin argumentos fallan** (`E: el comando remove/purge necesita al menos un paquete`). Además, al estar unidos con `&&`, `autoremove` no llega a ejecutarse.
- `dist-upgrade` (paso 8) es hoy un alias de `full-upgrade` (paso 2), así que la segunda actualización suele ser instantánea.

Para un uso real se recomienda ejecutar los pasos a mano o cambiar esas líneas por `sudo apt-get autoremove --purge` (y usar `apt-get purge` solo con paquetes concretos).

> **Aviso**: `full-upgrade`/`dist-upgrade` pueden retirar paquetes e instalar/actualizar el kernel. Revisa siempre la lista de cambios antes de confirmar.
