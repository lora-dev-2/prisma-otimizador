# Guarda de proteção: decide se um pacote PODE ser desativado (design §5.2).
# Uso: source scripts/comum.sh; source scripts/guarda.sh; guarda_motivo <pacote> <modo>
#   modo "lista"       : pacote que está numa lista (desativar/opcional)
#   modo "nao-testado" : pacote fora das listas (o Claude pesquisou e a pessoa aprovou um por um)
#   modo "nucleo"      : só as regras 1 a 8 (usado pelo verificar.sh)
# Imprime o motivo (em português) se o pacote for RECUSADO; não imprime nada se puder ser desativado.

# Regra 2: peças do próprio Android (sem elas o aparelho pode não ligar mais; regra do Free My TV),
# mais a configuração de apps da primeira instalação (android.autoinstalls.config.*), que o Free My TV protege por marca
GUARDA_NUCLEO='^(android|com\.android\.(systemui|shell|phone|settings|tv\.settings|bluetooth)|com\.(google\.)?android\.(permissioncontroller|packageinstaller|ext\.services|ext\.shared|modulemetadata)|com\.google\.android\.overlay\.modules.*|com\.android\.providers\..*|android\.autoinstalls\.config\..*)$'
# Regra 3: menus de fábrica e de serviço, em qualquer marca
GUARDA_FABRICA='^(.*\.)?(factory|factorymenu|facmenu|fac|hkcfac|testpq)(\..*)?$'
# Regra 2b: recursos e sobreposições do sistema (ex.: com.xiaomi.mitv.res = "framework-res"; sem eles a TV pode não ligar)
GUARDA_RECURSOS='(^|\.)res$|overlay|framework'
# Regra 8: serviços do Google que muitos apps precisam
GUARDA_SEMPRE="com.google.android.gms com.google.android.gsf com.android.vending com.google.android.webview"
# Regra 9: palavras de rede, som, controle e imagem. As longas valem em qualquer parte do nome;
# as curtas só no começo de um pedaço do nome (assim "ime" pega "imeproxy" mas não "anime").
GUARDA_LONGAS="bluetooth audio tvinput inputmethod remote autopair pair keyboard update setupwizard setupwraith"
GUARDA_CURTAS="wifi cec hdmi rcu ime ota"
# Regra 10: fabricantes de chip
GUARDA_CHIP='^com\.(mediatek|amlogic|droidlogic|realtek|mstar|hisilicon|rockchip|softwinner|allwinner)\.'

GUARDA_OK=0
# Lê da TV o que a guarda precisa. FALHA FECHADA: se não conseguir ler, para (PARE) em vez de deixar passar.
guarda_carregar() {
  local x c
  x=$(adb_tv cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.HOME) \
    || pare "Não consegui ler as telas iniciais da TV. Por segurança, não continuo."
  GUARDA_HOMES=$(grep '/' <<< "$x" | sed 's/^[[:space:]]*//' | cut -d/ -f1 | sort -u)
  [ -n "$GUARDA_HOMES" ] || pare "A TV não informou nenhuma tela inicial. Por segurança, não continuo."
  x=$(adb_tv settings get secure default_input_method) || pare "Não consegui ler o teclado da TV."
  GUARDA_IME=$(cut -d/ -f1 <<< "$x")
  x=$(adb_tv settings get secure enabled_accessibility_services) || pare "Não consegui ler a acessibilidade da TV."
  GUARDA_A11Y=$(tr ':' '\n' <<< "$x" | cut -d/ -f1 | grep -vx 'null')
  x=$(adb_tv settings get secure screensaver_components) || pare "Não consegui ler o protetor de tela da TV."
  GUARDA_PROTETOR=$(tr ',' '\n' <<< "$x" | cut -d/ -f1 | grep -vx 'null')
  x=$(adb_tv pm list packages -s -e) || pare "Não consegui ler a lista de apps da TV."
  GUARDA_SISTEMA=$(sed 's/^package://' <<< "$x")
  [ -n "$GUARDA_SISTEMA" ] || pare "A TV não informou os apps de sistema. Por segurança, não continuo."
  GUARDA_LANCAVEIS=$(for c in LEANBACK_LAUNCHER LAUNCHER; do
      adb_tv cmd package query-activities --brief -a android.intent.action.MAIN -c "android.intent.category.$c"; done \
    | grep '/' | sed 's/^[[:space:]]*//' | cut -d/ -f1 | sort -u)
  GUARDA_OK=1
}

