"""El bebe del vientre: un cuerpo de MakeHuman de un año, encogido en posicion fetal.
Sale con formas para mezclar el origen de los padres y una variante para que se mueva.
Uso: python tools/bebe.py PAQUETE_MH SALIDA.glb [vista.png]"""
import bpy, sys, math, os
import numpy as np
MH, OUT = sys.argv[1:3]; VISTA = sys.argv[3] if len(sys.argv) > 3 else ''
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
from mathutils import Euler, Vector

# hacia donde apunta cada hueso (mira hacia -Y, arriba es +Z, su izquierda es +X)
FETAL = {'spine_01': (0, -.28, .96), 'spine_02': (0, -.5, .87), 'spine_03': (0, -.68, .73), 'neck_01': (0, -.55, .83), 'head': (0, -.4, .92),
         'thigh_l': (.18, -.72, .67), 'thigh_r': (-.16, -.75, .64), 'calf_l': (.05, .3, -.95), 'calf_r': (-.05, .34, -.94), 'foot_l': (.1, -.85, -.35), 'foot_r': (-.1, -.85, -.3),
         'upperarm_l': (.32, -.3, -.9), 'upperarm_r': (-.3, -.34, -.89), 'lowerarm_l': (-.4, -.62, .67), 'lowerarm_r': (.42, -.6, .68), 'hand_l': (-.3, -.75, .55), 'hand_r': (.28, -.78, .52)}
MUEVE = dict(FETAL, **{'upperarm_r': (-.4, -.5, -.76), 'lowerarm_r': (.1, -.8, .58), 'hand_r': (-.05, -.9, .4), 'thigh_l': (.22, -.85, .48), 'calf_l': (.05, .05, -1), 'head': (.12, -.3, .94)})
ESCALA = {'head': 1.22, 'upperarm_l': .9, 'upperarm_r': .9, 'thigh_l': .92, 'thigh_r': .92}
ORDEN = ['spine_01', 'spine_02', 'spine_03', 'neck_01', 'head', 'clavicle_l', 'clavicle_r', 'upperarm_l', 'upperarm_r', 'lowerarm_l', 'lowerarm_r', 'hand_l', 'hand_r', 'thigh_l', 'thigh_r', 'calf_l', 'calf_r', 'foot_l', 'foot_r']

def cuerpo(raza, pose):
    md = TS.get_default_macro_info_dict(); md.update(gender=.5, age=0.0, weight=.62, muscle=.3, height=.5)
    md['race'].update(asian=raza[0], caucasian=raza[1], african=raza[2]); o = HS.create_human(macro_detail_dict=md)
    r = HS.add_builtin_rig(o, 'game_engine'); bpy.context.view_layer.objects.active = r; bpy.ops.object.mode_set(mode='POSE')
    from mathutils import Matrix
    for b in r.pose.bones: b.rotation_mode = 'QUATERNION'
    for n in ORDEN:
        pb = r.pose.bones.get(n)
        if pb is None or n not in pose: continue
        bpy.context.view_layer.update()
        rest = r.data.bones[n].matrix_local.to_3x3(); d = Vector(pose[n]).normalized(); q = (rest @ Vector((0, 1, 0))).rotation_difference(d)
        pb.matrix = Matrix.LocRotScale(pb.head.copy(), q.to_matrix() @ rest, None)
    bpy.context.view_layer.update()
    for b in r.pose.bones:
        if b.name in ESCALA: b.scale = (ESCALA[b.name],) * 3
        if any(f in b.name for f in ('index', 'middle', 'ring', 'pinky', 'thumb')): b.rotation_quaternion = Euler((math.radians(35 if 'thumb' not in b.name else 12), 0, 0)).to_quaternion()
    bpy.ops.object.mode_set(mode='OBJECT')
    # los ojos cerrados, siempre
    for k in ('eye-left-closure', 'eye-right-closure'):
        TS.load_target(o, f'{MPD}/targets/expression/units/caucasian/{k}.target.gz', weight=1.0, name=k)
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); ev = o.evaluated_get(dg)
    v = np.array([(ev.matrix_world @ x.co)[:] for x in ev.to_mesh().vertices]); ev.to_mesh_clear()
    return o, r, v
MPD = '/tmp/mpfb2/src/mpfb/data'
base, rig, V0 = cuerpo((.33, .34, .33), FETAL)
formas = {}
for n, rz in (('asiatico', (1, 0, 0)), ('caucasico', (0, 1, 0)), ('africano', (0, 0, 1))):
    o, r, v = cuerpo(rz, FETAL); formas[n] = v; bpy.data.objects.remove(o); bpy.data.objects.remove(r)
o, r, v = cuerpo((.33, .34, .33), MUEVE); formas['mueve'] = v; bpy.data.objects.remove(o); bpy.data.objects.remove(r)
# malla final sin esqueleto, con las formas como claves
bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
me = bpy.data.meshes.new_from_object(base.evaluated_get(dg)); B = bpy.data.objects.new('Bebe', me); bpy.context.scene.collection.objects.link(B)
bpy.data.objects.remove(base); bpy.data.objects.remove(rig)
for vv in me.vertices: vv.co = Vector(V0[vv.index])
for p in me.polygons: p.use_smooth = True
B.shape_key_add(name='Basis')
for n, v in formas.items():
    k = B.shape_key_add(name=n)
    for i, vv in enumerate(k.data): vv.co = Vector(v[i])
# centro en el ombligo aproximado
c = V0.mean(0); B.location = (-c[0], -c[1], -c[2]); bpy.ops.object.select_all(action='DESELECT'); B.select_set(True); bpy.context.view_layer.objects.active = B; bpy.ops.object.transform_apply(location=True)
m = bpy.data.materials.new('piel'); me.materials.clear(); me.materials.append(m)
print('bebe vertices', len(me.vertices), 'tri', sum(len(p.vertices) - 2 for p in me.polygons), 'alto', round(float(V0[:, 2].max() - V0[:, 2].min()), 3))
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_morph=True, export_morph_normal=True, export_image_format='NONE', export_yup=True, export_apply=False)
if VISTA:
    for k in B.data.shape_keys.key_blocks: k.value = 0
    m.use_nodes = True; bsdf = m.node_tree.nodes['Principled BSDF']; bsdf.inputs['Base Color'].default_value = (.85, .55, .45, 1); bsdf.inputs['Subsurface Weight'].default_value = .6
    sc = bpy.context.scene; cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = (-0.35, -0.6, 0.12); cam.rotation_euler = (math.radians(82), 0, math.radians(-30))
    for i, (p, e) in enumerate((((-.4, -.5, .4), 40), ((.5, -.3, .1), 15), ((0, .6, .4), 30))):
        l = bpy.data.objects.new(f'l{i}', bpy.data.lights.new(f'l{i}', 'POINT')); l.data.energy = e; l.location = p; sc.collection.objects.link(l)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.render.resolution_x = 480; sc.render.resolution_y = 480; sc.render.filepath = VISTA
    for ang in (0, 90):
        B.rotation_euler = (0, 0, math.radians(ang)); sc.render.filepath = VISTA.replace('.png', f'_{ang}.png'); bpy.ops.render.render(write_still=True)
