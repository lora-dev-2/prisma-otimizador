# Testes do planejar.sh (não muda nada no aparelho)
_plan() { bash "$RAIZ/scripts/planejar.sh"; }
teste_grupos_mistick()     { aparelho mistick; local s; s=$(_plan)
  espera_contem "$s" "recomendado|com.miui.tv.analytics|estatísticas da Xiaomi"
  espera_contem "$s" "opcional|com.google.android.katniss|assistente de voz"
  espera_contem "$s" "protegido|mitv.service|"
  espera_contem "$s" "protegido|com.tcl.factory.view|menu de fábrica"   # lista diz desativar, mas a guarda vence
  espera_contem "$s" "total_recomendado=4"; }
teste_desativado_some()    { aparelho mistick; echo com.miui.tv.analytics >> "$ADB_FALSO/desativados.txt"
  espera_nao_contem "$(_plan)" "com.miui.tv.analytics"; }
teste_nao_testado_mistick(){ aparelho mistick; local s; s=$(_plan)
  espera_contem "$s" "nao-testado|com.xm.cardmanager|MiCardManager"
  espera_nao_contem "$s" "nao-testado|com.mediatek.foo" "chip"
  espera_nao_contem "$s" "nao-testado|com.xm.inputhelper" "entrada de TV"
  espera_nao_contem "$s" "nao-testado|com.homwee.remotehelper" "palavra remote"; }
teste_nao_testado_philco() { aparelho philco; local s; s=$(_plan)
  espera_contem "$s" "nao-testado|com.homwee.promoapp|PromoApp"
  espera_contem "$s" "recomendado|com.homwee.aipont|"
  espera_nao_contem "$s" "com.mediatek.algo"; espera_nao_contem "$s" "nao-testado|com.homwee.tvhw"; }
teste_google_fora()        { aparelho mistick; espera_nao_contem "$(_plan)" "com.google.android.youtube.tv|"; }
teste_usuario_fora()       { aparelho mistick; local s; s=$(_plan); espera_nao_contem "$s" "com.netflix.ninja"; espera_nao_contem "$s" "|app.prisma.tv|"; }
teste_nao_muda_nada()      { aparelho mistick; _plan > /dev/null; local l; l=$(cat "$ADB_FALSO/chamadas.log")
  espera_nao_contem "$l" "disable-user"; espera_nao_contem "$l" "pm enable"; espera_nao_contem "$l" "settings put"; }
teste_app_com_icone_fora() { aparelho mistick; espera_nao_contem "$(_plan)" "nao-testado|com.mitv.videoplayer" "app que a pessoa abre"; }
