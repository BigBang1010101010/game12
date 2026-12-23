"""Cielos de verdad: fotos HDRI de Poly Haven (CC0) -> demo/texturas/cielos/*.jpg y demo/datos/cielos.json
Se guarda la mitad de arriba, dividida entre su brillo medio y comprimida con x/(1+x); el juego la descomprime.
El disco del sol se recorta: ese lo pone la luz del juego. uso: python tools/cielos.py carpeta_con_hdr"""
import sys, json, cv2, numpy as np
C = {'alba': 'rosendal_park_sunset', 'manana': 'autumn_field', 'mediodia': 'kloofendal_48d_partly_cloudy', 'tarde': 'rustig_koppie',
     'dorado': 'kloppenheim_06', 'ocaso': 'industrial_sunset', 'morado': 'belfast_sunset', 'noche': 'qwantani_night', 'gris': 'kloofendal_overcast', 'nieve': 'snow_field'}
LU = np.array([.114, .587, .299], np.float32); R = {}
for k, n in C.items():
    a = cv2.imread(f'{sys.argv[1]}/{n}_puresky.hdr', cv2.IMREAD_UNCHANGED).astype(np.float32); h, w = a.shape[:2]
    L = cv2.GaussianBlur(a @ LU, (0, 0), 2); y, x = np.unravel_index(L[:h // 2].argmax(), (h // 2, w))
    med = float(np.median(a[:h // 2] @ LU)); u = a[:h // 2] / med
    # el sol: nada pasa de 9 veces el brillo medio y se suaviza la orilla del recorte
    l = (u @ LU)[..., None]; u = u * (np.minimum(l, 9 * (1 - np.exp(-l / 9)) + .0) / np.maximum(l, 1e-4))
    if k == 'noche':   # el resplandor de la foto se apaga: solo cielo y estrellas
        g = cv2.GaussianBlur(u, (0, 0), 24); u = np.maximum(u - g * .75, 0) + g.mean(axis=(0, 1)) * .25
    e = u / (1 + u); s = np.where(e <= .0031308, e * 12.92, 1.055 * np.power(np.maximum(e, 1e-6), 1 / 2.4) - .055)
    s = s * 255 + np.random.default_rng(4).uniform(-.5, .5, s.shape)   # grano minimo contra las bandas
    cv2.imwrite(f'demo/texturas/cielos/{k}.jpg', np.clip(s, 0, 255).astype(np.uint8), [1, 95])
    ab = u[int(h * .40):].reshape(-1, 3).mean(0)[::-1]; tod = u.reshape(-1, 3).mean(0)[::-1]
    R[k] = {'sol_u': round((x + .5) / w, 4), 'sol_alt': round(90 - 180 * (y + .5) / h, 1), 'horizonte': [round(float(v), 3) for v in ab], 'medio': [round(float(v), 3) for v in tod]}
json.dump(R, open('demo/datos/cielos.json', 'w'), indent=1)
for k, v in R.items(): print(k, v)
