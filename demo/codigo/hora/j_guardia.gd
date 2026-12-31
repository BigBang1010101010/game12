extends JuegoHora
## La guardia: cuatro camas, ocho pacientes, un minuto. Se toca una cama para acercarse, se ve cómo respira
## y se decide: atender o seguir. El que grita casi nunca es el urgente; el grave se va quedando callado.
## Es un simulacro con actores, y los casos son generales: no sustituyen a nadie que sepa medicina.

const CAMAS := [Vector3(-4.2, 0, 1.92), Vector3(-1.4, 0, 1.92), Vector3(1.4, 0, 1.92), Vector3(4.2, 0, 1.92)]
## lim: segundos que aguanta. ve: lo que notas de cerca. corto: cómo sale en la hoja
const CASOS := {
	"tobillo": {"dice": ["¡Me muero! ¡ME MUERO!", "¡Nadie me hace caso!", "¡Es el tobillo! ¡Los dos!"], "ve": ["Respira normal", "Tobillo hinchado", "Grita muy bien"], "resp": 15, "lim": 400, "corto": "el que gritaba"},
	"eleanor": {"dice": ["Estoy bien. Vean a otro.", "Estoy bien.", "..."], "ve": ["Respira 34 veces por minuto", "Labios azules", "No acaba las frases"], "resp": 34, "lim": 27, "corto": "la que decía estar bien"},
	"papel": {"dice": ["Me corté con una hoja.", "Sangró. Una gota.", "¿Me va a quedar cicatriz?"], "ve": ["Respira normal", "Cortada de medio centímetro", "Pide una curita con dibujo"], "resp": 14, "lim": 400, "corto": "el de la hoja"},
	"brazo": {"dice": ["Se me durmió el brazo. Ya se pasa.", "Ha de ser la mochila.", "Me siento... raro."], "ve": ["Suda frío", "Le aprieta el pecho", "Está gris"], "resp": 26, "lim": 31, "corto": "el del brazo dormido"},
	"espera": {"dice": ["Llevo cuarenta minutos esperando.", "Voy a escribir una reseña.", "Cuarenta y uno."], "ve": ["Tiene gripa", "Respira normal", "Trae dos revistas"], "resp": 15, "lim": 400, "corto": "el de la reseña"},
	"azucar": {"dice": ["¿Qué día es? ¿Ya es Navidad?", "Tengo sueño...", "..."], "ve": ["Suda y tiembla", "No sabe dónde está", "Trae pulsera: diabetes"], "resp": 22, "lim": 33, "corto": "la que no sabía qué día era"},
	"nariz": {"dice": ["¡Sangre! ¡Es mi sangre!", "¿Eso es mucho?", "Ya casi no sale."], "ve": ["Le sale de la nariz", "Respira normal", "Se le quita apretando"], "resp": 17, "lim": 170, "corto": "el de la nariz"},
	"cabeza": {"dice": ["¿Dónde estoy? ¿Dónde estoy?", "¿Dónde estoy?", "..."], "ve": ["Se pegó en la cabeza", "Repite lo mismo", "Una pupila más grande"], "resp": 13, "lim": 35, "corto": "el que repetía todo"}}
var _pac := []                    # {id, p: Persona, cama, t, lim, vivo, visto, g: Control}
var _cola := []
var _cerca := -1
var _panel: Control
var _accion := ""
var _mant := 0.0
var _toco := -1
var _aten := 0
var _perd := 0
var _primero := ""
var _primero_id := ""
var _resta := 0.0
var _bip := 0.0
var _b1: Button
var _b2: Button
var _dibujo: Control

