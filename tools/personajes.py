"""Crea los personajes en Blender (bpy) con MPFB, les hornea las animaciones ya
adaptadas a su esqueleto y los exporta a GLB ligeros. Nada se adapta dentro de Godot.
Uso: python tools/personajes.py PAQUETE_MH ANIMACIONES.glb MPFB_DATA SALIDA [ids...]"""
import bpy, sys, json, glob, math, random, os
import numpy as np
from mathutils import Vector, Quaternion, Matrix, kdtree
MH, ANIM, MPD, OUT = sys.argv[1:5]; SOLO = sys.argv[5:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService as HS
from bl_ext.user_default.mpfb.services.targetservice import TargetService as TS
CA, AF, AS, LA, IN, AR, MX = (.0, 1, .0), (0, .08, .92), (.95, .05, 0), (.30, .55, .15), (.25, .50, .25), (.12, .68, .20), (.4, .45, .15)
# id: genero(1=h), raza(as,ca,af), edad, peso, alto, ropa, pelo, zapato
L = {
 'jm1': (1, CA, .46, .46, .60, 'male_casualsuit02', 'short02', 1), 'jm2': (1, MX, .46, .48, .52, 'male_casualsuit02', 'short01', 5), 'jm3': (1, AF, .46, .46, .62, 'male_casualsuit02', 'afro01', 5), 'jm4': (1, AS, .46, .44, .55, 'male_casualsuit02', 'short04', 6),
 'jf1': (0, CA, .46, .46, .52, 'male_casualsuit02', 'ponytail01', 5), 'jf2': (0, MX, .46, .48, .46, 'male_casualsuit02', 'long01', 1), 'jf3': (0, AF, .46, .46, .54, 'male_casualsuit02', 'braid01', 5), 'jf4': (0, AS, .46, .44, .50, 'male_casualsuit02', 'long01', 6),
 'theo': (1, CA, .47, .44, .74, 'male_casualsuit05', 'short02', 1), 'walter': (1, CA, .80, .60, .56, 'male_casualsuit01', 'short04', 4), 'grace': (0, CA, .66, .48, .56, 'female_elegantsuit01', 'short01', 4), 'marsh': (0, AF, .68, .54, .58, 'male_casualsuit05', 'short02', 4),
 'amina': (0, AF, .48, .47, .58, 'male_casualsuit03', 'braid01', 1), 'ravi': (1, IN, .48, .47, .58, 'male_elegantsuit01', 'short01', 4), 'camila': (0, LA, .47, .50, .50, 'male_casualsuit05', 'long01', 1), 'jiwoo': (0, AS, .47, .44, .56, 'male_casualsuit02', 'ponytail01', 6),
 'jm0': (1, (.33, .34, .33), .46, .47, .56, 'male_casualsuit02', 'short01', 5), 'jf0': (0, (.33, .34, .33), .46, .47, .50, 'male_casualsuit02', 'long01', 5),
 'nour': (0, AR, .52, .46, .52, 'male_casualsuit05', 'long01', 4), 'lucia': (0, MX, .47, .47, .48, 'male_casualsuit03', 'ponytail01', 5), 'ines': (0, LA, .47, .46, .52, 'male_casualsuit02', 'ponytail01', 5)}
# gente de fondo: mallas muy ligeras, sin gestos
L.update({'g1': (1, CA, .46, .47, .60, 'male_casualsuit05', 'short01', 1), 'g2': (1, AF, .46, .46, .58, 'male_casualsuit02', 'afro01', 5), 'g3': (1, AS, .46, .45, .52, 'male_casualsuit03', 'short02', 6), 'g4': (1, IN, .48, .47, .56, 'male_casualsuit05', 'short04', 4), 'g5': (1, MX, .46, .5, .55, 'male_casualsuit02', 'short01', 5),
 'g6': (0, CA, .46, .46, .54, 'male_casualsuit05', 'long01', 1), 'g7': (0, AF, .46, .47, .55, 'male_casualsuit02', 'braid01', 5), 'g8': (0, AS, .46, .44, .48, 'male_casualsuit03', 'ponytail01', 6), 'g9': (0, LA, .47, .48, .50, 'male_casualsuit02', 'long01', 5), 'g10': (0, AR, .47, .47, .50, 'male_casualsuit05', 'ponytail01', 1)})
f1 = lambda p: sorted(glob.glob(p))[0]; EX = f'{MPD}/targets/expression/units/caucasian/'
EXPR = dict(sonrisa=[('mouth-corner-puller', .95), ('eye-left-closure', .14), ('eye-right-closure', .14)], triste=[('mouth-depression', .75), ('eyebrows-left-inner-up', .9), ('eyebrows-right-inner-up', .9)], duda=[('eyebrows-left-up', .8), ('mouth-compression', .6)],
            sorpresa=[('eyebrows-left-up', 1), ('eyebrows-right-up', 1), ('mouth-open', .3), ('eye-left-opened-up', .7), ('eye-right-opened-up', .7)], parpadeo=[('eye-left-closure', 1), ('eye-right-closure', 1)], boca=[('mouth-open', .55)])
VAR = [f for c in ('nose', 'chin', 'head', 'cheek', 'mouth', 'eyes') for f in sorted(glob.glob(f'{MPD}/targets/{c}/*.target.gz')) if not any(x in f for x in ('scale', 'angle', 'trans-', 'bag', 'epicanthus', 'push', 'fat', 'square', 'invertedtri'))]

# ---------------------------------------------------------------- animaciones fuente
antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=ANIM); nuevos = [o for o in bpy.data.objects if o not in antes]; SRC = [o for o in nuevos if o.type == 'ARMATURE'][0]
M = {'pelvis': 'hips', 'spine_01': 'spine.001', 'spine_02': 'spine.002', 'spine_03': 'spine.003', 'neck_01': 'neck', 'head': 'head'}
for s, k in (('l', 'L'), ('r', 'R')):
    M.update({f'clavicle_{s}': f'shoulder.{k}', f'upperarm_{s}': f'upper_arm.{k}', f'lowerarm_{s}': f'forearm.{k}', f'hand_{s}': f'hand.{k}', f'thigh_{s}': f'thigh.{k}', f'calf_{s}': f'shin.{k}', f'foot_{s}': f'foot.{k}', f'ball_{s}': f'toe.{k}'})
    for f in ('index', 'middle', 'ring', 'pinky'):
        for n in '123': M[f'{f}_0{n}_{s}'] = f'f_{f}.0{n}.{k}'
    for n in '123': M[f'thumb_0{n}_{s}'] = f'thumb.0{n}.{k}'
