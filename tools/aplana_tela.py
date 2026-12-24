"""Quita las manchas grandes que trae pintadas la foto de una prenda (sombras viejas que parecen mugre) y deja la trama.
La luz pareja se calcula sobre la malla, no sobre la foto: asi no se marca donde termina cada pedazo del atlas.
uso: python tools/aplana_tela.py prenda /tmp/malla.json [deja=.18]   (malla.json: {v:[x,y,z,u,v,...], i:[...]})"""
import sys, json, numpy as np, cv2
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
n, mj = sys.argv[1:3]; deja = float(sys.argv[3]) if len(sys.argv) > 3 else .18; R = f'demo/gente/tex/{n}.jpg'
D = json.load(open(mj)); D = D[[k for k in D if '_m.res' in k][0]]; V = np.array(D['v']); I = np.array(D['i']).reshape(-1, 3); im = cv2.imread(R).astype('f'); H, W = im.shape[:2]; g = im.mean(2)
M = np.zeros((H, W), 'f')
for t in I: cv2.fillConvexPoly(M, np.round(V[t][:, 3:5] * [W, H]).astype(np.int32), 1.0)
G = lambda x, s: cv2.GaussianBlur(x, (0, 0), s); loc = lambda s: G(g * M, s) / np.maximum(G(M, s), 1e-3); L = loc(9 * W / 1024)
P = np.round(V[:, :3] * 20000).astype(int); u, inv = np.unique(P, axis=0, return_inverse=True); inv = inv.ravel(); T = inv[I]; E = np.unique(np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1), axis=0); E = E[E[:, 0] != E[:, 1]]; m = len(u); A = coo_matrix((np.ones(2 * len(E)), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (m, m)).tocsr(); gr = np.maximum(np.asarray(A.sum(1)).ravel(), 1)
px = np.clip((V[:, 3] * W).astype(int), 0, W - 1), np.clip((V[:, 4] * H).astype(int), 0, H - 1); F = np.zeros(m); c = np.zeros(m); np.add.at(F, inv, L[px[1], px[0]]); np.add.at(c, inv, 1); F /= c; k, l = connected_components(A, directed=False); s = np.bincount(l); gran = s.argmax(); base = np.median(F[l == gran])
for _ in range(60): F = .5 * F + .5 * (A @ F) / gr
ex = np.where(l == gran, deja, .7); Tm = base * (F / base) ** ex; print(n, 'piezas', k, 'base', round(float(base), 1), 'variacion antes', round(float(F[l == gran].std() / base), 3), 'despues', round(float(Tm[l == gran].std() / base), 3))
rng = np.random.default_rng(0); w = rng.random((160, 2)); w = np.where(w.sum(1, keepdims=True) > 1, 1 - w, w); w = np.concatenate([1 - w.sum(1, keepdims=True), w], 1); uv = np.einsum('kj,fjd->fkd', w, V[I][:, :, 3:5]).reshape(-1, 2); tv = np.einsum('kj,fj->fk', w, Tm[T]).ravel(); ii = np.clip((uv[:, 1] * H).astype(int), 0, H - 1), np.clip((uv[:, 0] * W).astype(int), 0, W - 1); a = np.zeros((H, W), 'f'); b = np.zeros((H, W), 'f'); np.add.at(a, ii, tv.astype('f')); np.add.at(b, ii, 1)
q = G(a, 1.2) / np.maximum(G(b, 1.2), 1e-4); hay = G(b, 1.2) > 1e-3; q[~hay] = base; fino = np.clip(g / np.maximum(L, 4), .72, 1.28); o = np.where(M > 0, fino * q, 0).astype('f')
for sg in (1.5, 3, 6, 14, 40): y = G(o * (M > 0), sg) / np.maximum(G((M > 0).astype('f'), sg), 1e-3); o = np.where(M > 0, o, np.where((G((M > 0).astype('f'), sg) > .02) & (o == 0), y, o))
o[o == 0] = base; cv2.imwrite(R, np.clip(np.dstack([o] * 3) + .5, 0, 255).astype('u1'), [1, 94])
