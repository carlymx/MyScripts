#!/usr/bin/env bash
# Instala las acciones de Nemo de este directorio en ~/.local/share/nemo/actions
# y ajusta la línea Exec= de cada una a la ubicación real de esta copia del repo.
#
# Uso: bash instalar_acciones.sh [v1|v2]   (por defecto v2)
set -euo pipefail

BASE="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
VERSION="${1:-v2}"

case "$VERSION" in
  v1|v2) ;;
  -h|--help)
    echo "Uso: $0 [v1|v2]"
    echo "Copia las acciones .nemo_action de la versión elegida a la carpeta"
    echo "de acciones de Nemo y reescribe su línea Exec= para"
    echo "apuntar a $BASE/<versión>/."
    exit 0
    ;;
  *)
    echo "Versión no válida: $VERSION (usa v1 o v2)" >&2
    exit 2
    ;;
esac

SCRIPT="$BASE/$VERSION/nemo_imagetools_${VERSION}.sh"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/nemo/actions"

if [ ! -f "$SCRIPT" ]; then
  echo "No se encuentra $SCRIPT" >&2
  exit 1
fi
chmod +x "$SCRIPT"
mkdir -p "$DEST"

shopt -s nullglob
acciones=("$BASE/$VERSION"/*.nemo_action)
if [ ${#acciones[@]} -eq 0 ]; then
  echo "No hay acciones .nemo_action en $BASE/$VERSION" >&2
  exit 1
fi

for accion in "${acciones[@]}"; do
  nombre="$(basename -- "$accion")"
  sed "s|^Exec=.*/nemo_imagetools_${VERSION}\.sh|Exec=$SCRIPT|" "$accion" > "$DEST/$nombre"
  echo "Instalada: $DEST/$nombre"
done

echo
echo "Hecho. Reinicia Nemo para recargar las acciones:  nemo -q"
echo "Para el submenú, revisa «Organizar Acciones en NEMO.png»."
