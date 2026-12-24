extends Node3D
class_name Rio
## Un tramo del río Charles para remar: agua con reflejo de verdad, orillas con árboles de otoño,
## las casas de ladrillo con su torre, el puente de arcos y la neblina de la mañana.
## El bote avanza hacia -Z y el río da vuelta a la derecha más adelante.

const AGUA := 0.0
const SOLO_OJO := 1 << 19       # agua, neblina y arboles completos: no salen en el reflejo
const SOLO_ESPEJO := 1 << 18    # copias ligeras: la camara del jugador no las ve
const TONOS := [0.0, 0.25, 0.5, 0.25, 0.75, 0.0]      # cuatro tonos de otoño
var agua: ShaderMaterial
var espejo: Espejo
var _t := 0.0
var _pal := []

static func curva(z: float) -> float:
	var u := maxf(0.0, -30.0 - z)
	return u * u * 0.00105

## x de la orilla: lado 1 = derecha (la de las casas), -1 = izquierda
static func orilla(z: float, lado: float) -> float:
	return curva(z) + lado * (38.0 if lado > 0.0 else 46.0) + sin(z * 0.043 + lado) * 1.7 + sin(z * 0.117 + 1.3 * lado) * 0.8

## giro para quedar de frente al agua en ese punto de la orilla derecha
static func _giro(z: float) -> float:
	return -atan2(curva(z - 1.0) - curva(z + 1.0), 2.0)

# ------------------------------------------------------------------ reflejo

## Otra camara, volteada, que mira desde abajo del agua: lo que ve es el reflejo
class Espejo extends SubViewport:
	var cam := Camera3D.new()
	var alto := 0.0
	var parte := 0.36 if OS.has_feature("mobile") else 0.5      # el agua movida perdona la resolucion
	func _init() -> void:
		use_hdr_2d = true
		render_target_update_mode = SubViewport.UPDATE_ALWAYS
		msaa_3d = Viewport.MSAA_DISABLED
		positional_shadow_atlas_size = 0
		mesh_lod_threshold = 3.0
		add_child(cam)
		cam.cull_mask = 0xFFFFF & ~Rio.SOLO_OJO
	func _process(_dt: float) -> void:
		var v := get_parent().get_viewport()
		var c := v.get_camera_3d()
		disable_3d = v.disable_3d
		if c == null or disable_3d:
			return
		var s := Vector2i(Vector2(v.size) * parte)
		if v is Window:
			s = Vector2i(Vector2((v as Window).size) * parte)
		s = s.max(Vector2i(64, 64))
		if size != s:
			size = s
		var b := c.global_basis
		var r := func(q: Vector3) -> Vector3: return Vector3(q.x, -q.y, q.z)
		cam.global_transform = Transform3D(Basis(r.call(b.x), -r.call(b.y), r.call(b.z)), Vector3(c.global_position.x, 2.0 * alto - c.global_position.y, c.global_position.z))
		cam.fov = c.fov
		cam.keep_aspect = c.keep_aspect
		cam.near = c.near
		cam.far = c.far
	func ambiente(e: Environment) -> void:
		var x: Environment = e.duplicate()
		x.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		x.tonemap_exposure = 1.0
		x.glow_enabled = false
		x.adjustment_enabled = false
		cam.environment = x

# ------------------------------------------------------------------ armar

static func crear(m: Mundo, con_reflejo := true) -> Rio:
	var r := Rio.new()
	r._agua(m, con_reflejo)
	r._orillas(m)
	r._arboles(m)
	var o := Obra.new("Orilla", 8)
	for q in [[-14.0, 15, "3f6f8c"], [-86.0, 17, "3d7a56"], [-160.0, 15, "9c3a30"], [-236.0, 17, "b08a3a"], [62.0, 15, ""]]:
		r._casa(o, q[0], q[1], q[2])
	r._puente(o)
	r._embarcadero(o)
	r.add_child(o.fin())
	r._neblina(m)
	return r

