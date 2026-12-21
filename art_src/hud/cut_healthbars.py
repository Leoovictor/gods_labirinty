"""Recorta healthbar_sheet.png em 3 molduras (zeus, vilão, chefe), tira o fundo verde,
reduz para a escala de pixel do jogo e grava em ../../assets/ junto com a caixa interna (o "trilho")
de cada barra em assets/healthbars.json, para o jogo desenhar o preenchimento por cima."""
import json, os
from PIL import Image
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets')
SCALE = 5            # pixels da imagem gerada por pixel da arte

im = np.array(Image.open(os.path.join(HERE, 'healthbar_sheet.png')).convert('RGBA')).astype(int)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
green = (g > 120) & (g > r + 50) & (g > b + 50)
im[green, 3] = 0
# tira o reflexo verde das bordas
spill = (g > r + 15) & (g > b + 15) & ~green
im[spill, 1] = np.maximum(r, b)[spill]
solid = ~green

rows = np.where(solid.any(axis=1))[0]
bands, start = [], rows[0]
for a, c in zip(rows, rows[1:]):
    if c - a > 20:
        bands.append((start, a)); start = c
bands.append((start, rows[-1]))
names = ['healthbar_zeus', 'healthbar_enemy', 'healthbar_boss']
info = {}
for name, (y0, y1) in zip(names, bands):
    cols = np.where(solid[y0:y1 + 1].any(axis=0))[0]
    x0, x1 = cols[0], cols[-1]
    piece = im[y0:y1 + 1, x0:x1 + 1]
    # trilho: pixels bem escuros (o fundo vazio da barra), na linha do meio da maior faixa escura
    p = piece
    dark = (p[..., 0] < 26) & (p[..., 1] < 26) & (p[..., 2] < 52) & (p[..., 3] > 0)
    cnt = dark.sum(axis=1)
    ys = np.where(cnt > cnt.max() * 0.85)[0]
    mid = ys[len(ys) // 2]
    xs = np.where(dark[mid])[0]
    # maior trecho contínuo de escuro nessa linha
    runs, s0 = [], xs[0]
    for a, c in zip(xs, xs[1:]):
        if c - a > 3:
            runs.append((s0, a)); s0 = c
    runs.append((s0, xs[-1]))
    rx0, rx1 = max(runs, key=lambda t: t[1] - t[0])
    h, w = piece.shape[:2]
    small = Image.fromarray(piece.astype('uint8')).resize((max(1, w // SCALE), max(1, h // SCALE)), Image.NEAREST)
    small.save(os.path.join(OUT, name + '.png'))
    info[name] = {'size': list(small.size),
                  'slot': [int(rx0 // SCALE) + 1, int(ys[0] // SCALE) + 1, int((rx1 - rx0) // SCALE) - 1, int((ys[-1] - ys[0]) // SCALE) - 1]}
    print(name, small.size, info[name]['slot'])
# a moldura de ferro do vilão é tão escura quanto o trilho; caixa medida à mão
info['healthbar_enemy']['slot'] = [6, 5, 104, 12]
json.dump(info, open(os.path.join(OUT, 'healthbars.json'), 'w'), indent=1)
