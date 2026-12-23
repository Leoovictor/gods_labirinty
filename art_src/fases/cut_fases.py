"""Texturas de porta/madeira/piso e paisagens das esquinas para ../../assets.  Uso: ~/lemo-opuscar/.venv/bin/python cut_fases.py"""
import os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '..', '..', 'assets')
t = Image.open(os.path.join(HERE, 'texturas.png')).convert('RGB'); w = t.width // 2
for i, (n, m) in enumerate([('wood', 6), ('door', 2), ('door_cracked', 2), ('plaza', 4)]):
    x, y = (i % 2) * w, (i // 2) * w
    t.crop((x + m, y + m, x + w - m, y + w - m)).resize((72, 72) if n != 'plaza' else (80, 80), Image.BOX).save(os.path.join(OUT, f'level_{n}.png'))
for n in ('vista_brasil', 'vista_savana'):
    p = os.path.join(HERE, n + '.png')
    if os.path.exists(p): Image.open(p).convert('RGB').resize((640, 360), Image.BOX).save(os.path.join(OUT, n + '.png'))
