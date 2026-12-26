extends RefCounted
class_name JuegosClub
## Los minijuegos de los clubes. n = nivel 0..3 (prueba de entrada y tres actividades). Devuelven 0..1.
## JUEGA=bien|mal|nada: como los juega el piloto.

static func _p() -> String:
	return JuegosAno.piloto()

static func _fin(s: Semestre, n: String, r: float, e := "") -> float:
	r = clampf(r, 0.0, 1.0)
	if s.auto:
		print("JUEGO ", n, " ", _p(), " = ", snappedf(r, 0.01), " ", e)
	return r

static func _frame(s: Semestre) -> Signal:
	return s.get_tree().process_frame

static func _rng(s: Semestre, n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 11 + n if s.auto else randi()
	return r

## Panel con titulo, ayuda, un texto y botones; regresa el indice. t > 0: con reloj (-1 si se acaba)
static func _elige(s: Semestre, titulo: String, ayuda: String, texto: String, ops: Array, col := 1, t := 0.0, bot := 0, foto := "") -> int:
	var vb := s._velo()
	s._texto(vb, titulo, 28)
	s._texto(vb, ayuda, 17, Color("ffe3a8"))
	if texto != "":
		s._texto(vb, texto, 21, Color("e9dcc4"))
	var g := GridContainer.new()
	g.columns = col
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	vb.add_child(g)
	var r := [-2]
	for i in ops.size():
		var b := s.ui.boton(str(ops[i]), func(): r[0] = i, 18)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(820.0 / col - 10.0, 60)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT if col == 1 else HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(b)
	var barra: ProgressBar = null
	if t > 0.0:
		barra = ProgressBar.new()
		barra.max_value = t
		barra.show_percentage = false
		barra.custom_minimum_size = Vector2(820, 10)
		vb.add_child(barra)
	if s.auto:
		await s.get_tree().create_timer(0.15).timeout
		if foto != "":
			await s._foto(foto)
		r[0] = {"bien": bot, "mal": (bot + 1) % ops.size(), "nada": -1 if t > 0.0 else 0}[_p()]
	var va := t
	while r[0] == -2:
		await s.get_tree().process_frame
		if t > 0.0:
			va -= s.get_process_delta_time()
			barra.value = va
			if va <= 0.0:
				r[0] = -1
	s._cerrar()
	return r[0]

# ================================================================ Crimson: que linea no se sostiene

## [notas de la reportera, [lineas del articulo], indice de la que no se sostiene, por que]
const NOTAS := [
	["Entrevista, 14 de octubre. Director del comedor: \"Tiramos menos comida que el año pasado. No tengo el número exacto.\"",
		["El director dice que se tira menos comida.", "Se tiró 30% menos comida que el año pasado.", "La entrevista fue el 14 de octubre."], 1, "Nadie dio ese número."],
	["Junta del consejo. Votaron cinco a favor y cuatro en contra. Una consejera se salió antes de votar y dijo que tenía otra cita.",
		["El plan pasó por un voto.", "Una consejera se fue antes de la votación.", "Una consejera se fue en protesta."], 2, "Dijo que tenía una cita. Lo de la protesta lo pusiste tú."],
	["Llamada con el casero. \"No voy a renovar el contrato.\" No dijo por qué. Una vecina cree que quiere vender.",
		["El casero no va a renovar el contrato.", "El casero quiere vender el edificio.", "Una vecina cree que el edificio se va a vender."], 1, "Eso lo cree la vecina. Él no lo dijo."],
	["Correo sin firma: \"Entró uno por error\". La oficina no comenta. El correo automático decía \"inconsistencia\", y se le manda a cualquiera que deje un cuadrito vacío.",
		["La oficina no quiso comentar.", "Circula un correo sin firma.", "Un alumno entró por error a esta generación."], 2, "La única prueba es un correo sin firma. Eso no es una prueba."]]

static func verifica(s: Semestre, n: int, ay := false) -> float:
	var total := 0.0
	var l := [NOTAS[n], NOTAS[(n + 1) % 3]]
	for q in l:
		var i := await _elige(s, "Antes de imprimir", "Una línea no se sostiene con tus notas. Tócala para tacharla.", str(q[0]), q[1], 1, 0.0 if ay else 32.0 - n * 4.0, q[2], "verifica")
		total += 0.5 if i == q[2] else 0.0
		if not s.auto:
			await s._aviso("Tachada" if i == q[2] else "Se imprimió con el error", str(q[3]))
	return _fin(s, "verifica", total)

# ================================================================ Lampoon: el remate, a tiempo

const CHISTES := [
	["Mi roommate dice que no ronca.", ["Tengo un video de tres horas.", "Los ronquidos son un problema médico.", "Yo tampoco ronco."], 0],
	["Fui a la oficina de objetos perdidos.", ["Estaba cerrada.", "Tampoco sabían dónde estaba.", "Perdí un paraguas."], 1],
	["Mi mamá me preguntó si ya hice amigos.", ["Le dije que sí. Le mandé la foto de una ardilla.", "Le dije que no.", "Las mamás se preocupan."], 0],
	["El examen decía: \"Explique con sus propias palabras\".", ["Lo contesté bien.", "Es una instrucción común.", "No sabía que tenía propias."], 2]]

class Risa extends Control:
	var t := 0.0
	var dura := 2.6
	var mejor := 1.7
	var texto := ""
	var fuente: Font
	var hecho := -1.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and hecho < 0.0: hecho = t
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1d1613"))
		draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5, -40), Vector2(size.x * 0.28, size.y * 0.72), Vector2(size.x * 0.72, size.y * 0.72)]), Color(1, 0.9, 0.7, 0.10))
		draw_string(fuente, Vector2(0, size.y * 0.38), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color("fff0d0"))
		# el publico se inclina conforme espera; si te tardas, se recarga
		var k := clampf(1.0 - absf(t - mejor) / mejor, 0.0, 1.0)
		for i in 15:
			var x := size.x * (0.06 + 0.063 * i)
			var y := size.y * 0.86 - k * 34.0 + sin(i * 2.3) * 9.0
			draw_circle(Vector2(x, y), 25, Color("4a3428").lightened(0.06 * (i % 3)))
			draw_circle(Vector2(x, y + 52), 38, Color("33261f"))
		draw_arc(Vector2(size.x * 0.5, size.y * 0.53), 34, -PI / 2, -PI / 2 + TAU * clampf(t / dura, 0.0, 1.0), 40, Color("ffd98a") if k > 0.8 else Color("7a6348"), 9, true)

