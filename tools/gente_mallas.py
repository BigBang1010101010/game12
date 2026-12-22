"""PASO 2 de la gente nueva: con lo que dejo gente_base.py arma cuerpos, cabezas con gestos, ojos, dientes,
pestanas, prendas, zapatos, lentes, gorras y pelo de hebras. Escribe binarios que gente_godot.gd vuelve recursos.
Uso: python tools/gente_mallas.py /tmp/gente.npz PRENDAS_DIR SISTEMA_DIR /tmp/pelos.npz demo/gente"""
import sys, os, glob, json, numpy as np, cv2
from collections import defaultdict
NPZ, X, S, PELOS, OUT = sys.argv[1:6]; SOLO = sys.argv[6:]; TMP = '/tmp/gente_bin'; os.makedirs(TMP, exist_ok=True); os.makedirs(OUT + '/tex', exist_ok=True); os.makedirs(OUT + '/mallas', exist_ok=True)
d = dict(np.load(NPZ)); yup = lambda v: np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)
quiere = lambda n: not SOLO or any(s in n for s in SOLO)
HUES = [str(x) for x in d['m_huesos']]; meta = {'huesos': HUES, 'mallas': {}}
idx_c = np.zeros(len(d['defecto']), bool); idx_c[d['grupo_cuerpo']] = True

def normales(V, F):
    n = np.zeros_like(V); a = V[F[:, 1]] - V[F[:, 0]]; b = V[F[:, 2]] - V[F[:, 0]]; c = np.cross(a, b)
    for k in range(3): np.add.at(n, F[:, k], c)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def triang(Q, UV):
    """cuadros (con triangulos degenerados) a triangulos, con su uv"""
    t = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]); u = np.concatenate([UV[:, [0, 1, 2]], UV[:, [0, 2, 3]]]); ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2]); return t[ok], u[ok]
def separa(F, UV):
    """un vertice por cada par (posicion, uv)"""
    k = np.concatenate([F.reshape(-1, 1).astype(np.int64), np.round(UV.reshape(-1, 2) * 8192).astype(np.int64)], 1); u, ini, inv = np.unique(k, axis=0, return_index=True, return_inverse=True)
    return F.reshape(-1)[ini], UV.reshape(-1, 2)[ini], inv.reshape(-1, 3)
def tangentes(P, N, T2, F):
    e1 = P[F[:, 1]] - P[F[:, 0]]; e2 = P[F[:, 2]] - P[F[:, 0]]; u1 = T2[F[:, 1]] - T2[F[:, 0]]; u2 = T2[F[:, 2]] - T2[F[:, 0]]; r = u1[:, 0] * u2[:, 1] - u2[:, 0] * u1[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r)[:, None]
    t = (e1 * u2[:, 1:] - e2 * u1[:, 1:]) / r; b = (e2 * u1[:, :1] - e1 * u2[:, :1]) / r; A = np.zeros_like(P); B = np.zeros_like(P)
    for k in range(3): np.add.at(A, F[:, k], t); np.add.at(B, F[:, k], b)
    A -= N * (A * N).sum(1, keepdims=True); A /= np.maximum(np.linalg.norm(A, axis=1, keepdims=True), 1e-9); w = np.where((np.cross(N, A) * B).sum(1) < 0, -1., 1.); return np.concatenate([A, w[:, None]], 1)
def pesos4(W):
    j = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, j, 1); s = w.sum(1, keepdims=True); w = np.where(s > 0, w / np.maximum(s, 1e-9), np.array([[1, 0, 0, 0]])); return j.astype(np.int32), w.astype('f')
