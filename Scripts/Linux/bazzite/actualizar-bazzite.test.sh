#!/usr/bin/env bash
# Banco de pruebas para actualizar-bazzite.sh
# No modifica el sistema: usa dobles de prueba (fakes) en PATH.
# shellcheck disable=SC2016,SC2034,SC2329,SC2181
#   SC2016: las condiciones van en comillas simples porque check() las evalúa.
#   SC2034/SC2329/SC2181: ESC, ok(), ko() y las condiciones se usan vía eval.
set -u

S="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/actualizar-bazzite.sh"
T=$(mktemp -d "${TMPDIR:-/tmp}/bzt.XXXXXX")
PASS=0; FAIL=0
ESC=$(printf '\033')
SECCIONES=()                 # secciones en orden
declare -A SP SF             # pasan / fallan por sección
declare -a FALLOS_LISTA      # fallos, para el resumen final
SEC="inicio"

titulo() { SEC="$1"; SECCIONES+=("$1"); printf '\n== %s ==\n' "$1"; }
_ok()  { PASS=$((PASS+1)); SP[$SEC]=$(( ${SP[$SEC]:-0} + 1 )); }
_ko()  { FAIL=$((FAIL+1)); SF[$SEC]=$(( ${SF[$SEC]:-0} + 1 )); FALLOS_LISTA+=("$SEC :: $1"); }

