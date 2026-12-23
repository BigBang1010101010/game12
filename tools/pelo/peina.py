"""Peinados de cartas: cada mechon nace en el cuero cabelludo, sigue una direccion, cae con su peso y no atraviesa craneo, cuello ni hombros.
Un peinado sirve para todas las cabezas de su genero (el craneo es comun). uso: python tools/pelo/peina.py [peinado...]"""
import json, sys, numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates, maximum_filter, distance_transform_edt
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from craneo import C, NA, NE
from estilos import ESTILOS
RAD = np.load('/tmp/radial.npy', allow_pickle=True).item(); TMP = '/tmp/gente_bin'
SS = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def llena(M):
    M = M.copy()
    for _ in range(40):
        n = np.isnan(M)
        if not n.any(): break
        P = np.pad(M, ((1, 1), (0, 0)), 'edge'); P = np.concatenate([P[:, -1:], P, P[:, :1]], 1); V = np.stack([P[1:-1, :-2], P[1:-1, 2:], P[:-2, 1:-1], P[2:, 1:-1]]); with_ = np.where(np.isnan(V), 0, V).sum(0) / np.maximum((~np.isnan(V)).sum(0), 1)
        M = np.where(n & ((~np.isnan(V)).sum(0) > 0), with_, M)
    return M
def suave(M, s):
    P = np.concatenate([M, M, M], 1); return gaussian_filter(P, (s, s), mode=('nearest', 'wrap'))[:, NA:2 * NA]
CR = {}
def craneo():
    ml = [a for a in RAD if RAD[a][0] == 'm' and not RAD[a][1] and a not in ('construction_m_08', 'medical_m_03')]; fl = [a for a in RAD if RAD[a][0] == 'f']
    m = llena(np.nanpercentile(np.stack([RAD[a][2] for a in ml]), 30, 0)); hf = llena(np.nanmedian(np.stack([RAD[a][3] for a in fl]), 0)); f = llena(np.nanmedian(np.stack([np.where(RAD[a][3] < .3, RAD[a][2], np.nan) for a in fl]), 0))
    m = (m + m[:, (-np.arange(NA) - 1) % NA]) / 2; f = (f + f[:, (-np.arange(NA) - 1) % NA]) / 2
    el = (np.arange(NE) + .5) / NE * 180 - 90; arriba = SS(-32, -12, el)[:, None]; piel = 1 - SS(.15, .5, suave(hf, 1.0)); CR['m'] = suave(m, 1.1); CR['f'] = suave(np.where(np.isnan(f), m * .945, f * piel + m * .945 * (1 - piel)), 1.1)
craneo()
def dirs(az, el): a, e = np.radians(az), np.radians(el); return np.stack([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)], -1)
def polar(d): d = d / np.maximum(np.linalg.norm(d, axis=-1, keepdims=True), 1e-9); return np.degrees(np.arctan2(d[..., 0], d[..., 2])) % 360, np.degrees(np.arcsin(np.clip(d[..., 1], -1, 1)))
def radio(g, d):
    az, el = polar(d); P = np.concatenate([CR[g][:, -3:], CR[g], CR[g][:, :3]], 1); return map_coordinates(P, [((el + 90) / 180 * NE - .5).ravel(), (az / 360 * NA - .5 + 3).ravel()], order=1, mode='nearest').reshape(az.shape)
def normal(g, d):
    az, el = polar(d); e = 3.0; f = lambda a, b: dirs(a, np.clip(b, -89, 89)) * radio(g, dirs(a, np.clip(b, -89, 89)))[..., None]
    n = np.cross(f(az, el + e) - f(az, el - e), f(az + e, el) - f(az - e, el)); n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12); n *= np.sign((n * d).sum(-1, keepdims=True)); w = SS(70, 86, np.abs(el))[..., None]; n = n * (1 - w) + d * w; return n / np.linalg.norm(n, axis=-1, keepdims=True)
