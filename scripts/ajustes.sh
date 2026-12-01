#!/usr/bin/env bash
# Ajustes do sistema, sempre anotados para dar para desfazer.
# Uso: bash scripts/ajustes.sh animacoes <0|0.5|1>
#      bash scripts/ajustes.sh fuso <Zona/Cidade>     (ex.: America/Recife)
source "$(dirname "$0")/comum.sh"
uso() { echo "Uso: bash scripts/ajustes.sh animacoes <0|0.5|1>  |  bash scripts/ajustes.sh fuso <Zona/Cidade>"; exit 2; }
case "${1:-}" in
  animacoes)
    v="${2:-}"; case "$v" in 0|0.5|1) ;; 1.0) v=1 ;; *) uso ;; esac
    [ "$v" = 1 ] && v=1.0
    estado_garantir_antes
    for k in window_animation_scale transition_animation_scale animator_duration_scale; do
      antes=$(adb_tv settings get global "$k"); [ "$antes" = null ] && antes=1.0
      anotar "ajuste|global|$k|$antes|$v"   # anota antes: se a TV cair, o desfazer ainda sabe o valor antigo
      adb_tv settings put global "$k" "$v" || pare "A TV não aceitou mudar $k."
    done
    ok "Animações em $v (0 = sem animação, 0.5 = rápidas, 1 = normais)" ;;
  fuso)
    z="${2:-}"; [[ "$z" =~ ^[A-Za-z]+/[A-Za-z_]+$ ]] || uso
    sdk=$(adb_tv getprop ro.build.version.sdk)
    if [ "$sdk" != 28 ]; then
      aviso "Neste Android ($sdk) o fuso só dá para trocar pelo menu da TV: Configurações > Data e hora > Fuso horário > escolha um com a mesma hora sem horário de verão ($z)."
      exit 0
    fi
    estado_garantir_antes
    antes=$(adb_tv getprop persist.sys.timezone)
    anotar "fuso|$antes|$z"
    adb_tv service call alarm 3 s16 "$z" > /dev/null || pare "A TV não aceitou trocar o fuso."
    agora=$(adb_tv getprop persist.sys.timezone)
    [ "$agora" = "$z" ] || pare "O fuso não mudou (continua $agora). Troque pelo menu: Configurações > Data e hora."
    ok "Fuso trocado de $antes para $z" ;;
  *) uso ;;
esac