M = {a: 'DEF-' + b for a, b in M.items()}; SIG = {'pelvis': 'spine_01', 'spine_01': 'spine_02', 'spine_02': 'spine_03', 'spine_03': 'neck_01', 'neck_01': 'head'}
for s in 'lr':
    SIG.update({f'clavicle_{s}': f'upperarm_{s}', f'upperarm_{s}': f'lowerarm_{s}', f'lowerarm_{s}': f'hand_{s}', f'hand_{s}': f'middle_01_{s}', f'thigh_{s}': f'calf_{s}', f'calf_{s}': f'foot_{s}', f'foot_{s}': f'ball_{s}'})
    for f in ('index', 'middle', 'ring', 'pinky', 'thumb'): SIG[f'{f}_01_{s}'] = f'{f}_02_{s}'; SIG[f'{f}_02_{s}'] = f'{f}_03_{s}'
W = SRC.matrix_world; sR = {b.name: (W @ b.matrix_local).to_quaternion() for b in SRC.data.bones}; sH = {b.name: (W @ b.matrix_local).translation.copy() for b in SRC.data.bones}
acts = {a.name.split('.')[0]: a for a in bpy.data.actions}; FU = {}
for nom, act, paso in (('Hablar', 'Idle_Talking_Loop', 2), ('Caminar', 'Walk_Loop', 2), ('Trotar', 'Jog_Fwd_Loop', 2), ('Sentado', 'Sitting_Idle_Loop', 3), ('SentadoHablar', 'Sitting_Talking_Loop', 2), ('Tomar', 'PickUp_Table', 2), ('Agacharse', 'Fixing_Kneeling', 3)):
    a = acts[act]; SRC.animation_data_create(); SRC.animation_data.action = a
    if getattr(a, 'slots', None): SRC.animation_data.action_slot = a.slots[0]
    fr = []; x0, x1 = [int(round(v)) for v in a.frame_range]
    for f in list(range(x0, x1, paso)) + [x1]:
        bpy.context.scene.frame_set(f); fr.append((f - x0, {b.name: (W @ b.matrix).to_quaternion() for b in SRC.pose.bones}, (W @ SRC.pose.bones[M['pelvis']].matrix).translation.copy()))
    FU[nom] = fr
