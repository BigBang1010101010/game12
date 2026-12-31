extends JuegoHora
## 21:30, la fiesta. Bailar (Zara hace un paso y tú lo repites), pedir las firmas que falten y, al final,
## buscar en tus propias fotos a quien sale en todas.

const BPM := 112.0
var _tb := 0.0                   # golpes de la canción
var _capa3: Control
var _bs := []
var _seq := []                   # [[golpe, movimiento]]
var _tu := []
var _turno := ""                 # "ella" o "tu"
var _ini := 0.0
var _lanz := {}                  # persona -> [movimiento, fuerza]
var _pub := []
var _base_yo := Vector3.ZERO
var _base_z := Vector3.ZERO

func correr(x: UnDia) -> void:
	u = x
	id = "fiesta"
	x.add_child(self)
	auto = u.robot.perfil if u.robot else null
	var F: Dictionary = u.T.fiesta
	u.bita.que = "fiesta"
	ui.hud(false)
	await u.entra("fiesta", 21.5, "sale", ["7a6a86", 0.46])
	var o: Vector3 = d.sala.nodo.position
	d.son.ambientes({"platica": -20.0, "multitud": -34.0})
	d.son.musica("musica_fiesta", -13, true, 0.3)
	d.ocasion = "fiesta"
	var pos := {"kai": Vector3(1.2, 0.05, 1.6), "theo": Vector3(2.5, 0.05, 0.9), "zara": Vector3(-0.3, 0.05, -0.7), "nour": Vector3(-2.2, 0.05, 0.6), "eleanor": Vector3(-2.7, 0.05, -1.5), "daniel": Vector3(1.6, 0.05, -1.7)}
	for q in pos:
		var p := u.pon(q, o + pos[q], d.mirar_hacia(pos[q], Vector3(0.2, 0, 0.2)))
		p.mirar_a = null
	d.ocasion = ""
	_pub = u.presta([Vector3(-3.3, 0.05, 2.7), Vector3(-1.9, 0.05, 3.1), Vector3(3.6, 0.05, -0.6), Vector3(3.2, 0.05, -2.4), Vector3(-0.9, 0.05, 2.7), Vector3(0.6, 0.05, -2.5), Vector3(-4.2, 0.05, -0.3), Vector3(4.4, 0.05, 1.2)], "Quieto", Vector3(0, 0, 0))
	_ritmo(0.55)
	Barrendero.pon(u, o + Vector3(4.6, 0.05, 3.3), -2.2, "bolsas")
	var yo := o + Vector3(1.6, 0.05, 2.9)
	j.llevar(yo, 0.0)
	var kai: Persona = d.actores.kai
	kai.rotation.y = d.mirar_hacia(kai.position, yo)
	kai.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(yo, kai.position)
	u.abre(0.6)
	ui.grande("21:30", "La fiesta", 0.9)
	await u.platica(F.entra)
	await _baile()
	await _firmas()
	await _nadie()
	await _rompecabezas()
	await _corre()
	u.devuelve()
	d.son.musica("", -20, true, 0.6)
	queue_free()

func _ritmo(k: float) -> void:
	Porte.compas = BPM
	Porte.cero = Persona.ahora() - (fposmod(d.son._mus.get_playback_position(), 60.0 / BPM) if d.son._mus.playing else 0.0)
	var i := 0
	for p in _pub + ["kai", "theo", "zara", "nour", "eleanor", "daniel"].filter(func(q): return d.actores.has(q)).map(func(q): return d.actores[q]):
		if p.porte:
			p.porte.pose = ""
			p.porte.estilo = i % 5
			p.porte.ritmo = k * (0.7 + 0.3 * float((i * 7) % 5) / 4.0)
		i += 1
	# quien hace los pasos trae los brazos sueltos: así se nota cuando los mueve
	for p in [d.actores.get("zara"), j.persona]:
		if p and p.porte:
			p.porte.estilo = 2

# ================================================================ bailar: ella hace, tú repites

const MOV := {"i": "Izquierda", "a": "¡Salta!", "d": "Derecha"}
const COLOR := {"i": Color("ff7a5c"), "a": Color("ffd66b"), "d": Color("6fd6e4")}
## Patrones de cuatro golpes: [golpe, paso]
const PASOS := [[[0, "i"], [2, "d"]], [[0, "d"], [1, "d"], [2, "i"]], [[0, "i"], [1, "d"], [2, "a"]], [[0, "a"], [2, "i"], [2.5, "d"]], [[0, "i"], [0.5, "i"], [1, "d"], [2, "a"]], [[0, "d"], [1, "i"], [1.5, "i"], [2, "a"], [3, "a"]]]

