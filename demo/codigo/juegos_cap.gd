extends RefCounted
class_name JuegosCap
## Los retos cortos de la historia. Todos devuelven 0..1 y ninguno deja a nadie fuera: cambian como te va.

static func _pinta_txt(s: Semestre, c: Control, t: String, tam: int, col: Color, p: Vector2) -> Label:
	var l := s.ui.etiqueta(t, tam, col)
	l.position = p
	l.add_theme_color_override("font_shadow_color", Color(0.06, 0.04, 0.03, 0.85))
	l.add_theme_constant_override("shadow_outline_size", 8)
	c.add_child(l)
	return l

# ------------------------------------------------------------------ bailar

class Baile extends Control:
	var golpes := []          # [segundo, carril, juicio]
	var t := -2.2
	var puntos := 0.0
	var racha := 0
	var brillo := [0.0, 0.0, 0.0]
	var dicho := ""
	var dicho_t := 0.0
	var pulso := 0.0
	var ui
	signal fin
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var r := RandomNumberGenerator.new()
		r.seed = 21
		var q := 0.0
		var paso := 60.0 / 112.0
		for k in 44:
			golpes.append([q, r.randi() % 3, ""])
			q += paso * (1.0 if k < 12 or r.randf() < 0.6 else 0.5)
	func _process(dt: float) -> void:
		t += dt
		pulso = fposmod(t, 60.0 / 112.0) / (60.0 / 112.0)
		dicho_t -= dt
		for i in 3:
			brillo[i] = maxf(0.0, brillo[i] - dt * 4.0)
		for g in golpes:
			if g[2] == "" and t > g[0] + 0.19:
				g[2] = "no"
				racha = 0
		if t > golpes[-1][0] + 1.2:
			set_process(false)
			fin.emit()
		queue_redraw()
	func toca(i: int) -> void:
		brillo[i] = 1.0
		for g in golpes:
			if g[2] == "" and g[1] == i and absf(t - g[0]) < 0.19:
				var e := absf(t - g[0])
				g[2] = "si"
				puntos += 1.0 if e < 0.09 else 0.6
				racha += 1
				dicho = "Eso" if e < 0.09 else "Bien"
				dicho_t = 0.4
				return
		racha = 0
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			toca(clampi(int(ev.position.x / (size.x / 3.0)), 0, 2))
	func _unhandled_key_input(ev: InputEvent) -> void:
		if ev.pressed and not ev.echo:
			var i := [KEY_A, KEY_S, KEY_D].find(ev.physical_keycode)
			if i >= 0:
				toca(i)
	func _draw() -> void:
		var w := size
		var base := w.y * 0.80
		var cs := [Color("ff6f8a"), Color("ffd36b"), Color("6fb8ff")]
		for i in 3:
			# un carril en el centro de cada tercio: el dedo cae donde cae el circulo y se ve bailar a la gente entre uno y otro
			var x := w.x * (i + 0.5) / 3.0
			draw_rect(Rect2(x - 46, 0, 92, w.y), Color(0.05, 0.03, 0.08, 0.30 + 0.16 * brillo[i]))
			draw_line(Vector2(x, 0), Vector2(x, base), Color(cs[i], 0.30), 3)
			draw_circle(Vector2(x, base), 40.0 + 5.0 * (1.0 - pulso), Color(cs[i], 0.20 + 0.5 * brillo[i]))
			draw_arc(Vector2(x, base), 40, 0, TAU, 40, cs[i], 4, true)
		for g in golpes:
			if g[2] != "":
				continue
			var u: float = (g[0] - t) / 1.6
			if u < 1.0 and u > -0.2:
				var p := Vector2(w.x * (g[1] + 0.5) / 3.0, base * (1.0 - u))
				draw_circle(p, 27, cs[g[1]])
				draw_circle(p, 17, Color(1, 1, 1, 0.35))
		if dicho_t > 0.0:
			draw_string(ui.serif, Vector2(w.x * 0.5 - 40, w.y * 0.45), dicho, HORIZONTAL_ALIGNMENT_CENTER, 80, 40, Color(1, 0.95, 0.85, dicho_t * 2.5))
		if racha > 3:
			draw_string(ui.serif, Vector2(w.x * 0.73, w.y * 0.5), "x%d" % racha, HORIZONTAL_ALIGNMENT_LEFT, 120, 44, Color("ffe3a8"))

static func bailar(s: Semestre) -> float:
	var c := Baile.new()
	c.ui = s.ui
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(c)
	_pinta_txt(s, c, "Un, dos, y lo que te salga", 28, Interfaz.CREMA, Vector2(50, 30))
	_pinta_txt(s, c, "Toca la izquierda, el centro o la derecha cuando el círculo llegue abajo.", 17, Color("ffe3a8"), Vector2(50, 70))
	# al compas de la cancion que ya esta sonando
	if s.d.son._mus.playing:
		var paso := 60.0 / 112.0
		c.t = -paso * 4.0 + fposmod(s.d.son._mus.get_playback_position(), paso)
	if s.auto:
		c.t = 3.0
		await s.get_tree().create_timer(0.25).timeout
		await s._foto("baile")
		c.t = 60.0
		c.puntos = 30.0
	await c.fin
	c.queue_free()
	return clampf(c.puntos / c.golpes.size(), 0.0, 1.0)

