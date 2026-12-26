extends CanvasLayer
class_name Interfaz
## Todo lo que se ve encima del mundo. Tinta calida, papel y laton.

signal _sigue
signal _elegido(i: int)
signal volver_inicio
const TINTA := Color("1b1311")
const CREMA := Color("f4ead8")
const PAPEL := Color("efe3ca")
const VINO := Color("9b2335")
const LATON := Color("d0a350")
const GRIS := Color("b9aa97")
const NOMBRES := {"walter": "Walter Boyle", "theo": "Theo", "grace": "Grace Lindqvist", "marsh": "Prof. Helen Marsh", "amina": "Amina", "ravi": "Ravi", "camila": "Camila", "jiwoo": "Ji-woo", "nour": "Nour", "lucia": "Lucía", "ines": "Inés", "recepcion": "Recepción", "voz": "", "nota": ""}

static var APODOS := {"zara": "Zara", "kai": "Kai", "daniel": "Daniel"}   # se agregan profesores y companeros

var serif: FontFile
var tema: Theme
var raiz: Control
var tunel: ColorRect
var ocupado := false            # hay un dialogo, carta o reto en pantalla
var en_pausa := false
var sonido
var camara: Callable
var _panel: PanelContainer
var _nombre: Label
var _texto: RichTextLabel
var _sigue_lbl: Label
var _ops: VBoxContainer
var _escribiendo := false
var _prompt: PanelContainer
var _prompt_lbl: Label
var _obj: Label
var _obj_caja: VBoxContainer
var _hora: Label
var _marca: Control
var _meta = null
## punto intermedio (una puerta) cuando el objetivo esta en otro cuarto; lo pone el Director
var guia = null
var _menu: Control
var _tun := 0.0
var hablante := ""
var opciones_visibles: Array = []
var capa_reto: Control
var firmando := false
var _hud_on := true
var _cap_t := 0.0

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	serif = load("res://demo/fuentes/GoudyBookletter1911.otf")
	_tema()
	var ct := CanvasLayer.new()
	ct.layer = 5
	add_child(ct)
	tunel = ColorRect.new()
	tunel.set_anchors_preset(Control.PRESET_FULL_RECT)
	tunel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://demo/codigo/tunel.gdshader")
	tunel.material = m
	ct.add_child(tunel)
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = tema
	add_child(raiz)
	capa_reto = Control.new()
	capa_reto.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa_reto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(capa_reto)
	_hud()
	_dialogo()

static func caja(c: Color, r := 10, borde := Color.TRANSPARENT, g := 0, m := 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = borde
	s.set_border_width_all(g)
	s.content_margin_left = m
	s.content_margin_right = m
	s.content_margin_top = m * 0.6
	s.content_margin_bottom = m * 0.6
	s.anti_aliasing = true
	return s

func _tema() -> void:
	tema = Theme.new()
	tema.default_font = serif
	tema.default_font_size = 24
	tema.set_color("font_color", "Label", CREMA)
	tema.set_color("default_color", "RichTextLabel", CREMA)
	for e in [["normal", Color("2c1f1bdd"), Color("6b5138")], ["hover", Color("5a1c27f2"), LATON], ["pressed", Color("7a2231"), LATON], ["focus", Color.TRANSPARENT, LATON], ["disabled", Color("2c1f1b88"), Color("4a3a2c")]]:
		tema.set_stylebox(e[0], "Button", caja(e[1], 8, e[2], 1, 18))
	tema.set_color("font_color", "Button", CREMA)
	tema.set_color("font_hover_color", "Button", Color.WHITE)
	tema.set_color("font_disabled_color", "Button", Color("8a7d6e"))
	tema.set_stylebox("panel", "PanelContainer", caja(Color("1b1311e6"), 12, Color("6b5138"), 1, 24))
	tema.set_stylebox("normal", "LineEdit", caja(Color("f4ead8"), 6, LATON, 1, 14))
	tema.set_stylebox("focus", "LineEdit", caja(Color("ffffff"), 6, VINO, 2, 14))
	tema.set_color("font_color", "LineEdit", TINTA)
	tema.set_color("caret_color", "LineEdit", VINO)
	tema.set_color("font_placeholder_color", "LineEdit", Color("8a7d6e"))

## En el telefono la letra chica crece: 17 puntos de la pantalla de una PC ahi no se leen
static var grande := OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_environment("GRANDE")
static func _tam(t: int) -> int:
	return t if not grande else (t + 4 if t < 19 else (t + 3 if t < 26 else t))

func etiqueta(t: String, tam := 24, color := CREMA, centro := false) -> Label:
	tam = _tam(tam)
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func boton(t: String, f: Callable, tam := 24) -> Button:
	tam = _tam(tam)
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", tam)
	b.pressed.connect(func():
		suena("toque", -8)
		f.call())
	b.focus_mode = Control.FOCUS_NONE
	return b

func suena(n: String, db := 0.0, tono := 1.0) -> void:
	if sonido:
		sonido.toca(n, db, tono)

func _sombra(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.035, 0.72))
	l.add_theme_constant_override("outline_size", 7)

