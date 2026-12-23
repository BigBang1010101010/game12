"""Cuanto cielo alcanza a ver cada pedazo de suelo (edificios y copas de arboles) -> demo/datos/oclusion.png (1 pixel = 0.5 m)
R = cielo visible entre edificios, G = sombra suave de las copas, B = altura del techo / 40 m. uso: python tools/oclusion.py"""
import json, struct, numpy as np, cv2
m = json.load(open('demo/datos/altura.json')); X0, Z0, AN, AL = m['x0'], m['z0'], int(m['an']), int(m['al']); K = 2
b = open('demo/modelos/campus.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); B = b[20 + n + 8:]
T = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}; C = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def acc(i):
    a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); t = T[a['componentType']]; c = C[a['type']]; s = v.get('byteStride', 0)
    if s and s != np.dtype(t).itemsize * c:
        return np.lib.stride_tricks.as_strided(np.frombuffer(B, np.uint8, offset=o, count=s * (a['count'] - 1) + np.dtype(t).itemsize * c), (a['count'], np.dtype(t).itemsize * c), (s, 1)).copy().view(t).reshape(-1, c)
    return np.frombuffer(B, t, a['count'] * c, o).reshape(-1, c)
tri = []
def baja(i, M):
    d = g['nodes'][i]
    L = np.eye(4)
    if 'matrix' in d: L = np.array(d['matrix']).reshape(4, 4).T
    else:
        if 'scale' in d: L[:3, :3] = np.diag(d['scale'])
        if 'rotation' in d:
            x, y, z, w = d['rotation']; R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]); L[:3, :3] = R @ L[:3, :3]
        if 'translation' in d: L[:3, 3] = d['translation']
    M = M @ L
    if 'mesh' in d:
        for p in g['meshes'][d['mesh']]['primitives']:
            if p.get('mode', 4) != 4: continue
            v = acc(p['attributes']['POSITION']) @ M[:3, :3].T + M[:3, 3]
            ix = acc(p['indices']).ravel() if 'indices' in p else np.arange(len(v)); t = v[ix.reshape(-1, 3)]
            tri.append(t[(t[:, :, 1].min(1) > 1.6)])
    for c in d.get('children', []): baja(c, M)
for r in g['scenes'][g.get('scene', 0)]['nodes']: baja(r, np.eye(4))
t = np.concatenate(tri); nor = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); ar = np.linalg.norm(nor, axis=1); t = t[(np.abs(nor[:, 1]) / np.maximum(ar, 1e-9) > .25) & (ar > .02)]
h = t[:, :, 1].mean(1); t = t[np.argsort(h)]; h = np.sort(h); H = np.zeros((AL * K, AN * K), np.float32); P = ((t[:, :, [0, 2]] - [X0, Z0]) * K * 16).round().astype(np.int32)
for q, v in zip(P, h): cv2.fillConvexPoly(H, q, float(v), lineType=cv2.LINE_8, shift=4)
print('triangulos', len(t), 'techo max', H.max(), 'ocupado', (H > 1).mean())
V = np.zeros_like(H); D = [1, 2, 3, 5, 7, 10, 14, 20, 28, 40]; N = 16
for a in range(N):
    c, s = np.cos(a * 2 * np.pi / N), np.sin(a * 2 * np.pi / N); top = np.zeros_like(H)
    for d in D:
        A = np.float32([[1, 0, -c * d * K], [0, 1, -s * d * K]]); top = np.maximum(top, cv2.warpAffine(H, A, (H.shape[1], H.shape[0]), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP * 0) / d)
    V += 1 / (1 + top * top)          # coseno cuadrado del horizonte: lo que llega de cielo desde ese lado
V /= N
A = np.zeros_like(H)
for a in json.load(open('demo/datos/campus.json'))['arboles']:
    r = np.clip(.5 + a[2] * .045, .6, 1.9) * 3.6; c = (int((a[0] - X0) * K * 16), int((a[1] - Z0) * K * 16)); cv2.circle(A, c, int(r * K * 16), 1.0, -1, cv2.LINE_AA, 4)
A = cv2.GaussianBlur(A, (0, 0), 1.6 * K)
V[H > 1.6] = np.nan   # debajo de los edificios se rellena con lo de la orilla para que el muro lo pueda leer
w = np.isfinite(V).astype(np.float32); f = np.nan_to_num(V); fb = cv2.GaussianBlur(f, (0, 0), 1.5 * K) / np.maximum(cv2.GaussianBlur(w, (0, 0), 1.5 * K), 1e-3); V = np.where(w > 0, f, np.clip(fb, .25, 1))
V = cv2.GaussianBlur(V, (0, 0), 1.0)
out = np.dstack([np.clip(H / 40, 0, 1), np.clip(A, 0, 1), np.clip(V, 0, 1)]); cv2.imwrite('demo/datos/oclusion.png', (out * 255).round().astype(np.uint8)); print(out.shape, 'cielo medio %.2f minimo %.2f' % (V.mean(), V.min()))
cv2.imwrite('/tmp/ocl.jpg', cv2.resize((out[1000:1500, 700:1300] * 255).astype(np.uint8), (900, 750)))
