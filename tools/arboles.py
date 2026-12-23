"""Arboles de otono: hojas de maple dibujadas con nervaduras, ramitas compuestas, y tres arboles con ramas de verdad.
Uso: python tools/arboles.py demo/texturas/hd  (deja los binarios en /tmp/gente_bin para gente_godot.gd)"""
import sys, json, math, numpy as np, cv2, os
OUT = sys.argv[1]; TMP = '/tmp/gente_bin'; os.makedirs(TMP, exist_ok=True); rg = np.random.default_rng(12)
# ---- una hoja de maple a 256
half = np.array([(0, 1.0), (.045, .82), (.13, .86), (.105, .74), (.20, .60), (.24, .64), (.27, .74), (.36, .70), (.46, .78), (.47, .66), (.60, .62), (.52, .53), (.62, .40), (.50, .36), (.36, .30), (.30, .24), (.38, .12), (.27, .12), (.18, .05), (.06, .08), (.02, .0)])
def hoja(c1, c2, c3, t=256, sem=0):
    r = np.random.default_rng(sem); p = np.concatenate([half, (half * [-1, 1])[::-1]]); p = p + r.normal(0, .010, p.shape); q = np.stack([(p[:, 0] * .78 + .5) * t, (1 - (p[:, 1] * .84 + .13)) * t], 1); S = 8; m = np.zeros((t, t), np.uint8); cv2.fillPoly(m, [np.round(q * 2 ** 4).astype(np.int32)], 255, cv2.LINE_AA, 4)
    yy, xx = np.mgrid[0:t, 0:t] / t; ru = cv2.GaussianBlur(cv2.resize(r.random((9, 9)).astype('f'), (t, t), interpolation=cv2.INTER_CUBIC), (0, 0), 6); borde = cv2.distanceTransform((m > 128).astype(np.uint8), cv2.DIST_L2, 5) / t; k = np.clip(ru * 1.3 - .15, 0, 1)[..., None]; e = np.clip(1 - borde / .05, 0, 1)[..., None]
    col = np.array(c1) * (1 - k) + np.array(c2) * k; col = col * (1 - e * .6) + np.array(c3) * e * .6; ven = np.zeros((t, t), 'f'); b = (.5 * t, .87 * t)
    def linea(a, z, w, n):
        cv2.line(ven, tuple(int(v) for v in a), tuple(int(v) for v in z), 1., w, cv2.LINE_AA)
        if n:
            for f in (.3, .45, .6, .75):
                o = np.array(a) + (np.array(z) - a) * f; d = np.array(z) - a; an = math.atan2(d[1], d[0]); L = np.linalg.norm(d) * .24 * (1.2 - f)
                for s in (-1, 1): linea(o, o + L * np.array([math.cos(an + s * .75), math.sin(an + s * .75)]), 1, 0)
    for x, y in ((0, .95), (.42, .74), (-.42, .74), (.56, .42), (-.56, .42)): linea(b, ((x * .78 + .5) * t, (1 - (y * .84 + .13)) * t), 2, 1)
    ven = cv2.GaussianBlur(ven, (0, 0), .8)[..., None]; col = col * (1 - ven * .35) + np.array(c1) * 1.25 * ven * .35; l = 1 + .10 * np.sin((xx + yy) * 14 + sem)[..., None]; col = col * l
    cv2.line(m, (t // 2, int(.86 * t)), (int(t * .5 + r.uniform(-8, 8)), t - 2), 255, 3, cv2.LINE_AA); return np.dstack([np.clip(col, 0, 1) * 255, m]).astype(np.uint8)
PAL = [[(.72, .52, .14), (.80, .66, .26), (.50, .30, .08)], [(.66, .30, .10), (.76, .44, .16), (.45, .14, .07)], [(.30, .38, .13), (.48, .50, .19), (.52, .36, .12)], [(.46, .11, .08), (.64, .22, .11), (.30, .07, .06)]]
T = 1024; atlas = np.zeros((T, T * 4, 4), np.uint8); suelta = np.zeros((256, 1024, 4), np.uint8)
def pega(base, h, cx, cy, tam, ang, som):
    s = tam / h.shape[0]; M = cv2.getRotationMatrix2D((h.shape[1] / 2, h.shape[0] * .9), ang, s); M[:, 2] += [cx - h.shape[1] / 2, cy - h.shape[0] * .9]; w = cv2.warpAffine(h, M, (base.shape[1], base.shape[0]), flags=cv2.INTER_AREA); a = w[..., 3:].astype('f') / 255; base[..., :3] = np.where(a > .02, np.clip(base[..., :3] * (1 - a) + w[..., :3] * som * a, 0, 255), base[..., :3]).astype(np.uint8); base[..., 3] = np.maximum(base[..., 3], w[..., 3])
for c, p in enumerate(PAL):
    q = [tuple(np.array(x)[::-1]) for x in p]; H = [hoja(*[tuple(np.clip(np.array(x) * rg.uniform(.72, 1.22), 0, 1)) for x in q], sem=c * 20 + i) for i in range(10)]; suelta[:, c * 256:c * 256 + 256] = H[0]; H = [cv2.resize(h, (128, 128), interpolation=cv2.INTER_AREA) for h in H]
    b = np.zeros((T, T, 4), np.uint8); med = (np.mean(q, 0) * 200).astype(np.uint8); b[..., :3] = med
    ram = [((512, 1012), (512, 120))] + [((512, y), (512 + s * L, y - L * .62)) for y, s, L in ((900, 1, 330), (850, -1, 370), (740, 1, 390), (690, -1, 380), (580, 1, 350), (530, -1, 330), (420, 1, 270), (370, -1, 250), (270, 1, 170), (240, -1, 150))]
    for i, (a, z) in enumerate(ram): cv2.line(b, a, tuple(int(v) for v in z), (38, 52, 70, 255), 6 if i == 0 else 3, cv2.LINE_AA)
    pts = [(np.array(a) + (np.array(z) - a) * f, math.degrees(math.atan2(-(z[1] - a[1]), z[0] - a[0])) - 90) for a, z in ram for f in ((.35, .55, .7, .85, 1.) if a[1] == 1000 else (.45, .75, 1.))]; pts = pts[:0]
    # ramitas finas de verdad: cada rama se divide y las hojas (11 cm) cuelgan de las puntas
    for a, z in ram:
        a = np.array(a, float); z = np.array(z, float); L = np.linalg.norm(z - a); an = math.atan2(z[1] - a[1], z[0] - a[0])
        for f in np.arange(.16, 1.02, 42 / L):
            o = a + (z - a) * f
            for sg in (-1, 1):
                l2 = rg.uniform(40, 125) * (1.1 - .45 * f); a2 = an + sg * rg.uniform(.5, 1.15); e = o + l2 * np.array([math.cos(a2), math.sin(a2)]); cv2.line(b, tuple(int(v) for v in o), tuple(int(v) for v in e), (40, 54, 72, 255), 2, cv2.LINE_AA)
                for g in ((.35, .7, 1.) if l2 > 70 else (.5, 1.)): pts.append((o + (e - o) * g, -math.degrees(a2) - 90 + sg * rg.uniform(-10, 60)))
    rg.shuffle(pts)
    for i, (o, an) in enumerate(pts): pega(b, H[rg.integers(6)], *o, rg.uniform(58, 88), an + rg.uniform(-55, 55), .45 + .55 * i / len(pts))
    b[:, :6, 3] = 0; b[:, -6:, 3] = 0; b[:6, :, 3] = 0; atlas[:, c * T:c * T + T] = b
cv2.imwrite(f'{OUT}/hojas_sueltas.png', suelta)
# ---- arboles (10 m de alto; el juego los escala)
meta = {'mallas': {}}
class Malla:
    def __init__(s): s.P, s.N, s.U, s.C, s.I, s.n = [], [], [], [], [], 0
    def pon(s, P, N, U, C, I): s.P.append(P); s.N.append(N); s.U.append(U); s.C.append(C); s.I.append(np.array(I) + s.n); s.n += len(P)
def tubo(M, pts, rad, lados):
    pts = np.array(pts); L = 0
    for k, p in enumerate(pts):
        t = pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]; t /= np.linalg.norm(t); a = np.cross(t, [.31, .1, .95]); a /= np.linalg.norm(a); b = np.cross(t, a); L += np.linalg.norm(p - pts[k - 1]) if k else 0; g = np.linspace(0, 2 * np.pi, lados + 1); n = np.cos(g)[:, None] * a + np.sin(g)[:, None] * b; u = np.stack([g / 6.283 * max(1, round(rad[0] * 6.3)), np.full(lados + 1, -L * .8)], 1); som = np.clip(.55 + .5 * (1 - k / len(pts)), 0, 1)
        I = [] if k == 0 else [x for i in range(lados) for x in ((-(lados + 1) + i, i, -(lados + 1) + i + 1), (-(lados + 1) + i + 1, i, i + 1))]; I = np.array(I).reshape(-1, 3); M.pon(p + n * rad[k], n, u, np.tile([som, som, som, 0], (lados + 1, 1)), I)
def arbol(nom, sem, forma, lejos=False):
    r = np.random.default_rng(sem); T_, H_ = Malla(), Malla(); H, abre, ini, sube = forma; punta = []
    def curva(p, d, l, n, tor, sub):
        o = [p]; d = d / np.linalg.norm(d)
        for i in range(n): d = d + r.normal(0, tor, 3) + np.array([0, sub, 0]); d /= np.linalg.norm(d); p = p + d * l / n; o.append(p)
        return o, d
    tr, d = curva(np.zeros(3), np.array([0, 1., 0]), H * .62, 7, .05, .1); R0 = .036 * H; rr = [R0 * 1.55, R0 * 1.08] + [R0 * (1 - .11 * i) for i in range(1, 7)]; tubo(T_, tr, rr, 10 if not lejos else 5); tr = np.array(tr); nr = 9
    for i in range(nr):
        f = ini + (1 - ini) * i / (nr - 1); x = f * 7; k = min(int(x), 6); p = tr[k] + (tr[k + 1] - tr[k]) * (x - k); a = i * 2.4 + r.uniform(-.3, .3); inc = sube + f * .55; dd = np.array([math.cos(a) * math.cos(inc), math.sin(inc), math.sin(a) * math.cos(inc)]); L = H * abre * (1.05 - .45 * f) * r.uniform(.85, 1.12); b, de = curva(p, dd, L, 5, .13, .10); rb = R0 * (.55 - .22 * f); tubo(T_, b, [rb * (1 - .17 * j) for j in range(6)], 6 if not lejos else 3); b = np.array(b)
        for j in range(7):
            g = .28 + .72 * j / 6; x = g * 5; k = min(int(x), 4); q = b[k] + (b[k + 1] - b[k]) * (x - k); e = (b[k + 1] - b[k]) / np.linalg.norm(b[k + 1] - b[k]) * .7 + r.normal(0, .62, 3) + [0, .18, 0]; s, _ = curva(q, e, L * r.uniform(.26, .46) * (1.15 - .4 * g), 3, .16, .06)
            if not lejos: tubo(T_, s, [rb * .30, rb * .22, rb * .14, rb * .05], 4)
            punta += [(np.array(s[m]), i) for m in (1, 2, 3)]
    C = np.mean([p for p, _ in punta], 0); ext = np.percentile([np.linalg.norm((p - C) * [1, 1.15, 1]) for p, _ in punta], 92); rep = 1 if lejos else 15
    for p, _ in punta:
        for k in range(rep):
            q = p + r.normal(0, .34 if not lejos else .16, 3) * H * .1; s = (r.uniform(.23, .40) if not lejos else r.uniform(.78, 1.05)) * H * .1; dr = q - C; pr = np.clip(np.linalg.norm(dr * [1, 1.15, 1]) / ext, 0, 1.1); dr /= np.linalg.norm(dr) + 1e-6; n = dr * .6 + r.normal(0, .55, 3) + [0, .25, 0]; n /= np.linalg.norm(n); up = dr * .7 + r.normal(0, .5, 3) - [0, .15, 0]; up -= n * up.dot(n); up /= np.linalg.norm(up); rt = np.cross(up, n); N = dr * .8 + n * .25 + [0, .3, 0]; N /= np.linalg.norm(N); so = .30 + .70 * np.clip(pr ** 1.6 * .9 + dr[1] * .16, 0, 1); az = r.random(); tin = 1 + r.normal(0, .085) + np.array([r.normal(0, .07), r.normal(0, .05), r.normal(0, .06)])   # cada ramita con su tono
            do = n * s * .22; P = np.array([q - rt * s - do, q + rt * s - do, q - rt * s + up * s * 1 + do * .5, q + rt * s + up * s + do * .5, q - rt * s + up * 2 * s - do, q + rt * s + up * 2 * s - do]); H_.pon(P, np.tile(N, (6, 1)), np.array([(0, 1), (1, 1), (0, .5), (1, .5), (0, 0), (1, 0)], float), np.tile([*np.clip(so * tin, 0, 1), az], (6, 1)), [(0, 2, 1), (1, 2, 3), (2, 4, 3), (3, 4, 5)])
    f = open(f'{TMP}/{nom}.bin', 'wb'); su = []
    def pon(a, t): a = np.ascontiguousarray(a, t); o = f.tell(); f.write(a.tobytes()); return [o, a.size]
    for mat, M in (('corteza', T_), ('hojas', H_)):
        P, N, U, C_, I = [np.concatenate(x) for x in (M.P, M.N, M.U, M.C, M.I)]; tg = np.cross([0, 1, 0], N); tg /= np.maximum(np.linalg.norm(tg, axis=1, keepdims=True), 1e-6); su.append(dict(mat=mat, v=pon(P, 'f'), n=pon(N, 'f'), t=pon(np.concatenate([tg, np.ones((len(tg), 1))], 1), 'f'), uv=pon(U, 'f'), c=pon(C_, 'f'), i=pon(I, 'i4'), formas=[]))
    f.close(); meta['mallas'][nom] = dict(sups=su, formas=[], nota={}); print(nom, 'tri', sum(s['i'][1] // 3 for s in su), 'radio', round(float(ext), 2))
F = [(10, .40, .34, .35), (10, .32, .30, .62), (10, .46, .38, .22)]
for i, fo in enumerate(F): arbol(f'arbol{i}', 5 + i, fo); arbol(f'arbol{i}_lejos', 5 + i, fo, True)
json.dump(meta, open(TMP + '/meta_arboles.json', 'w'))