# Regra 5: app que a TV usa para as entradas ou o controle (lido do dumpsys). Sem conseguir ler, recusa.
_guarda_entrada_tv() {
  local p="$1" d
  d=$(adb_tv dumpsys package "$p")
  if ! grep -qF "Package [$p]" <<< "$d"; then echo "não deu para conferir se a TV precisa dele"; return; fi
  if sed -n '/requested permissions:/,/\(install permissions:\|runtime permissions:\|User [0-9]*:\)/p' <<< "$d" \
       | grep -q 'TV_INPUT_HARDWARE' || grep -qE 'TV_INPUT_BUTTON|CONNECT_INPUT|AddAccessory' <<< "$d"; then
    echo "a TV usa para as entradas (HDMI) ou para o controle"
  fi
}

_guarda_palavra() {
  local nome w pedaco
  nome=$(tr '[:upper:]' '[:lower:]' <<< "$1")
  for w in $GUARDA_LONGAS; do
    case "$nome" in *"$w"*) echo "$w"; return ;; esac
  done
  for pedaco in ${nome//./ }; do
    for w in $GUARDA_CURTAS; do
      case "$pedaco" in "$w"*) echo "$w"; return ;; esac
    done
  done
}

guarda_motivo() {
  local p="$1" modo="${2:-lista}" t m w
  # nome com caracteres estranhos nunca chega na TV (viraria comando no "adb shell")
  nome_valido "$p" || { echo "nome de app inválido"; return; }
  [ "$GUARDA_OK" = 1 ] || guarda_carregar
  t=$(lista_tipo "$p")
  # 1: protegido em qualquer lista
  if [ "$t" = protegido ]; then echo "protegido: $(lista_linha "$p" | cut -d'|' -f2)"; return; fi
  # 2, 3, 4
  if [[ "$p" =~ $GUARDA_NUCLEO ]]; then echo "peça do próprio Android"; return; fi
  if [[ "$p" =~ $GUARDA_FABRICA ]]; then echo "menu de fábrica ou de serviço"; return; fi
  if [[ "$p" =~ $GUARDA_RECURSOS ]]; then echo "recursos do sistema (sem eles a TV pode não ligar)"; return; fi
  case "$p" in com.amazon.*) echo "app da Amazon (o Fire TV trava se mexer)"; return ;; esac
  # 6, 7, 8
  if grep -qxF "$p" <<< "$GUARDA_HOMES"; then echo "é uma tela inicial"; return; fi
  if [ "$p" = "$GUARDA_IME" ]; then echo "é o teclado em uso"; return; fi
  if grep -qxF "$p" <<< "$GUARDA_A11Y"; then echo "é um serviço de acessibilidade ligado"; return; fi
  if grep -qxF "$p" <<< "$GUARDA_PROTETOR"; then echo "é o protetor de tela em uso"; return; fi
  for w in $GUARDA_SEMPRE; do [ "$p" = "$w" ] && { echo "serviço do Google que muitos apps precisam"; return; }; done
  # Não testado = só o que o planejar oferece: app de fábrica ativado, sem ícone, fora do Android e do Google
  if [ "$modo" = nao-testado ]; then
    case "$p" in com.android.*|com.google.android.*) echo "app do Android ou do Google fora das listas"; return ;; esac
    grep -qxF "$p" <<< "$GUARDA_SISTEMA" || { echo "não é um app de fábrica ativado nesta TV"; return; }
    grep -qxF "$p" <<< "$GUARDA_LANCAVEIS" && { echo "é um app que a pessoa abre (tem ícone): ela decide sozinha"; return; }
  fi
  # 5
  m=$(_guarda_entrada_tv "$p"); if [ -n "$m" ]; then echo "$m"; return; fi
  [ "$modo" = nucleo ] && return
  # 9 e 10: uma linha desativar/opcional numa lista libera (só no modo lista)
  if [ "$modo" = lista ] && { [ "$t" = desativar ] || [ "$t" = opcional ]; }; then return; fi
  w=$(_guarda_palavra "$p")
  if [ -n "$w" ]; then echo "pode ser de rede, som, controle ou imagem (\"$w\" no nome)"; return; fi
  if [[ "$p" =~ $GUARDA_CHIP ]]; then echo "peça do fabricante do chip"; return; fi
  if [ "$modo" = lista ]; then echo "não está em nenhuma lista"; fi
}
