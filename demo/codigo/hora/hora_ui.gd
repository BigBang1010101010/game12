extends CanvasLayer
class_name HoraUI
## Lo que se ve encima del mundo en la demo "Un día". Tiene dos voces:
##  - letra blanca grande sobre el mundo: quién habla, qué puedes contestar, a dónde vas
##  - lápiz sobre papel amarillo: las hojas de quien te escribe
## Sirve acostado (1280 x 720) y parado (720 x 1280). Nada de lo que hay que leer mide menos de 22
## (13 puntos en un iPhone) y nada de lo que hay que tocar mide menos de 72 (44 puntos).

signal _toque
signal _elegido(i: int)
signal accion_usada

const BLANCO := Color("fdf8ec")
const NOCHE := Color("14161c")
const GRAFITO := Color("3a3a42")
const HUESO := Color("d9d2c3")
const SOL := Color("ffd66b")
const PAPEL := Color("f6e294")
const BIEN := Color("8fe38a")
const MAL := Color("ff8f78")
const SABOR := {"cuerpo": Color("e2603f"), "cabeza": Color("1d8391"), "gente": Color("9250b8"), "yo": Color("2f6fb3"), "noche": Color("4a5191")}
const DIR := "res://demo/interfaz/hora/"

var d: Director
var bita: Bitacora
var fuente: Font
var negra: Font
var lapiz: Font
var raiz: Control
var capa_juego: Control          # lo de cada juego va aquí, debajo de las pláticas
var ocupado := false             # hay algo en pantalla que pide toda la atención
## Lo que la pantalla está esperando. El piloto automático contesta por aquí: {tipo, n, cb, buena}
var espera := {}
var tactil := false

var _platica: VBoxContainer
var _fondo: TextureRect
var _nom: Label
var _txt: Label
var _ops: GridContainer
var _tocado := false
var _reloj_caja: HBoxContainer
var _hora: Label
var _puntos: Control
var _turno := -1
var _acc: Control
var _acc_l: Label
var _acc_t := ""
var _marcas: Control
var marcas := []                 # [{p: Vector3 o Node3D, icono, color, t}]
var _avisos: VBoxContainer
var _negro: ColorRect
var _tex := {}
var b_libreta: Button
var b_directo: Button
var _globos := []

static func crear(dir: Director, b: Bitacora) -> HoraUI:
	var x := HoraUI.new()
	x.d = dir
	x.bita = b
	x.layer = 30
	x.name = "HoraUI"
	x.process_mode = Node.PROCESS_MODE_ALWAYS
	dir.add_child(x)
	return x

func _ready() -> void:
	tactil = DisplayServer.is_touchscreen_available() or OS.get_environment("TACTIL") == "1"
	fuente = load("res://demo/fuentes/AtkinsonNext.ttf")
	negra = load("res://demo/fuentes/AtkinsonNextBold.ttf")
	lapiz = load("res://demo/fuentes/PatrickHand.ttf")
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Theme.new()
	t.default_font = fuente
	t.default_font_size = 28
	raiz.theme = t
	add_child(raiz)
	_marcas = Control.new()
	_marcas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marcas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marcas.draw.connect(_dibuja_marcas)
	raiz.add_child(_marcas)
	capa_juego = Control.new()
	capa_juego.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa_juego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(capa_juego)
	_negro = ColorRect.new()
	_negro.color = Color(0.035, 0.03, 0.04, 0.0)
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_negro)
	_arma_reloj()
	_arma_accion()
	_arma_platica()
	_avisos = VBoxContainer.new()
	_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avisos.alignment = BoxContainer.ALIGNMENT_BEGIN
	_avisos.add_theme_constant_override("separation", 8)
	raiz.add_child(_avisos)
	get_viewport().size_changed.connect(_acomoda)
	_acomoda()

# ---------------------------------------------------------------- medidas

func parado() -> bool:
	return raiz.size.y > raiz.size.x

func ancho(tope := 940.0) -> float:
	return minf(raiz.size.x - 48.0, tope)