static func remate(s: Semestre, n: int, ay := false) -> float:
	var total := 0.0
	for z in 2:
		var q: Array = CHISTES[(n + z) % 4]
		var i := await _elige(s, "El remate", "Escoge cómo termina.", "\"%s\"" % q[0], q[1], 1, 0.0, q[2], "remate")
		var c := Risa.new()
		c.texto = q[0]
		c.fuente = s.ui.serif
		c.mejor = 1.7 - n * 0.12
		JuegosFin._lienzo(s, c, "Espera. Y ahora sí", "Toca cuando el público esté más inclinado hacia ti.")
		if s.auto:
			while c.hecho < 0.0 and c.t < 2.6:
				if c.t >= (c.mejor if _p() == "bien" else 0.3) and _p() != "nada": c.hecho = c.t
				await _frame(s)
		while c.hecho < 0.0 and c.t < c.dura:
			await _frame(s)
		var e := absf(c.hecho - c.mejor) if c.hecho >= 0.0 else 9.0
		c.queue_free()
		var p := (0.25 if i == q[2] else 0.0) + 0.25 * clampf(1.25 - e / (0.9 if ay else 0.6), 0.0, 1.0)
		total += p
		s.ui.suena("aplauso" if p > 0.35 else "mal", -14)
		if not s.auto:
			await s._aviso("Se rieron" if p > 0.35 else ("Se rió uno. Por compromiso" if p > 0.15 else "Silencio"), "\"%s\"" % (q[1][i] if i >= 0 else "..."))
	return _fin(s, "remate", total)

# ================================================================ PBHA: la ruta de la camioneta

class Mapa extends Control:
	var pts := []        # [pos 0..1, nombre, limite]
	var orden := []
	var min := 0.0
	var fuente: Font
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func pos(i: int) -> Vector2:
		return Vector2(size.x * (0.08 + 0.84 * pts[i][0].x), size.y * (0.27 + 0.58 * pts[i][0].y))
	func viaje(a: int, b: int) -> float:
		return snappedf(pts[a][0].distance_to(pts[b][0]) * 34.0, 1.0)
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			for i in range(1, pts.size()):
				if pos(i).distance_to(ev.position) < 62: toca(i)
	func toca(i: int) -> void:
		if i in orden:
			while orden.back() != i: orden.pop_back()
			orden.pop_back()
		else: orden.append(i)
		queue_redraw()
	func cuenta() -> Array:
		var t := 0.0
		var a := 0
		var l := []
		for i in orden:
			t += viaje(a, i)
			l.append([t, t <= pts[i][2]])
			a = i
		return l
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("cfd3bd"))
		for i in 9: draw_line(Vector2(size.x * i / 8.0, 0), Vector2(size.x * i / 8.0 - 60, size.y), Color("e6e3d4"), 13)
		for i in 6: draw_line(Vector2(0, size.y * (0.18 + i * 0.16)), Vector2(size.x, size.y * (0.15 + i * 0.16)), Color("e6e3d4"), 13)
		draw_rect(Rect2(0, 0, size.x, 96), Color(0.05, 0.04, 0.03, 0.8))
		var a := 0
		for i in orden:
			draw_line(pos(a), pos(i), Color("a51c30"), 6, true)
			a = i
		var c := cuenta()
		for i in pts.size():
			var k := orden.find(i)
			draw_circle(pos(i), 25, Color("2a1d16") if i == 0 else (Color("8d8370") if k < 0 else (Color("3f7d4e") if c[k][1] else Color("b8412f"))))
			draw_string(fuente, pos(i) + Vector2(-30, 8), "Casa" if i == 0 else (str(k + 1) if k >= 0 else "?"), HORIZONTAL_ALIGNMENT_CENTER, 60, 20, Color.WHITE)
			if i > 0:
				draw_string_outline(fuente, pos(i) + Vector2(-120, 52), "%s, antes de %d min" % [pts[i][1], pts[i][2]], HORIZONTAL_ALIGNMENT_CENTER, 240, 21, 5, Color("cfd3bd"))
				draw_string(fuente, pos(i) + Vector2(-120, 52), "%s, antes de %d min" % [pts[i][1], pts[i][2]], HORIZONTAL_ALIGNMENT_CENTER, 240, 21, Color("2a1d16"))
				if k >= 0: draw_string(fuente, pos(i) + Vector2(-120, -34), "llegas en %d" % c[k][0], HORIZONTAL_ALIGNMENT_CENTER, 240, 21, Color("2a1d16"))

