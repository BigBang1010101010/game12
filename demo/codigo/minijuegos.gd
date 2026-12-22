extends RefCounted
class_name Minijuegos
## Juegos cortos que aparecen en el campus: frisbee, guerra de nieve, ajedrez y trivia.

static func jugar(cual: String, s: Semestre) -> void:
	match cual:
		"frisbee": await _frisbee(s)
		"nieve": await _nieve(s)
		"ajedrez": await _ajedrez(s)
		"trivia": await _trivia(s)

static func _lienzo(s: Semestre, c: Control, titulo: String, ayuda: String) -> Control:
	s.d.libre(false)
	s.ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(c)
	s._panel = c
	var t := s.ui.etiqueta(titulo, 30, Interfaz.CREMA)
	t.position = Vector2(60, 34)
	c.add_child(t)
	var a := s.ui.etiqueta(ayuda, 18, Interfaz.LATON)
	a.position = Vector2(60, 76)
	c.add_child(a)
	return c

static func _premio(s: Semestre, titulo: String, texto: String, ef: Dictionary) -> void:
	s._cerrar()
	Efectos.aplicar(s.v, int(s.v.dia), ef)
	await s._aviso(titulo, texto)

# ------------------------------------------------------------------ frisbee

class Disco extends Control:
	var t := 0.0
	var dura := 1.7
	var vivo := false
	var toque := -1.0
	var curva := 0.0
	var res := 0.0
	signal listo
	func lanza(d: float, c: float) -> void:
		t = 0.0
		dura = d
		curva = c
		toque = -1.0
		vivo = true
	func _p(u: float) -> Vector2:
		var w := size
		return Vector2(lerpf(w.x * 0.16, w.x * 0.62, u) + sin(u * PI) * curva * w.x * 0.22, lerpf(w.y * 0.36, w.y * 0.66, u) - sin(u * PI) * w.y * 0.16)
	func _process(dt: float) -> void:
		if vivo:
			t += dt
			if t > dura * 1.16:
				_fin()
		queue_redraw()
	func _fin() -> void:
		vivo = false
		var e := absf((toque if toque >= 0.0 else dura * 1.6) - dura) / dura
		res = 1.0 if e < 0.055 else (0.6 if e < 0.13 else 0.0)
		listo.emit()
	func _input(ev: InputEvent) -> void:
		if vivo and toque < 0.0 and ((ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventKey and ev.pressed and ev.physical_keycode in [KEY_E, KEY_SPACE])):
			toque = t
			_fin()
			get_viewport().set_input_as_handled()
	func _draw() -> void:
		var w := size
		draw_rect(Rect2(Vector2.ZERO, w), Color("8fb4d6"))
		draw_rect(Rect2(0, w.y * 0.42, w.x, w.y * 0.58), Color("6f8a3e"))
		for i in 9:
			var x := w.x * (i + 0.5) / 9.0
			draw_circle(Vector2(x, w.y * 0.40), w.y * (0.10 + 0.03 * (i % 3)), [Color("b8642a"), Color("c98f2e"), Color("8c3a22")][i % 3])
			draw_rect(Rect2(x - 6, w.y * 0.40, 12, w.y * 0.1), Color("4a3424"))
		draw_rect(Rect2(0, w.y * 0.5, w.x, w.y * 0.5), Color("7a9544"))
		# quien lanza
		var a := Vector2(w.x * 0.14, w.y * 0.52)
		draw_circle(a + Vector2(0, -46), 13, Color("b07a55"))
		draw_line(a + Vector2(0, -34), a + Vector2(0, 14), Color("7d2230"), 20)
		draw_line(a + Vector2(-5, 12), a + Vector2(-9, 56), Color("3a4252"), 9)
		draw_line(a + Vector2(5, 12), a + Vector2(12, 56), Color("3a4252"), 9)
		draw_line(a + Vector2(6, -26), a + Vector2(34, -34), Color("b07a55"), 7)
		# tus manos: el aro donde hay que atraparlo
		var m := Vector2(w.x * 0.62, w.y * 0.66)
		draw_arc(m, 62, 0, TAU, 60, Color(1, 0.95, 0.8, 0.9), 4)
		var u := clampf(t / dura, 0.0, 1.16)
		if vivo:
			draw_arc(m, 62 + 210 * maxf(0.0, 1.0 - u), 0, TAU, 60, Color(1, 0.85, 0.45, 0.75), 3)
			var p := _p(u)
			var r := lerpf(10, 46, u)
			draw_set_transform(p + Vector2(0, 90 * (1.0 - u) + 60), 0, Vector2(1, 0.22))
			draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.22))
			draw_set_transform(p, sin(t * 3.0) * 0.12, Vector2(1, 0.36))
			draw_circle(Vector2.ZERO, r, Color("c93c33"))
			draw_circle(Vector2.ZERO, r * 0.72, Color("e2574c"))
			draw_arc(Vector2.ZERO, r * 0.45, t * 14.0, t * 14.0 + 2.0, 12, Color("ffd9c8"), 3)
			draw_set_transform(Vector2.ZERO)