FPS = bpy.context.scene.render.fps; print('fps', FPS, {k: len(v) for k, v in FU.items()})
for o in nuevos: bpy.data.objects.remove(o)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)

# ---------------------------------------------------------------- poses
Q = lambda eje, g: Quaternion(eje, math.radians(g)); X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
class Rig:
    def __init__(s, r):
        s.r = r; s.orden = []; w = r.matrix_world
        def rec(b): s.orden.append(b.name); [rec(c) for c in b.children]
        [rec(b) for b in r.data.bones if not b.parent]; s.R = {b.name: (w @ b.matrix_local).to_quaternion() for b in r.data.bones}; s.H = {b.name: (w @ b.matrix_local).translation.copy() for b in r.data.bones}; s.pa = {b.name: b.parent.name if b.parent else None for b in r.data.bones}
        s.d = {n: (s.H[SIG[n]] - s.H[n]).normalized() for n in SIG}; s.A = {}
        for n in s.orden:
            if n not in M: continue
            if n in SIG: a = s.d[n].rotation_difference((sH[M[SIG[n]]] - sH[M[n]]).normalized())
            else: a = s.A.get(n.replace('_03_', '_02_'), Quaternion()) if '_03_' in n else Quaternion()
            if n.startswith(('foot', 'ball')) or n in ('pelvis', 'head'): a = Quaternion()
            s.A[n] = a
        s.esc = s.H['pelvis'].z / sH[M['pelvis']].z; s.palma = {}
        for k, sx in (('l', 1), ('r', -1)):
            n = (s.H[f'index_01_{k}'] - s.H[f'hand_{k}']).cross(s.H[f'pinky_01_{k}'] - s.H[f'hand_{k}']).normalized(); s.palma[k] = n if n.dot(Vector((-s.H[f'hand_{k}'].x, 0, -.6))) > 0 else -n
    def fuente(s, rot): return {n: rot[M[n]] @ sR[M[n]].inverted() @ s.A[n] @ s.R[n] for n in M}
    def base(s): return {n: s.R[n].copy() for n in s.orden}
    def hacia(s, g, n, v, giro=0):
        v = Vector(v).normalized(); g[n] = Quaternion(v, math.radians(giro)) @ s.d[n].rotation_difference(v) @ s.R[n]
    def seguir(s, g, n, p): g[n] = g[p] @ s.R[p].inverted() @ s.R[n]                # n conserva su giro relativo a p
    def manos(s, g, k=1., lados='lr'):
        for l in lados:
            d = g[f'hand_{l}'] @ s.R[f'hand_{l}'].inverted()
            for i, f in enumerate(('index', 'middle', 'ring', 'pinky')):
                t = 0
                for n, a in (('1', 14 + i * 4), ('2', 24 + i * 3), ('3', 16)): b = f'{f}_0{n}_{l}'; t += a * k; e = s.d[f'{f}_01_{l}'].cross(s.palma[l]).normalized(); g[b] = d @ Quaternion(e, math.radians(t)) @ s.R[b]
            for n, a in (('1', 4), ('2', 12), ('3', 12)): b = f'thumb_0{n}_{l}'; e = s.d[f'thumb_01_{l}'].cross(s.palma[l]).normalized(); g[b] = d @ Quaternion(e, math.radians(a * k)) @ s.R[b]
    def piernas(s, g, ancho=.02):
        for l, sx in (('l', 1), ('r', -1)): s.hacia(g, f'thigh_{l}', (sx * ancho, -.015, -1)); s.hacia(g, f'calf_{l}', (sx * ancho * .4, .05, -1)); g[f'foot_{l}'] = Q(Z, sx * 7) @ s.R[f'foot_{l}']; g[f'ball_{l}'] = Q(Z, sx * 7) @ s.R[f'ball_{l}']
    def brazo(s, g, l, up, fo, ma=None, giro=0): s.hacia(g, f'upperarm_{l}', up); s.hacia(g, f'lowerarm_{l}', fo, giro); s.hacia(g, f'hand_{l}', ma or fo, giro)
    def torso(s, g, p=0, y=0, r=0, cab=(0, 0, 0)):
        for i, n in enumerate(('spine_01', 'spine_02', 'spine_03')): k = (i + 1) / 3; g[n] = Q(Z, y * k) @ Q(X, p * k) @ Q(Y, r * k) @ s.R[n]
        for n in ('clavicle_l', 'clavicle_r'): g[n] = Q(Z, y) @ Q(X, p) @ Q(Y, r) @ s.R[n]
        g['neck_01'] = Q(Z, y + cab[1] * .4) @ Q(X, p * .7 + cab[0] * .4) @ s.R['neck_01']; g['head'] = Q(Z, y + cab[1]) @ Q(X, cab[0]) @ Q(Y, cab[2]) @ s.R['head']
    def fk(s, g, cad):
        """altura de la cabeza del hueso final siguiendo la cadena"""
        p = s.H[cad[0]].copy()
        for a, b in zip(cad[:-1], cad[1:]): p += g[a] @ s.R[a].inverted() @ (s.H[b] - s.H[a])
        return p
    def alza(s, g): return Vector((0, 0, s.H['foot_l'].z - min(s.fk(g, ['thigh_l', 'calf_l', 'foot_l']).z, s.fk(g, ['thigh_r', 'calf_r', 'foot_r']).z)))
