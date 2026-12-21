"""Recorta logo_a/logo_b (verde chroma) para ../../assets/logo.png e logo_alt.png.
Uso: ~/lemo-opuscar/.venv/bin/python cut_logo.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets')


def cut(src, dst, width=720):
    a = np.asarray(Image.open(os.path.join(HERE, src)).convert('RGB')).astype(np.float32)
    key = np.median(a[:10, :10].reshape(-1, 3), 0)
    dist = np.sqrt(((a - key) ** 2).sum(2))
    alpha = np.clip((dist - 70) / 50, 0, 1)
    solid = ndi.binary_fill_holes(ndi.binary_opening(alpha > .5, iterations=2))
    lab, n = ndi.label(solid)
    sizes = ndi.sum(solid, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 400])     # tira respingos soltos
    alpha = np.where(keep, alpha, 0)
    # tira o reflexo verde só perto da borda transparente
    edge = ndi.binary_dilation(alpha < .5, iterations=3) & (alpha > 0)
    g = a[..., 1]; m = np.maximum(a[..., 0], a[..., 2])
    a[..., 1] = np.where(edge & (g > m + 8), m + 8, g)
    img = Image.fromarray(np.dstack([a, alpha * 255]).astype(np.uint8), 'RGBA')
    img = img.crop(img.getbbox())
    h = round(img.height * width / img.width)
    img.resize((width, h), Image.LANCZOS).save(os.path.join(OUT, dst))
    print(dst, (width, h))


cut('logo_a.png', 'logo.png')
cut('logo_b.png', 'logo_alt.png')
