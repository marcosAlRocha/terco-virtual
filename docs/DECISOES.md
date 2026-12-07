# Decisões do projeto — Terço Virtual

Registro das decisões tomadas até aqui, para não perdermos o contexto.

## Objetivo

- App móvel simples, **somente Android por ora**, para ajudar a rezar o terço.
- Funciona offline: sem API, backend nem banco externo.
- Projeto pequeno e muito especial para o Marcos: simplicidade, com boa UI e UX.
- Discutir antes de programar.

## Stack

- **Flutter** (escolha do Marcos).
- Alternativa avaliada e descartada por preferência: Expo (React Native).

## Arquitetura

- Camadas iniciais: `domain` (Dart puro, sem Flutter nem plugins), `data` e `presentation`.
- Camada `application` (criada na tarefa 4): `RosaryController`, um `ChangeNotifier` que usa só `foundation` (sem widgets) e é testado com o `FakeSpeaker`.
- Sem framework de DI: injeção por construtor. Interfaces para tudo que toca o sistema operacional.
- Logger abstrato (interface em `domain`) com implementação mínima (info, warn, error); erros globais vão para o logger sem derrubar o app.
- Estado com `ChangeNotifier` e `Navigator` padrão, sem pacotes extras.
- `test/domain/domain_purity_test.dart` garante que `domain` não importa Flutter nem pacotes externos.

## Voz (tarefa 3)

