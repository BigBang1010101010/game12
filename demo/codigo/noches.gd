extends RefCounted
class_name Noches
## Cinco noches del ano. Cada una esta abierta una semana; empieza al caer la tarde.
## [id, titulo, desde, hasta, lugar, sala, luz, quienes]

const LISTA := [["halloween", "Halloween en el dormitorio", 58, 64, "dormitorio", "fiesta", "noche_fiesta", [["walter", Vector3(1.6, 0.05, -1.2)]]],
	["ajedrez", "Torneo de la mesa de piedra", 69, 76, "plaza", "", "", []],
	["pelicula", "Noche de película", 153, 163, "dormitorio", "fiesta", "noche_cine", [["daniel", Vector3(1.4, 0.05, -1.0)], ["theo", Vector3(0.2, 0.05, -1.6)]]],
	["concierto", "Concierto en Sanders", 189, 198, "memorial", "aula", "noche_concierto", [["theo", Vector3(4.4, 0.05, -3.6)]]],
	["baile", "Baile de primavera", 216, 225, "memorial", "fiesta", "noche_fiesta", [["camila", Vector3(1.4, 0.05, -1.0)], ["ravi", Vector3(0.0, 0.05, -1.6)]]]]

static var _uso := {}
static var _cual := ""

## Un cuarto con gente: de pie en grupos, o en las bancas si es salon
static func gentio(s: Semestre, sala: String, baila: bool, n: int) -> void:
	if sala == "fiesta":
		var l := [Vector3(-1.6, 0, -0.6), Vector3(-0.4, 0, 1.9), Vector3(2.6, 0, 0.3), Vector3(-2.2, 0, -2.2), Vector3(4.3, 0, -1.8), Vector3(-1.9, 0, 0.9), Vector3(0.6, 0, -2.9), Vector3(1.2, 0, 2.3), Vector3(-3.4, 0, -0.8), Vector3(3.2, 0, 2.9), Vector3(-0.9, 0, -3.0), Vector3(3.4, 0, -2.6)]
		# nadie encima de ti ni de quien te habla
		var o: Vector3 = s.d.sala.nodo.position
		var ocupado: Array = [s.d.j.global_position - o] + s.d.actores.values().map(func(x): return x.global_position - o)
		l = l.filter(func(p): return ocupado.all(func(q): return Vector2(p.x - q.x, p.z - q.z).length() > 1.6))
		s.historia._multitud(l.slice(0, n), baila)
	elif sala == "aula" and not s.d.sala.get("asientos", []).is_empty():
		s.campus.llenar(Vida.alumnos(s.v).filter(func(a): return a.id == "").slice(0, n), s.d.sala.asientos, 0.1)

static func alista() -> void:
	if not Guion.escenas.has("n_baile_0"):
		Guion.cargar(["noches"])

static func hoy(v: Dictionary) -> Array:
	for x in LISTA:
		if int(v.dia) >= x[2] and int(v.dia) <= x[3] and not Datos.get_dict(v, "noches").has(x[0]):
			return x
	return []

static func poner(s: Semestre) -> void:
	if not _uso.is_empty():
		s.d.usos.erase(_uso)
	_uso = {}
	var x := hoy(s.v)
	if x.is_empty() or s.d.j.dentro or s.campus == null or not s.campus.activo:
		return
	alista()
	_cual = x[0]
	_uso = s.d.uso(s.campus._libre(s.historia.lugar(x[4]) + Vector3(-5.5, 0, 6.0)), 3.0, x[1])

static func al_usar(s: Semestre, u) -> bool:
	if _uso.is_empty() or u != _uso:
		return false
	_entra(s)
	return true

static func _entra(s: Semestre) -> void:
	var x: Array = LISTA.filter(func(z): return z[0] == _cual)[0]
	if s.campus.hora() < 17.0 and not s.auto:
		if ClubesVivos.ocupa_historia(s):
			await s._aviso(x[1], "Empieza a las 17:00. Primero lo dorado de hoy.")
			return
		if await s.pregunta(x[1], "Empieza a las 17:00. Son las %s." % CampusVivo.reloj_txt(s.campus.hora()), ["Esperar aquí", "Volver luego"]) == 1:
			return
		await s.campus.pasar(int(ceil(17.0 - s.campus.hora())), "explorar", true)
	await vive(s, _cual)

