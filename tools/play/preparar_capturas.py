"""Prepara capturas de tela do emulador para a ficha da Play Store.

Remove a borda de 6 px e ajusta a proporção para no máximo 2:1 (limite da
Play para capturas de celular). Uso:
    python tools/play/preparar_capturas.py <pasta_com_pngs> [saida]
"""
import sys
from pathlib import Path

from PIL import Image

BORDA = 6


def preparar(origem: Path, destino: Path) -> None:
    img = Image.open(origem).convert("RGB")
    w, h = img.size
    img = img.crop((BORDA, BORDA, w - BORDA, h - BORDA))
    w, h = img.size
    if h > 2 * w:  # a Play recusa lado maior que o dobro do menor
        img = img.resize((w, 2 * w), Image.LANCZOS)
    img.save(destino, optimize=True)


if __name__ == "__main__":
    pasta = Path(sys.argv[1])
    saida = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("store/play/capturas")
    saida.mkdir(parents=True, exist_ok=True)
    for png in sorted(pasta.glob("[0-9]_*.png")):
        preparar(png, saida / png.name)
        print("ok:", png.name)
