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
- A camada `application` fica adiada: só será criada quando surgir lógica que a justifique (ex.: controller da tarefa 4).
- Sem framework de DI: injeção por construtor. Interfaces para tudo que toca o sistema operacional.
- Logger abstrato (interface em `domain`) com implementação mínima (info, warn, error); erros globais vão para o logger sem derrubar o app.
- Estado com `ChangeNotifier` e `Navigator` padrão, sem pacotes extras.
- `test/domain/domain_purity_test.dart` garante que `domain` não importa Flutter nem pacotes externos.

## Voz (tarefa 3)

- Síntese de voz nativa do aparelho, via plugin Flutter (ex.: `flutter_tts`), funcionando offline.
- A interface `Speaker` (speak, stop, estado, vozes disponíveis, rate) fica em `domain`; a implementação do plugin fica isolada em `data`. Isso permite testar a lógica com um `FakeSpeaker`.
- **Sem fila:** uma nova fala interrompe a anterior.
- A escolha de voz é uma classe pura, `VoiceSelector`. Como o app funciona offline, vozes **locais têm prioridade sobre as que exigem internet**. Ordem: pt-BR local, qualquer pt local, pt-BR que exige internet, qualquer pt que exige internet, voz padrão do aparelho. Vozes não instaladas nunca são escolhidas, e cada fallback é registrado no log. Essa política foi definida depois que um teste no aparelho (Google TTS) escolheu uma voz de rede; ela continua aberta a ajuste.
- Detalhes do plugin `flutter_tts` no Android: nunca ativar `awaitSpeakCompletion` (com ele o plugin descarta a fala nova enquanto outra está em andamento); o `<queries>` do serviço de TTS é obrigatório no manifest (Android 11+); o motor leva cerca de 1,2 s para iniciar a primeira fala; ao interromper, o estado passa por um `idle` rápido antes do novo `speaking` (a T4 deve evitar que o indicador pisque).
- Falha da voz (sem motor TTS, voz removida) nunca derruba o app: o estado do `Speaker` vira indisponível e o erro é registrado. O aviso ao usuário fica na tela inicial (T4).
- A tela de configurações (T5) permite escolher a voz e a velocidade.
- A decisão da T3 fica aberta a ajuste posterior, se não ficar do gosto do Marcos ou houver algo errado.
- Ideia em aberto: a voz lê o texto inteiro de cada oração; um modo resumido pode virar configuração na T5.

## UI

- Esquema de cores claro, em tons de pérola (marfim, cinza-perolado, dourado suave). Paleta documentada em `docs/ASSETS.md`.
- Tela inicial com imagem de fundo e o terço desenhado; cada conta ganha destaque e brilho à medida que se reza.
- Referência visual: terço de cristal com contas douradas (`images.jpg`).
- Fundo gerado no Blender (tarefa 6, concluída), em retrato para celular. **Variante padrão: A (terço de cristal em destaque)**; a B (discreta) fica disponível como alternativa. Cuidado para a T4: a medalha e o crucifixo do fundo A ficam na parte inferior central e podem competir com os botões e com o terço desenhado pelo app.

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
- Os textos das orações foram validados pelo Marcos (checklist em `docs/ORACOES-PARA-VALIDAR.md`).

## iOS

- Fora do escopo por ora: o projeto mira somente Android.
- Se voltar ao escopo: iOS exige macOS, então usar CI na nuvem para os builds.

## Processo

- Dividido em 7 tarefas, com um PR por tarefa:
  1. base do projeto (concluída)
  2. domínio do terço (concluída)
  3. voz
  4. tela inicial
  5. configurações
  6. fundo e identidade (concluída)
  7. builds (somente Android)
- Board: https://github.com/users/marcosAlRocha/projects/8
- Ambiente: Claude Code no terminal como principal para programar; app desktop para planejar e acompanhar.
- Repositório: https://github.com/marcosAlRocha/terco-virtual

## Perfil e valores do Marcos

- Dev Java sênior.
- Valoriza rastreabilidade, monitoramento, resiliência, clean code, SOLID, orientação a objetos e reuso.

## Próximos passos

- Tarefa 3 (voz), depois 4 e 5, e por fim a 7.
