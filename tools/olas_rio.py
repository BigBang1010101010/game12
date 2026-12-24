"""Olas chicas de un río tranquilo, en mosaico: rojo y verde son la pendiente, azul la altura.
Uso: python tools/olas_rio.py  ->  demo/texturas/olas_rio.png"""
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(12)
fx = np.fft.fftfreq(N) * N
kx, kz = np.meshgrid(fx, fx)
k = np.hypot(kx, kz)
k[0, 0] = 1.0
ang = np.arctan2(kz, kx)
# dos vientos: uno principal y uno cruzado mas debil; de 3 a 60 olas por mosaico
esp = np.zeros_like(k)
for a0, peso, abre in [(0.35, 1.0, 1.6), (1.95, 0.45, 2.4)]:
    esp += peso * np.maximum(np.cos(ang - a0), 0.0) ** abre
amp = esp * k ** -1.75 * np.exp(-((k - 9) / 60.0) ** 2) * (1 - np.exp(-(k / 4.0) ** 4))
amp[0, 0] = 0
fase = np.exp(1j * rng.uniform(0, 2 * np.pi, (N, N))) * rng.rayleigh(1.0, (N, N))
H = amp * fase
h = np.real(np.fft.ifft2(H))
sx = np.real(np.fft.ifft2(H * 1j * kx))
sz = np.real(np.fft.ifft2(H * 1j * kz))
# crestas un poco mas afiladas que los valles
h /= np.abs(h).max()
s = max(np.percentile(np.abs(sx), 99.7), np.percentile(np.abs(sz), 99.7))
im = np.stack([sx / s * 0.5 + 0.5, sz / s * 0.5 + 0.5, h * 0.5 + 0.5], -1)
Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)).save("demo/texturas/olas_rio.png")
print("desviacion", sx.std() / s, sz.std() / s)
