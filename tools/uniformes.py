"""Uniformes ceñidos (nado, remo, pista): una mascara por vertice del cuerpo que piel.gdshader pinta como tela.
R = parte de arriba, G = parte de abajo. El valor es la distancia al borde (0.5 = orilla) para que la costura salga limpia.
Uso: python tools/uniformes.py /tmp/gente.npz demo/gente/tex"""
import numpy as np, cv2, sys
d = np.load(sys.argv[1]); OUT = sys.argv[2]
for g in 'mf':
    V = d[g + '_T'].astype(float); n = [str(x) for x in d['m_huesos']]; H = dict(zip(n, d[g + '_cabeza_hueso'])); W = d[g + '_pesos']
    brazo = sum(W[:, i] for i, b in enumerate(n) if any(k in b for k in ('lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb')))
    x, y, z = np.abs(V[:, 0]), V[:, 1], V[:, 2]; hom = H['upperarm_l']; sx, sz = abs(hom[0]), hom[2]; cad = H['thigh_l'][2]; cin = H['spine_02'][2]
    pel = W[:, n.index('pelvis')]; ent = np.percentile(V[(x < .02) & (pel > .5) & (z < cad + .02)][:, 2], 3); print(g, 'entrepierna', ent.round(3), 'cadera', cad.round(3), 'hombro', sx.round(3), sz.round(3))   # entrepierna
    frente = y < H['spine_03'][1]
    sisa = np.minimum(np.hypot(x - sx - .02, z - sz + .01) - (.092 if g == 'm' else .060), sx - .012 - x)
    esc = lambda r, zc: np.hypot(x, (z - zc) / 1.25) - r
    cuello = np.where(frente, esc(.088 if g == 'm' else .066, sz + .045), esc(.070 if g == 'm' else .058, sz + .055))
    torso = np.minimum(sisa, cuello); lejos = lambda s: np.where(brazo > .3, -1, s)
    pierna = lambda L: z - (ent - L)
    alto = z - (ent + .004 + 1.15 * np.maximum(x - .030, 0))      # pierna alta del traje de baño
    U = {'remo': (np.minimum(torso, z - cin), np.minimum(pierna(.17), cin - z)),
         'pista': (np.minimum(torso, z - (cad + .03)), np.minimum(pierna(.09), cad + .03 - z)),
         'nado': (np.minimum(torso, alto), np.full(len(V), -1.)) if g == 'f' else (np.full(len(V), -1.), np.minimum(pierna(.27), cad + .055 - z))}
    for k, (a, b) in U.items():
        im = np.zeros((128 * 128, 3), np.uint8)
        for c, s in ((2, a), (1, b)): v = np.clip(.5 + lejos(s) / .10, 0, 1)[:13380]; im[:13380, c] = np.round(v * 255)
        cv2.imwrite(f'{OUT}/unif_{k}_{g}.png', im.reshape(128, 128, 3)); print(k, g, (im[:, 2] > 127).sum(), (im[:, 1] > 127).sum())

# gorra de nadar: en las coordenadas de la foto de la piel (la cabeza no lleva numero de vertice)
D = d['defecto'].astype(float); zt = D[:13380, 2].max(); T = 1024; im = np.zeros((T, T), np.float32)
s = D[:, 2] - (zt - .066 - np.clip(D[:, 1] + .13, 0, .3) * .46); v = np.clip(.5 + s / .06, 0, 1)
for q, uv in zip(d['caras'], d['uv']):
    if max(q) >= 13380 or D[q, 2].min() < zt - .30: continue
    for t in ((0, 1, 2), (0, 2, 3)):
        p = np.stack([uv[list(t), 0], 1 - uv[list(t), 1]], 1) * T; a = np.floor(p.min(0)).astype(int) - 1; b = np.ceil(p.max(0)).astype(int) + 2; X, Y = np.meshgrid(np.arange(a[0], b[0]) + .5, np.arange(a[1], b[1]) + .5)
        M = np.array([p[1] - p[0], p[2] - p[0]]).T
        if abs(np.linalg.det(M)) < 1e-6: continue
        w = np.einsum('ij,jhw->ihw', np.linalg.inv(M), np.stack([X - p[0, 0], Y - p[0, 1]])); w0 = 1 - w[0] - w[1]; ok = (w0 > -.15) & (w[0] > -.15) & (w[1] > -.15) & (X < T) & (Y < T) & (X > 0) & (Y > 0)
        val = w0 * v[q[t[0]]] + w[0] * v[q[t[1]]] + w[1] * v[q[t[2]]]; im[Y[ok].astype(int), X[ok].astype(int)] = val[ok]
cv2.imwrite(f'{OUT}/unif_gorra.png', np.round(np.clip(im, 0, 1) * 255).astype(np.uint8)); print('gorra', (im > .5).mean().round(3))

# el cuero cabelludo completo del color del pelo (las raices dejan rayas de piel en la coronilla)
z = cv2.imread(f'{OUT}/piel_zonas.png'); m = cv2.GaussianBlur(cv2.resize(np.clip((im - .62) / .25, 0, 1), z.shape[1::-1]), (0, 0), 2); z[..., 2] = np.maximum(z[..., 2], (m * 255).astype(np.uint8)); cv2.imwrite(f'{OUT}/piel_zonas.png', z)
