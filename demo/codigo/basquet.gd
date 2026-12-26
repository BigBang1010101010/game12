extends RefCounted
class_name Basquet
## Reta de tres contra tres a media cancha, vista desde arriba.
## Atacas: arrastra para moverte, toca a un compañero para pasarla, "Tirar" y suelta en lo verde.
## Defiendes: arrastra para ponerte entre tu rival y el aro. Primero a once.

const RETAS := [["Los del segundo piso", 0.85, "Juegan en calcetines. Uno trae lentes amarrados con una liga."], ["Los de física", 0.95, "Calculan todo. Fallan igual."], ["Las de remo", 1.05, "No se cansan. Eso es lo que da miedo."],
	["Los de la cafetería", 1.12, "Juegan juntos desde hace once años. No se hablan. No les hace falta."], ["El profesor y sus nietos", 1.2, "Tiene 71 años y un gancho que nadie ha tapado."]]

class Cancha extends Control:
	var yo := [Vector2(0.45, 0.5), Vector2(0.62, 0.2), Vector2(0.62, 0.8)]
	var el := [Vector2(0.60, 0.5), Vector2(0.72, 0.28), Vector2(0.72, 0.72)]
	var meta := Vector2(0.45, 0.5)
	var con := 0                  # quien trae el balon
	var ataco := true
	var pts := [0, 0]
	var aro := Vector2(0.90, 0.5)
	var carga := -1.0
	var bola := Vector2.ZERO
	var vuelo := []               # [de, a, t, dura, que, extra]
	var fuerza := 1.0
	var aviso := ""
	var av := 0.0
	var t := 0.0
	var reloj := 24.0
	var pausa := 1.2
	var f: Font
	var rng := RandomNumberGenerator.new()
	var piloto := ""
	var corre := [0.0, 2.0]
	var ayuda := false
	signal son(q: String)
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		rng.seed = 4
	func px(p: Vector2) -> Vector2:
		return Vector2(size.x * (0.04 + 0.92 * p.x), size.y * (0.16 + 0.80 * p.y))
	func un(p: Vector2) -> Vector2:
		return Vector2((p.x / size.x - 0.04) / 0.92, (p.y / size.y - 0.16) / 0.80)
	func dis(a: Vector2, b: Vector2) -> float:
		return Vector2((a.x - b.x) * 1.75, a.y - b.y).length()
	func di(q: String) -> void:
		aviso = q
		av = 1.3
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			var p := un(ev.position)
			if ataco and vuelo.is_empty():
				for i in 3:
					if i != con and dis(p, yo[i]) < 0.13:
						pasa(i)
						return
			meta = p.clamp(Vector2(0.02, 0.02), Vector2(0.97, 0.98))
		elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT: meta = un(ev.position).clamp(Vector2(0.02, 0.02), Vector2(0.97, 0.98))
	func pasa(i: int) -> void:
		carga = -1.0
		# si hay un defensa en la linea, la roba
		var roba := -1
		for k in 3:
			var q := Geometry2D.get_closest_point_to_segment(el[k], yo[con], yo[i])
			if dis(q, el[k]) < 0.055 and dis(el[k], yo[con]) > 0.08: roba = k
		vuelo = [yo[con], yo[i], 0.0, 0.28 + dis(yo[con], yo[i]) * 0.4, "pase", i if roba < 0 or rng.randf() < (0.6 if ayuda else 0.35) else -1]
		son.emit("toque")
	func libre(p: Vector2) -> float:
		return clampf((range(3).map(func(k): return dis(p, el[k])).min() - 0.05) / 0.22, 0.0, 1.0)
	func zona() -> float:
		# ancho de lo verde: mas cerca y mas solo, mas grande
		var d := dis(yo[con], aro)
		return clampf((0.13 + 0.30 * libre(yo[con])) * (1.45 - d * 0.95), 0.05, 0.46) * (1.4 if ayuda else 1.0)
	func aprieta() -> void:
		if ataco and vuelo.is_empty() and pausa <= 0.0: carga = 0.0
	func suelta() -> void:
		if carga < 0.0: return
		var z := zona()
		var ok := absf(carga - 0.72) < z / 2.0
		var tres := dis(yo[con], aro) > 0.60
		vuelo = [yo[con], aro, 0.0, 0.9, "tiro", [ok, 2 if tres else 1, 0]]
		carga = -1.0
		son.emit("toque")
	func cambia(a: bool) -> void:
		ataco = a
		pausa = 1.1
		reloj = 24.0
		con = 0
		vuelo = []
		carga = -1.0
		if a:
			yo = [Vector2(0.38, 0.5), Vector2(0.60, 0.16), Vector2(0.60, 0.84)]
			el = [Vector2(0.55, 0.5), Vector2(0.70, 0.26), Vector2(0.70, 0.74)]
		else:
			el = [Vector2(0.38, 0.5), Vector2(0.60, 0.16), Vector2(0.60, 0.84)]
			yo = [Vector2(0.55, 0.5), Vector2(0.70, 0.26), Vector2(0.70, 0.74)]
		meta = yo[0]
	func _process(dt: float) -> void:
		t += dt
		av -= dt
		queue_redraw()
		if pausa > 0.0:
			pausa -= dt
			return
		reloj -= dt
		var v := 0.30 * dt
		if not vuelo.is_empty():
			vuelo[2] += dt
			var k: float = clampf(vuelo[2] / vuelo[3], 0.0, 1.0)
			bola = vuelo[0].lerp(vuelo[1], k)
			if k >= 1.0: _llega()
		if ataco: _ataca(v, dt)
		else: _defiende(v, dt)
		if reloj <= 0.0 and vuelo.is_empty():
			di("Se acabó el tiempo")
			cambia(not ataco)
	func _llega() -> void:
		var w := vuelo
		vuelo = []
		if w[4] == "pase":
			if w[5] < 0:
				di("¡La robaron!")
				son.emit("mal")
				cambia(not ataco)
			else:
				con = w[5]
				if ataco: meta = yo[con]
			return
		var q: Array = w[5]
		if q[0]:
			pts[q[2]] += q[1]
			di("¡Adentro!  +%d" % q[1])
			son.emit("aplauso" if q[2] == 0 else "mal")
			cambia(q[2] != 0)
		else:
			# rebote: el mas cercano al aro
			var mio: float = range(3).map(func(k): return dis(yo[k], aro)).min()
			var suyo: float = range(3).map(func(k): return dis(el[k], aro)).min()
			var gana := mio * rng.randf_range(0.7, 1.3) < suyo * rng.randf_range(0.7, 1.3)
			di("Rebote tuyo" if gana else "Rebote de ellos")
			cambia(gana)
	func _ataca(v: float, dt: float) -> void:
		if carga >= 0.0:
			carga += dt * 0.95
			if carga >= 1.0: suelta()
		elif vuelo.is_empty(): yo[con] = _va(yo[con], meta, v * 1.18)
		# los otros dos cortan hacia donde no hay nadie
		for i in 3:
			if i == con: continue
			var b := Vector2(0.70 + 0.14 * sin(t * 0.55 + i * 2.4), 0.5 + (0.36 if i == 2 else (-0.36 if i == 1 else 0.0)) * (0.65 + 0.35 * cos(t * 0.8 + i)))
			if i == 0: b = Vector2(0.44, 0.5 + 0.2 * sin(t * 0.5))
			yo[i] = _va(yo[i], b, v * 0.95)
		for k in 3:
			# cada quien cuida al suyo; quien cuida al balon se pega y los demas ayudan un poco
			var a: Vector2 = yo[k]
			var p: Vector2 = a.lerp(aro, 0.24 if k == con else 0.55)
			el[k] = _va(el[k], p, v * fuerza * (0.80 if k == con else 0.80))
		if piloto == "": return
		if vuelo.is_empty() and carga < 0.0:
			if piloto == "bien":
				if libre(yo[con]) > 0.5 and dis(yo[con], aro) < 0.66: aprieta()
				else:
					meta = Vector2(0.78, 0.5 + 0.25 * sin(t * 1.3))
					corre[0] += dt
					if corre[0] > 0.9:
						corre[0] = 0.0
						var m := con
						for i in 3: if libre(yo[i]) > libre(yo[m]): m = i
						if m != con: pasa(m)
			elif piloto == "mal": aprieta()
		if carga >= 0.0 and carga > (0.70 if piloto == "bien" else 0.2) and piloto != "nada": suelta()
	func _defiende(v: float, dt: float) -> void:
		yo[0] = _va(yo[0], meta, v * 1.15)
		for k in [1, 2]: yo[k] = _va(yo[k], el[k].lerp(aro, 0.30), v * 0.92)
		if piloto == "bien": meta = el[0].lerp(aro, 0.28) if con == 0 else el[con].lerp(aro, 0.3)
		elif piloto == "mal": meta = Vector2(0.1, 0.1)
		if not vuelo.is_empty(): return
		for k in 3:
			var b := Vector2(0.72 + 0.12 * sin(t * 0.6 + k * 2.1), 0.5 + [0.0, -0.36, 0.36][k] * (0.6 + 0.4 * cos(t * 0.7 + k)))
			if k == con: b = aro + Vector2(-0.22, 0.24 * sin(t * 0.9 + k))
			el[k] = _va(el[k], b, v * fuerza * (0.9 if k == con else 0.8))
		corre[1] -= dt
		if corre[1] > 0.0: return
		var solo := func(k: int) -> float: return clampf((range(3).map(func(q): return dis(el[k], yo[q])).min() - 0.05) / 0.2, 0.0, 1.0)
		var d := dis(el[con], aro)
		if (solo.call(con) > 0.45 and d < 0.6) or reloj < 6.0:
			var p := clampf((0.24 + 0.48 * solo.call(con)) * (1.3 - d * 0.7) * fuerza, 0.08, 0.85)
			vuelo = [el[con], aro, 0.0, 0.9, "tiro", [rng.randf() < p, 2 if d > 0.60 else 1, 1]]
			corre[1] = 1.2
		else:
			var m := con
			for k in 3: if k != con and solo.call(k) > solo.call(m): m = k
			if m != con:
				# si te metes en la linea del pase, es tuya
				var q := Geometry2D.get_closest_point_to_segment(yo[0], el[con], el[m])
				vuelo = [el[con], el[m], 0.0, 0.32 + dis(el[con], el[m]) * 0.4, "pase", m if dis(q, yo[0]) > 0.06 else -1]
			corre[1] = 1.1
	func _va(a: Vector2, b: Vector2, v: float) -> Vector2:
		var q := b - a
		var l := Vector2(q.x * 1.75, q.y).length()
		return b if l <= v else a + q * (v / l)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("9a6a3e"))
		for i in 26: draw_line(Vector2(0, size.y * i / 26.0), Vector2(size.x, size.y * i / 26.0), Color("8d5f36"), 2)
		var li := Color("f2e8d4")
		var a := px(Vector2(0, 0))
		var b := px(Vector2(0.985, 1))
		draw_rect(Rect2(a, b - a), li, false, 4)
		var o := px(aro)
		draw_rect(Rect2(px(Vector2(0.76, 0.32)), px(Vector2(0.985, 0.68)) - px(Vector2(0.76, 0.32))), Color("7a1f2c", 0.75))
		draw_rect(Rect2(px(Vector2(0.76, 0.32)), px(Vector2(0.985, 0.68)) - px(Vector2(0.76, 0.32))), li, false, 3)
		draw_arc(px(Vector2(0.76, 0.5)), size.y * 0.144, PI / 2, PI * 1.5, 40, li, 3, true)
		var arc := PackedVector2Array()
		for i in 41:
			var g := PI / 2 + PI * i / 40.0
			arc.append(px(aro + Vector2(cos(g) * 0.60 / 1.75, sin(g) * 0.60)).clamp(a, b))
		draw_polyline(arc, li, 3, true)
		draw_line(o + Vector2(26, -46), o + Vector2(26, 46), Color.WHITE, 7)
		draw_arc(o, 17, 0, TAU, 30, Color("e8622a"), 6, true)
		for k in 3: _uno(px(el[k]), Color("2f4a7a"), [Color("6a4632"), Color("d8ab86"), Color("a87850")][k], not ataco and k == con, false)
		for k in 3: _uno(px(yo[k]), Color("a51c30"), [Color("c99a78"), Color("5a3a28"), Color("e0b898")][k], ataco and k == con, k == (con if ataco else 0))
		var p: Vector2 = px(bola) - Vector2(0, sin(PI * clampf(vuelo[2] / vuelo[3], 0, 1)) * (150 if vuelo[4] == "tiro" else 24)) if not vuelo.is_empty() else px((yo if ataco else el)[con]) + Vector2(24, -4 - absf(sin(t * 7.0)) * 16)
		draw_circle(p + Vector2(0, 3), 13, Color(0, 0, 0, 0.3))
		draw_circle(p, 12, Color("e07a2a"))
		draw_arc(p, 12, 0, TAU, 20, Color("5a2a10"), 2, true)
		if carga >= 0.0:
			var q := px(yo[con]) + Vector2(-70, -92)
			draw_rect(Rect2(q, Vector2(140, 18)), Color(0, 0, 0, 0.7))
			var z := zona()
			draw_rect(Rect2(q + Vector2(140 * (0.72 - z / 2), 0), Vector2(140 * z, 18)), Color("3fbf5e"))
			draw_rect(Rect2(q + Vector2(140 * carga - 3, -5), Vector2(6, 28)), Color.WHITE)
		draw_rect(Rect2(0, 0, size.x, size.y * 0.135), Color("15110f"))
		draw_string(f, Vector2(0, size.y * 0.095), "Tú  %d   ·   %d  Ellos" % pts, HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color("fff2cf"))
		draw_string(f, Vector2(size.x * 0.72, size.y * 0.095), "%s   %d" % ["Atacas" if ataco else "Defiendes", maxi(0, int(reloj))], HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.24, 24, Color("ffd98a") if ataco else Color("a8c8f0"))
		if av > 0.0:
			draw_string_outline(f, Vector2(0, size.y * 0.32), aviso, HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.8, 42, 10, Color(0, 0, 0, 0.6))
			draw_string(f, Vector2(0, size.y * 0.32), aviso, HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.8, 42, Color("fff0c8"))
	func _uno(p: Vector2, c: Color, piel: Color, _b: bool, mio: bool) -> void:
		draw_circle(p + Vector2(3, 5), 25, Color(0, 0, 0, 0.28))
		if mio: draw_arc(p, 33, 0, TAU, 36, Color("ffe08a"), 4, true)
		draw_set_transform(p, 0.0, Vector2(1.0, 0.72))
		draw_circle(Vector2.ZERO, 26, c)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(p + Vector2(0, -5), 13, piel)
		draw_circle(p + Vector2(0, -8), 11, piel.darkened(0.55))

