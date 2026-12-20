"""Prepara piel, ropa y pelo a partir del paquete CC0 de MakeHuman: quita logos,
crea sueter, sudadera, abrigo y camisa, y deja en alfa la zona que se puede tenir.
Uso: python tools/ropa.py RUTA_PAQUETE demo/personajes/tex"""
import sys, glob, numpy as np, cv2
P, OUT = sys.argv[1], sys.argv[2]; S = 1024
def lee(pat, s=S): return cv2.resize(cv2.imread(glob.glob(f'{P}/{pat}')[0], -1), (s, s), interpolation=cv2.INTER_AREA)
def ruido(s, n, sem): return cv2.resize(np.random.default_rng(sem).random((n, n)).astype(np.float32), (s, s), interpolation=cv2.INTER_CUBIC)
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
def sombra(g, m, r=30):
    """iluminacion suave de la prenda original, sin dibujos"""
    g = g.astype(np.float32); k = cv2.GaussianBlur(g * m, (0, 0), r) / np.maximum(cv2.GaussianBlur(m, (0, 0), r), 1e-3); return np.clip(k / max(np.median(k[m > .5]), 1), .75, 1.2)
def guarda(n, rgb, m, t=512):
    a = np.dstack([np.clip(rgb, 0, 255), np.clip(m, 0, 1) * 255]).astype(np.uint8); cv2.imwrite(f'{OUT}/{n}.png', cv2.resize(a, (t, t), interpolation=cv2.INTER_AREA))
g3 = lambda v: np.repeat(v[..., None], 3, 2)
im = lee('clothes/male_casualsuit02/*diffuse.png')[..., :3].astype(np.float32); hsv = cv2.cvtColor(im.astype(np.uint8), cv2.COLOR_BGR2HSV); caja = np.zeros((S, S), np.float32); caja[:, :] = 1; caja[int(.405 * S):, :int(.735 * S)] = 0; caja[int(.405 * S):int(.62 * S), int(.70 * S):int(.79 * S)] = 0
jean = (hsv[..., 1] < 150) & (caja < .5); m = 1 - cv2.morphologyEx(jean.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9))).astype(np.float32); m = np.maximum(m, caja); m[(yy > .405 * S) & (xx < .735 * S) & (hsv[..., 1] < 165)] = 0
som = sombra(im[..., 0], m); punto = 1 + .16 * np.sin(xx * 2 * np.pi / 7) * (.6 + .4 * np.sin(yy * 2 * np.pi / 5)); v = 190 * som * punto * (.93 + .14 * ruido(S, 60, 1))
borde = np.zeros((S, S), bool); borde[int(.375 * S):int(.405 * S), :int(.72 * S)] = True
v = np.where(borde, 168 * (1 + .3 * np.sin(xx * 2 * np.pi / 9)), v); guarda('sueter', im * (1 - m[..., None]) + g3(v) * m[..., None], m)
v = 196 * som * (.9 + .2 * ruido(S, 300, 2)) * (.94 + .12 * ruido(S, 12, 3)); rgb = im * (1 - m[..., None]) + g3(v) * m[..., None]; mk = m.copy(); let = np.zeros((S, S), np.uint8); cx, cy = int(.56 * S), int(.205 * S)
def arco(txt, esc, gr):
    w = [cv2.getTextSize(c, cv2.FONT_HERSHEY_TRIPLEX, esc, gr)[0][0] + 1 for c in txt]; x = cx - sum(w) / 2
    for c, a in zip(txt, w): cv2.putText(let, c, (int(x), int(cy + ((x + a / 2 - cx) / 130) ** 2 * 12)), cv2.FONT_HERSHEY_TRIPLEX, esc, 255, gr, cv2.LINE_AA); x += a
