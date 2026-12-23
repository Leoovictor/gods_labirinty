"""Monta o Zeus 3D em cubinhos a partir das três vistas do ChatGPT (vistas.png) e grava ../../assets/zeus_3d.glb.
Uso: ~/lemo-opuscar/.venv/bin/python make_voxel.py
Cada parte do corpo é um nó próprio, com o eixo na junta (ombro, cotovelo, quadril, joelho, pescoço), para deep_model.gd animar.
Seção de cada linha = elipse que cabe na frente e no perfil; a cor vem da vista para onde a face aponta."""
import json, os, struct, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..'))
from corte import *
OUT = os.path.join(HERE, '..', '..', 'assets', 'zeus_3d.glb')
HEIGHT = 2.0; N = 74
im = keyed(os.path.join(HERE, 'vistas.png'))
W3 = im.width / 3; lab, n = ndi.label(ndi.binary_dilation(np.asarray(im)[..., 3] > 0, iterations=6))
views = []
for sl in sorted(ndi.find_objects(lab), key=lambda s: s[1].start):
    c = im.crop((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop)).crop
    c = crop(im.crop((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop)))
    if c.height < 300: continue
    w = round(c.width * N / c.height); a = np.asarray(c)
    ys = ((np.arange(N) + .5) * c.height / N).astype(int); xs = ((np.arange(w) + .5) * c.width / w).astype(int)
    views.append(a[ys][:, xs])            # o pixel do meio de cada bloco: sem borrar
F, S, B = views; B = B[:, ::-1]
if B.shape[1] != F.shape[1]: B = np.asarray(Image.fromarray(B).resize((F.shape[1], N), 0))


def clean(v):
    """Tira o contorno preto da borda (em 3D ele viraria risco): cor do vizinho de dentro mais próximo."""
    m = v[..., 3] > 0; lum = v[..., :3].astype(int).sum(2) / 3; edge = m & ~ndi.binary_erosion(m, iterations=2)
    bad = ~m | (edge & (lum < 95)); i = ndi.distance_transform_edt(bad, return_distances=False, return_indices=True)
    return v[i[0], i[1], :3], m


Fc, Fm = clean(F); Sc, Sm = clean(S); Bc, _ = clean(B)
X = F.shape[1]; Z = S.shape[1]; cx = (X - 1) / 2
r = lambda y: int(round((y - 186) / 590 * N))         # linha da folha original -> linha do modelo
NECK, ARM0, ARM1, SKIRT0, SKIRT1, KNEE = r(328), r(334), r(420), r(600), r(660), r(690)
fx = lambda x: (x - 39) / 567 * X                      # coluna da folha original (vista da frente)
AL, AR = fx(226), fx(420); EL, ER = fx(135), fx(510)
fist = [i for i in np.nonzero(Sm[r(375)])[0]]; zc_arm = (S.shape[1] * (812 - 718) / (915 - 718)); zmid = np.mean([np.nonzero(Sm[y])[0].mean() for y in range(r(480), r(600))])
rgb = Fc.astype(int); white = (rgb.min(2) > 140) | ((rgb[..., 0] > 190) & (rgb[..., 1] > 130) & (rgb[..., 2] < 90))
skirt = np.array([max([y for y in range(SKIRT0, SKIRT1) if Fm[y, x] and white[y, x]], default=SKIRT0) for x in range(X)])
parts = {}


def put(name, vox): parts.setdefault(name, {}).update(vox)


def rows(y0, y1, xr, fmask=None, zr=None, power=2.6, side=True, zoff=0.):
    """Preenche linhas y0..y1: elipse entre os limites da frente e do perfil."""
    out = {}
    for y in range(y0, y1):
        xs = [x for x in range(max(0, int(np.ceil(xr[0]))), min(X, int(xr[1]) + 1)) if Fm[y, x] and (fmask is None or fmask(x, y))]
        if not xs: continue
        zs = np.nonzero(Sm[min(y, zr[1]) if zr else y])[0]; z0, z1 = zs.min(), zs.max()
        a, b = (min(xs) + max(xs)) / 2, (max(xs) - min(xs) + 1) / 2; c, d = (z0 + z1) / 2, (z1 - z0 + 1) / 2
        for x in xs:
            for z in range(z0, z1 + 1):
                if (abs(x - a) / b) ** power + (abs(z - c) / d) ** power > 1: continue
                nx, nz = (x - a) / b, (z - c) / d
                if abs(nz) > abs(nx) * .75 or not side: col = (Fc if nz > 0 else Bc)[y, x]
                else: col = Sc[y, z]
                out[(x, y, z)] = tuple(int(v) for v in col)
    return out


def limb(x0, x1):
    out = {}
    for x in range(int(round(x0)), int(round(x1)) + 1):
        if not 0 <= x < X: continue
        ys = [y for y in range(ARM0, ARM1 + 2) if Fm[y, x]]
        if not ys: continue
        c, d = (min(ys) + max(ys)) / 2, (max(ys) - min(ys) + 1) / 2
        for y in ys:
            for z in range(int(zc_arm - d - 1), int(zc_arm + d + 2)):
                if (abs(y - c) / d) ** 2.4 + (abs(z - zc_arm) / d) ** 2.4 <= 1: out[(x, y, z)] = tuple(int(v) for v in (Fc if z >= zc_arm else Bc)[y, x])
    return out


