extends Reto
## La guardia: tres enfermeras, ocho pacientes simulados, seis rondas y solo
## cuatro preguntas. El cansancio se ve y hace que las cosas salgan mal.
## Es un ejercicio de organizacion, no un consejo medico.

const RONDAS := 6
var pac := []
var enf := []
var ronda := 1
var preguntas := 4
var elegida := -1
var graves := 0
var descansos := 0
var errores := 0
var aviso := ""
var resolviendo := false
var _b: Button
var _bp: Button
var modo_pregunta := false
var _fin := false
var _brillo := {}

func jugar(dir: Director) -> void:
	tinte_fondo = Color(0.11, 0.16, 0.15, 0.7)
	preparar(dir)
	var j: Dictionary = Mundo.leer_json("res://demo/datos/turno.json")
	for p in j.pacientes:
		var x: Dictionary = p.duplicate()
		x.merge({"hecho": 0.0, "espera": 0, "grave": false, "listo": false, "sabe": false, "quien": -1})
		pac.append(x)
	for n in j.enfermeras:
		enf.append({"n": n, "e": 3, "en": -2, "hizo": ""})
	_b = boton_en(Vector2.ZERO, "Terminar ronda", func(): _ronda(), 240, 26)
	_bp = boton_en(Vector2.ZERO, "Preguntar", func():
		modo_pregunta = not modo_pregunta and preguntas > 0
		elegida = -1, 210, 22)
	await get_tree().process_frame
	await instruye("La guardia", ["Elige una enfermera y luego una cama, o mándala a descansar. Cada ronda cansa.", "Quien se queja más no siempre es quien menos puede esperar. Tienes cuatro preguntas en todo el turno.", "Es una simulación para practicar decisiones. No es consejo médico."])
	await termino
	Partida.v["turno.graves"] = graves
	Partida.v["turno.descansos"] = descansos
	Partida.v["turno.gano"] = 1 if graves == 0 else int(Partida.num("turno.gano"))
	if graves == 0 and errores == 0:
		Partida.v["turno.detalle"] = 1
	cerrar()

func _rect(i: int) -> Rect2:
	var w := (size.x - 80 - 3 * 14) / 4.0
	var h := (size.y - 330) / 2.0
	return Rect2(40 + (i % 4) * (w + 14), 92 + (i / 4) * (h + 14), w, h)

func _rect_e(i: int) -> Rect2:
	return Rect2(40 + i * 262, size.y - 196, 250, 104)

func _rect_d() -> Rect2:
	return Rect2(40 + 3 * 262, size.y - 196, 180, 104)

func _gui_input(ev: InputEvent) -> void:
	if resolviendo or _fin or not ev is InputEventMouseButton or not ev.pressed or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	var p: Vector2 = ev.position
	for i in enf.size():
		if _rect_e(i).has_point(p):
			modo_pregunta = false
			elegida = i if elegida != i else -1
			ui.suena("toque", -10)
			return
	if _rect_d().has_point(p) and elegida >= 0:
		_suelta(elegida)
		enf[elegida].en = -1
		elegida = -1
		ui.suena("papel", -14)
		return
	for i in pac.size():
		var x: Dictionary = pac[i]
		if not _rect(i).has_point(p) or x.llega > ronda or x.listo:
			continue
		if modo_pregunta:
			if not x.sabe:
				x.sabe = true
				preguntas -= 1
				modo_pregunta = false
				ui.suena("papel", -8)
			return
		if elegida >= 0:
			if x.quien >= 0:
				enf[x.quien].en = -2
			_suelta(elegida)
			enf[elegida].en = i
			x.quien = elegida
			elegida = -1
			ui.suena("toque", -6, 0.8)
		elif x.quien >= 0:
			_suelta(x.quien)
		return

func _suelta(i: int) -> void:
	if enf[i].en >= 0:
		pac[enf[i].en].quien = -1
	enf[i].en = -2

