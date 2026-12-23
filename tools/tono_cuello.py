"""Pasa a rostros.json el tono real del cuello de cada cara que midio tono_cuello.gd (/tmp/tono.txt) y el del cuello de cada
piel de cuerpo. Las caras cuyo cuello viene con sombra pintada (salen mas oscuras de lo apuntado) se quedan como estaban."""
import json, re, numpy as np
R = 'demo/rostros/rostros.json'; d = json.load(open(R))
for l in open('/tmp/tono.txt'):
    k = l.split()[0]; v = [float(q) for q in re.search(r'real \(([^)]*)\)', l).group(1).split(',')]; r = (np.array(v) / np.array(d['avatares'][k]['cuello'])).mean()
    if 1.0 <= r < 1.7 or k == 'm_adult_04': d['avatares'][k]['cuello'] = [round(x, 4) for x in v]
json.dump(d, open(R, 'w'), ensure_ascii=False)
