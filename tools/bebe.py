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
FETAL = {'spine_01': (0, -.34, .94), 'spine_02': (0, -.62, .79), 'spine_03': (.02, -.82, .57), 'neck_01': (.03, -.80, .60), 'head': (.06, -.66, .75),
         'thigh_l': (.26, -.70, .67), 'thigh_r': (-.14, -.78, .61), 'calf_l': (-.36, .02, -.93), 'calf_r': (.30, .16, -.94), 'foot_l': (-.05, -.72, -.55), 'foot_r': (.05, -.74, -.52),
         'upperarm_l': (.30, -.42, -.86), 'upperarm_r': (-.26, -.50, -.83), 'lowerarm_l': (-.42, -.42, .80), 'lowerarm_r': (.34, -.66, .67), 'hand_l': (-.50, -.40, .77), 'hand_r': (.50, -.62, .60)}
MUEVE = dict(FETAL, **{'upperarm_r': (-.36, -.62, -.70), 'lowerarm_r': (.16, -.80, .58), 'hand_r': (.05, -.88, .47), 'thigh_l': (.28, -.82, .50), 'calf_l': (-.24, -.12, -.96), 'head': (.14, -.58, .80)})
ESCALA = {'head': 1.40, 'upperarm_l': .9, 'upperarm_r': .9, 'thigh_l': .92, 'thigh_r': .92}
ORDEN = ['spine_01', 'spine_02', 'spine_03', 'neck_01', 'head', 'clavicle_l', 'clavicle_r', 'upperarm_l', 'upperarm_r', 'lowerarm_l', 'lowerarm_r', 'hand_l', 'hand_r', 'thigh_l', 'thigh_r', 'calf_l', 'calf_r', 'foot_l', 'foot_r']

def cuerpo(raza, pose):
    md = TS.get_default_macro_info_dict(); md.update(gender=.5, age=0.0, weight=.78, muscle=.3, height=.5)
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
        if any(f in b.name for f in ('index', 'middle', 'ring', 'pinky', 'thumb')): b.rotation_quaternion = Euler((math.radians(52 if 'thumb' not in b.name else 12), 0, 0)).to_quaternion()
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
# ---- mas fino: una subdivision, y en el color de cada punto cuanta carne atraviesa la luz ahi (orejas y dedos, poca)
import bmesh
from mathutils.bvhtree import BVHTree
def fina(co):
    m = B.data.copy(); m_ = bpy.data.objects.new('t', m); bpy.context.scene.collection.objects.link(m_); m_.shape_key_clear()
    for vv, c_ in zip(m.vertices, co): vv.co = c_
    md = m_.modifiers.new('s', 'SUBSURF'); md.levels = 1; bpy.context.view_layer.update(); e = bpy.data.meshes.new_from_object(m_.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(m_); return e
kb = B.data.shape_keys.key_blocks; todas = {k.name: [v.co.copy() for v in k.data] for k in kb}; mal = {n: fina(c) for n, c in todas.items()}; nueva = mal.pop('Basis'); N2 = bpy.data.objects.new('Bebe', nueva); bpy.context.scene.collection.objects.link(N2)
for p in nueva.polygons: p.use_smooth = True
bv = BVHTree.FromPolygons([v.co for v in nueva.vertices], [tuple(p.vertices) for p in nueva.polygons]); ca = nueva.color_attributes.new('Col', 'BYTE_COLOR', 'POINT'); import random; random.seed(2); gr = []
for v in nueva.vertices:
    t = 0
    for q in range(7):
        d = (-v.normal + Vector((random.uniform(-.6, .6), random.uniform(-.6, .6), random.uniform(-.6, .6)))).normalized(); h = bv.ray_cast(v.co - v.normal * .0006, d, .12); t += min(h[3] if h[3] else .12, .12)
    gr.append(t / 7)
gr = np.array(gr); print('grosor', np.percentile(gr, [5, 50, 95]))
for i_, g_ in enumerate(gr): f_ = math.exp(-g_ / .022); ca.data[i_].color = (f_, f_, f_, 1)
N2.shape_key_add(name='Basis')
for n, m_ in mal.items():
    k = N2.shape_key_add(name=n); [setattr(k.data[i_], 'co', vv.co) for i_, vv in enumerate(m_.vertices)]
bpy.data.objects.remove(B); B = N2; bpy.ops.object.select_all(action='DESELECT'); B.select_set(True); bpy.context.view_layer.objects.active = B

me = B.data; m = bpy.data.materials.new('piel'); me.materials.clear(); me.materials.append(m)
print('bebe vertices', len(me.vertices), 'tri', sum(len(p.vertices) - 2 for p in me.polygons), 'alto', round(float(V0[:, 2].max() - V0[:, 2].min()), 3))
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_morph=True, export_morph_normal=True, export_image_format='NONE', export_yup=True, export_apply=False, export_vertex_color='ACTIVE')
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
