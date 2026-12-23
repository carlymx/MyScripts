#!/bin/bash
#
# Actualiza_Linux_Debian.sh
# Actualiza y limpia un sistema Debian/Ubuntu con apt y dpkg.
#
# Uso: ./Actualiza_Linux_Debian.sh   (pide sudo en cada comando)
# Requiere: bash, apt-get, dpkg y sudo.
#
set -euo pipefail

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    echo "Uso: $0"
    echo "Actualiza los paquetes instalados y limpia la caché en Debian/Ubuntu."
    echo "Pide sudo en cada paso; se detiene si algún comando falla."
    exit 0
fi

paso() { echo; echo "==> $*"; }

paso "1/7 apt-get update (actualizar lista de paquetes)"
sudo apt-get update

paso "2/7 apt-get full-upgrade (actualizar paquetes instalados)"
sudo apt-get full-upgrade

paso "3/7 apt-get install -f (reparar dependencias rotas)"
sudo apt-get install -f

paso "4/7 dpkg --configure -a (configurar paquetes pendientes)"
sudo dpkg --configure -a

paso "5/7 apt-get clean y apt-get autoclean (vaciar caché de paquetes)"
sudo apt-get clean
sudo apt-get autoclean

paso "6/7 apt-get autoremove --purge (quitar paquetes y configuraciones huérfanas)"
sudo apt-get autoremove --purge

paso "7/7 Actualización pendiente restante"
apt list --upgradable 2>/dev/null || true

echo
echo "Actualización completada."
