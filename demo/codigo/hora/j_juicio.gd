extends JuegoHora
## ¡Protesto!: ves un cuarto unos segundos. Luego el testigo declara y tú brincas cuando dice algo que no era.
## El cuarto se arma distinto cada vez, así que las mentiras también.

## clave: [opción A, opción B], frase con {x}, y lo que se corrige
const COSAS := {
	"lampara": ["La lámpara estaba {x}.", ["prendida", "apagada"]],
	"reloj": ["El reloj marcaba las {x}.", ["nueve y diez", "cuatro en punto"]],
	"silla": ["La silla estaba {x}.", ["tirada", "de pie"]],
	"taza": ["La taza de la mesa era {x}.", ["roja", "azul"]],
	"paraguas": ["El paraguas estaba {x}.", ["abierto", "cerrado"]],
	"libros": ["Había {x} libros en la mesa.", ["tres", "seis"]],
	"cuadro": ["El cuadro estaba {x}.", ["chueco", "derecho"]],
	"planta": ["La planta estaba {x}.", ["en el piso", "en la repisa"]],
	"maleta": ["La maleta estaba {x}.", ["debajo de la mesa", "junto a la puerta"]],
	"pato": ["El pato de hule era {x}.", ["amarillo", "verde"]]}
const DUENO := ["Yo no toqué nada.", "Entré por mi paraguas.", "Eran las cuatro y soy buena persona.", "Yo colecciono patos."]
var _v := {}                     # qué opción quedó en cada cosa
var _cuarto: Node3D
var _boton: Button
var _dijo := false
var _barra := 0.0
var _capa3: Control
var _frase := ""

func entra(hora: float) -> void:
	await u.entra("tribunal", hora, "atril", ["cdbfa8", 0.7])
	d.son.ambientes({"platica": -30.0})
	var o: Vector3 = d.sala.nodo.position
	var r := u.pon("ravi", o + d.sala.marcas.ravi[0], 0.0)
	j.llevar(r.position + Vector3(-0.2, 0, 1.4), 0.0)
	r.rotation.y = d.mirar_hacia(r.position, j.global_position)
	r.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, r.position)
	d.poner_en("nour", "juez", "Sentado").mirar_a = null
	_testigo()
	Barrendero.pon(u, o + Vector3(3.6, 0.05, 3.4), -0.6, "barre")
	u.abre(0.4)

func _testigo() -> void:
	var t := u.pon("testigo", d.marca("testigo"), d.sala.marcas.testigo[1], "Sentado") if false else null
	if not d.actores.has("testigo"):
		d.actores.testigo = null
		d.actores.erase("testigo")
		var q := d.al_asiento(d.marca("testigo"), d.sala.marcas.testigo[1])
		t = d.poner("testigo", q[0], q[1], "Sentado", "g13")
		t.mirar_a = null

# ---------------------------------------------------------------- el cuarto

