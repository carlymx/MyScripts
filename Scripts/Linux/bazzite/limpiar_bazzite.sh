#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════
#  limpiar_bazzite.sh — Limpieza segura para Bazzite
#
#  Pasos: Flatpak, contenedores (podman/distrobox), ~/.cache, papelera,
#  journal (7 días), descargas de Steam y sistema base (rpm-ostree/ostree).
#
#  Uso:  ./limpiar_bazzite.sh [opciones]
#    -n, --dry-run        enseña qué haría y cuánto se liberaría, sin borrar
#    -y, --yes            responde «sí» a todo (¡úsalo con cuidado!)
#    -i, --informe RUTA   guarda el informe final en esa ruta
#    -h, --help           muestra esta ayuda
#
#  No se ejecuta como root; usa sudo solo en los pasos que lo necesitan.
#  Cada comando guarda su log en /tmp/limpiar-bazzite.XXXXXX
#  Al terminar escribe un informe de todo lo hecho en
#  ~/Documentos/informe-limpieza-bazzite-AAAAMMDD-HHMMSS.txt
#  El informe incluye lo liberado por cada concepto y el total.
# ═══════════════════════════════════════════════════════════════════

if [ -z "${BASH_VERSION:-}" ]; then
  echo "Este script necesita bash. Ejecútalo con: bash \"$0\"" >&2
  exit 1
fi

set -u -o pipefail

ayuda() { sed -n '3,18p' "$0" | sed 's/^# \{0,1\}//'; }

