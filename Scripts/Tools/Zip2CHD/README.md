# Zip2CHD

`zip2chd_v0.5.py`: aplicación de escritorio (Tkinter) que convierte imágenes de disco de CD en formato `.cue` + bin (sueltas o dentro de `.zip` / `.7z`) a **CHD** para MAME, usando `chdman createcd`.

## Contenido

- `zip2chd_v0.5.py` — versión actual (v0.5).
- `old/zip2chd_v0.1.py` … `v0.4.py` — versiones anteriores.
- `MAME_tools/` — binarios y utilidades de MAME:
  - `linux/chdman` y `win/chdman.exe`;
  - `MAME_tools/linux/*.sh` y `MAME_tools/win/*.bat`: conversores de línea de comandos (CUE/GDI/ISO → CHD y CHD → CUE/GDI/ISO) con sus README de MAME;
  - `MAME_tools/CHDMAN | Contenido Wiki.desktop` — acceso directo a la wiki.

## Requisitos

- Python 3 con Tkinter.
- `py7zr` (se instala solo con `pip` si falta).
- `chdman` en el **PATH** (o copiar el binario de `MAME_tools` a `/usr/local/bin`):

  ```bash
  chmod +x MAME_tools/linux/chdman
  sudo cp MAME_tools/linux/chdman /usr/local/bin/
  ```

  En Windows, `MAME_tools/win/chdman.exe` debe estar en el PATH.

## Uso

```bash
python3 zip2chd_v0.5.py
```

1. Selecciona el directorio de entrada (recorre sus subcarpetas buscando `.cue` y archivos `.zip`/`.7z` que contengan `.cue`).
2. Selecciona el directorio de salida (por defecto `<entrada>/CHD`).
3. Elige qué hacer con los originales: **Eliminar** o **Mover a 'ORIGINAL'**.
4. Pulsa *Start*: se crea un temporal `<entrada>/temp`, se extraen los archivos necesarios y se obtiene `<nombre>.chd` por cada `.cue`.

## Notas

- Solo procesa sistemas basados en `.cue` (CD); no convierte DVD/ISO ni GDI.
- La opción *Eliminar* **borra los archivos originales** (el `.cue` suelto o el `.zip`/`.7z`). Si tienes dudas, usa *Mover a 'ORIGINAL'* o prueba con una copia.
- Los temporales de extracción se quedan en `<entrada>/temp`; se pueden borrar a mano al terminar.
- El README de MAME (`MAME_tools/linux/README_EN.txt`) documenta las opciones de `chdman`; el script usa `createcd -i <cue> -o <chd>`.
