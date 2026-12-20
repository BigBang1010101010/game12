"""Genera todas las texturas de la demo por codigo (nada descargado).
Uso: python tools/texturas.py demo/texturas"""
import sys, numpy as np, cv2
OUT = sys.argv[1]; rng = np.random.default_rng(7); C = 512

def ruido(h, w, esc, oct=4, semilla=0):
    r = np.random.default_rng(semilla); t = np.zeros((h, w), np.float32); a = 1; s = 0
    for i in range(oct):
        n = max(2, int(esc * 2 ** i)); g = r.random((n, n)).astype(np.float32)
        g = np.pad(g, 1, mode='wrap')
        u = cv2.resize(g, None, fx=w / n, fy=h / n, interpolation=cv2.INTER_CUBIC)
        m = (int(round(h / n)), int(round(w / n))); u = u[m[0]:m[0] + h, m[1]:m[1] + w]
        u = cv2.resize(u, (w, h)); t += a * u; s += a; a *= .5
    return t / s

def rgb(*c): return np.array(c[::-1], np.float32)            # BGR interno

def ladrillo(h=C, w=C, base=(142, 72, 56), filas=32, cols=8, varia=26, junta=(176, 162, 146), semilla=1, negro=0.0):
    """Aparejo flamenco simplificado, repetible en los bordes."""
    r = np.random.default_rng(semilla); S = 2; H, W = h * S, w * S
    im = np.zeros((H, W, 3), np.float32) + rgb(*junta); fh = H / filas
    alt = np.zeros((H, W), np.float32)
    for f in range(filas):
        bw = W / cols; off = (f % 2) * bw / 2
        for c in range(-1, cols + 1):
            for x0, ancho in ((c * bw + off, bw * .66), (c * bw + off + bw * .67, bw * .33)):
                col = rgb(*base) + r.normal(0, varia * .55) + r.normal(0, 5, 3)
                if r.random() < .07 + negro: col = col * .55
                a, b = int(f * fh + 2), int((f + 1) * fh - 1); l, d = int(x0 + 2), int(x0 + ancho - 1)
                if d <= 0 or l >= W: continue
                im[a:b, max(l, 0):min(d, W)] = col; alt[a:b, max(l, 0):min(d, W)] = 1
    n = ruido(H, W, 40, 4, semilla + 5)[..., None]; im *= .84 + .32 * n
    n2 = ruido(H, W, 4, 3, semilla + 9)[..., None]; im *= .88 + .24 * n2
    return cv2.resize(np.clip(im, 0, 255), (w, h), interpolation=cv2.INTER_AREA), cv2.resize(alt, (w, h), interpolation=cv2.INTER_AREA)

def piedra(h=C, w=C, base=(186, 178, 162), filas=8, varia=9, semilla=2, rugosa=.12, junta=.72):
    r = np.random.default_rng(semilla); im = np.zeros((h, w, 3), np.float32); alt = np.ones((h, w), np.float32); fh = h / filas
    for f in range(filas):
        cols = 4 if f % 2 else 3; xs = np.linspace(0, w, cols + 1).astype(int)
        for c in range(cols):
            a, b = int(f * fh), int((f + 1) * fh); im[a:b, xs[c]:xs[c + 1]] = rgb(*base) + r.normal(0, varia) + r.normal(0, 2, 3)
            im[a:a + 2, xs[c]:xs[c + 1]] *= junta; im[a:b, xs[c]:xs[c] + 2] *= junta; alt[a:a + 2, xs[c]:xs[c + 1]] = 0; alt[a:b, xs[c]:xs[c] + 2] = 0
    im *= (1 - rugosa) + 2 * rugosa * ruido(h, w, 30, 5, semilla + 3)[..., None]; im *= .93 + .14 * ruido(h, w, 3, 3, semilla + 4)[..., None]
    return np.clip(im, 0, 255), alt

