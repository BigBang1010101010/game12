"""Los peinados. Cada uno es una lista de capas: de adentro (tupidas y oscuras) hacia afuera (sueltas y claras)."""
import numpy as np
AB = lambda a: np.abs((a + 180) % 360 - 180)
def _C(g):
    from craneo import C
    return C[g]
def raya(x0, abre=1.0, atras=.35, baja=.55):
    """pelo que sale de una raya: cada lado cae hacia el suyo; x0 = donde va la raya en metros"""
    def f(p, c):
        q = p - _C(c['g']); xr = x0 * np.clip(1.15 - np.maximum(-q[:, 2], 0) / .10, 0, 1); l = np.tanh((q[:, 0] - xr) / .006); alto = np.clip((q[:, 1] - .02) / .07, 0, 1); at = np.clip(-q[:, 2] / .06, 0, 1); return np.stack([l * abre * (alto * (1 - .75 * at) + .12), -(baja + (1 - alto) * 1.6 + at * .9), -atras * (1 - at)], -1)
    return f
def linea_suave(fl, L, onda=0, paso=.1, n=80, **k):
    return dict(dict(n=n, donde=lambda a, e, t: (t < .05) & (AB(a) < 78), flujo=fl, largo=L, capa=.001, vol=.004, levanta=16, sombra=.9, ancho=.011, cartas=[3, 4, 5], onda=onda, paso=paso, desorden=8, seg=11 if onda < .008 else 22, peso=.45, raiz=1.0), **k)
def fleco_():
    de = lambda a, e, t: (t < .42) & (AB(a) < 40); ff = lambda p, c: np.stack([p[:, 0] * 2.4, np.full(len(p), -.75), np.full(len(p), .75)], -1); lf = lambda c: .060 + .075 * c['t'] + .014 * (c['a'] / 40) ** 2
    b = dict(donde=de, flujo=ff, cara=False, largo=lf, seg=8, peso=.25, disparejo=.06)
    return [dict(b, n=90, capa=.005, vol=.003, levanta=9, sombra=.7, ancho=.013, cartas=[11, 12], desorden=4), dict(b, n=90, capa=.008, vol=.005, levanta=13, sombra=1.0, ancho=.010, cartas=[12, 13, 3], desorden=7), dict(b, n=24, capa=.010, vol=.006, levanta=16, sombra=1.0, ancho=.010, cartas=[6, 14], desorden=12)]
def largo(L, x0=.012, onda=0.0, paso=.085, vol=.010, n=1.0, desorden=5, fleco=False, cartas=None, adentro=0.0):
    def capas(g):
        fin = 2.3 if onda > .012 and paso < .07 else (1.5 if onda > .008 else 1.0); sg = lambda k: int(k * fin)   # los rizos piden mas tramos: si no, se ven quebrados
        fl = raya(x0); cae = lambda c: L * (1.0 - .10 * c['t']) + .010 * c['ru2']; tapa = lambda c: vol * (.35 + .9 * np.clip(c['t'], 0, 1)); de = (lambda a, e, t: ~((t < .30) & (AB(a) < 34))) if fleco else (lambda a, e, t: t > -1); b = dict(flujo=fl, donde=de, paso=paso, fase=.35)
        R = [dict(b, n=int(150 * n), largo=cae, capa=.0015, vol=lambda c: tapa(c) * .25, levanta=4, sombra=.42, ancho=.026, cartas=[0, 1, 2], onda=onda * .6, desorden=desorden * .6, seg=11, peso=.45),
             dict(b, n=int(150 * n), largo=lambda c: cae(c) * .98, capa=.0035, vol=lambda c: tapa(c) * .65, levanta=9, sombra=.70, ancho=.021, cartas=cartas or [0, 1, 2, 3], onda=onda * .9, desorden=desorden, seg=sg(12), peso=.45),
             dict(b, n=int(140 * n), largo=lambda c: cae(c) * .96, capa=.0055, vol=tapa, levanta=14, sombra=1.0, ancho=.018, cartas=cartas or [1, 2, 3, 4], onda=onda, desorden=desorden, seg=sg(13), peso=.42),
             dict(b, n=int(60 * n), largo=lambda c: cae(c) * .97, capa=.0075, vol=lambda c: tapa(c) * 1.15, levanta=18, sombra=1.0, ancho=.014, cartas=[4, 5, 6], onda=onda * 1.2, desorden=desorden * 2, seg=sg(13), peso=.40),
             linea_suave(fl, lambda c: L * .8, onda * .8, paso, donde=lambda a, e, t: (t < .05) & (AB(a) < 78) & ((AB(a) > 36) if fleco else True)),
             dict(b, n=20, largo=lambda c: L * .8, capa=.008, vol=lambda c: tapa(c) * 1.1, levanta=15, sombra=1.0, ancho=.012, cartas=[7, 6], onda=onda * 1.1 + .002, desorden=11, seg=sg(12), peso=.45)]
        return R + (fleco_() if fleco else [])
    return capas
