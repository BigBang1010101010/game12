"""Cabeza de Rocketbox (Microsoft, MIT) -> malla subdividida con expresiones. Uso: python cabeza.py CARPETA_AVATAR SALIDA.glb"""
import math, bpy, sys, glob, os, numpy as np, mathutils
A, OUT = sys.argv[1:3]; HOM = '/Male' in A or '_Male' in A; NIV = int(sys.argv[3]) if len(sys.argv) > 3 else 2
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=glob.glob(A + '/Export/*_facial.fbx')[0])
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]; o = [o for o in bpy.data.objects if o.type == 'MESH' and o.data.shape_keys][0]
print({b.name: tuple(round(v, 3) for v in arm.matrix_world @ b.head_local) for b in arm.data.bones if b.name in ('Bip01 Neck', 'Bip01 Head', 'Bip01 LEye', 'Bip01 L UpperArm', 'Bip01 Spine2')})
bpy.context.view_layer.objects.active = o; o.select_set(True); arm.data.pose_position = 'REST'
nom = [m.name for m in o.data.materials]; cuerpo = [i for i, n in enumerate(nom) if 'body' in n]
# solo cabeza y mechones
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
for p in o.data.polygons: p.select = p.material_index in cuerpo
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.delete(type='FACE'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5, use_sharp_edge_from_normals=False) if 0 else None
bpy.ops.mesh.customdata_custom_splitnormals_clear() if o.data.has_custom_normals else None
bpy.ops.mesh.tris_convert_to_quads(face_threshold=.9, shape_threshold=.9, uvs=True); bpy.ops.mesh.mark_sharp(clear=True); bpy.ops.object.mode_set(mode='OBJECT'); print('quads', len(o.data.polygons), 'verts', len(o.data.vertices))
kb = o.data.shape_keys.key_blocks
MEZ = {'parpadeo': {'AK_09_EyeBlinkLeft': 1, 'AK_10_EyeBlinkRight': 1}, 'boca': {'AK_25_JawOpen': .55, 'AK_34_MouthLowerDownLeft': .15, 'AK_35_MouthLowerDownRight': .15}, 'sonrisa': {'AK_44_MouthSmileLeft': .75, 'AK_45_MouthSmileRight': .75, 'AK_07_CheekSquintLeft': .4, 'AK_08_CheekSquintRight': .4, 'AK_19_EyeSquintLeft': .25, 'AK_20_EyeSquintRight': .25},
       'triste': {'AK_30_MouthFrownLeft': .7, 'AK_31_MouthFrownRight': .7, 'AK_03_BrowInnerUp': .7}, 'duda': {'AK_01_BrowDownLeft': .8, 'AK_05_BrowOuterUpRight': .7, 'AK_36_MouthPressLeft': .4, 'AK_37_MouthPressRight': .4}, 'sorpresa': {'AK_03_BrowInnerUp': .9, 'AK_04_BrowOuterUpLeft': .8, 'AK_05_BrowOuterUpRight': .8, 'AK_21_EyeWideLeft': .7, 'AK_22_EyeWideRight': .7, 'AK_25_JawOpen': .2},
       'u': {'AK_38_MouthPucker': .8, 'AK_32_MouthFunnel': .3}, 'mbp': {'AK_27_MouthClose': .1, 'AK_36_MouthPressLeft': .5, 'AK_37_MouthPressRight': .5}, 'e': {'AA_VI_11_E': 1}}
for k in kb: k.value = 0
for m in list(o.modifiers): o.modifiers.remove(m)
s = o.modifiers.new('s', 'SUBSURF'); s.levels = s.render_levels = NIV; s.boundary_smooth = 'PRESERVE_CORNERS'; s.uv_smooth = 'NONE'; s.use_limit_surface = False
def lee():
    dg = bpy.context.evaluated_depsgraph_get(); dg.update(); e = o.evaluated_get(dg); m = e.to_mesh(); a = np.zeros(len(m.vertices) * 3, 'f'); m.vertices.foreach_get('co', a); return a.reshape(-1, 3).copy(), m
# la subdivision encoge labios y parpados: se mueve la jaula hasta que la superficie pase por los puntos originales
nv = len(o.data.vertices); P0 = np.zeros(nv * 3, 'f'); kb[0].data.foreach_get('co', P0); P0 = P0.reshape(-1, 3); tot = np.zeros_like(P0)
for it in range(4):
    r = lee()[0][:nv]; d = (P0 - r) * .85; tot += d
    for k in kb:
        a = np.zeros(nv * 3, 'f'); k.data.foreach_get('co', a); k.data.foreach_set('co', a + d.ravel())
    o.data.vertices.foreach_set('co', (P0 + tot).ravel()); o.data.update(); print('ajuste', np.abs(d).max().round(3))