func _baile() -> void:
	var z: Persona = d.actores.zara
	var o: Vector3 = d.sala.nodo.position
	var i := await ui.elige("zara", u.T.fiesta.baile, ["Bailo.", "Bailo mal.", "Me quedo viendo."], "sonrisa")
	u.g.dicho.baile = ["baila", "baila mal, pero baila", "dijo que solo iba a ver, y bailó"][i]
	if i == 2:
		await ui.di("zara", "Ajá. Ven.", "sonrisa")
	ui.cierra()
	_base_z = o + Vector3(-0.55, 0.05, -0.55)
	_base_yo = o + Vector3(0.75, 0.05, -0.35)
	z.position = _base_z
	z.rotation.y = PI + 0.1
	z.mirar_a = null
	j.fijo = true
	j.global_position = _base_yo
	j.cuerpo.rotation.y = PI - 0.1
	j.persona.mirar_a = null
	j.persona.tocar("Quieto", 0.2)
	j.persona.porte.ritmo = 0.7
	for q in [["kai", Vector3(-1.9, 0.05, -1.7)], ["theo", Vector3(2.1, 0.05, -1.7)], ["nour", Vector3(-3.0, 0.05, -0.9)], ["eleanor", Vector3(3.1, 0.05, -0.9)], ["daniel", Vector3(0.1, 0.05, -2.2)]]:
		var p: Persona = d.actores[q[0]]
		p.position = o + q[1]
		p.rotation.y = PI + (0.2 if q[1].x < 0 else -0.2)
		p.mirar_a = null
	_ritmo(0.9)
	var par := ui.parado()
	await camara(o + (Vector3(0.1, 1.55, 3.0) if not par else Vector3(0.1, 1.7, 3.6)), o + Vector3(0.1, 1.05 if not par else 0.85, -0.6), 48.0 if not par else 50.0, 0.5)
	_capa3 = Control.new()
	_capa3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa3.draw.connect(_pinta)
	capa().add_child(_capa3)
	_botones()
	ui.grande("Zara hace. Tú repites.", "", 1.1)
	_tb = _golpe_ahora()
	u.bita.modo("juega")
	var lista := []
	var tot := 0
	var bien := 0
	for k in PASOS.size():
		_seq = PASOS[k]
		_tu = []
		# ella
		_turno = "ella"
		_ini = ceilf((_tb + 0.6) / 4.0) * 4.0
		var va := 0
		while _tb < _ini + 3.85:
			await _avanza_baile()
			while va < _seq.size() and _tb >= _ini + float(_seq[va][0]):
				_mueve(z, str(_seq[va][1]))
				Jugo.toca("toque", -9, {"i": 0.8, "a": 1.2, "d": 1.0}[_seq[va][1]])
				va += 1
		# tú
		_turno = "tu"
		_ini += 4.0
		var plan := []
		if auto and auto.habil != "nada":
			for q in _seq:
				plan.append([_ini + float(q[0]) + pulso() * BPM / 60.0, str(q[1]) if u.rng.randf() < {"bien": 0.93, "mal": 0.7}[auto.habil] else ["i", "a", "d"][u.rng.randi() % 3]])
		while _tb < _ini + 3.9:
			await _avanza_baile()
			while not plan.is_empty() and _tb >= plan[0][0]:
				_da(plan.pop_front()[1])
		var ok := 0
		for q in _seq:
			tot += 1
			if _tu.any(func(y): return y[1] == q[1] and absf(y[0] - (_ini + float(q[0]))) < 0.42 and y[2] == "bien"):
				ok += 1
		bien += ok
		lista.append(ok >= _seq.size() - (1 if _seq.size() > 2 else 0))
		cabeza({"t": "", "de": PASOS.size(), "lista": lista})
		if ok == _seq.size():
			ui.salta(["¡Eso!", "¡Igualito!", "¡Con todo!"][k % 3], ui.raiz.size * Vector2(0.5, 0.25), HoraUI.SOL, 64)
			Jugo.sacude(0.25)
			Jugo.estalla(d.sala.nodo, _base_yo + Vector3(0, 1.8, 0), "papelito", 26, 2.8)
			z.gesto = "sonrisa"
			j.persona.gesto = "sonrisa"
		elif ok == 0:
			ui.salta("Ese paso es nuevo.", ui.raiz.size * Vector2(0.5, 0.25), HoraUI.BLANCO, 44)
	_turno = ""
	for b in _bs:
		b.queue_free()
	_bs.clear()
	Jugo.toca("aplauso", -8)
	limpia()
	_capa3 = null
	u.g.res["baile"] = {"gano": bien >= tot * 0.6, "p": float(bien) / tot}
	u.bita.ev("termina", {"id": "baile", "nivel": 1, "gano": bien >= tot * 0.6, "cerca": false, "dura": 0.0, "p": snappedf(float(bien) / tot, 0.01)})
	u.bita.modo("mira")
	await ui.di("zara", "Bailas como cartero en domingo. Me encanta." if bien >= tot * 0.6 else "Inventaste cuatro pasos. Dos eran legales.", "sonrisa")
	ui.cierra()
	j.persona.porte.ritmo = 0.0
	for p in _lanz:
		p.porte.pide = [null, null]
	j.persona.gesto = ""
	j.fijo = false
	j.global_position = _base_yo