static func vive(s: Semestre, id: String) -> void:
	alista()
	var v: Dictionary = s.v
	var h: Historia = s.historia
	var x: Array = LISTA.filter(func(z): return z[0] == id)[0]
	s.campus._pausa += 1
	h._corriendo = true
	for q in x[7]:
		h._suelta_amigo(q[0])
	if x[5] != "":
		await h._dentro(x[5], x[6], x[7])
		s.ui.objetivo("")
		gentio(s, x[5], id == "baile", 12 if id != "concierto" else 18)
		await s.ui.fundido(0.0, 0.8)
		await h._guion("n_%s_0" % id)
		h._fin_platica()
	else:
		await s.d.platica("n_%s_0" % id)
	await s._foto("noche_" + id)
	var r := 1.0
	match id:
		"halloween": r = await JuegosAno.intenta(s, func(ay): return await disfraces(s, ay))
		"ajedrez": await Minijuegos.jugar("ajedrez", s)
		"pelicula": r = await JuegosAno.intenta(s, func(ay): return await palomitas(s, ay))
		"concierto": r = await JuegosAno.intenta(s, func(ay): return await aplauso(s, ay))
		"baile":
			s.d.son.musica("musica_fiesta", -12.0)
			r = await JuegosCap.bailar(s)
			s.d.son.musica("")
	Partida.v.jb = int(r >= 0.6)
	if s.auto:
		print("NOCHE ", id, " ", JuegosAno.piloto(), " = ", snappedf(r, 0.01))
	if x[5] != "":
		await h._guion("n_%s_1" % id)
		h._fin_platica()
	else:
		await s.d.platica("n_%s_1" % id)
	Datos.get_dict(v, "noches")[id] = snappedf(r, 0.01)
	Cuerpo.cambia(v, "estres", -14.0)
	Cuerpo.cambia(v, "energia", -8.0)
	for q in Social.miembros_grupo(v):
		Social.cambia(v, int(v.dia), q, 4.0)
	Registro.nota(v, int(v.dia), "noche", x[1] + ".")
	if x[5] != "":
		await h._fuera(x[4], clampi(int(22.9 - s.campus.hora()), 0, 2))
	h._corriendo = false
	s.campus._pausa -= 1
	h.poner()
	s.d.libre(true)
	Partida.guardar()

# ================================================================ Halloween: la voz debajo del disfraz

static func disfraces(s: Semestre, ay := false) -> float:
	var l := [["Un fantasma con agujeros de más.", "¡Bu! ¿Te asusté? ¿Tantito? Es la sábana buena, no la pises.", "Theo"], ["Una caja de cartón con pies.", "Bu.", "Ji-woo"], ["Un juez con peluca de algodón.", "Consta que asusté a tres. Uno lloró. Consta que fui yo.", "Ravi"],
		["Un pirata con dos parches.", "¡NO VEO NADA! ¡ES PARTE DEL PERSONAJE!", "Daniel"], ["Una bruja con delantal.", "Prueba esto. No preguntes qué es. Es verde a propósito.", "Camila"], ["Un robot de papel aluminio.", "Bip. ...Perdón. No sé qué más dicen. Bip.", "Kai"], ["Una calabaza con libreta.", "Llevo diecinueve sustos. Los dibujé.", "Zara"]]
	var nom := ["Theo", "Ji-woo", "Ravi", "Daniel", "Camila", "Kai", "Zara"]
	var p := 0.0
	for k in l.size():
		var q: Array = l[k]
		var ops := [q[2]]
		var i := k + 1
		while ops.size() < (3 if ay else 4):
			ops.append(nom[i % 7])
			i += 1
		var g := k % ops.size()
		var z = ops[0]
		ops[0] = ops[g]
		ops[g] = z
		var r := await JuegosClub._elige(s, "¿Quién está ahí debajo?", "Las caras no se ven. Las voces sí.", "%s\n\n\"%s\"" % [q[0], q[1]], ops, 2, 0.0, g, "nj_halloween" if k == 2 else "")
		p += 1.0 / 7.0 if r == g else 0.0
		s.ui.suena("aplauso" if r == g else "mal", -20)
	return p

# ================================================================ pelicula: comer solo cuando truena

