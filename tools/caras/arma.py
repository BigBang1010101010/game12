"""Cabezas fotograficas (Microsoft Rocketbox, MIT) sobre los cuerpos del juego.
Lee /tmp/caras/npz/*.npz (cabeza2.py), acomoda cada cabeza en el cuello del cuerpo comun, transfiere pesos y escribe
binarios para gente_godot.gd, texturas y los campos de rasgos (cuanto se aparta cada rostro del promedio) con que el
juego mezcla a los papas. Uso: python tools/caras/arma.py demo [avatar...]"""
import sys, os, json, glob, numpy as np, cv2
from PIL import Image
from scipy.spatial import cKDTree
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
AQ = os.path.dirname(os.path.abspath(__file__)); D = sys.argv[1]; SOLO = sys.argv[2:]; TMP = '/tmp/gente_bin'; NPZ = os.environ.get('NPZ', '/tmp/caras/npz'); os.makedirs(D + '/rostros/mallas', exist_ok=True); os.makedirs(D + '/rostros/tex', exist_ok=True)
src = open(AQ + '/../gente_mallas.py').read(); ini = src.index('def normales'); fin = src.index('def pesos4'); exec(src[ini:fin])
yup = lambda v: np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1); SS = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
RP = json.load(open(AQ + '/reparto.json')); d = np.load('/tmp/gente.npz'); HU = [str(x) for x in d['m_huesos']]; ic = np.zeros(len(d['defecto']), bool); ic[d['grupo_cuerpo']] = True
Q = d['caras']; Q = Q[ic[Q].all(1)]; TQ = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]])
usa = sorted({v[0] for v in RP['gente'].values()} | {p[0] for g in 'mf' for p in RP['peinados'][g].values()}); padres = {v[0] for k, v in RP['gente'].items() if k.startswith('p_')}; donas = {p[0]: g for g in 'mf' for p in RP['peinados'][g].values()}
gen = lambda a: 'f' if (a[:2] == 'F_' or '_F_' in a) else 'm'; esc = {'m': .972, 'f': .955}
carpeta = lambda a: [x for x in glob.glob('/tmp/caras/Microsoft-Rocketbox/Assets/Avatars/*/' + a.replace('F_Adult', 'Female_Adult').replace('F_Party', 'Female_Party').replace('M_Adult', 'Male_Adult').replace('_F_', '_Female_').replace('_M_', '_Male_').replace('Female_Party', 'Female_Party'))][0]
B = {}
for g in 'mf':
    T = d[g + '_T'].astype(float); H = dict(zip(HU, d[g + '_cabeza_hueso'])); nV = normales(T, TQ)
    ez = {'m': (0.031, -.128, 1.6545), 'f': (.029, -.1055, 1.4655)}[g]     # centro de los ojos en el cuerpo comun
    sel = ic & (T[:, 2] > H['neck_01'][2] - .10) & (np.abs(T[:, 0]) < .2); B[g] = dict(T=T, H=H, n=nV, ojo=np.array([0, ez[1], ez[2]]), sel=np.where(sel)[0], W=d[g + '_pesos'].astype(float)); B[g]['kd'] = cKDTree(T[sel])
G = lambda x, k: cv2.GaussianBlur(x, (0, 0), k); LIN = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def tex(a):
    R = carpeta(a); f = lambda k: Image.open(sorted(glob.glob(f'{R}/Textures/*{k}*.tga'))[0]); c = np.asarray(f('head_color').convert('RGB').resize((2048, 2048))).astype('f') / 255; n = np.asarray(f('head_normal').convert('RGB').resize((2048, 2048))).astype('f') / 255
    try: sp = np.asarray(f('head_specular').convert('L').resize((2048, 2048))).astype('f') / 255
    except IndexError: sp = np.full((2048, 2048), .25, 'f')
    try: o = f('opacity_color').convert('RGBA')
    except IndexError: o = None
    return c, n, sp, o
yy, xx = np.mgrid[0:512, 0:512].astype('f') / 512
def mascara_pelo(c):
    """pelo contra piel: color de las esquinas de arriba contra mejillas y cuello"""
    s = cv2.resize(c, (512, 512), interpolation=cv2.INTER_AREA); L = np.log(G(s, 1.6) + .03); caja = lambda x0, y0, x1, y1: L[int(y0 * 512):int(y1 * 512), int(x0 * 512):int(x1 * 512)].reshape(-1, 3)
    P = np.concatenate([caja(.40, .33, .46, .40), caja(.54, .33, .60, .40), caja(.42, .56, .58, .60), caja(.45, .17, .55, .22)]); H_ = np.concatenate([caja(.10, .12, .26, .24), caja(.74, .12, .90, .24)])
    lum = G(s @ np.array([.3, .59, .11], 'f'), 1); rug = G(np.abs(lum - G(lum, 2.5)) / (G(lum, 6) + .05), 5)
    def gau(X): m = np.median(X, 0); C = np.cov(X.T) + np.eye(3) * .008; return m, np.linalg.inv(C), np.linalg.slogdet(C)[1]
    mp, ip, dp = gau(P); mh, ih, dh = gau(H_); dm = lambda m, i, de: np.einsum('...i,ij,...j', L - m, i, L - m) + de; ll = (dm(mp, ip, dp) - dm(mh, ih, dh)) * .5 + (rug - .035) * 40
    r_ = np.hypot(xx - .5, yy - .31); q0 = 1 / (1 + np.exp(-np.clip(ll * .8, -20, 20))); medio = SS(.215, .235, yy) * (1 - SS(.160, .185, np.abs(xx - .5)))   # cejas, ojos y barba no son pelo de la cabeza
    ore = np.exp(-(((np.abs(xx - .5) - .255) / .050) ** 2 + ((yy - .345) / .080) ** 2) ** 2); abajo = 1 - SS(.44, .53, yy); pr = q0 * SS(.10, .19, r_) * (1 - medio) * abajo
    seguro = SS(.225, .275, r_) * (1 - SS(.27, .36, yy)) * (1 - ore); pr = np.maximum(pr, seguro) * (1 - .9 * ore * (q0 < .98)); fu = q0 * (ll > 2.5); nuca = (yy > .44) & (np.abs(xx - .5) > .30); pr = np.where(nuca, np.maximum(pr, fu), pr)
    caja_b = (xx < .21) | ((xx < .36) & (yy > .82)); pr = np.where(yy > .58, np.where(caja_b, 0, np.where((yy > .64) | nuca, fu, pr)), pr)
    return np.clip(G(pr.astype('f'), 1.2), 0, 1)
