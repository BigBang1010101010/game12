extends RefCounted
class_name JuegosSec
## Un juego chico para cada historia secundaria. Devuelven 0..1.

static func jugar(s: Semestre, id: String, ay := false) -> float:
	var r: float = clampf(await Callable(JuegosSec, id).call(s, ay), 0.0, 1.0)
	if s.auto:
		print("SEC ", id, " ", JuegosAno.piloto(), " = ", snappedf(r, 0.01))
	return r

static func _b() -> bool:
	return JuegosAno.piloto() == "bien"

static func _nada() -> bool:
	return JuegosAno.piloto() == "nada"

static func _fr(s: Semestre) -> Signal:
	return s.get_tree().process_frame

# ---------------------------------------------------------------- Zara: sostener la mentira de otra persona

static func zara(s: Semestre, ay := false) -> float:
	var l := [["La torre da al río.", "¿Y qué ves desde la ventana?", ["El río", "La plaza", "Las montañas"]], ["Desayuna a las siete.", "¿A qué hora desayuna?", ["A las siete", "No desayuna", "A las diez"]],
		["Su compañera se llama Ruth y toca el arpa.", "¿Cómo está su compañera, la del violín?", ["¿Ruth? Toca el arpa", "Muy bien, practica diario", "No tiene compañera"]], ["Ya no toma café.", "¿Le invito un café?", ["Ya no toma", "Le encanta", "Tres, por favor"]], ["El gato es del vecino.", "¿Y el gato de ustedes?", ["Es del vecino", "Está gordo", "¿Cuál gato?"]]]
	await JuegosClub._elige(s, "Lo que Zara le contó", "Léelo con calma. Su mamá va a preguntar de todo.", "\n".join(l.map(func(q): return "· " + q[0])), ["Ya me lo sé"], 1, 0.0, 0, "sec_zara")
	var p := 0.0
	for k in [2, 0, 4, 1, 3]:
		var q: Array = l[k]
		var ver := [0, 1, 2]
		if k % 2 == 0: ver = [1, 2, 0]
		var i := await JuegosClub._elige(s, "La mamá pregunta, muy seria", "Contesta igual que Zara. Rápido, que se nota.", "\"%s\"" % q[1], ver.map(func(z): return q[2][z]), 1, 16.0 if ay else 9.0, ver.find(0))
		p += 0.2 if i >= 0 and ver[i] == 0 else 0.0
	return p

# ---------------------------------------------------------------- Eleanor: la sopa se arregla probando

static func eleanor(s: Semestre, ay := false) -> float:
	var n := ["Sal", "Cebolla", "Agua"]
	var meta := [2, 4, 3]
	var v := [0, 0, 0]
	var dicho := "Está cruda. Es agua con intenciones."
	for t in 7 if ay else 5:
		var ya := [false]
		var vb := s._velo()
		s._texto(vb, "La sopa", 28)
		s._texto(vb, "Cambia lo que quieras y pruébala. Lo que dice Eleanor es la pista. Cucharada %d de %d." % [t + 1, 7 if ay else 5], 17, Color("ffe3a8"))
		s._texto(vb, "\"%s\"" % dicho, 24)
		var ls := []
		for i in 3:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 14)
			var e := s.ui.etiqueta("", 24)
			e.custom_minimum_size.x = 420
			var pinta := func(): e.text = "%s   %s%s" % [n[i], "● ".repeat(v[i]), "○ ".repeat(5 - v[i])]
			h.add_child(s.ui.boton("  −  ", func(): v[i] = maxi(0, v[i] - 1); pinta.call(), 26))
			h.add_child(e)
			h.add_child(s.ui.boton("  +  ", func(): v[i] = mini(5, v[i] + 1); pinta.call(), 26))
			pinta.call()
			vb.add_child(h)
			ls.append(pinta)
		vb.add_child(s.ui.boton("Probar", func(): ya[0] = true, 22))
		if s.auto:
			if _b(): v = [2, 4, 3] if t > 1 else [3, 3, 3]
			elif not _nada(): v = [5, 0, 0]
			for z in ls: z.call()
			if t == 1:
				await s.get_tree().create_timer(0.2).timeout
				await s._foto("sec_eleanor")
			ya[0] = true
		while not ya[0]:
			await _fr(s)
		s._cerrar()
		var f := []
		for i in 3:
			var x: int = v[i] - meta[i]
			if x != 0: f.append([["Le falta sal. Le falta %s." % ("mucha" if x < -1 else "tantita"), "Está salada. %s." % ("Como el mar" if x > 1 else "Tantito")], ["No huele a nadie. Más cebolla.", "Es una cebolla con agua."], ["Está espesa. Se para sola la cuchara.", "Está aguada."]][i][0 if x < 0 else 1])
		if f.is_empty():
			return 1.0 - maxf(0.0, t - 3) * 0.1
		dicho = " ".join(f.slice(0, 2))
	var d := 0
	for i in 3: d += absi(v[i] - meta[i])
	return 0.7 - d * 0.12

