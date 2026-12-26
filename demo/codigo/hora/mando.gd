extends CanvasLayer
class_name Mando
## Cómo se mueve y se mira en la demo, igual en teléfono que en computadora:
##  - palanca que aparece donde pones el pulgar izquierdo (o WASD)
##  - arrastrar en el resto de la pantalla para mirar (o el ratón apretado, o las flechas)
##  - si no estás mirando a mano, la cámara se acomoda sola atrás de ti: se puede jugar con un dedo

var u: UnDia
var _pal := -1
var _mir := -1
var _centro := Vector2.ZERO
var _vec := Vector2.ZERO
var _base: Control
var _bola: Control
var _desde_mirada := 9.0
var _raton := false
var b_patin: Button
var _dedos := {}                 # dedo -> [dónde empezó, dónde va], aunque todavía no mandes
var _guia := 0.0                 # segundos con el mando y sin moverse
var _supo := false               # ya movió la palanca una vez
const R := 92.0

static func crear(x: UnDia) -> Mando:
	var m := Mando.new()
	m.u = x
	m.layer = 28
	m.name = "Mando"
	x.add_child(m)
	return m

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_base = Control.new()
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.draw.connect(func():
		_base.draw_circle(Vector2.ZERO, R, Color(0, 0, 0, 0.18), true, -1.0, true)
		_base.draw_arc(Vector2.ZERO, R, 0, TAU, 48, Color(1, 1, 1, 0.55), 3.0, true)
		_base.draw_circle(_vec * R, 38, Color(1, 1, 1, 0.75), true, -1.0, true))
	add_child(_base)
	_base.visible = false
	b_patin = Button.new()
	b_patin.focus_mode = Control.FOCUS_NONE
	b_patin.size = Vector2(76, 76)
	for e in ["normal", "hover", "pressed", "focus"]:
		b_patin.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b_patin.draw.connect(func():
		var c := Vector2(38, 38)
		b_patin.draw_circle(c, 36, HoraUI.BLANCO, true, -1.0, true)
		b_patin.draw_circle(c, 32, Color("2b3140"), true, -1.0, true)
		# un patín dibujado con tres rayas, o un zapato si ya vas montado
		if u.j and u.j.en_patin:
			var t: Texture2D = u.ui.tex("i_pie")
			if t:
				b_patin.draw_texture_rect(t, Rect2(Vector2(17, 16), Vector2(42, 42)), false)
		else:
			b_patin.draw_line(Vector2(20, 53), Vector2(50, 53), Color.WHITE, 4.5, true)
			b_patin.draw_line(Vector2(50, 53), Vector2(43, 20), Color.WHITE, 4.5, true)
			b_patin.draw_line(Vector2(36, 21), Vector2(50, 18), Color.WHITE, 4.5, true)
			b_patin.draw_circle(Vector2(22, 58), 5, Color.WHITE, true, -1.0, true)
			b_patin.draw_circle(Vector2(52, 58), 5, Color.WHITE, true, -1.0, true))
	b_patin.pressed.connect(patin)
	b_patin.visible = false
	add_child(b_patin)

func manda() -> bool:
	return u.j != null and u.j.libre and not u.ui.ocupado and not get_tree().paused

func patin() -> void:
	if not manda() or not Patin.tengo() or u.j.dentro:
		return
	if u.j.en_patin:
		u.j.bajar_patin()
	else:
		u.j.subir_patin()
		Jugo.toca("bien", -16, 1.4)
	b_patin.queue_redraw()

func _process(dt: float) -> void:
	if u.j == null:
		return
	var si := manda()
	var v := get_viewport().get_visible_rect().size
	b_patin.visible = si and Patin.tengo() and not u.j.dentro and not u.sin_patin
	b_patin.position = Vector2(v.x - 104 - u.ui.orilla().y, v.y - (300 if v.x > v.y else 372))
	if not si:
		if _pal >= 0:
			_suelta()
		_base.visible = false
		_guia = 0.0
		return
	_desde_mirada += dt
	# el pulgar que ya estaba puesto desde antes también cuenta: no hay que levantarlo
	if _pal < 0:
		for i in _dedos:
			var q: Array = _dedos[i]
			if i != _mir and q[0].x < v.x * 0.46 and q[0].distance_to(q[1]) > 14.0:
				_pal = i
				_centro = q[0]
				_mueve(q[1])
				break
	_ensena(dt, v)
	# la cámara se acomoda atrás de ti
	var j := u.j
	if _desde_mirada > 0.9 and u.sigue_camara:
		var vel := Vector2(j.velocity.x, j.velocity.z).length()
		if vel > 0.8:
			var dif := angle_difference(j.yaw, j.cuerpo.rotation.y)
			if absf(dif) < 2.2:
				var k := (2.3 if j.en_patin else 1.5) * clampf(vel / 5.0, 0.3, 1.0)
				j.yaw += dif * clampf(dt * k, 0.0, 1.0)
			j.pitch = lerpf(j.pitch, -0.14, clampf(dt * 1.2, 0, 1))
	for k in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		if Input.is_physical_key_pressed(k):
			_desde_mirada = 0.0

