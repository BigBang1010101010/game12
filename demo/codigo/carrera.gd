extends Control
class_name Carrera
## Base de las carreras jugables (natación, remo): ritmo, aire/fuerza, rivales, cámara,
## botones grandes para el celular y piloto automático para las pruebas.

signal termino(resultado: Dictionary)
var d: Director
var ui: Interfaz
var nivel := 0.0
var t := 0.0
var listo := false
var acabo := false
var calidad := 0.85       # promedio movil de lo bien que vas al ritmo
var aire := 1.0           # natacion: aire; remo: fuerza
var auto := false
var _marcador := 0.0      # 0..1 ida y vuelta
var _ultimo := -1.0
var barra: Control
var zona := 0.2
var periodo := 0.9
var _b1: Button
var _b2: Button
var info: Label
var _aviso: Label
var tiempos := {}

func preparar(dir: Director, n: float) -> void:
	d = dir
	ui = d.ui
	nivel = n
	auto = OS.has_environment("AUTO")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(self)
	ui.hud(false)
	ui.ocupado = true
	zona = 0.16 + 0.014 * nivel
	info = ui.etiqueta("", 22, Interfaz.CREMA)
	ui._sombra(info)
	info.position = Vector2(30, 24)
	add_child(info)
	_aviso = ui.etiqueta("", 34, Interfaz.LATON, true)
	ui._sombra(_aviso)
	_aviso.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_aviso.position.y = 120
	add_child(_aviso)
	barra = Control.new()
	barra.position = Vector2(390, 600)
	barra.size = Vector2(500, 26)
	barra.draw.connect(_dibuja_barra)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(barra)

func botones(a: String, b: String) -> void:
	_b1 = ui.boton(a, func(): accion(), 26)
	_b1.position = Vector2(1280 - 250, 560)
	_b1.custom_minimum_size = Vector2(210, 110)
	add_child(_b1)
	_b2 = ui.boton(b, func(): accion2(), 22)
	_b2.position = Vector2(40, 580)
	_b2.custom_minimum_size = Vector2(190, 90)
	add_child(_b2)

func aviso(s: String, dur := 1.0) -> void:
	_aviso.text = s
	_aviso.modulate.a = 1.0
	var w := create_tween()
	w.tween_interval(dur)
	w.tween_property(_aviso, "modulate:a", 0.0, 0.4)

func _dibuja_barra() -> void:
	var w := barra.size.x
	barra.draw_rect(Rect2(Vector2.ZERO, barra.size), Color(0, 0, 0, 0.45))
	var c := 0.5
	barra.draw_rect(Rect2(Vector2(w * (c - zona * 0.5), 0), Vector2(w * zona, barra.size.y)), Color("4f8f5a"))
	barra.draw_rect(Rect2(Vector2(w * _marcador - 3, -6), Vector2(6, barra.size.y + 12)), Interfaz.CREMA)
	barra.draw_rect(Rect2(Vector2(0, barra.size.y + 8), Vector2(w * aire, 8)), Color("6fa6c9"))

## Que tan cerca del centro del ritmo fue el toque: 1 perfecto, 0 fallado
func precision() -> float:
	var dist := absf(_marcador - 0.5)
	return clampf(1.0 - dist / (zona * 0.5 + 0.0001), 0.0, 1.0) if dist <= zona * 0.5 else 0.0

func accion() -> void:
	if not listo or acabo:
		return
	var p := precision()
	if t - _ultimo < 0.22:
		p = 0.0
	_ultimo = t
	calidad = lerpf(calidad, 0.55 + 0.5 * p, 0.35)
	golpe(p)

func accion2() -> void:
	pass

func golpe(_p: float) -> void:
	pass

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode in [KEY_SPACE, KEY_E]:
			accion()
			get_viewport().set_input_as_handled()
		elif ev.physical_keycode in [KEY_Q, KEY_R, KEY_W]:
			accion2()
			get_viewport().set_input_as_handled()

var _fotos := 0
func avanzar_marcador(dt: float) -> void:
	if auto and _fotos < 2 and t > 3.0 + _fotos * 6.0:
		_fotos += 1
		var s := d.get_node_or_null("Semestre")
		if s:
			s._foto("%s_%d" % [get_script().resource_path.get_file().get_basename(), _fotos])
	_marcador = 0.5 + 0.5 * sin(t * TAU / periodo)
	barra.queue_redraw()

## El piloto de pruebas toca cerca del centro casi siempre
var _auto_t := 0.0
func pilotar(dt: float) -> void:
	# no depende de los cuadros por segundo: toca una vez por ciclo con buena puntería
	_auto_t -= dt
	if _auto_t <= 0.0:
		var p := randf_range(0.45, 1.0)
		_ultimo = t
		calidad = lerpf(calidad, 0.55 + 0.5 * p, 0.35)
		golpe(p)
		_auto_t = periodo

func cerrar() -> void:
	ui.ocupado = false
	ui.hud(true)
	queue_free()

static func fmt(s: float) -> String:
	return "%d:%05.2f" % [int(s) / 60, fmod(s, 60.0)] if s >= 60 else "%.2f s" % s