# ---------------------------------------------------------------- Daniel: traerlo sin que sospeche

static func daniel(s: Semestre, ay := false) -> float:
	var sos := 2
	var l := [["¿A dónde vamos?", [["A ver una cosa. No te va a gustar.", -1], ["¡A NINGÚN LADO!", 3], ["A una sorpresa.", 4]]], ["¿Por qué caminas tan rápido?", [["Tengo frío. Mira, me tiemblan las manos.", 0], ["Porque ya nos están esp... porque sí.", 3], ["Tú caminas lento.", 0]]],
		["Huele a pastel.", [["¿Pastel? ¿Cuál pastel? No hay pastel.", 4], ["Es la cafetería. Siempre se les quema algo los jueves.", -1], ["Sí, qué rico.", 2]]], ["Oye, ¿tú sabes qué día es hoy?", [["Tu cump... jueves.", 4], ["No. ¿Por qué? ¿Qué día es?", 1], ["El día que me ayudas a mover un sillón.", -1]]],
		["¿Por qué está apagada la luz?", [["Se fundió. Entra tú primero, yo le tengo miedo.", -1], ["Para que no veas.", 5], ["Shhh.", 3]]]]
	for k in l.size():
		var q: Array = l[k]
		var orden := [0, 1, 2] if k % 2 == 0 else [2, 0, 1]
		var mejor := 0
		for i in 3: if q[1][orden[i]][1] < q[1][orden[mejor]][1]: mejor = i
		var i := await JuegosClub._elige(s, "Tráelo sin que sospeche", "Daniel sospecha:  %s%s" % ["■ ".repeat(clampi(sos, 0, 8)), "□ ".repeat(8 - clampi(sos, 0, 8))], "\"%s\"" % q[0], orden.map(func(z): return q[1][z][0]), 1, 0.0 if ay else 14.0, mejor, "sec_daniel" if k == 1 else "")
		sos += q[1][orden[i]][1] if i >= 0 else 2
		if sos >= 8: break
	return 1.0 if sos <= 3 else clampf(1.0 - (sos - 3) * 0.17, 0.0, 1.0)

# ---------------------------------------------------------------- Theo: regatear, o sea callarse

static func theo(s: Semestre, ay := false) -> float:
	var of := 150
	var pac := 5
	var dicho := "Ciento cincuenta. Es muy buen precio, amigo. Por ser tú."
	var senas := ["Ya guardó el dinero en la bolsa. Un paso más y se va.", "Mira el reloj de la plaza. No el tuyo.", "Se acomoda los lentes. Todavía le interesa.", "Golpea el suelo con el pie, despacito.", "Sonríe con todos los dientes.", "Sonríe con todos los dientes."]
	var calla := 0
	for t in 8:
		var i := await JuegosClub._elige(s, "Ofrece $%d" % of, "Fíjate en lo que hace, no en lo que dice. Si pides de más, se va.", "%s\n\n%s" % [dicho, senas[clampi(pac, 0, 5)]], ["Pedir treinta más", "Quedarte callado", "Trato hecho"], 3, 0.0, 1 if calla < 2 else (0 if pac > 1 and of < 240 else 2), "sec_theo" if t == 1 else "")
		if s.auto and not _b(): i = 0 if not _nada() else 2
		if i == 2: break
		if i == 1:
			calla += 1
			if calla <= 2:
				of += 25
				dicho = ["\"Bueno... ciento setenta y cinco.\"", "\"¿No dices nada? Está bien. Doscientos. Eres dur%s.\"" % Partida.texto("<o|a>")][calla - 1]
			else:
				pac -= 1
				dicho = "\"Yo también sé quedarme callado, eh.\""
		else:
			pac -= 2
			if pac <= 0:
				of = 150 if pac > -2 else 120
				dicho = ""
				if not s.auto: await s._aviso("Se dio la vuelta", "Tuviste que correr detrás de él. Volvió a su primer precio, o algo peor.")
				break
			of = mini(240, of + 20)
			dicho = "\"%d, y porque me caíste bien.\"" % of
	return clampf((of - 130) / 110.0, 0.0, 1.0)