put('head', rows(0, NECK + 1, (0, X)))
put('torso', rows(NECK, SKIRT0, (AL - 1, AR + 1), side=True))
put('torso', rows(SKIRT0, SKIRT1, (0, X), lambda x, y: y <= skirt[x], (0, r(630))))
for s, lo, hi in (('r', 0, cx), ('l', cx, X)):        # r = mão direita dele (esquerda da imagem)
    put('thigh_' + s, rows(r(640), KNEE + 1, (lo, hi)))
    base = {k: v for k, v in parts['thigh_' + s].items() if k[1] == r(664)}      # sobe por dentro da saia até o quadril
    put('thigh_' + s, {(x, y, z): v for (x, _, z), v in base.items() for y in range(r(596), r(664))})
    put('shin_' + s, rows(KNEE, N, (lo, hi)))
put('arm_r', limb(EL, AL + 3)); put('fore_r', limb(0, EL)); put('arm_l', limb(AR - 3, ER)); put('fore_l', limb(ER, X))

ya = (ARM0 + ARM1) / 2
legx = {s: np.mean([k[0] for k in parts['shin_' + s]]) for s in 'rl'}
PIV = {'torso': (cx, r(596), zmid), 'head': (cx, NECK, zmid), 'arm_r': (AL, ya, zc_arm), 'arm_l': (AR, ya, zc_arm), 'fore_r': (EL, ya, zc_arm), 'fore_l': (ER, ya, zc_arm)}
for s in 'rl': PIV['thigh_' + s] = (legx[s], r(600), zmid); PIV['shin_' + s] = (legx[s], KNEE, zmid)
PARENT = {'head': 'torso', 'arm_r': 'torso', 'arm_l': 'torso', 'fore_r': 'arm_r', 'fore_l': 'arm_l', 'shin_r': 'thigh_r', 'shin_l': 'thigh_l'}
u = HEIGHT / N
FACES = [((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]), ((-1, 0, 0), [(0, 0, 1), (0, 1, 1), (0, 1, 0), (0, 0, 0)]), ((0, 1, 0), [(0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)]),
         ((0, -1, 0), [(0, 0, 1), (0, 0, 0), (1, 0, 0), (1, 0, 1)]), ((0, 0, 1), [(1, 0, 1), (1, 1, 1), (0, 1, 1), (0, 0, 1)]), ((0, 0, -1), [(0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)])]
lin = lambda c: (c / 255 / 12.92) if c / 255 <= .04045 else ((c / 255 + .055) / 1.055) ** 2.4
blob = b''; views_, acc, meshes, nodes, idx = [], [], [], [], {}


def add(data, target, comp, typ, cnt, mm=None):
    global blob
    while len(blob) % 4: blob += b'\0'
    views_.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data), target=target)); blob += data
    a = dict(bufferView=len(views_) - 1, componentType=comp, count=cnt, type=typ)
    if mm: a['min'], a['max'] = mm
    acc.append(a); return len(acc) - 1


# posição do modelo: x para a esquerda DELE (+x), y para cima, z para a frente; pés em y = 0
P = lambda p: np.array([(p[0] - cx) * u, (N - p[1]) * u, (p[2] - zmid) * u])
total = 0
for name, vox in parts.items():
    pv = P(PIV[name]); pos, nor, col, ind = [], [], [], []
    for (x, y, z), c in vox.items():
        for nn, quad in FACES:
            if (x + nn[0], y - nn[1], z + nn[2]) in vox: continue
            b = len(pos)
            for q in quad:
                pos.append(P((x + q[0] - .5, y + 1 - q[1], z + q[2] - .5)) - pv); nor.append(nn); col.append([lin(v) for v in c] + [1.])
            ind += [b, b + 1, b + 2, b, b + 2, b + 3]
    pos = np.array(pos, np.float32); nor = np.array(nor, np.float32); col = np.array(col, np.float32); ind = np.array(ind, np.uint32); total += len(ind) // 3
    if np.dot(np.cross(pos[1] - pos[0], pos[2] - pos[0]), nor[0]) < 0: ind = ind.reshape(-1, 3)[:, ::-1].ravel()
    at = dict(POSITION=add(pos.tobytes(), 34962, 5126, 'VEC3', len(pos), (pos.min(0).tolist(), pos.max(0).tolist())), NORMAL=add(nor.tobytes(), 34962, 5126, 'VEC3', len(nor)), COLOR_0=add(col.tobytes(), 34962, 5126, 'VEC4', len(col)))
    meshes.append(dict(name=name, primitives=[dict(attributes=at, indices=add(ind.tobytes(), 34963, 5125, 'SCALAR', len(ind)), material=0)]))
    par = PARENT.get(name); off = pv - (P(PIV[par]) if par else 0)
    idx[name] = len(nodes); nodes.append(dict(name=name, mesh=len(meshes) - 1, translation=[float(v) for v in off]))
for c, p in PARENT.items(): nodes[idx[p]].setdefault('children', []).append(idx[c])
nodes.append(dict(name='zeus', children=[i for n, i in idx.items() if n not in PARENT]))
g = dict(asset=dict(version='2.0', generator='make_voxel.py'), scene=0, scenes=[dict(nodes=[len(nodes) - 1])], nodes=nodes, meshes=meshes, accessors=acc, bufferViews=views_, buffers=[dict(byteLength=len(blob))],
         materials=[dict(name='voxel', pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=1))])
j = json.dumps(g).encode(); j += b' ' * (-len(j) % 4); blob += b'\0' * (-len(blob) % 4)
open(OUT, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(blob)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(blob), b'BIN\0') + blob)
print('partes', {k: len(v) for k, v in parts.items()}, 'triângulos', total, 'vista', F.shape, S.shape)
