extends RefCounted
class_name Obra
## Arma interiores con piezas simples y los junta en una malla por material.

static var mats := {}
var raiz: Node3D
var T := Transform3D.IDENTITY
var st := {}
var cuerpo: StaticBody3D
var rng := RandomNumberGenerator.new()
## sillas y sillones puestos: [posicion, giro, tipo]; el Director sienta a la gente con esto
var asientos := []

## material: [foto, escala, fuerza de la veta, relieve, brillo, pelusa]
const FOTOS := {
	"liso": ["liso", 0.7, 0.45, 0.35, 1.25, 0.0], "yeso": ["yeso", 1.1, 0.20, 0.45, 1.0, 0.0], "piso": ["parquet", 0.66, 0.9, 0.7, 1.75, 0.0], "tablones": ["tablones", 1.3, 0.85, 0.8, 1.5, 0.0],
	"roble": ["roble", 0.62, 0.95, 0.6, 1.5, 0.0], "roble_claro": ["roble", 0.62, 0.8, 0.6, 1.3, 0.0], "nogal": ["nogal", 0.62, 0.95, 0.6, 1.6, 0.0], "tela": ["tela", 3.2, 0.35, 0.9, 0.9, 0.25], "manta": ["terciopelo", 1.0, 0.6, 1.0, 0.9, 0.4], "piel": ["piel", 1.2, 0.9, 1.0, 1.3, 0.05],
	"losa": ["concreto", 0.8, 0.8, 0.5, 1.7, 0.0], "marmol": ["marmol", 1.0, 0.9, 0.3, 2.6, 0.0], "azulejo": ["azulejo", 0.9, 0.9, 0.8, 2.0, 0.0], "alfombra": ["alfombra", 1.4, 0.8, 1.2, 0.8, 0.3], "pasto": ["pasto", 0.45, 1.0, 1.0, 0.7, 0.0], "tartan": ["asfalto", 1.6, 0.45, 1.0, 0.7, 0.0], "concreto": ["concreto", 0.6, 0.9, 1.0, 0.8, 0.0], "ladrillo": ["ladrillo", 1.1, 1.0, 1.0, 1.0, 0.0], "pizarra": ["pizarra", 1.0, 0.8, 0.8, 1.0, 0.0], "corteza": ["corteza", 1.0, 1.0, 1.0, 1.0, 0.0]}
static var _medias := {}

static func mat(n: String) -> Material:
	if mats.has(n):
		return mats[n]
	if FOTOS.has(n):
		if _medias.is_empty():
			_medias = Mundo.leer_json(Arte.carpeta_de("texturas_hd") + "medias.json")
		var f: Array = FOTOS[n]
		var x := ShaderMaterial.new()
		x.shader = load("res://demo/codigo/obra.gdshader")
		if n == "tela":
			var sh := Shader.new()
			sh.code = x.shader.code.replace("cull_back", "cull_disabled")
			x.shader = sh
		x.set_shader_parameter("foto", load(Arte.textura(f[0] + ".jpg", "texturas_hd")))
		x.set_shader_parameter("nr", load(Arte.textura(f[0] + "_nr.jpg", "texturas_hd")))
		var md: Array = _medias[f[0]]
		var c := Color(md[0], md[1], md[2]).srgb_to_linear()
		x.set_shader_parameter("media", Vector3(c.r, c.g, c.b))
		for i in 5:
			x.set_shader_parameter(["escala", "fuerza", "relieve", "brillo", "pelusa"][i], f[i + 1])
		x.set_shader_parameter("viveza", 0.74 if n in ["roble", "roble_claro", "nogal", "piso", "tablones"] else 0.82 if n == "ladrillo" else 1.0)
		mats[n] = x
		return x
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.8
	m.metallic_specular = 0.3
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match n:
		"laton":
			m.metallic = 0.85
			m.roughness = 0.3
			m.metallic_specular = 0.6
		"metal":
			m.metallic = 0.6
			m.roughness = 0.35
		"luz":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.6, 1.6, 1.6)
		"vidrio":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
			m.metallic_specular = 0.7
		_:
			m.albedo_texture = load(Arte.textura(n + ".png"))
	mats[n] = m
	return m

## Junta triangulos rapido (mismas llamadas que SurfaceTool)
class Acopio:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var _n := Vector3.UP
	var _u := Vector2.ZERO
	var _c := Color.WHITE
	func set_color(x: Color) -> void: _c = x
	func set_normal(x: Vector3) -> void: _n = x
	func set_uv(x: Vector2) -> void: _u = x
	func add_vertex(x: Vector3) -> void:
		v.append(x)
		n.append(_n)
		u.append(_u)
		c.append(_c)
	func malla() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_COLOR] = c
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

func _init(nombre: String, semilla := 1) -> void:
	raiz = Node3D.new()
	raiz.name = nombre
	rng.seed = semilla
	cuerpo = StaticBody3D.new()
	raiz.add_child(cuerpo)

func en(p: Vector3, giro := 0.0) -> Obra:
	T = Transform3D(Basis(Vector3.UP, giro), p)
	return self

func _st(m: String) -> Acopio:
	if not st.has(m):
		st[m] = Acopio.new()
	return st[m]

func cara(m: String, p: Array, c: Color, uv: Array) -> void:
	var s := _st(m)
	var n: Vector3 = (T.basis * (p[1] - p[0]).cross(p[2] - p[0])).normalized()
	for i in [0, 2, 1, 0, 3, 2]:
		s.set_color(c)
		s.set_normal(n)
		s.set_uv(uv[i])
		s.add_vertex(T * p[i])

