# SmartControl DiskTemp

`script_nvme_temp_control.sh`: vigilancia continua de la temperatura de los discos **NVMe** con alerta de escritorio cuando se supera un umbral.

## Funcionamiento

- Detecta discos con el patrón `/dev/nvme[0-9]n[0-9]`.
- Cada `INTERVALO` segundos (10 por defecto) lee la temperatura con `sudo nvme smart-log <disco>`.
- Si la temperatura es mayor o igual que `UMBRAL` (70 °C por defecto), lanza una notificación crítica con `notify-send` y lo muestra en la terminal.
- Si una lectura falla (sin permisos, error de `nvme`...), lo indica y continúa con el siguiente disco sin romper el bucle.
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
- Intervalo: edita `INTERVALO=10` (se usa tanto en el mensaje de inicio como en `sleep`).

## Notas

- Pensado para ejecutarse en una terminal; no es un servicio. Para dejarlo permanente, ejecútalo con `systemd --user` o como tarea al inicio.
- El bucle es infinito; se detiene con `Ctrl+C`.
