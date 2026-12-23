# TrueNAS — Copia de datasets ZFS entre pools

`copia_datasets_zfs.sh`: copia datasets de una pool ZFS de origen a una pool de destino en TrueNAS, creando el destino con la **compresión** indicada para cada dataset.

> ⚠️ **ADVERTENCIA**: el script usa `zfs receive -F`, que **destruye los datos preexistentes** de los datasets de destino. Úsalo solo con copias de seguridad y, si puedes, practica antes en una máquina virtual. Revisa el aviso original en la cabecera del script.

## Cómo funciona

1. Define las pools en las variables `ORIGEN` y `DESTINO` (por defecto `POOL_ORIGEN` y `POOL_DESTINO`, hay que cambiarlas).
2. Rellena el array asociativo `DATASETS_COMPRESSION` con pares `["ruta_del_dataset"]="compresión"`. Ejemplos de compresión admitida: `lz4`, `zstd`, `zstd-fast`, `gzip`, `gzip-1`…`gzip-9`, `zstd-1`…`zstd-19`, `zle`, `lzjb`.
3. Para cada dataset del array:
   - crea un snapshot en origen: `zfs snapshot "$ORIGEN/$DATASET@backup_AAAAMMDD_HHMMSS"`;
   - si el dataset de destino no existe, lo crea con `zfs create -p -o compression=<compresión> "$DESTINO/$DATASET"`;
   - envía el snapshot con `zfs send ... | zfs receive -F "$DESTINO/$DATASET"`.

## Requisitos

- TrueNAS SCALE (o cualquier ZFS con CLI) y permisos de **root**.
- Ejecutar como root (`sudo ./copia_datasets_zfs.sh`) o con un usuario con delegación ZFS suficiente.
- Espacio libre en la pool destino al menos igual al tamaño de los datasets de origen.

```bash
chmod +x copia_datasets_zfs.sh
sudo ./copia_datasets_zfs.sh
```

## Notas

- Los datos se copian de forma **recursiva**: un dataset con hijos incluye sus descendientes.
- El script **no elimina los snapshots** que crea en origen; conviene limpiarlos después (`zfs list -t snapshot`, `zfs destroy`).
- Si un dataset de destino ya existe, se reutiliza (`zfs receive -F` lo sobrescribe con el contenido del origen); no se le cambia la compresión.
- No escribe log ni comprueba errores de cada `zfs`; revisa la salida de la terminal.
- `zfs receive -F` revierte el destino al estado del snapshot enviado: cualquier dato posterior en destino se pierde.
