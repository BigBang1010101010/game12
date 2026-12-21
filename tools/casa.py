"""La sala de la casa donde creces. Se arma en Blender con muebles de Poly Haven (CC0),
se ilumina con el sol de la tarde y se hornea la luz en texturas: en el juego se ve como un render.
Uso: python tools/casa.py CARPETA_POLYHAVEN SALIDA.glb [vista.png] [muestras]"""
import bpy, bmesh, sys, math, os
import numpy as np
from mathutils import Vector
PH, OUT = sys.argv[1:3]; VISTA = sys.argv[3] if len(sys.argv) > 3 else ''; MUESTRAS = int(sys.argv[4]) if len(sys.argv) > 4 else 96
DIR = os.path.dirname(os.path.abspath(OUT)); TEXD = os.path.join(DIR, 'casa_tex'); os.makedirs(TEXD, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
X0, X1, Y0, Y1, H = -2.4, 2.4, -2.8, 2.8, 2.6
VEN = (-1.7, 0.1, 0.75, 2.15)   # ventana en la pared del fondo (y = Y1): x0, x1, z0, z1

def tex(n, ruta, color=True):
    im = bpy.data.images.load(ruta, check_existing=True)
    if not color: im.colorspace_settings.name = 'Non-Color'
    return im

def material(n, dif=None, nor=None, rough=None, color=(.8, .8, .8), escala=1.0, tinte=None, rugo=.7):
    m = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = rugo
    tc = nt.nodes.new('ShaderNodeTexCoord'); mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (escala,) * 3
    nt.links.new(tc.outputs['UV'], mp.inputs['Vector'])
    if dif:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = tex(n, dif); nt.links.new(mp.outputs['Vector'], t.inputs['Vector'])
        if tinte:
            mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs['Factor'].default_value = 1
            a, bb = [s for s in mx.inputs if s.type == 'RGBA']; bb.default_value = (*tinte, 1); nt.links.new(t.outputs['Color'], a)
            nt.links.new([s for s in mx.outputs if s.type == 'RGBA'][0], b.inputs['Base Color'])
        else: nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value = (*color, 1)
    if nor:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = tex(n + 'n', nor, False); nt.links.new(mp.outputs['Vector'], t.inputs['Vector'])
        nm = nt.nodes.new('ShaderNodeNormalMap'); nm.inputs['Strength'].default_value = .8; nt.links.new(t.outputs['Color'], nm.inputs['Color']); nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    if rough:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = tex(n + 'r', rough, False); nt.links.new(mp.outputs['Vector'], t.inputs['Vector']); nt.links.new(t.outputs['Color'], b.inputs['Roughness'])
    return m

def caja(n, a, b, mat, uv_esc=1.0):
    """Caja de la esquina a a la esquina b, con UV en metros (proyeccion por cara)."""
    me = bpy.data.meshes.new(n); bm = bmesh.new()
    r = bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = Vector([(a[i] + b[i]) / 2 + v.co[i] * abs(b[i] - a[i]) for i in range(3)])
    uv = bm.loops.layers.uv.new('UVMap')
    for f in bm.faces:
        nn = f.normal; ax = max(range(3), key=lambda i: abs(nn[i])); u, v_ = [i for i in range(3) if i != ax]
        for l in f.loops: l[uv].uv = (l.vert.co[u] * uv_esc, l.vert.co[v_] * uv_esc)
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(n, me); sc.collection.objects.link(o); me.materials.append(mat)
    return o

def junta(nombre, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); objs[0].name = nombre; return objs[0]

# ---------------------------------------------------------------- la sala
P = lambda n: f'{PH}/{n}/{n}_'
m_piso = material('piso', P('herringbone_parquet') + 'diff_1k.jpg', P('herringbone_parquet') + 'nor_1k.jpg', P('herringbone_parquet') + 'rough_1k.jpg', escala=.45)
m_pared = material('pared', P('painted_plaster_wall') + 'diff_1k.jpg', P('painted_plaster_wall') + 'nor_1k.jpg', None, escala=.5, tinte=(1.9, 1.72, 1.45), rugo=.85)
m_techo = material('techo', color=(.92, .9, .86), rugo=.9)
m_zoclo = material('zoclo', color=(.86, .84, .8), rugo=.45)
m_marco = material('marco', color=(.9, .88, .84), rugo=.4)
piso = caja('Piso', (X0 - .3, Y0 - .3, -.1), (X1 + .3, Y1 + .3, 0), m_piso)
techo = caja('Techo', (X0 - .3, Y0 - .3, H), (X1 + .3, Y1 + .3, H + .1), m_techo)
x0, x1, z0, z1 = VEN; g = .12
paredes = [caja('p1', (X0 - .12, Y0, 0), (X0, Y1, H), m_pared), caja('p2', (X1, Y0, 0), (X1 + .12, Y1, H), m_pared), caja('p3', (X0, Y0 - .12, 0), (X1, Y0, H), m_pared),
           caja('p4', (X0, Y1, 0), (x0, Y1 + g, H), m_pared), caja('p5', (x1, Y1, 0), (X1, Y1 + g, H), m_pared), caja('p6', (x0, Y1, 0), (x1, Y1 + g, z0), m_pared), caja('p7', (x0, Y1, z1), (x1, Y1 + g, H), m_pared)]
# puerta en la pared izquierda: un hueco no hace falta, basta el marco y una hoja cerrada
paredes.append(caja('puerta', (X0, -1.9, 0), (X0 + .04, -1.0, 2.1), material('puerta', color=(.62, .45, .3), rugo=.5)))
pared = junta('Paredes', paredes)
zoc = junta('Zoclo', [caja('z1', (X0, Y0, 0), (X0 + .015, Y1, .1), m_zoclo), caja('z2', (X1 - .015, Y0, 0), (X1, Y1, .1), m_zoclo), caja('z3', (X0, Y0, 0), (X1, Y0 + .015, .1), m_zoclo),
                      caja('z4', (X0, Y1 - .015, 0), (x0, Y1, .1), m_zoclo), caja('z5', (x1, Y1 - .015, 0), (X1, Y1, .1), m_zoclo),
                      caja('m1', (x0 - .06, Y1 - .03, z0 - .06), (x1 + .06, Y1 + .01, z0), m_marco), caja('m2', (x0 - .06, Y1 - .03, z1), (x1 + .06, Y1 + .01, z1 + .06), m_marco),
                      caja('m3', (x0 - .06, Y1 - .03, z0), (x0, Y1 + .01, z1), m_marco), caja('m4', (x1, Y1 - .03, z0), (x1 + .06, Y1 + .01, z1), m_marco),
                      caja('m5', ((x0 + x1) / 2 - .025, Y1 + .02, z0), ((x0 + x1) / 2 + .025, Y1 + .06, z1), m_marco), caja('m6', (x0, Y1 + .02, (z0 + z1) / 2 + .2), (x1, Y1 + .06, (z0 + z1) / 2 + .25), m_marco),
                      caja('m7', (x0 - .1, Y1 - .16, z0 - .04), (x1 + .1, Y1, z0), m_marco),
                      caja('m8', (X0 + .002, -2.0, 0), (X0 + .05, -1.9, 2.2), m_marco), caja('m9', (X0 + .002, -1.0, 0), (X0 + .05, -.9, 2.2), m_marco), caja('m10', (X0 + .002, -2.0, 2.1), (X0 + .05, -.9, 2.2), m_marco)])
# tapete tejido: rayas suaves hechas con nodos
m_tap = bpy.data.materials.new('tapete'); m_tap.use_nodes = True; nt = m_tap.node_tree; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = 1
w = nt.nodes.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value = 1.6; w.inputs['Distortion'].default_value = 3.0; w.bands_direction = 'X'
cr = nt.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].color = (.36, .14, .1, 1); cr.color_ramp.elements[0].position = .2; cr.color_ramp.elements[1].color = (.72, .58, .4, 1); cr.color_ramp.elements[1].position = .75
e = cr.color_ramp.elements.new(.5); e.color = (.5, .3, .2, 1)
nz = nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 300; bm_ = nt.nodes.new('ShaderNodeBump'); bm_.inputs['Strength'].default_value = .3
nt.links.new(w.outputs['Fac'], cr.inputs['Fac']); nt.links.new(cr.outputs['Color'], b.inputs['Base Color']); nt.links.new(nz.outputs['Fac'], bm_.inputs['Height']); nt.links.new(bm_.outputs['Normal'], b.inputs['Normal'])
tapete = caja('Tapete', (-1.3, -1.0, 0), (1.3, 1.6, .012), m_tap, .4)
# afuera: un pasto y unos muros para que la luz que entra rebote verde y tibia
m_pasto = material('pasto', color=(.12, .2, .06), rugo=1)
afuera = caja('Afuera', (-30, Y1 + .2, -.2), (30, 40, -.15), m_pasto)