DRY=0
SI=0
INFORME=""
while (($# > 0)); do
  case $1 in
    -h|--help)    ayuda; exit 0 ;;
    -n|--dry-run) DRY=1 ;;
    -y|--yes)     SI=1 ;;
    -i|--informe)
      if [[ $# -lt 2 || -z $2 ]]; then
        printf 'Falta la ruta del informe tras %s\n\n' "$1" >&2
        ayuda >&2
        exit 2
      fi
      INFORME=$2
      shift ;;
    *)
      printf 'Opción desconocida: %s\n\n' "$1" >&2
      ayuda >&2
      exit 2 ;;
  esac
  shift
done

# ── Colores ────────────────────────────────────────────────────────
if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
  R=$'\e[0m'   B=$'\e[1m'   D=$'\e[2m'
  RED=$'\e[31m' GRN=$'\e[32m' YEL=$'\e[33m' BLU=$'\e[34m' CYA=$'\e[36m'
else
  R='' B='' D='' RED='' GRN='' YEL='' BLU='' CYA=''
fi

# ── Estado global ──────────────────────────────────────────────────
ANCHO=58
TOTAL_PASOS=8
RESUMEN=()          # líneas de lo que se ha hecho / omitido
FALLOS=0
LOGDIR=""
ESPACIO_ANTES=0
LIBERADO_DETALLE=() # "concepto|bytes" de lo liberado, por concepto
LIBERADO_TOTAL=0
VACIADO_BYTES=0     # bytes liberados por el último vaciar_dir

# ── Pantalla ───────────────────────────────────────────────────────
ok()     { printf '  %s✔%s %s\n' "$GRN" "$R" "$*"; }
aviso()  { printf '  %s⚠%s %s\n' "$YEL" "$R" "$*"; }
mal()    { printf '  %s✖%s %s\n' "$RED" "$R" "$*"; }
info()   { printf '  %s•%s %s\n' "$CYA" "$R" "$*"; }
detalle(){ printf '    %s%s%s\n' "$D" "$*" "$R"; }
anotar() { RESUMEN+=("$*"); }

barra() {
  local c=$1 n=$2 s
  printf -v s '%*s' "$n" ''
  printf '%s' "${s// /$c}"
}

seccion() {
  echo
  printf '%s\n' "${B}${BLU}$(barra ─ "$ANCHO")${R}"
  printf '%s\n' "${B}  $1${R}"
  printf '%s\n' "${B}${BLU}$(barra ─ "$ANCHO")${R}"
}

paso_cabecera() { seccion "PASO $1/$TOTAL_PASOS · $2"; }

# Pregunta [s/N] (no = por defecto). Con --yes devuelve sí; con --dry-run
# también (para que el modo prueba muestre qué se haría), sin leer teclado.
preguntar() {
  local r
  if (( SI )); then
    printf '  %s?%s %s → sí (--yes)\n' "$YEL" "$R" "$1"
    return 0
  fi
  if (( DRY )); then
    printf '  %s?%s %s → (%sdry-run%s: sí)\n' "$YEL" "$R" "$1" "$D" "$R"
    return 0
  fi
  printf '  %s?%s %s [s/N] ' "$YEL" "$R" "$1"
  read -r r || return 1
  [[ $r == [sS] || $r == [sS][iI] ]]
}

# ── Datos del sistema ──────────────────────────────────────────────
os_release() {
  sed -n "s/^$1=//p" /etc/os-release 2>/dev/null | tr -d '"' | head -n 1
}

# ── Espacio y tamaños ──────────────────────────────────────────────
# Bazzite usa composefs en / (100% lleno), por eso se mide /var.
espacio_libre() {
  local v
  v=$(df -B1 /var 2>/dev/null | awk 'NR==2 {print $4}')
  [[ -n $v ]] || v=$(df -B1 /var/home 2>/dev/null | awk 'NR==2 {print $4}')
  printf '%s' "${v:-0}"
}

format_bytes() {
  local bytes=${1:-}
  if [[ ! $bytes =~ ^[0-9]+$ ]]; then printf '0 B'; return; fi
  if command -v numfmt >/dev/null 2>&1; then
    numfmt --to=iec --suffix=B "$bytes" 2>/dev/null || printf '%s B' "$bytes"
  elif (( bytes > 1073741824 )); then printf '%d GiB' $((bytes / 1073741824))
  elif (( bytes > 1048576 )); then printf '%d MiB' $((bytes / 1048576))
  elif (( bytes > 1024 )); then printf '%d KiB' $((bytes / 1024))
  else printf '%s B' "$bytes"
  fi
}

# Tamaño real en disco, en bytes (0 si no existe o no se puede leer).
bytes_de() {
  local b
  b=$(du -s -B1 -- "$1" 2>/dev/null | awk 'NR==1 {print $1}')
  [[ $b =~ ^[0-9]+$ ]] || b=0
  printf '%s' "$b"
}

# Suma de bytes_de para varias rutas.
bytes_rutas() {
  local t=0 r b
  for r in "$@"; do
    b=$(bytes_de "$r")
    t=$((t + b))
  done
  printf '%s' "$t"
}

# Tamaño que ocupa el journal ahora mismo, en bytes (0 si no se sabe).
journal_bytes() {
  local out num
  command -v journalctl >/dev/null 2>&1 || { printf '0'; return 0; }
  out=$(journalctl --disk-usage 2>/dev/null | tail -n 1)
  num=$(grep -oE '[0-9]+(\.[0-9]+)?[BKMGTPE]' <<<"$out" | tail -n 1)
  if [[ -n $num ]] && command -v numfmt >/dev/null 2>&1; then
    LC_ALL=C numfmt --from=iec "$num" 2>/dev/null || printf '0'
  else
    printf '0'
  fi
}

# Anota un concepto y cuántos bytes ha liberado; suma al total.
sumar_liberado() {
  local concepto=$1 bytes=${2:-0}
  [[ $bytes =~ ^[0-9]+$ ]] || bytes=0
  LIBERADO_DETALLE+=("$concepto|$bytes")
  LIBERADO_TOTAL=$((LIBERADO_TOTAL + bytes))
}

# Vacía el CONTENIDO de un directorio conservando el propio directorio.
# Deja en VACIADO_BYTES los bytes realmente liberados (medidos antes/después).
vaciar_dir() {
  local d=$1 antes despues
  [[ -d $d ]] || { VACIADO_BYTES=0; return 0; }
  antes=$(bytes_de "$d")
  find "$d" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} + 2>/dev/null || { VACIADO_BYTES=0; return 1; }
  despues=$(bytes_de "$d")
  VACIADO_BYTES=$((antes - despues))
  (( VACIADO_BYTES < 0 )) && VACIADO_BYTES=0
  return 0
}