REG = np.stack([1 - SS(.29, .335, yy), SS(.29, .335, yy) * (1 - SS(.385, .405, yy)) * np.exp(-(np.abs(xx - .5) / .075) ** 4), SS(.385, .405, yy) * (1 - SS(.445, .47, yy)) * np.exp(-(np.abs(xx - .5) / .095) ** 4), np.zeros_like(xx)], -1); REG[..., 3] = 1 - REG[..., :3].sum(-1)
CARA = (1 - SS(.155, .235, np.abs(xx - .5))) * SS(.105, .165, yy) * (1 - SS(.50, .60, yy))
cv2.imwrite(D + '/rostros/tex/regiones.png', (np.dstack([REG[..., 2], REG[..., 1], REG[..., 0], CARA]) * 255).astype('u1'))
CALVA = os.environ.get('CALVA') == '1'; KA = {}
if CALVA: sys.path.insert(0, AQ + '/../pelo'); import peina as pc
geo = {}; info = {}; campos = {}
LISTA = [a for a in usa]
for a in LISTA:
    r = np.load(f'{NPZ}/{a}.npz'); g = gen(a); b = B[g]; s = esc[g]; oj = r['ojos'].mean(0); pone = lambda P, oj=oj, s=s, bo_=b['ojo']: (P - np.array([0, oj[1], oj[2]])) * s + bo_
    form = {n: pone(r['s_' + n].astype(float)) for n in r['formas']}; V = pone(r['V'].astype(float)); ab = .12 if g == 'm' else .10; dp = form['parpadeo'] - V; V0 = V.copy(); V = V + dp * ab; form = {n: (V + (f - V0) if n != 'parpadeo' else f) for n, f in form.items()}
    alto_ = SS(b['ojo'][2] + .006, b['ojo'][2] + .017, V[:, 2])[:, None]; form['cejas'] = V + (form['sorpresa'] - V) * alto_   # solo la frente y las cejas
    mats = [str(m) for m in r['mats']]; M = r['M']; F = r['F']; UV = r['UV'].astype(float); hd = [i for i, m in enumerate(mats) if 'head' in m][0]; op = [i for i, m in enumerate(mats) if 'opacity' in m]; bo = mats.index('boca')
    # campo de posiciones en UV (solo piel de la cara)
    f = M == hd; uvv = UV[f].reshape(-1, 2); vi = F[f].reshape(-1); q = (np.abs(uvv[:, 0] - .5) < .30) & (uvv[:, 1] > .34) & (uvv[:, 1] < .95); k, i1 = np.unique(np.round(uvv[q] * 4096).astype(int), axis=0, return_index=True); pu = uvv[q][i1]; pv = V[vi[q][i1]]
    n_ = 256; gx, gy = np.meshgrid((np.arange(n_) + .5) / n_, 1 - (np.arange(n_) + .5) / n_); I = LinearNDInterpolator(pu, pv)(np.stack([gx, gy], -1)); J = NearestNDInterpolator(pu, pv)(np.stack([gx, gy], -1)); campos[a] = np.where(np.isnan(I), J, I)
    geo[a] = dict(r=r, g=g, V=V, form=form, mats=mats, M=M, F=F, UV=UV, hd=hd, op=op, bo=bo, pone=pone, V0=V0)
media = {g: np.median([campos[a] for a in LISTA if gen(a) == g], 0) for g in 'mf'}
# ---------------------------------------------------------------- cabezas limpias
# Varias mujeres traen el pelo viejo modelado como un casco que tapa orejas, sienes y cuello. A esas se les deja su cara
# (parpados, nariz, labios, gestos) y el resto sale de una cabeza limpia que se amolda a la suya, con piel del mismo tono.
PLANTILLA = {'f': 'F_Adult_04', 'm': 'M_Adult_11'}; SIN_FRENTE = {'Business_F_03', 'F_Adult_12', 'F_Adult_03'}   # estas traian el fleco pintado hasta las cejas
LIMPIAR = [x for x in ('Business_F_01', 'Business_F_02', 'Business_F_03', 'F_Adult_02', 'F_Adult_03', 'F_Adult_05', 'F_Adult_08', 'F_Adult_11', 'F_Adult_12', 'F_Adult_14', 'F_Adult_15', 'F_Party_01', 'F_Party_02', 'Business_M_01', 'Business_M_02', 'M_Adult_01', 'M_Adult_02', 'M_Adult_10', 'Sports_M_03') if x in LISTA] if CALVA else []
if LIMPIAR and not all(x in geo for x in PLANTILLA.values()): raise SystemExit('falta una plantilla')
def zona_cara(x, y, arriba, m=0.0):
    """1 adentro de la cara (coordenadas de la foto, y hacia abajo); m la encoge"""
    ancho = np.interp(y, [.165, .215, .25, .34, .42, .48, .52], [.085, .125, .150, .152, .140, .105, .060]) - m; return (np.abs(x - .5) < ancho) & (y > arriba + m) & (y < .515 - m)
def en_uv(U, X, q, k=24):
    """por cada punto q de la foto: valor de X (por esquina de triangulo) en el triangulo que lo contiene"""
    c = U.mean(1); t = cKDTree(c); _, ii = t.query(q, k=k); a, b, d = U[ii, 0], U[ii, 1], U[ii, 2]; p = q[:, None]; v0, v1, v2 = b - a, d - a, p - a
    de = v0[..., 0] * v1[..., 1] - v1[..., 0] * v0[..., 1]; de = np.where(np.abs(de) < 1e-12, 1e-12, de); w1 = (v2[..., 0] * v1[..., 1] - v1[..., 0] * v2[..., 1]) / de; w2 = (v0[..., 0] * v2[..., 1] - v2[..., 0] * v0[..., 1]) / de; w0 = 1 - w1 - w2; w = np.stack([w0, w1, w2], -1); malo = np.maximum(-w.min(-1), 0); j = malo.argmin(1); f = np.arange(len(q)); wj = np.clip(w[f, j], 0, 1); wj /= wj.sum(1, keepdims=True)
    return (X[ii[f, j]] * wj[..., None]).sum(1), malo[f, j] < .02
