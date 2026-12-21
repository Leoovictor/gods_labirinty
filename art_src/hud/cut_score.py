"""Recorta score_sheet.png (3 peças em verde chroma) para ../../assets/: score_frame, score_medal, combo_frame.
Uso: ~/lemo-opuscar/.venv/bin/python cut_score.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets')
SCALE = 4          # mesmo tamanho de pixel das barras de vida

a = np.asarray(Image.open(os.path.join(HERE, 'score_sheet.png')).convert('RGB')).astype(np.float32)
key = np.median(a[:10, :10].reshape(-1, 3), 0)
alpha = np.sqrt(((a - key) ** 2).sum(2)) > 90
alpha = ndi.binary_fill_holes(ndi.binary_opening(alpha, iterations=2))
g = a[..., 1]; m = np.maximum(a[..., 0], a[..., 2])
edge = ndi.binary_dilation(~alpha, iterations=3) & alpha
a[..., 1] = np.where(edge & (g > m + 8), m + 8, g)
lab, n = ndi.label(ndi.binary_dilation(alpha, iterations=6))     # junta a chama ao pedestal do combo
objs = sorted(ndi.find_objects(lab), key=lambda s: -(s[0].stop - s[0].start) * (s[1].stop - s[1].start))[:3]
objs.sort(key=lambda s: (s[0].start > a.shape[0] * 0.45, s[1].start))   # topo primeiro, depois esquerda→direita
for name, sl in zip(['score_frame', 'score_medal', 'combo_frame'], objs):
    rgba = np.dstack([a[sl], alpha[sl] * 255]).astype('uint8')
    im = Image.fromarray(rgba, 'RGBA')
    im = im.resize((max(1, im.width // SCALE), max(1, im.height // SCALE)), Image.NEAREST)
    im.save(os.path.join(OUT, name + '.png'))
    print(name, im.size)