func _hud() -> void:
	_obj_caja = VBoxContainer.new()
	_obj_caja.position = Vector2(34 + Graficos.orillas(get_viewport()).x, 26)
	_obj_caja.add_theme_constant_override("separation", 0)
	_obj_caja.modulate.a = 0.0
	_obj_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_obj_caja)
	_hora = etiqueta("", 22, LATON)
	_obj = etiqueta("", 26)
	_sombra(_hora)
	_sombra(_obj)
	_obj_caja.add_child(_hora)
	_obj_caja.add_child(_obj)
	_marca = Control.new()
	_marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marca.draw.connect(func():
		_marca.draw_colored_polygon([Vector2(0, -13), Vector2(10, 0), Vector2(0, 13), Vector2(-10, 0)], Color(0.1, 0.05, 0.05, 0.55))
		_marca.draw_colored_polygon([Vector2(0, -9), Vector2(7, 0), Vector2(0, 9), Vector2(-7, 0)], LATON))
	var ml := etiqueta("", 18, CREMA, true)
	ml.name = "L"
	ml.position = Vector2(-60, 14)
	ml.size = Vector2(120, 24)
	_sombra(ml)
	_marca.add_child(ml)
	_marca.visible = false
	raiz.add_child(_marca)
	_prompt = PanelContainer.new()
	_prompt.add_theme_stylebox_override("panel", caja(Color("1b1311d9"), 22, LATON, 1, 20))
	_prompt_lbl = etiqueta("", 23)
	_prompt.add_child(_prompt_lbl)
	_prompt.visible = false
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_prompt)

func _dialogo() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", caja(Color("1b1311ea"), 14, Color("7d6040"), 1, 30))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(v)
	_nombre = etiqueta("", 21, LATON)
	v.add_child(_nombre)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.custom_minimum_size = Vector2(820, 64)
	_texto.add_theme_font_size_override("normal_font_size", 27)
	_texto.add_theme_constant_override("line_separation", 3)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_texto)
	_ops = VBoxContainer.new()
	_ops.add_theme_constant_override("separation", 7)
	v.add_child(_ops)
	_sigue_lbl = etiqueta("E  continuar", 17, GRIS)
	_sigue_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_sigue_lbl)
	_panel.visible = false