ok()   { _ok; printf '  \033[32m✔\033[0m %s\n' "$1"; }
ko()   { _ko "$1"; printf '  \033[31m✘\033[0m %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }
check(){ if eval "$2"; then ok "$1"; else ko "$1" "condición: $2"; fi; }

# Extrae el script sin la última línea (main "$@") para sourcearlo
sed '$d' "$S" > "$T/lib.sh"
# shellcheck disable=SC1091
source "$T/lib.sh"
# lib.sh define su propio ok(): restauro ok/ko del banco con contadores por sección
ok()   { _ok; printf '  \033[32m✔\033[0m %s\n' "$1"; }
ko()   { _ko "$1"; printf '  \033[31m✘\033[0m %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }
LOGDIR="$T/logs"; mkdir -p "$LOGDIR"

titulo "1. Estructura y sintaxis"
bash -n "$S" && ok "bash -n (sintaxis)"
check "shebang bash" 'head -1 "$S" | grep -q "^#!/usr/bin/env bash"'
check "tiene set -u" 'grep -q "^set -u" "$S"'
check "guarda contra ejecución con sh" 'grep -q "BASH_VERSION" "$S"'

titulo "2. Ayuda"
out=$(bash "$S" --help)
check "help sale con 0" 'bash "$S" --help >/dev/null'
check "help menciona el uso" 'grep -q "Uso:" <<<"$out"'
check "help NO incluye el borde decorativo" '! grep -q "═══" <<<"$out"'
check "help tiene 7 líneas de contenido" '[ "$(grep -c . <<<"$out")" -eq 7 ]'
check "help: nombra los tres pasos" \
  'grep -q "rpm-ostree" <<<"$out" && grep -q "flatpak" <<<"$out" && grep -q "firmware" <<<"$out"'
check "help: aclara que no es idéntico a ujust update" 'grep -q "no es idéntico a «ujust update»" <<<"$out"'

titulo "3. Utilidades de pantalla"
out=$(mostrar_banner)
check "banner: todas las líneas mismo ancho" \
  '[ "$(printf "%s\n" "$out" | awk "length>0{print length}" | sort -u | wc -l)" -eq 1 ]' \
  "anchos: $(printf '%s\n' "$out" | awk '{print length}' | sort -u | tr '\n' ' ')"
check "banner: ancho exacto 58" \
  '[ "$(printf "%s\n" "$out" | awk "length>0{print length}" | sort -u)" -eq 58 ]'
out=$(seccion "PRUEBA")
check "seccion: las 2 barras miden igual" \
  '[ "$(printf "%s\n" "$out" | awk "length>0{print length}" | sort -u | wc -l)" -eq 2 ]'
pos=$( { campo "Sistema:" x; campo "Núcleo:" x; campo "Versión base:" x; } \
       | sed 's/x.*//' | awk '{print length}' | sort -u | wc -l )
check "campo: valores alineados (chars, no bytes)" '[ "$pos" -eq 1 ]'
out=$(barra ═ 10)
check "barra: repite el carácter n veces" '[ "$(printf "%s" "$out" | grep -o "═" | wc -l)" -eq 10 ]'

titulo "4. preguntar"
echo s  | preguntar "x" >/dev/null && ok 'preguntar "s" → sí'
echo S  | preguntar "x" >/dev/null && ok 'preguntar "S" → sí'
echo si | preguntar "x" >/dev/null && ok 'preguntar "si" → sí'
echo n  | preguntar "x" >/dev/null; [ $? -ne 0 ] && ok 'preguntar "n" → no'
echo "" | preguntar "x" >/dev/null; [ $? -ne 0 ] && ok 'preguntar vacío → no'
preguntar "x" </dev/null >/dev/null; [ $? -ne 0 ] && ok 'preguntar con EOF → no'

titulo "5. correr / spinning (sin tty)"
FALLOS=0
out=$(correr "comando ok" true); rc=$?
check "correr: éxito → código 0" '[ "$rc" -eq 0 ]'
check "correr: éxito → imprime ✔" 'grep -q "✔" <<<"$out"'
correr "comando falla" bash -c 'echo boom; exit 3' >"$T/o1" 2>&1; rc=$?
out=$(cat "$T/o1")
check "correr: fallo → propaga código 3" '[ "$rc" -eq 3 ]'
check "correr: fallo → imprime ✖" 'grep -q "✖" <<<"$out"'
check "correr: fallo → muestra el log" 'grep -q "boom" <<<"$out"'
check "correr: incrementa FALLOS" '[ "$FALLOS" -eq 1 ]'
check "correr: crea fichero de log" 'ls "$LOGDIR"/*.log >/dev/null 2>&1'
t0=$(date +%s%N); correr "comando lento" sleep 1 >/dev/null; t1=$(date +%s%N)
check "correr: espera al comando (≥1s)" '[ $(( (t1-t0)/1000000 )) -ge 1000 ]'
correr "comando inexistente" /no/existe >/dev/null 2>&1; rc=$?
check "correr: comando inexistente → código 127" '[ "$rc" -eq 127 ]'
check "correr: PID_ACTUAL se limpia al acabar" '[ -z "$PID_ACTUAL" ]'

titulo "6. salir"
( LOGDIR=""; salir 7 ) >/dev/null 2>&1; check "salir: conserva el código" '[ $? -eq 7 ]'
out=$( ( LOGDIR="/tmp/x"; salir 0 ) 2>&1 )
check "salir: imprime ruta de logs" 'grep -q "/tmp/x" <<<"$out"'

titulo "7. Lecturas reales (sin privilegios)"
VER_ANTES=$(leer_version_actual)
check "leer_version_actual: obtiene versión" '[ -n "$VER_ANTES" ]' "obtenido: '$VER_ANTES'"
check "leer_version_actual: no captura BaseVersion" '[[ $VER_ANTES != BaseVersion* ]]'
real=$(rpm-ostree status --booted 2>/dev/null | grep -m1 -E '^[[:space:]]+Version:' \
       | sed 's/^[[:space:]]*Version:[[:space:]]*//')
REAL_OS=$(grep -m1 '^PRETTY_NAME=' /etc/os-release | cut -d= -f2- | tr -d '"')
REAL_VER="$real"
REAL_FL=$(flatpak list --system --columns=application 2>/dev/null | wc -l | tr -d ' ')
out=$(mostrar_estado 2>&1)          # aquí corre en subshell: no propaga variables
check "mostrar_estado: pinta la versión arrancada real" \
  '[ -n "$real" ] && grep -qF "$real" <<<"$out"'
check "mostrar_estado: la etiqueta 'Versión base' está" 'grep -q "Versión base:" <<<"$out"'
VER_ANTES=""
mostrar_estado >/dev/null 2>&1      # fuera de $(): ahora sí debe asignar VER_ANTES
check "mostrar_estado: asigna VER_ANTES de verdad" '[ "$VER_ANTES" = "$real" ]'
out=$(comprobar_entorno 2>&1)
check "comprobar_entorno: detecta Bazzite (rama buena, no el aviso)" \
  'grep -q "Sistema detectado: Bazzite" <<<"$out"'

titulo "8. Dobles: rpm-ostree (actualizar_base)"
FAKE="$T/fake"; mkdir -p "$FAKE"
# sudo falso: en este escritorio SUDO_ASKPASS (ksshaskpass) autentica solo, así
# que un sudo real ejecutaría el script como root. El banco no debe elevarse.
cat > "$FAKE/sudo" <<'EOF'
#!/usr/bin/env bash
echo "sudo: doble de prueba, no se eleva de verdad" >&2
exit 1
EOF
chmod +x "$FAKE/sudo"
cat > "$FAKE/rpm-ostree" <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  status)
    if [[ ${2:-} == --booted ]]; then echo "  Version: 1.0 (old)"
    else echo "  Version: ${FAKE_NUEVA:-1.0 (old)}"; fi ;;
  upgrade)
    if [[ ${FAKE_UPGRADE_RC:-0} -eq 0 ]]; then echo "No updates available."
    else echo "error: fallo simulado" >&2; exit "${FAKE_UPGRADE_RC}"; fi ;;