# ---------------------------------------------------------------- Camila: de cuatro a treinta y dos

static func camila(s: Semestre, ay := false) -> float:
	var p := 0.0
	for q in [["Arroz", 0.75, "tazas", 6.0], ["Caldo", 1.5, "tazas", 12.0], ["Sal", 0.5, "cucharadas", 4.0]]:
		var v := [0.0]
		var ya := [false]
		var c := Materias._lona(s, "De cuatro a treinta y dos", "La receta es para 4 personas y son 32. Echa lo justo. No se puede sacar.", func(x: Materias.Lona):
			x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("c9803f"))
			x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.25), "Para 4:  %s %s de %s" % [_frac(q[1]), q[2] if q[1] > 1.0 else "de " + q[2].trim_suffix("s"), q[0].to_lower()], 30, Color("2a1d16"), 900)
			if ay: x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.31), "32 es 8 veces 4", 22, Color("2a1d16"))
			var r := Rect2(x.size.x * 0.36, x.size.y * 0.36, x.size.x * 0.28, x.size.y * 0.36)
			x.draw_style_box(Interfaz.caja(Color("4a4a52"), 24), r)
			var k := clampf(v[0] / (q[3] * 1.35), 0.0, 1.0)
			x.draw_rect(Rect2(r.position.x + 14, r.end.y - 12 - (r.size.y - 26) * k, r.size.x - 28, (r.size.y - 26) * k), Color("f4ecd8") if q[0] != "Caldo" else Color("d8a13a"))
			x.txt(r.get_center() + Vector2(0, 12), _frac(v[0]) if v[0] > 0 else "vacía", 40, Color("a51c30")))
		var med := [2.0, 1.0, 0.5]
		for i in 3: Materias._boton(s, c, "+ " + _frac(med[i]), 0.2 + i * 0.17, 0.80, func(): v[0] += med[i], 170.0)
		Materias._boton(s, c, "Así", 0.8, 0.80, func(): ya[0] = true, 170.0)
		if s.auto:
			if not _nada(): v[0] = q[3] if _b() else q[1] * 4.0
			if q[0] == "Arroz":
				await s.get_tree().create_timer(0.2).timeout
				await s._foto("sec_camila")
			ya[0] = true
		while not ya[0]:
			await _fr(s)
		c.queue_free()
		var e: float = absf(v[0] - q[3]) / q[3]
		p += 1.0 / 3.0 if e < 0.01 else (0.15 if e < 0.15 else 0.0)
	return p

static func _frac(x: float) -> String:
	var e := int(x)
	var f := x - e
	var t := "½" if is_equal_approx(f, 0.5) else ("¾" if is_equal_approx(f, 0.75) else "")
	return (str(e) if e > 0 else "") + t if t != "" or e > 0 else "0"

# ---------------------------------------------------------------- Mateo: la pizza de aire

