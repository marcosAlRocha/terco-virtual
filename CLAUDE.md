# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Estado atual

`docs/DECISOES.md` é a fonte de verdade do contexto do projeto. Assets: `Oracao-do-terco-1-2048.webp` (texto de apoio das orações) e `images.jpg` (referência visual). Repositório remoto: https://github.com/marcosAlRocha/terco-virtual. Concluídas: T1 (base), T2 (domínio), T3 (voz), T4 (tela inicial), T5 (configurações) e T6 (fundo/identidade). A T7 (builds) está **aberta**: já existem assinatura com chave de upload própria, CI no GitHub Actions, release automática por tag `vX.Y.Z` (GitHub Releases) e proteção da `main`. Falta o Marcos registrar o pacote no Android Developer Console (conta de distribuição limitada) e testar com ~4 pessoas. Play Store fica para depois (exige 12 testadores).

## Comandos

- `flutter pub get`, `flutter run` (emulador/aparelho Android)
- `flutter analyze` (flutter_lints, deve ficar sem avisos)
- `flutter test`; um único arquivo: `flutter test test/data/console_logger_test.dart`
- `flutter build apk --debug`
- `flutter build apk --release` (assina com `android/key.properties` se existir, fora do git; sem ele usa a chave de depuração; gera também `build/app/outputs/flutter-apk/terco-virtual-<versão>.apk`, cópia idêntica ao `app-release.apk`) e `flutter install -d <aparelho> --release` (APK de release, assinado com a chave de depuração; ver "Entrega e builds" em `docs/DECISOES.md`)
- Publicar versão: subir `version:` no `pubspec.yaml`, integrar por PR (a `main` exige o check `verificar`) e empurrar a tag `vX.Y.Z`; o Actions gera a release (ver `docs/INSTALACAO.md`). `flutter build appbundle --release` gera o `.aab`.
- ID do app: `br.com.mrxatecnologia.tercovirtual`; pacote Dart: `terco_virtual`.

`test/domain/domain_purity_test.dart` falha se algo em `lib/domain` importar Flutter ou pacotes externos.

## Objetivo

App móvel simples para ajudar a rezar o terço. **Escopo atual: somente Android.** Não dedicar esforço a iOS (builds, CI para macOS etc.) por ora. Funciona 100% offline: sem API, backend nem banco externo. Projeto pequeno e especial para o Marcos: prioridade é simplicidade com boa UI/UX.

## Stack e arquitetura

- **Flutter** (Expo/React Native foi avaliado e descartado).
- **Camadas:** `domain` (Dart puro, sem Flutter nem plugins), `application` (`RosaryController`, só `foundation`, sem widgets), `data` e `presentation`. Injeção por construtor, sem framework de DI. Logger abstrato (info/warn/error); erros globais vão para o logger sem derrubar o app.
- **Voz (T3):** síntese de voz nativa do aparelho. A interface `Speaker` fica em `domain` e a implementação do plugin, isolada em `data`. Sem fila: uma nova fala interrompe a anterior. A escolha de voz é a classe pura `VoiceSelector`, que usa só vozes locais (offline), nunca as de rede: pt-BR local, pt local, padrão do aparelho, com fallback no log. No `flutter_tts` nunca ativar `awaitSpeakCompletion` (descarta a fala nova); o `<queries>` do TTS é obrigatório no manifest. Falha da voz nunca derruba o app (estado indisponível + log). Configurações (T5) permitem escolher voz e velocidade. A decisão da T3 está aberta a ajuste.
- **Configurações (T5):** `SettingsController` (`application`) carrega, valida, aplica ao `Speaker` na hora e salva (`SettingsRepository`, `shared_preferences` em `data`). Escolha de voz: automática (padrão), padrão do aparelho ou específica. Modo manual ou automático (o automático usa `Speaker.completions`, que emite só no fim natural da fala; estados e conclusões saem do mesmo controlador para manter a ordem). Abrir as configurações pausa a leitura. O item "Sobre" (seção Aplicativo) abre um modal com a versão do APK instalado (`AppInfoProvider` em `domain`, `package_info_plus` isolado em `data`) e o e-mail de contato (`AppInfo.defaultContactEmail`), que o toque apenas copia.
- **UI (T4):** esquema claro em tons de pérola (`PearlPalette`, ver `docs/ASSETS.md`). A tela inicial usa o fundo **discreto** (`fundo_*_discreto.webp`; o A duplicaria o terço), o terço desenhado em `CustomPainter` (`lib/presentation/rosary/`: `RosaryGeometry` pura, camada estática de contas e camada animada de brilho) e o `RosaryController`. A leitura em voz alta começa desligada. A fonte dos renders está em `tools/blender/`.
- **Conteúdo (T2, concluída):** o domínio do terço está em `lib/domain/rosary/`. Fonte: https://formacao.cancaonova.com/espiritualidade/oracao/como-rezar-o-santo-rosario/. Mistérios por dia: Gozosos (seg, sáb), Luminosos (qui), Dolorosos (ter, sex), Gloriosos (qua, dom). `RosaryBuilder` monta 81 passos (83 com a introdução opcional) sobre 59 contas físicas; passos sem conta própria herdam a anterior. Textos validados (`docs/ORACOES-PARA-VALIDAR.md`).

## Processo de trabalho

- **Discutir antes de programar.**
- 7 tarefas, um PR por tarefa: (1) base do projeto, (2) domínio do terço, (3) voz, (4) tela inicial, (5) configurações, (6) fundo e identidade, (7) builds (somente Android por ora).
- Board: https://github.com/users/marcosAlRocha/projects/8
- O Marcos é dev Java sênior e valoriza rastreabilidade, monitoramento, resiliência, clean code, SOLID, orientação a objetos e reuso; o código deve refletir isso.
- Responder sempre em pt-BR.