func orilla() -> Vector2:
	return Graficos.orillas(get_viewport())

func _acomoda() -> void:
	if not is_inside_tree():
		return
	var w := raiz.size.x
	var o := orilla()
	_avisos.position = Vector2((w - ancho(760)) * 0.5, 84.0 if not parado() else 118.0)
	_avisos.size = Vector2(ancho(760), 10)
	_reloj_caja.position = Vector2(26 + o.x, 18 if not parado() else 46)
	b_libreta.position = Vector2(w - 98 - o.y, 14 if not parado() else 42)
	b_directo.position = Vector2(w - 112 - o.y - b_directo.size.x, 18 if not parado() else 46)
	_acc.position = Vector2(w - 190 - o.y, raiz.size.y - (196 if not parado() else 250))

func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load(DIR + n + ".png") if ResourceLoader.exists(DIR + n + ".png") else (load(DIR + n + ".jpg") if ResourceLoader.exists(DIR + n + ".jpg") else null)
	return _tex[n]

# ---------------------------------------------------------------- piezas sueltas

func letra(t: String, tam := 28, c := BLANCO, centro := false, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	if f:
		l.add_theme_font_override("font", f)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func sombra(l: Label, g := 9) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.62))
	l.add_theme_constant_override("outline_size", g)
	return l

static func caja(c: Color, r := 18, m := Vector2(26, 14), borde := Color.TRANSPARENT, g := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = m.x
	s.content_margin_right = m.x
	s.content_margin_top = m.y
	s.content_margin_bottom = m.y
	s.border_color = borde
	s.set_border_width_all(g)
	s.anti_aliasing_size = 0.8
	return s

## Botón grande. claro: letra negra sobre blanco (contestar). Si no, letra blanca sobre su color.
func boton(t: String, f: Callable, color := BLANCO, tam := 27) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 74)
	b.add_theme_font_override("font", negra)
	b.add_theme_font_size_override("font_size", tam)
	var claro := color.get_luminance() > 0.5
	var tinta := Color("1b1d24") if claro else BLANCO
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(e, tinta)
	b.add_theme_color_override("font_disabled_color", Color(tinta, 0.45))
	b.add_theme_stylebox_override("normal", caja(color))
	# con el dedo no hay "encima": si no, el último botón tocado se quedaba prendido
	b.add_theme_stylebox_override("hover", caja(color) if tactil else caja(color.lightened(0.12) if not claro else Color("ffffff"), 18, Vector2(26, 14), SOL, 3))
	b.add_theme_stylebox_override("pressed", caja(color.darkened(0.12)))
	b.add_theme_stylebox_override("disabled", caja(Color(color, 0.35)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Jugo.toca("toque", -9)
		Jugo.vibra(8)
		f.call())
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.05))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return b

## Calcomanía redonda con su dibujo
func sello(icono: String, color: Color, r := 38.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(r, r) * 2.0
	c.size = c.custom_minimum_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): pinta_sello(c, Vector2(r, r), r, icono, color))
	return c

func pinta_sello(c: Control, p: Vector2, r: float, icono: String, color: Color, a := 1.0) -> void:
	c.draw_circle(p + Vector2(0, r * 0.08), r * 1.02, Color(0, 0, 0, 0.28 * a), true, -1.0, true)
	c.draw_circle(p, r, Color(BLANCO, a), true, -1.0, true)
	c.draw_circle(p, r * 0.90, Color(color, a), true, -1.0, true)
	var t := tex("i_" + icono)
	if t:
		c.draw_texture_rect(t, Rect2(p - Vector2(r, r) * 0.60, Vector2(r, r) * 1.20), false, Color(1, 1, 1, a))

func negro(a: float, t := 0.5) -> void:
	if t <= 0.0:
		_negro.color.a = a
		return
	var w := create_tween()
	w.tween_property(_negro, "color:a", a, t)
	await w.finished

# ---------------------------------------------------------------- reloj del día

