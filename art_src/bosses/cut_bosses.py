"""Recorta boss_<id>_sheet.png (4x4: andar, ataque, especial, tonto/queda) para ../../assets/boss_<id>_<pose>_01..04.png.
Uma escala por chefe (altura em pé em px de jogo), base no chão da célula, quadro 176x128.
Uso: ~/lemo-opuscar/.venv/bin/python cut_bosses.py [id ...]"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'sprites'))
from cut_sprites import keyed, quantized, OUT

HEIGHT = {'jarl': 58, 'volva': 58, 'hati': 46, 'thrym': 78}    # altura do 1º quadro no jogo (herói = 29)
POSES = ['walk', 'attack', 'special', 'down']
CANVAS = (176, 128)


def split(sheet):
    """Separa os 16 desenhos por componente (chifres e armas às vezes passam da célula): cada pedaço vai para a célula do seu centro."""
    a = np.asarray(sheet)
    lab, n = ndi.label(ndi.binary_dilation(a[..., 3] > 0, iterations=3))
    ch, cw = a.shape[0] / 4, a.shape[1] / 4
    out = [[np.zeros_like(a) for _ in range(4)] for _ in range(4)]
    for i, c in enumerate(ndi.center_of_mass(np.ones_like(lab), lab, range(1, n + 1))):
        m = lab == i + 1
        if (m & (a[..., 3] > 0)).sum() < 40:
            continue
        r, k = min(3, int(c[0] / ch)), min(3, int(c[1] / cw))
        out[r][k][m] = a[m]
    return [[Image.fromarray(x, 'RGBA') for x in row] for row in out], cw


for name in sys.argv[1:] or HEIGHT:
    cells, cw = split(keyed(os.path.join(HERE, f'boss_{name}_sheet.png')))
    b0 = cells[0][0].getbbox()
    scale = HEIGHT[name] / (b0[3] - b0[1])
    allc = Image.new('RGB', (cells[0][0].width, cells[0][0].height * 4))
    strip = Image.new('RGBA', cells[0][0].size)
    for row in cells:
        for c in row:
            strip.alpha_composite(c)
    palette = strip.convert('RGB').quantize(colors=40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    done = {}
    for r, pose in enumerate(POSES):
        boxes = [c.getbbox() for c in cells[r]]
        base = max(b[3] for b in boxes if b)
        for i, (c, b) in enumerate(zip(cells[r], boxes)):
            part = c.crop(b)
            small = part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale))), Image.BOX)
            x = round(CANVAS[0] / 2 + (b[0] - (i + .5) * cw) * scale)
            y = round(CANVAS[1] - (base - b[1]) * scale)
            x = max(0, min(CANVAS[0] - small.width, x))
            f = Image.new('RGBA', CANVAS)
            f.alpha_composite(quantized(small, palette), (x, max(0, y)) if small.height <= CANVAS[1] else (x, 0))
            f.save(os.path.join(OUT, f'boss_{name}_{pose}_{i + 1:02d}.png'))
            done[pose, i] = f
    for i, k in enumerate([1, 2, 2, 3]):
        f = done['down', k]
        b = f.getbbox()                                   # corpo encostado no chão
        g = Image.new('RGBA', CANVAS)
        g.alpha_composite(f.crop(b), (b[0], CANVAS[1] - (b[3] - b[1])))
        g.save(os.path.join(OUT, f'boss_{name}_death_{i + 1:02d}.png'))
    print(name, 'escala %.3f' % scale)
    prev = Image.new('RGBA', (176 * 4, 128 * 4), (40, 42, 70, 255))
    for (pose, i), f in done.items():
        prev.alpha_composite(f, (i * 176, POSES.index(pose) * 128))
    prev.save(f'/private/tmp/claude-501/s/813103895888/scratchpad/prev_{name}.png')
