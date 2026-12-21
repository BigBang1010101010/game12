"""La estatua de John Harvard (Daniel Chester French, 1884): un hombre sentado con abrigo largo,
un libro abierto en las piernas y libros bajo la silla. Sale sin material; el juego le pone bronce.
Uso: python tools/estatua.py PAQUETE_MH SALIDA.glb [vista.png]"""
import bpy, sys, glob, math
import numpy as np
from mathutils import Vector, Matrix, Euler
MH, OUT = sys.argv[1:3]; VISTA = sys.argv[3] if len(sys.argv) > 3 else ''
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
f1 = lambda p: sorted(glob.glob(p))[0]; sc = bpy.context.scene
# sentado derecho, la pierna izquierda adelantada (la del pie que todos tallan), el libro en el regazo
POSE = {'spine_01': (0, -.05, 1), 'spine_02': (0, .02, 1), 'spine_03': (0, .04, 1), 'neck_01': (0, -.12, .99), 'head': (0, -.18, .98),
        'thigh_l': (.12, -.99, -.05), 'thigh_r': (-.12, -.99, -.02), 'calf_l': (.06, -.45, -.89), 'calf_r': (-.04, .12, -.99), 'foot_l': (.05, -.96, -.25), 'foot_r': (-.05, -.93, -.35),
        'upperarm_l': (.25, -.25, -.93), 'upperarm_r': (-.22, -.3, -.93), 'lowerarm_l': (-.2, -.85, -.48), 'lowerarm_r': (.25, -.85, -.46), 'hand_l': (-.25, -.9, -.35), 'hand_r': (.3, -.88, -.35)}
ORDEN = ['spine_01', 'spine_02', 'spine_03', 'neck_01', 'head', 'upperarm_l', 'upperarm_r', 'lowerarm_l', 'lowerarm_r', 'hand_l', 'hand_r', 'thigh_l', 'thigh_r', 'calf_l', 'calf_r', 'foot_l', 'foot_r']
md = TS.get_default_macro_info_dict(); md.update(gender=1.0, age=.55, weight=.55, muscle=.55, height=.6); md['race'].update(asian=0, caucasian=1, african=0)
o = HS.create_human(macro_detail_dict=md)
r = HS.add_builtin_rig(o, 'game_engine')
piezas = []
for pat, t in ((f'{MH}/clothes/male_casualsuit05/*.mhclo', 'Clothes'), (f'{MH}/hair/short02/*.mhclo', 'Hair'), (f'{MH}/clothes/shoes06/*.mhclo', 'Clothes')):
    antes = set(bpy.data.objects); HS.add_mhclo_asset(f1(pat), o, asset_type=t, subdiv_levels=1 if t == 'Clothes' else 0, material_type='MAKESKIN')
    piezas += [x for x in bpy.data.objects if x not in antes and x.type == 'MESH']
bpy.context.view_layer.objects.active = r; bpy.ops.object.mode_set(mode='POSE')
for b in r.pose.bones: b.rotation_mode = 'QUATERNION'
for n in ORDEN:
    pb = r.pose.bones.get(n); bpy.context.view_layer.update(); rest = r.data.bones[n].matrix_local.to_3x3()
    q = (rest @ Vector((0, 1, 0))).rotation_difference(Vector(POSE[n]).normalized()); pb.matrix = Matrix.LocRotScale(pb.head.copy(), q.to_matrix() @ rest, None)
for b in r.pose.bones:
    if any(f in b.name for f in ('index', 'middle', 'ring', 'pinky')): b.rotation_quaternion = Euler((math.radians(20), 0, 0)).to_quaternion()