def tablas(h=C, w=C, base=(206, 200, 186), n=16, semilla=3):
    im = np.zeros((h, w, 3), np.float32) + rgb(*base); fh = h // n
    for i in range(n):
        y = i * fh; g = np.linspace(1.03, .95, fh)[:, None, None]; im[y:y + fh] *= g; im[y + fh - 3:y + fh] *= .62
    im *= .95 + .1 * ruido(h, w, 20, 3, semilla)[..., None]; return np.clip(im, 0, 255), np.ones((h, w), np.float32)

def rect(im, x0, y0, x1, y1, c, som=0):
    if som: 
        s = im[y0:y1 + som, x0:x1 + som]; s *= .6
    im[y0:y1, x0:x1] = rgb(*c) * (.97 + .06 * rng.random((y1 - y0, x1 - x0, 1)))

def vidrio(w, h, tono=0):
    g = np.linspace(0, 1, h)[:, None, None]; a, b = rgb(96, 112, 122), rgb(36, 42, 48); v = a * (1 - g) + b * g
    v = np.repeat(v, w, 1); d = np.fromfunction(lambda y, x: ((x * .8 + y) % 170 < 46).astype(np.float32), (h, w))[..., None]
    v = v * (1 + .22 * cv2.GaussianBlur(d, (0, 0), 5).reshape(h, w, 1)); return v

