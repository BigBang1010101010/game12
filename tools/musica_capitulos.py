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
# temas por capitulo
pieza('musica_otono', .86, ['E2 G3 B3 D4', 'C2 E3 G3 B3', 'G1 D3 B3 D4', 'D2 F#3 A3 C4', 'E2 G3 B3 D4', 'C2 E3 A3 C4', 'A1 E3 G3 C4', 'B1 F#3 A3 D#4'],
      'B4:1 G4:1 E5:2 D5:1 B4:1 G4:2 B4:1 D5:1 G5:1 F#5:1 E5:3 -:1 G5:1 F#5:1 E5:1 B4:1 C5:2 A4:2 E5:1 C5:1 A4:1 G4:1 F#4:3 -:1', pad=.010, vb=.24, vm=.38, mez=.4, ciclar=True); memo.clear()
pieza('musica_tension', 1.10, ['B1 F#3 B3 D4', 'B1 G3 B3 E4', 'G1 D3 G3 B3', 'F#1 C#3 F#3 A#3', 'B1 F#3 B3 D4', 'E2 G3 B3 E4', 'G1 D3 B3 E4', 'F#1 C#3 E3 A#3'],
      '-:3 F#4:1 G4:3 F#4:1 -:2 B4:2 A#4:3 -:1 -:3 F#4:1 B4:2 G4:2 E4:2 D4:1 E4:1 C#4:3 -:1', arp=1, pad=.016, vb=.22, vm=.30, mez=.55, ciclar=True); memo.clear()
pieza('musica_primavera', .56, ['G1 D3 B3 D4', 'D2 F#3 A3 D4', 'E2 G3 B3 E4', 'C2 E3 G3 C4', 'G1 D3 B3 G4', 'D2 F#3 A3 D4', 'C2 E3 G3 E4', 'D2 F#3 A3 C4'],
      'D5:1 G5:1 B5:1 A5:1 F#5:2 D5:2 E5:1 G5:1 B5:1 G5:1 E5:3 -:1 D5:1 B4:1 G4:1 B4:1 A4:1 D5:1 F#5:2 G5:1 E5:1 C5:1 E5:1 D5:3 -:1', vb=.22, vm=.40, ciclar=True); memo.clear()
pieza('musica_casa', .94, ['C2 G3 C4 E4', 'F1 F3 A3 C4', 'C2 E3 G3 C4', 'G1 D3 G3 B3', 'A1 E3 A3 C4', 'F1 F3 A3 C4', 'D2 F3 A3 D4', 'G1 D3 F3 B3'],
      'E5:1 G5:1 E5:1 C5:1 A4:2 C5:2 E5:1 D5:1 C5:1 G4:1 D5:3 -:1 C5:1 E5:1 A5:2 G5:1 F5:1 C5:2 F5:1 E5:1 D5:1 A4:1 B4:3 -:1', pad=.008, vb=.22, vm=.38, mez=.4, ciclar=True); memo.clear()