func _agua(m: Mundo, con_reflejo: bool) -> void:
	agua = ShaderMaterial.new()
	agua.shader = load("res://demo/codigo/agua_rio.gdshader")
	agua.set_shader_parameter("olas", load("res://demo/texturas/olas_rio.png"))
	agua.set_shader_parameter("con_espejo", 1.0 if con_reflejo else 0.0)
	agua.set_shader_parameter("primera", BoteOcho.ASIENTO0 + BoteOcho.PERNO.z - BoteOcho.PALA * sin(BoteOcho.SALE))
	agua.set_shader_parameter("paso", BoteOcho.PASO * 2.0)
	agua.set_shader_parameter("ancho_pala", BoteOcho.PERNO.x + BoteOcho.PALA * cos(BoteOcho.SALE))
	for i in 4:
		_pal.append(Vector4(0.0, -99.0, 0.0, 0.0))
	agua.set_shader_parameter("paladas", _pal)
	var pm := PlaneMesh.new()
	pm.size = Vector2(330, 560)
	pm.subdivide_width = 6
	pm.subdivide_depth = 10
	var n := MeshInstance3D.new()
	n.mesh = pm
	n.position = Vector3(70, AGUA, -150)
	n.material_override = agua
	n.layers = SOLO_OJO
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	if con_reflejo:
		espejo = Espejo.new()
		espejo.alto = AGUA
		add_child(espejo)
		espejo.ambiente(m.amb.environment)
		agua.set_shader_parameter("espejo", espejo.get_texture())

## Las orillas: lodo y piedra junto al agua, pasto alto, y luego el prado con su camino
func _orillas(m: Mundo) -> void:
	var per := [[-3.0, -1.3, "3a3226"], [0.0, -0.12, "4a3f30"], [0.7, 0.28, "5f5136"], [2.2, 0.72, "6f6a35"], [5.0, 1.15, "6d7a34"], [9.0, 1.45, "7a8438"], [9.4, 1.47, "7a8438"], [14.0, 1.55, "748037"], [24.0, 1.8, "7f8a3c"], [40.0, 2.1, "76823a"], [95.0, 2.6, "6d7a36"]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for lado in [1.0, -1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nz := 112
		for i in nz + 1:
			var z := 120.0 - i * 4.5
			var x0 := orilla(z, lado)
			for q in per:
				var c := Color(q[2])
				var j := rng.randf_range(-0.05, 0.05)
				# manchas secas y hojas caidas
				var seca := clampf(0.5 + 0.5 * sin(z * 0.09 + q[0] * 0.5) + rng.randf_range(-0.3, 0.3), 0.0, 1.0)
				c = c.lerp(Color("a8823a"), seca * (0.42 if q[0] > 4.0 else 0.15))
				st.set_color(Color(clampf(c.r + j, 0, 1), clampf(c.g + j, 0, 1), clampf(c.b + j * 0.6, 0, 1)))
				var p := Vector3(x0 + lado * q[0], AGUA + q[1] + (rng.randf_range(-0.12, 0.14) if q[0] > 0.5 else 0.0), z)
				st.set_uv(Vector2(p.x, p.z) * 0.8)
				st.add_vertex(p)
		var w := per.size()
		for i in nz:
			for j in w - 1:
				var a := i * w + j
				var b := a + w
				for v in ([a, b, a + 1, a + 1, b, b + 1] if lado > 0.0 else [a, a + 1, b, a + 1, b + 1, b]):
					st.add_index(v)
		st.generate_normals()
		var n := MeshInstance3D.new()
		n.mesh = st.commit()
		n.material_override = _mate("pasto")
		add_child(n)
		# camino de grava a lo largo del agua
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in nz:
			var z0 := 120.0 - i * 4.5
			var z1 := z0 - 4.5
			var p := [Vector3(orilla(z0, lado) + lado * 9.6, 1.62, z0), Vector3(orilla(z0, lado) + lado * 12.6, 1.66, z0), Vector3(orilla(z1, lado) + lado * 12.6, 1.66, z1), Vector3(orilla(z1, lado) + lado * 9.6, 1.62, z1)]
			for v in ([0, 2, 1, 0, 3, 2] if lado > 0.0 else [0, 1, 2, 0, 2, 3]):
				st.set_color(Color("b7a48a"))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p[v].x, p[v].z) * 0.6)
				st.add_vertex(p[v])
		n = MeshInstance3D.new()
		n.mesh = st.commit()
		n.material_override = _mate("concreto")
		add_child(n)
	# matas altas en el filo del agua: rompen la linea recta de la orilla
	var mata := SurfaceTool.new()
	mata.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 22:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.42)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rng.randf_range(0.55, 1.25)
		var dob := Vector3(rng.randf_range(-0.28, 0.28), h, rng.randf_range(-0.28, 0.28))
		var an := Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * 0.026
		var co := Color("8a7f3a").lerp(Color("c2a052"), rng.randf())
		for v in [[p - an, 0.55], [p + dob, 1.0], [p + an, 0.55]]:
			mata.set_color(Color(co.r * v[1], co.g * v[1], co.b * v[1]))
			mata.set_normal(Vector3(0, 0.8, 0.6))
			mata.add_vertex(v[0])
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.roughness = 0.9
	mt.backlight_enabled = true
	mt.backlight = Color("6b5a28")
	var tr := []
	for i in 520:
		var lado := 1.0 if i % 4 != 0 else -1.0
		var z := rng.randf_range(-300.0, 95.0)
		if sin(z * 0.21) + sin(z * 0.083) < -0.55:
			continue
		var s := rng.randf_range(0.8, 1.5)
		tr.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(orilla(z, lado) + lado * rng.randf_range(0.0, 1.5), 0.08, z)))
	_muchos(mata.commit(), tr, [], mt)

