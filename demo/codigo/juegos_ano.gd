extends RefCounted
class_name JuegosAno
## Minijuegos de los capitulos 4 en adelante. Todos devuelven 0..1.
## Pruebas: JUEGA=bien | mal | nada decide como los juega el piloto.

static func piloto() -> String:
	return OS.get_environment("JUEGA") if OS.has_environment("JUEGA") else "bien"

## Mientras dura un reto, el personaje se queda quieto y nada mas ocupa la pantalla
static func toma(s: Semestre, c: Control) -> void:
	s.d.libre(false)
	s.ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	c.tree_exiting.connect(func(): s.ui.ocupado = false)

## Deja repetir si salio mal. A la tercera, con ayuda.
static func intenta(s: Semestre, juego: Callable) -> float:
	var r := 0.0
	for n in 3:
		r = await juego.call(n == 2)
		if r >= 0.4 or s.auto or n == 2:
			return r
		if await s.pregunta("No salió como querías", "Puedes repetirlo. No cuenta en tu contra.", ["Otra vez" + (", con ayuda" if n == 1 else ""), "Seguir así"]) == 1:
			return r
	return r

# ================================================================ la regata: timon por los arcos

class Rio2 extends Control:
	const LARGO := 760.0
	const PUENTES := [150.0, 330.0, 520.0, 690.0]
	var x := 0.0             # metros desde el centro del rio
	var giro := 0.0
	var timon := 0.0
	var dist := 0.0
	var vel := 9.0
	var t := 0.0
	var fuerza := 3
	var empuje := 0.0
	var golpes := 0
	var pasados := 0
	var aviso := ""
	var aviso_t := 0.0
	var ayuda := false
	var otros := []          # [distancia, x, velocidad, pasado]
	var hecho := {}
	var toca := 0.0
	signal fin
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		for k in 5:
			otros.append([70.0 + k * 125.0, (-1.0 if k % 2 == 0 else 1.0) * 9.0, 5.2, false])
	func centro(d: float) -> float:
		return sin(d * 0.0085) * 34.0 + sin(d * 0.021 + 1.0) * 9.0
	func ancho(d: float) -> float:
		return 27.0 + sin(d * 0.013) * 4.0
	func arco(k: int) -> float:
		return [4.0, -6.0, 7.0, 0.0][k]
	func di(q: String) -> void:
		aviso = q
		aviso_t = 1.1
	func _process(dt: float) -> void:
		t += dt
		aviso_t -= dt
		empuje = maxf(0.0, empuje - dt)
		var tecla := Input.get_axis("move_left", "move_right") if InputMap.has_action("move_left") else 0.0
		timon = lerpf(timon, clampf(toca + tecla, -1.0, 1.0), clampf(dt * 5.0, 0.0, 1.0))
		giro = clampf(lerpf(giro, timon * 0.62, clampf(dt * 1.5, 0.0, 1.0)), -0.62, 0.62)
		vel = lerpf(vel, 9.0 + (5.0 if empuje > 0.0 else 0.0), clampf(dt * 1.2, 0.0, 1.0))
		var antes := dist
		dist += vel * dt * cos(giro)
		x += vel * dt * sin(giro) - (centro(dist) - centro(antes))
		var w := ancho(dist)
		if absf(x) > w - 2.0:
			x = signf(x) * (w - 2.0)
			giro *= -0.35
			vel = minf(vel, 4.0)
			_golpe("orilla", 1.4)
		for k in PUENTES.size():
			if antes < PUENTES[k] and dist >= PUENTES[k]:
				if absf(x - arco(k)) > (9.5 if ayuda else 7.5):
					vel = 2.5
					x = lerpf(x, arco(k), 0.7)
					_golpe("p%d" % k, 0.0)
				else:
					di("¡Por en medio!")
		for o in otros:
			o[0] += o[2] * dt
			if not o[3] and o[0] < dist - 14.0:
				o[3] = true
				pasados += 1
				di("Pasaste un bote")
			if absf(o[0] - dist) < 17.0 and absf(o[1] - x) < 5.0:
				vel = minf(vel, 5.0)
				x += signf(x - o[1] + 0.01) * dt * 7.0
				_golpe("b%d" % otros.find(o), 0.0)
		if dist >= LARGO:
			set_process(false)
			fin.emit()
		queue_redraw()
	func _golpe(k: String, cada: float) -> void:
		if hecho.has(k) and (cada <= 0.0 or t - hecho[k] < cada):
			return
		hecho[k] = t
		golpes += 1
		di("¡Remos!" if k.begins_with("b") else "¡Cuidado!")
	func usa() -> void:
		if fuerza > 0 and empuje <= 0.0:
			fuerza -= 1
			empuje = 3.2
			di("¡Diez fuertes!")
	func nota() -> float:
		return clampf(1.0 - golpes * 0.11 - maxf(0.0, t - 82.0) * 0.012 + pasados * 0.04, 0.0, 1.0)
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			toca = (clampf((ev.position.x / size.x - 0.5) * 3.2, -1.0, 1.0)) if ev.pressed else 0.0
		elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			toca = clampf((ev.position.x / size.x - 0.5) * 3.2, -1.0, 1.0)
	func _draw() -> void:
		var e := size.y / 74.0
		var by := size.y * 0.70
		var p := func(mx: float, md: float) -> Vector2: return Vector2(size.x * 0.5 + (mx + centro(md) - centro(dist)) * e, by - (md - dist) * e)
		draw_rect(Rect2(Vector2.ZERO, size), Color("6f7f45"))
		var pasto := RandomNumberGenerator.new()
		# rio
		var izq := PackedVector2Array()
		var der := PackedVector2Array()
		var d0 := dist - 26.0
		for i in 44:
			var d := d0 + i * 2.2
			izq.append(p.call(-ancho(d), d))
			der.append(p.call(ancho(d), d))
		for q in [[2.6, Color("c9b27c")], [1.2, Color("8d7a55")], [0.0, Color("2f5d78")]]:
			var pol := PackedVector2Array()
			for a in izq: pol.append(a - Vector2(q[0] * e, 0))
			for i in range(der.size() - 1, -1, -1): pol.append(der[i] + Vector2(q[0] * e, 0))
			draw_colored_polygon(pol, q[1])
		# brillos del agua que corren
		for i in 46:
			var d := d0 + fposmod(i * 7.37 - t * 1.2 + 0.0, 97.0) if false else floorf(d0 / 97.0) * 97.0 + i * 2.11
			if d < d0: d += 97.0
			pasto.seed = int(d * 100.0)
			var mx := pasto.randf_range(-0.9, 0.9) * ancho(d)
			var a: Vector2 = p.call(mx + sin(t + d) * 0.5, d)
			draw_line(a, a + Vector2(pasto.randf_range(1.5, 4.5) * e, 0), Color(0.75, 0.88, 0.95, 0.20), maxf(1.0, e * 0.22), true)
		# arboles de otono en las orillas
		for i in 40:
			var d := floorf(d0 / 100.0) * 100.0 + i * 2.5
			for vuelta in 2:
				var dd := d + vuelta * 100.0
				if dd < d0 - 5.0 or dd > d0 + 100.0: continue
				pasto.seed = int(dd * 10.0) + 5
				var lado := 1.0 if i % 2 == 0 else -1.0
				var a: Vector2 = p.call(lado * (ancho(dd) + pasto.randf_range(7.0, 34.0)), dd)
				var r := pasto.randf_range(2.6, 4.6) * e
				var c: Color = [Color("c8641f"), Color("d99a2b"), Color("a83a22"), Color("7c8a35")][pasto.randi() % 4]
				draw_circle(a + Vector2(r * 0.25, r * 0.3), r, Color(0.1, 0.12, 0.05, 0.35))
				draw_circle(a, r, c.darkened(0.12))
				draw_circle(a - Vector2(r, r) * 0.25, r * 0.62, c.lightened(0.12))
		# otros botes
		for k in otros.size():
			var o: Array = otros[k]
			if absf(o[0] - dist) < 75.0:
				_bote(p.call(o[1], o[0]), 0.0, e, [Color("f0f0ea"), Color("3f6fb0"), Color("d9b93c")][k % 3], t * 0.8 + k)
		_bote(p.call(x, dist), giro, e, Color("a51c30"), t * (1.35 if empuje > 0 else 1.0))
		# puentes: se pasa por el arco claro
		for k in PUENTES.size():
			var dk: float = PUENTES[k]
			if absf(dk - dist - 18.0) > 62.0: continue
			var w := ancho(dk) + 12.0
			var ar := arco(k)
			var med := 9.5 if ayuda else 7.5
			var y: float = p.call(0.0, dk).y
			for s2 in [[-w, ar - med], [ar + med, w]]:
				var a: Vector2 = p.call(s2[0], dk)
				var b: Vector2 = p.call(s2[1], dk)
				draw_rect(Rect2(Vector2(a.x, y - 3.4 * e), Vector2(b.x - a.x, 6.8 * e)), Color("6e4a3a"))
				draw_rect(Rect2(Vector2(a.x, y - 2.6 * e), Vector2(b.x - a.x, 5.2 * e)), Color("a8836a"))
			var a1: Vector2 = p.call(ar - med, dk)
			var b1: Vector2 = p.call(ar + med, dk)
			draw_rect(Rect2(Vector2(a1.x, y - 3.4 * e), Vector2(b1.x - a1.x, 6.8 * e)), Color(1.0, 0.85, 0.45, 0.30))
			for q in [a1, b1]:
				draw_circle(Vector2(q.x, y), 2.0 * e, Color("5a3a2c"))
			if dk > dist + 12.0:
				var ce := Vector2((a1.x + b1.x) * 0.5, y + 8.0 * e + sin(t * 5.0) * e)
				draw_colored_polygon(PackedVector2Array([ce + Vector2(0, -2.6 * e), ce + Vector2(-2.2 * e, 1.2 * e), ce + Vector2(2.2 * e, 1.2 * e)]), Color("ffe08a"))
		draw_rect(Rect2(0, 0, size.x, 96), Color(0.05, 0.04, 0.03, 0.62))
		# avance
		draw_rect(Rect2(50, size.y - 22, size.x - 100, 6), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(50, size.y - 22, (size.x - 100) * dist / LARGO, 6), Interfaz.LATON)
		if aviso_t > 0.0:
			var f := ThemeDB.fallback_font
			draw_string_outline(f, Vector2(0, size.y * 0.32), aviso, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, 10, Color(0, 0, 0, 0.6))
			draw_string(f, Vector2(0, size.y * 0.32), aviso, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, Color("fff0c8"))
	func _bote(c: Vector2, g: float, e: float, col: Color, fase: float) -> void:
		draw_set_transform(c, g, Vector2.ONE)
		var m := sin(fase * 4.2)
		draw_colored_polygon(PackedVector2Array([Vector2(-0.7, 10) * e, Vector2(0.7, 10) * e, Vector2(2.6, 24) * e, Vector2(-2.6, 24) * e]), Color(0.85, 0.94, 1.0, 0.14))
		for i in 8:
			var y := (-5.6 + i * 1.6) * e
			var l := 1.0 if i % 2 == 0 else -1.0
			var pu := Vector2(l * 4.3 * e, y + m * 1.25 * e)
			draw_line(Vector2(0, y), pu, Color("e8dcc0"), maxf(1.0, 0.16 * e), true)
			draw_line(pu, pu + Vector2(l * 1.0 * e, m * 0.25 * e), col, maxf(2.0, 0.55 * e), true)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -9.6) * e, Vector2(0.62, -6) * e, Vector2(0.62, 7) * e, Vector2(0, 9.6) * e, Vector2(-0.62, 7) * e, Vector2(-0.62, -6) * e]), col)
		for i in 8:
			draw_circle(Vector2(0, (-5.6 + i * 1.6 + m * 0.18) * e), 0.46 * e, [Color("3a2a22"), Color("c79a5a"), Color("1f1a18")][i % 3])
		draw_circle(Vector2(0, 7.6 * e), 0.5 * e, Color("ffe08a"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func regata(s: Semestre, ayuda := false) -> float:
	var c := Rio2.new()
	c.ayuda = ayuda
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.clip_contents = true
	s.ui.raiz.add_child(c)
	toma(s, c)
	JuegosCap._pinta_txt(s, c, "Llévalos por el arco claro", 28, Interfaz.CREMA, Vector2(50, 24))
	JuegosCap._pinta_txt(s, c, "Mantén el dedo a la izquierda o a la derecha para girar. Gira antes: el bote es largo.", 17, Color("ffe3a8"), Vector2(50, 62))
	var b := s.ui.boton("¡Fuerza! (3)", func(): pass, 24)
	b.pressed.connect(func():
		c.usa()
		b.text = "¡Fuerza! (%d)" % c.fuerza)
	c.add_child(b)
	b.custom_minimum_size = Vector2(190, 74)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.position = Vector2(s.ui.raiz.size.x - 230 - Graficos.orillas(s.get_viewport()).y, s.ui.raiz.size.y - 130)
	if s.auto:
		_timonel(s, c)
	await c.fin
	var r := c.nota()
	if s.auto:
		print("JUEGO regata ", piloto(), " golpes ", c.golpes, " t ", snappedf(c.t, 0.1), " pasados ", c.pasados, " = ", snappedf(r, 0.01))
	c.queue_free()
	return r

static func _timonel(s: Semestre, c: Rio2) -> void:
	var foto := false
	while is_instance_valid(c) and c.is_processing():
		if piloto() == "bien":
			var meta := 0.0
			for k in c.PUENTES.size():
				if c.PUENTES[k] > c.dist and c.PUENTES[k] - c.dist < 75.0:
					meta = c.arco(k)
					break
			for o in c.otros:
				if o[0] > c.dist - 5.0 and o[0] - c.dist < 40.0 and absf(o[1] - meta) < 8.0:
					meta = o[1] - signf(o[1]) * 10.0
			var deriva := (c.centro(c.dist + 14.0) - c.centro(c.dist)) / 14.0
			c.toca = clampf((meta - c.x) * 0.12 + deriva * 1.6 - c.giro * 0.9, -1.0, 1.0)
			if c.fuerza > 0 and c.dist > 200.0 * (4 - c.fuerza):
				c.usa()
		elif piloto() == "mal":
			c.toca = sin(c.t * 1.3)
		if not foto and c.dist > 118.0:
			foto = true
			await s._foto("regata")
		await s.get_tree().process_frame

# ================================================================ abrigos: a cada quien el suyo, sin humillar a nadie

class Abrigo extends Control:
	var col := Color.RED
	var tam := 1.0
	var tipo := 0
	func _ready() -> void:
		custom_minimum_size = Vector2(150, 150)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 78)
		var u := 0.62 + 0.38 * tam
		var h := (66.0 if tipo == 1 else 50.0) * u
		var w := 34.0 * u
		var f := func(q: Array) -> PackedVector2Array:
			var r := PackedVector2Array()
			for a in q: r.append(c + Vector2(a[0], a[1]))
			return r
		draw_colored_polygon(f.call([[-w, -h * 0.62], [-w * 1.75, h * 0.35], [-w * 1.28, h * 0.5], [-w * 0.8, -h * 0.05]]), col.darkened(0.18))
		draw_colored_polygon(f.call([[w, -h * 0.62], [w * 1.75, h * 0.35], [w * 1.28, h * 0.5], [w * 0.8, -h * 0.05]]), col.darkened(0.18))
		draw_colored_polygon(f.call([[-w, -h * 0.66], [-w * 0.35, -h * 0.86], [w * 0.35, -h * 0.86], [w, -h * 0.66], [w * 0.92, h], [-w * 0.92, h]]), col)
		draw_line(c + Vector2(0, -h * 0.7), c + Vector2(0, h), col.darkened(0.4), 2.5, true)
		if tipo == 2:
			draw_colored_polygon(f.call([[-w * 0.5, -h * 0.8], [0, -h * 1.12], [w * 0.5, -h * 0.8]]), col.darkened(0.25))
		else:
			for i in 3:
				draw_circle(c + Vector2(6, -h * 0.35 + i * h * 0.38), 3.0, col.lightened(0.5))
		for q in [-1, 1]:
			draw_line(c + Vector2(q * w * 0.72, h * 0.42), c + Vector2(q * w * 0.3, h * 0.42), col.darkened(0.4), 3.0, true)

## [quien, lo que dice, [abrigos: nombre, color, talla, tipo, puntos], [frases: texto, puntos, respuesta]]
const LLEGAN := [
	["Una niña de siete", "Mi mamá dice que el que sea. El que sea, pero que no sea café.",
		[["Café, chico", "6b4a30", 0.1, 0, 0.3], ["Amarillo, chico", "e0b02c", 0.1, 2, 1.0], ["Amarillo, grande", "e0b02c", 1.0, 0, 0.2]],
		[["Este te estaba esperando.", 1.0, "Se lo pone ahí mismo. No se lo quita ni para comer."], ["Ten, es gratis.", 0.5, "La mamá mira el piso."], ["¿Y tu papá no trabaja?", 0.0, "La mamá lo devuelve doblado."]]],
	["Un señor con las manos en las bolsas", "Es para mi hermano. Es de mi altura. De mi peso. De todo.",
		[["Negro, grande", "26262c", 1.0, 1, 1.0], ["Verde, mediano", "4a6a45", 0.5, 0, 0.3], ["Rosa, grande", "d98aa0", 1.0, 0, 0.2]],
		[["¿No será para usted?", 0.0, "\"Con permiso.\" Se va sin nada."], ["Que se lo pruebe su hermano. Si no le queda, lo cambian.", 1.0, "\"Yo le digo.\" Sale con el abrigo ya puesto."], ["Fírmeme aquí que recibió apoyo.", 0.3, "Firma con otro nombre."]]],
	["Una muchacha de dieciséis", "Yo no tengo frío. Nada más vengo acompañando a mi abuela.",
		[["Con flores, mediano", "c06a86", 0.5, 0, 0.3], ["De niña, chico", "7fa8d8", 0.1, 0, 0.0], ["Negro, corto, mediano", "2c2c36", 0.5, 2, 1.0]],
		[["Te estás congelando, no te hagas.", 0.1, "Se cruza de brazos. Ya no contesta."], ["Le mando este a tu abuela, por si luego alguien lo quiere.", 1.0, "\"Bueno. Por si alguien.\""], ["Agarra el que quieras.", 0.6, "Agarra el más feo, para que no se note."]]],
	["Un repartidor con casco", "Ando en bici diez horas. Si no puedo mover los brazos, no me sirve.",
		[["Lana, largo", "5a4636", 1.0, 1, 0.1], ["Ligero, con cierre", "d4632a", 0.6, 2, 1.0], ["Acolchado, enorme", "3a4a6a", 1.0, 0, 0.4]],
		[["¿A qué hora sales? Te guardo un plato.", 1.0, "\"A las nueve.\" Lo repite, por si no lo decías en serio."], ["Qué trabajo tan pesado.", 0.4, "\"Es trabajo.\""], ["Deberías buscar otra cosa.", 0.0, "Se pone el casco."]]],
	["Mateo", "Yo ya tengo sudadera. Dáselo a otro.",
		[["Azul, bolsas hondas", "2f4f86", 0.7, 2, 1.0], ["Traje, con hombreras", "4a4a52", 1.0, 1, 0.1], ["Rojo, muy chico", "b02c36", 0.1, 0, 0.0]],
		[["Póntelo o te vas a enfermar.", 0.2, "\"Ya tengo mamá.\" Tarda en decir lo demás. No lo dice."], ["Sobra uno. Si no lo quieres, me toca cargarlo a mí hasta allá.", 1.0, "\"Dámelo. Pero porque pesa.\""], ["Todos agarraron.", 0.5, "\"Bien por todos.\""]]]]

static func abrigos(s: Semestre, ayuda := false) -> float:
	var total := 0.0
	var ini := 0
	for q in LLEGAN:
		ini += 1
		var vb := s._velo()
		s._texto(vb, "Abrigos: %d de %d" % [ini, LLEGAN.size()], 17, Interfaz.LATON)
		s._texto(vb, q[0], 28)
		s._texto(vb, "\"%s\"" % q[1], 21, Color("ffe3a8"))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		vb.add_child(hb)
		var r := [-1]
		for i in 3:
			var a: Array = q[2][i]
			var b := s.ui.boton("", func(): r[0] = i, 17)
			b.custom_minimum_size = Vector2(262, 200)
			hb.add_child(b)
			var d := Abrigo.new()
			d.col = Color(a[1])
			d.tam = a[2]
			d.tipo = a[3]
			b.add_child(d)
			d.set_anchors_preset(Control.PRESET_CENTER_TOP)
			d.position = Vector2(56, 6)
			var l := s.ui.etiqueta(a[0], 18, Interfaz.CREMA)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size.x = 262
			l.position = Vector2(0, 164)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
			if ayuda and float(a[4]) >= 1.0:
				b.add_theme_stylebox_override("normal", Interfaz.caja(Color("3a2c18"), 10, Interfaz.LATON, 3, 8))
		s._texto(vb, "¿Cuál le das?", 17, Interfaz.GRIS)
		if s.auto:
			await s.get_tree().create_timer(0.2).timeout
			await s._foto("abrigos%d" % ini)
			r[0] = _escoge(q[2], 4)
		while r[0] < 0:
			await s.get_tree().process_frame
		s._cerrar()
		var pa: float = q[2][r[0]][4]
		var i2: int
		if s.auto:
			i2 = _escoge(q[3], 1)
		else:
			i2 = await s.pregunta(q[0], "\"%s\"\n\n¿Cómo se lo das?" % q[1], q[3].map(func(x): return x[0]))
		var f: Array = q[3][i2]
		total += (pa * 0.45 + float(f[1]) * 0.55) / LLEGAN.size()
		if not s.auto:
			await s._aviso(q[0], str(f[2]) if pa > 0.25 or float(f[1]) < 0.3 else "No le queda. Dice que sí le queda. " + str(f[2]))
	if s.auto:
		print("JUEGO abrigos ", piloto(), " = ", snappedf(total, 0.01))
	return total

static func _escoge(l: Array, k: int) -> int:
	if piloto() == "nada":
		return 0
	var m := 0
	for i in l.size():
		if (float(l[i][k]) > float(l[m][k])) == (piloto() == "bien") and float(l[i][k]) != float(l[m][k]):
			m = i
	return m

# ================================================================ la cena: haz lo que hace la mayoria

class Mesa2 extends Control:
	const GESTOS := ["Tenedor de afuera", "Servilleta en las piernas", "Pan a la derecha", "Copa de agua", "Esperar", "Cuchara chica", "Brindar"]
	var hacen := [0, 0, 0, 0]
	var quien := ["Adrián", "Beatriz", "Hugo", "Celia"]
	var t := 0.0
	var dura := 5.0
	var ojos := 0.0
	var tapado := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		t += dt
		ojos = maxf(0.0, ojos - dt * 0.6)
		queue_redraw()
	func _draw() -> void:
		var f := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.035, 0.03, 0.78))
		var c := Vector2(size.x * 0.5, size.y * 0.60)
		for i in 4:
			var x := size.x * (0.17 + 0.22 * i)
			var y := size.y * 0.36 + sin(t * 1.3 + i) * 2.0
			var col: Color = [Color("33405c"), Color("6a2f3c"), Color("3d4a38"), Color("57466b")][i]
			draw_circle(Vector2(x, y + 74), 52, col)
			draw_rect(Rect2(x - 52, y + 74, 104, 60), col)
			draw_circle(Vector2(x, y), 31, [Color("c99a78"), Color("e8c3a2"), Color("8a5a3c"), Color("d8ab86")][i])
			draw_arc(Vector2(x, y - 5), 31, PI, TAU, 24, [Color("2a1c14"), Color("b06a2c"), Color("15110f"), Color("5a3a22")][i], 16.0, true)
			var mira := Vector2(0, 3) if ojos <= 0.0 else (Vector2(size.x * 0.5, size.y) - Vector2(x, y)).normalized() * 5.0
			for q in [-11, 11]:
				draw_circle(Vector2(x + q, y + 2), 4.6, Color.WHITE)
				draw_circle(Vector2(x + q, y + 2) + mira * 0.5, 2.4, Color("1b1410"))
			draw_string(f, Vector2(x - 80, y + 118), quien[i], HORIZONTAL_ALIGNMENT_CENTER, 160, 17, Color("e9dcc4"))
			if not tapado:
				var r := Rect2(x - 96, y - 118, 192, 66)
				draw_style_box(Interfaz.caja(Color("f3e8cf"), 10, Color("a97f3c"), 2), r)
				_icono(hacen[i], Vector2(x - 66, y - 85))
				draw_multiline_string(f, Vector2(x - 40, y - 92), GESTOS[hacen[i]], HORIZONTAL_ALIGNMENT_LEFT, 132, 17, 2, Color("2a1d16"))
		draw_style_box(Interfaz.caja(Color("efe6d4"), 26, Color("b9a883"), 3), Rect2(size.x * 0.05, size.y * 0.60, size.x * 0.90, size.y * 0.13))
		for i in 4:
			var pl := Vector2(size.x * (0.17 + 0.22 * i), size.y * 0.665)
			for q in [[34.0, Color("ffffff")], [30.0, Color("d9d2c4")], [22.0, Color("fbf8f1")]]:
				draw_set_transform(pl, 0.0, Vector2(1.0, 0.52))
				draw_circle(Vector2.ZERO, q[0], q[1])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for q in 3:
				draw_line(pl + Vector2(-46 - q * 8, -15), pl + Vector2(-46 - q * 8, 16), Color("8d8778"), 3.0, true)
		draw_rect(Rect2(size.x * 0.25, size.y * 0.765, size.x * 0.5, 8), Color(1, 1, 1, 0.15))
		draw_rect(Rect2(size.x * 0.25, size.y * 0.765, size.x * 0.5 * clampf(1.0 - t / dura, 0.0, 1.0), 8), Interfaz.LATON)
	func _icono(g: int, c: Vector2) -> void:
		var k := Color("6b4a2c")
		match g:
			0:
				draw_line(c + Vector2(0, -4), c + Vector2(0, 20), k, 4, true)
				for q in [-6, 0, 6]: draw_line(c + Vector2(q, -20), c + Vector2(q, -4), k, 2.5, true)
			1: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -18), c + Vector2(18, 0), c + Vector2(0, 18), c + Vector2(-18, 0)]), Color("b9c4d8"))
			2:
				draw_circle(c + Vector2(-5, 0), 12, Color("c98a45"))
				draw_line(c + Vector2(6, 0), c + Vector2(20, 0), k, 3, true)
				draw_line(c + Vector2(20, 0), c + Vector2(13, -6), k, 3, true)
				draw_line(c + Vector2(20, 0), c + Vector2(13, 6), k, 3, true)
			3, 6:
				draw_arc(c + Vector2(0, -8), 11, 0, PI, 16, k, 3, true)
				draw_line(c + Vector2(0, 3), c + Vector2(0, 16), k, 3, true)
				draw_line(c + Vector2(-8, 17), c + Vector2(8, 17), k, 3, true)
				if g == 6:
					for q in 3: draw_line(c + Vector2(-9 + q * 9, -22), c + Vector2(-9 + q * 9, -28), Color("d0922c"), 3, true)
			4:
				for q in [-7, 7]: draw_line(c + Vector2(q, -13), c + Vector2(q, 13), k, 7, true)
			5:
				draw_circle(c + Vector2(0, -8), 7, k)
				draw_line(c, c + Vector2(0, 18), k, 3, true)