esac
EOF
chmod +x "$FAKE/rpm-ostree"
export PATH="$FAKE:$PATH"

VER_ANTES="1.0 (old)"; REINICIO=0; FALLOS=0; LOGDIR="$T/logs2"; mkdir -p "$LOGDIR"
RESUMEN_ACCIONES=()
FAKE_NUEVA="1.0 (old)" actualizar_base >/dev/null
check "base: sin cambios → REINICIO=0" '[ "$REINICIO" -eq 0 ]'
check "base: sin cambios → anota 'ya estaba al día'" \
  'grep -q "ya estaba al día" <<<"${RESUMEN_ACCIONES[*]:-}"'
VER_ANTES="1.0 (old)"; REINICIO=0; RESUMEN_ACCIONES=()
FAKE_NUEVA="2.0 (new)" actualizar_base >/dev/null
check "base: versión nueva → REINICIO=1" '[ "$REINICIO" -eq 1 ]'
check "base: versión nueva → anota el salto" \
  'grep -q "1.0 (old) → 2.0 (new) (pendiente de reiniciar)" <<<"${RESUMEN_ACCIONES[*]:-}"'
VER_ANTES="1.0 (old)"; REINICIO=0; FALLOS=0; RESUMEN_ACCIONES=()
FAKE_UPGRADE_RC=1 actualizar_base >/dev/null
check "base: fallo de upgrade → FALLOS=1" '[ "$FALLOS" -eq 1 ]'
check "base: fallo de upgrade → REINICIO=0" '[ "$REINICIO" -eq 0 ]'
check "base: fallo de upgrade → lo anota" \
  'grep -q "falló rpm-ostree upgrade" <<<"${RESUMEN_ACCIONES[*]:-}"'

titulo "9. Dobles: flatpak (actualizar_flatpak)"
cat > "$FAKE/flatpak" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FAKE_FLATPAK_ARGS:-/dev/null}"
case "${1:-}" in
  list) printf 'a\nb\nc\n' ;;
  update) echo "Updates complete." ;;
esac
EOF
chmod +x "$FAKE/flatpak"
FALLOS=0; LOGDIR="$T/logs3"; mkdir -p "$LOGDIR"; : > "$T/args"; RESUMEN_ACCIONES=()
FAKE_FLATPAK_ARGS="$T/args" actualizar_flatpak > "$T/fp.out" 2>&1
out=$(cat "$T/fp.out")
check "flatpak: cuenta 3 apps" 'grep -q "3 aplicaciones" <<<"$out"'
check "flatpak: argumentos exactos" \
  'grep -qx -- "update --system -y --noninteractive" "$T/args"'
check "flatpak: éxito → FALLOS=0" '[ "$FALLOS" -eq 0 ]'
check "flatpak: anota las apps actualizadas en el resumen" \
  'grep -q "Flatpak: 3 aplicaciones de sistema actualizadas" <<<"${RESUMEN_ACCIONES[*]:-}"'
cat > "$FAKE/flatpak" <<'EOF'
#!/usr/bin/env bash
[[ ${1:-} == list ]] && exit 0
EOF
chmod +x "$FAKE/flatpak"
RESUMEN_ACCIONES=()
actualizar_flatpak > "$T/fp0.out" 2>&1; out=$(cat "$T/fp0.out")
check "flatpak: 0 apps → omite" 'grep -q "se omite" <<<"$out"'
check "flatpak: 0 apps → anota el omitido" \
  'grep -q "sin aplicaciones de sistema; omitido" <<<"${RESUMEN_ACCIONES[*]:-}"'

titulo "10. Dobles: fwupdmgr (firmware_opcional)"
cat > "$FAKE/fwupdmgr" <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  refresh) echo "ok" ;;
  get-updates)
    if [[ ${FAKE_FWU_BIG:-0} == 1 ]]; then
      echo "No updates for this system."; head -c 70000 /dev/zero | tr '\0' 'x'; echo
    elif [[ ${FAKE_FWU_RC:-0} != 0 ]]; then
      echo "failed to download metadata" >&2; exit "${FAKE_FWU_RC}"
    else
      case "${FAKE_FWU_MODE:-none}" in
        es)  echo "No hay actualizaciones disponibles." ;;
        upd) echo "Update available: BIOS 1.2" ;;
        *)   echo "No updates for this system." ;;
      esac
    fi ;;
  update) echo "Applying firmware" ;;
