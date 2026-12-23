#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════
#  actualizar-bazzite.sh — Actualizador visual para Bazzite
#
#  Pasos:  rpm-ostree upgrade  →  flatpak update  →  firmware (opcional)
#  Ojo: no es idéntico a «ujust update» (uupd): este no toca Brew ni Distrobox.
#
#  Uso:   bash actualizar-bazzite.sh
#         chmod +x actualizar-bazzite.sh && ./actualizar-bazzite.sh
#
#  Nota:  para reiniciar al terminar:  sudo systemctl reboot
#         para volver a la versión anterior:  sudo rpm-ostree rollback
# ═══════════════════════════════════════════════════════════════════

# ── Comprobación de bash ──────────────────────────────────────────
if [ -z "${BASH_VERSION:-}" ]; then
  echo "Este script necesita bash. Ejecútalo con: bash \"$0\"" >&2
  exit 1
fi

set -u -o pipefail

# ── Ayuda ─────────────────────────────────────────────────────────
case "${1:-}" in
  -h|--help)
    sed -n '3,12p' "$0" | sed 's/^# \{0,1\}//'
    exit 0 ;;
esac

# ── Colores y símbolos ────────────────────────────────────────────
if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  R=$'\e[0m'  B=$'\e[1m'  D=$'\e[2m'
  RED=$'\e[31m' GRN=$'\e[32m' YEL=$'\e[33m' BLU=$'\e[34m' CYA=$'\e[36m'
else
  R='' B='' D='' RED='' GRN='' YEL='' BLU='' CYA=''
fi

# Frames del spinner (braile si el terminal es UTF-8, ASCII si no)
if [[ $(locale charmap 2>/dev/null || echo ASCII) == UTF-8 ]]; then
  FRAMES='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
else
  FRAMES='.oO0o'
