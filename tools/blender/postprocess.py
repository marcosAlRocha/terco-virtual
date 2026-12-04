"""Converte os renders em assets do app e mede o contraste do texto sobre o fundo.

Uso (depois de rodar render.py para todas as variantes):

    blender -b -P tools/blender/postprocess.py

Gera:
    assets/images/fundo_{celular,tablet}_{destaque,discreto}.webp   (< 500 KB)
    assets/branding/icone_1024.png
    android/app/src/main/res/mipmap-*/ic_launcher.png
    android/app/src/main/res/drawable-xxhdpi/splash_logo.png
    assets/rosary/{conta_cristal,conta_ouro,medalha,crucifixo}.webp   (peças do terço, com transparência)

E imprime a razão de contraste WCAG do texto #2B2822 sobre a faixa calma de cada fundo.
"""

import os
import sys

import bpy
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "tools", "blender", "out")
TEXT_COLOR = (0x2B, 0x28, 0x22)
WEBP_LIMIT = 500 * 1024

# Faixa calma (fração da largura/altura) onde o texto de oração é desenhado.
CALM_BANDS = {
    "phone_destaque": (0.05, 0.95, 0.15, 0.60),
    "phone_discreto": (0.20, 0.80, 0.10, 0.90),
    "tablet_destaque": (0.05, 0.95, 0.22, 0.47),
    "tablet_discreto": (0.20, 0.80, 0.10, 0.90),
}

WEBP_NAMES = {
    "phone_destaque": "fundo_celular_destaque.webp",
    "phone_discreto": "fundo_celular_discreto.webp",
    "tablet_destaque": "fundo_tablet_destaque.webp",
    "tablet_discreto": "fundo_tablet_discreto.webp",
}

MIPMAPS = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}


def load(name):
    img = bpy.data.images.load(os.path.join(OUT, f"{name}.png"))
    img.colorspace_settings.name = "Non-Color"  # valores crus (sRGB 0..1), sem conversão
    return img


def pixels(img):
    w, h = img.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    return buf.reshape(h, w, 4)  # linha 0 = base da imagem (convenção do Blender)


def srgb_to_linear(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def luminance(rgb):
    lin = srgb_to_linear(rgb)
    return 0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2]


def contrast(l_text, l_bg):
    hi, lo = max(l_text, l_bg), min(l_text, l_bg)
    return (hi + 0.05) / (lo + 0.05)


def save(img, path, fmt, quality=90, rgba=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene = bpy.context.scene
    st = scene.render.image_settings
    st.file_format = fmt
    st.color_mode = "RGBA" if rgba else "RGB"
    if fmt == "WEBP":
        st.quality = quality
    elif fmt == "PNG":
        st.compression = 100
    img.save_render(path, scene=scene)
    return os.path.getsize(path)


def resized(name, size):
    """Cópia redimensionada em passos de metade (evita serrilhado nos ícones pequenos)."""
    img = load(name)
    img.name = f"{name}_{size}"
    cur = img.size[0]
    while cur // 2 > size:
        cur //= 2
        img.scale(cur, cur)
    img.scale(size, size)
    return img


SPLASH_CANVAS = 864
SPLASH_INNER = 536  # ~62% do quadro, dentro do círculo seguro de 576 px (192 dp)


def padded(img, canvas):
    """Centraliza a imagem quadrada num quadro transparente maior."""
    inner = img.size[0]
    px = np.array(img.pixels[:], dtype=np.float32).reshape(inner, inner, 4)
    out_px = np.zeros((canvas, canvas, 4), dtype=np.float32)
    off = (canvas - inner) // 2
    out_px[off : off + inner, off : off + inner] = px
    out = bpy.data.images.new("splash_padded", canvas, canvas, alpha=True)
    out.pixels.foreach_set(out_px.ravel())
    return out


PIECES = ["conta_cristal", "conta_ouro", "medalha", "crucifixo"]


def export_pieces():
    """Peças do terço (render_pecas.py): WebP com transparência em assets/rosary/."""
    for name in PIECES:
        src = os.path.join(OUT, f"peca_{name}.png")
        if not os.path.exists(src):
            print(f"PECA {name}: peca_{name}.png não encontrado em {OUT}, ignorada")
            continue
        img = load(f"peca_{name}")
        dest = os.path.join(ROOT, "assets", "rosary", f"{name}.webp")
        size = save(img, dest, "WEBP", 90, rgba=True)
        print(f"PECA {dest}: {img.size[0]}x{img.size[1]}, {size / 1024:.0f} KB")


def main():
    contrast_report = {}
    for variant, fname in WEBP_NAMES.items():
        img = load(variant)
        w, h = img.size
        quality = 90
        dest = os.path.join(ROOT, "assets", "images", fname)
        size = save(img, dest, "WEBP", quality)
        while size > WEBP_LIMIT and quality > 40:
            quality -= 5
            size = save(img, dest, "WEBP", quality)
        print(f"WEBP {fname}: {w}x{h}, {size / 1024:.0f} KB (qualidade {quality})")

        px = pixels(img)[..., :3]
        x0, x1, y0, y1 = CALM_BANDS[variant]
        # Blender guarda a linha 0 na base; a faixa é dada a partir do topo.
        rows = slice(int(h * (1 - y1)), int(h * (1 - y0)))
        band = px[rows, int(w * x0) : int(w * x1)]
        lum = luminance(band)
        l_text = float(luminance(np.array(TEXT_COLOR, dtype=np.float32) / 255.0))
        worst = contrast(l_text, float(lum.min()))
        mean = contrast(l_text, float(lum.mean()))
        contrast_report[variant] = (worst, mean)
        print(f"CONTRASTE {variant}: pior pixel {worst:.2f}:1, média {mean:.2f}:1 (faixa x {x0}-{x1}, y {y0}-{y1})")

    # Ícone
    icon_dest = os.path.join(ROOT, "assets", "branding", "icone_1024.png")
    print(f"ÍCONE {icon_dest}: {save(load('icon'), icon_dest, 'PNG') / 1024:.0f} KB")
    for density, size in MIPMAPS.items():
        dest = os.path.join(ROOT, "android", "app", "src", "main", "res", f"mipmap-{density}", "ic_launcher.png")
        save(resized("icon", size), dest, "PNG")
        print(f"MIPMAP {density}: {size}x{size}")

    # Splash: quadro transparente de 864 px em xxhdpi = 288 dp (tamanho do ícone do splash do Android 12).
    # O sistema recorta o ícone num círculo de 2/3 do quadro (192 dp), então o logo fica centralizado
    # com margem transparente, ocupando cerca de 62% do quadro para o anel não ser cortado.
    splash_dest = os.path.join(ROOT, "android", "app", "src", "main", "res", "drawable-xxhdpi", "splash_logo.png")
    size = save(padded(resized("logo", SPLASH_INNER), SPLASH_CANVAS), splash_dest, "PNG", rgba=True)
    print(f"SPLASH {splash_dest}: {size / 1024:.0f} KB")

    export_pieces()

    ok = all(worst >= 4.5 for worst, _ in contrast_report.values())
    print("CONTRASTE AA (>= 4.5:1) em todas as faixas:", "SIM" if ok else "NAO")


main()
sys.exit(0)