base, _ = lee(); formas = {}
for n, d in MEZ.items():
    for k, v in d.items(): kb[k].value = v
    formas[n] = lee()[0]
    for k in d: kb[k].value = 0
dg = bpy.context.evaluated_depsgraph_get(); dg.update(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); me.shape_keys and None
q = bpy.data.objects.new('cabeza', me); bpy.context.scene.collection.objects.link(q); q.matrix_world = o.matrix_world
q.shape_key_add(name='Basis')
for n, c in formas.items(): k = q.shape_key_add(name=n); k.data.foreach_set('co', c.ravel())
# islas: ojos y boca a materiales propios
import bmesh; bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); uv = bm.loops.layers.uv[0]; vis = set(); mats = [m.name for m in me.materials]; hi = [i for i, n in enumerate(mats) if 'head' in n][0]
for n in ('ojo', 'boca'): me.materials.append(bpy.data.materials.new(n)); mats.append(n)
for f in bm.faces:
    if f.index in vis or f.material_index != hi: continue
    pila = [f]; isla = []; vis.add(f.index)
    while pila:
        a = pila.pop(); isla.append(a)
        for ed in a.edges:
            for b in ed.link_faces:
                if b.index not in vis and b.material_index == hi: vis.add(b.index); pila.append(b)
    U = np.array([l[uv].uv for a in isla for l in a.loops]); c = np.mean([a.calc_center_median() for a in isla], 0); mu = U.mean(0); t = None
    if .20 < mu[0] < .36 and mu[1] < .17 and len(isla) < 3000 : t = 'ojo'
    elif mu[0] < .22 and mu[1] < .42: t = 'boca'
    print(len(isla), mu.round(2), c.round(3), t)
    if t:
        for a in isla: a.material_index = mats.index(t)
# los globos originales se quitan; se ponen globos nuevos con cornea, y pestanas que siguen al parpado
F0 = {n: np.array([k.data[i].co[:] for i in range(len(me.vertices))]) for n, k in [(k.name, k) for k in me.shape_keys.key_blocks]}
ojos = []; io = mats.index('ojo')
vs = [set(), set()]
for f in bm.faces:
    if f.material_index == io:
        for v in f.verts: vs[0 if v.co.x > 0 else 1].add(v.index)
B0 = F0['Basis']
for g in vs:
    P = B0[sorted(g)]; P = P[P[:, 1] < np.percentile(P[:, 1], 60)]; M = np.c_[2 * P, np.ones(len(P))]; x = np.linalg.lstsq(M, (P ** 2).sum(1), rcond=None)[0]; c = x[:3]; r = math.sqrt(x[3] + c @ c); ojos.append((c, r)); print('globo', c.round(2), round(r, 3))
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index == io], context='FACES'); bm.verts.ensure_lookup_table()
bm.to_mesh(me); bm.free()
import json; json.dump(dict(ojos=[(c.tolist(), r) for c, r in ojos]), open(OUT.replace('.glb', '.json'), 'w'))
for p in me.polygons: p.use_smooth = True
# orilla de los parpados = bordes abiertos cerca de cada globo
bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); rg = np.random.default_rng(3); PV = {n: [] for n in F0}; FC = []; UVs = []
for lado, (c, r) in enumerate(ojos):
    # borde del parpado: por cada columna de x, el punto que mas se asoma sobre el globo desde arriba y desde abajo
    D = B0 - c; di = np.linalg.norm(D, axis=1); nog = np.ones(len(B0), bool); nog[list(vs[0] | vs[1])] = False; cerca = np.where(nog & (di > .9 * r) & (di < 1.32 * r) & (D[:, 1] < -.35 * r))[0]
    print('cerca', len(cerca), (di[cerca] / r).min().round(2), D[cerca].min(0).round(2), D[cerca].max(0).round(2)); BORDE = {1: [], 0: []}
    for x0_ in np.linspace(-.92, .92, 27) * r:
        co = cerca[np.abs(D[cerca, 0] - x0_) < .055 * r]
        if len(co) < 2: continue
        # hueco mas grande en z alrededor del centro = abertura del ojo
        z = np.sort(D[co, 2]); h = np.diff(z); k = h.argmax()
        if h[k] < .10 * r: continue
        BORDE[1].append(co[np.argmin(np.abs(D[co, 2] - z[k + 1]))]); BORDE[0].append(co[np.argmin(np.abs(D[co, 2] - z[k]))])
    print('columnas', len(BORDE[1]), 'arriba z', (D[BORDE[1], 2] / r).round(2)[::4], 'abajo z', (D[BORDE[0], 2] / r).round(2)[::4])
    for arriba in (1, 0):
        S = list(dict.fromkeys(int(i) for i in BORDE[arriba])); S.sort(key=lambda i: B0[i][0])
        if len(S) < 4: continue
        N = (120 if HOM else 135) if arriba else (55 if HOM else 70)
        for t in np.linspace(.04, .96, N):
            u = np.clip(t + rg.normal(0, .006), .02, .98) * (len(S) - 1); a = int(u); b = min(a + 1, len(S) - 1); fr = u - a; ext = (t if lado == 0 else 1 - t)   # 1 = hacia la sien
            lar = (.62 + .38 * ext if arriba else .40 + .15 * ext) * rg.uniform(.78, 1.12) * r * (.40 if HOM else .54) * (1 if arriba else .85); an = (ext - .42) * .95 + rg.normal(0, .10); lat = (1 if lado == 0 else -1) * math.sin(an); base_i = len(PV['Basis'])
            for n in F0:
                R = F0[n][S[a]] * (1 - fr) + F0[n][S[b]] * fr; fu = (R - c); fu /= np.linalg.norm(fu); cie = np.clip(((B0[S[a]][2] - R[2]) / (r * .75)), 0, 1) if arriba else 0
                up = np.array([0, 0, 1.]) if arriba else np.array([0, 0, -1.]); d0 = fu * 1.0 + np.array([lat, 0, 0]) * .5 + up * (.05 - .55 * cie); d0 /= np.linalg.norm(d0); cur = up * ((.95 if arriba else .5) * (1 - 1.1 * cie)); an2 = (.0085 if HOM else .0115) * r * (1 if arriba else .7)
                for j in range(5):
                    g = j / 4; pt = R - fu * .02 * r + d0 * lar * g + cur * lar * .55 * g * g; w = an2 * (1 - g) ** .8 + 1e-4; side = np.array([1., 0, 0]); PV[n] += [pt - side * w, pt + side * w]
            for j in range(4): q0 = base_i + 2 * j; FC.append((q0, q0 + 1, q0 + 3, q0 + 2))