## El mismo material de los interiores, sin brillo: con el sol rasante el pasto se veia blanco
static func _mate(n: String) -> Material:
	var k := n + "_mate"
	if not Obra.mats.has(k):
		var x: ShaderMaterial = Obra.mat(n).duplicate()
		var sh := Shader.new()
		sh.code = x.shader.code.replace("SPECULAR = 0.42;", "SPECULAR = 0.0;").replace("ROUGHNESS = clamp(r.z / brillo, 0.12, 1.0);", "ROUGHNESS = 1.0;").replace("render_mode cull_back;", "render_mode cull_back, specular_disabled;")
		x.shader = sh
		Obra.mats[k] = x
	return Obra.mats[k]

func _muchos(malla: Mesh, tr: Array, datos: Array, mat: Material = null, sombra := false, capas := 1) -> void:
	if tr.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not datos.is_empty()
	mm.use_colors = not datos.is_empty()
	mm.mesh = malla
	mm.instance_count = tr.size()
	for i in tr.size():
		mm.set_instance_transform(i, tr[i])
		if not datos.is_empty():
			mm.set_instance_custom_data(i, datos[i])
			mm.set_instance_color(i, Color.WHITE)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.layers = capas
	add_child(n)

func _arboles(m: Mundo) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var tr := {}
	var da := {}
	var pon := func(p: Vector3, e: Vector3, cerca: bool, color: float) -> void:
		var k := "arbol%d%s" % [rng.randi() % 3, "" if cerca else "_lejos"]
		if not tr.has(k):
			tr[k] = []
			da[k] = []
		tr[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(e), p))
		da[k].append(Color(color, rng.randf(), 0, 0))
	# derecha: una fila junto al camino con claros para que se vean las casas, y otra atras
	var z := 90.0
	while z > -300.0:
		z -= rng.randf_range(7.0, 13.5)
		# frente a la torre de cada casa se deja ver el edificio
		var claro := false
		for c in [-14.0, -86.0, -160.0, -236.0, 62.0]:
			claro = claro or absf(z - c) < 7.0
		if not claro or rng.randf() < 0.2:
			var s := rng.randf_range(0.95, 1.35)
			pon.call(Vector3(orilla(z, 1.0) + rng.randf_range(6.0, 9.0), 1.35, z), Vector3(s, s * rng.randf_range(0.9, 1.1), s), z > -120.0, TONOS[rng.randi() % 6])
		if rng.randf() < 0.55:
			var s := rng.randf_range(0.7, 1.05)
			pon.call(Vector3(orilla(z, 1.0) + rng.randf_range(15.0, 22.0), 1.6, z + 5.0), Vector3(s, s, s), z > -80.0, TONOS[rng.randi() % 6])
	# atras de las casas, una masa de arboles que tapa el horizonte
	for i in 70:
		var z2 := 110.0 - i * 6.6
		var s := rng.randf_range(1.1, 1.7)
		pon.call(Vector3(orilla(z2, 1.0) + rng.randf_range(58.0, 80.0), 1.8, z2), Vector3(s, s, s), false, TONOS[rng.randi() % 6])
	# izquierda: mas tupida
	z = 60.0
	while z > -330.0:
		z -= rng.randf_range(5.0, 10.0)
		var s := rng.randf_range(1.0, 1.6)
		pon.call(Vector3(orilla(z, -1.0) - rng.randf_range(5.0, 9.0), 1.3, z), Vector3(s, s, s), false, TONOS[rng.randi() % 6])
		s = rng.randf_range(1.2, 1.9)
		pon.call(Vector3(orilla(z, -1.0) - rng.randf_range(18.0, 34.0), 1.6, z), Vector3(s, s, s), false, TONOS[rng.randi() % 6])
	# arbustos bajos: copas chicas medio enterradas
	for i in 60:
		var z3 := rng.randf_range(-260.0, 80.0)
		var s := rng.randf_range(0.20, 0.32)
		pon.call(Vector3(orilla(z3, 1.0) + rng.randf_range(2.6, 5.0), 0.7 - s * 2.2, z3), Vector3(s * 1.5, s, s * 1.5), false, TONOS[rng.randi() % 6])
	for k in tr:
		if k.ends_with("_lejos"):
			_muchos(m._arbol_hd(k), tr[k], da[k])
		else:
			# de cerca, el arbol completo; el reflejo y la sombra usan uno ligero que la camara no ve
			_muchos(m._arbol_hd(k), tr[k], da[k], null, false, SOLO_OJO)
			_muchos(m._arbol_hd(k + "_lejos"), tr[k], da[k], null, true, SOLO_ESPEJO)