static func _frisbee(s: Semestre) -> void:
	var c := Disco.new()
	_lienzo(s, c, "Frisbee en el pasto", "Toca cuando el aro grande llegue al chico. Cada tiro viene más rápido.")
	var puntos := 0.0
	await s.get_tree().create_timer(1.0).timeout
	for i in 6:
		c.lanza([1.9, 1.6, 1.4, 1.25, 1.1, 0.95][i], [0.0, 0.5, -0.5, 0.8, -0.8, 0.3][i])
		if s.auto:
			c.toque = c.dura
			c._fin.call_deferred()
		await c.listo
		puntos += c.res
		s.d.son.toca("toque", -4)
		s.ui.flota("¡Limpia!" if c.res >= 1.0 else ("Con la punta de los dedos" if c.res > 0.0 else "Se fue"), 0.62, 0.42, Interfaz.CREMA, 0.6, 30)
		await s.get_tree().create_timer(0.75).timeout
	var g := int(round(puntos / 6.0 * 100.0))
	await _premio(s, "Frisbee: %d%%" % g, "Te aplauden de pie. Te piden que vengas el jueves." if g >= 80 else ("Sudaste, te reíste y nadie contó los puntos." if g >= 40 else "Pasaste más tiempo buscando el disco en los arbustos. Igual te piden que vuelvas."), {"estres": -9, "energia": -9, "hab.resistencia": 0.05, "hab.social": 0.05, "red": 1 if g >= 40 else 0})

# ------------------------------------------------------------------ nieve

