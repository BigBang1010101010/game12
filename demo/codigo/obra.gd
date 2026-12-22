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

static func mat(n: String) -> Material:
	if mats.has(n):
		return mats[n]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.8
	m.metallic_specular = 0.3
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match n:
		"liso": pass
		"laton":
			m.metallic = 0.75
			m.roughness = 0.38
			m.metallic_specular = 0.6
		"metal":
			m.metallic = 0.4
			m.roughness = 0.45
		"luz":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"vidrio":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.1
			m.metallic_specular = 0.6
		"tela":
			m.albedo_texture = load("res://demo/texturas/tela_n.png")
			m.roughness = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			m.albedo_texture = load("res://demo/texturas/%s.png" % (n + "_n" if n in ["piso", "roble", "roble_claro"] else n))
			if n in ["piso", "roble", "roble_claro"]:
				m.roughness = 0.55
				m.metallic_specular = 0.4
	mats[n] = m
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

func _st(m: String) -> SurfaceTool:
	if not st.has(m):
		st[m] = SurfaceTool.new()
		st[m].begin(Mesh.PRIMITIVE_TRIANGLES)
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
	var q := func(w: float, a: float) -> Array: return [o + Vector2(0, a) * esc, o + Vector2(w, a) * esc, o + Vector2(w, 0) * esc, o]
	cara(m, [v.call(-1, 0, 1), v.call(1, 0, 1), v.call(1, 1, 1), v.call(-1, 1, 1)], col, q.call(t.x, t.y))
	cara(m, [v.call(1, 0, -1), v.call(-1, 0, -1), v.call(-1, 1, -1), v.call(1, 1, -1)], col, q.call(t.x, t.y))
	cara(m, [v.call(1, 0, 1), v.call(1, 0, -1), v.call(1, 1, -1), v.call(1, 1, 1)], col, q.call(t.z, t.y))
	cara(m, [v.call(-1, 0, -1), v.call(-1, 0, 1), v.call(-1, 1, 1), v.call(-1, 1, -1)], col, q.call(t.z, t.y))
	cara(m, [v.call(-1, 1, 1), v.call(1, 1, 1), v.call(1, 1, -1), v.call(-1, 1, -1)], col, q.call(t.x, t.z))
	cara(m, [v.call(-1, 0, -1), v.call(1, 0, -1), v.call(1, 0, 1), v.call(-1, 0, 1)], col.darkened(0.2), q.call(t.x, t.z))
	if solida:
		tope(c, t, b)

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
	for m in st:
		st[m].index()
		st[m].generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st[m].commit()
		mi.material_override = mat(m)
		if m in ["vidrio", "luz"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)
	st = {}
	return raiz

func foco(p: Vector3, c := Color("ffcf94"), e := 1.6, r := 6.0) -> OmniLight3D:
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

func ventana_en(u: float, y: float, w: float, h: float, g: float, cortina: int) -> void:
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

func cuarto(w: float, d: float, h: float, norte := [], este := [], sur := [], oeste := [], m := "yeso", col := Color("e9dfcb"), zoc := 1.05, cz := Color("8a6246")) -> void:
	# la madera pintada (verde, gris) no lleva veta
	var mz := "roble" if cz.r > cz.b * 1.15 else "liso"
	muro(Vector2(-w / 2, d / 2), Vector2(w / 2, d / 2), h, sur, m, col, zoc, mz, cz)
	muro(Vector2(w / 2, -d / 2), Vector2(-w / 2, -d / 2), h, norte, m, col, zoc, mz, cz)
	muro(Vector2(w / 2, d / 2), Vector2(w / 2, -d / 2), h, este, m, col, zoc, mz, cz)
	muro(Vector2(-w / 2, -d / 2), Vector2(-w / 2, d / 2), h, oeste, m, col, zoc, mz, cz)

# ------------------------------------------------------------------ muebles (origen al piso, frente hacia -Z)

