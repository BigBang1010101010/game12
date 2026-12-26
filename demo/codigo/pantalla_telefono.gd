extends RefCounted
class_name PantallaTelefono
## El telefono en la mano: hora, apps, conversaciones con burbujas, la red Patio, el banco, llamadas a casa
## y la brujula. La logica vive en Telefono, Familia y Brujula.

const FONDO := Color("12161d")
const TARJ := Color("1d232d")
const AZUL := Color("3d6fb6")
const TENUE := Color("8f9bab")

static func abrir(s: Semestre, app := "") -> void:
	var ui := s.ui
	s.d.libre(false)
	ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if s._panel:
		s._panel.queue_free()
	var velo := ColorRect.new()
	velo.color = Color("0a090899")
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.raiz.add_child(velo)
	s._panel = velo
	velo.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			s._cerrar())
	var alto: float = ui.raiz.size.y - 28.0
	var marco := PanelContainer.new()
	var cj := StyleBoxFlat.new()
	cj.bg_color = FONDO
	cj.set_corner_radius_all(40)
	cj.border_color = Color("3a3f47")
	cj.set_border_width_all(7)
	cj.content_margin_left = 20
	cj.content_margin_right = 20
	cj.content_margin_top = 14
	cj.content_margin_bottom = 14
	cj.shadow_color = Color(0, 0, 0, 0.55)
	cj.shadow_size = 26
	marco.add_theme_stylebox_override("panel", cj)
	marco.mouse_filter = Control.MOUSE_FILTER_STOP
	marco.custom_minimum_size = Vector2(440, alto)
	marco.size = Vector2(440, alto)
	marco.position = Vector2((ui.raiz.size.x - 440) * 0.5, 14)
	velo.add_child(marco)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	marco.add_child(vb)
	# barra de arriba
	var h := HBoxContainer.new()
	var hora := s.campus.hora() if s.campus and s.campus.activo else 12.0
	var l := ui.etiqueta(CampusVivo.reloj_txt(hora), 17)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(ui.etiqueta("LTE  %d%%" % clampi(int(100.0 - (hora - 7.0) * 4.6), 9, 100), 14, TENUE))
	vb.add_child(h)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 9)
	sc.add_child(c)
	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 14)
	if app != "":
		pie.add_child(ui.boton("Inicio", func(): abrir(s), 16))
	pie.add_child(ui.boton("Guardar el teléfono", func(): s._cerrar(), 16))
	vb.add_child(pie)
	match app:
		"": _inicio(s, c)
		"mensajes": _mensajes(s, c)
		"patio": _patio(s, c)
		"casa": _casa(s, c)
		"banco": _banco(s, c)
		"fotos": _fotos(s, c)
		"brujula": _brujula(s, c)
		"contactos": _contactos(s, c)
		_:
			if app.begins_with("de:"):
				_chat(s, c, app.substr(3))

static func _t(s: Semestre, c: Control, t: String, tam := 17, col := Interfaz.CREMA, ancho := 376.0) -> Label:
	var l := s.ui.etiqueta(t, tam, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = ancho
	c.add_child(l)
	return l

static func _tarjeta(c: Control, col := TARJ) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Interfaz.caja(col, 14, Color(1, 1, 1, 0.05), 1, 13))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	return v

