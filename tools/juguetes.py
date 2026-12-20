"""Los juguetes de la sala y lo que aparece cuando eliges: cohete, maletin de doctor con estetoscopio,
balanza con mazo, y para distraer: pato, cubos y pelota. Tambien la peluca de juez.
Uso: python tools/juguetes.py CARPETA_POLYHAVEN SALIDA.glb [vista.png]"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix
PH, OUT = sys.argv[1:3]; VISTA = sys.argv[3] if len(sys.argv) > 3 else ''
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; rd = random.Random(7)
MATS = {}
def mat(n, c, r=.5, met=0.0, cc=0.0):
    if n in MATS: return MATS[n]
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = met; b.inputs['Coat Weight'].default_value = cc
    MATS[n] = m; return m

def prim(tipo, m, raiz, loc=(0, 0, 0), rot=(0, 0, 0), esc=(1, 1, 1), bisel=0.0, **kw):
    getattr(bpy.ops.mesh, 'primitive_' + tipo + '_add')(location=loc, rotation=rot, **kw)
    o = bpy.context.active_object; o.scale = esc; o.data.materials.append(m); o.parent = raiz
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bisel: md = o.modifiers.new('b', 'BEVEL'); md.width = bisel; md.segments = 3
    bpy.ops.object.shade_smooth(); return o

def raiz(n, pos):
    e = bpy.data.objects.new(n, None); sc.collection.objects.link(e); e.location = pos; return e

def tubo(puntos, r, m, padre, cerrado=False):
    cu = bpy.data.curves.new('t', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = 4; cu.use_fill_caps = True
    s = cu.splines.new('BEZIER'); s.bezier_points.add(len(puntos) - 1); s.use_cyclic_u = cerrado
    for p, q in zip(s.bezier_points, puntos): p.co = q; p.handle_left_type = p.handle_right_type = 'AUTO'
    o = bpy.data.objects.new('tubo', cu); sc.collection.objects.link(o); o.data.materials.append(m); o.parent = padre; return o

# ---------------------------------------------------------------- cohete de madera pintada
crema, rojo, azul, gris = mat('crema', (.92, .86, .74), .45, cc=.4), mat('rojo', (.62, .06, .05), .35, cc=.6), mat('vidrio', (.12, .35, .6), .1, cc=1), mat('metal', (.55, .55, .58), .3, 1)
C = raiz('Cohete', (0, 0, 0))
prim('cylinder', crema, C, (0, 0, .17), esc=(.055, .055, .11), bisel=.008, vertices=40)
prim('cone', rojo, C, (0, 0, .31), esc=(.055, .055, .06), vertices=40, radius1=1, radius2=0, depth=1)
prim('uv_sphere', rojo, C, (0, 0, .345), esc=(.012,) * 3, segments=16, ring_count=8)
prim('cylinder', rojo, C, (0, 0, .07), esc=(.058, .058, .012), bisel=.004, vertices=40)
prim('cone', gris, C, (0, 0, .045), esc=(.035, .035, .03), vertices=24, radius1=.7, radius2=1, depth=1)
for k in range(4):
    a = k * math.pi / 2; d = Vector((math.cos(a), math.sin(a), 0))
    f = prim('cube', rojo, C, tuple(d * .072 + Vector((0, 0, .1))), (0, 0, a), (.03, .005, .05), bisel=.003)
    bm = bmesh.new(); bm.from_mesh(f.data)
    for v in bm.verts:
        if v.co.z > 0 and (v.co.x * math.cos(a) + v.co.y * math.sin(a)) > 0: v.co.z -= .045
    bm.to_mesh(f.data); bm.free()
ven = prim('cylinder', azul, C, (0, -.052, .2), (math.radians(90), 0, 0), (.022, .022, .006), vertices=32)
prim('torus', gris, C, (0, -.055, .2), (math.radians(90), 0, 0), major_radius=.024, minor_radius=.004)

# ---------------------------------------------------------------- maletin de doctor y estetoscopio
blanco, rojo2, negro = mat('blanco', (.9, .9, .88), .4), mat('rojo2', (.7, .08, .08), .35, cc=.5), mat('negro', (.03, .03, .035), .45)
M = raiz('Maletin', (0, 0, 0))
prim('cube', rojo2, M, (0, 0, .085), esc=(.13, .065, .085), bisel=.018)
prim('cube', blanco, M, (0, -.066, .09), esc=(.03, .003, .009)); prim('cube', blanco, M, (0, -.0665, .09), esc=(.009, .0032, .03))
tubo([(-.05, 0, .17), (-.045, 0, .205), (0, 0, .215), (.045, 0, .205), (.05, 0, .17)], .008, negro, M)
prim('cube', gris, M, (0, -.066, .155), esc=(.02, .004, .008))
def estetoscopio(padre, pos, rot=0.0):
    E = raiz('Estetoscopio', pos); E.parent = padre; E.rotation_euler.z = rot
    pts = [(-.06, .1, .006), (-.07, .04, .006), (-.03, -.02, .006), (.02, -.06, .006), (.08, -.05, .006), (.12, .0, .006)]
    tubo(pts, .006, negro, E)
    tubo([(-.06, .1, .006), (-.08, .16, .006), (-.06, .2, .006)], .004, gris, E); tubo([(-.06, .1, .006), (-.03, .16, .006), (-.01, .19, .006)], .004, gris, E)
    prim('cylinder', gris, E, (.13, .01, .008), esc=(.022, .022, .008), vertices=32, bisel=.003)
    prim('cylinder', negro, E, (.13, .01, .016), esc=(.017, .017, .002), vertices=32)
    return E
estetoscopio(M, (.24, .02, 0), .4)

# ---------------------------------------------------------------- balanza y mazo
oro, madera = mat('oro', (.85, .62, .25), .25, 1), mat('madera', (.38, .2, .1), .45, cc=.3)
B = raiz('Balanza', (0, 0, 0))
prim('cylinder', madera, B, (0, 0, .015), esc=(.07, .07, .015), bisel=.004, vertices=40)
prim('cylinder', oro, B, (0, 0, .15), esc=(.007, .007, .13), vertices=16)
prim('uv_sphere', oro, B, (0, 0, .285), esc=(.013,) * 3, segments=16, ring_count=8)
prim('cylinder', oro, B, (0, 0, .27), (0, math.radians(90), 0), (.005, .005, .13), vertices=16)
for s in (-1, 1):
    for k in range(3):
        a = k * 2 * math.pi / 3; tubo([(s * .13, 0, .27), (s * .13 + .035 * math.cos(a), .035 * math.sin(a), .17)], .0012, oro, B)
    prim('uv_sphere', oro, B, (s * .13, 0, .17), esc=(.045, .045, .014), segments=24, ring_count=12)
Z = raiz('Mazo', (0, 0, 0))
prim('cylinder', madera, Z, (0, 0, .03), (0, math.radians(90), 0), (.028, .028, .055), bisel=.005, vertices=32)
for s in (-1, 1): prim('cylinder', oro, Z, (s * .045, 0, .03), (0, math.radians(90), 0), (.03, .03, .004), vertices=32)
prim('cylinder', madera, Z, (0, -.09, .03), (math.radians(90), 0, 0), (.008, .008, .09), vertices=16)
prim('cylinder', madera, Z, (.12, .02, .012), esc=(.05, .05, .012), bisel=.003, vertices=32)

# ---------------------------------------------------------------- peluca de juez (la que aparece)
peluca = mat('peluca', (.93, .92, .88), .85)
P = raiz('Peluca', (0, 0, 0))
prim('uv_sphere', peluca, P, (0, 0, 0), esc=(.105, .12, .095), segments=32, ring_count=16)
for fila, (z, n_, rr) in enumerate(((-.045, 16, .108), (-.075, 18, .112), (-.105, 18, .11), (-.135, 14, .1))):
    for k in range(n_):
        a = math.pi * .15 + (k / (n_ - 1)) * math.pi * 1.7 - math.pi / 2
        if fila > 1 and abs(math.sin(a + math.pi / 2)) > .8 and math.cos(a + math.pi / 2) < 0: continue
        prim('torus', peluca, P, (rr * math.cos(a), rr * math.sin(a) + .01, z), (math.radians(90), 0, a), major_radius=.016, minor_radius=.008, major_segments=16, minor_segments=8)
for k in range(9):
    a = math.radians(-60 + k * 15); prim('torus', peluca, P, (.08 * math.sin(a), .1 * math.cos(a) * -.2 - .02, .075 - abs(k - 4) * .006), (0, math.radians(90), a), major_radius=.014, minor_radius=.007, major_segments=16, minor_segments=8)

# ---------------------------------------------------------------- para distraer
D = raiz('Cubos', (0, 0, 0))
colores = [mat('c%d' % i, c, .5, cc=.3) for i, c in enumerate(((.85, .65, .2), (.15, .4, .6), (.25, .5, .25), (.75, .3, .15)))]
for i, (p, r) in enumerate((((0, 0, .03), 5), ((.065, .01, .03), -8), ((.03, .005, .09), 20), ((-.07, .05, .03), 35))):
    prim('cube', colores[i], D, p, (0, 0, math.radians(r)), (.03, .03, .03), bisel=.004)
L = raiz('Pelota', (0, 0, 0))
prim('uv_sphere', mat('pelota', (.85, .2, .15), .35, cc=.6), L, (0, 0, .07), esc=(.07,) * 3, segments=32, ring_count=16)
prim('torus', mat('franja', (.95, .85, .3), .35, cc=.6), L, (0, 0, .07), (math.radians(90), 0, 0), major_radius=.0695, minor_radius=.006)
prim('torus', mat('franja2', (.15, .35, .7), .35, cc=.6), L, (0, 0, .07), (0, math.radians(90), 0), major_radius=.0695, minor_radius=.006)
antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{PH}/rubber_duck_toy/rubber_duck_toy.gltf')
pato = raiz('Pato', (0, 0, 0))
for o in [o for o in bpy.data.objects if o not in antes and o.parent is None and o is not pato]: o.parent = pato
pato.scale = (.42,) * 3

for o in [C, M, B, Z, P, D, L, pato]: o.location = (0, 0, 0)
if VISTA:
    for i, o in enumerate([C, M, B, Z, P, D, L, pato]): o.location = ((i % 4) * .5 - .75, (i // 4) * .55, 0)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = (0, -2.1, 1.2); cam.rotation_euler = (math.radians(62), 0, 0)
    for i, (p, e) in enumerate((((-1, -1, 2), 300), ((1.5, -.5, 1), 120), ((0, 2, 2), 200))):
        l = bpy.data.objects.new(f'l{i}', bpy.data.lights.new(f'l{i}', 'POINT')); l.data.energy = e; l.location = p; sc.collection.objects.link(l)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs['Color'].default_value = (.3, .28, .25, 1)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 32; sc.render.resolution_x, sc.render.resolution_y = 800, 450; sc.render.filepath = VISTA
    bpy.ops.render.render(write_still=True); sys.exit()
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_image_format='JPEG', export_yup=True, export_apply=True)
print('LISTO juguetes')
