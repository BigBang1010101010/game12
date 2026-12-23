"""Musica del semestre y de la fiesta, con los instrumentos de sonidos.py.
Uso: python tools/musica_anio.py demo/audio"""
import sys, re, os
src = open(os.path.join(os.path.dirname(__file__), 'sonidos.py')).read().split('\n')
# solo las definiciones: nada de lo que ya esta guardado se vuelve a crear
defs, tomo = [], False
for l in src:
    if re.match(r'(import|from|OUT|def |NT =)', l): tomo = True; defs.append(l)
    elif tomo and l[:1] in ' \t': defs.append(l)
    else: tomo = False
exec('\n'.join(defs))
R = np.random.default_rng(11)
# el mismo tema del juego, en cuatro luces del dia
pieza('musica_manana', .62, ['D2 A3 D4 F#4', 'G1 G3 B3 D4', 'B1 F#3 B3 D4', 'A1 E3 A3 C#4', 'D2 A3 D4 F#4', 'G1 G3 B3 E4', 'E2 G3 B3 E4', 'A1 G3 A3 C#4'],
      'F#4:1 A4:1 D5:2 E5:1 D5:1 B4:2 D5:1 F#5:1 E5:1 D5:1 C#5:3 -:1 F#4:1 A4:1 D5:1 F#5:1 G5:2 E5:2 D5:1 B4:1 G4:1 B4:1 A4:3 -:1', vb=.24, vm=.42, ciclar=True); memo.clear()
pieza('musica_tarde', .80, ['G1 D3 B3 D4', 'D2 F#3 A3 D4', 'C2 E3 G3 C4', 'G1 D3 B3 D4', 'E2 G3 B3 E4', 'C2 E3 G3 E4', 'D2 F#3 A3 C4', 'G1 D3 G3 B3'],
      'B4:1.5 D5:.5 G5:2 F#5:1 E5:1 D5:2 E5:1 G5:1 E5:1 C5:1 D5:3 -:1 G4:1 B4:1 E5:2 D5:1 C5:1 G4:2 A4:1 C5:1 F#5:1 E5:1 D5:3 -:1', pad=.010, vb=.24, vm=.40, ciclar=True); memo.clear()
pieza('musica_noche', 1.05, ['B1 F#3 A3 D4', 'G1 D3 B3 F#4', 'D2 F#3 A3 E4', 'A1 E3 A3 D4', 'B1 F#3 A3 D4', 'G1 D3 B3 F#4', 'E2 G3 B3 D4', 'A1 E3 G3 C#4'],
      '-:2 D5:1 F#5:1 E5:3 -:1 D5:1 A4:1 B4:2 A4:3 -:1 -:2 F#4:1 A4:1 D5:2 B4:2 G4:1 B4:1 E5:2 C#5:3 -:1', arp=1, pad=.014, vb=.22, vm=.36, mez=.5, ciclar=True); memo.clear()
pieza('musica_invierno', 1.0, ['D2 A3 D4 A4', 'A1 E3 A3 C#4', 'B1 F#3 B3 D4', 'F#1 F#3 A3 C#4', 'G1 G3 B3 D4', 'D2 F#3 A3 D4', 'E2 G3 B3 E4', 'A1 E3 A3 C#4'],
      'A5:1 F#5:1 D5:2 E5:1 C#5:1 A4:2 D5:1 F#5:1 B5:2 A5:3 -:1 G5:1 D5:1 B4:2 F#5:1 D5:1 A4:2 G4:1 B4:1 E5:1 G5:1 E5:3 -:1', pad=.008, vb=.18, vm=.34, mez=.55, ciclar=True); memo.clear()

# la fiesta: 112 pulsos por minuto, ocho compases que se repiten
b = 60 / 112; n = int(32 * b * SR); x = np.zeros((2, n))
def pon(y, t, pan=.5, v=1.):
    a = int(t * SR) % n; y = y * v
    for i in range(0, len(y), n):
        z = y[i:i + n]; m = min(len(z), n - a)
        for c, g in ((0, np.sqrt(1 - pan)), (1, np.sqrt(pan))):
            x[c, a:a + m] += z[:m] * g; x[c, :len(z) - m] += z[m:] * g
t = T(.34); bombo = np.sin(2 * np.pi * np.cumsum(46 + 120 * np.exp(-t * 38)) / SR) * np.exp(-t / .11)
t = T(.22); palma = filt(R.standard_normal(len(t)), 900, 5200) * (np.exp(-t / .05) + .6 * (np.abs(t - .012) < .004))
t = T(.06); plato = filt(R.standard_normal(len(t)), 6500) * np.exp(-t / .014); t2 = T(.2); abierto = filt(R.standard_normal(len(t2)), 6000) * np.exp(-t2 / .06)
def bajo(nota, d):
    t = T(d); f = hz(nota); s = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 9)); return filt(s, None, 520) * np.minimum(t / .006, 1) * np.exp(-t / (d * .9)) * (t < d - .01)
def golpe(notas, d, br=2600):
    t = T(d); s = sum(np.sin(2 * np.pi * hz(q) * k * t + k) / k ** 1.1 for q in notas for k in range(1, 8)); return filt(s, 250, br) * np.minimum(t / .004, 1) * np.exp(-t / .13)
ac = [('D2', ['F#4', 'A4', 'C#5']), ('D2', ['F#4', 'A4', 'D5']), ('B1', ['F#4', 'A4', 'D5']), ('B1', ['F#4', 'B4', 'D5']), ('G1', ['G4', 'B4', 'D5']), ('G1', ['G4', 'B4', 'F#5']), ('A1', ['G4', 'A4', 'C#5']), ('A1', ['E4', 'A4', 'C#5'])]
mel = 'F#5:.75 E5:.75 D5:.5 -:2 A4:.75 D5:.75 E5:.5 F#5:1 -:1 F#5:.75 E5:.75 D5:.5 B4:1 -:1 -:4 G5:.75 F#5:.75 E5:.5 D5:1 -:1 B4:.75 D5:.75 E5:.5 D5:1 -:1 E5:.75 D5:.75 C#5:.5 A4:1 -:1 E5:.5 E5:.5 C#5:.5 A4:.5 -:2'
for c in range(8):
    for p in range(4):
        q = (c * 4 + p) * b; pon(bombo, q, .5, 1.0); pon(plato, q + b / 2, .62, .20); pon(plato, q + b / 4, .40, .07); pon(plato, q + 3 * b / 4, .40, .09)
        if p % 2: pon(palma, q, .5, .34)
    pon(abierto, (c * 4 + 3.5) * b, .6, .12)
    for h, d in ((.5, .4), (1.5, .4), (2.25, .25), (2.75, .25), (3.5, .4)): pon(bajo(ac[c][0].replace('1', '2') if h in (1.5, 2.75) else ac[c][0], d * b * 1.5), (c * 4 + h) * b, .5, .36)
    for h in (.5, 1.25, 2.5, 3.25): pon(golpe(ac[c][1], .34), (c * 4 + h) * b, .35 if h < 2 else .65, .085)
q = 0.
for tok in mel.split():
    nn, d = tok.split(':'); d = float(d)
    if nn != '-': pon(golpe([nn], .5, 3800), q * b, .5, .15); pon(golpe([nn], .5, 1500), (q + .75) * b, .7, .045)
    q += d
guarda('musica_fiesta', np.tanh(x * 1.1), .74, 3)