static func cena(s: Semestre, ayuda := false) -> float:
	var c := Mesa2.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(c)
	toma(s, c)
	JuegosCap._pinta_txt(s, c, "Haz lo que hace la mayoría", 28, Interfaz.CREMA, Vector2(50, 20))
	JuegosCap._pinta_txt(s, c, "Uno de los cuatro siempre está bromeando.", 17, Color("ffe3a8"), Vector2(50, 58))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	c.add_child(hb)
	var rg := RandomNumberGenerator.new()
	rg.seed = 7 if s.auto else randi()
	var bien := 0
	const N := 8
	for k in N:
		var ops := range(c.GESTOS.size())
		for i in range(ops.size() - 1, 0, -1):
			var j := rg.randi_range(0, i)
			var z = ops[i]
			ops[i] = ops[j]
			ops[j] = z
		var si: int = ops[0]
		var raro := rg.randi() % 4
		for i in 4:
			c.hacen[i] = ops[1] if i == raro else si
		# de la mitad en adelante dos hacen cosas distintas: hay que contar de verdad
		if k >= 4 and not ayuda:
			c.hacen[(raro + 1) % 4] = ops[2]
		c.t = 0.0
		c.dura = (6.0 if ayuda else 4.6 - k * 0.28)
		var tres := [ops[0], ops[1], ops[2]]
		tres.sort()
		var r := [-1]
		for x in hb.get_children():
			x.queue_free()
		for g in tres:
			var b := s.ui.boton(c.GESTOS[g], func(): r[0] = g, 19)
			b.custom_minimum_size = Vector2(250, 78)
			hb.add_child(b)
		await s.get_tree().process_frame
		hb.reset_size()
		hb.position = Vector2((s.ui.raiz.size.x - hb.size.x) * 0.5, s.ui.raiz.size.y * 0.80)
		if s.auto:
			await s.get_tree().create_timer(0.3).timeout
			if k == 5:
				await s._foto("cena_juego")
			if piloto() != "nada":
				r[0] = si if piloto() == "bien" else ops[1]
		while r[0] < 0 and c.t < c.dura:
			await s.get_tree().process_frame
		if r[0] == si:
			bien += 1
			s.ui.suena("toque", -10)
		else:
			c.ojos = 1.0
			s.ui.suena("mal", -14)
			await s.get_tree().create_timer(0.5).timeout
	c.queue_free()
	if s.auto:
		print("JUEGO cena ", piloto(), " ", bien, " de ", N)
	return float(bien) / N

