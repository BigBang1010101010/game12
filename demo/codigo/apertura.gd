extends Node
## Antes de Harvard: el texto en negro, el vientre, elegir a tus padres, la sala de tu casa
## a los tres años y la universidad. Cada parte vive en su propio mundo 3D (un SubViewport).

const PADRES := "res://demo/datos/padres.json"
const NOMBRES := {
	"mexico": [["Mateo", "Santiago", "Emiliano", "Diego"], ["Valeria", "Ximena", "Regina", "Camila"]],
	"colombia": [["Samuel", "Juan José", "Matías", "Tomás"], ["Mariana", "Isabella", "Salomé", "Luciana"]],
	"brasil": [["Gabriel", "Arthur", "Heitor", "Davi"], ["Helena", "Alice", "Laura", "Manuela"]],
	"nigeria": [["Chidi", "Tobi", "Emeka", "Ifeanyi"], ["Amara", "Zainab", "Chiamaka", "Adaora"]],
	"india": [["Aarav", "Vihaan", "Arjun", "Kabir"], ["Ananya", "Diya", "Aadhya", "Meera"]],
	"corea": [["Ji-ho", "Min-jun", "Seo-jun", "Do-yun"], ["Seo-yeon", "Ha-eun", "Ji-woo", "Su-ah"]],
	"egipto": [["Omar", "Youssef", "Karim", "Adam"], ["Malak", "Farida", "Salma", "Laila"]],
	"eeuu": [["Ethan", "Noah", "Caleb", "Owen"], ["Emma", "Ava", "Nora", "Grace"]]}
const LUGAR := {"mexico": "México", "colombia": "Colombia", "brasil": "Brasil", "nigeria": "Nigeria", "india": "India", "corea": "Corea del Sur", "egipto": "Egipto", "eeuu": "Estados Unidos"}
const UNIS := [
	["Harvard University", "Cambridge, Massachusetts", 1636, "a51c30", true],
	["Yale University", "New Haven, Connecticut", 1701, "00356b", false],
	["Penn · Wharton", "Filadelfia, Pensilvania", 1740, "011f5b", false],
	["Princeton University", "Princeton, Nueva Jersey", 1746, "e77500", false],
	["Columbia University", "Nueva York, Nueva York", 1754, "1d4f91", false],
	["Brown University", "Providence, Rhode Island", 1764, "4e3629", false],
	["Dartmouth College", "Hanover, Nuevo Hampshire", 1769, "00693e", false],
	["Cornell University", "Ithaca, Nueva York", 1865, "b31b1b", false]]
# donde quedan los juguetes en la sala (metros, el piso es y=0)
const JUGUETES := {
	"Cohete": [Vector3(-0.62, 0.012, -0.32), 20.0, "Un cohete de madera", "cohetes"],
	"Maletin": [Vector3(0.22, 0.012, -0.5), -25.0, "Un maletín de doctor", "medicina"],
	"Balanza": [Vector3(-0.12, 0.012, -1.05), 10.0, "Una balanza dorada y un mazo", "derecho"],
	"Mazo": [Vector3(0.14, 0.012, -0.98), -30.0, "", "derecho"],
	"Pato": [Vector3(0.82, 0.012, -0.78), 140.0, "Un pato de hule", ""],
	"Cubos": [Vector3(-0.95, 0.012, 0.22), 0.0, "Unos cubos", ""],
	"Pelota": [Vector3(-0.22, 0.012, 0.48), 0.0, "Una pelota", ""]}
const NADA := {"Pato": "Lo aprietas. No dice nada que no hayas oído.", "Cubos": "Los tumbas. Los vuelves a tumbar.", "Pelota": "Rueda lejos. No la sigues."}
const DESPUES := {
	"cohetes": "Ese cohete nunca volvió a quedarse en el piso.",
	"medicina": "Desde entonces, a todos les escuchabas el corazón. Hasta a la planta.",
	"derecho": "Desde entonces, en tu casa nada se repartía sin que tú lo pesaras primero."}

var d: Director
var ui: Interfaz
var capa: CanvasLayer
var vista: SubViewport
var pantalla: TextureRect
var post: ShaderMaterial
var mundo: Node3D
var cam: Camera3D
var hud: Control
var datos: Dictionary
var madre := 0
var padre := 0
var genero := "azar"
var crece := "madre"
var nombre := ""
var auto := false
# vientre
var bebe: MeshInstance3D
var piel: ShaderMaterial
var pared: ShaderMaterial
var luz_v: OmniLight3D
var _latido_t := 0.0
var _orbita := 0.0
var _vivo := true
# infancia
var juguetes := {}
var _mira := Vector2.ZERO
var _raton := Vector2(640, 360)
var _sobre := ""
var _elegido := ""
var _pista: Label
var _gateo := false
signal _toco(n: String)