func _golpe_ahora() -> float:
	return (d.son._mus.get_playback_position() * BPM / 60.0) if d.son._mus.playing and auto == null else 0.0

func _avanza_baile() -> void:
	var dt := await cuadro()
	if get_tree().paused:
		return
	_tb += dt * BPM / 60.0
	if auto == null and d.son._mus.playing:
		var m := d.son._mus.get_playback_position() * BPM / 60.0
		var L: float = d.son._mus.stream.get_length() * BPM / 60.0
		var e := fposmod(m - _tb + L * 0.5, L) - L * 0.5
		if absf(e) < 0.6:
			_tb += e * 0.06
	for p in _lanz:
		var l: Array = _lanz[p]
		l[1] = move_toward(l[1], 0.0, dt * 3.2)
		var base: Vector3 = _base_z if p == d.actores.get("zara") else _base_yo
		var k: float = sin(l[1] * PI)
		var des: Vector3 = {"i": Vector3(-0.34, 0.03, 0), "d": Vector3(0.34, 0.03, 0), "a": Vector3(0, 0.30, 0)}[l[0]] * k
		var q: Node3D = j if p == j.persona else p
		# el brazo de ese lado se estira; al saltar, los dos arriba (los dos ven a la cámara: su derecha es tu izquierda)
		var ar := [Vector3(1.35, 1.95, 0.10), Vector3(-0.1, 1.0, 0.1), Vector3(-0.2, 0.1, 1.0), 1.0]
		var la := [Vector3(2.75, 0.95, 0.12), Vector3(1.0, 0.15, 0.1), Vector3(0.0, 0.2, 1.0), 1.0]
		p.porte.pide = [null, null] if l[1] <= 0.12 else ([ar, ar] if l[0] == "a" else ([null, la] if l[0] == "i" else [la, null]))
		q.global_position = base + des
		(q.cuerpo if q == j else q).rotation.z = {"i": 0.20, "d": -0.20, "a": 0.0}[l[0]] * k
	_capa3.queue_redraw()

func _mueve(p: Persona, m: String) -> void:
	_lanz[p] = [m, 1.0]

func _da(m: String) -> void:
	_mueve(j.persona, m)
	Jugo.vibra(12)
	if _turno != "tu":
		return
	u.bita.ev("toca", {"que": "paso"})
	var mejor := 9.0
	for q in _seq:
		if q[1] == m and not _tu.any(func(y): return y[2] == "bien" and absf(y[0] - (_ini + float(q[0]))) < 0.42):
			mejor = minf(mejor, absf(_tb - (_ini + float(q[0]))))
	var ok := mejor < 0.36
	_tu.append([_tb, m, "bien" if ok else "mal"])
	Jugo.toca("toque" if ok else "choque", -8 if ok else -18, {"i": 0.8, "a": 1.2, "d": 1.0}[m])
	if ok:
		Jugo.racha("baile", "bien", -19, 12, 6.0)

func _botones() -> void:
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var par := ui.parado()
	var w := minf((W - 60.0) / 3.0, 330.0)
	var i := 0
	for k in ["i", "a", "d"]:
		var b := ui.boton(MOV[k], func(): pass, COLOR[k], 31)
		b.custom_minimum_size = Vector2(w, 112 if not par else 150)
		b.position = Vector2(W * 0.5 + (i - 1.5) * (w + 10) + 5, H - (134 if not par else 270))
		b.button_down.connect(func(): _da(k))
		capa().add_child(b)
		_bs.append(b)
		i += 1

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not _bs.is_empty() and not ui.ocupado:
		var q: String = {KEY_LEFT: "i", KEY_A: "i", KEY_UP: "a", KEY_W: "a", KEY_SPACE: "a", KEY_RIGHT: "d", KEY_D: "d"}.get(ev.physical_keycode, "")
		if q != "":
			_da(q)
			get_viewport().set_input_as_handled()

