#!/usr/bin/env bash
# Descobre o aparelho: marca, modelo, Android, memória, tela inicial, teclado, fuso e animações. Não muda nada.
source "$(dirname "$0")/comum.sh"
props=$(adb_tv getprop) || pare "A TV não respondeu. Ela ainda está ligada e conectada?"
prop() { grep -m1 "^\[$1\]:" <<< "$props" | sed 's/^[^:]*: \[\(.*\)\]$/\1/'; }
marca=$(prop ro.product.manufacturer)
dado marca "$marca"
dado modelo "$(prop ro.product.model)"
dado android "$(prop ro.build.version.release)"
dado sdk "$(prop ro.build.version.sdk)"
dado serie "$(prop ro.serialno)"
mem=$(adb_tv cat /proc/meminfo)
dado ram_mb "$(awk '/^MemTotal:/ { print int($2 / 1024) }' <<< "$mem")"
dado livre_mb "$(awk '/^MemAvailable:/ { print int($2 / 1024) }' <<< "$mem")"
dado tela_inicial "$(adb_tv cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | grep '/' | tail -1 | tr -d ' ')"
dado teclado "$(adb_tv settings get secure default_input_method | cut -d/ -f1)"
fuso=$(prop persist.sys.timezone)
dado fuso "$fuso"
tv_s=$(adb_tv date +%s); pc_s=$(date +%s)
dif=$(( ${tv_s:-$pc_s} - pc_s ))
dado diferenca_hora_s "$dif"
sug=$(fuso_equivalente "$fuso")
adif=${dif#-}
if [ -n "$sug" ] && [ "$adif" -ge 3300 ] && [ "$adif" -le 3900 ]; then
  dado fuso_sugerido "$sug"
  aviso "A hora da TV está uma hora errada (horário de verão antigo do Android). Dá para corrigir trocando o fuso para $sug, que tem a mesma hora sem horário de verão."
fi
a=""; for k in window_animation_scale transition_animation_scale animator_duration_scale; do
  v=$(adb_tv settings get global "$k"); [ "$v" = null ] && v=1.0; a="$a${a:+,}$v"; done
dado animacoes "$a"
dado entradas_tv "$(adb_tv dumpsys tv_input | grep -oE 'TvInputInfo\{id=[^,]+' | sort -u | wc -l | tr -d ' ')"
case "$marca" in
  Amazon|amazon) aviso "É um Fire TV (Amazon). A Amazon trava quase tudo; o otimizador não mexe em apps da Amazon." ;;
esac