# ---------------------------------------------------------------- recogidos
def _nudo(g, el, sale=.010):
    import peina as pe
    d = pe.dirs(np.array([180.]), np.array([float(el)]))[0]; return _C(g) + d * (pe.radio(g, d[None])[0] + sale), d
def arco(hacia_, L, alza, caida=0.0, abre=0.0):
    """mechon peinado: sigue el craneo por el camino mas corto hacia una direccion, con el largo y la altura que se pidan.
    hacia_(c) -> direcciones meta; L(c) -> largo (None = hasta la meta); alza(c, u) -> cuanto se separa de la cabeza"""
    def f(c, seg):
        import peina as pe
        g = c['g']; d0 = pe.dirs(c['az'], c['el']); d1 = np.broadcast_to(np.asarray(hacia_(c), float), d0.shape); d1 = d1 / np.linalg.norm(d1, axis=1, keepdims=True); an = np.arccos(np.clip((d0 * d1).sum(1), -.9995, .9995)); r0 = pe.radio(g, d0); tot = np.ones(len(an)) if L is None else np.clip(L(c) * (1 + .10 * c['rng'].normal(0, 1, c['N'])) / (an * r0), .05, 1.0); u = np.linspace(0, 1, seg + 1); k = u[None] * tot[:, None]; so = np.sin(an)[:, None]; D = (np.sin((1 - k) * an[:, None]) / so)[..., None] * d0[:, None] + (np.sin(k * an[:, None]) / so)[..., None] * d1[:, None]
        if abre: lat = np.cross(d0, d1); lat /= np.maximum(np.linalg.norm(lat, axis=1, keepdims=True), 1e-6); D = D + lat[:, None] * (c['rng'].normal(0, abre, c['N'])[:, None] * np.sin(np.pi * np.clip(u, 0, 1))[None] ** 1.0)[..., None]
        D /= np.linalg.norm(D, axis=2, keepdims=True); R = pe.radio(g, D.reshape(-1, 3)).reshape(D.shape[:2]) + alza(c, u[None]); P = _C(g) + D * R[..., None]
        if caida: P[..., 1] -= caida * (u[None] * tot[:, None]) ** 2 * (np.linalg.norm(D[..., [0, 2]], axis=2))
        return P
    return f
def recogido(el, vol=.006, sueltos=True, **k):
    """todo el pelo va pegado a la cabeza hacia un nudo atras"""
    def capas(g):
        G, d = _nudo(g, el, 0.0); G2 = G - _C(g); al = lambda b, v: (lambda c, u: b + v * np.sin(np.pi * np.clip(u * 1.05, 0, 1)) * (.55 + .45 * np.clip(c['t'], 0, 1))[:, None] + .006 * u ** 3); meta = lambda c: G2 + c['rng'].normal(0, .006, (c['N'], 3))
        b = dict(centro=lambda g_: _C(g_), flujo=lambda p, c: d, largo=.1, seg=10, perfil=(.95, 1.0, .5), giro=5, nace_suave=1.0, jitter=1.6); m = lambda bb, v, ab=.02: arco(meta, None, al(bb, v), abre=ab)
        R = [dict(b, n=170, camino=m(.0012, vol * .3), sombra=.5, ancho=.022, cartas=[0, 1, 15]), dict(b, n=180, camino=m(.0026, vol * .8, .03), sombra=.85, ancho=.016, cartas=[0, 1, 2]), dict(b, n=120, camino=m(.0036, vol, .04), sombra=1.0, ancho=.011, cartas=[2, 3, 4]),
             dict(b, n=110, donde=lambda a, e, t: t < .05, camino=m(.0008, vol * .5, .02), sombra=.9, ancho=.009, cartas=[3, 4, 5], raiz=1.0), dict(b, n=22, camino=m(.0050, vol * 1.5, .07), sombra=1.0, ancho=.010, cartas=[6, 7])]
        if sueltos: R += [dict(n=16, donde=lambda a, e, t: (t < .12) & (AB(a) > 38) & (AB(a) < 72), flujo=raya(0), largo=.15, capa=.003, vol=.004, levanta=10, sombra=1.0, ancho=.009, cartas=[5, 6], onda=.006, paso=.09, desorden=8, seg=11, peso=.6), dict(n=14, donde=lambda a, e, t: (t < .05) & (AB(a) > 130), flujo=lambda p, c: np.array([0, -1., -.1]), largo=.045, capa=.002, vol=.003, levanta=10, sombra=.8, ancho=.009, cartas=[14, 6], desorden=18, seg=6, peso=.4)]
        return R
    return capas
