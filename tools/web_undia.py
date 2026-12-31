#!/usr/bin/env python3
"""Arma la versión web de "Un día" (la demo de una hora), pensada primero para iPhone.

Uso: tools/web_undia.py GODOT carpeta_de_trabajo carpeta_salida

1. Copia solo los archivos que la demo abre (tools/web/undia_recursos.txt, sacado de partidas completas).
2. Baja el tamaño de las texturas y les quita los gestos a las caras de quien solo va pasando.
3. Importa con compresión de teléfono (ETC2 y ASTC), exporta y parte todo en pedazos comprimidos.
No toca el proyecto original.
"""
import hashlib, html, os, struct, re, shutil, subprocess, sys, glob, json, zipfile

S = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G, W, OUT = sys.argv[1:4]
SOLO = os.environ.get('SOLO', 'copia,importa,exporta,empaca').split(',')
# caras que se ven de cerca: elenco y opciones del jugador
CERCA = 'm_adult_16 f_adult_08 sports_m_03 f_party_01 business_f_01 business_m_02 f_adult_13 business_m_05 f_party_02 sports_f_02 f_adult_17 m_adult_11 business_m_03 m_adult_03 sports_m_02 f_adult_15 f_adult_14 business_f_03 m_adult_01 m_adult_02 base_m m_adult_20'.split()

def copia(p):
    a, b = os.path.join(S, p), os.path.join(W, p)
    if not os.path.exists(a):
        return print('  no existe', p)
    os.makedirs(os.path.dirname(b), exist_ok=True)
    shutil.copyfile(a, b)
    for e in ('.import', '.uid'):
        if os.path.exists(a + e):
            shutil.copyfile(a + e, b + e)

def tope(p):
    """Lado máximo de cada textura en el teléfono (0 = como está)"""
    n = os.path.basename(p)
    if 'demo/rostros/tex/' in p:
        cara = re.sub(r'_[a-z]\.(jpg|png)$', '', n)
        if n.endswith('_c.jpg'):
            return 768 if cara in CERCA else 512   # en el teléfono una cara ocupa menos de 400 puntos
        return 512 if cara in CERCA else 256
    if 'demo/gente/tex/' in p:
        # de cerca se ve de la cintura para arriba
        return 1024 if re.match(r'(camisa|sueter|nordico|cuello_alto|sudadera|playera|traje|sastre|piel_)', n) and n.endswith('.jpg') else 512
    if 'demo/muebles/' in p:
        return 512
    if 'demo/texturas/hd/' in p:
        return 512 if n.endswith('_nr.jpg') else 1024
    return 0

def copia_codigo():
    # todo el código (es chico y unos archivos piden a otros), sin pruebas
    for r, _, fs in os.walk(os.path.join(S, 'demo')):
        for f in fs:
            q = os.path.relpath(os.path.join(r, f), S)
            if f.endswith(('.gd', '.gdshader', '.gdshaderinc')) and not re.search(r'/(prueba_|zz_)', q) and '/pruebas/' not in q:
                copia(q)
    # datos que se leen directo, sin pasar por el importador
    for g in ('arte/*.json', 'demo/datos/*.json', 'demo/datos/*.bin', 'demo/datos/*.txt', 'demo/rostros/*.json', 'demo/gente/*.json', 'demo/texturas/hd/*.json'):
        for a in glob.glob(os.path.join(S, g)):
            copia(os.path.relpath(a, S))

# SOLO=codigo,importa,exporta,empaca: cuando solo cambió el código o los datos (2 minutos en vez de 7)
if 'codigo' in SOLO:
    copia_codigo()