static func mateo(s: Semestre, ay := false) -> float:
	var p := 0.0
	for q in [[8, "la mitad", 4], [12, "tres cuartos", 9], [9, "dos tercios", 6]]:
		var on := []
		var ya := [false]
		var c := Materias._lona(s, "La pizza de aire", "Toca los pedazos hasta que Lupita tenga lo que pide.", func(x: Materias.Lona):
			x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("2f6f68"))
			var ce := Vector2(x.size.x * 0.4, x.size.y * 0.57)
			var r := x.size.y * 0.33
			x.draw_circle(ce, r + 14, Color("d8cdb8"))
			for i in q[0]:
				var a0: float = TAU * i / q[0] - PI / 2 + 0.02
				var a1: float = TAU * (i + 1) / q[0] - PI / 2 - 0.02
				var pol := PackedVector2Array([ce + Vector2.from_angle((a0 + a1) / 2) * (10 if not i in on else 26)])
				var o: Vector2 = Vector2.from_angle((a0 + a1) / 2) * (0 if not i in on else 18)
				for k in 9: pol.append(ce + o + Vector2.from_angle(lerpf(a0, a1, k / 8.0)) * r)
				x.draw_colored_polygon(pol, Color("e0a93f") if i in on else Color("9a8a6a"))
				if i in on:
					for k in 3: x.draw_circle(ce + o + Vector2.from_angle(lerpf(a0, a1, 0.3 + 0.2 * k)) * r * (0.5 + 0.17 * k), 9, Color("b8342a"))
			x.txt(Vector2(x.size.x * 0.76, x.size.y * 0.42), "\"Quiero %s.\"" % q[1], 34)
			x.txt(Vector2(x.size.x * 0.76, x.size.y * 0.50), "Tiene %d de %d" % [on.size(), q[0]], 24)
			if ay: x.txt(Vector2(x.size.x * 0.76, x.size.y * 0.56), {"la mitad": "Parte en 2 montones, dale 1", "tres cuartos": "Parte en 4 montones, dale 3", "dos tercios": "Parte en 3 montones, dale 2"}[q[1]], 20, Color("ffe3a8"), 460))
		c.toca = func(z: Vector2):
			var d := z - Vector2(c.size.x * 0.4, c.size.y * 0.57)
			if d.length() < c.size.y * 0.38:
				var i := int(fposmod(d.angle() + PI / 2, TAU) / TAU * q[0])
				if i in on: on.erase(i)
				else: on.append(i)
				s.ui.suena("toque", -12)
		Materias._boton(s, c, "¿Así?", 0.76, 0.72, func(): ya[0] = true)
		if s.auto:
			if not _nada(): on.append_array(range(q[2] if _b() else 1))
			if q[0] == 12:
				await s.get_tree().create_timer(0.2).timeout
				await s._foto("sec_mateo")
			ya[0] = true
		while not ya[0]:
			await _fr(s)
		p += 1.0 / 3.0 if on.size() == q[2] else 0.0
		c.queue_free()
	return p

# ---------------------------------------------------------------- Ji-woo: doce palabras