static func _inicio(s: Semestre, c: Control) -> void:
	var v := s.v
	var f := s.ui.etiqueta(Calendario.nombre(int(v.dia)), 19, TENUE, true)
	c.add_child(f)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	c.add_child(g)
	var nuevos: int = v.get("mensajes", []).filter(func(m): return int(m[2]) >= int(v.dia) - 1).size()
	for x in [["Mensajes", "mensajes", Color("3f8f5a"), nuevos], ["Llamar a casa", "casa", Color("b0533c"), 0], ["Patio", "patio", Color("8a4a8f"), 0], ["Banco", "banco", Color("2f6d7a"), 0], ["Contactos", "contactos", Color("b58a35"), 0], ["Fotos", "fotos", Color("a8553f"), 0], ["Agenda", "*agenda", Color("4b5f94"), 0]]:
		var b := Button.new()
		b.text = x[0]
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
		b.draw.connect(func(): _icono(b, str(x[1]), int(x[3])))
		b.custom_minimum_size = Vector2(118, 96)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_override("font", s.ui.serif)
		b.add_theme_font_size_override("font_size", 17)
		for e in [["normal", 0.0], ["hover", 0.12], ["pressed", -0.12], ["focus", 0.06]]:
			b.add_theme_stylebox_override(e[0], _arriba(Interfaz.caja((x[2] as Color).lightened(e[1]) if e[1] >= 0 else (x[2] as Color).darkened(-e[1]), 22, Color(1, 1, 1, 0.10), 1, 8)))
		b.pressed.connect(func():
			s.d.son.toca("toque", -10)
			if x[1] == "*agenda":
				s._cerrar()
				s.agenda()
			else:
				abrir(s, x[1]))
		g.add_child(b)
	var ns: Array = Vida.estado(v).noticias
	if not ns.is_empty():
		var t := _tarjeta(c)
		_t(s, t, "Se dice en el campus", 14, TENUE, 340)
		_t(s, t, str(ns[0][1]), 16, Interfaz.CREMA, 340)
	_t(s, c, "%d horas de pantalla este año" % Datos.n(v, "social.pantalla"), 14, TENUE)

static func _arriba(b: StyleBoxFlat) -> StyleBoxFlat:
	b.content_margin_top = 58
	return b

## Dibujo de cada app, arriba de su nombre
static func _icono(b: Button, q: String, n: int) -> void:
	var c := Vector2(b.size.x * 0.5, 33)
	var w := Color(1, 1, 1, 0.92)
	match q:
		"mensajes":
			b.draw_style_box(Interfaz.caja(w, 9, Color.TRANSPARENT, 0, 0), Rect2(c - Vector2(20, 15), Vector2(40, 26)))
			b.draw_colored_polygon([c + Vector2(-10, 10), c + Vector2(0, 10), c + Vector2(-12, 20)], w)
			for i in 3:
				b.draw_circle(c + Vector2(-10 + i * 10, -2), 2.6, Color("3f8f5a"))
		"casa":
			b.draw_colored_polygon([c + Vector2(-20, -1), c + Vector2(0, -18), c + Vector2(20, -1)], w)
			b.draw_rect(Rect2(c + Vector2(-14, -1), Vector2(28, 18)), w)
			b.draw_rect(Rect2(c + Vector2(-4, 5), Vector2(8, 12)), Color("b0533c"))
		"patio":
			for i in 3:
				b.draw_circle(c + Vector2(-14 + i * 14, [2, -7, 4][i]), 7, w)
			b.draw_polyline([c + Vector2(-14, 2), c + Vector2(0, -7), c + Vector2(14, 4)], w, 3, true)
		"banco":
			b.draw_colored_polygon([c + Vector2(-21, -5), c + Vector2(0, -17), c + Vector2(21, -5)], w)
			for i in 4:
				b.draw_rect(Rect2(c + Vector2(-16 + i * 9.5, -2), Vector2(4, 13)), w)
			b.draw_rect(Rect2(c + Vector2(-20, 12), Vector2(40, 4)), w)
		"fotos":
			b.draw_style_box(Interfaz.caja(w, 7, Color.TRANSPARENT, 0, 0), Rect2(c - Vector2(20, 11), Vector2(40, 27)))
			b.draw_rect(Rect2(c + Vector2(-7, -16), Vector2(14, 6)), w)
			b.draw_circle(c + Vector2(0, 3), 9, Color("a8553f"))
			b.draw_circle(c + Vector2(0, 3), 5, w)
		"contactos":
			b.draw_circle(c + Vector2(0, -8), 8, w)
			b.draw_arc(c + Vector2(0, 17), 11, PI, TAU, 24, w, 9, true)
		_:
			b.draw_style_box(Interfaz.caja(w, 6, Color.TRANSPARENT, 0, 0), Rect2(c - Vector2(17, 15), Vector2(34, 31)))
			b.draw_rect(Rect2(c + Vector2(-17, -8), Vector2(34, 4)), Color("4b5f94"))
			for i in 6:
				b.draw_circle(c + Vector2(-9 + (i % 3) * 9, 2 + (i / 3) * 8), 2, Color("4b5f94"))
	if n > 0:
		b.draw_circle(Vector2(b.size.x - 13, 13), 12, Color("d0402f"))
		b.draw_string(b.get_theme_default_font(), Vector2(b.size.x - 25, 19), str(mini(n, 99)), HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Color.WHITE)

