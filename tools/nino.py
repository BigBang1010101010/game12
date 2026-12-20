"""El nino de tres anos, sentado en el tapete. Un archivo por genero, con formas para mezclar
el origen de los padres (como el bebe) y dos anclas: la cabeza y el cuello, para lo que aparece al elegir.
Uso: python tools/nino.py PAQUETE_MH SALIDA_DIR [vista.png]"""
import bpy, sys, glob, math, os
import numpy as np
from mathutils import Vector, Matrix, Euler
MH, OUT = sys.argv[1:3]; VISTA = sys.argv[3] if len(sys.argv) > 3 else ''
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
MPD = '/tmp/mpfb2/src/mpfb/data'; f1 = lambda p: sorted(glob.glob(p))[0]; sc = bpy.context.scene
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'demo', 'personajes', 'tex')
# sentado en el piso, piernas al frente un poco abiertas, manos en el regazo (mira hacia -Y)
SENTADO = {'spine_01': (0, -.12, .99), 'spine_02': (0, -.08, 1), 'spine_03': (0, -.02, 1), 'neck_01': (0, -.08, 1), 'head': (0, -.1, .99),
           'thigh_l': (.32, -.94, .06), 'thigh_r': (-.3, -.95, .06), 'calf_l': (.18, -.98, -.06), 'calf_r': (-.16, -.98, -.06), 'foot_l': (.2, -.2, .96), 'foot_r': (-.2, -.2, .96),
           'upperarm_l': (.22, -.3, -.93), 'upperarm_r': (-.22, -.3, -.93), 'lowerarm_l': (-.15, -.95, -.25), 'lowerarm_r': (.15, -.95, -.25), 'hand_l': (-.25, -.95, -.15), 'hand_r': (.25, -.95, -.15)}
ORDEN = ['spine_01', 'spine_02', 'spine_03', 'neck_01', 'head', 'upperarm_l', 'upperarm_r', 'lowerarm_l', 'lowerarm_r', 'hand_l', 'hand_r', 'thigh_l', 'thigh_r', 'calf_l', 'calf_r', 'foot_l', 'foot_r']
ROPA = {'m': ('male_casualsuit02', 'sueter'), 'f': ('male_casualsuit02', 'sueter')}
PELO = {'m': 'short02', 'f': 'ponytail01'}
TIPOS = ('Clothes', 'Hair', 'Eyes', 'Eyebrows', 'Eyelashes')

def crea(g, raza):
    md = TS.get_default_macro_info_dict(); md.update(gender=1.0 if g == 'm' else 0.0, age=.0375, weight=.6, muscle=.35, height=.5)
    md['race'].update(asian=raza[0], caucasian=raza[1], african=raza[2]); o = HS.create_human(macro_detail_dict=md)
    TS.load_target(o, f'{MPD}/targets/expression/units/caucasian/mouth-corner-puller.target.gz', weight=.45, name='sonrisa')
    HS.set_character_skin(f1(f'{MH}/skins/young_caucasian_{"male" if g == "m" else "female"}/*.mhmat'), o, skin_type='MAKESKIN')
    r = HS.add_builtin_rig(o, 'game_engine')
    piezas = {}
    for pat, t in ((f'{MH}/clothes/{ROPA[g][0]}/*.mhclo', 'Clothes'), (f'{MH}/hair/{PELO[g]}/*.mhclo', 'Hair'), (f'{MH}/eyes/high-poly/*.mhclo', 'Eyes'),
                   (f'{MH}/eyebrows/eyebrow00{1 if g == "m" else 2}/*.mhclo', 'Eyebrows'), (f'{MH}/eyelashes/*/*.mhclo', 'Eyelashes')):
        antes = set(bpy.data.objects); HS.add_mhclo_asset(f1(pat), o, asset_type=t, subdiv_levels=0, material_type='MAKESKIN')
        nuevo = [x for x in bpy.data.objects if x not in antes and x.type == 'MESH']; piezas[t] = nuevo[0]
    bpy.context.view_layer.objects.active = r; bpy.ops.object.mode_set(mode='POSE')
    for b in r.pose.bones: b.rotation_mode = 'QUATERNION'
    for n in ORDEN:
        pb = r.pose.bones.get(n)
        if pb is None: continue
        bpy.context.view_layer.update(); rest = r.data.bones[n].matrix_local.to_3x3(); q = (rest @ Vector((0, 1, 0))).rotation_difference(Vector(SENTADO[n]).normalized())
        pb.matrix = Matrix.LocRotScale(pb.head.copy(), q.to_matrix() @ rest, None)
    for b in r.pose.bones:
        if any(f in b.name for f in ('index', 'middle', 'ring', 'pinky')): b.rotation_quaternion = Euler((math.radians(25), 0, 0)).to_quaternion()
    bpy.ops.object.mode_set(mode='OBJECT'); bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get(); vs = {}
    for k, ob in [('Cuerpo', o)] + list(piezas.items()):
        ev = ob.evaluated_get(dg); m = ev.to_mesh(); vs[k] = np.array([(ev.matrix_world @ v.co)[:] for v in m.vertices]); ev.to_mesh_clear()
    cab = r.matrix_world @ r.pose.bones['head'].tail; cue = r.matrix_world @ r.pose.bones['neck_01'].head; hd = r.matrix_world @ r.pose.bones['head'].head
    return o, r, piezas, vs, (Vector(cab), Vector(cue), Vector(hd))