static func ruta(s: Semestre, n: int, ay := false) -> float:
	var r := _rng(s, n)
	var c := Mapa.new()
	c.fuente = s.ui.serif
	var nom := ["Mateo", "Las gemelas", "Don Luis", "Yesenia", "Omar", "Chuy"]
	var k := 4 + int(n > 1)
	c.pts = [[Vector2(0.5, 0.5), "", 0]]
	while c.pts.size() <= k:
		var p := Vector2(r.randf(), r.randf())
		if c.pts.all(func(x): return x[0].distance_to(p) > 0.27): c.pts.append([p, nom[c.pts.size() - 1], 0])
		elif r.randf() < 0.02: c.pts = [c.pts[0]]
	# una ruta que si se puede: los limites salen de ella
	var sol := range(1, k + 1)
	for i in range(sol.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var z = sol[i]
		sol[i] = sol[j]
		sol[j] = z
	var t := 0.0
	var a := 0
	for i in sol:
		t += c.viaje(a, i)
		c.pts[i][2] = int(t + (9 if ay else 5 - n))
		a = i
	JuegosFin._lienzo(s, c, "La camioneta sale ya", "Toca las paradas en orden. Cada quien tiene que subir antes de su hora. Toca otra vez para quitar.")
	var ok := [false]
	var b := s.ui.boton("Arrancar", func(): ok[0] = true, 22)
	c.add_child(b)
	b.custom_minimum_size = Vector2(190, 62)
	b.position = Vector2(s.ui.raiz.size.x - 230 - Graficos.orillas(s.get_viewport()).y, 14)
	if s.auto:
		if _p() == "bien": c.orden = sol.duplicate()
		elif _p() == "mal":
			c.orden = sol.duplicate()
			c.orden.reverse()
		await s.get_tree().create_timer(0.2).timeout
		await s._foto("ruta")
		ok[0] = true
	while not ok[0]:
		await _frame(s)
	var bien := c.cuenta().filter(func(x): return x[1]).size()
	c.queue_free()
	return _fin(s, "ruta", float(bien) / k, "%d de %d" % [bien, k])

# ================================================================ Consultoria: lo que importa y lo que no

const CASOS := [
	["¿Por qué bajaron las ventas de la cafetería?", [["Abrieron otra cafetería enfrente", 1], ["El logo es verde", 0], ["Desde marzo cierran a las dos", 1], ["El dueño es de Ohio", 0], ["Subieron el café un dólar", 1], ["Las mesas son redondas", 0], ["Tienen 300 seguidores", 0], ["La fila tarda doce minutos", 1]]],
	["¿Conviene comprar otra camioneta?", [["La que hay va llena a las cinco", 1], ["Es blanca", 0], ["El chofer cobra por hora", 1], ["A las tres va vacía", 1], ["Tiene radio", 0], ["Se compró en 2014", 0], ["Doce personas se quedan sin lugar", 1], ["La placa termina en siete", 0]]],
	["¿Por qué renuncian los empleados?", [["El turno cambia sin avisar", 1], ["El uniforme trae bolsas", 0], ["La mitad se va en tres meses", 1], ["El jefe toma té", 0], ["Enfrente pagan dos dólares más", 1], ["Hay veinte casilleros", 0], ["Nadie les explicó el sistema", 1], ["El piso es de madera", 0]]],
	["¿Vale la pena el programa de tutorías?", [["Los que van suben una letra", 1], ["El salón es azul", 0], ["Uno de cada tres deja de ir", 1], ["Dan galletas de avena", 0], ["Los que dejan de ir viven lejos", 1], ["Empezó un martes", 0], ["Cuesta cuarenta por alumno", 1], ["El pizarrón es nuevo", 0]]]]

static func criba(s: Semestre, n: int, ay := false) -> float:
	var q: Array = CASOS[n]
	var bien := 0
	for i in q[1].size():
		var x: Array = q[1][i]
		var r := await _elige(s, q[0], "¿El dato ayuda a contestar? Decide antes de que se acabe la barra.  %d de %d" % [i + 1, q[1].size()], "\"%s\"" % x[0], ["Sirve", "No sirve"], 2, 7.0 if ay else 4.6 - n * 0.4, 0 if x[1] == 1 else 1, "criba" if i == 2 else "")
		if r == (0 if x[1] == 1 else 1):
			bien += 1
			s.ui.suena("toque", -12)
		else:
			s.ui.suena("mal", -16)
	return _fin(s, "criba", float(bien) / q[1].size())

# ================================================================ Pudding: tramoya, cada cosa en su palabra

class Tramoya extends Control:
	const QUE := ["Luz", "Telón", "Trueno"]
	const COL := [Color("ffd98a"), Color("b8324a"), Color("8fb4e8")]
	var linea := ""
	var pies := []        # [letra, que, estado]
	var t := 0.0
	var vel := 9.0
	var fuente: Font
	var bien := 0
	var malos := 0
	var ef := [0.0, 0.0, 0.0]
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func jala(k: int) -> void:
		ef[k] = 1.0
		for p in pies:
			if p[2] == 0 and absf(p[0] - t * vel) < 4.2:
				if p[1] == k:
					p[2] = 1
					bien += 1
				else:
					p[2] = 2
					malos += 1
				return
		malos += 1
	func _process(dt: float) -> void:
		t += dt
		for i in 3: ef[i] = maxf(0.0, ef[i] - dt * 1.6)
		for p in pies:
			if p[2] == 0 and t * vel - p[0] > 4.2: p[2] = 2
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("17100e").lerp(Color("5b6f96"), ef[2] * 0.6))
		var es := Rect2(size.x * 0.2, size.y * 0.17, size.x * 0.6, size.y * 0.36)
		draw_rect(es, Color("3a2a22").lerp(Color("f2cf8a"), 0.15 + ef[0] * 0.6))
		draw_circle(Vector2(size.x * 0.44, es.end.y - 86), 17, Color("d8ab86"))
		draw_rect(Rect2(size.x * 0.44 - 21, es.end.y - 68, 42, 66), Color("6a2f5c"))
		draw_circle(Vector2(size.x * 0.56, es.end.y - 80), 17, Color("8a5a3c"))
		draw_rect(Rect2(size.x * 0.56 - 21, es.end.y - 62, 42, 60), Color("2f5a4a"))
		var ab: float = 0.13 + ef[1] * 0.34
		for z in [[es.position.x, 1.0], [es.end.x, -1.0]]:
			for i in 6:
				var w: float = es.size.x * ab / 6.0
				draw_rect(Rect2(z[0] + (i * w if z[1] > 0 else -(i + 1) * w), es.position.y, w + 1, es.size.y), Color("8c1f2f").darkened(0.12 * (i % 2)))
		# el libreto corre hacia la izquierda; la rayita es ahora
		var y := size.y * 0.645
		var u := 21.0
		var x0 := size.x * 0.32
		draw_rect(Rect2(0, y - 40, size.x, 84), Color("f1e8d4"))
		for i in linea.length():
			var x := x0 + (i - t * vel) * u
			if x > -30 and x < size.x + 30: draw_string(fuente, Vector2(x, y + 22), linea[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("2a1d16"))
		for p in pies:
			var x: float = x0 + (p[0] - t * vel) * u
			if x > -90 and x < size.x + 60:
				var co: Color = COL[p[1]] if p[2] == 0 else (Color("3f9d5e") if p[2] == 1 else Color("6b5e50"))
				draw_circle(Vector2(x + 8, y - 22), 11, co.darkened(0.25))
				draw_circle(Vector2(x + 8, y - 22), 8, co)
		draw_rect(Rect2(x0 + 5, y - 46, 5, 96), Color("a51c30"))

const LIBRETO := ["¿Quién anda ahí? Baja la voz. Nos van a oír. ¡Ya nos oyeron! Corre, corre hacia la luz. No, esa luz no. La otra. Buenas noches, señores.",
	"Señor duque, su barco se hundió. ¿Cuál barco? El suyo. Yo no tengo barco. Ya no, señor. Entonces brindemos por el mar, que cobra lo que uno no debe.",
	"Esta carta no es para mí. Es para la que limpia el teatro. Léamela usted. Dice que la obra es mala y que la quieren mucho. Las dos cosas son ciertas.",
	"Se acaba el dinero, se acaba la obra y se cae el techo. ¿En ese orden? En el orden que diga la directora. La directora soy yo. Entonces corra, señora."]

static func tramoya(s: Semestre, n: int, ay := false) -> float:
	var c := Tramoya.new()
	c.linea = LIBRETO[n]
	c.fuente = s.ui.serif
	c.vel = (6.0 if ay else 7.6 + n * 0.7)
	var r := _rng(s, n)
	var i := 17
	while i < c.linea.length() - 4:
		c.pies.append([float(i), r.randi() % 3, 0])
		i += r.randi_range(13, 18)
	JuegosFin._lienzo(s, c, "Cada cosa en su palabra", "Jala la cuerda de ese color cuando el punto toque la raya roja.")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 22)
	c.add_child(hb)
	for k in 3:
		var b := s.ui.boton(c.QUE[k], func(): pass, 24)
		b.button_down.connect(func():
			c.jala(k)
			s.ui.suena("toque", -8))
		b.custom_minimum_size = Vector2(230, 84)
		b.add_theme_color_override("font_color", c.COL[k])
		hb.add_child(b)
	await _frame(s)
	hb.position = Vector2((s.ui.raiz.size.x - 734) * 0.5, s.ui.raiz.size.y * 0.79)
	var foto := false
	while c.t * c.vel < c.linea.length() + 2:
		if s.auto:
			for p in c.pies:
				if p[2] == 0 and absf(p[0] - c.t * c.vel) < 2.5 and _p() != "nada":
					c.jala(p[1] if _p() == "bien" else (p[1] + 1) % 3)
			if not foto and c.t > 5.0:
				foto = true
				await s._foto("tramoya")
		await _frame(s)
	var x := float(c.bien) / c.pies.size() - 0.06 * c.malos
	c.queue_free()
	return _fin(s, "tramoya", x)