bm.free()
def objeto(nombre, formas_, caras, uvs, mat):
    m = bpy.data.meshes.new(nombre); m.from_pydata([tuple(p) for p in formas_['Basis']], [], caras); u = m.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', np.array([uvs[l.vertex_index] for l in m.loops], 'f').ravel()); ob = bpy.data.objects.new(nombre, m); bpy.context.scene.collection.objects.link(ob); ob.matrix_world = q.matrix_world.copy()
    mt = bpy.data.materials.new(mat); m.materials.append(mt)
    if len(formas_) > 1:
        ob.shape_key_add(name='Basis')
        for n in formas_:
            if n != 'Basis': ob.shape_key_add(name=n).data.foreach_set('co', np.array(formas_[n], 'f').ravel())
    for p in m.polygons: p.use_smooth = True
    return ob
extra = [objeto('pestanas', PV, FC, [(0, 0)] * len(PV['Basis']), 'pestana')]
for i, (c, r) in enumerate(ojos):
    # polo al frente (-Y); iris hundido y cornea abultada
    for nom_, cor in (('globo', 0), ('cornea', 1)):
        n1, n2 = 40, 64; V, U, F_ = [], [], []; iris = .46
        for a in range(n1 + 1):
            th = (a / n1) ** 1.25 * math.pi * (.62 if not cor else .24)
            for b in range(n2):
                ph = 2 * math.pi * b / n2; s_ = math.sin(th); y = -math.cos(th); rad = r * .985; bulto = 0
                if cor: bulto = .085 * max(0, 1 - (s_ / .56) ** 2) ** 1.0 + .004
                elif s_ < iris and th < 1.5: bulto = -.055 * (1 - (s_ / iris) ** 6)
                p3 = c + rad * np.array([s_ * math.cos(ph), y, s_ * math.sin(ph)]) + rad * bulto * np.array([0, -1, 0]); V.append(p3); U.append((.5 + .5 * s_ * math.cos(ph) if th < math.pi / 2 else .5 + (.5 + .1) * math.cos(ph) * .83, .5 + .5 * s_ * math.sin(ph) if th < math.pi / 2 else .5 + .5 * math.sin(ph)))
        for a in range(n1):
            for b in range(n2): F_.append(((a + 1) * n2 + b, (a + 1) * n2 + (b + 1) % n2, a * n2 + (b + 1) % n2, a * n2 + b))
        extra.append(objeto(f'{nom_}{i}', {'Basis': V}, F_, U, nom_))
bpy.ops.object.select_all(action='DESELECT'); q.select_set(True); [e.select_set(True) for e in extra]; bpy.context.view_layer.objects.active = q
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format='GLB', export_morph_normal=True, export_tangents=True, export_materials='EXPORT', export_image_format='NONE', export_skins=False, export_animations=False, export_apply=False)
print('tri', sum(len(p.vertices) - 2 for p in me.polygons), os.path.getsize(OUT) // 1024, 'KB')
