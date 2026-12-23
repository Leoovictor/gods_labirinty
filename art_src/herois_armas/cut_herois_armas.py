"""Recorta as sprites completas (herói + arma / frasco) para ../../assets.
Uso: ~/lemo-opuscar/.venv/bin/python cut_herois_armas.py [prévia.png]
Saída: <heroi>_pf_w_<arma>_01..04 <heroi>_pf_drink_01..04 e <heroi>_pf_climb_01..04 (escada), com o meio dos pés no centro do quadro (para espelhar sem pular)."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
OUT = os.path.join(HERE, '..', '..', 'assets')
ROWS = {'corte': ['w_lanca_cacador', 'w_tacape', 'w_adagas'], 'tiro': ['w_arco', 'w_machado', 'drink'], 'chicote': ['w_chicote']}
BODY = {'corte': 8, 'tiro': 8, 'chicote': 0}     # quadro usado para medir a altura do corpo
WHIP = 82                                        # a ponta do chicote esticado fica a ~4,5 unidades (alcance em weapons.gd)
FIX = {}                                         # (heroi, saida, quadro): correção em px do meio dos pés


def feet(al):
    """Meio dos pés: os dois primeiros blocos opacos da faixa de baixo (o que vier depois é arma no chão)."""
    h, w = al.shape; on = al[-max(3, int(h * .05)):].any(0); xs = np.nonzero(on)[0]
    runs = np.split(xs, np.nonzero(np.diff(xs) > 2)[0] + 1); a = runs[0]; b = a
    if len(runs) > 1 and runs[1][0] - a[-1] < 1.1 * BH[0]: b = runs[1]
    return (a[0] + b[-1]) / 2


BH = [0]
if __name__ == '__main__':
    heroes = [h for h in ('zeus', 'curupira', 'iara', 'jaci', 'tupa', 'xango', 'ogum', 'iansa', 'oxala') if os.path.exists(os.path.join(HERE, h + '_corte.png'))]
    CW, CH = 130, 72; prev = Image.new('RGBA', (CW * 12, CH * 3 * len(heroes)), (60, 60, 90, 255)); d = ImageDraw.Draw(prev)
    for hi, h in enumerate(heroes):
        rb = Image.open(os.path.join(OUT, f'{h}_pf_idle_01.png')).convert('RGBA').getbbox(); idle = rb[3] - rb[1]
        for si, (sheet, names) in enumerate(ROWS.items()):
            src = os.path.join(HERE, f'{h}_{sheet}.png')
            if not os.path.exists(src): continue
            rows, cols = (2, 2) if sheet == 'chicote' else (3, 4)
            cs = objects(keyed(src), rows, cols); b = cs[BODY[sheet]].getbbox(); k = idle / (b[3] - b[1])
            for i, c in enumerate(cs):
                name = names[i // 4]; fr = i % 4 + 1; s = shrink(crop(c), k); BH[0] = idle * .5
                a = np.asarray(s); cx = feet(a[..., 3] > 0) + FIX.get((h, name, fr), 0)
                if name == 'w_chicote' and fr == 3:      # acerta o comprimento num trecho reto do cipó, já desenhado
                    cut = int(round(s.width - cx - WHIP)); x = int(cx + 34)
                    if cut > 0: a = np.concatenate([a[:, :x], a[:, x + cut:]], 1)
                    elif cut < 0:            # alonga repetindo só o miolo do cipó (sem o cabo e sem a estrela da ponta)
                        x = min(x, s.width - 20); seg = a[:, x:s.width - 8]; n = -cut
                        a = np.concatenate([a[:, :x], np.concatenate([seg] * (n // seg.shape[1] + 1), 1)[:, -n:], a[:, x:]], 1)
                    s = Image.fromarray(a)
                half = int(np.ceil(max(cx, s.width - cx))) + 1
                f = Image.new('RGBA', (half * 2, s.height)); f.alpha_composite(s, (int(round(half - cx)), 0))
                f.save(os.path.join(OUT, f'{h}_pf_{name}_{fr:02d}.png'))
                x0, y0 = (i % 4 + 4 * (i // 4)) * CW if sheet != 'chicote' else i * CW * 2, (hi * 3 + si) * CH
                prev.alpha_composite(f, (x0 + (CW - f.width) // 2 if x0 + (CW - f.width) // 2 > 0 else 0, y0 + CH - f.height - 1) if f.height < CH else (x0, y0))
    # escada: 4 quadros de costas, centrados pela cabeça e na mesma escala do herói parado
    for h in heroes:
        src = os.path.join(HERE, f'{h}_escada.png')
        if not os.path.exists(src): continue
        rb = Image.open(os.path.join(OUT, f'{h}_pf_idle_01.png')).convert('RGBA').getbbox(); cs = [crop(c) for c in objects(keyed(src), 1, 4)]
        if h in ('iara', 'jaci'): cs[2] = cs[0].transpose(0)      # a folha repetiu o mesmo braço: espelha o passo 1
        k = (rb[3] - rb[1]) * 1.06 / np.median([c.height for c in cs])
        for i, c in enumerate(cs):
            s = shrink(c, k); f = Image.new('RGBA', (60, 60)); f.alpha_composite(s, ((60 - s.width) // 2, max(0, 60 - s.height))); f.save(os.path.join(OUT, f'{h}_pf_climb_{i + 1:02d}.png'))
    prev.resize((prev.width, prev.height), 0).save(sys.argv[1] if len(sys.argv) > 1 else '/tmp/herois_armas.png'); print(prev.size, heroes)