## c = centro de la base
func caja(m: String, c: Vector3, t: Vector3, col := Color.WHITE, solida := false, esc := 0.8, b := Basis.IDENTITY) -> void:
	var h := Vector3(t.x * 0.5, t.y, t.z * 0.5)
	var v := func(x: float, y: float, z: float) -> Vector3: return c + b * Vector3(x * h.x, y * h.y, z * h.z)
	var g := T.basis * Vector3(c.x, c.y, c.z) * 0.37
	var o := Vector2(g.x + g.z, g.y)
	# la veta de la madera corre a lo largo de la pieza
	var veta: bool = m.begins_with("roble") or m == "nogal"
	var q := func(w: float, a: float) -> Array:
		if veta and w > a:
			return [o + Vector2(a, 0) * esc, o + Vector2(a, w) * esc, o + Vector2(0, w) * esc, o]
		return [o + Vector2(0, a) * esc, o + Vector2(w, a) * esc, o + Vector2(w, 0) * esc, o]
	if minf(t.x, minf(t.y, t.z)) >= 0.032 and maxf(t.x, maxf(t.y, t.z)) < 3.0 and m != "yeso" and m != "luz":
		_bisel(m, c, h, col, b, q, 0.022 if m in ["tela", "manta", "piel"] else 0.006)
		if solida:
			tope(c, t, b)
		return
	cara(m, [v.call(-1, 0, 1), v.call(1, 0, 1), v.call(1, 1, 1), v.call(-1, 1, 1)], col, q.call(t.x, t.y))
	cara(m, [v.call(1, 0, -1), v.call(-1, 0, -1), v.call(-1, 1, -1), v.call(1, 1, -1)], col, q.call(t.x, t.y))
	cara(m, [v.call(1, 0, 1), v.call(1, 0, -1), v.call(1, 1, -1), v.call(1, 1, 1)], col, q.call(t.z, t.y))
	cara(m, [v.call(-1, 0, -1), v.call(-1, 0, 1), v.call(-1, 1, 1), v.call(-1, 1, -1)], col, q.call(t.z, t.y))
	cara(m, [v.call(-1, 1, 1), v.call(1, 1, 1), v.call(1, 1, -1), v.call(-1, 1, -1)], col, q.call(t.x, t.z))
	cara(m, [v.call(-1, 0, -1), v.call(1, 0, -1), v.call(1, 0, 1), v.call(-1, 0, 1)], col.darkened(0.2), q.call(t.x, t.z))
	if solida:
		tope(c, t, b)

## Caja con cantos redondeados: el filo atrapa la luz y deja de verse como bloque
func _bisel(m: String, c: Vector3, h: Vector3, col: Color, b: Basis, q: Callable, r: float) -> void:
	r = minf(r, minf(h.x, minf(h.y * 0.5, h.z)) * 0.6)
	var s := _st(m)
	var ce := c + b * Vector3(0, h.y * 0.5, 0)
	var hh := Vector3(h.x, h.y * 0.5, h.z)
	var ejes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	# cada cara encogida, con su normal; luego los cantos y las esquinas usan las normales de sus caras
	var esq := {}
	for e in 3:
		for sg in [-1.0, 1.0]:
			var n: Vector3 = ejes[e] * sg
			var u: Vector3 = ejes[(e + 1) % 3]
			var w: Vector3 = ejes[(e + 2) % 3]
			var hu: float = hh[(e + 1) % 3] - r
			var hw: float = hh[(e + 2) % 3] - r
			var p := []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var x: Vector3 = n * hh[e] + u * hu * k[0] + w * hw * k[1]
				p.append(x)
				esq[Vector4(e * 2 + (1 if sg > 0 else 0), signf(x.x), signf(x.y), signf(x.z))] = x
			var uv: Array = q.call(hw * 2.0, hu * 2.0)
			var uvp := [uv[3], uv[0], uv[1], uv[2]]
			_tri(s, ce, b, [p[0], p[1], p[2]], [n, n, n], [uvp[0], uvp[1], uvp[2]], col)
			_tri(s, ce, b, [p[0], p[2], p[3]], [n, n, n], [uvp[0], uvp[2], uvp[3]], col)
	var z := Vector2.ZERO
	for e in 3:
		var a1 := (e + 1) % 3
		var a2 := (e + 2) % 3
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var g := func(cara_e: int, cs: float, lado: float) -> Vector3:
					var v := Vector3.ZERO
					v[e] = lado
					v[a1] = s1
					v[a2] = s2
					return esq[Vector4(cara_e * 2 + (1 if cs > 0 else 0), v.x, v.y, v.z)]
				var n1: Vector3 = ejes[a1] * s1
				var n2: Vector3 = ejes[a2] * s2
				var p := [g.call(a1, s1, -1.0), g.call(a1, s1, 1.0), g.call(a2, s2, 1.0), g.call(a2, s2, -1.0)]
				_tri(s, ce, b, [p[0], p[1], p[2]], [n1, n1, n2], [z, z, z], col)
				_tri(s, ce, b, [p[0], p[2], p[3]], [n1, n2, n2], [z, z, z], col)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_tri(s, ce, b, [esq[Vector4(1 if sx > 0 else 0, sx, sy, sz)], esq[Vector4(3 if sy > 0 else 2, sx, sy, sz)], esq[Vector4(5 if sz > 0 else 4, sx, sy, sz)]], [Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(0, 0, sz)], [z, z, z], col)

func _tri(s: Acopio, ce: Vector3, b: Basis, p: Array, n: Array, uv: Array, col: Color) -> void:
	var tb := T.basis * b
	var o := T * ce
	# orden de los vertices segun hacia donde mira
	var gira: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) > 0.0
	for i in ([0, 2, 1] if gira else [0, 1, 2]):
		s.set_color(col)
		s.set_normal((tb * n[i]).normalized())
		s.set_uv(uv[i])
		s.add_vertex(o + tb * p[i])

