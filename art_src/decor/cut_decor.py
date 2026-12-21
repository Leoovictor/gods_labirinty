"""Recorta decor_sheet.png (grade 4x2 em verde chroma) para ../../assets/: vasos quebráveis, gotas de cura, moedas, cacos.
Cada peça vira uma imagem do tamanho do objeto, com a base na última linha (pés no chão, como os sprites)."""
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent.parent / 'assets'
# (nome, altura em px no jogo; o herói tem ~30 px)
ITEMS = [('decor_01', 17), ('decor_02', 24), ('decor_03', 30), ('decor_04', 15),
         ('decor_05', 14), ('decor_06', 12), ('decor_07', 13), ('decor_08', 20),
         ('decor_09', 19), ('decor_10', 22), ('decor_11', 30), ('decor_12', 22)]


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


sheet = key(Image.open(HERE / 'decor_sheet.png'))
W, H = sheet.size
for i, (name, h) in enumerate(ITEMS):
    cx, cy = i % 4, i // 4   # grade 4x3
    cell = sheet.crop((cx * W // 4, cy * H // 3, (cx + 1) * W // 4, (cy + 1) * H // 3))
    # maior faixa contínua de linhas com pixels: ignora respingos da linha de cima/baixo da grade
    al = np.asarray(cell.getchannel('A')) > 0
    rows = al.sum(1) > 2
    best, cur, start, bs = 0, 0, 0, 0
    for y, on in enumerate(list(rows) + [False]):
        if on:
            if cur == 0:
                start = y
            cur += 1
        else:
            if cur > best:
                best, bs = cur, start
            cur = 0
    band = al[bs:bs + best]
    cols = np.where(band.any(0))[0]
    bbox = (int(cols[0]), bs, int(cols[-1]) + 1, bs + best)
    part = cell.crop(bbox)
    s = h / part.height
    small = part.resize((max(1, round(part.width * s)), h), Image.BOX)
    a = np.asarray(small).copy()
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    Image.fromarray(a, 'RGBA').save(OUT / f'{name}.png')
    print(name, small.size)
