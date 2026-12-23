extends Node3D
class_name Mundo
## Campus exterior: carga la geometria generada por tools/campus.py, le pone
## materiales, colision, arboles, faroles, cielo y la luz de cada hora del dia.

const TEX := "res://demo/texturas/"
var datos: Dictionary
var puntos: Dictionary
var mats := {}
var sol: DirectionalLight3D
var amb: WorldEnvironment
var cielo: ShaderMaterial
var luces_farol: Array[OmniLight3D] = []
var hora := -1.0
var calidad := 1

static func leer_json(ruta: String):
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		push_error("No se pudo abrir " + ruta)
		return null
	return JSON.parse_string(f.get_as_text())

## El ciclo de dia del juego anterior tambien busca la luz de la escena;
## aqui la hora la decide la historia, asi que se apaga.
static func apagar_sistemas_viejos(arbol: SceneTree) -> void:
	var r := arbol.root
	var d := r.get_node_or_null("DayNightCycle")
	if d:
		d.set_process(false)
		if arbol.node_added.is_connected(d._on_node_added):
			arbol.node_added.disconnect(d._on_node_added)
		d._light = null
		d._environment = null
	for n in ["HUD", "PlayerStats", "SleepController", "ActivitiesScreen", "GiftShopScreen", "InventoryUI", "InteractionUI", "AdmissionsLab"]:
		var x := r.get_node_or_null(n)
		if x:
			x.process_mode = Node.PROCESS_MODE_DISABLED
			x.set_process_unhandled_input(false)
			x.set_process_input(false)
			if x is CanvasLayer:
				x.visible = false

func _ready() -> void:
	apagar_sistemas_viejos(get_tree())
	add_to_group("calidad")
	datos = leer_json("res://demo/datos/campus.json")
	puntos = datos.puntos
	# lugares que se ajustan a mano (demo/datos/lugares.json) pesan mas que los generados
	var extra = Mundo.leer_json("res://demo/datos/lugares.json")
	if extra is Dictionary:
		for k in extra:
			if not String(k).begins_with("_"):
				puntos[k] = extra[k]
	_materiales()
	Graficos.vineta(self)
	var campus: Node3D = load("res://demo/modelos/campus.glb").instantiate()
	add_child(campus)
	_vestir(campus)
	_colision()
	_terreno()
	_arboles()
	_objetos()
	_luz()
	poner_hora(8.6)

func punto(n: String, y := 0.0) -> Vector3:
	var p = puntos[n]
	return Vector3(p[0], y, p[1])

func _tex(n: String) -> Texture2D:
	return load(TEX + n + ".png")

