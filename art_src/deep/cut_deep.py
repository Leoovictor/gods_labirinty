"""Recorta as folhas da fase 3D para ../../assets/deep_*.png e o Zeus de costas para zeus_pf_back*_NN.png.
Uso: ~/lemo-opuscar/.venv/bin/python cut_deep.py"""
import os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets')


def keyed(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    bg = np.median(a[:8, :8].reshape(-1, 3), 0)
    alpha = ndi.binary_opening(np.sqrt(((a - bg) ** 2).sum(2)) > 130, iterations=1)
    return Image.fromarray(np.dstack([a, alpha * 255]).astype(np.uint8), 'RGBA')


def shrink(part, scale):
    """Reduz com a cor média só dos pixels opacos (sem franja magenta)."""
    w, h = max(1, round(part.width * scale)), max(1, round(part.height * scale))
    a = np.asarray(part).astype(np.float32); al = a[..., 3:] / 255
    pre = Image.fromarray((np.dstack([a[..., :3] * al, a[..., 3]])).astype(np.uint8), 'RGBA')
    s = np.asarray(Image.merge('RGBA', [c.resize((w, h), Image.BOX) for c in pre.split()])).astype(np.float32)
    k = np.maximum(s[..., 3:] / 255, .01)
    rgb = np.clip(s[..., :3] / k, 0, 255); on = s[..., 3] > 120
    m = (rgb[..., 0] > rgb[..., 1] + 60) & (rgb[..., 2] > rgb[..., 1] + 60)      # sobra de magenta vira contorno
    rgb[m] = (14, 22, 34)
    return Image.fromarray(np.dstack([rgb, on * 255]).astype(np.uint8), 'RGBA')


def cells(im, rows, cols):
    w, h = im.width / cols, im.height / rows
    return [im.crop((int(c * w), int(r * h), int((c + 1) * w), int((r + 1) * h))) for r in range(rows) for c in range(cols)]


names = ['shroom_blue', 'shroom_big', 'shroom_green', 'fern', 'sprouts', 'leaves', 'crystal', 'column', 'stalactite', 'vines', 'totem', 'bromelia']
for name, c in zip(names, cells(keyed(os.path.join(HERE, 'flora.png')), 3, 4)):
    shrink(c.crop(c.getbbox()), 64 / 340).save(os.path.join(OUT, f'deep_{name}.png'))

# Zeus de costas: mesma altura do sprite de lado, pés na base do quadro
ref = Image.open(os.path.join(OUT, 'zeus_pf_idle_01.png')).convert('RGBA').getbbox()
cs = cells(keyed(os.path.join(HERE, 'zeus_back.png')), 3, 4)
b0 = cs[0].getbbox(); scale = (ref[3] - ref[1]) / (b0[3] - b0[1]); cw = cs[0].width
for i, c in enumerate(cs):
    b = c.getbbox(); s = shrink(c.crop(b), scale)
    f = Image.new('RGBA', (64, 48))
    f.alpha_composite(s, (max(0, round(32 + (b[0] - cw / 2) * scale)), 48 - s.height))
    f.save(os.path.join(OUT, f"zeus_pf_{['backidle', 'backrun', 'backjump'][i // 4]}_{i % 4 + 1:02d}.png"))

Image.open(os.path.join(HERE, 'backdrop.png')).convert('RGB').resize((640, 360), Image.BOX).save(os.path.join(OUT, 'deep_backdrop.png'))
t = Image.open(os.path.join(HERE, 'tiles.png')).convert('RGB'); w, h = t.width // 2, t.height // 2
for i, n in enumerate(['moss', 'rock', 'slab', 'bark']):
    x, y = (i % 2) * w, (i // 2) * h
    t.crop((x + 14, y + 14, x + w - 14, y + h - 14)).resize((96, 96), Image.BOX).save(os.path.join(OUT, f'deep_{n}.png'))

# chapéu do cogumelo saltador: turquesa com pintas claras; e pele do tentáculo
rng = np.random.default_rng(4)
for n, base, spot, k in [('cap', (24, 128, 150), (150, 255, 236), 16), ('skin', (62, 42, 120), (96, 72, 170), 60)]:
    im = Image.new('RGB', (96, 96), base); d = ImageDraw.Draw(im)
    for _ in range(420):
        x, y = rng.integers(0, 96, 2); v = rng.integers(-14, 15); d.rectangle([x, y, x + 3, y + 1], fill=tuple(int(np.clip(q + v, 0, 255)) for q in base))
    for _ in range(k):
        x, y = rng.integers(0, 92, 2); r = int(rng.integers(3, 8)) if n == "cap" else 2
        d.rectangle([x, y + 1, x + r, y + r - 1], fill=spot); d.rectangle([x + 1, y, x + r - 1, y + r], fill=spot)
    im.save(os.path.join(OUT, f'deep_{n}.png'))

prev = Image.new('RGBA', (900, 330), (40, 60, 70, 255)); x = 4
for n in names:
    s = Image.open(os.path.join(OUT, f'deep_{n}.png')); prev.alpha_composite(s, (x, 4)); x += s.width + 6
for i in range(12):
    prev.alpha_composite(Image.open(os.path.join(OUT, f"zeus_pf_{['backidle', 'backrun', 'backjump'][i // 4]}_{i % 4 + 1:02d}.png")), (i * 66, 90))
prev.alpha_composite(Image.open(os.path.join(OUT, 'zeus_pf_idle_01.png')).convert('RGBA'), (800, 90))
for i, n in enumerate(['moss', 'rock', 'slab', 'bark', 'cap', 'skin']):
    prev.paste(Image.open(os.path.join(OUT, f'deep_{n}.png')), (i * 100, 160))
prev.save('/private/tmp/claude-501/s/813103895888/scratchpad/deep_prev.png')

# semente dourada: a chama de energia pintada de ouro
a = np.asarray(Image.open(os.path.join(OUT, 'energy_orb.png')).convert('RGBA')).astype(np.float32)
lum = a[..., :3].max(2) / 255
ramp = np.array([[60, 26, 20], [196, 106, 28], [255, 200, 70], [255, 248, 208]], np.float32)
k = np.clip(lum * 3, 0, 2.999); i = k.astype(int); f = (k - i)[..., None]
Image.fromarray(np.dstack([ramp[i] * (1 - f) + ramp[i + 1] * f, a[..., 3]]).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'deep_seed.png'))