# ------------------------------------------------------------------ las cajas, contra reloj

## Recorre los puntos por el campus de verdad. Devuelve cuantas llegaron a tiempo / total
static func carrera(s: Semestre, puntos: Array, seg: float, nombre: String) -> float:
	var d := s.d
	var c := s.campus
	c._pausa += 1
	d.libre(true)
	s.ui.ocupado = false
	var l := _pinta_txt(s, s.ui.raiz, "", 40, Color("ffe3a8"), Vector2(0, 70))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(s.ui.raiz.size.x, 50)
	var cajas := []
	for p in puntos:
		var o := Obra.new("Caja", 4)
		o.caja("tablones", Vector3.ZERO, Vector3(0.62, 0.46, 0.46), Color("c79a63"), false, 1.2)
		o.caja("tela", Vector3(0, 0.455, 0), Vector3(0.64, 0.012, 0.12), Color("d9c9a8"))
		o.cil("luz", Vector3(0, 0.9, 0), 0.05, 0.0, 0.0001, Color("ffd98a"), 8)
		var n := o.fin()
		for x in n.find_children("*", "ReflectionProbe", true, false):
			x.queue_free()
		d.add_child(n)
		n.position = p
		cajas.append(n)
	var t := seg
	var i := 0
	var lista := puntos.duplicate()
	d.ui.objetivo(nombre + "  1 de %d" % lista.size(), lista[0] + Vector3(0, 1.4, 0))
	while i < lista.size() and t > 0.0:
		await s.get_tree().process_frame
		if s.ui.en_pausa:
			continue
		t -= s.get_process_delta_time()
		l.text = "%d:%02d" % [int(t) / 60, int(t) % 60]
		l.add_theme_color_override("font_color", Color("ff8a70") if t < 12.0 else Color("ffe3a8"))
		cajas[i].rotation.y += s.get_process_delta_time() * 1.4
		if s.auto or Vector2(d.j.global_position.x - lista[i].x, d.j.global_position.z - lista[i].z).length() < 2.4:
			d.son.toca("bien", -8, 1.0 + i * 0.08)
			cajas[i].visible = false
			i += 1
			if i < lista.size():
				d.ui.objetivo(nombre + "  %d de %d" % [i + 1, lista.size()], lista[i] + Vector3(0, 1.4, 0))
	for n in cajas:
		n.queue_free()
	l.queue_free()
	d.ui.objetivo("")
	c._pausa -= 1
	return float(i) / lista.size()

# ------------------------------------------------------------------ estimar (entrevista de caso)

## pasos: [[pregunta, min, max, paso, inicial, unidad, texto]]. bueno: funcion que da el total. rango razonable.
static func estimar(s: Semestre, titulo: String, pide: String, pasos: Array, total: Callable, real: float, unidad: String) -> float:
	var vb := s._velo()
	s._texto(vb, titulo, 30)
	s._texto(vb, pide, 19, Color("e9dcc4"))
	var vals := []
	var sal := s.ui.etiqueta("", 34, Interfaz.LATON)
	var pon := func() -> void:
		sal.text = "%s %s" % [_miles(total.call(vals)), unidad]
	for k in pasos.size():
		var p: Array = pasos[k]
		vals.append(float(p[4]))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var e := s.ui.etiqueta(p[0], 18)
		e.custom_minimum_size.x = 330
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(e)
		var sl := HSlider.new()
		sl.min_value = p[1]
		sl.max_value = p[2]
		sl.step = p[3]
		sl.value = p[4]
		sl.custom_minimum_size = Vector2(320, 44)
		h.add_child(sl)
		var n := s.ui.etiqueta(_miles(p[4]) + " " + p[5], 20, Interfaz.CREMA)
		n.custom_minimum_size.x = 120
		h.add_child(n)
		sl.value_changed.connect(func(x: float):
			vals[k] = x
			n.text = _miles(x) + " " + p[5]
			pon.call())
		vb.add_child(h)
	pon.call()
	vb.add_child(sal)
	var b := s.ui.boton("Decirlo en voz alta", func(): pass, 21)
	vb.add_child(b)
	await s._espera_boton(b, "estimar")
	var dado: float = total.call(vals)
	s._cerrar()
	s.d.libre(false)
	s.ui.ocupado = true
	var r := absf(log(maxf(dado, 1.0) / real) / log(2.0))      # cuantas veces el doble o la mitad
	return clampf(1.15 - r * 0.5, 0.0, 1.0) if not s.auto else 0.8

static func _miles(x: float) -> String:
	var t := str(int(round(x)))
	var o := ""
	while t.length() > 3:
		o = "," + t.right(3) + o
		t = t.left(t.length() - 3)
	return t + o if absf(x - round(x)) < 0.01 or x > 20 else "%.1f" % x