func _std(n: String, rug := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if n != "":
		m.albedo_texture = _tex(n)
	m.vertex_color_use_as_albedo = true
	m.roughness = rug
	m.metallic_specular = 0.25
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

const HD := "res://demo/texturas/hd/"
var marco := Vector4(-520, -560, 1120, 990)
var _alt := PackedFloat32Array()
var _tex_altura: ImageTexture

## Altura del terreno (lomas suaves en el pasto; caminos y edificios quedan en cero)
func altura(x: float, z: float) -> float:
	var u := x - marco.x
	var v := z - marco.y
	var i := int(floor(u))
	var j := int(floor(v))
	var an := int(marco.z)
	if i < 0 or j < 0 or i >= an - 1 or j >= int(marco.w) - 1:
		return 0.0
	var fu := u - i
	var fv := v - j
	var k := j * an + i
	return lerpf(lerpf(_alt[k], _alt[k + 1], fu), lerpf(_alt[k + an], _alt[k + an + 1], fu), fv)

func _hd(n: String) -> Texture2D:
	return load(HD + n + ".jpg")

func _materiales() -> void:
	var m := leer_json("res://demo/datos/altura.json") as Dictionary
	marco = Vector4(m.x0, m.z0, m.an, m.al)
	var bytes := FileAccess.get_file_as_bytes("res://demo/datos/altura.bin")
	_alt = bytes.to_float32_array()
	var im := Image.create_from_data(int(m.an), int(m.al), false, Image.FORMAT_RF, bytes)
	im.convert(Image.FORMAT_RH)
	_tex_altura = ImageTexture.create_from_image(im)
	for n in ["tela", "roble"]:
		mats[n] = _std(n)
	var cor := _std("", 0.9)
	cor.albedo_texture = _hd("corteza")
	cor.albedo_color = Color(1.25, 1.2, 1.2)
	mats.corteza = cor
	var ruido := NoiseTexture2D.new()
	ruido.width = 256
	ruido.height = 256
	ruido.seamless = true
	ruido.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	ruido.noise = fn
	mats["_ruido"] = ruido
	# tono claro, tono oscuro, metros que cubre la foto, relieve, hojas, mezcla de escalas
	var suelos := {
		"pasto": ["86a050", "5f7a38", 2.2, 1.0, 1.0, 0.6],
		"asfalto": ["f4eee6", "cfc8c0", 3.0, 0.8, 0.35, 0.5],
		"adoquin": ["ffe2d2", "e0b8a4", 1.9, 1.2, 0.5, 0.0],
		"grava": ["fff4e4", "ddd2c0", 2.1, 0.9, 0.55, 0.5],
		"losa": ["f4f6fa", "d2d4d8", 2.2, 0.8, 0.4, 0.4],
		"pizarra": ["f2f2f6", "c8ccd6", 2.4, 1.0, 0.0, 0.0]}
	for k in suelos:
		var s := ShaderMaterial.new()
		s.shader = load("res://demo/codigo/suelo.gdshader")
		var foto: String = "concreto" if k == "losa" else k
		s.set_shader_parameter("color", _hd(foto))
		s.set_shader_parameter("nr", _hd(foto + "_nr"))
		s.set_shader_parameter("hojas", _hd("hojarasca"))
		s.set_shader_parameter("hojas_nr", _hd("hojarasca_nr"))
		s.set_shader_parameter("ruido", ruido)
		s.set_shader_parameter("donde_hojas", load("res://demo/datos/hojarasca_mascara.png"))
		s.set_shader_parameter("altura", _tex_altura)
		s.set_shader_parameter("marco", marco)
		s.set_shader_parameter("tono_a", Color(suelos[k][0]) * (1.6 if k in ["pasto", "losa"] else 1.15))
		s.set_shader_parameter("tono_b", Color(suelos[k][1]) * (1.6 if k in ["pasto", "losa"] else 1.15))
		s.set_shader_parameter("metros", suelos[k][2])
		s.set_shader_parameter("relieve", suelos[k][3])
		s.set_shader_parameter("cantidad_hojas", suelos[k][4])
		s.set_shader_parameter("mezcla", suelos[k][5])
		s.set_shader_parameter("orilla", load("res://demo/datos/orilla.png"))
		s.set_shader_parameter("pasto", _hd("pasto"))
		s.set_shader_parameter("sueltas", load(HD + "hojas_sueltas.png"))
		s.set_shader_parameter("detalle", 0.0 if k == "pizarra" or not Graficos.alto() else 1.0)
		mats[k] = s
	mats["_terreno"] = mats.pasto.duplicate()
	mats["_terreno"].set_shader_parameter("terreno", true)
	var li := ShaderMaterial.new()
	li.shader = load("res://demo/codigo/liso.gdshader")
	li.set_shader_parameter("grano", _hd("liso"))
	li.set_shader_parameter("nr", _hd("liso_nr"))
	li.set_shader_parameter("ruido", ruido)
	mats.liso = li
	var f := ShaderMaterial.new()
	f.shader = load("res://demo/codigo/fachada.gdshader")
	f.set_shader_parameter("color", _tex("fachadas"))
	f.set_shader_parameter("luz", _tex("fachadas_luz"))
	f.set_shader_parameter("relieve", _tex("fachadas_normal"))
	f.set_shader_parameter("muro", load(HD + "fachadas_muro.png"))
	f.set_shader_parameter("ruido", ruido)
	for k in ["ladrillo", "piedra", "arenisca", "concreto"]:
		f.set_shader_parameter(k, _hd(k))
		f.set_shader_parameter(k + "_nr", _hd(k + "_nr"))
	mats.fachadas = f
	var r := _std("reja")
	r.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	r.alpha_scissor_threshold = 0.4
	mats.reja = r
	var h := ShaderMaterial.new()
	h.shader = load("res://demo/codigo/hojas.gdshader")
	h.set_shader_parameter("hojas", load(HD + "ramitas.png"))
	mats.hojas = h
	var l := StandardMaterial3D.new()
	l.albedo_color = Color(1, 0.93, 0.78)
	l.emission_enabled = true
	l.emission = Color(1, 0.78, 0.45)
	l.emission_energy_multiplier = 0.0
	mats.luz = l

## Pasto: placas que toman su relieve en la tarjeta grafica, colision a la misma altura y matas 3D cerca
func _terreno() -> void:
	var cerca := PlaneMesh.new()
	cerca.size = Vector2(56, 55)
	cerca.subdivide_width = 55
	cerca.subdivide_depth = 54
	var lejos := PlaneMesh.new()
	lejos.size = Vector2(56, 55)
	lejos.subdivide_width = 13
	lejos.subdivide_depth = 13
	for i in int(marco.z / 56.0):
		for j in int(marco.w / 55.0):
			for k in 2:
				var n := MeshInstance3D.new()
				n.mesh = [cerca, lejos][k]
				n.material_override = mats["_terreno"]
				n.position = Vector3(marco.x + 28 + i * 56, 0, marco.y + 27.5 + j * 55)
				n.custom_aabb = AABB(Vector3(-28, 0, -27.5), Vector3(56, 1.3, 55))
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.visibility_range_end = 85.0 if k == 0 else 0.0
				n.visibility_range_begin = 85.0 if k == 1 else 0.0
				add_child(n)
	var hm := HeightMapShape3D.new()
	hm.map_width = int(marco.z)
	hm.map_depth = int(marco.w)
	hm.map_data = _alt
	var b := StaticBody3D.new()
	b.name = "Lomas"
	var c := CollisionShape3D.new()
	c.shape = hm
	c.position = Vector3(marco.x + (marco.z - 1) * 0.5, 0, marco.y + (marco.w - 1) * 0.5)
	b.add_child(c)
	add_child(b)
	if Graficos.alto():
		_hierba()
		_hojas_piso()

func _hojas_piso() -> void:
	# una hoja curva de 3 x 3 cuadros
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		for j in 3:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u := Vector2(i + q[0], j + q[1]) / 3.0
				var p := (u - Vector2(0.5, 0.5)) * 0.115
				st.set_uv(u)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, 4.5 * p.x * p.x + 2.5 * p.y * p.y * signf(p.y), p.y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = 5200
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var m := ShaderMaterial.new()
	m.shader = load("res://demo/codigo/hojas_piso.gdshader")
	m.set_shader_parameter("altura", _tex_altura)
	m.set_shader_parameter("donde_hojas", load("res://demo/datos/hojarasca_mascara.png"))
	m.set_shader_parameter("orilla", load("res://demo/datos/orilla.png"))
	m.set_shader_parameter("sueltas", load(HD + "hojas_sueltas.png"))
	m.set_shader_parameter("marco", marco)
	var n := MultiMeshInstance3D.new()
	n.name = "HojasPiso"
	n.multimesh = mm
	n.material_override = m
	n.custom_aabb = AABB(Vector3(-600, -10, -600), Vector3(1300, 40, 1200))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _hierba() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 13:
		var o := Vector3(rng.randf_range(-0.10, 0.10), 0, rng.randf_range(-0.10, 0.10))
		var g := rng.randf() * TAU
		var d := Vector3(cos(g), 0, sin(g))
		var l := Vector3(-d.z, 0, d.x) * rng.randf_range(0.0028, 0.0045)
		var al := rng.randf_range(0.035, 0.085)
		var dob := d * rng.randf_range(0.01, 0.055)
		var p := [o, o + dob * 0.35 + Vector3(0, al * 0.6, 0), o + dob + Vector3(0, al, 0)]
		st.set_normal(d)
		for v in [[p[0] - l, 0.0], [p[1] - l * 0.8, 0.6], [p[0] + l, 0.0], [p[0] + l, 0.0], [p[1] - l * 0.8, 0.6], [p[1] + l * 0.8, 0.6], [p[1] - l * 0.8, 0.6], [p[2], 1.0], [p[1] + l * 0.8, 0.6]]:
			st.set_normal(d)
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = 24000 if Graficos.es_app() or Graficos.es_pc() else 9000
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var m := ShaderMaterial.new()
	m.shader = load("res://demo/codigo/hierba.gdshader")
	m.set_shader_parameter("mascara", load("res://demo/datos/pasto_mascara.png"))
	m.set_shader_parameter("altura", _tex_altura)
	m.set_shader_parameter("donde_hojas", load("res://demo/datos/hojarasca_mascara.png"))
	m.set_shader_parameter("ruido", mats["_ruido"])
	m.set_shader_parameter("marco", marco)
	var n := MultiMeshInstance3D.new()
	n.name = "Hierba"
	n.multimesh = mm
	n.material_override = m
	n.custom_aabb = AABB(Vector3(-600, -10, -600), Vector3(1300, 40, 1200))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _nada() -> Material:
	if not mats.has("_nada"):
		var sh := Shader.new()
		sh.code = "shader_type spatial; void vertex() { VERTEX = vec3(0.0, -50.0, 0.0); }"
		mats["_nada"] = ShaderMaterial.new()
		mats["_nada"].shader = sh
	return mats["_nada"]

func _vestir(n: Node) -> void:
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var o: Material = n.mesh.surface_get_material(i)
			if o and o.resource_name == "pasto":
				# el pasto plano original se cambia por el terreno con relieve
				n.mesh.surface_set_material(i, _nada())
			elif o and mats.has(o.resource_name):
				n.mesh.surface_set_material(i, mats[o.resource_name])
		var nom := String(n.name)
		if nom.begins_with("sc"):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nom.begins_with("rc"):
			n.visibility_range_end = 170.0
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_vestir(c)

func _colision() -> void:
	var f := FileAccess.open("res://demo/datos/colision.bin", FileAccess.READ)
	var a := f.get_buffer(f.get_length()).to_float32_array()
	var v := PackedVector3Array()
	v.resize(a.size() / 3)
	for i in v.size():
		v[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(v)
	var b := StaticBody3D.new()
	b.name = "Colision"
	var c := CollisionShape3D.new()
	c.shape = s
	b.add_child(c)
	var p := CollisionShape3D.new()
	p.shape = WorldBoundaryShape3D.new()
	b.add_child(p)
	add_child(b)

func _mallas(ruta: String) -> Dictionary:
	var d := {}
	var e: Node = load(ruta).instantiate()
	_vestir(e)
	for c in e.find_children("*", "MeshInstance3D", true, false):
		d[String(c.name)] = c.mesh
	e.free()
	return d

func _grupo(malla: Mesh, ts: Array, desde: float, hasta: float, sombra: bool, extra := []) -> void:
	if ts.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not extra.is_empty()
	mm.use_colors = not extra.is_empty()
	mm.mesh = malla
	mm.instance_count = ts.size()
	# el grupo se centra para que el alcance visual se mida desde ahi
	var c := Vector3.ZERO
	for t in ts:
		c += t.origin
	c /= ts.size()
	for i in ts.size():
		var t: Transform3D = ts[i]
		t.origin -= c
		mm.set_instance_transform(i, t)
		if not extra.is_empty():
			mm.set_instance_custom_data(i, extra[i])
			mm.set_instance_color(i, Color.WHITE)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = c
	n.visibility_range_begin = desde
	n.visibility_range_end = hasta
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _arbol_hd(n: String) -> Mesh:
	var a: Mesh = load("res://demo/modelos/%s.res" % n)
	for i in a.get_surface_count():
		a.surface_set_material(i, mats[a.surface_get_name(i)])
	return a

func _arboles() -> void:
	var m := _mallas("res://demo/modelos/objetos.glb")
	for i in 3:
		for x in ["", "_lejos"]:
			m["arbol%d%s" % [i, x]] = _arbol_hd("arbol%d%s" % [i, x])
	var g := {}
	var tronco := StaticBody3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.35
	cil.height = 4.0
	for a in datos.arboles:
		var d: float = a[2]
		var alto: float = clampf(4.5 + d * 0.5, 5.0, 21.0)
		var anc: float = clampf(0.5 + d * 0.045, 0.6, 1.9)
		var b := Basis(Vector3.UP, a[4] * TAU).scaled(Vector3(anc, alto / 10.0, anc))
		var t := Transform3D(b, Vector3(a[0], altura(a[0], a[1]) - 0.05, a[1]))
		var v: int = int(a[4] * 97) % 3
		var k := [floori(a[0] / 62.0), floori(a[1] / 62.0), v]
		if not g.has(k):
			g[k] = [[], []]
		g[k][0].append(t)
		g[k][1].append(Color(float(a[3]) * 0.25, a[4], 0, 0))
		if Vector2(a[0], a[1]).length() < 480:
			var c := CollisionShape3D.new()
			c.shape = cil
			c.position = Vector3(a[0], 2, a[1])
			tronco.add_child(c)
	add_child(tronco)
	for k in g:
		_grupo(m["arbol%d" % k[2]], g[k][0], 0.0, 80.0, true, g[k][1])
		_grupo(m["arbol%d_lejos" % k[2]], g[k][0], 80.0, 420.0, false, g[k][1])
	var h := {}
	for a in ([] if Graficos.alto() else datos.hojas):
		var k := [floori(a[0] / 40.0), floori(a[1] / 40.0)]
		if not h.has(k):
			h[k] = [[], []]
		var s := 0.5 + 0.5 * fposmod(a[0] * 7.3, 1.0)
		h[k][0].append(Transform3D(Basis(Vector3.UP, a[0] * 5.0).scaled(Vector3(s, 1, s)), Vector3(a[0], altura(a[0], a[1]) + 0.075 + 0.03 * fposmod(a[1] * 3.1, 1.0), a[1])))
		h[k][1].append(Color(float(a[2]) * 0.25, 0.5, 1, 0))
	for k in h:
		_grupo(m["hoja_suelo"], h[k][0], 0.0, 70.0, false, h[k][1])

func _objetos() -> void:
	var m := _mallas("res://demo/modelos/objetos.glb")
	var g := {}
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	for tipo in datos.objetos:
		for o in datos.objetos[tipo]:
			var n: String = tipo
			if tipo == "silla":
				n += str(int(o[3]))
			var k := [n, floori(o[0] / 60.0), floori(o[1] / 60.0)]
			if not g.has(k):
				g[k] = []
			g[k].append(Transform3D(Basis(Vector3.UP, o[2]), Vector3(o[0], maxf(altura(o[0], o[1]), 0.05), o[1])))
			if tipo != "silla":
				var c := CollisionShape3D.new()
				var s := BoxShape3D.new()
				s.size = Vector3(0.3, 3, 0.3) if tipo == "farol" else Vector3(1.7, 0.9, 0.6)
				c.shape = s
				c.transform = Transform3D(Basis(Vector3.UP, o[2]), Vector3(o[0], s.size.y * 0.5, o[1]))
				cuerpo.add_child(c)
	for k in g:
		_grupo(m[k[0]], g[k], 0.0, 190.0 if k[0] == "farol" else 110.0, k[0] != "farol")

func carpa(i: int, pos: Vector3, giro: float) -> void:
	var m := _mallas("res://demo/modelos/objetos.glb")
	var n := MeshInstance3D.new()
	n.mesh = m["carpa%d" % (i % 2)]
	n.position = pos
	n.rotation.y = giro
	add_child(n)

func _luz() -> void:
	sol = DirectionalLight3D.new()
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 95.0
	sol.directional_shadow_split_1 = 0.25
	sol.shadow_bias = 0.06
	sol.shadow_normal_bias = 1.6
	sol.shadow_blur = 1.2
	add_child(sol)
	amb = WorldEnvironment.new()
	var e := Environment.new()
	cielo = ShaderMaterial.new()
	cielo.shader = load("res://demo/codigo/cielo.gdshader")
	cielo.set_shader_parameter("nubes", load(TEX + "cielo_dia.jpg"))
	cielo.set_shader_parameter("giro", 0.18)
	var s := Sky.new()
	s.sky_material = cielo
	s.radiance_size = Sky.RADIANCE_SIZE_64
	e.background_mode = Environment.BG_SKY
	e.sky = s
	# la luz ambiente sale del cielo: azul desde arriba, calida desde el suelo; se mezcla con un color por hora
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.55
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.fog_enabled = true
	# la niebla por profundidad tapa todo en WebGL; la exponencial se ve igual en los dos
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_density = 0.0024
	e.fog_sky_affect = 0.0
	e.fog_sun_scatter = 0.35
	amb.environment = e
	Graficos.ajustar_entorno(e, "exterior")
	Graficos.ajustar_sol(sol)
	add_child(amb)
	for i in 5:
		var o := OmniLight3D.new()
		o.light_color = Color(1, 0.76, 0.45)
		o.omni_range = 11.0
		o.omni_attenuation = 1.3
		o.light_energy = 0.0
		o.visible = false
		add_child(o)
		luces_farol.append(o)

## Claves de luz: hora, altura y rumbo del sol, color, energia, ambiente,
## energia ambiente, cielo alto, horizonte, niebla, encendido de ventanas
const CLAVES := [
	[6.5, 6.0, 100.0, "ff9a5c", 1.35, "8494cc", 0.55, "3f68b4", "ffb48a", "c99a7e", 0.5],
	[8.6, 24.0, 118.0, "ffd49c", 2.15, "8eb0ea", 0.6, "2a6ad2", "cde2f4", "b8a585", 0.0],
	[12.0, 40.0, 172.0, "fff4e2", 2.3, "93b6ee", 0.6, "1e60cc", "bcd8f4", "aea688", 0.0],
	[15.5, 24.0, 232.0, "ffd292", 2.2, "8cace8", 0.58, "2866c4", "e4dcc2", "bca283", 0.0],
	[17.4, 8.0, 252.0, "ffa860", 1.9, "98a2c4", 0.55, "3a66ac", "ffc592", "c98c66", 0.35],
	[18.6, 3.0, 262.0, "ff6a48", 0.7, "6a70bc", 0.36, "22387a", "e2766e", "6f5a80", 0.8],
	[20.5, 38.0, 150.0, "9db6ff", 0.18, "4258a6", 0.15, "0a1432", "24386e", "182448", 1.0],
	[24.0, 45.0, 170.0, "9db6ff", 0.15, "3a4e98", 0.13, "070e22", "1e2c58", "141d3c", 1.0]]

var _cae: GPUParticles3D

## Nieve, hojas y verdor de la fecha. Con {} regresa al otoño de la llegada.
func estacion(e: Dictionary, nevando := false) -> void:
	for k in ["nieve", "follaje", "verde", "hojarasca"]:
		RenderingServer.global_shader_parameter_set(k, float(e.get(k, 0.0 if k in ["nieve", "verde"] else 1.0)))
	if nevando and _cae == null:
		_cae = GPUParticles3D.new()
		_cae.amount = 2600
		_cae.lifetime = 7.0
		_cae.preprocess = 7.0
		_cae.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 24, 40))
		var p := ParticleProcessMaterial.new()
		p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(16, 0.5, 16)
		p.direction = Vector3(0.3, -1, 0.1)
		p.spread = 12.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 1.7
		p.gravity = Vector3.ZERO
		p.turbulence_enabled = true
		p.turbulence_noise_strength = 0.6
		p.scale_min = 0.6
		p.scale_max = 1.5
		_cae.process_material = p
		var q := QuadMesh.new()
		q.size = Vector2(0.022, 0.022)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_color = Color(0.95, 0.97, 1.0, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		q.material = m
		_cae.draw_pass_1 = q
		_cae.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cae)
	if _cae:
		_cae.emitting = nevando
		_cae.visible = nevando

