# Testes da guarda de proteção (scripts/guarda.sh). Aparelho: mistick, listas de exemplo.
source "$RAIZ/scripts/guarda.sh"
_recusa() { local m; m=$(guarda_motivo "$1" "$2"); [ -n "$m" ] || { echo "    $1 ($2) devia ser recusado"; FALHOU=1; }; }
_libera() { local m; m=$(guarda_motivo "$1" "$2"); [ -z "$m" ] || { echo "    $1 ($2) devia passar, veio: $m"; FALHOU=1; }; }
# cria um app de sistema simulado (dumpsys sem permissão de TV) para os testes
_dump() { printf 'Packages:\n  Package [%s] (1):\n    requested permissions:\n      android.permission.INTERNET\n    User 0: installed=true\n' "$1" > "$ADB_FALSO/dumpsys/$1.txt"
          grep -qxF "$1" "$ADB_FALSO/sistema.txt" || echo "$1" >> "$ADB_FALSO/sistema.txt"; GUARDA_OK=0; }

teste_protegido_lista()     { aparelho mistick; _recusa mitv.service lista; _recusa com.xiaomi.android.tvsetup.partnercustomizer nao-testado; }
teste_nucleo()              { aparelho mistick; _recusa com.android.providers.media lista; _recusa com.google.android.packageinstaller nao-testado; _recusa android lista; }
teste_fabrica()             { aparelho mistick; _recusa mediatek.factorymenu.ui nao-testado; _dump com.ex.fac.aging; _recusa com.ex.fac.aging nao-testado; }
teste_amazon()              { aparelho mistick; _recusa com.amazon.tv.launcher lista; _recusa com.amazon.amazonvideo.livingroom lista; }
teste_entrada_tv()          { aparelho mistick; _recusa com.xm.inputhelper lista; }
teste_sem_dumpsys()         { aparelho mistick; echo com.xm.semdump >> "$ADB_FALSO/sistema.txt"; espera_contem "$(guarda_motivo com.xm.semdump nao-testado)" "conferir" "sem dumpsys"; }
teste_tela_inicial()        { aparelho mistick; _recusa com.google.android.tvlauncher lista; _recusa app.prisma.tv lista; }
teste_teclado_e_acessib()   { aparelho mistick; _recusa com.google.android.inputmethod.latin lista
                              sed -i 's|^secure enabled_accessibility_services=.*|secure enabled_accessibility_services=com.xiaomi.statistic/.Servico|' "$ADB_FALSO/settings.txt"
                              GUARDA_OK=0; _recusa com.xiaomi.statistic lista; }
teste_gms()                 { aparelho mistick; _recusa com.google.android.gms lista; _recusa com.google.android.webview lista; }
teste_palavra_nao_testado() { aparelho mistick; _recusa com.homwee.remotehelper nao-testado; _libera com.anime.player nao-testado
                              _dump com.ex.otaservice; _recusa com.ex.otaservice nao-testado
                              _dump com.ex.rotation; _libera com.ex.rotation nao-testado
                              _dump com.ex.btautopair; _recusa com.ex.btautopair nao-testado; }
teste_chip_nao_testado()    { aparelho mistick; _recusa com.mediatek.foo nao-testado; }
teste_chip_em_lista()       { aparelho mistick; _libera com.mediatek.tv.retaildemo lista; }
teste_lista_nao_vence_1a8() { aparelho mistick; _recusa com.tcl.factory.view lista; }
teste_bloat_liberado()      { aparelho mistick; _libera com.miui.tv.analytics lista; _libera com.google.android.katniss lista; }
teste_modo_nucleo()         { aparelho mistick; _libera com.mediatek.foo nucleo; _recusa mitv.service nucleo; _recusa com.xm.inputhelper nucleo; }
teste_autoinstalls()        { aparelho mistick; _dump android.autoinstalls.config.xioami.mibox3; _recusa android.autoinstalls.config.xioami.mibox3 nao-testado; }
teste_recursos_do_sistema() { aparelho mistick; _recusa com.xiaomi.mitv.res nao-testado; _dump com.ex.overlay.tv; _recusa com.ex.overlay.tv nao-testado; _dump com.ex.frameworkext; _recusa com.ex.frameworkext nao-testado; }
teste_protetor_em_uso()     { aparelho mistick; _recusa com.mitv.dream nao-testado; }
teste_falha_fechado()       { aparelho mistick; : > "$ADB_FALSO/homes.txt"; espera_codigo 1 guarda_carregar; }
teste_nome_invalido_guarda(){ aparelho mistick; local m; m=$(guarda_motivo 'com.x.y;reboot' nao-testado); espera_contem "$m" "inválido"
  espera_nao_contem "$(cat "$ADB_FALSO/chamadas.log")" "reboot" "nada chega na TV"; }