# ------------------------------------------------------------------ contar

class Conteo extends Control:
	var t := 0.0
	var van := 0
	var real := 0
	var gente := []          # [persona, desde, vel, entra]
	var dura := 24.0
	signal fin
	func _process(dt: float) -> void:
		t += dt
		if t > dura:
			set_process(false)
			fin.emit()
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			van += 1
			queue_redraw()

static func contar(s: Semestre, titulo: String, ayuda: String, ops: Array, real: int, quienes: Callable) -> float:
	var c := Conteo.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(c)
	_pinta_txt(s, c, titulo, 28, Interfaz.CREMA, Vector2(50, 30))
	_pinta_txt(s, c, ayuda, 17, Color("ffe3a8"), Vector2(50, 70))
	quienes.call(c)
	if s.auto:
		if OS.has_environment("HDIA"):
			await s.get_tree().create_timer(9.0).timeout
			await s._foto("conteo")
		c.t = 99.0
	await c.fin
	c.queue_free()
	var i := await s.pregunta(titulo, "¿Cuántos fueron?", ops.map(func(x): return str(x)))
	return 1.0 if int(ops[i]) == real else (0.5 if absi(int(ops[i]) - real) <= 1 else 0.0)

# ------------------------------------------------------------------ tablero de evidencia

## datos: [[texto, peso, por que]]. Escoge n. peso 1 = explica, 0 = cierto pero no ayuda, -1 = distrae
static func tablero(s: Semestre, titulo: String, pide: String, datos: Array, n: int) -> Dictionary:
	var elegidos := []
	var orden := range(datos.size())
	orden.sort_custom(func(a, b): return Vida.azar(a, 31, datos.size()) < Vida.azar(b, 31, datos.size()))
	while true:
		var vb := s._velo()
		s._texto(vb, titulo, 30)
		s._texto(vb, pide, 18, Color("e9dcc4"))
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 12)
		vb.add_child(g)
		var listo := [false]
		var bs := {}
		var ok := s.ui.boton("Esta es la hoja (0 de %d)" % n, func(): listo[0] = true, 21)
		ok.disabled = true
		var pinta := func() -> void:
			for k in bs:
				var si: bool = k in elegidos
				for e in ["normal", "hover", "pressed", "focus"]:
					bs[k].add_theme_stylebox_override(e, Interfaz.caja(Color("f1e6cc") if not si else Color("ffd98a"), 5, Color("a97f3c") if si else Color("cbbb98"), 4 if si else 1, 14))
			ok.text = "Esta es la hoja (%d de %d)" % [elegidos.size(), n]
			ok.disabled = elegidos.size() != n
		for k in orden:
			var b := Button.new()
			b.text = datos[k][0]
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(262, 104)
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", Interfaz._tam(17))
			for q in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(q, Color("2a1d16"))
			b.pressed.connect(func():
				s.ui.suena("papel", -14)
				if k in elegidos:
					elegidos.erase(k)
				elif elegidos.size() < n:
					elegidos.append(k)
				pinta.call())
			g.add_child(b)
			bs[k] = b
		vb.add_child(ok)
		pinta.call()
		if s.auto:
			for k in datos.size():
				if datos[k][1] > 0 and elegidos.size() < n:
					elegidos.append(k)
			await s.get_tree().create_timer(0.3).timeout
			await s._foto("tablero")
			listo[0] = true
		while not listo[0]:
			await s.get_tree().process_frame
		s._cerrar()
		break
	var bien := 0
	var por := []
	for k in elegidos:
		if datos[k][1] > 0:
			bien += 1
		else:
			por.append("%s: %s" % [datos[k][0], datos[k][2]])
	return {"r": float(bien) / n, "por": por, "elegidos": elegidos}

# ------------------------------------------------------------------ el horario imposible

