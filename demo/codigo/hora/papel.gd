extends RefCounted
class_name Papel
## La papelería de la demo: la hoja amarilla que se escribe sola, la libreta de sospechosos,
## las tres puertas, las fotos y el marcador de cada juego.

const CRUZ := Color("d8432e")
const PALOMA := Color("2f9a4a")

static func velo(ui: HoraUI, a := 0.62) -> ColorRect:
	var f := ColorRect.new()
	f.color = Color(0.03, 0.03, 0.045, a)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.raiz.add_child(f)
	f.modulate.a = 0.0
	f.create_tween().tween_property(f, "modulate:a", 1.0, 0.16)
	ui.ocupado = true
	ui.accion("")
	return f

static func quita(ui: HoraUI, f: Control) -> void:
	var w := f.create_tween()
	w.tween_property(f, "modulate:a", 0.0, 0.14)
	await w.finished
	f.queue_free()
	ui.ocupado = false

# ================================================================ la hoja

## lineas: renglones. op: {rara: índice del renglón que hay que encerrar (-1 si no hay), pista, montones, boton, lento, sin_boton}
## Regresa {"intentos": n, "acerto": bool}
static func hoja(ui: HoraUI, lineas: Array, op := {}) -> Dictionary:
	var f := velo(ui, 0.66)
	var par := ui.parado()
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var w := minf(W - 60.0, 640.0) if par else 600.0
	var h := w * 1180.0 / 900.0
	var p := TextureRect.new()
	p.texture = ui.tex("hoja")
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.size = Vector2(w, h)
	p.position = Vector2((W - w) * 0.5, 96.0) if par else Vector2(W * 0.5 - w * 0.5 - (minf(170.0, (W - w) * 0.25)), 22.0)
	p.pivot_offset = p.size * 0.5
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(p)
	p.rotation_degrees = -7.0
	p.scale = Vector2(0.8, 0.8)
	Jugo.toca("papel", -4)
	var tw := p.create_tween()
	tw.tween_property(p, "rotation_degrees", -1.1, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# renglones
	var v := VBoxContainer.new()
	v.position = Vector2(w * 0.10, h * 0.095)
	v.custom_minimum_size.x = w * 0.80
	v.add_theme_constant_override("separation", 11)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var filas := []
	var tam := 37 if not op.has("tam") else int(op.tam)
	for x in lineas:
		var b := Control.new()
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := ui.letra(Partida.texto(str(x)), tam, HoraUI.GRAFITO, false, ui.lapiz)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = w * 0.80
		l.size.x = w * 0.80
		l.add_theme_constant_override("line_spacing", -5)
		l.visible_characters = 0
		b.add_child(l)
		v.add_child(b)
		filas.append([b, l])
		ui.bita.leyo(l.text)
	for x in filas:
		var n := maxi(1, roundi(ui.lapiz.get_multiline_string_size(x[1].text, HORIZONTAL_ALIGNMENT_LEFT, w * 0.80, tam).y / ui.lapiz.get_height(tam)))
		x[0].custom_minimum_size = Vector2(w * 0.80, n * ui.lapiz.get_height(tam) - (n - 1) * 5.0)
		x[1].size = x[0].custom_minimum_size
	await ui.get_tree().process_frame
	var pie: Label = null
	if op.has("montones"):
		pie = ui.letra("Montones: %d." % int(op.montones), tam - 3, HoraUI.GRAFITO, false, ui.lapiz)
		pie.position = Vector2(w * 0.10, h * 0.095)
		pie.visible_characters = 0
		p.add_child(pie)
	# a un lado (o abajo, si el teléfono está parado) van la pregunta y el botón
	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", 14)
	lado.alignment = BoxContainer.ALIGNMENT_CENTER
	f.add_child(lado)
	var lw := (W - 60.0) if par else minf(400.0, W - p.position.x - w - 40.0)
	lado.position = Vector2(30.0, H - 330.0) if par else Vector2(p.position.x + w + 24.0, 90.0)
	lado.size = Vector2(lw, 290.0 if par else H - 180.0)
	var preg := ui.sombra(ui.letra("", 32, HoraUI.BLANCO, par, ui.negra), 8)
	preg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preg.custom_minimum_size.x = lw
	lado.add_child(preg)
	if op.has("foto") and not (op.foto as Dictionary).is_empty():
		_polaroid(ui, f, p, lado, op.foto, par)
	# se escribe
	await ui.get_tree().process_frame
	if pie:
		pie.position.y = v.position.y + v.get_combined_minimum_size().y + 14.0
	ui._tocado = false
	for x in filas + ([[null, pie]] if pie else []):
		var l: Label = x[1]
		var n := l.text.length()
		var c := 0.0
		if not ui._tocado:
			Jugo.toca("h_lapiz", -9, randf_range(0.92, 1.1))
		while c < n and not ui._tocado:
			await ui.get_tree().process_frame
			c += ui.get_process_delta_time() * (30.0 if op.has("lento") else 46.0)
			l.visible_characters = int(c)
		l.visible_characters = -1
		if op.has("toca") and x != filas[-1]:
			# cada renglón sale cuando lo pides: la carta se lee a tu paso
			ui._tocado = false
			preg.text = "Toca para seguir." if x == filas[0] else ""
			ui.bita.modo("decide")
			ui.espera = {"tipo": "seguir", "n": 1, "largo": n, "cb": func(_i): ui._tocado = true}
			var esp := 0.0
			while not ui._tocado and esp < 3.0 + n / 9.0:
				await ui.get_tree().process_frame
				esp += ui.get_process_delta_time()
			ui.espera = {}
			if ui._tocado:
				ui.bita.ev("toca", {"que": "carta"})
			ui._tocado = false
			ui.bita.modo("mira")
		elif not ui._tocado:
			await ui.get_tree().create_timer(0.10).timeout
	if Jugo.yo and Jugo.yo.son:
		Jugo.yo.son.corta("h_lapiz")
	var man := TextureRect.new()
	man.texture = ui.tex("mancha")
	man.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	man.mouse_filter = Control.MOUSE_FILTER_IGNORE
	man.position = v.position + Vector2(-8, 6)
	man.size = Vector2(w * 0.74, maxf(v.get_combined_minimum_size().y, 120.0))
	man.modulate.a = 0.0
	p.add_child(man)
	man.create_tween().tween_property(man, "modulate:a", 0.5, 0.3)
	var r := {"intentos": 0, "acerto": false}
	var rara := int(op.get("rara", -1))
	if rara >= 0:
		preg.text = Partida.texto(str(op.get("pide", "Una línea no la escribe cualquiera. Enciérrala" + (" con el dedo." if ui.tactil else "."))))
		var sel := [-1]
		_lapiz_en_mano(ui, f, filas, sel)
		var dichas := {}
		ui.bita.modo("decide")
		while true:
			ui.espera = {"tipo": "encierra", "n": filas.size(), "buena": rara, "largo": lineas.reduce(func(a, x): return a + str(x).length(), 0) * 0.4, "cb": func(i): sel[0] = i}
			while sel[0] < 0:
				await ui.get_tree().process_frame
			var i: int = sel[0]
			sel[0] = -1
			ui.espera = {}
			if dichas.has(i):
				continue
			dichas[i] = 1
			r.intentos += 1
			ui.bita.ev("encierra", {"bien": i == rara})
			# si la encerraste tú, queda tu propio trazo; si solo la tocaste, el lápiz la encierra por ti
			if f.has_meta("trazo") and (f.get_meta("trazo").get_meta("p") as Array).size() > 8:
				var tz: Control = f.get_meta("trazo")
				tz.set_meta("c", CRUZ if i == rara else Color(0.3, 0.3, 0.36))
				tz.queue_redraw()
				if i != rara:
					tz.create_tween().tween_property(tz, "modulate:a", 0.25, 0.5)
				_nuevo_trazo(f)
			else:
				_circula(ui, filas[i][0], i == rara)
			Jugo.toca("h_lapiz", -4, 1.2)
			await ui.get_tree().create_timer(0.32).timeout
			if Jugo.yo and Jugo.yo.son:
				Jugo.yo.son.corta("h_lapiz")
			if i == rara:
				r.acerto = r.intentos == 1
				Jugo.toca("bien", -7)
				Jugo.vibra(18)
				preg.text = Partida.texto(str(op.get("pista", "")))
				preg.add_theme_color_override("font_color", HoraUI.SOL)
				ui.bita.leyo(preg.text)
				break
			Jugo.toca("toque", -6, 0.7)
			preg.text = ["Eso lo vio cualquiera.", "Eso te lo pudo contar alguien.", "Queda una que no."][mini(r.intentos - 1, 2)]
		ui.bita.modo("mira")
		f.set_meta("listo", true)
	elif op.has("pide"):
		preg.text = Partida.texto(str(op.pide))
		ui.bita.leyo(preg.text)
	var ya := [false]
	var b2 := ui.boton(str(op.get("boton", "Guardarla")), func(): ya[0] = true)
	b2.custom_minimum_size.x = minf(lw, 420.0)
	b2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if par else Control.SIZE_SHRINK_BEGIN
	lado.add_child(b2)
	ui.espera = {"tipo": "seguir", "n": 1, "largo": preg.text.length() + (0 if rara >= 0 else lineas.reduce(func(a, x): return a + str(x).length(), 0)), "cb": func(_i): ya[0] = true}
	while not ya[0]:
		await ui.get_tree().process_frame
	ui.espera = {}
	Jugo.toca("papel", -8)
	await quita(ui, f)
	return r

## El dedo es el lápiz: raya sobre la hoja y encierra el renglón. Un toque también vale
static func _lapiz_en_mano(ui: HoraUI, f: Control, filas: Array, sel: Array) -> void:
	_nuevo_trazo(f)
	var q := {"on": false}
	f.gui_input.connect(func(ev):
		if f.has_meta("listo"):
			return
		var tz: Control = f.get_meta("trazo")
		var pts: Array = tz.get_meta("p")
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				q.on = true
				pts.clear()
				pts.append(ev.position)
			elif q.on:
				q.on = false
				if Jugo.yo and Jugo.yo.son:
					Jugo.yo.son.corta("h_lapiz")
				var i := _cual(filas, pts)
				if i >= 0:
					sel[0] = i
				else:
					pts.clear()
				tz.queue_redraw()
		elif ev is InputEventMouseMotion and q.on and ev.position.distance_to(pts[-1]) > 5.0:
			pts.append(ev.position)
			if pts.size() == 5:
				Jugo.toca("h_lapiz", -6, 1.15)
			tz.queue_redraw())

static func _nuevo_trazo(f: Control) -> void:
	var tz := Control.new()
	tz.set_anchors_preset(Control.PRESET_FULL_RECT)
	tz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tz.set_meta("p", [])
	tz.set_meta("c", Color("4a4f8c"))
	tz.draw.connect(func():
		var pts: Array = tz.get_meta("p")
		if pts.size() > 3:
			tz.draw_polyline(PackedVector2Array(pts), tz.get_meta("c"), 5.0, true))
	f.add_child(tz)
	f.set_meta("trazo", tz)

## Qué renglón quisiste encerrar (o tocar)
static func _cual(filas: Array, pts: Array) -> int:
	if pts.is_empty():
		return -1
	var r := Rect2(pts[0], Vector2.ZERO)
	for x in pts:
		r = r.expand(x)
	var toque := r.size.length() < 34.0
	var mejor := -1
	var m := 0.16
	for i in filas.size():
		var g: Rect2 = (filas[i][0] as Control).get_global_rect()
		if toque:
			if g.grow_individual(70, 6, 70, 6).has_point(pts[-1]):
				return i
		else:
			var c := g.intersection(r.grow(5))
			var s := c.get_area() / maxf(g.get_area(), 1.0)
			s *= 1.0 - 0.55 * clampf(absf(r.get_center().y - g.get_center().y) / maxf(g.size.y, 40.0), 0.0, 1.0)
			if s > m:
				m = s
				mejor = i
	return mejor

## Una foto del día, prendida junto a la hoja (o abajo, si el teléfono está parado)
static func _polaroid(ui: HoraUI, f: Control, p: Control, lado: Control, x: Dictionary, par: bool) -> void:
	var w := 330.0 if par else minf(lado.size.x, 372.0)
	var q := PanelContainer.new()
	var st := HoraUI.caja(Color("fbf7ee"), 3, Vector2(12, 12))
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 14
	q.add_theme_stylebox_override("panel", st)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.add_child(v)
	var r := TextureRect.new()
	r.texture = x.img
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.custom_minimum_size = Vector2(w - 24, (w - 24) * 0.62)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(r)
	v.add_child(ui.letra(str(x.titulo), 28, HoraUI.GRAFITO, true, ui.lapiz))
	f.add_child(q)
	q.reset_size()
	q.pivot_offset = q.size * 0.5
	q.rotation_degrees = 3.5
	if par:
		q.position = p.position + Vector2(p.size.x * 0.5 - q.size.x * 0.5, p.size.y - q.size.y - 40.0)
	else:
		q.position = Vector2(lado.position.x + 6.0, 64.0)
		lado.position.y = 64.0 + q.size.y + 20.0
		lado.size.y = ui.raiz.size.y - lado.position.y - 90.0
	q.scale = Vector2(0.6, 0.6)
	q.modulate.a = 0.0
	var tw := q.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(q, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(q, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func _circula(ui: HoraUI, b: Control, bien: bool) -> void:
	var c := TextureRect.new()
	c.texture = ui.tex("circulo")
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.modulate = CRUZ if bien else Color(0.3, 0.3, 0.36)
	c.position = Vector2(-22, -12)
	c.size = b.size + Vector2(44, 24)
	b.add_child(c)
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(1.12, 1.25)
	c.modulate.a = 0.0
	var w := c.create_tween()
	w.tween_property(c, "modulate:a", 1.0, 0.14)
	w.parallel().tween_property(c, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not bien:
		w.tween_interval(0.5)
		w.tween_property(c, "modulate:a", 0.16, 0.4)

# ================================================================ las tres puertas

## l: [{icono, sabor, nombre, quien, dice, lejos}]. Regresa el índice escogido.
static func puertas(ui: HoraUI, titulo: String, l: Array) -> int:
	var f := velo(ui, 0.5)
	var par := ui.parado()
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 20)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(v)
	v.add_child(ui.sombra(ui.letra(titulo, 46, HoraUI.BLANCO, true, ui.negra), 10))
	var h: BoxContainer = VBoxContainer.new() if par else HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18 if not par else 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	var r := [-1]
	var cw := (W - 60.0) if par else minf(368.0, (W - 110.0) / 3.0)
	var ch := minf(262.0, (H - 260.0) / 3.0) if par else minf(446.0, H - 190.0)
	var largo := 0
	for i in l.size():
		var x: Dictionary = l[i]
		var color: Color = HoraUI.SABOR[x.sabor]
		var b := ui.boton("", func(): r[0] = i, color)
		b.custom_minimum_size = Vector2(cw, ch)
		b.clip_contents = true
		b.draw.connect(func():
			# el dibujo enorme, cortado por la orilla: da color sin estorbar
			var t := ui.tex("i_" + str(x.icono))
			if t:
				var g := ch * (1.05 if par else 0.86)
				b.draw_texture_rect(t, Rect2(Vector2(cw - g * (0.80 if par else 0.70), ch - g * (0.86 if par else 0.78)), Vector2(g, g)), false, Color(1, 1, 1, 0.13)))
		var c := VBoxContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("separation", 6)
		c.position = Vector2(24, 20 if not par else 14)
		c.custom_minimum_size.x = cw - 48
		b.add_child(c)
		var cab := HBoxContainer.new()
		cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cab.add_theme_constant_override("separation", 16)
		c.add_child(cab)
		cab.add_child(ui.sello(x.icono, color.darkened(0.18), 38 if not par else 32))
		var q := ui.letra(str(x.quien), 24, Color(1, 1, 1, 0.92))
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cab.add_child(q)
		var n := ui.letra(str(x.nombre), 38 if not par else 34, HoraUI.BLANCO, false, ui.negra)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.custom_minimum_size.x = cw - 48
		n.add_theme_constant_override("line_spacing", -4)
		c.add_child(n)
		var e := ui.letra(Partida.texto(str(x.dice)), 27, HoraUI.BLANCO)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size.x = cw - 48
		c.add_child(e)
		if str(x.get("lejos", "")) != "":
			var k := ui.letra(str(x.lejos), 24, Color(1, 1, 1, 0.85), false, ui.negra)
			k.position = Vector2(24, ch - 46)
			if par:
				k.position = Vector2(cw - 160, 24)
				k.size.x = 136
				k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			b.add_child(k)
		h.add_child(b)
		largo += str(x.dice).length() + str(x.nombre).length()
		ui.bita.leyo(str(x.nombre) + " " + str(x.dice))
		b.modulate.a = 0.0
		var w := b.create_tween()
		w.tween_interval(0.06 * i)
		w.tween_property(b, "modulate:a", 1.0, 0.18)
	ui.espera = {"tipo": "puertas", "n": l.size(), "largo": largo, "cb": func(i): r[0] = i}
	ui._teclas = func(i: int): if i < l.size(): r[0] = i
	var modo := ui.bita.modo("decide")
	while r[0] < 0:
		await ui.get_tree().process_frame
	ui.bita.modo(modo)
	ui.espera = {}
	ui._teclas = Callable()
	ui.bita.ev("elige", {"n": l.size(), "yo": false, "que": l[r[0]].nombre, "puerta": true})
	await quita(ui, f)
	return r[0]

# ================================================================ la libreta

const RASGOS := [["lapiz", "Lápiz"], ["papel", "Papel amarillo"], ["zurdo", "Zurdo"]]

## e: {sosp: [{id, nombre, lapiz, papel, zurdo (1 sí, 0 no, -1 no se sabe), tachado, por}], raras: [frases], sexta: ""}
## tacha: se puede tachar. Regresa cuántos se tacharon.
static func libreta(ui: HoraUI, e: Dictionary, tacha := true, nuevo := "") -> int:
	var f := velo(ui, 0.72)
	var par := ui.parado()
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(v)
	v.add_child(ui.sombra(ui.letra("¿Quién escribe?", 44, HoraUI.BLANCO, true, ui.negra), 10))
	var sub := ui.letra("Quien escribe usa lápiz y papel amarillo, y es zurdo. Toca a quien puedas descartar." if tacha else "Quien escribe usa lápiz y papel amarillo, y es zurdo.", 26, HoraUI.BLANCO, true)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size.x = ui.ancho(1100)
	v.add_child(sub)
	var g := GridContainer.new()
	g.columns = 3 if par else 6
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	var cw := (W - 72.0) / 3.0 if par else minf(200.0, (W - 110.0) / 6.0)
	var ya := [false]
	var tocado := [-1]
	var cartas := []
	for i in 6:
		var s: Dictionary = e.sosp[i] if i < e.sosp.size() else {}
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(cw, cw * 1.78)
		for q in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(q, StyleBoxEmpty.new())
		b.pressed.connect(func(): tocado[0] = i)
		b.draw.connect(func(): _pinta_sospechoso(ui, b, s, cw, e))
		g.add_child(b)
		cartas.append(b)
		if str(s.get("id", "?")) == nuevo:
			b.pivot_offset = Vector2(cw, cw * 1.78) * 0.5
			var w := b.create_tween().set_loops(3)
			w.tween_property(b, "scale", Vector2(1.05, 1.05), 0.16)
			w.tween_property(b, "scale", Vector2.ONE, 0.16)
	var pie := ui.letra("", 27, HoraUI.SOL, true)
	pie.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pie.custom_minimum_size = Vector2(ui.ancho(1100), 36)
	if not e.raras.is_empty():
		pie.text = "Sabe: " + ", ".join(e.raras) + "."
	v.add_child(pie)
	var b2 := ui.boton("Listo", func(): ya[0] = true)
	b2.custom_minimum_size.x = 320
	b2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b2)
	var n := 0
	var modo := ui.bita.modo("decide")
	while not ya[0]:
		var pend := []
		for i in e.sosp.size():
			var s: Dictionary = e.sosp[i]
			if tacha and not s.tachado and (int(s.lapiz) == 0 or int(s.papel) == 0 or int(s.zurdo) == 0):
				pend.append(i)
		ui.espera = {"tipo": "libreta", "n": 6, "pend": pend, "largo": 30, "cb": func(i):
			if i < 0: ya[0] = true
			else: tocado[0] = i}
		while tocado[0] < 0 and not ya[0]:
			await ui.get_tree().process_frame
		if ya[0]:
			break
		var i: int = tocado[0]
		tocado[0] = -1
		if i >= e.sosp.size():
			pie.text = "Aquí falta alguien. Todavía no sabes quién." if str(e.get("sexta", "")) == "" else "Falta probarlo."
			Jugo.toca("toque", -8, 0.8)
			continue
		var s: Dictionary = e.sosp[i]
		if s.tachado:
			pie.text = s.por
			continue
		if tacha and pend.has(i):
			s.tachado = true
			s.ani = 0.0
			n += 1
			pie.text = s.por
			ui.bita.ev("tacha", {"quien": s.id})
			ui.bita.leyo(s.por)
			Jugo.toca("h_lapiz", -3, 0.85)
			Jugo.vibra(15)
			var w := cartas[i].create_tween() as Tween
			w.tween_method(func(x):
				s.ani = x
				cartas[i].queue_redraw(), 0.0, 1.0, 0.24)
			await w.finished
			if Jugo.yo and Jugo.yo.son:
				Jugo.yo.son.corta("h_lapiz")
		else:
			pie.text = "¿Con qué prueba? Te falta ver cómo escribe." if tacha else str(s.get("por", ""))
			Jugo.toca("toque", -8, 0.7)
	ui.espera = {}
	ui.bita.modo(modo)
	await quita(ui, f)
	return n

static func _pinta_sospechoso(ui: HoraUI, b: Control, s: Dictionary, w: float, e: Dictionary) -> void:
	var h := w * 1.78
	b.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.3), 8), Rect2(Vector2(4, 7), Vector2(w, h)))
	b.draw_style_box(HoraUI.caja(Color("fbf7ee"), 6), Rect2(Vector2.ZERO, Vector2(w, h)))
	var m := w * 0.06
	var foto := Rect2(Vector2(m, m), Vector2(w - m * 2, w - m * 2))
	var id: String = str(s.get("id", ""))
	if id == "":
		id = "walter" if str(e.get("sexta", "")) != "" else ""
	var t := ui.tex("r_" + id) if id != "" else null
	if t:
		b.draw_texture_rect(t, foto, false)
	else:
		b.draw_rect(foto, Color("2b3140") if id == "" else Color("7d8796"))
		b.draw_string(ui.negra, foto.position + Vector2(0, foto.size.y * 0.72), "?" if id == "" else ui.nombre(id).left(1), HORIZONTAL_ALIGNMENT_CENTER, foto.size.x, int(w * 0.62), Color(1, 1, 1, 0.85))
	var y := w - m + 26
	var nom := ui.nombre(id) if id != "" else "¿Quién?"
	b.draw_string(ui.lapiz, Vector2(m, y), nom, HORIZONTAL_ALIGNMENT_CENTER, w - m * 2, 30, Color("23252c"))
	for k in 3:
		var yk := y + 32.0 + k * 29.0
		var val: int = int(s.get(RASGOS[k][0], -1))
		if not s.has("id"):
			val = -1
		_marca(b, Vector2(m + 13, yk - 8), val)
		b.draw_string(ui.fuente, Vector2(m + 31, yk), ("Zurda" if k == 2 and id in ["nour", "eleanor", "zara"] else RASGOS[k][1]), HORIZONTAL_ALIGNMENT_LEFT, w - m - 33, 22, Color("23252c") if val >= 0 else Color("8b8d94"))
	if s.get("tachado", false):
		var a: float = s.get("ani", 1.0)
		var tx := ui.tex("tacha")
		if tx:
			b.draw_set_transform(Vector2(w * 0.5, w * 0.5), -0.5, Vector2.ONE)
			var L := w * 1.22 * a
			b.draw_texture_rect_region(tx, Rect2(Vector2(-w * 0.61, -w * 0.15), Vector2(L, w * 0.30)), Rect2(Vector2.ZERO, Vector2(tx.get_width() * a, tx.get_height())), CRUZ)
			b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _marca(b: Control, p: Vector2, val: int) -> void:
	if val == 1:
		b.draw_polyline([p + Vector2(-8, 0), p + Vector2(-2, 7), p + Vector2(9, -8)], PALOMA, 4.5, true)
	elif val == 0:
		b.draw_line(p + Vector2(-7, -7), p + Vector2(7, 7), CRUZ, 4.5, true)
		b.draw_line(p + Vector2(7, -7), p + Vector2(-7, 7), CRUZ, 4.5, true)
	else:
		b.draw_circle(p, 5.0, Color("c9c9cc"), true, -1.0, true)

