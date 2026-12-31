extends Node
class_name JuegoHora
## Lo común a los juegos de las puertas: entrar, platicar poquito, jugar, foto y salir.
## Cada uno vive en j_<nombre>.gd y se juega dentro del mundo 3D, con un dedo, la barra o el ratón.

signal apreto
signal solto

var u: UnDia
var id := ""
var nivel := 1                  # 0 tranquilo, 1 reñido, 2 bravo
var d: Director:
	get: return u.d
var ui: HoraUI:
	get: return u.ui
var j: Jugador:
	get: return u.j
var P: Dictionary:
	get: return u.T.puertas[id]
var apretado := false
var oye := false                # escucha el dedo, la barra y el ratón
var punto := Vector2.ZERO       # dónde está el dedo
var arrastre := Vector2.ZERO
var _capa: Control
var _cab: Control
var _cab_t := {}
var auto = null                 # {habil: bien|mal|nada, error: segundos}

func _ready() -> void:
	auto = u.robot.perfil if u.robot else null

# ---- lo que cada juego cambia
func entra(_hora: float) -> void: pass
func platica() -> void:
	await u.platica(P.platica)
	await u.pregunta(P.pregunta)
func juega() -> Dictionary: return {"gano": true, "grande": "", "chico": ""}
func otra() -> void: pass
func despues(r: Dictionary) -> void:
	var x: Array = P.gana if r.gano else P.pierde
	await ui.di(x[0], str(x[1]).format(r.get("dato", {})), "sonrisa" if r.gano else "")
	ui.cierra()
func para_foto() -> Dictionary: return {"ids": [], "centro": j.global_position, "cam": j.global_position + Vector3(0, 1.6, 3), "barre": [j.global_position + Vector3(2, 0, -4), 0.0, "barre"]}
func termina() -> void: pass

# ---- capa para dibujar encima
func capa() -> Control:
	if _capa == null or not is_instance_valid(_capa):
		_capa = Control.new()
		_capa.set_anchors_preset(Control.PRESET_FULL_RECT)
		_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.capa_juego.add_child(_capa)
	return _capa

func limpia() -> void:
	oye = false
	apretado = false
	if is_instance_valid(_capa):
		_capa.queue_free()
	_capa = null
	_cab = null
	_cab_t = {}

func _exit_tree() -> void:
	if is_instance_valid(_capa):
		_capa.queue_free()

## Arriba: qué se busca, puntos y tiempo. x: {t: texto, hechos, de, seg (0 a 1), rival}
func cabeza(x: Dictionary) -> void:
	_cab_t.merge(x, true)
	if _cab == null or not is_instance_valid(_cab):
		_cab = Control.new()
		_cab.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cab.draw.connect(_pinta_cabeza)
		capa().add_child(_cab)
	_cab.queue_redraw()

func _pinta_cabeza() -> void:
	if _cab == null or not is_instance_valid(_cab):
		return
	var w := _cab.size.x
	var y := 58.0 if not ui.parado() else 92.0
	var x := _cab_t
	if str(x.get("t", "")) != "":
		_texto(str(x.t), Vector2(w * 0.5, y), 34, HoraUI.BLANCO)
		y += 34
	if x.has("de"):
		var n := int(x.de)
		var paso := minf(34.0, (w - 80.0) / n)
		for i in n:
			var p := Vector2(w * 0.5 + (i - (n - 1) * 0.5) * paso, y)
			_cab.draw_circle(p, paso * 0.36, Color(0, 0, 0, 0.35), true, -1.0, true)
			var v = x.lista[i] if x.has("lista") and i < x.lista.size() else null
			var c := Color(1, 1, 1, 0.30)
			if v != null:
				c = HoraUI.BIEN if v else HoraUI.MAL
			elif not x.has("lista") and i < int(x.get("hechos", 0)):
				c = HoraUI.SOL
			_cab.draw_circle(p, paso * 0.29, c, true, -1.0, true)
		y += 30
	if x.has("seg"):
		var L := minf(420.0, w - 120.0)
		var r := Rect2(Vector2((w - L) * 0.5, y), Vector2(L, 11))
		_cab.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.45), 6), r.grow(3))
		var k := clampf(float(x.seg), 0.0, 1.0)
		if k > 0.02:
			_cab.draw_style_box(HoraUI.caja(HoraUI.SOL if k > 0.25 else HoraUI.MAL, 5), Rect2(r.position, Vector2(L * k, 11)))

func _texto(t: String, p: Vector2, tam: int, c: Color, f: Font = null, en: Control = null) -> void:
	var q := en if en else _cab
	var fu := f if f else ui.negra
	var L := fu.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	q.draw_string_outline(fu, p + Vector2(-L * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 10, Color(0.04, 0.04, 0.06, 0.65 * c.a))
	q.draw_string(fu, p + Vector2(-L * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)

# ---- entrada
func _input(ev: InputEvent) -> void:
	if not oye or get_tree().paused or ui.ocupado:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		punto = ev.position
		_pulsa(ev.pressed)
	elif ev is InputEventMouseMotion:
		punto = ev.position
		if apretado:
			arrastre += ev.relative
	elif ev is InputEventKey and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_E, KEY_ENTER]:
		punto = ui.raiz.size * 0.5
		_pulsa(ev.pressed)
		get_viewport().set_input_as_handled()

func _pulsa(si: bool) -> void:
	if si == apretado:
		return
	apretado = si
	if si:
		arrastre = Vector2.ZERO
		u.bita.ev("toca", {"que": id})
		apreto.emit()
	else:
		solto.emit()

func cuadro() -> float:
	await get_tree().process_frame
	return get_process_delta_time()

## Error humano al medir el tiempo: unos 55 ms de pulso, más en quien juega mal
func pulso() -> float:
	if auto == null:
		return 0.0
	return u.rng.randfn(0.0, {"bien": 0.055, "mal": 0.16, "nada": 9.0}.get(auto.habil, 0.055))

func sabe() -> bool:
	return auto != null and u.rng.randf() < {"bien": 0.90, "mal": 0.55, "nada": 0.0}.get(auto.habil, 0.9)

func en_pantalla(p: Vector3) -> Vector2:
	var c := get_viewport().get_camera_3d()
	if c == null or c.is_position_behind(p):
		return Vector2(-999, -999)
	return c.unproject_position(p)

func anima(o: Object, que: String, a, seg: float, tr := Tween.TRANS_CUBIC) -> void:
	var w := create_tween()
	w.tween_property(o, que, a, seg).set_trans(tr).set_ease(Tween.EASE_OUT)
	await w.finished

## Mueve la cámara con suavidad de donde está a donde se pide
func camara(p: Vector3, mira: Vector3, fov := 50.0, seg := 0.0) -> void:
	var c := d.cine
	c.current = true
	var b := Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP)
	if seg <= 0.0:
		c.global_transform = b
		c.fov = fov
		return
	var a := c.global_transform
	var fa := c.fov
	var t := 0.0
	while t < seg:
		t += await cuadro()
		var k := smoothstep(0.0, 1.0, t / seg)
		c.global_transform = a.interpolate_with(b, k)
		c.fov = lerpf(fa, fov, k)

static func pieza(o: Obra, solida := false) -> Node3D:
	var n := o.fin()
	if not solida:
		for c in n.find_children("*", "StaticBody3D", true, false):
			c.queue_free()
	for c in n.find_children("*", "ReflectionProbe", true, false):
		c.queue_free()
	return n
