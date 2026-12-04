# Fundo e identidade visual (Blender)

Tudo é gerado do zero, por script, com semente fixa: rodar de novo produz as mesmas imagens.

Requisito: Blender 5.3 (testado em 5.3.0). Rode da raiz do repositório:

```bash
BLENDER="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"

# 1) Renders (Cycles, CPU, 128 amostras). Saída em tools/blender/out/ (ignorada pelo git).
for v in phone_destaque tablet_destaque phone_discreto tablet_discreto icon logo; do
  "$BLENDER" -b -P tools/blender/render.py -- --variant $v --samples 128 --out tools/blender/out
done

# 1b) Peças do terço (contas, medalha, crucifixo), com fundo transparente.
for piece in conta_cristal conta_ouro medalha crucifixo; do
  "$BLENDER" -b -P tools/blender/render_pecas.py -- --piece $piece --samples 128 --out tools/blender/out
done

# 2) Assets do app (WebP, ícones, splash, peças em assets/rosary/) e medição de contraste.
"$BLENDER" -b -P tools/blender/postprocess.py
```

## Variantes

| Variante | Tamanho | Uso |
|---|---|---|
| `phone_destaque` | 1080x2400 (9:20, retrato) | **A:** terço de cristal nítido emoldurando uma faixa central calma |
| `phone_discreto` | 1080x2400 (9:20, retrato) | **B:** contas desfocadas (bokeh) nas bordas |
| `tablet_destaque` / `tablet_discreto` | 1600x2560 (5:8, retrato) | mesmas composições para tablet |
| `icon` | 1024x1024 | ícone do app (fundo pérola) |
| `logo` | 1024x1024, transparente | splash |

`terco_destaque.blend` e `terco_discreto.blend` são as cenas montadas (celular), geradas por `render.py --save-blend`.
O `render.py` é a fonte de verdade: a cena é reconstruída por ele a cada execução.

Veja `docs/ASSETS.md` para paleta, créditos e contraste.
