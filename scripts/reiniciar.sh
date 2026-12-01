#!/usr/bin/env bash
# Reinicia a TV e espera ela voltar (até 3 minutos), conferindo que ligou de verdade.
source "$(dirname "$0")/comum.sh"
a=$(tv_endereco) || exit 1
espera="${ESPERA_S:-180}"
adb_tv reboot > /dev/null 2>&1
aviso "Reiniciando a TV. Isso leva de 1 a 3 minutos; não precisa mexer em nada."
pausa=$(( espera / 2 < 10 ? espera / 2 : 10 )); sleep "$pausa"   # dá tempo da TV desligar de fato
for ((i = pausa; i < espera; i += 3)); do
  "${ADB:-adb}" connect "$a" > /dev/null 2>&1
  if [ "$("${ADB:-adb}" -s "$a" get-state 2>/dev/null | tr -d '\r')" = device ] \
     && [ "$(adb_tv getprop sys.boot_completed 2>/dev/null)" = 1 ]; then
    ok "A TV ligou de novo e respondeu"
    exit 0
  fi
  sleep 3
done
pare "A TV não voltou a responder em $espera segundos. Faça assim: 1) espere dois minutos; 2) tire a TV da tomada, espere 10 segundos e ligue de novo; 3) confira se a depuração continua ligada; 4) rode bash scripts/conectar.sh <IP> e desfaça a última leva com bash scripts/reverter.sh <pacotes>."