static func jiwoo(s: Semestre, ay := false) -> float:
	var l := [["¿De qué trata tu trabajo?", [["De peces.", 2, 1], ["Es un tema muy interesante.", 5, 0], ["Se avisan del peligro sin hacer ruido.", 7, 1], ["Lo escogí en septiembre, un martes.", 6, 0], ["Gracias por preguntar.", 3, 0]]],
		["¿Cómo se avisan?", [["Uno voltea.", 2, 1], ["Los demás lo sienten en la piel.", 7, 1], ["Hay muchos estudios sobre eso.", 5, 0], ["Los peces viven en el agua.", 6, 0]]],
		["¿Y eso a quién le importa?", [["A mí.", 2, 1], ["A cualquiera que no sepa gritar.", 6, 1], ["Buena pregunta.", 2, 0], ["Hay una bibliografía al final del documento.", 7, 0], ["No sé.", 2, 0]]]]
	var p := 0.0
	for q in l:
		var sel := []
		var ya := [false]
		var vb := s._velo()
		s._texto(vb, "Doce palabras", 28)
		s._texto(vb, "Escoge qué dice. Tiene que contestar la pregunta sin pasarse de doce palabras.", 17, Color("ffe3a8"))
		s._texto(vb, q[0], 25)
		var cu := s.ui.etiqueta("", 22, Interfaz.LATON)
		vb.add_child(cu)
		var suma := func() -> int: return sel.reduce(func(a, i): return a + q[1][i][1], 0)
		var bs := []
		var pinta := func() -> void:
			var t: int = suma.call()
			cu.text = "%d de 12   %s%s" % [t, "| ".repeat(mini(t, 12)), "· ".repeat(maxi(0, 12 - t))]
			for i in bs.size():
				for e in ["normal", "hover", "pressed"]: bs[i].add_theme_stylebox_override(e, Interfaz.caja(Color("4b3a1c") if i in sel else Color("2b211c"), 8, Interfaz.LATON if i in sel else Color(1, 1, 1, 0.15), 1, 10))
		for i in q[1].size():
			var b := s.ui.boton("%s   (%d)" % [q[1][i][0], q[1][i][1]], func():
				if i in sel: sel.erase(i)
				elif suma.call() + q[1][i][1] <= 12: sel.append(i)
				else: s.ui.suena("mal", -16)
				pinta.call(), 19)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(820, 54)
			vb.add_child(b)
			bs.append(b)
		pinta.call()
		vb.add_child(s.ui.boton("Decirlo", func(): ya[0] = true, 21))
		if s.auto:
			if not _nada():
				for i in q[1].size():
					if (q[1][i][2] == 1) == _b() and suma.call() + q[1][i][1] <= 12: sel.append(i)
			pinta.call()
			if q == l[0]:
				await s.get_tree().create_timer(0.2).timeout
				await s._foto("sec_jiwoo")
			ya[0] = true
		while not ya[0]:
			await _fr(s)
		s._cerrar()
		var bien: int = q[1].filter(func(z): return z[2] == 1).size()
		var ok := sel.filter(func(i): return q[1][i][2] == 1).size()
		p += float(ok) / bien / 3.0 - 0.06 * (sel.size() - ok)
	return p

# ---------------------------------------------------------------- Kai: caminar, y que llueva

static func kai(s: Semestre, ay := false) -> float:
	var e := {"x": 0.0, "anda": false, "quieto": 0.0, "luz": 0.0, "fin": false}
	var c := Materias._lona(s, "Le falta objetivo", "", func(x: Materias.Lona):
		var luz: float = e.luz
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("10141c").lerp(Color("1d2230"), luz))
		var W := x.size.x
		var H := x.size.y
		for k in 9:
			var bx := fposmod(k * 210.0 - e.x * 60.0, 1890.0) - 200.0
			var bh: float = [0.42, 0.55, 0.36, 0.60, 0.47][k % 5] * H
			x.draw_rect(Rect2(bx, H * 0.82 - bh, 176, bh), Color("171c27"))
			for i in 12:
				var pr := k == int(floorf(e.x * 60.0 + W * 0.5 + 200.0) / 210.0) % 9 and i == 6
				x.draw_rect(Rect2(bx + 22 + (i % 3) * 50, H * 0.82 - bh + 24 + floorf(i / 3.0) * 52, 26, 32), Color("ffcf70", luz) if pr and luz > 0.0 else Color("0c1018"))
		x.draw_rect(Rect2(0, H * 0.82, W, H), Color("0b0e14"))
		for i in 90:
			var p := Vector2(fposmod(i * 97.3 - x.t * 90.0 - e.x * 60.0, W), fposmod(i * 53.1 + x.t * 620.0, H * 0.86))
			x.draw_line(p, p + Vector2(-3, 15), Color(0.6, 0.7, 0.85, 0.35), 1.5)
		var m := sin(x.t * 9.0) * 9.0 if e.anda else 0.0
		var q := Vector2(W * 0.5, H * 0.82)
		x.draw_line(q + Vector2(0, -34), q + Vector2(m, 0), Color("c8cedb"), 5, true)
		x.draw_line(q + Vector2(0, -34), q + Vector2(-m, 0), Color("c8cedb"), 5, true)
		x.draw_line(q + Vector2(0, -66), q + Vector2(0, -32), Color("c8cedb"), 9, true)
		x.draw_circle(q + Vector2(0, -78), 11, Color("c8cedb"))
		if ay and luz <= 0.0: x.txt(Vector2(W * 0.5, H * 0.94), "(a veces no hay que hacer nada)", 20, Color("6d7890")))
	c.toca = func(_p): e.anda = true
	c.suelta = func(_p): e.anda = false
	Materias._boton(s, c, "Dejar de jugar", 0.86, 0.88, func(): e.fin = true, 210.0)
	var foto := false
	while not e.fin and c.t < 70.0:
		await _fr(s)
		var dt := s.get_process_delta_time()
		if s.auto:
			e.anda = not _b() and not _nada() or c.t < 2.0
			if not _b() and c.t > 8.0 and not _nada(): e.fin = true
		if e.anda:
			e.x += dt * 2.4
			e.quieto = 0.0
		elif e.x > 1.5: e.quieto += dt
		# quedarse quieto es la unica forma de que pase algo
		if e.quieto > (4.0 if ay else 7.0): e.luz = minf(1.0, e.luz + dt * 0.4)
		if s.auto and not foto and e.luz > 0.7:
			foto = true
			await s._foto("sec_kai")
		if e.luz >= 1.0:
			await s.get_tree().create_timer(0.2 if s.auto else 2.6).timeout
			break
	c.queue_free()
	return 1.0 if e.luz >= 1.0 else 0.3

