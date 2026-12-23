"""Vuelve a pintar en las fotos de las caras el pelo al ras (patilla, arriba de la oreja, nuca) segun peina.pinta, sin rehacer las cabezas.
godot --headless --script tools/pelo/orilla.gd ; python tools/pelo/orilla.py [avatar...]"""
import sys, json, numpy as np, cv2
sys.path.insert(0, __file__.rsplit('/', 1)[0]); quiere = sys.argv[1:]; sys.argv = sys.argv[:1]
import peina as pc
R = 'demo/rostros/'; A = json.load(open(R + 'rostros.json'))['avatares']; G = lambda x, k: cv2.GaussianBlur(x, (0, 0), k); SS = pc.SS; n_ = 1024
for a in A:
    if 'calva' not in A[a] or a == 'm_adult_12' or (quiere and a not in quiere): continue
    b = open(f'/tmp/orilla_{a}.bin', 'rb').read(); nv, ni = np.frombuffer(b[:8], 'i4'); V = np.frombuffer(b[8:8 + nv * 20], 'f4').reshape(-1, 5); I = np.frombuffer(b[8 + nv * 20:], 'i4').reshape(-1, 3); g = A[a]['g']; Cb = pc.C[g]; ka = A[a].get('talla', 1.0)
    rng = np.random.default_rng(0); w = rng.random((60, 2)); w = np.where(w.sum(1, keepdims=True) > 1, 1 - w, w); w = np.concatenate([1 - w.sum(1, keepdims=True), w], 1); P = np.einsum('kj,fjd->fkd', w, V[I].astype(float)).reshape(-1, 5)
    ii = (np.clip((P[:, 4] * n_).astype(int), 0, n_ - 1), np.clip((P[:, 3] * n_).astype(int), 0, n_ - 1)); AE = np.zeros((n_, n_, 3), 'f'); pes = np.zeros((n_, n_), 'f'); np.add.at(AE, ii, P[:, :3].astype('f')); np.add.at(pes, ii, 1); k = G(pes, 1.2) + 1e-6; Q = np.dstack([G(AE[..., i], 1.2) / k for i in range(3)]); hay = G((pes > 0).astype('f'), 2) > .05
    d = Q - Cb; r = np.linalg.norm(d, axis=2); az, el = pc.polar(d / np.maximum(r, 1e-6)[..., None]); s = pc.radio(g, d / np.maximum(r, 1e-6)[..., None]) * ka; an = np.abs((az + 180) % 360 - 180)
    rn = np.random.default_rng(5); tr = G(rn.random((n_, n_)).astype('f'), .8); tr = cv2.GaussianBlur(tr, (0, 0), sigmaX=.6, sigmaY=5); tr = (tr - tr.mean()) / tr.std(); oreja = (r > s + .0035) & (an > 60) & (an < 114) & (el < 6) & (el > -48)
    hn = G((pc.pinta(g, az, el, tr) * (el > -57) * ~oreja * hay).astype('f'), .7)
    sp = cv2.imread(R + f'tex/{a}_s.png'); vieja = sp[..., 1].astype('f') / 255; lado = SS(42, 50, an) * hay; nueva = vieja * (1 - lado) + hn * lado; c = cv2.imread(R + f'tex/{a}_c.jpg').astype('f') / 255
    # donde ahora hay pelo y antes piel, la foto toma el gris de la raiz (solo donde ya es tupido); donde se quito, se queda la piel de alrededor
    up = lambda x: cv2.resize(x.astype('f'), (c.shape[1], c.shape[0]), interpolation=cv2.INTER_LINEAR); gana = up(np.clip(SS(.55, .95, nueva) - SS(.35, .75, vieja), 0, 1))[..., None]; c = c * (1 - gana) + .34 * gana
    cv2.imwrite(R + f'tex/{a}_c.jpg', np.clip(c * 255 + .5, 0, 255).astype('u1'), [1, 95]); sp[..., 1] = np.clip(nueva * 255 + .5, 0, 255).astype('u1'); cv2.imwrite(R + f'tex/{a}_s.png', sp); print(a, 'pelo pintado', round(float(vieja.mean()), 4), '->', round(float(nueva.mean()), 4), flush=True)