func _arma_reloj() -> void:
	_reloj_caja = HBoxContainer.new()
	_reloj_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reloj_caja.add_theme_constant_override("separation", 14)
	raiz.add_child(_reloj_caja)
	_hora = sombra(letra("", 40, BLANCO, false, negra))
	_reloj_caja.add_child(_hora)
	_puntos = Control.new()
	_puntos.custom_minimum_size = Vector2(200, 48)
	_puntos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puntos.draw.connect(func():
		if _turno < 0:
			return
		for i in UnDia.HORAS.size():
			var p := Vector2(12 + i * 26, 26)
			_puntos.draw_circle(p, 9.5, Color(0, 0, 0, 0.4), true, -1.0, true)
			_puntos.draw_circle(p, 7.5, SOL if i < _turno else Color(1, 1, 1, 0.38), true, -1.0, true)
			if i == _turno:
				_puntos.draw_arc(p, 11.0, 0, TAU, 28, SOL, 2.5, true))
	_reloj_caja.add_child(_puntos)
	_reloj_caja.visible = false
	b_libreta = _boton_icono("libreta", Color("2b3140"), func(): pass)
	b_libreta.visible = false
	raiz.add_child(b_libreta)
	b_directo = boton("Ir directo", func(): pass, Color("2b3140"), 24)
	b_directo.custom_minimum_size = Vector2(170, 72)
	b_directo.size = b_directo.custom_minimum_size
	b_directo.visible = false
	raiz.add_child(b_directo)

func _boton_icono(icono: String, color: Color, f: Callable, r := 38.0) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(r, r) * 2.0
	b.size = b.custom_minimum_size
	for e in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.draw.connect(func(): pinta_sello(b, Vector2(r, r), r * (0.95 if b.is_pressed() else 1.0), icono, color.lightened(0.15) if b.is_hovered() else color))
	b.pressed.connect(func():
		Jugo.toca("toque", -9)
		f.call())
	return b

func reloj(t: String, turno := -2) -> void:
	_hora.text = t
	if turno > -2:
		_turno = turno
	_reloj_caja.visible = t != ""
	_puntos.queue_redraw()

func hud(si: bool) -> void:
	_reloj_caja.visible = si and _hora.text != ""
	b_libreta.visible = si and b_libreta.has_meta("ya")
	_marcas.visible = si
	if not si:
		b_directo.visible = false

# ---------------------------------------------------------------- el botón de hacer

func _arma_accion() -> void:
	_acc = Control.new()
	_acc.size = Vector2(170, 170)
	_acc.mouse_filter = Control.MOUSE_FILTER_STOP
	_acc.draw.connect(func():
		var p := Vector2(85, 62)
		_acc.draw_circle(p + Vector2(0, 4), 58, Color(0, 0, 0, 0.3), true, -1.0, true)
		_acc.draw_circle(p, 56, BLANCO, true, -1.0, true)
		_acc.draw_circle(p, 50, SABOR.cuerpo, true, -1.0, true)
		var t := tex("i_mano")
		if tactil and t:
			_acc.draw_texture_rect(t, Rect2(p - Vector2(33, 33), Vector2(66, 66)), false)
		else:
			_acc.draw_string(negra, p + Vector2(-50, 17), "E", HORIZONTAL_ALIGNMENT_CENTER, 100, 48, BLANCO))
	_acc.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			usa_accion())
	_acc_l = sombra(letra("", 25, BLANCO, true, negra), 10)
	_acc_l.position = Vector2(-95, 126)
	_acc_l.size = Vector2(360, 34)
	_acc.add_child(_acc_l)
	_acc.visible = false
	raiz.add_child(_acc)