# ── Ejecución de comandos con log y estado real ────────────────────
correr() {
  local desc=$1
  shift
  if (( DRY )); then
    info "[dry-run] $desc"
    anotar "… $desc (dry-run)"
    return 0
  fi
  local log rc
  if [[ -n $LOGDIR ]]; then
    log="$LOGDIR/$(printf '%s' "$desc" | tr -c '[:alnum:]' '-' | cut -c1-48).log"
  else
    log=/dev/null
  fi
  "$@" >"$log" 2>&1
  rc=$?
  if (( rc == 0 )); then
    ok "$desc"
    anotar "✔ $desc"
  else
    mal "$desc  (código $rc)"
    if [[ -s $log ]]; then
      detalle "Últimas líneas:"
      tail -n 5 "$log" | sed 's/^/      /'
    fi
    [[ $log != /dev/null ]] && detalle "Log: $log"
    FALLOS=$((FALLOS + 1))
    anotar "✖ $desc (código $rc)"
  fi
  return 0
}

# ==================================================================
#  PASOS
# ==================================================================

# ── Paso 1: Flatpak ────────────────────────────────────────────────
paso_flatpak() {
  paso_cabecera 1 "FLATPAK (reparar y quitar runtimes sin usar)"
  if ! command -v flatpak >/dev/null 2>&1; then
    aviso "flatpak no está instalado; se omite."
    anotar "Flatpak: omitido (no instalado)"
    return 0
  fi
  local antes=0
  if (( ! DRY )); then
    antes=$(bytes_rutas "$HOME/.local/share/flatpak" /var/lib/flatpak)
  fi
  correr "Flatpak: reparar la instalación de usuario" flatpak repair --user
  correr "Flatpak: quitar runtimes sin usar (usuario)" \
    flatpak uninstall --unused --user -y --noninteractive
  if command -v sudo >/dev/null 2>&1; then
    correr "Flatpak: quitar runtimes sin usar (sistema)" \
      sudo flatpak uninstall --unused --system -y --noninteractive
  else
    aviso "Sin sudo: no se toca la instalación de sistema."
    anotar "Flatpak sistema: omitido (sin sudo)"
  fi
  if (( ! DRY )); then
    local despues lib
    despues=$(bytes_rutas "$HOME/.local/share/flatpak" /var/lib/flatpak)
    lib=$((antes - despues))
    (( lib < 0 )) && lib=0
    sumar_liberado "Flatpak (reparación y runtimes sin usar)" "$lib"
    if (( lib > 0 )); then
      info "Flatpak: liberados $(format_bytes "$lib")"
    fi
  fi
}

# ── Paso 2: temporales del repo Flatpak ────────────────────────────
paso_flatpak_tmp() {
  paso_cabecera 2 "TEMPORALES DEL REPO FLATPAK"
  local d="$HOME/.local/share/flatpak/repo/tmp"
  if [[ ! -d $d ]]; then
    info "No existe $d; nada que limpiar."
    anotar "Flatpak tmp: nada"
    return 0
  fi
  if [[ -z $(ls -A "$d" 2>/dev/null) ]]; then
    info "El directorio de temporales ya está vacío."
    anotar "Flatpak tmp: vacío"
    return 0
  fi
  local sz
  sz=$(format_bytes "$(bytes_de "$d")")
  if preguntar "¿Vaciar los temporales del repo Flatpak ($sz)?"; then
    if (( DRY )); then
      info "[dry-run] vaciar $d ($sz)"
      anotar "Flatpak tmp: se vaciaría ($sz)"
      return 0
    fi
    if vaciar_dir "$d"; then
      local lib=${VACIADO_BYTES:-0}
      ok "Temporales de Flatpak vaciados ($(format_bytes "$lib"))"
      anotar "Flatpak tmp: vaciado ($(format_bytes "$lib"))"
      sumar_liberado "Temporales del repo Flatpak" "$lib"
    else
      mal "No se pudo vaciar $d"
      FALLOS=$((FALLOS + 1))
      anotar "✖ Flatpak tmp"
    fi
  else
    info "Omitido."
    anotar "Flatpak tmp: omitido"
  fi
}

