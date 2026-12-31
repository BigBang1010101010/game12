extends RefCounted
## Portada: tú, en la puerta de tu dormitorio, a las 7:58. Un toque y ya estás jugando.

var u: UnDia
var ui: HoraUI
var d: Director
var _k := 0
var _tinte := 1
var _v: Control
var _giro := 0.0

func correr(x: UnDia) -> int:
	u = x
	ui = u.ui
	d = u.d
	u.bita.que = "portada"
	u.bita.set_process(false)
	d.gente.visible = true
	d.m.adentro(false)
	d.m.poner_hora(8.0)
	u._nuevo_vestido = true
	_k = randi() % u.T.looks.size() if u.robot == null else 0
	_ponte()
	var p := donde(u)
	d.j.visible = true
	d.j.llevar(p[0], p[1])
	d.j.libre = false
	d.m.seguir(p[0])
	_camara(p)
	d.son.ambientes({"aves_viento": -20.0})
	d.son.musica("musica_manana", -15)
	var r := [-1]
	_pinta(r)
	d.ui.fundido(0.0, 1.2)
	var hay: bool = u.robot == null and Partida._leer() is Dictionary and Partida._leer().get("v", {}).get("escena", "") == "undia" and Partida._leer().v.get("undia", {}).get("paso", "fin") not in ["prologo", "fin"]
	if hay:
		_boton_seguir(r)
	if u.robot:
		# RECURSOS=1: se pone todas las caras y colores, para saber qué archivos ocupa la versión web
		if OS.has_environment("RECURSOS"):
			for q in u.T.looks.size():
				_k = q
				_tinte = q % u.T.tintes.size()
				_ponte()
				await u.get_tree().process_frame
			_k = int(OS.get_environment("RECURSOS")) % u.T.looks.size()
			_ponte()
		await u.espera(0.4 if not OS.has_environment("FOTOS") else 2.2)
		r[0] = 0
	while r[0] < 0:
		await u.get_tree().process_frame
		_camara(p)
	_v.queue_free()
	u.bita.set_process(true)
	if r[0] == 1:
		await u._completo()   # para seguir donde iba hacen falta los demás lugares
		await d.ui.fundido(1.0, 0.3)
		Partida.cargar()
		var i := u._retoma()
		d.armario.refrescar()
		d.vestir_jugador()
		u.arregla_montones()
		d.m.poner_hora(9.2)
		d.j.llevar(u.suelo(Vector3(-34, 0, 6)), PI / 2)
		ui_lista()
		d.ui.fundido(0.0, 0.4)
		return i
	u._nuevo()
	return 0

func ui_lista() -> void:
	ui.b_libreta.set_meta("ya", 1)

## Dónde está la puerta y hacia dónde se sale
static func donde(x: UnDia) -> Array:
	var a := x.d.m.punto("puerta_dormitorio")
	var b := x.d.m.punto("mira_dormitorio")
	var afuera := (a - b)
	afuera.y = 0.0
	afuera = afuera.normalized()
	return [x.suelo(a + afuera * 0.5), atan2(-afuera.x, -afuera.z), afuera]

func _camara(p: Array) -> void:
	var af: Vector3 = p[2]
	var t := Time.get_ticks_msec() * 0.001
	var par := ui.parado()
	# la cámara ve hacia la puerta: su derecha es la izquierda de quien sale
	var der := (-af).cross(Vector3.UP)
	var c: Vector3 = p[0] + af * (3.4 if not par else 3.3) - der * (0.55 if not par else 0.25) + Vector3(0, 1.45 + 0.02 * sin(t * 0.6), 0)
	var mira: Vector3 = p[0] + Vector3(0, 1.08 if not par else 1.28, 0) - (der * (0.72 if not par else 0.0))
	d.cine.look_at_from_position(c, mira)
	d.cine.fov = 40 if not par else 34
	d.cine.current = true
	d.retrato.sujeto = p[0] + Vector3(0, 1.6, 0)

func _ponte() -> void:
	var l: Dictionary = u.T.looks[_k]
	Partida.v.genero = l.g
	Partida.v.cuerpo = l.cuerpo
	Partida.v.erase("raza")
	if l.has("raza"):
		Partida.v.merge({"raza": 1, "madre": "mariana", "padre": "andres"}, true)
	Partida.v.tinte = u.T.tintes[_tinte]
	Partida.v.erase("ropa")
	d.armario.refrescar()
	d.vestir_jugador()
	d.j.persona.tocar("Quieto", 0.0)