static func _vidrio() -> void:
	if Obra.mats.has("vidrio_lejos"):
		return
	var g := StandardMaterial3D.new()
	g.vertex_color_use_as_albedo = true
	g.vertex_color_is_srgb = true
	g.roughness = 0.06
	g.metallic_specular = 0.9
	Obra.mats["vidrio_lejos"] = g
	var c := StandardMaterial3D.new()
	c.vertex_color_use_as_albedo = true
	c.vertex_color_is_srgb = true
	c.roughness = 0.42
	c.metallic = 0.25
	Obra.mats["cobre"] = c

## Cuadro plano de frente a +Z: x, y son el centro
static func _plano(o: Obra, m: String, x: float, y: float, z: float, w: float, h: float, c: Color) -> void:
	o.cara(m, [Vector3(x - w / 2, y - h / 2, z), Vector3(x + w / 2, y - h / 2, z), Vector3(x + w / 2, y + h / 2, z), Vector3(x - w / 2, y + h / 2, z)], c, [Vector2(0, h), Vector2(w, h), Vector2(w, 0), Vector2(0, 0)])

static func _ventana(o: Obra, x: float, y: float, z: float, w: float, h: float, prendida: bool) -> void:
	var bl := Color("ece6d8")
	_plano(o, "liso", x, y, z + 0.02, w + 0.30, h + 0.30, bl)
	_plano(o, "luz" if prendida else "vidrio_lejos", x, y, z + 0.035, w, h, Color("d9a45a") if prendida else Color("2a343c"))
	_plano(o, "liso", x, y, z + 0.05, 0.07, h, bl)
	for k in [-0.25, 0.0, 0.25]:
		_plano(o, "liso", x, y + h * k, z + 0.05, w, 0.055 if k != 0.0 else 0.10, bl)
	o.caja("concreto", Vector3(x, y - h / 2 - 0.30, z + 0.06), Vector3(w + 0.5, 0.16, 0.22), Color("d8cfbd"))