func _arma_cuarto() -> void:
	if is_instance_valid(_cuarto):
		_cuarto.queue_free()
	_v = {}
	for k in COSAS:
		_v[k] = u.rng.randi() % 2
	_cuarto = Node3D.new()
	d.add_child(_cuarto)
	_cuarto.position = Vector3(3000, 0, 120)
	var o := Obra.new("Escena", 77)
	var w := 6.4
	var h := 2.9
	var f := 5.0
	o.piso(w, f, "piso", Color("8a6040"))
	o.techo(w, f, h, "yeso", Color("e6dccb"))
	o.cuarto(w, f, h, [], [], [], [], "yeso", Color("5f7f7a"), 1.0, Color("6b452e"))
	o.puerta(Vector3(2.45, 0, -f / 2 + 0.06), 0, 0.95, 2.1)
	o.alfombra(Vector3(0, 0, -0.5), 3.4, 2.2, Color("7a2a3a"))
	o.mesa(Vector3(0, 0, -1.1), 0, 1.9, 0.8, 0.75, Color("6b452e"))
	o.librero(Vector3(-2.55, 0, -f / 2 + 0.2), 0, 1.1, 2.0, Color("5e3d27"))
	# repisa
	o.en(Vector3.ZERO)
	o.caja("roble", Vector3(1.35, 1.35, -f / 2 + 0.16), Vector3(1.0, 0.05, 0.26), Color("6b452e"))
	# reloj
	var hr: Array = [[9, 10], [4, 0]][_v.reloj]
	o.reloj(Vector3(0.0, 2.05, -f / 2 + 0.05), 0, hr[0], hr[1], 0.27)
	# silla
	if _v.silla == 1:
		o.silla(Vector3(0.0, 0, -0.35), 0.0, Color("4a3020"), Color("c08a2e"))
	# taza
	o.en(Vector3(0.62, 0.75, -0.95))
	o.cil("liso", Vector3.ZERO, 0.06, 0.075, 0.15, [Color("c22a34"), Color("2a62b8")][_v.taza], 18)
	# libros
	o.en(Vector3(-0.55, 0.75, -1.1))
	for i in [3, 6][_v.libros]:
		o.caja("liso", Vector3(0.012 * ((i * 5) % 4 - 1.5), i * 0.055, 0.0), Vector3(0.30, 0.05, 0.22), [Color("8c1f2f"), Color("2f4a6e"), Color("e8e2d2"), Color("2f5a45"), Color("c08a2e"), Color("5a4470")][i])
	# planta
	o.pieza("potted_plant_04", Vector3(1.35, 1.375, -f / 2 + 0.2) if _v.planta == 1 else Vector3(1.75, 0.0, -1.7), 0.4, 0.34)
	# maleta
	o.pieza("vintage_suitcase", Vector3(-0.15, 0.0, -1.15) if _v.maleta == 0 else Vector3(1.85, 0.0, -2.0), 0.2, 0.62)
	# pato
	o.en(Vector3(0.16, 0.75, -0.86))
	var cp: Color = [Color("ffd23c"), Color("4fae4a")][_v.pato]
	o.cil("liso", Vector3(0, 0.0, 0), 0.105, 0.080, 0.105, cp, 20)
	o.cil("liso", Vector3(0.055, 0.095, 0.03), 0.064, 0.050, 0.10, cp, 18)
	o.caja("liso", Vector3(0.135, 0.125, 0.05), Vector3(0.06, 0.02, 0.05), Color("f07a2a"))
	o.cil("liso", Vector3(0.09, 0.155, 0.075), 0.010, 0.010, 0.012, Color("1b1d24"), 10)
	# paraguas
	if _v.paraguas == 0:
		o.en(Vector3(-1.75, 0.42, -0.3))
		var incl := Basis(Vector3.RIGHT, 1.05) * Basis(Vector3.UP, 0.4)
		o.cil("tela", Vector3(0, 0, 0), 0.62, 0.03, 0.26, Color("b3202e"), 8, incl)
		o.cil("roble", Vector3(0, -0.02, 0), 0.012, 0.012, 0.05, Color("3a2a1c"), 8, incl)
	else:
		o.en(Vector3(-1.85, 0.0, -1.9))
		o.cil("tela", Vector3(0, 0.05, 0), 0.02, 0.055, 0.62, Color("b3202e"), 12, Basis(Vector3.BACK, 0.16))
		o.cil("roble", Vector3(-0.107, 0.66, 0), 0.012, 0.012, 0.16, Color("3a2a1c"), 8, Basis(Vector3.BACK, 0.16))
	# lámpara de mesa
	o.en(Vector3(-0.05, 0.75, -1.35))
	o.cil("laton", Vector3.ZERO, 0.075, 0.06, 0.02, Color("b9975a"), 18)
	o.cil("laton", Vector3.ZERO, 0.010, 0.010, 0.32, Color("b9975a"), 8)
	o.cil("luz" if _v.lampara == 0 else "tela", Vector3(0, 0.28, 0), 0.16, 0.10, 0.20, Color("ffdf9a") if _v.lampara == 0 else Color("4f4a40"), 20)
	o.en(Vector3.ZERO)
	if _v.lampara == 0:
		o.foco(Vector3(-0.05, 1.25, -1.2), Color("ffc87a"), 1.5, 3.4)
	o.foco(Vector3(0.0, 2.6, 0.6), Color("fff0dc"), 3.4, 8.5)
	o.foco(Vector3(-1.6, 2.2, -0.9), Color("ffe6c4"), 1.8, 4.5)
	o.foco(Vector3(1.6, 2.2, -0.9), Color("ffe6c4"), 1.8, 4.5)
	var n := pieza(o)
	_cuarto.add_child(n)
	# lo que gira se arma aparte: el cuadro y la silla tirada
	var oc := Obra.new("Cuadro", 5)
	oc.en(Vector3.ZERO)
	oc.cuadro(Vector3.ZERO, 0, 0.9, 0.65, 0)
	var c := pieza(oc)
	_cuarto.add_child(c)
	c.position = Vector3(-1.15, 1.85, -f / 2 + 0.06)
	c.rotation.z = 0.24 if _v.cuadro == 0 else 0.0
	if _v.silla == 0:
		var os := Obra.new("Silla", 6)
		os.en(Vector3.ZERO)
		os.silla(Vector3.ZERO, 0, Color("4a3020"), Color("c08a2e"))
		var s := pieza(os)
		_cuarto.add_child(s)
		s.position = Vector3(0.75, 0.24, -0.15)
		s.rotation = Vector3(-PI / 2, 0.5, 0)

