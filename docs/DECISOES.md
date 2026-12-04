# Decisões do projeto — Terço Virtual

Registro das decisões tomadas até aqui, para não perdermos o contexto.

## Objetivo

- App móvel simples, para Android e iOS, para ajudar a rezar o terço.
- Funciona offline: sem API, backend nem banco externo.
- Projeto pequeno e muito especial para o Marcos: simplicidade, com boa UI e UX.
- Discutir antes de programar.

## Stack

- **Flutter** (escolha do Marcos).
- Alternativa avaliada e descartada por preferência: Expo (React Native).

## Arquitetura

- Camadas iniciais: `domain` (Dart puro, sem Flutter nem plugins), `data` e `presentation`.
- A camada `application` fica adiada: só será criada quando surgir lógica que a justifique (ex.: controller da tarefa 4).
- A interface `Speaker` fica em `domain`; a implementação do plugin de voz fica isolada em `data`.
- Sem framework de DI: injeção por construtor.
- Logger abstrato com implementação mínima (info, warn, error); erros globais vão para o logger sem derrubar o app.

## Voz

- Síntese de voz nativa do aparelho.
- Reaproveita a ideia do projeto gift-maze, que usa a Web Speech API do navegador (`public/js/reactions.js`, ADR-0009):
  - interface fina `Speaker`, injetável;
  - fila limitada;
  - escolha de voz com preferência por pt-BR e fallback.
- Tela de configurações permite escolher a voz e a velocidade.

## UI

- Esquema de cores claro, em tons de pérola.
- Tela inicial com imagem de fundo bonita e o terço desenhado; cada conta ganha destaque e brilho à medida que se reza.
- Referência visual: terço de cristal com contas douradas (`images.jpg`).
- O fundo pode ser gerado a partir da referência com o Blender, instalado na máquina do Marcos.

## Conteúdo

- Fonte: https://formacao.cancaonova.com/espiritualidade/oracao/como-rezar-o-santo-rosario/
- Texto de apoio: `Oracao-do-terco-1-2048.webp`.
- Mistérios por dia:
  - Gozosos: segunda e sábado
  - Luminosos: quinta
  - Dolorosos: terça e sexta
  - Gloriosos: quarta e domingo
- Os textos das orações ainda precisam ser conferidos na fonte.

## iOS

- Fora do escopo por ora: o projeto mira somente Android. As issues #1, #3, #6 e #7 foram ajustadas para isso.
- Se voltar ao escopo: iOS exige macOS, então usar CI na nuvem para os builds.

## Processo

- Dividido em 7 tarefas, com um PR por tarefa:
  1. base do projeto
  2. domínio do terço
  3. voz
  4. tela inicial
  5. configurações
  6. fundo e identidade
  7. builds
- Tarefas geradas em CSV e Markdown para o agente de GitHub do Marcos exportar ao board: https://github.com/users/marcosAlRocha/projects/8
- Ambiente: Claude Code no terminal como principal para programar; app desktop para planejar e acompanhar.
- Repositório: https://github.com/marcosAlRocha/terco-virtual

## Perfil e valores do Marcos

- Dev Java sênior.
- Valoriza rastreabilidade, monitoramento, resiliência, clean code, SOLID, orientação a objetos e reuso.

## Próximos passos

- Exportar as 7 tarefas para o board.
- Começar pela tarefa 1 (base do projeto), discutindo antes de programar.

## Pendências

- Conferir os textos das orações na fonte.
- Definir as imagens de fundo (gerar com Blender a partir da referência).
- Confirmar o acesso ao board do GitHub.
