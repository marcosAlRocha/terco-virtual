"""Gera o ícone (fonte 1024 px e PNGs legados por densidade).

O desenho é o mesmo dos vetores em `android/app/src/main/res/drawable/ic_launcher_*.xml`:
fundo amarelo em degradê e cruz branca. Uso, na raiz do projeto: `python tools/icone/gerar_icone.py`.
Requer Pillow.
"""
from PIL import Image, ImageDraw

TOP, BOTTOM = (255, 213, 74), (242, 169, 0)
# Cruz no espaço de 108 (mesmas coordenadas do vetor): (x0, y0, x1, y1).
CROSS = [(49, 26, 59, 82), (39, 38, 69, 48)]


def gradient(size):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (0.3 * x + 0.7 * y) / size  # diagonal suave
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM))
    return img


def draw_cross(img, scale, fill, dy=0.0):
    """Desenha a cruz numa camada própria e compõe, para a transparência valer."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x0, y0, x1, y1 in CROSS:
        d.rectangle([x0 * scale, (y0 + dy) * scale, x1 * scale, (y1 + dy) * scale], fill=fill)
    img.alpha_composite(layer)


def render(size, rounded):
    """Ícone completo; `rounded` aplica cantos arredondados (legado)."""
    big = size * 4
    img = gradient(big).convert("RGBA")
    draw_cross(img, big / 108, (166, 106, 0, 51), dy=1.5)
    draw_cross(img, big / 108, (255, 255, 255, 255))
    if rounded:
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=big * 0.22, fill=255)
        img.putalpha(mask)
    return img.resize((size, size), Image.LANCZOS)


if __name__ == "__main__":
    render(1024, rounded=False).convert("RGB").save("assets/branding/icone_1024.png")
    for folder, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        render(px, rounded=True).save(f"android/app/src/main/res/mipmap-{folder}/ic_launcher.png")