def parte(V, F, U, arr):
    """parte en dos las aristas de la plantilla que quedan en la franja de union: con triangulos chicos sigue el filo de la quijada de cada quien"""
    def banda(q): return zona_cara(q[..., 0], 1 - q[..., 1], arr, -.020) & ~zona_cara(q[..., 0], 1 - q[..., 1], arr, .020) & (q[..., 1] < 1 - arr - .02)
    k = {}; Vn = [V]; nv = len(V); m = banda((U + np.roll(U, -1, 1)) / 2)   # arista j: de la esquina j a la j+1
    for f, j in zip(*np.where(m)):
        e = tuple(sorted((int(F[f, j]), int(F[f, (j + 1) % 3]))))
        if e[0] != e[1] and np.linalg.norm(V[e[0]] - V[e[1]]) > .0022: k.setdefault(e, 0)
    for i, e in enumerate(k): k[e] = nv + i
    if k: Vn.append(np.array([(V[e[0]] + V[e[1]]) / 2 for e in k]))
    Fo, Uo = [], []
    for f in range(len(F)):
        c = [k.get(tuple(sorted((int(F[f, j]), int(F[f, (j + 1) % 3])))), -1) for j in range(3)]; n = sum(x >= 0 for x in c)
        if n == 0: Fo.append(F[f]); Uo.append(U[f]); continue
        v, u, mu = list(F[f]), U[f], [(U[f, j] + U[f, (j + 1) % 3]) / 2 for j in range(3)]
        def pon(*t): Fo.append([x[0] for x in t]); Uo.append([x[1] for x in t])
        A = [(v[j], u[j]) for j in range(3)]; H = [(c[j], mu[j]) for j in range(3)]
        if n == 3: pon(A[0], H[0], H[2]); pon(A[1], H[1], H[0]); pon(A[2], H[2], H[1]); pon(H[0], H[1], H[2])
        elif n == 1: j = [x >= 0 for x in c].index(True); pon(A[j], H[j], A[(j + 2) % 3]); pon(H[j], A[(j + 1) % 3], A[(j + 2) % 3])
        else: j = [x >= 0 for x in c].index(False); b, d = (j + 1) % 3, (j + 2) % 3; pon(A[d], H[d], H[b]); pon(H[d], A[j], A[b]); pon(H[d], A[b], H[b])
    return np.concatenate(Vn), np.array(Fo), np.array(Uo)
def limpia(a):
    e = geo[a]; g = e['g']; t = geo[PLANTILLA[g]]; arr = .285 if a in SIN_FRENTE else .165; Va, Fa, Ma, Ua = e['V'], e['F'], e['M'], e['UV']; Vt, Ft, Mt, Ut = t['V'], t['F'], t['M'], t['UV']; ks = list(e['form'])
    ca = Ua.mean(1); ox, oy, oz = B[g]['ojo']; nucleo = lambda P: (np.abs(P[:, 0]) < .042) & (P[:, 2] > oz - .105) & (P[:, 2] < oz + .012) & (P[:, 1] < oy + .050)   # boca y nariz por dentro
    interior = lambda c_: ~((np.abs(c_[:, 0] - .5) < .33) & (1 - c_[:, 1] > .10) & (1 - c_[:, 1] < .70))   # por su lugar en la foto: ahi no hay piel de la cara ni del cuello
    keep = (Ma != e['hd']) | zona_cara(ca[:, 0], 1 - ca[:, 1], arr) | (zona_cara(Ua[..., 0], 1 - Ua[..., 1], arr).sum(1) >= 2) | (nucleo(Va[Fa].mean(1)) & interior(ca)); qt = Mt == t['hd']; Ft, Ut = Ft[qt], Ut[qt]; ct = Ut.mean(1); qf = ~(zona_cara(Ut[..., 0], 1 - Ut[..., 1], arr, .042).all(1) | (nucleo(Vt[Ft].mean(1)) & interior(ct))); Ft, Ut = Ft[qf], Ut[qf]; n0_ = len(Ft)
    Vt, Ft, Ut = parte(Vt, Ft, Ut, arr)
    print('  union', n0_, '->', len(Ft), 'triangulos', flush=True)
    uv = np.zeros((len(Vt), 2)); uv[Ft.reshape(-1)] = Ut.reshape(-1, 2); usado = np.zeros(len(Vt), bool); usado[Ft.reshape(-1)] = True
    # cuanto se mueve la plantilla para quedar exactamente sobre la cara de esta persona
    fh = Ma == e['hd']; todo = np.concatenate([Va] + [e['form'][k] - Va for k in ks], 1); val, ok = en_uv(Ua[fh], todo[Fa[fh]], uv); ha_ = mascara_pelo(tex(a)[0]); hu_ = ha_[np.clip(((1 - uv[:, 1]) * 512).astype(int), 0, 511), np.clip((uv[:, 0] * 512).astype(int), 0, 511)]; cerca_ = np.linalg.norm(val[:, :3] - Vt, axis=1) < .022
    fijo = usado & ok & (zona_cara(uv[:, 0], 1 - uv[:, 1], arr, -.004) | (zona_cara(uv[:, 0], 1 - uv[:, 1], arr, -.026) & (hu_ < .06) & cerca_))
    zf = t['form']; D_ = np.zeros((len(Vt), 3 * (len(ks) + 1))); D_[fijo, :3] = (val[:, :3] - Vt)[fijo]; D_[fijo, 3:] = val[fijo, 3:]
    cen = np.array([0, oy + .09, oz + .02]); quieto = usado & ~fijo & ((Vt[:, 1] > cen[1] + .035) | (Vt[:, 2] < B[g]['H']['neck_01'][2] + .035))
    E = np.unique(np.sort(np.concatenate([Ft[:, [0, 1]], Ft[:, [1, 2]], Ft[:, [2, 0]]]), 1), axis=0); gr = np.zeros(len(Vt)); np.add.at(gr, E[:, 0], 1); np.add.at(gr, E[:, 1], 1); libre = usado & ~fijo & ~quieto
    from scipy.sparse import coo_matrix
    A_ = coo_matrix((np.ones(2 * len(E)), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), shape=(len(Vt),) * 2).tocsr(); iv = 1 / np.maximum(gr, 1)[:, None]
    for _ in range(700): D_ = np.where(libre[:, None], (A_ @ D_) * iv, D_)
    # la franja donde se enciman las dos mallas: la de la plantilla se hunde medio milimetro para que no parpadeen una con otra
    nt_ = normales(Vt + D_[:, :3], Ft); nt_ = nt_ / np.maximum(np.linalg.norm(nt_, axis=1, keepdims=True), 1e-9); hunde = usado & fijo & zona_cara(uv[:, 0], 1 - uv[:, 1], arr, .004); D_[hunde, :3] -= nt_[hunde] * .0007
    Vn = Vt + D_[:, :3]; fn = {k: Vn + D_[:, 3 + 3 * i:6 + 3 * i] for i, k in enumerate(ks)}
    # suelda la franja comun con los vertices de su cara
    ua = np.full((len(Va), 2), 9.0); ka_ = Fa[fh & keep]; ua[ka_.reshape(-1)] = Ua[fh & keep].reshape(-1, 2); d, i = cKDTree(np.concatenate([ua * .5, Va * 1.0], 1)).query(np.concatenate([uv * .5, Vn * 1.0], 1)); sold = usado & ~hunde & (d < .0016); idx = np.where(sold, i, np.arange(len(Vt)) + len(Va)); wa = np.zeros(len(Va)); en_ = ua[:, 0] < 5; wa[en_] = 1 - np.mean([zona_cara(ua[en_, 0], 1 - ua[en_, 1], arr, m_) for m_ in (0, .004, .008, .012, .016, .020, .024)], 0); print('limpia', a, 'fijos', fijo.sum(), 'soldados', int((usado & (d < .0016)).sum()), 'mayor corrimiento mm', round(1000 * np.linalg.norm(D_[usado, :3], axis=1).max(), 1), flush=True)
    F_ = idx[Ft]; bien = (F_[:, 0] != F_[:, 1]) & (F_[:, 1] != F_[:, 2]) & (F_[:, 0] != F_[:, 2]); F_, Ut = F_[bien], Ut[bien]
    # la orilla de su cara que sobresale se mete justo debajo de la piel de la plantilla: nada queda levantado
    nf_ = normales(Vn, Ft); nf_ = nf_ / np.maximum(np.linalg.norm(nf_, axis=1, keepdims=True), 1e-9); iu = np.where(usado)[0]; so_ = np.where(en_ & ~zona_cara(ua[:, 0], 1 - ua[:, 1], arr) & zona_cara(ua[:, 0], 1 - ua[:, 1], arr, -.06) & ~nucleo(Va) & (ua[:, 1] < .74))[0]; dd_, ii_ = cKDTree(Vn[iu]).query(Va[so_], k=5); wn_ = 1 / (dd_ + 1e-4) ** 2; wn_ /= wn_.sum(1, keepdims=True)
    ns_ = (nf_[iu][ii_] * wn_[..., None]).sum(1); ns_ /= np.maximum(np.linalg.norm(ns_, axis=1, keepdims=True), 1e-9); h_ = (((Va[so_][:, None] - Vn[iu][ii_]) * nf_[iu][ii_]).sum(2) * wn_).sum(1); ok_ = dd_[:, 0] < .016; dv_ = np.zeros_like(Va); dv_[so_[ok_]] = -(ns_ * (h_ + .0009)[:, None])[ok_]; Va = Va + dv_; e['form'] = {k: f + dv_ for k, f in e['form'].items()}; e['V0'] = e['V0'] + dv_; print('   orilla', int(ok_.sum()), 'sobresalia mm', (1000 * np.percentile(np.abs(h_[ok_]), [50, 90, 100])).round(2) if ok_.any() else '', flush=True)
    e.update(V=np.concatenate([Va, Vn]), form={k: np.concatenate([e['form'][k], fn[k]]) for k in ks}, F=np.concatenate([Fa[keep], F_]), UV=np.concatenate([Ua[keep], Ut]), M=np.concatenate([Ma[keep], np.full(len(F_), e['hd'])]), limpia=arr if g == 'f' else .224, V0=np.concatenate([e['V0'], Vn]), borde=(len(Va), wa))
