#!/usr/bin/env bash
# Roda os testes: bash testes/rodar.sh [t_nome]
cd "$(dirname "$0")/.." || exit 2
RAIZ=$(pwd); export RAIZ
if [ -n "${1:-}" ]; then arquivos=("testes/$1.sh"); else arquivos=(testes/t_*.sh); fi
total=0; passou=0
for f in "${arquivos[@]}"; do
  [ -f "$f" ] || { echo "não achei $f"; exit 2; }
  nomes=$(grep -oE '^teste_[a-zA-Z0-9_]+' "$f" | sort -u)
  for n in $nomes; do
    total=$((total + 1))
    if ( FALHOU=0; source testes/ajuda.sh; source scripts/comum.sh; source "$f"; $n; exit $FALHOU ) < /dev/null > "/tmp/teste.$$" 2>&1; then
      passou=$((passou + 1))
    else
      echo "FALHOU $(basename "$f" .sh)::$n"; cat "/tmp/teste.$$"
    fi
  done
done
rm -f "/tmp/teste.$$"
echo "$passou de $total testes passaram"
[ "$passou" = "$total" ]