## Gente x dias. puede: matriz; maneja: quien sabe manejar. Cada dia dos personas; los dias de camioneta, una que maneje.
static func horario(s: Semestre, nombres: Array, puede: Array, maneja: Array, dias: Array, cam: Array, maximo: Array) -> float:
	var m := {}
	var listo := [false]
	var vb := s._velo()
	s._texto(vb, "El horario imposible", 30)
	s._texto(vb, "Dos personas por día. Lunes, miércoles y viernes hay camioneta: una de las dos tiene que saber manejar. Nadie trabaja más días de los que dijo.", 18, Color("e9dcc4"))
	var g := GridContainer.new()
	g.columns = dias.size() + 1
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	vb.add_child(g)
	g.add_child(s.ui.etiqueta("", 16))
	for i in dias.size():
		g.add_child(s.ui.etiqueta(dias[i] + ("  *" if cam[i] else ""), 17, Interfaz.LATON, true))
	var rev := s.ui.etiqueta("", 17, Interfaz.LATON)
	rev.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rev.custom_minimum_size.x = 800
	var falta := func() -> Array:
		var f := []
		for i in dias.size():
			var q := []
			for p in nombres.size():
				if m.get([p, i], false):
					q.append(p)
			if q.size() != 2:
				f.append("%s: %d de 2" % [dias[i], q.size()])
			elif cam[i] and not q.any(func(p): return maneja[p]):
				f.append("%s: nadie maneja" % dias[i])
		for p in nombres.size():
			var k := 0
			for i in dias.size():
				k += int(m.get([p, i], false))
			if k > maximo[p]:
				f.append("%s: %d días, dijo %d" % [nombres[p], k, maximo[p]])
		return f
	var ok := s.ui.boton("Pegarlo en la puerta", func(): listo[0] = true, 21)
	var pinta := func() -> void:
		var f: Array = falta.call()
		rev.text = "Cuadra todo." if f.is_empty() else "Falta:  " + "   ·   ".join(f)
		rev.add_theme_color_override("font_color", Color("bcd3a8") if f.is_empty() else Color("e0b0a0"))
		ok.text = "Pegarlo en la puerta" if f.is_empty() else "Dejárselo así a Rosario"
	for p in nombres.size():
		var l := s.ui.etiqueta("%s%s\nhasta %d %s" % [nombres[p], "  (maneja)" if maneja[p] else "", maximo[p], "día" if maximo[p] == 1 else "días"], 16)
		l.custom_minimum_size.x = 190
		g.add_child(l)
		for i in dias.size():
			var b := Button.new()
			b.custom_minimum_size = Vector2(112, 50)
			b.focus_mode = Control.FOCUS_NONE
			b.disabled = not puede[p][i]
			b.text = "" if puede[p][i] else "no puede"
			b.add_theme_font_size_override("font_size", Interfaz._tam(13))
			b.pressed.connect(func():
				m[[p, i]] = not m.get([p, i], false)
				s.ui.suena("toque", -10)
				var si: bool = m[[p, i]]
				b.text = "Sí" if si else ""
				for e in ["normal", "hover", "pressed"]:
					b.add_theme_stylebox_override(e, Interfaz.caja(Color("3f7d4e") if si else Color("2c1f1b"), 8, Interfaz.LATON if si else Color("6b5138"), 1, 6))
				pinta.call())
			g.add_child(b)
	vb.add_child(rev)
	vb.add_child(ok)
	pinta.call()
	if s.auto:
		await s.get_tree().create_timer(0.3).timeout
		await s._foto("horario")
		s._cerrar()
		return 1.0
	while not listo[0]:
		await s.get_tree().process_frame
	var f: Array = falta.call()
	s._cerrar()
	return clampf(1.0 - f.size() * 0.2, 0.0, 1.0)

# ------------------------------------------------------------------ presentar

