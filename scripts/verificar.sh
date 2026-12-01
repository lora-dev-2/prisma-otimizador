#!/usr/bin/env bash
# Confere a TV depois das mudanças: memória livre (antes e agora), tela inicial, nada protegido desligado, entradas de TV.
# Código 1 se alguma conferência falhar (PARE).
source "$(dirname "$0")/comum.sh"
source "$(dirname "$0")/guarda.sh"
s=$(serie_atual); [ -n "$s" ] || pare "A TV não respondeu. Ela ainda está conectada?"
antes="$(estado_raiz)/$s/antes.txt"
falhas=0
falha() { echo "PARE   $*"; falhas=$((falhas + 1)); }
livre=$(adb_tv cat /proc/meminfo | awk '/^MemAvailable:/ { print int($2 / 1024) }')
dado livre_agora_mb "$livre"
# Memória: só compara quando é justo. Reiniciar já limpa a memória, então um reinício entre a medida de
# antes e a de agora inflaria o "ganho" (no Mi Stick: +69 MB só por reiniciar).
JANELA_MIN=90; JANELA_MAX=900   # "pouco depois de ligar": entre 1,5 e 15 minutos
if [ -s "$antes" ]; then
  la=$(sed -n 's/^livre_mb|//p' "$antes"); ba=$(sed -n 's/^boot_id|//p' "$antes"); ua=$(sed -n 's/^uptime_s|//p' "$antes")
  up=$(adb_tv cat /proc/uptime | cut -d. -f1); boot=$(adb_tv cat /proc/sys/kernel/random/boot_id)
  dado livre_antes_mb "$la"
  if [ -n "$up" ] && [ "$up" -lt "$JANELA_MIN" ]; then
    aviso "Espere um minuto: a TV acabou de ligar e ainda está carregando. Depois rode o verificar de novo para medir a memória."
  elif [ -n "$ba" ] && [ "$boot" = "$ba" ]; then
    dado ganho_mb "$((livre - la))"
  elif [ -n "$ua" ] && [ "$ua" -ge "$JANELA_MIN" ] && [ "$ua" -le "$JANELA_MAX" ] && [ -n "$up" ] && [ "$up" -le "$JANELA_MAX" ]; then
    dado ganho_mb "$((livre - la))"
  else
    aviso "A TV foi reiniciada depois da medida de antes, e reiniciar já limpa a memória: comparar agora não seria justo. Para uma comparação justa, as duas medidas precisam ser feitas poucos minutos depois de ligar a TV (veja o CLAUDE.md, passos 4 e 9)."
  fi
else
  aviso "Ainda não há foto de antes nesta TV (o otimizador não mudou nada nela), então não dá para comparar a memória."
fi
fabrica=$(sed -n 's/^desativado|//p' "$antes" 2>/dev/null)
desat=$(adb_tv pm list packages -d | sed 's/^package://')
# Tela inicial
home=$(adb_tv cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | grep '/' | tail -1 | tr -d ' ')
hp="${home%%/*}"
if [ -z "$hp" ] || [[ "$home" == *FallbackHome ]] || grep -qxF "$hp" <<< "$desat"; then
  falha "A tela inicial não está funcionando ($home). Desfaça a última mudança: bash scripts/reverter.sh"
else
  ok "Tela inicial funcionando ($home)"
fi
# Nada protegido desligado (o que já vinha desligado de fábrica não conta)
guarda_carregar
ruins=""
while read -r p; do
  [ -z "$p" ] && continue
  grep -qxF "$p" <<< "$fabrica" && continue
  m=$(guarda_motivo "$p" nucleo)
  [ -n "$m" ] && [[ "$m" != "não deu para conferir"* ]] && ruins="$ruins $p ($m);"
done <<< "$desat"
if [ -n "$ruins" ]; then falha "Há app protegido desligado:$ruins reative com: bash scripts/reverter.sh <pacote>"; else ok "Nenhum app protegido desligado"; fi
# Entradas de TV (HDMI)
ea=$(sed -n 's/^entradas_tv|//p' "$antes" 2>/dev/null)
en=$(adb_tv dumpsys tv_input | grep -oE 'TvInputInfo\{id=[^,]+' | sort -u | wc -l | tr -d ' ')
dado entradas_tv "$en"
if [ -n "$ea" ] && [ "$en" -lt "$ea" ]; then
  falha "Sumiram entradas de TV (eram $ea, agora $en). Desfaça a última mudança: bash scripts/reverter.sh"
else
  ok "Entradas de TV: $en"
fi
[ "$falhas" -eq 0 ] || exit 1