# ================================================================ Robotica: programar el rover

class Rover extends Control:
	const NX := 7
	const NY := 5
	var piedras := []
	var meta := Vector2i(6, 0)
	var en := Vector2i(0, 4)
	var dir := 0            # 0 arriba 1 der 2 abajo 3 izq
	var ver := Vector2(0, 4)
	var ang := 0.0
	var choco := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func celda() -> float:
		return minf(size.x * 0.56 / NX, size.y * 0.66 / NY)
	func pos(p: Vector2) -> Vector2:
		return Vector2(size.x * 0.05, size.y * 0.20) + (p + Vector2(0.5, 0.5)) * celda()
	func _process(dt: float) -> void:
		ver = ver.lerp(Vector2(en), clampf(dt * 9.0, 0.0, 1.0))
		ang = lerp_angle(ang, dir * PI / 2, clampf(dt * 9.0, 0.0, 1.0))
		queue_redraw()
	func _draw() -> void:
		var u := celda()
		draw_rect(Rect2(Vector2.ZERO, size), Color("2a1b16"))
		for y in NY:
			for x in NX:
				draw_rect(Rect2(pos(Vector2(x, y)) - Vector2(u, u) * 0.485, Vector2(u, u) * 0.97), Color("b5643c") if (x + y) % 2 == 0 else Color("a85a35"))
		for p in piedras:
			draw_circle(pos(p) + Vector2(3, 5), u * 0.36, Color(0, 0, 0, 0.3))
			draw_circle(pos(p), u * 0.35, Color("5f3a2a"))
			draw_circle(pos(p) - Vector2(u, u) * 0.09, u * 0.2, Color("7d5040"))
		var m := pos(meta)
		draw_line(m + Vector2(-u * 0.15, u * 0.35), m + Vector2(-u * 0.15, -u * 0.35), Color("f2efe6"), 5)
		draw_colored_polygon(PackedVector2Array([m + Vector2(-u * 0.15, -u * 0.35), m + Vector2(u * 0.3, -u * 0.2), m + Vector2(-u * 0.15, -u * 0.05)]), Color("ffd24a"))
		draw_set_transform(pos(ver), ang, Vector2.ONE)
		for q in 6: draw_rect(Rect2(Vector2((-0.36 if q < 3 else 0.24) * u, (-0.34 + 0.25 * (q % 3)) * u), Vector2(0.12, 0.18) * u), Color("1f1f24"))
		draw_rect(Rect2(Vector2(-0.24, -0.3) * u, Vector2(0.48, 0.6) * u), Color("d8412f") if choco else Color("e9e4d8"))
		draw_rect(Rect2(Vector2(-0.19, -0.05) * u, Vector2(0.38, 0.28) * u), Color("27406e"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -0.42) * u, Vector2(-0.12, -0.24) * u, Vector2(0.12, -0.24) * u]), Color("ffd24a"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

const ROCAS := [[[1, 3], [2, 1], [4, 2]], [[0, 2], [2, 3], [3, 1], [5, 1]], [[1, 4], [1, 2], [3, 3], [4, 1], [5, 3]], [[1, 3], [1, 1], [3, 4], [3, 2], [5, 1], [5, 0]]]

static func _camino(c: Rover) -> Array:
	var ini := [c.en, c.dir]
	var cola := [[ini, []]]
	var visto := {str(ini): 1}
	while not cola.is_empty():
		var q: Array = cola.pop_front()
		if q[0][0] == c.meta: return q[1]
		for k in 3:
			var p: Vector2i = q[0][0]
			var d: int = q[0][1]
			if k == 0:
				p += [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][d]
				if p.x < 0 or p.y < 0 or p.x >= c.NX or p.y >= c.NY or p in c.piedras: continue
			else: d = (d + (1 if k == 1 else 3)) % 4
			var e := [p, d]
			if visto.has(str(e)): continue
			visto[str(e)] = 1
			cola.append([e, q[1] + [k]])
	return []

static func rover(s: Semestre, n: int, ay := false) -> float:
	var c := Rover.new()
	c.piedras = ROCAS[n].map(func(x): return Vector2i(x[0], x[1]))
	JuegosFin._lienzo(s, c, "Lleva el robot a la bandera", "Arma toda la lista y luego córrela. No lo puedes mover en vivo: allá la señal tarda.")
	var sol := _camino(c)
	var prog := []
	var corre := [false]
	const T := ["Avanza", "Gira a la derecha", "Gira a la izquierda"]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	c.add_child(vb)
	vb.position = Vector2(s.ui.raiz.size.x * 0.64, s.ui.raiz.size.y * 0.19)
	var l := s.ui.etiqueta("", 17, Color("e9dcc4"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(330, 128)
	var pinta := func() -> void:
		l.text = "%d pasos: " % prog.size() + " ".join(prog.map(func(k): return ["↑", "→", "←"][k]))
	for k in 3:
		var b := s.ui.boton(T[k], func():
			if prog.size() < 30 and not corre[0]: prog.append(k)
			pinta.call(), 20)
		b.custom_minimum_size = Vector2(330, 58)
		vb.add_child(b)
	vb.add_child(l)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	hb.add_child(s.ui.boton("Borrar", func():
		if not corre[0]: prog.pop_back()
		pinta.call(), 20))
	hb.add_child(s.ui.boton("Correr", func(): if not prog.is_empty(): corre[0] = true, 22))
	if ay: prog.append_array(sol.slice(0, sol.size() / 2))
	pinta.call()
	var r := 0.0
	for intento in 3:
		corre[0] = false
		if s.auto:
			prog.clear()
			if _p() == "bien": prog.append_array(sol)
			elif _p() == "mal": prog.append_array([0, 0, 0, 0, 0, 0])
			pinta.call()
			await s.get_tree().create_timer(0.2).timeout
			if intento == 0: await s._foto("rover")
			corre[0] = true
		while not corre[0]:
			await _frame(s)
		for k in prog.duplicate():
			if k == 0:
				var p: Vector2i = c.en + [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][c.dir]
				if p.x < 0 or p.y < 0 or p.x >= c.NX or p.y >= c.NY or p in c.piedras:
					c.choco = true
					break
				c.en = p
			else: c.dir = (c.dir + (1 if k == 1 else 3)) % 4
			s.ui.suena("toque", -18)
			await s.get_tree().create_timer(0.24).timeout
			if c.en == c.meta: break
		if c.en == c.meta:
			r = 1.0 - intento * 0.22
			break
		s.ui.suena("mal", -14)
		await s.get_tree().create_timer(0.7).timeout
		c.choco = false
		c.en = Vector2i(0, 4)
		c.dir = 0
	c.queue_free()
	return _fin(s, "rover", r)

# ================================================================ Remo: repartir la fuerza en 2,000 metros

class Ergo extends Control:
	var van := 0.0
	var aire := 100.0
	var ritmo := 0.5
	var t := 0.0
	var rival := 0.0
	var meta := 5.0
	var fuente: Font
	signal fin
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func pon(y: float) -> void:
		ritmo = clampf(1.0 - (y / size.y - 0.24) / 0.6, 0.0, 1.0)
	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT): pon(ev.position.y)
	func _process(dt: float) -> void:
		t += dt
		# remar fuerte cuesta mas de lo que adelanta; sin aire casi no avanzas
		aire = clampf(aire - (pow(ritmo, 2.2) * 9.4 - 1.3) * dt, 0.0, 100.0)
		van += (26.0 + ritmo * 40.0) * (1.0 if aire > 0.5 else 0.45) * dt
		rival += meta * dt
		if van >= 2000.0:
			set_process(false)
			fin.emit()
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1b242b"))
		var x := size.x * 0.88
		var r := Rect2(x, size.y * 0.24, 46, size.y * 0.6)
		draw_rect(r, Color(1, 1, 1, 0.1))
		draw_rect(Rect2(x, r.end.y - r.size.y * ritmo, 46, r.size.y * ritmo), Color("d8a13a").lerp(Color("d8412f"), ritmo))
		draw_string(fuente, Vector2(x - 40, r.end.y + 30), "Fuerza", HORIZONTAL_ALIGNMENT_CENTER, 126, 19, Color("e9dcc4"))
		for q in [[0.40, van, Color("a51c30"), "Tú"], [0.56, rival, Color("6f8fb0"), "La marca"]]:
			var y: float = size.y * q[0]
			draw_rect(Rect2(size.x * 0.06, y, size.x * 0.76, 10), Color(1, 1, 1, 0.12))
			var bx: float = size.x * (0.06 + 0.76 * clampf(q[1] / 2000.0, 0.0, 1.0))
			draw_rect(Rect2(bx - 44, y - 11, 88, 14), q[2])
			var m := sin(t * (3.0 + ritmo * 5.0)) * 16.0
			for i in 4:
				var a := Vector2(bx - 33 + i * 22, y - 12)
				draw_line(a, a + Vector2(-m * 0.4, -20), q[2].lightened(0.25), 8, true)
				draw_circle(a + Vector2(-m * 0.4, -29), 6.5, [Color("8a5a3c"), Color("d8ab86"), Color("5a3a28"), Color("c99a78")][i])
				draw_line(a + Vector2(-m * 0.3, -14), a + Vector2(m, 24), Color("e8dcc0"), 3, true)
			draw_string(fuente, Vector2(bx - 60, y - 58), q[3], HORIZONTAL_ALIGNMENT_CENTER, 120, 19, Color("e9dcc4"))
		draw_string(fuente, Vector2(size.x * 0.06, size.y * 0.76), "Aire", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("e9dcc4"))
		draw_rect(Rect2(size.x * 0.06, size.y * 0.79, size.x * 0.76, 18), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(size.x * 0.06, size.y * 0.79, size.x * 0.76 * aire / 100.0, 18), Color("7fb069") if aire > 30 else Color("d8412f"))
		draw_string(fuente, Vector2(size.x * 0.06, size.y * 0.90), "Faltan %d metros" % maxi(0, 2000 - int(van)), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)

static func ergo(s: Semestre, n: int, ay := false) -> float:
	var c := Ergo.new()
	c.fuente = s.ui.serif
	c.meta = 44.5 + n * 1.2 - (3.0 if ay else 0.0)
	JuegosFin._lienzo(s, c, "Dos mil metros", "Sube o baja el dedo para remar más fuerte o más suave. Si te quedas sin aire, te frenas.")
	if s.auto:
		var f := func() -> void:
			var foto := false
			while is_instance_valid(c) and c.is_processing():
				if _p() == "bien": c.ritmo = 0.60 if c.van < 1500 else (1.0 if c.aire > 14.0 else 0.55)
				elif _p() == "mal": c.ritmo = 1.0
				else: c.ritmo = 0.15
				if not foto and c.van > 900:
					foto = true
					await s._foto("ergo")
				await _frame(s)
		f.call()
	await c.fin
	var dif := (c.van - c.rival) / 2000.0
	c.queue_free()
	return _fin(s, "ergo", 0.65 + dif * 3.2, "%.2f" % dif)

# ================================================================ Orquesta: seguir la batuta

class Batuta extends Control:
	var t := 0.0
	var dura := 24.0
	var yo := 0.5
	var ancho := 0.16
	var bueno := 0.0
	var vel := 1.0
	var semilla := 0.0
	var fuente: Font
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
			yo = clampf(1.0 - (ev.position.y / size.y - 0.2) / 0.6, 0.0, 1.0)
	func pide(q: float) -> float:
		return clampf(0.5 + 0.30 * sin(q * 0.62 * vel + semilla) + 0.17 * sin(q * 1.43 * vel + semilla * 2.0), 0.06, 0.94)
	func _process(dt: float) -> void:
		t += dt
		if absf(yo - pide(t)) < ancho / 2.0 + 0.02: bueno += dt
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("241a16"))
		var y := func(k: float) -> float: return size.y * (0.2 + 0.6 * (1.0 - k))
		var x0 := size.x * 0.26
		var arr := PackedVector2Array()
		var aba := PackedVector2Array()
		for i in 60:
			var q := t + (i - 14) * 0.075
			arr.append(Vector2(x0 + (i - 14) * size.x * 0.0165, y.call(pide(q) + ancho / 2.0)))
			aba.append(Vector2(x0 + (i - 14) * size.x * 0.0165, y.call(pide(q) - ancho / 2.0)))
		aba.reverse()
		arr.append_array(aba)
		draw_colored_polygon(arr, Color("c08a35", 0.55))
		var bien := absf(yo - pide(t)) < ancho / 2.0 + 0.02
		for i in 14: draw_circle(Vector2(x0 - i * 15, y.call(yo) + sin(t * 26.0 + i) * 7.0 * yo), 4.5 - i * 0.25, Color("ffe9b0", 1.0 - i * 0.07) if bien else Color("d8412f", 0.9 - i * 0.06))
		draw_circle(Vector2(x0, y.call(yo)), 17, Color("fff2cf") if bien else Color("e0604a"))
		draw_string(fuente, Vector2(40, size.y * 0.24), "fuerte", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("bda98a"))
		draw_string(fuente, Vector2(40, size.y * 0.80), "suave", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("bda98a"))
		# la batuta marca hacia donde va
		var d := pide(t + 0.7) - pide(t)
		var c := Vector2(size.x * 0.86, size.y * 0.5)
		draw_circle(c + Vector2(0, 40), 38, Color("15110f"))
		draw_circle(c + Vector2(0, -14), 23, Color("c99a78"))
		draw_line(c + Vector2(-26, 30), c + Vector2(-95, 30 - d * 420.0), Color("f2efe6"), 5, true)
		draw_rect(Rect2(50, size.y - 26, size.x - 100, 7), Color(1, 1, 1, 0.14))
		draw_rect(Rect2(50, size.y - 26, (size.x - 100) * clampf(t / dura, 0.0, 1.0), 7), Interfaz.LATON)

static func batuta(s: Semestre, n: int, ay := false) -> float:
	var c := Batuta.new()
	c.fuente = s.ui.serif
	c.ancho = 0.30 if ay else 0.24 - n * 0.02
	c.vel = 0.9 + n * 0.16
	c.semilla = n * 1.7 + 0.4
	JuegosFin._lienzo(s, c, "Sigue la batuta", "Sube y baja el dedo para tocar fuerte o suave. Quédate dentro de la cinta.")
	s.d.son.musica("musica_final", -10.0)
	var foto := false
	while c.t < c.dura:
		if s.auto:
			c.yo = c.pide(c.t) if _p() == "bien" else (1.0 if _p() == "mal" else 0.5)
			if not foto and c.t > 9.0:
				foto = true
				await s._foto("batuta")
		await _frame(s)
	s.d.son.musica("")
	var r := c.bueno / c.dura * 1.12
	c.queue_free()
	return _fin(s, "batuta", r)

# ================================================================ los nueve cortos

## Crimson Key: el recorrido va en orden
static func orden(s: Semestre, _n := 0, ay := false) -> float:
	# hechos con fuente en clubes.json y harvard.json
	var l := [["Se funda la universidad", 1636], ["Nace la Orquesta, como Pierian Sodality", 1808], ["Primer Hasty Pudding Theatricals", 1844], ["Primera regata contra Yale", 1852], ["Sale el periódico, con otro nombre", 1873]]
	var van := []
	var fallas := 0
	var ver := [2, 4, 0, 3, 1]
	while van.size() < l.size():
		var quedan := ver.filter(func(i): return not i in van)
		var i := await _elige(s, "El recorrido, caminando de espaldas", "¿Qué va primero? Los turistas ya sacaron el teléfono.", "   ".join(van.map(func(x): return str(l[x][1]))), quedan.map(func(x): return l[x][0] + (" (%d)" % l[x][1] if ay else "")), 1, 0.0, quedan.find(van.size()), "orden" if van.size() == 1 else "")
		if quedan[i] == van.size(): van.append(quedan[i])
		else:
			fallas += 1
			s.ui.suena("mal", -14)
			if fallas > 8 or s.auto: van.append(van.size())
	return _fin(s, "orden", 1.0 - fallas * 0.2)

class Cabina extends Control:
	var t := 0.0
	var queda := 7.0
	var dura := 7.0
	var van := 0
	var aire := 0.0
	var pisa := 0
	var fuente: Font
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func suelta() -> void:
		if queda > 1.4: pisa += 1
		van += 1
		dura = maxf(3.4, 7.0 - van * 0.6)
		queda = dura
	func _process(dt: float) -> void:
		t += dt
		queda -= dt
		if queda < 0.0: aire += dt
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("1a1714"))
		for z in 2:
			var c := Vector2(size.x * (0.3 + 0.4 * z), size.y * 0.42)
			draw_circle(c, 128, Color("0c0b0a"))
			for q in 5: draw_arc(c, 52 + q * 15, 0, TAU, 60, Color(1, 1, 1, 0.07), 2)
			draw_circle(c, 40, [Color("a51c30"), Color("3f6f8c")][z])
			var g := t * 3.0 if z == van % 2 and queda > 0.0 else 0.3
			draw_line(c, c + Vector2(cos(g), sin(g)) * 38, Color.WHITE, 3)
		draw_rect(Rect2(size.x * 0.15, size.y * 0.72, size.x * 0.7, 20), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(size.x * 0.15, size.y * 0.72, size.x * 0.7 * 1.4 / dura, 20), Color("3f9d5e", 0.7))
		draw_rect(Rect2(size.x * (0.15 + 0.7 * clampf(queda / dura, 0.0, 1.0)) - 4, size.y * 0.705, 8, 36), Color("ffe9b0"))
		if queda < 0.0: draw_string(fuente, Vector2(0, size.y * 0.67), "SILENCIO AL AIRE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color("e0604a"))

## WHRB: que nunca haya silencio
static func cabina(s: Semestre, _n := 0, ay := false) -> float:
	var c := Cabina.new()
	c.fuente = s.ui.serif
	JuegosFin._lienzo(s, c, "Al aire", "Suelta el otro disco cuando la aguja llegue a la zona verde. Ni antes ni después.")
	var b := s.ui.boton("Soltar el disco", func(): c.suelta(), 26)
	c.add_child(b)
	b.custom_minimum_size = Vector2(300, 78)
	b.position = Vector2(s.ui.raiz.size.x * 0.5 - 150, s.ui.raiz.size.y * 0.82)
	var foto := false
	while c.van < 7 and c.t < 60.0:
		if s.auto:
			if not foto and c.van == 2:
				foto = true
				await s._foto("cabina")
			if (_p() == "bien" and c.queda < 0.9) or (_p() == "mal" and c.queda < 3.0): c.suelta()
			elif _p() == "nada" and c.t > 20.0: break
		await _frame(s)
	var r := 1.0 - c.pisa * (0.08 if ay else 0.13) - c.aire * 0.12
	c.queue_free()
	return _fin(s, "cabina", r)

## IOP: una sola pregunta, armada en tres partes
static func pregunta(s: Semestre, _n := 0, _ay := false) -> float:
	var l := [["¿Cómo empiezas?", ["Gracias por su inspiradora trayectoria de tantos años...", "En marzo usted votó en contra de los camiones nocturnos.", "Tengo una opinión que quiero compartir."], 1],
		["¿Qué le preguntas?", ["¿No cree que eso está mal?", "¿Qué piensa del transporte en general?", "¿Qué le dijo a la gente que sale de trabajar a las dos?"], 2],
		["Contesta otra cosa. ¿Qué haces?", ["Darle las gracias y sentarte.", "\"Esa no fue mi pregunta.\" Y repetirla igual.", "Hacerle otra pregunta."], 1]]
	var p := 0.0
	var dicho := ""
	for q in l:
		var i := await _elige(s, "Tienes un micrófono y una pregunta", q[0], dicho, q[1], 1, 0.0, q[2], "pregunta" if dicho == "" else "")
		p += 1.0 / 3.0 if i == q[2] else 0.0
		dicho = "\"%s\"" % str(q[1][i])
	return _fin(s, "pregunta", p)

## HCS: toca la linea que esta mal
static func depurar(s: Semestre, _n := 0, ay := false) -> float:
	var l := [["Debe avisar cuando quedan menos de 5 lugares.", ["lugares = 40", "por cada persona que llega:", "    lugares = lugares + 1", "    si lugares < 5: avisar()"], 2, "Cada persona que llega quita un lugar. No lo pone."],
		["Debe mandar un solo correo a cada quien.", ["por cada persona en la lista:", "    por cada persona en la lista:", "        mandar_correo(persona)", "terminar()"], 1, "Recorre la lista dentro de la lista. A cada quien le llegan cientos."],
		["Debe abrir la puerta de 8 a 22 horas.", ["hora = ver_reloj()", "si hora > 8 o hora < 22:", "    abrir()", "si no: cerrar()"], 1, "Con \"o\" siempre está abierta. Tenía que ser \"y\"."]]
	var p := 0.0
	for q in l:
		var i := await _elige(s, "Algo está mal y son las dos de la mañana", "Toca la línea que tiene el error.", q[0], q[1], 1, 0.0 if ay else 40.0, q[2], "depurar")
		p += 1.0 / 3.0 if i == q[2] else 0.0
		if not s.auto: await s._aviso("Ahí estaba" if i == q[2] else "No era esa", q[3])
	return _fin(s, "depurar", p)

class Precio extends Control:
	var v := PackedFloat32Array()
	var i := 1
	var dentro := -1.0
	var gano := 0.0
	var t := 0.0
	var fuente: Font
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func toca() -> void:
		if dentro < 0.0: dentro = v[i]
		else:
			gano += v[i] - dentro
			dentro = -1.0
	func _process(dt: float) -> void:
		t += dt
		i = mini(v.size() - 1, 1 + int(t * 6.0))
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("12181a"))
		var f := func(k: int) -> Vector2: return Vector2(size.x * (0.05 + 0.9 * k / v.size()), size.y * (0.72 - (v[k] - 60.0) / 80.0 * 0.5))
		for q in 5: draw_line(Vector2(size.x * 0.05, size.y * (0.22 + q * 0.125)), Vector2(size.x * 0.95, size.y * (0.22 + q * 0.125)), Color(1, 1, 1, 0.07), 1)
		for k in range(1, i + 1): draw_line(f.call(k - 1), f.call(k), Color("7fb069") if v[k] >= v[k - 1] else Color("d8412f"), 4, true)
		if dentro > 0.0:
			var y: float = size.y * (0.72 - (dentro - 60.0) / 80.0 * 0.5)
			draw_dashed_line(Vector2(size.x * 0.05, y), Vector2(size.x * 0.95, y), Color("ffd98a"), 2, 10)
		draw_string(fuente, Vector2(size.x * 0.05, size.y * 0.80), "Llevas %+d.   Quien compró el primer día y se fue a comer: %+d" % [int(gano + (v[i] - dentro if dentro > 0.0 else 0.0)), int(v[i] - v[0])], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("e9dcc4"))