# ---------------------------------------------------------------- Grace: a quien venderselo

static func grace(s: Semestre, _ay := false) -> float:
	var g := [["El del saco blanco", "\"Siempre he amado el mar. Es mi pasión. Dígame, ¿el nombre se puede pintar en dorado?\"", {"¿Qué le va a hacer primero?": "\"Una fiesta. Con luces. El barco puede estar en tierra, ¿verdad?\"", "¿Ha remado o navegado?": "\"He visto muchísimas películas.\""}],
		["La de las manos manchadas", "\"No tengo todo el dinero. Tengo la mitad y sé lijar.\"", {"¿Qué le va a hacer primero?": "\"Tocarlo. A ver dónde está podrido. ¿Ya lo tocó usted?\"", "¿Ha remado o navegado?": "\"No. Arreglo los de otros. Nunca he subido a uno mío.\""}],
		["Los dos hermanos", "\"Lo queremos partir. Digo, compartir. Digo, él lo quiere partir.\"", {"¿Qué le va a hacer primero?": "\"Venderle el motor\", dice uno. \"No tiene motor\", dice el otro.", "¿Ha remado o navegado?": "\"Una vez. Por eso ya no nos hablamos.\""}]]
	for k in 3:
		var i := await JuegosClub._elige(s, g[k][0], "Puedes hacerle una sola pregunta.", g[k][1], g[k][2].keys(), 1, 0.0, 0, "sec_grace" if k == 1 else "")
		if not s.auto: await s._aviso(g[k][0], g[k][2].values()[i])
	var r := await JuegosClub._elige(s, "¿A quién?", "Grace no te va a decir qué piensa. Te está mirando a ti.", "", g.map(func(z): return z[0]), 1, 0.0, 1)
	return [0.2, 1.0, 0.2][r]

# ---------------------------------------------------------------- Walter: escribir parejo