def quieto(R, t, modo=''):
    """t en 0..1; respiracion, peso que cambia de pierna y mirada viva"""
    g = R.base(); w = 2 * math.pi * t; r = math.sin(w * 1); r2 = math.sin(w * 2); timido = modo == 'timido'; R.piernas(g, .012 if timido else .035)
    R.torso(g, 2 + r2 * .8 + (7 if timido else 0), r * 1.5, 0, (20 + 4 * r if timido else 1 + r2, 5 * r, 1.5 * r)); o = .02 * r2
    for l, sx in (('l', 1), ('r', -1)):
        if timido: R.brazo(g, l, (sx * .10, -.10, -1), (-sx * .42, -.62, -.66), (-sx * .75, -.45, -.5))
        elif modo == 'leer': R.brazo(g, l, (sx * .10, -.16 + o, -1), (-sx * .16, -1, .10 + o), (-sx * .12, -1, .22))
        else: R.brazo(g, l, (sx * (.17 + o), .05, -1), (sx * .08, -.20, -1), (sx * .02, -.24, -1))
    if modo == 'leer': R.torso(g, 5, 0, 0, (24 + r2, 3 * r, 0))
    if modo == 'saludar': R.brazo(g, 'r', (-.75, -.25, .15), (-.25 + .32 * math.sin(w * 3), -.25, 1), (-.2 + .5 * math.sin(w * 3), -.2, 1)); R.torso(g, 1, 0, 0, (-3, -5, -3))
    R.manos(g, .35 if modo in ('saludar',) else 1.2 if modo == 'leer' else .9); R_ = R.alza(g); return g, R.H['pelvis'] + Vector((.008 * r, 0, 0)) + R_