class Nieve extends Control:
	var blancos := []       # [pos 0..1, nace, dura, tocado]
	var bolas := []
	var t := 0.0
	var puntos := 0
	var golpes := 0
	const TOTAL := 26.0
	signal fin
	func _ready() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var x := 0.8
		while x < TOTAL - 1.2:
			blancos.append([r.randi() % 7, x, lerpf(1.7, 0.95, x / TOTAL), false])
			x += lerpf(1.05, 0.55, x / TOTAL)
	func _lugar(k: int) -> Vector2:
		return Vector2(size.x * (0.13 + 0.123 * k), size.y * (0.60 if k % 2 == 0 else 0.50))
	func _process(dt: float) -> void:
		t += dt
		for b in blancos:
			if not b[3] and t > b[1] + b[2] and b.size() == 4:
				b.append(1)
				golpes += 1
		if t > TOTAL:
			set_process(false)
			fin.emit()
		queue_redraw()
	func _input(ev: InputEvent) -> void:
		var p := Vector2.INF
		if ev is InputEventMouseButton and ev.pressed:
			p = ev.position
		if p == Vector2.INF:
			return
		bolas.append([p, t])
		for b in blancos:
			if not b[3] and t >= b[1] and t <= b[1] + b[2] and p.distance_to(_lugar(b[0]) + Vector2(0, -46)) < 66:
				b[3] = true
				b.append(t)
				puntos += 1
				break
	func _draw() -> void:
		var w := size
		draw_rect(Rect2(Vector2.ZERO, w), Color("aebfd4"))
		for i in 5:
			var x := w.x * (i + 0.5) / 5.0
			draw_rect(Rect2(x - w.x * 0.08, w.y * 0.16, w.x * 0.16, w.y * 0.3), Color("8d4a38"))
			for q in 6:
				draw_rect(Rect2(x - w.x * 0.065 + (q % 3) * w.x * 0.05, w.y * (0.20 + 0.12 * (q / 3)), w.x * 0.026, w.y * 0.07), Color("e9e4d4"))
		draw_rect(Rect2(0, w.y * 0.44, w.x, w.y * 0.56), Color("eef3f8"))
		for k in 7:
			var c := _lugar(k)
			for b in blancos:
				if b[0] == k and t >= b[1] and t <= b[1] + b[2]:
					var u: float = (t - b[1]) / b[2]
					var y := 46.0 * sin(clampf(u, 0, 1) * PI)
					var o := c + Vector2(0, -y)
					draw_circle(o, 24, [Color("c99a77"), Color("7a4e36"), Color("e0b48f")][k % 3])
					draw_rect(Rect2(o + Vector2(-25, -30), Vector2(50, 18)), [Color("8c1f2f"), Color("2f5a45"), Color("33415c"), Color("c08a2e")][k % 4])
					draw_circle(o + Vector2(-8, -2), 3, Color("201814"))
					draw_circle(o + Vector2(8, -2), 3, Color("201814"))
					if b[3]:
						draw_circle(o, 20, Color(1, 1, 1, 0.92))
			# trinchera
			draw_rect(Rect2(c + Vector2(-62, 0), Vector2(124, 58)), Color("dfe8f1"))
			draw_circle(c + Vector2(-40, 4), 24, Color("dfe8f1"))
			draw_circle(c + Vector2(4, -2), 28, Color("e6eef5"))
			draw_circle(c + Vector2(42, 5), 23, Color("dfe8f1"))
		for b in bolas:
			var u: float = t - b[1]
			if u < 0.35:
				draw_circle(b[0], 30 * (1.0 - u) + 40 * u, Color(1, 1, 1, 1.0 - u * 2.8))
		for i in 60:
			var x := fmod(Vida.azar(i, 1) * w.x + sin(t + i) * 14.0, w.x)
			draw_circle(Vector2(x, fmod(Vida.azar(i, 2) * w.y + t * (40 + 30 * Vida.azar(i, 3)), w.y)), 2.2, Color(1, 1, 1, 0.8))
		draw_rect(Rect2(60, w.y - 34, (w.x - 120) * (1.0 - t / TOTAL), 6), Color("7d2230"))

static func _nieve(s: Semestre) -> void:
	var c := Nieve.new()
	_lienzo(s, c, "Guerra de nieve", "Toca a quien se asome antes de que se esconda.")
	if s.auto:
		c.t = 25.0
		c.puntos = 12
	await c.fin
	var g := c.puntos
	var de := c.blancos.size()
	await _premio(s, "%d de %d" % [g, de], "Tu dormitorio gana el Yard. Dura hasta que sale Walter con la pala." if g > de * 0.6 else "Terminas con nieve dentro de los calcetines. Fue la mejor hora del invierno.", {"estres": -14, "energia": -10, "rep": 1, "hab.resistencia": 0.04})

# ------------------------------------------------------------------ ajedrez: mate en una