## Tres personas te oyen; cada una quiere otra cosa. rondas: [[quien, dice, [[respuesta, {persona: delta}, eco]...]]...]
static func presentar(s: Semestre, publico: Array, rondas: Array, ventaja: float) -> Dictionary:
	var ui := s.ui
	var nivel := {}
	var arrep := false
	for p in publico:
		nivel[p[0]] = 0.35 + ventaja * 0.12
	var fondo := PanelContainer.new()
	fondo.add_theme_stylebox_override("panel", Interfaz.caja(Color("16100ee0"), 12, Color("6b5138"), 1, 14))
	ui.raiz.add_child(fondo)
	fondo.position = Vector2(26 + Graficos.orillas(s.get_viewport()).x, 20)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 9)
	fondo.add_child(caja)
	var bs := {}
	for p in publico:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		v.add_child(ui.etiqueta(p[1], 17))
		var b := ProgressBar.new()
		b.custom_minimum_size = Vector2(150, 10)
		b.show_percentage = false
		b.max_value = 1.0
		b.value = nivel[p[0]]
		b.add_theme_stylebox_override("fill", Interfaz.caja(Color("e0b24a"), 5))
		b.add_theme_stylebox_override("background", Interfaz.caja(Color(0, 0, 0, 0.45), 5))
		v.add_child(b)
		v.add_child(ui.etiqueta(p[2], 13, Interfaz.GRIS))
		caja.add_child(v)
		bs[p[0]] = b
	for r in rondas:
		await ui.decir(r[0], Partida.texto(r[1]))
		var i: int = await ui.elegir(r[2].map(func(o): return Partida.texto(o[0])))
		var o: Array = r[2][i]
		for k in o[1]:
			if k == "_arrepiente":
				arrep = true
				continue
			nivel[k] = clampf(nivel[k] + float(o[1][k]), 0.0, 1.0)
			bs[k].create_tween().tween_property(bs[k], "value", nivel[k], 0.6)
			(bs[k].get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color("7fb069") if nivel[k] > 0.65 else (Color("c4573f") if nivel[k] < 0.3 else Color("e0b24a"))
		await ui.decir("yo", Partida.texto(o[0]))
		if s.auto:
			await s._foto("presentar")
		if str(o[2]) != "":
			await ui.decir(r[0], Partida.texto(str(o[2])))
	var t := 0.0
	for k in nivel:
		t += nivel[k] / nivel.size()
	await s.get_tree().create_timer(0.4).timeout
	fondo.queue_free()
	return {"r": t, "nivel": nivel, "arrepiente": arrep}

# ------------------------------------------------------------------ el problema cuatro: escalones

## De cuantas maneras se sube una escalera de n peldanos dando pasos de 1 o de 2. Se descubren subiendo.
class Escalera extends Control:
	var n := 3
	var va := []
	var halladas := []
	var ui
	var brinco := 0.0
	var repite := 0.0
	var de := 0
	signal nueva
	signal repetida
	func _process(dt: float) -> void:
		brinco = maxf(0.0, brinco - dt * 4.0)
		repite = maxf(0.0, repite - dt)
		queue_redraw()
	func en() -> int:
		var t := 0
		for x in va:
			t += x
		return t
	func paso(k: int) -> void:
		if en() + k > n:
			return
		de = en()
		va.append(k)
		brinco = 1.0
		if en() == n:
			var c := "".join(va.map(func(x): return str(x)))
			if c in halladas:
				repite = 1.4
				repetida.emit()
			else:
				halladas.append(c)
				nueva.emit()
			var z := va
			va = []
			await get_tree().create_timer(0.45).timeout
			z.clear()
	func _pos(k: int) -> Vector2:
		var a := minf(size.x / (n + 2), 96.0)
		var al := minf(size.y * 0.72 / (n + 1), 58.0)
		return Vector2(40 + a * (k + 0.5), size.y - 40 - al * k)
	func _draw() -> void:
		var a := minf(size.x / (n + 2), 96.0)
		var al := minf(size.y * 0.72 / (n + 1), 58.0)
		for k in n + 1:
			var p := Vector2(40 + a * k, size.y - 40 - al * k)
			draw_rect(Rect2(p.x, p.y, a, size.y - p.y), Color("5a3b2a").lightened(k * 0.035))
			draw_rect(Rect2(p.x, p.y, a, 7), Color("c9a06a"))
		var q := 0
		for x in va:
			var p0 := _pos(q)
			var p1 := _pos(q + x)
			var pts := PackedVector2Array()
			for i in 13:
				var u := i / 12.0
				pts.append(p0.lerp(p1, u) - Vector2(0, 34 + sin(u * PI) * 34))
			draw_polyline(pts, Color("ffd36b"), 4, true)
			q += x
		var pj := _pos(en())
		if brinco > 0.0 and not va.is_empty():
			pj = _pos(de).lerp(_pos(en()), 1.0 - brinco) - Vector2(0, sin(brinco * PI) * 34)
		draw_circle(pj - Vector2(0, 46), 12, Color("f1d3b3"))
		draw_rect(Rect2(pj.x - 11, pj.y - 34, 22, 27), Color("8c1f2f"))
		draw_line(pj - Vector2(5, 8), pj - Vector2(5, 0), Color("2a3242"), 6)
		draw_line(pj - Vector2(-5, 8), pj - Vector2(-5, 0), Color("2a3242"), 6)

static func escalones(s: Semestre) -> float:
	var cuantas := [0, 1, 2, 3, 5, 8]
	var pts := 0.0
	for n in [3, 4]:
		var vb := s._velo()
		s._texto(vb, "El problema cuatro", 28)
		s._texto(vb, "¿De cuántas maneras se suben %d escalones, si cada paso es de uno o de dos? Súbelos y encuéntralas todas." % n, 18, Color("e9dcc4"))
		var c := Escalera.new()
		c.n = n
		c.ui = s.ui
		c.custom_minimum_size = Vector2(800, 330)
		vb.add_child(c)
		var l := s.ui.etiqueta("Encontradas: ninguna todavía", 19, Interfaz.LATON)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		hb.add_child(s.ui.boton("Paso de uno", func(): c.paso(1), 22))
		hb.add_child(s.ui.boton("Paso de dos", func(): c.paso(2), 22))
		var fin := [false]
		var ya := s.ui.boton("Creo que son todas", func(): fin[0] = true, 18)
		hb.add_child(ya)
		vb.add_child(hb)
		vb.add_child(l)
		var pon := func() -> void:
			l.text = "Encontradas: " + ",   ".join(c.halladas.map(func(x): return "+".join(Array(str(x).split(""))))) + ("      Esa ya la tenías." if c.repite > 0.0 else "")
		c.nueva.connect(func():
			s.d.son.toca("bien", -12, 1.0 + c.halladas.size() * 0.07)
			pon.call()
			if c.halladas.size() >= cuantas[n]:
				fin[0] = true)
		c.repetida.connect(func():
			s.ui.suena("mal", -16)
			pon.call())
		if s.auto:
			for k in [1, 1, 1, 1]:
				if c.en() < n:
					c.paso(k)
			await s.get_tree().create_timer(0.3).timeout
			await s._foto("escalones")
			for z in ["12", "21", "112", "121", "211", "22", "111"]:
				if c.halladas.size() < cuantas[n]:
					c.halladas.append(z)
			fin[0] = true
		while not fin[0]:
			await s.get_tree().process_frame
		await s.get_tree().create_timer(0.1 if s.auto else 0.8).timeout
		pts += 0.25 * minf(1.0, float(c.halladas.size()) / cuantas[n])
		var bien: bool = c.halladas.size() >= cuantas[n]
		s._cerrar()
		if not bien:
			await s._aviso("Casi", "Faltaban. Eran %d. Lucía encuentra la que se te fue y no dice nada, solo la escribe." % cuantas[n])
	var i := await s.pregunta("Con tres son 3. Con cuatro son 5.", "¿Y con cinco escalones? Sin subirlos.", ["8", "7", "10", "25"])
	pts += 0.25 if i == 0 else 0.0
	var j := await s.pregunta("Son 8", "Jiwoo pregunta lo único que importa: ¿por qué?" if i == 0 else "Eran 8. Jiwoo pregunta lo único que importa: ¿por qué?", ["Porque el último paso fue de uno o de dos: sumas las formas de llegar a esos dos escalones.", "Porque cada vez se duplica y se le resta algo.", "Porque los números impares siempre dan más."])
	pts += 0.25 if j == 0 else 0.0
	await s._aviso("El problema cuatro", "3 + 5 = 8. Para llegar arriba, vienes del escalón de antes o del de antes de ese. Nada más. Ravi se queda mirando la hoja como si le hubiera hablado." if j == 0 else "Era más simple: para llegar arriba, vienes del escalón de antes o del de antes de ese. Por eso 3 + 5 son 8.")
	return pts

# ------------------------------------------------------------------ ritmo: la pala entra al agua

class Pala extends Control:
	var t := -1.6
	var ciclo := 1.7
	var n := 8
	var hechos := []
	var ult := ""
	var ult_t := 0.0
	var puntos := 0.0
	var usados := {}
	var ui
	signal fin
	var agua: ColorRect
	func _ready() -> void:
		agua = ColorRect.new()
		agua.material = ShaderMaterial.new()
		agua.material.shader = load("res://demo/codigo/agua_remo.gdshader")
		agua.show_behind_parent = true
		agua.mouse_filter = Control.MOUSE_FILTER_IGNORE
		agua.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(agua)
	func _process(dt: float) -> void:
		t += dt
		ult_t -= dt
		if t > n * ciclo + 0.5:
			set_process(false)
			fin.emit()
		queue_redraw()
	func toca() -> void:
		var k := roundi(t / ciclo)
		if k < 0 or k >= n or usados.has(k):
			return
		usados[k] = 1
		var e := absf(t - k * ciclo)
		puntos += 1.0 if e < 0.11 else (0.6 if e < 0.24 else 0.0)
		ult = "Limpio" if e < 0.11 else ("Bien" if e < 0.24 else "Salpicaste")
		ult_t = 0.7
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			toca()
	func _unhandled_key_input(ev: InputEvent) -> void:
		if ev.pressed and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_E]:
			toca()
	func _draw() -> void:
		var w := size
		var y := w.y * 0.70
		var f := fposmod(t / ciclo, 1.0)
		var o := sin(f * TAU + PI * 0.5)
		var c := Vector2(w.x * 0.18, w.y * 0.60)
		var punta := Vector2(w.x * (0.60 + 0.05 * sin(f * TAU)), y + 6 + o * 46)
		var eje := (punta - c).normalized()
		var lat := eje.orthogonal()
		agua.material.set_shader_parameter("t", t)
		agua.material.set_shader_parameter("pala", punta / w)
		agua.material.set_shader_parameter("aspecto", w.x / maxf(w.y, 1.0))
		agua.material.set_shader_parameter("estela", smoothstep(-0.1, 0.6, o))
		# el remo: mango de fibra que se adelgaza y pala con los colores del club
		draw_colored_polygon(PackedVector2Array([c - lat * 9, c + lat * 9, punta + lat * 5, punta - lat * 5]), Color("2a2622"))
		draw_line(c - lat * 4, punta - lat * 2, Color(1, 1, 1, 0.28), 2.5, true)
		var b := PackedVector2Array([punta - lat * 7, punta + eje * 26 - lat * 25, punta + eje * 128 - lat * 30, punta + eje * 136 - lat * 6, punta + eje * 130 + lat * 27, punta + eje * 34 + lat * 20, punta + lat * 7])
		draw_colored_polygon(b, Color("8f1b2c"))
		draw_colored_polygon(PackedVector2Array([punta + eje * 92 - lat * 29, punta + eje * 128 - lat * 30, punta + eje * 136 - lat * 6, punta + eje * 130 + lat * 27, punta + eje * 96 + lat * 25]), Color("f1ebdf"))
		draw_polyline(b, Color(1, 1, 1, 0.35), 2.0, true)
		var cerca := absf(fposmod(t + ciclo * 0.5, ciclo) - ciclo * 0.5)
		draw_arc(Vector2(w.x * 0.68, y), 30 + cerca * 110, 0, TAU, 48, Color(1, 0.9, 0.6, 0.9 - cerca * 0.6), 5, true)
		draw_arc(Vector2(w.x * 0.68, y), 30, 0, TAU, 48, Color("ffd36b"), 4, true)
		if ult_t > 0.0:
			draw_string(ui.serif, Vector2(w.x * 0.68 - 70, y - 70), ult, HORIZONTAL_ALIGNMENT_CENTER, 140, 34, Color("ffe9c0"))
		draw_string(ui.serif, Vector2(w.x - 170, 60), "%d de %d" % [clampi(int(t / ciclo) + 1, 1, n), n], HORIZONTAL_ALIGNMENT_RIGHT, 130, 24, Color("ffe3a8"))