func _process(dt: float) -> void:
	var t: float = Partida.num("tunel") * Partida.cfg.tunel
	_tun = move_toward(_tun, t, dt * 0.35)
	tunel.material.set_shader_parameter("fuerza", _tun)
	tunel.visible = _tun > 0.005 or tunel.material.get_shader_parameter("fundido") > 0.001
	# en el navegador, Esc suelta el raton antes de avisar al juego: se toma como pausa
	if OS.has_feature("web"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_cap_t += dt
		else:
			if _cap_t > 1.0 and not ocupado and not en_pausa and _hud_on:
				pausa(true)
			_cap_t = 0.0
	var tam := raiz.size
	if _panel.visible:
		_panel.reset_size()
		_panel.position = Vector2((tam.x - _panel.size.x) * 0.5, tam.y - _panel.size.y - 34)
	_obj_caja.visible = _hud_on and not ocupado
	if _prompt.visible:
		_prompt.reset_size()
		_prompt.position = Vector2((tam.x - _prompt.size.x) * 0.5, tam.y - 118)
	_marca.visible = false
	if _meta != null and not ocupado:
		var c := get_viewport().get_camera_3d()
		var p: Vector3 = _meta.global_position + Vector3(0, 2.15, 0) if _meta is Node3D else _meta
		var lejos := c.global_position.distance_to(p) if c else 0.0
		if guia != null:
			p = guia
		if c:
			var d := c.global_position.distance_to(p)
			var detras := c.is_position_behind(p)
			var s := c.unproject_position(p)
			if detras:
				s = tam - s
				s.y = tam.y
			s = s.clamp(Vector2(60, 110), tam - Vector2(60, 150))
			# adentro de un edificio el campus queda a kilometros: esa flecha no sirve de nada
			_marca.visible = d > 2.2 and lejos < 1500.0
			_marca.position = s
			_marca.get_node("L").text = "%d m" % int(lejos) if lejos > 8 else ""

## La demo de una hora pinta sus propios avisos
var avisa := Callable()
var avisa_nota := Callable()
var globo := Callable()

func mostrar_aviso(t: String) -> void:
	if avisa.is_valid():
		avisa.call(t)
		return
	_prompt.visible = t != "" and not ocupado
	_prompt_lbl.text = "E   " + t if not t.begins_with("Haz clic") and not Tactil.activo else t

func objetivo(t: String, meta = null, hora := "") -> void:
	_meta = meta
	if hora != "":
		_hora.text = hora
	if _obj.text != t:
		_obj.text = t
		var w := create_tween()
		_obj_caja.modulate.a = 0.0
		w.tween_property(_obj_caja, "modulate:a", 1.0 if t != "" else 0.0, 0.8)

func hud(ver: bool) -> void:
	_hud_on = ver

var _fund := 0

## El ultimo fundido manda: si dos se encimaban, la pantalla se quedaba a oscuras
func fundido(a: float, t := 0.8) -> void:
	_fund += 1
	var mio := _fund
	var m: ShaderMaterial = tunel.material
	var de: float = m.get_shader_parameter("fundido") if m.get_shader_parameter("fundido") != null else 0.0
	if t <= 0.0 or (avisa.is_valid() and absf(de - a) < 0.004):
		m.set_shader_parameter("fundido", a)
		return
	var w := create_tween()
	w.tween_method(func(x):
		if mio == _fund:
			m.set_shader_parameter("fundido", x), de, a, t)
	await w.finished

var _titulo_vivo: Control

func titular(a: String, b := "", t := 2.6) -> void:
	var v := VBoxContainer.new()
	_titulo_vivo = v
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(v)
	var l := etiqueta(a, 62, CREMA, true)
	_sombra(l)
	v.add_child(l)
	if b != "":
		var l2 := etiqueta(b, 28, LATON, true)
		_sombra(l2)
		v.add_child(l2)
	v.modulate.a = 0.0
	var w := create_tween()
	w.tween_property(v, "modulate:a", 1.0, 0.7)
	w.tween_interval(t)
	w.tween_property(v, "modulate:a", 0.0, 0.7)
	await w.finished
	v.queue_free()

## Frase que flota a un lado y se va, sin detener al jugador
func flota(t: String, x := 0.5, y := 0.35, color := CREMA, dura := 2.8, tam := 36) -> void:
	var l := etiqueta(t, tam, color, true)
	_sombra(l)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(l)
	l.reset_size()
	l.position = Vector2(raiz.size.x * x - l.size.x * 0.5, raiz.size.y * y)
	l.modulate.a = 0.0
	var w := create_tween()
	w.tween_property(l, "modulate:a", 0.95, 0.5)
	w.parallel().tween_property(l, "position:y", l.position.y - 16, dura + 1.0)
	w.tween_interval(maxf(dura - 1.2, 0.1))
	w.tween_property(l, "modulate:a", 0.0, 0.7)
	w.tween_callback(l.queue_free)

var _notas: Array[Control] = []

## Avisos cortos en tarjetas arriba, al centro: nunca encima de la cara de quien habla
func nota(t: String) -> void:
	if avisa_nota.is_valid():
		avisa_nota.call(t)
		return
	_notas = _notas.filter(func(n): return is_instance_valid(n))
	var c := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.075, 0.055, 0.05, 0.86)
	st.border_color = Color("8a6a34")
	st.set_border_width_all(1)
	st.set_corner_radius_all(9)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 5
	st.content_margin_bottom = 6
	c.add_theme_stylebox_override("panel", st)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := etiqueta(t, 19, Color("e7d3a8"), true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(l)
	raiz.add_child(c)
	c.reset_size()
	var y := 12.0 + _notas.size() * (c.size.y + 6.0)
	c.position = Vector2((raiz.size.x - c.size.x) * 0.5, y - 14.0)
	c.modulate.a = 0.0
	_notas.append(c)
	var w := create_tween()
	w.tween_property(c, "modulate:a", 1.0, 0.28)
	w.parallel().tween_property(c, "position:y", y, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	w.tween_interval(clampf(1.6 + t.length() * 0.045, 2.4, 5.0))
	w.tween_property(c, "modulate:a", 0.0, 0.45)
	w.tween_callback(c.queue_free)

func decir(q: String, t: String, g := "") -> void:
	ocupado = true
	# si hay un titulo en pantalla se deja leer sobre el lugar; la platica empieza cuando se va
	while is_instance_valid(_titulo_vivo) and _titulo_vivo.is_inside_tree():
		await get_tree().process_frame
	_prompt.visible = false
	hablante = q
	if camara.is_valid():
		camara.call(q, g)
	_panel.visible = true
	_nombre.visible = q not in ["nota", "voz"]
	_nombre.text = Partida.v.get("nombre", "Tú") if q == "yo" else APODOS.get(q, NOMBRES.get(q, q.capitalize()))
	if q == "telefono":
		_nombre.text = Partida.texto("<llama>")
	_nombre.add_theme_color_override("font_color", Color("e39a8e") if q == "yo" else LATON)
	_texto.text = "[i]" + t + "[/i]" if q in ["nota", "voz"] else t
	_texto.add_theme_color_override("default_color", Color("d9c9b0") if q in ["nota", "voz"] else CREMA)
	_texto.visible_characters = 0
	Persona.habla_texto = _texto.get_parsed_text() if q not in ["nota", "voz", "telefono", "telefono_w"] else ""
	Persona.habla_inicio = Persona.ahora()
	_sigue_lbl.visible = false
	_escribiendo = true
	var n := _texto.get_total_character_count()
	var c := 0.0
	var a := 0
	while _escribiendo and c < n:
		await get_tree().process_frame
		c += get_process_delta_time() * 52.0
		_texto.visible_characters = int(c)
		if int(c) / 4 != a and q not in ["nota", "voz"]:
			a = int(c) / 4
			suena("letra", -22, randf_range(0.9, 1.1))
	_escribiendo = false
	_texto.visible_characters = -1
	_sigue_lbl.text = "Toca para seguir" if Tactil.activo else "E  continuar"
	_sigue_lbl.visible = true
	await _sigue
	_sigue_lbl.visible = false
	if camara.is_valid():
		camara.call("", "")

func elegir(l: Array) -> int:
	ocupado = true
	_prompt.visible = false
	_panel.visible = true
	if _texto.text == "":
		_nombre.visible = false
	opciones_visibles = l
	var raton := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in l.size():
		var b := boton("%d   %s" % [i + 1, l[i]], func(): _elegido.emit(i), 23)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 820
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_ops.add_child(b)
	var r: int = await _elegido
	opciones_visibles = []
	for b in _ops.get_children():
		b.queue_free()
	Input.mouse_mode = raton
	return r

func cerrar_dialogo() -> void:
	_panel.visible = false
	_texto.text = ""
	ocupado = false
	hablante = ""

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_ESCAPE or ev.physical_keycode == KEY_P:
			pausa(not en_pausa)
			get_viewport().set_input_as_handled()
			return
		if en_pausa:
			return
		if not opciones_visibles.is_empty() and ev.physical_keycode >= KEY_1 and ev.physical_keycode < KEY_1 + opciones_visibles.size():
			suena("toque", -8)
			_elegido.emit(ev.physical_keycode - KEY_1)
			get_viewport().set_input_as_handled()
			return
		if ev.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			_avanza()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not en_pausa and opciones_visibles.is_empty():
		_avanza()

func _avanza() -> void:
	if _escribiendo:
		_escribiendo = false
	elif _panel.visible and _sigue_lbl.visible or _hoja:
		_sigue.emit.call_deferred()

var _hoja: Control

## Una hoja de papel para leer: cartas, cuadernos, listas
func carta(titulo: String, cuerpo: String, firma := "", inclina := -1.2, escrita := false) -> void:
	ocupado = true
	_prompt.visible = false
	_panel.visible = false
	var p := PanelContainer.new()
	var s := caja(PAPEL, 3, Color("cdbb97"), 1, 54)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 26
	p.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	if titulo != "":
		v.add_child(etiqueta(titulo, 30, VINO, not escrita))
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size.x = 620
	r.text = cuerpo
	r.add_theme_color_override("default_color", Color("2c211c"))
	r.add_theme_font_size_override("normal_font_size", 26 if escrita else 24)
	r.add_theme_constant_override("line_separation", 6)
	if escrita:
		var f := FontVariation.new()
		f.base_font = serif
		f.variation_transform = Transform2D(Vector2(1, 0.0), Vector2(0.22, 1), Vector2.ZERO)
		r.add_theme_font_override("normal_font", f)
		r.add_theme_color_override("default_color", Color("27365c"))
	v.add_child(r)
	if firma != "":
		var l := etiqueta(firma, 24, Color("2c211c"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.add_child(l)
	var k := etiqueta("Toca para guardarla" if Tactil.activo else "E  guardar", 17, Color("8b795f"))
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(k)
	raiz.add_child(p)
	p.reset_size()
	await get_tree().process_frame
	p.reset_size()
	p.position = (raiz.size - p.size) * 0.5
	p.pivot_offset = p.size * 0.5
	p.rotation_degrees = inclina
	p.modulate.a = 0.0
	p.scale = Vector2(0.94, 0.94)
	suena("papel", -4)
	var w := create_tween()
	w.tween_property(p, "modulate:a", 1.0, 0.35)
	w.parallel().tween_property(p, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await w.finished
	_hoja = p
	await _sigue
	_hoja = null
	var w2 := create_tween()
	w2.tween_property(p, "modulate:a", 0.0, 0.25)
	await w2.finished
	p.queue_free()
	ocupado = false

# ------------------------------------------------------------------ pausa

func pausa(si: bool) -> void:
	if si == en_pausa:
		return
	en_pausa = si
	get_tree().paused = si
	if _menu:
		_menu.queue_free()
		_menu = null
	if si:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_menu = menu_pausa()
	elif not ocupado:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not si:
		Partida.guardar()

func menu_pausa(inicio := false) -> Control:
	var f := ColorRect.new()
	f.color = Color("120c0bcc")
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 460
	p.add_child(v)
	v.add_child(etiqueta("Opciones" if inicio else "Pausa", 38, LATON, true))
	for x in [["Sensibilidad de la cámara", "sens", 0.3, 2.5], ["Volumen", "volumen", 0.0, 1.0], ["Intensidad de la visión de túnel", "tunel", 0.0, 1.0]]:
		v.add_child(etiqueta(x[0], 20, GRIS))
		var s := HSlider.new()
		s.min_value = x[2]
		s.max_value = x[3]
		s.step = 0.05
		s.value = Partida.cfg[x[1]]
		s.custom_minimum_size.y = 26
		s.value_changed.connect(func(n): 
			Partida.cfg[x[1]] = n
			if sonido:
				sonido.volumen())
		v.add_child(s)
	var cal := boton("", func(): pass, 20)
	var pinta := func(): cal.text = "Gráficos: " + ["ligeros", "normales", "altos"][int(Partida.cfg.calidad)]
	pinta.call()
	cal.pressed.connect(func():
		Partida.cfg.calidad = (int(Partida.cfg.calidad) + 1) % 3
		pinta.call()
		get_tree().call_group("calidad", "poner_calidad"))
	v.add_child(cal)
	if Graficos.es_app():
		var flu := boton("", func(): pass, 20)
		var pf := func(): flu.text = "Medidor de fluidez: " + ("sí" if Partida.cfg.get("medidor", false) else "no")
		pf.call()
		flu.pressed.connect(func():
			Partida.cfg.medidor = not Partida.cfg.get("medidor", false)
			pf.call())
		v.add_child(flu)
	if not Tactil.activo: v.add_child(etiqueta("WASD moverte   ·   Ratón o flechas mirar   ·   Shift correr\nE hablar, usar, bajar de la bici   ·   1 a 4 responder", 17, GRIS, true))
	if inicio:
		v.add_child(boton("Listo", func():
			Partida.guardar()
			f.queue_free()))
	else:
		v.add_child(boton("Seguir", func(): pausa(false)))
		v.add_child(boton("Volver al inicio", func():
			pausa(false)
			volver_inicio.emit(), 20))
	return f

## Firmar: se mantiene E (o el raton) y el nombre aparece letra por letra
func firma(t: String) -> void:
	ocupado = true
	_panel.visible = false
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", caja(PAPEL, 3, Color("cdbb97"), 1, 46))
	var v := VBoxContainer.new()
	p.add_child(v)
	var l := etiqueta(t, 64, Color("27365c"), true)
	var f := FontVariation.new()
	f.base_font = serif
	f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.28, 1), Vector2.ZERO)
	l.add_theme_font_override("font", f)
	l.custom_minimum_size = Vector2(520, 84)
	v.add_child(l)
	var r := ColorRect.new()
	r.color = Color("2c211c")
	r.custom_minimum_size = Vector2(520, 2)
	v.add_child(r)
	var k := etiqueta("Mantén E para firmar" if t != "Hoy" else "Mantén E para escribir la fecha", 19, Color("8b795f"), true)
	v.add_child(k)
	raiz.add_child(p)
	p.reset_size()
	p.position = (raiz.size - p.size) * 0.5
	var a := 0.0
	l.visible_characters = 0
	var antes := 0
	firmando = true
	await get_tree().process_frame
	while a < t.length() + 0.5:
		await get_tree().process_frame
		if Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			a += get_process_delta_time() * clampf(t.length() / 1.6, 2.5, 8.0)
		l.visible_characters = int(a)
		if int(a) != antes:
			antes = int(a)
			suena("letra", -8, 0.7 + randf() * 0.2)
	firmando = false
	k.text = " "
	suena("papel", -10)
	await get_tree().create_timer(0.9).timeout
	p.queue_free()
