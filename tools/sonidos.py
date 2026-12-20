"""Crea todos los sonidos y la musica de la demo a partir de formulas (nada grabado).
Uso: python tools/sonidos.py demo/audio"""
import sys, subprocess, numpy as np
from scipy.signal import fftconvolve, butter, sosfilt
OUT = sys.argv[1]; SR = 44100; R = np.random.default_rng(5); T = lambda s: np.arange(int(s * SR)) / SR; ruido = lambda s: R.standard_normal(int(s * SR))
def filt(x, a, b=None, n=2): return sosfilt(butter(n, [a, b] if a and b else (b or a), 'band' if a and b else ('low' if b else 'high'), fs=SR, output='sos'), x)
def env(n, at, de): t = np.arange(n) / SR; return np.minimum(t / max(at, 1e-4), 1) * np.exp(-t / de)
def sala(x, s=1.4, mez=.25, br=3500):
    n = T(s); ir = np.stack([filt(R.standard_normal(len(n)), None, br) * np.exp(-n * 5 / s) for _ in 'ab']); ir /= np.sqrt((ir ** 2).sum(1, keepdims=True)); x = np.atleast_2d(x); x = np.repeat(x, 2, 0) if len(x) == 1 else x
    w = np.stack([fftconvolve(x[i], ir[i]) for i in (0, 1)]); y = w * mez; y[:, :x.shape[1]] += x * (1 - mez * .5); return y
def guarda(n, x, pico=.8, q=3):
    x = np.atleast_2d(x); x = x / (np.abs(x).max() + 1e-9) * pico; p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', str(len(x)), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{n}.ogg'], stdin=subprocess.PIPE); p.communicate(x.T.astype(np.float32).tobytes())
def ciclo(x, c=.6):
    k = int(c * SR); x = np.atleast_2d(x).copy(); r = np.linspace(0, 1, k); y = x[:, k:].copy(); y[:, -k:] = y[:, -k:] * np.sqrt(1 - r) + x[:, :k] * np.sqrt(r); return y
# ---- pasos
for i in range(4):
    k = 1 + .12 * (i - 1.5); n = int(.26 * SR); golpe = lambda f, d: np.sin(2 * np.pi * f * k * T(.26)[:n]) * env(n, .002, d)
    x = np.zeros(n)
    for _ in range(26): j = int(R.uniform(0, .16) * SR); m = int(R.uniform(.004, .02) * SR); x[j:j + m] += filt(R.standard_normal(m), 1800 * k, 7500) * np.hanning(m) * R.uniform(.2, 1)
    guarda(f'paso_hojas{i}', x * .8 + filt(ruido(.26), None, 350) * env(n, .004, .035) * 2, .5)
    x = np.zeros(n)
    for _ in range(40): j = int(R.uniform(0, .13) * SR); m = int(R.uniform(.002, .009) * SR); x[j:j + m] += filt(R.standard_normal(m), 900 * k, 5000) * np.hanning(m) * R.uniform(.2, 1) ** 2 * 1.5
    guarda(f'paso_grava{i}', x + golpe(85, .03) * .5, .5)
    guarda(f'paso_piedra{i}', filt(ruido(.26), 500 * k, 2600) * env(n, .001, .014) + golpe(150, .018) * .5 + np.roll(filt(ruido(.26), 900, 3000) * env(n, .001, .010), int(.05 * SR)) * .35, .45)
    guarda(f'paso_madera{i}', golpe(118, .045) + golpe(207, .03) * .6 + filt(ruido(.26), 250, 1500) * env(n, .001, .012) * .8, .5)