YY, XX = np.mgrid[0:2048, 0:2048].astype('f') / 2048
def viste(a, c, n, sp, arr):
    """foto nueva: su cara y, alrededor, la piel de la plantilla llevada al tono de esta persona"""
    ct, nt, st, _ = tex(PLANTILLA[gen(a)]); m = zona_cara(XX, YY, arr, .008).astype('f'); hs = cv2.resize(mascara_pelo(c), (2048, 2048)); m *= 1 - np.clip(G((hs > .15).astype('f'), 6) * 3, 0, 1) * (YY < .30); m = np.clip((G(m, 14) - .5) * 2.0, 0, 1) if False else SS(.18, .82, G(m, 13)).astype('f')
    la, lt = LIN(c).astype('f') + .004, LIN(ct).astype('f') + .004; peq = lambda x: cv2.resize(x, (256, 256), interpolation=cv2.INTER_AREA); hp_ = cv2.resize(mascara_pelo(ct), (256, 256), interpolation=cv2.INTER_AREA)
    m2 = peq(zona_cara(XX, YY, arr, .02).astype('f')); yq, xq = np.mgrid[0:256, 0:256] / 256.; m2 = m2 * (1 - hp_) * (cv2.resize(hs, (256, 256)) < .1) * ~((np.abs(xq - .5) < .115) & (yq > .225) & (yq < .355)) * ~((np.abs(xq - .5) < .075) & (yq > .39) & (yq < .475)); Q_ = None
    for sg in (6, 14, 34, 80): w = G(m2.astype('f'), sg); x = np.dstack([G(np.log(peq(la)[..., i] / peq(lt)[..., i]) * m2.astype('f'), sg) for i in range(3)]) / (w[..., None] + 1e-5); Q_ = x if Q_ is None else Q_ * z[..., None] + x * (1 - z[..., None]); z = np.clip(w * 4, 0, 1)
    Q_ = np.exp(cv2.resize(G(Q_.astype('f'), 3), (2048, 2048), interpolation=cv2.INTER_CUBIC)); ln = np.clip(lt * Q_ - .004, 0, 1); cn = np.where(ln <= .0031308, ln * 12.92, 1.055 * np.maximum(ln, 1e-6) ** (1 / 2.4) - .055)
    M3 = m[..., None]; ht = mascara_pelo(ct); return (c * M3 + cn * (1 - M3)).astype('f'), n * M3 + nt * (1 - M3), sp * m + st * (1 - m), ht * (1 - cv2.resize(m, (512, 512), interpolation=cv2.INTER_AREA))
for a in LIMPIAR:
    if not SOLO or a in SOLO: limpia(a)
