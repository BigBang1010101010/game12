"""Construye el campus 3D a partir de datos publicos de la ciudad de Cambridge (PDDL, dominio publico).
Uso: python tools/campus.py RUTA/cambridgegis_data demo
Escribe demo/modelos/campus.glb, demo/modelos/objetos.glb, demo/datos/colision.bin y demo/datos/campus.json
Eje X = este, Y = arriba, Z = sur (metros). Los nombres reales solo se usan como referencia interna."""
import sys, json, math, struct, collections
import numpy as np, shapely, shapely.ops, mapbox_earcut as earcut
from shapely.geometry import shape, Polygon, MultiPolygon, box, LineString, Point
from shapely.ops import unary_union
from shapely.prepared import prep
SRC, OUT = sys.argv[1], sys.argv[2]; rng = np.random.default_rng(11)
O = (-71.1169, 42.3745); KX = 111320 * math.cos(math.radians(O[1])); KY = 111320
BB = box((-71.1212 - O[0]) * KX, (42.3715 - O[1]) * KY, (-71.1110 - O[0]) * KX, (42.3785 - O[1]) * KY)
def capa(f):
    for x in json.load(open(f'{SRC}/{f}'))['features']:
        g = x.get('geometry')
        if not g or not g.get('coordinates'): continue
        ok = lambda p: [r for r in p if len(r) >= 4]
        if g['type'] == 'Polygon': g = dict(type='Polygon', coordinates=ok(g['coordinates']))
        elif g['type'] == 'MultiPolygon': g = dict(type='MultiPolygon', coordinates=[q for q in map(ok, g['coordinates']) if q])
        if not g['coordinates']: continue
        yield shapely.transform(shapely.force_2d(shape(g)), lambda p: (p - [O[0], O[1]]) * [KX, KY]), x['properties']
malos = collections.Counter()
def pols(g):
    if g.is_empty: return []
    if g.geom_type == 'Polygon': return [g]
    if hasattr(g, 'geoms'): return [q for h in g.geoms for q in pols(h)]
    return []
def limpio(g, n):
    if not g.is_valid: malos[n] += 1; g = g.buffer(0)
    return [q for q in pols(g) if q.area > .3]

# ------------------------------------------------------------------ malla
class Malla:
    def __init__(s): s.d = collections.defaultdict(lambda: ([], [], [], [], []))
    def tri(s, clave, P, N, U, C, I):
        p, n, u, c, i = s.d[clave]; b = sum(len(a) for a in p)
        p.append(np.asarray(P, np.float32)); n.append(np.asarray(N, np.float32)); u.append(np.asarray(U, np.float32)); c.append(np.asarray(C, np.float32)); i.append(np.asarray(I, np.uint32) + b)
    def quad(s, clave, P, U, C, N=None):
        """P: 4 puntos (x,y,z) en sentido antihorario vistos desde afuera"""
        P = np.asarray(P, np.float32)
        if N is None:
            N = np.cross(P[1] - P[0], P[2] - P[0]); l = np.linalg.norm(N)
            if l < 1e-6: N = np.cross(P[2] - P[0], P[3] - P[0]); l = np.linalg.norm(N)
            N = N / max(l, 1e-9)
        C = np.asarray(C, np.float32); C = np.tile(C, (4, 1)) if C.ndim == 1 else C
        s.tri(clave, P, np.tile(N, (4, 1)), U, C, [0, 1, 2, 0, 2, 3])
    def glb(s, ruta, nombre=lambda k: k):
        bina = bytearray(); acc = []; bv = []; meshes = []; nodes = []; mats = []; mi = {}; tot = 0
        def pon(a, t, ct, tgt, mm=False, norm=False):
            while len(bina) % 4: bina.append(0)
            o = len(bina); b = a.tobytes(); bina.extend(b); bv.append(dict(buffer=0, byteOffset=o, byteLength=len(b), target=tgt)); d = dict(bufferView=len(bv) - 1, componentType=ct, count=len(a), type=t)
            if mm: d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
            if norm: d['normalized'] = True
            acc.append(d); return len(acc) - 1
        nod = collections.defaultdict(list)
        for k in s.d:
            p, n, u, c, i = [np.concatenate(a) for a in s.d[k]]; nm, mat = k; tot += len(i) // 3
            if mat not in mi: mi[mat] = len(mats); mats.append(dict(name=mat, doubleSided=False))
            cc = np.clip(c * 255, 0, 255).astype(np.uint8)
            nod[nm].append(dict(attributes=dict(POSITION=pon(p, 'VEC3', 5126, 34962, True), NORMAL=pon(n, 'VEC3', 5126, 34962), TEXCOORD_0=pon(u, 'VEC2', 5126, 34962), COLOR_0=pon(cc, 'VEC4', 5121, 34962, norm=True)), indices=pon(i, 'SCALAR', 5125, 34963), material=mi[mat]))
        for nm, pr in nod.items(): meshes.append(dict(name=nm, primitives=pr)); nodes.append(dict(name=nm, mesh=len(meshes) - 1))
        while len(bina) % 4: bina.append(0)
        j = json.dumps(dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, materials=mats, accessors=acc, bufferViews=bv, buffers=[dict(byteLength=len(bina))])).encode()
        j += b' ' * (-len(j) % 4)
        with open(ruta, 'wb') as f: f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(bina))); f.write(struct.pack('<II', len(j), 0x4E4F534A) + j); f.write(struct.pack('<II', len(bina), 0x004E4942) + bytes(bina))
        print(ruta, 'triangulos', tot, 'nodos', len(nodes)); return tot
G = Malla(); colis = []                       # triangulos de colision
BL = (1, 1, 1, 1)
def ck(x, y): return f'c{int((x + 450) // 130)}_{int((y + 350) // 130)}'
V = lambda x, y, z: (x, z, -y)                # plano (este, norte, alto) -> Godot
def col_quad(a, b, c, d): colis.extend([a, b, c, a, c, d])

def tapa(pol, z, mat, color=BL, esc=.25, clave=None, arriba=True, colision=False, rot=0.):
    for q in pols(pol):
        q = shapely.geometry.polygon.orient(q); an = [np.array(q.exterior.coords)[:-1]] + [np.array(r.coords)[:-1] for r in q.interiors]; an = [a for a in an if len(a) >= 3]
        v = np.concatenate(an); e = np.cumsum([len(a) for a in an]).astype(np.uint32); i = earcut.triangulate_float64(v[:, :2].astype(np.float64), e)
        if len(i) == 0: continue
        t = i.reshape(-1, 3); a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]; s = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0]); t = np.where((s > 0)[:, None] == arriba, t, t[:, ::-1])
        P = np.column_stack([v[:, 0], np.full(len(v), z), -v[:, 1]]); cr, sr = math.cos(rot), math.sin(rot); U = np.column_stack([v[:, 0] * cr + v[:, 1] * sr, -(-v[:, 0] * sr + v[:, 1] * cr)]) * esc
        k = clave or ck(*q.representative_point().coords[0]); G.tri((k, mat), P, np.tile([0, 1 if arriba else -1, 0], (len(v), 1)), U, np.tile(color, (len(v), 1)), t.ravel())
        if colision: colis.extend([tuple(P[x]) for x in t.ravel()])