## Mueble escaneado (demo/muebles). giro 0 = de frente a -Z, como los demas muebles.
## medida: ancho en metros si hay que ajustarlo; choca: si estorba el paso
static var _cajas := {}
func pieza(id: String, p: Vector3, g := 0.0, medida := 0.0, choca := false, tinte := Color.WHITE) -> Node3D:
	var x: Node3D = Arte.escena("muebles", id)
	if not _cajas.has(id):
		var bb := AABB()
		var primera := true
		for m in x.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var q: Node = m
			while q != x:
				t = q.transform * t
				q = q.get_parent()
			var a: AABB = t * m.get_aabb()
			bb = a if primera else bb.merge(a)
			primera = false
		_cajas[id] = bb
	var bb: AABB = _cajas[id]
	var e := medida / bb.size.x if medida > 0.0 else 1.0
	var mm := Transform3D(Basis(Vector3.UP, g + PI).scaled(Vector3.ONE * e), p)
	# centrado en su base
	x.transform = mm * Transform3D(Basis.IDENTITY, -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)) * x.transform
	raiz.add_child(x)
	if tinte != Color.WHITE:
		for m in x.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var mt: BaseMaterial3D = m.mesh.surface_get_material(i).duplicate()
				mt.albedo_color = tinte
				m.set_surface_override_material(i, mt)
	if p.y < 0.1:
		sombra(p, g, bb.size.x * e, bb.size.z * e)
	if choca:
		en(p, g)
		tope(Vector3.ZERO, bb.size * e)
	return x

## Sombra de contacto: lo que esta en el piso se ve apoyado
static var _sombra_mat: StandardMaterial3D
func sombra(p: Vector3, g: float, w: float, d: float, k := 0.42) -> void:
	if _sombra_mat == null:
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for i in 64:
			for j in 64:
				var x := maxf(absf(i - 31.5) / 32.0 - 0.45, 0.0) / 0.55
				var y := maxf(absf(j - 31.5) / 32.0 - 0.45, 0.0) / 0.55
				im.set_pixel(i, j, Color(0.02, 0.012, 0.01, pow(clampf(1.0 - Vector2(x, y).length(), 0.0, 1.0), 1.6)))
		im.generate_mipmaps()
		_sombra_mat = StandardMaterial3D.new()
		_sombra_mat.albedo_texture = ImageTexture.create_from_image(im)
		_sombra_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sombra_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sombra_mat.vertex_color_use_as_albedo = true
		_sombra_mat.render_priority = -1
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(w + 0.34, d + 0.34)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = _sombra_mat
	n.transparency = 1.0 - k
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.transform = Transform3D(Basis(Vector3.UP, g), Vector3(p.x, maxf(p.y, 0.0) + 0.045, p.z))
	raiz.add_child(n)

func tope(c: Vector3, t: Vector3, b := Basis.IDENTITY) -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = t
	cs.shape = s
	cs.transform = T * Transform3D(b, c + b * Vector3(0, t.y * 0.5, 0))
	cuerpo.add_child(cs)

func cil(m: String, c: Vector3, r0: float, r1: float, h: float, col := Color.WHITE, n := 12, b := Basis.IDENTITY, tapa := true) -> void:
	var s := _st(m)
	for i in n:
		var a := TAU * i / n
		var a2 := TAU * (i + 1) / n
		var d := Vector3(cos(a), 0, sin(a))
		var d2 := Vector3(cos(a2), 0, sin(a2))
		var p := [c + b * (d * r0), c + b * (d2 * r0), c + b * (d2 * r1 + Vector3.UP * h), c + b * (d * r1 + Vector3.UP * h)]
		var ns := [d, d2, d2, d]
		for k in [0, 1, 2, 0, 2, 3]:
			s.set_color(col)
			s.set_normal((T.basis * (b * (ns[k] + Vector3.UP * (r0 - r1) / maxf(h, 0.01)))).normalized())
			s.set_uv(Vector2(float(i + (1 if k in [1, 2] else 0)) / n * 2.0, h if k > 1 else 0.0))
			s.add_vertex(T * p[k])
		if tapa:
			for z in [[h, r1, 1.0], [0.0, r0, -1.0]]:
				var o := c + b * Vector3(0, z[0], 0)
				var tri := [o, c + b * (d * z[1] + Vector3.UP * z[0]), c + b * (d2 * z[1] + Vector3.UP * z[0])]
				if z[2] > 0:
					tri = [tri[0], tri[2], tri[1]]
				tri.reverse()
				for q in tri:
					s.set_color(col)
					s.set_normal(T.basis * (b * Vector3(0, z[2], 0)))
					s.set_uv(Vector2(q.x, q.z))
					s.add_vertex(T * q)

