"""Objetos sagrados em 3D para a abertura: cada desenho do ChatGPT (itens.png) vira um relevo de cubinhos, gordo no meio e
fino na borda, igual na frente e atrás. Grava ../intro_anim/assets/itens.json = {deus: {h, pos[], col[], idx[]}} para temple.js.
Uso: ~/lemo-opuscar/.venv/bin/python make_itens.py"""
import json, os, sys
import numpy as np
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
GODS = ['tupa', 'jaci', 'iara', 'curupira']
N = 64                                            # altura em cubinhos
FAT = dict(tupa=.55, jaci=.8, iara=1.0, curupira=.8)   # quanto o objeto engorda para a frente
MAXZ = dict(tupa=6, jaci=8, iara=17, curupira=12)
out = {}
for g, c in zip(GODS, objects(keyed(os.path.join(HERE, 'itens.png')), 1, 4)):
    c = crop(c); w = round(c.width * N / c.height); a = np.asarray(c)
    ys = ((np.arange(N) + .5) * c.height / N).astype(int); xs = ((np.arange(w) + .5) * c.width / w).astype(int)
    v = a[ys][:, xs]; m = v[..., 3] > 0
    m = ndi.binary_opening(m, iterations=1) | (m & (ndi.uniform_filter(m.astype(float), 3) > .45))
    rgb = v[..., :3].astype(float); lum = rgb.mean(2); edge = m & ~ndi.binary_erosion(m, iterations=2)
    i = ndi.distance_transform_edt(~m | (edge & (lum < 80)), return_distances=False, return_indices=True); rgb = rgb[i[0], i[1]]   # sem contorno preto na borda
    d = ndi.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1]; z = np.sqrt(np.clip(2 * d * MAXZ[g] - np.minimum(d, MAXZ[g]) ** 2, 0, None)) * FAT[g]
    z = ndi.gaussian_filter(z, .8); T = np.where(m, np.maximum(1, np.round(z)), 0).astype(int); D = T.max() + 1
    vox = np.zeros((N + 2, w + 2, 2 * D + 2), bool)
    for y, x in zip(*np.nonzero(m)): vox[y + 1, x + 1, D + 1 - T[y, x]:D + 1 + T[y, x]] = True
    pos, col, idx = [], [], []
    for (dy, dx, dz) in [(0, 0, 1), (0, 0, -1), (0, 1, 0), (0, -1, 0), (1, 0, 0), (-1, 0, 0)]:
        f = vox & ~np.roll(vox, (-dy, -dx, -dz), (0, 1, 2)); n = np.array([dx, -dy, dz])
        t1 = np.array([1, 0, 0]) if dx == 0 else np.array([0, 1, 0]); t2 = np.cross(n, t1); sh = 1.0 if dz else (.86 if dx else (1.06 if dy < 0 else .7))
        for y, x, k in zip(*np.nonzero(f)):
            p = np.array([x - 1 - w / 2 + .5, N - (y - 1) - .5, k - D - 1 + .5]); b = len(pos) // 3
            for s, r in [(-1, -1), (1, -1), (1, 1), (-1, 1)]: pos += (p + (n + t1 * s + t2 * r) / 2).round(1).tolist()
            q = (np.clip(rgb[y - 1, x - 1] * sh, 0, 255)).astype(int).tolist(); col += q * 4; idx += [b, b + 1, b + 2, b, b + 2, b + 3]
    out[g] = dict(h=N, pos=pos, col=col, idx=idx); print(g, w, 'x', N, 'x', 2 * D, len(idx) // 3, 'triângulos')
json.dump(out, open(os.path.join(HERE, '..', 'intro_anim', 'assets', 'itens.json'), 'w'), separators=(',', ':'))
