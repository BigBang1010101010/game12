"""Vitrales para el comedor (Annenberg Hall). Diseños inventados al estilo de los
vitrales americanos del siglo XIX: emplomado, bordes, medallón central y vidrio
opalescente con vetas. No copian ningún vitral real."""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

OUT = sys.argv[1]
PALETAS = [
    [(32, 58, 140), (150, 28, 40), (210, 160, 60), (60, 120, 70), (230, 215, 170)],
    [(120, 30, 60), (40, 70, 130), (200, 130, 40), (90, 140, 120), (235, 220, 185)],
    [(40, 90, 70), (170, 120, 40), (110, 40, 40), (70, 90, 160), (225, 210, 175)],
    [(80, 50, 120), (190, 150, 70), (40, 110, 140), (160, 60, 40), (235, 225, 195)],
    [(150, 70, 30), (40, 60, 110), (200, 180, 120), (70, 110, 60), (240, 230, 200)],
    [(30, 80, 130), (170, 40, 60), (220, 190, 90), (100, 70, 120), (230, 220, 190)],
]

def lanceta(w, h, arco):
    """mascara de una ventana con punta gotica"""
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    d.rectangle([0, arco, w - 1, h - 1], fill=255)
    r = w * 0.95
    for y in range(arco + 1):
        for x in range(w):
            # dos arcos que se cruzan en el centro
            dl = math.hypot(x - (w - r), y - arco)
            dr = math.hypot(x - r, y - arco)
            if dl <= r and dr <= r:
                m.putpixel((x, y), 255)
    return m

def vidrio(rng, base, w, h, vetas=True):
    a = np.zeros((h, w, 3), np.float32)
    a[:] = base
    if vetas:
        # vetas del vidrio opalescente
        y = np.arange(h)[:, None]
        x = np.arange(w)[None, :]
        f = rng.uniform(0.01, 0.04)
        ang = rng.uniform(0, math.pi)
        v = np.sin((x * math.cos(ang) + y * math.sin(ang)) * f + np.sin(y * 0.05) * 2) * 0.5 + 0.5
        a *= (0.75 + 0.45 * v)[..., None]
    return np.clip(a, 0, 255)

def ventana(i, w=256, h=1024):
    rng = np.random.default_rng(i)
    pal = PALETAS[i % len(PALETAS)]
    arco = int(w * 0.85)
    img = np.zeros((h, w, 3), np.float32)
    # cuadricula irregular de piezas
    filas = 14
    lineas = Image.new("L", (w, h), 0)
    dl = ImageDraw.Draw(lineas)
    piezas = Image.new("RGB", (w, h))
    dp = ImageDraw.Draw(piezas)
    ys = sorted([0, h] + [int(h * (k + rng.uniform(-0.25, 0.25)) / filas) for k in range(1, filas)])
    for r in range(len(ys) - 1):
        n = int(rng.integers(2, 4))
        xs = sorted([0, w] + [int(w * (k + rng.uniform(-0.2, 0.2)) / n) for k in range(1, n)])
        for c in range(len(xs) - 1):
            col = pal[int(rng.integers(0, 2)) if rng.random() < 0.5 else 4]
            col = tuple(int(v * rng.uniform(0.8, 1.1)) for v in col)
            dp.rectangle([xs[c], ys[r], xs[c + 1], ys[r + 1]], fill=col)
            dl.rectangle([xs[c], ys[r], xs[c + 1], ys[r + 1]], outline=255, width=3)
    # borde
    b = 22
    dp.rectangle([0, 0, w, h], outline=pal[1], width=b)
    for y in range(0, h, 40):
        dp.ellipse([b // 2 - 6, y, b // 2 + 6, y + 12], fill=pal[2])
        dp.ellipse([w - b // 2 - 6, y, w - b // 2 + 6, y + 12], fill=pal[2])
    dl.rectangle([b, b, w - b, h - b], outline=255, width=4)
    # medallon con una figura sencilla (sin rasgos, solo silueta)
    cy = int(h * 0.48)
    R = int(w * 0.38)
    dp.ellipse([w // 2 - R, cy - R, w // 2 + R, cy + R], fill=pal[0])
    dp.ellipse([w // 2 - R + 10, cy - R + 10, w // 2 + R - 10, cy + R - 10], fill=pal[4])
    dl.ellipse([w // 2 - R, cy - R, w // 2 + R, cy + R], outline=255, width=5)
    dl.ellipse([w // 2 - R + 10, cy - R + 10, w // 2 + R - 10, cy + R - 10], outline=255, width=4)
    hc = (w // 2, cy - R // 2)
    dp.ellipse([hc[0] - 18, hc[1] - 18, hc[0] + 18, hc[1] + 18], fill=(225, 190, 160))
    dl.ellipse([hc[0] - 18, hc[1] - 18, hc[0] + 18, hc[1] + 18], outline=255, width=3)
    tun = [(w // 2 - 22, cy - R // 2 + 20), (w // 2 + 22, cy - R // 2 + 20), (w // 2 + 50, cy + R - 18), (w // 2 - 50, cy + R - 18)]
    dp.polygon(tun, fill=pal[int(rng.integers(0, 4))])
    dl.polygon(tun, outline=255, width=3)
    # aureola de laurel / estrellas arriba
    for k in range(5):
        a = math.pi * (0.15 + 0.7 * k / 4)
        x, y = w // 2 + math.cos(a) * w * 0.3, arco * 0.9 - math.sin(a) * w * 0.25 + 60
        dp.regular_polygon((x, y, 12), 5, fill=pal[2])
        dl.regular_polygon((x, y, 12), 5, outline=255, width=2)
    # banda con letras (solo trazos, ilegibles a proposito)
    by = int(h * 0.78)
    dp.rectangle([b + 8, by, w - b - 8, by + 46], fill=pal[4])
    for k in range(9):
        x = b + 20 + k * (w - 2 * b - 40) / 9
        dp.rectangle([x, by + 14, x + 12, by + 32], fill=(70, 50, 40))
    dl.rectangle([b + 8, by, w - b - 8, by + 46], outline=255, width=3)
    a = np.array(piezas, np.float32)
    # variacion dentro de cada pieza
    ruido = rng.normal(1, 0.06, (h // 8, w // 8)).astype(np.float32)
    ruido = np.array(Image.fromarray(((ruido - 0.8) * 600).clip(0, 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 600 + 0.8
    vet = vidrio(rng, (1, 1, 1), w, h)
    a = a * ruido[..., None] * vet
    plomo = np.array(lineas.filter(ImageFilter.GaussianBlur(0.6)), np.float32) / 255
    a = a * (1 - plomo[..., None]) + np.array([30, 26, 24]) * plomo[..., None]
    m = np.array(lanceta(w, h, arco), np.uint8)
    out = np.dstack([np.clip(a, 0, 255).astype(np.uint8), m])
    Image.fromarray(out, "RGBA").save(f"{OUT}/vitral_{i}.png")

for i in range(6):
    ventana(i)
print("listo")