- Síntese de voz nativa do aparelho, via plugin Flutter (ex.: `flutter_tts`), funcionando offline.
- A interface `Speaker` (speak, stop, estado, vozes disponíveis, rate) fica em `domain`; a implementação do plugin fica isolada em `data`. Isso permite testar a lógica com um `FakeSpeaker`.
- **Sem fila:** uma nova fala interrompe a anterior.
- A escolha de voz é uma classe pura, `VoiceSelector`. Como o app funciona offline, **só vozes locais são usadas** (task #26): as que exigem internet nunca são escolhidas nem listadas (uma voz de rede também fazia o destaque do trecho lido sair de sincronia). Ordem: pt-BR local, qualquer pt local, voz padrão do aparelho. Vozes não instaladas nunca são escolhidas, e cada fallback é registrado no log.
- Detalhes do plugin `flutter_tts` no Android: nunca ativar `awaitSpeakCompletion` (com ele o plugin descarta a fala nova enquanto outra está em andamento); o `<queries>` do serviço de TTS é obrigatório no manifest (Android 11+); o motor leva cerca de 1,2 s para iniciar a primeira fala; ao interromper, o estado passa por um `idle` rápido antes do novo `speaking` (a T4 deve evitar que o indicador pisque).
- Falha da voz (sem motor TTS, voz removida) nunca derruba o app: o estado do `Speaker` vira indisponível e o erro é registrado. O aviso ao usuário fica na tela inicial (T4).
- A tela de configurações (T5) permite escolher a voz e a velocidade.
- A decisão da T3 fica aberta a ajuste posterior, se não ficar do gosto do Marcos ou houver algo errado.
- Ideia em aberto: a voz lê o texto inteiro de cada oração; um modo resumido pode virar configuração na T5.

## Configurações (tarefa 5)

- Tela com voz, velocidade da fala, modo de reprodução (manual ou automática; **o padrão é automática**, desde a issue #36) e pausa entre orações. Tudo é **aplicado na hora** ao `Speaker` e **salvo no aparelho** (`SettingsRepository`, com `shared_preferences` em `data`).
- **Escolha de voz** (`VoiceChoice`): *Automática* (padrão: a melhor voz em português pela política local-first), *Padrão do aparelho* ou uma voz específica. Uma voz salva que sumiu do aparelho cai na automática, sem apagar a escolha do usuário. A lista mostra só vozes locais em português (pt-BR com estrela), com opção de ver todos os idiomas. Rótulos legíveis ("Português (Brasil) · Voz 1"), com "Funciona offline" e o nome técnico no subtítulo. Uma voz de rede salva em versão anterior cai na automática local.
- **Velocidade:** de 0,25 a 0,85, padrão 0,5. **Pausa entre orações:** de 0 a 3 s, padrão 1,2 s. Valores inválidos ou ausentes caem em padrões seguros e são registrados no log.
- **Amostra falada** ao escolher uma voz e ao soltar o controle de velocidade, mais o botão "Ouvir amostra".
- **Reprodução automática:** ao terminar a fala de um passo, o app espera a pausa e avança, até o fim do terço (no último passo, a leitura para). Só vale com a leitura ligada. Sem voz, o modo automático fica desabilitado.
- **Evento de conclusão natural** (`Speaker.completions`): emitido só quando a fala termina sozinha, nunca no cancelamento. Estados e conclusões saem do **mesmo controlador interno** para chegarem na ordem em que aconteceram: com controladores separados, o Dart não garante ordem entre os fluxos, e um término da fala antiga podia ser atribuído à nova (pulando um passo). O controle também ignora um término que chega antes de a fala atual começar.
- Abrir as configurações **pausa a leitura**, para a amostra de voz não ser confundida com o fim da fala de um passo.
- Há um botão "Restaurar padrões".

## UI

- Esquema de cores claro, em tons de pérola (marfim, cinza-perolado, dourado suave). Paleta documentada em `docs/ASSETS.md`.
- Tela inicial com imagem de fundo e o terço desenhado; cada conta ganha destaque e brilho à medida que se reza.
- Referência visual: terço de cristal com contas douradas (`images.jpg`).
- Fundo gerado no Blender (tarefa 6, concluída), em retrato para celular. A variante A (terço de cristal em destaque) já traz um terço decorativo no topo e embaixo, o que duplicaria o terço desenhado pelo app; por isso **a tela inicial usa a variante B (discreta)**, e a A fica reservada para outras telas ou para o splash.

### Tela inicial (tarefa 4)

- Layout em retrato: seletor de mistérios, terço desenhado (cerca de 45% da altura), cartão com o texto da oração e controles. Em paisagem, o terço fica à esquerda e o texto com os controles à direita.
- Terço desenhado em `CustomPainter`: laço oval com as 55 contas das dezenas, medalha e cauda com 4 contas e a cruz (59 contas no total). A geometria é uma classe pura (`RosaryGeometry`), testada em vários tamanhos, e o desenho fica separado dela.
- Duas camadas dentro de um `RepaintBoundary`: a estática (contas) só é redesenhada quando o progresso muda; a animada (brilho pulsante da conta atual) é a única redesenhada a cada quadro. Com "reduzir animações" ligado no sistema, o brilho fica parado.
- Contas já rezadas e a atual ficam acesas, com brilho suave; as demais ficam foscas.
- **Peças renderizadas no Blender** (conta de cristal, conta de ouro, medalha e crucifixo, em `assets/rosary/`, cerca de 65 KB) em vez de círculos com gradiente: o Marcos achou o desenho simples demais. As contas quase se tocam, como num terço de verdade, e as de Pai-Nosso são maiores. O app tem fallback procedural se as imagens não carregarem. O cristal tem leve tom de gelo para aparecer sobre o fundo claro. Passos sem conta própria (cruz, Creio) acendem a cruz.
- **A leitura em voz alta começa desligada**: o app abre em silêncio e só fala depois de "iniciar a leitura". Com ela ligada, cada passo novo (avançar ou voltar) é falado, interrompendo a fala anterior. Pausar para a fala; retomar fala o passo atual desde o começo. A pausa nativa do Android não é usada, por ser pouco confiável.
- Reprodução automática (avançar sozinho ao terminar de falar) **não está na tela inicial**: por decisão do Marcos, é uma opção nas Configurações (T5), junto com a pausa entre orações, e é salva com as demais preferências.
- O indicador de "falando" tem um pequeno atraso (200 ms) para não piscar com o `idle` rápido da interrupção.
- Trocar o mistério reinicia o terço e pede confirmação se já houver progresso.
- Voz indisponível: aviso discreto de modo só texto; o terço segue funcionando.
- O texto da oração fica num cartão rolável (o texto longo do Creio e da Salve Rainha rola), com tipografia grande e respeito ao tamanho de fonte do sistema.
- Fora do escopo por ora: salvar o progresso ao fechar o app e manter a tela ligada durante a reza.

## Conteúdo

- Fonte: https://formacao.cancaonova.com/espiritualidade/oracao/como-rezar-o-santo-rosario/
- Texto de apoio: `Oracao-do-terco-1-2048.webp` (usado só para a Oração Preparatória).
- Mistérios por dia:
  - Gozosos: segunda e sábado
  - Luminosos: quinta
  - Dolorosos: terça e sexta
  - Gloriosos: quarta e domingo
- Só os títulos dos mistérios (a fonte não traz fruto nem meditação).
- Sequência: 81 passos (83 com a introdução opcional de Oração Preparatória e Oferecimento) sobre 59 contas físicas. Passos sem conta própria herdam a conta anterior.
- **Pronúncia:** o motor de voz lê mal algumas palavras, então há uma tabela de ajustes aplicada **só ao texto falado** (`Pronunciation`, em `domain/speech`), sem mudar a grafia exibida nem os textos validados. Hoje: "perdoamos" é falado como "perdoâmos". Para corrigir outra palavra, basta acrescentar uma entrada na tabela.
- Os textos das orações foram validados pelo Marcos (checklist em `docs/ORACOES-PARA-VALIDAR.md`).

## iOS

- Fora do escopo por ora: o projeto mira somente Android.
- Se voltar ao escopo: iOS exige macOS, então usar CI na nuvem para os builds.

## Processo

- Dividido em 7 tarefas, com um PR por tarefa:
  1. base do projeto (concluída)
  2. domínio do terço (concluída)
  3. voz (concluída)
  4. tela inicial (concluída)
  5. configurações (concluída)
  6. fundo e identidade (concluída)
  7. builds (somente Android; **em aberto de propósito**, ver "Entrega e builds")
- Board: https://github.com/users/marcosAlRocha/projects/8
- Ambiente: Claude Code no terminal como principal para programar; app desktop para planejar e acompanhar.
- Repositório: https://github.com/marcosAlRocha/terco-virtual

## Perfil e valores do Marcos

- Dev Java sênior.
- Valoriza rastreabilidade, monitoramento, resiliência, clean code, SOLID, orientação a objetos e reuso.

## Entrega e builds (tarefa 7)

**Decisão (04/12/2026, revista em 06/12/2026):** o entregável deixou de ser só o app no aparelho do Marcos. Agora o APK assinado é distribuído por **GitHub Releases** para cerca de 4 testadores, **sem Play Store**. Motivo: conta pessoal nova na Play exige teste fechado com 12 testadores por 14 dias antes da produção, e o Marcos tem 4. Reavaliar a Play Store se o grupo crescer. A tarefa 7 (#7) segue **aberta** até o registro do pacote e o primeiro teste com os testadores.

**O que já existe**
- `flutter build apk --release` gera `build/app/outputs/flutter-apk/app-release.apk` (versão `1.0.0+1`, cerca de 47,6 MB com todas as arquiteturas; um APK só de arm64 ficaria bem menor, com `--split-per-abi`). `flutter install -d <aparelho> --release` instala.
- **Assinatura (06/12/2026):** o release usa a **chave de upload própria** quando existe `android/key.properties` (ignorado pelo git; aponta para `%USERPROFILE%/.terco-virtual-keys/upload-keystore.jks`, PKCS12, alias `upload`, validade de 10000 dias). Sem o arquivo (clone novo, CI de PR), o build cai na chave de depuração e avisa no log. `flutter build appbundle --release` gera `build/app/outputs/bundle/release/app-release.aab` (formato exigido pela Play Store, ~47 MB).
- **Backup:** o `.jks` e o `key.properties` têm cópia feita pelo Marcos (gerenciador de senhas e offline). Os segredos do GitHub não servem de backup (não dá para lê-los de volta). Se algum dia for à Play Store, ativar o Play App Signing: o Google guarda a chave final e a nossa vira só chave de upload, redefinível.
- **Troca de chave (feita em 06/12/2026):** o aparelho do Marcos estava com o APK assinado com a chave de depuração e foi reinstalado com o release atual.
- **Impressão digital SHA-256 da chave de upload** (pública; é a que o registro do pacote pede): `55:FE:1D:F5:A1:60:AF:F5:43:DA:29:66:70:76:A3:18:15:2C:0E:39:06:23:D5:50:CF:BD:27:E2:9C:2A:0E:F0`.
- O release não declara a permissão `INTERNET` (só o debug declara): o app não usa rede por conta própria; o app ignora as vozes de rede do motor de TTS.

**Medições em release** (Redmi, modelo 2312DRA50G, Android 16, tela de até 120 Hz, brilho do terço animando o tempo todo)
- Abertura a frio: 0,7 a 1,1 s até a tela aparecer (cerca de 15 s em modo debug).
- Quadros: em média 6,5 a 8,3 ms (construção ~2 ms, desenho ~4 ms); cerca de 99% dos quadros ficam abaixo de 16,7 ms (60 fps). No limite de 120 Hz (8,3 ms), de 10% a 40% dos quadros passam, o que não afeta o uso. O carregamento inicial das imagens do terço gera um quadro lento (~490 ms) na abertura.
- Medido em aparelho de linha média-alta; em um mais fraco o resultado pode ser pior.

**CI e releases (06/12/2026):** `.github/workflows/ci.yml` roda analyze, test e build do APK a cada push na `main` e em PR (Flutter 3.47.8 fixo, JDK 17, `setup-java` v5, cache). `.github/workflows/release.yml` publica a GitHub Release ao empurrar a tag `vX.Y.Z` (confere tag x pubspec, usa os segredos `UPLOAD_KEYSTORE_BASE64` e `UPLOAD_KEYSTORE_PASSWORD`, recusa publicar sem eles). Validado de ponta a ponta com a `v1.0.1`: hash conferido e certificado igual ao da chave de upload. Ao cadastrar segredos, não deixar quebra de linha no fim do valor (`gh secret set NOME --body "$valor"`). Processo em `docs/INSTALACAO.md`.

**Proteção da `main`:** exige o check `verificar`; bloqueia force push e exclusão. Não exige revisão de PR (um só mantenedor) e não vale para administradores.

**Distribuição fora da Play e verificação do Google:** desde 30/09/2026 o Android no Brasil só instala sem atrito apps cujo pacote foi registrado por desenvolvedor verificado; sem isso, só pelo "fluxo avançado" (opção em Opções do desenvolvedor, reinício e espera de 24 h) ou ADB. Para os testadores, usar uma **conta de distribuição limitada** no Android Developer Console (hobista, sem taxa, até 20 aparelhos, tipo de conta permanente; mais de 20 aparelhos exige conta completa e novo registro). Registrar o pacote `br.com.mrxatecnologia.tercovirtual` informando o SHA-256 acima e provando a posse, e fazer o handshake de cada aparelho (QR code ou link). Referência: https://developer.android.com/developer-verification/guides/limited-distribution

**Play Store (decisão de 07/12/2026):** a conta gratuita de distribuição limitada não estava disponível para o Marcos, então o caminho passou a ser a **Play Console, conta pessoal ("Você")**, com **teste interno** para os 4 testadores (a regra dos 12 testadores por 14 dias vale só para a produção). Material pronto em `docs/PLAY-STORE.md` (textos, formulários, passos), gráficos em `store/play/`, política de privacidade em `docs/privacidade/index.html` (GitHub Pages, pasta `/docs`). A release automática também anexa o `.aab`.

**Ficou para depois (o que falta da tarefa 7)**
- Registro do pacote e dos aparelhos no Android Developer Console (depende do Marcos), e o primeiro teste de instalação com os testadores.
- Versionamento: o número de build (`+N`) ainda é editado à mão no `pubspec.yaml`.
- Play Store (ficha da loja, política de privacidade, `.aab` e teste fechado com 12 testadores): só se o grupo crescer. O `.aab` já é gerado com `flutter build appbundle --release`.

## Próximos passos

- Fechar a tarefa 7 depois do registro do pacote e da instalação com os testadores.
- Acabamento visual, deixado para depois de um entregável completo: uma visão aproximada que acompanhe a conta atual (a conta ativa grande no centro, com o terço completo como um mapa pequeno), para mostrar melhor o cristal e o ouro.
