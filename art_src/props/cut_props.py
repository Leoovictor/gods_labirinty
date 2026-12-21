"""Recorta props_sheet.png (grade 4x2 em verde chroma) para ../../assets/: vasos quebráveis, gotas de cura, moedas, cacos.
Cada peça vira uma imagem do tamanho do objeto, com a base na última linha (pés no chão, como os sprites)."""
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / 'assets'
# (nome, altura em px no jogo; o herói tem ~30 px)
ITEMS = [('prop_pot', 17), ('prop_amphora', 24), ('prop_crate', 19), ('prop_urn', 24),
         ('drop_heal_small', 11), ('drop_heal_big', 15), ('drop_coins', 9), ('prop_shards', 9)]


def key(im):
    a = np.asarray(im.convert('RGB')).astype(np.int32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    green = (g > 110) & (g > r + 40) & (g > b + 40)
    alpha = np.where(green, 0, 255).astype(np.uint8)
    rgba = np.dstack([a.astype(np.uint8), alpha])
    clear = alpha == 0
    near = np.zeros_like(clear)
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            near |= np.roll(np.roll(clear, dy, 0), dx, 1)
    edge = (alpha == 255) & near & (g > r + 25) & (g > b + 25)
    rgba[edge, 1] = ((r[edge] + b[edge]) // 2).astype(np.uint8)
    return Image.fromarray(rgba, 'RGBA')


sheet = key(Image.open(HERE / 'props_sheet.png'))
W, H = sheet.size
for i, (name, h) in enumerate(ITEMS):
    cx, cy = i % 4, i // 4
    cell = sheet.crop((cx * W // 4, cy * H // 2, (cx + 1) * W // 4, (cy + 1) * H // 2))
    bbox = cell.getchannel('A').point(lambda v: 255 if v > 0 else 0).getbbox()
    part = cell.crop(bbox)
    s = h / part.height
    small = part.resize((max(1, round(part.width * s)), h), Image.BOX)
    a = np.asarray(small).copy()
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    Image.fromarray(a, 'RGBA').save(OUT / f'{name}.png')
    print(name, small.size)
