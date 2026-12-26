"""Dibuja la papelería y los íconos de la demo "Un día": la hoja amarilla, los trazos de lápiz y los íconos de las puertas.
Uso: python tools/undia_arte.py demo/interfaz/hora"""
import sys, os, math, numpy as np, cairocffi as cairo, cv2
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); R = np.random.default_rng(4)

# ---------------------------------------------------------------- la hoja: el revés de una orden de trabajo
W, H = 900, 1180
def nube(w, h, esc, sem):
    r = np.random.default_rng(sem); a = np.zeros((h, w), np.float32); p = 1.0
    for e in esc: a += cv2.resize(r.standard_normal((max(2, h // e), max(2, w // e))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC) * p; p *= .6
    return a / a.std()
base = np.array([246, 226, 148], np.float32)[None, None] * np.ones((H, W, 3), np.float32)
base += nube(W, H, (220, 90), 1)[..., None] * np.array([4, 5, 8]) + nube(W, H, (3, 1), 2)[..., None] * np.array([2.2, 2.2, 2.6])
fib = cv2.GaussianBlur(R.standard_normal((H, W)).astype(np.float32), (1, 9), 0); base += (fib / fib.std())[..., None] * 1.5
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
for cx, an, f in ((W * .5, 7, 9), ): base -= (np.exp(-((xx - cx - 6 * np.sin(yy / 160)) / an) ** 2) * f)[..., None]                      # doblez vertical
base += (np.exp(-((yy - H * .52) / 6) ** 2) * 9 - np.exp(-((yy - H * .52 - 9) / 7) ** 2) * 12)[..., None]
d = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)); base -= (np.exp(-d / 40) * 13)[..., None]
s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(s)
# lo impreso se transparenta desde el otro lado: por eso va al revés y muy tenue
c.save(); c.translate(W, 0); c.scale(-1, 1); c.set_source_rgba(.24, .33, .52, .20); c.select_font_face('DejaVu Sans', cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD); c.set_font_size(40); c.move_to(86, 96); c.show_text('ORDEN DE TRABAJO')
c.set_font_size(19)
for i, t in enumerate(('Edificio', 'Piso', 'Qué se descompuso', 'Material', 'Turno')): c.move_to(86, 170 + i * 62); c.show_text(t)
c.set_line_width(2)
for i in range(5): c.move_to(86, 182 + i * 62); c.line_to(W - 90, 182 + i * 62); c.stroke()
c.rectangle(86, 520, W - 176, 470); c.stroke()
for i in range(7): c.move_to(86, 580 + i * 58); c.line_to(W - 90, 580 + i * 58)
c.set_source_rgba(.24, .33, .52, .10); c.stroke(); c.restore()
for x in (W * .5 - 118, W * .5 + 118): c.arc(x, 34, 12, 0, 7); c.set_operator(cairo.OPERATOR_CLEAR); c.fill(); c.set_operator(cairo.OPERATOR_OVER)
im = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(H, W, 4).astype(np.float32); a = im[..., 3:] / 255
rgb = base * (1 - a) + im[..., 2::-1] * 1.0
# orilla: tres lados cortados y el de arriba arrancado del block
alfa = np.ones((H, W), np.float32); borde = 7 + 3.5 * np.cumsum(R.standard_normal(W) * .35); borde = 9 + 5 * np.sin(np.arange(W) / 23) + R.uniform(-3, 3, W) + cv2.GaussianBlur(R.standard_normal((1, W)).astype(np.float32), (41, 1), 0)[0] * 30
alfa *= np.clip((yy - borde[None]) / 1.5, 0, 1)
for x in (W * .5 - 118, W * .5 + 118): alfa *= np.clip((np.hypot(xx - x, yy - 36) - 12) / 1.5, 0, 1)
alfa *= np.clip(np.minimum(np.minimum(xx, W - 1 - xx), H - 1 - yy) / 1.5, 0, 1)
fin = np.dstack([np.clip(rgb[..., ::-1], 0, 255), alfa * 255]).astype(np.uint8); cv2.imwrite(f'{OUT}/hoja.png', fin)

# ---------------------------------------------------------------- trazos de lápiz: círculo y tachón
def lapiz(nombre, w, h, puntos, g=9):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); c = cairo.Context(s); c.set_line_cap(cairo.LINE_CAP_ROUND)
    for k in range(len(puntos) - 1):
        (x0, y0), (x1, y1) = puntos[k], puntos[k + 1]; c.set_line_width(g * (1 + .25 * math.sin(k * .21))); c.set_source_rgba(1, 1, 1, .92); c.move_to(x0, y0); c.line_to(x1, y1); c.stroke()
    im = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(h, w, 4).copy(); gr = np.clip(.72 + .34 * nube(w, h, (2, 1), 3), 0, 1); im[..., 3] = (im[..., 3] * gr).astype(np.uint8); im[..., :3] = 255; cv2.imwrite(f'{OUT}/{nombre}.png', im)
lapiz('circulo', 512, 200, [(256 + (228 + 9 * math.sin(a * 2.3)) * math.cos(a - 1.9), 100 + (78 + 7 * math.sin(a * 1.7)) * math.sin(a - 1.9) + a * 1.6) for a in np.linspace(0, 6.9, 140)], 8)
lapiz('tacha', 512, 120, [(20 + t * 470, 62 + 9 * math.sin(t * 5) - 10 * t) for t in np.linspace(0, 1, 60)] + [(490 - t * 450, 50 + 16 * t + 5 * math.sin(t * 9)) for t in np.linspace(0, 1, 60)], 10)

# ---------------------------------------------------------------- íconos: trazo grueso, blanco, 128 x 128
N = 128
def icono(n, f):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N * 2, N * 2); c = cairo.Context(s); c.scale(2, 2); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_source_rgb(1, 1, 1); c.set_line_width(8); f(c)
    im = np.frombuffer(bytes(s.get_data()), np.uint8).reshape(N * 2, N * 2, 4).copy(); im = cv2.resize(im, (N, N), interpolation=cv2.INTER_AREA); im[..., :3] = 255; cv2.imwrite(f'{OUT}/i_{n}.png', im)
