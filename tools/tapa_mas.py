"""Completa lo que cada prenda tapa del cuerpo: piel que queda debajo de la tela aunque el autor no la haya marcado
(si no, asoma por la axila o la espalda al mover los brazos). uso: python tools/tapa_mas.py (mismos argumentos que gente_mallas.py)"""
import sys, os
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gente_mallas.py')).read()
sys.argv = sys.argv[:6] + ['_nada_']; __file__ = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gente_mallas.py')
exec(src[:src.index("for n, c in C_.items():\n    p = Prenda")])
from scipy.spatial import cKDTree
FB = d['caras'] if 'caras' in d else None
def vecinos(F, n):
    from scipy.sparse import coo_matrix
    a = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]] + ([F[:, [2, 3]], F[:, [3, 0]]] if F.shape[1] == 4 else [])); m = coo_matrix((np.ones(len(a)), (a[:, 0], a[:, 1])), (n, n)).tocsr(); m = ((m + m.T) > 0).astype(np.float32); return m
for n, c in C_.items():
    if c['tipo'] not in ('arriba', 'completo', 'abajo'): continue
    p = Prenda(busca(c['de'])); ya = np.zeros(13380, bool); ya[[v for v in p.quita if v < 13380]] = True; nuevo = np.zeros(13380, bool); por_g = []
    for g in (c['g'] if c['g'] != 'u' else 'mf'):
        q = G[g]; T_ = q['T']; V = p.pon(T_); Fq = FQ if FQ.shape[1] in (3, 4) else FQ; nb = normales(T_, Fq); nb = nb / np.maximum(np.linalg.norm(nb, axis=1, keepdims=True), 1e-9)
        pts = np.concatenate([V, V[p.F].mean(1)]); k = cKDTree(pts); dd, ii = k.query(T_[:13380], k=6, distance_upper_bound=.045)
        cub = np.zeros(13380, bool)
        for j in range(6):
            ok = np.isfinite(dd[:, j]); of = np.zeros((13380, 3)); of[ok] = pts[ii[ok, j]] - T_[:13380][ok]; al = (of * nb[:13380]).sum(1); lat = np.linalg.norm(of - al[:, None] * nb[:13380], axis=1); cub |= ok & (al > -.012) & (lat < .016)
        A = vecinos(FQ[(FQ < 13380).all(1)], 13380); gr = np.maximum(np.asarray(A.sum(1)).ravel(), 1); t = cub | ya
        for _ in range(3): t = t & (np.asarray(A @ t.astype(np.float32)).ravel() / gr > .99) | ya      # se respetan cuello, puños y orilla de abajo
        por_g.append(t)
    t = np.logical_and.reduce(por_g) | ya; M = np.zeros((128, 128), np.uint8); id_ = np.flatnonzero(t); M[id_ // 128, id_ % 128] = 255; cv2.imwrite(f'{OUT}/tex/{n}_tapa.png', M); print(n, int(ya.sum()), '->', int(t.sum()))