# linea del pelo por acimut (0 = frente). La oreja del hombre va de 67 a 90 grados con la punta en -14; la de la mujer, de 73 a 93:
# el pelo baja en patilla por delante, pasa pegado arriba de la oreja y por atras cae derecho hasta la nuca
LX = [0, 15, 30, 38, 44, 49, 54, 59, 64, 68, 73, 82, 88, 92, 95, 99, 105, 113, 125, 140, 160, 180]
LY = {'m': [25, 24.5, 23.5, 20, 13, 4, -12, -25, -25, -15, -11.5, -11, -12.5, -19, -28, -37, -43, -46.5, -49.5, -52.5, -55, -55], 'f': [26, 25.5, 24, 20, 14, 9, 4, -2, -7, -12, -12.5, -10.5, -11.5, -15, -22, -31, -38, -42.5, -46.5, -49.5, -52, -53]}
def linea(g, az): a = np.abs((np.asarray(az) + 180) % 360 - 180); return np.interp(a, LX, LY[g])
def pinta(g, az, el, ru=0.0):
    """cuanto pelo pintado hay en el cuero cabelludo: al frente empieza de golpe; a los lados y en la nuca se desvanece como un corte de verdad"""
    a = np.abs((np.asarray(az) + 180) % 360 - 180); s = SS(47, 60, a); return SS(1.2 * (1 - s) - .5 * s, 5.0 * (1 - s) + (12.5 if g == 'm' else 6.5) * s, el - linea(g, az) + ru * (1 + .5 * s))
HOM = {'m': (1.468, -.030, .083), 'f': (1.292, -.028, .076)}   # altura, fondo y radio del rollo de los hombros
CUE = {'m': (.066, 1.60, .000, 1.47, -.030), 'f': (.054, 1.41, -.006, 1.30, -.028)}
CARA_X = ([-60, -42, -30, -15, 0, 12, 20, 25], [70, 66, 60, 57, 53, 47, 38, 24])   # hasta donde se abre el pelo para dejar ver la cara
def descubre(g, p):
    """nada de pelo encima de la cara: lo que cae al frente se recorre hacia los lados"""
    q = p - C[g]; r = np.linalg.norm(q, axis=-1); az, el = polar(q / np.maximum(r, 1e-6)[..., None]); a = (az + 180) % 360 - 180; lim = np.interp(el, *CARA_X); m = (np.abs(a) < lim) & (el < linea(g, az) - 1.5) & (el > -62); s = np.where(a >= 0, 1.0, -1.0); a2 = s * (lim + (np.abs(a) - lim) * .12); return np.where(m[..., None], C[g] + dirs(a2, el) * r[..., None], p)
def empuja(g, p, off, solo=False):
    """saca los puntos del craneo, del cuello y de los hombros"""
    c = C[g]; q = p - c; r = np.linalg.norm(q, axis=-1); d = q / np.maximum(r, 1e-6)[..., None]; el = polar(d)[1]; s = radio(g, d) + off; dentro = (r < s) & (el > -58); p = np.where(dentro[..., None], c + d * s[..., None], p)
    if solo: return p
    rc, y1, z1, y0, z0 = CUE[g]; t = np.clip((p[..., 1] - y0) / (y1 - y0), 0, 1); ej = np.stack([np.zeros_like(t), p[..., 1], z0 + (z1 - z0) * t], -1); q = p - ej; q[..., 1] = 0; r = np.linalg.norm(q, axis=-1); rr = rc * (1.25 - .25 * t) + off; m = (r < rr) & (p[..., 1] < y1) & (p[..., 1] > y0 - .03); p = np.where(m[..., None], ej + q / np.maximum(r, 1e-6)[..., None] * rr[..., None], p)
    # la ropa: un volumen medido en las prendas; el pelo descansa por fuera
    f, gx, gy, gz, o = ROPA[g]; k = [((p[..., i] - o[i]) / PA).ravel() for i in range(3)]; ev = lambda m: map_coordinates(m, k, order=1, mode='nearest').reshape(p.shape[:-1])
    d = ev(f); m = (d < off + .003) & (p[..., 1] < HOM[g][0] + .10); n = np.stack([ev(gx), ev(gy), ev(gz)], -1); n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6); return np.where(m[..., None], p + n * (off + .003 - d)[..., None], p)
