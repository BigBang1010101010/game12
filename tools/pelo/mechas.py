"""Atlas de mechones: hebras dibujadas una por una. R = brillo de cada hebra, G = que tan hondo queda entre hebras,
B = numero al azar por hebra (para mechas de color), A = cobertura. 8 columnas x 2 filas (arriba lacios, abajo rizos y cortos)."""
import numpy as np, cv2, sys
S, W, H = 3, 256, 1024; rng = np.random.default_rng(11); out = np.zeros((2 * H, 8 * W, 4), 'u1')
def carta(n, junta, ondas, corte, ancho, base, rizo=0.0, vueltas=0, puntas=1.0, denso=0.6):
    w, h = W * S, H * S; val = np.zeros((h, w), 'u1'); idx = np.zeros((h, w), 'u1'); al = np.zeros((h, w), 'u1'); v = np.linspace(0, 1, 90)
    nc = max(2, int(junta)); cen = np.sort(rng.uniform(.12, .88, nc)); fas = rng.uniform(0, 6.28, nc)
    # de atras hacia adelante: las primeras quedan oscuras
    for k in range(n):
        f = k / n; x0 = rng.uniform(.05, .95) if rizo == 0 else rng.uniform(.3, .7); c = int(np.argmin(np.abs(cen - x0) + rng.uniform(0, .16, nc))); z = rng.random()
        t = v ** 1.35 * rng.uniform(.45, .92) * (0 if junta <= 0 else 1); x = x0 * (1 - t) + (cen[c] + (x0 - cen[c]) * .22 + rng.normal(0, .012)) * t
        x = x + ondas * np.sin(v * rng.uniform(4.5, 7) + fas[c]) * v + rng.normal(0, .010) * np.sin(v * rng.uniform(8, 18) + z * 6.28)
        if rizo > 0: a = rizo * (.75 + .25 * rng.random()); fa = fas[c] + rng.normal(0, .35); x = .5 + (x0 - .5) * .55 + a * np.sin(v * vueltas * 6.283 + fa) * np.minimum(1, v * 8)
        fin = 1 - corte * rng.random() ** puntas; x = np.clip(x, .015, .985); m = v <= fin; pts = np.stack([x[m] * w, v[m] * h], 1)
        if len(pts) < 3: continue
        b = int(np.clip((base + (1 - base) * f) * (.62 + .38 * z) * 255, 0, 255)); g = max(1, int(round(ancho * S * (.6 + .6 * rng.random())))); P = (pts * 16).astype(np.int32).reshape(-1, 1, 2)
        # la hebra se adelgaza en la punta
        q = int(len(pts) * .72)
        for seg, gg in ((P[:q + 1], g), (P[q:], max(1, g - S // 2 - 1))):
            cv2.polylines(val, [seg], False, b, gg, cv2.LINE_AA, 4); cv2.polylines(idx, [seg], False, int(z * 255), gg, cv2.LINE_AA, 4); cv2.polylines(al, [seg], False, 255, gg, cv2.LINE_AA, 4)
    r = lambda i: cv2.resize(i, (W, H), interpolation=cv2.INTER_AREA).astype('f'); va, ix, a = r(val), r(idx), r(al); q = np.maximum(a, 1) / 255; va = np.minimum(va / q, 255); ix = np.minimum(ix / q, 255)
    # hondo: lo que queda abajo del brillo de sus vecinas
    lo = cv2.GaussianBlur(va, (0, 0), 7); ho = np.clip(150 + (va - lo) * 1.6, 0, 255)
    # relleno de color fuera de la hebra para que no salgan orillas negras al alejarse
    m = (a > 8).astype('f'); k = cv2.GaussianBlur(m, (0, 0), 9) + 1e-3; fv = cv2.GaussianBlur(va * m, (0, 0), 9) / k; fi = cv2.GaussianBlur(ix * m, (0, 0), 9) / k; va = np.where(m > 0, va, fv); ix = np.where(m > 0, ix, fi); ho = np.where(m > 0, ho, 110)
    return np.dstack([va, ho, ix, a]).astype('u1')
L = [carta(210, 7, .02, .22, 1.7, .25), carta(190, 5, .03, .28, 1.7, .25), carta(170, 4, .045, .30, 1.6, .28), carta(150, 6, .03, .40, 1.5, .28), carta(120, 4, .05, .45, 1.4, .32), carta(60, 3, .06, .55, 1.3, .40), carta(34, 2, .08, .6, 1.2, .5), carta(14, 2, .10, .6, 1.2, .6)]
R = [carta(120, 3, 0, .25, 1.6, .25, .27, 7), carta(90, 3, 0, .3, 1.5, .28, .30, 9), carta(60, 2, 0, .4, 1.4, .32, .33, 6), carta(230, 9, .015, .30, 2.4, .22, puntas=.6), carta(170, 6, .02, .45, 2.2, .25, puntas=.7), carta(90, 5, .03, .6, 2.0, .35), carta(26, 3, .05, .6, 1.6, .5), carta(300, 0, .01, .12, 2.2, .2)]
for i, c in enumerate(L): out[0:H, i * W:(i + 1) * W] = c
for i, c in enumerate(R): out[H:, i * W:(i + 1) * W] = c
cv2.imwrite(sys.argv[1], out[..., [2, 1, 0, 3]]); print('cobertura media', [round(float(c[..., 3].mean() / 255), 2) for c in L + R])
