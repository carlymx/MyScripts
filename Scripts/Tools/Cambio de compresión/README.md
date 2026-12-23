# Cambio de compresión

Herramientas en Python para **recomprimir** archivos ya comprimidos (`.zip`, `.7z`, `.tar.gz`, `.rar`) a otro formato o con otro nivel de compresión. Hay dos variantes: consola y GUI.

## Contenido

| Ruta | Versión | Interfaz |
| --- | --- | --- |
| `Terminal/Re-Compresion_v0.10.py` | 0.10 | Consola interactiva |
| `GUI/Recompresion_GUI_v0.12.py` | 0.12 | Tkinter (ventana) |
| `Terminal/old/`, `GUI/old/` | 0.1 – 0.9 | Historial de versiones |

## Requisitos

- Python 3 (con Tkinter para la GUI).
- `py7zr` y `rarfile` (se instalan solos con `pip` si faltan).
- Para crear o leer `.rar`: binario `rar` (propietario) en el PATH o en `/usr/bin/rar`, `/usr/local/bin/rar`, `/opt/rar/rar`, `/usr/share/rar/rar`; en Windows `C:\Program Files\WinRAR\Rar.exe`.
- En la GUI, si falta `tkinter` intenta instalarlo con `sudo apt-get install -y python3-tk`.

## Uso

```bash
python3 Terminal/Re-Compresion_v0.10.py
python3 GUI/Recompresion_GUI_v0.12.py
```

### Flujo (modo consola)

1. Pide el directorio a analizar y cuenta los archivos comprimidos por formato.
2. Pides formato destino: `1` zip, `2` 7z, `3` tar.gz, `4` rar.
3. Pides nivel de compresión (0 = sin compresión, 10 = máxima; por defecto 5).
4. Muestra el plan y pide confirmación.
5. Extrae cada archivo a un directorio temporal dentro del directorio de trabajo y lo recomprime manteniendo nombre y propiedades; muestra progreso parcial y total.
6. Al terminar, resumen con errores y pregunta qué hacer con los originales: `1` eliminarlos, `2` moverlos a un directorio `backup` (por defecto) o `3` dejarlos donde están.

### Flujo (GUI)

- Botón para elegir el directorio, lista de comprimidos detectados, selector de formato destino, nivel de compresión y opción para decidir qué hacer con los originales (`Eliminar` / `Mover a 'ORIGINAL'` / mantener).
- Si existe un directorio `BACKUP` previo en el directorio elegido, pregunta si borrarlo, renombrarlo o cancelar.

## Advertencias

- El paso final puede **borrar los archivos originales** si eliges la opción de eliminarlos; para probar, usa una copia y deja los originales.
- Revisa el espacio libre: durante el proceso conviven los temporales y el resultado.
- `.rar` necesita el binario propietario de RAR; sin él, esa opción falla.
