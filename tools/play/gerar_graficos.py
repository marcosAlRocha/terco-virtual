"""Gera os gráficos da ficha da Play Store a partir dos assets do app.

Saídas em `store/play/`:
  - icone_512.png            (512x512, exigido pela Play)
  - grafico_destaque.png     (1024x500, sem transparência)

Requer Pillow. Uso: python tools/play/gerar_graficos.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "store" / "play"
FONTES = Path("C:/Windows/Fonts")

MARFIM = (251, 248, 241)
PEROLA = (230, 227, 220)
DOURADO_PROFUNDO = (110, 85, 22)
TINTA = (43, 40, 34)


def fonte(nome: str, tamanho: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTES / nome), tamanho)


def icone_512() -> Image.Image:
    icone = Image.open(RAIZ / "assets/branding/icone_1024.png").convert("RGB")
    return icone.resize((512, 512), Image.LANCZOS)


def degrade_vertical(largura: int, altura: int) -> Image.Image:
    base = Image.new("RGB", (largura, altura), MARFIM)
    topo, fundo = MARFIM, PEROLA
    pixels = base.load()
    for y in range(altura):
        t = y / (altura - 1)
        cor = tuple(round(topo[i] + (fundo[i] - topo[i]) * t) for i in range(3))
        for x in range(largura):
            pixels[x, y] = cor
    return base


def contas(largura: int, y: int, tamanho: int) -> Image.Image:
    """Fileira de contas (cristal, com uma de ouro a cada cinco) na base."""
    camada = Image.new("RGBA", (largura, tamanho + 8), (0, 0, 0, 0))
    cristal = Image.open(RAIZ / "assets/rosary/conta_cristal.webp").convert("RGBA")
    ouro = Image.open(RAIZ / "assets/rosary/conta_ouro.webp").convert("RGBA")
    passo = tamanho + 2
    for i, x in enumerate(range(0, largura, passo)):
        conta = ouro if i % 6 == 5 else cristal
        camada.alpha_composite(conta.resize((tamanho, tamanho), Image.LANCZOS), (x, 4))
    return camada


def grafico_destaque() -> Image.Image:
    img = degrade_vertical(1024, 500).convert("RGBA")

    icone = icone_512().resize((300, 300), Image.LANCZOS).convert("RGBA")
    mascara = Image.new("L", icone.size, 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, 299, 299), radius=64, fill=255)
    img.paste(icone, (84, 100), mascara)

    desenho = ImageDraw.Draw(img)
    desenho.text((440, 150), "Terço Virtual", font=fonte("georgiab.ttf", 70), fill=DOURADO_PROFUNDO)
    desenho.text((444, 250), "Reze o terço com leitura em voz alta,",
                 font=fonte("segoeui.ttf", 30), fill=TINTA)
    desenho.text((444, 292), "sem internet e sem anúncios.",
                 font=fonte("segoeui.ttf", 30), fill=TINTA)

    img.alpha_composite(contas(1024, 450, 44), (0, 452))
    return img.convert("RGB")


if __name__ == "__main__":
    SAIDA.mkdir(parents=True, exist_ok=True)
    icone_512().save(SAIDA / "icone_512.png", optimize=True)
    grafico_destaque().save(SAIDA / "grafico_destaque.png", optimize=True)
    print("ok:", sorted(p.name for p in SAIDA.glob("*.png")))