meta = {'huesos': HU, 'mallas': {}}
for a in LISTA:
    if SOLO and a not in SOLO: continue
    e = geo[a]; g = e['g']; b = B[g]; H = b['H']; r = e['r']; c, n, sp, o = tex(a); h = mascara_pelo(c); c, n, sp, h = viste(a, c, n, sp, e['limpia']) if 'limpia' in e else (c, n, sp, h); hb = cv2.resize(h, (2048, 2048), interpolation=cv2.INTER_LINEAR); lum = c @ np.array([.3, .59, .11], 'f')
    caja = lambda x0, y0, x1, y1: LIN(c[int(y0 * 2048):int(y1 * 2048):4, int(x0 * 2048):int(x1 * 2048):4].reshape(-1, 3)); piel = np.median(np.concatenate([caja(.40, .33, .46, .39), caja(.54, .33, .60, .39), caja(.45, .18, .55, .22)]), 0); cue = np.median(caja(.40, .55, .60, .60), 0); mh = hb[::4, ::4] > .8; pel = np.median(LIN(c[::4, ::4][mh & (yy < .5)]), 0) if (mh & (yy < .5)).sum() > 200 else piel * .2
    # ------- piel: quita parte de la sombra pintada, iguala cuello con cara, poros
    hp = (G(lum, .7) - G(lum, 3.2)) / (G(lum, 8) + .08); hp = np.clip(hp, -.25, .25); gx = cv2.Sobel(hp, cv2.CV_32F, 1, 0, ksize=3); gy = cv2.Sobel(hp, cv2.CV_32F, 0, 1, ksize=3); n2 = n.copy(); kn = (1 - hb * .6) * .26; n2[..., 0] = np.clip(n[..., 0] - gx * kn, 0, 1); n2[..., 1] = np.clip(n[..., 1] + gy * kn, 0, 1); c2 = np.clip(c + (c - G(c, 1.6)) * .5, 0, 1)
    P = a.lower(); Image.fromarray((c2 * 255).astype('u1')).save(f'{D}/rostros/tex/{P}_c.jpg', quality=93); Image.fromarray(cv2.resize((n2 * 255).astype('u1'), (1024, 1024), interpolation=cv2.INTER_AREA)).save(f'{D}/rostros/tex/{P}_n.png')
    Image.fromarray(cv2.resize((np.dstack([sp, hb, np.clip(.5 + hp * 2, 0, 1)]) * 255).astype('u1'), (1024, 1024), interpolation=cv2.INTER_AREA)).save(f'{D}/rostros/tex/{P}_s.png')
    if e['op'] and o is not None:
        oa = np.asarray(o).copy(); al = oa[..., 3]; m = (al > 40).astype('u1'); rgb = oa[..., :3].astype('f'); w = G(m.astype('f'), 12)[..., None]; fill = np.dstack([G(rgb[..., i] * m, 12) for i in range(3)]) / np.maximum(w, 1e-3); rgb = np.where(m[..., None] > 0, rgb, np.clip(fill, 0, 255)); Image.fromarray(np.dstack([rgb, al]).astype('u1')).resize((1024, 1024), Image.LANCZOS).save(f'{D}/rostros/tex/{P}_o.png')
        ps = LIN(rgb[m > 0][::50] / 255); pel_o = np.median(ps, 0) if len(ps) else pel
    else: pel_o = pel
    # ------- geometria: cuello pegado al cuerpo comun
    V = e['V'].copy(); F = e['F']; UV = e['UV']; M = e['M']; hv = np.zeros(len(V)); smp = lambda uv, im: im[np.clip(((1 - uv[..., 1]) * im.shape[0]).astype(int), 0, im.shape[0] - 1), np.clip((uv[..., 0] * im.shape[1]).astype(int), 0, im.shape[1] - 1)]
    ft = M == e['hd']; np.maximum.at(hv, F[ft].reshape(-1), smp(UV[ft].reshape(-1, 2), h)); esop = np.zeros(len(V), bool); esop[F[np.isin(M, e['op'])].reshape(-1)] = True; hv[esop] = 1; bo = np.zeros(len(V), bool); bo[F[M == e['bo']].reshape(-1)] = True
    zn = H['neck_01'][2]; zp = V[:, 2] - .42 * (V[:, 1] + .03); w = (1 - SS(zn + .010, zn + .062, zp)) * (hv < .5) * ~bo
    dd, ii = b['kd'].query(V, k=8); S = b['sel'][ii]; wi = 1 / (dd + 1e-4) ** 2; wi /= wi.sum(1, keepdims=True); nm = (b['n'][S] * wi[..., None]).sum(1); nm /= np.linalg.norm(nm, axis=1, keepdims=True); pt = (b['T'][S] * wi[..., None]).sum(1)
    # proyeccion al plano tangente del cuerpo, un poco por fuera
    Vp = V - nm * ((V - pt) * nm).sum(1, keepdims=True) + nm * .0016; Dv = (Vp - V) * w[:, None]
    # suaviza el desplazamiento para no arrugar
    E = np.unique(np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1), axis=0); gr = np.zeros(len(V)); np.add.at(gr, E[:, 0], 1); np.add.at(gr, E[:, 1], 1)
    for _ in range(12):
        Z = np.zeros_like(Dv); np.add.at(Z, E[:, 0], Dv[E[:, 1]]); np.add.at(Z, E[:, 1], Dv[E[:, 0]]); Dv = np.where((w > .98)[:, None], Dv, .5 * Dv + .5 * Z / np.maximum(gr, 1)[:, None]) * np.where(hv < .5, 1, .0 + 1.0)[:, None]
    V2 = V + Dv; form = {k: V2 + (f - V) for k, f in e['form'].items()}; corte = zn - .004; zp2 = V2[:, 2] - .42 * (V2[:, 1] + .03) + (.024 * SS(.022, .046, np.abs(V2[:, 0])) if g == 'f' else 0)   # a los lados el cuello de ellas baja mas: ahi el cuerpo empieza despues
    We = np.zeros((len(V), len(HU))); [np.add.at(We, np.arange(len(V)), b['W'][S[:, j]] * wi[:, j:j + 1]) for j in range(8)]; cab = np.zeros(len(HU)); cab[HU.index('head')] = 1; al = SS(zn + .035, zn + .085, zp2)[:, None]; al = np.maximum(al, (hv > .5)[:, None] * SS(zn - .10, zn + .03, V2[:, 2])[:, None]); We = We * (1 - al) + cab * al
    fade = 1 - SS(corte, corte + .040, zp2); escl = lambda uv: smp(uv, CARA)
    pone = e['pone']; sups = []; NG = normales(V2, F)
    def sup(mat, V, F, UV, W, formas, C, UV2, N=None): return dict(mat=mat, V=V, F=F, UV=UV, W=W, formas=formas, C=C, UV2=UV2, N=N)
    qp = ft & ~((zp2[F] < corte).all(1) & (hv[F] < .5).all(1)); luv = UV.copy(); boc_uv = np.array([.5, 1 - .415])
    if CALVA:
        # el casco de pelo se pega al craneo comun y su foto se vuelve piel abajo de la linea del pelo y raiz arriba
        Cb = pc.C[g]; Y = yup(V2); q_ = Y - Cb; r0 = np.linalg.norm(q_, axis=1); d_ = q_ / r0[:, None]; az_, el_ = pc.polar(d_); sr = pc.radio(g, d_); lim = (hv < .15) & (el_ > 6) & (el_ < 20) & (np.abs((az_ + 180) % 360 - 180) < 42); ka = float(np.clip(np.median(r0[lim] / sr[lim]), .92, 1.08)) if lim.sum() > 20 else 1.0
        az1 = np.abs((az_ + 180) % 360 - 180); sale = ((el_ > 3) & (r0 > sr * ka + .0045) & ~((np.abs(az1 - 88) < 20) & (el_ < 12))) | ((el_ > -34) & (el_ <= 3) & (az1 > 36) & (az1 < 70) & (r0 > sr * ka + .0075)); pega = ((hv > .12) | sale) & (r0 > sr * ka + .0002); vs_ = np.zeros(len(V)); vs_[sale] = 1; d2 = pc.dirs(az_, np.maximum(el_, -58)); V3 = V2.copy(); Yn = Cb + d2 * (pc.radio(g, d2) * ka + .0002)[:, None]; V3[pega] = np.stack([Yn[:, 0], -Yn[:, 2], Yn[:, 1]], 1)[pega]; E0 = np.unique(np.sort(np.concatenate([F[ft][:, [0, 1]], F[ft][:, [1, 2]], F[ft][:, [2, 0]]]), 1), axis=0); g0 = np.zeros(len(V3)); np.add.at(g0, E0[:, 0], 1); np.add.at(g0, E0[:, 1], 1); ori = np.zeros(len(V3)); np.maximum.at(ori, E0[:, 0], pega[E0[:, 1]].astype(float)); np.maximum.at(ori, E0[:, 1], pega[E0[:, 0]].astype(float)); zo = (ori > 0) & (el_ > 4)
        for _ in range(3): o2 = ori.copy(); np.maximum.at(o2, E0[:, 0], ori[E0[:, 1]] * .8); np.maximum.at(o2, E0[:, 1], ori[E0[:, 0]] * .8); ori = o2
        ori *= (el_ > 6) * (g0 > 0)
        for _ in range(10): Z0 = np.zeros_like(V3); np.add.at(Z0, E0[:, 0], V3[E0[:, 1]]); np.add.at(Z0, E0[:, 1], V3[E0[:, 0]]); V3 = V3 + (Z0 / np.maximum(g0, 1)[:, None] - V3) * (.5 * ori)[:, None]
        dV = V3 - V2; V2 = V3; form = {k: f + dV for k, f in form.items()}; NG = normales(V2, F)
        n_ = 1024; AE = np.zeros((n_, n_, 3), 'f'); pes = np.zeros((n_, n_), 'f'); ft_ = np.where(ft)[0]; Pw = Cb + (yup(V2) - Cb); rng_ = np.random.default_rng(0); ab_ = rng_.random((60, 2)); ab_ = np.where(ab_.sum(1, keepdims=True) > 1, 1 - ab_, ab_); wb = np.concatenate([1 - ab_.sum(1, keepdims=True), ab_], 1)
        puv = np.einsum('kj,fjd->fkd', wb, UV[ft_]).reshape(-1, 2); ppo = np.einsum('kj,fjd->fkd', wb, Pw[F[ft_]]).reshape(-1, 3); ii_ = (np.clip(((1 - puv[:, 1]) * n_).astype(int), 0, n_ - 1), np.clip((puv[:, 0] * n_).astype(int), 0, n_ - 1)); np.add.at(AE, ii_, ppo.astype('f')); np.add.at(pes, ii_, 1)
        SO = np.zeros((n_, n_), 'f'); np.maximum.at(SO, ii_, np.einsum('kj,fj->fk', wb, vs_[F[ft_]]).reshape(-1).astype('f')); SO = cv2.resize(G(cv2.dilate(SO, np.ones((5, 5), 'u1')), 2), (2048, 2048)); kf = G(pes, 1.2) + 1e-6; PT_ = np.dstack([G(AE[..., i], 1.2) / kf for i in range(3)]); hay = G((pes > 0).astype('f'), 2) > .05; dq = PT_ - Cb; rq = np.linalg.norm(dq, axis=2); azq, elq = pc.polar(dq / np.maximum(rq, 1e-6)[..., None]); sq = pc.radio(g, dq / np.maximum(rq, 1e-6)[..., None]) * ka
        rn = np.random.default_rng(5); tr = G(rn.random((n_, n_)).astype('f'), .8); tr = cv2.GaussianBlur(tr, (0, 0), sigmaX=.6, sigmaY=5); tr = (tr - tr.mean()) / tr.std(); fuera_o = (rq > sq + .0035) & (np.abs(np.abs((azq + 180) % 360 - 180) - 88) < 24) & (elq < 12) & (elq > -34)   # orejas
        hn = pc.pinta(g, azq, elq, tr) * (elq > -57) * ~fuera_o * hay; hn = G(hn.astype('f'), .7); hn2 = cv2.resize(hn, (2048, 2048)); viejo = np.maximum(np.clip(hb * 1.5, 0, 1), np.clip(SO * 1.6, 0, 1)); malo = np.clip(G((viejo > .06).astype('f'), 8) * 2.6, 0, 1) * (1 - hn2); ef = cv2.resize(((elq < 40) & hay).astype('f'), (2048, 2048))
        # frente con fleco pintado: se rehace completa
        e2, a2_ = cv2.resize(elq.astype('f'), (2048, 2048)), cv2.resize(np.abs((azq + 180) % 360 - 180).astype('f'), (2048, 2048)); fr_ = SS(1, 6, e2) * (1 - SS(48, 58, a2_)) * (1 - hn2); nf = float((viejo * (fr_ > .5)).sum() / max((fr_ > .5).sum(), 1))
        if nf > .035: malo = np.maximum(malo, fr_ * .97)
        if g == 'm': malo = malo * (1 - (1 - SS(-14, -7, e2)) * (1 - SS(56, 66, a2_)))   # la barba y el bigote no se tocan
        # piel de relleno: lo que hay cerca sin pelo, con el poro de la mejilla
        bien = ((viejo < .05) & (hn2 < .05) & (malo < .5)).astype('f'); print('fleco', a, round(nf, 3), flush=True); por = c2 - G(c2, 5); parche = por[int(.50 * 2048):int(.56 * 2048), int(.30 * 2048):int(.36 * 2048)]; por = np.tile(np.concatenate([np.concatenate([parche, parche[:, ::-1]], 1), np.concatenate([parche[::-1], parche[::-1, ::-1]], 1)], 0), (9, 9, 1))[:2048, :2048]; rel_ = None
        c5 = cv2.resize(c2 * bien[..., None], (512, 512), interpolation=cv2.INTER_AREA); b5 = cv2.resize(bien, (512, 512), interpolation=cv2.INTER_AREA)
        for sg in (4.5, 9, 18, 40): w_ = G(b5, sg); x_ = np.dstack([G(c5[..., i], sg) for i in range(3)]) / (w_[..., None] + 1e-4); z_ = None if rel_ is None else SS(.04, .45, wp_)[..., None]; rel_ = x_ if rel_ is None else rel_ * z_ + x_ * (1 - z_); wp_ = w_
        z_ = SS(.01, .10, wp_)[..., None]; rel_ = G((rel_ * z_ + np.median(c2[int(.33 * 2048):int(.40 * 2048), int(.40 * 2048):int(.46 * 2048)].reshape(-1, 3), 0) * .94 * (1 - z_)).astype('f'), 3.5); rel_ = cv2.resize(rel_, (2048, 2048), interpolation=cv2.INTER_CUBIC);         tono = np.median(c2[:553:3, 819:1229:3][((hn2 < .05) & (viejo < .05))[:553:3, 819:1229:3]].reshape(-1, 3), 0); rel_ = rel_ * .45 + tono * (rel_.mean(2, keepdims=True) / max(tono.mean(), .01)) ** .5 * .55; c2 = np.clip(c2 * (1 - malo[..., None]) + (rel_ + por * .9) * malo[..., None], 0, 1); gris = np.clip(.34 + .075 * cv2.resize(tr, (2048, 2048)), .12, .6)[..., None] * np.ones(3, 'f'); c2 = c2 * (1 - hn2[..., None]) + gris * hn2[..., None]; pel = np.full(3, float(LIN(np.array(.34)))); mm_ = np.maximum(malo, hn2)[..., None]; n2 = n2 * (1 - mm_) + np.array([.5, .5, 1.], 'f') * mm_
        Image.fromarray((c2 * 255).astype('u1')).save(f'{D}/rostros/tex/{P}_c.jpg', quality=93); Image.fromarray(cv2.resize((n2 * 255).astype('u1'), (1024, 1024), interpolation=cv2.INTER_AREA)).save(f'{D}/rostros/tex/{P}_n.png'); sp = sp * (1 - mm_[..., 0]) + .2 * mm_[..., 0]
        Image.fromarray(cv2.resize((np.dstack([sp, hn2, np.clip(.5 + hp * 2 * (1 - mm_[..., 0]), 0, 1)]) * 255).astype('u1'), (1024, 1024), interpolation=cv2.INTER_AREA)).save(f'{D}/rostros/tex/{P}_s.png'); h = cv2.resize(hn, (512, 512), interpolation=cv2.INTER_AREA); hv = np.zeros(len(V)); np.maximum.at(hv, F[ft].reshape(-1), smp(UV[ft].reshape(-1, 2), h)); KA[a.lower()] = round(ka, 4)
    if 'borde' in e:   # en la orilla de su cara las normales se igualan con las de la plantilla: sin costura
        nA, wa = e['borde']; fr = F[ft]; ut = np.unique(fr[fr >= nA]); k_ = cKDTree(V2[ut]); so = np.where((wa > 0) & np.isin(np.arange(nA), fr))[0]; dn, i_n = k_.query(V2[so], k=4); wn = 1 / (dn + 2e-4); nn = (NG[ut][i_n] * wn[..., None]).sum(1); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        NG = NG / np.maximum(np.linalg.norm(NG, axis=1, keepdims=True), 1e-9); w_ = (wa[so] * (dn[:, 0] < .005))[:, None]; NG[so] = NG[so] * (1 - w_) + nn * w_
    cf = np.stack([escl(UV) * (1 - np.clip(smp(UV, h) * 1.6, 0, 1)), fade[F], hv[F], np.ones(F.shape)], -1)
    ovcol = lambda q: cf[q]
    sups.append(sup('rostro', V2, F[qp], UV[qp], We, form, cf[qp], UV[qp], NG))
    qb = M == e['bo']; cb = np.zeros((qb.sum(), 3, 4)); cb[..., 0] = 1; cb[..., 3] = 1; sups.append(sup('boca', V2, F[qb], UV[qb], We, form, cb, np.broadcast_to(boc_uv, UV[qb].shape), NG))
    qo = np.isin(M, e['op'])
    if qo.any():   # collares: islas sueltas por debajo del cuello
        par = np.arange(len(V2))
        def raiz_(i):
            while par[i] != i: par[i] = par[par[i]]; i = par[i]
            return i
        for t_ in F[qo]: a_, b_, c_ = raiz_(t_[0]), raiz_(t_[1]), raiz_(t_[2]); par[b_] = a_; par[raiz_(t_[2])] = a_
        rz = np.array([raiz_(t_[0]) for t_ in F[qo]]); ztop = {k_: V2[F[qo][rz == k_]].reshape(-1, 3)[:, 2].max() for k_ in np.unique(rz)}; fuera_ = np.array([ztop[k_] < zn + .045 for k_ in rz]); qi = np.where(qo)[0][fuera_]; qo[qi] = False
    if qo.any():
        co = np.zeros((qo.sum(), 3, 4)); co[..., 3] = 1; cen = np.array([0, b['ojo'][1] + .09, b['ojo'][2] + .02]); nr = V2 - cen; nr /= np.linalg.norm(nr, axis=1, keepdims=True); sups.append(sup('mechon', V2, F[qo], UV[qo], We, form, co, UV[qo], nr * .6 + NG * .4))
    if CALVA: sups = [x_ for x_ in sups if x_['mat'] != 'mechon']; qo[:] = False
    # ------- pestanas y ojos
    PV = pone(r['p_Basis'].astype(float)); PF = r['PF']; ra = r['raiz']; pf = {k: pone(r['p_' + k].astype(float)) for k in r['formas']}; ab = .12 if g == 'm' else .10; PV0 = PV; PV = PV + (pf['parpadeo'] - PV) * ab; pf = {k: (PV + (f - PV0) if k != 'parpadeo' else f) for k, f in pf.items()}
    uvr = np.zeros((len(e['V']), 2)); uvr[F[ft].reshape(-1)] = UV[ft].reshape(-1, 2); PT = np.concatenate([PF[:, [0, 1, 2]], PF[:, [0, 2, 3]]]); WP = np.tile(cab, (len(PV), 1)); cp = np.zeros((len(PT), 3, 4)); cp[..., 0] = 1; cp[..., 3] = 1; sups.append(sup('pestana', PV, PT, np.zeros((len(PT), 3, 2)), WP, pf, cp, uvr[ra][PT]))
    ojos = []; Lj = []
    for i, (oc, rr) in enumerate(zip(r['ojos'], r['radio'])):
        cc = pone(oc.astype(float)); rr = float(rr) * esc[g]; ojos.append([yup(cc).tolist(), rr]); x0 = sorted(set(ra[(e['V0'][ra][:, 0] > 0) == (cc[0] > 0)].tolist())); Lj.append(uvr[x0].tolist()[::max(1, len(x0) // 12)])
    for nom, cor in (('globo', 0), ('cornea', 1)):
        Vs, Us, Fs, k0 = [], [], [], 0; n1, n2_ = (18, 36); iris = .46
        for oc, rr in ojos:
            oc = np.array([oc[0], -oc[2], oc[1]])
            for i in range(n1 + 1):
                th = (i / n1) ** 1.25 * np.pi * (.62 if not cor else .24)
                for j in range(n2_):
                    ph = 2 * np.pi * j / n2_; s_ = np.sin(th); y = -np.cos(th); bulto = (.085 * max(0, 1 - (s_ / .56) ** 2) + .004) if cor else (-.055 * (1 - (s_ / iris) ** 6) if s_ < iris and th < 1.5 else 0)
                    Vs.append(oc + rr * .985 * np.array([s_ * np.cos(ph), y, s_ * np.sin(ph)]) + rr * .985 * bulto * np.array([0, -1, 0])); Us.append((.5 + .5 * s_ * np.cos(ph), .5 + .5 * s_ * np.sin(ph)) if th < np.pi / 2 else (.5 + .5 * np.cos(ph), .5 + .5 * np.sin(ph)))
            for i in range(n1):
                for j in range(n2_): p, q_, x, y_ = k0 + i * n2_ + j, k0 + i * n2_ + (j + 1) % n2_, k0 + (i + 1) * n2_ + (j + 1) % n2_, k0 + (i + 1) * n2_ + j; Fs += [(p, q_, x), (p, x, y_)]
            k0 = len(Vs)
        Vs = np.array(Vs); Fs = np.array(Fs); Us = np.array(Us); Nn = normales(Vs, Fs); vista = np.array([0, -1, 0]); 
        if (Nn[:n2_ * 3] @ vista).mean() < 0: Fs = Fs[:, ::-1]
        cp = np.zeros((len(Fs), 3, 4)); cp[..., 3] = 1; sups.append(sup(nom, Vs, Fs, Us[Fs], np.tile(cab, (len(Vs), 1)), {}, cp, Us[Fs]))
    # ------- escribe
    f = open(f'{TMP}/rostro_{P}.bin', 'wb'); hh = []; FO = ['parpadeo', 'boca', 'sonrisa', 'triste', 'duda', 'sorpresa', 'e', 'u', 'mbp', 'cejas']
    def pon(x, t): x = np.ascontiguousarray(x, t); o_ = f.tell(); f.write(x.tobytes()); return [o_, x.size]
    for s in sups:
        if not len(s['F']): continue
        Fa = s['F']; k = np.concatenate([Fa.reshape(-1, 1), np.round(s['UV'].reshape(-1, 2) * 8192)], 1).astype(np.int64); u, i0, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); vi = Fa.reshape(-1)[i0]; uv = s['UV'].reshape(-1, 2)[i0]; uv2 = np.asarray(s['UV2']).reshape(-1, 2)[i0]; C = s['C'].reshape(-1, 4)[i0]; fi = inv.reshape(-1, 3)
        N = s['N'] if s['N'] is not None else normales(s['V'], Fa); N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); Pq = yup(s['V'][vi]); Nq = yup(N[vi]); uv = np.stack([uv[:, 0], 1 - uv[:, 1]], 1); uv2 = np.stack([uv2[:, 0], 1 - uv2[:, 1]], 1); T = tangentes(Pq, Nq, uv, fi)
        W = s['W'][vi]; j = np.argsort(-W, 1)[:, :4]; ww = np.take_along_axis(W, j, 1); ww /= np.maximum(ww.sum(1, keepdims=True), 1e-9)
        x = dict(mat=s['mat'], v=pon(Pq, 'f'), n=pon(Nq, 'f'), t=pon(T, 'f'), uv=pon(uv, 'f'), uv2=pon(uv2, 'f'), c=pon(C, 'f'), i=pon(fi[:, ::-1], 'i4'), b=pon(j, 'i4'), w=pon(ww, 'f'), formas=[]); N0 = normales(s['V'], Fa)
        for q_ in FO: Vf = s['formas'].get(q_, s['V']); Nf = N + normales(Vf, Fa) - N0; x['formas'].append([pon(yup(Vf[vi]), 'f'), pon(yup(Nf[vi]), 'f')])
        hh.append(x)
    f.close(); meta['mallas']['rostro_' + P] = dict(sups=hh, formas=FO, nota={})
    # campo de rasgos: delta contra el promedio de su genero, alfa = piel visible
    dl = yup(campos[a] - media[g]); av = 1 - np.clip(cv2.resize(h, (256, 256), interpolation=cv2.INTER_AREA) * 1.6, 0, 1); dl = np.dstack([G(dl.astype('f'), 1.0), av]).astype('<f2'); open(f'{D}/rostros/{P}.campo', 'wb').write(dl.tobytes())
    info[a.lower()] = dict(g=g, piel=piel.round(4).tolist(), cuello=cue.round(4).tolist(), pelo=pel.round(4).tolist(), pelo_o=pel_o.round(4).tolist(), ojos=ojos, parpados=Lj, barba=a in RP['barbas'], mechon=bool(qo.any()), **({'calva': 1, 'talla': KA[a.lower()]} if CALVA else {})); print(a, 'piel', piel.round(3), 'pelo', pel.round(3), len(V), 'cuello z', zn.round(3), flush=True)
old = json.load(open(D + '/rostros/rostros.json')) if SOLO and os.path.exists(D + '/rostros/rostros.json') else {'avatares': {}}; old['avatares'].update(info); old['gente'] = {k: [v[0].lower()] + v[1:] for k, v in RP['gente'].items()}; old['peinados'] = {g: {k: [v[0].lower(), v[1]] for k, v in p.items()} for g, p in RP['peinados'].items()}; json.dump(old, open(D + '/rostros/rostros.json', 'w'), ensure_ascii=False)
json.dump(meta, open(TMP + '/meta_caras.json', 'w'))
