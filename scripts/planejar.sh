#!/usr/bin/env bash
# Mostra o que dá para desativar nesta TV, sem mudar nada.
# Saída: uma linha por app ativado "grupo|pacote|motivo-ou-rótulo" e no fim total_<grupo>=N.
#   recomendado : está numa lista como "desativar" (um "sim" para o grupo)
#   opcional    : está numa lista como "opcional" (perguntar um por um)
#   nao-testado : app de fábrica que nenhuma lista conhece (pesquisar e perguntar um por um)
#   protegido   : nunca mexer (só para informar)
source "$(dirname "$0")/comum.sh"
source "$(dirname "$0")/guarda.sh"
ativos=$(adb_tv pm list packages -s -e) || pare "A TV não respondeu. Ela ainda está conectada?"
guarda_carregar
declare -A total=([recomendado]=0 [opcional]=0 [nao-testado]=0 [protegido]=0)
linha() { echo "$1|$2|$3"; total[$1]=$(( ${total[$1]} + 1 )); }
rotulo() { adb_tv pm path "$1" | head -1 | sed 's/^package://' | xargs dirname 2>/dev/null | xargs basename 2>/dev/null; }
while read -r p; do
  p="${p#package:}"; [ -z "$p" ] && continue
  t=$(lista_tipo "$p")
  case "$t" in
    protegido) linha protegido "$p" "$(lista_linha "$p" | cut -d'|' -f2)" ;;
    desativar|opcional)
      m=$(guarda_motivo "$p" lista)
      if [ -n "$m" ]; then linha protegido "$p" "$m"
      elif [ "$t" = desativar ]; then linha recomendado "$p" "$(lista_linha "$p" | cut -d'|' -f2)"
      else linha opcional "$p" "$(lista_linha "$p" | cut -d'|' -f2)"; fi ;;
    *)
      case "$p" in com.android.*|com.google.android.*) continue ;; esac
      grep -qxF "$p" <<< "$GUARDA_LANCAVEIS" && continue   # app com ícone (Netflix, player...): a pessoa abre e decide sozinha
      [ -z "$(guarda_motivo "$p" nao-testado)" ] && linha nao-testado "$p" "$(rotulo "$p")" ;;
  esac
done <<< "$ativos"
for g in recomendado opcional nao-testado protegido; do dado "total_$g" "${total[$g]}"; done
