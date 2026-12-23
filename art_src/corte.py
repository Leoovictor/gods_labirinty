"""Funções de recorte usadas pelas folhas com fundo magenta (armas, fases, mapa)."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def keyed(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    bg = np.median(a[:8, :8].reshape(-1, 3), 0)
    alpha = np.sqrt(((a - bg) ** 2).sum(2)) > 130
    return Image.fromarray(np.dstack([a, ndi.binary_opening(alpha, iterations=1) * 255]).astype(np.uint8), 'RGBA')


def shrink(part, scale):
    """Reduz com a cor média só dos pixels opacos (sem franja magenta)."""
    w, h = max(1, round(part.width * scale)), max(1, round(part.height * scale))
    a = np.asarray(part).astype(np.float32); al = a[..., 3:] / 255
    pre = Image.fromarray((np.dstack([a[..., :3] * al, a[..., 3]])).astype(np.uint8), 'RGBA')
    s = np.asarray(Image.merge('RGBA', [c.resize((w, h), Image.BOX) for c in pre.split()])).astype(np.float32)
    k = np.maximum(s[..., 3:] / 255, .01)
    rgb = np.clip(s[..., :3] / k, 0, 255); on = s[..., 3] > 110
    m = (rgb[..., 0] > rgb[..., 1] + 90) & (rgb[..., 2] > rgb[..., 1] + 90) & (abs(rgb[..., 0] - rgb[..., 2]) < 70)
    rgb[m] = (24, 16, 34)
    return Image.fromarray(np.dstack([rgb, on * 255]).astype(np.uint8), 'RGBA')


def cells(im, rows, cols):
    w, h = im.width / cols, im.height / rows
    return [im.crop((int(c * w), int(r * h), int((c + 1) * w), int((r + 1) * h))) for r in range(rows) for c in range(cols)]


def crop(im):
    return im.crop(im.getbbox())


def fit(im, size):
    return shrink(im, size / max(im.size))


def objects(im, rows, cols, grow=6):
    """Como cells(), mas cada desenho vai inteiro para a célula do seu centro (não corta quem passa da grade)."""
    a = np.asarray(im); lab, n = ndi.label(ndi.binary_dilation(a[..., 3] > 0, iterations=grow)); out = []
    H, W = lab.shape; which = {}
    for i, (y, x) in enumerate(ndi.center_of_mass(lab > 0, lab, range(1, n + 1)), 1): which.setdefault((int(y * rows / H), int(x * cols / W)), []).append(i)
    for r in range(rows):
        for c in range(cols):
            m = np.isin(lab, which.get((r, c), [])); b = a.copy(); b[~m] = 0; out.append(Image.fromarray(b))
    return out
