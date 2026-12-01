# Testes do aplicar.sh
_apl() { bash "$RAIZ/scripts/aplicar.sh" "$@"; }
_mud() { cat "$ESTADO_DIR/MISTICK001/mudancas.txt" 2>/dev/null; }
_des() { cat "$ADB_FALSO/desativados.txt"; }
teste_aplica_e_anota()  { aparelho mistick; _apl com.miui.tv.analytics com.google.android.katniss > /dev/null
  espera_contem "$(_des)" "com.miui.tv.analytics"; espera_contem "$(_mud)" "|desativou|com.miui.tv.analytics|lista"
  espera_contem "$(_mud)" "|desativou|com.google.android.katniss|opcional"; }
teste_foto_do_antes()   { aparelho mistick; _apl com.miui.tv.analytics > /dev/null; local a; a=$(cat "$ESTADO_DIR/MISTICK001/antes.txt")
  espera_contem "$a" "desativado|com.google.android.tvrecommendations"; espera_nao_contem "$a" "desativado|com.miui.tv.analytics" "foto é de antes"
  espera_contem "$a" "ajuste|global|window_animation_scale|1.0"; espera_contem "$a" "fuso|America/Sao_Paulo"
  espera_contem "$a" "entradas_tv|2"; espera_contem "$a" "livre_mb|210"; }
teste_antes_uma_vez()   { aparelho mistick; _apl com.miui.tv.analytics > /dev/null; cp "$ESTADO_DIR/MISTICK001/antes.txt" "$ESTADO_DIR/a1"
  _apl com.xiaomi.statistic > /dev/null; cmp -s "$ESTADO_DIR/a1" "$ESTADO_DIR/MISTICK001/antes.txt" || { echo "    antes.txt mudou"; FALHOU=1; }; }
teste_recusa_protegido(){ aparelho mistick; local s; s=$(_apl mitv.service); espera_contem "$s" "AVISO"; espera_nao_contem "$(_des)" "mitv.service"; }
teste_fora_da_lista()   { aparelho mistick; espera_contem "$(_apl com.xm.cardmanager)" "AVISO"; espera_nao_contem "$(_des)" "com.xm.cardmanager"
  _apl nao-testado:com.xm.cardmanager > /dev/null; espera_contem "$(_des)" "com.xm.cardmanager"
  espera_contem "$(_mud)" "|desativou|com.xm.cardmanager|nao-testado"; }
teste_nao_testado_guarda(){ aparelho mistick; _apl nao-testado:com.mediatek.foo > /dev/null; espera_nao_contem "$(_des)" "com.mediatek.foo"; }
teste_limite_5()        { aparelho mistick; local antes; antes=$(_des)
  espera_codigo 1 _apl nao-testado:a.b nao-testado:c.d nao-testado:e.f nao-testado:g.h nao-testado:i.j nao-testado:k.l
  espera_igual "$antes" "$(_des)" "nada desativado"; }
teste_falha_no_meio()   { aparelho mistick; echo com.xiaomi.statistic > "$ADB_FALSO/falhar"
  espera_codigo 1 _apl com.miui.tv.analytics com.xiaomi.statistic com.mitv.tvhome.mitvplus
  espera_contem "$(_mud)" "|desativou|com.miui.tv.analytics|"; espera_nao_contem "$(_mud)" "|desativou|com.xiaomi.statistic|" "o que falhou não conta como feito"
  espera_nao_contem "$(_mud)" "mitvplus" "o que veio depois nem foi tentado"; espera_nao_contem "$(_des)" "com.xiaomi.statistic"; }
teste_ip_novo_mesmo_aparelho() { aparelho mistick; _apl com.miui.tv.analytics > /dev/null; cp "$ESTADO_DIR/MISTICK001/antes.txt" "$ESTADO_DIR/a1"
  TV=outro:5555 _apl com.xiaomi.statistic > /dev/null
  espera_contem "$(_mud)" "com.xiaomi.statistic" "mesma pasta"; cmp -s "$ESTADO_DIR/a1" "$ESTADO_DIR/MISTICK001/antes.txt" || { echo "    antes.txt mudou"; FALHOU=1; }; }
teste_sem_itens()       { aparelho mistick; espera_codigo 2 _apl; }
teste_tv_desconectada_avisa() { aparelho mistick; touch "$ADB_FALSO/fora"; espera_contem "$(_apl com.miui.tv.analytics 2>/dev/null)" "PARE"; }
teste_tv_cai_depois_de_desativar() { aparelho mistick; echo com.xiaomi.statistic > "$ADB_FALSO/cair_apos"
  local s; s=$(_apl com.miui.tv.analytics com.xiaomi.statistic com.mitv.tvhome.mitvplus 2>/dev/null); local rc=$?
  espera_contem "$s" "PARE"; espera_contem "$(_mud)" "com.xiaomi.statistic" "o app que derrubou fica anotado"
  espera_codigo 1 bash -c "exit $rc"
  rm -f "$ADB_FALSO/fora"; bash "$RAIZ/scripts/reverter.sh" com.xiaomi.statistic > /dev/null
  espera_nao_contem "$(_des)" "com.xiaomi.statistic" "o desfazer reativa"; }
teste_nao_testado_so_fabrica() { aparelho mistick
  _apl nao-testado:com.android.networkstack nao-testado:com.netflix.ninja nao-testado:com.mitv.videoplayer > /dev/null
  espera_nao_contem "$(_des)" "com.android.networkstack" "app do Android"; espera_nao_contem "$(_des)" "com.netflix.ninja" "app da pessoa"
  espera_nao_contem "$(_des)" "com.mitv.videoplayer" "app com ícone"; }
teste_nome_com_comando() { aparelho mistick; _apl 'nao-testado:com.x.y;reboot' > /dev/null 2>&1; espera_nao_contem "$(cat "$ADB_FALSO/chamadas.log")" "reboot"; }