static func walter(s: Semestre, ay := false) -> float:
	# el trazo de "Nora", en unidades de renglon
	var tr := [[Vector2(0, 1), Vector2(0.05, 0), Vector2(0.6, 1), Vector2(0.65, 0)], [Vector2(1.25, 0.5), Vector2(1.05, 0.62), Vector2(1.0, 0.8), Vector2(1.12, 0.98), Vector2(1.3, 1.0), Vector2(1.45, 0.86), Vector2(1.45, 0.66), Vector2(1.25, 0.5)],
		[Vector2(1.75, 1), Vector2(1.75, 0.52), Vector2(1.76, 0.72), Vector2(1.88, 0.56), Vector2(2.06, 0.54)], [Vector2(2.7, 0.56), Vector2(2.45, 0.54), Vector2(2.3, 0.72), Vector2(2.36, 0.94), Vector2(2.54, 1.0), Vector2(2.7, 0.84), Vector2(2.72, 0.54), Vector2(2.74, 0.9), Vector2(2.86, 1.0)]]
	var e := {"k": 0, "av": 0.0, "tinta": [], "err": 0.0, "n": 0, "on": false, "p": Vector2.ZERO}
	var pos := func(x: Control, q: Vector2) -> Vector2: return Vector2(x.size.x * 0.17 + q.x * x.size.x * 0.23, x.size.y * 0.30 + q.y * x.size.y * 0.42)
	var lar := func(l: Array) -> float:
		var t := 0.0
		for i in range(1, l.size()): t += l[i - 1].distance_to(l[i])
		return t
	var pto := func(l: Array, d: float) -> Vector2:
		for i in range(1, l.size()):
			var g: float = l[i - 1].distance_to(l[i])
			if d <= g: return l[i - 1].lerp(l[i], d / g)
			d -= g
		return l.back()
	var c := Materias._lona(s, "Una palabra, despacio", "A Walter le tiembla la mano. Lleva el dedo sobre la línea, despacio. Si te sales, se nota.", func(x: Materias.Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("6b4a32"))
		x.draw_rect(Rect2(x.size.x * 0.10, x.size.y * 0.17, x.size.x * 0.80, x.size.y * 0.74), Color("f3ead6"))
		for i in 4: x.draw_line(Vector2(x.size.x * 0.12, x.size.y * (0.30 + i * 0.14)), Vector2(x.size.x * 0.88, x.size.y * (0.30 + i * 0.14)), Color("b9c6d8"), 2)
		for k in tr.size():
			for i in range(1, tr[k].size()): x.draw_line(pos.call(x, tr[k][i - 1]), pos.call(x, tr[k][i]), Color("cbbfa6") if k != e.k else Color("d8a13a"), 9, true)
		for q in e.tinta:
			if q.size() > 1: x.draw_polyline(q, Color("1f2f5a"), 6, true)
		if e.k < tr.size():
			var g: Vector2 = pos.call(x, pto.call(tr[e.k], e.av))
			x.draw_arc(g, 24, 0, TAU, 30, Color("a51c30"), 4, true)
		)
	var mueve := func(p: Vector2) -> void:
		if not e.on or e.k >= tr.size(): return
		var z := Vector2(sin(c.t * 7.0), cos(c.t * 5.3)) * (4.0 if ay else 9.0)
		e.p = p + z
		var l: Array = tr[e.k]
		var mejor: float = e.av
		var dm := 1e9
		for i in 9:
			var a: float = minf(e.av + i * 0.03, lar.call(l))
			var d: float = pos.call(c, pto.call(l, a)).distance_to(p)
			if d < dm:
				dm = d
				mejor = a
		e.tinta.back().append(e.p)
		e.err += clampf(dm / 46.0, 0.0, 1.0)
		e.n += 1
		if dm < 90.0: e.av = mejor
		if e.av >= lar.call(l) - 0.02:
			e.k += 1
			e.av = 0.0
			e.on = false
	c.toca = func(p: Vector2):
		if e.k < tr.size() and p.distance_to(pos.call(c, pto.call(tr[e.k], e.av))) < 80.0:
			e.on = true
			e.tinta.append(PackedVector2Array())
			mueve.call(p)
	c.arrastra = mueve
	c.suelta = func(_p): e.on = false
	var foto := false
	while e.k < tr.size() and c.t < 90.0:
		await _fr(s)
		if s.auto:
			if _nada(): break
			var g: Vector2 = pos.call(c, pto.call(tr[e.k], e.av + 0.05))
			if not e.on: c.toca.call(pos.call(c, pto.call(tr[e.k], e.av)))
			else: mueve.call(g + (Vector2.ZERO if _b() else Vector2(0, 52)))
			if not foto and e.k == 2:
				foto = true
				await s._foto("sec_walter")
	await s.get_tree().create_timer(0.1 if s.auto else 0.9).timeout
	c.queue_free()
	return (float(e.k) / tr.size()) * clampf(1.25 - e.err / maxf(1.0, e.n), 0.0, 1.0)

# ---------------------------------------------------------------- Rosario: dar el cambio

