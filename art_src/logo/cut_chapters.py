"""Recorta chapter_sheet.png (3 placas empilhadas, verde chroma) para ../../assets/chapter_1..3.png.
As folhas do capítulo II são verdes: o recorte usa a cor exata do fundo e só tira o que é quase igual a ela.
Uso: ~/lemo-opuscar/.venv/bin/python cut_chapters.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets')
SCALE = 4

a = np.asarray(Image.open(os.path.join(HERE, 'chapter_sheet.png')).convert('RGB')).astype(np.float32)
key = np.median(a[:10, :10].reshape(-1, 3), 0)
dist = np.sqrt(((a - key) ** 2).sum(2))
alpha = ndi.binary_opening(dist > 38, iterations=1)
lab, n = ndi.label(alpha)
sizes = ndi.sum(alpha, lab, range(1, n + 1))
alpha = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 300])
alpha = ndi.binary_fill_holes(alpha)
edge = ndi.binary_dilation(~alpha, iterations=2) & alpha
g = a[..., 1]; m = np.maximum(a[..., 0], a[..., 2])
a[..., 1] = np.where(edge & (g > m + 25), m + 25, g)       # tira só o reflexo forte na borda (folhas continuam verdes)
rows = np.where(alpha.any(1))[0]
# três faixas: separa pelas linhas vazias entre as placas
bands, start = [], rows[0]
for y0, y1 in zip(rows[:-1], rows[1:]):
    if y1 - y0 > 8:
        bands.append((start, y0 + 1)); start = y1
bands.append((start, rows[-1] + 1))
bands = sorted(bands, key=lambda b: b[1] - b[0], reverse=True)[:3]
bands.sort()
for i, (y0, y1) in enumerate(bands):
    sub = alpha[y0:y1]
    cols = np.where(sub.any(0))[0]
    rgba = np.dstack([a[y0:y1, cols[0]:cols[-1] + 1], sub[:, cols[0]:cols[-1] + 1] * 255]).astype('uint8')
    im = Image.fromarray(rgba, 'RGBA')
    im = im.resize((im.width // SCALE, im.height // SCALE), Image.NEAREST)
    im.save(os.path.join(OUT, f'chapter_{i + 1}.png'))
    print(f'chapter_{i + 1}', im.size)
