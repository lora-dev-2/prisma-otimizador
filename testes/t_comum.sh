# Testes das funções comuns (scripts/comum.sh)
teste_lista_tipo()      { aparelho mistick; espera_igual "desativar" "$(lista_tipo com.miui.tv.analytics)" "bloat Xiaomi"; }
teste_protegido_vence() { aparelho mistick; espera_igual "protegido" "$(lista_tipo mitv.service)" "protegido"; }
teste_nome_exato()      { aparelho mistick; espera_igual "protegido" "$(lista_tipo com.tcl.tv)"; espera_igual "" "$(lista_tipo com.tcl.tvinput)" "prefixo"; espera_igual "" "$(lista_tipo com.tcl)" "pedaço"; }
teste_lista_com_crlf()  { LISTAS=$(mktemp -d); printf 'com.ex.app | desativar | teste | fonte\r\n# comentario\r\n\r\n' > "$LISTAS/x.txt"
                          espera_igual "desativar" "$(lista_tipo com.ex.app)" "lista CRLF"
                          espera_igual "desativar|teste|fonte" "$(lista_linha com.ex.app)" "linha CRLF"; }
teste_sem_tv()          { unset TV; ESTADO_DIR=$(mktemp -d); espera_codigo 1 tv_endereco; }
teste_tv_salva()        { unset TV; ESTADO_DIR=$(mktemp -d); echo "192.168.0.10:5555" > "$ESTADO_DIR/atual"; espera_igual "192.168.0.10:5555" "$(tv_endereco)"; }
teste_pasta_estado()    { aparelho mistick; espera_igual "$ESTADO_DIR/MISTICK001" "$(pasta_estado)"; [ -d "$ESTADO_DIR/MISTICK001" ] || { echo "    pasta não criada"; FALHOU=1; }; }
teste_adb_sem_cr()      { aparelho mistick; espera_igual "28" "$(ADB_FALSO_CRLF=1 adb_tv getprop ro.build.version.sdk)" "sem \r"; }
teste_pare_dentro_de_funcao() { unset TV; ESTADO_DIR=$(mktemp -d); local s; s=$(ESTADO_DIR="$ESTADO_DIR" bash -c 'source scripts/comum.sh; x=$(tv_endereco)' 2>/dev/null); espera_contem "$s" "PARE" "mensagem não pode sumir"; }
teste_serie_vazia_usa_android_id() { aparelho mistick; sed -i '/^ro.serialno=/d' "$ADB_FALSO/props"; espera_igual "$ESTADO_DIR/abc123" "$(pasta_estado)"; }
teste_serie_generica_usa_android_id() { aparelho mistick; sed -i 's/^ro.serialno=.*/ro.serialno=0123456789ABCDEF/' "$ADB_FALSO/props"; espera_igual "$ESTADO_DIR/abc123" "$(pasta_estado)"; }
