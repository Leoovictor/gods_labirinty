"""Terreno, objetos, Zeus andando em 4 direções e a MÁSCARA de onde dá para andar (branco = livre).
Uso: ~/lemo-opuscar/.venv/bin/python cut_mapa.py [prévia.png]
Para mudar por onde se anda, edite AREAS e TRILHAS (pixels de terreno.png, 1672x941) e rode de novo."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
OUT = os.path.join(HERE, '..', '..', 'assets')
AREAS = [(232, 737, 158, 98), (985, 752, 238, 114), (882, 377, 140, 96), (640, 415, 78, 40), (590, 152, 160, 62), (1390, 172, 190, 68)]   # cx, cy, rx, ry
TRILHAS = [   # meia largura, pontos
    (20, [(292, 605), (335, 655), (392, 695), (425, 748)]), (26, [(425, 748), (395, 800), (320, 848), (268, 900)]),
    (20, [(420, 750), (560, 750), (700, 752)]), (24, [(690, 752), (725, 690), (788, 640)]), (22, [(700, 752), (745, 815), (820, 850)]),
    (30, [(790, 645), (790, 485)]), (25, [(788, 490), (770, 430), (735, 380), (690, 345), (640, 330)]), (27, [(640, 332), (606, 235)]),
    (20, [(606, 235), (650, 222), (720, 205), (772, 172), (850, 157), (950, 170), (1060, 183), (1190, 160)]), (22, [(606, 235), (600, 190)])]
im = Image.open(os.path.join(HERE, 'terreno.png')).convert('RGB')
for x, y, k in [(343, 695, -40), (87, 734, 26), (131, 805, 0)]: im.paste(im.crop((x - 13 + k, y - 12 - (k == 0) * 30, x + 13 + k, y + 10 - (k == 0) * 30)), (x - 13, y - 12))   # pedrinhas que pareciam chapéu no herói
mask = Image.new('L', im.size); d = ImageDraw.Draw(mask)
for x, y, a, b in AREAS: d.ellipse([x - a, y - b, x + a, y + b], fill=255)
for r, pts in TRILHAS:
    d.line(pts, fill=255, width=r * 2)
    for x, y in pts: d.ellipse([x - r, y - r, x + r, y + r], fill=255)
im.resize((836, 470), Image.BOX).save(os.path.join(OUT, 'overworld_brasil.png')); mask.resize((418, 235), Image.BOX).point(lambda v: 255 if v > 127 else 0).save(os.path.join(OUT, 'overworld_brasil_walk.png'))

# capítulo dos Orixás: o mapa antigo, com a máscara feita a partir da estrada desenhada nele
NODES = [(.138, .893), (.60, .84), (.598, .51), (.646, .234), (.885, .20)]
ROAD = [[(.287, .84), (.49, .85)], [(.52, .85), (.40, .845), (.305, .815), (.315, .75), (.35, .70), (.365, .64), (.375, .585), (.41, .535), (.46, .51)], [(.62, .36), (.70, .30)], [(.78, .21)]]
m3 = Image.new('L', (418, 235)); d3 = ImageDraw.Draw(m3); P = lambda p: (p[0] * 418, p[1] * 235)
for i, seg in enumerate(ROAD):
    pts = [P(p) for p in [NODES[i]] + seg + [NODES[i + 1]]]; d3.line(pts, fill=255, width=14)
    for x, y in pts: d3.ellipse([x - 7, y - 7, x + 7, y + 7], fill=255)
for p in NODES: x, y = P(p); d3.ellipse([x - 24, y - 12, x + 24, y + 12], fill=255)
m3.save(os.path.join(OUT, 'overworld_orixas_walk.png'))

NAMES = ['samauma', 'arvore', 'palmeira', 'mata', 'toca', 'templo_agua', 'altar_lua', 'templo_trovao', 'espinhos', 'tenda', 'bandeira', 'bandeira_ouro']
SIZE = [104, 62, 58, 70, 84, 88, 84, 92, 62, 62, 40, 40]
for n, s, c in zip(NAMES, SIZE, objects(keyed(os.path.join(HERE, 'objetos.png')), 3, 4)): fit(crop(c), s).save(os.path.join(OUT, f'ow_{n}.png'))
cs = cells(keyed(os.path.join(HERE, 'zeus_mapa.png')), 3, 4); k = 44 / (lambda b: b[3] - b[1])(cs[0].getbbox()); cw = cs[0].width
for i, c in enumerate(cs):
    b = c.getbbox(); s = shrink(c.crop(b), k); f = Image.new('RGBA', (48, 48))
    f.alpha_composite(s, (max(0, round(24 + (b[0] - cw / 2) * k)), 48 - s.height)); f.save(os.path.join(OUT, f"zeus_ow_{('down', 'up', 'side')[i // 4]}_{i % 4 + 1:02d}.png"))
if len(sys.argv) > 1:
    o = im.convert('RGBA'); o.alpha_composite(Image.merge('RGBA', [mask.point(lambda v: 255)] + [mask.point(lambda v: 60)] * 2 + [mask.point(lambda v: 90 if v else 0)])); o.convert('RGB').save(sys.argv[1])

# pontos de fase, pedras da trilha e a seta (o número é escrito pelo jogo)
os_ = [crop(c) for c in objects(keyed(os.path.join(HERE, 'pontos.png')), 2, 3)]; kp = 60 / os_[1].width
for n, c in zip(['preso', 'aberto', 'feito', 'pedra_ouro', 'pedra', 'seta'], os_): shrink(c, kp * (.62 if n.startswith('pedra') else .8 if n == 'seta' else 1)).save(os.path.join(OUT, f'ow_ponto_{n}.png'))
