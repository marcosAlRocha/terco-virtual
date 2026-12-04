# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Estado atual

`docs/DECISOES.md` é a fonte de verdade do contexto do projeto. Assets: `Oracao-do-terco-1-2048.webp` (texto de apoio das orações) e `images.jpg` (referência visual). Repositório remoto: https://github.com/marcosAlRocha/terco-virtual. A base Flutter (T1) existe; domínio, voz e telas reais ainda estão por fazer.

## Comandos

- `flutter pub get`, `flutter run` (emulador/aparelho Android)
- `flutter analyze` (flutter_lints, deve ficar sem avisos)
- `flutter test`; um único arquivo: `flutter test test/data/console_logger_test.dart`
- `flutter build apk --debug`
- ID do app: `br.com.mrxatecnologia.tercovirtual`; pacote Dart: `terco_virtual`.

`test/domain/domain_purity_test.dart` falha se algo em `lib/domain` importar Flutter ou pacotes externos.

## Objetivo

App móvel simples para ajudar a rezar o terço. **Escopo atual: somente Android.** Não dedicar esforço a iOS (builds, CI para macOS etc.) por ora. Funciona 100% offline: sem API, backend nem banco externo. Projeto pequeno e especial para o Marcos: prioridade é simplicidade com boa UI/UX.

## Stack e arquitetura planejada

- **Flutter** (Expo/React Native foi avaliado e descartado).
- **Camadas:** `domain` (Dart puro, sem Flutter nem plugins), `data` e `presentation`. A camada `application` é adiada até haver lógica que a justifique (ex.: controller da T4). Injeção por construtor, sem framework de DI. Logger abstrato (info/warn/error); erros globais vão para o logger sem derrubar o app.
- **Voz:** a interface `Speaker` fica em `domain` e a implementação do plugin, isolada em `data`. síntese de voz nativa do aparelho, seguindo a ideia do projeto gift-maze (Web Speech API, `public/js/reactions.js`, ADR-0009): interface fina `Speaker` injetável, fila limitada, escolha de voz preferindo pt-BR com fallback. Configurações permitem escolher voz e velocidade.
- **UI:** esquema claro em tons de pérola; tela inicial com imagem de fundo e o terço desenhado, onde cada conta ganha destaque/brilho conforme se reza. Referência: terço de cristal com contas douradas (`images.jpg`). Fundo pode ser gerado no Blender (instalado na máquina do Marcos).
- **Conteúdo:** fonte https://formacao.cancaonova.com/espiritualidade/oracao/como-rezar-o-santo-rosario/. Mistérios por dia: Gozosos (seg, sáb), Luminosos (qui), Dolorosos (ter, sex), Gloriosos (qua, dom). Os textos das orações ainda precisam ser conferidos na fonte.

## Processo de trabalho

- **Discutir antes de programar.**
- 7 tarefas, um PR por tarefa: (1) base do projeto, (2) domínio do terço, (3) voz, (4) tela inicial, (5) configurações, (6) fundo e identidade, (7) builds (somente Android por ora).
- Board: https://github.com/users/marcosAlRocha/projects/8
- O Marcos é dev Java sênior e valoriza rastreabilidade, monitoramento, resiliência, clean code, SOLID, orientação a objetos e reuso; o código deve refletir isso.
- Responder sempre em pt-BR.
