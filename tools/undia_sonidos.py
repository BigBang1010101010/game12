"""Sonidos de la demo "Un día", hechos con fórmulas (nada grabado).
Uso: python tools/undia_sonidos.py demo/audio"""
import sys, subprocess, numpy as np
from scipy.signal import fftconvolve, butter, sosfilt
OUT = sys.argv[1]; SR = 44100; R = np.random.default_rng(12)
T = lambda s: np.arange(int(s * SR)) / SR
ruido = lambda s: R.standard_normal(int(s * SR))
def filt(x, a, b=None, n=2): return sosfilt(butter(n, [a, b] if a and b else (b or a), 'band' if a and b else ('low' if b else 'high'), fs=SR, output='sos'), x)
def env(n, at, de): t = np.arange(n) / SR; return np.minimum(t / max(at, 1e-4), 1) * np.exp(-t / de)
def sala(x, s=1.0, mez=.25, br=3500):
    n = T(s); ir = np.stack([filt(R.standard_normal(len(n)), None, br) * np.exp(-n * 5 / s) for _ in 'ab']); ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
    x = np.atleast_2d(x); x = np.repeat(x, 2, 0) if len(x) == 1 else x
    w = np.stack([fftconvolve(x[i], ir[i]) for i in (0, 1)]); y = w * mez; y[:, :x.shape[1]] += x * (1 - mez * .5); return y
def guarda(n, x, pico=.8, q=3):
    x = np.atleast_2d(x); x = x / (np.abs(x).max() + 1e-9) * pico
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', str(len(x)), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{n}.ogg'], stdin=subprocess.PIPE); p.communicate(x.T.astype(np.float32).tobytes())
def mete(x, y, a):
    j = int(a * SR); m = min(len(y), len(x) - j)
    if m > 0: x[j:j + m] += y[:m]

# ---- lapiz: rasgos cortos sobre papel, en ciclo
s = 2.4; x = np.zeros(int(s * SR)); t0 = .02
while t0 < s - .2:
    d = R.uniform(.05, .13); n = int(d * SR); e = np.hanning(n) ** .6
    mete(x, filt(R.standard_normal(n), 1700 * R.uniform(.8, 1.3), 6500) * e * R.uniform(.35, 1), t0); t0 += d * R.uniform(.7, 1.1) + (R.uniform(.06, .16) if R.random() < .28 else .012)
guarda('h_lapiz', x, .32)
# ---- viento que se lleva la hoja
t = T(2.2); e = np.sin(np.pi * np.clip(t / 2.2, 0, 1)) ** 1.6; b = ruido(2.2)
guarda('h_viento', sala(filt(b, 250, 900) * e + filt(b, 900, 2600) * e ** 2 * .5 + np.sin(2 * np.pi * np.cumsum(420 + 180 * e) / SR) * e ** 3 * .05, .8, .25), .5)
# ---- atravesar un monton de hojas
for i in range(3):
    s = .75; x = np.zeros(int(s * SR))
    for _ in range(190):
        j = min(R.exponential(.13), .66); m = int(R.uniform(.004, .022) * SR); mete(x, filt(R.standard_normal(m), 1500, 8500) * np.hanning(m) * R.uniform(.2, 1) * np.exp(-j * 3.2), j)
    guarda(f'h_monton{i}', x + filt(ruido(s), 200, 900) * env(len(x), .005, .10) * .5, .62)
# ---- batería de chiste: tarola, tom y platillo
def tarola(v=1): n = int(.22 * SR); return (filt(R.standard_normal(n), 1200, 9000) * env(n, .001, .055) + np.sin(2 * np.pi * 190 * T(.22)[:n]) * env(n, .001, .05) * .8) * v
def tom(f, v=1): n = int(.45 * SR); t = T(.45)[:n]; return np.sin(2 * np.pi * np.cumsum(f * (1 + .5 * np.exp(-t * 28))) / SR) * env(n, .001, .14) * v
def platillo(s=1.8, v=1): n = int(s * SR); t = T(s)[:n]; return (filt(R.standard_normal(n), 5200) * np.exp(-t / .5) + sum(np.sin(2 * np.pi * f * t + f) for f in (3170, 4210, 5330, 6470, 7910)) * .05 * np.exp(-t / .35)) * v
x = np.zeros(int(2.4 * SR)); mete(x, tarola(.8), .0); mete(x, tom(150, 1.1), .17); mete(x, tom(62, 1.1), .46); mete(x, platillo(1.8, .5), .46)
guarda('h_redoble', sala(x, .7, .2), .7)
# ---- risas: muchas voces cortas, cada quien a su ritmo
def risa(f0, jas, paso, br):
    s = jas * paso + .5; y = np.zeros(int(s * SR))
    for k in range(jas):
        d = paso * .62; n = int(d * SR); t = np.arange(n) / SR; f = f0 * (1.12 - .05 * k) * (1 + .10 * np.exp(-t * 18))
        ph = 2 * np.pi * np.cumsum(f) / SR; src = sum(np.sin(h * ph) / h ** 1.05 for h in range(1, 16))
        voz = filt(src, 620 * br, 1050 * br) * 1.0 + filt(src, 1150 * br, 1700 * br) * .55 + filt(src, 2400, 3300) * .18
        aire = filt(R.standard_normal(n), 900, 4200) * .35 * np.exp(-t * 26); mete(y, (voz + aire) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .7 * (1 - .06 * k), k * paso)
    return y
