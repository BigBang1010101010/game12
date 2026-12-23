"""Cierra los huecos sueltos de lo que tapa cada prenda: una isla de piel visible rodeada de tela (la axila, un doblez del
codo) no se ve nunca de frente, pero asoma al sentarse. uso: python tools/tapa_islas.py"""
import numpy as np, cv2, glob, json
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
d = np.load('/tmp/gente.npz'); N = 13380; Q = d['caras']; Q = Q[(Q < N).all(1)]
a = np.concatenate([Q[:, [0, 1]], Q[:, [1, 2]], Q[:, [2, 3]], Q[:, [3, 0]]]); HU = [str(x) for x in d['m_huesos']]; W = d['m_pesos'][:N].astype(float); T = d['m_T'][:N].astype(float)
P = json.load(open('demo/gente/prendas.json'))
fin = np.zeros(N); 
for i, h in enumerate(HU):
    if h.startswith(('hand', 'index', 'middle', 'ring', 'pinky', 'thumb', 'head', 'neck', 'foot', 'ball', 'calf')): fin += W[:, i]
for f in sorted(glob.glob('demo/gente/tex/*_tapa.png')):
    n = f.split('/')[-1][:-9]; tipo = P.get(n, {}).get('tipo', '?')
    if tipo not in ('arriba', 'completo', 'abajo'): continue
    M = cv2.imread(f, 0); t = M.ravel()[:N] > 127; e = ~t[a[:, 0]] & ~t[a[:, 1]]; g = coo_matrix((np.ones(e.sum()), (a[e, 0], a[e, 1])), (N, N)); k, l = connected_components(g, directed=False)
    usa = np.zeros(N, bool); usa[a.ravel()] = True; cierra = np.zeros(N, bool); r = []
    for c in np.unique(l[~t & usa]):
        q = (l == c) & ~t
        if q.sum() < 220 and fin[q].max() < .5:
            z = T[q]; cierra |= q; r.append((int(q.sum()), z.mean(0).round(2).tolist()))
    if cierra.any():
        M2 = M.copy().ravel(); M2[np.flatnonzero(cierra)] = 255; cv2.imwrite(f, M2.reshape(M.shape)); print(n, tipo, 'tapaba', int(t.sum()), 'cierra', r[:8])
# la sudadera se media con la capucha y el cierre abiertos y casi no tapaba: toma lo del sueter menos el escote
def lee(n): return cv2.imread(f'demo/gente/tex/{n}_tapa.png', 0).ravel()[:N] > 127
s, u = lee('sudadera'), lee('sueter'); esc = (np.abs(T[:, 0]) < .105) & (T[:, 1] < -.015) & (T[:, 2] > 1.17); cuello = T[:, 2] > 1.455; junto = (T[:, 2] > 1.446) & (np.abs(T[:, 0]) < .137); s2 = (s | (u & ~esc & ~cuello)) & ~junto   # junto al cuello la piel si se ve: ahi no se hunde
M = np.zeros(128 * 128, np.uint8); M[:N][s2] = 255; cv2.imwrite('demo/gente/tex/sudadera_tapa.png', M.reshape(128, 128)); print('sudadera', int(s.sum()), '->', int(s2.sum()))
