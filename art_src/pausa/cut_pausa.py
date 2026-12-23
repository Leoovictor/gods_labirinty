"""Recorta a moldura de pausa, preenche o centro com azul-noite e alonga as laterais para caber o texto."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(D))
from corte import keyed, crop, shrink
PX = 5          # um pixel da arte original
EXTRA = 18      # linhas a mais nas laterais
a = np.asarray(shrink(crop(keyed(D + '/moldura.png')), 1 / PX)).copy()
r, g, b = (a[..., i].astype(int) for i in range(3))
a[(a[..., 3] > 0) & (b > g + 12) & (r > g + 25)] = (46, 22, 8, 255)      # sobra do magenta vira contorno bronze
h = a.shape[0]; y = h // 2 + 6
a = np.concatenate([a[:y], a[y - EXTRA:y], a[y:]])
lab, _ = ndi.label(a[..., 3] == 0)
inside = lab == lab[a.shape[0] // 2, a.shape[1] // 2]
assert not inside[0].any() and not inside[:, 0].any(), 'a moldura tem um furo'
a[inside] = (16, 22, 51, 255)
Image.fromarray(a).save(D + '/../../assets/pause_frame.png'); print(a.shape)