func accion(t: String) -> void:
	if t == _acc_t:
		return
	var antes := _acc_t
	_acc_t = t
	_acc.visible = t != ""
	_acc_l.text = t
	# que la letra no se salga por la derecha
	var w := negra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	_acc_l.position.x = 85.0 - 180.0 - maxf(0.0, w * 0.5 - 92.0 - orilla().y)
	if t != "" and antes == "":
		_acc.pivot_offset = Vector2(85, 62)
		_acc.scale = Vector2(0.6, 0.6)
		create_tween().tween_property(_acc, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func usa_accion() -> void:
	if _acc_t != "" and _acc.visible:
		Jugo.toca("toque", -8)
		Jugo.vibra(10)
		accion_usada.emit()

# ---------------------------------------------------------------- pláticas

func _arma_platica() -> void:
	_fondo = TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.03, 0.05, 0.0))
	g.set_color(1, Color(0.03, 0.03, 0.05, 0.86))
	g.add_point(0.45, Color(0.03, 0.03, 0.05, 0.52))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 128
	_fondo.texture = gt
	_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo.stretch_mode = TextureRect.STRETCH_SCALE
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.visible = false
	raiz.add_child(_fondo)
	_platica = VBoxContainer.new()
	_platica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_platica.add_theme_constant_override("separation", 6)
	_platica.visible = false
	raiz.add_child(_platica)
	_nom = sombra(letra("", 26, SOL, false, negra), 8)
	_platica.add_child(_nom)
	_txt = sombra(letra("", 34, BLANCO), 9)
	_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt.add_theme_constant_override("line_spacing", 2)
	_platica.add_child(_txt)
	_ops = GridContainer.new()
	_ops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ops.add_theme_constant_override("h_separation", 12)
	_ops.add_theme_constant_override("v_separation", 12)
	_platica.add_child(_ops)

func _pon_platica() -> void:
	var n := _ops.get_child_count()
	# acostado, las respuestas van en fila para no tapar la cara de quien pregunta
	var w := ancho(940.0 if n == 0 else 1160.0)
	_txt.custom_minimum_size.x = w
	_ops.columns = 1 if parado() or n < 2 else (2 if n in [2, 4] else 3)
	for b in _ops.get_children():
		b.custom_minimum_size.x = (w - 12.0 * (_ops.columns - 1)) / _ops.columns
	_platica.size = Vector2(w, 0)
	_platica.reset_size()
	var alto := _platica.get_combined_minimum_size().y
	var pie := 30.0 if not parado() else 74.0
	_platica.position = Vector2((raiz.size.x - w) * 0.5, raiz.size.y - alto - pie)
	_fondo.position = Vector2(0, _platica.position.y - 96)
	_fondo.size = Vector2(raiz.size.x, raiz.size.y - _fondo.position.y)

const NOMBRES := {"walter": "Walter", "theo": "Theo", "marsh": "Prof. Marsh", "amina": "Amina", "ravi": "Ravi", "jiwoo": "Ji-woo", "nour": "Nour", "kai": "Kai", "zara": "Zara", "daniel": "Daniel", "eleanor": "Eleanor", "odette": "Odette", "tomasz": "Tomasz", "adrian": "Adrián", "barre": "El señor que barre", "yo": ""}

func nombre(q: String) -> String:
	return Partida.v.get("nombre", "Tú") if q == "yo" else str(NOMBRES.get(q, q.capitalize()))

func _linea(q: String, t: String, g: String) -> void:
	ocupado = true
	accion("")
	t = Partida.texto(t)
	for b in _ops.get_children():
		_ops.remove_child(b)
		b.queue_free()
	var q3 := "walter" if q == "barre" else q
	if q != "" and d:
		d._camara_dialogo(q3, g)
	_nom.visible = q != "" and t != ""
	_txt.visible = t != ""
	_nom.text = nombre(q)
	_nom.add_theme_color_override("font_color", SOL if q != "yo" else Color("9fd4ff"))
	_txt.text = t
	_txt.visible_characters = 0
	_fondo.visible = true
	_platica.visible = true
	_pon_platica()
	Persona.habla_texto = t if q != "" else ""
	Persona.habla_inicio = Persona.ahora()
	bita.leyo(t)