func abrir(dir: Director) -> void:
	d = dir
	ui = d.ui
	d.add_child(self)
	auto = OS.has_environment("AUTO")
	datos = Mundo.leer_json(PADRES)
	get_viewport().disable_3d = true
	ui.hud(false)
	d.j.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	capa = CanvasLayer.new()
	capa.layer = 1
	add_child(capa)
	pantalla = TextureRect.new()
	pantalla.set_anchors_preset(Control.PRESET_FULL_RECT)
	pantalla.stretch_mode = TextureRect.STRETCH_SCALE
	pantalla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = load("res://demo/codigo/sueno.gdshader")
	pantalla.material = post
	var negro := ColorRect.new()
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	negro.color = Color.BLACK
	negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(negro)
	capa.add_child(pantalla)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.theme = ui.tema
	capa.add_child(hud)
	ui.fundido(0.0, 0.0)
	var salto := OS.get_environment("APERTURA") if OS.has_environment("APERTURA") else ""
	if salto == "vientre":
		auto = true
		await _vientre_y_texto()
		pantalla.modulate = Color.WHITE
		await _espera(2.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/vientre.jpg")
		get_tree().quit()
		return
	if salto == "texto":
		_vientre_y_texto()
		for k in [5.5, 14.0]:
			await _espera(k if k < 6 else k - 5.5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/texto_%d.jpg" % int(k))
		get_tree().quit()
		return
	if salto == "padres":
		auto = true
		await _vientre_y_texto()
		auto = false
		pantalla.modulate = Color.WHITE
		_elegir_padres()
		await _espera(3.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/padres.jpg")
		get_tree().quit()
		return
	if salto == "infancia":
		_padres_al_azar()
		if OS.has_environment("SALA"):
			auto = false
			_infancia()
			for k in 3:
				await _espera(5.0 if k == 0 else 2.5)
				_raton = [Vector2(640, 360), Vector2(300, 420), Vector2(1000, 330)][k]
				await _espera(1.5)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("/tmp/sala_%d.jpg" % k)
			get_tree().quit()
			return
		await _infancia()
	elif salto == "uni":
		_padres_al_azar()
		Partida.v.historia = "cohetes"
		await _universidad()
	else:
		await _vientre_y_texto()
		await _elegir_padres()
		await _nacer()
		await _infancia()
		await _universidad()

func _process(dt: float) -> void:
	if post:
		post.set_shader_parameter("tiempo_grano", fmod(Time.get_ticks_msec() * 0.001, 100.0))
	if bebe and is_instance_valid(bebe):
		_latido_t += dt
		var f := fmod(_latido_t, 0.8) / 0.8
		var p := exp(-pow((f - 0.04) * 22.0, 2.0)) + 0.6 * exp(-pow((f - 0.34) * 22.0, 2.0))
		pared.set_shader_parameter("pulso", p)
		luz_v.light_energy = 2.4 + 0.5 * p
		_orbita += dt * 0.05
		var r := 0.62 - 0.07 * sin(_orbita * 0.7)
		cam.look_at_from_position(Vector3(sin(_orbita) * r, 0.1 + 0.08 * sin(_orbita * 1.3), cos(_orbita) * r), Vector3(0, 0.02, 0))
		bebe.rotation.y = 0.25 * sin(_latido_t * 0.11)
		var k := bebe.find_blend_shape_by_name("mueve")
		if k >= 0:
			bebe.set_blend_shape_value(k, clampf(sin(_latido_t * 0.37) * 1.6 - 0.9, 0.0, 1.0))
	if _gateo == false and mundo and juguetes.size() > 0 and cam and _elegido == "":
		_mira = _mira.lerp((_raton / Vector2(1280, 720) - Vector2(0.5, 0.5)) * Vector2(-0.8, -0.45), minf(dt * 2.0, 1.0))
		var t := Time.get_ticks_msec() * 0.001
		var o := Vector3(0.05 * sin(t * 0.5), 0.62 + 0.012 * sin(t * 1.3), 1.75)
		var adelante := Vector3(0, -0.22, -1).rotated(Vector3.UP, _mira.x).normalized()
		adelante.y += _mira.y
		cam.look_at_from_position(o, o + adelante)
		_marca_sobre()

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_raton = ev.position
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_raton = ev.position
		if _sobre != "" and _elegido == "" and not _gateo:
			_toco.emit(_sobre)
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
		_avanza.emit()
	if ev is InputEventMouseButton and ev.pressed:
		_avanza.emit()

signal _avanza

# ------------------------------------------------------------------ mundos

func _nuevo_mundo(env: Environment) -> void:
	if vista:
		vista.queue_free()
	vista = SubViewport.new()
	vista.size = Vector2i(1280, 720)
	vista.own_world_3d = true
	vista.msaa_3d = Viewport.MSAA_2X
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	mundo = Node3D.new()
	vista.add_child(mundo)
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	cam = Camera3D.new()
	cam.near = 0.02
	cam.far = 80.0
	mundo.add_child(cam)
	cam.current = true
	pantalla.texture = vista.get_texture()

func _ruido(f: float, tipo := FastNoiseLite.TYPE_SIMPLEX_SMOOTH, oct := 4) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = tipo
	n.frequency = f
	n.fractal_octaves = oct
	n.seed = randi() % 1000
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	t.generate_mipmaps = true
	return t

func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout

## Espera un clic o una tecla, o el tiempo dado si nadie toca nada
func _o_clic(s: float) -> void:
	var listo := [false]
	var f := func(): listo[0] = true
	_avanza.connect(f)
	var t := 0.0
	while not listo[0] and t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
	_avanza.disconnect(f)

# ------------------------------------------------------------------ 1. negro y vientre

func _vientre_y_texto() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.005, 0.004)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.16, 0.12)
	env.ambient_light_energy = 0.22
	env.fog_enabled = true
	env.fog_light_color = Color(0.35, 0.05, 0.03)
	env.fog_density = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.15
	_nuevo_mundo(env)
	post.set_shader_parameter("sueno", 0.8)
	post.set_shader_parameter("vineta", 0.75)
	post.set_shader_parameter("calor", Color(1.0, 0.9, 0.86))
	# la pared
	var esf := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.3
	sm.height = 2.3
	sm.radial_segments = 64
	sm.rings = 32
	esf.mesh = sm
	pared = ShaderMaterial.new()
	pared.shader = load("res://demo/codigo/vientre.gdshader")
	pared.set_shader_parameter("ruido", _ruido(0.012))
	pared.set_shader_parameter("venas", _ruido(0.006, FastNoiseLite.TYPE_PERLIN, 3))
	esf.material_override = pared
	mundo.add_child(esf)
	# el bebe
	var b: Node3D = load("res://demo/apertura/bebe.glb").instantiate()
	mundo.add_child(b)
	bebe = b.find_children("*", "MeshInstance3D", true, false)[0]
	piel = ShaderMaterial.new()
	piel.shader = load("res://demo/codigo/piel_bebe.gdshader")
	bebe.material_override = piel
	b.rotation.x = -0.25
	_cordon()
	# la luz de afuera que atraviesa todo, y un poco de rojo que rebota
	luz_v = OmniLight3D.new()
	luz_v.position = Vector3(0.35, 0.9, -0.45)
	luz_v.light_color = Color(1.0, 0.62, 0.38)
	luz_v.omni_range = 3.0
	luz_v.shadow_enabled = true
	mundo.add_child(luz_v)
	var l2 := OmniLight3D.new()
	l2.position = Vector3(-0.5, -0.4, 0.6)
	l2.light_color = Color(0.9, 0.25, 0.2)
	l2.light_energy = 0.5
	l2.omni_range = 2.0
	mundo.add_child(l2)
	var l3 := OmniLight3D.new()
	l3.position = Vector3(-0.25, 0.35, -0.55)
	l3.light_color = Color(1.0, 0.75, 0.65)
	l3.light_energy = 1.4
	l3.omni_range = 1.2
	mundo.add_child(l3)
	pared.set_shader_parameter("hacia_luz", luz_v.position)
	_motas()
	madre = 0
	padre = 0
	_mezcla()
	# primero el negro, con el corazon de fondo
	pantalla.modulate = Color(1, 1, 1, 0)
	ui.fundido(0.0, 0.0)
	d.son.musica("")
	d.son.ambientes({"latido": -12.0, "vientre": -16.0}, 3.0)
	var bloques := [
		["Todas las grandes mentes empezaron aquí.", "Las brillantes, las ambiciosas, las visionarias.", "Y también las comunes que un día hicieron algo extraordinario."],
		["Empezaron en un vientre, mientras sus átomos se volvían neuronas", "y sus neuronas, una mente."],
		["Nadie elige dónde nace."],
		["Tú sí puedes elegir dónde terminas."],
		["Y muchas grandes mentes terminan encontrándose en un mismo lugar."]]
	var salto := ui.etiqueta("Clic o espacio para seguir", 16, Color(1, 1, 1, 0.28), true)
	salto.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	salto.position.y -= 40
	hud.add_child(salto)
	for i in bloques.size():
		if i == 1:
			create_tween().tween_property(pantalla, "modulate:a", 1.0, 6.0)
		await _bloque(bloques[i], 20.0 if not auto else 0.6, i >= 1)
	salto.queue_free()

func _bloque(lineas: Array, max_t: float, abajo := false) -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_END if abajo else BoxContainer.ALIGNMENT_CENTER
	if abajo:
		v.offset_bottom = -96
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(v)
	for i in lineas.size():
		var l := ui.etiqueta(lineas[i], 40 if lineas.size() > 1 else 48, Interfaz.CREMA, true)
		ui._sombra(l)
		l.modulate.a = 0.0
		v.add_child(l)
		var w := create_tween()
		w.tween_property(l, "modulate:a", 1.0, 1.6 if not auto else 0.2)
		await _o_clic(2.2 if not auto else 0.25)
		l.modulate.a = 1.0
	await _o_clic(max_t * 0.25)
	var w2 := create_tween()
	w2.tween_property(v, "modulate:a", 0.0, 1.0 if not auto else 0.2)
	await w2.finished
	v.queue_free()

func _cordon() -> void:
	var c := Curve3D.new()
	for p in [Vector3(0.0, -0.07, 0.05), Vector3(0.06, -0.16, 0.14), Vector3(0.32, -0.08, 0.1), Vector3(0.5, 0.1, -0.2), Vector3(0.7, 0.35, -0.55), Vector3(0.9, 0.55, -0.7)]:
		c.add_point(p)
	for i in c.point_count:
		var a := c.get_point_position(maxi(i - 1, 0))
		var b := c.get_point_position(mini(i + 1, c.point_count - 1))
		c.set_point_in(i, (a - b) * 0.25)
		c.set_point_out(i, (b - a) * 0.25)
	var pts := c.tessellate(5, 3)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var lado := Vector3.UP
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := t.cross(lado).normalized()
		var y := x.cross(t).normalized()
		var r := 0.017 * (1.0 - 0.2 * float(i) / pts.size())
		for k in n + 1:
			var a := TAU * k / n
			var nn := (x * cos(a) + y * sin(a))
			st.set_normal(nn)
			st.set_uv(Vector2(float(k) / n, float(i) * 0.2))
			st.add_vertex(pts[i] + nn * r)
	for i in pts.size() - 1:
		for k in n:
			var a := i * (n + 1) + k
			var b := a + n + 1
			st.add_index(a); st.add_index(b); st.add_index(a + 1)
			st.add_index(a + 1); st.add_index(b); st.add_index(b + 1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nvoid fragment(){ float s = sin(UV.x*6.2832*3.0 + UV.y*9.0); ALBEDO = mix(vec3(0.62,0.42,0.48), vec3(0.42,0.12,0.16), smoothstep(-0.2,0.6,s)); ROUGHNESS = 0.3; SPECULAR = 0.6; float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0); EMISSION = vec3(0.4,0.08,0.06)*rim; }"
	mi.material_override = m
	mundo.add_child(mi)

func _motas() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.9
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.005
	p.initial_velocity_max = 0.02
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _punto()
	m.albedo_color = Color(1.0, 0.6, 0.45, 0.5)
	q.material = m
	p.mesh = q
	mundo.add_child(p)

func _punto() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t

# ------------------------------------------------------------------ 2. elegir a tus padres

func _m() -> Dictionary:
	return datos.madres[madre]

func _p() -> Dictionary:
	return datos.padres[padre]

func _raza() -> Array:
	var a: Array = _m().raza
	var b: Array = _p().raza
	return [(a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5, (a[2] + b[2]) * 0.5]

func _melanina() -> float:
	return (float(_m().piel) + float(_p().piel)) * 0.5

func _mezcla() -> void:
	if not bebe:
		return
	var r := _raza()
	for i in 3:
		var k := bebe.find_blend_shape_by_name(["asiatico", "caucasico", "africano"][i])
		if k >= 0:
			create_tween().tween_method(func(x: float): bebe.set_blend_shape_value(k, x), bebe.get_blend_shape_value(k), float(r[i]), 1.2)
	create_tween().tween_method(func(x: float): piel.set_shader_parameter("melanina", x), float(piel.get_shader_parameter("melanina") if piel.get_shader_parameter("melanina") != null else 0.4), _melanina(), 1.2)

func _pais() -> String:
	return String(_m().pais if crece == "madre" else _p().pais)

func _padres_al_azar() -> void:
	madre = randi() % datos.madres.size()
	padre = randi() % datos.padres.size()
	genero = ["m", "f"][randi() % 2]
	crece = ["madre", "padre"][randi() % 2]
	nombre = _nombre_sugerido()
	_guardar_eleccion()

func _nombre_sugerido() -> String:
	var g := genero if genero != "azar" else "m"
	var l: Array = NOMBRES.get(_pais(), NOMBRES.mexico)[0 if g == "m" else 1]
	return l[randi() % l.size()]

func _polaroid(quien: String) -> Dictionary:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", Interfaz.caja(Color("f7f1e4"), 3, Color.TRANSPARENT, 0, 12))
	caja.custom_minimum_size = Vector2(250, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	caja.add_child(v)
	var foto := TextureRect.new()
	foto.custom_minimum_size = Vector2(226, 282)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	v.add_child(foto)
	var n := ui.etiqueta("", 24, Interfaz.TINTA, true)
	v.add_child(n)
	var lugar := ui.etiqueta("", 16, Color("6b5138"), true)
	v.add_child(lugar)
	var flechas := HBoxContainer.new()
	flechas.alignment = BoxContainer.ALIGNMENT_CENTER
	flechas.add_theme_constant_override("separation", 10)
	var ant := ui.boton("‹", func(): _cambia(quien, -1), 26)
	var sig := ui.boton("›", func(): _cambia(quien, 1), 26)
	ant.name = "ant_" + quien
	sig.name = "sig_" + quien
	flechas.add_child(ant)
	flechas.add_child(ui.etiqueta("Mamá" if quien == "madre" else "Papá", 22, Interfaz.VINO, true))
	flechas.add_child(sig)
	v.add_child(flechas)
	var texto := ui.etiqueta("", 18, Interfaz.CREMA)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(290, 0)
	ui._sombra(texto)
	return {"caja": caja, "foto": foto, "n": n, "lugar": lugar, "texto": texto}

var _tarj := {}
var _chips := {}
var _nombre_le: LineEdit

func _pinta() -> void:
	for quien in ["madre", "padre"]:
		var p: Dictionary = _m() if quien == "madre" else _p()
		var t: Dictionary = _tarj[quien]
		t.foto.texture = load("res://demo/apertura/padres/%s.jpg" % p.id)
		t.n.text = "%s, %d" % [p.nombre, int(p.edad)]
		t.lugar.text = "%s, %s" % [p.ciudad, LUGAR.get(p.pais, p.pais)]
		t.texto.text = p.texto
	for k in _chips:
		var b: Button = _chips[k]
		var on: bool = (k == "g_" + genero) or (k == "c_" + crece)
		b.add_theme_color_override("font_color", Interfaz.LATON if on else Interfaz.CREMA)
		b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231e6") if on else Color("2c1f1bcc"), 8, Interfaz.LATON if on else Color("6b5138"), 1, 14))
	_chips.c_madre.text = "Crecer en " + LUGAR.get(_m().pais, "")
	_chips.c_padre.text = "Crecer en " + LUGAR.get(_p().pais, "")
	_chips.c_padre.visible = _p().pais != _m().pais
	if _m().pais == _p().pais:
		crece = "madre"
	_mezcla()

func _cambia(quien: String, k: int) -> void:
	if quien == "madre":
		madre = posmod(madre + k, datos.madres.size())
	else:
		padre = posmod(padre + k, datos.padres.size())
	var t: Dictionary = _tarj[quien]
	t.caja.pivot_offset = t.caja.size * 0.5
	var w := create_tween()
	w.tween_property(t.caja, "rotation", deg_to_rad(randf_range(-3.0, 3.0)), 0.25).set_trans(Tween.TRANS_BACK)
	_pinta()

func _elegir_padres() -> void:
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(r)
	r.modulate.a = 0.0
	var tit := ui.etiqueta("Elige a tus padres", 46, Interfaz.CREMA, true)
	ui._sombra(tit)
	tit.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tit.position.y = 22
	r.add_child(tit)
	var sub := ui.etiqueta("Nadie elige. Aquí, solo esta vez, tú sí.", 20, Interfaz.LATON, true)
	ui._sombra(sub)
	sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sub.position.y = 82
	r.add_child(sub)
	for quien in ["madre", "padre"]:
		var t := _polaroid(quien)
		_tarj[quien] = t
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 12)
		col.position = Vector2(46 if quien == "madre" else 1280 - 46 - 296, 118)
		col.add_child(t.caja)
		col.add_child(t.texto)
		r.add_child(col)
		t.caja.rotation = deg_to_rad(-2.0 if quien == "madre" else 2.0)
	# abajo: quien vas a ser
	var abajo := PanelContainer.new()
	abajo.position = Vector2(370, 470)
	abajo.custom_minimum_size = Vector2(540, 0)
	r.add_child(abajo)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	abajo.add_child(v)
	var h1 := HBoxContainer.new()
	h1.add_theme_constant_override("separation", 8)
	h1.alignment = BoxContainer.ALIGNMENT_CENTER
	for g in [["m", "Niño"], ["f", "Niña"], ["azar", "Que decida la vida"]]:
		var b := ui.boton(g[1], func():
			genero = g[0]
			_pinta(), 19)
		_chips["g_" + g[0]] = b
		h1.add_child(b)
	v.add_child(h1)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	h2.alignment = BoxContainer.ALIGNMENT_CENTER
	for c in ["madre", "padre"]:
		var b := ui.boton("", func():
			crece = c
			_pinta(), 19)
		_chips["c_" + c] = b
		h2.add_child(b)
	v.add_child(h2)
	var h3 := HBoxContainer.new()
	h3.add_theme_constant_override("separation", 8)
	_nombre_le = LineEdit.new()
	_nombre_le.name = "NombreBebe"
	_nombre_le.placeholder_text = "¿Cómo te vas a llamar?"
	_nombre_le.max_length = 18
	_nombre_le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre_le.add_theme_font_size_override("font_size", 20)
	h3.add_child(_nombre_le)
	h3.add_child(ui.boton("Sugerir", func(): _nombre_le.text = _nombre_sugerido(), 18))
	v.add_child(h3)
	var h4 := HBoxContainer.new()
	h4.add_theme_constant_override("separation", 10)
	h4.alignment = BoxContainer.ALIGNMENT_CENTER
	h4.add_child(ui.boton("Como en la vida real: al azar", func():
		madre = randi() % datos.madres.size()
		padre = randi() % datos.padres.size()
		genero = "azar"
		crece = ["madre", "padre"][randi() % 2]
		_nombre_le.text = ""
		_cambia("madre", 0)
		_cambia("padre", 0), 18))
	var nacer := ui.boton("Nacer", func(): _avanza_padres.emit(), 24)
	nacer.name = "Nacer"
	nacer.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.LATON, 1, 22))
	h4.add_child(nacer)
	v.add_child(h4)
	_pinta()
	create_tween().tween_property(r, "modulate:a", 1.0, 1.2)
	if auto:
		_auto_padres.call_deferred()
	await _avanza_padres
	if genero == "azar":
		genero = ["m", "f"][randi() % 2]
	nombre = _nombre_le.text.strip_edges()
	if nombre == "":
		nombre = _nombre_sugerido()
	_guardar_eleccion()
	var w := create_tween()
	w.tween_property(r, "modulate:a", 0.0, 0.8)
	await w.finished
	r.queue_free()