## Una casa de las del rio: ladrillo, base y cornisa claras, techo de pizarra, chimeneas y torre con cupula
func _casa(o: Obra, z: float, n: int, domo: String) -> void:
	_vidrio()
	var x := orilla(z, 1.0) + 40.0
	o.en(Vector3(x, 1.9, z), -PI / 2 + _giro(z))
	var cr := 3.3
	var W := n * cr
	var D := 13.0
	var H := 0.9 + 4 * 3.45
	var lad := Color("96452f") if n > 15 else Color("a04c36")
	var cre := Color("e6dfcf")
	o.caja("concreto", Vector3(0, -1.0, 0), Vector3(W + 0.4, 1.9, D + 0.4), Color("b8b0a0"))
	o.caja("ladrillo", Vector3(0, 0.9, 0), Vector3(W, H - 0.9, D), lad)
	# cuerpo del centro, un poco salido, con su fronton
	var wc := 5 * cr
	o.caja("ladrillo", Vector3(0, 0.0, D / 2 + 0.7), Vector3(wc, H, 1.4), lad)
	o.caja("liso", Vector3(0, H - 0.15, D / 2 + 0.7), Vector3(wc + 0.9, 0.6, 2.2), cre)
	var hf := 3.1
	var fz := D / 2 + 1.55
	o.cara("liso", [Vector3(-wc / 2 - 0.3, H + 0.45, fz), Vector3(wc / 2 + 0.3, H + 0.45, fz), Vector3(0, H + 0.45 + hf, fz), Vector3(0, H + 0.45 + hf, fz)], cre, [Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0), Vector2(0.5, 0)])
	o.cara("ladrillo", [Vector3(-wc / 2 + 1.0, H + 0.75, fz + 0.03), Vector3(wc / 2 - 1.0, H + 0.75, fz + 0.03), Vector3(0, H + 0.1 + hf - 0.15, fz + 0.03), Vector3(0, H + 0.1 + hf - 0.15, fz + 0.03)], lad, [Vector2(0, 2), Vector2(9, 2), Vector2(4.5, 0), Vector2(4.5, 0)])
	for s in [-1.0, 1.0]:
		o.cara("pizarra", [Vector3(0, H + 0.5 + hf, 0.5), Vector3(0, H + 0.5 + hf, fz + 0.3), Vector3(s * (wc / 2 + 0.7), H + 0.35, fz + 0.3), Vector3(s * (wc / 2 + 0.7), H + 0.35, 0.5)] if s > 0 else [Vector3(0, H + 0.5 + hf, fz + 0.3), Vector3(0, H + 0.5 + hf, 0.5), Vector3(s * (wc / 2 + 0.7), H + 0.35, 0.5), Vector3(s * (wc / 2 + 0.7), H + 0.35, fz + 0.3)], Color("5a6066"), [Vector2(0, 0), Vector2(6, 0), Vector2(6, 5), Vector2(0, 5)])
	# fajas claras
	for y in [0.9 + 3.45 - 0.1, H - 0.1]:
		o.caja("liso", Vector3(0, y, 0), Vector3(W + (0.2 if y < H - 1 else 1.0), 0.26 if y < H - 1 else 0.55, D + (0.2 if y < H - 1 else 1.0)), cre)
	for i in n:
		var dentro := absf(i - (n - 1) / 2.0) < 2.6
		var zf := D / 2 + (1.4 if dentro else 0.0)
		for f in 4:
			var h: float = [2.25, 2.1, 1.95, 1.55][f]
			if f == 0 and i == n / 2:
				# la puerta, con marco claro
				_plano(o, "liso", (i + 0.5) * cr - W / 2, 1.75, zf + 0.03, 2.5, 3.5, cre)
				_plano(o, "liso", (i + 0.5) * cr - W / 2, 1.45, zf + 0.05, 1.5, 2.7, Color("7a1f2c"))
				continue
			_ventana(o, (i + 0.5) * cr - W / 2, 0.9 + f * 3.45 + 1.95 - (0.15 if f == 3 else 0.0), zf, 1.15, h, (i * 7 + f * 5 + n) % 13 == 0)
	# costados
	for s in [-1.0, 1.0]:
		var g := o.T
		o.T = o.T * Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * W / 2, 0, 0))
		for i in 3:
			for f in 4:
				_ventana(o, (i - 1) * 3.7, 0.9 + f * 3.45 + 1.95, 0.0, 1.15, [2.25, 2.1, 1.95, 1.55][f], (i + f * 3) % 7 == 0)
		o.T = g
	# techo de cuatro aguas con ventanitas
	var a := W / 2 + 0.5
	var b := D / 2 + 0.5
	var hr := 4.4
	var c := a - 6.0
	var gr := Color("555c63")
	var y0 := H + 0.42
	o.cara("pizarra", [Vector3(-a, y0, b), Vector3(a, y0, b), Vector3(c, y0 + hr, 0), Vector3(-c, y0 + hr, 0)], gr, [Vector2(0, 8), Vector2(W, 8), Vector2(W - 6, 0), Vector2(6, 0)])
	o.cara("pizarra", [Vector3(a, y0, -b), Vector3(-a, y0, -b), Vector3(-c, y0 + hr, 0), Vector3(c, y0 + hr, 0)], gr, [Vector2(0, 8), Vector2(W, 8), Vector2(W - 6, 0), Vector2(6, 0)])
	for s in [-1.0, 1.0]:
		o.cara("pizarra", [Vector3(s * a, y0, s * b), Vector3(s * a, y0, -s * b), Vector3(s * c, y0 + hr, 0), Vector3(s * c, y0 + hr, 0)], gr, [Vector2(0, 8), Vector2(D, 8), Vector2(D / 2, 0), Vector2(D / 2, 0)])
	for i in n:
		if i % 2 == 0 or absf(i - (n - 1) / 2.0) < 3.0:
			continue
		var xd := (i + 0.5) * cr - W / 2
		if absf(xd) > c + 1.0:
			continue
		o.caja("liso", Vector3(xd, y0 + 0.7, b - 2.3), Vector3(1.5, 1.7, 2.4), cre)
		_ventana(o, xd, y0 + 1.6, b - 1.10, 0.8, 1.15, i % 5 == 0)
		for s in [-1.0, 1.0]:
			o.caja("pizarra", Vector3(xd + s * 0.45, y0 + 2.35, b - 2.2), Vector3(1.15, 0.10, 2.8), gr, false, 0.8, Basis(Vector3.BACK, s * -0.6))
	for s in [-1.0, 1.0]:
		for q in [0.62, 0.98]:
			o.caja("ladrillo", Vector3(s * (c * q + 1.0), y0 + 1.4, 0), Vector3(1.3, 5.6, 2.4), lad)
			o.caja("liso", Vector3(s * (c * q + 1.0), y0 + 6.9, 0), Vector3(1.6, 0.25, 2.7), cre)
	if domo == "":
		return
	# la torre
	var t0 := y0 + hr - 1.6
	o.caja("ladrillo", Vector3(0, t0 - 1.0, 0), Vector3(5.6, 4.4, 5.6), lad)
	o.caja("liso", Vector3(0, t0 + 3.4, 0), Vector3(6.3, 0.4, 6.3), cre)
	o.caja("liso", Vector3(0, t0 + 3.8, 0), Vector3(4.6, 3.4, 4.6), Color("f0ebdf"))
	for k in 4:
		var g := o.T
		o.T = o.T * Transform3D(Basis(Vector3.UP, k * PI / 2), Vector3.ZERO)
		_plano(o, "vidrio_lejos", 0, t0 + 5.5, 2.32, 1.7, 2.5, Color("222a30"))
		_plano(o, "luz", 0, t0 + 1.7, 2.82, 1.7, 1.7, Color("cfc6ae"))
		_plano(o, "liso", 0, t0 + 1.95, 2.84, 0.08, 0.6, Color("202020"))
		_plano(o, "liso", 0.25, t0 + 1.7, 2.84, 0.5, 0.08, Color("202020"))
		o.T = g
	o.caja("liso", Vector3(0, t0 + 7.2, 0), Vector3(5.2, 0.35, 5.2), cre)
	o.cil("liso", Vector3(0, t0 + 7.55, 0), 1.85, 1.85, 2.6, Color("f0ebdf"), 12)
	for k in 6:
		var an := TAU * k / 6.0
		var g := o.T
		o.T = o.T * Transform3D(Basis(Vector3.UP, an), Vector3.ZERO)
		_plano(o, "vidrio_lejos", 0, t0 + 8.8, 1.87, 0.85, 1.8, Color("222a30"))
		o.T = g
	o.cil("liso", Vector3(0, t0 + 10.15, 0), 2.15, 2.15, 0.3, cre, 16)
	var col := Color(domo)
	var ry := t0 + 10.45
	for k in 7:
		var p0 := k / 7.0 * PI / 2
		var p1 := (k + 1) / 7.0 * PI / 2
		o.cil("cobre", Vector3(0, ry + sin(p0) * 2.3, 0), cos(p0) * 1.95, maxf(cos(p1) * 1.95, 0.25), (sin(p1) - sin(p0)) * 2.3, col, 18, Basis.IDENTITY, false)
	o.cil("liso", Vector3(0, ry + 2.2, 0), 0.5, 0.5, 1.2, Color("f0ebdf"), 10)
	o.cil("cobre", Vector3(0, ry + 3.4, 0), 0.62, 0.04, 2.0, col, 10)
	o.cil("laton", Vector3(0, ry + 5.3, 0), 0.14, 0.14, 0.28, Color("e0b354"), 10)

