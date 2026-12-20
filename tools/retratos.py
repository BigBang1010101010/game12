"""Fotos de los padres: cuerpos de MakeHuman con piel realista, renderizados con Cycles.
Uso: python tools/retratos.py PAQUETE_MH datos/padres.json SALIDA [ids...]"""
import bpy, sys, json, glob, math, os, random
MH, DATOS, OUT = sys.argv[1:4]; SOLO = sys.argv[4:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
MPD = '/tmp/mpfb2/src/mpfb/data'; f1 = lambda p: sorted(glob.glob(p))[0]
d = json.load(open(DATOS)); gente = [(p, 0) for p in d['madres']] + [(p, 1) for p in d['padres']]
# prenda (de las ya limpias en demo/personajes/tex) y su color
TEX = sys.argv[0].replace('tools/retratos.py', 'demo/personajes/tex')
PRENDA = {'sueter': 'male_casualsuit02', 'abrigo': 'male_casualsuit05', 'camisa': 'male_casualsuit03', 'mezclilla': 'male_casualsuit01', 'blusa': 'female_elegantsuit01'}
ROPA = {'rosa': ('blusa', (.55, .18, .22)), 'adaeze': ('camisa', (.85, .55, .2)), 'priya': ('sueter', (.25, .42, .45)), 'jiyeon': ('blusa', (.82, .8, .74)), 'mariana': ('sueter', (.75, .62, .45)), 'sarah': ('camisa', (.45, .55, .7)),
        'jorge': ('camisa', (.32, .38, .48)), 'emeka': ('mezclilla', (.4, .45, .5)), 'arjun': ('camisa', (.85, .82, .74)), 'minho': ('abrigo', (.2, .22, .25)), 'ahmed': ('sueter', (.45, .35, .28)), 'lucas': ('camisa', (.3, .5, .55))}
PELO = {'rosa': 'ponytail01', 'adaeze': 'afro01', 'priya': 'long01', 'jiyeon': 'braid01', 'mariana': 'long01', 'sarah': 'long01', 'jorge': 'short02', 'emeka': 'short04', 'arjun': 'short01', 'minho': 'short04', 'ahmed': 'short02', 'lucas': 'short04'}
COLPELO = {'sarah': (.42, .27, .13), 'priya': (.04, .03, .025), 'mariana': (.12, .07, .04), 'ahmed': (.06, .05, .045), 'lucas': (.04, .03, .03)}
FONDO = [(.55, .42, .33), (.42, .47, .45), (.52, .45, .38), (.38, .4, .48), (.5, .37, .33), (.45, .45, .4)]
VAR = [f for c in ('nose', 'chin', 'head', 'cheek', 'mouth', 'eyes') for f in sorted(glob.glob(f'{MPD}/targets/{c}/*.target.gz')) if not any(x in f for x in ('scale', 'angle', 'trans-', 'bag', 'epicanthus', 'push', 'fat', 'square', 'invertedtri'))]
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 64; sc.cycles.use_denoising = True; sc.render.resolution_x = 448; sc.render.resolution_y = 560
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.render.image_settings.file_format = 'JPEG'; sc.render.image_settings.quality = 90
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 85
def luz(n, tipo, e, loc, rot, color=(1, 1, 1), tam=1.0):
    l = bpy.data.objects.new(n, bpy.data.lights.new(n, tipo)); l.data.energy = e; l.location = loc; l.rotation_euler = [math.radians(a) for a in rot]; l.data.color = color
    if tipo == 'AREA': l.data.size = tam
    sc.collection.objects.link(l)
luz('clave', 'AREA', 170, (-1.3, -1.6, 2.0), (55, 0, -38), (1, .93, .85), 1.4)
luz('relleno', 'AREA', 30, (1.6, -1.2, 1.6), (65, 0, 50), (.85, .9, 1), 2.0)
luz('borde', 'AREA', 140, (.6, 1.2, 2.1), (-60, 0, 160), (1, .9, .8), .8)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; en = w.node_tree.nodes.new('ShaderNodeTexEnvironment'); en.image = bpy.data.images.load('/tmp/ph/autumn_park/autumn_park_2k.hdr'); bgw = w.node_tree.nodes['Background']; bgw.inputs['Strength'].default_value = .8; w.node_tree.links.new(en.outputs['Color'], bgw.inputs['Color'])
mp = w.node_tree.nodes.new('ShaderNodeMapping'); tc = w.node_tree.nodes.new('ShaderNodeTexCoord'); w.node_tree.links.new(tc.outputs['Generated'], mp.inputs['Vector']); w.node_tree.links.new(mp.outputs['Vector'], en.inputs['Vector'])
fondo = bpy.data.objects.new('fondo', bpy.data.meshes.new('fondo')); sc.collection.objects.link(fondo)
import bmesh
bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=3); bm.to_mesh(fondo.data); bm.free(); fondo.location = (0, 60, 1.4); fondo.hide_render = True; fondo.rotation_euler = (math.radians(90), 0, 0)
mf = bpy.data.materials.new('fondo'); mf.use_nodes = True; fondo.data.materials.append(mf)
for i, (p, g) in enumerate(gente):
    if SOLO and p['id'] not in SOLO: continue
    for o in [o for o in sc.objects if o.type in ('MESH', 'ARMATURE') and o.name != 'fondo']: bpy.data.objects.remove(o)
    md = TS.get_default_macro_info_dict(); r = p['raza']; edad = .5 + (p['edad'] - 25) / 65 * .5
    md.update(gender=float(g), age=edad, weight=.5 + random.Random(p['id']).uniform(-.05, .12), muscle=.5, height=.5); md['race'].update(asian=r[0], caucasian=r[1], african=r[2]); o = HS.create_human(macro_detail_dict=md)
    rd = random.Random(p['id'])
    for f in rd.sample(VAR, 14): TS.load_target(o, f, weight=rd.uniform(.12, .5), name='v_' + os.path.basename(f)[:40])
    TS.load_target(o, f'{MPD}/targets/expression/units/caucasian/mouth-corner-puller.target.gz', weight=.35, name='sonrisa')
    raza = 'african' if r[2] >= .5 else 'asian' if r[0] > .6 else 'caucasian'; sexo = 'male' if g else 'female'
    HS.set_character_skin(f1(f'{MH}/skins/young_{raza}_{sexo}/*.mhmat'), o, skin_type='ENHANCED_SSS')
    # brazos abajo, relajados
    r = HS.add_builtin_rig(o, 'game_engine'); bpy.context.view_layer.objects.active = r; bpy.ops.object.mode_set(mode='POSE')
    from mathutils import Vector, Matrix
    for n, dv in (('upperarm_l', (.16, .06, -1)), ('upperarm_r', (-.16, .06, -1)), ('lowerarm_l', (.05, -.25, -1)), ('lowerarm_r', (-.05, -.25, -1))):
        bpy.context.view_layer.update(); pb = r.pose.bones[n]; rest = r.data.bones[n].matrix_local.to_3x3(); q = (rest @ Vector((0, 1, 0))).rotation_difference(Vector(dv).normalized())
        pb.matrix = Matrix.LocRotScale(pb.head.copy(), q.to_matrix() @ rest, None)
    bpy.ops.object.mode_set(mode='OBJECT')
    prenda, tinte = ROPA[p['id']]
    for pat, t in ((f'{MH}/clothes/{PRENDA[prenda]}/*.mhclo', 'Clothes'), (f'{MH}/hair/{PELO[p["id"]]}/*.mhclo', 'Hair'), (f'{MH}/eyes/high-poly/*.mhclo', 'Eyes'), (f'{MH}/eyebrows/eyebrow00{1 if g else 2}/*.mhclo', 'Eyebrows'), (f'{MH}/eyelashes/*/*.mhclo', 'Eyelashes')):
        try: HS.add_mhclo_asset(f1(pat), o, asset_type=t, subdiv_levels=1 if t == 'Clothes' else 0, material_type='MAKESKIN')
        except Exception as e: print('falta', pat, e)
    # el tono de piel exacto se ajusta escalando el color de la textura (tambien dentro de grupos)
    def arboles(nt, vistos=None):
        vistos = vistos or set(); yield nt
        for n in nt.nodes:
            if n.type == 'GROUP' and n.node_tree and n.node_tree.name not in vistos: vistos.add(n.node_tree.name); yield from arboles(n.node_tree, vistos)
    ref = {'african': .88, 'asian': .2, 'caucasian': .1}[raza]; k = float(os.environ.get('KPIEL', 0)) or min(1.25, math.exp(-3.6 * (p['piel'] - ref)) * (.75 if not g and raza != 'african' and p['piel'] > .3 else 1)); hecho = 0; ya = set()
    for m in o.data.materials:
        if not (m and m.use_nodes): continue
        for nt in arboles(m.node_tree):
            for n in list(nt.nodes):
                if n.type == 'BSDF_PRINCIPLED' and n.as_pointer() not in ya:
                    ya.add(n.as_pointer()); n.inputs['Roughness'].default_value = max(n.inputs['Roughness'].default_value, .52)
                    if not n.inputs['Roughness'].links: n.inputs['Roughness'].default_value = .55
                if n.type == 'TEX_IMAGE' and n.image and 'diffuse' in n.image.name.lower() and n.as_pointer() not in ya:
                    ya.add(n.as_pointer())
                    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'; mix.inputs['Factor'].default_value = 1
                    w_ = 1 + .25 * min(p['piel'], .6) * (raza != 'african'); ca, cb = [s for s in mix.inputs if s.type == 'RGBA']; co = [s for s in mix.outputs if s.type == 'RGBA'][0]; cb.default_value = (k * w_, k, k / w_, 1)
                    for l in list(n.outputs['Color'].links):
                        if l.to_node.type != 'BSDF_PRINCIPLED': nt.links.new(co, l.to_socket)
                    nt.links.new(n.outputs['Color'], ca); hecho += 1
    print('piel', p['id'], round(k, 2), hecho)
    if os.environ.get('NODOS'):
        for m in o.data.materials:
            for nt in arboles(m.node_tree):
                if nt is m.node_tree: print('GRP', [(i.name, tuple(i.default_value) if hasattr(i.default_value, '__len__') else i.default_value) for n in nt.nodes if n.type == 'GROUP' for i in n.inputs][:8]); continue
                print('MAT', m.name, nt.name, [(n.type, n.image.name if n.type == 'TEX_IMAGE' and n.image else n.name, [l.to_node.name + ':' + l.to_socket.name for s in n.outputs for l in s.links]) for n in nt.nodes])
    import numpy as np
    def tine(png, col, solo_alfa=True):
        im = bpy.data.images.load(png); px = np.array(im.pixels[:]).reshape(-1, 4); a = px[:, 3:4]
        rgb = px[:, :3] * (np.array(col) * 1.6 * a + (1 - a)) if solo_alfa else px[:, :3] * np.array(col) * 2.4
        px[:, :3] = np.clip(rgb, 0, 1)
        if solo_alfa: px[:, 3] = 1
        im.pixels[:] = px.ravel(); return im
    col_pelo = COLPELO.get(p['id'], (.03, .025, .022))
    for c in [x for x in sc.objects if x.type == 'MESH' and x is not o and x.name != 'fondo']:
        nm = c.name.lower()
        img = tine(f'{TEX}/{prenda}.png', tinte) if 'suit' in nm else tine(f'{TEX}/pelo_{PELO[p["id"]]}.png', col_pelo, False) if any(h in nm for h in PELO.values()) else None
        if img is None: continue
        for m in c.data.materials:
            for n in (m.node_tree.nodes if m and m.use_nodes else []):
                if n.type == 'TEX_IMAGE' and n.image and 'normal' not in n.image.name.lower() and 'bump' not in n.image.name.lower(): n.image = img
    bpy.context.view_layer.update()
    zs = [(o.matrix_world @ v.co).z for v in o.data.vertices]; top = max(zs)
    cam.location = (.12, -1.45, top - .2); cam.rotation_euler = (math.radians(91), 0, math.radians(4.7))
    cam.data.dof.use_dof = True; cam.data.dof.focus_distance = 1.33; cam.data.dof.aperture_fstop = 2.0
    mp.inputs['Rotation'].default_value[2] = math.radians(i * 47)
    bg = mf.node_tree.nodes['Principled BSDF']; bg.inputs['Base Color'].default_value = (*FONDO[i % 6], 1); bg.inputs['Roughness'].default_value = 1
    sc.render.filepath = f'{OUT}/{p["id"]}.jpg'; bpy.ops.render.render(write_still=True); print('LISTO', p['id'], flush=True)