signal _avanza_padres

func _auto_padres() -> void:
	var cfg := OS.get_environment("AUTO").split(",")
	await _espera(1.0)
	for i in datos.madres.size():
		if datos.madres[i].pais == cfg[1]:
			madre = i
	for i in datos.padres.size():
		if datos.padres[i].pais == cfg[1]:
			padre = i
	genero = "m"
	_pinta()
	_nombre_le.text = cfg[2]
	_foto_robot("padres")
	await _espera(1.5)
	_avanza_padres.emit()

func _foto_robot(n: String) -> void:
	for x in d.get_children():
		if x.get_script() and "robot" in x.get_script().resource_path:
			x.foto(n)

func _guardar_eleccion() -> void:
	var r := _raza()
	var m := _melanina()
	Partida.v.genero = genero if genero != "azar" else "m"
	Partida.v.nombre = nombre
	Partida.v.pais = _pais()
	Partida.v.madre = _m().id
	Partida.v.padre = _p().id
	Partida.v.raza = r
	Partida.v.melanina = m
	var g := "jm" if Partida.v.genero == "m" else "jf"
	Partida.v.cuerpo = g + ("4" if float(r[0]) > 0.5 else ("3" if m > 0.72 else ("2" if m > 0.3 else "1")))
	Partida.v.tinte = ["8c1f2f", "33415c", "4c5a42", "c08a35", "8f8a80", "a9603a"][randi() % 6]

