# Testes dos documentos (CLAUDE.md, README.md e tudo que vai para o GitHub)
teste_scripts_citados_existem() {
  local f s
  for f in CLAUDE.md README.md; do
    [ -f "$RAIZ/$f" ] || { echo "    falta $f"; FALHOU=1; continue; }
    for s in $(grep -oE 'scripts/[a-z-]+\.sh' "$RAIZ/$f" | sort -u); do
      [ -f "$RAIZ/$s" ] || { echo "    $f cita $s, que não existe"; FALHOU=1; }
    done
  done
}
teste_sem_dados_pessoais() {
  local r
  # padrões genéricos (IP de casa e e-mail): o teste não pode ele mesmo conter dados de alguém
  r=$(cd "$RAIZ" && git ls-files -co --exclude-standard | xargs grep -n -I -E '192\.168\.[0-9]+\.[0-9]+|[A-Za-z0-9._-]+@(gmail|hotmail|outlook|yahoo|icloud)\.' 2>/dev/null | grep -v '192\.168\.0\.10\b')
  espera_igual "" "$r" "dados pessoais"
}
teste_claude_tem_nunca() {
  local c; c=$(cat "$RAIZ/CLAUDE.md" 2>/dev/null)
  espera_contem "$c" "desinstalar"; espera_contem "$c" "pm clear"; espera_contem "$c" "um por um"; espera_contem "$c" "reiniciar.sh"
}
teste_teste_sem_identificadores() { local nome="lo""ura" outro="joao""lucas" rede="D""TZ"
  espera_nao_contem "$(cat "$RAIZ/testes/t_docs.sh")" "$nome" "nome no teste"; espera_nao_contem "$(cat "$RAIZ/testes/t_docs.sh")" "$outro"
  espera_nao_contem "$(cat "$RAIZ/testes/t_docs.sh")" "$rede"; }