static func palomitas(s: Semestre, ay := false) -> float:
	var e := {"come": false, "lleno": 0.0, "shh": 0, "aviso": 0.0}
	var ruido := func(t: float) -> float: return clampf(0.5 + 0.62 * sin(t * 0.9) + 0.30 * sin(t * 2.3 + 1.0), 0.0, 1.0)
	var c := Materias._lona(s, "La bolsa más ruidosa del mundo", "Deja el dedo para comer palomitas, pero solo cuando la película haga ruido. En lo callado se oye todo.", func(x: Materias.Lona):
		var r: float = ruido.call(x.t)
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("0d0b10"))
		var p := Rect2(x.size.x * 0.22, x.size.y * 0.16, x.size.x * 0.56, x.size.y * 0.42)
		x.draw_rect(p, Color("1c2430").lerp(Color("d8703a"), r * 0.85))
		x.draw_circle(p.get_center() + Vector2(sin(x.t * 1.3) * 90, 0), 34 + r * 46, Color("0d0b10", 0.75))
		if r > 0.55:
			for i in 9: x.draw_line(p.get_center() + Vector2.from_angle(i * 0.7 + x.t) * 90, p.get_center() + Vector2.from_angle(i * 0.7 + x.t) * (120 + r * 60), Color("ffe0a0", 0.7), 5, true)
		for f in 2:
			for i in 11:
				var q := Vector2(x.size.x * (0.05 + i * 0.09 + f * 0.04), x.size.y * (0.74 + f * 0.12))
				x.draw_circle(q, 24, Color("1f1a22").lightened(0.05 * f + r * 0.06))
				if e.aviso > 0.0 and f == 0 and i % 3 == 1:
					x.draw_circle(q + Vector2(-8, -2), 4, Color.WHITE)
					x.draw_circle(q + Vector2(8, -2), 4, Color.WHITE)
		x.draw_rect(Rect2(x.size.x * 0.05, x.size.y * 0.64, x.size.x * 0.9, 12), Color(1, 1, 1, 0.1))
		x.draw_rect(Rect2(x.size.x * 0.05, x.size.y * 0.64, x.size.x * 0.9 * r, 12), Color("3f9d5e") if r > 0.55 else Color("d8412f"))
		x.txt(Vector2(x.size.x * 0.12, x.size.y * 0.40), "Bolsa %d%%" % int((1.0 - e.lleno) * 100), 26)
		if e.aviso > 0.0: x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.38), "¡Shhh!", 60, Color("ffd0c0")))
	c.toca = func(_p): e.come = true
	c.suelta = func(_p): e.come = false
	var foto := false
	while c.t < 34.0 and e.lleno < 1.0:
		await s.get_tree().process_frame
		var dt := s.get_process_delta_time()
		var r: float = ruido.call(c.t)
		if s.auto:
			e.come = (r > 0.62 and ruido.call(c.t + 0.15) > 0.6) if JuegosAno.piloto() == "bien" else JuegosAno.piloto() == "mal"
			if not foto and c.t > 5.0 and e.come:
				foto = true
				await s._foto("nj_pelicula")
		e.aviso -= dt
		if e.come:
			e.lleno = minf(1.0, e.lleno + dt * 0.085)
			if r < (0.38 if ay else 0.5) and e.aviso <= 0.0:
				e.shh += 1
				e.aviso = 1.3
				s.ui.suena("mal", -14)
	c.queue_free()
	return clampf(e.lleno * 1.25 - e.shh * 0.16, 0.0, 1.0)

# ================================================================ concierto: no aplaudas todavia