def cola(el=14, L=.30, onda=.004, vol=.007):
    base = recogido(el, vol)
    def capas(g):
        G, d = _nudo(g, el); up = np.array([0, 1., 0])
        def nace(c): r = c['rng']; a = r.uniform(0, 6.28, c['N']); u = np.array([1., 0, 0]); w = np.cross(d, u); o = u[None] * np.cos(a)[:, None] + w[None] * np.sin(a)[:, None]; return G + o * r.uniform(.002, .012, c['N'])[:, None] + d * .002, np.tile(d, (c['N'], 1)) * .6 + o * .8
        b = dict(nace=nace, flujo=lambda p, c: d + up * .15, sigue=.10, cara=False, seg=13, paso=.11, peso=1.0, donde=lambda a, e, t: t > -1)
        R = [dict(b, n=60, largo=L, capa=.004, levanta=35, sombra=.5, ancho=.024, cartas=[0, 1], onda=onda, desorden=14), dict(b, n=60, largo=L * .97, capa=.006, levanta=45, sombra=.9, ancho=.019, cartas=[1, 2, 3], onda=onda * 1.3, desorden=22), dict(b, n=26, largo=L * .95, capa=.008, levanta=52, sombra=1.0, ancho=.014, cartas=[4, 5, 6], onda=onda * 1.6, desorden=30)]
        def liga(c, seg): r = c['rng']; a = np.linspace(0, 6.6, seg + 1)[None] + r.uniform(0, 6.28, (c['N'], 1)); u = np.array([1., 0, 0]); w = np.cross(d, u); q = r.uniform(-.006, .008, c['N'])[:, None, None]; return G + (u * np.cos(a)[..., None] + w * np.sin(a)[..., None]) * .0135 + d * (.004 + q)
        return base(g) + R + [dict(n=16, camino=liga, centro=lambda g_: G, flujo=lambda p, c: d, largo=.1, sombra=.6, ancho=.010, cartas=[15, 0], seg=14, perfil=(1, 1, 1), donde=lambda a, e, t: t > -1)]
    return capas
def chongo(el=-6, R0=.036, vol=.006, sueltos=True):
    base = recogido(el, vol, sueltos)
    def capas(g):
        G, d = _nudo(g, el, R0 * .72)
        def vuelta(c, seg):
            r = c['rng']; N = c['N']; a = r.normal(0, 1, (N, 3)); a = a - d * (a @ d)[:, None] * .35; a /= np.linalg.norm(a, axis=1, keepdims=True); b = np.cross(a, r.normal(0, 1, (N, 3)) * .5 + d); b /= np.linalg.norm(b, axis=1, keepdims=True); th = np.linspace(0, 1, seg + 1)[None] * r.uniform(2.6, 4.2, (N, 1)); ra = (R0 * r.uniform(.86, 1.08, N))[:, None, None]; q = (a[:, None] * np.cos(th)[..., None] + b[:, None] * np.sin(th)[..., None]) * ra; q[..., 1] *= .92; return G + q
        b = dict(camino=vuelta, centro=lambda g_: G, flujo=lambda p, c: d, largo=.1, seg=11, donde=lambda a, e, t: t > -1)
        return base(g) + [dict(b, n=90, sombra=.55, ancho=.022, cartas=[0, 1, 15], perfil=(.8, 1, .8)), dict(b, n=80, sombra=1.0, ancho=.016, cartas=[0, 1, 2], perfil=(.6, 1, .5)), dict(b, n=14, sombra=1.0, ancho=.014, cartas=[6, 7], perfil=(.6, 1, .6))]
    return capas