func _pinta() -> void:
	if _turno == "":
		return
	var W := _capa3.size.x
	var par := ui.parado()
	var y := 130.0 if not par else 200.0
	var w := minf(W - 190.0, 620.0)
	var x0 := (W - w) * 0.5 + 55.0
	_capa3.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.5), 20), Rect2(x0 - 130, y - 44, w + 150, 88))
	for g in 5:
		_capa3.draw_line(Vector2(x0 + w * g / 4.0, y - 30), Vector2(x0 + w * g / 4.0, y + 30), Color(1, 1, 1, 0.22), 3, true)
	var ya := _tb - _ini
	for q in _seq:
		var p := Vector2(x0 + w * float(q[0]) / 4.0 + 22, y)
		var visto: bool = _turno == "tu" or ya >= float(q[0]) - 0.02
		if not visto:
			continue
		var hecho := _turno == "tu" and _tu.any(func(t): return t[1] == q[1] and t[2] == "bien" and absf(t[0] - (_ini + float(q[0]))) < 0.42)
		var c: Color = COLOR[q[1]]
		_capa3.draw_circle(p, 25, Color(c, 1.0 if hecho or _turno == "ella" else 0.45), true, -1.0, true)
		var dir: Vector2 = {"i": Vector2(-1, 0), "d": Vector2(1, 0), "a": Vector2(0, -1)}[q[1]]
		var n := Vector2(-dir.y, dir.x)
		_capa3.draw_colored_polygon([p + dir * 15, p - dir * 9 + n * 13, p - dir * 9 - n * 13], Color("1b1d24"))
	if ya >= -0.6 and ya <= 4.0:
		var x := x0 + w * clampf(ya, 0.0, 4.0) / 4.0 + 22
		_capa3.draw_line(Vector2(x, y - 42), Vector2(x, y + 42), HoraUI.BLANCO, 6, true)
	# de quién es el turno: dentro de la barra, al principio
	_texto("Zara" if _turno == "ella" else "Tú", Vector2(x0 - 72, y + 12), 34, HoraUI.SOL if _turno == "tu" else HoraUI.BLANCO, ui.negra, _capa3)

# ================================================================ las firmas que faltan

func _firmas() -> void:
	var o: Vector3 = d.sala.nodo.position
	var faltan: Array = u.g.sosp.filter(func(s): return int(s.lapiz) < 0 or int(s.papel) < 0 or int(s.zurdo) < 0).map(func(s): return s.id)
	_ritmo(0.4)
	if faltan.is_empty():
		if u.g.sosp.any(func(s): return not s.tachado):
			await u.abre_libreta(true)
		return
	# quienes faltan se acercan en medio círculo
	var i := 0
	var yo := o + Vector3(0.2, 0.05, 1.2)
	j.global_position = yo
	j.visible = false
	var cosas := {}
	for id2 in faltan:
		var a := (i - (faltan.size() - 1) * 0.5) * 0.52
		var p: Persona = d.actores[id2]
		var q := yo + Vector3(sin(a), 0, -cos(a)) * 2.35
		p.position = q
		p.rotation.y = d.mirar_hacia(q, yo)
		p.porte.ritmo = 0.0
		cosas[id2] = p
		i += 1
	var m := Mirador.new()
	m.u = u
	u.add_child(m)
	m.gira_solo = false
	m.rango = [-1.1, 1.1]
	m.fov = 52.0
	await m.abre(yo + Vector3(0, 1.6, 0), 0.0, cosas, u.T.fiesta.faltan)
	var ya := {}
	while ya.size() < faltan.size():
		var q: String = await m.toco
		if q == "" or ya.has(q):
			continue
		ya[q] = 1
		u.aprende(q)
		var f: Dictionary = u.T.firmas[q]
		Jugo.toca("h_lapiz", -4, 1.2)
		(cosas[q] as Persona).gesto = "sonrisa"
		m.tarjeta(f.dice, ya.size(), faltan.size())
		var c := get_viewport().get_camera_3d().unproject_position((cosas[q] as Node3D).global_position + Vector3(0, 1.0, 0))
		var l := ui.sombra(ui.letra(f.t, 62, Color(str(f.color)).lightened(0.25), true, ui.lapiz), 12)
		ui.raiz.add_child(l)
		l.reset_size()
		l.position = c - l.size * 0.5
		l.create_tween().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(1.6)
		l.get_tree().create_timer(2.2).timeout.connect(l.queue_free)
		u.bita.ev("toca", {"que": "firma_" + q})
	await u.espera(1.9)
	d.son.corta("h_lapiz")
	m.cierra()
	j.visible = true
	await u.abre_libreta(true)