# ---------------------------------------------------------------- muebles
def mueble(n, pos, giro=0, esc=1.0):
    antes = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{PH}/{n}/{n}.gltf')
    nuevos = [o for o in bpy.data.objects if o not in antes]
    raiz = [o for o in nuevos if o.parent is None]
    bpy.context.view_layer.update()
    mallas = [o for o in nuevos if o.type == 'MESH']
    for o in mallas:
        o.data = o.data.copy(); mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
    bpy.ops.object.select_all(action='DESELECT')
    for o in mallas: o.select_set(True)
    bpy.context.view_layer.objects.active = mallas[0]; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in nuevos:
        if o.type != 'MESH': bpy.data.objects.remove(o)
    o = junta(n, mallas) if len(mallas) > 1 else mallas[0]
    o.rotation_mode = 'XYZ'; o.rotation_euler = (0, 0, math.radians(giro)); o.scale = (esc,) * 3; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o

def medida(o):
    v = np.array([o.matrix_world @ x.co for x in o.data.vertices]); return v.min(0), v.max(0)

def al_piso(o, x, y, pegado=None):
    lo, hi = medida(o); c = (lo + hi) / 2
    o.location += Vector((x - c[0], y - c[1], -lo[2]))
    bpy.context.view_layer.update()
    if pegado == 'der': lo, hi = medida(o); o.location.x += X1 - .02 - hi[0]
    if pegado == 'izq': lo, hi = medida(o); o.location.x += X0 + .02 - lo[0]
    if pegado == 'fondo': lo, hi = medida(o); o.location.y += Y1 - .02 - hi[1]
    bpy.context.view_layer.update(); return o

