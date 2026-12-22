"""Mundo en alta: texturas escaneadas (Poly Haven, CC0), mascara de fachadas, y de donde hay pasto sale el relieve
del terreno. Uso: python tools/mundo_hd.py /tmp/pht demo"""
import sys, json, struct, os, numpy as np, cv2
PH, D = sys.argv[1:3]; O = f'{D}/texturas/hd'; os.makedirs(O, exist_ok=True)
J = [1, 91]
def lee(i, k, t): p = [f'{PH}/{i}_{k}.{e}' for e in ('jpg', 'png') if os.path.exists(f'{PH}/{i}_{k}.{e}')][0]; a = cv2.imread(p, 1); return cv2.resize(a, (t, t), interpolation=cv2.INTER_AREA)
# nombre: (textura, tamano)
MAT = dict(pasto=('leafy_grass', 2048), hojarasca=('forest_leaves_03', 2048), asfalto=('asphalt_02', 2048), adoquin=('herringbone_brick_02', 2048), losa=('concrete_pavers_02', 1024), grava=('gravel_concrete_03', 2048), pizarra=('grey_roof_01', 1024), corteza=('bark_brown_02', 1024), ladrillo=('red_brick_03', 2048), piedra=('white_sandstone_blocks_02', 1024), arenisca=('large_sandstone_blocks_01', 1024), liso=('painted_plaster_wall', 1024),
           parquet=('herringbone_parquet', 2048), tablones=('laminate_floor_02', 2048), roble=('oak_veneer_01', 1024), nogal=('black_walnut_veneer_01', 1024), cerezo=('cherry_veneer', 1024), yeso=('white_plaster_02', 1024), alfombra=('dirty_carpet', 1024), tela=('wool_boucle', 1024), terciopelo=('velour_velvet', 1024), piel=('brown_leather', 1024), marmol=('marble_01', 1024), azulejo=('long_white_tiles', 1024), concreto=('concrete_floor_worn_02', 1024))
med = {}
if '--tex' in sys.argv:
    for n, (i, t) in MAT.items():
        c, r, a = lee(i, 'd', t), lee(i, 'r', t)[..., 1], lee(i, 'ao', t)[..., 1]; nn = lee(i, 'n', t); c = np.clip(c.astype('f') * (.55 + .45 * a[..., None] / 255.), 0, 255).astype(np.uint8); cv2.imwrite(f'{O}/{n}.jpg', c, J); cv2.imwrite(f'{O}/{n}_nr.jpg', np.dstack([r, nn[..., 1], nn[..., 2]]), [1, 93])   # R=nx G=ny B=rugosidad
        med[n] = [round(float(x) / 255, 3) for x in c.reshape(-1, 3).mean(0)[::-1]]
    json.dump(med, open(f'{O}/medias.json', 'w')); print(med)
# ---- mascara de fachadas: que parte del atlas es muro y de que
M = np.zeros((1000, 1000, 3), np.uint8); cel = lambda f, c, v: M.__setitem__((slice(f * 250, f * 250 + 250), slice(c * 250, c * 250 + 250)), v)
L, P, A, C = (0, 0, 255), (0, 255, 0), (255, 0, 0), (0, 128, 0)
for f, c in ((0, 0), (0, 1), (0, 2), (0, 3), (2, 1), (2, 2), (3, 3)): cel(f, c, L)
for c in (0, 1, 2): cel(1, c, P)
for f, c in ((1, 3), (2, 0)): cel(f, c, C)
for f, c in ((2, 3), (3, 0)): cel(f, c, A)
for x0, y0, x1, y1 in ((64, 34, 186, 212), (543, 36, 708, 250), (814, 28, 936, 222), (64, 273, 186, 466), (543, 286, 708, 500), (753, 312, 996, 460), (315, 530, 436, 728), (814, 547, 936, 720), (791, 755, 960, 985), (500, 606, 750, 652), (0, 768, 250, 806)): M[y0:y1, x0:x1] = 0
cv2.imwrite(f'{O}/fachadas_muro.png', cv2.resize(M, (1024, 1024), interpolation=cv2.INTER_NEAREST))
# ---- donde hay pasto
b = open(f'{D}/modelos/campus.glb', 'rb').read(); l = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + l]); B = b[28 + l:]
def acc(i, t, n): a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); return np.frombuffer(B, t, a['count'] * n, o).reshape(-1, n) if n > 1 else np.frombuffer(B, t, a['count'], o)
T = {}
for m in j['meshes']:
    for p in m['primitives']: T.setdefault(j['materials'][p['material']]['name'], []).append(acc(p['attributes']['POSITION'], np.float32, 3)[acc(p['indices'], np.uint32, 1).reshape(-1, 3)])