## Puente peatonal de tres arcos, de ladrillo con piedra clara
func _puente(o: Obra) -> void:
	var z := -205.0
	var cx := (orilla(z, 1.0) + orilla(z, -1.0)) / 2.0
	o.en(Vector3(cx, AGUA, z), _giro(z))
	var L := 58.0
	var an := 4.2
	var arcos := [[-31.0, 12.5, 3.7], [0.0, 14.5, 4.9], [31.0, 12.5, 3.7]]
	var techo := func(x: float) -> float: return 5.6 + 2.0 * (1.0 - pow(x / L, 2.0))
	var bajo := func(x: float) -> float:
		for a in arcos:
			var d: float = (x - a[0]) / a[1]
			if absf(d) < 1.0:
				return 0.1 + a[2] * sqrt(1.0 - d * d)
		return -2.0
	var lad := Color("a4563c")
	var pie := Color("d9ccb2")
	var paso := 0.5
	var x := -L
	while x < L:
		var x1 := x + paso
		var y0: float = bajo.call(x + 0.001)
		var y1: float = bajo.call(x1 - 0.001)
		if (y0 < 0.0) != (y1 < 0.0):
			y0 = maxf(y0, 0.1) if y1 > 0.0 else y0
			y1 = maxf(y1, 0.1) if y0 > 0.0 else y1
		var t0: float = techo.call(x)
		var t1: float = techo.call(x1)
		for s in [1.0, -1.0]:
			var f := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, m: String) -> void:
				var p := [a, b, c, d] if s > 0.0 else [b, a, d, c]
				o.cara(m, p, col, p.map(func(q): return Vector2(q.x, -q.y)))
			var zf: float = s * an / 2
			f.call(Vector3(x, y0, zf), Vector3(x1, y1, zf), Vector3(x1, t1, zf), Vector3(x, t0, zf), lad, "ladrillo")
			if y0 > 0.0:
				# el arco de piedra
				var e0 := minf(y0 + 0.65, t0 - 0.3)
				var e1 := minf(y1 + 0.65, t1 - 0.3)
				f.call(Vector3(x, y0, zf + s * 0.06), Vector3(x1, y1, zf + s * 0.06), Vector3(x1, e1, zf + s * 0.06), Vector3(x, e0, zf + s * 0.06), pie, "concreto")
			for q in [[0.0, 0.35, 0.16], [0.95, 1.15, 0.16]]:
				f.call(Vector3(x, t0 + q[0], zf + s * q[2]), Vector3(x1, t1 + q[0], zf + s * q[2]), Vector3(x1, t1 + q[1], zf + s * q[2]), Vector3(x, t0 + q[1], zf + s * q[2]), pie, "concreto")
			f.call(Vector3(x, t0 + 0.35, zf), Vector3(x1, t1 + 0.35, zf), Vector3(x1, t1 + 0.95, zf), Vector3(x, t0 + 0.95, zf), Color("c2a88c"), "concreto")
		if y0 > 0.0:
			o.cara("ladrillo", [Vector3(x, y0, -an / 2), Vector3(x1, y1, -an / 2), Vector3(x1, y1, an / 2), Vector3(x, y0, an / 2)].map(func(q): return q), lad.darkened(0.25), [Vector2(x, 0), Vector2(x1, 0), Vector2(x1, an), Vector2(x, an)])
		x = x1
	for q in [-46.0, -16.0, 16.0, 46.0]:
		for s in [-1.0, 1.0]:
			o.cil("metal", Vector3(q, techo.call(q) + 1.1, s * an / 2), 0.05, 0.04, 2.3, Color("22262a"), 8)
			o.cil("luz", Vector3(q, techo.call(q) + 3.4, s * an / 2), 0.17, 0.17, 0.34, Color("ffdca0"), 10)
	# tajamares: los pies entre arco y arco
	for q in [-16.6, 16.6]:
		o.caja("concreto", Vector3(q, -2.0, 0), Vector3(2.2, 3.4, an + 1.8), Color("bfb39c"))

