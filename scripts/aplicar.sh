#!/usr/bin/env bash
# Desativa os apps aprovados pela pessoa. Só DESATIVA (pm disable-user), nunca desinstala.
# Uso: bash scripts/aplicar.sh <pacote> ... [nao-testado:<pacote>] ...
#   pacote             : precisa estar numa lista como "desativar" ou "opcional"
#   nao-testado:pacote : app fora das listas, aprovado pela pessoa um por um (no máximo 5 por vez)
# Cada pacote passa pela guarda; o que ela recusar fica como está (AVISO).
source "$(dirname "$0")/comum.sh"
source "$(dirname "$0")/guarda.sh"
[ $# -gt 0 ] || { echo "Uso: bash scripts/aplicar.sh <pacote> ... [nao-testado:<pacote>] ..."; exit 2; }
n_nt=0; for i in "$@"; do case "$i" in nao-testado:*) n_nt=$((n_nt + 1)) ;; esac; done
if [ "$n_nt" -gt 5 ]; then
  pare "São $n_nt apps não testados de uma vez. Para não travar a TV, aplique no máximo 5, reinicie a TV, confira, e depois aplique os próximos."
fi
estado_garantir_antes
guarda_carregar
serie0=$(serie_atual)
feitos=0
for i in "$@"; do
  case "$i" in
    nao-testado:*) p="${i#nao-testado:}"; modo=nao-testado; tipo=nao-testado ;;
    *) p="$i"; modo=lista; tipo=$(lista_tipo "$p"); [ "$tipo" = desativar ] && tipo=lista ;;
  esac
  # a TV ainda está aqui? (se caiu depois do app anterior, parar: o resto fica para depois de reconectar)
  if [ "$(serie_atual)" != "$serie0" ]; then
    dado desativados "$feitos"
    pare "A TV parou de responder. Nada mais foi mudado. Quando ela voltar: bash scripts/conectar.sh <IP>, bash scripts/verificar.sh e, se algo estiver errado, bash scripts/reverter.sh com os apps desta leva."
  fi
  m=$(guarda_motivo "$p" "$modo")
  if [ -n "$m" ]; then aviso "$p ficou como está: $m"; continue; fi
  if adb_tv pm list packages -d | grep -qxF "package:$p"; then aviso "$p já estava desativado"; continue; fi
  # anota ANTES de desativar: se a TV cair logo depois, o "desfazer" ainda sabe que foi este app
  anotar "desativando|$p|$tipo"
  if ! saida=$(adb_tv pm disable-user --user 0 "$p") || ! grep -q "disabled" <<< "$saida"; then
    dado desativados "$feitos"
    pare "Não consegui desativar $p ($saida). Parei aqui; o que já foi feito está anotado e dá para desfazer."
  fi
  anotar "desativou|$p|$tipo"
  ok "Desativado: $p"
  feitos=$((feitos + 1))
done
dado desativados "$feitos"