def escribe(nombre, sups, formas, nota=None):
    """sups: lista de dict(mat, V, F, UV, W, formas={n: V}, UV2)"""
    f = open(f'{TMP}/{nombre}.bin', 'wb'); h = []
    def pon(a, t): a = np.ascontiguousarray(a, t); o = f.tell(); f.write(a.tobytes()); return [o, a.size]
    for s in sups:
        F, UV = s['F'], s['UV']; vi, uv, fi = separa(F, UV); V = s['V']; N = s.get('N') if s.get('N') is not None else normales(V, F); P = yup(V[vi]); Nn = yup(N[vi]); uv = np.stack([uv[:, 0], 1 - uv[:, 1]], 1); T = tangentes(P, Nn, uv, fi)
        e = dict(mat=s['mat'], v=pon(P, 'f'), n=pon(Nn, 'f'), t=pon(T, 'f'), uv=pon(uv, 'f'), i=pon(fi[:, ::-1], 'i4'))   # Godot: caras en sentido horario
        if s.get('W') is not None: j, w = pesos4(s['W'][vi]); e['b'] = pon(j, 'i4'); e['w'] = pon(w, 'f')
        if s.get('id') is not None: q = s['id'][vi]; e['uv2'] = pon(np.stack([(q % 128 + .5) / 128, (q // 128 + .5) / 128], 1), 'f')
        elif s.get('W') is not None: e['uv2'] = pon(P[:, :2], 'f')   # altura en reposo: sirve para meter el pantalon bajo la prenda de arriba
        e['formas'] = []
        for n in formas:
            Vf = s['formas'].get(n); Vf = V if Vf is None else Vf; Nf = N + (normales(Vf, F) - normales(V, F)); e['formas'].append([pon(yup(Vf[vi]), 'f'), pon(yup(Nf[vi]), 'f')])
        h.append(e)
    f.close(); meta['mallas'][nombre] = dict(sups=h, formas=list(formas), nota=nota or {})

class Prenda:
    def __init__(s, ruta):
        s.ruta = ruta; s.dir = os.path.dirname(ruta); v = []; s.esc = {}; s.quita = set(); modo = ''; s.mat = None
        for l in open(ruta, errors='ignore'):
            q = l.split()
            if not q or q[0][0] == '#': continue
            if q[0] in ('x_scale', 'y_scale', 'z_scale'): s.esc[q[0][0]] = (int(q[1]), int(q[2]), float(q[3])); continue
            if q[0] == 'obj_file': s.obj = l.split(None, 1)[1].strip(); continue
            if q[0] == 'material': s.mat = l.split(None, 1)[1].strip(); continue
            if q[0] == 'verts': modo = 'v'; continue
            if q[0] == 'delete_verts': modo = 'd'; continue
            if modo == 'v' and (q[0].lstrip('-').isdigit()):
                if len(q) == 1: v.append((int(q[0]),) * 3 + (1, 0, 0, 0, 0, 0))
                elif len(q) >= 9: v.append(tuple(int(a) for a in q[:3]) + tuple(float(a) for a in q[3:9]))
                elif len(q) >= 6: v.append(tuple(int(a) for a in q[:3]) + tuple(float(a) for a in q[3:6]) + (0, 0, 0))
                else: modo = ''
            elif modo == 'd':
                if not (q[0].isdigit()): modo = ''; continue
                i = 0
                while i < len(q):
                    if i + 2 < len(q) and q[i + 1] == '-': s.quita.update(range(int(q[i]), int(q[i + 2]) + 1)); i += 3
                    else: s.quita.add(int(q[i])); i += 1
            else: modo = ''
        a = np.array(v, float); s.I = a[:, :3].astype(int); s.w = a[:, 3:6]; s.of = np.stack([a[:, 6], -a[:, 8], a[:, 7]], 1)
        T, F, UF = [], [], []; nvo = 0
        for l in open(f'{s.dir}/{s.obj}', errors='ignore'):
            if l.startswith('vt '): T.append([float(q) for q in l.split()[1:3]])
            elif l.startswith('v '): nvo += 1
            elif l.startswith('f '):
                q = [x.split('/') for x in l.split()[1:]]; vi = [int(x[0]) - 1 for x in q]; ti = [int(x[1]) - 1 if len(x) > 1 and x[1] else 0 for x in q]
                for k in range(1, len(q) - 1): F.append([vi[0], vi[k], vi[k + 1]]); UF.append([ti[0], ti[k], ti[k + 1]])
        s.F = np.array(F); T = np.array(T) if T else np.zeros((1, 2)); s.UV = T[np.array(UF)]
        assert nvo == len(s.I), (ruta, nvo, len(s.I))
    def pon(s, B):
        e = [.1, .1, .1]
        for k, ax, m in (('x', 0, 0), ('y', 2, 2), ('z', 1, 1)):
            if k in s.esc: a, b, q = s.esc[k]; e[m] = abs(B[a, ax] - B[b, ax]) / q
        return (B[s.I] * s.w[..., None]).sum(1) + s.of * np.array(e)
    def pesos(s, W): p = (W[s.I] * np.maximum(s.w, 0)[..., None]).sum(1); return p / np.maximum(p.sum(1, keepdims=True), 1e-9)
    def textura(s, clave):
        m = s.mat and f'{s.dir}/{s.mat}'
        if not m or not os.path.exists(m): m = (glob.glob(s.dir + '/*.mhmat') + [None])[0]
        if not m: return None
        for l in open(m, errors='ignore'):
            q = l.split(None, 1)
            if q and q[0] == clave and len(q) > 1: p = os.path.join(os.path.dirname(m), q[1].strip()); return p if os.path.exists(p) else None
def busca(n):
    r = glob.glob(f'{X}/clothes/{n}/*.mhclo') + glob.glob(f'{S}/clothes/{n}/*.mhclo') + glob.glob(f'{S}/{n}/*.mhclo'); assert r, n; return r[0]

# ---------------------------------------------------------------- mezcla cuello
SS = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); FQ, FT = triang(d['caras'], d['uv']); cu = idx_c[FQ].all(1); FQ, FT = FQ[cu], FT[cu]
info = {}
PAPAS = {q['id'] for q in json.load(open(f'{OUT}/../datos/padres.json'))['padres']}
G = {}
for g in 'mf':
    T = d[g + '_T'].astype(float); H = dict(zip(HUES, d[g + '_cabeza_hueso'])); z0 = H['neck_01'][2] + .012; z1 = H['head'][2] + .03; m = SS(z0, z1, T[:, 2]) * (np.abs(T[:, 0]) < .16); G[g] = dict(T=T, H=H, m=m[:, None], z0=z0, W=d[g + '_pesos'].astype(float), rob=d[g + '_robusto'] * (1 - m[:, None]))
    info[g] = {'cabeza': yup(H['head']).tolist(), 'alto': float(T[idx_c][:, 2].max())}
def cabeza(g, C):
    """forma de la cabeza de C sobre el cuerpo comun: coincide exacto en el cuello"""
    q = G[g]; D = C - q['T']; an = (np.abs(q['T'][:, 2] - (q['z0'] + .02)) < .02) & (np.abs(q['T'][:, 0]) < .08) & idx_c; D = D - D[an].mean(0); return q['T'] + D * q['m']
def afin(A, B, sel):
    a = np.concatenate([A[sel], np.ones((sel.sum(), 1))], 1); M, *_ = np.linalg.lstsq(a, B[sel], rcond=None); return M.T   # 3x4
EX = {n[3:]: d[n].astype(float) for n in d if n.startswith('ex_')}
def partes_cara(id_, g, C, raz):
    q = G[g]; esF = lambda F: (q['m'][F][..., 0] > 0).any(1); f = esF(FQ); Fc, Uc = FQ[f], FT[f]; form = {n: C + e * (q['m']) for n, e in EX.items()}; form.update(raz); N = normales(C, FQ)
    sups = [dict(mat='piel', V=C, F=Fc, UV=Uc, W=q['W'], N=N, formas=form)]
    for mat, r in (('ojo', 'eyes/high-poly' if False else 'eyes/low-poly'), ('pestana', 'eyelashes/eyelashes01'), ('ceja', 'eyebrows/eyebrow00' + {'walter': '7', 'marsh': '3', 'theo': '1', 'ravi': '1'}.get(id_, '1' if g == 'm' else '2')), ('dientes', 'teeth/teeth_base'), ('lengua', 'tongue/tongue01')):
        try: p = Prenda(busca(r))
        except AssertionError: print('falta', r); continue
        V = p.pon(C); W = np.zeros((len(V), len(HUES))); W[:, HUES.index('head')] = 1; sups.append(dict(mat=mat, V=V, F=p.F, UV=p.UV, W=W, formas={n: p.pon(c) for n, c in form.items()}))
    return sups
DEF = d['defecto'].astype(float); zt = DEF[idx_c][:, 2].max(); craneo = idx_c & (DEF[:, 2] > zt - .13) & (np.abs(DEF[:, 0]) < .1); cejas_z = (DEF[:, 2] > zt - .145) & (DEF[:, 2] < zt - .10) & (DEF[:, 1] < -.09) & idx_c; barb = idx_c & (DEF[:, 2] > zt - .28) & (DEF[:, 2] < zt - .15) & (DEF[:, 1] < -.03) & (np.abs(DEF[:, 0]) < .09)
R4 = lambda M: (lambda B: np.concatenate([B, [[0, 0, 0, 1]]]))(M); CM = np.array([[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0], [0, 0, 0, 1.]])
a_y = lambda M: (CM @ R4(M) @ np.linalg.inv(CM))[:3].tolist()
ajuste = {}
def ajustes(g, C): return dict(pelo=a_y(afin(DEF, C, craneo)), ceja=a_y(afin(DEF, C, cejas_z)), barba=a_y(afin(DEF, C, barb)), gorro=a_y(afin(G[g]['T'], C, craneo)), lentes=a_y(afin(G[g]['T'], C, cejas_z)))
if quiere('cuerpo'):
    for g in 'mf':
        if g == 'f':   # busto liso, como debajo de tela: se promedia la punta con sus vecinos
            T0 = G[g]['T']; hz = G[g]['H']['upperarm_l'][2]; E_ = np.unique(np.sort(np.concatenate([FQ[:, [0, 1]], FQ[:, [1, 2]], FQ[:, [2, 0]]]), 1), axis=0)
            for sg in (-1, 1):
                c_ = np.where((T0[:, 0] * sg > .04) & (T0[:, 0] * sg < .12) & (T0[:, 2] < hz - .03) & (T0[:, 2] > hz - .22) & idx_c)[0]; ap = T0[c_[T0[c_, 1].argmin()]]; w_ = np.clip(1.4 - np.linalg.norm(T0 - ap, axis=1) / .026, 0, 1)[:, None] * idx_c[:, None]
                for _ in range(40):
                    S_ = np.zeros_like(T0); K_ = np.zeros(len(T0)); np.add.at(S_, E_[:, 0], T0[E_[:, 1]]); np.add.at(S_, E_[:, 1], T0[E_[:, 0]]); np.add.at(K_, E_[:, 0], 1); np.add.at(K_, E_[:, 1], 1); T0 = T0 + w_ * .6 * (S_ / np.maximum(K_, 1)[:, None] - T0)
            G[g] = dict(G[g], T=T0)
        q = G[g]; f = ~(q['m'][FQ][..., 0] > 0).any(1); escribe(f'cuerpo_{g}', [dict(mat='piel', V=q['T'], F=FQ[f], UV=FT[f], W=q['W'], N=normales(q['T'], FQ), id=np.arange(len(q['T'])), formas={'robusto': q['T'] + q['rob']})], ['robusto'])
for k in [k for k in d if k.startswith('c_')]:
    i = k[2:]; g = i[1] if i[0] == 'j' and i[-1].isdigit() else None
    if i.startswith('p_'): g = 'm' if i[2:] in PAPAS else 'f'
    if g is None: g = {'theo': 'm', 'walter': 'm', 'ravi': 'm'}.get(i, 'f') if i[0] != 'g' or not i[1:].isdigit() else ('m' if i in ('g1', 'g2', 'g3', 'g4', 'g5', 'g11', 'g13', 'g15') else 'f')
    C = cabeza(g, d[k].astype(float)); raz = {}; ajuste[i] = dict(g=g, **ajustes(g, C))
    for r in ('asiatico', 'caucasico', 'africano'):
        if f'r_{i}_{r}' in d: raz[r] = cabeza(g, d[f'r_{i}_{r}'].astype(float)); ajuste[i][r] = ajustes(g, raz[r])
    if quiere('cabeza_' + i): escribe('cabeza_' + i, partes_cara(i, g, C, raz), list(EX) + list(raz))

# ---------------------------------------------------------------- prendas
C_ = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gente_prendas.json')))
masc = {}
def lee(p, t):
    a = cv2.imread(p, -1)
    if a is None: return None
    if a.dtype == np.uint16: a = (a // 257).astype(np.uint8)
    if a.ndim == 2: a = cv2.cvtColor(a, cv2.COLOR_GRAY2BGR)
    return cv2.resize(a, (t, t), interpolation=cv2.INTER_AREA) if a.shape[0] != t or a.shape[1] != t else a
for n, c in C_.items():
    p = Prenda(busca(c['de'])); c['_n'] = len(p.F)
    if quiere('ropa_' + n):
        for g in (c['g'] if c['g'] != 'u' else 'mf'):
            q = G[g]; V = p.pon(q['T']); k = c.get('capa', 2) / 1000
            if c['tipo'] == 'arriba' and not c.get('fajada'): zc = q['H']['spine_01'][2]; k = (k + .011 * (1 - SS(zc + .02, zc + .14, V[:, 2])) * (np.abs(V[:, 0]) < .3))[:, None]   # por fuera del pantalon
            if c['tipo'] == 'abajo': zc = q['H']['spine_01'][2]; k = (k - .003 * SS(zc - .02, zc + .06, V[:, 2]))[:, None]
            nv_ = normales(V, p.F); V = V + nv_ * k
            if c['tipo'] in ('gorro', 'lentes'): escribe(f'ropa_{n}_{g}', [dict(mat=n, V=V, F=p.F, UV=p.UV, formas={})], [], {'suela': 0}); continue
            Rb = p.pon(q['T'] + q['rob']); Rb = Rb + normales(Rb, p.F) * k; F, UV = p.F, p.UV
            if c.get('sin_calceta'): f = (V[F][..., 2] < .125).any(1); F, UV = F[f], UV[f]
            escribe(f'ropa_{n}_{g}', [dict(mat=n, V=V, F=F, UV=UV, W=p.pesos(q['W']), formas={'robusto': Rb})], ['robusto'], {'suela': float(-V[:, 2].min()) if c['tipo'] == 'zapatos' else 0, 'bajo': float(np.percentile(V[np.abs(V[:, 0]) < .12][:, 2], 1)) if c['tipo'] == 'arriba' and not c.get('fajada') else 9})
        M = np.zeros((128, 128), np.uint8); [M.__setitem__((v // 128, v % 128), 255) for v in p.quita if v < 13380]; cv2.imwrite(f'{OUT}/tex/{n}_tapa.png', M)
    if quiere('tex_' + n) or quiere('ropa_' + n):
        t = c.get('px', 1024); df = p.textura('diffuseTexture'); a = lee(df, t) if df else np.full((8, 8, 3), 200, np.uint8); al = a[..., 3] if a.shape[2] == 4 else None; b = a[..., :3].astype('f')
        if c.get('color') == 'tinte':
            u = np.zeros((t, t), np.uint8); cv2.fillPoly(u, [(np.stack([x[:, 0] % 1.0001, 1 - x[:, 1] % 1.0001], 1) * t).astype(np.int32) for x in p.UV], 255) if a.shape[0] == t else None
            l = b.max(2) if c.get('max') else b @ np.array([.114, .587, .299], 'f'); s = l[u > 0] if (u > 0).any() else l; md = max(np.median(s), 4); l = np.clip(l / md, .25, 1.45) ** c.get('gama', .8); b = np.repeat((l * 165)[..., None], 3, 2)
        if c.get('liso'): b[:] = 190
        o = np.clip(b, 0, 255).astype(np.uint8); usa_a = al is not None and (al < 128).mean() > .02 and c.get('alfa', True); c['alfa_'] = bool(usa_a)
        if usa_a: cv2.imwrite(f'{OUT}/tex/{n}.png', np.dstack([o, al]))
        else: cv2.imwrite(f'{OUT}/tex/{n}.jpg', o, [1, 91])
        nm = p.textura('normalmapTexture') or (glob.glob(p.dir + '/*[nN]ormal*') + glob.glob(p.dir + '/*NRM*') + glob.glob(p.dir + '/*_nm*') + [None])[0]; bm = p.textura('bumpmapTexture') or (glob.glob(p.dir + '/*[bB]ump*.png') + [None])[0]
        if nm: q_ = lee(nm, t)[..., :3]
        else:
            h = cv2.GaussianBlur((lee(bm, t)[..., :3].mean(2) if bm else l if c.get('color') == 'tinte' else o.mean(2)).astype('f'), (0, 0), .8); f_ = c.get('relieve', 1.) * (.012 if bm else .02) * (1 if h.max() > 4 else 90); gx = cv2.Sobel(h, cv2.CV_32F, 1, 0) * f_; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1) * f_; N_ = np.dstack([np.ones_like(gx), gy, -gx]); N_ /= np.linalg.norm(N_, axis=2, keepdims=True); q_ = ((N_ * .5 + .5) * 255).astype(np.uint8)
        if 'borra' in c:   # letreros del modelo original: se tapan con tela del mismo relieve
            x0, y0, x1, y1, dy = [int(v * q_.shape[0]) for v in c['borra']]; q_ = q_.copy(); q_[y0:y1, x0:x1] = q_[y0 - dy:y1 - dy, x0:x1]
        cv2.imwrite(f'{OUT}/tex/{n}_n.png', cv2.resize(q_, (min(t, 1024),) * 2, interpolation=cv2.INTER_AREA))
json.dump({k: {a: b for a, b in c.items() if a not in ('de', 'px', 'gama', 'max', 'relieve', 'borra')} for k, c in C_.items()}, open(OUT + '/prendas.json', 'w'), ensure_ascii=False, indent=0) if not SOLO else None

# ---------------------------------------------------------------- pelo de hebras
if quiere('pelo'):
    P = np.load(PELOS); rg = np.random.default_rng(4); cen = np.array([0, DEF[craneo][:, 1].mean(), zt - .10])
    def curvas(n): L = P[n + '_L']; o = np.concatenate([[0], np.cumsum(L)]); return P[n + '_P'].astype(float), L, o
    def muestra(n, K, s, corte=1.):
        p, L, o = curvas(n); e = rg.permutation(len(L))[:K]; r = np.zeros((len(e), s, 3)); t = np.linspace(0, corte, s)
        for a, c in enumerate(e): x = t * (L[c] - 1); i = np.minimum(x.astype(int), L[c] - 2); q = p[o[c]:o[c + 1]]; r[a] = q[i] + (q[i + 1] - q[i]) * (x - i)[:, None]
        return r
    def raices(n, K): r = muestra(n, K, 2); q = r[:, 0]; nn = q - cen; nn /= np.linalg.norm(nn, axis=1, keepdims=True); return q, nn
    def rizo(n, K, largo, radio, vueltas, s, caida=0., var=.25):
        q, nn = raices(n, K); k = len(q); fr = np.clip((-q[:, 1] - .045) / .06, 0, 1)[:, None] * (np.abs(q[:, :1]) < .075)   # los rizos del frente crecen hacia atras y a los lados
        nn = nn * (1 - .55 * fr) + fr * np.concatenate([np.sign(q[:, :1] + 1e-6) * .55, np.full((k, 1), .55), np.full((k, 1), .30)], 1); nn /= np.linalg.norm(nn, axis=1, keepdims=True); t = np.linspace(0, 1, s)[None, :, None]; La = largo * (1 + var * rg.normal(size=(k, 1, 1))).clip(.55, 1.2); a = np.cross(nn, [0, 0, 1.]); a /= np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-6); b = np.cross(nn, a); f = rg.uniform(0, 6.28, (k, 1)); w = f + vueltas * 6.28 * t[..., 0] * rg.choice([-1, 1], (k, 1)); R = radio * np.minimum(1, t[..., 0] * 5)
        jit = rg.normal(size=(k, 1, 3)) * .09; return q[:, None] + (nn[:, None] + jit) * La * t + (a[:, None] * np.cos(w)[..., None] + b[:, None] * np.sin(w)[..., None]) * R[..., None] + np.array([0, 0, -1.]) * caida * t ** 2
    def estira(K, s):
        """pelo peinado hacia atras, pegado al craneo, hasta la liga"""
        q, nn = raices('short_hedgehog', K); fin = cen + np.array([0, .118, .028]); t = np.linspace(0, 1, s)[None, :, None]; a = q - cen; b = (fin + rg.normal(size=q.shape) * .006) - cen; ra = np.linalg.norm(a, axis=1)[:, None, None]; rb = np.linalg.norm(b, axis=1)[:, None, None]; ua = (a / ra[:, 0])[:, None]; ub = (b / rb[:, 0])[:, None]
        u = ua * (1 - t) + ub * t; u /= np.linalg.norm(u, axis=2, keepdims=True); c = u * (ra * (1 - t) + rb * t + (.004 + .003 * rg.random((len(q), 1, 1))) * np.sin(np.pi * np.minimum(t * 1.3, 1)) + .002)
        D, i = kd.query(c.reshape(-1, 3) + cen); sup = DEF[craneo][i]; r1 = np.linalg.norm(sup - cen, axis=1).reshape(len(q), s, 1); rc = np.linalg.norm(c, axis=2, keepdims=True); return cen + c / rc * np.maximum(rc, r1 + .003)
    from scipy.spatial import cKDTree
    kd = cKDTree(DEF[craneo])
    ES = {}   # nombre: lista de grupos (hebras K x s x 3, ancho en mm)
    for lv, k, an in (('a', 1., 1.), ('b', .42, 1.75), ('c', .10, 4.2)):
        K = lambda n: int(n * k); sg = lambda s: s if lv != 'c' else max(3, s // 2 + 1)
        ES[lv] = dict(puas=[(muestra('short_hedgehog', K(15000), sg(4)), .85 * an)], despeinado=[(muestra('hedgehog', K(14000), sg(6)), .78 * an)], corto=[(muestra('basic_short_hair', K(17000), sg(6)), .72 * an)], rapado=[(muestra('short_hedgehog', K(17000), 2, .42), .8 * an)], calva=[(muestra('short_crown', K(9000), sg(4)), .8 * an)],
                      hombro=[(muestra('hair_to_shoulder', K(14500), sg(12)), .80 * an)], lacio=[(muestra('straight_hair_to_shoulder', K(10190), sg(10)), .95 * an)], cola=[(estira(K(9000), sg(7)), 1.15 * an), (muestra('short_ponnytail', K(1654 * 1.) if lv == 'a' else K(3600), sg(16)), 1.5 * an)], trenza=[(estira(K(9000), sg(7)), 1.15 * an), (muestra('back_pigtail', max(K(1200), 90), 40 if lv != 'c' else 20), 2.0 * an)],
                      afro=[(rizo('short_hedgehog', K(11000), .046, .0038, 3.0, sg(12), 0, .14), 1.15 * an)], rizado=[(rizo('basic_short_hair', K(8500), .036, .0060, 2.0, sg(12), .02, .2), 1.15 * an)], rizo_corto=[(rizo('short_hedgehog', K(10500), .020, .0035, 1.6, sg(8)), .95 * an)], rizado_largo=[(rizo('straight_hair_to_shoulder', K(7000), .075, .0085, 4.6, 32 if lv == 'a' else sg(18), .17, .2), 1.3 * an)],
                      ceja=[(muestra('wild_eyebrow', max(K(460), 90), 4, .5), .24 * min(an, 2.2))], ceja_gruesa=[(muestra('wild_eyebrow', max(K(800), 120), 4, .6), .28 * min(an, 2.2))], barba=[(muestra('wild_thick_beard', K(8000), 3, .30), .6 * an)], barba_corta=[(muestra('wild_beard', K(4206), 3, .16), .5 * an)], bigote=[(muestra('wild_thick_moustache', max(K(1424), 200), 4, .42), .42 * min(an, 2.5))])
    from scipy.spatial import cKDTree
    kd = cKDTree(DEF[craneo]); nc = normales(DEF, FQ)[craneo]
    zc_ = zt - .095
    def despeja(C):
        """quita las hebras que taparian la cara"""
        t = (np.abs(C[..., 0]) < .058) & (C[..., 1] < -.075) & (C[..., 2] < zc_ + .016) & (C[..., 2] > zc_ - .20); return C[~t.any(1)]
    def linea(C):
        """nacimiento del pelo parejo: sin pico al centro de la frente"""
        q = C[:, 0]; z = 1.6265 - 2.2 * q[:, 0] ** 2 + rg.normal(size=len(q)) * .0022; return C[~((q[:, 1] < -.085) & (np.abs(q[:, 0]) < .052) & (q[:, 2] < z))]
    def recorta(C):
        """pelo corto: la hebra termina antes de caer sobre la frente"""
        k, s, _ = C.shape; t = (np.abs(C[..., 0]) < .060) & (C[..., 1] < -.080) & (C[..., 2] < 1.6165 + (rg.random((k, 1)) - .5) * .008); t[:, 0] = False; m = t.any(1); i = np.where(m, t.argmax(1), s - 1); D = C.copy()
        for a in np.nonzero(m)[0]:
            x = np.linspace(0, max(i[a] - .5, .6), s); j = np.minimum(x.astype(int), s - 2); D[a] = C[a, j] + (C[a, j + 1] - C[a, j]) * (x - j)[:, None]
        return D
    def aplasta(C, alto=.017):
        """que la coronilla no se levante como techo"""
        f = C.reshape(-1, 3); _, i = kd.query(f); b = DEF[craneo][i]; v = f - b; h = np.linalg.norm(v, axis=1, keepdims=True); m = np.clip((f[:, 2:3] - (zt - .085)) / .03, 0, 1); hh = alto * np.tanh(h / alto); return (b + v / np.maximum(h, 1e-6) * (h * (1 - m) + hh * m)).reshape(C.shape)
    for lv, es in ES.items():
        for n, gr in es.items():
            if n == 'bigote': gr = [(c[(np.abs(c[..., 0]) < .0265).all(1) & (c[..., 2] > 1.4815).all(1)], a) for c, a in gr]
            if n not in ('ceja', 'ceja_gruesa', 'barba', 'barba_corta', 'bigote'): gr = [(linea(c), a) for c, a in gr]
            if n in ('hombro', 'lacio'): gr = [(aplasta(c), a) for c, a in gr]
            if n in ('corto', 'despeinado', 'rapado', 'puas'): gr = [(recorta(c), a) for c, a in gr]
            if n in ('hombro', 'lacio', 'rizado_largo', 'rizado', 'afro', 'rizo_corto'): gr = [(despeja(c), a) for c, a in gr]
            Pv, Nv, Tv, U, U2, Fi = [], [], [], [], [], []; b0 = 0; todo = np.concatenate([g[0].reshape(-1, 3) for g in gr]); ar = cKDTree(todo[rg.permutation(len(todo))[:20000]])
            for C, an in gr:
                k, s, _ = C.shape; T = np.gradient(C, axis=1); T /= np.maximum(np.linalg.norm(T, axis=2, keepdims=True), 1e-9); fl = C.reshape(-1, 3); r = fl - cen; r /= np.linalg.norm(r, axis=1, keepdims=True); dd, ii = kd.query(fl); no = nc[ii] * .5 + r * .8 + rg.normal(size=fl.shape) * .12; no -= T.reshape(-1, 3) * (no * T.reshape(-1, 3)).sum(1, keepdims=True); no /= np.maximum(np.linalg.norm(no, axis=1, keepdims=True), 1e-9)
                fuera = fl + r * .012; dens = np.array([len(x) for x in ar.query_ball_point(fuera, .009)]) if len(fl) < 260000 else np.zeros(len(fl)); oc = 1 - np.clip(dens / max(np.percentile(dens, 92), 1), 0, 1) * .75 if dens.any() else np.ones(len(fl))
                az = np.repeat(rg.random(k), s); t = np.tile(np.linspace(0, 1, s), k); af = np.minimum(1, (1.02 - t) * 3) ** .7   # punta afilada
                for lado in (-1, 1): Pv.append(fl); Nv.append(no); Tv.append(np.concatenate([yup(T.reshape(-1, 3)), np.full((k * s, 1), lado)], 1)); U.append(np.stack([lado * an * .5e-3 * af, t], 1)); U2.append(np.stack([az, oc], 1))
                g = np.arange(k * s).reshape(k, s); a, b = g[:, :-1].ravel(), g[:, 1:].ravel(); c_, d_ = a + k * s, b + k * s; Fi.append(np.concatenate([np.stack([a, b, c_], 1), np.stack([c_, b, d_], 1)]) + b0); b0 += 2 * k * s
            f = open(f'{TMP}/pelo_{n}_{lv}.bin', 'wb'); o = []
            for a, t in ((yup(np.concatenate(Pv)), 'f'), (yup(np.concatenate(Nv)), 'f'), (np.concatenate(Tv), 'f'), (np.concatenate(U), 'f'), (np.concatenate(Fi), 'i4'), (np.concatenate(U2), 'f')): a = np.ascontiguousarray(a, t); o.append([f.tell(), a.size]); f.write(a.tobytes())
            f.close(); meta['mallas'][f'pelo_{n}_{lv}'] = dict(sups=[dict(mat='pelo', v=o[0], n=o[1], t=o[2], uv=o[3], i=o[4], uv2=o[5], formas=[])], formas=[], nota={})
json.dump(dict(cuerpos=info, cabezas=ajuste, huesos=HUES), open(OUT + '/ajustes.json', 'w')); json.dump(meta, open(TMP + '/meta.json', 'w')); print(len(meta['mallas']), 'mallas')
