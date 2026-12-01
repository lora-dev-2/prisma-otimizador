# Prisma Otimizador: desenho

Data: 2026-11-30. Fase 2 do projeto [Prisma](https://github.com/lora-dev-2/prisma) (o desenho geral está em `prisma/docs/design.md`).

## 1. Para que serve e por quê

Cada pessoa (família e amigos do autor) otimiza **a própria** Android TV ou Google TV **conversando com o seu Claude** (Claude Code, no app de desktop ou no terminal). A pessoa geralmente é leiga: não sabe o que é ADB nem nome de pacote. Quem opera os comandos é o Claude; a pessoa só responde e confirma.

As TVs e os aparelhos são fracos (o caso típico é 1 a 1,5 GB de RAM com Android 9). Os apps de fábrica (propaganda, estatísticas, lojas paralelas, demos de loja, recomendações) gastam memória e deixam tudo lento. Feito à mão em dois aparelhos, o resultado foi:

| Aparelho | Memória livre antes | Depois |
|---|---|---|
| TV TCL (1,4 GB) | ~515 MB | ~700 MB |
| Mi TV Stick (1 GB) | ~210 MB | ~390 MB |

O otimizador transforma isso num kit que o Claude de qualquer pessoa usa com segurança, em qualquer marca.

## 2. Objetivos, não-objetivos e o que seria um fracasso

**Objetivos**
- Liberar memória e deixar a TV mais leve, explicando tudo em português simples.
- Funcionar em qualquer marca de Android TV ou Google TV, aproveitando as listas testadas (nossas e do Free My TV).
- Em marca ou app que ninguém testou, o Claude pode sugerir mais apps, marcados como **"não testado"** e confirmados **um por um** (decisão do usuário: opção B).
- Tudo reversível: um comando desfaz tudo ou só um app.
- Corrigir o horário errado em uma hora (bug do horário de verão em Android antigo) e reduzir as animações.

**Não-objetivos (fora desta fase)**
- Desinstalar apps, usar root ou trocar o sistema.
- Fire TV (a Amazon trava quase tudo; só detectar e avisar), webOS e Tizen.
- Otimização contínua ou automática na própria TV (isso é a Prisma Max, fase 3).
- Instalar a Prisma: o roteiro só termina oferecendo o link dela.

**Fracassos, mesmo que "funcione"**
- A TV não ligar mais, entrar em reset de fábrica ou ficar sem tela inicial.
- Perder imagem das entradas HDMI, o controle remoto, o som ou o Wi-Fi.
- O "desfazer" reativar coisas que a fábrica deixou desligadas de propósito.
- Mexer em algo sem a pessoa ter visto e aprovado.
- O Claude dar instruções técnicas que a pessoa não entende.

## 3. Restrições

- Roda onde o Claude Code roda: Windows (com o Git Bash, que já vem com o Claude Code), Mac e Linux.
- Dependência externa: só o **ADB** (platform-tools). Nada de Python, Node ou jq. Só Bash e as ferramentas comuns (`grep`, `sed`, `awk`, `sort`), também presentes no Git Bash.
- A TV fica na mesma rede; a conexão é ADB por Wi-Fi (porta 5555) e a pessoa aceita "Permitir depuração" na tela.
- Repositório público: nada de dados pessoais (IP, nome de rede, e-mail) nos arquivos versionados.
- Licença MIT; as listas vindas do Free My TV ficam creditadas.

## 4. Abordagens consideradas

1. **Scripts em Bash + listas em texto + instruções para o Claude** (escolhida pelo usuário). Funciona para qualquer amigo, em qualquer sistema, sem instalar nada além do ADB.
2. Scripts em PowerShell, como os da Prisma. Fica tudo consistente, mas quem tem Mac precisaria instalar o PowerShell.
3. Só instruções e listas, com o Claude digitando os comandos do ADB direto. É o mais simples, mas a segurança dependeria só do Claude seguir o texto à risca. Descartada.

**Decisão importante:** a segurança fica **nos scripts**, não só nas instruções. Mesmo que o Claude erre, o script recusa desativar algo protegido e recusa aplicar sem antes ter guardado o estado para desfazer.

## 5. As peças

```
prisma-otimizador/
  CLAUDE.md            roteiro para o Claude (o Claude Code lê sozinho ao abrir a pasta)
  README.md            para humanos: o que é, como começar ("abra esta pasta no Claude e diga: otimiza minha TV")
  listas/              uma lista por marca, mais google.txt (apps do Google comuns a todas)
  scripts/             conectar, detectar, planejar, aplicar, ajustes, reverter, verificar, e as funções comuns
  testes/              testes com um ADB de mentira
  estado/              (fora do git) o que foi mudado em cada aparelho, para desfazer
  NOTICE, LICENSE
```

### 5.1 Listas por marca (`listas/*.txt`)

Uma linha por app, em texto simples:

```
# pacote | tipo | motivo (em português simples) | fonte
com.miui.tv.analytics | desativar | estatísticas da Xiaomi | testado: Mi TV Stick
com.google.android.katniss | opcional | assistente de voz (o botão do microfone para de funcionar) | testado: TCL, Mi TV Stick
com.xiaomi.android.tvsetup.partnercustomizer | protegido | desativar pode causar reset de fábrica | Free My TV
```

- `desativar`: recomendado para todo mundo. O Claude mostra a lista e pede um "sim" para o grupo.
- `opcional`: depende do uso. O Claude explica e pergunta um por um (assistente de voz, leitor de tela, YouTube Music, Play Games, filmes do Google).
- `protegido`: nunca desativa. Os protegidos de **todas** as marcas valem sempre, porque um pacote pode aparecer em aparelho de outra marca (placas MediaTek são usadas por várias).

Ponto de partida:
- **As listas testadas à mão:** TCL e Mi Stick, na seção "Testado à mão até agora" do `README.md` deste repositório (versão 41fe4e0).
- **As listas do Free My TV:** https://github.com/simbasjungles/free-my-tv, arquivo `app/src/io/freemytv/HomeMode.java`, versão `0e33f168b82f` (MIT). DEBLOAT vira `desativar`, ASSISTANT vira `opcional` e PROTECTED vira `protegido`. A coluna fonte diz "Free My TV".

Quem usar e descobrir algo novo pode acrescentar linhas.

**Como uma lista vale num aparelho** *(decisão de quem desenhou, após a revisão)*:
- A combinação é **pelo nome do pacote**, em qualquer marca. Nomes de pacote são do fabricante do app, então o mesmo pacote numa TV de outra marca é o mesmo app. Uma linha `desativar` vale como recomendada onde o pacote estiver instalado.
- A marca detectada (`ro.product.manufacturer` e `ro.product.brand`) só serve para contar à pessoa qual aparelho é e para avisar quando nenhuma lista é da marca dela. Não muda as regras.

### 5.2 Regras de proteção automáticas (a "guarda")

Antes de **cada** desativação, o script recusa o pacote se ele for:

1. Protegido em qualquer lista.
2. Uma peça do próprio Android: `android`, `com.android.systemui`, `com.android.shell`, `com.android.phone`, `com.android.settings`, `com.android.tv.settings`, o controlador de permissões, o instalador de pacotes, `com.android.providers.*`, `com.google.android.overlay.modules*`, `ext.services`, `ext.shared` e `modulemetadata` (regra do Free My TV, que veio de um aparelho que não ligou mais).
3. Um menu de fábrica ou de serviço: nome com `factory`, `factorymenu`, `facmenu`, `fac`, `hkcfac` ou `testpq` como parte.
4. Qualquer coisa `com.amazon.*`.
5. Um app que a TV usa para as entradas ou o controle: o pacote pede `TV_INPUT_HARDWARE`, `TV_INPUT_BUTTON` ou `CONNECT_INPUT`, ou menciona `AddAccessory` (lido de `dumpsys package`). Se não der para conferir, **não** desativa.
6. **Qualquer tela inicial** (todo pacote com uma tela `HOME`, inclusive a de fábrica e a tela preta de reserva do sistema). Nesta fase o otimizador nunca desativa tela inicial: trocar a tela inicial é trabalho do instalador da Prisma. *(Decisão de quem desenhou, após a revisão.)*
7. O teclado em uso, ou um serviço de acessibilidade ligado (leitor de tela em uso, Prisma, etc.).
8. Google Play Services (`com.google.android.gms`), `gsf`, Play Store e WebView (já estão nos protegidos do Free My TV).
9. **Peças de rede, som, controle e imagem**, por nome. A guarda recusa pacotes cujo nome contenha: `bluetooth`, `wifi`, `audio`, `cec`, `hdmi`, `tvinput`, `inputmethod`, `remote`, `rcu`, `autopair`, `pair`, `keyboard`, `ime`, `ota`, `update`, `setupwizard` ou `setupwraith`. Também recusa `com.android.bluetooth`. *(Decisão de quem desenhou, após a revisão.)*
10. **Pacotes do fabricante do chip** (`com.mediatek.*`, `com.amlogic.*`, `com.droidlogic.*`, `com.realtek.*`, `com.mstar.*`, `com.hisilicon.*`, `com.rockchip.*`, `com.softwinner.*`, `com.allwinner.*`). Eles só podem ser desativados se estiverem numa lista como `desativar` ou `opcional` (ex.: `com.mediatek.tv.retaildemo`, a demo de loja). **Nunca** como "não testado". *(Decisão de quem desenhou, após a revisão.)*

Ordem de força: as regras 1 a 8 valem sempre, nem uma lista passa por cima delas. As regras 9 e 10 bloqueiam qualquer "não testado". Nas regras 9 e 10, uma linha `desativar`/`opcional` de uma lista pode liberar o pacote, desde que ele não caia em nenhuma das regras 1 a 8.

A guarda vale também para os itens "não testados". Ela é a mesma função nos scripts de planejar e de aplicar, e tem testes próprios.

### 5.3 Scripts (`scripts/`)

Todos respondem em linhas fáceis para o Claude ler: `OK ...`, `AVISO ...`, `PARE ...` (motivo em português) e dados no formato `chave=valor`. O Claude resume para a pessoa; ela nunca precisa ler a saída crua.

- `conectar.sh <ip>`: conecta e espera a pessoa aceitar na TV. Explica o que fazer se não conectar (depuração desligada, rede diferente).
- `detectar.sh`: marca, modelo, versão do Android, RAM total, memória livre, tela inicial atual, teclado, fuso horário, diferença entre a hora da TV e a do PC, escalas de animação.
- `planejar.sh`: **não muda nada**. Cruza os apps instalados e ativados com as listas e a guarda e devolve quatro grupos:
  - recomendados;
  - opcionais;
  - **outros apps de fábrica ativados que nenhuma lista conhece** (candidatos a "não testado", com o rótulo do app para o Claude pesquisar);
  - protegidos encontrados (só informativo).

  Os candidatos a "não testado" são os pacotes **de sistema ativados** (`pm list packages -s -e`) que não estão em nenhuma lista e passam pela guarda inteira (regras 1 a 10). Também ficam de fora `com.android.*` e `com.google.android.*` que não estejam nas listas, porque são do Android e do Google, não do fabricante. Apps que a própria pessoa instalou nunca entram. Na prática sobram só os apps do fabricante da TV, normalmente algumas dezenas. *(Decisão de quem desenhou, após a revisão.)*
- `aplicar.sh <pacotes...>`: na primeira vez em cada aparelho, guarda a foto do estado anterior (o que já estava desativado e os ajustes de sistema). Depois só **desativa** (`pm disable-user --user 0`). Passa cada pacote pela guarda e anota em `estado/` o que mudou, com o tipo (lista, opcional ou não testado). Pacotes fora das listas só passam com uma marcação explícita de "não testado" para aquele pacote.
- `ajustes.sh`:
  - **Animações:** recomendado 0,5. Em aparelho de 1 GB, o Claude oferece 0 (mais rápido, sem transições).
  - **Fuso:** se a TV estiver com uma hora de diferença e o fuso tiver horário de verão antigo (ex.: `America/Sao_Paulo` em Android 9), propõe o fuso equivalente sem horário de verão (ex.: `America/Bahia` para -3).
  - O valor anterior fica guardado para desfazer.
- `reverter.sh [pacote]`: reativa só o que o otimizador desativou (tudo ou um app) e devolve os ajustes. Nunca reativa o que já estava desativado de fábrica.
- `verificar.sh`: memória livre agora contra antes, tela inicial funcionando, nenhum protegido desativado, entradas de TV ainda listadas.

### 5.4 Estado (`estado/<aparelho>/`, fora do git)

O estado fica identificado pelo **número de série** do aparelho, não pelo IP, que muda. Tem dois arquivos:
- `antes.txt`: escrito só na primeira vez, nunca sobrescrito.
- `mudancas.txt`: vai sendo acrescentado.

Rodar de novo não estraga o caminho de volta (mesma lição já aplicada no `instalar.ps1` da Prisma).

**Aparelhos já otimizados à mão** (como o Mi TV Stick do autor) *(decisão de quem desenhou, após a revisão)*: o `antes.txt` registra o que já estava desativado, e o otimizador não reativa essas coisas. Para desfazer o que foi feito à mão, continuam valendo os scripts antigos (`reverter-mi-stick.ps1`, `reverter-otimizacao-tv.ps1`). A memória "antes" nesses aparelhos é medida depois da limpeza manual, e o Claude avisa isso ao mostrar o resultado.

### 5.5 Por partes, para não travar a TV *(decisão de quem desenhou, após a revisão)*

1. Primeiro os **recomendados e os opcionais aprovados**.
2. Reiniciar a TV e conferir que ela liga, volta a aparecer no ADB e a tela inicial abre.
3. Depois os **não testados**, em levas de no máximo 5, reiniciando e conferindo depois de cada leva.

Se a TV não voltar a responder ao ADB depois de reiniciar, o roteiro guia a pessoa:
1. Esperar dois minutos e ligar de novo da tomada.
2. Conferir se a depuração continua ligada.
3. Reconectar e reverter a última leva (`reverter.sh` com os pacotes dela).

A recuperação de fábrica só entra como último recurso, explicada à pessoa antes. Como só se desativa (nunca se apaga nada) e as regras 1 a 10 vêm justamente de casos em que aparelhos não ligaram, esse caminho deve ser raro.

### 5.6 Roteiro do Claude (`CLAUDE.md`)

1. Falar em português simples, sem jargão. Explicar cada passo e o porquê antes de fazer.
2. Conferir se o ADB está instalado; se não, ajudar a instalar (Windows, Mac ou Linux).
3. Guiar para ligar as Opções do desenvolvedor e a depuração, e achar o IP da TV.
4. Conectar e pedir para a pessoa aceitar na TV.
5. Detectar e **medir a memória livre** (o "antes").
6. Planejar e mostrar o resultado em três blocos:
   - recomendados: um "sim" para o grupo;
   - opcionais: um por um, explicando o que deixa de funcionar;
   - não testados: pesquisar o que cada app faz (nome, rótulo, fontes confiáveis), explicar, dizer que ninguém testou e perguntar **um por um**. Na dúvida, recomendar deixar como está.
7. Aplicar só o que a pessoa aprovou, por partes (seção 5.5).
8. Oferecer os ajustes (animações e fuso), também com aprovação.
9. Verificar, medir a memória de novo e sugerir reiniciar a TV para conferir que ela liga normal. Se algo der errado, reverter na hora.
10. Explicar como desfazer depois ("é só me pedir para desfazer").
11. Opcional: oferecer a Prisma (link do repositório) e, se a pessoa quiser, sugerir que ela conte no GitHub quais apps funcionaram na marca dela, para melhorar as listas.

O roteiro também lista o que o Claude **nunca** faz: desinstalar, usar `pm clear` em apps de sistema, mexer em protegidos, desativar sem aprovação, rodar comandos de ADB fora dos scripts para desativar algo, ou deixar a TV sem tela inicial.

## 6. Testes

- **Automáticos:** `testes/rodar.sh` com um `adb` de mentira (um script no PATH que responde a partir de arquivos de exemplo). Cobrem:
  - a guarda recusando cada regra da seção 5.2;
  - aplicar recusando quando não há foto do estado;
  - rodar de novo sem sobrescrever o `antes.txt`;
  - reverter reativando só o que foi mudado;
  - planejar classificando nos quatro grupos;
  - a sugestão de fuso.
- **No aparelho:** o Mi TV Stick, que já foi otimizado à mão. Lá, `detectar`, `planejar` e `verificar` rodam sem mudar nada. `aplicar` e `reverter` são testados num item opcional inofensivo, com a permissão do usuário, voltando ao estado original no fim. Na TV TCL, quando estiver ligada.

## 7. O que fica com quem construir

- Os nomes exatos dos arquivos de lista por marca e a ordem dos grupos.
- O texto exato das mensagens dos scripts (português simples, uma ideia por linha).
- Os detalhes do ADB de mentira nos testes.
- A tabela de fusos equivalentes sem horário de verão (mínimo: os do Brasil).