static func ritmo(s: Semestre, titulo: String, ayuda: String, n: int, por_min: float) -> float:
	s.d.libre(false)
	s.ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var c := Pala.new()
	c.ui = s.ui
	c.n = n
	c.ciclo = 60.0 / por_min
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(c)
	_pinta_txt(s, c, titulo, 28, Interfaz.CREMA, Vector2(50, 30))
	_pinta_txt(s, c, ayuda, 17, Color("ffe3a8"), Vector2(50, 70))
	# el rio tapa toda la pantalla: mientras tanto el campus no se dibuja y el telefono descansa
	var vp := s.get_viewport()
	var habia := vp.disable_3d
	if s.auto:
		c.t = 3.2
		await s.get_tree().create_timer(0.2).timeout
		await s._foto("ritmo")
		c.puntos = n * 0.8
		c.t = 999.0
	else:
		vp.disable_3d = true
	await c.fin
	vp.disable_3d = habia
	var r := clampf(c.puntos / n, 0.0, 1.0)
	c.queue_free()
	return r

# ------------------------------------------------------------------ apretar sin barrer

class Tuerca extends Control:
	var f := 0.0
	var ap := false
	var ui
	var meta := 0.74
	signal fin
	func _process(dt: float) -> void:
		if ap:
			f += dt * (0.30 + f * 0.55)
			if f >= 1.0:
				f = 1.0
				ap = false
				set_process(false)
				fin.emit()
		queue_redraw()
	func pon(si: bool) -> void:
		if ap and not si:
			set_process(false)
			queue_redraw()
			fin.emit()
		ap = si
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and is_processing():
			pon(ev.pressed)
	func _draw() -> void:
		var c := size * 0.5 + Vector2(0, 10)
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(c + Vector2.from_angle(i * TAU / 6.0 + f * 9.0) * 62.0)
		draw_circle(c, 92, Color("3a3d42"))
		draw_colored_polygon(pts.slice(0, 6), Color("b9bcc0"))
		draw_polyline(pts, Color("6d7075"), 4, true)
		draw_circle(c, 24, Color("55585d"))
		draw_arc(c, 132, -PI * 0.75, PI * 0.75, 64, Color(1, 1, 1, 0.14), 18, true)
		draw_arc(c, 132, -PI * 0.75 + PI * 1.5 * (meta - 0.08), -PI * 0.75 + PI * 1.5 * (meta + 0.08), 24, Color("7fb069"), 18, true)
		draw_arc(c, 132, -PI * 0.75 + PI * 1.5 * 0.94, PI * 0.75, 16, Color("c4573f"), 18, true)
		var a := -PI * 0.75 + PI * 1.5 * f
		draw_line(c + Vector2.from_angle(a) * 112, c + Vector2.from_angle(a) * 154, Color("ffe3a8"), 7, true)