def plano(ob, imagen, alfa=False, tinte=None):
    """Material sencillo para exportar: una sola imagen de color."""
    m = bpy.data.materials.new(ob.name + '_m'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .75
    if imagen is not None:
        t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = imagen; m.node_tree.links.new(t.outputs['Color'], b.inputs['Base Color'])
        if alfa: m.node_tree.links.new(t.outputs['Alpha'], b.inputs['Alpha']); m.surface_render_method = 'DITHERED'
    elif tinte: b.inputs['Base Color'].default_value = (*tinte, 1)
    ob.data.materials.clear(); ob.data.materials.append(m)

def imagen_de(ob):
    for m in ob.data.materials:
        if m and m.use_nodes:
            def todos(nt):
                for n in nt.nodes:
                    if n.type == 'GROUP' and n.node_tree: yield from todos(n.node_tree)
                    yield n
            for n in todos(m.node_tree):
                if n.type == 'TEX_IMAGE' and n.image and not any(w in n.image.name.lower() for w in ('normal', 'bump', 'sss', 'spec', 'rough')): return n.image
    return None

for g in ('m', 'f'):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    base, rig, piezas, V0, (cab, cue, hd) = crea(g, (.33, .34, .33))
    formas = {}
    for n, rz in (('asiatico', (1, 0, 0)), ('caucasico', (0, 1, 0)), ('africano', (0, 0, 1))):
        o, r, pz, v, _ = crea(g, rz); formas[n] = v
        for x in [o, r] + list(pz.values()): bpy.data.objects.remove(x)
    piso = min(v[:, 2].min() for v in V0.values())
    dg = bpy.context.evaluated_depsgraph_get(); finales = []
    # cuerpo: la textura de piel clara, el juego la oscurece con la melanina
    for k, ob in [('Cuerpo', base)] + list(piezas.items()):
        img = imagen_de(ob)
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); N = bpy.data.objects.new(k, me); sc.collection.objects.link(N)
        for vv in me.vertices: vv.co = Vector(V0[k][vv.index]) - Vector((0, 0, piso))
        for p in me.polygons: p.use_smooth = True
        if k == 'Clothes': img = bpy.data.images.load(f'{TEX}/{ROPA[g][1]}.png')
        if k == 'Hair': img = bpy.data.images.load(f'{TEX}/pelo_{PELO[g]}.png')
        plano(N, img, alfa=k in ('Hair', 'Eyebrows', 'Eyelashes'))
        if len(formas['asiatico'][k]) == len(me.vertices):
            N.shape_key_add(name='Basis')
            for n in formas:
                kb = N.shape_key_add(name=n)
                for i, vv in enumerate(kb.data): vv.co = Vector(formas[n][k][i]) - Vector((0, 0, piso))
        else: print('sin formas', k, len(me.vertices), len(formas['asiatico'][k]))
        finales.append(N)
    for x in [base, rig] + list(piezas.values()): bpy.data.objects.remove(x)
    raiz = bpy.data.objects.new('Nino', None); sc.collection.objects.link(raiz)
    for N in finales: N.parent = raiz
    for n, p in (('ancla_cabeza', cab), ('ancla_cuello', cue), ('ancla_cara', hd)):
        e = bpy.data.objects.new(n, None); sc.collection.objects.link(e); e.location = p - Vector((0, 0, piso)); e.parent = raiz
    print(g, 'alto', round(float(max(v[:, 2].max() for v in V0.values()) - piso), 3), 'cabeza', [round(x, 3) for x in cab - Vector((0, 0, piso))])
    if VISTA and g == 'm':
        cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 50
        cam.location = (.5, -1.4, .7); cam.rotation_euler = (math.radians(78), 0, math.radians(20))
        for i, (p, e) in enumerate((((-1, -1, 2), 200), ((1.5, -.5, 1), 80), ((0, 2, 2), 120))):
            l = bpy.data.objects.new(f'l{i}', bpy.data.lights.new(f'l{i}', 'POINT')); l.data.energy = e; l.location = p; sc.collection.objects.link(l)
        sc.render.engine = 'CYCLES'; sc.cycles.samples = 32; sc.render.resolution_x, sc.render.resolution_y = 480, 480; sc.render.filepath = VISTA
        bpy.ops.render.render(write_still=True); sys.exit()
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f'nino_{g}.glb'), export_morph=True, export_morph_normal=False, export_image_format='AUTO', export_yup=True, export_apply=False)
    print('LISTO', g)
