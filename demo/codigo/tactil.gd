extends CanvasLayer
class_name Tactil
## Controles para celular y tableta: palanca a la izquierda para caminar, arrastrar
## a la derecha para mirar, y botones para usar (E), foto (F), mapa (M) y correr.
## Solo aparece en pantallas tactiles (o con TACTIL=1 para probar en PC).

static var activo := false
var d: Director
var _palanca := -1
var _mirar := -1
var _centro := Vector2.ZERO
var _vec := Vector2.ZERO
var _base: Control
var _bolita: Control
var _botones := {}
var _corre := false

static func crear(dir: Director) -> void:
	if not (DisplayServer.is_touchscreen_available() or OS.get_environment("TACTIL") == "1"):
		return
	activo = true
	var t := Tactil.new()
	t.d = dir
	t.layer = 40
	dir.add_child(t)

func _circulo(r: float, color: Color) -> Control:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(r))
	s.border_color = Color(1, 1, 1, 0.35)
	s.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", s)
	p.size = Vector2(r, r) * 2.0
	p.pivot_offset = p.size * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _ready() -> void:
	_base = _circulo(80, Color(0, 0, 0, 0.22))
	_bolita = _circulo(34, Color(1, 1, 1, 0.38))
	add_child(_base)
	add_child(_bolita)
	for b in [["E", "Usar", KEY_E], ["F", "Foto", KEY_F], ["M", "Mapa", KEY_M], ["⇧", "Correr", 0], ["R", "Patín", KEY_R]]:
		var c := _circulo(38, Color(0.08, 0.06, 0.05, 0.55))
		var l := Label.new()
		l.text = b[0] + "\n" + b[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Color("f1e6d0"))
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.add_child(l)
		add_child(c)
		_botones[b[1]] = [c, b[2]]
	get_viewport().size_changed.connect(_acomoda)
	_acomoda()

func _acomoda() -> void:
	var v := get_viewport().get_visible_rect().size
	var o := Graficos.orillas(get_viewport())
	_centro = Vector2(150 + o.x * 0.7, v.y - 150)
	v.x -= o.y * 0.7
	_base.position = _centro - _base.size * 0.5
	_bolita.position = _centro - _bolita.size * 0.5
	var pos := {"Usar": Vector2(v.x - 110, v.y - 120), "Foto": Vector2(v.x - 210, v.y - 70), "Mapa": Vector2(v.x - 370, 64), "Correr": Vector2(v.x - 200, v.y - 190), "Patín": Vector2(v.x - 300, v.y - 130)}
	for k in _botones:
		_botones[k][0].position = pos[k] - _botones[k][0].size * 0.5

func _process(_dt: float) -> void:
	var libre: bool = d.listo and d.j != null and d.j.libre and not d.ui.ocupado and not get_tree().paused
	_base.visible = libre
	_bolita.visible = libre
	for k in _botones:
		_botones[k][0].visible = libre if k != "Usar" else (d.listo and not get_tree().paused and (d.armario == null or d.armario._panel == null))
	_botones["Patín"][0].visible = libre and Patin.tengo() and not d.j.dentro
	if not libre and _palanca >= 0:
		_suelta()

func _boton_en(p: Vector2) -> String:
	for k in _botones:
		var c: Control = _botones[k][0]
		if c.visible and p.distance_to(c.position + c.size * 0.5) < c.size.x * 0.62:
			return k
	return ""

func _tecla(k: int) -> void:
	for si in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = si
		Input.parse_input_event(e)

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			var b := _boton_en(ev.position)
			if b != "":
				_botones[b][0].scale = Vector2(0.9, 0.9)
				create_tween().tween_property(_botones[b][0], "scale", Vector2.ONE, 0.15)
				if b == "Correr":
					_corre = not _corre
					if _corre:
						Input.action_press("sprint")
					else:
						Input.action_release("sprint")
				else:
					_tecla(_botones[b][1])
				get_viewport().set_input_as_handled()
			elif _base.visible and ev.position.x < get_viewport().get_visible_rect().size.x * 0.4 and _palanca < 0:
				_palanca = ev.index
				_mueve(ev.position)
			elif _mirar < 0 and d.j and d.j.mirar_libre:
				_mirar = ev.index
		else:
			if ev.index == _palanca:
				_suelta()
			elif ev.index == _mirar:
				_mirar = -1
	elif ev is InputEventScreenDrag:
		if ev.index == _palanca:
			_mueve(ev.position)
		elif ev.index == _mirar and d.j and d.j.mirar_libre:
			d.j.yaw -= ev.relative.x * 0.0055 * Partida.cfg.sens
			d.j.pitch = clampf(d.j.pitch - ev.relative.y * 0.004 * Partida.cfg.sens, -1.15, 0.65)

func _mueve(p: Vector2) -> void:
	var r := (p - _centro).limit_length(80.0)
	_bolita.position = _centro + r - _bolita.size * 0.5
	_vec = r / 80.0
	for a in [["move_right", _vec.x], ["move_left", -_vec.x], ["move_back", _vec.y], ["move_forward", -_vec.y]]:
		if a[1] > 0.12:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])

func _suelta() -> void:
	_palanca = -1
	_vec = Vector2.ZERO
	_bolita.position = _centro - _bolita.size * 0.5
	for a in ["move_right", "move_left", "move_back", "move_forward"]:
		Input.action_release(a)
