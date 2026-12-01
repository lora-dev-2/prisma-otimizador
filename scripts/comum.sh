# Funções comuns dos scripts do otimizador. Uso: source "$(dirname "$0")/comum.sh"
# Saída sempre em português simples: OK / AVISO / PARE e dados chave=valor (o Claude lê e explica para a pessoa).

RAIZ="${RAIZ:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

listas_dir() { echo "${LISTAS:-$RAIZ/listas}"; }
estado_raiz() { echo "${ESTADO_DIR:-$RAIZ/estado}"; }

# fd 3 = a saída original do script: o PARE aparece mesmo quando sai de dentro de $(função)
exec 3>&1
ok()    { echo "OK     $*"; }
aviso() { echo "AVISO  $*"; }
pare()  { echo "PARE   $*" >&3; exit 1; }
dado()  { echo "$1=$2"; }

# Endereço da TV: $TV, ou o que o conectar.sh guardou em estado/atual.
tv_endereco() {
  if [ -n "${TV:-}" ]; then echo "$TV"; return 0; fi
  local f; f="$(estado_raiz)/atual"
  if [ -s "$f" ]; then tr -d '\r\n' < "$f"; echo; return 0; fi
  pare "Nenhuma TV conectada. Rode primeiro: bash scripts/conectar.sh <IP da TV>"
}

# Comando na TV (adb shell), sem o \r que alguns aparelhos mandam. Devolve o código do adb.
adb_tv() {
  local a; a=$(tv_endereco) || exit 1
  # < /dev/null: o "adb shell" lê a entrada e engoliria o resto de um "while read" (achado no Mi Stick)
  "${ADB:-adb}" -s "$a" shell "$@" < /dev/null | tr -d '\r'
  return "${PIPESTATUS[0]}"
}

# Primeira linha da lista para o pacote (nome exato): "tipo|motivo|fonte". Ignora \r, comentários e linhas vazias.
lista_linha() {
  local d; d=$(listas_dir)
  ls "$d"/*.txt > /dev/null 2>&1 || return 0
  awk -F'|' -v p="$1" '
    { gsub(/\r/, "") }
    /^[ \t]*(#|$)/ { next }
    { for (i = 1; i <= NF; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
      if ($1 == p) { print $2 "|" $3 "|" $4; exit } }' "$d"/*.txt
}

# desativar | opcional | protegido | (vazio). Protegido em qualquer lista vence.
lista_tipo() {
  local d; d=$(listas_dir)
  ls "$d"/*.txt > /dev/null 2>&1 || return 0
  awk -F'|' -v p="$1" '
    { gsub(/\r/, "") }
    /^[ \t]*(#|$)/ { next }
    { for (i = 1; i <= NF; i++) gsub(/^[ \t]+|[ \t]+$/, "", $i)
      if ($1 == p) { if ($2 == "protegido") prot = 1; else if (t == "") t = $2 } }
    END { if (prot) print "protegido"; else if (t != "") print t }' "$d"/*.txt
}

# Identidade do aparelho para o estado/: o número de série; em aparelho barato sem número (ou com um número
# genérico repetido de fábrica), o android_id. Só letras, números, _ e - (vira nome de pasta).
serie_atual() {
  local s; s=$(adb_tv getprop ro.serialno)
  case "$s" in ""|unknown|0123456789ABCDEF|0000000000000000|0123456789|123456789|0) s=$(adb_tv settings get secure android_id) ;; esac
  [ "$s" = null ] && s=""
  tr -cd 'A-Za-z0-9_-' <<< "$s"; echo
}

# Nome de app válido (sem espaço, ; ou outros caracteres que virariam comando na TV).
nome_valido() { [[ "$1" =~ ^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z0-9_]+)*$ ]]; }

# Pasta do estado deste aparelho (pela identidade acima, não pelo IP, que muda).
pasta_estado() {
  local s; s=$(serie_atual)
  [ -n "$s" ] || pare "Não consegui identificar a TV (ela ainda está conectada?)"
  local d; d="$(estado_raiz)/$s"
  mkdir -p "$d"
  echo "$d"
}

# Fuso com a mesma hora, mas sem o horário de verão antigo (Android 9 ainda acha que o Brasil tem horário de verão).
fuso_equivalente() {
  case "$1" in
    America/Sao_Paulo|America/Araguaina) echo "America/Recife" ;;
    America/Campo_Grande|America/Cuiaba) echo "America/Manaus" ;;
  esac
}

# Foto do aparelho ANTES de qualquer mudança (só na primeira vez; nunca é sobrescrita).
# É ela que garante que o "desfazer" não reativa o que a fábrica já tinha deixado desligado.
# Também fixa ESTADO_PASTA: as anotações seguintes não perguntam nada à TV (ela pode ter caído).
estado_garantir_antes() {
  local f tmp k v
  ESTADO_PASTA=$(pasta_estado) || exit 1
  f="$ESTADO_PASTA/antes.txt"
  [ -s "$f" ] && return 0
  tmp="$f.tmp"
  {
    adb_tv pm list packages -d | sed -n 's/^package:\(.*\)$/desativado|\1/p'
    for k in window_animation_scale transition_animation_scale animator_duration_scale; do
      v=$(adb_tv settings get global "$k"); echo "ajuste|global|$k|$v"
    done
    echo "fuso|$(adb_tv getprop persist.sys.timezone)"
    echo "entradas_tv|$(adb_tv dumpsys tv_input | grep -oE 'TvInputInfo\{id=[^,]+' | sort -u | wc -l | tr -d ' ')"
    echo "livre_mb|$(adb_tv cat /proc/meminfo | awk '/^MemAvailable:/ { print int($2 / 1024) }')"
    echo "boot_id|$(adb_tv cat /proc/sys/kernel/random/boot_id)"
    echo "uptime_s|$(adb_tv cat /proc/uptime | cut -d. -f1)"
  } > "$tmp" || { rm -f "$tmp"; pare "Não consegui ler o estado da TV para guardar a foto de antes."; }
  grep -q '^livre_mb|[0-9]' "$tmp" || { rm -f "$tmp"; pare "A TV não respondeu ao guardar a foto de antes. Nada foi mudado."; }
  mv "$tmp" "$f"
}

# Anota uma mudança em mudancas.txt (data|o que|detalhes...). Não fala com a TV.
anotar() {
  if [ -z "${ESTADO_PASTA:-}" ]; then ESTADO_PASTA=$(pasta_estado) || exit 1; fi
  echo "$(date '+%Y-%m-%d %H:%M')|$*" >> "$ESTADO_PASTA/mudancas.txt"
}
