# Comprimir Fotografías

Colección de versiones de un compresor/convertidor de fotografías en Python. Cada versión tiene su propio README con detalles, ejemplos y vídeo/capturas.

| Versión | Script | README |
| --- | --- | --- |
| v1 | `v1/comprimir_fotografias_v1.4.py` | [`v1/readme.md`](v1/readme.md) |
| v2 | `v2/Compresor_Fotografico_v2.7.py` | [`v2/readme.md`](v2/readme.md) |
| v3 | `v3/Compresor_Fotografoco_v3.4.py` | [`v3/README.md`](v3/README.md) |

Recomendada: **v3** (multiplataforma, multiproceso, conserva EXIF, RAW/JPG/PNG/TIFF, logo y vídeo de ejemplo).

## Requisitos comunes

- Python 3.
- Librerías `Pillow`, `piexif` y `colorama`; los scripts v2/v3 crean un entorno virtual (`venv`) e intentan instalarlas solas si faltan.

## Uso

```bash
python3 v3/Compresor_Fotografoco_v3.4.py
```

El script es interactivo: pide directorio origen, destino, formato de salida, compresión y tamaño límite.

## Otros directorios

- `v3/dev/` contiene la versión v3.5 en desarrollo.
- `old/` de cada versión guarda las versiones anteriores.
- `v2/raw/` incluye dos RAW de ejemplo (`.CR2`) y un vídeo de demostración.

## Notas

- Los scripts trabajan sobre copias: no modifican las imágenes originales.
- El nombre del script v3 contiene una errata (`Fotografoco`); el README de v3 ya apunta a ese nombre real y a la versión 3.4.