# ── Paso 3: contenedores podman / distrobox ────────────────────────
paso_contenedores() {
  paso_cabecera 3 "CONTENEDORES (podman y distrobox)"
  if command -v podman >/dev/null 2>&1; then
    local n
    n=$(podman ps -a --format '{{.Names}}' 2>/dev/null | grep -c .)
    if (( n > 0 )); then
      detalle "$n contenedor(es) podman:"
      podman ps -a --format '{{.Names}}  {{.Status}}' 2>/dev/null | sed 's/^/      /'
    fi
    if preguntar "¿Podar podman (contenedores parados, redes sin usar, imágenes colgantes)?"; then
      local antes=0 despues lib
      if (( ! DRY )); then
        antes=$(bytes_rutas "$HOME/.local/share/containers" /var/lib/containers)
      fi
      correr "podman: podar datos sin usar" podman system prune -f
      if (( ! DRY )); then
        despues=$(bytes_rutas "$HOME/.local/share/containers" /var/lib/containers)
        lib=$((antes - despues)); (( lib < 0 )) && lib=0
        sumar_liberado "Podman (datos sin usar)" "$lib"
        (( lib > 0 )) && info "Podman: liberados $(format_bytes "$lib")"
      fi
    else
      info "Podman omitido."
      anotar "Podman: omitido"
    fi
  else
    aviso "podman no está instalado; se omite."
    anotar "Podman: omitido (no instalado)"
  fi

  if command -v distrobox >/dev/null 2>&1; then
    local cajas
    cajas=$(distrobox list 2>/dev/null | tail -n +2 | grep -v '^[[:space:]]*$')
    if [[ -z $cajas ]]; then
      info "No hay cajas distrobox."
      anotar "Distrobox: sin cajas"
    else
      aviso "Se borrarían TODAS estas cajas distrobox (apps y datos incluidos):"
      printf '%s\n' "$cajas" | sed 's/^/      /'
      if preguntar "¿Borrar todas las cajas distrobox?"; then
        local antes=0 despues lib
        if (( ! DRY )); then
          antes=$(bytes_rutas "$HOME/.local/share/containers" /var/lib/containers)
        fi
        correr "distrobox: borrar todas las cajas" distrobox rm --all --force
        if (( ! DRY )); then
          despues=$(bytes_rutas "$HOME/.local/share/containers" /var/lib/containers)
          lib=$((antes - despues)); (( lib < 0 )) && lib=0
          sumar_liberado "Distrobox (cajas borradas)" "$lib"
          (( lib > 0 )) && info "Distrobox: liberados $(format_bytes "$lib")"
        fi
      else
        info "Distrobox omitido."
        anotar "Distrobox: omitido"
      fi
    fi
  else
    aviso "distrobox no está instalado; se omite."
    anotar "Distrobox: omitido (no instalado)"
  fi
}

