# MyScripts

Bienvenido al repositorio **MyScripts**. Aquí encontrarás una colección de scripts útiles para diversas tareas en Linux y otras plataformas. Estos scripts están diseñados para mejorar la automatización y eficiencia en la línea de comandos.

## Contenido

Este repositorio incluye scripts en distintos lenguajes como:

- **Bash**: Scripts para automatizar tareas comunes en Linux.
- **Python**: Herramientas para manipulación de archivos, gestión de sistemas y más.
- **Otros**: Dependiendo de la necesidad, pueden añadirse scripts en otros lenguajes.

## Estructura del repositorio

Cada carpeta con scripts tiene su propio README con requisitos, uso y detalles. Índice:

### `Scripts/Linux`

| Carpeta | Descripción | README |
| --- | --- | --- |
| `Actualizar Linux` | Lote de comandos `apt`/`dpkg` para actualizar sistemas Debian/Ubuntu. | [README](Scripts/Linux/Actualizar%20Linux/README.md) |
| `bazzite` | Actualizador de Bazzite (+ tests), limpieza de disco, limpieza de GRUB y clonador de usuarios. | [README](Scripts/Linux/bazzite/README.md) |
| `Fuentes_de_Microsoft4Linux` | Instalador de fuentes de Windows/Microsoft en Linux. | [README](Scripts/Linux/Fuentes_de_Microsoft4Linux/README.md) / [ES](Scripts/Linux/Fuentes_de_Microsoft4Linux/README_ES.md) |
| `Horario UTC Windows` | Corregir la hora en arranque dual con Windows (UTC/RTC). | [README](Scripts/Linux/Horario%20UTC%20Windows/README.md) / [ES](Scripts/Linux/Horario%20UTC%20Windows/README_ES.md) |
| `kernel_switcher` | Selector interactivo de kernel de arranque en GRUB (Ubuntu/Debian). | [README](Scripts/Linux/kernel_switcher/README.md) |
| `nemo_imagetools` | Acciones de Nemo para convertir/comprimir imágenes. | [README](Scripts/Linux/nemo_imagetools/README.md) |
| `pdf_optimizer` | Optimiza PDF escaneados en blanco y negro (CCITT). | [README](Scripts/Linux/pdf_optimizer/README.md) |
| `Pyginx` | Gestor gráfico de nginx con perfiles. | [README](Scripts/Linux/Pyginx/README.md) / [ES](Scripts/Linux/Pyginx/README_ES.md) |
| `Qwen_CLI_Uninstaller` | Desinstalador de Qwen CLI y su entorno Node.js (Arch). | [README](Scripts/Linux/Qwen_CLI_Uninstaller/README.md) / [ES](Scripts/Linux/Qwen_CLI_Uninstaller/README_ES.md) |
| `SimpleFTP Server` | Servidor/gestor FTP con perfiles. | [README](Scripts/Linux/SimpleFTP%20Server/README.md) / [ES](Scripts/Linux/SimpleFTP%20Server/README_ES.md) |
| `smart_test_menu` | Menú interactivo para tests SMART con `smartctl`. | [README](Scripts/Linux/smart_test_menu/readme.md) |
| `smartcontrol_disktemp` | Vigilancia de temperatura de NVMe con alertas de escritorio. | [README](Scripts/Linux/smartcontrol_disktemp/README.md) |
| `Virtual Machine Backups` | Copias de seguridad de VMs QEMU y sus snapshots. | [README](Scripts/Linux/Virtual%20Machine%20Backups/README.md) |

### `Scripts/Tools`

| Carpeta | Descripción | README |
| --- | --- | --- |
| `Cambio de compresión` | Reconvierte archivos comprimidos (.zip, .7z, .tar.gz, .rar), en consola o GUI. | [README](Scripts/Tools/Cambio%20de%20compresi%C3%B3n/README.md) |
| `Comprimir Fotografías` | Compresor/convertidor de fotos (v1, v2 y v3). | [README](Scripts/Tools/Comprimir%20Fotograf%C3%ADas/README.md) |
| `FreeCAD_AutoUpdater_Scripts` | Auto-actualizador de FreeCAD (Weekly/Stable) multiplataforma. | [README](Scripts/Tools/FreeCAD_AutoUpdater_Scripts/README.md) / [ES](Scripts/Tools/FreeCAD_AutoUpdater_Scripts/README_ES.md) |
| `Organizar Fotografias` | Organiza fotos por año y mes según EXIF/fecha. | [README](Scripts/Tools/Organizar%20Fotografias/README.md) |
| `primos` | Scripts educativos sobre particiones y primos. | [README](Scripts/Tools/primos/README.md) |
| `trueNAS` | Copia de datasets ZFS entre pools en TrueNAS. | [README](Scripts/Tools/trueNAS/README.md) |
| `Zip2CHD` | Conversor GUI de `.cue`/`.zip`/`.7z` a CHD con `chdman`. | [README](Scripts/Tools/Zip2CHD/README.md) |

### Otros

| Carpeta | Descripción | README |
| --- | --- | --- |
| `Scripts/Dockers` | Stacks/YAML de Docker Compose para servidores de juegos y DLNA en NAS. | [README](Scripts/Dockers/README.md) |
| `Scripts/Games/pysnake` | Juego Snake en Python/Pygame. | [README](Scripts/Games/pysnake/readme.md) |

## Requisitos

Para ejecutar los scripts, es posible que necesites:

- Un sistema basado en Linux (Ubuntu, Debian, Linux Mint, etc.).
- Bash shell y permisos adecuados para ejecutar scripts.
- Python 3.x si ejecutas scripts en Python.
- Dependencias adicionales según cada script (descritas en comentarios dentro de los archivos).

## Instalación y Uso

1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/carlymx/MyScripts.git
   cd MyScripts
   ```
2. **Dar permisos de ejecución a los scripts si es necesario:**
   ```bash
   chmod +x script.sh
   ```
3. **Ejecutar un script:**
   - Para Bash:
     ```bash
     ./script.sh
     ```
   - Para Python:
     ```bash
     python3 script.py
     ```

## Contribuciones

Las contribuciones son bienvenidas. Si deseas mejorar o añadir nuevos scripts, sigue estos pasos:

1. **Haz un fork del repositorio.**
2. **Crea una nueva rama para tu cambio:**
   ```bash
   git checkout -b nueva-funcionalidad
   ```
3. **Realiza tus cambios y sube la rama:**
   ```bash
   git add .
   git commit -m "Añadida nueva funcionalidad"
   git push origin nueva-funcionalidad
   ```
4. **Crea un Pull Request para su revisión.**

## Licencia

Este proyecto está bajo la licencia MIT. Consulta el archivo `LICENSE` para más detalles.

---

Si encuentras útil este repositorio, no olvides darle una ⭐ en GitHub.

