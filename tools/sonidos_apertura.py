"""Sonidos de la apertura: latido, vientre, cajita de musica, casa y destello.
Uso: python tools/sonidos_apertura.py demo/audio"""
import sys, subprocess, numpy as np
from scipy.signal import fftconvolve, butter, sosfilt
OUT = sys.argv[1]; SR = 44100; R = np.random.default_rng(11); T = lambda s: np.arange(int(s * SR)) / SR; ruido = lambda s: R.standard_normal(int(s * SR))
def filt(x, a, b=None, n=2): return sosfilt(butter(n, [a, b] if a and b else (b or a), 'band' if a and b else ('low' if b else 'high'), fs=SR, output='sos'), x)
def sala(x, s=1.4, mez=.25, br=3500):
    n = T(s); ir = np.stack([filt(R.standard_normal(len(n)), None, br) * np.exp(-n * 5 / s) for _ in 'ab']); ir /= np.sqrt((ir ** 2).sum(1, keepdims=True)); x = np.atleast_2d(x); x = np.repeat(x, 2, 0) if len(x) == 1 else x
    w = np.stack([fftconvolve(x[i], ir[i]) for i in (0, 1)]); y = w * mez; y[:, :x.shape[1]] += x * (1 - mez * .5); return y
def guarda(n, x, pico=.8, q=3):
    x = np.atleast_2d(x); x = x / (np.abs(x).max() + 1e-9) * pico; p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', str(len(x)), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{n}.ogg'], stdin=subprocess.PIPE); p.communicate(x.T.astype(np.float32).tobytes())
def ciclo(x, c=.6):
    k = int(c * SR); x = np.atleast_2d(x).copy(); r = np.linspace(0, 1, k); y = x[:, k:].copy(); y[:, -k:] = y[:, -k:] * np.sqrt(1 - r) + x[:, :k] * np.sqrt(r); return y
# latido: 8 s exactos a 75 por minuto = 10 latidos, el ciclo cierra solo
dur = 8.0; t = T(dur); x = np.zeros(len(t))
def golpe(f, d, a):
    tt = T(.35); return np.sin(2 * np.pi * (f + 25 * np.exp(-tt * 40)) * tt) * np.minimum(tt / .006, 1) * np.exp(-tt / d) * a
for k in range(10):
    j = int(k * .8 * SR)
    for off, f, d, a in ((0, 48, .07, 1), (.24, 42, .06, .62)):
        y = golpe(f, d, a); a0 = (j + int(off * SR)) % len(x); m = min(len(y), len(x) - a0); x[a0:a0 + m] += y[:m]; x[:len(y) - m] += y[m:]
x = filt(x, 25, 160) + filt(R.standard_normal(len(t)), 30, 120) * .015
guarda('latido', x, .75)
# vientre: agua tibia y sangre que pasa, todo apagado
t = T(14); w = filt(ruido(14), 40, 260) * (1 + .5 * np.sin(2 * np.pi * t / 7)) + filt(ruido(14), 300, 700) * .18 * (1 + np.sin(2 * np.pi * t / 3.5 + 1)) + np.sin(2 * np.pi * 36 * t) * .25
guarda('vientre', ciclo(sala(w, 2.2, .5, 600), 1.5), .5, 2)
# cajita de musica: el tema de la demo, lento, en campanitas metalicas
def campanita(f, d=2.4):
    tt = T(d); return sum(a * np.sin(2 * np.pi * f * r * tt) * np.exp(-tt / dd) for r, a, dd in ((1, 1, .9), (2.76, .35, .35), (5.4, .18, .15), (8.9, .08, .08))) * np.minimum(tt / .002, 1)
NT = {n: i for i, n in enumerate('C C# D D# E F F# G G# A A# B'.split())}; hz = lambda n: 440 * 2 ** ((NT[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)
mel = 'F#5:1.5 A5:.5 E6:1 D6:1 C#6:3 A5:1 B5:1.5 D6:.5 F#6:1 E6:1 D6:3 -:1 A5:1.5 D6:.5 F#6:1 A6:1 G6:2 F#6:1 D6:1 E6:3 D6:1 E6:3 -:1'
baj = ['D4', 'C#4', 'B3', 'G3', 'F#3', 'G3', 'A3', 'A3']; beat = .62; dur = 32 * beat + 3; x = np.zeros(int(dur * SR)); tt = 0.
for tok in mel.split():
    n, d = tok.split(':'); d = float(d)
    if n != '-': y = campanita(hz(n)) * R.uniform(.8, 1); a = int((tt * beat + R.uniform(0, .01)) * SR); m = min(len(y), len(x) - a); x[a:a + m] += y[:m]
    tt += d
for i, n in enumerate(baj):
    for k in range(2):
        y = campanita(hz(n), 1.8) * .35; a = int((i * 4 + k * 2) * beat * SR); m = min(len(y), len(x) - a); x[a:a + m] += y[:m]
x = filt(x, 300, 7000); x *= np.minimum(1, np.linspace(dur, 0, len(x)) / 2.5)
guarda('cajita', sala(x, 2.0, .4, 4000), .6)
# casa: cuarto quieto, un reloj lejos y la calle afuera
t = T(10); tic = sum(filt(R.standard_normal(len(t)), 2500, 6000) * np.exp(-(((t - k * .5) % 10) / .003)) * (.7 if k % 2 else 1) for k in range(20))
guarda('casa', ciclo(filt(ruido(10), 60, 400) * .35 * (1 + .3 * np.sin(2 * np.pi * t / 5)) + tic * .25 + filt(ruido(10), 800, 2500) * .02, .8), .18, 2)
# destello: cuando aparece lo que vas a ser
t = T(2.2); y = sum(np.sin(2 * np.pi * f * t) * np.exp(-(t - k * .07) / .5) * (t > k * .07) for k, f in enumerate((1318.5, 1760, 2217.5, 2637, 3520)))
guarda('destello', sala(y * np.minimum(1, t / .003), 1.6, .45, 6000), .45)