func _nacer() -> void:
	var w := create_tween()
	w.tween_method(func(x: float):
		_latido_t += x * 0.02
		pared.set_shader_parameter("claro", x * x)
		piel.set_shader_parameter("claro", x * x * 0.8)
		post.set_shader_parameter("blanco", clampf(x * 1.4 - 0.4, 0.0, 1.0)), 0.0, 1.0, 4.0 if not auto else 1.0)
	d.son.toca("destello", -10)
	await w.finished
	d.son.ambientes({}, 2.0)
	var l := ui.etiqueta(nombre, 64, Interfaz.TINTA, true)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	hud.add_child(l)
	var p: Dictionary = _m() if crece == "madre" else _p()
	var l2 := ui.etiqueta("%s, %s" % [p.ciudad, LUGAR.get(p.pais, "")], 24, Color("6b5138"), true)
	l2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l2.position.y += 62
	l2.modulate.a = 0.0
	hud.add_child(l2)
	var w2 := create_tween()
	w2.tween_property(l, "modulate:a", 1.0, 1.2)
	w2.tween_property(l2, "modulate:a", 1.0, 0.8)
	await w2.finished
	await _o_clic(3.0 if not auto else 0.3)
	bebe = null
	var w3 := create_tween()
	w3.tween_property(post, "shader_parameter/blanco", 1.0, 0.1)
	w3.parallel().tween_property(l, "modulate:a", 0.0, 1.0)
	w3.parallel().tween_property(l2, "modulate:a", 0.0, 1.0)
	w3.tween_property(pantalla, "modulate", Color(0, 0, 0, 1), 1.0)
	await w3.finished
	l.queue_free()
	l2.queue_free()

