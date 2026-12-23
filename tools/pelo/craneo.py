"""Mapa radial de cada cabeza (acimut x elevacion) para sacar el craneo comun y la linea del pelo."""
import json, numpy as np, os
TMP = '/tmp/gente_bin'; C = {'m': np.array([0, 1.6545 + .030, .033]), 'f': np.array([0, 1.4655 + .030, .016])}
NA, NE = 120, 60   # 3 grados
def carga(P):
    m = META['mallas'][P]; b = np.fromfile(f'{TMP}/{P}.bin', 'u1'); r = {}
    for s in m['sups']:
        g = lambda k, t, n: np.frombuffer(b[s[k][0]:s[k][0] + s[k][1] * 4].tobytes(), t).reshape(-1, n)
        r[s['mat']] = dict(v=g('v', 'f4', 3), n=g('n', 'f4', 3), uv=g('uv', 'f4', 2), c=g('c', 'f4', 4), i=g('i', 'i4', 3))
    return r
META = json.load(open(TMP + '/meta_caras.json'))
def radial(s, c, q=None):
    v = s['v'] - c; f = s['i'] if q is None else s['i'][q]; rng = np.random.default_rng(1); a = rng.random((40, 2)); a = np.where(a.sum(1, keepdims=True) > 1, 1 - a, a); w = np.concatenate([1 - a.sum(1, keepdims=True), a], 1)
    p = np.einsum('kj,fjd->fkd', w, v[f]).reshape(-1, 3); h = np.einsum('kj,fj->fk', w, s['c'][:, 2][f]).reshape(-1); r = np.linalg.norm(p, axis=1); az = np.degrees(np.arctan2(p[:, 0], p[:, 2])) % 360; el = np.degrees(np.arcsin(np.clip(p[:, 1] / r, -1, 1)))
    ia = (az / 360 * NA).astype(int) % NA; ie = np.clip(((el + 90) / 180 * NE).astype(int), 0, NE - 1); R = np.zeros((NE, NA)); np.maximum.at(R, (ie, ia), r); n = np.zeros((NE, NA)); H = np.zeros((NE, NA)); np.add.at(n, (ie, ia), 1); np.add.at(H, (ie, ia), h)
    return np.where(n > 0, R, np.nan), np.where(n > 0, H / np.maximum(n, 1), np.nan)
if __name__ == '__main__':
    A = json.load(open('/home/claude/game12/demo/rostros/rostros.json'))['avatares']; D = {}
    for P in META['mallas']:
        a = P[7:]; g = A[a]['g']; s = carga(P); R, H = radial(s['rostro'], C[g]); D[a] = (g, 'mechon' in s, R, H)
    np.save('/tmp/radial.npy', D, allow_pickle=True)
    cort = [a for a in D if D[a][0] == 'm' and not D[a][1]]; print('cortos', cort)
    el = lambda e: int((e + 90) / 180 * NE); az = lambda x: int((x % 360) / 360 * NA)
    print('radio mm por elevacion (fila) y acimut 0 30 60 90 120 150 180, cortos: mediana / min / max')
    M = np.stack([D[a][2] for a in cort])
    for e in (85, 70, 55, 40, 25, 10, -5, -20, -35):
        print(e, ' '.join('%3.0f/%3.0f/%3.0f' % tuple(f(M[:, el(e), az(x)]) * 1000 for f in (np.nanmedian, np.nanmin, np.nanmax)) for x in (0, 30, 60, 90, 120, 150, 180)))
    print('pelo medio cortos'); Hm = np.nanmedian(np.stack([D[a][3] for a in cort]), 0)
    for e in (70, 60, 50, 45, 40, 35, 30, 25, 20, 15, 10, 5, 0, -5, -10, -15, -20, -25, -30, -35, -40, -50): print(e, ' '.join('%.2f' % Hm[el(e), az(x)] for x in range(0, 181, 15)))
    for g in 'mf':
        L = [a for a in D if D[a][0] == g]
        for a in L: print(a, 'frente30 %.0f sien %.0f mej %.0f | coron %.0f nuca20 %.0f lado20 %.0f' % tuple(np.nanmean(D[a][2][el(e), [az(x), az(-x)]]) * 1000 for x, e in ((8, 30), (45, 10), (40, -20), (0, 80), (175, 20), (90, 25))))
