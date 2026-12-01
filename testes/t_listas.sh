# Testes das listas reais (listas/*.txt)
_linhas() { cat "$RAIZ"/listas/*.txt | tr -d '\r' | grep -vE '^[[:space:]]*(#|$)'; }
teste_formato() {
  local ruins
  ruins=$(_linhas | awk -F'|' '{ for (i=1;i<=NF;i++) gsub(/^[ \t]+|[ \t]+$/,"",$i)
    if (NF != 4 || ($2 != "desativar" && $2 != "opcional" && $2 != "protegido") || $1 !~ /^[a-zA-Z][a-zA-Z0-9_.]*$/ || $3 == "" || $4 == "") print }')
  espera_igual "" "$ruins" "linhas fora do formato"
}
teste_sem_conflito() {
  local c
  c=$(_linhas | awk -F'|' '{ gsub(/[ \t]/,"",$1); gsub(/[ \t]/,"",$2); if ($2=="protegido") p[$1]=1; else o[$1]=1 } END { for (k in o) if (k in p) print k }')
  espera_igual "" "$c" "protegido e desativar ao mesmo tempo"
}
teste_sem_repetido() {
  local f r
  for f in "$RAIZ"/listas/*.txt; do
    r=$(tr -d '\r' < "$f" | grep -vE '^[[:space:]]*(#|$)' | cut -d'|' -f1 | tr -d ' \t' | sort | uniq -d)
    espera_igual "" "$r" "repetido em $(basename "$f")"
  done
}
teste_casos_conhecidos() {
  LISTAS="$RAIZ/listas"
  espera_igual protegido "$(lista_tipo com.xiaomi.android.tvsetup.partnercustomizer)" "reset Xiaomi"
  espera_igual desativar "$(lista_tipo com.miui.tv.analytics)" "estatísticas Xiaomi"
  espera_igual opcional  "$(lista_tipo com.google.android.katniss)" "assistente"
  espera_igual opcional  "$(lista_tipo com.google.android.youtube.tvmusic)" "YouTube Music"
  espera_igual desativar "$(lista_tipo tv.anoki.acr.anokiacroptin)" "ACR Multilaser"
  espera_igual protegido "$(lista_tipo com.tcl.channelplus)" "TV ao vivo TCL"
  espera_igual protegido "$(lista_tipo app.prisma.tv)" "a própria Prisma"
  espera_igual protegido "$(lista_tipo com.google.android.gms)" "Play Services"
}
teste_minimos() {
  local f
  for f in google tcl xiaomi multilaser philco philips sony; do [ -f "$RAIZ/listas/$f.txt" ] || { echo "    falta listas/$f.txt"; FALHOU=1; }; done
  local p d
  p=$(_linhas | awk -F'|' '{ gsub(/[ \t]/,"",$2) } $2=="protegido"' | wc -l)
  d=$(_linhas | awk -F'|' '{ gsub(/[ \t]/,"",$2) } $2=="desativar"' | wc -l)
  [ "$p" -ge 150 ] || { echo "    só $p protegidos (mínimo 150)"; FALHOU=1; }
  [ "$d" -ge 30 ]  || { echo "    só $d para desativar (mínimo 30)"; FALHOU=1; }
}