func silla(p: Vector3, g := 0.0, c := Color("7a5238"), asiento := Color("7a2231")) -> void:
	asientos.append([p, g, "silla"])
	en(p, g)
	for x in [-0.19, 0.19]:
		for z in [-0.18, 0.19]:
			caja("roble", Vector3(x, 0, z), Vector3(0.04, 0.44 if z < 0 else 0.95, 0.04), c)
	caja("tela", Vector3(0, 0.44, 0), Vector3(0.44, 0.05, 0.42), asiento, false, 2)
	for i in 3:
		caja("roble", Vector3(0, 0.6 + i * 0.13, 0.19), Vector3(0.38, 0.05, 0.02), c)

func sillon(p: Vector3, g := 0.0, c := Color("6d2430")) -> void:
	asientos.append([p, g, "sillon"])
	en(p, g)
	caja("tela", Vector3(0, 0.1, 0), Vector3(0.86, 0.33, 0.78), c.darkened(0.15), true, 2)
	caja("tela", Vector3(0, 0.41, -0.04), Vector3(0.58, 0.1, 0.62), c.lightened(0.05), false, 2)
	caja("tela", Vector3(0, 0.4, 0.31), Vector3(0.8, 0.6, 0.18), c, false, 2, Basis(Vector3.RIGHT, 0.12))
	for s in [-1, 1]:
		caja("tela", Vector3(s * 0.36, 0.4, -0.02), Vector3(0.15, 0.22, 0.72), c, false, 2)
		caja("roble", Vector3(s * 0.34, 0, -0.3), Vector3(0.06, 0.1, 0.06), Color("4a3020"))

func mesa(p: Vector3, g: float, w: float, d: float, h := 0.75, c := Color("8a6246"), m := "roble", solida := true) -> void:
	en(p, g)
	caja(m, Vector3(0, h - 0.05, 0), Vector3(w, 0.05, d), c)
	caja(m, Vector3(0, h - 0.14, 0), Vector3(w - 0.16, 0.09, d - 0.16), c.darkened(0.15))
	for x in [-1, 1]:
		for z in [-1, 1]:
			caja(m, Vector3(x * (w / 2 - 0.09), 0, z * (d / 2 - 0.09)), Vector3(0.07, h - 0.05, 0.07), c.darkened(0.1))
	if solida:
		tope(Vector3.ZERO, Vector3(w, h, d))

func escritorio(p: Vector3, g: float, w := 1.6, d := 0.8, c := Color("6f4a32")) -> void:
	en(p, g)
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
	var mb := "roble" if c.r > c.b * 1.15 else "metal"
	caja(mb, Vector3(0, 0.22, 0), Vector3(w, 0.14, largo), c)
	caja(mb, Vector3(0, 0, largo / 2), Vector3(w, 0.95, 0.05), c)
	caja(mb, Vector3(0, 0, -largo / 2), Vector3(w, 0.55, 0.05), c)
	caja("tela", Vector3(0, 0.36, 0), Vector3(w - 0.04, 0.17, largo - 0.08), Color("efe9dc"), false, 2)
	caja("tela", Vector3(0, 0.40, -0.22), Vector3(w + 0.03, 0.155, largo - 0.55), manta, false, 2)
	caja("tela", Vector3(0, 0.53, largo / 2 - 0.28), Vector3(w - 0.3, 0.12, 0.36), Color("f7f3ea"), false, 2, Basis(Vector3.RIGHT, 0.15))
	tope(Vector3.ZERO, Vector3(w, 0.56, largo))

func cuadro(p: Vector3, g: float, w: float, h: float, tipo := 0) -> void:
	en(p, g)
	caja("laton", Vector3(0, 0, 0), Vector3(w + 0.1, h + 0.1, 0.03), Color("a97f3c"))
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
		foco(p + Vector3(0, 0.45, 0), Color("ffc27a"), luz, 4.5)

func lampara_techo(p: Vector3, r := 0.22, cad := 0.6, luz := 1.5, rango := 8.0) -> void:
	en(Vector3.ZERO)
	cil("laton", p, 0.012, 0.012, cad, Color("8d6a30"), 6)
	cil("luz", p + Vector3(0, -0.16, 0), r, r * 0.55, 0.18, Color("ffe9c2"), 16)
	cil("laton", p + Vector3(0, 0.02, 0), r * 0.58, 0.03, 0.06, Color("b88a3f"), 16)
	if luz > 0:
		foco(p + Vector3(0, -0.35, 0), Color("ffd39c"), luz, rango)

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