# ================================================================ estudiar con energia limitada

## 4 dias de 4 bloques. Cada bloque: una materia, dormir o comer. Se ve al momento como llegas al examen.
static func estudio(s: Semestre, materias: Array, ayuda := false) -> Dictionary:
	const DIAS := ["Día 1", "Día 2", "Día 3", "Día 4"]
	const BLO := ["Mañana", "Tarde", "Noche", "Madrugada"]
	var n := materias.size()
	var plan := []
	for i in 16:
		plan.append(n if i % 4 == 3 and ayuda else -1)
	var cols := [Color("4b5f94"), Color("3f7d4e"), Color("a4752a"), Color("8a4660"), Color("3a3f55"), Color("7a5a3a")]
	var nom := materias.map(func(m): return m[1]) + ["Dormir", "Comer"]
	var calc := func() -> Dictionary:
		var e := 70.0
		var ham := 0
		var sab := []
		for m in n: sab.append(float(materias[m][2]))
		var sin_dormir := 0
		for i in 16:
			var q: int = plan[i]
			ham += 1
			if q == n:
				e = minf(100.0, e + (38.0 if i % 4 == 3 else 24.0))
				sin_dormir = 0
			elif q == n + 1:
				e = minf(100.0, e + 9.0)
				ham = 0
			elif q >= 0:
				var rinde := 13.0 * clampf(e / 60.0, 0.15, 1.15)
				sab[q] = minf(100.0, sab[q] + rinde * (1.0 - sab[q] / 160.0))
				e = maxf(0.0, e - 15.0)
				sin_dormir += 1
			if ham > 4:
				e = maxf(0.0, e - 7.0)
			if sin_dormir > 4:
				e = maxf(0.0, e - 8.0)
		var tot := 0.0
		for x in sab: tot += x / n
		return {"e": e, "sab": sab, "r": clampf((tot / 100.0) * (0.45 + 0.55 * clampf(e / 55.0, 0.0, 1.0)) * 1.25, 0.0, 1.0)}
	var vb := s._velo()
	s._texto(vb, "Cuatro días para los finales", 30)
	s._texto(vb, "Toca un bloque para cambiarlo. Si no duermes, estudiar deja de servir.", 18, Color("ffe3a8"))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	vb.add_child(g)
	g.add_child(Control.new())
	for x in BLO: g.add_child(s.ui.etiqueta(x, 16, Interfaz.GRIS))
	var bs := []
	var abajo := s.ui.etiqueta("", 18, Interfaz.CREMA)
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(800, 14)
	barra.show_percentage = false
	barra.add_theme_stylebox_override("background", Interfaz.caja(Color(0, 0, 0, 0.45), 6))
	var pinta := func() -> void:
		for i in 16:
			var q: int = plan[i]
			bs[i].text = nom[q] if q >= 0 else "Libre"
			for e2 in ["normal", "hover", "pressed"]:
				bs[i].add_theme_stylebox_override(e2, Interfaz.caja(cols[q if q < n else (4 if q == n else 5)] if q >= 0 else Color("2b211c"), 8, Color(1, 1, 1, 0.12), 1, 6))
		var z: Dictionary = calc.call()
		abajo.text = "Llegas con energía %d.   " % z.e + "   ".join(range(n).map(func(m): return "%s %d" % [materias[m][1], z.sab[m]]))
		barra.value = z.e
		barra.add_theme_stylebox_override("fill", Interfaz.caja(Color("7fb069") if z.e > 50 else (Color("e0b24a") if z.e > 25 else Color("c4573f")), 6))
	for i in 16:
		if i % 4 == 0:
			var l := s.ui.etiqueta(DIAS[i / 4], 18, Interfaz.LATON)
			l.custom_minimum_size.x = 110
			g.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(166, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(func():
			plan[i] = plan[i] + 1 if plan[i] < n + 1 else -1
			s.ui.suena("papel", -14)
			pinta.call())
		g.add_child(b)
		bs.append(b)
	vb.add_child(barra)
	vb.add_child(abajo)
	var listo := [false]
	vb.add_child(s.ui.boton("Así me los voy a pasar", func(): listo[0] = true, 21))
	pinta.call()
	if s.auto:
		if piloto() != "nada":
			for i in 16:
				plan[i] = (n if i % 4 == 3 else (n + 1 if i % 8 == 5 else (i - i / 4) % n)) if piloto() == "bien" else 0
			pinta.call()
		await s.get_tree().create_timer(0.3).timeout
		await s._foto("estudio")
		listo[0] = true
	while not listo[0]:
		await s.get_tree().process_frame
	s._cerrar()
	var z: Dictionary = calc.call()
	if s.auto:
		print("JUEGO estudio ", piloto(), " energia ", int(z.e), " = ", snappedf(z.r, 0.01))
	return z

# ================================================================ el expediente: 45 minutos, cinco hojas

## [titulo, minutos, texto, pista]
const HOJAS := [
	["Hoja 1. Datos", 5, "Nombre, escuela, país. Alguien subrayó tu ciudad con lápiz. Al margen: \"¿Dónde queda?\"", ""],
	["Hoja 1. Calificaciones", 9, "Buenas. No las mejores. Hay un cuadro con la palabra \"contexto\" y una flecha que no lleva a ningún lado.", ""],
	["Hoja 2. Tu ensayo", 12, "Es el que mandaste. Un lector escribió: \"No presume. Tuve que leerlo dos veces para darme cuenta de lo que hizo.\"", "ensayo"],
	["Hoja 2. Entrevista", 8, "\"Le pregunté quién le ayudaba. Cambió de tema tres veces.\"", "tema"],
	["Hoja 3. Notas del lector", 14, "La letra se aprieta conforme baja. La última palabra está en mayúsculas.", "riesgo"],
	["Hoja 3. Pie de página", 6, "\"Cartas sin solicitar. Sin nombre en el sobre. Ver hoja 4. Una dice 'unibersidad'.\"", "cartas"],
	["Hoja 5. Votación", 10, "Siete a favor, seis en contra. Lista de espera. Luego, con otra pluma: \"Se abrió un lugar.\"", "lugar"],
	["Hoja 5. Sello", 4, "La fecha de tu primer día. El cuadrito que faltaba.", ""]]

static func expediente(s: Semestre, ayuda := false) -> Dictionary:
	var min := 45 + (10 if ayuda else 0)
	var leido := {}
	var pistas := []
	while true:
		var vb := s._velo()
		s._texto(vb, "Tu expediente", 30)
		s._texto(vb, "Te quedan %d minutos. No alcanza para todo: escoge qué leer." % min, 19, Color("ffe3a8") if min > 12 else Color("e39a8e"))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 12)
		g.add_theme_constant_override("v_separation", 10)
		vb.add_child(g)
		var r := [-2]
		for i in HOJAS.size():
			var q: Array = HOJAS[i]
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(404, 92)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 16)
			b.text = str(q[2]) if leido.has(i) else "%s\n%d min" % [q[0], q[1]]
			b.disabled = leido.has(i) or int(q[1]) > min
			for e in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(e, Interfaz.caja(Color("f4ecd8") if leido.has(i) else (Color("cbbd9d") if int(q[1]) <= min else Color("4a4038")), 4, Color("a97f3c"), 2 if leido.has(i) else 1, 10))
			for e in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
				b.add_theme_color_override(e, Color("2a1d16") if leido.has(i) or int(q[1]) <= min else Color("8a7c6c"))
			b.pressed.connect(func(): r[0] = i)
			g.add_child(b)
		s._texto(vb, "Después de la hoja 3 sigue la 5.", 16, Interfaz.GRIS)
		vb.add_child(s.ui.boton("Cerrar la carpeta", func(): r[0] = -1, 19))
		if s.auto:
			await s.get_tree().create_timer(0.2).timeout
			var orden: Array = {"bien": [4, 5, 6, 3], "mal": [0, 1, 7, 2], "nada": []}[piloto()]
			r[0] = -1
			for i in orden:
				if not leido.has(i) and int(HOJAS[i][1]) <= min:
					r[0] = i
					break
			if leido.size() == 2:
				await s._foto("expediente")
		while r[0] == -2:
			await s.get_tree().process_frame
		s._cerrar()
		if r[0] == -1:
			break
		leido[r[0]] = 1
		min -= int(HOJAS[r[0]][1])
		if str(HOJAS[r[0]][3]) != "":
			pistas.append(HOJAS[r[0]][3])
		s.ui.suena("papel", -8)
	if s.auto:
		print("JUEGO expediente ", piloto(), " pistas ", pistas, " sobran ", min)
	return {"pistas": pistas, "r": clampf(pistas.size() / 4.0, 0.0, 1.0)}