## Finanzas: adivinar el mercado contra no hacer nada
static func mercado(s: Semestre, _n := 0, _ay := false) -> float:
	var c := Precio.new()
	c.fuente = s.ui.serif
	var r := _rng(s, 3)
	var x := 80.0
	for k in 130:
		c.v.append(x)
		x = clampf(x + r.randfn(0.16, 2.6), 62.0, 138.0)
	JuegosFin._lienzo(s, c, "Compra barato, vende caro", "Un botón: comprar y luego vender. Le tienes que ganar a quien no hizo nada.")
	var b := s.ui.boton("Comprar", func(): pass, 26)
	b.pressed.connect(func():
		c.toca()
		b.text = "Vender" if c.dentro > 0.0 else "Comprar")
	c.add_child(b)
	b.custom_minimum_size = Vector2(260, 74)
	b.position = Vector2(s.ui.raiz.size.x * 0.5 - 130, s.ui.raiz.size.y * 0.84)
	var foto := false
	while c.i < c.v.size() - 1:
		if s.auto:
			var sube: bool = c.v[mini(c.i + 3, 129)] > c.v[c.i]
			if _p() != "nada" and (c.dentro < 0.0) == (sube == (_p() == "bien")): c.toca()
			if not foto and c.i > 70:
				foto = true
				await s._foto("mercado")
		await _frame(s)
	if c.dentro > 0.0: c.toca()
	var g := c.gano - (c.v[129] - c.v[0])
	c.queue_free()
	return _fin(s, "mercado", 0.5 + g / 60.0, "%d" % g)