esac
EOF
chmod +x "$FAKE/fwupdmgr"
FALLOS=0; LOGDIR="$T/logs4"; mkdir -p "$LOGDIR"; RESUMEN_ACCIONES=()
firmware_opcional <<<"s" > "$T/fw.out" 2>&1; out=$(cat "$T/fw.out")
check "fwupd: sin updates → 'Firmware al día'" 'grep -q "Firmware al día" <<<"$out"'
check "fwupd: anota 'ya al día' en el resumen" \
  'grep -q "Firmware: ya al día" <<<"${RESUMEN_ACCIONES[*]:-}"'
check "fwupd: guarda la salida de get-updates en un log" \
  '[ -s "$LOGDIR/firmware-get-updates.log" ]'
check "fwupd: el log contiene la salida real" \
  'grep -q "No updates" "$LOGDIR/firmware-get-updates.log"'
FAKE_FWU_MODE=es firmware_opcional <<<"s" > "$T/fw.out" 2>&1; out=$(cat "$T/fw.out")
check "fwupd: texto en español → 'Firmware al día'" 'grep -q "Firmware al día" <<<"$out"'
FAKE_FWU_BIG=1 firmware_opcional <<<"s" > "$T/fw.out" 2>&1; out=$(cat "$T/fw.out")
check "fwupd: salida >64 KB → sigue detectando 'Firmware al día' (SC2337)" \
  'grep -q "Firmware al día" <<<"$out"'
FAKE_FWU_RC=1 firmware_opcional <<<"s" > "$T/fw.out" 2>&1; out=$(cat "$T/fw.out")
check "fwupd: error de get-updates → avisa y no suma fallo" \
  'grep -q "No se pudo consultar" <<<"$out" && [ "$FALLOS" -eq 0 ]'
RESUMEN_ACCIONES=(); printf 's\nn\n' > "$T/fw.in"
FAKE_FWU_MODE=upd firmware_opcional < "$T/fw.in" > "$T/fw.out" 2>&1; out=$(cat "$T/fw.out")
check "fwupd: con updates pregunta antes de aplicar" 'grep -q "¿Aplicar" <<<"$out"'
check "fwupd: responder 'n' → no aplica" 'grep -q "Firmware no modificado" <<<"$out"'
check "fwupd: anota que había updates pero no se aplicaron" \
  'grep -q "había actualizaciones pero no se aplicaron" <<<"${RESUMEN_ACCIONES[*]:-}"'
RESUMEN_ACCIONES=(); printf 's\ns\n' > "$T/fw.in"
FAKE_FWU_MODE=upd firmware_opcional < "$T/fw.in" > "$T/fw.out" 2>&1; out=$(cat "$T/fw.out")
check "fwupd: responder 's' → aplica" 'grep -q "Instalando firmware" <<<"$out"'
check "fwupd: anota 'actualizaciones aplicadas'" \
  'grep -q "Firmware: actualizaciones aplicadas" <<<"${RESUMEN_ACCIONES[*]:-}"'
RESUMEN_ACCIONES=()
firmware_opcional <<<"n" > "$T/fw.out" 2>&1; out=$(cat "$T/fw.out")
check "fwupd: 'n' inicial → omite el paso" 'grep -q "Paso omitido" <<<"$out"'
check "fwupd: anota el omitido por el usuario" \
  'grep -q "omitido por el usuario" <<<"${RESUMEN_ACCIONES[*]:-}"'

titulo "11. Integración (sin tty, sin root)"
out=$(timeout 60 setsid --wait bash "$S" </dev/null 2>&1); rc=$?
check "integración: sudo falso falla → rc=1 (no se eleva de verdad)" '[ "$rc" -eq 1 ]'
check "integración: se usó el sudo falso, no el real" 'grep -q "doble de prueba" <<<"$out"'
check "integración: banner UNA sola vez" '[ "$(grep -c "ACTUALIZADOR DE BAZZITE" <<<"$out")" -eq 1 ]'
check "integración: estado UNA sola vez" '[ "$(grep -c "Estado actual" <<<"$out")" -eq 1 ]'
check "integración: pide permisos" 'grep -q "Se necesita permiso" <<<"$out"'

