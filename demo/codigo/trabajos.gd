extends RefCounted
class_name Trabajos
## Turnos sueltos de dos a tres minutos. Uno al dia. Pagan segun como salgan.

const LISTA := {"biblioteca": ["Acomodar el carrito", "Biblioteca", 26, "Los libros regresan revueltos. Todos."], "cafeteria": ["La hora pico", "Cafetería", 30, "De doce a una no se respira."],
	"limpieza": ["El pasillo con Walter", "Limpieza", 28, "Paga igual que la biblioteca y nadie te ve. Walter dice que esa es la mejor parte."], "tutoria": ["¿Qué está pensando?", "Tutoría", 34, "No se trata de saber la respuesta. Se trata de saber por qué salió otra."]}
## Lo que se oye en cada turno; va cambiando
const DICE := {"biblioteca": [["voz", "En un libro de anatomía hay un boleto de avión sin usar. Lo dejas donde estaba."], ["voz", "Alguien subrayó un libro entero. Todo. Hasta el índice."], ["voz", "Un libro no se presta desde 1974. Lo pones un poquito salido, a ver si alguien lo ve."]],
	"cafeteria": [["voz", "El señor de los lentes pide lo mismo diario. Hoy dijo tu nombre antes de pedir."], ["voz", "Una muchacha pidió dos chocolates y se sentó sola. El segundo se le enfrió. Al rato llegó alguien y se lo tomó frío."], ["voz", "Se cayó una charola. Todos aplaudieron. Tú también."]],
	"limpieza": [["walter", "¿Sabe qué encuentro más? Calcetines. De uno. Nunca dos."], ["walter", "Los que saludan son los mismos siempre. Este año son catorce. Los conté."], ["walter", "Un muchacho dejó aquí un anillo. Lo tuve tres días en la bolsa. Me dijo que lo había tirado a propósito. Luego lloró. Se lo llevó."]],
	"tutoria": [["voz", "\"O sea que no soy tonto\", dice. \"Estaba haciendo bien otra cosa.\""], ["voz", "Se fue sin decir adiós. Dejó una estampita pegada en tu cuaderno."], ["voz", "Su mamá esperaba en el carro. Bajó la ventana nada más para decir gracias."]]}

static func jugar(s: Semestre, id: String, ay := false) -> float:
	var r: float
	match id:
		"biblioteca": r = await biblioteca(s, ay)
		"cafeteria": r = await cafeteria(s, ay)
		"limpieza": r = await JuegosFin.limpiar(s, ay)
		"tutoria": r = await tutoria(s, ay)
	r = clampf(r, 0.0, 1.0)
	if s.auto:
		print("TRABAJO ", id, " ", JuegosAno.piloto(), " = ", snappedf(r, 0.01))
	return r

static func est(v: Dictionary) -> Dictionary:
	var e := Datos.get_dict(v, "sueltos")
	if e.is_empty():
		e.merge({"dia": -9, "n": {}})
	return e

static func puede(s: Semestre) -> bool:
	return int(est(s.v).dia) != int(s.v.dia) and s.campus.activo and not s.d.j.dentro and s.campus.hora() < 20.5 and Cuerpo.get_(s.v, "energia") > 12.0 and not ClubesVivos.ocupa_historia(s)

static func turno(s: Semestre, id: String) -> void:
	var v: Dictionary = s.v
	var e := est(v)
	s._cerrar()
	s.campus._pausa += 1
	var r: float = await JuegosAno.intenta(s, func(ay): return await jugar(s, id, ay))
	var n: int = int(e.n.get(id, 0))
	e.n[id] = n + 1
	e.dia = int(v.dia)
	var paga := int(round(LISTA[id][2] * (0.7 + 0.5 * r)))
	Economia.mover(v, int(v.dia), float(paga), "turno: " + LISTA[id][0].to_lower())
	Cuerpo.cambia(v, "energia", -10.0)
	if id == "limpieza":
		Partida.v.turnos_walter = n + 1
	var q: Array = DICE[id][n % 3]
	await s._aviso("Ganaste $%d" % paga, ("Walter: \"%s\"" % q[1]) if q[0] == "walter" else str(q[1]))
	await s.campus.pasar(clampi(int(22.9 - s.campus.hora()), 0, 2), "explorar", true)
	s.campus._pausa -= 1
	s.d.libre(true)
	Partida.guardar()