# ------------------------------------------------------------------ 3. la sala, a los tres años

func _infancia() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.86, 0.72)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.9
	_nuevo_mundo(env)
	cam.fov = 62.0
	post.set_shader_parameter("sueno", 0.85)
	post.set_shader_parameter("vineta", 0.5)
	post.set_shader_parameter("calor", Color(1.06, 0.98, 0.86))
	post.set_shader_parameter("contraste", 1.18)
	post.set_shader_parameter("blanco", 0.0)
	var casa: Node3D = load("res://demo/apertura/casa.glb").instantiate()
	mundo.add_child(casa)
	for mi in casa.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.get_active_material(s)
			if m is StandardMaterial3D:
				m = m.duplicate()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mi.set_surface_override_material(s, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_afuera()
	_retratos()
	# el sol de la tarde que entra por la ventana (el mismo con el que se horneo la sala)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.82, 0.62)
	sol.light_energy = 1.4
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 8.0
	sol.look_at_from_position(Vector3.ZERO, Vector3(0.42, -0.62, 1.0))
	mundo.add_child(sol)
	_rayos()
	var todos: Node3D = load("res://demo/apertura/juguetes.glb").instantiate()
	mundo.add_child(todos)
	for n in JUGUETES:
		var j: Node3D = todos.find_child(n, true, false)
		if j == null:
			continue
		var info: Array = JUGUETES[n]
		j.position = info[0]
		j.rotation.y = deg_to_rad(info[1])
		juguetes[n] = j
	# sin un cielo que reflejar, el metal se ve negro: se vuelve laton mate
	for mi in todos.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var mt = mi.mesh.surface_get_material(s)
			if mt is StandardMaterial3D and mt.metallic > 0.5:
				var c: StandardMaterial3D = mt.duplicate()
				c.metallic = 0.3
				c.roughness = 0.4
				mi.set_surface_override_material(s, c)
	var pel: Node3D = todos.find_child("Peluca", true, false)
	if pel:
		pel.visible = false
		juguetes["_peluca"] = pel
	pantalla.modulate = Color(0, 0, 0, 1)
	d.son.ambientes({"casa": -16.0, "aves_viento": -30.0}, 2.0)
	d.son.musica("cajita", -14.0, true, 0.5)
	_raton = Vector2(640, 360)
	var w := create_tween()
	w.tween_property(pantalla, "modulate", Color.WHITE, 2.5)
	await _titulo_suave("Tres años después.")
	_pista = ui.etiqueta("Había muchos juguetes. Pero uno siempre volvía a tus manos.", 26, Interfaz.CREMA, true)
	ui._sombra(_pista)
	_pista.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_pista.position.y = 30
	hud.add_child(_pista)
	_foto_robot("sala")
	if auto:
		_auto_juguete.call_deferred()
	while _elegido == "":
		var n: String = await _toco
		var h: String = JUGUETES[n][3]
		if h == "":
			_pista.text = NADA.get(n, "")
			d.son.toca("toque", -12, 0.7)
			var j: Node3D = juguetes[n]
			var t := create_tween()
			t.tween_property(j, "position:y", 0.06, 0.15).set_trans(Tween.TRANS_QUAD)
			t.tween_property(j, "position:y", 0.012, 0.3).set_trans(Tween.TRANS_BOUNCE)
			continue
		_elegido = h
	Partida.v.historia = _elegido
	await _gatear()
	await _revelar()

func _auto_juguete() -> void:
	var cfg := OS.get_environment("AUTO").split(",")
	await _espera(2.0)
	for n in JUGUETES:
		if JUGUETES[n][3] == cfg[0]:
			_toco.emit(n)
			return

func _titulo_suave(t: String) -> void:
	var l := ui.etiqueta(t, 44, Interfaz.CREMA, true)
	ui._sombra(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	hud.add_child(l)
	var w := create_tween()
	w.tween_property(l, "modulate:a", 1.0, 1.0)
	w.tween_interval(1.6 if not auto else 0.2)
	w.tween_property(l, "modulate:a", 0.0, 1.0)
	await w.finished
	l.queue_free()

func _afuera() -> void:
	# lo que se ve por la ventana: el parque, fuera de foco
	var q := MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(9.0, 4.5)
	q.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://demo/apertura/ventana.jpg")
	m.albedo_color = Color(1.25, 1.2, 1.1)
	q.material_override = m
	q.position = Vector3(-0.8, 1.6, -5.5)
	mundo.add_child(q)

func _retratos() -> void:
	# tus papas, enmarcados arriba del sillon
	var marco_m := StandardMaterial3D.new()
	marco_m.albedo_color = Color(0.28, 0.17, 0.1)
	marco_m.roughness = 0.4
	for i in 2:
		var id: String = _m().id if i == 0 else _p().id
		var f := Node3D.new()
		f.position = Vector3(2.385, 1.55, 0.5 - i * 0.48)
		f.rotation.y = -PI * 0.5
		f.rotation.z = deg_to_rad(1.5 - i * 3.0)
		mundo.add_child(f)
		var marco := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.36, 0.44, 0.025)
		marco.mesh = b
		marco.material_override = marco_m
		f.add_child(marco)
		var foto := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.29, 0.36)
		foto.mesh = q
		foto.position.z = 0.014
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = load("res://demo/apertura/padres/%s.jpg" % id)
		fm.roughness = 0.2
		foto.material_override = fm
		f.add_child(foto)