func entra(hora: float) -> void:
	await u.entra("practica", hora, "guia", ["c3cdc9", 0.50])
	d.son.ambientes({"sala": -18.0, "platica": -32.0})
	d.m.amb.environment.tonemap_exposure = 1.04   # cuarto blanco: con la luz de los otros se quemaba
	var o: Vector3 = d.sala.nodo.position
	j.llevar(o + Vector3(0.6, 0.05, -0.4), 0.0)
	var a := u.pon("amina", o + Vector3(-0.6, 0.05, -1.0), 0.0)
	a.rotation.y = d.mirar_hacia(a.position, j.global_position)
	a.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, a.position)
	Barrendero.pon(u, o + Vector3(2.8, 0.05, 1.2), PI * 0.9, "foco")
	var e := u.pon("eleanor", o + CAMAS[3] + Vector3(0, 0.12, 0), 0.0, "Sentado")
	e.mirar_a = null
	u.abre(0.4)

func _nuevo(id: String, cama: int) -> void:
	var o: Vector3 = d.sala.nodo.position
	var p: Persona
	if id == "eleanor":
		p = u.pon("eleanor", o + CAMAS[cama] + Vector3(0, 0.12, 0), 0.0, "Sentado")
	else:
		var l := u.presta([CAMAS[cama] + Vector3(0, 0.12, 0)], "Sentado")
		if l.is_empty():
			return
		p = l[0]
		p.rotation.y = 0.0
	p.mirar_a = null
	p.anim.seek(randf() * 2.0)
	var c: Dictionary = CASOS[id]
	_pac.append({"id": id, "p": p, "cama": cama, "t": 0.0, "lim": float(c.lim) * [1.30, 0.92, 0.80][nivel] / (1.0 if auto == null else 1.0), "vivo": true, "visto": false, "dicho": -99.0, "van": 0})

func juega() -> Dictionary:
	_pac = []
	_aten = 0
	_perd = 0
	_primero = ""
	_primero_id = ""
	u.devuelve()
	d.quitar("walter")
	d.actores.erase("walter")
	d.quitar("eleanor")
	d.actores.erase("eleanor")
	var o: Vector3 = d.sala.nodo.position
	var am: Persona = d.actores.amina
	am.position = o + Vector3(-5.2, 0.05, -1.0)
	am.mirar_a = null
	j.fijo = true
	j.visible = false
	# siempre uno que grita, siempre alguien callado; lo demás cambia
	var graves := ["brazo", "azucar", "cabeza"]
	var leves := ["papel", "espera", "nariz"]
	graves.shuffle()
	leves.shuffle()
	var camas := [0, 1, 2, 3]
	camas.shuffle()
	_nuevo("tobillo", camas[0])
	_nuevo("eleanor", camas[1])
	_nuevo(graves[0], camas[2])
	_nuevo(leves[0], camas[3])
	_cola = [graves[1], leves[1], graves[2], leves[2]]
	var par := ui.parado()
	await _vista(0.5)
	_dibujo = Control.new()
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_pinta)
	capa().add_child(_dibujo)
	ui.grande("¿Quién primero?", "Toca a alguien para verlo de cerca.", 1.3)
	u.bita.modo("juega")
	d.son.musica("musica_tension", -21, true, 0.4)
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	_b1 = ui.boton("Mantén para atender", func(): pass, HoraUI.SABOR.cabeza, 29)
	_b1.custom_minimum_size = Vector2(360, 88)
	_b1.position = Vector2(W * 0.5 + (10 if not par else -340), H - (112 if not par else 240))
	_b2 = ui.boton("Otro primero", func(): _accion = "atras", Color("2b3140"), 26)
	_b2.custom_minimum_size = Vector2(230, 88)
	_b2.position = Vector2(W * 0.5 - 240 if not par else W * 0.5 + 34, H - (112 if not par else 240))
	capa().add_child(_b1)
	capa().add_child(_b2)
	_b1.visible = false
	_b2.visible = false
	var SEG: float = [74.0, 57.0, 50.0][nivel]
	_resta = SEG
	_cerca = -1
	_mant = 0.0
	oye = true
	var rob := {"t": 1.2, "i": 0, "plan": []}
	while _resta > 0.0 and (_vivos() > 0 or not _cola.is_empty()):
		var dt := await cuadro()
		if get_tree().paused:
			continue
		_resta -= dt
		_paso(dt)
		cabeza({"t": "Atendidos: %d de 8" % _aten, "seg": _resta / SEG})
		_dibujo.queue_redraw()
		if auto:
			_robot(dt, rob)
		if _cerca >= 0:
			var manda: bool = _b1.button_pressed or (Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE)) or (auto != null and rob.get("man", false))
			if manda:
				_mant += dt / 2.6
				if int(_mant * 8.0) != int((_mant - dt / 2.6) * 8.0):
					Jugo.toca("toque", -14, 0.8 + _mant * 0.5)
				if _mant >= 1.0:
					await _atiende(_cerca)
			else:
				_mant = move_toward(_mant, 0.0, dt * 1.5)
			if _accion == "atras":
				await _aleja()
		_accion = ""
	oye = false
	await u.espera(0.4)
	_b1.queue_free()
	_b2.queue_free()
	limpia()
	d.son.musica("", -20, true, 0.6)
	j.fijo = false
	j.visible = true
	u.devuelve()
	var meta: int = [6, 7, 8][nivel]
	var gano := _aten >= meta
	return {"gano": gano, "cerca": absi(_aten - meta) <= 1, "p": _aten / 8.0, "grande": "%d de 8" % _aten, "chico": "Todos salieron caminando." if _perd == 0 and _aten == 8 else ("Uno se puso mal esperando." if _perd == 1 else ("%d se pusieron mal esperando." % _perd if _perd > 1 else "Faltó tiempo.")),
		"dato": {"n": _aten, "amina": _amina(), "primero": _primero if _primero != "" else "nadie"}}