static func est(v: Dictionary) -> Dictionary:
	return Datos.get_dict(v, "basquet") if not Datos.get_dict(v, "basquet").is_empty() else _nuevo(v)

static func _nuevo(v: Dictionary) -> Dictionary:
	var e := Datos.get_dict(v, "basquet")
	e.merge({"n": 0, "g": 0, "dia": -9})
	return e

static func partido(s: Semestre, k: int, ay := false) -> Array:
	var c := Cancha.new()
	c.f = s.ui.serif
	c.fuerza = RETAS[k][1] * (0.85 if ay else 1.0)
	c.ayuda = ay
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(c)
	JuegosAno.toma(s, c)
	c.son.connect(func(q): s.ui.suena(q, -12))
	var b := s.ui.boton("Tirar", func(): pass, 28)
	b.button_down.connect(func(): c.aprieta())
	b.button_up.connect(func(): c.suelta())
	c.add_child(b)
	b.custom_minimum_size = Vector2(190, 96)
	b.position = Vector2(s.ui.raiz.size.x * 0.05 + Graficos.orillas(s.get_viewport()).x, s.ui.raiz.size.y * 0.80)
	if s.auto:
		c.piloto = JuegosAno.piloto()
	var foto := false
	while maxi(c.pts[0], c.pts[1]) < 11 and c.t < 240.0:
		await s.get_tree().process_frame
		b.modulate.a = 1.0 if c.ataco else 0.3
		if s.auto and not foto and c.carga > 0.4:
			foto = true
			await s._foto("basquet")
	await s.get_tree().create_timer(0.1 if s.auto else 1.2).timeout
	var r := [c.pts[0], c.pts[1]]
	c.queue_free()
	return r