# ---------------------------------------------------------------- cortos
def corto(arriba, lados, flujo, vol=.012, levanta=20, desorden=14, onda=0.0, paso=.05, cartas=None, copete=0.0, peso=.12, n=1.0, ancho=1.0, corta=(28, 50), dentro=None, adelante=1.0):
    """cortes cortos: arriba largo, a los lados casi al ras"""
    n, ancho = n * 1.45, ancho * .66   # mechones mas finos: anchos se ven como hojas en pelo claro
    def capas(g):
        cor = lambda c: np.clip((c['el'] - corta[0]) / (corta[1] - corta[0]), 0, 1) * np.clip(1.25 - c['a'] / 150, .35, 1); fr = lambda c: 1 + copete * np.clip(1 - c['a'] / 60, 0, 1) * np.clip(1 - c['t'] / .45, 0, 1); la = lambda c: lados + (arriba * (1 + (adelante - 1) * np.clip(1 - c['a'] / 70, 0, 1)) - lados) * cor(c); cs = cartas or [12, 13, 11]
        lv = lambda e: (lambda c: levanta * e * (.35 + .65 * cor(c)) * fr(c)); vo = lambda e: (lambda c: vol * e * cor(c) * fr(c)); b = dict(flujo=flujo, paso=paso, seg=5, peso=peso, corto=True)
        ras = g == 'm' and lados < .03; de = (lambda a, e, t: (e > corta[0] - 4) | (AB(a) < 46)) if ras else (lambda a, e, t: t > -1)
        return (al_ras(lados * 1.15, corta[0]) if ras else []) + [dict(b, n=int(420 * n), donde=de, largo=la, capa=.0010, vol=vo(.2), levanta=lv(.35), sombra=.45, ancho=.012 * ancho, cartas=dentro or [11, 15, 12], desorden=desorden * .7, onda=onda * .5, sigue=.35),
                dict(b, n=int(460 * n), donde=de, largo=la, capa=.0022, vol=vo(.65), levanta=lv(.75), sombra=.75, ancho=.0095 * ancho, cartas=cs, desorden=desorden, onda=onda, sigue=.35),
                dict(b, n=int(330 * n), donde=lambda a, e, t: e > corta[0] - 3, largo=la, capa=.0036, vol=vo(1.0), levanta=lv(1.1), sombra=1.0, ancho=.0085 * ancho, cartas=cs, desorden=desorden * 1.2, onda=onda * 1.2, sigue=.3),
                dict(b, n=150, donde=lambda a, e, t: (t < .06) & (AB(a) < 72), largo=lambda c: la(c) * .85, capa=.001, vol=vo(.5), levanta=lv(.8), sombra=.85, ancho=.0075, cartas=[13, 14, 6], desorden=desorden, raiz=1.0, sigue=.35),
                dict(b, n=60, donde=lambda a, e, t: e > corta[0] + 4, largo=lambda c: la(c) * 1.08, capa=.004, vol=vo(1.25), levanta=lv(1.45), sombra=1.0, ancho=.009, cartas=[14, 13], desorden=desorden * 1.8, onda=onda, sigue=.2)]
    return capas
def al_ras(L, hasta, n=2600):
    """lados y nuca de un corte de hombre: pelito corto, delgado y acostado hacia abajo y atras, mas corto cerca de la oreja"""
    fl = lambda p, c: np.stack([p[:, 0] * .3, np.full(len(p), -1.0), np.where(np.abs(p[:, 0]) > .045, -.75, -.1)], -1); la = lambda c: L * (.42 + .58 * np.clip((c['t'] - .06) / .20, 0, 1)); d = lambda a, e, t: (e < hasta + 9) & (AB(a) > 40)
    b = dict(flujo=fl, donde=d, corto=True, seg=1, peso=.06, sigue=.5, giro=6, jitter=1.4, disparejo=.22, orilla=(.055, .0))
    return [dict(b, n=int(n * .5), largo=la, capa=.0006, levanta=5, sombra=.62, ancho=.0062, cartas=[11, 12, 15], desorden=8), dict(b, n=n, largo=la, capa=.0012, levanta=9, sombra=.92, ancho=.0044, cartas=[12, 13, 14], desorden=12)]
