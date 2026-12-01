# Ajudas dos testes (carregado pelo testes/rodar.sh).
espera_igual() {
  [ "$1" == "$2" ] && return 0
  echo "    ${3:-valor}: esperado [$1], veio [$2]"; FALHOU=1
}
espera_contem() {
  grep -qF -- "$2" <<< "$1" && return 0
  echo "    ${3:-texto}: faltou [$2] em:"; sed 's/^/      | /' <<< "$1" | head -20; FALHOU=1
}
espera_nao_contem() {
  grep -qF -- "$2" <<< "$1" || return 0
  echo "    ${3:-texto}: não devia ter [$2]"; FALHOU=1
}
espera_codigo() {
  local n="$1"; shift
  ( "$@" ) > /dev/null 2>&1; local rc=$?
  [ "$rc" = "$n" ] && return 0
  echo "    código de saída de [$*]: esperado $n, veio $rc"; FALHOU=1
}
# Prepara um aparelho simulado e um estado vazio (listas de exemplo, a menos que LISTAS_REAIS=1)
aparelho() {
  local t; t=$(mktemp -d)
  cp -r "$RAIZ/testes/aparelhos/$1/." "$t/"
  export ADB_FALSO="$t" ADB="$RAIZ/testes/adb-falso" TV="falso:5555"
  export ESTADO_DIR; ESTADO_DIR=$(mktemp -d)
  if [ "${LISTAS_REAIS:-}" = 1 ]; then export LISTAS="$RAIZ/listas"; else export LISTAS="$RAIZ/testes/listas-exemplo"; fi
}