fi
FL=${#FRAMES}

# ── Variables globales ────────────────────────────────────────────
ANCHO=58          # ancho de las barras de sección
LOGDIR=""
VER_ANTES=""
FALLOS=0
REINICIO=0
PID_ACTUAL=""     # hijo en curso (para matarlo si hay Ctrl+C)
RESUMEN_ACCIONES=()  # qué se ha hecho en cada paso, para el resumen final

# ── Utilidades de pantalla ────────────────────────────────────────
ok()    { printf '  %s✔%s %s\n' "$GRN" "$R" "$*"; }
aviso() { printf '  %s⚠%s %s\n' "$YEL" "$R" "$*"; }
mal()   { printf '  %s✖%s %s\n' "$RED" "$R" "$*"; }
info()  { printf '  %s•%s %s\n' "$CYA" "$R" "$*"; }
detalle(){ printf '    %s%s%s\n' "$D" "$*" "$R"; }
anotar() { RESUMEN_ACCIONES+=("$*"); }   # guarda una línea para el resumen final

# Repite un carácter n veces:  barra ═ 58
barra() {
  local c=$1 n=$2 s
  printf -v s '%*s' "$n" ''
  printf '%s' "${s// /$c}"
}

seccion() {
  echo
  printf '%s\n' "${B}${BLU}$(barra ═ "$ANCHO")${R}"
  printf '%s\n' "${B}  $1${R}"
  printf '%s\n' "${B}${BLU}$(barra ═ "$ANCHO")${R}"
}

# Campo alineado con etiqueta:  campo "Núcleo:" "$kernel"
campo() {
  printf '    %s%*s%s\n' "$1" $(( 20 - ${#1} )) '' "$2"
}

# Pregunta [s/N]; devuelve 0 si la respuesta es sí
preguntar() {
  local r
  printf '  %s?%s %s [s/N] ' "$YEL" "$R" "$1"
  read -r r || return 1
  [[ $r == [sS] || $r == [sS][iI] ]]
}

salir() {
  local c=${1:-1}
  echo
  [[ -n $LOGDIR ]] && printf '  %sLogs:%s %s\n' "$D" "$R" "$LOGDIR"
  exit "$c"
}

# ── Spinner: ejecuta un comando en segundo plano con animación ────
spinning() {
  local pid=$1 msg=$2 i=0
  if [[ ! -t 1 ]]; then
    printf '  · %s\n' "$msg"
    wait "$pid"; return $?
  fi
  while kill -0 "$pid" 2>/dev/null; do
    printf '\r  %s%s%s %s' "$CYA" "${FRAMES:i%FL:1}" "$R" "$msg"
    i=$((i + 1))
    sleep 0.1
  done
  printf '\r\033[2K'
  wait "$pid"; return $?
}

# correr "mensaje" comando...  → log + spinner + resultado
correr() {
  local msg=$1; shift
  local nombre log rc
  nombre=$(printf '%s' "$msg" | tr -c '[:alnum:]' '-' | cut -c1-40)
  log="$LOGDIR/${nombre}.log"
  "$@" >"$log" 2>&1 &
  PID_ACTUAL=$!
  spinning "$PID_ACTUAL" "$msg"
  rc=$?
  PID_ACTUAL=""
  if (( rc == 0 )); then
    ok "$msg"
    tr '\r' '\n' <"$log" | tail -n 4 | while IFS= read -r l; do
      [[ -n $l ]] && detalle "$l"
    done
  else
    mal "$msg  (código $rc)"
    printf '    %s── últimas líneas del log ──%s\n' "$D" "$R"
    tr '\r' '\n' <"$log" | tail -n 12 | while IFS= read -r l; do
      printf '    %s%s%s\n' "$RED" "$l" "$R"
    done
    printf '    %sLog completo: %s%s\n' "$D" "$log" "$R"
    FALLOS=$((FALLOS + 1))
  fi
  return $rc
}

# ── Banner ────────────────────────────────────────────────────────
mostrar_banner() {
  local l1="ACTUALIZADOR DE BAZZITE"
  local l2="Sistema inmutable · rpm-ostree + Flatpak"
  local w=$(( ANCHO - 2 ))
  echo
  printf '%s\n' "$CYA$B"
  printf '╭%s╮\n' "$(barra ─ "$w")"
  printf '│      %s%*s│\n' "$l1" $(( w - 6 - ${#l1} )) ''
  printf '│      %s%*s│\n' "$l2" $(( w - 6 - ${#l2} )) ''
  printf '╰%s╯\n' "$(barra ─ "$w")"
  printf '%s' "$R"
}

# ── Elevar a administrador (una sola vez, sin bucles) ─────────────
elevar() {
  if [[ ${EUID} -ne 0 ]]; then
    if [[ " $* " == *" --elevado "* ]]; then
      mal "Se perdió el permiso de administrador."; exit 1
    fi
    if ! command -v sudo >/dev/null 2>&1; then
      mal "No se encontró sudo."; exit 1
    fi
    echo
    printf '  %s🔐%s Se necesita permiso de administrador.\n' "$YEL" "$R"
    printf '  %s  Escribe tu clave cuando el sistema te lo pida.%s\n' "$D" "$R"
    local script
    script=$(readlink -f "${BASH_SOURCE[0]}") || script=""
    if [[ -z $script || ! -f $script ]]; then
      mal "Guarda el script en un archivo para poder ejecutarlo."
      exit 1
    fi
    exec sudo -- bash "$script" --elevado "$@"
  fi
}

# ── Paso 1: estado y comprobaciones (sin privilegios) ─────────────
comprobar_entorno() {
  if grep -q '^ID=bazzite' /etc/os-release; then
    ok "Sistema detectado: Bazzite"
  else
    aviso "Esto no parece Bazzite (ID≠bazzite)."
    preguntar "¿Continuar de todos modos?" || salir 1
  fi
  if command -v rpm-ostree >/dev/null 2>&1; then
    ok "rpm-ostree disponible"
  else
    mal "No se encontró rpm-ostree."; salir 1
  fi
}

# Versión del despliegue arrancado (solo lectura, funciona sin root)
leer_version_actual() {
  rpm-ostree status --booted 2>/dev/null | grep -m1 -E '^[[:space:]]+Version:' \
    | sed 's/^[[:space:]]*Version:[[:space:]]*//'
}

mostrar_estado() {
  local pretty kernel up nfl
  pretty=$(grep -m1 '^PRETTY_NAME=' /etc/os-release | cut -d= -f2- | tr -d '"')
  kernel=$(uname -r)
  up=$(uptime -p 2>/dev/null || true)
  VER_ANTES=$(leer_version_actual)
  nfl=$(flatpak list --system --columns=application 2>/dev/null | wc -l | tr -d ' ')

  echo
  printf '  %s%sEstado actual%s\n' "$B" "$CYA" "$R"
  campo "Sistema:" "$pretty"
  campo "Núcleo:" "$kernel"
  campo "En marcha desde:" "$up"
  campo "Versión base:" "${VER_ANTES:-desconocida}"
  campo "Flatpaks:" "$nfl aplicaciones (Flathub)"

  echo
  printf '  %s%sDespliegues de rpm-ostree:%s\n' "$B" "$CYA" "$R"
  rpm-ostree status 2>/dev/null | sed -n '1,26p' | while IFS= read -r l; do
    detalle "$l"
  done
}

comprobar_red() {
  if ! command -v curl >/dev/null 2>&1; then
    info "curl no disponible; se omite la comprobación de red."
    return 0
  fi
  if curl -fsI --max-time 8 -o /dev/null https://fedoraproject.org/; then
    ok "Conexión a internet"
    return 0
  fi
  aviso "Sin respuesta de fedoraproject.org."
  preguntar "¿Continuar de todos modos?" || salir 1
}

# ── Paso 2: sistema base ──────────────────────────────────────────
actualizar_base() {
  info "Versión desplegada: ${VER_ANTES:-desconocida}"
  if correr "Descargando e instalando la nueva imagen del sistema…" rpm-ostree upgrade; then
    local nueva
    nueva=$(rpm-ostree status 2>/dev/null | grep -m1 -E '^[[:space:]]+Version:' \
            | sed 's/^[[:space:]]*Version:[[:space:]]*//')
    if [[ -n $nueva && $nueva != "$VER_ANTES" ]]; then
      REINICIO=1
      ok "Nueva versión lista: $nueva"
      anotar "Sistema base: ${VER_ANTES:-desconocida} → $nueva (pendiente de reiniciar)"
    else
      info "El sistema base ya estaba en su última versión."
      anotar "Sistema base: ya estaba al día (${VER_ANTES:-desconocida})"
    fi
  else
    anotar "Sistema base: falló rpm-ostree upgrade (ver log)"
  fi
}

# ── Paso 3: aplicaciones Flatpak ──────────────────────────────────
actualizar_flatpak() {
  local nfl
  nfl=$(flatpak list --system --columns=application 2>/dev/null | wc -l | tr -d ' ')
  if (( nfl == 0 )); then
    info "No hay aplicaciones Flatpak instaladas; se omite."
    anotar "Flatpak: sin aplicaciones de sistema; omitido"
    return 0
  fi
  info "$nfl aplicaciones instaladas vía Flathub"
  if correr "Actualizando aplicaciones Flatpak (puede tardar)…" \
    flatpak update --system -y --noninteractive; then
    anotar "Flatpak: $nfl aplicaciones de sistema actualizadas"
  else
    anotar "Flatpak: falló la actualización de $nfl aplicaciones (ver log)"
  fi
}

# ── Paso 4: firmware (opcional) ────────────────────────────────────
firmware_opcional() {
  if ! command -v fwupdmgr >/dev/null 2>&1; then
    info "fwupd no está instalado; se omite este paso."
    anotar "Firmware: fwupdmgr no instalado; omitido"
    return 0
  fi
  if ! preguntar "¿Comprobar si hay firmware pendiente?"; then
    info "Paso omitido."
    anotar "Firmware: omitido por el usuario (no se comprobó)"
    return 0
  fi
  correr "Descargando metadatos de firmware…" fwupdmgr refresh
  local out rc logfw
  logfw="$LOGDIR/firmware-get-updates.log"
  out=$(fwupdmgr get-updates 2>&1); rc=$?
  printf '%s\n' "$out" > "$logfw" 2>/dev/null || true
  echo
  printf '%s\n' "$out" | sed 's/^/    /'
  # Aquí va una cadena (here-string), no una tubería: con pipefail, grep -q
  # cerraría la tubería antes de tiempo y printf moriría por SIGPIPE (SC2337).
  if grep -qiE 'no updates|no hay actualizaciones|ninguna actualizaci[oó]n|sin actualizaciones' <<<"$out"; then
    ok "Firmware al día"
    anotar "Firmware: ya al día"
    return 0
  fi
  if (( rc != 0 )); then
    aviso "No se pudo consultar el firmware (¿daemon no disponible?)."
    detalle "Log: $logfw"
    anotar "Firmware: no se pudo consultar (log: $logfw)"
    return 0
  fi
  if preguntar "¿Aplicar estas actualizaciones de firmware?"; then
    if correr "Instalando firmware…" fwupdmgr update; then
      anotar "Firmware: actualizaciones aplicadas"
    else
      anotar "Firmware: falló la instalación (ver log)"
    fi
  else
    info "Firmware no modificado."
    anotar "Firmware: había actualizaciones pero no se aplicaron"
  fi
}

# ── Resumen final ─────────────────────────────────────────────────
resumen() {
  seccion "RESUMEN"
  if [[ -n ${RESUMEN_ACCIONES[*]:-} ]]; then
    printf '  %s%sLo que se ha hecho:%s\n' "$B" "$CYA" "$R"
    local a
    for a in "${RESUMEN_ACCIONES[@]}"; do detalle "• $a"; done
    echo
  fi
  if (( FALLOS == 0 )); then
    ok "Actualización completada sin errores."
  else
    mal "Hubo $FALLOS error(es). Revisa los logs indicados arriba."
  fi
  if (( REINICIO )); then
    aviso "Hay una versión nueva del sistema: falta reiniciar para aplicarla."
  else
    info "No se requiere reinicio."
  fi
  [[ -n $LOGDIR ]] && printf '  %sLogs guardados en:%s %s\n' "$D" "$R" "$LOGDIR"
  echo

  if (( REINICIO )); then
    if preguntar "¿Reiniciar el equipo ahora?"; then
      echo
      info "Reiniciando…"
      systemctl reboot
      return 0
    fi
    info "Puedes reiniciar más tarde con:  sudo systemctl reboot"
  fi
  echo
}

# ── Limpieza: mata el hijo en curso si hay interrupción ───────────
# shellcheck disable=SC2329  # se invoca desde el trap (indirectamente)
limpiar() {
  if [[ -n ${PID_ACTUAL:-} ]]; then
    kill -TERM "$PID_ACTUAL" 2>/dev/null
    sleep 1
    kill -KILL "$PID_ACTUAL" 2>/dev/null
    wait "$PID_ACTUAL" 2>/dev/null
    PID_ACTUAL=""
  fi
}

# ═══════════════════════════════════════════════════════════════════
main() {
  local elevado=0
  [[ " $* " == *" --elevado "* ]] && elevado=1

  if (( elevado )) && [[ ${EUID} -ne 0 ]]; then
    mal "Se perdió el permiso de administrador."; exit 1
  fi

  trap 'limpiar; echo; aviso "Interrumpido por el usuario."; salir 130' INT TERM

  if (( elevado )); then
    # Segunda pasada (ya somos root): no repetir banner ni paso 1
    LOGDIR=$(mktemp -d "${TMPDIR:-/tmp}/bazzite-update.XXXXXX") \
      || LOGDIR=$(mktemp -d) \
      || { mal "No se pudo crear el directorio de logs."; exit 1; }
    echo
    ok "Permisos de administrador concedidos"
    VER_ANTES=$(leer_version_actual)
  else
    mostrar_banner
    seccion "PASO 1/4 · ESTADO Y COMPROBACIONES"
    comprobar_entorno
    mostrar_estado
    comprobar_red
  fi

  elevar "$@"          # ← a partir de aquí se ejecuta como root

  seccion "PASO 2/4 · SISTEMA BASE (rpm-ostree)"
  actualizar_base

  seccion "PASO 3/4 · APLICACIONES FLATPAK"
  actualizar_flatpak

  seccion "PASO 4/4 · FIRMWARE (opcional)"
  firmware_opcional

  resumen
  exit $(( FALLOS > 0 ))
}

main "$@"
