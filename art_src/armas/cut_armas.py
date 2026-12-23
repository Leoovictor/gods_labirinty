"""Recorta armas, chicote, frasco e poses para ../../assets.  Uso: ~/lemo-opuscar/.venv/bin/python cut_armas.py
Saída: weapon_<id>.png (na mão), icon_w_<id>.png (HUD), whip_01..04, flask_0..3, weapon_jar, slot_frame(_on), fountain,
<heroi>_pf_arm_01..08 e poses.json (posição da mão em cada pose, em pixels a partir do centro dos pés)."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
OUT = os.path.join(HERE, '..', '..', 'assets')
save = lambda im, n: im.save(os.path.join(OUT, n + '.png'))

# id: tamanho (px) do maior lado na mão; None = só ícone
SIZE = dict(chicote=None, tacape=30, adagas=17, lanca_cacador=54, arco=34, machado=26, flecha=22, raio=None, classica=None)
for (n, size), c in zip(SIZE.items(), objects(keyed(os.path.join(HERE, 'armas.png')), 3, 3)):
    p = crop(c)
    if n != 'flecha': save(fit(p, 46), 'icon_w_' + n)
    if size:
        if n == 'adagas': p = crop(p.crop((0, 0, p.width, p.height // 2 - 4)))
        save(fit(p, size), 'weapon_' + n)

# chicote: o cabo fica sempre no mesmo ponto; o quadro 3 (esticado) mede 80 px (~4,4 unidades)
cs = cells(keyed(os.path.join(HERE, 'chicote.png')), 2, 2)
b3 = cs[2].getbbox(); k = 80 / (b3[2] - b3[0])
W, H = 88, 72
for i, c in enumerate(cs):
    b = c.getbbox(); s = shrink(c.crop(b), k); a = np.asarray(c)[..., 3]
    ys = np.nonzero(a[:, b[0]:b[0] + 60].any(1))[0]; gy = ys.mean() if i else np.median(ys)
    f = Image.new('RGBA', (W, H)); f.alpha_composite(s, (2, max(0, round(H / 2 - (gy - b[1]) * k)))); save(f, f'whip_{i + 1:02d}')

it = [crop(c) for c in objects(keyed(os.path.join(HERE, 'itens.png')), 2, 4)]
for i in range(4): save(fit(it[i], 40), f'flask_{3 - i}')
jar = shrink(it[4], 46 / it[4].height); a = np.asarray(jar).copy(); h = int(jar.height * .64)
glass = (a[:h, :, 2].astype(int) > a[:h, :, 0].astype(int) + 14) & (a[:h, :, 3] > 0) & (a[:h, :, :3].max(2) < 215)
a[:h][glass, 3] = 70; Image.fromarray(a).save(os.path.join(OUT, 'weapon_jar.png'))
save(fit(it[5], 60), 'slot_frame'); save(fit(it[6], 60), 'slot_frame_on'); save(fit(it[7], 44), 'fountain')

POSES = ['windup', 'strike', 'follow', 'thrust', 'draw', 'release', 'drink', 'climb']
FIX = json.load(open(os.path.join(HERE, 'maos.json'))) if os.path.exists(os.path.join(HERE, 'maos.json')) else {}
out, prev = {}, Image.new('RGBA', (8 * 84, 9 * 60), (60, 60, 90, 255)); d = ImageDraw.Draw(prev)
FW, FH = 80, 56
for row, h in enumerate(('zeus', 'curupira', 'iara', 'jaci', 'tupa', 'xango', 'ogum', 'iansa', 'oxala')):
    src = os.path.join(HERE, f'pose_{h}.png')
    if not os.path.exists(src): continue
    rb = Image.open(os.path.join(OUT, f'{h}_pf_idle_01.png')).convert('RGBA').getbbox()
    cs = cells(keyed(src), 2, 4); b0 = cs[4].getbbox(); k = (rb[3] - rb[1]) / (b0[3] - b0[1]); hands = {}
    for i, c in enumerate(cs):
        b = c.getbbox(); s = shrink(c.crop(b), k); al = np.asarray(s)[..., 3] > 0
        # os pés ficam no meio do quadro: média da faixa de baixo
        foot = np.nonzero(al[-3:].any(0))[0].mean() if i != 3 else s.width * .5
        ox = max(0, min(FW - s.width, round(FW / 2 - foot))); oy = max(0, FH - s.height)
        f = Image.new('RGBA', (FW, FH)); f.alpha_composite(s, (ox, oy)); save(f, f'{h}_pf_arm_{i + 1:02d}')
        ys, xs = np.nonzero(al); n = POSES[i]
        if n == 'windup': m = ys < s.height * .45; x = xs[m].min(); hy = ys[m][xs[m] <= x + 3].mean(); hx = x + 2.5
        elif n == 'drink': hx, hy = s.width * .75, s.height * .22
        elif n == 'follow': m = ys > s.height * .4; x = xs[m].max(); hy = ys[m][xs[m] >= x - 3].mean(); hx = x - 2.5
        else: x = xs.max(); hy = ys[xs >= x - 3].mean(); hx = x - 2.5
        p = FIX.get(h, {}).get(n) or [round(hx + ox - FW / 2, 1), round(FH - (hy + oy), 1)]
        hands[n] = p
        prev.alpha_composite(f, (i * 84, row * 60)); cx, cy = i * 84 + FW / 2 + p[0], row * 60 + FH - p[1]; d.ellipse([cx - 1.5, cy - 1.5, cx + 1.5, cy + 1.5], fill=(255, 0, 255))
    out[h] = hands
json.dump(out, open(os.path.join(OUT, 'poses.json'), 'w'), indent=1)
prev.resize((prev.width * 2, prev.height * 2), 0).save(sys.argv[1] if len(sys.argv) > 1 else '/tmp/armas_prev.png')
