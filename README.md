# Prisma Otimizador ⚙️

**Deixa qualquer Android TV ou Google TV mais leve, com segurança e com opção de desfazer. Quem faz é o Claude, conversando com você.**

Faz parte do projeto [Prisma](https://github.com/lora-dev-2/prisma).

## Como usar

1. Instale o [Claude Code](https://claude.com/claude-code) no computador (Windows, Mac ou Linux).
2. Baixe este repositório (**Code → Download ZIP**) e descompacte.
3. Abra a pasta no Claude e diga: **otimiza minha TV**.

O Claude:
1. ajuda a instalar o ADB e a ligar a depuração na TV;
2. mede a memória livre;
3. mostra a lista do que dá para desligar e pede o seu "sim";
4. aplica aos poucos, reiniciando a TV para conferir;
5. no fim, mostra quanto sobrou de memória.

Para desfazer, é só pedir.

## O que ele faz

- **Desativa** (não desinstala) os apps que a marca instala de fábrica e que só gastam memória: propaganda, estatísticas, lojas paralelas, demonstrações de loja, recomendações.
- **Opcionais** (assistente de voz, leitor de tela, YouTube Music...): pergunta um por um, explicando o que deixa de funcionar.
- **Apps que ninguém testou ainda**, em marcas novas: o Claude pesquisa o que cada um faz, avisa que não foi testado e pergunta um por um.
- **Ajustes:** deixa as animações mais rápidas e corrige a hora errada em uma hora (bug do horário de verão em Android antigo).

## Segurança

A trava fica nos scripts, não só nas instruções: mesmo que alguém peça, eles **recusam** mexer em:
- peças do próprio Android, serviços do Google, Play Store e WebView;
- apps protegidos de cada marca (imagem, som, entradas HDMI, controle, atualização, configuração de fábrica);
- menus de fábrica, qualquer app da Amazon e qualquer tela inicial;
- o teclado em uso e os serviços de acessibilidade ligados;
- apps que a TV usa para as entradas ou o controle (lido das permissões do próprio app);
- em apps não testados, qualquer nome com Bluetooth, Wi-Fi, áudio, HDMI, controle ou atualização, e peças do fabricante do chip.

Além disso:
- Antes da primeira mudança, ele guarda uma **foto do estado da TV**. O "desfazer" só reativa o que o otimizador desligou; o que já vinha desligado de fábrica continua como estava.
- Apps não testados vão no máximo **5 por vez**, reiniciando a TV entre as levas.

## Marcas nas listas

Google/Android (todas), TCL, Xiaomi, Multilaser, Philco, Philips, Skyworth, KTC, Sony, onn, projetores (HY300, Xiaomi/Fengmi, Wanbo) e Fire TV (só os protegidos). As listas ficam em `listas/`, uma por marca, em texto simples.

### Testado à mão

Os primeiros resultados vieram de dois aparelhos com Android 9:

| Aparelho | Memória livre antes | Depois |
|---|---|---|
| TV TCL (1,4 GB) | ~515 MB | ~700 MB |
| Mi TV Stick (1 GB) | ~210 MB | ~390 MB |

## Para quem quer mexer

- **Scripts:** ficam em `scripts/` e o Claude chama sozinho:
  - `conectar.sh`, `detectar.sh`, `planejar.sh` (não muda nada);
  - `aplicar.sh`, `ajustes.sh`, `reverter.sh`;
  - `verificar.sh`, `reiniciar.sh`.
- **Roteiro do Claude:** `CLAUDE.md`.
- **Desenho completo:** `docs/design.md`.
- **Testes:** `bash testes/rodar.sh`. Usam uma TV de mentira, não precisam de aparelho.
- **Acrescentar um app numa lista:** uma linha `app | desativar | motivo | fonte`. Só para o que você testou de verdade.

## Créditos

As listas iniciais e as regras de proteção partem das do [Free My TV](https://github.com/simbasjungles/free-my-tv) (MIT), somadas ao que foi testado nos aparelhos acima. Veja o [NOTICE](NOTICE).

Licença MIT.