func _process(_dt: float) -> void:
	if _cae and _cae.visible:
		var c := get_viewport().get_camera_3d()
		if c:
			_cae.global_position = c.global_position + Vector3(0, 6, 0)

func poner_hora(h: float) -> void:
	hora = h
	var i := 0
	while i < CLAVES.size() - 2 and h > CLAVES[i + 1][0]:
		i += 1
	var a: Array = CLAVES[i]
	var b: Array = CLAVES[i + 1]
	var t := clampf((h - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var c := func(k: int) -> Color: return Color(a[k]).lerp(Color(b[k]), t)
	var f := func(k: int) -> float: return lerpf(a[k], b[k], t)
	var alt := deg_to_rad(f.call(1))
	var rum := deg_to_rad(f.call(2))
	var hacia := Vector3(sin(rum) * cos(alt), sin(alt), -cos(rum) * cos(alt))
	sol.look_at_from_position(hacia * 100.0, Vector3.ZERO)
	sol.light_color = c.call(3)
	sol.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY if h > 18.8 or h < 6.0 else DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	sol.light_energy = f.call(4)
	var e := amb.environment
	e.ambient_light_color = c.call(5)
	e.ambient_light_energy = f.call(6)
	cielo.set_shader_parameter("alto", c.call(7))
	cielo.set_shader_parameter("horizonte", c.call(8))
	cielo.set_shader_parameter("suelo", c.call(9))
	cielo.set_shader_parameter("dia", clampf(f.call(4) / 1.6, 0.0, 1.0))
	e.fog_light_color = c.call(8).lerp(c.call(5), 0.35)
	var n: float = f.call(10)
	mats.fachadas.set_shader_parameter("noche", n)
	mats.luz.emission_energy_multiplier = n * 2.2
	for o in luces_farol:
		o.visible = n > 0.3
		o.light_energy = n * 2.4

## Solo los faroles mas cercanos al jugador tienen luz real
func seguir(p: Vector3) -> void:
	if luces_farol[0].visible == false:
		return
	var l: Array = datos.objetos.farol.duplicate()
	l.sort_custom(func(a, b): return Vector2(a[0] - p.x, a[1] - p.z).length_squared() < Vector2(b[0] - p.x, b[1] - p.z).length_squared())
	for i in luces_farol.size():
		luces_farol[i].position = Vector3(l[i][0], 3.6, l[i][1])

## Dentro de un edificio el campus se esconde y la luz ambiente es la del cuarto
func adentro(si: bool, color := "c9b9a4", energia := 0.55, sol_k := 1.0) -> void:
	for c in get_children():
		if c is Node3D and not c is DirectionalLight3D and not c is WorldEnvironment:
			c.visible = not si
	var e := amb.environment
	e.fog_enabled = not si
	if si:
		e.ambient_light_color = Color(color)
		e.ambient_light_energy = energia
		sol.light_energy *= sol_k
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if si else Environment.REFLECTION_SOURCE_SKY
	# adentro la luz es la del cuarto, no la del cielo
	e.ambient_light_sky_contribution = 0.0 if si else 0.55
	e.tonemap_exposure = 1.3 if si else 1.45
	if Graficos.es_pc():
		e.sdfgi_enabled = not si
		e.volumetric_fog_enabled = not si
	sol.directional_shadow_max_distance = 45.0 if si else 95.0
	if not si:
		poner_hora(hora)

## Un lugar abierto fuera del campus (rio, pista, estadio): sin edificios, pero con el sol y el cielo de verdad
func al_aire() -> void:
	var e := amb.environment
	e.fog_enabled = true
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.55
	e.tonemap_exposure = 1.45
	sol.directional_shadow_max_distance = 95.0
	poner_hora(hora)

## Un arbol aislado para lo que se ve por las ventanas
func arbol_de(padre: Node3D, p: Vector3, color: float, s := 1.0) -> void:
	if not mats.has("_m"):
		mats["_m"] = _mallas("res://demo/modelos/objetos.glb")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = _arbol_hd("arbol%d" % (int(color * 10) % 3))
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, color * 9.0).scaled(Vector3.ONE * s), Vector3.ZERO))
	mm.set_instance_custom_data(0, Color(color, 0.4, 0, 0))
	mm.set_instance_color(0, Color.WHITE)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.position = p
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(n)

## Baja un escalon si la computadora no alcanza. Devuelve verdadero si cambio algo.
var escala_extra := 1.0
func aligerar() -> bool:
	if int(Partida.cfg.calidad) > 0:
		Partida.cfg.calidad = int(Partida.cfg.calidad) - 1
	elif escala_extra > 0.75:
		escala_extra = 0.75
	else:
		return false
	poner_calidad()
	return true

func poner_calidad() -> void:
	var c: int = int(Partida.cfg.calidad)
	var v := get_viewport()
	Graficos.escala(v, c, escala_extra)
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][c]
	sol.shadow_enabled = c > 0
	# el brillo alrededor de las luces cuesta varias pasadas: fuera en calidad baja
	amb.environment.glow_enabled = c > 0
	RenderingServer.directional_shadow_atlas_set_size(2048 if c < 2 else 4096, true)