static func rosario(s: Semestre, ay := false) -> float:
	var cl := [["Uno de verde", 2.25, 5.0], ["Dos y un atole", 6.5, 10.0], ["Uno, rapidito", 2.25, 3.0], ["Tres para llevar", 6.75, 20.0], ["Dos rojos", 4.5, 5.0], ["Atole nada más", 2.0, 10.0]]
	var mon := [5.0, 1.0, 0.5, 0.25]
	var bien := 0
	for k in cl.size():
		var q: Array = cl[k]
		var v := [0.0]
		var ya := [false]
		var lim := 24.0 if ay else 14.0
		var c := Materias._lona(s, "Dar el cambio", "Toca las monedas hasta juntar el cambio. El camión no espera.", func(x: Materias.Lona):
			x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("232a3d"))
			x.draw_rect(Rect2(0, x.size.y * 0.66, x.size.x, x.size.y), Color("5a4030"))
			for i in 5: x.draw_circle(Vector2(x.size.x * 0.17 + sin(x.t * 1.4 + i) * 16, x.size.y * 0.42 - fposmod(x.t * 34 + i * 34, 170)), 26, Color(1, 1, 1, 0.09))
			x.draw_style_box(Interfaz.caja(Color("8d959e"), 18), Rect2(x.size.x * 0.08, x.size.y * 0.42, x.size.x * 0.18, x.size.y * 0.28))
			var ce := Vector2(x.size.x * 0.46, x.size.y * 0.40)
			x.draw_circle(ce, 40, [Color("8a5a3c"), Color("d8ab86"), Color("5a3a28")][k % 3])
			x.draw_rect(Rect2(ce.x - 52, ce.y + 38, 104, 150), [Color("3f6f8c"), Color("6a7a3a"), Color("8c3f5a")][k % 3])
			x.txt(Vector2(x.size.x * 0.73, x.size.y * 0.30), "\"%s.\"" % q[0], 28)
			x.txt(Vector2(x.size.x * 0.73, x.size.y * 0.38), "Son $%.2f. Te da $%.2f" % [q[1], q[2]], 24, Color("ffe3a8"))
			x.txt(Vector2(x.size.x * 0.73, x.size.y * 0.50), "Llevas $%.2f" % v[0], 34)
			x.draw_rect(Rect2(x.size.x * 0.58, x.size.y * 0.55, x.size.x * 0.30 * clampf(1.0 - x.t / lim, 0.0, 1.0), 9), Interfaz.LATON))
		for i in 4: Materias._boton(s, c, ["$5", "$1", "50¢", "25¢"][i], 0.16 + i * 0.14, 0.78, func():
			v[0] += mon[i]
			s.ui.suena("toque", -8), 140.0)
		Materias._boton(s, c, "Quitar", 0.73, 0.78, func(): v[0] = 0.0, 140.0)
		Materias._boton(s, c, "Darle", 0.88, 0.78, func(): ya[0] = true, 140.0)
		if s.auto:
			if not _nada(): v[0] = q[2] - q[1] if _b() else 1.0
			if k == 3:
				await s.get_tree().create_timer(0.2).timeout
				await s._foto("sec_rosario")
			ya[0] = true
		while not ya[0] and c.t < lim:
			await _fr(s)
		var ok := absf(v[0] - (q[2] - q[1])) < 0.01
		bien += int(ok)
		s.ui.suena("aplauso" if ok else "mal", -20)
		c.queue_free()
	return bien / 6.0

# ---------------------------------------------------------------- Ines: cada cosa a quien es

static func ines(s: Semestre, _ay := false) -> float:
	var o := ["Un guante izquierdo, gris", "Unos lentes gruesos", "Una medalla de corredor, 1987", "Una llave con listón", "Un paraguas roto", "Un guante derecho, gris", "Unos lentes de sol", "Un collar de perro"]
	var p := 0.0
	for q in [["El señor de los pájaros. Les da de comer con la mano derecha. La izquierda la trae guardada.", 0], ["La muchacha que lee con la hoja en la nariz.", 1], ["El profesor que se toca el cuello. Camina como quien antes corría.", 2]]:
		var i := await JuegosClub._elige(s, "¿Qué le das?", "Fíjate bien. Hay cosas parecidas.", q[0], o, 2, 0.0, q[1], "sec_ines" if q[1] == 0 else "")
		p += 1.0 / 3.0 if i == q[1] else 0.0
	return p