# ---- cosas
def campana(f, s): t = T(s); return sum(a * np.sin(2 * np.pi * f * r * t + p) * np.exp(-t / d) for r, a, d, p in ((.5, .5, 4.5, 0), (1, 1, 3.2, 1), (1.19, .55, 2.2, 2), (1.5, .35, 1.8, .4), (2, .6, 1.6, 2), (2.51, .25, .9, 1), (2.66, .2, .8, 3), (3.01, .2, .6, 1), (4.1, .12, .35, 0))) * np.minimum(t / .002, 1)
x = np.zeros(int(9 * SR))
for j, f in enumerate((220, 220, 220)): y = campana(f, 6); a = int(j * 1.9 * SR); m = min(len(y), len(x) - a); x[a:a + m] += y[:m]
guarda('campana', filt(sala(x, 3, .45, 1800)[0], None, 1900), .6)
n = int(.5 * SR); x = np.zeros(n)
for j in range(9): a = int((.02 + j * .035 + R.uniform(0, .015)) * SR); m = int(.03 * SR); x[a:a + m] += filt(R.standard_normal(m), 1500, 8000) * np.hanning(m) * R.uniform(.3, 1)
guarda('papel', x, .5)
guarda('toque', np.sin(2 * np.pi * 640 * T(.07)) * env(len(T(.07)), .001, .012) + filt(ruido(.07), 1500, 5000) * env(len(T(.07)), .001, .004) * .4, .4)
guarda('letra', filt(ruido(.03), 900, 3000) * env(len(T(.03)), .001, .005), .4)
t = T(1.0); g = np.sin(2 * np.pi * (70 + 10 * np.exp(-t * 30)) * t) * env(len(t), .002, .07); ch = filt(ruido(1.0), 300, 900) * env(len(t), .001, .05); gi = np.sin(2 * np.pi * np.cumsum(330 + 60 * np.sin(2 * np.pi * 2.2 * t)) / SR) * np.exp(-((t - .28) / .12) ** 2) * .08; guarda('puerta', sala(np.roll(g + ch, int(.5 * SR)) + gi, .8, .3), .55)
t = T(4.0); tono = (np.sin(2 * np.pi * 440 * t) + np.sin(2 * np.pi * 480 * t)) * (t < 1.6) * np.minimum(1, np.minimum(t, np.abs(1.6 - t)) / .02); guarda('llamando', filt(tono, 300, 3000), .25)
t = T(1.4); guarda('vibra', sum(np.sin(2 * np.pi * 165 * k * t) / k for k in (1, 2, 3)) * ((t % .7) < .42) * .5, .3)
t = T(.22); guarda('bip', np.sin(2 * np.pi * 880 * t) * np.minimum(1, np.minimum(t, .22 - t) / .01), .25)
t = T(.6); guarda('martillo', sala(sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d in ((240, .05), (410, .035), (690, .02))) + filt(ruido(.6), 800, 4000) * env(len(t), .0005, .006), .9, .35), .7)
t = T(1.2); cr = np.zeros(len(t))
for a in np.sort(R.uniform(0, 1, 34)): j = int(a * SR); m = int(.05 * SR); cr[j:j + m] += np.sin(2 * np.pi * R.uniform(280, 620) * T(.05)[:m]) * env(m, .001, .008) * R.uniform(.2, 1)
guarda('cruje', cr, .4)
t = T(1.6); x = filt(ruido(1.6), 200, 5000) * env(len(t), .0005, .05) * 1.6 + np.sin(2 * np.pi * 95 * t) * env(len(t), .001, .12)
for _ in range(22): j = int(R.uniform(.05, 1.1) * SR); m = int(.12 * SR); x[j:j + m] += (np.sin(2 * np.pi * R.uniform(180, 700) * T(.12)[:m]) + filt(R.standard_normal(m), 400, 3000)) * env(m, .001, .018) * R.uniform(.2, .8)
guarda('rompe', sala(x, .8, .2), .75)
x = np.zeros(int(2.6 * SR))
for _ in range(420): a = min(R.uniform(0, 2.3), R.uniform(.0, 2.6)); j = int(a * SR); m = int(.03 * SR); x[j:j + m] += (filt(R.standard_normal(m), R.uniform(700, 1200), R.uniform(1900, 3400)) * env(m, .0008, .006) * R.uniform(.2, 1))[:len(x) - j]
guarda('aplauso', sala(x * np.minimum(1, (2.6 - T(2.6)[:len(x)]) / 1.2), 1.2, .35), .5)
for n_, fs in (('bien', (587.3, 740, 880)), ('mal', (311, 277))):
    t = T(1.1); x = np.zeros(len(t))
    for j, f in enumerate(fs): a = int(j * .11 * SR); m = len(t) - a; x[a:] += (np.sin(2 * np.pi * f * t[:m]) + .3 * np.sin(4 * np.pi * f * t[:m])) * env(m, .004, .28)
    guarda(n_, sala(x, .9, .25), .35)
x = np.zeros(int(1.0 * SR))
for k in range(12): j = int(k / 12 * SR); m = int(.006 * SR); x[j:j + m] += filt(R.standard_normal(m), 2500, 8000) * np.hanning(m)
guarda('bici', x + filt(ruido(1.0), 300, 1200) * .10, .25)
# ---- ambientes en ciclo
def murmullo(s, voces, br):
    x = np.zeros(int(s * SR))
    for _ in range(voces):
        t = 0.; f0 = R.choice([R.uniform(95, 140), R.uniform(170, 230)]); vol = R.uniform(.25, 1) ** 1.5
        while t < s - .5:
            if R.random() < .22: t += R.uniform(.3, 1.8); continue
            d = R.uniform(.09, .22); m = int(d * SR); tt = np.arange(m) / SR; f = f0 * R.uniform(.88, 1.2); ph = 2 * np.pi * f * tt * (1 + R.uniform(-.06, .06) * tt / d); F1, F2 = R.uniform(300, 750), R.uniform(900, 2200); y = sum(np.sin(k * ph) * (np.exp(-((k * f - F1) / 110) ** 2) + .5 * np.exp(-((k * f - F2) / 160) ** 2) + .03) for k in range(1, 16)); j = int(t * SR); x[j:j + m] += y * np.hanning(m) * vol; t += d * R.uniform(.8, 1.15)
    return filt(x, 150, br)