class Tablero extends Control:
	var casillas := {}         # Vector2i(col, fila desde arriba) -> letra
	var sel := Vector2i(-1, -1)
	var jugada := ""
	signal movio
	func pon(fen: String) -> void:
		casillas.clear()
		var f := 0
		for fila in fen.split(" ")[0].split("/"):
			var c := 0
			for ch in fila:
				if ch.is_valid_int():
					c += int(ch)
				else:
					casillas[Vector2i(c, f)] = ch
					c += 1
			f += 1
		sel = Vector2i(-1, -1)
		queue_redraw()
	func _lado() -> float: return minf(size.y * 0.095, 66.0)
	func _o() -> Vector2: return Vector2(size.x * 0.5 - _lado() * 4, size.y * 0.17)
	func _nombre(c: Vector2i) -> String: return "abcdefgh"[c.x] + str(8 - c.y)
	func _input(ev: InputEvent) -> void:
		if not (ev is InputEventMouseButton and ev.pressed):
			return
		var p: Vector2 = (ev.position - _o()) / _lado()
		var c := Vector2i(floori(p.x), floori(p.y))
		if c.x < 0 or c.y < 0 or c.x > 7 or c.y > 7:
			return
		var ch: String = casillas.get(c, "")
		if ch != "" and ch == ch.to_upper():
			sel = c
		elif sel.x >= 0:
			jugada = _nombre(sel) + _nombre(c)
			casillas[c] = casillas[sel]
			casillas.erase(sel)
			sel = Vector2i(-1, -1)
			movio.emit()
		queue_redraw()
	func _draw() -> void:
		var l := _lado()
		var o := _o()
		draw_rect(Rect2(Vector2.ZERO, size), Color("171210"))
		draw_rect(Rect2(o - Vector2(12, 12), Vector2(l * 8 + 24, l * 8 + 24)), Color("4a3020"))
		for y in 8:
			for x in 8:
				draw_rect(Rect2(o + Vector2(x, y) * l, Vector2(l, l)), Color("e8d9b8") if (x + y) % 2 == 0 else Color("8a6246"))
		if sel.x >= 0:
			draw_rect(Rect2(o + Vector2(sel) * l, Vector2(l, l)), Color(0.95, 0.8, 0.35, 0.55))
		for c in casillas:
			_pieza(casillas[c], o + (Vector2(c) + Vector2(0.5, 0.5)) * l, l * 0.42)
	## siluetas propias, en unidades de -1 a 1
	func _pieza(ch: String, c: Vector2, k: float) -> void:
		var blanca := ch == ch.to_upper()
		var f := Color("f7f0e0") if blanca else Color("2a211c")
		var b := Color("3a2c22") if blanca else Color("d9c9a8")
		var formas := []
		var base := [Vector2(-0.72, 0.92), Vector2(0.72, 0.92), Vector2(0.62, 0.66), Vector2(-0.62, 0.66)]
		match ch.to_lower():
			"p": formas = [[Vector2(-0.5, 0.7), Vector2(0.5, 0.7), Vector2(0.18, 0.0), Vector2(-0.18, 0.0)]]
			"r": formas = [[Vector2(-0.46, 0.7), Vector2(0.46, 0.7), Vector2(0.40, -0.4), Vector2(-0.40, -0.4)], [Vector2(-0.6, -0.4), Vector2(0.6, -0.4), Vector2(0.6, -0.85), Vector2(0.34, -0.85), Vector2(0.34, -0.62), Vector2(0.14, -0.62), Vector2(0.14, -0.85), Vector2(-0.14, -0.85), Vector2(-0.14, -0.62), Vector2(-0.34, -0.62), Vector2(-0.34, -0.85), Vector2(-0.6, -0.85)]]
			"n": formas = [[Vector2(-0.45, 0.7), Vector2(0.52, 0.7), Vector2(0.5, 0.0), Vector2(0.34, -0.55), Vector2(0.02, -0.92), Vector2(-0.08, -0.68), Vector2(-0.62, -0.18), Vector2(-0.56, 0.08), Vector2(-0.3, 0.1), Vector2(-0.02, -0.08), Vector2(-0.34, 0.36)]]
			"b": formas = [[Vector2(-0.45, 0.7), Vector2(0.45, 0.7), Vector2(0.22, 0.32), Vector2(0.42, -0.12), Vector2(0.0, -0.78), Vector2(-0.42, -0.12), Vector2(-0.22, 0.32)]]
			"q": formas = [[Vector2(-0.5, 0.7), Vector2(0.5, 0.7), Vector2(0.78, -0.55), Vector2(0.36, 0.0), Vector2(0.3, -0.78), Vector2(0.0, -0.08), Vector2(-0.3, -0.78), Vector2(-0.36, 0.0), Vector2(-0.78, -0.55)]]
			"k": formas = [[Vector2(-0.46, 0.7), Vector2(0.46, 0.7), Vector2(0.72, 0.0), Vector2(0.4, -0.36), Vector2(0.0, -0.12), Vector2(-0.4, -0.36), Vector2(-0.72, 0.0)], [Vector2(-0.08, -0.2), Vector2(0.08, -0.2), Vector2(0.08, -0.95), Vector2(-0.08, -0.95)], [Vector2(-0.24, -0.64), Vector2(0.24, -0.64), Vector2(0.24, -0.78), Vector2(-0.24, -0.78)]]
		for g in [base] + formas:
			var pts := PackedVector2Array()
			for v in g:
				pts.append(c + v * k)
			draw_colored_polygon(pts, f)
			pts.append(pts[0])
			draw_polyline(pts, b, 1.8, true)
		if ch.to_lower() == "p":
			draw_circle(c + Vector2(0, -0.26) * k, 0.33 * k, f)
			draw_arc(c + Vector2(0, -0.26) * k, 0.33 * k, 0, TAU, 28, b, 1.8, true)
		if ch.to_lower() == "b":
			draw_circle(c + Vector2(0, -0.84) * k, 0.12 * k, f)
			draw_arc(c + Vector2(0, -0.84) * k, 0.12 * k, 0, TAU, 16, b, 1.6, true)
		if ch.to_lower() == "q":
			for x in [[-0.78, -0.62], [-0.3, -0.86], [0.3, -0.86], [0.78, -0.62]]:
				draw_circle(c + Vector2(x[0], x[1]) * k, 0.1 * k, f)
				draw_arc(c + Vector2(x[0], x[1]) * k, 0.1 * k, 0, TAU, 14, b, 1.5, true)