def suelo(pol, z, mat, color=BL, esc=.25, rot=0., celda=65):
    """Cubre un poligono grande cortado en cuadros para que se pueda descartar por distancia"""
    x0, y0, x1, y1 = pol.bounds
    for i in range(int(x0 // celda), int(x1 // celda) + 1):
        for j in range(int(y0 // celda), int(y1 // celda) + 1):
            r = pol.intersection(box(i * celda, j * celda, (i + 1) * celda, (j + 1) * celda)); 
            if not r.is_empty: tapa(r, z, mat, color, esc, rot=rot, clave='s' + ck((i + .5) * celda, (j + .5) * celda))

def uvc(i, a=0., b=0., c=1., d=1.):           # celda del atlas
    f, k = divmod(i, 4); m = 9 / 2048; w = .25 - 2 * m; x, y = k * .25 + m, f * .25 + m; return x + a * w, y + b * w, x + c * w, y + d * w
def panel(p0, p1, z0, z1, i, clave, tinte, ao=(1, 1), luz=None, a=0., c=1., b=0., d=1.):
    u0, v0, u1, v1 = uvc(i, a, b, c, d); l = rng.random() if luz is None else luz; t = np.array(tinte)
    lo, hi = [(*(t * k), l) for k in ao]
    G.quad((clave, 'fachadas'), [V(*p0, z0), V(*p1, z0), V(*p1, z1), V(*p0, z1)], [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], [lo, lo, hi, hi])
EST = dict(
    georgiano=dict(piso=3.3, vano=3.1, v=0, l=1, p=2, zoc=(.62, .60, .55), cor=(.93, .91, .85)), medio=dict(piso=4.6, vano=3.7, v=3, l=1, p=2, zoc=(.62, .60, .55), cor=(.93, .91, .85)),
    ventanal=dict(piso=4.1, vano=3.9, v=15, l=1, p=2, zoc=(.66, .62, .56), cor=(.80, .76, .68)), granito=dict(piso=4.0, vano=3.5, v=4, l=5, p=6, zoc=(.60, .59, .56), cor=(.92, .90, .84)),
    moderno=dict(piso=3.7, vano=4.2, v=7, l=8, p=7, zoc=(.42, .41, .40), cor=(.60, .58, .55)), gotico=dict(piso=8.2, vano=5.0, v=9, l=10, p=9, zoc=(.45, .40, .36), cor=(.55, .42, .34)),
    romanico=dict(piso=5.4, vano=4.0, v=11, l=12, p=11, zoc=(.46, .33, .27), cor=(.44, .28, .22)), casa=dict(piso=2.9, vano=3.0, v=13, l=14, p=13, zoc=(.45, .42, .40), cor=(.95, .94, .90)))
def muros(q, z0, z1, est, tinte=(1, 1, 1), clave=None, puertas=(), zocalo=True, col=True, cornisa=True, lisos=None, piso=None):
    e = EST[est]; q = shapely.geometry.polygon.orient(q.simplify(.12)); clave = clave or ck(*q.representative_point().coords[0]); H = z1 - z0; pf = piso or e['piso']; n = max(1, round(H / pf)); fh = H / n
    for an in [q.exterior] + list(q.interiors):
        pt = list(an.coords)
        for p0, p1 in zip(pt[:-1], pt[1:]):
            p0, p1 = np.array(p0), np.array(p1); L = math.dist(p0, p1)
            if L < .05: continue
            d = (p1 - p0) / L; nv = int(L // (e['vano'] * .82)); nv = max(1, round(L / e['vano'])) if L >= e['vano'] * .78 else 0
            if col: col_quad(V(*p0, z0 - .5), V(*p1, z0 - .5), V(*p1, z1), V(*p0, z1))
            pu = None
            for k, (px, py) in enumerate(puertas):
                t = float(np.dot(np.array([px, py]) - p0, d)); w_ = np.array([px, py]) - p0; dist = abs(float(d[0] * w_[1] - d[1] * w_[0]))
                if 0 <= t <= L and dist < 1.5 and nv: pu = min(nv - 1, int(t / L * nv))
            for f in range(n):
                a, b = z0 + f * fh, z0 + (f + 1) * fh; ao = (.62 if f == 0 and z0 < 1 else .94, .80 if f == n - 1 else 1.0)
                if f == 0 and n > 1: ao = (.62, 1.)
                if nv == 0: panel(p0, p1, a, b, e['l'], clave, tinte, ao, 1., 0, min(1, L / e['vano'])); continue
                for k in range(nv):
                    x0, x1 = p0 + d * L * k / nv, p0 + d * L * (k + 1) / nv; i = e['v'] if lisos is None or not lisos(f, k, nv) else e['l']
                    if f == 0 and pu == k: i = e['p']
                    panel(x0, x1, a, b, i, clave, tinte, ao)
            nor = np.array([d[1], -d[0]])
            if zocalo and L > .5:
                h = .55; o = nor * .10; c = (*e['zoc'], 1)
                if pu is None: segs = [(p0, p1)]
                else: segs = [(p0, p0 + d * (L * pu / nv)), (p0 + d * (L * (pu + 1) / nv), p1)]
                for s0, s1 in segs:
                    if math.dist(s0, s1) > .1: G.quad((clave, 'liso'), [V(*(s0 + o), z0), V(*(s1 + o), z0), V(*(s1 + o), z0 + h), V(*(s0 + o), z0 + h)], np.zeros((4, 2)), [(*np.array(c[:3]) * .6, 1)] * 2 + [c] * 2); G.quad((clave, 'liso'), [V(*(s0 + o), z0 + h), V(*(s1 + o), z0 + h), V(*s1, z0 + h), V(*s0, z0 + h)], np.zeros((4, 2)), c)
            if cornisa and L > .4:
                for (h0, h1, s) in ((z1 - .55, z1 - .22, .18), (z1 - .22, z1 + .08, .42)):
                    o0, o1 = p0 - d * s + nor * s, p1 + d * s + nor * s; c = np.array(e['cor'])
                    G.quad((clave, 'liso'), [V(*o0, h0), V(*o1, h0), V(*o1, h1), V(*o0, h1)], np.zeros((4, 2)), [(*c * .86, 1)] * 2 + [(*c, 1)] * 2); G.quad((clave, 'liso'), [V(*p0, h0), V(*p1, h0), V(*o1, h0), V(*o0, h0)], np.zeros((4, 2)), (*c * .45, 1))

def techo_anillos(q, z, pend, tope, mat='pizarra', color=BL, clave=None, vuelo=.45, paso=1.5):
    """Techo a cuatro aguas sobre cualquier planta: anillos hacia adentro que suben"""
    clave = clave or ck(*q.representative_point().coords[0]); base = q.buffer(vuelo, join_style=2); act = base; h = z
    while True:
        sub = min(paso * pend, z + tope - h); ins = act.buffer(-sub / pend, join_style=2); ins = unary_union([r for r in pols(ins) if r.area > .6]) if not ins.is_empty else ins
        ani = act.difference(ins) if not ins.is_empty else act; borde = act.boundary; alto = sub
        for r in pols(ani):
            r = shapely.geometry.polygon.orient(r); an = [np.array(r.exterior.coords)[:-1]] + [np.array(k.coords)[:-1] for k in r.interiors]; v = np.concatenate(an); i = earcut.triangulate_float64(v.astype(np.float64), np.cumsum([len(a) for a in an]).astype(np.uint32)).reshape(-1, 3)
            dd = shapely.distance(shapely.points(v), borde); ze = h + np.minimum(dd * pend, alto)
            if ins.is_empty: ze = h + np.minimum(dd * pend, alto) 
            P = np.column_stack([v[:, 0], ze, -v[:, 1]])
            for t in i:
                A, B, C = P[t]; N = np.cross(B - A, C - A); l = np.linalg.norm(N)
                if l < 1e-6: continue
                if N[1] < 0: B, C = C, B; N = -N
                N /= l; hd = np.array([N[0], N[2]]); m = np.linalg.norm(hd); dx = np.array([-hd[1], hd[0]]) / m if m > .02 else np.array([1., 0.]); dy = hd / m if m > .02 else np.array([0., 1.])
                U = [(np.dot(q_[[0, 2]], dx) * .22, np.dot(q_[[0, 2]], dy) * .22 * math.sqrt(1 + pend ** 2)) for q_ in (A, B, C)]
                G.tri((clave, mat), [A, B, C], [N] * 3, U, [color] * 3, [0, 1, 2])
        h += sub
        if ins.is_empty or h >= z + tope - 1e-3: 
            if not ins.is_empty: tapa(ins, h, mat if mat != 'pizarra' else 'grava', (.5, .5, .52, 1), .25, clave)
            return h
        act = ins
def techo_plano(q, z, clave=None, est='moderno', parapeto=.8, tinte=(1, 1, 1)):
    clave = clave or ck(*q.representative_point().coords[0]); tapa(q, z, 'grava', (.55, .55, .56, 1), .25, clave); c = np.array(EST[est]['cor']) * .95; e = q.exterior; i = q.buffer(-.35, join_style=2)
    if i.is_empty or i.geom_type != 'Polygon': return
    caja_anillo(q, i, z, z + parapeto, clave, (*c, 1))
def caja_anillo(q, i, z0, z1, clave, c):
    for an, s in ((shapely.geometry.polygon.orient(q).exterior, 1), (shapely.geometry.polygon.orient(i).exterior, -1)):
        p = list(an.coords)
        for a, b in zip(p[:-1], p[1:]):
            if s < 0: a, b = b, a
            G.quad((clave, 'liso'), [V(*a, z0), V(*b, z0), V(*b, z1), V(*a, z1)], np.zeros((4, 2)), c)
    tapa(q.difference(i), z1, 'liso', c, clave=clave)

# ---- primitivas con marco local: u a lo largo, v hacia afuera
class Marco:
    def __init__(s, o, ang): s.o = np.array(o, float); s.a = math.radians(ang); s.u = np.array([math.cos(s.a), math.sin(s.a)]); s.v = np.array([-s.u[1], s.u[0]]); s.ang = ang
    def p(s, u, v): return tuple(s.o + s.u * u + s.v * v)
    def loc(s, x, y): d = np.array([x, y]) - s.o; return float(d @ s.u), float(d @ s.v)
def caja(m, u0, u1, v0, v1, z0, z1, mat='liso', c=BL, clave=None, col=True, uv=0., tapas=True):
    E_ = [m.p(u0, v0), m.p(u1, v0), m.p(u1, v1), m.p(u0, v1)]; clave = clave or ck(*E_[0]); c = np.array(c, float); osc = np.array([*c[:3] * .72, c[3]])
    for k in range(4):
        a, b = E_[k], E_[(k + 1) % 4]; L = math.dist(a, b); U = [(0, z1 * uv), (L * uv, z1 * uv), (L * uv, z0 * uv), (0, z0 * uv)] if uv else np.zeros((4, 2))
        if uv: U = [(0, -z0 * uv), (L * uv, -z0 * uv), (L * uv, -z1 * uv), (0, -z1 * uv)]
        G.quad((clave, mat), [V(*a, z0), V(*b, z0), V(*b, z1), V(*a, z1)], U, [osc if z0 < .3 else c] * 2 + [c] * 2)
        if col: col_quad(V(*a, z0), V(*b, z0), V(*b, z1), V(*a, z1))
    if tapas:
        tapa(Polygon(E_), z1, mat, tuple(c), uv or .25, clave, colision=col); tapa(Polygon(E_), z0, mat, tuple(osc * [.7, .7, .7, 1]), uv or .25, clave, arriba=False) if z0 > .5 else None
def cilindro(x, y, r0, r1, z0, z1, mat='liso', c=BL, n=12, clave=None, col=False, fases=1, uv=0.):
    clave = clave or ck(x, y); a = np.linspace(0, 2 * np.pi, n + 1); s = (r0 - r1) / max(z1 - z0, .01)
    for k in range(n):
        A, B = (math.cos(a[k]), math.sin(a[k])), (math.cos(a[k + 1]), math.sin(a[k + 1])); P = [V(x + A[0] * r0, y + A[1] * r0, z0), V(x + B[0] * r0, y + B[1] * r0, z0), V(x + B[0] * r1, y + B[1] * r1, z1), V(x + A[0] * r1, y + A[1] * r1, z1)]
        N = np.array([(q[0], s, -q[1]) for q in (A, B, B, A)]); N /= np.linalg.norm(N, axis=1, keepdims=True); cc = np.array(c); estr = 1 if n < 16 or k % 2 else .86
        G.tri((clave, mat), P, N, [(k / n * 4, -z0 * uv), ((k + 1) / n * 4, -z0 * uv), ((k + 1) / n * 4, -z1 * uv), (k / n * 4, -z1 * uv)], [(*cc[:3] * .8 * estr, cc[3])] * 2 + [(*cc[:3] * estr, cc[3])] * 2, [0, 1, 2, 0, 2, 3])
        if col: col_quad(*P)
    if r1 > .02: tapa(Polygon([(x + math.cos(t) * r1, y + math.sin(t) * r1) for t in a[:-1]]), z1, mat, c, clave=clave)
def columna(x, y, r, z0, z1, c=(.94, .92, .87, 1), clave=None, cap=True):
    cilindro(x, y, r * 1.35, r * 1.35, z0, z0 + r * .5, c=c, n=14, clave=clave); cilindro(x, y, r, r * .84, z0 + r * .5, z1 - r * 1.5, c=c, n=24, clave=clave, col=True)
    cilindro(x, y, r * .86, r * 1.45, z1 - r * 1.5, z1 - r * .5, c=c, n=14, clave=clave); m = Marco((x, y), FR.ang); caja(m, -r * 1.5, r * 1.5, -r * 1.5, r * 1.5, z1 - r * .5, z1, c=c, clave=clave, col=False)
def dos_aguas(m, u0, u1, v0, v1, z0, z1, mat='pizarra', c=BL, clave=None, vuelo=.5, fronton=None, est=None, tinte=(1, 1, 1)):
    clave = clave or ck(*m.p(u0, v0)); vm = (v0 + v1) / 2; s = (z1 - z0) / (vm - v0); zv = z0 - vuelo * s; a = vm - v0 + vuelo; L = math.hypot(a, z1 - zv)
    for va, sg in ((v0 - vuelo, 1), (v1 + vuelo, -1)):
        P = [V(*m.p(u0 - vuelo, va), zv), V(*m.p(u1 + vuelo, va), zv), V(*m.p(u1 + vuelo, vm), z1), V(*m.p(u0 - vuelo, vm), z1)]; U = [(0, L * .22), ((u1 - u0) * .22, L * .22), ((u1 - u0) * .22, 0), (0, 0)]
        if sg < 0: P = [P[1], P[0], P[3], P[2]]; U = [U[1], U[0], U[3], U[2]]
        G.quad((clave, mat), P, U, c)
    for uu, sg in ((u0, -1), (u1, 1)):
        T = [V(*m.p(uu, v0), z0), V(*m.p(uu, v1), z0), V(*m.p(uu, vm), z1)]; 
        if sg < 0: T = [T[1], T[0], T[2]]
        N = np.cross(np.subtract(T[1], T[0]), np.subtract(T[2], T[0])); N = N / np.linalg.norm(N); cc = (*tinte, 1.)
        if est is not None: a0, b0, a1, b1 = uvc(EST[est]['l']); U = [(a0, b1), (a1, b1), ((a0 + a1) / 2, b0)]; G.tri((clave, 'fachadas'), T, [N] * 3, U, [cc] * 3, [0, 1, 2])
        else: G.tri((clave, 'liso'), T, [N] * 3, np.zeros((3, 2)), [fronton or BL] * 3, [0, 1, 2])
def piramide(m, u0, u1, v0, v1, z0, z1, mat='pizarra', c=BL, clave=None):
    E_ = [m.p(u0, v0), m.p(u1, v0), m.p(u1, v1), m.p(u0, v1)]; ap = V(*m.p((u0 + u1) / 2, (v0 + v1) / 2), z1); clave = clave or ck(*E_[0])
    for k in range(4):
        a, b = V(*E_[k], z0), V(*E_[(k + 1) % 4], z0); N = np.cross(np.subtract(b, a), np.subtract(ap, a)); N = N / np.linalg.norm(N); L = math.dist(a, b); h = math.dist(ap, a); G.tri((clave, mat), [a, b, ap], [N] * 3, [(0, h * .22), (L * .22, h * .22), (L * .11, 0)], [c] * 3, [0, 1, 2])
def escalera(m, u0, u1, v0, v1, z0, z1, n, c=(.80, .78, .73, 1), clave=None, mat='losa'):
    """sube de v0 (abajo) a v1 (arriba); colision en rampa"""
    for k in range(n): caja(m, u0, u1, v0 + (v1 - v0) * k / n, v1, z0 + (z1 - z0) * k / n, z0 + (z1 - z0) * (k + 1) / n, mat, c, clave, col=False, uv=.4)
    col_quad(V(*m.p(u0, v0), z0), V(*m.p(u1, v0), z0), V(*m.p(u1, v1), z1), V(*m.p(u0, v1), z1))
    for u in (u0, u1): col_quad(V(*m.p(u, v0), z0), V(*m.p(u, v1), z0), V(*m.p(u, v1), z1), V(*m.p(u, v0), z0 + .01))
FR = Marco((0, 0), -13.3)
def chimenea(m, u, v, z0, z1, w=.75, l=1.3, t=(1, 1, 1)):
    k = ck(*m.p(u, v)); E_ = [m.p(u - l, v - w), m.p(u + l, v - w), m.p(u + l, v + w), m.p(u - l, v + w)]
    for i in range(4): panel(E_[i], E_[(i + 1) % 4], z0, z1, 1, k, t, (1, .9), 1., 0, .5 if i % 2 else .8)
    caja(m, u - l - .12, u + l + .12, v - w - .12, v + w + .12, z1, z1 + .3, c=(.42, .40, .38, 1), col=False, clave=k)

# ------------------------------------------------------------------ datos
ed = {}
for g, p in capa('Basemap/Buildings/BASEMAP_Buildings.geojson'):
    if not g.centroid.within(BB) : continue
    for q in limpio(g, 'edificios'): ed.setdefault(p['BldgID'], []).append((q, (p.get('TOP_GL') or 0) * .3048, (p.get('ELEV_GL') or 0) * .3048, p['TYPE']))
HER = {'318-12': 'dormitorio', '266-20': 'comedor', '318-24': 'biblioteca', '318-16': 'oficina', '318-13': 'capilla', '266-7': 'ingenieria', '266-18': 'ciencias', '266-15': 'tribunal'}
nb = 0; PT = {}
YARD = Polygon([(-140, 20), (-120, 130), (-60, 150), (90, 110), (190, 35), (165, -170), (-110, -170), (-150, -80)])
def corr(q): return q.buffer(0)
def axis(q):
    c = list(q.minimum_rotated_rectangle.exterior.coords); e = max(((math.dist(c[k], c[k + 1]), k) for k in (0, 1))); a, b = c[e[1]], c[e[1] + 1]; an = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])); an = (an + 90) % 180 - 90; return Marco(q.centroid.coords[0], an)
def heroe(n, q, top, ele):
    k = 'h_' + n; m = axis(q); B = [m.loc(*p) for p in q.exterior.coords]; us = [b[0] for b in B]; vs = [b[1] for b in B]; u0, u1, v0, v1 = min(us), max(us), min(vs), max(vs)
    if n == 'dormitorio':
        e0 = m.p(0, v1 if m.v[0] > 0 else v0); d1 = m.p(-9, v1 if m.v[0] > 0 else v0); muros(q, 0, ele, 'georgiano', (1.04, 1, .98), k, [e0, d1], piso=ele / 4); h = techo_anillos(q, ele, .85, top - ele, clave=k)
        for u in (u0 + 3.2, u1 - 3.2):
            for v in (v0 + 1.6, v1 - 1.6): chimenea(m, u, v, ele - .5, top + 2.2)
        s = 1 if m.v[0] > 0 else -1; PT['puerta_dormitorio'] = m.p(0, (v1 if s > 0 else v0) + s * 2.2); PT['mira_dormitorio'] = m.p(0, 0)
        for u in (0, -9): vv = (v1 if s > 0 else v0); caja(m, u - 1.7, u + 1.7, min(vv, vv + s * 1.5), max(vv, vv + s * 1.5), 0, .18, 'losa', (.85, .83, .78, 1), k, uv=.4)
    elif n == 'oficina':
        s = -1 if m.v[0] > 0 else 1; vf = v1 if s > 0 else v0; D = [m.p(-11, vf), m.p(11, vf), m.p(-11, v0 + v1 - vf), m.p(11, v0 + v1 - vf)]; muros(q, 0, ele, 'granito', (1, 1, 1), k, D, piso=ele / 3); techo_anillos(q, ele, .5, 3.2, clave=k)
        for sv, vv in ((1, v1), (-1, v0)):                                             # pilastras blancas y frontis
            for u in (-6.3, -2.1, 2.1, 6.3): caja(m, u - .42, u + .42, min(vv, vv + sv * .34), max(vv, vv + sv * .34), 4.1, ele - .5, c=(.95, .93, .88, 1), clave=k, col=False); caja(m, u - .6, u + .6, min(vv, vv + sv * .46), max(vv, vv + sv * .46), ele - 1.1, ele - .5, c=(.97, .95, .90, 1), clave=k, col=False)
            for u in (-11, 11):
                caja(m, u - 2.2, u + 2.2, min(vv, vv + sv * 2.2), max(vv, vv + sv * 2.2), 0, .30, 'losa', (.9, .88, .83, 1), k, uv=.4); caja(m, u - 1.7, u + 1.7, min(vv, vv + sv * 1.4), max(vv, vv + sv * 1.4), .30, .5, 'losa', (.9, .88, .83, 1), k, uv=.4, col=False)
        for u in (-16, -6, 6, 16): chimenea(m, u, 0, ele + 1, top + 1.3, .6, 1.0, (.9, .86, .8))
        PT['puerta_oficina'] = m.p(11, vf + s * 3.2); PT['mira_oficina'] = m.p(11, 0)
    elif n == 'biblioteca':
        # frente norte: el lado mas cercano a la capilla
        cand = [(Marco(q.centroid.coords[0], a), a) for a in (-13.3,)]; m = cand[0][0]; B = [m.loc(*p) for p in q.exterior.coords]; vs = [b[1] for b in B]; us = [b[0] for b in B]; v1 = max(vs); u0, u1 = min(us), max(us); uc = (u0 + u1) / 2
        muros(q, 0, ele + 2.5, 'ventanal', (.98, .97, .96), k, [], piso=(ele + 2.5) / 4); techo_plano(q, ele + 2.5, k, 'granito', 1.2); alto = 3.9; pf = v1 + .2; A = 19.5; c = (.86, .83, .76, 1)
        caja(m, uc - A, uc + A, pf - 2, pf + 5.2, 0, alto, 'losa', c, k, uv=.3); escalera(m, uc - A + 3.2, uc + A - 3.2, pf + 17, pf + 5.2, 0, alto, 22, c, k)
        for s in (-1, 1): a, b = sorted((uc + s * (A - 3.2), uc + s * A)); caja(m, a, b, pf + 5.2, pf + 9, 0, alto + .7, 'losa', c, k, uv=.3); caja(m, a, b, pf + 9, pf + 14, 0, alto - 1.5, 'losa', c, k, uv=.3)
        for i in range(12): columna(*m.p(uc - A + 1.6 + i * (2 * A - 3.2) / 11, pf + 4.0), .62, alto, alto + 10.6, (.93, .90, .83, 1), k)
        caja(m, uc - A, uc + A, pf - 1, pf + 5.2, alto + 10.6, alto + 12.2, c=(.92, .89, .82, 1), clave=k); caja(m, uc - A - .5, uc + A + .5, pf - 1, pf + 5.8, alto + 12.2, alto + 12.9, c=(.95, .92, .85, 1), clave=k, col=False); caja(m, uc - A + .4, uc + A - .4, pf - 1, pf + 4.8, alto + 12.9, alto + 14.6, c=(.90, .87, .80, 1), clave=k, col=False)
        for i in range(5):                                                              # fondo del portico con puertas y ventanas
            a, b = uc - 15 + i * 6, uc - 9 + i * 6; panel(m.p(b, pf + .25), m.p(a, pf + .25), alto, alto + 5.2, 6 if i in (1, 2, 3) else 4, k, (.96, .93, .86), (.7, .85)); panel(m.p(b, pf + .25), m.p(a, pf + .25), alto + 5.2, alto + 10.6, 4, k, (.96, .93, .86), (.85, .6))
        PT['escalinata_abajo'] = m.p(uc, pf + 20); PT['escalinata_media'] = m.p(uc, pf + 11.1); PT['escalinata_alta'] = m.p(uc, pf + 5.6); PT['biblioteca_centro'] = m.p(uc, pf); PT['alto_escalinata'] = (alto, 0)
    elif n == 'capilla':
        m = Marco(q.centroid.coords[0], -13.3); B = [m.loc(*p) for p in q.exterior.coords]; v0 = min(b[1] for b in B); muros(q, 0, ele, 'medio', (1, .99, .98), k, [], piso=ele / 2, lisos=lambda f, j, nv: False)
        f = [m.loc(*p) for p in ((57, 25), (73, 21))]; ua, ub = f[0][0], f[1][0]; um = (ua + ub) / 2
        dos_aguas(m, -30, 31, -7.5, 11.5, ele, ele + 9.5, clave=k, est='medio'); dm = Marco(m.o, -13.3 + 90); 
        w = ub - ua; mt = Marco(m.p(um, v0), -13.3 - 90)                                   # u hacia el sur
        dos_aguas(mt, -18, 5.4, -w / 2, w / 2, ele, ele + 5.4, clave=k, fronton=(.95, .93, .88, 1)); caja(m, ua - .4, ub + .4, v0 - 5.4, v0 + .1, ele - 1.5, ele, c=(.95, .93, .88, 1), clave=k, col=False); caja(m, ua - .6, ub + .6, v0 - 6, v0, 0, .9, 'losa', (.85, .83, .78, 1), k, uv=.4); escalera(m, ua + 1, ub - 1, v0 - 8, v0 - 6, 0, .9, 5, (.85, .83, .78, 1), k)
        for i in range(4): columna(*m.p(ua + 1 + i * (w - 2) / 3, v0 - 4.6), .62, .9, ele - 1.5, (.96, .94, .89, 1), k)
        uu, vv = um, v0 + 7; W = (.96, .94, .89, 1)                                          # torre y aguja
        def cub(r, a, b, i=None, c=W):
            E_ = [m.p(uu - r, vv - r), m.p(uu + r, vv - r), m.p(uu + r, vv + r), m.p(uu - r, vv + r)]
            if i is None: caja(m, uu - r, uu + r, vv - r, vv + r, a, b, c=c, clave=k, col=False)
            else:
                for j in range(4): panel(E_[j], E_[(j + 1) % 4], a, b, i, k, (1, 1, 1), (1, 1))
        cub(5, ele, 22, 1); cub(5, 22, 28, 3); cub(5.5, 28, 29); cub(4.2, 29, 30.5); cub(3.4, 30.5, 38)
        for a in (-1, 1):
            for b in (-1, 1): columna(*m.p(uu + a * 3.5, vv + b * 3.5), .35, 30.5, 38, W, k)
            caja(m, uu - 1.2, uu + 1.2, vv + a * 3.42 - .02, vv + a * 3.42 + .02, 31.5, 36.5, c=(.18, .18, .2, 1), clave=k, col=False); caja(m, uu + a * 3.42 - .02, uu + a * 3.42 + .02, vv - 1.2, vv + 1.2, 31.5, 36.5, c=(.18, .18, .2, 1), clave=k, col=False)
        cub(4.3, 38, 39); X = m.p(uu, vv); cilindro(*X, 3, 3, 39, 45, c=W, n=8, clave=k); cilindro(*X, 3.4, 3.4, 45, 45.7, c=W, n=8, clave=k); cilindro(*X, 2.6, .12, 45.7, 66, c=(.93, .92, .90, 1), n=8, clave=k); cilindro(*X, .35, .35, 66, 66.7, c=(.85, .68, .30, 1), n=8, clave=k)
        PT['capilla'] = m.p(um, v0 - 12)
    elif n == 'comedor':
        m = Marco(q.centroid.coords[0], -9.8); B = [m.loc(*p) for p in q.exterior.coords]; u0 = min(b[0] for b in B); u1 = max(b[0] for b in B); L = shapely.transform(q, lambda a: np.array([m.loc(*p) for p in a]))
        def sec(u): s = L.intersection(LineString([(u, -80), (u, 80)])).bounds; return s[1], s[3]
        S = sec(u0 + 5); muros(q, 0, ele, 'gotico', (1, 1, 1), k, [], piso=ele / 2, lisos=lambda f, j, nv: f == 1 and nv < 3)
        uT = m.loc(148, 160)[0]; N = sec(u0 + 14); dos_aguas(m, u0 + .3, uT, N[0] + .4, N[1] - .4, ele, ele + 12.5, clave=k, est='gotico', vuelo=.7); ap = L.intersection(box(uT - 2, -80, 200, 80)); ap = shapely.transform(ap, lambda a: np.array([m.p(*p) for p in a])); techo_anillos(max(pols(ap), key=lambda r: r.area), ele, 1.05, 12, clave=k, vuelo=.6)
        no = L.intersection(box(u0, N[1] - .5, uT, 80)); 
        for r in pols(shapely.transform(no, lambda a: np.array([m.p(*p) for p in a]))): 
            if r.area > 40: techo_anillos(r, ele, .9, 6, clave=k)
        vt = (N[0] + N[1]) / 2 - 1; R = 6.4                                                # torre
        E_ = lambda r: [m.p(uT - r, vt - r), m.p(uT + r, vt - r), m.p(uT + r, vt + r), m.p(uT - r, vt + r)]
        for a, b, i in ((0, 14, 10), (14, 24, 10), (24, 34, 9), (34, 38, 10)):
            for j in range(4):
                P0, P1 = np.array(E_(R)[j]), np.array(E_(R)[(j + 1) % 4])
                for h in range(2): panel(P0 + (P1 - P0) * h / 2, P0 + (P1 - P0) * (h + 1) / 2, a, b, i, k, (1, 1, 1), (1, 1))
        caja(m, uT - R - .6, uT + R + .6, vt - R - .6, vt + R + .6, 38, 39, c=(.72, .62, .5, 1), clave=k, col=False)
        for a in (-1, 1):
            for b in (-1, 1): caja(m, uT + a * R - 1, uT + a * R + 1, vt + b * R - 1, vt + b * R + 1, 0, 41, c=(.50, .26, .20, 1), clave=k, col=False); piramide(m, uT + a * R - 1.1, uT + a * R + 1.1, vt + b * R - 1.1, vt + b * R + 1.1, 41, 47, clave=k)
        piramide(m, uT - R + .2, uT + R - .2, vt - R + .2, vt + R - .2, 39, 54, c=(1.15, 1, .98, 1), clave=k); caja(m, uT - 2.6, uT + 2.6, vt - 2.6, vt + 2.6, 50, 52, c=(.35, .36, .38, 1), clave=k, col=False); piramide(m, uT - 2.2, uT + 2.2, vt - 2.2, vt + 2.2, 52, 60, clave=k)
        for j in range(9): uu = u0 + 6 + j * 5.1; [caja(m, uu - .6, uu + .6, *sorted((sec(uu)[z], sec(uu)[z] + (1.5 if z else -1.5))), 0, ele - 3 - i_, c=(.55, .28, .22, 1), clave=k, col=False) for z, i_ in ((0, 0),)]
        vs_ = sec(u0 + 3)[0]; PT['puerta_comedor'] = m.p(u0 - 3.5, (S[0] + S[1]) / 2); PT['mira_comedor'] = m.p(u0 + 10, (S[0] + S[1]) / 2); vm = (S[0] + S[1]) / 2
        caja(m, u0 - 1.6, u0 + .2, vm - 3.4, vm + 3.4, 0, 6.2, c=(.55, .28, .22, 1), clave=k); dos_aguas(m, u0 - 1.6, u0, vm - 3.4, vm + 3.4, 6.2, 9.4, clave=k, fronton=(.72, .62, .5, 1), vuelo=.3); panel(m.p(u0 - 1.63, vm + 2.6), m.p(u0 - 1.63, vm - 2.6), 0, 5.4, 2, k, (.8, .7, .62), (.8, 1), 0.)
        panel(m.p(u0 + .06, vm + 7), m.p(u0 + .06, vm - 7), 10, ele + 5, 9, k, (1, 1, 1), (1, 1), 0.)
    elif n == 'ingenieria':
        pe = (-9.2, 415); muros(q, 0, ele, 'ventanal', (1.02, .97, .92), k, [pe], piso=ele / 4); techo_anillos(q, ele, .6, 5, clave=k); s = np.array([math.cos(math.radians(15.4)), math.sin(math.radians(15.4))]); mm = Marco(pe, -74.6)
        caja(mm, -2.4, 2.4, 0, 2.6, 0, .4, 'losa', (.85, .83, .78, 1), k, uv=.4); [columna(*mm.p(u, 2.1), .24, .4, 4.3, (.92, .90, .85, 1), k) for u in (-2, 2)]; caja(mm, -2.6, 2.6, 0, 2.8, 4.3, 5.1, c=(.92, .90, .85, 1), clave=k, col=False); PT['puerta_ingenieria'] = mm.p(0, 5); PT['mira_ingenieria'] = mm.p(0, -5)
    elif n == 'ciencias':
        m = Marco(q.centroid.coords[0], 15.4); B = [m.loc(*p) for p in q.exterior.coords]; u0 = min(b[0] for b in B); u1 = max(b[0] for b in B); v0 = min(b[1] for b in B); v1 = max(b[1] for b in B); q0 = Polygon(q.exterior); R = lambda a, b, c, d: shapely.transform(box(u0 + (u1 - u0) * a, v0 + (v1 - v0) * c, u0 + (u1 - u0) * b, v0 + (v1 - v0) * d), lambda x: np.array([m.p(*p) for p in x]))
        niv = [(q0, 0, 7.4), (q0.buffer(-3, join_style=2).intersection(R(.16, 1, .16, 1)), 7.4, 14.8), (q0.intersection(R(.30, .97, .30, .96)), 14.8, 22.2), (q0.intersection(R(.42, .9, .42, .92)), 22.2, 29.6), (q0.intersection(R(.5, .66, .5, .8)), 29.6, 38)]
        for j, (r, a, b) in enumerate(niv):
            for r in pols(r):
                if r.area > 30: muros(r, a, b, 'moderno', (.74, .72, .69), k, [(14, 172)] if j == 0 else [], zocalo=j == 0, cornisa=False, col=j < 2); techo_plano(r, b, k)
        pe = min(((math.dist(p, (22, 171)), p) for p in [tuple(np.array(a) + (np.array(b) - np.array(a)) * t) for a, b in zip(q.exterior.coords[:-1], q.exterior.coords[1:]) if math.dist(a, b) > 12 for t in np.linspace(.1, .9, 9)]))[1]
        cerca = min(zip(q.exterior.coords[:-1], q.exterior.coords[1:]), key=lambda s: LineString(s).distance(Point(pe))); an = math.degrees(math.atan2(cerca[1][1] - cerca[0][1], cerca[1][0] - cerca[0][0])); mm = Marco(pe, an)
        if shapely.contains_xy(q0, *mm.p(0, 2)): mm = Marco(pe, an + 180)
        caja(mm, -6, 6, 0, 5, 4.2, 4.8, c=(.70, .68, .64, 1), clave=k, col=False); [cilindro(*mm.p(u, 4.4), .22, .22, 0, 4.2, c=(.35, .35, .36, 1), clave=k, col=True) for u in (-5.4, 5.4)]
        for i in range(6): caja(mm, -4.5 + i * 1.5, -3.1 + i * 1.5, .02, .1, .1, 3.6, c=(.22, .27, .30, 1), clave=k, col=False)
        caja(mm, -4.8, 4.8, .02, .14, 3.6, 3.9, c=(.55, .12, .16, 1), clave=k, col=False); PT['puerta_ciencias'] = mm.p(0, 6.5); PT['mira_ciencias'] = mm.p(0, -5)
    elif n == 'tribunal':
        m = Marco(q.centroid.coords[0], 5.7); muros(q, 0, 11.2, 'romanico', (1, 1, 1), k, [], piso=5.6); techo_anillos(q, 11.2, .95, 8, clave=k, color=(1.25, .82, .72, 1)); f = [m.loc(*p) for p in ((-163, 273), (-149, 274.6))]; uc, vf = m.loc(-155.5, 273.8)
        caja(m, uc - 7.5, uc + 7.5, vf - 2.2, vf + .6, 0, .5, 'losa', (.7, .55, .45, 1), k, uv=.4); zc = (.50, .34, .27, 1); cl = (.68, .57, .46, 1)
        caja(m, uc - 7.5, uc + 7.5, vf - 1.4, vf + .4, 5.9, 8.4, c=zc, clave=k, col=False)
        for j in range(30): caja(m, uc - 7.5 + j * .5, uc - 7 + j * .5, vf - 1.46, vf - 1.38, 7.3 + (j % 2) * .45, 7.75 + (j % 2) * .45, c=cl, clave=k, col=False)
        for u in (-7.1, -2.45, 2.45, 7.1): caja(m, uc + u - .6, uc + u + .6, vf - 1.4, vf + .2, .5, 3.4, c=zc, clave=k); [cilindro(*m.p(uc + u + h * .42, vf - 1.5), .15, .15, .8, 3, c=cl, n=8, clave=k) for h in (-1, 1)]; caja(m, uc + u - .75, uc + u + .75, vf - 1.6, vf + .2, 3.0, 3.4, c=cl, clave=k, col=False)
        for c_ in (-4.78, 0, 4.78):                                                         # tres arcos
            r = 1.75 if c_ else 1.85; P_ = 14; hs = [(c_ - r * math.cos(t), 3.4 + r * math.sin(t)) for t in np.linspace(0, math.pi, P_ + 1)]; lim = 2.6
            for (a0, z_0), (a1, z_1) in zip(hs[:-1], hs[1:]):
                for vv, inv in ((vf - 1.4, 0),): G.quad((k, 'liso'), [V(*m.p(uc + a0, vv), z_0), V(*m.p(uc + a1, vv), z_1), V(*m.p(uc + a1, vv), 5.95), V(*m.p(uc + a0, vv), 5.95)], np.zeros((4, 2)), zc)
                d = .38; e0, e1 = [(c_ + (a - c_) * (1 + d / r), 3.4 + (z - 3.4) * (1 + d / r)) for a, z in ((a0, z_0), (a1, z_1))]; G.quad((k, 'liso'), [V(*m.p(uc + a0, vf - 1.45), z_0), V(*m.p(uc + a1, vf - 1.45), z_1), V(*m.p(uc + e1[0], vf - 1.45), e1[1]), V(*m.p(uc + e0[0], vf - 1.45), e0[1])], np.zeros((4, 2)), cl)
                G.quad((k, 'liso'), [V(*m.p(uc + a1, vf - 1.4), z_1), V(*m.p(uc + a0, vf - 1.4), z_0), V(*m.p(uc + a0, vf + .2), z_0), V(*m.p(uc + a1, vf + .2), z_1)], np.zeros((4, 2)), (.45, .30, .23, 1))
            for a_ in ((c_ - 2.4, c_ - r), (c_ + r, c_ + 2.4)): G.quad((k, 'liso'), [V(*m.p(uc + a_[0], vf - 1.4), 3.4), V(*m.p(uc + a_[1], vf - 1.4), 3.4), V(*m.p(uc + a_[1], vf - 1.4), 5.95), V(*m.p(uc + a_[0], vf - 1.4), 5.95)], np.zeros((4, 2)), zc)
            if c_ == 0: panel(m.p(uc - 1.5, vf - .12), m.p(uc + 1.5, vf - .12), .5, 4.6, 2, k, (.7, .5, .42), (.7, .6), 0.)
            else: caja(m, uc + c_ - 1.6, uc + c_ + 1.6, vf - .14, vf - .1, .5, 4.9, c=(.16, .11, .09, 1), clave=k, col=False)
        X = m.loc(-144, 274); cilindro(*m.p(*X), 3.1, 3.1, 0, 14, c=zc, n=16, clave=k, col=True); tp = [m.p(X[0] + 3.35 * math.cos(t), X[1] + 3.35 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 13)]; [panel(tp[j], tp[j + 1], za, zb, i_, k, (.95, .95, .95), (.8, 1), None, 0, .9) for j in range(12) for za, zb, i_ in ((0, 4.6, 12), (4.6, 9.2, 11 if j % 2 else 12), (9.2, 13.7, 11))]; cilindro(*m.p(*X), 3.5, 3.5, 13.6, 14.3, c=cl, n=16, clave=k); cilindro(*m.p(*X), 3.6, .05, 14.3, 21, 'pizarra', (1.25, .82, .72, 1), 16, k, uv=.22)
        PT['puerta_tribunal'] = m.p(uc, vf - 5); PT['mira_tribunal'] = m.p(uc, vf + 5)

TODO = []; tint_casa = [(1, .98, .92), (.82, .86, .88), (.93, .85, .66), (.72, .78, .72), (.86, .72, .66), (.98, .98, .98), (.64, .70, .78)]
for bid, l in ed.items():
    for q, top, ele, ty in l:
        if ty not in ('BLDG', 'OVHD-WALKWAY', 'BLDG-UC', 'GARAGE', 'SHED') and top < 2: continue
        TODO.append(q); nb += 1
        if bid in HER and q.area > 300: heroe(HER[bid], q, top, ele); continue
        c = q.centroid; a = q.area; ele = max(ele, 2.6) if ele > 0 else max(top * .8, 2.6); top = max(top, ele); t = np.clip(1 + rng.normal(0, .05, 3), .86, 1.1)
        en = YARD.contains(c); casa = a < 420 and top < 15 and not en and (c.x > 60 and c.y > 230 or c.x > 200 or c.x < -260)
        if a < 14: muros(q, 0, ele, 'georgiano', t, cornisa=False, lisos=lambda *_: True); techo_plano(q, ele, parapeto=.2); continue
        mr = min(zip(q.exterior.coords[:-1], q.exterior.coords[1:]), key=lambda s: -math.dist(*s)); pu = [tuple((np.array(mr[0]) + np.array(mr[1])) / 2)]
        if casa: muros(q, 0, ele, 'casa', tint_casa[rng.integers(len(tint_casa))], puertas=[]); techo_anillos(q, ele, .9, max(2, min(5, top - ele + 1)))
        elif top > 27 or (a > 2600 and not en and rng.random() < .55): muros(q, 0, top, 'moderno', t, puertas=pu, cornisa=False); techo_plano(q, top)
        elif en or top < 18: muros(q, 0, ele, 'georgiano' if a < 1900 else 'ventanal', t, puertas=pu); techo_anillos(q, ele, .75, max(1.5, min(6, top - ele + .5)))
        else: muros(q, 0, top, 'ventanal', t, puertas=pu); techo_plano(q, top, est='ventanal')
print('edificios', nb, 'poligonos corregidos', dict(malos))
TOD = unary_union([t.buffer(0) for t in TODO])

# ------------------------------------------------------------------ suelo
def junta(f): return unary_union([r.intersection(BB) for g, p in capa(f) if g.intersects(BB) for r in limpio(g, f)])
calles = junta('Basemap/Roads/BASEMAP_Roads.geojson'); aceras = junta('Basemap/Sidewalks/BASEMAP_Sidewalks.geojson'); cam = unary_union([junta('Basemap/Private_Walkways/BASEMAP_PrivateWalkways.geojson'), junta('Basemap/Public_Footpaths/BASEMAP_PublicFootpaths.geojson')]); plz = junta('Basemap/Plazas/BASEMAP_Plazas.geojson')
print('calles', round(calles.area), 'aceras', round(aceras.area), 'caminos', round(cam.area), 'plazas', round(plz.area))
suelo(box(-520, -430, 600, 560), 0, 'pasto', esc=.11)
suelo(calles, .02, 'asfalto', esc=.16); suelo(cam.difference(plz), .05, 'grava', (1.0, .97, .92, 1), .2); suelo(aceras, .07, 'adoquin', esc=.36, rot=.23); suelo(plz, .09, 'losa', (.60, .575, .54, 1), .25, rot=-.23)

# tipo de piso en celdas de 1 m, para el sonido de los pasos: 0 pasto 1 asfalto 2 grava 3 adoquin 4 losa
import cv2
sx, sy, sw, sh = -200, -100, 360, 410; pis = np.zeros((sh, sw), np.uint8)
for ge, k in ((calles, 1), (cam, 2), (aceras, 3), (plz, 4)):
    for q in pols(ge):
        cv2.fillPoly(pis, [np.round((np.array(r.coords)[:, :2] - (sx, sy)) * 16).astype(np.int32) for r in [q.exterior] + list(q.interiors)], k, shift=4)
open(OUT + '/datos/piso.bin', 'wb').write(pis.tobytes())                                  # fila 0 = z +100 hacia el norte

# ------------------------------------------------------------------ rejas y muros
tr = 0
for g, p in capa('Basemap/Fences/BASEMAP_Fences.geojson'):
    for l in (g.geoms if hasattr(g, 'geoms') else [g]):
        if l.geom_type != 'LineString' or not l.intersects(BB) or l.length < 1: continue
        l = l.simplify(.1); pe = YARD.buffer(6).contains(l.centroid) and YARD.buffer(-14).contains(l.centroid) ; h = 1.9; pts = list(l.coords)
        if pe: continue                                                                  # dentro del patio se camina libre
        for a, b in zip(pts[:-1], pts[1:]):
            L = math.dist(a, b); 
            if L < .2: continue
            k = 'r' + ck(*a)
            for inv in (0, 1): P = [V(*a, .05), V(*b, .05), V(*b, h), V(*a, h)]; U = [(0, 1), (L / 2, 1), (L / 2, 0), (0, 0)]; P, U = (P, U) if not inv else ([P[1], P[0], P[3], P[2]], [U[1], U[0], U[3], U[2]]); G.quad((k, 'reja'), P, U, BL)
            col_quad(V(*a, 0), V(*b, 0), V(*b, 2.6), V(*a, 2.6)); 
            if not pe and L > 6 and YARD.buffer(12).contains(l.centroid):
                n = int(L // 9) + 1; d = (np.array(b) - a) / L; m = Marco(a, math.degrees(math.atan2(d[1], d[0])))
                for i in range(n): u = i * L / n; [panel(E0, E1, 0, 2.3, 1, k, (1, 1, 1), (.7, 1), 1., 0, .3) for E0, E1 in zip(*(lambda e: (e, e[1:] + e[:1]))([m.p(u - .38, -.38), m.p(u + .38, -.38), m.p(u + .38, .38), m.p(u - .38, .38)]))]; caja(m, u - .46, u + .46, -.46, .46, 2.3, 2.5, c=(.80, .77, .70, 1), clave=k, col=False); tr += 1
for g, p in capa('Basemap/Walls/BASEMAP_Walls.geojson'):
    for l in (g.geoms if hasattr(g, 'geoms') else [g]):
        if l.geom_type != 'LineString' or not l.intersects(BB) or l.length < 1: continue
        if any(Point(v).distance(l) < 9 for q_, v in PT.items() if q_.startswith('puerta')) or Point(-133, 17).distance(l) < 14 or (PT.get('escalinata_media') and Point(PT['escalinata_media']).distance(l) < 24): continue
        for a, b in zip(list(l.coords)[:-1], list(l.coords)[1:]):
            L = math.dist(a, b)
            if L > .3: m = Marco(a, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))); caja(m, 0, L, -.2, .2, 0, .8, 'adoquin', (1.1, 1, .95, 1), 'r' + ck(*a), uv=.5); caja(m, -.05, L + .05, -.27, .27, .8, .92, c=(.78, .75, .69, 1), clave='r' + ck(*a), col=False)
# entrada principal: pilares de ladrillo y herreria
m = Marco((-131.5, 15), 76.7); k = 'h_entrada'
def pilar(u, w, h, bola=True):
    e = [m.p(u - w, -w), m.p(u + w, -w), m.p(u + w, w), m.p(u - w, w)]
    for j in range(4): panel(e[j], e[(j + 1) % 4], 0, h, 1, k, (1.02, 1, 1), (.7, 1), 1., 0, min(1, w / 1.4)); col_quad(V(*e[j], 0), V(*e[(j + 1) % 4], 0), V(*e[(j + 1) % 4], h), V(*e[j], h))
    caja(m, u - w - .1, u + w + .1, -w - .1, w + .1, 0, .5, c=(.80, .77, .70, 1), clave=k, col=False); caja(m, u - w - .16, u + w + .16, -w - .16, w + .16, h, h + .35, c=(.86, .83, .76, 1), clave=k, col=False)
    if bola: cilindro(*m.p(u, 0), .28, .42, h + .35, h + .8, c=(.86, .83, .76, 1), clave=k); cilindro(*m.p(u, 0), .42, .05, h + .8, h + 1.4, c=(.86, .83, .76, 1), clave=k)
for s in (-1, 1): pilar(s * 3.4, .85, 5.2); pilar(s * 8, .6, 3.6); pilar(s * 13.5, .6, 3.2)
fe = (.07, .07, .075, 1)
for s in (-1, 1):
    for a, b, h in ((8.6, 12.9, 2.7),):
        u0, u1 = sorted((s * a, s * b)); caja(m, u0, u1, -.04, .04, .35, .43, c=fe, clave=k, col=False); caja(m, u0, u1, -.04, .04, h - .35, h - .27, c=fe, clave=k); [caja(m, u - .025, u + .025, -.025, .025, .1, h, c=fe, clave=k, col=False) for u in np.arange(u0 + .12, u1, .24)]; col_quad(V(*m.p(u0, 0), 0), V(*m.p(u1, 0), 0), V(*m.p(u1, 0), 3), V(*m.p(u0, 0), 3))
arc = [(2.55 * -math.cos(t), 5.0 + 1.5 * math.sin(t)) for t in np.linspace(0, math.pi, 17)]
for (a, za), (b, zb) in zip(arc[:-1], arc[1:]):
    for d in (0, .45): G.quad((k, 'liso'), [V(*m.p(a, -.05), za + d), V(*m.p(b, -.05), zb + d), V(*m.p(b, -.05), zb + d + .1), V(*m.p(a, -.05), za + d + .1)], np.zeros((4, 2)), fe); G.quad((k, 'liso'), [V(*m.p(b, .05), zb + d), V(*m.p(a, .05), za + d), V(*m.p(a, .05), za + d + .1), V(*m.p(b, .05), zb + d + .1)], np.zeros((4, 2)), fe)
    caja(m, a - .03, a + .03, -.04, .04, za, za + .5, c=fe, clave=k, col=False)
cilindro(*m.p(0, 0), .3, .02, 7, 7.9, c=(.80, .62, .28, 1), n=8, clave=k)
for s in (-1, 1):                                                                        # hojas abiertas
    mm = Marco(m.p(s * 2.5, 0), 76.7 + (180 if s > 0 else 0) + (78 if s > 0 else -78)); [caja(mm, u - .03, u + .03, -.03, .03, .1, 3.6 + .5 * u / 2.3, c=fe, clave=k, col=False) for u in np.arange(0, 2.4, .2)]; [caja(mm, 0, 2.35, -.035, .035, z, z + .08, c=fe, clave=k, col=False) for z in (.3, 1.6, 3.3)]
PT['entrada'] = m.p(0, 0); PT['afuera'] = (-131.5 - 14 * math.cos(math.radians(-13.3)), 15 - 14 * math.sin(math.radians(-13.3)))
PT['plaza'] = (0, 160); PT['patio'] = (-60, 5)

# ------------------------------------------------------------------ arboles y objetos
hue = TOD.buffer(1.6); ph = prep(hue); ev = unary_union([Point(PT['escalinata_media']).buffer(21), Point(PT['entrada']).buffer(9), Point(PT['plaza']).buffer(12)] + [Point(PT[f'puerta_{n}']).buffer(5) for n in ('dormitorio', 'oficina', 'comedor', 'ingenieria', 'ciencias', 'tribunal')]); arb = []; quit_ = 0
for g, p in capa('Environmental/Trees/ENVIRONMENTAL_StreetTrees.geojson'):
    if p.get('SiteType') != 'Tree' or not BB.contains(g): continue
    if ph.contains(g) or ev.contains(g): quit_ += 1; continue
    d = float(p.get('diameter') or 8); sp = (p.get('CommonName') or p.get('SpeciesShort') or '').lower(); arb.append([round(g.x, 2), round(-g.y, 2), round(min(d, 42), 1), int(rng.integers(0, 4)), round(float(rng.random()), 3)])
obj = collections.defaultdict(list); cb = cam.intersection(YARD).buffer(-.3)
puestos = []
for r in pols(cam.intersection(YARD.buffer(20))) + pols(plz.intersection(box(-60, 150, 70, 185))):
    for an in [r.exterior] + list(r.interiors):
        if an.length < 25: continue
        for s in np.arange(7, an.length, 21):
            a, b = an.interpolate(s), an.interpolate(min(s + .5, an.length)); n = np.array([b.y - a.y, -(b.x - a.x)]); l = np.linalg.norm(n)
            if l < .1: continue
            for sg in (1, -1):
                x, y = a.x + n[0] / l * .7 * sg, a.y + n[1] / l * .7 * sg
                if not cam.contains(Point(x, y)) and not plz.contains(Point(x, y)) and not ph.contains(Point(x, y)) and not ev.contains(Point(x, y)) and all(math.dist((x, y), q) > 13 for q in puestos): puestos.append((x, y)); obj['farol'].append([round(x, 2), round(-y, 2), 0.]); break
ban = 0
for x, z, _ in list(obj['farol']):
    if rng.random() < .42:
        a = rng.uniform(0, 6.28)
        for t in range(8):
            px, py = x + 3 * math.cos(a + t), -z + 3 * math.sin(a + t); w = Point(px, py)
            if not cam.contains(w) and cam.distance(w) < .9 and not ph.contains(w) and not ev.contains(w) and all(math.dist((px, -py), (q[0], q[1])) > 2 for q in arb if abs(q[0] - px) < 3): n = np.array(shapely.ops.nearest_points(w, cam)[1].coords[0]) - [px, py]; obj['banca'].append([round(px, 2), round(-py, 2), round(math.atan2(n[0], -n[1]), 3)]); break
cs = [(-55, 25), (-35, 45), (20, -20), (60, -30), (40, 5), (-60, -30), (100, 0), (0, 60)]
for cx, cy in cs:
    for _ in range(7):
        x, y = cx + rng.normal(0, 5), cy + rng.normal(0, 5); w = Point(x, y)
        if not ph.contains(w) and not ev.contains(w): obj['silla'].append([round(x, 2), round(-y, 2), round(rng.uniform(0, 6.28), 2), int(rng.integers(0, 5))])
hoj = []; zona = YARD.difference(TOD.buffer(.5))
for x, z, d, t, r in arb:
    if YARD.buffer(40).contains(Point(x, -z)):
        for _ in range(int(3 + d * .45)): a, q = rng.uniform(0, 6.28), abs(rng.normal(0, 2 + d * .1)); hoj.append([round(x + q * math.cos(a), 2), round(z + q * math.sin(a), 2), t])
json.dump(dict(arboles=arb, objetos=obj, hojas=hoj, puntos={k: [round(v[0], 2), round(-v[1], 2)] for k, v in PT.items()}), open(f'{OUT}/datos/campus.json', 'w'), separators=(',', ':'))
c = np.array(colis, np.float32); c.tofile(f'{OUT}/datos/colision.bin'); print('arboles', len(arb), 'descartados', quit_, 'faroles', len(obj['farol']), 'bancas', len(obj['banca']), 'pilares', tr, 'colision', len(c) // 3)
G.glb(f'{OUT}/modelos/campus.glb')

# ------------------------------------------------------------------ objetos sueltos (cada uno un nodo)
G = Malla(); colis = []; M0 = Marco((0, 0), 0); neg = (.06, .065, .06, 1)
cilindro(0, 0, .16, .11, 0, .5, c=neg, n=8, clave='farol'); cilindro(0, 0, .065, .05, .5, 3.2, c=neg, n=8, clave='farol'); cilindro(0, 0, .12, .18, 3.2, 3.32, c=neg, n=8, clave='farol'); cilindro(0, 0, .14, .2, 3.32, 3.78, 'luz', BL, 6, 'farol'); cilindro(0, 0, .27, .03, 3.78, 4.05, c=neg, n=8, clave='farol')
for i in range(5): caja(M0, -.85, .85, -.22 + i * .1, -.14 + i * .1, .44, .48, 'roble', BL, 'banca', False, .6)
for i in range(4): caja(M0, -.85, .85, .27, .31, .56 + i * .11, .64 + i * .11, 'roble', BL, 'banca', False, .6)
for s in (-.78, 0, .78): caja(M0, s - .03, s + .03, -.22, .3, .38, .44, c=neg, clave='banca', col=False); caja(M0, s - .03, s + .03, -.2, -.14, 0, .4, c=neg, clave='banca', col=False); caja(M0, s - .03, s + .03, .25, .31, 0, 1.0, c=neg, clave='banca', col=False)
for i, cc in enumerate([(.62, .13, .17), (.86, .66, .22), (.20, .36, .28), (.85, .83, .76), (.24, .33, .42)]):
    k = f'silla{i}'; cc = (*cc, 1)
    for x in (-.24, .24):
        for y in (-.22, .22): caja(M0, x - .015, x + .015, y - .015, y + .015, 0, .44 if y < 0 else .86, c=cc, clave=k, col=False)
    caja(M0, -.25, .25, -.24, .23, .42, .45, c=cc, clave=k, col=False); [caja(M0, -.24, .24, .21, .235, z, z + .07, c=cc, clave=k, col=False) for z in (.56, .68, .79)]
# carpa de la feria
for i, cc in enumerate([(.50, .10, .15), (.90, .86, .76)]):
    k = f'carpa{i}'; cc = (*cc, 1)
    for x in (-1.4, 1.4):
        for y in (-1.2, 1.2): caja(M0, x - .03, x + .03, y - .03, y + .03, 0, 2.25, c=(.85, .85, .85, 1), clave=k, col=False)
    piramide(M0, -1.55, 1.55, -1.35, 1.35, 2.25, 3.0, 'liso', cc, k); [caja(M0, *e, 2.02, 2.25, c=cc, clave=k, col=False) for e in ((-1.55, 1.55, -1.36, -1.34), (-1.55, 1.55, 1.34, 1.36), (-1.56, -1.54, -1.35, 1.35), (1.54, 1.56, -1.35, 1.35))]
    caja(M0, -1.2, 1.2, -1.1, -.45, .72, .78, c=(.93, .91, .86, 1), clave=k, col=False); caja(M0, -1.22, 1.22, -1.12, -1.10, .15, .78, 'tela' if i == 0 else 'liso', (1, 1, 1, 1) if i == 0 else (.5, .1, .15, 1), k, False, .5)

# ---- arboles: tronco con ramas y racimos de hojas. Normales esfericas para luz suave
def arbol(nom, H, R, copa, n, forma, seed, ramas=5, tam=1.0):
    r = np.random.default_rng(seed); tr_ = .035 * H
    cilindro(0, 0, tr_ * 1.5, tr_, 0, H * .12, 'corteza', BL, 8 if n > 20 else 5, nom, uv=.3); cilindro(0, 0, tr_, tr_ * .45, H * .12, H * .72, 'corteza', BL, 8 if n > 20 else 5, nom, uv=.3)
    C0 = np.array([0, copa * H, 0]); pts = []
    for i in range(ramas):
        a = i * 2.4 + r.uniform(0, .6); z0 = H * r.uniform(.30, .5); b = np.array([math.cos(a) * R * .62, -math.sin(a) * R * .62]); z1 = z0 + H * r.uniform(.18, .34); P0 = np.array([0, z0, 0]); P1 = np.array([b[0], z1, b[1]]); d = P1 - P0; l = np.linalg.norm(d); d /= l; s1 = np.cross(d, [0, 1, 0]); s1 /= np.linalg.norm(s1); s2 = np.cross(d, s1); k = 4
        for j in range(k):
            t0, t1 = j / k * 6.283, (j + 1) / k * 6.283; n0, n1 = s1 * math.cos(t0) + s2 * math.sin(t0), s1 * math.cos(t1) + s2 * math.sin(t1); w0, w1 = tr_ * .55, tr_ * .15; G.tri((nom, 'corteza'), [P0 + n0 * w0, P0 + n1 * w0, P1 + n1 * w1, P1 + n0 * w1], [n0, n1, n1, n0], [(0, 0), (.3, 0), (.3, 1), (0, 1)], [(.8, .8, .8, 1)] * 4, [0, 2, 1, 0, 3, 2])
    for i in range(n):
        g = math.acos(1 - 2 * (i + .5) / n); a = math.pi * (1 + 5 ** .5) * i; q = r.uniform(.55, 1.0); d = np.array([math.sin(g) * math.cos(a), math.cos(g), math.sin(g) * math.sin(a)]); p = C0 + d * q * np.array([R, H * forma, R]); s = R * tam * r.uniform(.8, 1.15)
        n_ = d + r.normal(0, .45, 3); n_ /= np.linalg.norm(n_); up = np.cross(n_, r.normal(0, 1, 3)); up /= np.linalg.norm(up); rt = np.cross(up, n_); N = d * .75 + np.array([0, .45, 0]); N /= np.linalg.norm(N); som = .42 + .58 * np.clip((q - .5) * 1.1 + (d[1] + 1) * .32, 0, 1)
        G.quad((nom, 'hojas'), [p - rt * s - up * s, p + rt * s - up * s, p + rt * s + up * s, p - rt * s + up * s], [(0, 1), (1, 1), (1, 0), (0, 0)], (som, som, som, r.random()), N)
for i, (R, cp, fo, s) in enumerate(((3.4, .66, .27, 1), (2.7, .60, .34, 2), (3.9, .70, .22, 3))): arbol(f'arbol{i}', 10, R, cp, 54, fo, s, 6, .62); arbol(f'arbol{i}_lejos', 10, R, cp, 13, fo, s + 10, 0, 1.0)
G.quad(('hoja_suelo', 'hojas'), [(-.5, .0, .5), (.5, .0, .5), (.5, .0, -.5), (-.5, .0, -.5)], [(0, 1), (1, 1), (1, 0), (0, 0)], BL, (0, 1, 0))
G.glb(f'{OUT}/modelos/objetos.glb')

# ------------------------------------------------------------------ por donde se camina (celdas de 2 m)
K = 4; nx, ny = 360 * K, 410 * K; obs = np.zeros((ny, nx), np.uint8); px = lambda a: np.round((np.asarray(a, float)[:, :2] - (-200, -100)) * K * 16).astype(np.int32)
for q in pols(TOD): cv2.fillPoly(obs, [px(q.exterior.coords)] + [px(r.coords) for r in q.interiors], 1, shift=4)
obs = cv2.erode(obs, np.ones((3, 3), np.uint8)); T = c.reshape(-1, 3, 3).astype(float); hmin, hmax = T[:, :, 1].min(1), T[:, :, 1].max(1); N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
for t in T[(np.abs(N[:, 1]) < .5) & (hmax - hmin > .45) & (hmin < 1.4) & (hmax > .35)]: cv2.polylines(obs, [px(np.c_[t[:, 0], -t[:, 2]])], True, 1, 1, shift=4)
for a in arb: cv2.circle(obs, tuple(int(v) for v in ((np.array([a[0], -a[1]]) - (-200, -100)) * K)), 2, 1, -1)
for k, r in (('farol', 1), ('banca', 3)):
    for a in obj[k]: cv2.circle(obs, tuple(int(v) for v in ((np.array([a[0], -a[1]]) - (-200, -100)) * K)), r, 1, -1)
obs = cv2.dilate(obs, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))); nav = np.zeros((205, 180), np.uint8)
for j in range(205):                                                                       # j crece hacia el sur (z)
    for i in range(180): y = (205 - j) * 2 - 1; s = obs[int((y - .5) * K):int((y + .5) * K), int((i * 2 + .5) * K):int((i * 2 + 1.5) * K)]; nav[j, i] = 1 if not s.any() else 0
nl, lab = cv2.connectedComponents(nav, connectivity=4); e0 = lab[int((-18 + 310) / 2), int((-145 + 200) / 2)]; nav = (lab == e0).astype(np.uint8); nav.tofile(f'{OUT}/datos/nav.bin'); print('celdas para caminar', int(nav.sum()), 'de', nav.size)
if len(sys.argv) > 3: cv2.imwrite(sys.argv[3], cv2.resize(nav * 255, None, fx=5, fy=5, interpolation=0))