## Una reta de la liga del dormitorio: cinco rivales en el ano, uno por semana
static func reta(s: Semestre) -> void:
	var v: Dictionary = s.v
	var e := est(v)
	var k := mini(int(e.n), RETAS.size() - 1)
	s._cerrar()
	await s._aviso(RETAS[k][0], RETAS[k][2] + "\n\nArrastra para moverte. Toca a un compañero para pasarla. Deja apretado \"Tirar\" y suelta en lo verde: entre más solo estés, más grande es. Primero a once.")
	var r := []
	for n in 3:
		r = await partido(s, k, n == 2)
		if r[0] > r[1] or s.auto or n == 2 or await s.pregunta("%d a %d" % r, "Piden la revancha antes que tú. Eso no es buena señal.", ["Otra vez" + (", con ayuda" if n == 1 else ""), "Así queda"]) == 1:
			break
	var gano: bool = r[0] > r[1]
	e.dia = int(v.dia)
	if gano:
		e.g = int(e.g) + 1
		e.n = int(e.n) + 1
	Datos.suma(v, "hab.salud", 0.1, 0.0, 10.0)
	Cuerpo.cambia(v, "energia", -14.0)
	Cuerpo.cambia(v, "estres", -8.0)
	Datos.suma(v, "social.red", 1.0)
	if s.auto:
		print("BASQUET ", k, " ", JuegosAno.piloto(), " ", r)
	await s._aviso("%d a %d" % r, ["Perdieron. Alguien dice \"casi\". Nadie estaba cerca.", ["Ganaron. Los de calcetines se resbalaron en el último.", "Ganaron. Ellos dicen que el resultado es estadísticamente improbable.", "Ganaron. Ellas ya van corriendo a otra cosa.", "Ganaron. Los de la cafetería les guardan postre el lunes. Es respeto.", "Ganaron. El profesor les da la mano y mete un gancho de despedida."][k]][int(gano)])
	if gano and int(e.n) == RETAS.size() and not e.has("copa"):
		e.copa = true
		Partida.v.copa = 1
		MiCuarto.dar("copa")
		await s._aviso("La copa del sótano", "Es un vaso con cinta plateada. Tiene once nombres rayados con llave. Ponen el tuyo.")
	Partida.guardar()