func fin() -> Node3D:
	raiz.set_meta("asientos", asientos)
	raiz.set_meta("ventanas", ventanas)
	for n in FOTOS:
		if mats.has(n):
			mats[n].set_shader_parameter("sala", _sala)
	# en cuartos chicos las dos lamparas mas fuertes dan sombra de verdad
	if Graficos.alto() and _sala.x > 0.0 and _sala.x * _sala.z < 90.0:
		var fs := raiz.get_children().filter(func(x): return x is OmniLight3D)
		fs.sort_custom(func(a, b): return a.light_energy * a.omni_range > b.light_energy * b.omni_range)
		for i in mini(2, fs.size()):
			fs[i].shadow_enabled = true
			fs[i].shadow_blur = 1.6
			fs[i].shadow_bias = 0.05
			fs[i].light_size = 0.12
	for m in st:
		if st[m].v.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = st[m].malla()
		mi.material_override = mat(m)
		if FOTOS.has(m):
			mi.material_override.set_shader_parameter("sala", _sala)
		if m in ["vidrio", "luz"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	if Graficos.alto() and st.size() > 0:
		# reflejos del propio cuarto en pisos encerados, vidrios y metales
		var bb := AABB()
		var pr := true
		for x in raiz.get_children():
			if x is MeshInstance3D and x.mesh is ArrayMesh:
				bb = x.mesh.get_aabb() if pr else bb.merge(x.mesh.get_aabb())
				pr = false
		if bb.size.length() < 60.0:
			var rp := ReflectionProbe.new()
			rp.size = bb.size + Vector3(0.4, 0.4, 0.4)
			rp.position = bb.get_center()
			rp.origin_offset = Vector3(0, minf(1.7, bb.size.y * 0.6) - bb.get_center().y, 0)
			rp.box_projection = true
			rp.interior = true
			rp.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
			rp.max_distance = 60.0
			raiz.add_child(rp)
	st = {}
	return raiz

## La luz del cielo que entra por cada ventana: un haz con sombra que dibuja la cancela en el piso y un resplandor
## suave cerca del vidrio. De dia manda ella; de noche apenas se nota la luna. Devuelve cuanta luz de dia hay (0 a 1)
static func luz_de_ventanas(nodo: Node3D, hora: float) -> float:
	var vs: Array = nodo.get_meta("ventanas", [])
	if vs.is_empty():
		return 0.0
	var dia := smoothstep(6.2, 8.0, hora) * (1.0 - smoothstep(17.6, 19.2, hora))
	var c := Color("ffe6c8").lerp(Color("eaf1ff"), smoothstep(8.5, 11.0, hora)).lerp(Color("ffcf9a"), smoothstep(15.5, 18.0, hora))
	if dia < 0.05:
		c = Color("9fb4ff")
	var cada := maxi(1, int(ceil(vs.size() / 4.0)))
	var k := 0
	for i in vs.size():
		var v: Array = vs[i]
		var o := OmniLight3D.new()
		o.position = v[0] + v[1] * 0.55
		o.light_color = c
		o.light_energy = (0.85 * dia + 0.05) * clampf(v[2] * v[3] / 3.0, 0.5, 1.4) / sqrt(cada)
		o.omni_range = 8.0
		o.omni_attenuation = 0.8
		o.light_specular = 0.4
		nodo.add_child(o)
		if i % cada != 0 or k >= 4:
			continue
		k += 1
		var l := SpotLight3D.new()
		nodo.add_child(l)
		var p: Vector3 = v[0] - v[1] * 1.9 + Vector3(0, 1.15, 0)
		var q: Vector3 = v[0] + v[1] * 2.4 - Vector3(0, v[3] * 0.5 + 0.5, 0)
		l.transform = Transform3D(Basis.looking_at(q - p), p)
		l.light_color = c
		l.light_energy = (6.5 * dia + 0.35) * (1.0 if cada == 1 else 1.35)
		l.spot_range = 11.0
		l.spot_attenuation = 0.9
		l.spot_angle = 50.0
		l.spot_angle_attenuation = 0.7
		l.shadow_enabled = Graficos.sombras_adentro()
		l.shadow_bias = 0.04
		l.shadow_normal_bias = 1.2
		l.shadow_blur = 2.2
		l.light_specular = 0.6
	return dia

func foco(p: Vector3, c := Color("ffe2c2"), e := 1.6, r := 6.0) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = T * p
	o.light_color = c
	o.light_energy = e
	o.omni_range = r
	o.omni_attenuation = 1.2
	o.light_specular = 0.2
	raiz.add_child(o)
	return o

# ------------------------------------------------------------------ partes de un cuarto

## muro recto de a hacia b (la cara buena mira a la izquierda de a->b), con huecos [u0, u1, y0, y1]
func muro(a: Vector2, b: Vector2, alto: float, huecos := [], m := "yeso", col := Color.WHITE, zocalo := 1.05, mz := "roble", cz := Color("8a6246"), grueso := 0.22) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / L
	var antes := T
	T = antes * Transform3D(Basis(Vector3.UP, atan2(-d.y, d.x)), Vector3(a.x, 0, a.y))
	var cortes := [0.0, L]
	for h in huecos:
		cortes.append(h[0])
		cortes.append(h[1])
	cortes.sort()
	for i in cortes.size() - 1:
		var u0: float = cortes[i]
		var u1: float = cortes[i + 1]
		if u1 - u0 < 0.01:
			continue
		var hu = null
		for h in huecos:
			if u0 >= h[0] - 0.001 and u1 <= h[1] + 0.001:
				hu = h
		var tramos := [[0.0, alto]] if hu == null else [[0.0, hu[2]], [hu[3], alto]]
		for t in tramos:
			if t[1] - t[0] < 0.01:
				continue
			caja(m, Vector3((u0 + u1) * 0.5, t[0], grueso * 0.5), Vector3(u1 - u0, t[1] - t[0], grueso), col, true, 0.5)
			if zocalo > 0 and t[0] < 0.01:
				var z := minf(zocalo, t[1])
				caja(mz, Vector3((u0 + u1) * 0.5, 0, -0.012), Vector3(u1 - u0, z, 0.024), cz, false, 0.9)
				caja(mz, Vector3((u0 + u1) * 0.5, 0, -0.03), Vector3(u1 - u0, 0.16, 0.06), cz.darkened(0.2), false, 0.9)
				if t[1] > zocalo:
					caja(mz, Vector3((u0 + u1) * 0.5, z, -0.03), Vector3(u1 - u0, 0.06, 0.07), cz.darkened(0.12), false, 0.9)
				var n := int((u1 - u0) / 0.75)
				for k in n:
					if z > 0.9:
						caja(mz, Vector3(u0 + (k + 0.5) * (u1 - u0) / n, 0.28, -0.03), Vector3((u1 - u0) / n - 0.22, z - 0.42, 0.02), cz.lightened(0.07), false, 0.9)
	caja("liso", Vector3(L * 0.5, alto - 0.14, -0.05), Vector3(L, 0.14, 0.1), Color("efe8da"))
	for h in huecos:
		if h.size() > 4 and h[4] == "ventana":
			ventana_en((h[0] + h[1]) * 0.5, h[2], h[1] - h[0], h[3] - h[2], grueso, h[5] if h.size() > 5 else 0)
	T = antes

## Por donde entra la luz de afuera: [centro, hacia adentro, ancho, alto]
var ventanas := []
func ventana_en(u: float, y: float, w: float, h: float, g: float, cortina: int) -> void:
	ventanas.append([T * Vector3(u, y + h * 0.5, 0.0), (T.basis * Vector3(0, 0, -1)).normalized(), w, h])
	var c := Color("f1ebdf")
	for s in [-1, 1]:
		caja("liso", Vector3(u + s * (w * 0.5 + 0.04), y - 0.05, g * 0.35), Vector3(0.09, h + 0.1, g + 0.1), c)
	caja("liso", Vector3(u, y + h, g * 0.35), Vector3(w + 0.2, 0.1, g + 0.12), c)
	caja("liso", Vector3(u, y - 0.07, g * 0.2), Vector3(w + 0.26, 0.07, g + 0.26), c)
	var nx := maxi(2, int(w / 0.42))
	var ny := maxi(2, int(h / 0.45))
	for i in range(1, nx):
		caja("liso", Vector3(u - w * 0.5 + w * i / nx, y, g * 0.6), Vector3(0.028, h, 0.03), c)
	for i in range(1, ny):
		caja("liso", Vector3(u, y + h * i / ny - 0.014, g * 0.6), Vector3(w, 0.03 if i != ny / 2 else 0.06, 0.035), c)
	caja("vidrio", Vector3(u, y, g * 0.62), Vector3(w, h, 0.005), Color(0.8, 0.9, 1.0, 0.10))
	if cortina:
		var ct: Color = [Color("7a2231"), Color("7a2231"), Color("d9cdb4"), Color("56705c")][cortina]
		for s in [-1, 1]:
			for k in 5:
				caja("tela", Vector3(u + s * (w * 0.5 + 0.12 - k * 0.07), maxf(y - 0.35, 0.05), -0.08 - 0.03 * (k % 2)), Vector3(0.075, h + 0.55, 0.05), ct.darkened(0.08 * (k % 2)), false, 2.0)
		cil("laton", Vector3(u - w * 0.5 - 0.35, y + h + 0.22, -0.1), 0.02, 0.02, w + 0.7, Color("c79a4b"), 8, Basis(Vector3.FORWARD, PI / 2))

func piso(w: float, d: float, m := "piso", col := Color("b58a63"), esc := 0.45) -> void:
	cara(m, [Vector3(-w / 2, 0.02, d / 2), Vector3(w / 2, 0.02, d / 2), Vector3(w / 2, 0.02, -d / 2), Vector3(-w / 2, 0.02, -d / 2)], col, [Vector2(0, d) * esc, Vector2(w, d) * esc, Vector2(w, 0) * esc, Vector2.ZERO])

func techo(w: float, d: float, h: float, m := "yeso", col := Color("efe9dd")) -> void:
	caja(m, Vector3(0, h, 0), Vector3(w + 0.6, 0.25, d + 0.6), col, true, 0.4)

var _sala := Vector3.ZERO

func cuarto(w: float, d: float, h: float, norte := [], este := [], sur := [], oeste := [], m := "yeso", col := Color("e9dfcb"), zoc := 1.05, cz := Color("8a6246")) -> void:
	_sala = Vector3(w, h, d)
	# la madera pintada (verde, gris) no lleva veta
	var mz := "roble" if cz.r > cz.b * 1.15 else "liso"
	muro(Vector2(-w / 2, d / 2), Vector2(w / 2, d / 2), h, sur, m, col, zoc, mz, cz)
	muro(Vector2(w / 2, -d / 2), Vector2(-w / 2, -d / 2), h, norte, m, col, zoc, mz, cz)
	muro(Vector2(w / 2, d / 2), Vector2(w / 2, -d / 2), h, este, m, col, zoc, mz, cz)
	muro(Vector2(-w / 2, -d / 2), Vector2(-w / 2, d / 2), h, oeste, m, col, zoc, mz, cz)

# ------------------------------------------------------------------ muebles (origen al piso, frente hacia -Z)

## Que silla y que sillon usa este cuarto
var tipo_silla := "madera"
var tipo_sillon := "ArmChair_01"

func silla(p: Vector3, g := 0.0, c := Color("7a5238"), asiento := Color("7a2231")) -> void:
	asientos.append([p, g, "silla"])
	match tipo_silla:
		"piel":
			pieza("dining_chair_02", p, g)
			return
		"escuela":
			pieza("SchoolChair_01", p, g, 0.5)
			return
	en(p, g)
	sombra(p, g, 0.4, 0.4, 0.45)
	for x in [-0.19, 0.19]:
		for z in [-0.18, 0.19]:
			caja("roble", Vector3(x, 0, z), Vector3(0.036, 0.44 if z < 0 else 0.95, 0.036), c)
	caja("roble", Vector3(0, 0.40, 0), Vector3(0.42, 0.045, 0.40), c)
	caja("tela", Vector3(0, 0.445, 0), Vector3(0.43, 0.05, 0.41), asiento, false, 2)
	for i in 3:
		caja("roble", Vector3(0, 0.6 + i * 0.13, 0.19), Vector3(0.38, 0.055, 0.02), c)
	for x in [-0.19, 0.19]:
		caja("roble", Vector3(x, 0.18, 0), Vector3(0.022, 0.03, 0.36), c.darkened(0.1))

func sillon(p: Vector3, g := 0.0, c := Color("6d2430")) -> void:
	asientos.append([p, g, "sillon"])
	pieza(tipo_sillon, p, g)
	en(p, g)
	tope(Vector3(0, 0, 0.08), Vector3(0.7, 0.42, 0.6))

func mesa(p: Vector3, g: float, w: float, d: float, h := 0.75, c := Color("8a6246"), m := "roble", solida := true) -> void:
	en(p, g)
	if p.y < 0.1:
		sombra(p, g, w, d, 0.4)
	caja(m, Vector3(0, h - 0.05, 0), Vector3(w, 0.05, d), c)
	caja(m, Vector3(0, h - 0.14, 0), Vector3(w - 0.16, 0.09, d - 0.16), c.darkened(0.15))
	for x in [-1, 1]:
		for z in [-1, 1]:
			caja(m, Vector3(x * (w / 2 - 0.09), 0, z * (d / 2 - 0.09)), Vector3(0.07, h - 0.05, 0.07), c.darkened(0.1))
	if solida:
		tope(Vector3.ZERO, Vector3(w, h, d))

func escritorio(p: Vector3, g: float, w := 1.6, d := 0.8, c := Color("6f4a32")) -> void:
	en(p, g)
	sombra(p, g, w, d, 0.4)
	caja("roble", Vector3(0, 0.72, 0), Vector3(w, 0.05, d), c.lightened(0.05))
	for s in [-1, 1]:
		caja("roble", Vector3(s * (w / 2 - 0.22), 0, 0), Vector3(0.4, 0.72, d - 0.08), c)
		for k in 3:
			caja("roble", Vector3(s * (w / 2 - 0.22), 0.1 + k * 0.2, d / 2 - 0.035), Vector3(0.34, 0.17, 0.02), c.lightened(0.08))
			cil("laton", Vector3(s * (w / 2 - 0.22), 0.185 + k * 0.2, d / 2 - 0.02), 0.013, 0.013, 0.02, Color("c79a4b"), 6, Basis(Vector3.RIGHT, PI / 2))
	caja("roble", Vector3(0, 0.12, -d / 2 + 0.06), Vector3(w - 0.8, 0.6, 0.03), c)
	tope(Vector3.ZERO, Vector3(w, 0.77, d))

func libros(p: Vector3, w: float, alto := 0.26) -> void:
	var x := 0.0
	var cs := [Color("7a2231"), Color("2f4a3a"), Color("33415c"), Color("b98a3e"), Color("5a3a28"), Color("d8cbb0"), Color("3c3438"), Color("8c5a32")]
	while x < w - 0.05:
		var g := rng.randf_range(0.022, 0.055)
		if rng.randf() < 0.07:
			x += rng.randf_range(0.04, 0.16)
			continue
		var h := alto * rng.randf_range(0.72, 1.0)
		var c: Color = cs[rng.randi() % cs.size()].lightened(rng.randf_range(-0.04, 0.12))
		caja("liso", p + Vector3(x + g / 2, 0, 0), Vector3(g - 0.003, h, 0.17), c)
		if rng.randf() < 0.5:
			caja("laton", p + Vector3(x + g / 2, h * 0.72, 0.001), Vector3(g - 0.002, 0.012, 0.172), Color("d0a350"))
		x += g

func librero(p: Vector3, g: float, w := 1.2, h := 2.1, c := Color("6f4a32")) -> void:
	en(p, g)
	sombra(p, g, w, 0.34, 0.6)
	for s in [-1, 1]:
		caja("roble", Vector3(s * (w / 2 - 0.02), 0, 0), Vector3(0.04, h, 0.3), c)
	caja("roble", Vector3(0, 0, 0.13), Vector3(w, h, 0.02), c.darkened(0.25))
	caja("roble", Vector3(0, h, 0), Vector3(w + 0.08, 0.06, 0.36), c)
	var n := int(h / 0.36)
	for i in n:
		var y := 0.06 + i * (h - 0.06) / n
		caja("roble", Vector3(0, y - 0.03, 0), Vector3(w - 0.04, 0.03, 0.28), c)
		libros(Vector3(-w / 2 + 0.05, y, -0.02), w - 0.1, (h / n) - 0.07)
	tope(Vector3.ZERO, Vector3(w, h, 0.3))

func cama(p: Vector3, g: float, manta := Color("3b4a63"), c := Color("8a6246"), largo := 2.0, w := 0.98) -> void:
	en(p, g)
	sombra(p, g, w, largo, 0.42)
	var mb := "roble" if c.r > c.b * 1.15 else "metal"
	caja(mb, Vector3(0, 0.22, 0), Vector3(w, 0.14, largo), c)
	caja(mb, Vector3(0, 0, largo / 2), Vector3(w, 0.95, 0.05), c)
	caja(mb, Vector3(0, 0, -largo / 2), Vector3(w, 0.55, 0.05), c)
	caja("tela", Vector3(0, 0.36, 0), Vector3(w - 0.04, 0.17, largo - 0.08), Color("efe9dc"), false, 2)
	cobija(Vector3(0, 0.555, -0.22), w + 0.02, largo - 0.55, manta, int(absf(p.x * 7.0)) + 3)
	almohada(Vector3(0, 0.60, largo / 2 - 0.30), w - 0.26, 0.40, 0.15, Color("f7f3ea"), int(absf(p.x * 5.0)) + 9)
	tope(Vector3.ZERO, Vector3(w, 0.56, largo))

## Malla de rejilla con normales suaves a partir de una funcion (i, j) -> posicion
func _rejilla(m: String, nx: int, nz: int, f: Callable, col: Color, esc: float) -> void:
	var pts := []
	for j in nz + 1:
		var fila := PackedVector3Array()
		for i in nx + 1:
			fila.append(f.call(float(i) / nx, float(j) / nz))
		pts.append(fila)
	var nor := []
	for j in nz + 1:
		var fila := PackedVector3Array()
		for i in nx + 1:
			var a: Vector3 = pts[j][mini(i + 1, nx)] - pts[j][maxi(i - 1, 0)]
			var b: Vector3 = pts[mini(j + 1, nz)][i] - pts[maxi(j - 1, 0)][i]
			fila.append((T.basis * b.cross(a)).normalized())
		nor.append(fila)
	var s := _st(m)
	for j in nz:
		for i in nx:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var x: Vector3 = pts[j + q[1]][i + q[0]]
				var n: Vector3 = nor[j + q[1]][i + q[0]]
				# los pliegues hondos reciben menos luz
				s.set_color(col.darkened(clampf(0.30 - n.y * 0.30, 0.0, 0.22)))
				s.set_normal(n)
				s.set_uv(Vector2(float(i + q[0]) / nx * 1.6, float(j + q[1]) / nz * 1.6) * esc)
				s.add_vertex(T * x)

## Cobija que cae a los lados de la cama con pliegues de verdad. c = centro de arriba
func cobija(c: Vector3, w: float, l: float, col: Color, sem := 3) -> void:
	var fn := FastNoiseLite.new()
	fn.seed = sem
	fn.frequency = 1.0
	fn.fractal_octaves = 3
	var hw := w * 0.5
	var cae := 0.26
	var r := 0.05
	var f := func(u: float, k: float) -> Vector3:
		var s := (u - 0.5) * 2.0 * (hw + cae)
		var z := (k - 0.5) * l
		var a := absf(s)
		var sg := signf(s)
		var x: float
		var y: float
		var baja := 0.0
		if a <= hw - r:
			x = s
			y = 0.0
		else:
			var q := a - (hw - r)
			var arco := r * PI * 0.5
			if q < arco:
				x = sg * (hw - r + sin(q / r) * r)
				y = -(r - cos(q / r) * r)
			else:
				x = sg * hw
				y = -r - (q - arco)
			baja = clampf(q / cae, 0.0, 1.0)
		# arrugas arriba y pliegues verticales donde cuelga
		var ar := (fn.get_noise_2d(s * 4.2 + z * 1.6, z * 3.1) * 0.020 + absf(fn.get_noise_2d(s * 2.0 - z * 3.5, z * 1.2 + 7.0)) * -0.020) * (1.0 - baja * 0.6)
		var pl := (sin(z * 17.0 + fn.get_noise_2d(z * 2.0, sg * 5.0) * 5.0) * 0.014 + fn.get_noise_2d(z * 6.0, sg * 9.0) * 0.012) * baja
		y += ar + baja * fn.get_noise_2d(z * 1.6, sg * 3.0) * 0.05
		x += sg * (pl + 0.012 * baja)
		# el doblez de arriba, junto a la almohada
		if k > 0.93:
			y += 0.018 * sin((k - 0.93) / 0.07 * PI)
		return c + Vector3(x, y, z)
	_rejilla("tela", 46, 54, f, col, 1.4)
	# la vuelta de sabana
	var g := func(u: float, k: float) -> Vector3:
		var q: Vector3 = f.call(u, 0.90 + k * 0.10)
		return q + Vector3(0, 0.012, 0) + Vector3((u - 0.5) * 0.02, 0, 0)
	_rejilla("tela", 40, 8, g, Color("efe9dc"), 0.8)

## Almohada con esquinas y un hueco donde va la cabeza
func almohada(c: Vector3, w: float, l: float, h: float, col: Color, sem := 9) -> void:
	var fn := FastNoiseLite.new()
	fn.seed = sem
	fn.frequency = 1.0
	for lado in [1.0, -1.0]:
		var f := func(u: float, k: float) -> Vector3:
			var x: float = (u - 0.5) * 2.0 * lado
			var z := (k - 0.5) * 2.0
			var alto := pow(maxf(0.0, (1.0 - pow(absf(x), 3.2)) * (1.0 - pow(absf(z), 3.0))), 0.5)
			var jala := 1.0 - 0.06 * (1.0 - absf(x) * absf(z))
			var y := alto * h * 0.5 * (1.0 if lado > 0 else 0.7)
			if lado > 0:
				y += fn.get_noise_2d(x * 3.0, z * 3.0) * 0.016 * alto - 0.035 * exp(-(x * x * 5.0 + z * z * 4.0))
			return c + Basis(Vector3.RIGHT, 0.16) * Vector3(x * w * 0.5 * jala, y * lado, z * l * 0.5 * jala)
		_rejilla("tela", 26, 18, f, col, 0.8)

func cuadro(p: Vector3, g: float, w: float, h: float, tipo := 0) -> void:
	en(p, g)
	var antes_n: int = _st("laton").v.size()
	caja("laton", Vector3(0, 0, 0), Vector3(w + 0.1, h + 0.1, 0.03), Color("a97f3c"))
	var _ultimo: int = _st("laton").v.size() - antes_n
	if tipo == 0 and w > 0.5:
		# paisaje enmarcado de verdad, ajustado al hueco
		st["laton"].v.resize(st["laton"].v.size() - _ultimo)
		for z in [st["laton"].n, st["laton"].u, st["laton"].c]:
			z.resize(z.size() - _ultimo)
		var x := pieza("fancy_picture_frame_01", T * Vector3(0, 0.05, 0), g + PI, w + 0.12)
		x.position.y -= 0.0
		return
	if tipo == 0:
		var b := [Color("9fb3bd"), Color("d8b98a"), Color("7f93a5")][rng.randi() % 3] as Color
		caja("liso", Vector3(0, 0.05, 0.006), Vector3(w, h, 0.03), b)
		caja("liso", Vector3(0, 0.05, 0.008), Vector3(w, h * 0.42, 0.03), Color("5f6f4c").darkened(rng.randf() * 0.3))
		caja("liso", Vector3(w * rng.randf_range(-0.2, 0.2), 0.05 + h * 0.3, 0.010), Vector3(w * 0.22, h * 0.3, 0.03), Color("8a3b2c"))
	elif tipo == 1:
		caja("liso", Vector3(0, 0.05, 0.006), Vector3(w, h, 0.03), Color("2e231d"))
		caja("liso", Vector3(0, 0.05, 0.008), Vector3(w * 0.62, h * 0.42, 0.03), Color("4b1f26"))
		cil("liso", Vector3(0, 0.05 + h * 0.60, 0.018), w * 0.15, w * 0.15, 0.012, Color("b98d6c"), 14, Basis(Vector3.RIGHT, PI / 2))
	else:
		caja("liso", Vector3(0, 0.05, 0.006), Vector3(w, h, 0.03), Color("efe7d5"))
		for i in 5:
			caja("liso", Vector3(0, 0.05 + h * (0.2 + i * 0.13), 0.008), Vector3(w * (0.7 if i != 4 else 0.45), 0.012, 0.03), Color("5b4a3d"))

func lampara_mesa(p: Vector3, luz := 1.2) -> void:
	en(Vector3.ZERO)
	cil("laton", p, 0.08, 0.07, 0.02, Color("b88a3f"))
	cil("laton", p + Vector3(0, 0.02, 0), 0.012, 0.012, 0.3, Color("b88a3f"), 8)
	cil("luz", p + Vector3(0, 0.28, 0), 0.15, 0.09, 0.17, Color("ffe1ab"), 14)
	if luz > 0:
		foco(p + Vector3(0, 0.45, 0), Color("ffead2"), luz * 0.75, 4.5)

func lampara_techo(p: Vector3, r := 0.22, cad := 0.6, luz := 1.5, rango := 8.0) -> void:
	en(Vector3.ZERO)
	cil("laton", p, 0.012, 0.012, cad, Color("8d6a30"), 6)
	cil("luz", p + Vector3(0, -0.16, 0), r, r * 0.55, 0.18, Color("ffe9c2"), 16)
	cil("laton", p + Vector3(0, 0.02, 0), r * 0.58, 0.03, 0.06, Color("b88a3f"), 16)
	if luz > 0:
		foco(p + Vector3(0, -0.35, 0), Color("fff0e0"), luz, rango)

func alfombra(p: Vector3, w: float, d: float, c := Color("6d1f2c"), g := 0.0) -> void:
	en(p, g)
	caja("tela", Vector3(0, 0.02, 0), Vector3(w, 0.012, d), c, false, 1.5)
	caja("tela", Vector3(0, 0.022, 0), Vector3(w - 0.24, 0.013, d - 0.24), Color("c8a565"), false, 1.5)
	caja("tela", Vector3(0, 0.024, 0), Vector3(w - 0.32, 0.014, d - 0.32), c.darkened(0.1), false, 1.5)
	for i in 5:
		for s in [-1, 1]:
			caja("tela", Vector3((i - 2) * w * 0.16, 0.026, s * d * 0.2), Vector3(0.16, 0.015, 0.16), Color("c8a565") if i % 2 else Color("3b4a63"), false, 1.5, Basis(Vector3.UP, PI / 4))

func puerta(p: Vector3, g: float, w := 1.0, h := 2.15, c := Color("6b452e")) -> void:
	en(p, g)
	for s in [-1, 1]:
		caja("roble", Vector3(s * (w / 2 + 0.05), 0, 0), Vector3(0.1, h + 0.08, 0.3), c.darkened(0.2))
	caja("roble", Vector3(0, h, 0), Vector3(w + 0.22, 0.12, 0.32), c.darkened(0.2))
	caja("roble", Vector3(0, 0.02, 0), Vector3(w, h, 0.05), c, true)
	for y in [0.25, 1.15]:
		for x in [-0.23, 0.23]:
			for z in [-1, 1]:
				caja("roble", Vector3(x * w, y, z * 0.022), Vector3(w * 0.34, 0.78, 0.02), c.lightened(0.07))
	for z in [-1, 1]:
		cil("laton", Vector3(w * 0.4, 1.02, z * 0.05), 0.03, 0.03, 0.03, Color("d0a350"), 10, Basis(Vector3.RIGHT, PI / 2))

func reloj(p: Vector3, g: float, h: int, mi: int, r := 0.2) -> void:
	en(p, g)
	cil("roble", Vector3.ZERO, r + 0.03, r + 0.03, 0.03, Color("4a3020"), 24, Basis(Vector3.RIGHT, PI / 2))
	cil("liso", Vector3(0, 0, 0.004), r, r, 0.03, Color("f3ecdb"), 24, Basis(Vector3.RIGHT, PI / 2))
	for k in 12:
		var a := TAU * k / 12
		caja("liso", Vector3(sin(a) * r * 0.84, cos(a) * r * 0.84 - 0.008, 0.034), Vector3(0.008, 0.02, 0.004), Color("2a211c"))
	for q in [[TAU * (h % 12 + mi / 60.0) / 12.0, r * 0.5, 0.014], [TAU * mi / 60.0, r * 0.78, 0.009]]:
		caja("liso", Vector3(0, 0, 0.037), Vector3(q[2], q[1], 0.004), Color("2a211c"), false, 1, Basis(Vector3.FORWARD, q[0]))