muebles = []
sofa = mueble('sofa_02', (0, 0, 0), 90); muebles.append(al_piso(sofa, 1.9, -.1, 'der'))
muebles.append(al_piso(mueble('coffee_table_round_01', (0, 0, 0), 0, .62), .75, -.15))
muebles.append(al_piso(mueble('wooden_bookshelf_worn', (0, 0, 0), -90), -2.1, .2, 'izq'))
muebles.append(al_piso(mueble('potted_plant_02', (0, 0, 0)), 1.95, 2.35))
muebles.append(al_piso(mueble('Rockingchair_01', (0, 0, 0), 200), -1.85, 2.05))
lado = al_piso(mueble('side_table_01', (0, 0, 0)), 2.05, 1.25); muebles.append(lado)
lamp = mueble('vintage_oil_lamp', (0, 0, 0)); lo, hi = medida(lado); al_piso(lamp, 2.05, 1.25); lamp.location.z += hi[2] + .001; bpy.context.view_layer.update(); muebles.append(lamp)
muebles.append(al_piso(mueble('cardboard_box_01', (0, 0, 0), 15), -1.75, -1.25))
muebles.append(al_piso(mueble('painted_wooden_chair_01', (0, 0, 0), 120), .9, -2.3))
# libros en el librero: se buscan las repisas con rayos y se llenan con lomos de colores
import random; rd = random.Random(4); libro_m = []
for c in ((.45, .12, .1), (.13, .22, .35), (.62, .5, .3), (.2, .3, .2), (.8, .74, .62), (.35, .2, .3), (.55, .3, .12)):
    libro_m.append(material('libro%d' % len(libro_m), color=c, rugo=.6))
