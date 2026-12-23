#!/bin/bash
#
# script_nvme_temp_control.sh
# Vigila la temperatura de los discos NVMe y avisa por notify-send al superar UMBRAL.
#
# Uso: ./script_nvme_temp_control.sh   (Ctrl+C para terminar)
# Requiere: nvme (nvme-cli), notify-send (libnotify) y sudo.
#
set -u

# Umbral de temperatura para avisar (puedes bajarlo a 40 para probar que funciona)
UMBRAL=70
# Segundos entre comprobaciones
INTERVALO=10

echo "-------------------------------------------------------"
echo "Iniciando vigilancia de discos NVMe..."
echo "Umbral de alerta: $UMBRAL°C"
echo "Comprobación cada $INTERVALO segundos."
echo "-------------------------------------------------------"

# Detectar discos y guardarlos en una lista
mapfile -t DISCOS < <(ls /dev/nvme[0-9]n[0-9] 2>/dev/null)

if [ ${#DISCOS[@]} -eq 0 ]; then
    echo "❌ Error: No se detectaron discos NVMe."
    exit 1
fi

while true; do
    echo "[$(date +%H:%M:%S)] Comprobando temperaturas:"

    for DISCO in "${DISCOS[@]}"; do
        # Obtener temperatura
        TEMP=$(sudo nvme smart-log "$DISCO" 2>/dev/null | grep '^temperature' | awk '{print $3}')

        # Si la lectura falla (sin permisos, error de nvme...), avisar y seguir
        if [[ ! "$TEMP" =~ ^[0-9]+$ ]]; then
            echo "  -> $DISCO: no se pudo leer la temperatura"
            continue
        fi

        # Mostrar temperatura actual en la terminal para que veas que funciona
        echo "  -> $DISCO: $TEMP°C"

        # Lógica de alerta
        if [ "$TEMP" -ge "$UMBRAL" ]; then
            notify-send -u critical "⚠️ ALERTA DE CALOR" "El disco $DISCO está a $TEMP°C."
            echo "     ¡ALERTA ENVIADA PARA $DISCO!"
        fi
    done

    echo "-------------------------------------------------------"
    sleep "$INTERVALO"
done
