# Assets visuais: paleta, créditos e contraste

## Paleta pérola

Espelha `PearlPalette` em `lib/presentation/theme/app_theme.dart`.

| Papel | Cor | Uso |
|---|---|---|
| Marfim | `#FBF8F1` | fundo do app, centro do fundo renderizado, splash |
| Cinza-perolado | `#E6E3DC` | bordas do fundo renderizado |
| Dourado suave | `#B8963E` | acentos do tema; base do ouro dos renders (`#B88C40`) |
| Dourado profundo | `#6E5516` | texto/ícones de destaque |
| Tinta | `#2B2822` | texto |

## Arquivos

| Arquivo | Tamanho | Uso |
|---|---|---|
| `assets/images/fundo_celular_destaque.webp` | 1080x2400 (9:20), 69 KB | **A:** terço de cristal nítido; faixa central calma para o texto |
| `assets/images/fundo_celular_discreto.webp` | 1080x2400 (9:20), 24 KB | **B:** contas desfocadas nas bordas |
| `assets/images/fundo_tablet_destaque.webp` | 1600x2560 (5:8), 106 KB | tablet, composição A |
| `assets/images/fundo_tablet_discreto.webp` | 1600x2560 (5:8), 32 KB | tablet, composição B |
| `assets/branding/icone_1024.png` | 1024x1024 | ícone (fonte): fundo amarelo em degradê e cruz branca |
| `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` + `drawable/ic_launcher_{background,foreground,monochrome}.xml` | vetores 108 dp | ícone adaptativo (Android 8+), com versão monocromática para ícones temáticos |
| `android/app/src/main/res/mipmap-*/ic_launcher.png` | 48 a 192 px | ícone legado (Android 7), gerado por `tools/icone/gerar_icone.py` (requer Pillow) |
| `android/app/src/main/res/drawable-xxhdpi/splash_logo.png` | 864x864 (= 288 dp), transparente | gerado pelo Blender; **não é mais usado no lado nativo** (o splash nativo é só marfim, `launch_background.xml` e `splash_blank.xml`) |
| `assets/images/splash_logo.png` | 864x864, transparente | cópia do anterior, usada pelo splash dentro do app (`SplashGate`, 5 s; toque pula). O splash nativo (só marfim) some no primeiro quadro e o logo aparece com fade neste splash, uma única vez. Se trocar o logo, atualizar as duas cópias |

Todos os fundos são retrato (celular e tablet em pé). Só `assets/images/` está registrado no `pubspec.yaml`; o app ainda não usa os fundos (tarefa 4) e a escolha entre A e B está pendente.

## Como regenerar

Veja `tools/blender/README.md`. Tudo sai de `tools/blender/render.py` (Blender 5.3, Cycles, semente fixa) e `postprocess.py`.

## Peças do terço (`assets/rosary/`)

O terço da tela inicial é montado no app com imagens renderizadas no Blender, com fundo transparente. O app posiciona as imagens pela geometria do terço (`RosaryGeometry`); o brilho e o estado das contas (rezada, atual, ainda não rezada) continuam sendo desenhados em código.

| Arquivo | Tamanho | Peça |
|---|---|---|
| `conta_cristal.webp` | 256x256 | conta lapidada de cristal, com leve tom de gelo para destacar do fundo claro |
| `conta_ouro.webp` | 256x256 | conta de ouro (Pai-Nosso) |
| `medalha.webp` | 384x512 | medalha oval com aro duplo, fio de contas e flor em relevo |
| `crucifixo.webp` | 320x512 | cruz dourada com pontas em trevo, rosácea central e plaquinha (sem imagem religiosa figurativa) |

Gerado por `tools/blender/render_pecas.py` (uma peça por execução) e convertido por `postprocess.py`. Total: cerca de 65 KB. Se o app não conseguir carregar as imagens, ele desenha o terço só com gradientes.

## Créditos e licença

- **Todos os assets foram modelados e renderizados do zero no Blender**, por script (`tools/blender/render.py`), sem texturas, modelos, HDRIs ou imagens de terceiros. Materiais, formas (contas lapidadas, medalha, crucifixo) e luzes são procedurais.
- `images.jpg` (terço de cristal com contas douradas) foi usada **somente como referência visual** de estilo. Nenhum pixel dela entra nos assets. **Ressalva:** a origem e a licença dessa imagem são desconhecidas; ela fica no repositório apenas como referência de design e não deve ser redistribuída com o app.
- O texto de apoio `Oracao-do-terco-1-2048.webp` não é asset visual do app.

## Contraste do texto sobre o fundo

Texto `#2B2822` sobre a **faixa calma** de cada fundo, razão WCAG calculada sobre o **pior pixel** da faixa (meta: >= 4,5:1). A faixa é a região onde o texto da oração será desenhado.

| Fundo | Faixa (largura x altura) | Pior pixel | Média |
|---|---|---|---|
| celular destaque | 5-95% x 15-60% | 11,36:1 | 11,96:1 |
| celular discreto | 20-80% x 10-90% | 11,46:1 | 12,01:1 |
| tablet destaque | 5-95% x 22-47% | 11,43:1 | 11,96:1 |
| tablet discreto | 20-80% x 10-90% | 11,46:1 | 12,01:1 |

Todas acima de 4,5:1 (o `postprocess.py` imprime esses números). Fora das faixas há contas, ouro e cristal (o ouro tem contraste menor com o texto escuro): na variante A, topo (cerca de 0-15% da altura) e rodapé (a partir de cerca de 60% no celular e 47% no tablet) são decorativos; na B, as bordas laterais. Não coloque texto sobre essas áreas.

## Notas de direção de arte

- Variante A segue a referência: cristal facetado, contas douradas intercaladas, correntinha, medalha oval e crucifixo dourados, em curva em S, com o terço enquadrando a faixa central. O app desenhará o próprio terço animado por cima na tarefa 4.
- O ícone mudou (task do ícone): o antigo, com o terço em fundo pérola, ficava ilegível dentro da máscara redonda do launcher (círculo branco com retângulo cinza). O novo é adaptativo, com fundo amarelo e cruz branca, inspirado em ícones chapados como o do WhatsApp. Se mudar o desenho, atualizar os vetores e o `CROSS` do script juntos.
