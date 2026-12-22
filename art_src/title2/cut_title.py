"""title_a2.png → ../../assets/title_art_brasil.png (640x360).
Uso: ~/lemo-opuscar/.venv/bin/python cut_title.py"""
import os
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
im = Image.open(os.path.join(HERE, 'title_a2.png')).convert('RGB').resize((640, 360), Image.BOX)
im.save(os.path.join(HERE, '..', '..', 'assets', 'title_art_brasil.png'))
