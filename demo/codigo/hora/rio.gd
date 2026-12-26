extends JuegoHora
## 17:30, el río. Al bote de Ji-woo le falta alguien. Ocho remos entran al agua al mismo tiempo: hay que tocar cuando
## el aro se cierra. En las "fuertes" se aprieta al entrar y se suelta al salir. Al final, a todo lo que dé.

const N := 4
const SEG := 72.0
var cr: CarreraRemo
var _fase := 0.0
var _per := 1.4
var _calidad := 0.75
var _pos := [0.0, 0.0, 0.0, 0.0]
var _base := [0.0, 0.0, 0.0, 0.0]
var _vel := 0.0
var _capa3: Control
var _toque_en := -9.0
var _ultimo := 0.0
var _racha := 0
var _msg := ""
var _fuerte := false
var _man := false
var _dest := 0.0
var _t := 0.0

func correr(x: UnDia) -> void:
	u = x
	id = "rio"
	x.add_child(self)
	auto = u.robot.perfil if u.robot else null
	var R: Dictionary = u.T.rio
	u.bita.que = "rio"
	ui.hud(false)
	d.son.musica("musica_otono", -18, true, 0.6)
	await u.entra("rio", 17.45, "entra", ["c9b9a4", 0.5])
	d.son.ambientes({"agua": -13.0})
	var o: Vector3 = d.sala.nodo.position
	var mu := o + Vector3(30.6, 0.44, -44.5)
	j.llevar(mu, 0.0)
	var jw := u.pon("jiwoo", mu + Vector3(-0.9, 0, -0.9), 0.0)
	jw.rotation.y = d.mirar_hacia(jw.position, mu)
	jw.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(mu, jw.position)
	var w := Barrendero.pon(u, mu + Vector3(1.6, 0, 6.2), 0.6, "trapea")
	u.g.erase("nada")
	u.abre(0.5)
	ui.grande("17:30", "El río", 0.9)
	await u.platica(R.di)
	var i := await u.pregunta(R.pregunta)
	nivel = i
	ui.cierra()
	ui.globo(w, u.T.rio_barre, 2.6)
	await u.espera(1.3)
	var mejor := {}
	while true:
		u.bita.ev("empieza", {"id": "rio", "nivel": nivel})
		var t0 := u.bita.t
		var r := await juega()
		u.bita.modo("mira")
		u.bita.ev("termina", {"id": "rio", "nivel": nivel, "gano": r.gano, "cerca": r.cerca, "dura": snappedf(u.bita.t - t0, 0.1), "p": r.p})
		if mejor.is_empty() or float(r.p) > float(mejor.p):
			mejor = r
		u.g.veces["rio"] = int(u.g.veces.get("rio", 0)) + 1
		if not await Papel.marcador(ui, r.grande, r.chico, "Ocho personas, un solo ritmo.", r.gano, "Otra"):
			break
	u.g.res["rio"] = mejor
	# el muelle otra vez: foto y una hoja donde no debería haber nada
	j.visible = true
	j.fijo = false
	j.llevar(mu, 0.0)
	jw = u.pon("jiwoo", mu + Vector3(-0.9, 0, -0.9), 0.0)
	jw.rotation.y = d.mirar_hacia(jw.position, mu)
	jw.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(mu, jw.position)
	var x2: Array = R.gana if mejor.gano else R.pierde
	await ui.di(x2[0], x2[1], "sonrisa")
	ui.cierra()
	await u.toma_foto("rio", ["jiwoo"], mu + Vector3(0, 0, 0), mu + Vector3(-3.0, 1.35, -1.5), [mu + Vector3(2.1, 0, 3.4), -2.4, "trapea"], "17:52  El río", mejor.gano)
	var leer := [false]
	d.j.cam.current = true
	j.persona.tocar("Quieto", 0.2)
	d.cine.look_at_from_position(mu + Vector3(-1.9, 1.55, -1.2), mu + Vector3(0, 1.15, 0))
	d.cine.fov = 42
	d.cine.current = true
	j.cuerpo.rotation.y = d.mirar_hacia(mu, mu + Vector3(-1.9, 0, -1.2))
	j.persona.gesto = "sorpresa"
	Jugo.toca("papel", -3)
	ui.grande("Traes algo en la chamarra", "", 1.0, HoraUI.PAPEL)
	var ls := []
	var lug: String = ["primer", "segundo", "tercer", "último"][int(mejor.lugar) - 1]
	for t in R.hoja:
		ls.append(UnDia.llena(str(t), {"lugar": lug}))
	ls.insert(1, R.rara)
	await Papel.hoja(ui, ls, {"rara": 1, "pista": R.pista, "montones": u.g.montones})
	j.persona.gesto = ""
	u.g.raras.append(R.sabe)
	u.bita.ev("pista", {"id": "rio"})
	leer.clear()
	queue_free()

