# Testes do verificar.sh e do reiniciar.sh
_apl() { bash "$RAIZ/scripts/aplicar.sh" "$@" > /dev/null; }
_ver() { bash "$RAIZ/scripts/verificar.sh"; }
teste_ganho() { aparelho mistick; _apl com.miui.tv.analytics; sed -i 's/^MemAvailable:.*/MemAvailable:     399360 kB/' "$ADB_FALSO/meminfo"
  local s; s=$(_ver); espera_contem "$s" "livre_antes_mb=210"; espera_contem "$s" "livre_agora_mb=390"; espera_contem "$s" "ganho_mb=180"; }
teste_tudo_certo() { aparelho mistick; _apl com.miui.tv.analytics; espera_codigo 0 _ver; espera_nao_contem "$(_ver)" "PARE"; }
teste_protegido_desligado() { aparelho mistick; _apl com.miui.tv.analytics; echo mitv.service >> "$ADB_FALSO/desativados.txt"
  espera_codigo 1 _ver; espera_contem "$(_ver)" "mitv.service"; }
teste_entradas_sumiram() { aparelho mistick; _apl com.miui.tv.analytics; sed -i '1d' "$ADB_FALSO/entradas.txt"
  espera_codigo 1 _ver; espera_contem "$(_ver)" "entradas"; }
teste_tela_inicial_desligada() { aparelho mistick; _apl com.miui.tv.analytics; echo app.prisma.tv >> "$ADB_FALSO/desativados.txt"
  espera_codigo 1 _ver; espera_contem "$(_ver)" "tela inicial"; }
teste_sem_antes() { aparelho mistick; local s; s=$(_ver); espera_contem "$s" "livre_agora_mb=210"; espera_contem "$s" "AVISO"; }
teste_reiniciar_volta() { aparelho mistick; export ESPERA_S=4; local s; s=$(bash "$RAIZ/scripts/reiniciar.sh")
  espera_contem "$s" "OK"; espera_contem "$(cat "$ADB_FALSO/chamadas.log")" "reboot"; }
teste_reiniciar_nao_volta() { aparelho mistick; export ESPERA_S=2; touch "$ADB_FALSO/fora_apos_reboot"
  espera_codigo 1 bash "$RAIZ/scripts/reiniciar.sh"; rm -f "$ADB_FALSO/fora"
  espera_contem "$(bash "$RAIZ/scripts/reiniciar.sh")" "tomada"; }
teste_reinicio_nao_conta() { aparelho mistick; echo "5000.00 9000.00" > "$ADB_FALSO/uptime"; _apl com.miui.tv.analytics
  echo bbbb > "$ADB_FALSO/boot_id"; echo "300.00 600.00" > "$ADB_FALSO/uptime"; sed -i 's/^MemAvailable:.*/MemAvailable:     399360 kB/' "$ADB_FALSO/meminfo"
  local s; s=$(_ver); espera_nao_contem "$s" "ganho_mb" "reinício infla o ganho"; espera_contem "$s" "reiniciada"; }
teste_acabou_de_ligar() { aparelho mistick; _apl com.miui.tv.analytics; echo bbbb > "$ADB_FALSO/boot_id"; echo "30.00 50.00" > "$ADB_FALSO/uptime"
  local s; s=$(_ver); espera_nao_contem "$s" "ganho_mb"; espera_contem "$s" "Espere"; }
teste_dois_inicios_justos() { aparelho mistick; _apl com.miui.tv.analytics; echo bbbb > "$ADB_FALSO/boot_id"
  sed -i 's/^MemAvailable:.*/MemAvailable:     399360 kB/' "$ADB_FALSO/meminfo"; espera_contem "$(_ver)" "ganho_mb=180"; }