## Amina felicita por lo que de verdad hiciste: a quién viste primero
func _amina() -> String:
	if _primero_id == "eleanor":
		return "Fuiste con la que no gritaba. Casi nadie va."
	if _primero_id != "" and float(CASOS[_primero_id].lim) < 120.0:
		return "Empezaste por quien no podía esperar. Casi nadie lo ve."
	return "Empezaste por %s. Luego te diste cuenta. Eso salva gente." % _primero

func _vivos() -> int:
	return _pac.filter(func(x): return x.vivo).size()

func _vista(seg: float) -> void:
	var o: Vector3 = d.sala.nodo.position
	var par := ui.parado()
	await camara(o + (Vector3(0, 1.85, -3.4) if not par else Vector3(0, 2.6, -3.75)), o + Vector3(0, 0.98 if not par else 0.55, 2.0), 53.0 if not par else 92.0, seg)

func _paso(dt: float) -> void:
	# cada quien empeora a su ritmo
	_bip -= dt
	for x in _pac:
		if not x.vivo:
			continue
		x.t += dt
		var k: float = x.t / x.lim
		var c: Dictionary = CASOS[x.id]
		if u.bita.t - float(x.dicho) > 6.5 - 2.0 * float(x.id == "tobillo") and _cerca < 0:
			x.dicho = u.bita.t + randf() * 2.0
			x.van += 1
			ui.globo(x.p, c.dice[clampi(int(k * 3.0), 0, 2) if x.lim < 120.0 else mini(int(x.van) - 1, 2)], 3.0, 1.58 + 0.42 * float(int(x.cama) % 2))
		if k >= 1.0:
			x.vivo = false
			_perd += 1
			Jugo.toca("h_robot_mal", -4, 0.7)
			Jugo.sacude(0.4)
			ui.salta("Se puso mal", x.p.global_position + Vector3(0, 1.7, 0), HoraUI.MAL, 46)
			x.p.gesto = "triste"
			_libera(x)
			if _cerca >= 0 and _pac[_cerca] == x:
				_accion = "atras"
	if _bip <= 0.0 and _vivos() > 0:
		var peor := 0.0
		for x in _pac:
			if x.vivo:
				peor = maxf(peor, x.t / x.lim)
		_bip = lerpf(1.1, 0.32, clampf(peor, 0, 1))
		Jugo.toca("bip", -24 + 8.0 * peor, 0.7 + 0.5 * peor)
	# el pecho de cada quien sube y baja a su propia velocidad
	for x in _pac:
		if is_instance_valid(x.p) and x.vivo:
			var r: float = CASOS[x.id].resp / 60.0
			x.p.modelo.position.y = 0.012 * sin(u.bita.t * TAU * r) * (1.8 if r > 0.4 else 1.0)

