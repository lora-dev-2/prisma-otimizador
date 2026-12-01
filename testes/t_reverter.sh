# Testes do reverter.sh
_apl() { bash "$RAIZ/scripts/aplicar.sh" "$@" > /dev/null; }
_rev() { bash "$RAIZ/scripts/reverter.sh" "$@"; }
_des() { cat "$ADB_FALSO/desativados.txt"; }
teste_reverte_tudo() { aparelho mistick; _apl com.miui.tv.analytics com.xiaomi.statistic; bash "$RAIZ/scripts/ajustes.sh" animacoes 0.5 > /dev/null
  bash "$RAIZ/scripts/ajustes.sh" fuso America/Recife > /dev/null
  _rev > /dev/null
  espera_nao_contem "$(_des)" "com.miui.tv.analytics"; espera_nao_contem "$(_des)" "com.xiaomi.statistic"
  espera_contem "$(cat "$ADB_FALSO/settings.txt")" "global window_animation_scale=1.0"
  espera_contem "$(cat "$ADB_FALSO/props")" "persist.sys.timezone=America/Sao_Paulo"
  espera_contem "$(cat "$ESTADO_DIR/MISTICK001/mudancas.txt")" "|reativou|com.miui.tv.analytics"; }
teste_reverte_um() { aparelho mistick; _apl com.miui.tv.analytics com.xiaomi.statistic; _rev com.miui.tv.analytics > /dev/null
  espera_nao_contem "$(_des)" "com.miui.tv.analytics"; espera_contem "$(_des)" "com.xiaomi.statistic" "o outro continua desativado"; }
teste_nao_reativa_fabrica() { aparelho mistick; _apl com.miui.tv.analytics
  echo "2026-01-01 00:00|desativou|com.google.android.tvrecommendations|lista" >> "$ESTADO_DIR/MISTICK001/mudancas.txt"
  _rev > /dev/null; espera_contem "$(_des)" "com.google.android.tvrecommendations" "já vinha desligado de fábrica"; }
teste_nao_reativa_estranho() { aparelho mistick; _apl com.miui.tv.analytics; echo com.xm.cardmanager >> "$ADB_FALSO/desativados.txt"
  espera_contem "$(_rev com.xm.cardmanager)" "AVISO"; espera_contem "$(_des)" "com.xm.cardmanager" "não foi o otimizador"; }
teste_sem_estado() { aparelho mistick; local s; s=$(_rev); espera_contem "$s" "Nada para desfazer"; espera_codigo 0 _rev; }
teste_reverte_duas_vezes() { aparelho mistick; _apl com.miui.tv.analytics; _rev > /dev/null; espera_codigo 0 _rev; }
teste_reverte_todas_as_animacoes() { aparelho mistick; bash "$RAIZ/scripts/ajustes.sh" animacoes 0.5 > /dev/null; _rev > /dev/null
  local s; s=$(cat "$ADB_FALSO/settings.txt"); espera_contem "$s" "global window_animation_scale=1.0"
  espera_contem "$s" "global transition_animation_scale=1.0"; espera_contem "$s" "global animator_duration_scale=1.0"; }
teste_nome_com_comando_reverter() { aparelho mistick; _apl com.miui.tv.analytics; _rev 'com.x;reboot' > /dev/null 2>&1; espera_nao_contem "$(cat "$ADB_FALSO/chamadas.log")" "reboot"; }
