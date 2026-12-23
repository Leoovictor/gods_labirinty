"""Recorta ícones das armas, o que voa (flecha, machado), frasco, redoma e fonte para ../../assets.
Uso: ~/lemo-opuscar/.venv/bin/python cut_armas.py
O herói segurando cada arma (e bebendo) é outra arte, inteira: art_src/herois_armas."""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
OUT = os.path.join(HERE, '..', '..', 'assets')
save = lambda im, n: im.save(os.path.join(OUT, n + '.png'))

# id: tamanho (px) do que VOA pela fase; None = só ícone (na mão, a arma vem na sprite do herói: ../herois_armas)
SIZE = dict(chicote=None, tacape=None, adagas=None, lanca_cacador=None, arco=None, machado=26, flecha=22, raio=None, classica=None)
for (n, size), c in zip(SIZE.items(), objects(keyed(os.path.join(HERE, 'armas.png')), 3, 3)):
    p = crop(c)
    if n != 'flecha': save(fit(p, 46), 'icon_w_' + n)
    if size:
        save(fit(p, size), 'weapon_' + n)

it = [crop(c) for c in objects(keyed(os.path.join(HERE, 'itens.png')), 2, 4)]
for i in range(4): save(fit(it[i], 40), f'flask_{3 - i}')
jar = shrink(it[4], 46 / it[4].height); a = np.asarray(jar).copy(); h = int(jar.height * .64)
glass = (a[:h, :, 2].astype(int) > a[:h, :, 0].astype(int) + 14) & (a[:h, :, 3] > 0) & (a[:h, :, :3].max(2) < 215)
a[:h][glass, 3] = 70; Image.fromarray(a).save(os.path.join(OUT, 'weapon_jar.png'))
save(fit(it[5], 60), 'slot_frame'); save(fit(it[6], 60), 'slot_frame_on'); save(fit(it[7], 44), 'fountain')