def publico(s, voces, fuerza):
    x = np.zeros((2, int(s * SR)))
    for _ in range(voces):
        m = R.random() < .5; f0 = R.uniform(120, 190) if m else R.uniform(220, 340); y = risa(f0, int(R.integers(3, 8)), R.uniform(.15, .21), R.uniform(.95, 1.1) if m else R.uniform(1.12, 1.28)) * R.uniform(.3, 1); a = R.exponential(.16); p = R.uniform(.15, .85)
        for c, g in ((0, 1 - p), (1, p)):
            z = np.zeros(x.shape[1]); mete(z, y, a); x[c] += z * g
    return sala(filt(x, 160, 5200), 1.1, .4) * fuerza
guarda('h_risa_chica', publico(2.0, 5, 1), .38); guarda('h_risa', publico(2.6, 16, 1), .55); guarda('h_risa_grande', publico(3.4, 34, 1), .72)
# ---- tos en el silencio
t = T(.5); n = len(t); guarda('h_tos', sala(filt(ruido(.5), 350, 1900) * (env(n, .004, .05) + np.roll(env(n, .004, .06), int(.2 * SR)) * .8), .9, .4), .4)
# ---- cámara de fotos
x = np.zeros(int(.4 * SR)); mete(x, filt(ruido(.03), 1800, 9000) * env(int(.03 * SR), .0005, .006), .0); mete(x, filt(ruido(.05), 900, 5000) * env(int(.05 * SR), .0005, .010), .075); mete(x, np.sin(2 * np.pi * 1200 * T(.03)) * env(int(.03 * SR), .0005, .004) * .3, .075); guarda('h_camara', x, .5)
# ---- básquet: red, aro, bote
t = T(.55); guarda('h_red', filt(ruido(.55), 1400, 7000) * np.exp(-((t - .10) / .07) ** 2) + filt(ruido(.55), 700, 2500) * np.exp(-((t - .17) / .08) ** 2) * .6, .55)
t = T(.8); guarda('h_aro', sala(sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in ((410, 1, .16), (873, .7, .12), (1490, .5, .07), (2230, .3, .05))) + filt(ruido(.8), 500, 3000) * env(len(t), .0005, .01), 1.2, .3), .6)
# ---- farol que se apaga
x = np.zeros(int(.7 * SR)); mete(x, sum(np.sin(2 * np.pi * f * T(.3)) * np.exp(-T(.3) / d) for f, d in ((92, .06), (180, .035), (1310, .012))) + filt(ruido(.3), 900, 4500) * env(int(.3 * SR), .0004, .006), .0); mete(x, np.sin(2 * np.pi * 120 * T(.5)) * np.exp(-T(.5) / .12) * .15, .02); guarda('h_farol', sala(x, 1.3, .3), .7)
# ---- camión: motor parado y puertas de aire
s = 5.0; t = T(s); f = 38 + 1.5 * np.sin(2 * np.pi * .7 * t); ph = 2 * np.pi * np.cumsum(f) / SR; m = sum(np.sin(h * ph + h) / h ** .8 for h in range(1, 14)) * (1 + .25 * np.sin(ph / 2)) + filt(ruido(s), 60, 420) * .9
k = int(.5 * SR); r = np.linspace(0, 1, k); y = m[k:].copy(); y[-k:] = y[-k:] * np.sqrt(1 - r) + m[:k] * np.sqrt(r); guarda('h_camion', filt(y, None, 900), .5)
t = T(1.5); guarda('h_puertas', filt(ruido(1.5), 1200, 8000) * (np.exp(-((t - .18) / .10) ** 2) + .8 * np.exp(-((t - .95) / .16) ** 2)) + np.sin(2 * np.pi * 85 * t) * np.exp(-((t - 1.15) / .03) ** 2) * 1.5, .5)
# ---- trueno y telón
t = T(3.2); b = ruido(3.2); guarda('h_trueno', sala(filt(b, None, 160) * (env(len(t), .01, .9)) * 5 + filt(b, 200, 2600) * env(len(t), .002, .16) + filt(b, 80, 500) * np.exp(-((t - .8) / .5) ** 2) * 1.2, 2.0, .35, 1500), .85)
t = T(1.2); guarda('h_telon', filt(ruido(1.2), 300, 2400) * np.sin(np.pi * np.clip(t / 1.1, 0, 1)) ** 1.2 * (1 + .5 * np.sin(2 * np.pi * 19 * t)), .45)
# ---- robot
t = T(.10); guarda('h_paso_robot', (np.sign(np.sin(2 * np.pi * 330 * t)) * .4 + np.sin(2 * np.pi * 660 * t)) * np.hanning(len(t)), .22)
x = np.zeros(int(.6 * SR))
for j, f in enumerate((660, 880, 1175)): mete(x, np.sin(2 * np.pi * f * T(.16)) * np.hanning(int(.16 * SR)), j * .11)
guarda('h_robot_bien', x, .32)
t = T(.5); guarda('h_robot_mal', np.sign(np.sin(2 * np.pi * np.cumsum(300 * np.exp(-t * 2.4)) / SR)) * np.exp(-t / .2) * .5 + filt(ruido(.5), 400, 3000) * env(len(t), .001, .03), .35)
# ---- disco volador
t = T(1.0); guarda('h_disco', filt(ruido(1.0), 700, 2600) * np.sin(np.pi * t) ** 1.4 * (1 + .6 * np.sin(2 * np.pi * 17 * t)), .28)
t = T(.18); guarda('h_atrapa', filt(ruido(.18), 300, 2600) * env(len(t), .001, .02) + np.sin(2 * np.pi * 170 * t) * env(len(t), .001, .03), .6)
# ---- radio: dos ritmos de cuatro compases cada uno, para emparejar (100 y 118 golpes por minuto)
def bombo(v=1): n = int(.30 * SR); t = T(.30)[:n]; return np.sin(2 * np.pi * np.cumsum(48 + 110 * np.exp(-t * 34)) / SR) * env(n, .001, .10) * v
def plato(v=1, d=.03): n = int(.12 * SR); return filt(R.standard_normal(n), 6500) * env(n, .001, d) * v
def nota(f, s, tipo, v): n = int(s * SR); t = T(s)[:n]; o = {'bajo': np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t), 'tecla': sum(np.sin(2 * np.pi * f * h * t) / h ** 1.6 for h in (1, 2, 3, 4)), 'sierra': filt(sum(np.sin(2 * np.pi * f * h * t) / h for h in range(1, 12)), None, 1900)}[tipo]; return o * env(n, .006, s * .55) * v
def ritmo(bpm, bajo, acorde, tipo, sw):
    p = 60 / bpm; L = int(round(16 * p * SR)); x = np.zeros(L + SR)
    for c in range(16):
        mete(x, bombo(1.0), c * p)
        if c % 2: mete(x, tarola(.42), c * p)
        for q in range(2): mete(x, plato(.22 if q == 0 else .30, .025 if q == 0 else .05), (c + q * sw) * p)
        mete(x, nota(bajo[(c // 4) % 4], p * .9, 'bajo', .55), c * p)
        if c % 4 in (0, 3) or (c % 4 == 1 and sw < .55):
            for f in acorde[(c // 4) % 4]: mete(x, nota(f, p * 1.4, tipo, .13), (c + (.5 if c % 4 == 3 else 0)) * p)
    x[:SR] += x[L:L + SR]; return filt(x[:L], 30)
n = lambda m: 440 * 2 ** ((m - 69) / 12)
guarda('h_ritmo_a', ritmo(100, [n(33), n(33), n(38), n(28)], [[n(57), n(60), n(64)], [n(57), n(60), n(64)], [n(62), n(65), n(69)], [n(59), n(62), n(68)]], 'tecla', .62), .62)
guarda('h_ritmo_b', ritmo(100, [n(40), n(36), n(43), n(38)], [[n(64), n(67), n(71)], [n(60), n(64), n(67)], [n(62), n(67), n(71)], [n(62), n(66), n(69)]], 'sierra', .5), .62)
guarda('h_ritmo_c', ritmo(100, [n(31), n(34), n(36), n(29)], [[n(58), n(62), n(67)], [n(58), n(62), n(65)], [n(60), n(63), n(67)], [n(57), n(60), n(65)]], 'tecla', .5), .62)
# ---- pulso de tensión para la persecución y los faroles (112 por minuto, 8 golpes)
p = 60 / 112; L = int(round(16 * p * SR)); x = np.zeros(L + SR)
for c in range(16):
    mete(x, bombo(.8), c * p); mete(x, plato(.16), (c + .5) * p); mete(x, plato(.08), (c + .25) * p); mete(x, plato(.08), (c + .75) * p)
    for q in range(4): mete(x, nota([n(45), n(45), n(48), n(45), n(43), n(45), n(50), n(48)][(c * 2 + q // 2) % 8] * (2 if q % 2 else 1), p * .22, 'sierra', .16), (c + q * .25) * p)
    if c % 8 == 0:
        for f in ([n(57), n(60), n(64)] if c < 8 else [n(55), n(59), n(62)]): mete(x, nota(f, p * 7, 'tecla', .10), c * p)
x[:SR] += x[L:L + SR]; guarda('h_persecucion', sala(filt(x[:L], 30), .4, .08)[:, :L], .6)
print('listo')