## Una línea. Pasa sola cuando ya dio tiempo de leerla; con un toque pasa antes.
func di(q: String, t: String, g := "", seg := -1.0) -> void:
	await _linea(q, t, g)
	var n := _txt.text.length()
	var dura := seg if seg >= 0.0 else clampf(n / 15.5 + 0.75, 1.5, 6.5)
	await _corre_letras(n)
	espera = {"tipo": "linea", "n": n, "cb": func(_i): _tocado = true}
	await pausa(dura - n / 90.0)
	espera = {}

func _corre_letras(n: int) -> void:
	_tocado = false
	var c := 0.0
	var a := 0
	while c < n and not _tocado:
		await get_tree().process_frame
		c += get_process_delta_time() * 90.0
		_txt.visible_characters = int(c)
		if int(c) / 6 != a:
			a = int(c) / 6
			Jugo.toca("letra", -25, randf_range(0.9, 1.15))
	_txt.visible_characters = -1

## Espera seg segundos, o hasta que toquen la pantalla
func pausa(seg: float, corta := true) -> bool:
	_tocado = false
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
		if corta and _tocado and t > 0.12:
			bita.ev("salto", {})
			return true
	return false

## Alguien pregunta y contestas. La pregunta y las respuestas se ven juntas.
func elige(q: String, t: String, ops: Array, g := "", tuyo := true) -> int:
	await _linea(q, t, g)
	var n := _txt.text.length()
	await _corre_letras(n)
	var bs := []
	for i in ops.size():
		var b := boton(Partida.texto(str(ops[i])), func(): _elegido.emit(i))
		_ops.add_child(b)
		b.modulate.a = 0.0
		bs.append(b)
	_pon_platica()
	await get_tree().process_frame
	_pon_platica()
	for i in bs.size():
		create_tween().tween_property(bs[i], "modulate:a", 1.0, 0.16).set_delay(i * 0.05)
	espera = {"tipo": "opciones", "n": ops.size(), "largo": ops.reduce(func(a, x): return a + str(x).length(), 0), "cb": func(i): _elegido.emit(i)}
	var t0 := bita.t
	var modo := bita.modo("decide")
	var r: int = await _elegido
	bita.modo(modo)
	espera = {}
	bita.ev("elige", {"n": ops.size(), "yo": tuyo, "tardo": bita.t - t0, "que": str(ops[r]).left(40)})
	for i in bs.size():
		if i != r and is_instance_valid(bs[i]):
			bs[i].modulate.a = 0.0
	await get_tree().create_timer(0.16).timeout
	return r

func cierra() -> void:
	_platica.visible = false
	_fondo.visible = false
	ocupado = false
	Persona.habla_texto = ""

## Pregunta chica mientras sigues andando: dos botones abajo. Si no contestas, se va (regresa -1).
func al_paso(ops: Array, seg := 7.0) -> int:
	var h := (VBoxContainer.new() if parado() else HBoxContainer.new()) as BoxContainer
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(h)
	var w := ancho(820)
	var r := [-1]
	for i in ops.size():
		var b := boton(("%d  " % (i + 1) if not tactil else "") + Partida.texto(str(ops[i])), func(): r[0] = i, BLANCO, 25)
		b.custom_minimum_size.x = w if parado() else (w - 12.0 * (ops.size() - 1)) / ops.size()
		h.add_child(b)
	await get_tree().process_frame
	h.reset_size()
	h.position = Vector2((raiz.size.x - h.size.x) * 0.5, raiz.size.y - h.size.y - (34.0 if not parado() else 300.0))
	h.modulate.a = 0.0
	create_tween().tween_property(h, "modulate:a", 1.0, 0.18)
	espera = {"tipo": "opciones", "n": ops.size(), "largo": 40, "cb": func(i): r[0] = i}
	_teclas = func(i: int): if i < ops.size(): r[0] = i
	var t := 0.0
	while r[0] < 0 and t < seg:
		await get_tree().process_frame
		t += get_process_delta_time()
	espera = {}
	_teclas = Callable()
	h.queue_free()
	if r[0] >= 0:
		bita.ev("elige", {"n": ops.size(), "yo": true, "que": str(ops[r[0]]).left(40)})
	return r[0]

var _teclas := Callable()

