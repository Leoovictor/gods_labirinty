"""Recorta ui_sheet.png (barra de especial, vida cheia, vida vazia, selo de especial pronto) e
world_map.png (mapa da terra dos Orixás), tira o fundo verde e grava em ../../assets/.
O trilho interno da barra de especial vai para assets/ui.json."""
import json, os
from PIL import Image
import numpy as np
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets')
SCALE = 5

im = np.array(Image.open(os.path.join(HERE, 'ui_sheet.png')).convert('RGBA')).astype(int)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
green = (g > 120) & (g > r + 50) & (g > b + 50)
im[green, 3] = 0
spill = (g > r + 15) & (g > b + 15) & ~green
im[spill, 1] = np.maximum(r, b)[spill]
lab, n = ndimage.label(~green)
boxes = [s for s in ndimage.find_objects(lab) if (s[0].stop - s[0].start) * (s[1].stop - s[1].start) > 4000]
boxes.sort(key=lambda s: (s[0].start > 400, s[1].start))   # linha de cima primeiro, depois da esquerda para a direita
names = ['special_bar', 'life_full', 'life_empty', 'special_ready']
info = {}
for name, s in zip(names, boxes):
    piece = im[s].copy()
    piece[lab[s] == 0, 3] = 0
    h, w = piece.shape[:2]
    small = Image.fromarray(piece.astype('uint8')).resize((max(1, w // SCALE), max(1, h // SCALE)), Image.NEAREST)
    small.save(os.path.join(OUT, name + '.png'))
    print(name, small.size)
    if name == 'special_bar':
        dark = (piece[..., 0] < 40) & (piece[..., 1] < 40) & (piece[..., 2] < 80) & (piece[..., 3] > 0)
        ys, xs = np.where(dark)
        mid = int(np.median(ys))
        row = np.where(dark[mid])[0]
        col = np.where(dark[:, int(np.median(xs))])[0]
        info[name] = {'size': list(small.size), 'slot': [int(row.min() // SCALE) + 1, int(col.min() // SCALE) + 1,
                      int((row.max() - row.min()) // SCALE) - 1, int((col.max() - col.min()) // SCALE) - 1]}
        print(' slot', info[name]['slot'])
json.dump(info, open(os.path.join(OUT, 'ui.json'), 'w'), indent=1)

mp = os.path.join(HERE, 'world_map.png')
if os.path.exists(mp):
    m = Image.open(mp).convert('RGB')
    m.resize((m.width // 4, m.height // 4), Image.NEAREST).save(os.path.join(OUT, 'world_map.png'))
    print('world_map', m.width // 4, m.height // 4)