func _rayos() -> void:
	# haces de luz con polvo: planos suaves que suman luz
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.6, 0.0))
	g.add_point(0.4, Color(1, 0.85, 0.6, 0.035))
	g.set_color(1, Color(1, 0.85, 0.6, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 8
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = t
	m.disable_receive_shadows = true
	var dirr := Vector3(0.42, -0.62, 1.0).normalized()
	for k in 0:
		var q := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(0.3, 3.2)
		q.mesh = pm
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var arriba := Vector3(-1.45 + k * 0.42, 1.85, -2.75)
		var centro := arriba + dirr * 1.6
		q.look_at_from_position(centro, centro + Vector3(0.3, 0, 1).normalized() * (1 if k % 2 else -1), dirr)
		mundo.add_child(q)
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.9, 0.7, 0.6)
	p.position = Vector3(-0.5, 1.0, -1.6)
	p.gravity = Vector3(0, -0.002, 0)
	p.direction = Vector3(0.3, 0.2, 0.1)
	p.spread = 180.0
	p.initial_velocity_min = 0.005
	p.initial_velocity_max = 0.02
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.006, 0.006)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_texture = _punto()
	mm.albedo_color = Color(1, 0.9, 0.7, 0.6)
	q2.material = mm
	p.mesh = q2
	mundo.add_child(p)

func _marca_sobre() -> void:
	var mejor := ""
	var dist := 1e9
	var esc := Vector2(vista.size) / pantalla.size
	var r := _raton * esc
	for n in juguetes:
		if n.begins_with("_") or JUGUETES[n][2] == "" and JUGUETES[n][3] != "":
			continue
		var j: Node3D = juguetes[n]
		var c := j.global_position + Vector3(0, 0.1, 0)
		if cam.is_position_behind(c):
			continue
		var s := cam.unproject_position(c)
		var lim := 70.0 / maxf(cam.global_position.distance_to(c), 0.5)
		var dd := s.distance_to(r)
		if dd < lim * 1.4 and dd < dist:
			dist = dd
			mejor = n
	if mejor == "":
		for n in ["Mazo"]:
			if juguetes.has(n):
				var s := cam.unproject_position(juguetes[n].global_position + Vector3(0, 0.05, 0))
				if s.distance_to(r) < 45:
					mejor = "Balanza"
	if mejor != _sobre:
		_sobre = mejor
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if mejor != "" else Input.CURSOR_ARROW)
		if _pista and mejor != "" and JUGUETES[mejor][2] != "":
			_pista.text = JUGUETES[mejor][2]

