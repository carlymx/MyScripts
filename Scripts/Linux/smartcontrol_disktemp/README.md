# SmartControl DiskTemp

`script_nvme_temp_control.sh`: vigilancia continua de la temperatura de los discos **NVMe** con alerta de escritorio cuando se supera un umbral.

## Funcionamiento

- Detecta discos con el patrón `/dev/nvme[0-9]n[0-9]`.
- Lee la temperatura con `sudo nvme smart-log <disco>` (campo `temperature`).
- Si la temperatura es mayor o igual que `UMBRAL` (70 °C por defecto), lanza una notificación crítica con `notify-send` y lo muestra en la terminal.
- Se detiene con `Ctrl+C`.

## Requisitos

- `nvme-cli` (`nvme`).
- `libnotify` (`notify-send`) y una sesión gráfica.
- `sudo`: se usa en cada lectura, así que conviene tener la contraseña en caché o una regla `NOPASSWD` para `nvme`; si no, la pedirá repetidamente.

```bash
sudo apt install nvme-cli libnotify-bin
```

## Uso

```bash
chmod +x script_nvme_temp_control.sh
./script_nvme_temp_control.sh
```

## Personalización

- Umbral: edita `UMBRAL=70` al principio del script.
- Intervalo: cambia `sleep 10` (la cabecera dice «cada 60 segundos», pero el bucle espera 10).

## Notas

- Pensado para ejecutarse en una terminal; no es un servicio. Para dejarlo permanente, ejecútalo con `systemd --user` o como tarea al inicio.
- El bucle es infinito y no usa `set -e`: si una lectura falla (por ejemplo, sin permisos), `TEMP` puede quedar vacío y la comparación `[ "$TEMP" -ge "$UMBRAL" ]` dará error en esa iteración.