def ventana(im, em, x0, y0, x1, y1, cols, filas, marco=(236, 232, 220), g=7, m=3, arco=0, cortina=True, umbral=(206, 198, 180), dintel=True):
    """Ventana de guillotina; arco>0 la hace ojival o de medio punto"""
    w, h = x1 - x0, y1 - y0; mask = np.zeros(im.shape[:2], np.uint8)
    if arco == 0: mask[y0:y1, x0:x1] = 255
    elif arco == 1:                                             # medio punto
        cv2.ellipse(mask, ((x0 + x1) // 2, y0 + w // 2), (w // 2, w // 2), 0, 180, 360, 255, -1); mask[y0 + w // 2:y1, x0:x1] = 255
    else:                                                       # ojival
        a = np.zeros_like(mask); b = np.zeros_like(mask); cv2.circle(a, (x0 + int(w * .1), y0 + int(w * .95)), int(w * .9), 255, -1); cv2.circle(b, (x1 - int(w * .1), y0 + int(w * .95)), int(w * .9), 255, -1)
        mask = cv2.bitwise_and(a, b); mask[y0 + int(w * .95):] = 0; mask[y0 + int(w * .95):y1, x0:x1] = 255
    borde = cv2.dilate(mask, np.ones((25, 25), np.uint8)) if arco else None
    if arco:
        anillo = (borde > 0) & (mask == 0); anillo[y0 + w:, :] = False; im[anillo] = im[anillo] * .25 + rgb(*umbral) * .75
    elif dintel:
        pts = np.array([[x0 - 14, y0 - 3], [x1 + 14, y0 - 3], [x1 + 26, y0 - 40], [x0 - 26, y0 - 40]]); cv2.fillPoly(im, [pts], tuple(float(v) for v in rgb(*umbral))); cx = (x0 + x1) // 2
        cv2.fillPoly(im, [np.array([[cx - 8, y0 - 3], [cx + 8, y0 - 3], [cx + 13, y0 - 46], [cx - 13, y0 - 46]])], tuple(float(v) * 1.06 for v in rgb(*umbral)))
    sel = mask > 0; som = cv2.GaussianBlur(cv2.dilate(mask, np.ones((9, 9), np.uint8)), (0, 0), 5).astype(np.float32)[..., None] / 255; im *= 1 - .35 * som
    im[sel] = rgb(*marco); er = cv2.erode(mask, np.ones((2 * g + 1, 2 * g + 1), np.uint8)); v = vidrio(w, h); cap = np.zeros_like(im); cap[y0:y1, x0:x1] = v
    if cortina:
        k = int(h * .3); cap[y0:y0 + k, x0:x1] = cap[y0:y0 + k, x0:x1] * .45 + rgb(214, 206, 186) * .42
    im[er > 0] = cap[er > 0]; e = np.zeros_like(im); gl = np.linspace(1.05, .55, h)[:, None, None]; e[y0:y1, x0:x1] = rgb(255, 196, 112) * gl; em[er > 0] = e[er > 0]
    def barra(a, b, c, d):
        r = np.zeros_like(mask); r[b:d, a:c] = 255; r = cv2.bitwise_and(r, mask) > 0; im[r] = rgb(*marco) * .97; em[r] = 0
    for i in range(1, cols): x = x0 + w * i // cols; barra(x - m // 2 - 1, y0, x + m // 2 + 1, y1)
    for j in range(1, filas): y = y0 + h * j // filas; gr = m if j != filas // 2 else m * 2 + 2; barra(x0, y - gr // 2 - 1, x1, y + gr // 2 + 1)
    s = im[y0 + g:y0 + g + 16]; s[:, x0 + g:x1 - g] *= .6                                         # sombra interior
    rect(im, x0 - 16, y1, x1 + 16, y1 + 15, umbral); im[y1 + 15:y1 + 24, x0 - 14:x1 + 14] *= .62

def puerta(im, em, marco=(232, 228, 216), hoja=(58, 30, 28), umbral=(200, 192, 176), doble=True):
    x0, x1, y0 = 136, 376, 130
    rect(im, x0 - 34, y0 - 36, x1 + 34, C, marco, 6); rect(im, x0 - 50, y0 - 58, x1 + 50, y0 - 34, marco); im[y0 - 34:y0 - 26, x0 - 34:x1 + 34] *= .6
    v = vidrio(x1 - x0, 62); im[y0 - 14:y0 + 48, x0:x1] = v; em[y0 - 14:y0 + 48, x0:x1] = rgb(255, 200, 120)
    for i in range(1, 6): x = x0 + (x1 - x0) * i // 6; im[y0 - 14:y0 + 48, x - 2:x + 2] = rgb(*marco); em[y0 - 14:y0 + 48, x - 2:x + 2] = 0
    rect(im, x0, y0 + 58, x1, C - 14, hoja); mitad = [(x0, (x0 + x1) // 2), ((x0 + x1) // 2, x1)] if doble else [(x0, x1)]
    for a, b in mitad:
        im[y0 + 58:C - 14, b - 2:b + 1] *= .4
        for p, q in ((y0 + 74, y0 + 180), (y0 + 196, C - 32)):
            im[p:q, a + 16:b - 16] *= 1.35; im[p:p + 5, a + 16:b - 16] *= .45; im[p:q, a + 16:a + 20] *= .5; im[q - 4:q, a + 16:b - 16] *= 1.3
    for a in (-10, 8): cv2.circle(im, ((x0 + x1) // 2 + a, y0 + 200), 5, (70., 150., 190.), -1)
    rect(im, x0 - 44, C - 14, x1 + 44, C, umbral)

def celda(fn, *a, **k):
    im, alt = fn(*a, **k); return im.copy(), np.zeros((C, C, 3), np.float32), alt.copy()

cel = []
L = dict(base=(140, 70, 55), semilla=1)
def lad(**k): d = dict(L); d.update(k); return celda(ladrillo, **d)
c = lad(); ventana(c[0], c[1], 156, 110, 356, 420, 4, 6); cel.append(c)                                          # 0 georgiana
cel.append(lad())                                                                                               # 1 ladrillo liso
c = lad(); puerta(c[0], c[1]); cel.append(c)                                                                    # 2 puerta
c = lad(); ventana(c[0], c[1], 148, 70, 364, 440, 4, 8, arco=1); cel.append(c)                                   # 3 medio punto
G = dict(base=(188, 184, 172), filas=8, semilla=12)
c = celda(piedra, **G); ventana(c[0], c[1], 160, 90, 352, 420, 4, 6, umbral=(206, 202, 190)); cel.append(c)      # 4 granito ventana
cel.append(celda(piedra, **G))                                                                                  # 5 granito liso
c = celda(piedra, **G); puerta(c[0], c[1], hoja=(66, 30, 30)); cel.append(c)                                     # 6 granito puerta
K = dict(base=(172, 166, 156), filas=4, semilla=21, varia=4, rugosa=.1)
c = celda(piedra, **K); ventana(c[0], c[1], 20, 130, 492, 400, 5, 2, marco=(62, 60, 58), g=6, m=5, cortina=False, dintel=False, umbral=(160, 154, 146)); cel.append(c)   # 7 concreto
cel.append(celda(piedra, **K))                                                                                  # 8 concreto liso
g = lad(base=(134, 62, 48), semilla=31, negro=.03); b = g[0]
for y in (40, 470): b[y:y + 14] = b[y:y + 14] * .35 + rgb(60, 48, 44) * .3
ventana(b, g[1], 150, 40, 362, 450, 2, 5, marco=(118, 92, 70), g=9, m=7, arco=2, cortina=False, umbral=(196, 176, 146)); cel.append(g)   # 9 gotica
g = lad(base=(134, 62, 48), semilla=31, negro=.03); b = g[0]
for y in (40, 226, 470): b[y:y + 14] = b[y:y + 14] * .35 + rgb(60, 48, 44) * .3
for i in range(8):
    x = 32 + i * 64; cv2.fillPoly(b, [np.array([[x, 250], [x + 26, 284], [x, 318], [x - 26, 284]])], (70., 92., 120.)); cv2.fillPoly(b, [np.array([[x, 264], [x + 15, 284], [x, 304], [x - 15, 284]])], (40., 48., 88.))
cel.append(g)                                                                                                   # 10 gotica adornada
A = dict(base=(176, 136, 108), filas=10, semilla=41, varia=13, rugosa=.2)
c = celda(piedra, **A); ventana(c[0], c[1], 150, 110, 362, 430, 2, 4, marco=(70, 46, 38), arco=1, umbral=(112, 66, 50), cortina=False); cel.append(c)  # 11 arenisca
a = celda(piedra, **A)
for j in range(2):
    for i in range(16):
        if (i + j) % 2: a[0][40 + j * 32:72 + j * 32, i * 32:i * 32 + 32] = a[0][40 + j * 32:72 + j * 32, i * 32:i * 32 + 32] * .3 + rgb(112, 64, 50) * .68
cel.append(a)                                                                                                   # 12 arenisca con ajedrez
c = celda(tablas); ventana(c[0], c[1], 168, 110, 344, 400, 2, 4, umbral=(236, 232, 222), dintel=False); rect(c[0], 120, 106, 158, 404, (52, 62, 56), 4); rect(c[0], 354, 106, 392, 404, (52, 62, 56), 4); cel.append(c)  # 13 casa
cel.append(celda(tablas))                                                                                       # 14 tablas lisas
c = lad(base=(150, 84, 66), semilla=51); ventana(c[0], c[1], 110, 50, 402, 470, 4, 6, umbral=(206, 198, 180), g=10, m=5); cel.append(c)   # 15 ventanal

# --- atlas con margen para evitar sangrado
N = 4; M = 8; P = C
def empaca(ims):
    A = np.zeros((N * P, N * P, 3), np.float32)
    for i, im in enumerate(ims):
        t = cv2.resize(im, (P - 2 * M, P - 2 * M), interpolation=cv2.INTER_AREA); t = cv2.copyMakeBorder(t, M, M, M, M, cv2.BORDER_REPLICATE)
        y, x = divmod(i, N); A[y * P:y * P + P, x * P:x * P + P] = t
    return np.clip(A, 0, 255)
def normal(alt, f):
    gx = cv2.Sobel(alt, cv2.CV_32F, 1, 0, ksize=3) * f; gy = cv2.Sobel(alt, cv2.CV_32F, 0, 1, ksize=3) * f
    n = np.dstack([-gx, gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return (n * .5 + .5) * 255
alb = empaca([c[0] for c in cel]); em = empaca([c[1] for c in cel])
cv2.imwrite(f'{OUT}/fachadas.png', alb); cv2.imwrite(f'{OUT}/fachadas_luz.png', cv2.resize(em, (1024, 1024), interpolation=cv2.INTER_AREA))
gris = cv2.GaussianBlur(cv2.cvtColor(alb.astype(np.uint8), cv2.COLOR_BGR2GRAY).astype(np.float32) / 255, (0, 0), .8)
n = normal(gris, 1.6); cv2.imwrite(f'{OUT}/fachadas_normal.png', cv2.cvtColor(n.astype(np.float32), cv2.COLOR_RGB2BGR))

def guarda(nom, im): cv2.imwrite(f'{OUT}/{nom}.png', np.clip(im, 0, 255))
T = 1024
# pasto de otono con hojas
def pasto(seco):
    im = np.zeros((T, T, 3), np.float32); n = ruido(T, T, 6, 5, 61)[..., None]; im[:] = rgb(84, 98, 44) * (1 - n) + rgb(128, 128, 62) * n
    fino = np.random.default_rng(5).normal(0, 1, (T, T)).astype(np.float32); im *= (1 + .5 * cv2.GaussianBlur(fino, (0, 0), 1.1, sigmaY=2.6))[..., None] * .95
    r = np.random.default_rng(8); pal = [(176, 92, 30), (196, 134, 40), (140, 58, 28), (168, 120, 60), (120, 78, 38)]
    for _ in range(seco):
        x, y = r.integers(0, T, 2); s = r.uniform(3, 7); c = rgb(*pal[r.integers(5)]) * r.uniform(.7, 1.15); a = r.uniform(0, 180)
        for dx in (-T, 0, T):
            for dy in (-T, 0, T):
                if -20 < x + dx < T + 20 and -20 < y + dy < T + 20:
                    cv2.ellipse(im, (int(x + dx + 2), int(y + dy + 2)), (int(s), int(s * .55)), a, 0, 360, tuple(float(v) for v in c * .4), -1, cv2.LINE_AA); cv2.ellipse(im, (int(x + dx), int(y + dy)), (int(s), int(s * .55)), a, 0, 360, tuple(float(v) for v in c), -1, cv2.LINE_AA)
    return im
guarda('pasto', pasto(900))
l, _ = ladrillo(T, T, base=(134, 78, 64), filas=32, cols=8, varia=24, junta=(120, 108, 96), semilla=71); guarda('adoquin', l * .95)
im = np.zeros((T, T, 3), np.float32) + rgb(146, 138, 126); g = np.random.default_rng(3).normal(0, 1, (T, T)).astype(np.float32)
guarda('grava', im * (.8 + .4 * ruido(T, T, 8, 5, 81)[..., None]) * (1 + .16 * cv2.GaussianBlur(g, (0, 0), 1.2) * 2)[..., None])
guarda('asfalto', (np.zeros((T, T, 3), np.float32) + rgb(74, 74, 76)) * (.8 + .4 * ruido(T, T, 8, 5, 91)[..., None]) * (1 + .2 * g)[..., None])
# pizarra de techo
im = np.zeros((512, 512, 3), np.float32); r = np.random.default_rng(4)
for f in range(16):
    off = (f % 2) * 16
    for k in range(-1, 17):
        v = rgb(78, 82, 88) * r.uniform(.72, 1.18) + r.normal(0, 4, 3); y = f * 32; x = k * 32 + off; im[y:y + 32, max(0, x):max(0, x + 32)] = v; im[y + 28:y + 32, max(0, x):max(0, x + 32)] *= .5; im[y:y + 32, max(0, x):max(0, x + 2)] *= .65
guarda('pizarra', im * (.9 + .2 * ruido(512, 512, 30, 3, 5)[..., None]))
# madera, piso, yeso, tela
def madera(h, w, base, n, semilla, vert=True):
    r = np.random.default_rng(semilla); im = np.zeros((h, w, 3), np.float32)
    for i in range(n):
        a, b = w * i // n, w * (i + 1) // n; c = rgb(*base) * r.uniform(.84, 1.14); v = ruido(h, 64, 3, 3, semilla + i)[:, :]; v = cv2.resize(v, (b - a, h)); f = np.sin((np.arange(b - a)[None] * .35 + v * 9 + r.uniform(0, 9)) * 1.0) * .5 + .5
        im[:, a:b] = c * (.8 + .22 * f[..., None] + .16 * cv2.resize(r.random((h // 12, (b - a) // 2 + 1)).astype(np.float32), (b - a, h))[..., None]); im[:, a:a + 2] *= .5
        for y in r.integers(0, h, 2): im[y:y + 2, a:b] *= .5
    return im if vert else np.rot90(im).copy()
guarda('piso', madera(T, T, (140, 92, 56), 12, 100)); guarda('roble', madera(512, 512, (102, 62, 38), 4, 200)); guarda('roble_claro', madera(512, 512, (176, 130, 84), 4, 300))
guarda('yeso', (np.zeros((512, 512, 3), np.float32) + rgb(226, 216, 196)) * (.95 + .1 * ruido(512, 512, 20, 5, 7)[..., None]))
guarda('tela', (np.zeros((256, 256, 3), np.float32) + rgb(128, 24, 36)) * (.86 + .2 * np.random.default_rng(1).random((256, 256, 1))))
m, _ = piedra(512, 512, (206, 200, 190), 4, 5, 33, .1, .86); guarda('losa', m)
# hojas (con transparencia) para arboles: racimos
def racimo(pal, sem, n=170):
    r = np.random.default_rng(sem); S = 1024; im = np.zeros((S, S, 4), np.float32)
    for k in range(n):
        a = r.uniform(0, 2 * np.pi); d = r.random() ** .6 * S * .40; x, y = S / 2 + np.cos(a) * d, S / 2 + np.sin(a) * d; s = r.uniform(46, 78); t = r.uniform(0, 2 * np.pi); c = rgb(*pal[r.integers(len(pal))]) * r.uniform(.62, 1.15) * (.7 + .3 * k / n)
        p = []
        for j in range(22):
            u = j / 22 * 2 * np.pi; rad = s * (.5 + .22 * np.cos(5 * u) + .18 * np.cos(u)); p.append([x + rad * np.cos(u + t), y + rad * np.sin(u + t)])
        cv2.fillPoly(im, [np.array(p, np.int32)], (*[float(v) for v in c], 255.), cv2.LINE_AA); cv2.line(im, (int(x), int(y)), (int(x + s * .7 * np.cos(t)), int(y + s * .7 * np.sin(t))), (*[float(v) * .7 for v in c], 255.), 3, cv2.LINE_AA)
    al = im[..., 3:4] > 40; c = im[..., :3]; b = cv2.blur(c, (61, 61)) / np.maximum(cv2.blur(al.astype(np.float32), (61, 61))[..., None], .02); c = np.where(al, c, b)
    return cv2.resize(np.dstack([c, im[..., 3]]), (512, 512), interpolation=cv2.INTER_AREA)
h = np.hstack([racimo([(208, 148, 46), (222, 170, 62), (190, 120, 36)], 1), racimo([(190, 78, 34), (172, 52, 30), (206, 104, 40)], 2), racimo([(110, 118, 46), (140, 136, 54), (168, 146, 58)], 3), racimo([(146, 46, 34), (120, 34, 30), (168, 70, 40)], 4)])
cv2.imwrite(f'{OUT}/hojas.png', np.clip(h, 0, 255))
im = np.zeros((256, 256, 3), np.float32) + rgb(88, 74, 62); v = cv2.resize(np.random.default_rng(6).random((8, 64)).astype(np.float32), (256, 256), interpolation=cv2.INTER_CUBIC); guarda('corteza', im * (.55 + .8 * v)[..., None])
print('texturas listas')

# versiones neutras (grises claras) de madera y tela para tenirlas por color en los interiores
import os as _os
for _n, _k in (('roble', .7), ('roble_claro', .6), ('piso', .9), ('tela', 1.0)):
    _d = [a for a in sys.argv[1:] if _os.path.isdir(a)][0] if any(_os.path.isdir(a) for a in sys.argv[1:]) else 'demo/texturas'
    _x = cv2.imread(f'{_d}/{_n}.png').astype(np.float32).mean(2); _x = _x / _x.mean(); _x = 1 + (_x - 1) * _k * .8
    cv2.imwrite(f'{_d}/{_n}_n.png', np.clip(_x * 208, 0, 255).astype(np.uint8))