estante = muebles[2]; lo, hi = medida(estante); bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); libros = []
xc = (lo[0] + hi[0]) / 2; z = hi[2] - .02; repisas = []
while z > .05:
    ok, p_, *_ = sc.ray_cast(dg, Vector((xc, (lo[1] + hi[1]) / 2, z)), Vector((0, 0, -1)))
    if not ok: break
    repisas.append(p_.z); z = p_.z - .03
for i, zr in enumerate(repisas[1:] if len(repisas) > 1 else []):
    alto = repisas[i] - zr - .03; y = lo[1] + .06
    if alto < .12: continue
    while y < hi[1] - .1:
        if rd.random() < .12: y += rd.uniform(.05, .2); continue
        g_ = rd.uniform(.025, .055); h_ = min(alto - .01, rd.uniform(.17, .3)); pr = rd.uniform(.15, .22)
        libros.append(caja('lb', (lo[0] + .05, y, zr + .002), (lo[0] + .05 + pr, y + g_, zr + h_), rd.choice(libro_m))); y += g_ + .002
if libros: muebles.append(junta('Libros', libros))
print('repisas', [round(z, 2) for z in repisas], 'libros', len(libros))
for o in muebles: print('mueble', o.name, [round(float(a), 2) for a in medida(o)[1] - medida(o)[0]])

# ---------------------------------------------------------------- luz
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; en = w.node_tree.nodes.new('ShaderNodeTexEnvironment'); en.image = bpy.data.images.load(f'{PH}/autumn_park/autumn_park_2k.hdr')
w.node_tree.links.new(en.outputs['Color'], w.node_tree.nodes['Background'].inputs['Color']); w.node_tree.nodes['Background'].inputs['Strength'].default_value = 1.4
sol = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN')); sc.collection.objects.link(sol)
sol.data.energy = 5.5; sol.data.angle = math.radians(1.2); sol.data.color = (1.0, .82, .62)
d = Vector((.42, -1.0, -.62)).normalized(); sol.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
# relleno suave del techo, como si rebotara de la calle
rel = bpy.data.objects.new('rel', bpy.data.lights.new('rel', 'AREA')); sc.collection.objects.link(rel); rel.data.energy = 40; rel.data.size = 2.5; rel.data.color = (1, .93, .85); rel.location = (0, -.5, H - .05)

sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = MUESTRAS; sc.cycles.max_bounces = 6; sc.cycles.diffuse_bounces = 4; sc.cycles.glossy_bounces = 1
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'

if VISTA:   # una foto rapida desde los ojos de un nino, para revisar
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 18
    cam.location = (.1, -2.3, .78); cam.rotation_euler = (math.radians(88), 0, math.radians(-8))
    sc.render.resolution_x, sc.render.resolution_y = 640, 360; sc.cycles.samples = 48; sc.cycles.use_denoising = True; sc.render.filepath = VISTA
    bpy.ops.render.render(write_still=True); print('VISTA'); sys.exit()

# ---------------------------------------------------------------- horneado
def agx(x):
    """Curva parecida a la de Blender para pasar luz lineal a sRGB de 8 bits."""
    x = np.maximum(x * 1.0, 0); y = x / (1 + x) * 1.12; y = np.clip(y, 0, 1)
    return np.where(y <= .0031308, y * 12.92, 1.055 * np.power(y, 1 / 2.4) - .055)