def L(c, *p):
    c.move_to(*p[0])
    for q in p[1:]: c.line_to(*q)
    c.stroke()
def O(c, x, y, r, lleno=False): c.arc(x, y, r, 0, 7); c.fill() if lleno else c.stroke()
def E(c, x, y, rx, ry, a=0, lleno=False): c.save(); c.translate(x, y); c.rotate(a); c.scale(rx, ry); c.arc(0, 0, 1, 0, 7); c.restore(); c.fill() if lleno else c.stroke()
def B(c, x, y, w, h, r=8, lleno=False):
    c.new_sub_path(); c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2); c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.close_path(); c.fill() if lleno else c.stroke()
def basquet(c): O(c, 64, 64, 42); L(c, (64, 22), (64, 106)); L(c, (22, 64), (106, 64)); c.arc(18, 64, 34, -.9, .9); c.stroke(); c.arc(110, 64, 34, math.pi - .9, math.pi + .9); c.stroke()
def disco(c): E(c, 72, 58, 44, 18, -.32); E(c, 72, 56, 22, 7, -.32); L(c, (14, 86), (36, 78)); L(c, (22, 104), (52, 93))
def robot(c): B(c, 30, 44, 68, 46, 10); O(c, 50, 66, 6, True); O(c, 78, 66, 6, True); L(c, (64, 44), (64, 26)); O(c, 64, 22, 6, True); L(c, (44, 104), (44, 92)); L(c, (84, 104), (84, 92)); L(c, (20, 60), (20, 76)); L(c, (108, 60), (108, 76))
def puente(c): L(c, (12, 88), (116, 88)); L(c, (24, 88), (44, 48), (64, 88), (84, 48), (104, 88)); L(c, (44, 48), (84, 48)); L(c, (12, 104), (30, 104)); L(c, (98, 104), (116, 104))
def guardia(c):
    c.move_to(64, 104); c.curve_to(8, 66, 20, 24, 48, 28); c.curve_to(58, 30, 64, 40, 64, 44); c.curve_to(64, 40, 70, 30, 80, 28); c.curve_to(108, 24, 120, 66, 64, 104); c.stroke(); L(c, (64, 54), (64, 80)); L(c, (51, 67), (77, 67))
