extends Node
class_name Mirador
## Mirar alrededor desde un punto y tocar personas o cosas. Se usa en la estatua, en el juicio y en la fiesta.

signal toco(id: String)
var u: UnDia
var cosas := {}                 # id -> Node3D o Vector3
var _yaw := 0.0
var _pitch := 0.0
var _p := Vector3.ZERO
var _capa: Control
var _marca: Control
var _tarj: Label
var _pide: Label
var _b: Button
var _bajo := false
var _mov := 0.0
var _activo := false
var _quieto := 0.0
var _vistos := {}
var _bala := false
var rango := [-9.0, 9.0]
var gira_solo := true
var fov := 58.0
var radio := 95.0

func abre(p: Vector3, yaw: float, l: Dictionary, pide: String, puntos := true) -> void:
	_p = p
	_yaw = yaw
	cosas = l
	_activo = true
	_bala = puntos
	var ui := u.ui
	_capa = Control.new()
	_capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.capa_juego.add_child(_capa)
	_marca = Control.new()
	_marca.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marca.draw.connect(_pinta)
	_capa.add_child(_marca)
	_pide = ui.sombra(ui.letra(pide, 38, HoraUI.BLANCO, true, ui.negra), 11)
	_pide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pide.size = Vector2(ui.raiz.size.x - 60, 50)
	_pide.position = Vector2(30, 90 if not ui.parado() else 150)
	_capa.add_child(_pide)
	ui.bita.leyo(pide)
	_tarj = ui.sombra(ui.letra("", 33, HoraUI.BLANCO, true), 11)
	_tarj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tarj.size = Vector2(ui.ancho(900), 90)
	_tarj.position = Vector2((ui.raiz.size.x - ui.ancho(900)) * 0.5, ui.raiz.size.y - (190 if not ui.parado() else 330))
	_capa.add_child(_tarj)
	u.d.cine.fov = fov
	u.d.cine.current = true
	_pon()
	u.bita.modo("juega")
	ui.espera = {"tipo": "mirador", "n": l.size(), "cosas": l.keys(), "largo": 12, "cb": func(i): _toca(l.keys()[i] if i >= 0 and i < l.size() else "")}

func _pon() -> void:
	u.d.cine.global_position = _p
	u.d.cine.global_rotation = Vector3(_pitch, _yaw, 0)

func tarjeta(t: String, n: int, de: int) -> void:
	_tarj.text = Partida.texto(t)
	u.bita.leyo(t)
	_pide.text = "%d de %d" % [n, de]
	_tarj.modulate.a = 0.0
	_tarj.create_tween().tween_property(_tarj, "modulate:a", 1.0, 0.15)

func listo(t: String) -> void:
	if _b:
		return
	_b = u.ui.boton(t, func(): toco.emit(""))
	_b.custom_minimum_size.x = 260
	_capa.add_child(_b)
	_b.position = Vector2(u.ui.raiz.size.x * 0.5 - 130, u.ui.raiz.size.y - (92 if not u.ui.parado() else 200))
	u.ui.espera.fin = true

func cierra() -> void:
	_activo = false
	u.ui.espera = {}
	_capa.queue_free()
	u.bita.modo("mira")
	queue_free()

func _de(x) -> Vector3:
	return x.global_position + Vector3(0, 1.2, 0) if x is Node3D else x

func _toca(id: String) -> void:
	if id != "":
		_vistos[id] = 1
	toco.emit(id)

func _process(dt: float) -> void:
	if not _activo:
		return
	_quieto += dt
	var g := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_action_pressed("move_right")) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_action_pressed("move_left")), float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	if g != Vector2.ZERO:
		_quieto = 0.0
		_yaw -= g.x * dt * 1.7
		_pitch = clampf(_pitch - g.y * dt, -0.8, 0.6)
	# si nadie toca nada, la vista se mueve sola, despacito: enseña que se puede girar
	if gira_solo and _quieto > 1.4:
		_yaw += dt * 0.16
	if rango[0] > -8.0:
		_yaw = clampf(_yaw, rango[0], rango[1])
	_pon()
	_marca.queue_redraw()

func _pinta() -> void:
	if not _bala:
		return
	var c := u.d.cine
	for id in cosas:
		if id == "walter":
			continue
		var p := _de(cosas[id]) + Vector3(0, 0.95, 0)
		if c.is_position_behind(p):
			continue
		var s := c.unproject_position(p)
		var k := 1.0 + 0.12 * sin(u.bita.t * 4.0 + p.x)
		_marca.draw_circle(s, 15 * k, Color(0, 0, 0, 0.4), true, -1.0, true)
		_marca.draw_circle(s, 12 * k, HoraUI.BIEN if _vistos.has(id) else HoraUI.BLANCO, true, -1.0, true)

func _input(ev: InputEvent) -> void:
	if not _activo or u.ui.ocupado or get_tree().paused:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_bajo = true
			_mov = 0.0
		elif _bajo:
			_bajo = false
			if _mov < 14.0:
				var mejor := ""
				var md := radio
				var c := u.d.cine
				for id in cosas:
					var p := _de(cosas[id])
					if c.is_position_behind(p):
						continue
					# de cuerpo entero: del pecho a la cabeza
					var a := c.unproject_position(p + Vector3(0, 0.6, 0))
					var b := c.unproject_position(p - Vector3(0, 0.9, 0)) if cosas[id] is Node3D else a
					var q := Geometry2D.get_closest_point_to_segment(ev.position, a, b)
					var dd := q.distance_to(ev.position)
					if dd < md:
						md = dd
						mejor = id
				if mejor != "":
					_quieto = -4.0
					_toca(mejor)
	elif ev is InputEventMouseMotion and _bajo:
		_mov += ev.relative.length()
		_quieto = 0.0
		var k := deg_to_rad(u.d.cine.fov) / u.ui.raiz.size.y * 1.15
		_yaw += ev.relative.x * k
		_pitch = clampf(_pitch + ev.relative.y * k, -0.8, 0.6)