func _ronda() -> void:
	if resolviendo or _fin:
		if _fin:
			termino.emit()
		return
	resolviendo = true
	_b.disabled = true
	aviso = ""
	for i in enf.size():
		var e: Dictionary = enf[i]
		e.hizo = ""
		if e.en >= 0:
			var x: Dictionary = pac[e.en]
			_brillo[e.en] = 1.0
			if e.e <= 0:
				errores += 1
				e.hizo = "Tomó la hoja equivocada. Hay que repetir."
				ui.suena("mal", -10)
			elif e.e == 1:
				x.hecho += 0.5
				e.hizo = "Va a medias. Está cansada." if e.n != "Tim" else "Va a medias. Está cansado."
				ui.suena("bip", -16)
			else:
				x.hecho += 1.0
				ui.suena("bip", -12)
			e.e = maxi(0, e.e - 1)
			if x.hecho >= x.pide:
				x.listo = true
				ui.suena("bien", -16)
		else:
			if e.en == -1:
				descansos += 1
			e.e = mini(3, e.e + (2 if e.en == -1 else 1))
			e.hizo = "Comió algo." if e.en == -1 else ""
		await get_tree().create_timer(0.45, false).timeout
	for i in pac.size():
		var x: Dictionary = pac[i]
		if x.llega > ronda or x.listo:
			continue
		if x.quien < 0:
			x.espera += 1
			if x.espera >= x.aguanta and not x.grave:
				x.grave = true
				x.pide += 1
				graves += 1
				aviso = x.n + " esperó de más."
				ui.suena("mal", -8)
	for e in enf:
		if e.en >= 0:
			pac[e.en].quien = -1
		e.en = -2
	ronda += 1
	if ronda > RONDAS or pac.all(func(x): return x.listo):
		_fin = true
		var at := pac.filter(func(x): return x.listo).size()
		aviso = "Fin del turno. %d de 8 atendidos. %s" % [at, "Nadie esperó de más." if graves == 0 else "%d esperaron de más." % graves if graves > 1 else "Uno esperó de más."]
		_b.text = "Entregar el turno"
		for x in pac:
			x.sabe = true
	else:
		for x in pac:
			if x.llega == ronda:
				aviso = (aviso + "  " if aviso != "" else "") + x.n + " acaba de llegar."
	resolviendo = false
	_b.disabled = false

func _process(dt: float) -> void:
	for k in _brillo:
		_brillo[k] = maxf(0, _brillo[k] - dt)
	queue_redraw()

