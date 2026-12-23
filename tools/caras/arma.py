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
meta = {'huesos': HU, 'mallas': {}}
for a in LISTA:
    if SOLO and a not in SOLO: continue
    e = geo[a]; g = e['g']; b = B[g]; H = b['H']; r = e['r']; c, n, sp, o = tex(a); h = mascara_pelo(c); hb = cv2.resize(h, (2048, 2048), interpolation=cv2.INTER_LINEAR); lum = c @ np.array([.3, .59, .11], 'f')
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
    V2 = V + Dv; form = {k: V2 + (f - V) for k, f in e['form'].items()}; corte = zn - .004; zp2 = V2[:, 2] - .42 * (V2[:, 1] + .03)
    We = np.zeros((len(V), len(HU))); [np.add.at(We, np.arange(len(V)), b['W'][S[:, j]] * wi[:, j:j + 1]) for j in range(8)]; cab = np.zeros(len(HU)); cab[HU.index('head')] = 1; al = SS(zn + .035, zn + .085, zp2)[:, None]; al = np.maximum(al, (hv > .5)[:, None] * SS(zn - .10, zn + .03, V2[:, 2])[:, None]); We = We * (1 - al) + cab * al
    fade = 1 - SS(corte, corte + .040, zp2); escl = lambda uv: smp(uv, CARA)
    pone = e['pone']; sups = []; NG = normales(V2, F)
    def sup(mat, V, F, UV, W, formas, C, UV2, N=None): return dict(mat=mat, V=V, F=F, UV=UV, W=W, formas=formas, C=C, UV2=UV2, N=N)
    qp = ft & ~((zp2[F] < corte).all(1) & (hv[F] < .5).all(1)); luv = UV.copy(); boc_uv = np.array([.5, 1 - .415])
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
    info[a.lower()] = dict(g=g, piel=piel.round(4).tolist(), cuello=cue.round(4).tolist(), pelo=pel.round(4).tolist(), pelo_o=pel_o.round(4).tolist(), ojos=ojos, parpados=Lj, barba=a in RP['barbas'], mechon=bool(qo.any())); print(a, 'piel', piel.round(3), 'pelo', pel.round(3), len(V), 'cuello z', zn.round(3), flush=True)
old = json.load(open(D + '/rostros/rostros.json')) if SOLO and os.path.exists(D + '/rostros/rostros.json') else {'avatares': {}}; old['avatares'].update(info); old['gente'] = {k: [v[0].lower()] + v[1:] for k, v in RP['gente'].items()}; old['peinados'] = {g: {k: [v[0].lower(), v[1]] for k, v in p.items()} for g, p in RP['peinados'].items()}; json.dump(old, open(D + '/rostros/rostros.json', 'w'), ensure_ascii=False)
json.dump(meta, open(TMP + '/meta_caras.json', 'w'))