if 'copia' in SOLO:
    # lo ya importado se conserva: solo se vuelve a importar lo que cambió
    guarda = W.rstrip('/') + '_godot'
    if os.path.isdir(W + '/.godot') and not os.path.isdir(guarda):
        os.rename(W + '/.godot', guarda)
    shutil.rmtree(W, ignore_errors=True)
    os.makedirs(W)
    if os.path.isdir(guarda):
        os.rename(guarda, W + '/.godot')
    lista = [l.strip() for l in open(os.path.join(S, 'tools/web/undia_recursos.txt')) if l.strip() and l[0] != '#']
    # lo del prototipo viejo en 2D y los tenis de 154 mil triángulos no van
    lista = [p for p in lista if p.startswith(('demo/', 'arte/', 'assets/')) and 'ropa_lona' not in p]
    for p in lista:
        copia(p)
    copia_codigo()
    # los modelos gltf traen sus partes aparte
    for p in lista:
        if p.endswith('.gltf'):
            j = json.load(open(os.path.join(S, p)))
            for x in j.get('buffers', []) + j.get('images', []):
                if x.get('uri') and not x['uri'].startswith('data:'):
                    copia(os.path.join(os.path.dirname(p), x['uri']))
    copia('demo/inicio.tscn'); copia('demo/icono.png')
    t = open(os.path.join(S, 'project.godot')).read()
    t = t.replace('textures/vram_compression/import_s3tc_bptc=true', 'textures/vram_compression/import_s3tc_bptc=false').replace('textures/vram_compression/import_etc2_astc=false', 'textures/vram_compression/import_etc2_astc=true')
    t = t.replace('renderer/rendering_method="mobile"', 'renderer/rendering_method="gl_compatibility"')
    t = t.replace('run/main_scene="res://demo/arranque.tscn"', 'run/main_scene="res://demo/inicio.tscn"')
    t = re.sub(r'\[autoload\].*?(?=\n\[)', '', t, count=1, flags=re.S)
    open(os.path.join(W, 'project.godot'), 'w').write(t)
    e = open(os.path.join(S, 'export_presets.cfg')).read()
    e = e[:e.index('[preset.1]')]
    e = e.replace('custom_features=""', 'custom_features="undia"', 1).replace('for_desktop=true', 'for_desktop=false').replace('for_mobile=false', 'for_mobile=true')
    e = re.sub(r'include_filter="[^"]*"', 'include_filter="*.json,*.bin,*.txt,*.campo"', e, count=1)
    e = re.sub(r'exclude_filter="[^"]*"', 'exclude_filter="demo/muebles/*.bin"', e, count=1)
    open(os.path.join(W, 'export_presets.cfg'), 'w').write(e)
    n = 0
    for r, _, fs in os.walk(W):
        for f in fs:
            if not f.endswith(('.jpg.import', '.png.import')):
                continue
            a = os.path.join(r, f); t = open(a).read(); p = os.path.relpath(a[:-7], W); x = tope(p)
            if x:
                t = re.sub(r'process/size_limit=\d+', f'process/size_limit={x}', t); n += 1
            # la compresión fina (ASTC, el doble de grande) solo donde se nota: caras de cerca y pelo
            fina = (x == 768 and 'rostros' in p) or 'mechones' in p
            t = re.sub(r'compress/high_quality=\w+', 'compress/high_quality=' + str(fina).lower(), t)
            open(a, 'w').write(t)
    print('texturas con tope:', n)
    sh = os.path.join(W, 'aligera.gd')
    open(sh, 'w').write('''extends SceneTree
# Caras lejanas: sin gestos. Caras de cerca: los gestos se guardan como diferencias con la cara quieta, que casi todas son cero
const CERCA := %s
func _init():
	var d := "res://demo/rostros/mallas/"
	for f in DirAccess.get_files_at(d):
		if not f.ends_with(".res"):
			continue
		var cerca: bool = f.trim_prefix("rostro_").trim_suffix(".res") in CERCA
		var m: ArrayMesh = load(d + f)
		var r := ArrayMesh.new()
		if cerca:
			r.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
			for k in m.get_blend_shape_count():
				r.add_blend_shape(m.get_blend_shape_name(k))
		for s in m.get_surface_count():
			var fl := m.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			var a := m.surface_get_arrays(s)
			var bs := []
			if cerca:
				for x in m.surface_get_blend_shape_arrays(s):
					var v: PackedVector3Array = x[Mesh.ARRAY_VERTEX]
					for i in v.size():
						v[i] = (v[i] - a[Mesh.ARRAY_VERTEX][i]).snappedf(0.00002)
					var y := []
					y.resize(Mesh.ARRAY_MAX)
					y[Mesh.ARRAY_VERTEX] = v
					y[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
					y[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
					bs.append(y)
			r.add_surface_from_arrays(m.surface_get_primitive_type(s), a, bs, {}, fl)
			r.surface_set_name(s, m.surface_get_name(s))
		for k in m.get_meta_list():
			r.set_meta(k, m.get_meta(k))
		r.resource_name = m.resource_name
		ResourceSaver.save(r, d + f, ResourceSaver.FLAG_COMPRESS)
		print("ligera ", f)
	# pelo: las dos deformaciones (talla y volumen) guardaban todo otra vez; ahora solo la diferencia, y volumen no se usa aquí
	d = "res://demo/pelo/"
	for f in DirAccess.get_files_at(d):
		if not f.ends_with(".res"):
			continue
		var m: ArrayMesh = load(d + f)
		if m.get_blend_shape_count() == 0:
			continue
		var r := ArrayMesh.new()
		r.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
		for k in m.get_blend_shape_count():
			r.add_blend_shape(m.get_blend_shape_name(k))
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var bs := []
			var n := 0
			for x in m.surface_get_blend_shape_arrays(s):
				var v: PackedVector3Array = x[Mesh.ARRAY_VERTEX]
				for i in v.size():
					v[i] = (v[i] - a[Mesh.ARRAY_VERTEX][i]).snappedf(0.0001) if n == 0 else Vector3.ZERO
				n += 1
				var y := []
				y.resize(Mesh.ARRAY_MAX)
				y[Mesh.ARRAY_VERTEX] = v
				y[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
				y[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
				bs.append(y)
			var w: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in w.size():
				w[i] = (w[i] * 16384.0).round() / 16384.0
			a[Mesh.ARRAY_VERTEX] = w
			r.add_surface_from_arrays(m.surface_get_primitive_type(s), a, bs, {}, m.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			r.surface_set_name(s, m.surface_get_name(s))
		for k in m.get_meta_list():
			r.set_meta(k, m.get_meta(k))
		ResourceSaver.save(r, d + f, ResourceSaver.FLAG_COMPRESS)
		print("pelo ", f)
	quit()
''' % json.dumps(CERCA))
    subprocess.run([G, '--headless', '--path', W, '--script', 'aligera.gd'], stdout=open(os.path.join(W, 'aligera.log'), 'w'), stderr=subprocess.STDOUT)
    os.remove(sh)
    print('caras ligeras:', open(os.path.join(W, 'aligera.log')).read().count('ligera '), 'pelo:', open(os.path.join(W, 'aligera.log')).read().count('pelo '))