# ================================================================ la foto

## Enseña la foto recién tomada con las firmas de quienes salen. firmas: [{t, color, zurda}]
static func foto(ui: HoraUI, img: Texture2D, titulo: String, firmas: Array) -> void:
	var f := velo(ui, 0.55)
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var w := minf(W - 56.0, 760.0)
	if not ui.parado():
		w = minf(w, (H - 150.0) * 1.5)
	var alto := w * 0.625
	var p := PanelContainer.new()
	var st := HoraUI.caja(Color("fbf7ee"), 4, Vector2(18, 18))
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 22
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var r := TextureRect.new()
	r.texture = img
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.custom_minimum_size = Vector2(w - 36, alto - 36)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(r)
	var pie := HBoxContainer.new()
	pie.custom_minimum_size.y = 62
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 38)
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pie)
	var ls := []
	for x in [{"t": titulo, "color": "4a4a52"}] + firmas:
		var l := ui.letra(str(x.t), 38, Color(str(x.color)), false, ui.lapiz)
		l.visible_characters = 0
		pie.add_child(l)
		ls.append(l)
	p.reset_size()
	p.position = Vector2((W - p.size.x) * 0.5, (H - p.size.y) * 0.5 - 20)
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.5, 0.5)
	p.rotation_degrees = 9
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "rotation_degrees", -1.6, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	for l in ls:
		if l != ls[0]:
			Jugo.toca("h_lapiz", -6, 1.3)
		var c := 0.0
		while c < l.text.length():
			await ui.get_tree().process_frame
			c += ui.get_process_delta_time() * 20.0
			l.visible_characters = int(c)
		l.visible_characters = -1
	if Jugo.yo and Jugo.yo.son:
		Jugo.yo.son.corta("h_lapiz")
	ui.espera = {"tipo": "seguir", "n": 1, "largo": 12, "cb": func(_i): ui._tocado = true}
	await ui.pausa(3.2)
	ui.espera = {}
	await quita(ui, f)