def pedalear(R, t):
    g = R.base(); R.torso(g, 30, 0, 0, (6, 0, 0)); hip = Vector((0, .40, .97)); g['pelvis'] = Q(X, 14) @ R.R['pelvis']
    for l, sx, f in (('l', 1, 0), ('r', -1, math.pi)):
        a = 2 * math.pi * t + f; c = Vector((sx * .10, .06 - .165 * math.cos(a), .40 + .165 * math.sin(a))); h = hip + g['pelvis'] @ R.R['pelvis'].inverted() @ (R.H[f'thigh_{l}'] - R.H['pelvis']); L1 = (R.H[f'calf_{l}'] - R.H[f'thigh_{l}']).length; L2 = (R.H[f'foot_{l}'] - R.H[f'calf_{l}']).length
        def ik(o, d, l1, l2, polo):
            v = d - o; D = min(v.length, (l1 + l2) * .995); v.normalize(); ca = (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D); u = (polo - v * polo.dot(v)).normalized(); j = o + v * l1 * ca + u * l1 * math.sqrt(max(0, 1 - ca * ca)); return (j - o), (o + v * D - j)
        u, d = ik(h, c, L1, L2, Vector((sx * .1, -1, .2))); R.hacia(g, f'thigh_{l}', u); R.hacia(g, f'calf_{l}', d); g[f'foot_{l}'] = Q(X, 8 + 12 * math.sin(a)) @ R.R[f'foot_{l}']; g[f'ball_{l}'] = Q(X, 8 + 12 * math.sin(a)) @ R.R[f'ball_{l}']
        ch = ['pelvis', 'spine_01', 'spine_02', 'spine_03', f'clavicle_{l}', f'upperarm_{l}']; p = hip.copy()
        for q, n in zip(ch[:-1], ch[1:]): p += g[q] @ R.R[q].inverted() @ (R.H[n] - R.H[q])
        u, d = ik(p, Vector((sx * .23, -.36, 1.05)), (R.H[f'lowerarm_{l}'] - R.H[f'upperarm_{l}']).length, (R.H[f'hand_{l}'] - R.H[f'lowerarm_{l}']).length, Vector((sx * .6, .1, -1))); R.brazo(g, l, u, d, (sx * .05, -1, -.25))
    R.manos(g, 2.1); return g, hip
def cuadros(R):
    o = {}
    for n, m, N in (('Quieto', '', 24), ('Timido', 'timido', 24), ('Leer', 'leer', 16), ('Saludar', 'saludar', 24)): o[n] = [(i * (5 if n != 'Saludar' else 3), *quieto(R, i / N, m)) for i in range(N + 1)]
    o['Pedalear'] = [(i * 2, *pedalear(R, i / 12)) for i in range(13)]
    for n, fr in FU.items():
        l = []
        for f, rot, hip in fr:
            g = R.base(); g.update(R.fuente(rot)); p = R.H['pelvis'] + (hip - sH[M['pelvis']]) * R.esc
            if n == 'Hablar':
                h = R.base(); R.piernas(h, .035); ya = Q(Z, 0)
                for b in ('pelvis', 'thigh_l', 'thigh_r', 'calf_l', 'calf_r', 'foot_l', 'foot_r', 'ball_l', 'ball_r'): g[b] = h[b]
                p = R.H['pelvis'] + R.alza(g)
            elif n not in ('Tomar',): R.manos(g, .9 if n != 'Trotar' else 1.9)
            l.append((f, g, p))
        o[n] = l
    return o