bpy.ops.object.mode_set(mode='OBJECT'); bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get(); mallas = []
for ob in [o] + piezas:
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); N = bpy.data.objects.new(ob.name + '_e', me); sc.collection.objects.link(N); N.matrix_world = ob.matrix_world; mallas.append(N)
punta = r.matrix_world @ r.pose.bones['foot_l'].tail; cadera = r.matrix_world @ r.pose.bones['pelvis'].head
for x in [o, r] + piezas: bpy.data.objects.remove(x)
V = np.concatenate([[(m.matrix_world @ v.co)[:] for v in m.data.vertices] for m in mallas]); piso_pies = V[:, 2].min()
# silla: asiento a la altura de la cadera, respaldo, patas; libros debajo
asiento = cadera.z - .08
def caja(a, b):
    bpy.ops.mesh.primitive_cube_add(location=[(a[i] + b[i]) / 2 for i in range(3)]); c = bpy.context.active_object; c.scale = [abs(b[i] - a[i]) / 2 for i in range(3)]
    bpy.ops.object.transform_apply(scale=True); md_ = c.modifiers.new('b', 'BEVEL'); md_.width = .012; md_.segments = 2; mallas.append(c); return c
cx, cy = cadera.x, cadera.y
caja((cx - .3, cy - .18, asiento - .07), (cx + .3, cy + .32, asiento))
caja((cx - .3, cy + .26, asiento), (cx + .3, cy + .34, asiento + .75))
for dx in (-.27, .27):
    for dy in (-.15, .3): caja((cx + dx - .03, cy + dy - .03, piso_pies), (cx + dx + .03, cy + dy + .03, asiento - .07))
    caja((cx + dx - .03, cy - .16, asiento), (cx + dx + .03, cy + .3, asiento + .25))
for k, (h, rz) in enumerate(((.06, 10), (.05, -15), (.07, 4))):
    z0 = piso_pies + sum(x[0] for x in ((.06, 0), (.05, 0), (.07, 0))[:k])
    b = caja((cx - .14, cy - .05, z0), (cx + .14, cy + .17, z0 + h)); b.rotation_euler.z = math.radians(rz)
# libro abierto en el regazo
caja((cx - .16, cy - .48, asiento + .2), (cx + .16, cy - .26, asiento + .235)).rotation_euler.x = math.radians(-12)
bpy.ops.object.select_all(action='DESELECT')
for m in mallas: m.select_set(True)
bpy.context.view_layer.objects.active = mallas[0]; bpy.ops.object.convert(target='MESH'); bpy.ops.object.join(); E = bpy.context.active_object; E.name = 'Estatua'
for p in E.data.polygons: p.use_smooth = True
E.data.materials.clear(); E.data.materials.append(bpy.data.materials.new('bronce'))
# piso en z = 0, centrado
c = Vector((cx, cy, piso_pies)); E.location -= c; bpy.ops.object.transform_apply(location=True)
e = bpy.data.objects.new('punta', None); sc.collection.objects.link(e); e.location = punta - c; e.parent = E
print('alto', round(float(V[:, 2].max() - piso_pies), 2), 'punta', [round(x, 3) for x in (punta - c)])
if VISTA:
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.location = (1.6, -2.8, 1.4); cam.rotation_euler = (math.radians(78), 0, math.radians(30))
    m = E.data.materials[0]; m.use_nodes = True; bs = m.node_tree.nodes['Principled BSDF']; bs.inputs['Base Color'].default_value = (.32, .24, .14, 1); bs.inputs['Metallic'].default_value = 1; bs.inputs['Roughness'].default_value = .45
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; en = w.node_tree.nodes.new('ShaderNodeTexEnvironment'); en.image = bpy.data.images.load('/tmp/ph/autumn_park/autumn_park_2k.hdr'); w.node_tree.links.new(en.outputs['Color'], w.node_tree.nodes['Background'].inputs['Color'])
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.render.resolution_x = sc.render.resolution_y = 480; sc.render.filepath = VISTA; bpy.ops.render.render(write_still=True); sys.exit()
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_image_format='NONE', export_yup=True, export_apply=True)
print('LISTO estatua')
