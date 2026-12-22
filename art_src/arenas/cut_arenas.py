"""Reduz os cenários das arenas para a grade de pixels do jogo e estende as laterais espelhadas (480 -> 660 px de largura).
Uso: ~/lemo-opuscar/.venv/bin/python cut_arenas.py  →  ../../assets/arena_<chefe>.png"""
import os
from PIL import Image, ImageOps
HERE = os.path.dirname(os.path.abspath(__file__))
for k in ('jarl', 'volva', 'hati', 'thrym'):
    im = Image.open(os.path.join(HERE, f'arena_{k}.png')).convert('RGB').resize((480, 270), Image.BOX)
    side = ImageOps.mirror(im)
    out = Image.new('RGB', (660, 270))
    out.paste(side.crop((390, 0, 480, 270)), (0, 0)); out.paste(im, (90, 0)); out.paste(side.crop((0, 0, 90, 270)), (570, 0))
    out.quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(os.path.join(HERE, '..', '..', 'assets', f'arena_{k}.png'))
    print(k, out.size)