func _gatear() -> void:
	_gateo = true
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_pista.text = ""
	var n := ""
	for k in JUGUETES:
		if JUGUETES[k][3] == _elegido and JUGUETES[k][2] != "":
			n = k
	var j: Node3D = juguetes[n]
	var desde := cam.global_position
	var meta := j.global_position + (desde - j.global_position).normalized() * 0.45
	meta.y = 0.42
	var w := create_tween()
	w.tween_method(func(t: float):
		var p := desde.lerp(meta, t)
		p.y += 0.035 * absf(sin(t * 18.0)) - 0.2 * t
		cam.look_at_from_position(p, j.global_position + Vector3(0, 0.08, 0)), 0.0, 1.0, 2.6 if not auto else 0.8).set_trans(Tween.TRANS_SINE)
	w.parallel().tween_property(post, "shader_parameter/sueno", 1.4, 2.6)
	await w.finished
	await _espera(0.4)

func _revelar() -> void:
	# el niño, visto desde afuera, con lo que eligió
	var w := create_tween()
	w.tween_property(post, "shader_parameter/blanco", 1.0, 0.6)
	await w.finished
	var g: String = Partida.v.genero
	var nino: Node3D = load("res://demo/apertura/nino_%s.glb" % g).instantiate()
	mundo.add_child(nino)
	nino.position = Vector3(-0.05, 0.012, -0.42)
	_vestir_nino(nino)
	var cuello: Node3D = nino.find_child("ancla_cuello", true, false)
	var cabeza: Node3D = nino.find_child("ancla_cabeza", true, false)
	# lo elegido, frente a él
	for k in juguetes:
		if k.begins_with("_"):
			continue
		var info: Array = JUGUETES[k]
		if info[3] != "" and info[3] != _elegido:
			juguetes[k].visible = false
		if info[3] == _elegido:
			var j: Node3D = juguetes[k]
			j.position = nino.position + (Vector3(0.3, 0.0, 0.12) if k != "Mazo" else Vector3(-0.24, 0, 0.18))
			j.rotation.y = deg_to_rad(-35.0 if k != "Mazo" else 60.0)
	cam.fov = 40.0
	var o := nino.position + Vector3(-0.4, 0.45, 1.25)
	var mira := nino.position + Vector3(0, 0.3, 0)
	cam.look_at_from_position(o, mira)
	var w2 := create_tween()
	w2.tween_property(post, "shader_parameter/blanco", 0.0, 1.2)
	w2.parallel().tween_property(post, "shader_parameter/sueno", 0.7, 1.2)
	var fin := nino.position + Vector3(-0.28, 0.38, 0.88)
	cam.create_tween().tween_method(func(t: float): cam.look_at_from_position(o.lerp(fin, t), mira), 0.0, 1.0, 6.0)
	await _espera(1.4 if not auto else 0.4)
	d.son.toca("destello", -8)
	await _accesorio(nino, cuello, cabeza)
	_foto_robot("eleccion")
	var l := ui.etiqueta(DESPUES[_elegido], 30, Interfaz.CREMA, true)
	ui._sombra(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.position.y -= 80
	l.modulate.a = 0.0
	hud.add_child(l)
	var w3 := create_tween()
	w3.tween_property(l, "modulate:a", 1.0, 1.0)
	await w3.finished
	await _o_clic(5.0 if not auto else 0.5)
	var w4 := create_tween()
	w4.tween_property(l, "modulate:a", 0.0, 0.8)
	w4.parallel().tween_property(pantalla, "modulate", Color.BLACK, 1.6)
	d.son.musica("", -14.0, true, 1.6)
	d.son.ambientes({}, 1.6)
	await w4.finished
	l.queue_free()
	if _pista:
		_pista.queue_free()

func _vestir_nino(nino: Node3D) -> void:
	var r := _raza()
	var mel := _melanina()
	var tinte := Color(Partida.v.get("tinte", "33415c"))
	for mi in nino.find_children("*", "MeshInstance3D", true, false):
		for i in 3:
			var k: int = mi.find_blend_shape_by_name(["asiatico", "caucasico", "africano"][i])
			if k >= 0:
				mi.set_blend_shape_value(k, float(r[i]))
		var m = mi.get_active_material(0)
		var tex: Texture2D = m.albedo_texture if m is StandardMaterial3D else null
		if mi.name == "Cuerpo":
			var s := ShaderMaterial.new()
			s.shader = load("res://demo/codigo/piel_bebe.gdshader")
			s.set_shader_parameter("melanina", mel)
			s.set_shader_parameter("traslucido", 0.25)
			if tex:
				s.set_shader_parameter("textura", tex)
				s.set_shader_parameter("con_textura", true)
			mi.material_override = s
		elif mi.name == "Clothes":
			var s := ShaderMaterial.new()
			s.shader = load("res://demo/codigo/ropa.gdshader")
			s.set_shader_parameter("tela", tex)
			s.set_shader_parameter("tinte", tinte)
			s.set_shader_parameter("pantalon", Color(0.45, 0.5, 0.6))
			mi.material_override = s
		elif mi.name in ["Eyes", "Eyebrows", "Eyelashes"] and m is StandardMaterial3D:
			var e: StandardMaterial3D = m.duplicate()
			e.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			e.alpha_scissor_threshold = 0.5
			e.cull_mode = BaseMaterial3D.CULL_DISABLED
			e.roughness = 0.25
			mi.material_override = e
		elif mi.name == "Hair" and m is StandardMaterial3D:
			var h: StandardMaterial3D = m.duplicate()
			h.albedo_color = Color(0.07, 0.05, 0.04) if mel > 0.3 or float(r[0]) > 0.5 else Color(0.35, 0.22, 0.12)
			h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			h.alpha_scissor_threshold = 0.4
			h.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = h

func _accesorio(nino: Node3D, cuello: Node3D, cabeza: Node3D) -> void:
	var brillo := CPUParticles3D.new()
	brillo.amount = 40
	brillo.lifetime = 1.6
	brillo.one_shot = true
	brillo.explosiveness = 0.8
	brillo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	brillo.emission_sphere_radius = 0.12
	brillo.gravity = Vector3(0, 0.05, 0)
	brillo.initial_velocity_min = 0.05
	brillo.initial_velocity_max = 0.25
	brillo.scale_amount_min = 0.5
	brillo.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.025)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_texture = _punto()
	mm.albedo_color = Color(1, 0.9, 0.55, 1)
	q.material = mm
	brillo.mesh = q
	mundo.add_child(brillo)
	var cosa: Node3D
	if _elegido == "medicina":
		cosa = juguetes.Maletin.find_child("Estetoscopio", true, false)
		cosa.reparent(cuello, false)
		cosa.position = Vector3(0.0, -0.075, 0.06)
		cosa.rotation = Vector3(PI * 0.5, 0, PI)
		cosa.scale = Vector3.ONE * 0.85
	elif _elegido == "derecho":
		cosa = juguetes._peluca
		cosa.visible = true
		cosa.reparent(cabeza, false)
		cosa.position = Vector3(0, -0.03, -0.018)
		cosa.rotation = Vector3(-0.15, 0, 0)
		cosa.scale = Vector3.ONE * 0.78
	else:
		cosa = juguetes.Cohete
		var c0 := cosa.global_position
		var centro := cabeza.global_position
		var w := cosa.create_tween()
		w.tween_method(func(t: float):
			var a := t * TAU * 1.5
			var p := c0.lerp(centro + Vector3(cos(a) * 0.28, 0.12 + 0.05 * sin(a * 2.0), sin(a) * 0.28), smoothstep(0.0, 0.25, t))
			cosa.global_position = p
			cosa.rotation = Vector3(0.4 * sin(a), -a, 0.25), 0.0, 1.0, 9.0)
		brillo.global_position = c0
		brillo.emitting = true
		await _espera(1.2)
		return
	brillo.global_position = cosa.global_position
	brillo.emitting = true
	var s0 := cosa.scale
	cosa.scale = s0 * 0.01
	var w2 := create_tween()
	w2.tween_property(cosa, "scale", s0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await w2.finished

# ------------------------------------------------------------------ 4. la universidad

func _universidad() -> void:
	if vista:
		vista.queue_free()
		vista = null
	pantalla.texture = null
	pantalla.modulate = Color.WHITE
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color("120c0b")
	hud.add_child(fondo)
	await _titulo_suave("Quince años después.")
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(r)
	r.modulate.a = 0.0
	var tit := ui.etiqueta("¿Dónde vas a terminar?", 46, Interfaz.CREMA, true)
	tit.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tit.position.y = 52
	r.add_child(tit)
	var sub := ui.etiqueta("La Ivy League. Ocho universidades. Por ahora, una puerta abierta.", 21, Interfaz.LATON, true)
	sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sub.position.y = 112
	r.add_child(sub)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	g.position = Vector2(76, 180)
	r.add_child(g)
	var elegida := [false]
	for u in UNIS:
		var abierta: bool = u[4]
		var c := Button.new()
		c.custom_minimum_size = Vector2(266, 210)
		c.focus_mode = Control.FOCUS_NONE
		c.disabled = not abierta
		c.name = "uni_" + String(u[0]).get_slice(" ", 0)
		var col := Color(u[3])
		c.add_theme_stylebox_override("normal", Interfaz.caja(col.darkened(0.55) if abierta else Color("1e1715"), 10, col if abierta else Color("3a2e27"), 2 if abierta else 1, 18))
		c.add_theme_stylebox_override("hover", Interfaz.caja(col.darkened(0.3), 10, Interfaz.LATON, 2, 18))
		c.add_theme_stylebox_override("pressed", Interfaz.caja(col, 10, Interfaz.LATON, 2, 18))
		c.add_theme_stylebox_override("disabled", Interfaz.caja(Color("1a1412"), 10, Color("332822"), 1, 18))
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 6)
		c.add_child(v)
		var banda := ColorRect.new()
		banda.custom_minimum_size = Vector2(0, 5)
		banda.color = col if abierta else col.darkened(0.6)
		banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(banda)
		var n := ui.etiqueta(u[0], 25, Interfaz.CREMA if abierta else Color("6f6359"), true)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(n)
		v.add_child(ui.etiqueta(u[1], 16, Interfaz.GRIS if abierta else Color("5a4f47"), true))
		v.add_child(ui.etiqueta("Fundada en %d" % u[2], 15, Interfaz.LATON if abierta else Color("54483f"), true))
		var e := ui.etiqueta("Entrar" if abierta else "Próximamente", 17, Color.WHITE if abierta else Color("7a6a5c"), true)
		v.add_child(e)
		if abierta:
			c.pressed.connect(func():
				ui.suena("toque", -8)
				elegida[0] = true)
		g.add_child(c)
	var wa := create_tween()
	wa.tween_property(r, "modulate:a", 1.0, 1.0)
	await wa.finished
	_foto_robot("universidades")
	if auto:
		await _espera(1.5)
		elegida[0] = true
	while not elegida[0]:
		await get_tree().process_frame
	var w := create_tween()
	w.tween_property(r, "modulate:a", 0.0, 0.8)
	await w.finished
	r.queue_free()
	post.set_shader_parameter("contraste", 1.0)
	await _titulo_suave("Harvard University")
	_terminar()

func _terminar() -> void:
	var h: Dictionary = Partida.historias[Partida.v.historia]
	Partida.v.tienes = h.tienes
	Partida.v.llama = h.llama
	Partida.v.escena = "llegada"
	await ui.fundido(1.0, 0.0)
	get_viewport().disable_3d = OS.has_environment("AUTO") and not OS.has_environment("FOTOS")
	if vista:
		vista.queue_free()
	capa.queue_free()
	ui.hud(true)
	d.j.visible = true
	d.comenzar()
	queue_free()