hornear = [(piso, 2048), (pared, 2048), (techo, 1024), (zoc, 512), (tapete, 1024)] + [(o, 1024 if o.name in ('sofa_02', 'wooden_bookshelf_worn', 'Rockingchair_01') else 512) for o in muebles]
sc.cycles.samples = MUESTRAS; sc.render.bake.margin = 6; sc.render.bake.use_pass_direct = True; sc.render.bake.use_pass_indirect = True
sc.render.bake.use_pass_diffuse = True; sc.render.bake.use_pass_glossy = False; sc.render.bake.use_pass_transmission = True; sc.render.bake.use_pass_emit = True
def poda(o):
    """Quita las caras que nunca se ven desde dentro, para que la textura sea toda util."""
    bm = bmesh.new(); bm.from_mesh(o.data); fuera = []
    for f in bm.faces:
        c = f.calc_center_median(); n = f.normal
        if c.x < X0 - .01 or c.x > X1 + .01 or c.y < Y0 - .01 or c.y > Y1 + g - .005: fuera.append(f); continue
        if abs(n.z) > .9 and (c.z <= .001 or c.z >= H - .001) and o.name in ('Paredes', 'Zoclo'): fuera.append(f); continue
        if o.name == 'Piso' and n.z < .9: fuera.append(f)
        if o.name == 'Techo' and n.z > -.9: fuera.append(f)
    bmesh.ops.delete(bm, geom=fuera, context='FACES'); bm.to_mesh(o.data); bm.free()
for o in (piso, techo, pared, zoc): poda(o)
for o, res in hornear:
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    luz = o.data.uv_layers.new(name='luz'); o.data.uv_layers.active = luz
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.003, scale_to_bounds=True); bpy.ops.object.mode_set(mode='OBJECT')
    im = bpy.data.images.new(o.name + '_luz', res, res, float_buffer=True)
    for m in o.data.materials:
        nt = m.node_tree; t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; uvn = nt.nodes.new('ShaderNodeUVMap'); uvn.uv_map = 'luz'; nt.links.new(uvn.outputs['UV'], t.inputs['Vector']); nt.nodes.active = t; t.select = True
    bpy.ops.object.bake(type='COMBINED'); px = np.array(im.pixels[:]).reshape(res, res, 4)
    rgb = agx(px[..., :3]); out = os.path.join(TEXD, o.name + '.jpg')
    import subprocess
    raw = (np.flipud(rgb) * 255 + .5).astype(np.uint8)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{res}x{res}', '-i', '-', '-q:v', '3', out], input=raw.tobytes(), check=True)
    # en el juego: una sola textura con la luz ya puesta, sobre la UV nueva
    lit = bpy.data.images.load(out); mm = bpy.data.materials.new(o.name + '_m'); mm.use_nodes = True; b = mm.node_tree.nodes['Principled BSDF']
    t = mm.node_tree.nodes.new('ShaderNodeTexImage'); t.image = lit; uvn = mm.node_tree.nodes.new('ShaderNodeUVMap'); uvn.uv_map = 'luz'
    mm.node_tree.links.new(uvn.outputs['UV'], t.inputs['Vector']); mm.node_tree.links.new(t.outputs['Color'], b.inputs['Base Color']); b.inputs['Roughness'].default_value = 1
    o.data.materials.clear(); o.data.materials.append(mm)
    while len(o.data.uv_layers) > 1:
        for u in o.data.uv_layers:
            if u.name != 'luz': o.data.uv_layers.remove(u); break
    print('horneado', o.name, res, flush=True)
bpy.data.objects.remove(afuera)
bpy.ops.object.select_all(action='DESELECT')
for o, _ in hornear: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_image_format='JPEG', export_yup=True, export_apply=True)
print('LISTO casa')