func _parrafo(p: Vector2, t: String, ancho: float, tam: int, c: Color) -> float:
	var y := p.y
	var l := ""
	for w in t.split(" "):
		if ui.serif.get_string_size(l + w, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
			texto(Vector2(p.x, y), l, tam, c)
			y += tam * 1.18
			l = ""
		l += w + " "
	texto(Vector2(p.x, y), l, tam, c)
	return y + tam * 1.18

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1d2a2740"))
	_b.position = Vector2(size.x - 282, size.y - 78)
	_bp.position = Vector2(size.x - 252 - 250 - 20, size.y - 72)
	_bp.text = "Preguntar (%d)" % preguntas if not modo_pregunta else "¿A quién?"
	_bp.disabled = preguntas <= 0 or _fin
	texto(Vector2(40, 60), "La guardia", 36, Color("cfe0d2"))
	texto(Vector2(250, 58), "Ronda %d de %d" % [mini(ronda, RONDAS), RONDAS], 24, Color("9fb8a8"))
	if aviso != "":
		texto(Vector2(440, 58), aviso, 24, Color("f0c890"))
	var rat := get_local_mouse_position()
	for i in pac.size():
		var r := _rect(i)
		var x: Dictionary = pac[i]
		if x.llega > ronda:
			draw_style_box(Interfaz.caja(Color("22332f"), 10, Color("2f4640"), 1), r)
			texto(r.position + Vector2(16, 34), "Cama vacía", 21, Color("56706a"))
			continue
		var falta: int = x.aguanta - x.espera
		var bor := Color("7fa894")
		if x.grave:
			bor = Color("d8573f")
		var fondo := Color("f1ede0") if not x.listo else Color("a9c3b0")
		var act: bool = (elegida >= 0 or modo_pregunta) and not x.listo and r.has_point(rat)
		draw_style_box(Interfaz.caja(fondo, 10, Interfaz.VINO if act else bor, 4 if act else 2), r)
		var tinta := Color("26322e")
		texto(r.position + Vector2(16, 32), x.n, 24, Color("8c1f2f") if x.grave else tinta)
		# el monitor: la linea se agita cuando empeora
		var t := Time.get_ticks_msec() * 0.001
		var pts := PackedVector2Array()
		var am := 4.0 + 3.0 * clampf(x.espera / float(x.aguanta), 0, 1.5) if x.sabe or x.grave else 4.0
		for k in 34:
			var f := fposmod(k / 34.0 * 2.0 - t * 0.5, 1.0)
			pts.append(r.position + Vector2(r.size.x - 108 + k * 2.7, 26 - (am * 2.2 if f > 0.46 and f < 0.5 else -am if f >= 0.5 and f < 0.54 else 0.0)))
		draw_polyline(pts, Color("2f8f6a") if not x.grave else Color("d8573f"), 2, true)
		if x.listo:
			_parrafo(r.position + Vector2(16, 62), "Atendid" + ("a" if i in [3, 6] else "o") + ".", r.size.x - 32, 21, tinta)
		else:
			var y := _parrafo(r.position + Vector2(16, 62), x.q if not x.sabe else x.r, r.size.x - 30, 19, tinta if not x.sabe else Color("7a2231"))
			if x.sabe and not _fin:
				texto(Vector2(r.position.x + 16, y + 4), ("Aguanta %d ronda%s más" % [falta, "" if falta == 1 else "s"]) if not x.grave else "Ya no aguanta", 18, Color("8c1f2f") if falta <= 1 else Color("4a6a5c"))
			# avance de la atencion
			for k in int(x.pide):
				var q := Rect2(r.position + Vector2(16 + k * 34, r.size.y - 22), Vector2(28, 8))
				draw_rect(q, Color("cfc8b4"))
				draw_rect(Rect2(q.position, Vector2(28 * clampf(x.hecho - k, 0, 1), 8)), Color("2f8f6a"))
		if x.quien >= 0:
			var s: String = enf[x.quien].n
			draw_style_box(Interfaz.caja(Color("2f5a4c"), 12, Color.TRANSPARENT, 0, 10), Rect2(r.end - Vector2(104, 36), Vector2(94, 28)))
			texto(r.end - Vector2(57, 16), s, 19, Color.WHITE, true)
		if _brillo.get(i, 0.0) > 0:
			draw_style_box(Interfaz.caja(Color(1, 1, 1, _brillo[i] * 0.4), 10), r)
	for i in enf.size():
		var r := _rect_e(i)
		var e: Dictionary = enf[i]
		draw_style_box(Interfaz.caja(Color("2f5a4c") if elegida == i else Color("29403a"), 10, Interfaz.LATON if elegida == i or r.has_point(rat) else Color("4a6a5f"), 2), r)
		# cara sencilla que muestra el cansancio
		var c := r.position + Vector2(38, 44)
		draw_circle(c, 23, [Color("d9a77c"), Color("f0cfae"), Color("7c4f36")][i], true, -1, true)
		draw_arc(c, 22, PI * 1.02, TAU * 0.99, 18, [Color("3a2418"), Color("b07a3c"), Color("1d1512")][i], 9, true)
		for s in [-1, 1]:
			if e.e <= 1:
				draw_line(c + Vector2(s * 8 - 4, 2), c + Vector2(s * 8 + 4, 2), Color("2a1d18"), 2, true)
				draw_arc(c + Vector2(s * 8, 5), 5, 0.3, PI - 0.3, 8, Color(0.3, 0.1, 0.25, 0.5), 2, true)
			else:
				draw_circle(c + Vector2(s * 8, 1), 2.6, Color("2a1d18"), true, -1, true)
		draw_arc(c + Vector2(0, 6 if e.e > 1 else 17), 7, 0.4 if e.e > 1 else PI + 0.4, PI - 0.4 if e.e > 1 else TAU - 0.4, 10, Color("2a1d18"), 2, true)
		texto(r.position + Vector2(76, 32), e.n, 23, Color("e6efe6"))
		for k in 3:
			draw_rect(Rect2(r.position + Vector2(76 + k * 30, 44), Vector2(25, 9)), [Color("d8573f"), Color("e0b040"), Color("7fc49a")][clampi(e.e - 1, 0, 2)] if k < e.e else Color("1d2a27"))
		var es: String = "Elige una cama" if elegida == i else ("Va a " + String(pac[e.en].n).to_lower()) if e.en >= 0 else "Va a descansar" if e.en == -1 else (e.hizo if e.hizo != "" else "Disponible")
		_parrafo(r.position + Vector2(76 if es.length() < 24 else 16, 78), es, 230, 17 if es.length() < 24 else 15, Color("b7cbbb"))
	var rd := _rect_d()
	draw_style_box(Interfaz.caja(Color("4a3a2c") if elegida >= 0 else Color("2b332c"), 10, Interfaz.LATON if elegida >= 0 else Color("4a5a4f"), 2), rd)
	texto(rd.get_center() + Vector2(0, -4), "Sala de descanso", 20, Color("e7d3a8"), true)
	texto(rd.get_center() + Vector2(0, 22), "café y una silla", 17, Color("a89a80"), true)

func robot(r) -> void:
	for b in r.botones(self):
		if b.text == "Empezar":
			r.clic(b)
			return
	if resolviendo:
		return
	if _fin:
		print("    turno: graves ", graves, " descansos ", descansos, " errores ", errores, " atendidos ", pac.filter(func(x): return x.listo).size())
		r.foto("turno_fin")
		r.clic(_b)
		r._esp = 0.5
		return
	if r.cfg[4] == "bueno" and preguntas > 0 and not modo_pregunta:
		for i in pac.size():
			if pac[i].llega <= ronda and not pac[i].sabe and i in [1, 3, 5, 7]:
				r.clic(_bp)
				r.clic_en(_rect(i).get_center())
				return
	for i in enf.size():
		if enf[i].en != -2:
			continue
		r.clic_en(_rect_e(i).get_center())
		if enf[i].e <= (1 if r.cfg[4] == "bueno" else 0):
			r.clic_en(_rect_d().get_center())
			return
		var l := []
		for k in pac.size():
			if pac[k].llega <= ronda and not pac[k].listo and pac[k].quien < 0:
				l.append(k)
		if l.is_empty():
			r.clic_en(_rect_d().get_center())
			return
		if r.cfg[4] == "bueno":
			l.sort_custom(func(a, b): return pac[a].aguanta - pac[a].espera < pac[b].aguanta - pac[b].espera)
		r.clic_en(_rect(l[0]).get_center())
		return
	r.foto("turno_ronda%d" % ronda)
	r.clic(_b)