## Embarcadero con la casa de botes: muros claros, techo de teja y puertas de arco
func _embarcadero(o: Obra) -> void:
	var z := -48.0
	var x := orilla(z, 1.0) + 9.5
	o.en(Vector3(x, 0.55, z), -PI / 2 + _giro(z))
	var cla := Color("d9c39a")
	o.caja("concreto", Vector3(0, -1.2, 0), Vector3(25, 1.5, 14), Color("a9a08e"))
	o.caja("yeso", Vector3(0, 0.3, 0), Vector3(24, 6.6, 12), cla)
	o.caja("liso", Vector3(0, 6.7, 0), Vector3(25.6, 0.35, 13.6), Color("6b4a34"))
	var tej := Color("b2512f")
	var a := 13.0
	var b := 7.0
	var c := 7.0
	o.cara("pizarra", [Vector3(-a, 7.0, b), Vector3(a, 7.0, b), Vector3(c, 10.4, 0), Vector3(-c, 10.4, 0)], tej, [Vector2(0, 4), Vector2(24, 4), Vector2(18, 0), Vector2(6, 0)])
	o.cara("pizarra", [Vector3(a, 7.0, -b), Vector3(-a, 7.0, -b), Vector3(-c, 10.4, 0), Vector3(c, 10.4, 0)], tej, [Vector2(0, 4), Vector2(24, 4), Vector2(18, 0), Vector2(6, 0)])
	for s in [-1.0, 1.0]:
		o.cara("pizarra", [Vector3(s * a, 7.0, s * b), Vector3(s * a, 7.0, -s * b), Vector3(s * c, 10.4, 0), Vector3(s * c, 10.4, 0)], tej, [Vector2(0, 4), Vector2(12, 4), Vector2(6, 0), Vector2(6, 0)])
	for k in 5:
		var xd := (k - 2) * 4.6
		_plano(o, "liso", xd, 1.75, 6.03, 3.1, 3.0, Color("f0e6d0"))
		_plano(o, "liso", xd, 1.65, 6.05, 2.6, 2.8, Color("2f4a3a"))
		o.cil("liso", Vector3(xd, 3.05, 6.0), 1.3, 1.3, 0.06, Color("2f4a3a"), 20, Basis(Vector3.RIGHT, PI / 2))
		_ventana(o, xd, 5.62, 6.0, 1.5, 1.35, k == 1 or k == 4)
	for s in [-1.0, 1.0]:
		var g := o.T
		o.T = o.T * Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * 12.0, 0, 0))
		for k in 2:
			_ventana(o, (k - 0.5) * 5.4, 5.62, 0.0, 1.5, 1.35, k == 0)
			_ventana(o, (k - 0.5) * 5.4, 2.0, 0.0, 1.5, 2.0, false)
		o.T = g
	o.caja("concreto", Vector3(0, 0.3, 0), Vector3(24.3, 0.7, 12.3), Color("b9ab92"))
	o.caja("liso", Vector3(0, 4.40, 0), Vector3(24.2, 0.20, 12.2), Color("efe4cc"))
	# rampa y muelle flotante
	o.caja("tablones", Vector3(0, -0.95, 10.5), Vector3(20, 0.12, 8.0), Color("8a7458"), false, 0.8, Basis(Vector3.RIGHT, 0.055))
	o.caja("tablones", Vector3(0, -0.42, 17.0), Vector3(34, 0.30, 5.0), Color("93805f"))
	for k in 9:
		o.cil("roble", Vector3(-16 + k * 4.0, -1.6, 19.4), 0.13, 0.13, 2.4, Color("6a5a48"), 8)