def hornear(r, solo=None):
    R = Rig(r); bpy.context.scene.render.fps = FPS; rl = {b: ((R.R[R.pa[b]].inverted() @ R.R[b]) if R.pa[b] else R.R[b]) for b in R.orden}; r.animation_data_create()
    for pb in r.pose.bones: pb.rotation_mode = 'QUATERNION'
    for nom, fr in cuadros(R).items():
        if solo and nom not in solo: continue
        a = bpy.data.actions.new(nom); r.animation_data.action = a; ant = {}
        for f, g, p in fr:
            for b in R.orden:
                if b not in M: continue
                pa = R.pa[b]; pg = g[pa] if pa else Quaternion(); q = (pg @ rl[b]).inverted() @ g[b] if pa in M else (R.R[b]).inverted() @ g[b]
                if b in ant and ant[b].dot(q) < 0: q.negate()
                ant[b] = q; pb = r.pose.bones[b]; pb.rotation_quaternion = q; pb.keyframe_insert('rotation_quaternion', frame=f)
            pb = r.pose.bones['pelvis']; pb.location = R.R['pelvis'].inverted() @ (p - R.H['pelvis']); pb.keyframe_insert('location', frame=f)
        a.use_fake_user = True; t = r.animation_data.nla_tracks.new(); t.name = nom; s = t.strips.new(nom, 0, a); s.name = nom; 
        if getattr(a, 'slots', None): s.action_slot = a.slots[0]
        r.animation_data.action = None

# cada quien lleva solo las animaciones que usa: el juego pesa la mitad
JUGADOR = ('Quieto', 'Timido', 'Caminar', 'Trotar', 'Sentado', 'Tomar', 'Pedalear', 'Hablar'); NPC = ('Quieto', 'Hablar', 'Saludar', 'Sentado')
# ---------------------------------------------------------------- cuerpo
mats = {n: bpy.data.materials.new(n) for n in ('piel', 'ropa', 'zapato', 'pelo', 'ojo', 'ceja')}
def aplana(o, ratio, mat, quitar=None, filtro=None):
    """malla final: aplica mascaras y ajuste, reduce triangulos y conserva pesos"""
    for m in o.modifiers:
        if m.type == 'ARMATURE': m.show_viewport = False
    d = None
    if ratio < 1: d = o.modifiers.new('red', 'DECIMATE'); d.ratio = ratio; d.use_collapse_triangulate = True
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); n = bpy.data.objects.new(o.name + '_f', me); bpy.context.scene.collection.objects.link(n); n.matrix_world = o.matrix_world
    if not n.vertex_groups: [n.vertex_groups.new(name=g.name) for g in o.vertex_groups]
    if filtro:
        import bmesh
        b = bmesh.new(); b.from_mesh(me); bmesh.ops.delete(b, geom=[v for v in b.verts if filtro(v.co)], context='VERTS'); b.to_mesh(me); b.free()
    me.materials.clear(); me.materials.append(mats[mat]); [setattr(p, 'material_index', 0) for p in me.polygons]
    for p in me.polygons: p.use_smooth = True
    while len(me.uv_layers) > 1: me.uv_layers.remove(me.uv_layers[-1])
    me.uv_layers[0].name = 'UVMap'
    return n