if 'importa' in SOLO:
    r = subprocess.run([G, '--headless', '--path', W, '--import'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True).stdout
    open(os.path.join(W, 'importa.log'), 'w').write(r)
    print('importado; errores:', len(re.findall(r'^(?:SCRIPT )?ERROR', r, re.M)))

if 'exporta' in SOLO:
    os.makedirs(os.path.join(W, 'build'), exist_ok=True)
    r = subprocess.run([G, '--headless', '--path', W, '--export-release', 'Web', os.path.join(W, 'build/index.html')], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True).stdout
    open(os.path.join(W, 'exporta.log'), 'w').write(r)
    print('exportado:', round(os.path.getsize(os.path.join(W, 'build/index.pck')) / 1e6, 1), 'MB; errores:', len(re.findall(r'^(?:SCRIPT )?ERROR', r, re.M)))

def parte(pck):
    """Separa el paquete: lo que hace falta para la portada y el prólogo, y lo demás en paquetes de unos 18 MB que
    llegan mientras se juega. En lo segundo solo va lo pesado (más de 40 KB) que no sale antes de la plaza."""
    inicio = set(open(os.path.join(S, 'tools/web/undia_inicio.txt')).read().split())
    norma = lambda n: re.sub(r'(-[0-9a-f]{32})\..*$', r'\1', n)
    base, d = struct.unpack('<QQ', pck[24:40])
    n = struct.unpack('<I', pck[d:d + 4])[0]
    p, F = d + 4, []
    for _ in range(n):
        l = struct.unpack('<I', pck[p:p + 4])[0]
        nom = pck[p + 4:p + 4 + l]; p += 4 + l
        o, t = struct.unpack('<QQ', pck[p:p + 16])
        F.append((nom, base + o, t, pck[p + 16:p + 36])); p += 36
    def arma(fs):
        cab, cuerpo, dirr = bytearray(pck[:112]), bytearray(), bytearray(struct.pack('<I', len(fs)))
        for nom, o, t, resto in fs:
            cuerpo += b'\0' * (-len(cuerpo) % 32)
            dirr += struct.pack('<I', len(nom)) + nom + struct.pack('<QQ', len(cuerpo), t) + resto
            cuerpo += pck[o:o + t]
        cuerpo += b'\0' * (-len(cuerpo) % 32)
        cab[24:40] = struct.pack('<QQ', 128, 128 + len(cuerpo))
        return bytes(cab) + b'\0' * 16 + bytes(cuerpo) + bytes(dirr)
    pesado = re.compile(r'\.(ctex|res|scn|oggvorbisstr|campo)$')
    A, B = [], []
    for f in F:
        nom = f[0].rstrip(b'\0').decode()
        (B if f[2] > 40000 and pesado.search(nom) and norma(nom) not in inicio else A).append(f)
    P, q = [], 0
    for f in B:
        if not P or q > 18e6:
            P.append([]); q = 0
        P[-1].append(f); q += f[2]
    return arma(A), [arma(x) for x in P]

if 'empaca' in SOLO:
    TAM = 20_000_000
    shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
    def zipea(n, nombre, b):
        z = zipfile.ZipFile(f'{OUT}/{n}.zip', 'w', zipfile.ZIP_DEFLATED, compresslevel=9)
        z.writestr(zipfile.ZipInfo(nombre, (2026, 1, 1, 0, 0, 0)), b, zipfile.ZIP_DEFLATED); z.close()
        return f'{n}.zip'
    B = os.path.join(W, 'build')
    for f in ('index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js'):
        if os.path.exists(f'{B}/{f}'):
            shutil.copy(f'{B}/{f}', OUT)
    wasm, pck = open(B + '/index.wasm', 'rb').read(), open(B + '/index.pck', 'rb').read()
    pck, luego = parte(pck)
    m = [zipea('motor', 'index.wasm', wasm)]
    lu = [zipea(f'luego_{i}', f'luego_{i}.pck', x) for i, x in enumerate(luego)]
    j = [zipea(f'juego_{i}', f'index.pck.{i}', pck[k:k + TAM]) for i, k in enumerate(range(0, len(pck), TAM))]
    t = open(os.path.join(S, 'tools/web/undia.html')).read()
    t = t.replace('<!--CREDITOS-->', html.escape(open(os.path.join(S, 'demo/datos/creditos_undia.txt')).read(), quote=False))
    a, b = t.index('/*PARTES*/'), t.index('/*FIN*/') + 7
    total = sum(os.path.getsize(f'{OUT}/{x}') for x in m + j)
    open(OUT + '/index.html', 'w').write(t[:a] + json.dumps({'motor': m, 'juego': j, 'luego': lu, 'pesoluego': sum(os.path.getsize(f'{OUT}/{x}') for x in lu), 'bytes': total, 'pck': len(pck), 'wasm': len(wasm), 'tam': TAM,
        'sellos': {x: hashlib.sha1(open(f'{OUT}/{x}', 'rb').read()).hexdigest()[:10] for x in m + j + lu}}) + t[b:])
    print('para empezar:', round(total / 1e6, 1), 'MB en', len(m + j), 'partes; mientras juegas:', round(sum(os.path.getsize(f'{OUT}/{x}') for x in lu) / 1e6, 1), 'MB en', len(lu))