# ================================================================ biblioteca: cada libro en su hueco

static func biblioteca(s: Semestre, ay := false) -> float:
	var r := JuegosClub._rng(s, 9)
	var claves := ["HV", "N", "PR", "PS", "Q", "QA", "QB", "QH", "R", "TL"]
	var todos := []
	while todos.size() < 15:
		var c := [claves[r.randi() % claves.size()], r.randi_range(1, 980)]
		if not c in todos: todos.append(c)
	var ord := func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1]
	var est2: Array = todos.slice(0, 7)
	est2.sort_custom(ord)
	var carro: Array = todos.slice(7)
	var col := [Color("7a2f2a"), Color("2f4a6a"), Color("3f6a4a"), Color("8a6a2f"), Color("5a3f6a"), Color("4a4a4a")]
	var e := {"bien": 0, "mal": 0, "ult": ""}
	var hueco := [-1]
	var c := Materias._lona(s, "Cada libro en su hueco", "Primero la letra, luego el número. Toca el hueco donde va el libro de abajo.", func(x: Materias.Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("3a2a20"))
		var W := x.size.x * 0.9 / 15.0
		x.draw_rect(Rect2(x.size.x * 0.04, x.size.y * 0.56, x.size.x * 0.92, 20), Color("6f4a32"))
		var x0 := x.size.x * 0.5 - est2.size() * W * 0.5
		for i in est2.size():
			var h: float = x.size.y * (0.30 + 0.05 * (hash(str(est2[i])) % 4) / 3.0)
			x.draw_style_box(Interfaz.caja(col[hash(str(est2[i])) % 6], 4), Rect2(x0 + i * W + 3, x.size.y * 0.56 - h, W - 6, h))
			x.txt(Vector2(x0 + (i + 0.5) * W, x.size.y * 0.44), est2[i][0], 22)
			x.txt(Vector2(x0 + (i + 0.5) * W, x.size.y * 0.485), str(est2[i][1]), 20)
		for i in est2.size() + 1: x.draw_circle(Vector2(x0 + i * W, x.size.y * 0.605), 10, Color("ffd98a", 0.85))
		if not carro.is_empty():
			var b: Array = carro[0]
			x.draw_style_box(Interfaz.caja(col[hash(str(b)) % 6], 6), Rect2(x.size.x * 0.5 - 62, x.size.y * 0.68, 124, x.size.y * 0.27))
			x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.79), b[0], 38)
			x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.86), str(b[1]), 34)
		x.txt(Vector2(x.size.x * 0.82, x.size.y * 0.80), "Quedan %d" % carro.size(), 24)
		x.txt(Vector2(x.size.x * 0.18, x.size.y * 0.80), e.ult, 22, Color("ffd98a")))
	c.toca = func(p: Vector2):
		var W := c.size.x * 0.9 / 15.0
		hueco[0] = clampi(int(round((p.x - (c.size.x * 0.5 - est2.size() * W * 0.5)) / W)), 0, est2.size())
	var lim := 150.0 if ay else 110.0
	while not carro.is_empty() and c.t < lim:
		await s.get_tree().process_frame
		var b: Array = carro[0]
		var bien := est2.filter(func(z): return ord.call(z, b)).size()
		if s.auto:
			if JuegosAno.piloto() == "nada": break
			if carro.size() == 5: await s._foto("tr_biblioteca")
			hueco[0] = bien if JuegosAno.piloto() == "bien" else (bien + 2) % (est2.size() + 1)
		if hueco[0] >= 0:
			if hueco[0] == bien:
				e.bien += 1
				e.ult = "Ahí va"
				s.ui.suena("toque", -8)
			else:
				e.mal += 1
				e.ult = "No. Iba en otro lado"
				s.ui.suena("mal", -16)
			# de todos modos se acomoda donde va, para que el estante siga bien
			est2.insert(bien, carro.pop_front())
			hueco[0] = -1
	c.queue_free()
	return e.bien / 8.0