static func _mensajes(s: Semestre, c: Control) -> void:
	_t(s, c, "Mensajes", 26)
	var de := {}
	for m in s.v.get("mensajes", []):
		if not de.has(m[0]):
			de[m[0]] = [m, 0]
		de[m[0]][1] += 1
	if de.is_empty():
		_t(s, c, "Nadie te ha escrito todavía.", 16, TENUE)
	for q in de:
		var m: Array = de[q][0]
		var b := s.ui.boton("%s\n%s" % [q, str(m[1]).left(58) + ("..." if str(m[1]).length() > 58 else "")], func(): abrir(s, "de:" + str(q)), 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 376
		c.add_child(b)

static func _chat(s: Semestre, c: Control, q: String) -> void:
	_t(s, c, q, 24)
	var l: Array = s.v.get("mensajes", []).filter(func(m): return str(m[0]) == q)
	l.reverse()
	var dia := -1
	for m in l:
		if int(m[2]) != dia:
			dia = int(m[2])
			c.add_child(s.ui.etiqueta(Calendario.nombre(dia), 13, TENUE, true))
		var h := HBoxContainer.new()
		c.add_child(h)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Interfaz.caja(Color("2a3340"), 16, Color(0, 0, 0, 0), 0, 12))
		h.add_child(p)
		_t(s, p, str(m[1]), 17, Interfaz.CREMA, 290)
	if q in ["Mamá", "Papá"]:
		c.add_child(s.ui.boton("Llamar", func(): llamar(s, "madre" if q == "Mamá" else "padre"), 18))

static func _patio(s: Semestre, c: Control) -> void:
	var v := s.v
	_t(s, c, "Patio", 26)
	_t(s, c, "%d seguidores   ·   red social inventada" % Datos.n(v, "social.seguidores"), 15, TENUE)
	var pub: Array = v.get("publicables", [])
	if not pub.is_empty():
		var t := _tarjeta(c, Color("2b2333"))
		_t(s, t, "Tienes algo que contar:", 14, TENUE, 340)
		_t(s, t, str(pub[0]), 17, Interfaz.CREMA, 340)
		t.add_child(s.ui.boton("Publicar", func():
			var g := Telefono.publicar(v, int(v.dia), s.rng)
			s.ui.nota("+%d seguidores" % g)
			abrir(s, "patio"), 16))
	var i := 0
	for x in Vida.estado(v).noticias.slice(0, 12):
		var al: Dictionary = Vida.alumnos(v)[int(Vida.azar(int(x[0]), i, 61) * 250.0) % Vida.alumnos(v).size()]
		var t := _tarjeta(c)
		_t(s, t, "%s   ·   %s" % [al.nombre, Calendario.nombre(int(x[0])).split(",")[0]], 14, TENUE, 340)
		_t(s, t, str(x[1]), 17, Interfaz.CREMA, 340)
		_t(s, t, "%d corazones" % (6 + int(Vida.azar(int(x[0]), i, 62) * 180.0)), 13, TENUE, 340)
		i += 1
	if i == 0:
		_t(s, c, "Nada nuevo. Es buen momento para guardar el teléfono.", 16, TENUE)

