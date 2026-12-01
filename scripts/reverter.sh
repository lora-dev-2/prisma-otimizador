#!/usr/bin/env bash
# Desfaz o que o otimizador mudou nesta TV. Nunca reativa o que já vinha desligado de fábrica.
# Uso: bash scripts/reverter.sh              (tudo: apps, animações e fuso)
#      bash scripts/reverter.sh <pacote> ... (só esses apps)
source "$(dirname "$0")/comum.sh"
s=$(serie_atual); [ -n "$s" ] || pare "A TV não respondeu. Ela ainda está conectada?"
d="$(estado_raiz)/$s"; mud="$d/mudancas.txt"; antes="$d/antes.txt"; ESTADO_PASTA="$d"
if [ ! -s "$mud" ]; then aviso "Nada para desfazer nesta TV (o otimizador ainda não mudou nada nela)."; exit 0; fi
fabrica=$(sed -n 's/^desativado|//p' "$antes" 2>/dev/null)
agora=$(adb_tv pm list packages -d | sed 's/^package://')
if [ $# -gt 0 ]; then alvos=("$@"); else mapfile -t alvos < <(awk -F'|' '$2 == "desativou" || $2 == "desativando" { print $3 }' "$mud" | awk '!v[$0]++'); fi
n=0
for p in "${alvos[@]}"; do
  nome_valido "$p" || { aviso "\"$p\" não é um nome de app válido; ignorei."; continue; }
  if ! grep -qF "|desativou|$p|" "$mud" && ! grep -qF "|desativando|$p|" "$mud"; then aviso "$p não foi desativado pelo otimizador; deixei como está."; continue; fi
  if grep -qxF "$p" <<< "$fabrica"; then aviso "$p já vinha desligado antes do otimizador; deixei como está."; continue; fi
  grep -qxF "$p" <<< "$agora" || continue
  r=$(adb_tv pm enable "$p")
  grep -q "enabled" <<< "$r" || pare "Não consegui reativar $p ($r)."
  anotar "reativou|$p"
  ok "Reativado: $p"
  n=$((n + 1))
done
dado reativados "$n"
[ $# -gt 0 ] && exit 0
# Ajustes: volta cada um para o valor de antes da PRIMEIRA mudança anotada
while IFS='|' read -r ns k v0; do
  [ -z "$k" ] && continue
  atual=$(adb_tv settings get "$ns" "$k")
  if [ "$atual" != "$v0" ]; then
    adb_tv settings put "$ns" "$k" "$v0" || pare "Não consegui voltar $k."
    anotar "ajuste|$ns|$k|$atual|$v0"; ok "$k voltou para $v0"
  fi
done < <(awk -F'|' '$2 == "ajuste" && !v[$3 "|" $4]++ { print $3 "|" $4 "|" $5 }' "$mud")
f0=$(awk -F'|' '$2 == "fuso" { print $3; exit }' "$mud")
if [ -n "$f0" ]; then
  fa=$(adb_tv getprop persist.sys.timezone)
  if [ "$fa" != "$f0" ]; then
    adb_tv service call alarm 3 s16 "$f0" > /dev/null
    [ "$(adb_tv getprop persist.sys.timezone)" = "$f0" ] || pare "Não consegui voltar o fuso para $f0. Troque pelo menu: Configurações > Data e hora."
    anotar "fuso|$fa|$f0"; ok "Fuso voltou para $f0"
  fi
fi
