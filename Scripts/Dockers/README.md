# Scripts para Docker (stacks para NAS / TrueNAS)

Colección de archivos YAML (Docker Compose / Portainer Stacks) para levantar servidores de juegos y multimedia en un NAS, pensados para **TrueNAS SCALE** con Portainer.

## Contenido

| Archivo | Servicio | Imagen | Puertos |
| --- | --- | --- | --- |
| `7dtd-server.yaml` | 7 Days to Die (dedicado, LinuxGSM) | `vinanrra/7dtd-server` | 26900 TCP/UDP (juego), 26901-26902 UDP (consulta), 8080-8082 TCP (web/telnet) |
| `corekepper-server.yalm` | Core Keeper (dedicado) | `escaping/core-keeper-dedicated` | 27015 UDP (juego), 27016 UDP (Steam/query) |
| `pzserver.yaml` | Project Zomboid (dedicado, LinuxGSM) | `gameservermanagers/gameserver:pz` | 16261 UDP (handshake), 16262 UDP (datos) |
| `satisfactory_server.yaml` | Satisfactory (dedicado) | `wolveix/satisfactory-server` | 7777 TCP/UDP, 8888 TCP (API) |
| `my_dlna.yaml` | Guía + YAML de servidor DLNA/UPnP (MiniDLNA) | `vladgh/minidlna` | modo `host` |
| `Terraria_Docker.md` | Guía de Terraria (Vanilla y TShock) | `beardedio/terraria`, `ghcr.io/pryaxis/tshock` | 7777/7778 TCP |

Nota de nombres: `corekepper-server.yalm` conserva el nombre original (con «corekepper» y extensión `.yalm`); el contenido es YAML válido y Portainer lo acepta igual. Si se prefiere, se puede renombrar a `corekeeper-server.yaml`.

## Uso general

1. Crear los directorios de datos en el NAS (rutas `/mnt/APPs/...`) y dar permisos al UID/GID 1000. Cada YAML trae en su cabecera los comandos exactos:

   ```bash
   sudo mkdir -p /mnt/APPs/<servicio>
   sudo chown -R 1000:1000 /mnt/APPs/<servicio>
   sudo chmod -R 775 /mnt/APPs/<servicio>
   ```

2. Desplegar:
   - **Portainer**: *Stacks → Add stack* y pegar el contenido del YAML.
   - **Docker Compose** (CLI): `docker compose -f 7dtd-server.yaml up -d`.

3. Abrir los puertos indicados en el router (port forwarding) y revisar los logs del contenedor en Portainer para obtener la configuración inicial (nombre del mundo, contraseñas, código de administrador, etc.).

Los YAML usan `PUID=1000`, `PGID=1000` y `TZ=Europe/Madrid`; ajústalos a tu NAS.

## Notas

- Los servidores de juegos descargan sus archivos en el primer arranque; puede tardar y ocupar bastante disco (Satisfactory, unos 10 GB).
- `my_dlna.yaml` y `Terraria_Docker.md` son guías completas con el YAML comentado y los pasos de configuración; el resto son stacks directos con los pasos en la cabecera.
