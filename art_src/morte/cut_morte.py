"""Recorta a derrota de cada herói para ../../assets/<heroi>_pf_death_01..08.  Uso: ~/lemo-opuscar/.venv/bin/python cut_morte.py [prévia.png]"""
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
OUT = os.path.join(HERE, '..', '..', 'assets')
HS = [h for h in ('zeus', 'curupira', 'iara', 'jaci', 'tupa', 'xango', 'ogum', 'iansa', 'oxala') if os.path.exists(os.path.join(HERE, h + '.png'))]
CW, CH = 90, 56; prev = Image.new('RGBA', (CW * 8, CH * len(HS)), (60, 60, 90, 255))
for r, h in enumerate(HS):
    rb = Image.open(os.path.join(OUT, f'{h}_pf_idle_01.png')).convert('RGBA').getbbox()
    cs = [crop(c) for c in objects(keyed(os.path.join(HERE, h + '.png')), 2, 4)]; k = (rb[3] - rb[1]) / cs[0].height; right = None
    for i, c in enumerate(cs):
        s = shrink(c, k); al = np.asarray(s)[..., 3] > 0; low = np.nonzero(al[int(s.height * .6) if i < 6 else -8:].any(0))[0]
        if i == 5: cx = s.width / 2; right = low.max() - cx
        elif i > 5: cx = low.max() - right            # a cabeça (à direita) fica no mesmo lugar enquanto o corpo se desfaz
        else: cx = (low.min() + low.max()) / 2
        half = int(np.ceil(max(cx, s.width - cx))) + 1; f = Image.new('RGBA', (half * 2, s.height)); f.alpha_composite(s, (int(round(half - cx)), 0))
        f.save(os.path.join(OUT, f'{h}_pf_death_{i + 1:02d}.png'))
        p = f.crop((half - CW // 2, max(0, f.height - CH), half + CW // 2, f.height)); prev.alpha_composite(p, (i * CW, (r + 1) * CH - p.height))
prev = prev.resize((prev.width * 2, prev.height * 2), 0); prev.save(sys.argv[1] if len(sys.argv) > 1 else '/tmp/morte.png'); print(HS)