PA = .005; ROPA = {}
def ropa(g):
    v = np.fromfile(f'/tmp/ropa_{g}.bin', 'f4').reshape(-1, 3); o = np.array([-.26, HOM[g][0] - .34, -.20]); n = (105, 90, 90); v = v[(np.abs(v[:, 0]) < .255) & (v[:, 1] > o[1]) & (v[:, 1] < HOM[g][0] + .085)]; q = ((v - o) / PA).astype(int); q = q[((q >= 0) & (q < np.array(n))).all(1)]; hi = np.full(n[:2], -9); lo = np.full(n[:2], 999); np.maximum.at(hi, (q[:, 0], q[:, 1]), q[:, 2]); np.minimum.at(lo, (q[:, 0], q[:, 1]), q[:, 2]); hi = maximum_filter(hi, 5); lo = -maximum_filter(-lo, 5)
    # la capucha no cuenta: atras del cuello se recorta
    z = np.arange(n[2])[None, None]; V = (z >= lo[..., None]) & (z <= hi[..., None]); s_ = (distance_transform_edt(~V) - distance_transform_edt(V)) * PA; s_ = gaussian_filter(s_, 1.2).astype('f4'); G_ = np.gradient(s_); ROPA[g] = (s_, *G_, o)
for g_ in 'mf': ropa(g_)
def ruido(rng, az, el, k=3, esc=1.0):
    """ondulacion pareja entre vecinos: suma de senos sobre la cabeza"""
    s = np.zeros(len(az)); 
    for _ in range(5): s += np.sin(np.radians(az) * rng.integers(1, k + 1) + np.radians(el) * rng.uniform(1, 4) * esc + rng.uniform(0, 6.28))
    return s / 2.2
def raices(rng, g, n, cond, jitter=1.0):
    N = 9000 if n < 1000 else 30000; i = np.arange(N) + .5; el = np.degrees(np.arcsin(1 - 2 * i / N)); az = (i * 137.50776) % 360; t = (el - linea(g, az)) / (90 - linea(g, az)); m = (t >= -.001) & cond(az, el, t); k = np.where(m)[0]
    if len(k) > n: k = k[np.linspace(0, len(k) - 1, n).astype(int)]
    az = az[k] + rng.normal(0, 1.2 * jitter, len(k)); el = np.maximum(el[k] + rng.normal(0, 1.0 * jitter, len(k)), linea(g, az)); return az % 360, el
