"""Ajusta como importa Godot las texturas del juego: comprimidas para la tarjeta grafica (ASTC en iPhone) y con
niveles de detalle. Correr despues del primer --import y volver a importar."""
import glob, re, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'demo'); n = 0
def pon(s, k, v): return re.sub(rf'^{re.escape(k)}=.*$', f'{k}={v}', s, flags=re.M)
for p in glob.glob(R + '/gente/tex/*.import') + glob.glob(R + '/texturas/hd/*.import') + glob.glob(R + '/muebles/**/*.import', recursive=True) + glob.glob(R + '/personajes/tex/*_detalle*.import') + glob.glob(R + '/texturas/*.import'):
    s = open(p).read(); b = os.path.basename(p)
    if 'importer="texture"' not in s: continue
    o = s; relieve = re.search(r'(_n\.png|_nr\.jpg|_nor|relieve|detalle|_normal)', b) is not None
    if '_tapa' in b: s = pon(s, 'compress/mode', 0); s = pon(s, 'mipmaps/generate', 'false')
    elif 'fachadas_muro' in b or 'zonas' in b: s = pon(s, 'compress/mode', 0); s = pon(s, 'mipmaps/generate', 'true')
    else: s = pon(s, 'compress/mode', 2); s = pon(s, 'mipmaps/generate', 'true'); s = pon(s, 'compress/high_quality', 'true' if relieve else 'false'); s = pon(s, 'compress/normal_map', 2)
    s = pon(s, 'detect_3d/compress_to', 0)
    if s != o: open(p, 'w').write(s); n += 1
print('ajustadas', n)