def de_lado(x0):
    def f(p, c):
        l = np.where(p[:, 0] > x0, 1.0, -1.0); lado = np.abs(p[:, 0]) > .058; z = p[:, 2] - _C(c['g'])[2]; ad = np.clip((z - .01) / .07, 0, 1); return np.stack([np.where(lado, l * .1, np.where(l < 0, -1.0, .7)), np.where(lado, -1.0, -.05), np.where(lado, -.6, np.where(l < 0, -.55 + .75 * ad, -.55))], -1)
    return f
adelante = lambda p, c: np.stack([c['ru'] * .5, np.where(np.abs(p[:, 0]) > .06, -1.1, -.15), np.where(p[:, 2] > _C(c['g'])[2] - .05, .9, -.1)], -1)
def atras(p, c): z = p[:, 2] - _C(c['g'])[2]; return np.stack([np.sign(p[:, 0]) * .10 + c['ru'] * .08, np.where(z < -.04, -1.0, -.12 - np.clip((np.abs(p[:, 0]) - .045) / .03, 0, 1) * .5), np.where(z < -.04, -.3, -1.0)], -1)
def radial(p, c): q = p - _C(c['g']); return q / np.linalg.norm(q, axis=1, keepdims=True) + np.stack([c['ru'] * .25, np.full(len(p), .05), c['ru2'] * .25], -1)
def chino(L, vol, ancho, n=1.0, cae=.0, lados=1.0, cartas=(8, 9, 10)):
    """rizo apretado: cada carta es un resorte que sale de la cabeza"""
    def capas(g):
        la = lambda c: L * (lados + (1 - lados) * np.clip((c['el'] - 20) / 35, 0, 1)); b = dict(flujo=radial, sigue=.12, corto=cae <= .3, desorden=34, seg=6, peso=cae, paso=.05)
        return [dict(b, n=int(330 * n), largo=lambda c: la(c) * .55, capa=.001, vol=0, levanta=28, sombra=.38, ancho=ancho * .9, cartas=[15, 11], onda=.003), dict(b, n=int(420 * n), largo=lambda c: la(c) * .8, capa=.002, vol=vol * .5, levanta=48, sombra=.6, ancho=ancho, cartas=list(cartas), onda=.004), dict(b, n=int(420 * n), largo=la, capa=.004, vol=vol, levanta=62, sombra=1.0, ancho=ancho, cartas=list(cartas), onda=.005), dict(b, n=120, donde=lambda a, e, t: (t < .06) & (AB(a) < 76), largo=lambda c: la(c) * .5, capa=.001, vol=vol * .2, levanta=40, sombra=.8, ancho=ancho * .7, cartas=[10, 14, 13], onda=.003, raiz=1.0)]
    return capas
def peinado(meta, arriba, lados, alza_, corta=(20, 44), ab=.05, caida=.0, n=1.0, ancho=1.0):
    """corte combinado y peinado hacia una direccion: cada mechon se acuesta sobre el de atras"""
    def capas(g):
        cor = lambda c: np.clip((c['el'] - corta[0]) / (corta[1] - corta[0]), 0, 1); cae_ = lambda c: np.where(c['a'] > 56, .45 + .55 * np.clip((c['t'] - .07) / .19, 0, 1), 1.0) if c['g'] == 'm' else 1.0; L = lambda c: (lados + (arriba(c) if callable(arriba) else arriba) * cor(c) - lados * cor(c)) * cae_(c)
        al = lambda b, k: (lambda c, u: b + (alza_(c) * cor(c) * k)[:, None] * np.sin(np.pi * np.clip(u * .62 + .10, 0, 1)) + .0035 * k * u * cor(c)[:, None]); m = lambda bb, k, a: arco(meta, L, al(bb, k), caida=caida, abre=a); b = dict(centro=lambda g_: _C(g_), flujo=lambda p, c: np.array([0, 0, -1.]), largo=.1, seg=6, perfil=(.9, 1.0, .55), giro=8, nace_suave=1.0, jitter=1.8)
        ras = g == 'm' and lados < .03; de = (lambda a, e, t: (e > corta[0] - 3) | (AB(a) < 46)) if ras else (lambda a, e, t: t > -1)
        return (al_ras(lados, corta[0]) if ras else []) + [dict(b, n=int(330 * n), donde=de, camino=m(.0010, .25, ab * .6), sombra=.45, ancho=.014 * ancho, cartas=[11, 15, 12]), dict(b, n=int(360 * n), donde=de, camino=m(.0022, .7, ab), sombra=.75, ancho=.011 * ancho, cartas=[11, 12, 13]), dict(b, n=int(300 * n), donde=lambda a, e, t: e > corta[0] - 6, camino=m(.0036, 1.0, ab * 1.3), sombra=1.0, ancho=.010 * ancho, cartas=[12, 13, 2, 3]),
                dict(b, n=280, donde=lambda a, e, t: (t < .08) & (AB(a) < 80), camino=m(.0010, .55, ab), sombra=.85, ancho=.0064, cartas=[13, 14, 6, 7], raiz=1.0), dict(b, n=46, donde=lambda a, e, t: e > corta[0], camino=m(.0050, 1.3, ab * 2.6), sombra=1.0, ancho=.009, cartas=[14, 6])]
    return capas
