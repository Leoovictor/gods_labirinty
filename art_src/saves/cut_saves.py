"""Recorta a placa de jogo salvo na grade de pixels original (mostrada em 4x por scripts/saves_screen.gd)."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
c = crop(keyed(os.path.join(HERE, 'placa.png'))); w, h = round(c.width / 8), round(c.height / 8)
a = np.asarray(c); ys = ((np.arange(h) + .5) * c.height / h).astype(int); xs = ((np.arange(w) + .5) * c.width / w).astype(int)
Image.fromarray(a[ys][:, xs]).save(os.path.join(HERE, '..', '..', 'assets', 'save_card.png')); print(w, h)