## Lo que alguien dice sin detenerte: letrero que va con su cabeza
func globo(p: Node3D, t: String, seg := -1.0, alto := 2.12) -> void:
	t = Partida.texto(t)
	for g in _globos:
		if is_instance_valid(g.l) and g.p == p:
			g.l.queue_free()
	_globos = _globos.filter(func(g): return is_instance_valid(g.l) and g.p != p)
	var l := PanelContainer.new()
	l.add_theme_stylebox_override("panel", caja(Color(BLANCO, 0.96), 20, Vector2(20, 9)))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := letra(t, 27, Color("1b1d24"), true)
	x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	x.custom_minimum_size.x = minf(negra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 6, 430)
	l.add_child(x)
	raiz.add_child(l)
	raiz.move_child(l, capa_juego.get_index())
	l.reset_size()
	l.modulate.a = 0.0
	l.pivot_offset = l.size * Vector2(0.5, 1.0)
	l.scale = Vector2(0.7, 0.7)
	var w := l.create_tween()
	w.tween_property(l, "modulate:a", 1.0, 0.12)
	w.parallel().tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	w.tween_interval(seg if seg > 0.0 else clampf(t.length() / 15.0 + 1.0, 1.8, 6.0))
	w.tween_property(l, "modulate:a", 0.0, 0.2)
	w.tween_callback(l.queue_free)
	_globos.append({"l": l, "p": p, "alto": alto})
	bita.leyo(t)
	Jugo.toca("letra", -14, 0.9)

func sin_globos() -> void:
	for g in _globos:
		if is_instance_valid(g.l):
			g.l.queue_free()
	_globos.clear()

func _mueve_globos() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	for g in _globos:
		if not is_instance_valid(g.l) or not is_instance_valid(g.p):
			continue
		var q: Vector3 = g.p.global_position + Vector3(0, g.alto, 0)
		if c.is_position_behind(q):
			g.l.position = Vector2(-2000, 0)
			continue
		var s := c.unproject_position(q)
		var l: Control = g.l
		l.position = Vector2(clampf(s.x - l.size.x * 0.5, 16, raiz.size.x - l.size.x - 16), clampf(s.y - l.size.y - 8, 80, raiz.size.y - 260))

# ---------------------------------------------------------------- avisos y letreros

func aviso(t: String, icono := "") -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", caja(Color(NOCHE, 0.80), 16, Vector2(20, 9)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := letra(Partida.texto(t), 25, BLANCO, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = minf(fuente.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 8, ancho(760) - 60)
	p.add_child(l)
	_avisos.add_child(p)
	while _avisos.get_child_count() > 2:
		var v := _avisos.get_child(0)
		_avisos.remove_child(v)
		v.queue_free()
	p.modulate.a = 0.0
	bita.leyo(t)
	var w := p.create_tween()
	w.tween_property(p, "modulate:a", 1.0, 0.2)
	w.tween_interval(clampf(1.4 + t.length() * 0.055, 2.2, 6.0))
	w.tween_property(p, "modulate:a", 0.0, 0.3)
	w.tween_callback(p.queue_free)

