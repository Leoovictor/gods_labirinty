"""Recorta enemy_death_sheet.png (4x4: draugr, feiticeira, lobo de gelo, obsessor) para ../../assets/<vilão>_death_01..04.png.
Escala de cada linha = altura do vilão em pé no jogo; os quadros mantêm o lugar na célula (o corpo cai para o lado certo),
base de todos no chão do quadro. Quadro 64x48 (mais largo que os 48 de antes, para caber deitado).
Uso: ~/lemo-opuscar/.venv/bin/python cut_death.py"""
import os, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'sprites'))
from cut_sprites import keyed, quantized, cells_of, OUT

ROWS = [('draugr', 30), ('sorceress', 31), ('frostwolf', -31), ('obsessor', 28)]   # altura em pé no jogo (px)
# negativo = medir pelo comprimento do corpo deitado (último quadro): o lobo empina no 1º quadro e ficaria pequeno
CANVAS = (64, 48)

sheet = keyed(os.path.join(HERE, 'enemy_death_sheet.png'))
cells, cw = cells_of(sheet, 4, 4)
for r, (name, ref_h) in enumerate(ROWS):
    boxes = [c.getbbox() for c in cells[r]]
    scale = ref_h / (boxes[0][3] - boxes[0][1]) if ref_h > 0 else -ref_h / (boxes[3][2] - boxes[3][0])
    anchor = (boxes[0][0] + boxes[0][2]) / 2          # centro do vilão em pé no 1º quadro
    base = max(b[3] for b in boxes)
    strip = Image.new('RGBA', (sum(c.width for c in cells[r]), cells[r][0].height))
    for i, c in enumerate(cells[r]):
        strip.alpha_composite(c, (i * c.width, 0))
    palette = strip.convert('RGB').quantize(colors=20, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    for i, (cell, b) in enumerate(zip(cells[r], boxes)):
        part = cell.crop(b)
        small = part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale))), Image.BOX)
        x = round(CANVAS[0] / 2 + (b[0] - anchor) * scale)
        y = round(CANVAS[1] - (base - b[1]) * scale)
        x = max(0, min(CANVAS[0] - small.width, x))
        frame = Image.new('RGBA', CANVAS)
        frame.alpha_composite(quantized(small, palette), (x, max(0, y)))
        frame.save(os.path.join(OUT, f'{name}_death_{i + 1:02d}.png'))
    print(name, 'escala %.3f' % scale)