# ================================================================ cafeteria: la fila

static func cafeteria(s: Semestre, ay := false) -> float:
	const COSAS := ["Café", "Té", "Pan", "Sopa", "Fruta", "Leche"]
	var col := [Color("6a4632"), Color("7f9a54"), Color("d8a85a"), Color("c0502f"), Color("b8324a"), Color("e8e4da")]
	var r := JuegosClub._rng(s, 4)
	var fila := []
	var e := {"sale": 0.0, "van": 0, "bien": 0, "ch": [], "ult": "", "ut": 0.0}
	var c := Materias._lona(s, "La hora pico", "Atiende al primero de la fila: toca lo que pidió y luego \"Entregar\". La carita dice cuánta paciencia le queda.", func(x: Materias.Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("b8a488"))
		x.draw_rect(Rect2(0, x.size.y * 0.55, x.size.x, x.size.y), Color("5a4030"))
		for i in fila.size():
			var q: Dictionary = fila[i]
			var p := Vector2(x.size.x * (0.16 + 0.20 * i), x.size.y * 0.42)
			x.draw_rect(Rect2(p.x - 46, p.y + 28, 92, x.size.y * 0.55 - p.y - 28), q.col)
			x.draw_circle(p, 34, q.piel)
			var k: float = q.pac / q.pac0
			for z in [-1.0, 1.0]: x.draw_circle(p + Vector2(z * 12, -5), 4, Color("1b1410"))
			x.draw_arc(p + Vector2(0, 8 if k > 0.4 else 22), 11, 0.3 if k > 0.4 else PI + 0.3, PI - 0.3 if k > 0.4 else TAU - 0.3, 12, Color("1b1410"), 3, true)
			var n: int = q.pide.size()
			x.draw_style_box(Interfaz.caja(Color("fffaf0"), 12), Rect2(p.x - n * 28 - 6, p.y - 118, n * 56 + 12, 62))
			for m in n:
				x.draw_circle(p + Vector2(-n * 28 + 28 + m * 56, -96), 15, col[q.pide[m]])
				x.txt(p + Vector2(-n * 28 + 28 + m * 56, -64), COSAS[q.pide[m]], 15, Color("2a1d16"), 60)
			x.draw_rect(Rect2(p.x - 40, p.y - 50, 80 * k, 6), Color("3f9d5e").lerp(Color("d8412f"), 1.0 - k))
		x.draw_style_box(Interfaz.caja(Color("8d959e"), 16), Rect2(x.size.x * 0.32, x.size.y * 0.59, x.size.x * 0.36, x.size.y * 0.12))
		for i in e.ch.size():
			x.draw_circle(Vector2(x.size.x * (0.40 + 0.10 * i), x.size.y * 0.65), 24, col[e.ch[i]])
		if e.ut > 0.0: x.txt(Vector2(x.size.x * 0.84, x.size.y * 0.66), e.ult, 24, Color("ffe3a8"))
		x.txt(Vector2(x.size.x * 0.14, x.size.y * 0.66), "%d de 9" % e.bien, 26))
	for i in 6: Materias._boton(s, c, COSAS[i], 0.09 + i * 0.128, 0.80, func():
		if e.ch.size() < 3: e.ch.append(i)
		s.ui.suena("toque", -10), 148.0)
	var da := func() -> void:
		if fila.is_empty(): return
		var a: Array = fila[0].pide.duplicate()
		var b: Array = e.ch.duplicate()
		a.sort()
		b.sort()
		var ok := a == b
		e.ch = []
		e.ut = 1.2
		e.ult = "¡Gracias!" if ok else "Esto no era"
		s.ui.suena("aplauso" if ok else "mal", -18)
		if ok:
			e.bien += 1
			fila.pop_front()
		else: fila[0].pac -= 4.0
	Materias._boton(s, c, "Entregar", 0.885, 0.80, da, 170.0)
	var foto := false
	while e.van < 9 or not fila.is_empty():
		await s.get_tree().process_frame
		var dt := s.get_process_delta_time()
		e.sale -= dt
		e.ut -= dt
		if e.sale <= 0.0 and e.van < 9 and fila.size() < 4:
			var pide := []
			for m in 2 + int(e.van > 3 and r.randf() < 0.6): pide.append(r.randi() % 6)
			var pac := (40.0 if ay else 27.0)
			fila.append({"pide": pide, "pac": pac, "pac0": pac, "col": [Color("3f6f8c"), Color("8c3f5a"), Color("4a7a4a"), Color("8a6a2f")][e.van % 4], "piel": [Color("c99a78"), Color("5a3a28"), Color("e0b898"), Color("8a5a3c")][(e.van * 3) % 4]})
			e.van += 1
			e.sale = maxf(3.6, 6.5 - e.van * 0.35)
		# solo el primero se desespera de verdad; los demas, a medias
		for i in fila.size(): fila[i].pac -= dt * (1.0 if i == 0 else 0.35)
		if not fila.is_empty() and fila[0].pac <= 0.0:
			fila.pop_front()
			e.ch = []
			e.ult = "Se fue"
			e.ut = 1.2
			s.ui.suena("mal", -14)
		if s.auto and JuegosAno.piloto() != "nada" and not fila.is_empty() and fila[0].pac < fila[0].pac0 - 1.0:
			if not foto and e.van >= 4 and fila.size() >= 1:
				foto = true
				e.ch = [fila[0].pide[0]]
				await s._foto("tr_cafeteria")
			e.ch = fila[0].pide.duplicate() if JuegosAno.piloto() == "bien" else [0]
			da.call()
	c.queue_free()
	return e.bien / 9.0