guarda('murmullo', ciclo(sala(murmullo(13, 16, 1900), 1.6, .55, 1800)[:, :int(13 * SR)], 1.2), .45, 2)
x = murmullo(9, 5, 1500); guarda('platica', ciclo(sala(x, .7, .35, 1800)[:, :int(9 * SR)], 1.), .4, 2)
t = T(9); gr = sum(np.sin(2 * np.pi * f * t) * (np.sin(2 * np.pi * r * t + p) > .55) * (np.sin(2 * np.pi * s_ * t + p) > -.1) for f, r, p, s_ in ((4100, 17, 0, .33), (4480, 15, 1, .44), (3820, 19, 2, .22))); guarda('noche', ciclo(filt(gr * .10, 3000) + filt(ruido(9), 120, 600) * .22 * (1 + .4 * np.sin(2 * np.pi * t / 4.5)), .8), .22, 2)
t = T(9); guarda('zumbido', ciclo((sum(np.sin(2 * np.pi * f * t + p) for f, p in ((55, 0), (82.6, 1), (110.4, 2))) + filt(ruido(9), 60, 220) * .8) * (1 + .25 * np.sin(2 * np.pi * t / 3)), 1), .5, 2)
t = T(6); guarda('sala', ciclo(filt(ruido(6), 80, 420) * .5 + np.sin(2 * np.pi * 120 * t) * .12 + sum(filt(R.standard_normal(len(t)), 1800, 4200) * np.exp(-(((t - k) % 6) / .004)) * 1.2 for k in range(6)), .5), .14, 2)
# ---- musica: piano suave y cuerdas. Un solo tema, en distintas luces
NT = {n: i for i, n in enumerate('C C# D D# E F F# G G# A A# B'.split())}; hz = lambda n: 440 * 2 ** ((NT[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12); memo = {}
def tecla(n, d, v):
    k = (n, round(d, 2)); f = hz(n)
    if k not in memo:
        t = T(min(d + 1.6, 6)); B = .00035; x = np.zeros(len(t)); ta = 3.2 * (220 / f) ** .55
        for p in range(1, 11):
            fp = f * p * np.sqrt(1 + B * p * p)
            if fp > 9000: break
            x += np.sin(2 * np.pi * fp * t + p) * np.exp(-t * (1 + .35 * p) / ta) / p ** 1.55 * (.6 if p == 7 else 1)
        x += filt(R.standard_normal(len(t)), 200, 900) * np.exp(-t / .012) * .18; x *= np.minimum(t / .006, 1) * np.where(t > d, np.exp(-(t - d) / .35), 1); memo[k] = x
    return memo[k] * v
def cuerdas(ns, d, v):
    t = T(d + 1.2); e = np.minimum(t / 1.3, 1) * np.where(t > d - .2, np.exp(-(t - d + .2) / .5), 1); x = np.zeros(len(t))
    for n in ns:
        for det in (-.0035, .001, .004): f = hz(n) * (1 + det); x += sum(np.sin(2 * np.pi * f * k * t + R.uniform(0, 6) + .5 * np.sin(2 * np.pi * 5 * t)) / k ** 1.8 for k in range(1, 6))
    return filt(x, None, 1700) * e * v
def pieza(nom, beat, comp, mel, pad=0., arp=.5, vb=.30, vm=.62, mez=.36, fin=3.5, ciclar=False):
    dur = len(comp) * 4 * beat; x = np.zeros((2, int((dur + fin) * SR)))
    def pon(y, t, pan):
        t += R.uniform(0, .012); a = int(t * SR); m = min(len(y), x.shape[1] - a)
        if m > 0: x[0, a:a + m] += y[:m] * np.sqrt(1 - pan); x[1, a:a + m] += y[:m] * np.sqrt(pan)
    for i, ac in enumerate(comp):
        ac = ac.split(); t0 = i * 4 * beat; pon(tecla(ac[0], 3.8 * beat, vb * 1.15), t0, .38); pat = ([1, 2, 3, 2, 1, 2, 3, 2] if arp == .5 else [1, 2, 3, 2]) if arp else []
        for j, k in enumerate(pat): 
            if j == 0 and arp == .5: continue
            pon(tecla(ac[k], 1.6 * beat, vb * R.uniform(.65, .9)), t0 + j * (4 / len(pat)) * beat, .45)
        if not arp: [pon(tecla(a_, 3.6 * beat, vb * .6), t0 + .04 * q, .45) for q, a_ in enumerate(ac[1:])]
        if pad: pon(cuerdas(ac[1:], 4 * beat, pad), t0, .6)
    t = 0.
    for tok in mel.split():
        n, d = tok.split(':'); d = float(d)
        if n != '-': pon(tecla(n, d * beat * 1.1, vm * R.uniform(.88, 1.05)), t * beat, .58)
        t += d
    y = sala(x, 2.6, mez, 3200)[:, :x.shape[1]]
    if ciclar: y = ciclo(np.concatenate([y[:, int(dur * SR):], np.zeros((2, 1))], 1), .001) if False else np.concatenate([y[:, :int(fin * SR)] + y[:, int(dur * SR):int(dur * SR) + int(fin * SR)], y[:, int(fin * SR):int(dur * SR)]], 1)
    else: y = y * np.minimum(1, np.linspace(fin + dur, 0, y.shape[1]) / 2.2)
    guarda(nom, y, .72, 3)
A = ['D2 A3 D4 F#4', 'C#2 A3 C#4 E4', 'B1 F#3 B3 D4', 'G1 G3 B3 D4', 'F#2 A3 D4 F#4', 'G1 G3 B3 D4', 'A1 G3 A3 D4', 'A1 G3 A3 C#4']; B = ['B1 F#3 B3 D4', 'G1 G3 B3 D4', 'D2 F#3 A3 D4', 'A1 E3 A3 C#4', 'B1 F#3 B3 D4', 'G1 G3 B3 E4', 'A1 G3 A3 D4', 'A1 G3 A3 C#4']
M1 = 'F#4:1.5 A4:.5 E5:1 D5:1 C#5:3 A4:1 B4:1.5 D5:.5 F#5:1 E5:1 D5:3 -:1 A4:1.5 D5:.5 F#5:1 A5:1 G5:2 F#5:1 D5:1 E5:3 D5:1 E5:3 -:1'; M2 = 'D5:1 C#5:1 B4:2 D5:1 E5:1 G5:2 F#5:3 D5:1 E5:3 -:1 D5:1 C#5:1 B4:2 B4:1 D5:1 G5:2 F#5:2 E5:2 D5:1 C#5:1 -:2'
pieza('musica_inicio', .82, A + B, M1 + ' ' + M2, pad=0, ciclar=True); memo.clear()
pieza('musica_llegada', .66, A + A, M1 + ' ' + M1, pad=.012); memo.clear()
pieza('musica_bajon', 1.15, ['B1 F#3 B3 D4', 'G1 D3 B3 D4', 'E2 G3 B3 E4', 'F#1 F#3 A#3 C#4', 'B1 F#3 B3 D4', 'G1 D3 B3 D4', 'E2 G3 B3 D4', 'F#1 F#3 B3 C#4'], 'F#4:2 -:1 E4:1 D4:3 -:1 G4:2 F#4:1 E4:1 C#4:3 -:1 F#4:2 -:1 A4:1 B4:3 -:1 G4:1 F#4:1 E4:1 D4:1 C#4:3 -:1', arp=0, vb=.34, vm=.5, mez=.5, ciclar=True); memo.clear()
pieza('musica_llamada', .95, ['G1 D3 B3 D4', 'D2 F#3 A3 D4', 'E2 G3 B3 E4', 'C2 E3 G3 C4', 'G1 D3 B3 D4', 'B1 F#3 B3 D4', 'C2 E3 G3 E4', 'D2 F#3 A3 C4'], '-:1 B4:1 D5:1 G5:1 F#5:2 D5:2 -:1 E5:1 G5:1 E5:1 D5:3 C5:1 B4:2 D5:1 B4:1 A4:2 F#4:2 G4:1 A4:1 C5:1 E5:1 D5:3 -:1', vb=.28, vm=.5, ciclar=True); memo.clear()
pieza('musica_final', .78, A + B + A[:6] + ['A1 G3 A3 C#4', 'D2 F#3 A3 D4'], M1 + ' ' + M2 + ' F#4:1.5 A4:.5 E5:1 D5:1 C#5:3 A4:1 B4:1.5 D5:.5 F#5:1 E5:1 D5:3 -:1 A4:1.5 D5:.5 F#5:1 A5:1 G5:2 F#5:1 E5:1 E5:2 C#5:2 D5:4', pad=.02, vm=.66, fin=5)
