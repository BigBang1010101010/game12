extends Node
class_name Apertura
## Antes de Harvard: el texto en negro, el vientre, elegir a tus padres, la sala de tu casa
## a los tres años y la universidad. Cada parte vive en su propio mundo 3D (un SubViewport).

const PADRES := "res://demo/datos/padres.json"
const DATOS := "res://demo/datos/apertura.json"
var cfg: Dictionary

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
# el bebe es de todos: el vientre lo anima y elegir padres lo cambia
var bebe: MeshInstance3D
var piel: ShaderMaterial

func abrir(dir: Director) -> void:
	d = dir
	ui = d.ui
	d.add_child(self)
	auto = OS.has_environment("AUTO")
	datos = Mundo.leer_json(PADRES)
	cfg = Mundo.leer_json(DATOS)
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
	if salto in ["infancia", "uni"]:
		_padres_al_azar()
		Partida.v.privilegio = Ventaja.puntos_iniciales("realista", "padres", _m(), _p())
		Partida.v.economia = Ventaja.economia("padres", _m(), _p())
		Partida.v.historia = "cohetes"
		if salto == "infancia":
			await correr("sala")
		await correr("universidad")
	else:
		await correr("vientre")
		await correr("padres")
		await correr("sorteo")
		await fase_obj("vientre_activo").nacer()
		await correr("sala")
		await correr("universidad")
	_terminar()

## Cada fase vive en demo/codigo/apertura/<fase>.gd y se corre con correr()
var fase: RefCounted
var _fases := {}

func fase_obj(n: String) -> RefCounted:
	if n == "vientre_activo":
		return _fases.get("vientre")
	if not _fases.has(n):
		var f: RefCounted = load("res://demo/codigo/apertura/%s.gd" % n).new()
		f.a = self
		_fases[n] = f
	return _fases[n]

func correr(n: String) -> void:
	fase = fase_obj(n)
	await fase.correr()

func _process(dt: float) -> void:
	if post:
		post.set_shader_parameter("tiempo_grano", fmod(Time.get_ticks_msec() * 0.001, 100.0))
	for f in _fases.values():
		if f.has_method("cada_cuadro"):
			f.cada_cuadro(dt)

func _input(ev: InputEvent) -> void:
	if fase and fase.has_method("entrada"):
		fase.entrada(ev)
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
	var ven := Vector2(get_window().size)
	vista.size = Vector2i(ven * clampf(1920.0 / maxf(ven.x, 1.0), 0.5, 1.0)) if Graficos.alto() else Vector2i(1280, 720)
	vista.own_world_3d = true
	vista.msaa_3d = Viewport.MSAA_2X
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	mundo = Node3D.new()
	vista.add_child(mundo)
	var we := WorldEnvironment.new()
	we.environment = env
	Graficos.ajustar_entorno(env, "cine")
	Graficos.ajustar_vista(vista)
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

func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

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
	var l: Array = cfg.nombres.get(_pais(), cfg.nombres.mexico)[0 if g == "m" else 1]
	return l[randi() % l.size()]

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
	Partida.v.erase("ropa")
	Partida.v.tinte = ["8c1f2f", "2a62b8", "2f8f5a", "e3a02a", "f2ede2", "e0703a"][randi() % 6]

# ------------------------------------------------------------------ 3. la sala, a los tres años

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

# ------------------------------------------------------------------ 4. la universidad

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
