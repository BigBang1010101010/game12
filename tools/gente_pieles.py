"""PASO 3: pieles a 2048 con relieve, sombra de cuero cabelludo y de barba, ojos y pestanas.
Uso: python tools/gente_pieles.py /tmp/gente.npz /tmp/mhp/x /tmp/mhsys /tmp/pelos.npz demo/gente/tex"""
import sys, glob, numpy as np, cv2
from scipy.spatial import cKDTree
NPZ, X, S, PEL, OUT = sys.argv[1:6]; T = 2048; d = np.load(NPZ); P = np.load(PEL)
lee = lambda r, t=T: cv2.resize(cv2.imread(glob.glob(r)[0], -1)[..., :3], (t, t), interpolation=cv2.INTER_AREA if t <= T else cv2.INTER_CUBIC).astype('f')
def tapar(x):
    c = np.median(x[int(.30 * T):int(.36 * T), int(.2 * T):int(.45 * T)].reshape(-1, 3), 0); m = np.zeros((T, T), 'f'); m[int(.17 * T):int(.80 * T), :int(.585 * T)] = 1; m[int(.45 * T):int(.88 * T), :int(.585 * T)] = 1; m = cv2.GaussianBlur(m, (0, 0), 18)[..., None]; det = x - cv2.GaussianBlur(x, (0, 0), 14); return x * (1 - m) + (c + det * .5) * m
ys = lambda a, g: lee(f'{S}/skins/{a}_{g}/*diffuse*.png'); xs = lambda n: lee(f'{X}/skins/{n}/*.png') 
print({p.split('/')[-2]: cv2.imread(p).shape[0] for p in glob.glob(f'{S}/skins/young*/*diffuse*.png')})
def g(n, x, t=T): cv2.imwrite(f'{OUT}/{n}', np.clip(x, 0, 255).astype(np.uint8), [1, 92])
for s, k in (('female', 'f'), ('male', 'm')):
    c, a, q = ys('young_caucasian', s), ys('young_african', s), ys('young_asian', s); pe = xs(f'toigo_light_skin_{s}_freckles'); br = xs(f'toigo_light_skin_{s}_bronze')
    g(f'piel_{k}_claro.jpg', tapar(c)); g(f'piel_{k}_pecas.jpg', tapar(pe)); g(f'piel_{k}_medio.jpg', tapar((c * .55 + br * .30 + a * .15) * [.93, .97, 1.])); g(f'piel_{k}_moreno.jpg', tapar((br * .45 + a * .55) * [.90, .97, 1.03])); g(f'piel_{k}_oscuro.jpg', tapar(a * 1.10)); g(f'piel_{k}_asia.jpg', tapar(q)); g(f'piel_{k}_mayor.jpg', tapar(ys('old_caucasian' if k == 'm' else 'middleage_caucasian', s))); g(f'piel_{k}_adulta.jpg', tapar(ys('middleage_african', s)))
nm = lee(f'{X}/skins/mindfront_aksel_skin/*NRM.png'); g('piel_relieve.jpg', nm)
# mapa por vertice -> uv
F, UV, V = d['caras'], d['uv'], d['defecto'].astype(float); cu = np.zeros(len(V), bool); cu[d['grupo_cuerpo']] = True; ok = cu[F].all(1); F, UV = F[ok], UV[ok]
def pinta(val, blur):
    R = 1024; o = np.zeros((R, R), 'f')
    for f, u in zip(F, UV):
        v = val[f].mean()
        if v > .01: cv2.fillConvexPoly(o, np.round(np.stack([u[:, 0], 1 - u[:, 1]], 1) * R).astype(np.int32), float(v))
    return cv2.GaussianBlur(cv2.dilate(o, np.ones((3, 3))), (0, 0), blur)
def raiz(n): L = P[n + '_L']; i = np.concatenate([[0], np.cumsum(L)[:-1]]); return P[n + '_P'][i]
def cerca(n, r): D, _ = cKDTree(raiz(n)).query(V); return np.clip(1.4 - D / r, 0, 1)
cu_, ba, bi = pinta(cerca('short_hedgehog', .007), 5), pinta(cerca('wild_thick_beard', .007), 6), pinta(cerca('wild_thick_moustache', .006), 5); cu_ = cv2.GaussianBlur(cv2.morphologyEx(cu_, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (cu_.shape[0] // 28 | 1,) * 2)), (0, 0), 2); z = np.dstack([np.zeros_like(cu_), np.maximum(ba, bi), cu_]) * 255; g('piel_zonas.png', z)
for n in ('brown', 'brownlight', 'blue', 'bluegreen', 'green', 'grey', 'ice'):
    r = glob.glob(f'{S}/eyes/materials/{n}_eye.png')
    if r: cv2.imwrite(f'{OUT}/ojo_{n}.png', cv2.resize(cv2.imread(r[0], -1)[..., :3], (1024, 1024), interpolation=cv2.INTER_CUBIC))
p = cv2.imread(f'{S}/eyelashes/eyelashes01/eyelashes01.png', -1); print('pestana', p.shape); cv2.imwrite(f'{OUT}/pestana.png', cv2.resize(p, (512, 512)))
for n, r in (('dientes', 'teeth/teeth_base/*.png'), ('lengua', 'tongue/tongue01/*.png')): cv2.imwrite(f'{OUT}/{n}.jpg', cv2.resize(cv2.imread(glob.glob(f'{S}/{r}')[0])[..., :3], (512, 512)))
for n in '1237':   # cejas: blancas con su transparencia, para tenirlas del color del pelo
    a = cv2.imread(glob.glob(f'{S}/eyebrows/eyebrow00{n}/*.png')[0], -1); a[..., :3] = 255; cv2.imwrite(f'{OUT}/ceja{n}.png', cv2.resize(a, (512, 512), interpolation=cv2.INTER_CUBIC))