def capa(g, rng, c):
    # linea del pelo: al frente solo nacen mechones finos y sueltos; los tupidos empiezan medio centimetro atras
    donde = c.get('donde', lambda a, e, t: t > -1)
    if c.get('raiz', 0) >= 1: c = dict(c, n=int(c['n'] * 1.8)); fino = .70
    else:
        fino = 1.0
        if 'nace' not in c and c.get('cara', True): d_0 = donde; o_ = c.get('orilla', (.040, .045)); donde = lambda a, e, t: d_0(a, e, t) & (t > o_[0] + (o_[1] if g == 'm' else -.022) * SS(52, 74, np.abs((a + 180) % 360 - 180)))
    az, el = raices(rng, g, c['n'], donde, c.get('jitter', 1.0)); N = len(az); t = (el - linea(g, az)) / (90 - linea(g, az)); d0 = dirs(az, el); n0 = normal(g, d0); ctx = dict(az=az, el=el, t=t, a=np.abs((az + 180) % 360 - 180), lado=np.sign(d0[:, 0]), rng=rng, g=g, N=N, x=d0[:, 0], ru=ruido(rng, az, el), ru2=ruido(rng, az, el, 6, 2.0), z=rng.random(N), z2=rng.random(N))
    val = lambda k, de: (lambda v: np.broadcast_to(np.asarray(v(ctx) if callable(v) else v, float), (N,)).copy())(c.get(k, de))
    L = val('largo', .2) * (1 + c.get('disparejo', .12) * rng.normal(0, 1, N)); off = val('capa', .003); levanta = np.radians(val('levanta', 12)); L = L * np.where((g == 'm') & (L < .07) & (ctx['a'] > 56), .45 + .55 * SS(.07, .26, t), 1.0); ctx['L'] = L; seg = c.get('seg', 12); gr = val('peso', .5); sigue = val('sigue', .5); W = val('ancho', .016) * rng.uniform(.8, 1.2, N) * fino
    amp = val('onda', 0); lam = c.get('paso', .08); vol = val('vol', 0.0); fl = c['flujo']; p = C[g] + d0 * (radio(g, d0) + .0005)[:, None]; p, n0 = c['nace'](ctx) if 'nace' in c else (p, n0); F = lambda q: (lambda f: f / np.maximum(np.linalg.norm(f, axis=-1, keepdims=True), 1e-9))(np.broadcast_to(fl(q, ctx), q.shape).astype(float))
    f = F(p); tg = f - n0 * (f * n0).sum(1, keepdims=True); tg /= np.maximum(np.linalg.norm(tg, axis=1, keepdims=True), 1e-9); ru_d = np.cross(n0, tg); gi = np.radians(val('desorden', 6)) * rng.normal(0, 1, N); tg = tg * np.cos(gi)[:, None] + ru_d * np.sin(gi)[:, None]; d = tg * np.cos(levanta)[:, None] + n0 * np.sin(levanta)[:, None]; P = [p]; ab = np.array([0, -1.0, 0]); fas = ctx['ru'] * 2.2 + rng.normal(0, c.get('fase', .5), N); meta = c.get('meta')
    for i in range(seg):
        v = (i + 1) / seg; ds = L / seg; q = P[-1]; df = F(q); no = q - C[g]; no /= np.linalg.norm(no, axis=1, keepdims=True); pega = (1 - SS(-.10, .02, C[g][1] - .10 - q[:, 1]))[:, None]; tgt = df - no * (df * no).sum(1, keepdims=True) * pega; k = (sigue * (1 - v * .3))[:, None]; d = d * (1 - k) + tgt * k + ab * (gr * (.25 + .75 * v))[:, None]; d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
        q2 = q + d * ds[:, None]; o = off + vol * np.sin(np.pi * min(1, v * c.get('vol_en', 1.4)) ** .8) if c.get('vol_en') else off + vol * SS(0, .35, np.full(N, v)); q2 = empuja(g, q2, o, c.get('corto', False))
        if c.get('cara', True) and not c.get('corto', False): q2 = empuja(g, descubre(g, q2), o)
        # al llegar a los hombros el pelo pasa hacia el pecho o hacia la espalda, no se abre hacia los lados
        yS = HOM[g][0]; w = 1 - SS(yS + .02, yS + .115, q2[:, 1]); fr = np.where(ctx['a'] < 62, 1.0, -1.0); q2 = q2.copy(); xm = np.where(fr > 0, .082 + .018 * ctx['z'], .070 + .030 * ctx['z']); q2[:, 0] -= np.sign(q2[:, 0]) * np.maximum(np.abs(q2[:, 0]) - xm, 0) * w * .55; q2[:, 2] += fr * w * ds * .55; q2 = empuja(g, q2, o, c.get('corto', False))
        if meta is not None: w = SS(.55, 1, np.full(N, v))[:, None] * .85; q2 = q2 * (1 - w) + np.asarray(meta(ctx)) * w
        d = q2 - q; d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); P.append(q2)
    P = np.stack(P, 1); P = c['camino'](ctx, seg) if 'camino' in c else P; L = np.linalg.norm(np.diff(P, axis=1), axis=2).sum(1) if 'camino' in c else L; s = np.linspace(0, 1, seg + 1)[None, :, None] * L[:, None, None]; T = np.gradient(P, axis=1); T /= np.maximum(np.linalg.norm(T, axis=2, keepdims=True), 1e-9)
    # hacia afuera: del centro del craneo arriba, del eje del cuello abajo
    e1 = P - C[g]; ej = np.zeros_like(P); ej[..., 1] = P[..., 1]; ej[..., 2] = CUE[g][4] + .01; e2 = P - ej; w = SS(-.03, .07, C[g][1] - .05 - P[..., 1])[..., None]; n = e1 / np.linalg.norm(e1, axis=2, keepdims=True) * (1 - w) + e2 / np.maximum(np.linalg.norm(e2, axis=2, keepdims=True), 1e-6) * w; n = P - np.asarray(c['centro'](g)) if 'centro' in c else n; fuera = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6); n = fuera - T * (fuera * T).sum(2, keepdims=True); n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6); B = np.cross(T, n)
    if amp.any(): en = SS(.05, .4, np.linspace(0, 1, seg + 1))[None, :, None]; an = 2 * np.pi * s / lam + fas[:, None, None]; P = P + (B * np.sin(an) + n * np.cos(an) * .55) * amp[:, None, None] * en; P = empuja(g, descubre(g, P.reshape(-1, 3)) if c.get('cara', True) and not c.get('corto', False) else P.reshape(-1, 3), np.repeat(off * .6, seg + 1), c.get('corto', False)).reshape(P.shape); T = np.gradient(P, axis=1); T /= np.maximum(np.linalg.norm(T, axis=2, keepdims=True), 1e-9); n = fuera - T * (fuera * T).sum(2, keepdims=True); n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6); B = np.cross(T, n)
    ro = np.radians(c.get('giro', 10)) * rng.normal(0, 1, N); B2 = B * np.cos(ro)[:, None, None] + n * np.sin(ro)[:, None, None]; n2 = np.cross(B2, T); v = np.linspace(0, 1, seg + 1); per = c.get('perfil', (.75, 1.0, .75)); an = np.interp(v, [0, .4, 1], per)[None, :, None] * W[:, None, None] * .5
    X = np.stack([P - B2 * an, P + n2 * an * .32, P + B2 * an], 2); NN = np.stack([fuera * .75 + n2 * .35 - B2 * .35, fuera * .75 + n2 * .4, fuera * .75 + n2 * .35 + B2 * .35], 2); NN /= np.linalg.norm(NN, axis=3, keepdims=True); TT = np.repeat(T[:, :, None], 3, 2)
    col = rng.choice(c.get('cartas', [0, 1, 2, 3]), N); u0 = (col % 8) / 8; fila = col // 8; inv = rng.random(N) < .5; us = np.array([0.004, .0625, .121]); U = np.where(inv[:, None], us[None, ::-1], us[None]) + u0[:, None]; vv = c.get('v0', 0.0) + v * (1 - c.get('v0', 0.0)); UV = np.stack([np.repeat(U[:, None], seg + 1, 1), np.repeat((fila[:, None] * .5 + np.clip(vv, .002, .998)[None] * .5)[:, :, None], 3, 2)], -1)
    som = val('sombra', 1.0); cc = np.zeros((N, seg + 1, 3, 4)); cc[..., 0] = rng.random(N)[:, None, None]; cc[..., 1] = som[:, None, None]; cc[..., 2] = v[None, :, None]; cc[..., 3] = np.maximum(c.get('raiz', 0.0), (1 - SS(.10, .22, t)) * c.get('nace_suave', .0))[:, None, None]   # a: 1 = nace desvanecido (linea del pelo)
    b = (np.arange(N * (seg + 1) * 3).reshape(N, seg + 1, 3)); q = []
    for j in range(2): a_, b_, c_, d_ = b[:, :-1, j], b[:, :-1, j + 1], b[:, 1:, j + 1], b[:, 1:, j]; q += [np.stack([a_, b_, c_], -1).reshape(-1, 3), np.stack([a_, c_, d_], -1).reshape(-1, 3)]
    return X.reshape(-1, 3), NN.reshape(-1, 3), TT.reshape(-1, 3), UV.reshape(-1, 2), cc.reshape(-1, 4), np.concatenate(q)