T = {k: np.concatenate(v) for k, v in T.items()}; pa = T['pasto']; x0, z0 = np.floor(pa[..., 0].min()), np.floor(pa[..., 2].min()); x1, z1 = np.ceil(pa[..., 0].max()), np.ceil(pa[..., 2].max()); print('limites', x0, z0, x1, z1, {k: (len(v), float(v[..., 1].min()), float(v[..., 1].max())) for k, v in T.items()})
E = 4; W, H = int((x1 - x0) * E), int((z1 - z0) * E); m = np.zeros((H, W), np.uint8)
def pinta(t, v): 
    q = np.round((t[..., [0, 2]] - [x0, z0]) * E * 16).astype(np.int32)
    for k in q: cv2.fillConvexPoly(m, k, v, cv2.LINE_8, 4)
pinta(pa, 255)
for k in ('adoquin', 'asfalto', 'grava', 'losa', 'pizarra', 'fachadas'): pinta(T[k], 0)
li = T['liso']; pinta(li[(li[..., 1].min(1) < .5)], 0)
m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); cv2.imwrite(f'{O}/../../datos/pasto_mascara.png', m); print('pasto %', (m > 0).mean())
# ---- distancia a la orilla del pasto (+ dentro del pasto, - en el camino), 2 m a cada lado: con ella el borde sale irregular
sd = np.where(m > 0, cv2.distanceTransform(m, cv2.DIST_L2, 5), -cv2.distanceTransform(255 - m, cv2.DIST_L2, 5)) / E; sd = cv2.GaussianBlur(sd.astype('f'), (0, 0), 1.2)
cv2.imwrite(f'{D}/datos/orilla.png', np.clip(127.5 + sd / 2 * 127.5, 0, 255).astype(np.uint8))
# ---- relieve: lomas suaves que nacen en la orilla del camino
d = cv2.distanceTransform(m, cv2.DIST_L2, 5) / E; rg = np.random.default_rng(3); ru = lambda n, s: cv2.GaussianBlur(cv2.resize(rg.random((H // n + 2, W // n + 2)).astype('f'), (W, H), interpolation=cv2.INTER_CUBIC), (0, 0), s)
r1, r2 = ru(56, 14), ru(20, 5); r1 = (r1 - r1.min()) / np.ptp(r1); r2 = (r2 - r2.min()) / np.ptp(r2); ss = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1)); h = ss(d / 7) * (.10 + .75 * r1 ** 1.5 + .16 * r2) + np.minimum(d * .25, .05) * (m > 0); h = cv2.GaussianBlur(h, (0, 0), 1.6) * (m > 0)
h1 = h[::E, ::E].astype('f'); h1[m[::E, ::E] == 0] = 0; print('altura max', h1.max(), 'media', h1[h1 > 0].mean(), h1.shape); h1.astype('<f4').tofile(f'{D}/datos/altura.bin'); json.dump(dict(x0=float(x0), z0=float(z0), an=h1.shape[1], al=h1.shape[0]), open(f'{D}/datos/altura.json', 'w'))

# ---- donde se juntan hojas: cerca de los arboles (1 px = 1 m)
a = json.load(open(f'{D}/datos/campus.json'))['arboles']; g = np.zeros((H // E, W // E), 'f')
for t in a: cv2.circle(g, (int(t[0] - x0), int(t[1] - z0)), int(np.clip(2.5 + t[2] * .22, 3, 9)), 1., -1)
g = cv2.GaussianBlur(g, (0, 0), 2.2); cv2.imwrite(f'{D}/datos/hojarasca_mascara.png', np.clip(g * 255, 0, 255).astype(np.uint8))
