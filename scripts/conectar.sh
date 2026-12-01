#!/usr/bin/env bash
# Conecta na TV pelo Wi-Fi e guarda o endereço para os outros scripts.
# Uso: bash scripts/conectar.sh <IP da TV>[:porta]
source "$(dirname "$0")/comum.sh"
[ -n "${1:-}" ] || { echo "Uso: bash scripts/conectar.sh <IP da TV>"; exit 2; }
end="$1"; case "$end" in *:*) ;; *) end="$end:5555" ;; esac
"${ADB:-adb}" connect "$end" > /dev/null 2>&1
espera="${ESPERA_S:-60}"; estado=""
for ((i = 0; i < espera; i += 2)); do
  estado=$("${ADB:-adb}" -s "$end" get-state 2>/dev/null | tr -d '\r')
  [ "$estado" = device ] && break
  [ "$i" = 0 ] && aviso "Se aparecer na TV \"Permitir depuração USB?\", marque \"Sempre permitir\" e escolha OK."
  sleep 2
done
if [ "$estado" != device ]; then
  pare "Não consegui conectar em $end. Confira: a TV está ligada e na mesma rede do computador; a depuração (Opções do desenvolvedor) está ligada; e se apareceu o pedido de permissão na TV, aceite e rode de novo."
fi
mkdir -p "$(estado_raiz)"
echo "$end" > "$(estado_raiz)/atual"
TV="$end"
ok "Conectado na TV ($end)"
dado serie "$(serie_atual)"
