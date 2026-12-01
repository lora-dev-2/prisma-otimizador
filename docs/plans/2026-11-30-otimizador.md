# Prisma Otimizador: plano de construção

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Kit em Bash que o Claude de qualquer pessoa usa para otimizar uma Android TV pelo ADB: listas por marca, guarda de proteção nos scripts, aplicar por partes e desfazer.

**Architecture:** Scripts pequenos em `scripts/` que compartilham `comum.sh` (ADB, saída, listas, estado) e `guarda.sh` (regras de proteção). Listas em `listas/*.txt` (texto, `|` como separador). O estado de cada aparelho fica em `estado/<série>/` (fora do git). O `CLAUDE.md` é o roteiro da conversa. Os testes rodam contra um ADB de mentira (`testes/adb-falso`) que simula um aparelho a partir de arquivos.

**Tech Stack:** Bash 4+ (Git Bash no Windows, Mac, Linux), coreutils/grep/sed/awk, ADB. Nada de Python, Node ou jq.

**Spec:** `docs/design.md`

## Global Constraints

- Só Bash e ferramentas comuns (`grep`, `sed`, `awk`, `sort`, `tr`, `date`) + `adb`. Nada de Python, Node ou jq.
- Desativar só com `pm disable-user --user 0 <pacote>`; reativar só com `pm enable <pacote>`. Nunca `pm uninstall`, nunca `pm clear`.
- Toda desativação passa pela guarda (design §5.2, regras 1 a 10, com a "ordem de força").
- Saída dos scripts em português simples: linhas `OK ...`, `AVISO ...`, `PARE ...` e dados `chave=valor`. Código de saída: 0 tudo certo, 1 parou (PARE), 2 uso errado.
- O ADB usado é `${ADB:-adb}`; o aparelho é `${TV}` ou o endereço salvo em `estado/atual` pelo `conectar.sh`.
- Estado por número de série (`ro.serialno`) em `estado/<série>/`; `antes.txt` nunca é sobrescrito; `estado/` fica no `.gitignore`.
- Toda saída do ADB passa por `tr -d '\r'`; listas são lidas ignorando `\r`, linhas vazias e linhas começando com `#`.
- Combinação de pacote sempre por nome **exato** (sem regex, sem prefixo).
- Arquivos `.sh`, `.txt`, `.md` e `testes/adb-falso` com fim de linha LF (`.gitattributes`).
- Repositório público: nenhum IP real, nome de rede ou e-mail. Exemplos usam `192.168.0.10`.
- Licença MIT; crédito ao Free My TV (https://github.com/simbasjungles/free-my-tv, versão `0e33f168b82f`) no `NOTICE` e no `README.md`.

## Review Focus

1. **Lista ou script salvo com CRLF** (o git do Windows converte): a lista tem que continuar sendo lida certo e os scripts têm que rodar. Teste na Tarefa 1 (`teste_lista_com_crlf`) e `.gitattributes`.
2. **Pacote com nome que é prefixo de outro** (`com.tcl.tv` protegido e `com.tcl.tvinput`): a combinação é exata. Teste na Tarefa 1 (`teste_nome_exato`).
3. **ADB que responde com `\r` no fim das linhas** (comum em aparelhos antigos): nada pode quebrar. O ADB falso tem um modo `ADB_FALSO_CRLF=1`, usado em `teste_saida_com_cr` (Tarefa 4).
4. **A TV cai no meio do `aplicar`** (um `pm disable-user` falha): para com PARE, e o que não foi aplicado não é anotado em `mudancas.txt`. Teste na Tarefa 6 (`teste_falha_no_meio`).
5. **O IP da TV muda entre uma vez e outra:** o mesmo número de série usa o mesmo `estado/`, e o `antes.txt` não é refeito. Teste na Tarefa 6 (`teste_ip_novo_mesmo_aparelho`).

---

## Estrutura de arquivos

```
.gitattributes .gitignore LICENSE NOTICE README.md CLAUDE.md
listas/google.txt tcl.txt xiaomi.txt multilaser.txt philco.txt philips.txt skyworth.txt ktc.txt sony.txt onn.txt projetores.txt amazon.txt
scripts/comum.sh guarda.sh conectar.sh detectar.sh planejar.sh aplicar.sh ajustes.sh reverter.sh verificar.sh reiniciar.sh
testes/rodar.sh testes/ajuda.sh testes/adb-falso testes/aparelhos/<nome>/... testes/t_*.sh
```

## Formato do ADB falso (vale para todas as tarefas)

`testes/adb-falso` lê o aparelho simulado da pasta `$ADB_FALSO` e **muda** os arquivos dela, como um aparelho de verdade:

| arquivo | conteúdo |
|---|---|
| `props` | linhas `chave=valor` (`ro.serialno`, `ro.product.manufacturer`, `ro.product.brand`, `ro.product.model`, `ro.build.version.release`, `ro.build.version.sdk`, `persist.sys.timezone`) |
| `sistema.txt` | pacotes de sistema, um por linha |
| `usuario.txt` | pacotes instalados pela pessoa |
| `desativados.txt` | pacotes desativados agora |
| `homes.txt` | pacotes com tela HOME |
| `settings.txt` | linhas `namespace key=valor` |
| `dumpsys/<pacote>.txt` | saída de `dumpsys package <pacote>` (se faltar, responde sem a linha `Package [<pacote>]`) |
| `apk/<pacote>` | caminho do APK (para o rótulo) |
| `meminfo` | conteúdo de `/proc/meminfo` |
| `entradas.txt` | entradas de TV (uma por linha) |
| `relogio` | segundos da hora da TV (`date +%s`) |
| `falhar` | se existir, cada linha é um pacote cujo `pm disable-user` falha |
| `fora` | se existir, o aparelho "não responde" (todo comando sai com erro) |

Comandos que ele entende: `connect`, `-s X get-state`, `-s X shell <cmd>` para `getprop [k]`, `pm list packages [-s|-3] [-e|-d]`, `pm path P`, `pm disable-user --user 0 P`, `pm enable P`, `cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.HOME`, `settings get|put NS K [V]`, `dumpsys package P`, `dumpsys tv_input`, `cat /proc/meminfo`, `date +%s`, `service call alarm 3 s16 Z`, `reboot`, `getprop sys.boot_completed`. Com `ADB_FALSO_CRLF=1`, tudo sai com `\r\n`. Cada chamada é anotada em `$ADB_FALSO/chamadas.log`.

Aparelhos de exemplo em `testes/aparelhos/`: `mistick` (Xiaomi, Android 9, sdk 28, com bloat da Xiaomi e do Google, `mitv.service`, um app de controle com `TV_INPUT_BUTTON`, Prisma como home e uma home de fábrica) e `philco` (marca sem lista própria, com dois apps de fábrica desconhecidos, `com.homwee.*` e um `com.mediatek.*`).

---

### Task 1: Base: comum.sh, ADB falso e rodador de testes

**Files:**
- Create: `.gitattributes`, `.gitignore`, `LICENSE`, `scripts/comum.sh`, `testes/rodar.sh`, `testes/ajuda.sh`, `testes/adb-falso`, `testes/aparelhos/mistick/*`, `testes/aparelhos/philco/*`, `testes/t_comum.sh`

**Interfaces:**
- Produces (`scripts/comum.sh`, sempre usado com `source`):
  - `RAIZ` (pasta do repositório), `LISTAS=$RAIZ/listas`, `ESTADO=${ESTADO_DIR:-$RAIZ/estado}`
  - `tv_endereco` → imprime `${TV}`, senão o conteúdo de `$ESTADO/atual`; sem nenhum, `PARE` e saída 1
  - `adb_tv <args...>` → `${ADB:-adb} -s "$(tv_endereco)" shell <args>` com `tr -d '\r'`; devolve o código do adb
  - `ok <texto>`, `aviso <texto>`, `pare <texto>` (este sai com 1), `dado <chave> <valor>`
  - `lista_linha <pacote>` → imprime `tipo|motivo|fonte` da primeira linha exata em `listas/*.txt` (ou nada)
  - `lista_tipo <pacote>` → `desativar`, `opcional`, `protegido` ou vazio. Se o pacote for `protegido` em qualquer lista, devolve `protegido`
  - `serie_atual` → `ro.serialno` do aparelho
  - `pasta_estado` → `$ESTADO/<série>` (cria se não existir)
- Produces (`testes/ajuda.sh`): `espera_igual <esperado> <obtido> <nome>`, `espera_contem <texto> <trecho> <nome>`, `espera_nao_contem`, `espera_codigo <n> <cmd...>`, `aparelho <nome>` (copia `testes/aparelhos/<nome>` para uma pasta temporária, exporta `ADB_FALSO`, `ADB=testes/adb-falso`, `TV=falso:5555`, `ESTADO_DIR` temporário, `LISTAS` apontando para `testes/listas-exemplo` quando `LISTAS_EXEMPLO=1`)

- [ ] **Step 1: Write the failing tests** em `testes/t_comum.sh`:

```bash
teste_lista_tipo()      { aparelho mistick; espera_igual "desativar" "$(lista_tipo com.miui.tv.analytics)" "bloat Xiaomi"; }
teste_protegido_vence() { aparelho mistick; espera_igual "protegido" "$(lista_tipo mitv.service)" "protegido"; }
teste_nome_exato()      { aparelho mistick; espera_igual "protegido" "$(lista_tipo com.tcl.tv)"; espera_igual "" "$(lista_tipo com.tcl.tvinputx)"; }
teste_lista_com_crlf()  { # lista temporária salva com \r\n
  LISTAS=$(mktemp -d); printf 'com.ex.app | desativar | teste | fonte\r\n' > "$LISTAS/x.txt"
  espera_igual "desativar" "$(lista_tipo com.ex.app)"; }
teste_sem_tv()          { unset TV; ESTADO_DIR=$(mktemp -d); espera_codigo 1 tv_endereco; }
teste_pasta_estado()    { aparelho mistick; espera_igual "$ESTADO_DIR/MISTICK001" "$(pasta_estado)"; }
```

- [ ] **Step 2: Run** `bash testes/rodar.sh t_comum` → Expected: FAIL (`lista_tipo: command not found`)
- [ ] **Step 3: Implement** `scripts/comum.sh`, `testes/adb-falso` (tabela acima), `testes/ajuda.sh`, `testes/rodar.sh` (roda `testes/t_*.sh` ou o nome dado, carrega `ajuda.sh` e `comum.sh`, chama cada função `teste_*`, mostra `n de m testes passaram`, sai 1 se algum falhar) e os dois aparelhos de exemplo. `.gitattributes`: `* text=auto eol=lf`. `.gitignore`: `estado/`. LICENSE MIT com `lora-dev-2`.
- [ ] **Step 4: Run** `bash testes/rodar.sh t_comum` → Expected: `6 de 6 testes passaram`
- [ ] **Step 5: Commit** `git add .gitattributes .gitignore LICENSE scripts/comum.sh testes/` → `feat: base dos scripts e ADB falso para testes`

### Task 2: Listas por marca

**Files:**
- Create: `listas/*.txt` (estrutura de arquivos acima), `NOTICE`, `testes/t_listas.sh`

**Interfaces:**
- Consumes: `lista_tipo`, `lista_linha` (Task 1)
- Produces: as listas no formato `pacote | tipo | motivo | fonte`

Conteúdo:
- **Do README (versão 41fe4e0), fonte "testado: TCL" / "testado: Mi TV Stick":**
  - os `desativar`;
  - `com.google.android.katniss`, `com.google.android.marvin.talkback`, `com.google.android.youtube.tvmusic`, `com.google.android.play.games`, `com.google.android.videos` e `com.amazon.amazonvideo.livingroom` como `opcional`;
  - os protegidos.
- **Do Free My TV (`HomeMode.java` `0e33f168b82f`), fonte "Free My TV":** DEBLOAT → `desativar` (menos o `HTC_HOME`, que é tela inicial e fica fora), ASSISTANT → `opcional`, PROTECTED → `protegido`. Cada pacote vai na lista da marca do comentário dele; o que é Google vai em `google.txt`.
- O motivo é escrito em português simples (ex.: "estatísticas da Xiaomi", "demonstração de loja").

- [ ] **Step 1: Write the failing tests** em `testes/t_listas.sh`:

```bash
teste_formato()          # toda linha não comentada tem 4 campos, tipo ∈ {desativar,opcional,protegido}, pacote casa ^[a-zA-Z][a-zA-Z0-9_.]*$
teste_sem_conflito()     # nenhum pacote aparece como protegido numa lista e desativar/opcional em outra
teste_sem_repetido()     # nenhum pacote repetido dentro da mesma lista
teste_casos_conhecidos() { espera_igual protegido "$(lista_tipo com.xiaomi.android.tvsetup.partnercustomizer)"
                           espera_igual desativar "$(lista_tipo com.miui.tv.analytics)"
                           espera_igual opcional  "$(lista_tipo com.google.android.katniss)"
                           espera_igual desativar "$(lista_tipo tv.anoki.acr.anokiacroptin)"
                           espera_igual protegido "$(lista_tipo com.tcl.channelplus)"; }
teste_minimos()          # google.txt, tcl.txt, xiaomi.txt existem; total de protegidos ≥ 150; total de desativar ≥ 30
```

- [ ] **Step 2: Run** `bash testes/rodar.sh t_listas` → Expected: FAIL (as listas não existem)
- [ ] **Step 3: Write the lists** e o `NOTICE` (MIT do Free My TV com URL e versão; Inter não se aplica aqui)
- [ ] **Step 4: Run** `bash testes/rodar.sh` → Expected: todos passam
- [ ] **Step 5: Commit** → `feat: listas por marca (testadas + Free My TV)`

### Task 3: Guarda de proteção

**Files:**
- Create: `scripts/guarda.sh`, `testes/t_guarda.sh`

**Interfaces:**
- Consumes: `adb_tv`, `lista_tipo` (Task 1)
- Produces:
  - `guarda_carregar` → lê uma vez do aparelho: as homes, o teclado (`settings get secure default_input_method`) e a acessibilidade ligada (`settings get secure enabled_accessibility_services`). Guarda em variáveis.
  - `guarda_motivo <pacote> <modo>`, em que `modo` é `lista` ou `nao-testado` → imprime o motivo em português se o pacote for **recusado**; não imprime nada se ele puder ser desativado. Regras na ordem do design §5.2:
    - 1 a 8 sempre recusam;
    - 9 e 10 recusam no modo `nao-testado`;
    - no modo `lista`, 9 e 10 só recusam se `lista_tipo` não for `desativar`/`opcional`.

Valores fixos (do design):

```bash
NUCLEO='^(android|com\.android\.(systemui|shell|phone|settings|tv\.settings|bluetooth)|com\.(google\.)?android\.(permissioncontroller|packageinstaller|ext\.services|ext\.shared|modulemetadata)|com\.google\.android\.overlay\.modules.*|com\.android\.providers\..*)$'
FABRICA='^(.*\.)?(factory|factorymenu|facmenu|fac|hkcfac|testpq)(\..*)?$'
PALAVRAS='bluetooth|wifi|audio|cec|hdmi|tvinput|inputmethod|remote|rcu|autopair|pair|keyboard|ime|ota|update|setupwizard|setupwraith'
CHIP='^com\.(mediatek|amlogic|droidlogic|realtek|mstar|hisilicon|rockchip|softwinner|allwinner)\.'
# regra 5: no dumpsys, entre "requested permissions:" e "install permissions:|runtime permissions:|User 0:", aparece TV_INPUT_HARDWARE; ou em qualquer lugar TV_INPUT_BUTTON|CONNECT_INPUT|AddAccessory. Sem a linha "Package [<pacote>]" no dumpsys = não deu para conferir = recusa.
# regra 9: PALAVRAS é procurada nos pedaços do nome separados por "." (ex.: "ime" não recusa "com.anime.player"; "pair" recusa "com.express.bt.autopair" pela palavra "autopair").
```

- [ ] **Step 1: Write the failing tests** em `testes/t_guarda.sh` (aparelho `mistick`; cada teste confere que o motivo **não** é vazio, ou que **é** vazio):

```bash
teste_protegido_lista()      # mitv.service, lista → recusa
teste_nucleo()               # com.android.providers.media e com.google.android.packageinstaller → recusa
teste_fabrica()              # com.tcl.factory.view e mediatek.factorymenu.ui → recusa
teste_amazon()               # com.amazon.tv.launcher → recusa, mesmo no modo lista
teste_entrada_tv()           # pacote com TV_INPUT_BUTTON no dumpsys → recusa
teste_sem_dumpsys()          # pacote sem arquivo em dumpsys/ → recusa ("não deu para conferir")
teste_tela_inicial()         # qualquer pacote de homes.txt → recusa
teste_teclado_e_acessib()    # pacote do teclado atual e da acessibilidade ligada → recusa
teste_gms()                  # com.google.android.gms → recusa
teste_palavra_nao_testado()  # com.homwee.remotehelper, nao-testado → recusa; com.anime.player → libera
teste_chip_nao_testado()     # com.mediatek.foo, nao-testado → recusa
teste_chip_em_lista()        # com.mediatek.tv.retaildemo (desativar na lista), lista → libera
teste_lista_nao_vence_1a8()  # pacote que é desativar numa lista de teste mas casa FABRICA → recusa
teste_bloat_liberado()       # com.miui.tv.analytics, lista → libera (motivo vazio)
```

- [ ] **Step 2: Run** `bash testes/rodar.sh t_guarda` → Expected: FAIL
- [ ] **Step 3: Implement** `scripts/guarda.sh`
- [ ] **Step 4: Run** `bash testes/rodar.sh` → Expected: todos passam
- [ ] **Step 5: Commit** → `feat: guarda de proteção (regras 1 a 10)`

### Task 4: Conectar e detectar

**Files:**
- Create: `scripts/conectar.sh`, `scripts/detectar.sh`, `testes/t_detectar.sh`
- Modify: `scripts/comum.sh` (adiciona `fuso_equivalente`)

**Interfaces:**
- Produces:
  - `conectar.sh <ip[:porta]>`:
    - chama `adb connect` (porta padrão 5555) e espera até 60 s por `get-state` = `device`;
    - salva o endereço em `$ESTADO/atual`;
    - imprime `OK Conectado` + `dado serie ...`;
    - se não conectar, PARE com o motivo provável: depuração desligada, rede diferente ou "aceite na TV".
  - `detectar.sh` → `dado` para `marca modelo android sdk serie ram_mb livre_mb tela_inicial teclado fuso diferenca_hora_s animacoes entradas_tv`. Regras:
    - `animacoes` sai como `janela,transicao,animador`;
    - `diferenca_hora_s` = hora da TV − hora do PC;
    - `livre_mb` vem de `MemAvailable`;
    - `entradas_tv` = número de linhas de entrada em `dumpsys tv_input`;
    - se a marca for Amazon, `AVISO` (Fire TV fora do escopo);
    - se `fuso_equivalente "$fuso"` devolver algo e |diferença| estiver entre 3300 e 3900 s, `dado fuso_sugerido <zona>`.
  - `fuso_equivalente <zona>` → `America/Sao_Paulo`→`America/Recife`, `America/Campo_Grande`→`America/Manaus`, `America/Cuiaba`→`America/Manaus`, `America/Araguaina`→`America/Recife`; outros → vazio.

- [ ] **Step 1: Write the failing tests**:

```bash
teste_detectar_mistick()  { aparelho mistick; s=$(bash scripts/detectar.sh)
                            espera_contem "$s" "marca=Xiaomi"; espera_contem "$s" "sdk=28"; espera_contem "$s" "livre_mb=210"; }
teste_fuso_sugerido()     # mistick com persist.sys.timezone=America/Sao_Paulo e relogio = PC+3600 → contém "fuso_sugerido=America/Recife"
teste_fuso_certo()        # relogio = hora do PC → não contém "fuso_sugerido"
teste_saida_com_cr()      { aparelho mistick; ADB_FALSO_CRLF=1 s=$(bash scripts/detectar.sh); espera_nao_contem "$s" $'\r'; espera_contem "$s" "sdk=28"; }
teste_conectar_salva()    # conectar.sh 192.168.0.10 → $ESTADO_DIR/atual contém "192.168.0.10:5555"
teste_conectar_fora()     # com o arquivo "fora" → código 1 e "PARE"
```

- [ ] **Step 2: Run** `bash testes/rodar.sh t_detectar` → Expected: FAIL
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run** `bash testes/rodar.sh` → Expected: todos passam
- [ ] **Step 5: Commit** → `feat: conectar e detectar o aparelho`

### Task 5: Planejar (não muda nada)

**Files:**
- Create: `scripts/planejar.sh`, `testes/t_planejar.sh`

**Interfaces:**
- Consumes: `guarda_carregar`, `guarda_motivo`, `lista_linha`
- Produces: `planejar.sh` imprime uma linha por pacote **ativado**: `grupo|pacote|motivo-ou-rótulo`, em que grupo é `recomendado`, `opcional`, `nao-testado` ou `protegido`. No fim imprime `dado total_<grupo> N`. O rótulo do "não testado" é o nome da pasta do APK (`pm path`: `/system/priv-app/MiTVPromo/MiTVPromo.apk` → `MiTVPromo`). Regras:
  - pacote de lista `desativar`/`opcional` que a guarda (modo `lista`) recusa → vai para `protegido`, com o motivo da guarda;
  - "não testado" = pacote de sistema ativado, fora das listas, que passa na guarda modo `nao-testado` e não começa com `com.android.` nem `com.google.android.`;
  - apps da pessoa (`-3`) nunca aparecem;
  - nada muda no aparelho (o log do ADB falso não tem `disable` nem `enable` nem `put`).

- [ ] **Step 1: Write the failing tests** (aparelhos `mistick` e `philco`):

```bash
teste_grupos_mistick()     # contém "recomendado|com.miui.tv.analytics|", "opcional|com.google.android.katniss|", "protegido|mitv.service|"
teste_desativado_some()    # pacote já em desativados.txt não aparece
teste_nao_testado_philco() # contém "nao-testado|com.homwee.promoapp|PromoApp"; não contém com.mediatek.algo como nao-testado
teste_google_fora()        # com.google.android.youtube.tv (fora das listas) não aparece como nao-testado
teste_usuario_fora()       # pacote de usuario.txt nunca aparece
teste_nao_muda_nada()      # chamadas.log sem "disable-user", "pm enable", "settings put"
```

- [ ] **Step 2: Run** → Expected: FAIL
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run** `bash testes/rodar.sh` → Expected: todos passam
- [ ] **Step 5: Commit** → `feat: planejar (quatro grupos, sem mudar nada)`

### Task 6: Aplicar

**Files:**
- Create: `scripts/aplicar.sh`, `testes/t_aplicar.sh`

**Interfaces:**
- Consumes: `pasta_estado`, `guarda_*`, `lista_tipo`
- Produces:
  - `aplicar.sh <itens...>`, em que cada item é `pacote` (precisa estar numa lista como `desativar` ou `opcional`) ou `nao-testado:pacote`. No máximo 5 `nao-testado:` por chamada (design §5.5); com mais, PARE antes de mexer.
  - Na primeira vez no aparelho, escreve `antes.txt`:
    - `desativado|<pacote>` para cada desativado;
    - `ajuste|global|window_animation_scale|<v>`, e o mesmo para `transition_animation_scale` e `animator_duration_scale`;
    - `fuso|<zona>`;
    - `entradas_tv|<n>`;
    - `livre_mb|<n>`.
    - Se `antes.txt` já existe, não toca nele.
  - Para cada item: guarda (modo `lista` ou `nao-testado`). Se recusar, `AVISO` e segue para o próximo. Senão, `pm disable-user --user 0`:
    - sucesso → anota `<AAAA-MM-DD HH:MM>|desativou|<pacote>|<tipo>` em `mudancas.txt` (tipo `lista`, `opcional` ou `nao-testado`);
    - falha → PARE na hora (código 1), sem anotar.
  - Fim: `dado desativados N`.

- [ ] **Step 1: Write the failing tests**:

```bash
teste_aplica_e_anota()        # aplicar com.miui.tv.analytics → em desativados.txt e em mudancas.txt com "|desativou|com.miui.tv.analytics|lista"
teste_antes_uma_vez()         # aplica duas vezes; antes.txt igual depois da segunda (cmp)
teste_recusa_protegido()      # aplicar mitv.service → "AVISO", não está em desativados.txt
teste_fora_da_lista()         # aplicar com.homwee.promoapp (sem nao-testado:) → AVISO e não desativa; com nao-testado: → desativa com tipo nao-testado
teste_limite_5()              # 6 itens nao-testado: → código 1, nada desativado
teste_falha_no_meio()         # falhar contém o 2º pacote → código 1; 1º anotado, 2º e 3º não
teste_ip_novo_mesmo_aparelho() # aplica com TV=falso:5555, depois TV=outro:5555 (mesma série) → mesma pasta, antes.txt intacto
```

- [ ] **Step 2: Run** → Expected: FAIL
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run** `bash testes/rodar.sh` → Expected: todos passam
- [ ] **Step 5: Commit** → `feat: aplicar com guarda, foto do estado e registro`

### Task 7: Ajustes (animações e fuso)

**Files:**
- Create: `scripts/ajustes.sh`, `testes/t_ajustes.sh`

**Interfaces:**
- Consumes: `pasta_estado`, `fuso_equivalente`; garante o `antes.txt` (mesma função da Task 6; se precisar, mova a escrita do `antes.txt` para `comum.sh` como `estado_garantir_antes`)
- Produces:
  - `ajustes.sh animacoes <0|0.5|1>`:
    - aceita só esses valores;
    - grava as três escalas globais;
    - anota `…|ajuste|global|<chave>|<antes>|<depois>`.
  - `ajustes.sh fuso <zona>`:
    - só no sdk 28: `service call alarm 3 s16 <zona>`, confere `persist.sys.timezone` e anota `…|fuso|<antes>|<depois>`;
    - em outro sdk: `AVISO` dizendo para trocar no menu da TV (Configurações → Data e hora), código 0, sem mudar nada.

- [ ] **Step 1: Write the failing tests**:

```bash
teste_animacoes()        # ajustes.sh animacoes 0.5 → settings.txt com as três em 0.5; mudancas com "|ajuste|global|window_animation_scale|1.0|0.5"
teste_animacao_invalida() # animacoes 3 → código 2, nada muda
teste_fuso_sdk28()       # fuso America/Recife → persist.sys.timezone=America/Recife; mudancas com "|fuso|America/Sao_Paulo|America/Recife"
teste_fuso_outro_sdk()   # sdk 30 → AVISO, timezone igual
```

- [ ] **Step 2–4:** run FAIL → implement → run `bash testes/rodar.sh` todos passam
- [ ] **Step 5: Commit** → `feat: ajustes de animação e fuso`

### Task 8: Reverter

**Files:**
- Create: `scripts/reverter.sh`, `testes/t_reverter.sh`

**Interfaces:**
- Consumes: `antes.txt`, `mudancas.txt`
- Produces:
  - `reverter.sh` (tudo) ou `reverter.sh <pacote...>`:
    - reativa (`pm enable`) os pacotes com `desativou` em `mudancas.txt` que ainda estão desativados e que **não** estão como `desativado|` no `antes.txt`;
    - anota `…|reativou|<pacote>`;
    - sem argumentos, também devolve os ajustes e o fuso para o valor "antes" das mudanças anotadas.
  - Nunca reativa nada que não esteja em `mudancas.txt`.

- [ ] **Step 1: Write the failing tests**:

```bash
teste_reverte_tudo()         # aplica 2 pacotes + animações 0.5, reverte → os 2 ativados, animações 1.0
teste_reverte_um()           # reverter.sh com.miui.tv.analytics → só ele volta
teste_nao_reativa_fabrica()  # pacote já desativado antes (em antes.txt) continua desativado após reverter
teste_sem_estado()           # aparelho sem estado → "AVISO Nada para desfazer", código 0
```

- [ ] **Step 2–4:** run FAIL → implement → run `bash testes/rodar.sh` todos passam
- [ ] **Step 5: Commit** → `feat: reverter só o que o otimizador mudou`

### Task 9: Verificar e reiniciar

**Files:**
- Create: `scripts/verificar.sh`, `scripts/reiniciar.sh`, `testes/t_verificar.sh`

**Interfaces:**
- Produces:
  - `verificar.sh`:
    - `dado livre_antes_mb N`, `dado livre_agora_mb N`, `dado ganho_mb N` (do `antes.txt` e agora);
    - `OK`/`PARE` para três conferências:
      - a tela inicial padrão ainda existe e está ativada;
      - nenhum pacote desativado agora é recusado pelas regras 1 a 8 da guarda;
      - o número de entradas de TV é igual ao do `antes.txt`.
    - Código 1 se alguma der PARE.
  - `reiniciar.sh`:
    - `reboot`;
    - espera até 180 s por `get-state` = `device` e `sys.boot_completed` = 1;
    - `OK A TV ligou de novo` ou `PARE` com os passos de recuperação do design §5.5.

- [ ] **Step 1: Write the failing tests**:

```bash
teste_ganho()               # antes livre 210, meminfo agora 390 → "ganho_mb=180"
teste_protegido_desligado() # desativados.txt contém mitv.service → PARE, código 1
teste_entradas_sumiram()    # entradas.txt com 1 linha a menos → PARE
teste_reiniciar_volta()     # ADB falso responde boot_completed=1 → OK
teste_reiniciar_nao_volta() # arquivo "fora" criado no reboot → PARE com "ligar de novo da tomada"
```

(No teste, o tempo de espera do `reiniciar.sh` vem de `ESPERA_S`, para não esperar 180 s.)

- [ ] **Step 2–4:** run FAIL → implement → run `bash testes/rodar.sh` todos passam
- [ ] **Step 5: Commit** → `feat: verificar e reiniciar conferindo`

### Task 10: Roteiro do Claude, README e conferência dos documentos

**Files:**
- Create: `CLAUDE.md`, `testes/t_docs.sh`
- Modify: `README.md` (vira o "como começar" para humanos; mantém as tabelas de "Testado à mão", créditos e licença)

**Interfaces:**
- Consumes: todos os scripts (nomes e argumentos das Tasks 4 a 9)

O `CLAUDE.md` segue o design §5.6 ao pé da letra, com:
- os 11 passos;
- a lista do que nunca fazer;
- o texto de recuperação de §5.5;
- como apresentar cada grupo:
  - recomendados resumidos por categoria, com um "sim";
  - opcionais um por um, dizendo o que deixa de funcionar;
  - não testados um por um, depois de pesquisar, recomendando deixar quando houver dúvida.

O README começa com: "Abra esta pasta no Claude (Claude Code) e diga: **otimiza minha TV**."

- [ ] **Step 1: Write the failing tests** em `testes/t_docs.sh`:

```bash
teste_scripts_citados_existem() # todo "scripts/<nome>.sh" citado no CLAUDE.md e no README existe
teste_sem_dados_pessoais()      # nenhum arquivo versionado tem IP de casa (fora o exemplo) nem e-mail pessoal
teste_claude_tem_nunca()        # CLAUDE.md contém "desinstalar" e "pm clear" na seção do que nunca fazer
```

- [ ] **Step 2–4:** run FAIL → write → run `bash testes/rodar.sh` todos passam
- [ ] **Step 5: Commit** → `docs: roteiro do Claude e README`

### Task 11: Teste no Mi TV Stick de verdade

**Files:** nenhum novo (achados viram correções nas tarefas anteriores, com teste)

- [ ] **Step 1:** `bash scripts/conectar.sh <IP do stick>`, `bash scripts/detectar.sh`, `bash scripts/planejar.sh`, `bash scripts/verificar.sh` → Expected: rodam sem erro e sem mudar nada. `planejar` mostra pouco ou nenhum recomendado (o stick já foi otimizado à mão).
- [ ] **Step 2: Pergunta ao usuário** antes de mexer: escolher um item `opcional` ou `recomendado` ainda ativo e inofensivo → `aplicar.sh <item>` → `reiniciar.sh` → `verificar.sh` → `reverter.sh <item>` → conferir que ele voltou a ficar ativado como antes.
- [ ] **Step 3:** os arquivos de `estado/` do stick ficam só no PC (fora do git). Conferir com `git status`.
- [ ] **Step 4: Commit** das correções, se houver.

### Task 12: Publicar

- [ ] **Step 1:** `bash testes/rodar.sh` → todos passam
- [ ] **Step 2: Perguntar ao usuário** antes de levar `fase-2` para a `main` e subir para `lora-dev-2/prisma-otimizador`
- [ ] **Step 3:** merge `--ff-only`, push e conferir a página do repositório