# ── Paso 4: caché de usuario ───────────────────────────────────────
paso_cache() {
  paso_cabecera 4 "CACHÉ DE USUARIO (~/.cache)"
  local c="$HOME/.cache"
  if [[ ! -d $c || -z $(ls -A "$c" 2>/dev/null) ]]; then
    info "La caché de usuario no existe o ya está vacía."
    anotar "Caché: nada"
    return 0
  fi
  local total_bytes total
  total_bytes=$(bytes_de "$c")
  total=$(format_bytes "$total_bytes")
  detalle "Total: $total. Mayores subdirectorios:"
  du -sh "$c"/* 2>/dev/null | sort -h | tail -n 5 | sed 's/^/      /'
  if preguntar "¿Vaciar TODA la caché de usuario ($total)? Incluye navegadores, shaders y cachés de uv/pip/brew"; then
    if (( DRY )); then
      info "[dry-run] vaciar $c ($total)"
      anotar "Caché: se vaciaría ($total)"
      return 0
    fi
    if vaciar_dir "$c"; then
      local lib=${VACIADO_BYTES:-0}
      ok "Caché de usuario vaciada ($(format_bytes "$lib"))"
      anotar "Caché: vaciada ($(format_bytes "$lib"))"
      sumar_liberado "Caché de usuario (~/.cache)" "$lib"
    else
      mal "Falló el borrado de $c"
      FALLOS=$((FALLOS + 1))
      anotar "✖ Caché"
    fi
  else
    info "Omitido."
    anotar "Caché: omitida"
  fi
}

# ── Paso 5: papelera ───────────────────────────────────────────────
paso_papelera() {
  paso_cabecera 5 "PAPELERA (~/.local/share/Trash)"
  local t="$HOME/.local/share/Trash"
  if [[ ! -d $t ]]; then
    info "No existe la papelera."
    anotar "Papelera: nada"
    return 0
  fi
  local items total
  items=$(find "$t/files" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d ' ')
  total=$(format_bytes "$(bytes_de "$t")")
  if (( items == 0 )); then
    info "La papelera ya está vacía."
    anotar "Papelera: vacía"
    return 0
  fi
  detalle "$items elemento(s), $total"
  if preguntar "¿Vaciar la papelera ($items elementos, $total)? Es permanente"; then
    if (( DRY )); then
      info "[dry-run] vaciar $t/{files,info,expunged} ($total)"
      anotar "Papelera: se vaciaría ($total)"
      return 0
    fi
    local antes despues lib sub rc=0
    antes=$(bytes_de "$t")
    for sub in files info expunged; do
      [[ -d $t/$sub ]] || continue
      vaciar_dir "$t/$sub" || rc=1
    done
    despues=$(bytes_de "$t")
    lib=$((antes - despues)); (( lib < 0 )) && lib=0
    if (( rc == 0 )); then
      ok "Papelera vaciada ($(format_bytes "$lib"))"
      anotar "Papelera: vaciada ($(format_bytes "$lib"))"
      sumar_liberado "Papelera (~/.local/share/Trash)" "$lib"
    else
      mal "Algo falló vaciando la papelera"
      FALLOS=$((FALLOS + 1))
      anotar "✖ Papelera"
    fi
  else
    info "Omitido."
    anotar "Papelera: omitida"
  fi
}

# ── Paso 6: journal ────────────────────────────────────────────────
paso_logs() {
  paso_cabecera 6 "LOGS DEL SISTEMA (journal, 7 días)"
  if ! command -v journalctl >/dev/null 2>&1; then
    aviso "journalctl no está instalado; se omite."
    anotar "Journal: omitido"
    return 0
  fi
  if ! command -v sudo >/dev/null 2>&1; then
    aviso "Sin sudo: se omite el journal."
    anotar "Journal: omitido (sin sudo)"
    return 0
  fi
  local uso
  uso=$(journalctl --disk-usage 2>/dev/null | sed -E 's/.*take up //; s/\.$//')
  [[ -n $uso ]] || uso="desconocido"
  if preguntar "¿Borrar los logs de journal con más de 7 días? (uso actual: $uso)"; then
    local antes=0 despues lib
    if (( ! DRY )); then
      antes=$(journal_bytes)
    fi
    correr "journalctl: rotar logs a 7 días" sudo journalctl --vacuum-time=7d
    if (( ! DRY )); then
      despues=$(journal_bytes)
      lib=$((antes - despues)); (( lib < 0 )) && lib=0
      sumar_liberado "Journal (logs > 7 días)" "$lib"
      (( lib > 0 )) && info "Journal: liberados $(format_bytes "$lib")"
    fi
  else
    info "Omitido."
    anotar "Journal: omitido"
  fi
}

# ── Paso 7: descargas parciales de Steam ───────────────────────────
paso_steam() {
  paso_cabecera 7 "DESCARGAS PARCIALES DE STEAM"
  local d="$HOME/.local/share/Steam/steamapps/downloading"
  if [[ ! -d $d ]]; then
    info "No existe la carpeta de descargas de Steam."
    anotar "Steam: nada"
    return 0
  fi
  if [[ -z $(ls -A "$d" 2>/dev/null) ]]; then
    info "Sin descargas parciales."
    anotar "Steam: nada"
    return 0
  fi
  if command -v pgrep >/dev/null 2>&1 && pgrep -x steam >/dev/null 2>&1; then
    aviso "Steam está abierto: ciérralo antes de borrar sus descargas. Paso omitido."
    anotar "Steam: omitido (Steam abierto)"
    return 0
  fi
  local sz
  sz=$(format_bytes "$(bytes_de "$d")")
  if preguntar "¿Borrar las descargas parciales de Steam ($sz)? Se reanudarán desde cero"; then
    if (( DRY )); then
      info "[dry-run] vaciar $d ($sz)"
      anotar "Steam: se vaciaría ($sz)"
      return 0
    fi
    if vaciar_dir "$d"; then
      local lib=${VACIADO_BYTES:-0}
      ok "Descargas parciales de Steam borradas ($(format_bytes "$lib"))"
      anotar "Steam: borradas ($(format_bytes "$lib"))"
      sumar_liberado "Descargas parciales de Steam" "$lib"
    else
      mal "Falló el borrado de $d"
      FALLOS=$((FALLOS + 1))
      anotar "✖ Steam"
    fi
  else
    info "Omitido."
    anotar "Steam: omitido"
  fi
}

# ── Paso 8: sistema base (rpm-ostree / ostree) ────────────────────
paso_ostree() {
  paso_cabecera 8 "SISTEMA BASE (rpm-ostree y ostree)"
  if ! command -v sudo >/dev/null 2>&1; then
    aviso "Sin sudo: se omite este paso."
    anotar "Sistema base: omitido (sin sudo)"
    return 0
  fi
  local hay=0
  if command -v rpm-ostree >/dev/null 2>&1; then
    hay=1
    local antes=0 despues lib
    if (( ! DRY )); then
      antes=$(bytes_rutas /var/cache/rpm-ostree /sysroot/ostree/repo/tmp)
    fi
    correr "rpm-ostree: limpiar temporales y caché de metadatos (cleanup -b -m)" \
      sudo rpm-ostree cleanup -b -m
    if (( ! DRY )); then
      despues=$(bytes_rutas /var/cache/rpm-ostree /sysroot/ostree/repo/tmp)
      lib=$((antes - despues)); (( lib < 0 )) && lib=0
      sumar_liberado "Sistema base: rpm-ostree (metadatos y tmp)" "$lib"
      (( lib > 0 )) && info "rpm-ostree: liberados $(format_bytes "$lib")"
    fi
  else
    aviso "rpm-ostree no está instalado; se omite."
  fi
  if command -v ostree >/dev/null 2>&1; then
    hay=1
    if preguntar "¿Podar los objetos ostree no alcanzables con más de 1 mes?"; then
      local antes=0 despues lib
      if (( ! DRY )); then
        antes=$(bytes_de /sysroot/ostree/repo)
      fi
      correr "ostree: podar objetos no referenciados (> 1 mes)" \
        sudo ostree prune --refs-only --keep-younger-than='1 month'
      if (( ! DRY )); then
        despues=$(bytes_de /sysroot/ostree/repo)
        lib=$((antes - despues)); (( lib < 0 )) && lib=0
        sumar_liberado "Sistema base: ostree (objetos antiguos)" "$lib"
        (( lib > 0 )) && info "ostree: liberados $(format_bytes "$lib")"
      fi
    else
      info "Poda de ostree omitida."
      anotar "Ostree prune: omitido"
    fi
  else
    aviso "ostree no está instalado; se omite."
  fi
  (( hay )) || anotar "Sistema base: omitido (sin herramientas)"
}

# ── Informe en disco ───────────────────────────────────────────────
escribir_informe() {
  local despues liberado estado modo a e concepto bytes
  despues=$(espacio_libre)
  liberado=$((despues - ESPACIO_ANTES))
  if (( FALLOS == 0 )); then
    estado="Completada sin errores."
  else
    estado="Con $FALLOS paso(s) con error. Revisa los logs."
  fi
  if (( DRY )); then
    modo="dry-run (simulación, no se ha borrado nada)"
  elif (( SI )); then
    modo="--yes (sin preguntas)"
  else
    modo="normal (con preguntas)"
  fi

  {
    printf 'INFORME DE LIMPIEZA — BAZZITE\n'
    printf '============================================================\n'
    printf 'Fecha:    %s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
    printf 'Equipo:   %s\n' "$(uname -n 2>/dev/null || echo desconocido)"
    printf 'Usuario:  %s\n' "${USER:-$(id -un 2>/dev/null || echo desconocido)}"
    printf 'Sistema:  %s\n' "$(os_release PRETTY_NAME)"
    printf 'Versión:  %s\n' "$(os_release VERSION_ID)"
    printf 'Kernel:   %s\n' "$(uname -r 2>/dev/null || echo desconocido)"
    printf 'Modo:     %s\n' "$modo"
    printf '\nESTADO\n'
    printf '  %s\n' "$estado"
    printf '\nESPACIO LIBRE\n'
    printf '  Antes:    %s\n' "$(format_bytes "$ESPACIO_ANTES")"
    printf '  Después:  %s\n' "$(format_bytes "$despues")"
    if (( liberado >= 0 )); then
      printf '  Liberado: %s\n' "$(format_bytes "$liberado")"
    else
      printf '  Ocupado de más: %s (otras escrituras durante la limpieza)\n' \
        "$(format_bytes "$((-liberado))")"
    fi
    printf '\nDATOS LIBERADOS POR CONCEPTO\n'
    if ((${#LIBERADO_DETALLE[@]})); then
      local e concepto bytes
      for e in "${LIBERADO_DETALLE[@]}"; do
        concepto=${e%|*}; bytes=${e##*|}
        printf '  · %-48s %s\n' "$concepto" "$(format_bytes "$bytes")"
      done
      printf '  %-48s %s\n' 'TOTAL' "$(format_bytes "$LIBERADO_TOTAL")"
    else
      printf '  (no se midió nada)\n'
    fi
    printf '\nDATOS LIBERADOS POR CONCEPTO\n'
    if ((${#LIBERADO_DETALLE[@]})); then
      for e in "${LIBERADO_DETALLE[@]}"; do
        concepto=${e%|*}; bytes=${e##*|}
        printf '  · %-48s %s\n' "$concepto" "$(format_bytes "$bytes")"
      done
      printf '  %-48s %s\n' 'TOTAL' "$(format_bytes "$LIBERADO_TOTAL")"
    else
      printf '  (no se midió nada)\n'
    fi
    printf '\nLO QUE SE HA HECHO (%d acciones)\n' "${#RESUMEN[@]}"
    if ((${#RESUMEN[@]})); then
      for a in "${RESUMEN[@]}"; do printf '  · %s\n' "$a"; done
    else
      printf '  (nada)\n'
    fi
    if [[ -n $LOGDIR ]]; then
      printf '\nLOGS DE CADA COMANDO\n  %s\n' "$LOGDIR"
    fi
    printf '\nGenerado por limpiar_bazzite.sh\n'
  } >"$INFORME" 2>/dev/null
}

# ── Resumen final ──────────────────────────────────────────────────
resumen() {
  seccion "RESUMEN"
  local despues liberado
  despues=$(espacio_libre)
  liberado=$((despues - ESPACIO_ANTES))

  if [[ -n ${RESUMEN[*]:-} ]]; then
    printf '  %s%sLo que se ha hecho:%s\n' "$B" "$CYA" "$R"
    local a
    for a in "${RESUMEN[@]}"; do detalle "• $a"; done
    echo
  fi

  if ((${#LIBERADO_DETALLE[@]})); then
    printf '  %s%sDatos liberados:%s\n' "$B" "$CYA" "$R"
    local e concepto bytes
    for e in "${LIBERADO_DETALLE[@]}"; do
      concepto=${e%|*}; bytes=${e##*|}
      printf '    %s•%s %-46s %s\n' "$CYA" "$R" "$concepto" "$(format_bytes "$bytes")"
    done
    printf '    %sTOTAL liberado: %s%s\n' "$B" "$(format_bytes "$LIBERADO_TOTAL")" "$R"
    echo
  fi

  printf '  Espacio libre: antes %s → ahora %s\n' \
    "$(format_bytes "$ESPACIO_ANTES")" "$(format_bytes "$despues")"
  if (( liberado >= 0 )); then
    printf '  %sLiberado: %s%s\n' "$GRN" "$(format_bytes "$liberado")" "$R"
  else
    printf '  %sOcupado de más: %s (otras escrituras durante la limpieza)%s\n' \
      "$YEL" "$(format_bytes "$((-liberado))")" "$R"
  fi

  if (( FALLOS == 0 )); then
    ok "Limpieza completada sin errores."
  else
    mal "Hubo $FALLOS paso(s) con error. Revisa los logs."
  fi
  (( DRY )) && aviso "Modo prueba (--dry-run): no se ha borrado nada."

  if (( DRY )); then
    info "Informe: en dry-run no se escribe archivo (se escribiría en $INFORME)"
  elif escribir_informe; then
    printf '  %sInforme:%s %s\n' "$CYA" "$R" "$INFORME"
  else
    aviso "No se pudo escribir el informe en $INFORME"
  fi

  [[ -n $LOGDIR ]] && printf '  %sLogs:%s %s\n' "$D" "$R" "$LOGDIR"
  echo
}

# ==================================================================
main() {
  if [[ ${EUID} -eq 0 ]]; then
    mal "No ejecutes este script como root: con sudo, «~» sería /root y no tu usuario."
    printf '  %sEjecútalo como tu usuario normal: solo pedirá sudo en los pasos que lo necesitan.%s\n' "$D" "$R"
    exit 1
  fi

  echo
  printf '%s%s🧹 LIMPIEZA SEGURA PARA BAZZITE%s\n' "$B" "$CYA" "$R"
  printf '  %sSe medirá el espacio antes y después. Nada se borra sin preguntar.%s\n' "$D" "$R"
  (( DRY )) && aviso "Modo prueba (--dry-run): no se borrará nada."
  (( SI )) && aviso "Modo --yes: se responderá «sí» a todo."

  if grep -q '^ID=bazzite' /etc/os-release 2>/dev/null; then
    ok "Sistema detectado: Bazzite"
  else
    aviso "Esto no parece Bazzite (ID≠bazzite)."
    if ! preguntar "¿Continuar de todos modos?"; then
      echo "  Cancelado."
      exit 1
    fi
  fi

  if (( ! DRY )); then
    LOGDIR=$(mktemp -d "${TMPDIR:-/tmp}/limpiar-bazzite.XXXXXX" 2>/dev/null) || LOGDIR=""
    [[ -n $LOGDIR ]] || aviso "Sin directorio de logs: no se guardarán las salidas."
  fi

  if [[ -z $INFORME ]]; then
    local dir="$HOME/Documentos"
    [[ -d $dir ]] || dir="$HOME"
    INFORME="$dir/informe-limpieza-bazzite-$(date '+%Y%m%d-%H%M%S').txt"
  fi

  trap 'echo; aviso "Interrumpido por el usuario."; exit 130' INT TERM

  ESPACIO_ANTES=$(espacio_libre)
  printf '  %sEspacio libre antes: %s%s\n' "$CYA" "$(format_bytes "$ESPACIO_ANTES")" "$R"

  paso_flatpak
  paso_flatpak_tmp
  paso_contenedores
  paso_cache
  paso_papelera
  paso_logs
  paso_steam
  paso_ostree

  resumen
  exit $(( FALLOS > 0 ))
}

main "$@"
