# Organizar Fotografías

`Organizador_Fotografico_v1.1.py`: organiza una colección de fotos copiándolas a una estructura de carpetas por **año y mes** según la fecha de captura.

## Contenido

- `Organizador_Fotografico_v1.1.py` — versión actual (v1.1).
- `old/Organizador_Fotografico_v1.0.py` — versión anterior.
- `logo.jpg` — logotipo del proyecto.

## Requisitos

- Python 3.
- `Pillow`, `piexif` y `colorama`: el script crea un entorno virtual `venv` a su lado e instala lo que falte.

## Uso

```bash
python3 Organizador_Fotografico_v1.1.py
```

1. Pide el directorio origen (se recorre de forma recursiva) y el destino (por defecto `<origen>_organizado` junto al origen).
2. Pregunta cuántos procesos usar (1 = secuencial; hasta el número de CPUs).
3. Muestra un resumen y pide confirmación.
4. Copia cada archivo a `<destino>/<año>/<Mes>/` (mes en castellano, p. ej. `2025/Agosto`).

## Cómo decide la fecha

1. Metadatos **EXIF** de la foto (fecha de captura).
2. Si no hay EXIF, intenta extraer la fecha del **nombre del archivo**.
3. Si tampoco, usa la fecha de modificación del archivo.

Al final muestra cuántas fotos usaron cada método y cuántos errores hubo.

## Detalles

- **Copia** los archivos con `shutil.copy2` (conserva metadatos); no mueve ni modifica los originales.
- Si el archivo ya existe en el destino, no lo sobrescribe: lo cuenta como error («El archivo ya existe en el destino»).
- Escribe un log por ejecución en `logs/organizer_v1_AAAAMMDD_HHMMSS.log` (relativo al directorio desde el que lo ejecutes).
- Pensado para Linux y Windows: en Linux usa el locale `es_ES.UTF-8` para los nombres de mes y, si no está, cae al locale del sistema.
