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
		draw_rect(Rect2(w.x * 0.29, 0, w.x * 0.42, w.y), Color(0.05, 0.03, 0.08, 0.55))
		for i in 3:
			var x := w.x * (0.36 + 0.14 * i)
			draw_line(Vector2(x, 0), Vector2(x, base), Color(cs[i], 0.18), 3)
			draw_circle(Vector2(x, base), 40.0 + 5.0 * (1.0 - pulso), Color(cs[i], 0.20 + 0.5 * brillo[i]))
			draw_arc(Vector2(x, base), 40, 0, TAU, 40, cs[i], 4, true)
		for g in golpes:
			if g[2] != "":
				continue
			var u: float = (g[0] - t) / 1.6
			if u < 1.0 and u > -0.2:
				var p := Vector2(w.x * (0.36 + 0.14 * g[1]), base * (1.0 - u))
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
	if s.auto:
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
			b.add_theme_font_size_override("font_size", 17)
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
			b.add_theme_font_size_override("font_size", 13)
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
	for p in publico:
		nivel[p[0]] = 0.35 + ventaja * 0.12
	var caja := HBoxContainer.new()
	caja.add_theme_constant_override("separation", 26)
	ui.raiz.add_child(caja)
	caja.position = Vector2(60 + Graficos.orillas(s.get_viewport()).x, 26)
	var bs := {}
	for p in publico:
		var v := VBoxContainer.new()
		v.add_child(ui.etiqueta(p[1], 18))
		var b := ProgressBar.new()
		b.custom_minimum_size = Vector2(170, 12)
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
		if not s.auto:
			await ui.decir(r[0], Partida.texto(r[1]))
		var i := 0
		if not s.auto:
			i = await ui.elegir(r[2].map(func(o): return Partida.texto(o[0])))
		var o: Array = r[2][i]
		for k in o[1]:
			nivel[k] = clampf(nivel[k] + float(o[1][k]), 0.0, 1.0)
			bs[k].create_tween().tween_property(bs[k], "value", nivel[k], 0.6)
			(bs[k].get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color("7fb069") if nivel[k] > 0.65 else (Color("c4573f") if nivel[k] < 0.3 else Color("e0b24a"))
		if not s.auto and str(o[2]) != "":
			await ui.decir(r[0] if r[0] != "yo" else "voz", Partida.texto(str(o[2])))
	var t := 0.0
	for k in nivel:
		t += nivel[k] / nivel.size()
	await s.get_tree().create_timer(0.4).timeout
	if s.auto:
		await s._foto("presentar")
	caja.queue_free()
	return {"r": t, "nivel": nivel}
