"""Recorta shop_sheet (4x2), energy_sheet (3x1) e shop_bg para ../../assets/."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).parent.parent / 'relics'))
HERE = Path(__file__).parent
OUT = HERE.parent.parent / 'assets'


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


def cut(sheet, cols, rows, names, size):
    W, H = sheet.size
    for i, nm in enumerate(names):
        cx, cy = i % cols, i // cols
        cell = sheet.crop((cx * W // cols, cy * H // rows, (cx + 1) * W // cols, (cy + 1) * H // rows))
        bbox = cell.getchannel('A').point(lambda v: 255 if v > 0 else 0).getbbox()
        cell = cell.crop(bbox)
        s = max(cell.size)
        sq = Image.new('RGBA', (s, s))
        sq.paste(cell, ((s - cell.width) // 2, (s - cell.height) // 2))
        small = sq.resize((size, size), Image.BOX)
        a = np.asarray(small).copy()
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        Image.fromarray(a, 'RGBA').save(OUT / f'{nm}.png')
        print(nm, bbox)


cut(key(Image.open(HERE / 'shop_sheet.png')), 4, 2,
    ['shop_' + n for n in ['nectar', 'coracao', 'forja', 'fio', 'atena', 'centelha', 'bau', 'sandalias']], 48)
cut(key(Image.open(HERE / 'energy_sheet.png')), 3, 1, ['icon_energy', 'drop_energy', 'energy_orb'], 32)
bg = Image.open(HERE / 'shop_bg.png').convert('RGB')
bg.resize((480, 270), Image.BOX).save(OUT / 'shop_bg.png')
print('shop_bg')