func _libera(x: Dictionary) -> void:
	# la cama se desocupa y entra quien sigue
	var cama: int = x.cama
	await u.espera(1.2)
	if not is_instance_valid(self) or not oye:
		return
	if is_instance_valid(x.p):
		x.p.modelo.position.y = 0.0
		x.p.visible = false
		if x.id == "eleanor":
			pass
	if not _cola.is_empty():
		_nuevo(_cola.pop_front(), cama)

func _acerca(i: int) -> void:
	var x: Dictionary = _pac[i]
	_cerca = i
	_mant = 0.0
	x.visto = true
	x.p.mirar_a = null
	ui.sin_globos()
	Jugo.toca("toque", -8)
	u.bita.ev("toca", {"que": "cama_" + x.id})
	var q: Vector3 = x.p.global_position
	var par := ui.parado()
	await camara(q + (Vector3(0.40, 1.22, -1.95) if not par else Vector3(0.12, 1.28, -1.9)), q + Vector3(-0.42 if not par else 0.0, 0.86 if not par else 0.98, 0), 40.0 if not par else 56.0, 0.28)
	_b1.visible = true
	_b2.visible = true

func _aleja() -> void:
	_b1.visible = false
	_b2.visible = false
	_cerca = -1
	_mant = 0.0
	await _vista(0.25)

func _atiende(i: int) -> void:
	var x: Dictionary = _pac[i]
	if not x.vivo:
		return
	x.vivo = false
	_aten += 1
	if _primero == "":
		_primero = CASOS[x.id].corto
		_primero_id = x.id
	var grave: bool = x.lim < 120.0
	Jugo.toca("bien", -5, 1.0)
	Jugo.racha("vida", "toque", -8, 8, 60.0)
	Jugo.vibra(25)
	x.p.gesto = "sonrisa"
	ui.salta("¡A tiempo!" if grave and x.t / x.lim > 0.7 else ("Bien visto." if grave else "Listo."), x.p.global_position + Vector3(0, 1.5, 0), HoraUI.BIEN, 52)
	u.bita.ev("atiende", {"id": x.id, "k": snappedf(x.t / x.lim, 0.01)})
	await u.espera(0.45)
	_libera(x)
	await _aleja()

func _pinta() -> void:
	if _cerca < 0:
		# un aro sobre cada cama; se va poniendo rojo solo si ya lo viste de cerca
		for x in _pac:
			if not x.vivo:
				continue
			var s := en_pantalla(x.p.global_position + Vector3(0, 0.45, 0))
			var k: float = clampf(x.t / x.lim, 0.0, 1.0)
			var c := HoraUI.BLANCO if not x.visto else (HoraUI.BIEN if x.lim > 120 else HoraUI.SOL.lerp(HoraUI.MAL, k))
			_dibujo.draw_circle(s, 17, Color(0, 0, 0, 0.4), true, -1.0, true)
			_dibujo.draw_arc(s, 17, -PI / 2, -PI / 2 + TAU * (1.0 - (k if x.visto else 0.0)), 30, c, 6, true)
		return
	var x: Dictionary = _pac[_cerca]
	var c: Dictionary = CASOS[x.id]
	var par := ui.parado()
	var W := _dibujo.size.x
	var pos := Vector2(W * 0.52, 190) if not par else Vector2(40, 190)
	var w := minf(W - pos.x - 40, 560.0)
	# lo que notas, en papel de expediente
	_dibujo.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.3), 10), Rect2(pos + Vector2(4, 7), Vector2(w, 250)))
	_dibujo.draw_style_box(HoraUI.caja(Color("fbfdfb"), 8), Rect2(pos, Vector2(w, 250)))
	for i in 3:
		var y := pos.y + 52 + i * 50
		_dibujo.draw_string(ui.negra if i == 0 else ui.fuente, Vector2(pos.x + 28, y), str(c.ve[i]), HORIZONTAL_ALIGNMENT_LEFT, w - 50, 31, Color("1b1d24"))
	# su respiración, dibujada
	var pts := PackedVector2Array()
	var r: float = c.resp / 60.0
	for i in 60:
		var q := i / 59.0
		pts.append(Vector2(pos.x + 28 + q * (w - 56), pos.y + 212 - 22.0 * pow(maxf(0.0, sin((u.bita.t - (1.0 - q) * 6.0) * TAU * r)), 1.4)))
	_dibujo.draw_polyline(pts, HoraUI.MAL if r > 0.38 else Color("1d8391"), 5, true)
	if _mant > 0.0:
		var b := _b1.position + Vector2(0, _b1.size.y + 8)
		_dibujo.draw_style_box(HoraUI.caja(Color(1, 1, 1, 0.95), 5), Rect2(b, Vector2(_b1.size.x * clampf(_mant, 0, 1), 10)))