static func apretar(s: Semestre) -> float:
	s.d.libre(false)
	s.ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fondo := ColorRect.new()
	fondo.color = Color("0d0a09c8")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(fondo)
	var c := Tuerca.new()
	c.ui = s.ui
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.add_child(c)
	_pinta_txt(s, fondo, "Apriétalo, pero no tanto", 28, Interfaz.CREMA, Vector2(50, 30))
	_pinta_txt(s, fondo, "Mantén apretado y suelta en lo verde. Cada vez gira más rápido.", 17, Color("ffe3a8"), Vector2(50, 70))
	if s.auto:
		c.f = 0.72
		await s.get_tree().create_timer(0.2).timeout
		await s._foto("apretar")
		c.ap = true
		c.pon.call_deferred(false)
	await c.fin
	s.d.son.toca("bien" if absf(c.f - c.meta) < 0.08 else "mal", -10)
	await s.get_tree().create_timer(0.7).timeout
	var r := clampf(1.0 - absf(c.f - c.meta) * 4.0, 0.0, 1.0)
	fondo.queue_free()
	return r

# ------------------------------------------------------------------ explicar porcentajes con pelotas

class Pelotas extends Control:
	var a := 12
	var b := 20
	var g := 0
	var t := 0.0
	func _process(dt: float) -> void:
		t = minf(1.0, t + dt * 2.2)
		queue_redraw()
	func _sitio(i: int) -> Vector2:
		if g == 0:
			return Vector2(46 + (i % 10) * 52, 46 + (i / 10) * 56)
		# los tiros metidos se reparten parejo entre los grupos
		var k := i / g
		var ancho := size.x / maxi(1, ceili(float(b) / g))
		var col := mini(g, 5)
		var u := i % g
		var esp := minf(44.0, (ancho - 26.0) / col)
		return Vector2(ancho * k + 13 + esp * 0.5 + (u % col) * esp, 46 + (u / col) * 48)
	func _draw() -> void:
		var gr := 0 if g == 0 else ceili(float(b) / g)
		for k in gr:
			var an := size.x / gr
			var lleno: bool = (k + 1) * g <= b
			draw_rect(Rect2(an * k + 4, 8, an - 8, 122), Color(1, 1, 1, 0.07) if lleno else Color(0.8, 0.25, 0.2, 0.25))
		for i in b:
			var p0 := Vector2(46 + (i % 10) * 52, 46 + (i / 10) * 56)
			var p := p0.lerp(_sitio(i), ease(t, 0.3))
			var dentro := i < a
			if g > 0:
				# en cada grupo, los primeros a*g/b son canastas
				dentro = (i % g) < int(round(float(a) * g / b)) if a * g % b == 0 else i < a
			var r := 18.0 if g == 0 or size.x / maxi(1, gr) > 150 else 13.0
			draw_circle(p, r, Color("e07a2f") if dentro else Color("4a4038"))
			draw_arc(p, r, 0, TAU, 24, Color("2a1a10") if dentro else Color("6b5f55"), 2, true)
			if dentro:
				draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color("2a1a10"), 2)
				draw_line(p - Vector2(0, r), p + Vector2(0, r), Color("2a1a10"), 2)