def _atras(c): import peina as pe; s = np.sign(c['x'] + 1e-6); return pe.dirs(180 - s * np.clip(c['a'] * -.55 + 60, 0, 45), np.full(c['N'], -22.))
def _lado(x0):
    def f(c):
        import peina as pe
        d0 = pe.dirs(c['az'], c['el']); xp = d0[:, 0] * .09; der = xp > x0; lat = np.abs(d0[:, 0]) > .72; fr = np.clip((d0[:, 2] + .25) / .9, 0, 1); a = np.where(der, 118 - 10 * fr, -(112 - 34 * fr)); a = np.where(lat, np.sign(d0[:, 0]) * 128, a); return pe.dirs(a, np.where(lat, -28., -14.))
    return f
frente = lambda k, a0=62, t0=.5: (lambda c: 1 + k * np.clip(1 - c['a'] / a0, 0, 1) * np.clip(1 - c['t'] / t0, 0, 1))
ESTILOS = {
    'lacio': dict(g='f', capas=largo(.36, .010, .0015, .20, .009)), 'ondas': dict(g='f', capas=largo(.35, .022, .0135, .105, .016, desorden=8)), 'bob': dict(g='f', capas=largo(.200, -.020, .0012, .2, .011)),
    'melena': dict(g='f', capas=largo(.265, -.024, .0105, .085, .015, desorden=9)), 'fleco': dict(g='f', capas=largo(.34, .0, .0015, .2, .010, fleco=True)), 'bob_fleco': dict(g='f', capas=largo(.195, .0, .0012, .2, .011, fleco=True)),
    'rizos': dict(g='f', capas=largo(.27, .015, .016, .055, .030, n=1.1, desorden=18, cartas=[8, 9, 10, 3])), 'cola': dict(g='f', capas=cola()), 'cola_baja': dict(g='f', capas=cola(-14, .24, .006)), 'chongo': dict(g='f', capas=chongo()), 'chongo_alto': dict(g='f', capas=chongo(52, .034)),
    'pixie': dict(g='f', capas=peinado(_lado(.030), lambda c: .085 * frente(.25)(c), .036, lambda c: .010 * frente(.8)(c), corta=(8, 40), ab=.08)), 'afro_f': dict(g='f', capas=chino(.075, .018, .030)),
    'lado': dict(g='m', capas=peinado(_lado(.036), lambda c: .074 * frente(.25)(c), .017, lambda c: .010 * frente(1.0)(c))), 'texturizado': dict(g='m', capas=corto(.044, .012, adelante, vol=.012, levanta=30, desorden=24, copete=.3)),
    'copete': dict(g='m', capas=peinado(_atras, lambda c: .062 * frente(.45)(c), .010, lambda c: .011 * frente(2.0)(c), corta=(30, 48), ab=.07)), 'degradado': dict(g='m', capas=corto(.030, .006, adelante, vol=.008, levanta=26, desorden=22, copete=.4, corta=(36, 50))),
    'atras': dict(g='m', capas=peinado(_atras, .105, .055, lambda c: .007 * frente(1.3)(c), corta=(0, 36), ab=.05, ancho=1.2)), 'medio': dict(g='m', capas=largo(.185, -.026, .0095, .085, .016, desorden=11, n=1.0)),
    'rizos_cortos': dict(g='m', capas=chino(.052, .012, .021, lados=.42)), 'afro': dict(g='m', capas=chino(.060, .014, .026, lados=.85)),
}