## Neblina baja sobre el agua: tiras muy transparentes que se mueven despacio
func _neblina(m: Mundo) -> void:
	var sh := ShaderMaterial.new()
	sh.shader = load("res://demo/codigo/neblina_rio.gdshader")
	sh.set_shader_parameter("ruido", m.mats.pasto.get_shader_parameter("ruido"))
	sh.set_shader_parameter("color", m.amb.environment.fog_light_color)
	for q in [[16.0, -20.0, 90.0, 1.2], [22.0, -60.0, 120.0, 1.6], [28.0, -30.0, 140.0, 1.8], [33.0, -90.0, 160.0, 2.2], [9.0, -105.0, 90.0, 2.0]]:
		var qm := QuadMesh.new()
		qm.size = Vector2(q[2], q[3])
		var n := MeshInstance3D.new()
		n.mesh = qm
		n.material_override = sh
		n.layers = SOLO_OJO
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = Vector3(q[0] + curva(q[1]), q[3] / 2 - 0.05, q[1])
		n.rotation.y = -PI / 2 + _giro(q[1]) * 0.6
		add_child(n)

# ------------------------------------------------------------------ mover

func pasa(dt: float, bote: Node3D, vel: float) -> void:
	_t += dt
	agua.set_shader_parameter("t", _t)
	var z := bote.global_position.z
	agua.set_shader_parameter("bote", Vector4(z - BoteOcho.LARGO, z + BoteOcho.LARGO, vel, bote.global_position.x))

## Salieron las palas: queda una huella redonda por pala
func huella(bote: Node3D, fuerza := 1.0) -> void:
	_pal.pop_back()
	_pal.push_front(Vector4(bote.global_position.z, _t, fuerza, 0.0))
	agua.set_shader_parameter("paladas", _pal)

func salpica(p: Vector3, fuerza := 1.0) -> void:
	agua.set_shader_parameter("golpe", Vector4(p.x, p.z, _t, fuerza))