# ---------------------------------------------------------------- jugar

func juega() -> Dictionary:
	await d.ui.fundido(1.0, 0.25)
	_arma_cuarto()
	var o := _cuarto.position
	j.visible = false
	var m := Mirador.new()
	m.u = u
	u.add_child(m)
	var par := ui.parado()
	m.fov = 50.0 if not par else 58.0
	m.gira_solo = false
	m.rango = [-0.75, 0.75]
	m._pitch = -0.10              # el reloj de la pared queda abajo del letrero
	var seg: float = [17.0, 13.0, 9.0][nivel]
	await m.abre(o + Vector3(0, 1.62, 1.75 if not par else 2.0), 0.0, {}, "Mira bien. Tienes %d segundos." % int(seg), false)
	ui.espera = {}
	d.son.musica("musica_tension", -20, true, 0.3)
	d.ui.fundido(0.0, 0.2)
	var t := seg
	while t > 0.0:
		var dt := await cuadro()
		if get_tree().paused:
			continue
		t -= dt
		cabeza({"t": "", "seg": t / seg})
		if t < 3.2 and int(t + dt) != int(t):
			Jugo.toca("bip", -12, 0.9)
	limpia()
	m.cierra()
	Jugo.toca("h_farol", -4)
	await d.ui.fundido(1.0, 0.08)
	j.visible = true
	d.son.musica("", -20, true, 0.4)
	return await _juicio()

