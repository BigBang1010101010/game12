extends Node
class_name Jugo
## Respuesta al tocar: sonido, sacudida de cámara, congelar un instante, partículas y vibración.
## La dosis es media a propósito: en un estudio con 3,018 personas (Kao 2020), nada o demasiado empeoró el juego.

static var yo: Jugo
var son: Sonido
var _golpe := 0.0
var _fase := 0.0
var _cam: Camera3D
var _congela := 0
var _racha := {}

static func crear(padre: Node, s: Sonido) -> Jugo:
	yo = Jugo.new()
	yo.son = s
	yo.name = "Jugo"
	yo.process_mode = Node.PROCESS_MODE_ALWAYS
	padre.add_child(yo)
	return yo

static func toca(n: String, db := 0.0, tono := 1.0) -> void:
	if yo and yo.son:
		yo.son.toca(n, db, tono)

## Mismo sonido, un escalón más arriba cada vez que sigue la racha
static func racha(clave: String, n: String, db := -6.0, tope := 12, seg := 6.0) -> int:
	if yo == null:
		return 0
	var ahora := Time.get_ticks_msec() * 0.001 * Engine.time_scale
	var r: Array = yo._racha.get(clave, [0, -99.0])
	r[0] = r[0] + 1 if ahora - r[1] < seg else 1
	r[1] = ahora
	yo._racha[clave] = r
	const ESC := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28]
	toca(n, db, pow(2.0, ESC[mini(r[0] - 1, tope)] / 12.0 * 0.5))
	return r[0]

static func vibra(ms := 20) -> void:
	if OS.has_feature("web"):
		if OS.has_feature("web_android"):
			JavaScriptBridge.eval("navigator.vibrate&&navigator.vibrate(%d)" % ms)
	elif OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

static func sacude(k := 0.3) -> void:
	if yo:
		yo._golpe = minf(yo._golpe + k, 1.0)

## Se detiene un instante (en segundos de reloj): el golpe se siente
static func congela(seg := 0.06) -> void:
	if yo == null or DisplayServer.get_name() == "headless" or OS.has_environment("AUTO"):
		return
	yo._congela += 1
	var mio := yo._congela
	Engine.time_scale = 0.05
	await yo.get_tree().create_timer(seg, true, false, true).timeout
	if mio == yo._congela:
		Engine.time_scale = 1.0

static func lento(k: float, seg: float) -> void:
	if yo == null or OS.has_environment("AUTO"):
		return
	yo._congela += 1
	var mio := yo._congela
	Engine.time_scale = k
	await yo.get_tree().create_timer(seg, true, false, true).timeout
	if mio == yo._congela:
		Engine.time_scale = 1.0

func _process(dt: float) -> void:
	_golpe = move_toward(_golpe, 0.0, dt * 2.4)
	_fase += dt
	var c := get_viewport().get_camera_3d()
	if _cam and is_instance_valid(_cam) and _cam != c:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0
	_cam = c
	if c and (_golpe > 0.001 or c.has_meta("sacudida")):
		var k := _golpe * _golpe * 0.16
		c.h_offset = sin(_fase * 71.0) * k
		c.v_offset = sin(_fase * 83.0 + 1.3) * k
		if _golpe > 0.001:
			c.set_meta("sacudida", 1)
		else:
			c.h_offset = 0.0
			c.v_offset = 0.0
			c.remove_meta("sacudida")

# ---------------------------------------------------------------- partículas

static var _mats := {}
static func _mat(que: String) -> Material:
	if _mats.has(que):
		return _mats[que]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if que in ["chispa", "papelito"] else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	if que == "hoja":
		m.albedo_texture = load(Arte.textura("hojas_sueltas.png", "texturas_hd"))
		m.uv1_scale = Vector3(0.24, 1, 1)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
	_mats[que] = m
	return m

## Estallido de pedacitos: "hoja", "papelito", "chispa", "polvo"
static func estalla(padre: Node, p: Vector3, que := "papelito", n := 26, fuerza := 3.0, colores := []) -> void:
	var g := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = {"hoja": Vector2(0.19, 0.19), "papelito": Vector2(0.05, 0.08), "chispa": Vector2(0.03, 0.03), "polvo": Vector2(0.05, 0.05)}.get(que, Vector2(0.06, 0.06))
	q.material = _mat(que)
	g.mesh = q
	g.amount = n
	g.lifetime = 1.5 if que != "chispa" else 0.6
	g.one_shot = true
	g.explosiveness = 0.94
	g.direction = Vector3.UP
	g.spread = 62.0
	g.initial_velocity_min = fuerza * 0.45
	g.initial_velocity_max = fuerza
	g.gravity = Vector3(0, -5.2 if que != "chispa" else -7.0, 0)
	g.damping_min = 0.8
	g.damping_max = 2.2
	g.angular_velocity_min = -420
	g.angular_velocity_max = 420
	g.angle_min = 0
	g.angle_max = 360
	g.scale_amount_min = 0.7
	g.scale_amount_max = 1.35
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	g.emission_sphere_radius = 0.35 if que == "hoja" else 0.08
	var gr := Gradient.new()
	var cs: Array = colores if not colores.is_empty() else {"hoja": ["ffffff", "ffd9b0", "ffc27a", "d8a27a"], "papelito": ["ffd66b", "e2603f", "37a3b3", "b878dc", "fdf8ec"], "chispa": ["fff0b8", "ffc45a"], "polvo": ["cbbfa6", "a89b84"]}[que]
	gr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gr.offsets = PackedFloat32Array(range(cs.size()).map(func(i): return float(i) / cs.size()))
	gr.colors = PackedColorArray(cs.map(func(x): return Color(x)))
	g.color_initial_ramp = gr
	var cu := Curve.new()
	cu.add_point(Vector2(0, 1))
	cu.add_point(Vector2(0.7, 1))
	cu.add_point(Vector2(1, 0))
	g.scale_amount_curve = cu
	padre.add_child(g)
	g.global_position = p
	g.emitting = true
	g.finished.connect(g.queue_free)
	if DisplayServer.get_name() == "headless":
		g.queue_free()