static func aplauso(s: Semestre, ay := false) -> float:
	# [segundo, que pasa]: 0 toca, 1 silencio con brazos arriba, 2 baja los brazos y se voltea
	var plan := [[0.0, 0], [7.0, 1], [9.4, 0], [15.5, 1], [18.6, 0], [22.0, 1], [23.3, 0], [28.5, 1], [31.0, 2]]
	var e := {"toco": -1.0, "malos": 0}
	var que := func(t: float) -> int:
		var r := 0
		for q in plan:
			if t >= q[0]: r = q[1]
		return r
	var c := Materias._lona(s, "No aplaudas todavía", "Hay silencios que no son el final. Aplaude cuando el director baje los brazos y se voltee.", func(x: Materias.Lona):
		var k: int = que.call(x.t)
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("2a1a12"))
		for i in 12: x.draw_rect(Rect2(x.size.x * i / 12.0, 0, 4, x.size.y * 0.7), Color("3a251a"))
		x.draw_colored_polygon(PackedVector2Array([Vector2(x.size.x * 0.12, x.size.y * 0.70), Vector2(x.size.x * 0.88, x.size.y * 0.70), Vector2(x.size.x * 0.80, x.size.y * 0.44), Vector2(x.size.x * 0.20, x.size.y * 0.44)]), Color("8a5a34"))
		for i in 14:
			var a := PI + PI * (i + 0.5) / 14.0
			var p := Vector2(x.size.x * 0.5, x.size.y * 0.70) + Vector2(cos(a) * x.size.x * 0.30, sin(a) * x.size.y * 0.20)
			x.draw_circle(p, 15, Color("1a1514"))
			x.draw_circle(p + Vector2(0, -19), 10, [Color("c99a78"), Color("5a3a28"), Color("e0b898")][i % 3])
			var m := sin(x.t * 6.0) * 15.0 if k == 0 else 0.0
			x.draw_line(p + Vector2(-18 + m, -8), p + Vector2(20 + m, 4), Color("e8dcc0"), 2, true)
		var d := Vector2(x.size.x * 0.5, x.size.y * 0.76)
		x.draw_rect(Rect2(d.x - 24, d.y - 44, 48, 96), Color("0f0d0d"))
		x.draw_circle(d + Vector2(0, -62), 21, Color("d8ab86") if k == 2 else Color("3a2a20"))
		if k == 2:
			for z in [-7.0, 7.0]: x.draw_circle(d + Vector2(z, -64), 3, Color("1b1410"))
		var u := sin(x.t * 3.0) * 26.0 if k == 0 else 0.0
		for z in [-1.0, 1.0]: x.draw_line(d + Vector2(z * 22, -34), d + Vector2(z * (66 if k < 2 else 30), (-86 + u * z) if k < 2 else 26), Color("0f0d0d"), 12, true)
		if k == 0:
			for i in 7: x.txt(Vector2(fposmod(i * 190.0 + x.t * 60.0, x.size.x), x.size.y * (0.30 + 0.07 * sin(x.t * 2.0 + i))), "♪", 34, Color("ffd98a", 0.7), 60)
		if ay and k == 1: x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.30), "(silencio... pero sigue con los brazos arriba)", 22, Color("ffe3a8"), 700))
	var da := func() -> void:
		if que.call(c.t) == 2:
			if e.toco < 0.0: e.toco = c.t
			s.ui.suena("aplauso", -4)
		else:
			e.malos += 1
			s.ui.suena("mal", -10)
			s.ui.nota("Aplaudiste solo. Clap. Clap.")
	Materias._boton(s, c, "Aplaudir", 0.88, 0.82, da, 200.0)
	s.d.son.musica("musica_final", -10.0)
	var foto := false
	var ult := 0
	while c.t < 35.0 and e.toco < 0.0:
		await s.get_tree().process_frame
		var k: int = que.call(c.t)
		# en los silencios la musica se calla de verdad
		if s.d.son._mus: s.d.son._mus.stream_paused = k > 0
		if s.auto:
			if not foto and k == 1:
				foto = true
				await s._foto("nj_concierto")
			if JuegosAno.piloto() == "bien" and k == 2: da.call()
			elif JuegosAno.piloto() == "mal" and k == 1 and ult != 1: da.call()
		ult = k
	if s.d.son._mus: s.d.son._mus.stream_paused = false
	s.d.son.musica("")
	await s.get_tree().create_timer(0.1 if s.auto else 1.2).timeout
	c.queue_free()
	return clampf((1.0 if e.toco > 0.0 else 0.3) - e.malos * 0.28, 0.0, 1.0)

static func piloto(s: Semestre) -> void:
	for x in LISTA:
		if not OS.get_environment("NOCHES") in ["1", x[0]]:
			continue
		s.v.dia = x[2]
		s.v.erase("hoy")
		s.campus.amanecer()
		s.historia.limpiar()
		poner(s)
		if _uso.is_empty(): print("SIN NOCHE ", x[0])
		await vive(s, x[0])
	print("NOCHES FIN ", Datos.get_dict(s.v, "noches"))