func _input(ev: InputEvent) -> void:
	super(ev)
	if not oye or ui.ocupado or _cerca >= 0:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var mejor := -1
		var md := 130.0
		for i in _pac.size():
			if _pac[i].vivo:
				var s := en_pantalla(_pac[i].p.global_position + Vector3(0, 0.8, 0))
				if s.distance_to(ev.position) < md:
					md = s.distance_to(ev.position)
					mejor = i
		if mejor >= 0:
			_acerca(mejor)
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode >= KEY_1 and ev.physical_keycode <= KEY_4:
		var l := range(_pac.size()).filter(func(i): return _pac[i].vivo)
		l.sort_custom(func(a, b): return _pac[a].cama > _pac[b].cama)
		var k: int = ev.physical_keycode - KEY_1
		if k < l.size():
			_acerca(l[k])

func _robot(dt: float, r: Dictionary) -> void:
	if auto.habil == "nada":
		return
	r.t -= dt
	if r.t > 0.0:
		return
	if _cerca >= 0:
		if r.get("man", false):
			if not _pac[_cerca].vivo:
				r.man = false
			return
		var x: Dictionary = _pac[_cerca]
		var grave: bool = x.lim < 120.0
		# si es leve y todavía hay alguien sin ver, sigue buscando
		var sin_ver := _pac.any(func(y): return y.vivo and not y.visto)
		if grave or not sin_ver or u.rng.randf() < (0.15 if auto.habil == "bien" else 0.6):
			r.man = true
		else:
			_accion = "atras"
		r.t = 0.7
	else:
		r.man = false
		var l := range(_pac.size()).filter(func(i): return _pac[i].vivo)
		if l.is_empty():
			r.t = 0.5
			return
		var nv := l.filter(func(i): return not _pac[i].visto)
		var i: int = nv[u.rng.randi() % nv.size()] if not nv.is_empty() else l.reduce(func(a, b): return a if _pac[a].lim - _pac[a].t < _pac[b].lim - _pac[b].t else b)
		_acerca(i)
		r.t = 1.6 if auto.habil == "bien" else 2.6

func despues(r: Dictionary) -> void:
	var o: Vector3 = d.sala.nodo.position
	j.llevar(o + Vector3(0.6, 0.05, -0.4), 0.0)
	var a := u.pon("amina", o + Vector3(-0.5, 0.05, -1.0), 0.0)
	a.rotation.y = d.mirar_hacia(a.position, j.global_position)
	a.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, a.position)
	await super(r)

func para_foto() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	d.quitar("eleanor")
	d.actores.erase("eleanor")
	return {"ids": ["amina", "eleanor"], "centro": o + Vector3(-0.4, 0.05, 0.2), "cam": o + Vector3(-0.2, 1.45, -3.2), "barre": [o + Vector3(2.7, 0.05, 1.3), PI * 0.05, "foco"]}