static func _ajedrez(s: Semestre) -> void:
	var l: Array = Datos.de("ajedrez").mates
	var ini := int(Datos.n(s.v, "flag.mates"))
	var c := Tablero.new()
	_lienzo(s, c, "Mate en una", "Juegas blancas. Toca una pieza y luego a dónde va. Tres tableros.")
	var bien := 0
	for i in 3:
		var m: Array = l[(ini + i) % l.size()]
		c.pon(m[0])
		if s.auto:
			c.jugada = m[1][0]
			await s.get_tree().create_timer(0.2).timeout
			await s._foto("ajedrez")
		else:
			await c.movio
		var ok: bool = c.jugada in m[1]
		bien += int(ok)
		s.ui.flota("Jaque mate." if ok else "Se escapa. Era %s." % m[2], 0.5, 0.08, Color("bcd3a8") if ok else Color("e0b0a0"), 1.2, 30)
		await s.get_tree().create_timer(1.7).timeout
	Datos.pon(s.v, "flag.mates", (ini + 3) % l.size())
	await _premio(s, "%d de 3" % bien, "El señor de la gorra te da la mano. \"Mañana sin ayuda\", dice. No te estaba ayudando nadie." if bien == 3 else ("\"Ves el tablero\", dice. \"Todavía no lo crees.\"" if bien > 0 else "\"Siéntate mañana\", dice. \"El tablero no se va a mover.\""), {"hab.ciencias": 0.02 + 0.03 * bien, "estres": -4, "rep": 1 if bien == 3 else 0})

# ------------------------------------------------------------------ trivia

static func _trivia(s: Semestre) -> void:
	var l: Array = Datos.de("temario").trivia.duplicate()
	for i in range(l.size() - 1, 0, -1):
		var r := s.rng.randi() % (i + 1)
		var z = l[i]
		l[i] = l[r]
		l[r] = z
	var r := await Practica.jugar(s, "Trivia", l.slice(0, 6), 14.0, false)
	var ef := {"estres": -8, "energia": -6, "hab.social": 0.06}
	for id in Social.miembros_grupo(s.v):
		ef["rel." + id] = 2
	if r.bien >= 5:
		ef.dinero = 25
		ef.rep = 1
	Efectos.aplicar(s.v, int(s.v.dia), ef)
	await s._aviso("%d de %d" % [r.bien, r.n], "Primer lugar. Reparten 100 dólares entre los cuatro de la mesa y se los gastan ahí mismo. Bueno, casi." if r.bien >= 5 else ("Cuarto lugar. Discuten toda la noche la pregunta tres." if r.bien >= 3 else "Último lugar, con el mejor nombre de equipo."))