func juega() -> Dictionary:
	await d.ui.fundido(1.0, 0.25)
	var o: Vector3 = d.sala.nodo.position
	d.quitar()
	j.visible = false
	j.fijo = true
	cr = CarreraRemo.new()
	cr.d = d
	cr.ui = d.ui
	cr.sala = d.sala
	cr.mi = 1
	cr.s = {"botes": [], "dist": 400.0, "yo": 1}
	for k in N:
		cr.s.botes.append({"pos": 0.0})
	var gen := RandomNumberGenerator.new()
	gen.seed = 5
	cr._x = []
	cr.botes = []
	for k in N:
		var b := cr._bote(k, [Color("2f5a45"), Color("8b1e2d"), Color("2a62b8"), Color("e0a02a")][k], k == 1, gen)
		cr._x.append((k - 1.5) * 9.0)
		b[0].position = Vector3(cr._x[k], 0, float(d.sala.inicio))
		cr.botes.append({"nodo": b[0], "remos": b[1], "gente": b[2], "fase": 0.0})
	_pos = [0.0, 0.0, 0.0, 0.0]
	_calidad = 0.75
	_vel = 0.0
	_t = 0.0
	_racha = 0
	_fase = 0.0
	_base = [4.75, 0.0, 4.95, 4.62].map(func(q): return q * [0.93, 1.0, 1.05][nivel])
	_capa3 = Control.new()
	_capa3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa3.draw.connect(_pinta)
	capa().add_child(_capa3)
	cr._corte = -1
	cr._camara(0.0)
	d.cine.fov = 50 if not ui.parado() else 62
	d.cine.current = true
	for k in N:
		cr._pon(k)
		cr._reman(cr.botes[k])
	await d.ui.fundido(0.0, 0.3)
	ui.grande("Toca cuando se cierre el aro", "Los ocho al mismo tiempo.", 1.5)
	d.son.musica("h_ritmo_b", -19, true, 0.4)
	await u.espera(1.2)
	Jugo.toca("silbato", -6)
	u.bita.modo("juega")
	oye = true
	apretado = false
	if not apreto.is_connected(_apr):
		apreto.connect(_apr)
		solto.connect(_sol)
	var rob := {"n": -1, "e": 0.0, "s": 0.0}
	var DIST := 350.0
	var fin := false
	while not fin:
		var dt := await cuadro()
		if get_tree().paused:
			continue
		_t += dt
		var av := clampf(_t / SEG, 0.0, 1.0)
		# tres partes: agarrar el ritmo, las fuertes y el final a tope
		_fuerte = av > 0.34 and av < 0.72
		_per = lerpf(1.42, 1.20, smoothstep(0.0, 0.7, av)) if av < 0.72 else lerpf(1.12, 0.86, smoothstep(0.72, 0.95, av))
		_per *= [1.12, 1.0, 0.94][nivel]
		var antes := _fase
		_fase += dt / _per
		if int(_fase) != int(antes):
			Jugo.toca("remo", -11, 0.95 + 0.12 * av)
			if _racha > 2:
				Jugo.toca("toque", -18, 0.6)
		# a media palada se revisa: si no tocaste en esta, el bote lo siente
		if int(_fase + 0.5) != int(antes + 0.5) and _toque_en < _fase - 0.98 and _t > 2.0:
			_falla("¡Despierta!")
		if auto:
			_robot(rob)
		_calidad = move_toward(_calidad, 0.72, dt * 0.03)
		var emp := pow(maxf(0.0, sin(fposmod(_fase, 1.0) * PI)), 0.7)
		_vel = lerpf(_vel, (3.35 + 2.25 * _calidad + (0.55 if av > 0.72 else 0.0)) * (0.86 + 0.24 * emp), clampf(dt * 2.6, 0, 1))
		_pos[1] += _vel * dt
		for k in N:
			if k == 1:
				continue
			# los demás no se dejan, pero tampoco se van solos: el final se decide en el final
			var dif: float = _pos[1] - _pos[k]
			_pos[k] += (_base[k] + (0.55 if av > 0.72 else 0.0) + clampf(dif * 0.085, -1.0, 1.0) + 0.12 * sin(_t * 0.6 + k * 2.0)) * dt * clampf(_t / 2.0, 0.0, 1.0)
		for k in N:
			cr.s.botes[k].pos = _pos[k]
			cr.botes[k].fase = fposmod(_fase + (0.0 if k == 1 else 0.11 * k), 1.0) + 0.0
			cr._pon(k)
			if k == 1 or Engine.get_process_frames() % 3 == [0, 9, 1, 2][k]:
				cr._reman(cr.botes[k])
		if d.sala.nodo.has_method("pasa"):
			d.sala.nodo.pasa(dt, cr.botes[1].nodo, _vel)
		cr._camara(dt)
		_dest = move_toward(_dest, 0.0, dt * 3.0)
		_capa3.queue_redraw()
		cabeza({"t": "Vas en %s lugar" % ["primer", "segundo", "tercer", "cuarto"][_lugar() - 1], "seg": 1.0 - _pos[1] / DIST})
		if _pos[1] >= DIST or _pos.max() >= DIST + 6.0:
			fin = true
	var lug := _lugar()
	oye = false
	_man = false
	Jugo.toca("aplauso", -5)
	Jugo.toca("campana", -10) if false else null
	ui.grande("¡Meta!", "", 0.7, HoraUI.SOL)
	var t := 0.0
	while t < 0.9:
		var dt := await cuadro()
		t += dt
		for k in N:
			_pos[k] += _vel * dt
			cr.s.botes[k].pos = _pos[k]
			cr._pon(k)
		cr._camara(dt)
	await d.ui.fundido(1.0, 0.2)
	for b in cr.botes:
		b.nodo.queue_free()
	cr.free()
	cr = null
	limpia()
	_capa3 = null
	d.son.musica("musica_otono", -18, true, 0.6)
	var o2: Vector3 = d.sala.nodo.position
	d.cine.look_at_from_position(o2 + Vector3(18, 2.4, -38), o2 + Vector3(32, 1.6, -47))
	await d.ui.fundido(0.0, 0.25)
	var orden: Array = _pos.duplicate()
	orden.sort()
	orden.reverse()
	var gano: bool = lug <= [2, 2, 1][nivel]
	return {"gano": gano, "cerca": absf(_pos[1] - (orden[1] if lug == 1 else orden[lug - 2])) < 6.0, "p": (5 - lug) / 4.0, "lugar": lug, "grande": ["¡Primer lugar!", "Segundo lugar", "Tercer lugar", "Cuarto lugar"][lug - 1], "chico": "Por %d metros." % maxi(1, int(absf(_pos[1] - (orden[1] if lug == 1 else orden[lug - 2])))), "dato": {"lugar": lug}}

