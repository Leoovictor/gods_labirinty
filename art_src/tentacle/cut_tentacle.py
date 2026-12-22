"""Recorta tentacle_sheet.png (3x4: balanço, bote, ferido/sumindo) para ../../assets/tentacle_<pose>_01..04.png.
Uma escala só, base do tentáculo no centro do quadro 144x104. Uso: ~/lemo-opuscar/.venv/bin/python cut_tentacle.py"""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'sprites'))
from cut_sprites import keyed, quantized, cells_of, OUT

TALL, CANVAS = 92, (144, 104)
cells, cw = cells_of(keyed(os.path.join(HERE, 'tentacle_sheet.png')), 3, 4)
b = cells[0][0].getbbox()
scale = TALL / (b[3] - b[1])
strip = Image.new('RGBA', (cells[0][0].width * 4, cells[0][0].height))
for i, c in enumerate(cells[0][:2] + cells[1][1:3]):
    strip.alpha_composite(c, (i * cells[0][0].width, 0))
palette = strip.convert('RGB').quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
prev = Image.new('RGBA', (CANVAS[0] * 4, CANVAS[1] * 3), (40, 42, 70, 255))
for r, pose in enumerate(['idle', 'attack', 'down']):
    for i, c in enumerate(cells[r]):
        b = c.getbbox()
        a = np.asarray(c)[..., 3]
        xs = np.where(a[b[3] - max(4, (b[3] - b[1]) // 14):b[3]].any(0))[0]
        base = (xs.min() + xs.max()) / 2                   # centro da base cortada
        part = c.crop(b)
        small = part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale))), Image.BOX)
        x = max(0, min(CANVAS[0] - small.width, round(CANVAS[0] / 2 + (b[0] - base) * scale)))
        f = Image.new('RGBA', CANVAS)
        f.alpha_composite(quantized(small, palette), (x, max(0, CANVAS[1] - small.height)))
        f.save(os.path.join(OUT, f'tentacle_{pose}_{i + 1:02d}.png'))
        prev.alpha_composite(f, (i * CANVAS[0], r * CANVAS[1]))
if len(sys.argv) > 1:
    prev.save(sys.argv[1])
print('escala %.3f' % scale)