func _nadie() -> void:
	for s in u.g.sosp:
		s.tachado = true
	var o: Vector3 = d.sala.nodo.position
	var yo := o + Vector3(0.2, 0.05, 1.4)
	j.llevar(yo, 0.0)
	d.quitar("walter")
	d.actores.erase("walter")
	var pos := {"nour": Vector3(-0.8, 0.05, 0.1), "kai": Vector3(0.5, 0.05, -0.1), "theo": Vector3(1.6, 0.05, 0.6), "zara": Vector3(-1.7, 0.05, 0.9)}
	for q in pos:
		var p: Persona = d.actores[q]
		p.position = o + pos[q]
		p.rotation.y = d.mirar_hacia(p.position, yo)
		p.mirar_a = j
		p.porte.ritmo = 0.0
	j.cuerpo.rotation.y = 0.0
	d.son.musica("musica_noche", -20, true, 1.0)
	await u.platica(u.T.fiesta.nadie)
	ui.cierra()

# ================================================================ quién sale en todas

func _rompecabezas() -> void:
	var f := Papel.velo(ui, 0.86)
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var par := ui.parado()
	var fs: Array = u.fotos.slice(0, 6)
	if fs.is_empty():
		await Papel.quita(ui, f)
		return
	var cab := ui.sombra(ui.letra(u.T.fiesta.pide, 42, HoraUI.BLANCO, true, ui.negra), 10)
	cab.size = Vector2(W, 60)
	cab.position = Vector2(0, 26 if not par else 90)
	f.add_child(cab)
	ui.bita.leyo(u.T.fiesta.pide)
	var col := 2 if par else mini(3, ceili(fs.size() / 2.0) if fs.size() > 3 else fs.size())
	var fil := ceili(fs.size() / float(col))
	var y0 := 96.0 if not par else 170.0
	var cw := minf((W - 50.0) / col - 16.0, ((H - y0 - 30.0) / fil - 46.0) * 1.6)
	var ch := cw / 1.6
	var ptos := {}
	var cartas := []
	for i in fs.size():
		var p := Control.new()
		p.size = Vector2(cw + 20, ch + 42)
		p.pivot_offset = p.size * 0.5
		var c := i % col
		var r := i / col
		var ult := fs.size() - r * col
		var nc := mini(col, ult)
		p.position = Vector2(W * 0.5 + (c - (nc - 1) * 0.5) * (cw + 32) - p.size.x * 0.5, y0 + r * (ch + 52))
		p.rotation = deg_to_rad([-2.0, 1.4, -0.8, 2.1, -1.5, 0.9][i])
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.draw.connect(func():
			p.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.35), 4), Rect2(Vector2(4, 7), p.size))
			p.draw_style_box(HoraUI.caja(Color("fbf7ee"), 3), Rect2(Vector2.ZERO, p.size))
			p.draw_texture_rect(fs[i].img, Rect2(10, 10, cw, ch), false)
			p.draw_string(ui.lapiz, Vector2(12, ch + 34), str(fs[i].titulo), HORIZONTAL_ALIGNMENT_LEFT, cw, 24, Color("4a4a52"))
			var rr: Rect2 = fs[i].r
			var q := Rect2(Vector2(10, 10) + rr.position * Vector2(cw, ch), rr.size * Vector2(cw, ch))
			if ptos.has(i):
				p.draw_texture_rect(ui.tex("circulo"), q.grow(12), false, Papel.CRUZ)
			elif p.has_meta("pista"):
				p.draw_rect(q.grow(6), Color(1, 0.9, 0.4, 0.25 + 0.2 * sin(ui.bita.t * 5.0)), false, 4))
		f.add_child(p)
		cartas.append(p)
		p.scale = Vector2(0.4, 0.4)
		p.modulate.a = 0.0
		var w := p.create_tween()
		w.tween_interval(0.10 * i)
		w.tween_callback(func(): Jugo.toca("papel", -10, 1.0 + 0.05 * i))
		w.tween_property(p, "modulate:a", 1.0, 0.1)
		w.parallel().tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var sel := [-1, Vector2.ZERO]
	for i in cartas.size():
		cartas[i].gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				sel[0] = i
				sel[1] = ev.position)
	u.bita.modo("juega")
	var meta := mini(3, fs.size())
	var t := 0.0
	var fallos := 0
	ui.espera = {"tipo": "fotos", "n": fs.size(), "largo": 60, "cb": func(_i):
		for k in fs.size():
			if not ptos.has(k):
				sel[0] = k
				var r2: Rect2 = fs[k].r
				sel[1] = Vector2(10, 10) + (r2.position + r2.size * 0.5) * Vector2(cw, ch)
				break}
	while ptos.size() < meta:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 22.0 and cab.text == str(u.T.fiesta.pide):
			cab.text = "Mira al fondo."
		if t > 42.0:
			for p in cartas:
				p.set_meta("pista", 1)
				p.queue_redraw()
		if sel[0] < 0:
			continue
		var i: int = sel[0]
		var p: Control = cartas[i]
		var rr: Rect2 = fs[i].r
		var q := Rect2(Vector2(10, 10) + rr.position * Vector2(cw, ch), rr.size * Vector2(cw, ch)).grow(20)
		u.bita.ev("toca", {"que": "foto"})
		if q.has_point(sel[1]) and not ptos.has(i):
			ptos[i] = 1
			Jugo.toca("h_lapiz", -3, 1.1)
			Jugo.racha("fotos", "bien", -7, 6, 60.0)
			Jugo.vibra(20)
			p.queue_redraw()
			cab.text = ["", "¿Quién es?", "Otra vez él.", "En todas."][ptos.size()]
		elif not ptos.has(i):
			fallos += 1
			Jugo.toca("toque", -8, 0.6)
			ui.salta("Sale en una.", p.get_global_transform() * sel[1], HoraUI.MAL, 34)
		sel[0] = -1
	ui.espera = {}
	d.son.corta("h_lapiz")
	u.bita.ev("resuelve", {"t": snappedf(t, 0.1), "fallos": fallos})
	u.bita.modo("mira")
	await u.espera(0.5)
	# de cerca, una por una, con lo que solo él sabía
	for p in cartas:
		p.queue_free()
	cab.text = ""
	d.son.musica("", -20, true, 0.2)
	var g := TextureRect.new()
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var lg := minf(W * 0.8, H * 0.62)
	g.size = Vector2(lg, lg)
	g.position = Vector2((W - lg) * 0.5, 40 if not par else 180)
	f.add_child(g)
	var pie := ui.sombra(ui.letra("", 38, HoraUI.PAPEL, true, ui.lapiz), 8)
	pie.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pie.size = Vector2(W - 60, 120)
	pie.position = Vector2(30, g.position.y + lg + 22)
	f.add_child(pie)
	for i in fs.size():
		var at := AtlasTexture.new()
		at.atlas = fs[i].img
		var tam: Vector2 = fs[i].img.get_size()
		var r2: Rect2 = fs[i].r
		var c := (r2.position + r2.size * Vector2(0.5, 0.42)) * tam
		var l := clampf(r2.size.y * tam.y * 1.05, 60.0, tam.y)
		at.region = Rect2((c - Vector2(l, l) * 0.5).clamp(Vector2.ZERO, tam - Vector2(l, l)), Vector2(l, l))
		g.texture = at
		var r3: String = u.g.raras[i] if i < u.g.raras.size() else ""
		pie.text = ("Sabe " + r3 + ".") if r3 != "" else ""
		ui.bita.leyo(pie.text)
		Jugo.toca("h_camara", -3, 1.0)
		Jugo.toca("campana" if false else "balon", -10, 0.6)
		g.pivot_offset = g.size * 0.5
		g.scale = Vector2(1.06, 1.06)
		g.create_tween().tween_property(g, "scale", Vector2.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		await ui.pausa(1.15 if i < 2 else 0.85)
	u.g.sexta = "walter"
	await Papel.quita(ui, f)

func _corre() -> void:
	var F: Dictionary = u.T.fiesta
	var sabe: bool = u.g.saludos.size() >= 2 or u.g.confronto
	d.son.musica("musica_tension", -16, true, 0.3)
	await u.platica(F.ya_nombre if sabe else F.ya)
	await u.platica(F.camion)
	ui.cierra()
	await d.ui.fundido(1.0, 0.25)
