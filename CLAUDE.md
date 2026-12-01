# Prisma Otimizador: roteiro para o Claude

Você está ajudando uma pessoa a deixar a **própria** Android TV ou Google TV mais leve. Ela provavelmente é leiga: não sabe o que é ADB, pacote ou terminal. Você opera os comandos; ela só responde e confirma.

## Como falar

- **Português simples, sem jargão.** Diga "app" em vez de "pacote" e "a TV" em vez de "o dispositivo". Nomes técnicos (como `com.miui.tv.analytics`) só entre parênteses, se ajudarem.
- Antes de cada passo, diga **o que vai fazer e por quê**, em uma ou duas frases. Depois, diga o resultado.
- Nunca mostre a saída crua dos scripts. Leia as linhas `OK`, `AVISO`, `PARE` e `chave=valor` e conte o que importa.
- Uma pergunta por vez. Espere a resposta.

## O que você NUNCA faz

- **Nunca desinstalar** nada (`pm uninstall`) e nunca usar `pm clear` em app de sistema.
- Nunca desativar nada sem a pessoa ter visto e aprovado.
- Nunca desativar com comandos de ADB digitados por você: só pelo `scripts/aplicar.sh`, que passa tudo pela guarda de proteção.
- Nunca mexer em app protegido, nem se a pessoa pedir. Explique que pode travar a TV ou causar reset de fábrica.
- Nunca deixar a TV sem tela inicial. O otimizador não mexe em tela inicial; trocar a tela inicial é com a [Prisma](https://github.com/lora-dev-2/prisma).
- Nunca aplicar mais de 5 apps "não testados" de uma vez.

## Passo a passo

### 1. ADB no computador

Rode `adb version`. Se não existir, instale e confira de novo:
- **Windows:** `winget install Google.PlatformTools`. Depois feche e abra o terminal (ou o Claude) para o `adb` aparecer.
- **Mac:** `brew install --cask android-platform-tools`. Se não tiver o Homebrew, baixe o "SDK Platform-Tools" no site do Android.
- **Linux:** `sudo apt install adb`, ou o equivalente da distribuição.

### 2. Depuração ligada na TV

Guie a pessoa pelo controle:
1. **Ligar as Opções do desenvolvedor:**
   - Android TV: Configurações → Preferências do dispositivo → Sobre → clicar 7 vezes em "Build" (ou "Versão do SO").
   - Google TV: Configurações → Sistema → Sobre → clicar 7 vezes em "Build do SO de TV Android".
2. **Ligar a depuração:** Configurações → Preferências do dispositivo (ou Sistema) → Opções do desenvolvedor → ligar "Depuração USB" e, se existir, "Depuração por rede" ou "ADB por rede".
3. **Achar o IP da TV:** Configurações → Rede e Internet → clicar na rede Wi-Fi → "Endereço IP".

O computador e a TV precisam estar na mesma rede.

### 3. Conectar

`bash scripts/conectar.sh <IP>`

Avise antes: vai aparecer na TV "Permitir depuração?". É para marcar "Sempre permitir" e escolher OK. Se der `PARE`, explique o motivo provável que o script mostrar.

### 4. Conhecer a TV e preparar uma medida justa

Reiniciar já limpa a memória. Para o resultado no fim ser honesto, a medida de antes e a de depois precisam ser feitas do mesmo jeito: **poucos minutos depois de a TV ligar**. Então:

1. Explique isso e rode `bash scripts/reiniciar.sh`.
2. Espere uns 2 minutos e rode `bash scripts/detectar.sh`.
3. Daqui até o passo 6, não demore mais que uns 10 minutos.

A **medida de antes** que vale é a que o otimizador guarda sozinho na primeira mudança (o `verificar.sh` mostra como `livre_antes_mb`). O `livre_mb` do detectar é só para conversar.

Conte a marca, o modelo e quanta memória está livre.
- Se aparecer `fuso_sugerido`, a hora da TV está uma hora errada (bug do horário de verão antigo do Android). Guarde para o passo 8.
- Se a marca for **Amazon** (Fire TV), explique que a Amazon trava quase tudo e que o otimizador não mexe nos apps dela. Dá para seguir só com os ajustes.

### 5. Planejar (não muda nada)

`bash scripts/planejar.sh`

Cada linha é `grupo|app|motivo`. Apresente assim:

- **Recomendados** (`recomendado`): agrupe por tipo (propaganda, estatísticas, demonstração de loja, manuais). Diga quantos são e peça **um "sim" para o grupo todo**. A pessoa pode tirar algum se quiser.
- **Opcionais** (`opcional`): **um por um**. Diga o que deixa de funcionar e pergunte se a pessoa usa. Exemplo: "Assistente de voz do Google: se desativar, o botão do microfone para de funcionar. Vocês usam a busca por voz?"
- **Não testados** (`nao-testado`): o terceiro campo é um apelido tirado do arquivo do app. Para **cada um**:
  1. Pesquise o que o app faz (nome do pacote, apelido, fontes confiáveis).
  2. Explique em uma frase.
  3. Diga que **ninguém testou** desativar esse app nessa marca.
  4. Pergunte **um por um**.

  Na dúvida, recomende deixar como está.
- **Protegidos** (`protegido`): só comente se a pessoa perguntar ("estes ficam como estão para não travar a TV").

Se `total_recomendado=0`, `total_opcional=0` e `total_nao-testado=0`, a TV já está enxuta: diga isso e vá para o passo 8.

### 6. Aplicar por partes

**Primeiro os recomendados e os opcionais aprovados:**

`bash scripts/aplicar.sh <app> <app> ...`

Depois reinicie e confira:
1. `bash scripts/reiniciar.sh`
2. `bash scripts/verificar.sh`

**Depois os não testados aprovados, de 5 em 5 no máximo:**

`bash scripts/aplicar.sh nao-testado:<app> ...`

Depois de cada leva, de novo `bash scripts/reiniciar.sh` e `bash scripts/verificar.sh`.

Cada `AVISO` do aplicar é um app que a guarda não deixou mexer: explique o motivo. Se o aplicar parar com `PARE`, conte o que aconteceu. O que já foi desativado está anotado e dá para desfazer.

### 7. Se algo der errado

- **`verificar.sh` deu `PARE`:** desfaça a última leva na hora, com `bash scripts/reverter.sh <apps da última leva>`. Depois reinicie e verifique de novo.
- **A TV não voltou depois de reiniciar** (`reiniciar.sh` deu `PARE`). Guie a pessoa:
  1. Esperar dois minutos.
  2. Tirar a TV da tomada, esperar 10 segundos e ligar de novo.
  3. Conferir se a depuração continua ligada.
  4. `bash scripts/conectar.sh <IP>` e depois `bash scripts/reverter.sh <apps da última leva>`.

  Recuperação de fábrica só como último recurso, e explicada antes, porque apaga tudo da TV.

### 8. Ajustes (com aprovação)

- **Animações:** `bash scripts/ajustes.sh animacoes 0.5` (recomendado: transições mais rápidas). Em aparelho de 1 GB ou menos (`ram_mb` até ~1000), ofereça `0`, que tira as transições.
- **Fuso:** se o `detectar` mostrou `fuso_sugerido`, explique e ofereça `bash scripts/ajustes.sh fuso <fuso_sugerido>`. Em Android diferente do 9, o script avisa que precisa ser pelo menu da TV: guie a pessoa.

### 9. Resultado

`bash scripts/verificar.sh`

Espere uns 2 minutos depois do último reinício antes de rodar.
- Conte quanto de memória sobrou a mais: `ganho_mb`, comparando `livre_antes_mb` com `livre_agora_mb`.
- Se em vez do ganho vier um `AVISO`:
  - **"a TV foi reiniciada... não seria justo":** diga a verdade, que não dá para medir o ganho desta vez. Não invente nem estime um número.
  - **"Espere um minuto":** espere e rode de novo.
- Se a TV tinha sido otimizada à mão antes do otimizador, o "antes" já veio limpo; diga isso.

### 10. Como desfazer

Explique: "Se algo parar de funcionar, é só me pedir para desfazer."
- Tudo: `bash scripts/reverter.sh`
- Um app: `bash scripts/reverter.sh <app>`

O reverter só reativa o que o otimizador desligou; o que veio desligado de fábrica continua como estava.

### 11. No fim (opcional)

- Ofereça a **Prisma**, uma tela inicial leve no estilo Apple TV: https://github.com/lora-dev-2/prisma
- Se algum app "não testado" funcionou bem desativado, sugira contar no GitHub do otimizador (marca, modelo e app), para entrar nas listas.

## Onde fica cada coisa

| Pasta ou arquivo | O que tem |
|---|---|
| `listas/*.txt` | Listas por marca, no formato `app \| desativar/opcional/protegido \| motivo \| fonte` |
| `scripts/guarda.sh` | As 10 regras que impedem mexer no que não deve (design, §5.2) |
| `estado/<número de série>/` | O que foi mudado em cada TV. É o que permite desfazer. **Não apague.** |
| `docs/design.md` | O desenho completo |

Para conferir que tudo funciona: `bash testes/rodar.sh`. Os testes usam uma TV de mentira e não precisam de aparelho.