## Letrero grande al centro, de una sola frase
func grande(t: String, sub := "", seg := 1.5, color := BLANCO, y := 0.36) -> void:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(v)
	var a := sombra(letra(Partida.texto(t), 66, color, true, negra), 14)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.custom_minimum_size.x = ancho(1100)
	v.add_child(a)
	if sub != "":
		var b := sombra(letra(Partida.texto(sub), 30, BLANCO, true), 9)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = minf(ancho(1100), fuente.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 44)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_stylebox_override("normal", caja(Color(NOCHE, 0.72), 14, Vector2(18, 7)))
		v.add_child(b)
	v.reset_size()
	v.position = Vector2((raiz.size.x - v.size.x) * 0.5, raiz.size.y * y - v.size.y * 0.5)
	v.pivot_offset = v.size * 0.5
	v.scale = Vector2(0.75, 0.75)
	v.modulate.a = 0.0
	bita.leyo(t + " " + sub)
	var w := create_tween()
	w.tween_property(v, "modulate:a", 1.0, 0.10)
	w.parallel().tween_property(v, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	w.tween_interval(seg)
	w.tween_property(v, "modulate:a", 0.0, 0.22)
	w.tween_callback(v.queue_free)
	await w.finished

## Palabra que salta en un punto (del mundo o de la pantalla) y se va
func salta(t: String, p, color := BLANCO, tam := 44) -> void:
	var s: Vector2
	if p is Vector3:
		var c := get_viewport().get_camera_3d()
		if c == null or c.is_position_behind(p):
			return
		s = c.unproject_position(p)
	else:
		s = p
	var l := sombra(letra(t, tam, color, true, negra), 11)
	raiz.add_child(l)
	l.reset_size()
	l.position = (s - l.size * 0.5).clamp(Vector2(10, 70), raiz.size - l.size - Vector2(10, 60))
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(0.4, 0.4)
	l.rotation = randf_range(-0.06, 0.06)
	var w := l.create_tween()
	w.tween_property(l, "scale", Vector2(1.12, 1.12), 0.10).set_ease(Tween.EASE_OUT)
	w.tween_property(l, "scale", Vector2.ONE, 0.08)
	w.parallel().tween_property(l, "position:y", l.position.y - 46, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	w.parallel().tween_property(l, "modulate:a", 0.0, 0.32).set_delay(0.45)
	w.tween_callback(l.queue_free)

# ---------------------------------------------------------------- marcas en el mundo

func _dibuja_marcas() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null or ocupado or d == null or d.j == null:
		return
	var tam := raiz.size
	for m in marcas:
		var p: Vector3 = (m.p.global_position + Vector3(0, 2.7, 0)) if m.p is Node3D else m.p
		var lejos := Vector2(p.x - d.j.global_position.x, p.z - d.j.global_position.z).length()
		var s := c.unproject_position(p)
		var detras := c.is_position_behind(p)
		if detras:
			s = tam - s
			s.y = tam.y
		var mar := Vector2(64, 120)
		var q := s.clamp(mar, tam - Vector2(64, 190))
		if q.x < 200.0:
			q.y = maxf(q.y, 172.0)       # arriba a la izquierda vive el reloj
		var fuera := q.distance_to(s) > 4.0 or detras
		var r := 34.0 if lejos > 10.0 else 28.0
		if fuera:
			var dir := (s - tam * 0.5).normalized()
			_marcas.draw_colored_polygon([q + dir * (r + 20), q + dir.rotated(0.55) * (r + 3), q + dir.rotated(-0.55) * (r + 3)], BLANCO)
		else:
			_marcas.draw_colored_polygon([q + Vector2(0, r + 17), q + Vector2(-13, r - 5), q + Vector2(13, r - 5)], BLANCO)
		pinta_sello(_marcas, q, r, m.icono, m.color)
		if lejos > 6.0:
			var t := "%d m" % int(lejos)
			_marcas.draw_string_outline(negra, q + Vector2(-60, -r - 11), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, 8, Color(0, 0, 0, 0.6))
			_marcas.draw_string(negra, q + Vector2(-60, -r - 11), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 24, BLANCO)

func _process(_dt: float) -> void:
	_mueve_globos()
	if not marcas.is_empty() or _marcas.visible:
		_marcas.queue_redraw()
	if _platica.visible:
		_pon_platica()

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int = ev.physical_keycode
		if k >= KEY_1 and k <= KEY_6:
			var i := k - KEY_1
			if _teclas.is_valid():
				_teclas.call(i)
				get_viewport().set_input_as_handled()
			elif _platica.visible and i < _ops.get_child_count():
				Jugo.toca("toque", -9)
				_elegido.emit(i)
				get_viewport().set_input_as_handled()
		elif k in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			_tocado = true
			_toque.emit()
			if k == KEY_E and not ocupado and _acc_t != "":
				usa_accion()
				get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_tocado = true
		_toque.emit()