def juicio(c): c.save(); c.translate(54, 50); c.rotate(-.75); B(c, -26, -15, 52, 30, 6, True); c.restore(); L(c, (66, 62), (104, 98)); L(c, (18, 106), (70, 106)); L(c, (28, 94), (60, 94))
def micro(c): B(c, 48, 16, 32, 56, 16, True); c.arc(64, 56, 32, 0, math.pi); c.stroke(); L(c, (64, 88), (64, 108)); L(c, (44, 110), (84, 110))
def tramoya(c): L(c, (16, 22), (112, 22)); [(c.move_to(64 - s * 46, 24), c.curve_to(64 - s * 40, 60, 64 - s * 44, 80, 64 - s * 46, 104), c.stroke(), c.move_to(64 - s * 8, 24), c.curve_to(64 - s * 12, 58, 64 - s * 30, 70, 64 - s * 44, 72), c.stroke()) for s in (1, -1)]; L(c, (16, 108), (112, 108))
def radio(c): O(c, 58, 66, 42); O(c, 58, 66, 14); O(c, 58, 66, 4, True); L(c, (108, 20), (104, 58), (84, 76))
def remo(c): c.move_to(12, 74); c.curve_to(36, 96, 92, 96, 116, 74); c.close_path(); c.stroke(); L(c, (36, 34), (82, 96)); L(c, (92, 34), (46, 96)); E(c, 32, 28, 11, 6, .9, True); E(c, 96, 28, 11, 6, -.9, True)
def casa(c): L(c, (18, 62), (64, 24), (110, 62)); L(c, (30, 56), (30, 104), (98, 104), (98, 56)); L(c, (64, 104), (64, 80))
def hoja(c): L(c, (34, 18), (80, 18), (98, 38), (98, 110), (34, 110), (34, 18)); L(c, (50, 52), (82, 52)); L(c, (50, 70), (82, 70)); L(c, (50, 88), (68, 88))
def libreta(c): B(c, 30, 16, 72, 96, 8); L(c, (50, 16), (50, 112)); [L(c, (22, y), (38, y)) for y in (34, 54, 74, 94)]; L(c, (64, 42), (86, 42)); L(c, (64, 60), (86, 60))
def camara(c): B(c, 16, 38, 96, 66, 10); L(c, (44, 38), (52, 24), (76, 24), (84, 38)); O(c, 64, 70, 18)
def persona(c): O(c, 64, 40, 20); c.arc(64, 112, 40, math.pi, 2 * math.pi); c.stroke()
def lupa(c): O(c, 54, 54, 34); L(c, (80, 80), (110, 110))
def mano(c): L(c, (46, 70), (46, 30)); L(c, (60, 64), (60, 20)); L(c, (74, 64), (74, 24)); L(c, (88, 68), (88, 36)); c.move_to(46, 70); c.curve_to(30, 58, 24, 66, 34, 80); c.curve_to(46, 104, 54, 112, 70, 112); c.curve_to(92, 112, 90, 90, 88, 66); c.stroke()
def luna(c): c.arc(58, 64, 42, .55, 5.35); c.curve_to(58, 40, 62, 88, 94, 86); c.close_path(); c.stroke()
def pie(c): L(c, (28, 92), (100, 92)); c.move_to(34, 92); c.curve_to(30, 60, 40, 40, 46, 26); c.stroke(); c.move_to(66, 26); c.curve_to(66, 56, 100, 62, 100, 92); c.stroke(); L(c, (56, 54), (68, 48)); L(c, (60, 66), (74, 60))
for n, f in list(globals().items()):
    if n in ('basquet', 'disco', 'robot', 'puente', 'guardia', 'juicio', 'micro', 'tramoya', 'radio', 'remo', 'casa', 'hoja', 'libreta', 'camara', 'persona', 'lupa', 'mano', 'luna', 'pie'): icono(n, f)
print(sorted(os.listdir(OUT)))

# ---------------------------------------------------------------- mancha: la mano que pasa encima de lo recién escrito
w, h = 700, 420; m = np.zeros((h, w), np.float32); r = np.random.default_rng(8)
for k in range(46):
    y = r.uniform(12, h - 12); x = r.uniform(-60, w * .72); L_ = r.uniform(110, 330); g = r.uniform(3, 13); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    m += np.exp(-((yy - y - (xx - x) * .035) / g) ** 2) * np.clip((xx - x) / 40, 0, 1) * np.clip((x + L_ - xx) / 90, 0, 1) * r.uniform(.05, .2)
m = np.clip(m * (.8 + .35 * nube(w, h, (6, 2), 12)), 0, .62); a = np.zeros((h, w, 4), np.uint8); a[..., :3] = (74, 68, 66); a[..., 3] = (m * 255).astype(np.uint8); cv2.imwrite(f'{OUT}/mancha.png', a)
# cinta para pegar
w, h = 220, 64; t = np.zeros((h, w, 4), np.uint8); t[..., :3] = (214, 232, 238); al = np.full((h, w), 150, np.float32) + nube(w, h, (30, 8), 3) * 9
x = np.arange(w); sierra = 5 + 4 * np.abs(((np.arange(h) / 6) % 2) - 1); 
for f in range(h): al[f, :int(sierra[f])] = 0; al[f, w - int(sierra[(f + 5) % h]):] = 0
t[..., 3] = np.clip(al, 0, 255).astype(np.uint8); cv2.imwrite(f'{OUT}/cinta.png', t)