## Debate: contesta el argumento, no a la persona
static func refutar(s: Semestre, _n := 0, ay := false) -> float:
	var l := [["\"Si cerramos la biblioteca a las diez, los alumnos van a dormir más.\"", ["Usted ni estudia de noche.", "O se van a estudiar a un cuarto con peor luz. ¿Hay algún dato de que duerman?", "La biblioteca es muy bonita."], 1],
		["\"Todos mis amigos están a favor. Es lo que quiere la gente.\"", ["Sus amigos no son la gente.", "Los míos están en contra, así que empatamos.", "Tiene muy pocos amigos."], 0],
		["\"O prohibimos los scooters o va a haber accidentes diario.\"", ["Los accidentes no importan.", "Yo tengo un scooter y es rojo.", "Hay más opciones: carriles, casco, límite de velocidad."], 2],
		["\"Siempre se ha hecho así.\"", ["Entonces cuénteme si ha funcionado.", "Lo viejo es malo.", "Eso es falso."], 0]]
	var p := 0.0
	for q in l:
		var i := await _elige(s, "Tienes la palabra", "Contesta el argumento, no a la persona. Corre el tiempo.", q[0], q[1], 1, 24.0 if ay else 15.0, q[2], "refutar" if q == l[0] else "")
		p += 0.25 if i == q[2] else 0.0
	return _fin(s, "refutar", p)