def pesos(g, X, HU):
    y0 = CUE[g][1]; h = SS(y0 - .075, y0 + .015, X[:, 1]); pe = 1 - SS(HOM[g][0] - .01, HOM[g][0] + .055, X[:, 1]); cu = np.clip(1 - h - pe, 0, 1); W = np.stack([h, cu, pe * (1 - h)], 1); W /= W.sum(1, keepdims=True); j = np.array([HU.index('head'), HU.index('neck_01'), HU.index('spine_03'), 0]); return np.tile(j, (len(X), 1)), np.concatenate([W, np.zeros((len(X), 1))], 1)
if __name__ == '__main__':
    META = json.load(open(TMP + '/meta_caras.json')); HU = META['huesos']; M = {'huesos': HU, 'mallas': {}}; quiere = sys.argv[1:]
    lejos = lambda c: dict(c, n=max(8, int(c['n'] * .24)), ancho=c['ancho'] * 2.0, seg=max(3, c.get('seg', 12) // 2) if c.get('seg', 12) > 2 else 1) if not callable(c.get('ancho')) else c
    for nom, e in ESTILOS.items():
        for g in e['g']:
            if quiere and nom not in quiere: continue
            for suf in ('', '_l'):   # _l: la version ligera que se ve de lejos
                P = f'pelo_{g}_{nom}{suf}'; f = open(f'{TMP}/{P}.bin', 'wb'); rng = np.random.default_rng(sum(map(ord, nom))); cs = e['capas'](g); R = [capa(g, rng, lejos(c) if suf else c) for c in cs]; k = np.cumsum([0] + [len(r[0]) for r in R]); X, N_, T_, UV, CC = [np.concatenate([r[i] for r in R]) for i in range(5)]; I = np.concatenate([r[5] + k[i] for i, r in enumerate(R)]); bj, bw = pesos(g, X, HU)
                # mechones que caen por la espalda: con capucha se quedan adentro
                atras_ = np.concatenate([np.repeat((r[0].reshape(-1, (c.get('seg', 12) + 1) * 3, 3)[:, -3:, 2].mean(1) < C[g][2] - .012).astype(float), (c.get('seg', 12) + 1) * 3) for r, c in zip(R, [lejos(c) if suf else c for c in cs])])
                def pon(x, t): x = np.ascontiguousarray(x, t); o = f.tell(); f.write(x.tobytes()); return [o, x.size]
                s = dict(mat='cabello', v=pon(X, 'f'), n=pon(N_, 'f'), t=pon(np.concatenate([T_, np.ones((len(T_), 1))], 1), 'f'), uv=pon(UV, 'f'), c=pon(CC, 'f'), i=pon(I, 'i4'), b=pon(bj, 'i4'), w=pon(bw, 'f'), uv2=pon(np.stack([X[:, 1], np.clip(CC[:, 0], 0, .999) + atras_], 1), 'f')); FX = [C[g] + (X - C[g]) * 1.06, X + N_ * (CC[:, 2:3] ** .5) * .012]; s['formas'] = [[pon(x_, 'f'), pon(N_, 'f')] for x_ in FX]; f.close(); M['mallas'][P] = dict(sups=[s], formas=['talla', 'vol'], nota={}); print(P, 'triangulos', len(I), 'y', X[:, 1].min().round(2), X[:, 1].max().round(2))
    json.dump(M, open(TMP + '/meta_pelo.json', 'w')); np.save('/tmp/craneo.npy', CR, allow_pickle=True)
