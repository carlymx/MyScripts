# Nemo Image Tools

Acciones de **Nemo** (Cinnamon) para convertir o recomprimir imágenes seleccionadas desde el menú contextual. Hay dos versiones (`v1` y `v2`) y una nota de instalación original (`leeme`).

## Contenido

| Ruta | Qué es |
| --- | --- |
| `v1/nemo_imagetools_v1.sh` | Script v1: convierte todo a JPG calidad 80 % en `~/Imágenes/Comprimidas`. |
| `v1/convertir_imagenes_v1.nemo_action` | Acción v1 (una entrada de menú). |
| `v2/nemo_imagetools_v2.sh` | Script v2: recibe un perfil de compresión (`jpg60`, `jpg80`, `jpg100`, `pnghigh`, `pnglow`) y las imágenes; genera copias en `~/Imágenes/Comprimidas`. |
| `v2/convertir_imagenes_v2(*).nemo_action` | 5 acciones v2, una por perfil, agrupadas en submenú. |
| `v2/Organizar Acciones en NEMO.png` | Captura de cómo organizar el submenú en Nemo. |
| `leeme` | Nota original de instalación (se conserva como referencia). |

## Requisitos

- Nemo (Cinnamon) y `notify-send` (`libnotify`).
- ImageMagick (`convert`).
- `pngquant` para los perfiles PNG de v2.

```bash
sudo apt install imagemagick pngquant
```

## Instalación

1. Copia o enlaza los `.nemo_action` que quieras a `~/.local/share/nemo/actions/`:

   ```bash
   mkdir -p ~/.local/share/nemo/actions
   cp v2/*.nemo_action ~/.local/share/nemo/actions/
   ```

2. **Edita la ruta** de `Exec=` dentro de cada `.nemo_action`. Viene con la ruta del autor:

   ```ini
   Exec=/home/carly/Documentos/Scripts/Tools/nemo_imagetools/v2/nemo_imagetools_v2.sh jpg80 %F
   ```

   Cámbiala por la ruta real donde tengas este directorio.

3. Para tener el submenú «Convertir/Recomprimir imágenes», organízalo en *Nemo → Menú → Editar → Preferencias → Complementos → Editar Diseño* (ver captura).

4. Reinicia Nemo:

   ```bash
   nemo -q
   ```

## Uso

Selecciona una o varias imágenes (`png`, `jpg`, `jpeg`, `bmp`, `gif`, `tiff`, `webp`) → botón derecho → acción de conversión. El resultado se guarda en `~/Imágenes/Comprimidas/<nombre>_compressed.jpg` (o `.png` en `pnglow`/`pnghigh`).

Perfiles de v2:

| Perfil | Salida |
| --- | --- |
| `jpg60` | JPEG calidad 60 % |
| `jpg80` | JPEG calidad 80 % |
| `jpg100` | JPEG calidad 100 % |
| `pnghigh` | PNG recompreso con `pngquant --quality=80-100` |
| `pnglow` | PNG recompreso con `pngquant --quality=50-80` |

## Notas

- `v2` genera nombres con sufijo `_compressed`; si repites la conversión de la misma imagen, se sobrescribe la copia.
- Los scripts usan `convert` (ImageMagick 6). Si solo tienes ImageMagick 7, instala el paquete de compatibilidad o cambia `convert` por `magick`.
- `~/Imágenes/Comprimidas` se crea automáticamente; si tu carpeta de imágenes no se llama «Imágenes», edita `output_dir` en el script.
