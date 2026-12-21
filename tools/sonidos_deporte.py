"""Sonidos de los deportes, sintetizados: chapoteo, palada, silbato, multitud y alberca."""
import numpy as np, subprocess, sys, os
SR = 44100
OUT = sys.argv[1]
rng = np.random.default_rng(3)

def ruido(n):
    return rng.standard_normal(n)

def pasa_bajos(x, a):
    y = np.zeros_like(x); acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc); y[i] = acc
    return y

def guardar(nombre, x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.8
    raw = f"/tmp/snd/{nombre}.raw"
    (x * 32767).astype(np.int16).tofile(raw)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", raw, "-c:a", "libvorbis", "-q:a", "4", f"{OUT}/{nombre}.ogg"], check=True)

def env(n, ataque, caida):
    t = np.arange(n) / SR
    return np.minimum(t / ataque, 1.0) * np.exp(-t / caida)

# chapoteo: ruido filtrado con burbujas
n = int(0.45 * SR)
x = pasa_bajos(ruido(n), 0.25) * env(n, 0.005, 0.12)
for k in range(6):
    s = int(rng.uniform(0.02, 0.3) * SR); m = int(0.03 * SR)
    f = rng.uniform(500, 1400)
    tt = np.arange(m) / SR
    x[s:s + m] += 0.3 * np.sin(2 * np.pi * f * tt * (1 + tt * 8)) * np.exp(-tt / 0.01)
guardar("agua", x)
# palada: golpe sordo del remo y el agua
n = int(0.5 * SR)
x = pasa_bajos(ruido(n), 0.08) * env(n, 0.01, 0.15) + 0.6 * np.sin(2 * np.pi * 90 * np.arange(n) / SR) * env(n, 0.002, 0.06)
guardar("remo", x)
# silbato
n = int(0.7 * SR)
tt = np.arange(n) / SR
x = np.sin(2 * np.pi * 2900 * tt + 2.5 * np.sin(2 * np.pi * 38 * tt)) * np.minimum(tt / 0.02, 1) * np.minimum((0.7 - tt) / 0.05, 1) + 0.08 * ruido(n)
guardar("silbato", x)
# multitud (bucle de 6 s)
n = int(6 * SR)
x = pasa_bajos(ruido(n), 0.06) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.2 * np.arange(n) / SR))
for k in range(40):
    s = int(rng.uniform(0, 5.6) * SR); m = int(0.3 * SR)
    f = rng.uniform(180, 420); tt = np.arange(m) / SR
    x[s:s + m] += 0.15 * np.sin(2 * np.pi * f * tt) * np.sin(np.pi * tt / 0.3)
guardar("multitud", x)
# alberca: eco de gente y agua de fondo (bucle)
n = int(6 * SR)
x = pasa_bajos(ruido(n), 0.03) * 0.6 + pasa_bajos(ruido(n), 0.2) * 0.15
guardar("alberca", x)
# balon: rebote de basquet
n = int(0.35 * SR); tt = np.arange(n) / SR
x = np.sin(2 * np.pi * 140 * tt) * np.exp(-tt / 0.05) + 0.3 * pasa_bajos(ruido(n), 0.3) * np.exp(-tt / 0.01)
guardar("balon", x)
# golpe de casco (americano)
n = int(0.4 * SR); tt = np.arange(n) / SR
x = pasa_bajos(ruido(n), 0.4) * np.exp(-tt / 0.03) + 0.5 * np.sin(2 * np.pi * 220 * tt) * np.exp(-tt / 0.04)
guardar("choque", x)
print("listo")