func _lugar() -> int:
	var l := 1
	for k in N:
		if k != 1 and _pos[k] > _pos[1]:
			l += 1
	return l

## Qué tan cerca del golpe tocaste, en segundos
func _apr() -> void:
	if cr == null:
		return
	var f := fposmod(_fase + 0.5, 1.0) - 0.5
	var e := f * _per
	if _fase - _toque_en < 0.45:
		_falla("Uno por palada")
		return
	_toque_en = _fase
	_man = true
	var tol: float = [0.13, 0.10, 0.08][nivel]
	if absf(e) < tol:
		_racha += 1
		_calidad = minf(1.0, _calidad + 0.10)
		_msg = "¡Juntos!"
		_dest = 1.0
		Jugo.racha("remo", "bien", -17, 10, 4.0)
		Jugo.vibra(12)
	elif absf(e) < tol * 2.1:
		_calidad = minf(1.0, _calidad + 0.02)
		_msg = "Casi" if e < 0 else "Tantito tarde"
		_racha = 0
	else:
		_falla("Antes" if e < 0 else "Tarde")

func _sol() -> void:
	if not _man or cr == null:
		return
	_man = false
	if _fuerte:
		# en las fuertes se suelta cuando la pala sale: a media palada
		var f := absf(fposmod(_fase, 1.0) - 0.5) * _per
		if f < 0.15:
			_calidad = minf(1.0, _calidad + 0.10)
			_msg = "¡Fuerte!"
			_dest = 1.0
			Jugo.sacude(0.12)