static func explicar(s: Semestre, cual: int) -> float:
	var ej: Array = [[[12, 20, [10, 5, 7]], [9, 12, [4, 5, 7]]], [[14, 20, [10, 3, 8]], [15, 25, [5, 4, 10]]]][cual]
	var pts := 0.0
	for e in ej:
		var a: int = e[0]
		var b: int = e[1]
		var vb := s._velo()
		s._texto(vb, "Mateo metió %d de %d" % [a, b], 30)
		s._texto(vb, "Enséñaselo sin decirle la fórmula. ¿En grupos de cuántos tiros se ve más claro?", 18, Color("e9dcc4"))
		var c := Pelotas.new()
		c.a = a
		c.b = b
		c.custom_minimum_size = Vector2(800, 160)
		vb.add_child(c)
		var dice := s._texto(vb, "\"Son muchas\", dice Mateo.", 19, Interfaz.LATON)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		vb.add_child(hb)
		var r := [0]
		var ops: Array = e[2].duplicate()
		ops.sort()
		for g in ops:
			hb.add_child(s.ui.boton("De %d en %d" % [g, g], func(): r[0] = g, 20))
		var fallos := 0
		while true:
			if s.auto:
				await s.get_tree().create_timer(0.2).timeout
				r[0] = e[2][0]
			while r[0] == 0:
				await s.get_tree().process_frame
			c.g = r[0]
			c.t = 0.0
			s.ui.suena("toque", -8)
			if b % r[0] == 0 and (a * r[0]) % b == 0:
				dice.text = "\"En cada montón hay %d de %d. En todos igual.\" Se endereza en la silla." % [a * r[0] / b, r[0]]
				s.d.son.toca("bien", -12)
				break
			fallos += 1
			dice.text = "\"Me sobran\", dice. Y sí: con %d no salen parejos. Prueba otro." % r[0]
			r[0] = 0
		pts += maxf(0.0, 0.25 - fallos * 0.12)
		if s.auto:
			await s.get_tree().create_timer(0.6).timeout
			await s._foto("explicar")
		for x in hb.get_children():
			x.queue_free()
		await s.get_tree().create_timer(0.1 if s.auto else 1.0).timeout
		s._texto(vb, "Entonces, si tirara 100, ¿cuántas metería?", 20)
		var hb2 := HBoxContainer.new()
		hb2.add_theme_constant_override("separation", 12)
		vb.add_child(hb2)
		var bueno := int(round(100.0 * a / b))
		var os := [bueno, a * 10 if a * 10 != bueno and a * 10 < 200 else bueno + 8, bueno - 15, 100 - (b - a)]
		os.sort()
		var z := [-1]
		for o in os:
			hb2.add_child(s.ui.boton(str(o), func(): z[0] = o, 22))
		if s.auto:
			z[0] = bueno
		while z[0] < 0:
			await s.get_tree().process_frame
		if z[0] == bueno:
			pts += 0.25
			s.d.son.toca("destello", -12)
			dice.text = "\"%d. O sea que %d por ciento es eso. De cada cien.\" Lo dice bajito, como si fuera de él." % [bueno, bueno]
		else:
			dice.text = "Mateo hace la cuenta con los dedos. \"%d\", dice. \"Tú dijiste %d.\" Tiene razón él." % [bueno, z[0]]
			s.ui.suena("mal", -14)
		await s.get_tree().create_timer(0.1 if s.auto else 2.4).timeout
		s._cerrar()
	s.d.libre(false)
	return pts