class Tele extends Control:
	var ap := Vector2(0.2, 0.75)
	var foco := 0.1
	var meta := Vector2(0.68, 0.36)
	var mf := 0.63
	var listo := 0.0
	var t := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			ap = (ap - ev.relative / size.y * 0.55).clamp(Vector2.ZERO, Vector2.ONE)
	func borra() -> float:
		return absf(foco - mf)
	func _process(dt: float) -> void:
		t += dt
		if ap.distance_to(meta) < 0.035 and borra() < 0.05: listo += dt
		else: listo = 0.0
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("050608"))
		var c := Vector2(size.x * 0.42, size.y * 0.55)
		var R := size.y * 0.36
		draw_circle(c, R, Color("0b1020"))
		var bl := borra()
		var g := RandomNumberGenerator.new()
		g.seed = 4
		for i in 130:
			var p := c + (Vector2(g.randf(), g.randf()) - ap) * size.y * 1.9
			var r := g.randf_range(1.0, 2.4)
			if p.distance_to(c) < R - 12: draw_circle(p, r + bl * 26, Color(1, 1, 1, clampf(0.9 - bl * 3.2, 0.06, 0.9)))
		var s := c + (meta - ap) * size.y * 1.9
		if s.distance_to(c) < R - 40:
			var k := bl * 40
			var a := clampf(1.0 - bl * 2.2, 0.2, 1.0)
			draw_set_transform(s, -0.35, Vector2(1.0, 0.34))
			draw_arc(Vector2.ZERO, 46 + k * 0.4, 0, TAU, 60, Color(0.86, 0.76, 0.55, a), 9 + k * 0.6, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_circle(s, 23 + k * 0.6, Color(0.92, 0.82, 0.60, a))
		draw_arc(c, R, 0, TAU, 90, Color("2a2a30"), 26, true)
		for q in [Vector2(1, 0), Vector2(0, 1)]: draw_line(c - q * 14, c + q * 14, Color(1, 0.4, 0.3, 0.6), 1.5)
		if listo > 0.0: draw_arc(c, R + 20, -PI / 2, -PI / 2 + TAU * clampf(listo / 1.6, 0, 1), 60, Color("7fb069"), 9, true)

## STAHR: encontrar Saturno y enfocarlo
static func telescopio(s: Semestre, _n := 0, ay := false) -> float:
	var c := Tele.new()
	JuegosFin._lienzo(s, c, "Ahí arriba hay un planeta con anillos", "Arrastra el cielo hasta encontrarlo. Luego mueve el enfoque. Mantenlo quieto en el centro.")
	var sl := VSlider.new()
	sl.max_value = 1.0
	sl.step = 0.005
	sl.value = 0.1
	sl.custom_minimum_size = Vector2(70, 380)
	sl.position = Vector2(s.ui.raiz.size.x * 0.80, s.ui.raiz.size.y * 0.27)
	sl.value_changed.connect(func(x): c.foco = x)
	c.add_child(sl)
	JuegosCap._pinta_txt(s, c, "Enfoque", 19, Color("e9dcc4"), sl.position + Vector2(-2, 390))
	if ay: c.ap = Vector2(0.55, 0.45)
	var foto := false
	while c.listo < 1.6 and c.t < 75.0:
		if s.auto:
			if _p() == "bien":
				c.ap = c.ap.move_toward(c.meta, s.get_process_delta_time() * 0.12)
				sl.value = move_toward(sl.value, c.mf, s.get_process_delta_time() * 0.09)
			elif c.t > 12.0: break
			if not foto and c.t > 4.6:
				foto = true
				await s._foto("telescopio")
		await _frame(s)
	var r := 0.0 if c.listo < 1.5 else 1.0 - maxf(0.0, c.t - 25.0) * 0.012
	c.queue_free()
	return _fin(s, "telescopio", r)

class Ollas extends Control:
	const N := ["Chocolate", "Pan", "Mole"]
	var q := [0.0, 0.0, 0.0]
	var vel := [0.16, 0.105, 0.21]
	var bien := 0
	var mal := 0
	var t := 0.0
	var fuente: Font
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func toca(i: int) -> void:
		if q[i] > 0.72 and q[i] < 1.0: bien += 1
		else: mal += 1
		q[i] = 0.0
		vel[i] *= 1.09
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed: toca(clampi(int(ev.position.x / size.x * 3.0), 0, 2))
	func _process(dt: float) -> void:
		t += dt
		for i in 3:
			q[i] += vel[i] * dt
			if q[i] > 1.12:
				mal += 1
				q[i] = 0.0
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("d08a4a"))
		draw_rect(Rect2(0, size.y * 0.70, size.x, size.y * 0.3), Color("3a3a40"))
		for i in 3:
			var c := Vector2(size.x * (0.18 + 0.32 * i), size.y * 0.55)
			for z in 5: draw_circle(c + Vector2(-60 + z * 30, 116), 13 + sin(t * 9 + z) * 3, Color("4f8fe0"))
			draw_style_box(Interfaz.caja([Color("8c2f2f"), Color("4a5a7a"), Color("2f6a4a")][i], 22), Rect2(c.x - 100, c.y - 30, 200, 136))
			draw_rect(Rect2(c.x - 108, c.y - 40, 216, 16), Color("e8e2d2"))
			if q[i] > 0.55:
				for z in 4: draw_circle(c + Vector2(-54 + z * 36 + sin(t * 3 + z) * 8, -66 - fposmod(t * 42 + z * 21, 74)), 12, Color(1, 1, 1, 0.32) if q[i] < 1.0 else Color(0.1, 0.1, 0.1, 0.5))
			draw_string(fuente, c + Vector2(-100, 50), N[i], HORIZONTAL_ALIGNMENT_CENTER, 200, 25, Color.WHITE)
			var k := c + Vector2(0, -170)
			draw_circle(k, 46, Color("f4eedd"))
			draw_arc(k, 38, -PI / 2 + TAU * 0.72, -PI / 2 + TAU, 24, Color("3f9d5e"), 12, true)
			draw_line(k, k + Vector2(0, -34).rotated(TAU * minf(q[i], 1.05)), Color("2a1d16"), 6, true)