func _pinta(r: Array) -> void:
	_v = Control.new()
	_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(_v)
	var par := ui.parado()
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var o := ui.orilla().x
	var c := VBoxContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_theme_constant_override("separation", 14)
	_v.add_child(c)
	var w := W - 72.0 if par else 520.0
	var t := ui.sombra(ui.letra("Un día", 118, HoraUI.BLANCO, par, ui.negra), 16)
	t.add_theme_constant_override("line_spacing", -20)
	c.add_child(t)
	var s := ui.sombra(ui.letra("Harvard, primer año. Alguien está escribiendo lo que haces.", 31, HoraUI.BLANCO, par), 10)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size.x = w
	c.add_child(s)
	c.position = Vector2(56 + o, 74) if not par else Vector2(36, 86)
	c.custom_minimum_size.x = w
	# abajo: quién eres
	var a := VBoxContainer.new()
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.add_theme_constant_override("separation", 16)
	a.custom_minimum_size.x = w
	_v.add_child(a)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER if par else BoxContainer.ALIGNMENT_BEGIN
	a.add_child(fila)
	var cambia := func(k: int):
		_k = (_k + k + u.T.looks.size()) % u.T.looks.size()
		_ponte()
		Jugo.toca("papel", -12, 1.3)
	var b1 := ui.boton("Otra cara", func(): cambia.call(1), Color("2b3140"), 26)
	b1.custom_minimum_size.x = 190
	fila.add_child(b1)
	for i in u.T.tintes.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(54 if not par else 62, 74)
		for e in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
		b.draw.connect(func():
			var q := b.size * 0.5
			b.draw_circle(q + Vector2(0, 2), 26, Color(0, 0, 0, 0.35), true, -1.0, true)
			b.draw_circle(q, 25 if i == _tinte else 21, HoraUI.BLANCO, true, -1.0, true)
			b.draw_circle(q, 19 if i == _tinte else 18, Color(u.T.tintes[i]), true, -1.0, true))
		b.pressed.connect(func():
			_tinte = i
			_ponte()
			Jugo.toca("toque", -9)
			for x in fila.get_children():
				x.queue_redraw())
		fila.add_child(b)
	var fila2 := HBoxContainer.new()
	fila2.add_theme_constant_override("separation", 14)
	a.add_child(fila2)
	if str(Partida.v.get("nombre", "")) == "":
		Partida.v.nombre = "Alex"
	var bn: Button
	bn = ui.boton("Me llamo Alex", func():
		_v.visible = false
		var n: String = await teclado(ui, str(Partida.v.nombre))
		_v.visible = true
		if n != "":
			Partida.v.nombre = n
			bn.text = "Me llamo " + n, Color("2b3140"), 26)
	bn.text = "Me llamo " + str(Partida.v.nombre)
	bn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila2.add_child(bn)
	var go := ui.boton("Salir. Ya es tarde.", func(): r[0] = 0, HoraUI.SABOR.cuerpo, 34)
	go.custom_minimum_size = Vector2(w, 92)
	a.add_child(go)
	var pie := ui.sombra(ui.letra("Dura menos de una hora. Se guarda solo. Juego de ficción, sin relación con Harvard." if not par else "Dura menos de una hora. Se guarda solo.\nJuego de ficción, sin relación con Harvard.", 22, Color(1, 1, 1, 0.85), par), 7)
	pie.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pie.custom_minimum_size.x = w
	a.add_child(pie)
	a.reset_size()
	a.position = Vector2(56 + o, H - a.get_combined_minimum_size().y - 34) if not par else Vector2(36, H - a.get_combined_minimum_size().y - 60)
	ui.espera = {"tipo": "portada", "n": 1, "cb": func(_i): r[0] = 0}

func _boton_seguir(r: Array) -> void:
	var b := ui.boton("Seguir donde iba", func(): r[0] = 1, HoraUI.SOL, 26)
	b.custom_minimum_size.x = 300
	_v.add_child(b)
	b.position = Vector2(ui.raiz.size.x - 340 - ui.orilla().y, 40) if not ui.parado() else Vector2(ui.raiz.size.x * 0.5 - 150, 360)

## Teclado propio: el del teléfono no siempre sale en una página
static func teclado(ui: HoraUI, ini: String) -> String:
	var f := Papel.velo(ui, 0.6)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	f.add_child(v)
	var est := {"t": "", "ya": false}
	var l := ui.letra(ini + "_", 64, HoraUI.PAPEL, true, ui.lapiz)
	v.add_child(l)
	var W := ui.ancho(1000)
	var pon := func(k: String):
		if k == "<":
			est.t = est.t.left(-1)
		elif est.t.length() < 14:
			est.t += k.to_upper() if est.t == "" or est.t.ends_with(" ") else k.to_lower()
		l.text = (est.t if est.t != "" else "") + "_"
	for fila in ["QWERTYUIOP", "ASDFGHJKLÑ", "ÁZXCVBNMÉ<", "ÍÓÚ"]:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 5)
		v.add_child(h)
		for k in fila:
			var b := ui.boton("←" if false else k, func(): pon.call(k), HoraUI.BLANCO, 30)
			b.custom_minimum_size = Vector2(minf((W - 50) / 10.0, 84), 70)
			for e in ["normal", "hover", "pressed"]:
				(b.get_theme_stylebox(e) as StyleBoxFlat).content_margin_left = 2
				(b.get_theme_stylebox(e) as StyleBoxFlat).content_margin_right = 2
			if k == "<":
				b.text = "borra"
				b.add_theme_font_size_override("font_size", 22)
			h.add_child(b)
		if fila == "ÍÓÚ":
			var e2 := ui.boton("espacio", func(): pon.call(" "), HoraUI.BLANCO, 24)
			e2.custom_minimum_size = Vector2(200, 70)
			h.add_child(e2)
			var ok := ui.boton("Listo", func(): est.ya = true, HoraUI.SABOR.cuerpo, 28)
			ok.custom_minimum_size = Vector2(180, 70)
			h.add_child(ok)
	var tec := TeclaFisica.new()
	tec.f = func(ev: InputEventKey):
		if ev.keycode == KEY_BACKSPACE:
			pon.call("<")
		elif ev.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			est.ya = true
		elif ev.unicode > 32 and char(ev.unicode).to_upper() in "ABCDEFGHIJKLMNÑOPQRSTUVWXYZÁÉÍÓÚÜ":
			pon.call(char(ev.unicode))
		elif ev.unicode == 32:
			pon.call(" ")
	f.add_child(tec)
	while not est.ya:
		await ui.get_tree().process_frame
	await Papel.quita(ui, f)
	return str(est.t).strip_edges()

class TeclaFisica extends Node:
	var f: Callable
	func _input(ev: InputEvent) -> void:
		if ev is InputEventKey and ev.pressed:
			f.call(ev)
			get_viewport().set_input_as_handled()
