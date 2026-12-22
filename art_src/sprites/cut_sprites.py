"""Recorta as folhas geradas pelo ChatGPT em quadros de pixel art para ../../assets/.
Mesmo método do projeto em Swift (Art/platform/export_platform.py): grade fixa em fundo verde, cada quadro mantém
o lugar dentro da célula (o corpo não pula entre quadros), uma escala por folha, uma paleta por linha, pés na base.
Uso: ~/lemo-opuscar/.venv/bin/python cut_sprites.py"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets')


def keyed(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    dist = np.sqrt(((a - np.median(a[:8, :8].reshape(-1, 3), 0)) ** 2).sum(2))
    alpha = ndi.binary_opening(np.clip((dist - 60) / 60, 0, 1) > .5, iterations=2)
    g = a[..., 1]; m = np.maximum(a[..., 0], a[..., 2])
    a[..., 1] = np.where(g > m + 10, m + 10, g)          # tira o reflexo verde das bordas
    return Image.fromarray(np.dstack([a, alpha * 255]).astype(np.uint8), 'RGBA')


def quantized(small, palette):
    rgb = small.convert('RGB').quantize(palette=palette, dither=Image.Dither.NONE).convert('RGB')
    on = np.asarray(small.getchannel('A')) > 128
    return Image.fromarray(np.dstack([np.asarray(rgb), on * 255]).astype(np.uint8), 'RGBA')


def save(name, im):
    im.save(os.path.join(OUT, name + '.png'))


def cells_of(img, rows, cols):
    cw, ch = img.width / cols, img.height / rows
    return [[img.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch))) for c in range(cols)] for r in range(rows)], cw


def cut_grid(sheet, rows, target=30, ref_row=0, colors=24, grid_rows=4, ref_cell=None):
    """rows: lista de (nome base, tela (w, h)). A altura da linha ref_row vira `target` px; todas usam a mesma escala.
    ref_cell=(linha, coluna): usa a altura desse quadro (ex.: o herói de volta à postura) em vez da linha toda."""
    path = os.path.join(HERE, sheet + '.png')
    if not os.path.exists(path):
        print('falta', sheet); return
    cells, cw = cells_of(keyed(path), grid_rows, 4)
    if ref_cell:
        b = cells[ref_cell[0]][ref_cell[1]].getbbox()
        ref_h = b[3] - b[1]
    else:
        ref_h = max(cell.getbbox()[3] - cell.getbbox()[1] for cell in cells[ref_row] if cell.getbbox())
    scale = target / ref_h
    for r, row in enumerate(rows):
        base, canvas = row[0], row[1]
        ysq = row[2] if len(row) > 2 else 1.0     # achata a linha (abaixar mais baixo que a arte)
        group = []
        for c, cell in enumerate(cells[r]):
            box = cell.getbbox()
            if not box:
                continue
            part = cell.crop(box)
            small = part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale * ysq))), Image.BOX)
            x = round(canvas[0] / 2 + (box[0] - cw / 2) * scale)
            group.append((f'{base}_{c + 1:02d}', small, x))
        strip = Image.new('RGBA', (sum(s.width for _, s, _ in group), max(s.height for _, s, _ in group)))
        x0 = 0
        for _, s, _ in group:
            strip.alpha_composite(s, (x0, 0)); x0 += s.width
        palette = strip.convert('RGB').quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        for name, small, x in group:
            frame = Image.new('RGBA', canvas)
            frame.alpha_composite(quantized(small, palette), (max(0, min(canvas[0] - small.width, x)), max(0, canvas[1] - small.height)))
            save(name, frame)
        print(base, len(group), canvas)


def cut_ride(sheet, base, row, height=36, canvas=(96, 64), colors=24):
    """Dash montado (folha 2x4): recorta uma linha; os quadros ficam no mesmo lugar da célula, base no chão do quadro."""
    path = os.path.join(HERE, sheet + '.png')
    if not os.path.exists(path):
        print('falta', sheet); return
    cells, cw = cells_of(keyed(path), 2, 4)
    boxes = [c.getbbox() for c in cells[row]]
    top = min(b[1] for b in boxes if b); bot = max(b[3] for b in boxes if b)
    scale = height / (bot - top)
    group = []
    for c, cell in enumerate(cells[row]):
        b = cell.getbbox()
        part = cell.crop(b)
        small = part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale))), Image.BOX)
        x = round(canvas[0] / 2 + (b[0] - cw / 2) * scale)
        y = round(canvas[1] - (bot - b[1]) * scale)
        group.append((f'{base}_{c + 1:02d}', small, x, y))
    strip = Image.new('RGBA', (sum(g[1].width for g in group), max(g[1].height for g in group)))
    x0 = 0
    for g in group:
        strip.alpha_composite(g[1], (x0, 0)); x0 += g[1].width
    palette = strip.convert('RGB').quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    for name, small, x, y in group:
        frame = Image.new('RGBA', canvas)
        frame.alpha_composite(quantized(small, palette), (max(0, min(canvas[0] - small.width, x)), max(0, min(canvas[1] - small.height, y))))
        save(name, frame)
    print(base, len(group), canvas)


def cut_swing(sheet, base, bolt, scale=0.12, canvas=(64, 44), fist=(155, 59), hand_row=10, colors=28):
    """Herói pendurado no raio (folha 3x4): as mãos ficam sempre no mesmo ponto do quadro (coluna do meio, linha hand_row).
    Ordem de saída 01..07: pernas para trás -> embaixo -> pernas para a frente. Linha 3: o raio que serve de corda."""
    path = os.path.join(HERE, sheet + '.png')
    if not os.path.exists(path):
        print('falta', sheet); return
    cells, _ = cells_of(keyed(path), 3, 4)
    for name, picks, cv in [(base, [cells[1][3], cells[1][2], cells[1][1]] + cells[0], canvas), (bolt, cells[2], (12, 34))]:
        smalls = []
        for c in picks:
            b = c.getbbox(); part = c.crop(b)
            smalls.append((part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale))), Image.BOX), b))
        strip = Image.new('RGBA', (sum(s.width for s, _ in smalls), max(s.height for s, _ in smalls)))
        x0 = 0
        for s, _ in smalls:
            strip.alpha_composite(s, (x0, 0)); x0 += s.width
        palette = strip.convert('RGB').quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        for i, (s, b) in enumerate(smalls):
            x = round(cv[0] / 2 + (b[0] - fist[0]) * scale)
            y = round(hand_row + (b[1] - fist[1]) * scale) if name == base else (cv[1] - s.height) // 2
            f = Image.new('RGBA', cv)
            f.alpha_composite(quantized(s, palette), (max(0, min(cv[0] - s.width, x)), max(0, min(cv[1] - s.height, y))))
            save(f'{name}_{i + 1:02d}', f)
        print(name, len(smalls), cv)


def align(im, ref, r=8):
    """Desloca `im` (inteiro, até r px) para casar com `ref`: a cabeça não pula entre os quadros."""
    A = np.asarray(ref.convert('RGBA')).astype(np.float32)
    B = np.asarray(im.convert('RGBA')).astype(np.float32)
    h, w = A.shape[:2]
    best, bxy = None, (0, 0)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            ys, ye = max(0, dy), min(h, h + dy)
            xs, xe = max(0, dx), min(w, w + dx)
            a = A[ys:ye, xs:xe]
            b = B[ys - dy:ye - dy, xs - dx:xe - dx]
            m = (a[..., 3] > 0) | (b[..., 3] > 0)
            d = np.abs(a[..., :3] - b[..., :3]).sum(2)[m].mean() + 200 * (np.abs(a[..., 3] - b[..., 3])[m] > 0).mean()
            if best is None or d < best:
                best, bxy = d, (dx, dy)
    out = Image.new('RGBA', im.size)
    out.alpha_composite(im.convert('RGBA'), (0, 0)) if bxy == (0, 0) else out.paste(im, bxy, im)
    return out


def cut_talk(sheet, base, height=128):
    """Retratos falando: 2x3. Recorta a mesma caixa (união de todas as células) para a cabeça não sair do lugar."""
    path = os.path.join(HERE, sheet + '.png')
    if not os.path.exists(path):
        print('falta', sheet); return
    cells, _ = cells_of(keyed(path), 2, 3)
    flat = [c for row in cells for c in row]
    boxes = [c.getbbox() for c in flat if c.getbbox()]
    u = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    scale = height / (u[3] - u[1])
    names = ['talk_01', 'talk_02', 'talk_03', 'blink', 'happy', 'shout']
    first = None
    for name, cell in zip(names, flat):
        part = cell.crop(u)
        small = part.resize((round(part.width * scale), height), Image.BOX)
        if first is None:
            first = small
        else:
            small = align(small, first)
        save(f'{base}_{name}', small)
    print(base, 'talk', small.size)


if __name__ == '__main__':
    only = set(sys.argv[1:])
    BIG = (96, 64)
    ATTACK_H = {}          # altura do herói em postura no quadro de referência (ajuste fino por herói)
    for hero in ('zeus', 'xango', 'ogum'):
        if not only or hero in only:
            cut_grid(f'{hero}_moves_sheet', [(f'{hero}_pf_walk', (64, 48)), (f'{hero}_pf_dashhurt', (64, 48)),
                                             (f'{hero}_pf_finisher', BIG), (f'{hero}_pf_special', BIG)])
    for god in ('iansa', 'oxala'):
        if not only or god in only:
            cut_grid(f'{god}_platform_sheet', [(f'{god}_pf_idle', (64, 48)), (f'{god}_pf_run', (64, 48)),
                                               (f'{god}_pf_jump', (64, 48)), (f'{god}_pf_attack', BIG)])
    for hero in ('zeus', 'xango', 'ogum', 'iansa', 'oxala'):
        if (not only or hero in only or 'combat' in only) and os.path.exists(os.path.join(HERE, f'{hero}_combat_sheet.png')):
            # abaixar / golpe baixo / parry / mergulho; a linha do parry (em pé) define a escala
            cut_grid(f'{hero}_combat_sheet', [(f'{hero}_pf_crouch', (64, 48), 0.8), (f'{hero}_pf_low', BIG, 0.85),
                                              (f'{hero}_pf_parry', BIG), (f'{hero}_pf_slam', BIG)], ref_row=2)
    for hero in ('zeus', 'xango', 'ogum', 'iansa', 'oxala'):
        if (not only or hero in only or 'attack' in only) and os.path.exists(os.path.join(HERE, f'{hero}_attack_sheet.png')):
            # combo próprio de cada herói: 3 golpes x 4 quadros; o último quadro do 1º golpe (de volta à postura) dá a escala
            cut_grid(f'{hero}_attack_sheet', [(f'{hero}_pf_hit1', BIG), (f'{hero}_pf_hit2', BIG), (f'{hero}_pf_hit3', BIG)],
                     target=ATTACK_H.get(hero, 29), grid_rows=3, ref_cell=(0, 3))
    for who in ('zeus', 'xango', 'ogum', 'iansa', 'oxala'):
        if not only or who in only:
            cut_talk(f'{who}_talk_sheet', f'{who}_portrait')
    if not only or 'ride' in only:
        # dash do Zeus: linha 0 = surfando no raio, linha 1 = montado na nuvem
        cut_ride('zeus_dash_sheet', 'zeus_pf_ride', 0, height=30)   # Zeus agachado ~24 px (em pé: 29)
        cut_ride('zeus_dash_sheet', 'zeus_pf_cloud', 1, height=31)
    if not only or 'swing' in only:
        cut_swing('zeus_swing_sheet', 'zeus_pf_swing', 'zeus_hookbolt')
    if not only or 'oracle' in only:
        # o Oráculo fica em art_src/oracle
        HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'oracle')
        cut_talk('oracle_talk_sheet', 'oracle_portrait')