## Fuerza Latina: tres ollas a la vez
static func cocina(s: Semestre, _n := 0, ay := false) -> float:
	var c := Ollas.new()
	c.fuente = s.ui.serif
	if ay: c.vel = [0.12, 0.08, 0.15]
	JuegosFin._lienzo(s, c, "Tres ollas, dos manos", "Toca cada olla cuando su reloj esté en lo verde. Si se pasa, se quema.")
	var foto := false
	while c.t < 28.0:
		if s.auto:
			for i in 3:
				if (_p() == "bien" and c.q[i] > 0.8) or (_p() == "mal" and c.q[i] > 0.4): c.toca(i)
			if not foto and c.t > 9.0:
				foto = true
				await s._foto("cocina")
		await _frame(s)
	var r := float(c.bien) / maxf(1.0, c.bien + c.mal)
	var e := "%d y %d" % [c.bien, c.mal]
	c.queue_free()
	return _fin(s, "cocina", r, e)

## Signet: quitar palabras hasta que la frase respire
static func podar(s: Semestre, _n := 0, ay := false) -> float:
	var l := [["La", "muy", "vieja", "casa", "realmente", "olía", "a", "lluvia"], ["Mi", "abuelo", "guardaba", "literalmente", "clavos", "chuecos", "por", "básicamente", "costumbre"]]
	var sobra := [["muy", "realmente"], ["literalmente", "básicamente"]]
	var p := 0.0
	for k in 2:
		var van := []
		while van.size() < 2:
			var quedan: Array = range(l[k].size()).filter(func(i): return not i in van)
			var frase := " ".join(quedan.map(func(i): return l[k][i])) + "."
			var bot := 0
			for i in quedan.size():
				if l[k][quedan[i]] in sobra[k]: bot = i
			var i := await _elige(s, "Le sobran dos palabras", "Toca la que no le hace falta." + (" No cambian lo que dice." if ay else ""), frase, quedan.map(func(x): return l[k][x]), 4, 0.0, bot, "podar" if k == 1 else "")
			van.append(quedan[i])
			if l[k][quedan[i]] in sobra[k]: p += 0.25
	return _fin(s, "podar", p)
