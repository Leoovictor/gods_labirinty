"""Recorta a arte do capítulo 1 (Tupã, Jaci, Iara, Curupira) para ../../assets/, com as mesmas regras dos heróis antigos.
Uso: ~/lemo-opuscar/.venv/bin/python art_src/brasil/cut_brasil.py [deus ...] [map] [title]"""
import os, sys, shutil
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sprites'))
import cut_sprites as C
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
C.HERE = HERE                       # as funções de cut_sprites leem as folhas daqui
OUT = C.OUT
BIG = (96, 64)
GODS = ('tupa', 'jaci', 'iara', 'curupira')
# altura do personagem em pé (px). Zeus e os Orixás têm 29; o Curupira é menor.
HEIGHT = {'curupira': 25}

only = set(sys.argv[1:])
for g in GODS:
    if only and g not in only:
        continue
    h = HEIGHT.get(g, 29)
    C.cut_grid(f'{g}_platform_sheet', [(f'{g}_pf_idle', (64, 48)), (f'{g}_pf_run', (64, 48)),
                                        (f'{g}_pf_jump', (64, 48)), (f'{g}_pf_attack', BIG)], target=h)
    C.cut_grid(f'{g}_combat_sheet', [(f'{g}_pf_crouch', (64, 48), 0.8), (f'{g}_pf_low', BIG, 0.85),
                                      (f'{g}_pf_parry', BIG), (f'{g}_pf_slam', BIG)], target=h, ref_row=2)
    C.cut_grid(f'{g}_attack_sheet', [(f'{g}_pf_hit1', BIG), (f'{g}_pf_hit2', BIG), (f'{g}_pf_hit3', BIG)],
               target=h, grid_rows=3, ref_cell=(0, 3))
    if os.path.exists(os.path.join(HERE, f'{g}_talk_sheet.png')):
        C.cut_talk(f'{g}_talk_sheet', f'{g}_portrait')
    if os.path.exists(os.path.join(HERE, f'{g}_portrait_sheet.png')):
        C.cut_grid(f'{g}_portrait_sheet', [(f'god_{g}_idle', (76, 96))], target=88 if g != 'curupira' else 76, grid_rows=1)
        shutil.copy(os.path.join(OUT, f'god_{g}_idle_01.png'), os.path.join(OUT, f'god_{g}.png'))


def full(name, size):
    """Reduz com NEAREST (pixel nítido), cortando o centro na proporção do arquivo antigo."""
    src = os.path.join(HERE, name + '.png')
    if not os.path.exists(src):
        return
    im = Image.open(src).convert('RGB')
    want = size[0] / size[1]
    if im.width / im.height > want:
        w = round(im.height * want); im = im.crop(((im.width - w) // 2, 0, (im.width - w) // 2 + w, im.height))
    else:
        h = round(im.width / want); im = im.crop((0, (im.height - h) // 2, im.width, (im.height - h) // 2 + h))
    im.resize(size, Image.BOX if im.width > size[0] * 6 else Image.NEAREST).save(os.path.join(OUT, name + '.png'))
    print(name, size)


if not only or 'map' in only:
    ref = Image.open(os.path.join(OUT, 'world_map.png')).size
    full('world_map_brasil', ref)
    full('scene_brasil', Image.open(os.path.join(OUT, 'scene_world.png')).size)
if not only or 'title' in only:
    full('title_art_brasil', Image.open(os.path.join(OUT, 'title_art.png')).size)