out=$(timeout 60 setsid --wait bash "$S" --elevado </dev/null 2>&1); rc=$?
check "--elevado sin root: aborta sin bucle" '[ "$rc" -eq 1 ]'
check "--elevado sin root: mensaje claro" 'grep -q "Se perdió el permiso" <<<"$out"'

out=$(NO_COLOR=1 bash -c 'source "$1"; ok hola' _ "$T/lib.sh" 2>&1)
check "NO_COLOR: sin secuencias ANSI" '[[ $out != *"$ESC"* ]]'

titulo "12. Spinner en PTY real"
cat > "$T/pty.sh" <<EOF
#!/usr/bin/env bash
source "$T/lib.sh"
LOGDIR="$T/logs5"; mkdir -p "\$LOGDIR"
correr "spinner en pty" sleep 1
EOF
cat > "$T/ptyrun.py" <<'EOF'
import pty, sys
pty.spawn(["bash", sys.argv[1]])
EOF
out=$(timeout 60 python3 "$T/ptyrun.py" "$T/pty.sh" 2>&1 | tr -d '\r')
check "pty: usa frames braille" 'grep -q "[⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏]" <<<"$out"'
check "pty: termina con ✔" 'grep -q "✔" <<<"$out"'
check "pty: usa colores" '[[ $out == *"$ESC[3"* ]]'

titulo "13. resumen / limpiar (sin reiniciar nunca)"
LOGD="$T/logs6"; mkdir -p "$LOGD"
out=$( ( FALLOS=0; REINICIO=0; LOGDIR="$LOGD"; resumen ) 2>&1 )
check "resumen: sin fallos → éxito" 'grep -q "completada sin errores" <<<"$out"'
check "resumen: sin versión nueva → no pide reinicio" 'grep -q "No se requiere reinicio" <<<"$out"'
out=$( printf 'n\n' | ( FALLOS=2; REINICIO=1; LOGDIR="$LOGD"; resumen ) 2>&1 )
check "resumen: con fallos → los cuenta" 'grep -q "Hubo 2 error" <<<"$out"'
check "resumen: REINICIO=1 → avisa del reinicio" 'grep -q "falta reiniciar" <<<"$out"'
check "resumen: respuesta 'n' → no reinicia, sugiere comando" \
  'grep -q "Puedes reiniciar más tarde" <<<"$out"'
out=$( ( sleep 30 & PID_ACTUAL=$!; limpiar; \
         if kill -0 "$PID_ACTUAL" 2>/dev/null; then echo VIVO; else echo MUERTO; fi ) 2>&1 )
check "limpiar: mata al hijo en curso" 'grep -q "^MUERTO$" <<<"$out"'
RESUMEN_ACCIONES=(); anotar "Prueba: algo hecho"
check "anotar: añade la acción al resumen" '[ "${#RESUMEN_ACCIONES[@]}" -eq 1 ]'
out=$( ( FALLOS=0; REINICIO=0; LOGDIR="$LOGD"; resumen ) 2>&1 )
check "resumen: lista lo que se ha hecho" \
  'grep -q "Lo que se ha hecho" <<<"$out" && grep -q "Prueba: algo hecho" <<<"$out"'

# ── Resumen de lo encontrado ─────────────────────────────────────
echo
printf '\033[1m== RESUMEN DEL BANCO ==\033[0m\n'
printf '  Sistema probado:  %s\n' "${REAL_OS:-desconocido}"
printf '  Versión base:     %s\n' "${REAL_VER:-desconocida}"
printf '  Flatpaks sistema: %s\n' "${REAL_FL:-?}"
echo
printf '  %-40s %s\n' "SECCIÓN" "pasan / fallan"
for s in "${SECCIONES[@]}"; do
  printf '  %-40s \033[32m%2d\033[0m' "$s" "${SP[$s]:-0}"
  if (( ${SF[$s]:-0} > 0 )); then
    printf ' / \033[31m%2d\033[0m\n' "${SF[$s]:-0}"
  else
    printf ' / \033[2m 0\033[0m\n'
  fi
done
echo
if (( FAIL > 0 )); then
  printf '  \033[31mFallos (%d):\033[0m\n' "$FAIL"
  for f in "${FALLOS_LISTA[@]}"; do printf '    - %s\n' "$f"; done
else
  printf '  \033[32mSin fallos: lo probado se comporta como se espera.\033[0m\n'
fi
echo "  Nota: el banco solo lee el sistema y usa dobles en PATH; no lo modifica."
echo
printf 'Resultado: \033[32m%d pasan\033[0m, \033[31m%d fallan\033[0m\n' "$PASS" "$FAIL"
rm -rf "$T"
[ "$FAIL" -eq 0 ]