## Si no se ha movido, la palanca aparece donde va el pulgar y se empuja sola: se entiende sin leer
func _ensena(dt: float, v: Vector2) -> void:
	if not u.ui.tactil or _pal >= 0 or u.robot:
		return
	var quieto := Vector2(u.j.velocity.x, u.j.velocity.z).length() < 0.3
	_guia = _guia + dt if quieto else 0.0
	var falta := 1.1 if not _supo else 14.0
	if _guia < falta:
		if _base.visible:
			_base.visible = false
		return
	var t := fmod(_guia - falta, 1.7)
	_vec = Vector2(0, -smoothstep(0.15, 0.75, t) * (1.0 - smoothstep(1.35, 1.6, t)))
	_base.modulate.a = clampf((_guia - falta) * 3.0, 0.0, 0.85)
	_base.position = Vector2(v.x * (0.16 if v.x > v.y else 0.25) + u.ui.orilla().x, v.y - (175.0 if v.x > v.y else 330.0))
	_base.visible = true
	_base.queue_redraw()

func _mira(rel: Vector2, k: float) -> void:
	_desde_mirada = 0.0
	u.j.yaw -= rel.x * 0.0052 * k * Partida.cfg.sens
	u.j.pitch = clampf(u.j.pitch - rel.y * 0.0038 * k * Partida.cfg.sens, -1.1, 0.55)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_R:
		patin()
		return
	if u.ui.tactil:
		if ev is InputEventScreenTouch and ev.pressed:
			_dedos[ev.index] = [ev.position, ev.position]
		if ev is InputEventScreenTouch:
			if ev.pressed:
				if not manda():
					return
				var v := get_viewport().get_visible_rect().size
				if ev.position.x < v.x * 0.46 and _pal < 0:
					_pal = ev.index
					_centro = ev.position
					_mueve(ev.position)
				elif _mir < 0:
					_mir = ev.index
			elif ev.index == _pal:
				_suelta()
			elif ev.index == _mir:
				_mir = -1
		elif ev is InputEventScreenDrag:
			if ev.index == _pal:
				_mueve(ev.position)
			elif ev.index == _mir and manda():
				_mira(ev.relative, 1.0)
	else:
		if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_raton = ev.pressed
		elif ev is InputEventMouseMotion and _raton and manda():
			_mira(ev.relative, 0.8)

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenDrag and _dedos.has(ev.index):
		_dedos[ev.index][1] = ev.position
	# si el dedo se levanta encima de un botón, la palanca también se suelta
	if ev is InputEventScreenTouch and not ev.pressed:
		_dedos.erase(ev.index)
		if ev.index == _pal:
			_suelta()
		elif ev.index == _mir:
			_mir = -1

func _mueve(p: Vector2) -> void:
	var r := p - _centro
	if r.length() > R * 1.25:
		# la palanca persigue al dedo: no se "acaba" el recorrido
		_centro = p - r.normalized() * R * 1.25
		r = p - _centro
	_vec = (r / R).limit_length(1.0)
	if _vec.length() > 0.5:
		_supo = true
	_guia = 0.0
	_base.modulate.a = 1.0
	_base.visible = true
	_base.position = _centro
	_base.queue_redraw()
	pon(_vec)

func pon(x: Vector2) -> void:
	for a in [["move_right", x.x], ["move_left", -x.x], ["move_back", x.y], ["move_forward", -x.y]]:
		if a[1] > 0.10:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])
	# a fondo, corre
	if x.length() > 0.82:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")

func _suelta() -> void:
	_pal = -1
	_vec = Vector2.ZERO
	_base.visible = false
	pon(Vector2.ZERO)