arco('WEXCOMBE', 0.84, 4); l = let.astype(np.float32) / 255; rgb = rgb * (1 - l[..., None]) + np.array([196, 222, 236], np.float32) * l[..., None]; guarda('sudadera', rgb, mk * (1 - l), 1024)
im = lee('clothes/male_casualsuit05/*diffuse.png').astype(np.float32); c = im[..., :3]; h = cv2.cvtColor(c.astype(np.uint8), cv2.COLOR_BGR2HSV); jean = ((h[..., 0] > 95) & (h[..., 0] < 125) & (h[..., 1] > 35) & (yy > .55 * S) & (xx < .62 * S)); jean = cv2.morphologyEx(jean.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((25, 25))) > 0
gris = c.max(2); verde = (h[..., 1] < 70) & (gris > 22) & (gris < 120) & ~jean; verde = cv2.morphologyEx(verde.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9))); cam = np.zeros((S, S), bool)
for x0, y0, x1, y1 in ((0, .12, .20, .22), (.57, 0, .70, .31), (.83, .25, .97, .56), (.60, .55, .81, .64)): cam[int(y0 * S):int(y1 * S), int(x0 * S):int(x1 * S)] = True
verde[cam] = 0; v = np.clip(gris * 2.35, 60, 235); sh = 214 * (.96 + .08 * np.sin(xx * 2 * np.pi / 9)); rgb = c.copy(); rgb[cam] = (g3(sh) * np.array([.93, .97, 1.]))[cam]; vm = cv2.dilate(verde, np.ones((5, 5))).astype(np.float32) * (~jean) * (~cam); rgb = np.where(vm[..., None] > 0, g3(v), rgb); guarda('abrigo', rgb, vm, 1024)
im = lee('clothes/male_casualsuit03/*diffuse.png')[..., :3].astype(np.float32); h = cv2.cvtColor(im.astype(np.uint8), cv2.COLOR_BGR2HSV); jean = (h[..., 0] > 95) & (h[..., 0] < 125) & (h[..., 1] > 35) & (yy < .6 * S); jean = cv2.morphologyEx(jean.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((31, 31))) > 0; m = (~jean).astype(np.float32)
v = 205 * (.95 + .1 * ruido(S, 40, 5)) * (1 + .05 * np.sin((xx + yy) * 2 * np.pi / 6)); guarda('camisa', im * (1 - m[..., None]) + g3(v) * m[..., None], m)
im = lee('clothes/male_casualsuit01/*diffuse.png')[..., :3].astype(np.float32); b = im[..., 0] - im[..., 2]; m = cv2.GaussianBlur(((b > 14)).astype(np.float32), (0, 0), 2); m[(yy < .31 * S) & (xx < .3 * S)] = 0; m[:, int(.36 * S):int(.71 * S)] = 0; v = np.clip(im.max(2) * 1.9, 0, 235); guarda('mezclilla', im * (1 - m[..., None]) + g3(v) * m[..., None], m)
im = lee('clothes/female_elegantsuit01/*diffuse.png')[..., :3].astype(np.float32); h = cv2.cvtColor(im.astype(np.uint8), cv2.COLOR_BGR2HSV); falda = np.zeros((S, S), bool); falda[int(.17 * S):int(.56 * S), :int(.79 * S)] = True; falda[int(.5 * S):, :int(.15 * S)] = False; m = (~falda).astype(np.float32); v = 208 * (.95 + .1 * ruido(S, 40, 6)); rgb = np.where(falda[..., None], im * np.array([.75, .72, .78]), g3(v)); guarda('blusa', rgb, m)
guarda('traje', lee('clothes/male_elegantsuit01/*diffuse.png')[..., :3].astype(np.float32) * 1.15, np.zeros((S, S)))
for i in (1, 3, 4, 5, 6): guarda(f'zapato{i}', lee(f'clothes/shoes0{i}/*diffuse*.png')[..., :3].astype(np.float32), np.zeros((S, S)), 256)
for n in ('afro01', 'bob01', 'braid01', 'long01', 'ponytail01', 'short01', 'short02', 'short03', 'short04'):
    t = lee(f'hair/{n}/*diffuse*.png'); a = t[..., 3:] if t.shape[2] == 4 else np.full((S, S, 1), 255, np.uint8); g = t[..., :3].max(2).astype(np.float32); sel = a[..., 0] > 100; md = np.median(g[sel]); g = np.clip(g / max(md, 1) * 118, 0, 255); cv2.imwrite(f'{OUT}/pelo_{n}.png', cv2.resize(np.dstack([g, g, g, a[..., 0]]).astype(np.uint8), (512, 512), interpolation=cv2.INTER_AREA))
cv2.imwrite(f'{OUT}/ceja.png', cv2.resize(lee('eyebrows/eyebrow001/*.png'), (128, 128)))
for n in ('brown', 'blue', 'green'): cv2.imwrite(f'{OUT}/ojo_{n}.png', cv2.resize(lee(f'eyes/materials/{n}_eye.png')[..., :3], (256, 256)))
def tapar(x):
    """el torso y las piernas siempre van cubiertos por la ropa: se dejan de un solo color"""
    x = x.copy().astype(np.float32); c = np.median(x[int(.30 * S):int(.36 * S), int(.2 * S):int(.45 * S)].reshape(-1, 3), 0); m = np.zeros((S, S), np.float32); m[int(.17 * S):int(.80 * S), :int(.585 * S)] = 1; m[int(.45 * S):int(.88 * S), int(.0 * S):int(.585 * S)] = 1; m = cv2.GaussianBlur(m, (0, 0), 9)[..., None]; return x * (1 - m) + c * m
for s, g in (('female', 'f'), ('male', 'm')):
    c, a, k = [lee(f'skins/young_{r}_{s}/*diffuse*.png')[..., :3].astype(np.float32) for r in ('caucasian', 'african', 'asian')]
    L = lambda t, base=c: cv2.imwrite
    for n, x in dict(claro=c, medio=c * .70 + a * .30, moreno=c * .44 + a * .56, oscuro=a, asia=k).items():
        if n == 'medio': x = x * np.array([.90, .97, 1.02])
        if n == 'moreno': x = x * np.array([.88, .97, 1.04])
        if n == 'oscuro': x = np.clip(x * 1.12, 0, 255)
        cv2.imwrite(f'{OUT}/piel_{g}_{n}.jpg', tapar(np.clip(x, 0, 255)).astype(np.uint8), [1, 90])
cv2.imwrite(f'{OUT}/piel_m_mayor.jpg', tapar(lee('skins/old_caucasian_male/*diffuse*.png')[..., :3]).astype(np.uint8), [1, 90]); cv2.imwrite(f'{OUT}/piel_f_mayor.jpg', tapar(lee('skins/middleage_caucasian_female/*diffuse*.png')[..., :3]).astype(np.uint8), [1, 90]); cv2.imwrite(f'{OUT}/piel_f_adulta.jpg', tapar(lee('skins/middleage_african_female/*diffuse*.png')[..., :3]).astype(np.uint8), [1, 90])