func _juicio() -> Dictionary:
	var os: Vector3 = d.sala.nodo.position
	var te: Persona = d.actores.testigo
	j.llevar(d.marca("atril"), d.sala.marcas.atril[1])
	j.fijo = true
	d.actores.ravi.mirar_a = null
	d.quitar("walter")
	d.actores.erase("walter")
	Barrendero.pon(u, os + Vector3(4.2, 0.05, 4.8), -0.4, "barre")
	var ct := te.global_position + Vector3(0, 1.0, 0)
	var fr := te.frente_cara()
	fr.y = 0.0
	fr = fr.normalized()
	var par := ui.parado()
	camara(ct + fr * (1.9 if not par else 2.4) + fr.cross(Vector3.UP) * 0.45 + Vector3(0, 0.12, 0), ct + Vector3(0, 0.02 if not par else -0.3, 0) + fr.cross(Vector3.UP) * (0.42 if not par else 0.0), 40.0 if not par else 46.0)
	await d.ui.fundido(0.0, 0.3)
	# ocho declaraciones: cuántas son mentira depende del nivel
	var claves: Array = COSAS.keys()
	claves.shuffle()
	claves = claves.slice(0, 8)
	var nm: int = [3, 4, 4][nivel]
	var miente := []
	for i in 8:
		miente.append(i < nm)
	miente.shuffle()
	if miente[0]:
		var q := miente.find(false)
		miente[q] = true
		miente[0] = false
	var lista := []
	var cazadas := 0
	var falsas := 0
	_capa3 = Control.new()
	_capa3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa3.draw.connect(_pinta)
	capa().add_child(_capa3)
	_boton = ui.boton("¡PROTESTO!", func(): _dijo = true, HoraUI.SABOR.cuerpo, 44)
	_boton.custom_minimum_size = Vector2(420, 112)
	_boton.position = Vector2(ui.raiz.size.x * 0.5 - 210, ui.raiz.size.y - (140 if not par else 270))
	capa().add_child(_boton)
	ui.grande("Protesta cuando mienta", "", 1.0)
	await u.espera(0.9)
	u.bita.modo("juega")
	oye = true
	for i in 8:
		var k: String = claves[i]
		var op: int = _v[k] if not miente[i] else 1 - _v[k]
		_frase = str(COSAS[k][0]).format({"x": COSAS[k][1][op]})
		u.bita.leyo(_frase)
		_dijo = false
		Persona.habla_texto = _frase
		Persona.habla_inicio = Persona.ahora()
		te.hablando = true
		te.gesto = ["", "duda", ""][i % 3]
		Jugo.toca("letra", -10, 0.8)
		var T_: float = [4.4, 3.4, 2.6][nivel]
		var t := 0.0
		var plan := 99.0
		if auto:
			var acierta: bool = u.rng.randf() < {"bien": [0.95, 0.86, 0.76][nivel], "mal": 0.58, "nada": 1.0}[auto.habil]
			if (miente[i] == acierta) and auto.habil != "nada":
				plan = T_ * u.rng.randf_range(0.45, 0.85)
		while t < T_ and not _dijo:
			var dt := await cuadro()
			if get_tree().paused:
				continue
			t += dt
			_barra = 1.0 - t / T_
			_capa3.queue_redraw()
			cabeza({"t": "", "de": 8, "lista": lista})
			if t > plan:
				_dijo = true
		te.hablando = false
		if _dijo:
			Jugo.toca("martillo", -1)
			Jugo.sacude(0.7)
			Jugo.vibra(45)
			u.bita.ev("toca", {"que": "protesto"})
			if miente[i]:
				cazadas += 1
				lista.append(true)
				Jugo.racha("protesto", "bien", -9, 8, 40.0)
				te.gesto = "sorpresa"
				ui.salta("¡A lugar!", ui.raiz.size * Vector2(0.5, 0.30), HoraUI.BIEN, 84)
				_frase = "Era: %s." % COSAS[k][1][_v[k]]
			else:
				falsas += 1
				lista.append(false)
				Jugo.toca("mal", -10)
				ui.salta("No ha lugar.", ui.raiz.size * Vector2(0.5, 0.30), HoraUI.MAL, 66)
				_frase = "Sí estaba así."
		else:
			lista.append(not miente[i])
			if miente[i]:
				Jugo.toca("mal", -14, 0.9)
				ui.salta("Mentira.", ui.raiz.size * Vector2(0.5, 0.30), HoraUI.MAL, 56)
				_frase = "Era: %s." % COSAS[k][1][_v[k]]
			else:
				Jugo.toca("toque", -12, 1.2)
		_barra = 0.0
		cabeza({"lista": lista})
		_capa3.queue_redraw()
		await u.espera(0.95 if _dijo or miente[i] else 0.28)
	oye = false
	j.fijo = false
	_boton.queue_free()
	limpia()
	if is_instance_valid(_cuarto):
		_cuarto.queue_free()
	var bien := lista.count(true)
	var meta: int = [6, 6, 7][nivel]
	var gano := bien >= meta
	return {"gano": gano, "cerca": absi(bien - meta) <= 1, "p": bien / 8.0, "grande": "%d de %d mentiras" % [cazadas, nm], "chico": ("Y %s de más." % (["", "una protesta", "dos protestas", "tres protestas"][mini(falsas, 3)])) if falsas > 0 else "Ni una protesta de más.", "dato": {"n": cazadas, "m": nm}}

func _pinta() -> void:
	if _frase == "":
		return
	var W := _capa3.size.x
	var y := _boton.position.y - 66.0
	_texto("«%s»" % _frase if not _frase.begins_with("Era") and not _frase.begins_with("Sí") else _frase, Vector2(W * 0.5, y), 42 if not ui.parado() else 34, HoraUI.BLANCO, ui.negra, _capa3)
	if _barra > 0.0:
		var L := minf(520.0, W - 90.0)
		_capa3.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.45), 6), Rect2(W * 0.5 - L * 0.5 - 3, y + 19, L + 6, 14))
		_capa3.draw_style_box(HoraUI.caja(HoraUI.SOL, 5), Rect2(W * 0.5 - L * 0.5, y + 22, maxf(L * _barra, 9), 8))

func _pulsa(si: bool) -> void:
	super(si)
	# la barra o Enter también protestan (el botón ya tiene su propio toque)
	if si and oye and (Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_ENTER)):
		_dijo = true

func termina() -> void:
	if is_instance_valid(_cuarto):
		_cuarto.queue_free()
	limpia()

func despues(r: Dictionary) -> void:
	var rv: Persona = d.actores.ravi
	j.llevar(rv.position + Vector3(-0.2, 0, 1.4), 0.0)
	rv.rotation.y = d.mirar_hacia(rv.position, j.global_position)
	rv.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, rv.position)
	await super(r)

func para_foto() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	d.quitar("nour")
	d.actores.erase("nour")
	return {"ids": ["ravi", "nour"], "centro": o + Vector3(0, 0.05, -1.2), "cam": o + Vector3(-0.5, 1.5, 2.2), "barre": [o + Vector3(2.9, 0.05, -3.4), PI * 0.95, "barre"]}
