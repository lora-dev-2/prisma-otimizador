# Prisma Otimizador ⚙️

**Deixa qualquer Android TV ou Google TV mais leve, pelo PC, com segurança e com opção de desfazer.**

> 🚧 **Em desenvolvimento.** Faz parte do projeto [Prisma](https://github.com/lora-dev-2/prisma). Este repositório tem a ideia, as regras de segurança e o que já foi testado à mão em aparelhos reais.

## O que ele vai fazer

1. Conecta na TV pelo Wi-Fi (ADB), sem cabo.
2. Descobre a marca e o modelo.
3. Mostra **a lista exata** do que vai mexer, antes de mexer.
4. **Desativa** (não desinstala) os apps que a marca instala de fábrica e que só gastam memória: propaganda, estatísticas, lojas paralelas, recomendações.
5. **Nunca toca** nos apps protegidos de cada marca (imagem, som, entradas HDMI, controle, configuração de fábrica).
6. Desliga as animações do sistema, limpa o cache e corrige o horário de verão em TVs Android antigas.
7. Gera um **script de reversão** que reativa tudo.

## Regras de segurança

- Só **desativa**. Tudo volta com `pm enable`.
- Lista de **protegidos por marca**, que nunca é desativada.
- Nada é feito sem mostrar a lista antes.
- Sempre deixa uma tela inicial de reserva funcionando.

## Testado à mão até agora

Os primeiros resultados vieram da otimização manual de dois aparelhos com Android 9:

| Aparelho | Memória livre antes | Depois |
|---|---|---|
| TV TCL (1,4 GB) | ~515 MB | ~700 MB |
| Mi TV Stick (1 GB) | ~210 MB | ~390 MB |

**Desativados com segurança (TCL):** `com.tcl.bi`, `com.tcl.esticker`, `com.tcl.appmarket2`, `com.tcl.tvweishi`, `com.google.android.feedback`, `com.google.android.tv.bugreportsender`, `com.android.gallery3d`, `com.android.printspooler`, `com.google.android.marvin.talkback`, `com.google.android.katniss`, `com.google.android.tvrecommendations`.

**Desativados com segurança (Mi TV Stick):** `com.amazon.amazonvideo.livingroom`, `com.google.android.youtube.tvmusic`, `com.mitv.tvhome.atv`, `com.google.android.play.games`, `com.google.android.tv`, `com.google.android.videos`, `com.miui.tv.analytics`, `com.mitv.tvhome.michannel`, `com.google.android.katniss`, `com.google.android.tvrecommendations`, `com.google.android.feedback`, `com.google.android.tv.bugreportsender`, `com.google.android.marvin.talkback`, `com.android.printspooler`.

**Protegidos (não mexer):**
- Xiaomi: `com.xiaomi.android.tvsetup.partnercustomizer` (desativar pode causar reset de fábrica), `mitv.service`, `com.xiaomi.mitv.updateservice`, `com.mitv.milinkservice`.
- TCL: `com.tcl.tv`, `com.tcl.tvinput`, `com.tcl.sourcemananger`, `com.tcl.partnercustomizer`, `com.tcl.initsetup`, `com.tcl.tcl_bt_rcu_service`, `com.tcl.keycustomfunctionservice`, `com.tcl.framework.custom`, `com.tcl.rc.ota`, `com.tcl.versionUpdateApp`.

*O assistente de voz (`katniss`) só deve ser desativado se a pessoa não usa a busca por voz.*

## Créditos

As listas iniciais por marca partem das listas DEBLOAT/PROTECTED do [Free My TV](https://github.com/simbasjungles/free-my-tv) (MIT), somadas ao que foi testado nos aparelhos acima.
