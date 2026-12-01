# Testes de conectar.sh, detectar.sh e fuso_equivalente
teste_detectar_mistick() { aparelho mistick; local s; s=$(bash "$RAIZ/scripts/detectar.sh")
  espera_contem "$s" "marca=Xiaomi"; espera_contem "$s" "sdk=28"; espera_contem "$s" "livre_mb=210"; espera_contem "$s" "ram_mb=917"
  espera_contem "$s" "serie=MISTICK001"; espera_contem "$s" "tela_inicial=app.prisma.tv/.Home"; espera_contem "$s" "entradas_tv=2"
  espera_contem "$s" "animacoes=1.0,1.0,1.0"; espera_contem "$s" "teclado=com.google.android.inputmethod.latin"; }
teste_fuso_sugerido()    { aparelho mistick; echo $(( $(date +%s) + 3600 )) > "$ADB_FALSO/relogio"
  espera_contem "$(bash "$RAIZ/scripts/detectar.sh")" "fuso_sugerido=America/Recife"; }
teste_fuso_certo()       { aparelho mistick; date +%s > "$ADB_FALSO/relogio"
  espera_nao_contem "$(bash "$RAIZ/scripts/detectar.sh")" "fuso_sugerido"; }
teste_fuso_equivalente() { espera_igual "America/Recife" "$(fuso_equivalente America/Sao_Paulo)"; espera_igual "America/Manaus" "$(fuso_equivalente America/Cuiaba)"
  espera_igual "" "$(fuso_equivalente America/Recife)"; }
teste_saida_com_cr()     { aparelho mistick; local s; s=$(ADB_FALSO_CRLF=1 bash "$RAIZ/scripts/detectar.sh")
  espera_nao_contem "$s" $'\r' "sem \r"; espera_contem "$s" "sdk=28"; espera_contem "$s" "marca=Xiaomi"; }
teste_amazon_avisa()     { aparelho mistick; sed -i 's/^ro.product.manufacturer=.*/ro.product.manufacturer=Amazon/' "$ADB_FALSO/props"
  espera_contem "$(bash "$RAIZ/scripts/detectar.sh")" "AVISO"; }
teste_conectar_salva()   { aparelho mistick; unset TV; local s; s=$(bash "$RAIZ/scripts/conectar.sh" 192.168.0.10)
  espera_igual "192.168.0.10:5555" "$(cat "$ESTADO_DIR/atual")" "endereço salvo"; espera_contem "$s" "serie=MISTICK001"; }
teste_conectar_fora()    { aparelho mistick; unset TV; touch "$ADB_FALSO/fora"; export ESPERA_S=1
  espera_codigo 1 bash "$RAIZ/scripts/conectar.sh" 192.168.0.10
  espera_contem "$(bash "$RAIZ/scripts/conectar.sh" 192.168.0.10)" "PARE"; }