## Tus fotos: tomar, ver y publicar
static func _fotos(s: Semestre, c: Control) -> void:
	var v := s.v
	_t(s, c, "Fotos", 26)
	if s.campus.activo and not s.d.j.dentro:
		c.add_child(s.ui.boton("Tomar una foto aquí", func():
			s._cerrar()
			var n := int(Datos.n(v, "flag.fotos_libres")) % 12
			if await s.historia.modo_foto("libre_%d" % n, "Una foto"):
				Datos.pon(v, "flag.fotos_libres", int(Datos.n(v, "flag.fotos_libres")) + 1)
				Partida.guardar()
			s.d.libre(true), 18))
	var l: Array = Partida.v.get("album", []).duplicate()
	l.reverse()
	if l.is_empty():
		_t(s, c, "Todavía ninguna. La primera siempre sale movida.", 16, TENUE)
	var subidas: Array = Datos.get_dict(v, "patio_fotos").get("l", [])
	for n in l:
		var tx := MiCuarto.foto(n)
		if tx == null:
			continue
		var t := _tarjeta(c)
		var r := TextureRect.new()
		r.texture = tx
		r.custom_minimum_size = Vector2(340, 226)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.add_child(r)
		if n in subidas:
			_t(s, t, "Publicada en Patio", 14, TENUE, 340)
		else:
			t.add_child(s.ui.boton("Publicar en Patio", func():
				var g := 4 + s.rng.randi() % 14 + int(Datos.n(v, "social.seguidores") * 0.04)
				Datos.suma(v, "social.seguidores", g)
				Datos.suma(v, "social.pantalla", 0.2)
				Datos.get_dict(v, "patio_fotos").l = subidas + [n]
				Registro.mensaje(v, int(v.dia), Social.p(Social.miembros_grupo(v)[s.rng.randi() % 3]).nombre, ["¿Quién te la tomó? Sales bien.", "Esa la guardo.", "¿Por qué no me avisaste? Yo estaba ahí junto.", "Se te ve la cara de lunes. Me encanta."][s.rng.randi() % 4])
				s.ui.nota("+%d seguidores" % g)
				abrir(s, "fotos"), 15))

static func _casa(s: Semestre, c: Control) -> void:
	var v := s.v
	_t(s, c, "Casa", 26)
	for q in Familia.quienes(v):
		var f := Familia.ficha(v, q)
		var x: Dictionary = Familia.estado(v)[q]
		var t := _tarjeta(c)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		t.add_child(h)
		var foto := TextureRect.new()
		foto.texture = load("res://demo/apertura/padres/%s.jpg" % f.id)
		foto.custom_minimum_size = Vector2(92, 115)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.add_child(foto)
		var d := VBoxContainer.new()
		h.add_child(d)
		_t(s, d, "%s, tu %s" % [f.nombre, "mamá" if q == "madre" else "papá"], 19, Interfaz.CREMA, 236)
		_t(s, d, Familia.animo(v, q), 15, TENUE, 236)
		var hace := int(v.dia) - int(x.ult)
		_t(s, d, "Última llamada: %s" % ("nunca" if int(x.veces) == 0 else "hoy" if hace == 0 else "ayer" if hace == 1 else "hace %d días" % hace), 14, TENUE, 236)
		var b := s.ui.boton("Llamar", func(): llamar(s, q), 17)
		b.disabled = not Familia.puede(v, int(v.dia), q)
		d.add_child(b)
	if Familia.quienes(v).size() < 2:
		var t := _tarjeta(c)
		_t(s, t, "El número de tu mamá", 17, Interfaz.CREMA, 340)
		_t(s, t, "Sigue guardado. No lo has borrado y no lo vas a borrar.", 15, TENUE, 340)

