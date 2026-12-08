#!/usr/bin/env bash
# Troca a entrada do monitor LG ULTRAWIDE via DDC/CI (macOS Apple Silicon).
# Uso: ./swap-output.sh [hdmi|hdmi1|hdmi2|dp|toggle]   (padrão: hdmi)
# Requer: brew install m1ddc
set -euo pipefail

TARGET="${1:-hdmi}"
MONITOR_NAME="${MONITOR_NAME:-ULTRAWIDE}"   # trecho do nome do monitor

command -v m1ddc >/dev/null || { echo "m1ddc não encontrado. Instale com: brew install m1ddc" >&2; exit 1; }

# Localiza o índice do monitor (ignora o outro LG FULL HD)
DISPLAY_IDX="$(m1ddc display list | grep -i "$MONITOR_NAME" | head -1 | sed -E 's/^\[([0-9]+)\].*/\1/')"
[[ -n "$DISPLAY_IDX" ]] || { echo "Monitor '$MONITOR_NAME' não encontrado:" >&2; m1ddc display list >&2; exit 1; }

# Valores padrão MCCS (VCP 0x60) e alternativos da LG (VCP 0xF4)
case "$TARGET" in
  hdmi|hdmi1) STD=17; LG=144 ;;
  hdmi2)      STD=18; LG=145 ;;
  dp)         STD=15; LG=192 ;;   # 0xC0: valor do DP neste LG (208 não funciona)
  toggle)
    CUR="$(m1ddc display "$DISPLAY_IDX" get input 2>/dev/null || echo 15)"
    if [[ "$CUR" == "15" ]]; then exec "$0" hdmi; else exec "$0" dp; fi ;;
  *) echo "Entrada inválida: $TARGET (use hdmi, hdmi1, hdmi2, dp ou toggle)" >&2; exit 1 ;;
esac

echo "Monitor #$DISPLAY_IDX -> $TARGET"
# Neste monitor é preciso enviar os dois comandos, nesta ordem:
# o padrão MCCS (VCP 0x60) e depois o específico da LG (VCP 0xF4).
# Use LG_ALT=0 para enviar só o padrão.
m1ddc display "$DISPLAY_IDX" set input "$STD"
if [[ "${LG_ALT:-1}" == "1" ]]; then
  m1ddc display "$DISPLAY_IDX" set input-alt "$LG"
fi