# ================================================================ tutoria: encontrar la regla equivocada

static func tutoria(s: Semestre, ay := false) -> float:
	var l := [["45 + 27 = 612\n38 + 14 = 412\n26 + 5 = 211", ["Suma cada columna y no pasa el diez", "Resta en vez de sumar", "No se sabe las tablas"], 0, "Escribía el 12 completo. Nadie le había dicho a dónde se va el 1."],
		["52 − 37 = 25\n81 − 46 = 45\n63 − 28 = 45", ["Se equivoca al azar", "Siempre resta el chico del grande, esté arriba o abajo", "Suma en vez de restar"], 1, "7 − 2, 6 − 1, 8 − 3. Le parecía más justo quitarle al grande."],
		["½ + ¼ = 2/6\n⅓ + ½ = 2/5\n⅔ + ⅕ = 3/8", ["No sabe dividir", "Cree que las fracciones no se suman", "Suma arriba con arriba y abajo con abajo"], 2, "Es lo que haría cualquiera que nunca vio una pizza."],
		["0.5 es menor que 0.35\n0.7 es menor que 0.12\n0.9 es menor que 0.100", ["Cree que más cifras es más grande", "Los acomoda al revés a propósito", "Confunde el punto con una coma"], 0, "Leía \"treinta y cinco\" y \"cinco\". Así, claro."],
		["23 × 2 = 46\n45 × 2 = 80\n38 × 2 = 66", ["Dobla solo el primero", "Dobla los dos, pero se le pierde el uno que sobra", "Suma dos en vez de doblar"], 1, "5 × 2 son 10: escribió el 0 y el 1 se le cayó en el camino. En 23 no sobraba nada, por eso le salió."]]
	var p := 0.0
	for q in l:
		var i := await JuegosClub._elige(s, "¿Qué está pensando?", "Las tres están mal por la misma razón, o casi. Encuentra la regla que se inventó." if q != l[4] else "Una le salió bien. Esa también es pista.", q[0], q[1], 1, 0.0 if ay else 45.0, q[2], "tr_tutoria" if q == l[1] else "")
		p += 0.2 if i == q[2] else 0.0
		if not s.auto: await s._aviso("Eso era" if i == q[2] else "No era eso", q[3])
	return p
