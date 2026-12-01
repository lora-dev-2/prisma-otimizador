# Testes do ajustes.sh
_aj() { bash "$RAIZ/scripts/ajustes.sh" "$@"; }
teste_animacoes() { aparelho mistick; _aj animacoes 0.5 > /dev/null; local s; s=$(cat "$ADB_FALSO/settings.txt")
  espera_contem "$s" "global window_animation_scale=0.5"; espera_contem "$s" "global transition_animation_scale=0.5"; espera_contem "$s" "global animator_duration_scale=0.5"
  espera_contem "$(cat "$ESTADO_DIR/MISTICK001/mudancas.txt")" "|ajuste|global|window_animation_scale|1.0|0.5"
  espera_contem "$(cat "$ESTADO_DIR/MISTICK001/antes.txt")" "ajuste|global|window_animation_scale|1.0" "foto antes"; }
teste_animacao_invalida() { aparelho mistick; espera_codigo 2 _aj animacoes 3; espera_contem "$(cat "$ADB_FALSO/settings.txt")" "window_animation_scale=1.0"; }
teste_fuso_sdk28() { aparelho mistick; _aj fuso America/Recife > /dev/null
  espera_contem "$(cat "$ADB_FALSO/props")" "persist.sys.timezone=America/Recife"
  espera_contem "$(cat "$ESTADO_DIR/MISTICK001/mudancas.txt")" "|fuso|America/Sao_Paulo|America/Recife"; }
teste_fuso_outro_sdk() { aparelho philco; local s; s=$(_aj fuso America/Recife); espera_contem "$s" "AVISO"
  espera_contem "$(cat "$ADB_FALSO/props")" "persist.sys.timezone=America/Sao_Paulo"; espera_codigo 0 _aj fuso America/Recife; }
teste_fuso_invalido() { aparelho mistick; espera_codigo 2 _aj fuso "Recife; reboot"; }
teste_uso_errado() { aparelho mistick; espera_codigo 2 _aj; espera_codigo 2 _aj brilho 10; }
teste_tv_desconectada_avisa() { aparelho mistick; touch "$ADB_FALSO/fora"; local s; s=$(_aj animacoes 0.5 2>/dev/null)
  espera_contem "$s" "PARE" "a pessoa precisa ver o motivo"; espera_codigo 1 _aj animacoes 0.5; }