def crear(i, d):
    lig = i[0] == 'g' and i[1:].isdigit(); g, raza, edad, peso, alto, ropa, pelo, zap = d; md = TS.get_default_macro_info_dict(); md.update(gender=float(g), age=edad, weight=peso, height=alto, muscle=.5 if g else .42); md['race'].update(asian=raza[0], caucasian=raza[1], african=raza[2]); o = HS.create_human(macro_detail_dict=md)
    rd = random.Random(i); 
    for f in rd.sample(VAR, 12): TS.load_target(o, f, weight=rd.uniform(.12, .45), name='v_' + os.path.basename(f)[:40])
    r = HS.add_builtin_rig(o, 'game_engine'); extra = []
    for p, t in ((f'{MH}/clothes/{ropa}/*.mhclo', 'Clothes'), (f'{MH}/clothes/shoes0{zap}/*.mhclo', 'Clothes'), (f'{MH}/hair/{pelo}/*.mhclo', 'Hair'), (f'{MH}/eyes/low-poly/*.mhclo', 'Eyes'), (f'{MH}/eyebrows/eyebrow00{1 if g else 2}/*.mhclo', 'Eyebrows')): extra.append(HS.add_mhclo_asset(f1(p), o, asset_type=t, subdiv_levels=0, material_type='NONE' if False else 'MAKESKIN'))
    nv = len(o.data.vertices); kb = o.data.shape_keys.key_blocks; bas = np.zeros(nv * 3); kb[0].data.foreach_get('co', bas); tot = bas.copy()
    for k in kb[1:]:
        c = np.zeros(nv * 3); k.data.foreach_get('co', c); tot += (c - bas) * k.value
    tot = tot.reshape(-1, 3); dl = {}
    for n, l in EXPR.items():
        D = np.zeros(nv * 3)
        for f, w in l: k = TS.load_target(o, EX + f + '.target.gz', weight=0.0, name='ex_' + f) if 'ex_' + f not in o.data.shape_keys.key_blocks else o.data.shape_keys.key_blocks['ex_' + f]; c = np.zeros(nv * 3); k.data.foreach_get('co', c); D += (c - bas) * w
        dl[n] = D.reshape(-1, 3)
    # el jugador sale de los padres que elegiste: formas por origen sobre todo el cuerpo
    razas = {}
    if i in ('jm0', 'jf0'):
        for nr, rz in (('asiatico', (1, 0, 0)), ('caucasico', (0, 1, 0)), ('africano', (0, 0, 1))):
            md2 = TS.get_default_macro_info_dict(); md2.update(gender=float(g), age=edad, weight=peso, height=alto, muscle=.5 if g else .42); md2['race'].update(asian=rz[0], caucasian=rz[1], african=rz[2]); o2 = HS.create_human(macro_detail_dict=md2)
            rd2 = random.Random(i)
            for f in rd2.sample(VAR, 12): TS.load_target(o2, f, weight=rd2.uniform(.12, .45), name='v_' + os.path.basename(f)[:40])
            kb2 = o2.data.shape_keys.key_blocks; b2 = np.zeros(nv * 3); kb2[0].data.foreach_get('co', b2); t2 = b2.copy()
            for k in kb2[1:]:
                c = np.zeros(nv * 3); k.data.foreach_get('co', c); t2 += (c - b2) * k.value
            razas[nr] = t2.reshape(-1, 3) - tot; bpy.data.objects.remove(o2)
    ro, za, pe, oj, ce = extra; F = [aplana(o, .13 if lig else .50, 'piel')]
    # la ropa se separa un poco del cuerpo; los calcetines se quitan para que no atraviesen el pantalon
    for m, k in ((ro, .0035), (pe, 0)):
        if k:
            me = m.data; no = [v.normal.copy() for v in me.vertices]
            for b in (me.shape_keys.key_blocks if me.shape_keys else [None]):
                vs = b.data if b else me.vertices
                for v, q in zip(vs, no): v.co += q * (k + (.007 if v.co.z < .30 else 0))
    nr = len(ro.data.polygons); F.append(aplana(ro, min(1, (900 if lig else 2300) / nr), 'ropa')); F.append(aplana(za, .12 if lig else .42, 'zapato', filtro=lambda c: c.z > .125)); np_ = len(pe.data.polygons); F.append(aplana(pe, min(1, (450 if lig else 1500) / np_), 'pelo')); F.append(aplana(oj, .4 if lig else 1, 'ojo')); F.append(aplana(ce, .4 if lig else 1, 'ceja'))
    kd = kdtree.KDTree(nv); [kd.insert(c, j) for j, c in enumerate(tot)]; kd.balance()
    bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in F]; bpy.context.view_layer.objects.active = F[0]; bpy.ops.object.join(); C = F[0]; C.name = 'Cuerpo'; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    co = np.array([v.co for v in C.data.vertices]); ve = [kd.find_n(c, 3) for c in co]; mi = np.zeros(len(co), int)
    for p in C.data.polygons:
        for v in p.vertices: mi[v] = p.material_index
    nm = [m.name for m in C.data.materials]
    if not lig: C.shape_key_add(name='Basis')
    for n, D in razas.items():
        k = C.shape_key_add(name=n)
        for j, (c, l) in enumerate(zip(co, ve)):
            w = [1 / (q[2] + 1e-4) for q in l]; s = sum(w); k.data[j].co = Vector(c) + sum((Vector(D[q[1]]) * (a / s) for q, a in zip(l, w)), Vector())
    for n, D in ({} if lig else dl).items():
        k = C.shape_key_add(name=n)
        for j, (c, l) in enumerate(zip(co, ve)):
            if c[2] < tot[:, 2].max() * .78 or nm[mi[j]] in ('ropa', 'zapato', 'pelo', 'ojo'): continue
            w = [1 / (q[2] + 1e-4) for q in l]; s = sum(w); k.data[j].co = Vector(c) + sum((Vector(D[q[1]]) * (a / s) for q, a in zip(l, w)), Vector())
    for x in [o] + extra: bpy.data.objects.remove(x)
    for m in [m for m in C.modifiers]: C.modifiers.remove(m)
    C.parent = r; mo = C.modifiers.new('A', 'ARMATURE'); mo.object = r
    for vg in [v for v in C.vertex_groups if v.name not in r.data.bones]: C.vertex_groups.remove(vg)
    # la cara va en su propia malla: solo ella necesita los gestos, y asi el archivo pesa la cuarta parte
    partes = [C]
    if not lig:
        zc = float(max(c[2] for c in co)) * .80; ig = {k for k, n in enumerate(nm) if n in ('piel', 'ojo', 'ceja')}
        for p in C.data.polygons: p.select = p.material_index in ig and all(co[v][2] > zc for v in p.vertices)
        bpy.ops.object.select_all(action='DESELECT'); C.select_set(True); bpy.context.view_layer.objects.active = C; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.separate(type='SELECTED'); bpy.ops.object.mode_set(mode='OBJECT')
        K = [x for x in bpy.context.selected_objects if x is not C and x.type == 'MESH'][0]; K.name = 'Cara'; partes.append(K)
        if razas:
            for kb_ in [k for k in C.data.shape_keys.key_blocks[1:] if k.name not in razas]: C.shape_key_remove(kb_)
        else: C.shape_key_clear()
        for x in partes: bpy.ops.object.select_all(action='DESELECT'); x.select_set(True); bpy.context.view_layer.objects.active = x; bpy.ops.object.material_slot_remove_unused()
    r.name = 'Esqueleto'; hornear(r, ('Quieto', 'Caminar', 'Hablar', 'Sentado', 'SentadoHablar') if lig else JUGADOR if i[0] == 'j' and i[-1].isdigit() else NPC + (('Agacharse',) if i == 'jiwoo' else ())); tri = sum(len(p.vertices) - 2 for x in partes for p in x.data.polygons); alto_ = max(c[2] for c in co)
    bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in partes]; r.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{i}.glb', use_selection=True, export_animations=True, export_animation_mode='NLA_TRACKS', export_optimize_animation_size=True, export_force_sampling=False, export_morph=not lig, export_morph_normal=False, export_image_format='NONE', export_yup=True, export_apply=False, export_skins=True, export_influence_nb=4)
    print('LISTO', i, 'tri', tri, 'alto', round(float(alto_), 2), 'KB', os.path.getsize(f'{OUT}/{i}.glb') // 1024, flush=True)
    [bpy.data.objects.remove(x) for x in partes]; bpy.data.objects.remove(r); [bpy.data.actions.remove(a) for a in list(bpy.data.actions)]; bpy.ops.outliner.orphans_purge(do_recursive=False)
    for n in ('piel', 'ropa', 'zapato', 'pelo', 'ojo', 'ceja'):
        if n not in bpy.data.materials: mats[n] = bpy.data.materials.new(n)
for m in mats.values(): m.use_fake_user = True
for i, d in L.items():
    if not SOLO or i in SOLO: crear(i, d)