func _falla(t: String) -> void:
	_calidad = maxf(0.15, _calidad - 0.13)
	_racha = 0
	_msg = t
	Jugo.toca("choque", -20, 1.6)

func _pinta() -> void:
	if cr == null:
		return
	var W := _capa3.size.x
	var H := _capa3.size.y
	var par := ui.parado()
	var c := Vector2(W * 0.5, H - (150.0 if not par else 330.0))
	var f := fposmod(_fase, 1.0)
	var falta := 1.0 - f              # 1 recién pasó, 0 es ahora
	var r := 46.0
	_capa3.draw_circle(c, r + 12, Color(0, 0, 0, 0.45), true, -1.0, true)
	_capa3.draw_circle(c, r, Color(HoraUI.SABOR.cuerpo.lerp(HoraUI.SOL, _dest), 0.95), true, -1.0, true)
	_capa3.draw_arc(c, r + 6 + 120.0 * falta, 0, TAU, 60, Color(1, 1, 1, clampf(1.25 - falta, 0.15, 1.0)), 7, true)
	if _fuerte:
		# cuánto falta para soltar
		_capa3.draw_arc(c, r + 5, -PI / 2, -PI / 2 + TAU * clampf(f * 2.0, 0, 1), 40, HoraUI.SOL if _man else Color(1, 1, 1, 0.35), 10, true)
		_texto("Aprieta y suelta", c + Vector2(0, -r - 150), 30, HoraUI.SOL, ui.negra, _capa3)
	elif _t > SEG * 0.72:
		_texto("¡A tope!", c + Vector2(0, -r - 150), 36, HoraUI.SOL, ui.negra, _capa3)
	_texto(_msg, c + Vector2(0, 12), 26, HoraUI.BLANCO, ui.negra, _capa3)
	# los cuatro botes en la carrera
	var x0 := W * 0.5 - minf(W - 80, 560.0) * 0.5
	var w := minf(W - 80, 560.0)
	var y := 128.0 if not par else 170.0
	_capa3.draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(1, 1, 1, 0.5), 4, true)
	for k in N:
		var px := x0 + w * clampf(_pos[k] / 350.0, 0, 1)
		_capa3.draw_circle(Vector2(px, y), 15 if k == 1 else 9, HoraUI.BLANCO, true, -1.0, true)
		_capa3.draw_circle(Vector2(px, y), 11 if k == 1 else 7, [Color("2f5a45"), Color("c22a34"), Color("2a62b8"), Color("e0a02a")][k], true, -1.0, true)

func _robot(r: Dictionary) -> void:
	if auto.habil == "nada":
		return
	var n := int(floorf(_fase + 0.5))
	if r.n != n:
		r.n = n
		r.e = pulso() / _per
		r.s = 0.5 + pulso() / _per
		r.ya = false
	if not r.ya and _fase - n >= float(r.e):
		r.ya = true
		_pulsa(true)
	elif r.ya and apretado and _fase - n >= (float(r.s) if _fuerte else 0.2):
		_pulsa(false)