static func llamar(s: Semestre, q: String) -> void:
	var v := s.v
	var di := int(v.dia)
	s._cerrar()
	s.d.son.toca("llamando", -10)
	if not s.auto:
		s.ui.ocupado = true
		s.d.libre(false)
		await s.get_tree().create_timer(1.7).timeout
		s.d.son.corta("llamando")
	s.d.son.musica("musica_llamada", -20)
	var ll := Familia.llamar(v, di, q, str(Partida.v.get("nombre", "")), Partida.texto("<plato>"))
	var i := await s.pregunta("Mamá" if q == "madre" else "Papá", ll.dice, ll.ops)
	var r := Familia.responder(v, di, ll, i)
	await s._aviso("Mamá" if q == "madre" else "Papá", r)
	s.d.son.musica("")
	s.poner_musica()
	s.historia.hecho("llamada")
	Partida.guardar()

static func _banco(s: Semestre, c: Control) -> void:
	var v := s.v
	_t(s, c, "Banco", 26)
	_t(s, c, "$%d" % Economia.dinero(v), 40, Color("bcd3a8") if Economia.dinero(v) >= 0 else Color("e08a78"))
	_t(s, c, "Deuda: $%d   ·   Por cobrar el viernes: $%d" % [Datos.n(v, "eco.deuda"), Datos.n(v, "eco.por_cobrar")], 15, TENUE)
	var h: Array = v.eco.get("historial", []).duplicate()
	h.reverse()
	for x in h.slice(0, 25):
		var f := HBoxContainer.new()
		c.add_child(f)
		var l := _t(s, f, "%s\n%s" % [Semestre._mayus(str(x[2])), Calendario.nombre(int(x[0])).split(",")[0]], 15, Interfaz.CREMA, 270)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_child(s.ui.etiqueta(("+$%d" if float(x[1]) >= 0 else "-$%d") % absf(float(x[1])), 17, Color("bcd3a8") if float(x[1]) >= 0 else Color("d9b0a4")))

static func _brujula(s: Semestre, c: Control) -> void:
	_t(s, c, "Brújula", 26)
	if not Brujula.lista(s.v):
		_t(s, c, "Todavía no hay de dónde. Vuelve en la semana 5: esto se llena con lo que haces por gusto, no con un cuestionario.", 17, TENUE)
		return
	_t(s, c, "Lo que más va contigo, según lo que has hecho este año:", 16, TENUE)
	for x in Brujula.carreras(s.v):
		var t := _tarjeta(c)
		_t(s, t, x.nombre, 20, Interfaz.LATON, 340)
		for p in x.por:
			_t(s, t, str(p), 15, Interfaz.CREMA, 340)
		_t(s, t, "Fuera del juego: " + str(x.accion), 15, Color("bcd3a8"), 340)
	_t(s, c, "No es una prueba vocacional. Es un espejo de lo que hiciste aquí.", 14, TENUE)

## La gente que te contesta. Cada quien te debe un favor, y solo uno.
static func _contactos(s: Semestre, c: Control) -> void:
	_t(s, c, "Contactos", 26)
	var l: Dictionary = s.v.hist.contactos
	if l.is_empty():
		_t(s, c, "Todavía nadie te contestaría a las once de la noche. Se arregla conociendo gente, no juntando tarjetas.", 16, TENUE)
		return
	for id in l:
		var x: Dictionary = Historia.datos().contactos[id]
		var t := _tarjeta(c)
		_t(s, t, x.nombre, 19, Interfaz.CREMA, 340)
		_t(s, t, x.que, 15, TENUE, 340)
		_t(s, t, x.sirve, 15, Color("d9c9a0"), 340)
		if x.has("favor"):
			var puede: bool = int(l[id].favor) < 1 and int(s.v.dia) >= int(x.get("desde", 0))
			var b := s.ui.boton("Pedirle el favor" if puede else ("Ya te lo hizo" if int(l[id].favor) > 0 else x.get("espera", "Todavía no")), func(): s.historia.pedir_favor(id), 16)
			b.disabled = not puede
			t.add_child(b)