# ================================================================ fin de una partida

## Regresa true si quiere otra
static func marcador(ui: HoraUI, grande: String, chico: String, aprende: String, gano: bool, otra := "Otra") -> bool:
	var f := velo(ui, 0.42)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(v)
	var w := ui.ancho(980)
	for x in [[grande, 72, HoraUI.SOL if gano else HoraUI.BLANCO, ui.negra], [chico, 34, HoraUI.BLANCO, ui.negra], [aprende, 28, HoraUI.BLANCO, ui.fuente]]:
		if str(x[0]) == "":
			continue
		var l := ui.sombra(ui.letra(Partida.texto(str(x[0])), x[1], x[2], true, x[3]), 11)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = w
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(l)
		ui.bita.leyo(str(x[0]))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var r := [-1]
	var k := 0
	for t in [otra, "Seguir"]:
		var i := k
		var b := ui.boton(t, func(): r[0] = i, HoraUI.BLANCO if i == 1 else Color("2b3140"))
		b.custom_minimum_size.x = 230
		h.add_child(b)
		k += 1
	Jugo.toca("bien" if gano else "mal", -8)
	ui.espera = {"tipo": "otra", "n": 2, "gano": gano, "largo": (grande + chico + aprende).length(), "cb": func(i): r[0] = i}
	ui._teclas = func(i: int): if i < 2: r[0] = i
	var modo := ui.bita.modo("decide")
	while r[0] < 0:
		await ui.get_tree().process_frame
	ui.bita.modo(modo)
	ui.espera = {}
	ui._teclas = Callable()
	ui.bita.ev("otra" if r[0] == 0 else "sigue", {"gano": gano})
	await quita(ui, f)
	return r[0] == 0
