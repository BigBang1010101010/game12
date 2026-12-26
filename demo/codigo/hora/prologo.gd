extends RefCounted
## Los primeros minutos: la hoja en la puerta, la persecución y la vuelta de 360 grados en la estatua.
## La persona manda desde el segundo 6; nadie explica nada que se pueda jugar.

const PUERTA_X := -0.42                     # del punto de la puerta al centro de sus hojas
const PIE := Vector3(-31.6, 1.92, 6.1)      # el zapato de bronce de la estatua: ahí se atora la hoja
var u: UnDia
var ui: HoraUI
var d: Director

func correr(x: UnDia) -> void:
	u = x
	ui = u.ui
	d = u.d
	var p: Array = load("res://demo/codigo/hora/portada.gd").donde(u)
	var af: Vector3 = p[2]
	var puerta := d.m.punto("puerta_dormitorio")
	d.m.poner_hora(8.0)
	Partida.v.erase("patin")
	u.arregla_montones()
	u.montones.visible = true
	await d.ui.fundido(1.0, 0.25)
	d.son.musica("", -20, true, 0.4)
	# negro y lápiz
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	ui.raiz.add_child(v)
	d.j.llevar(p[0] + af * 0.9, atan2(af.x, af.z))
	d.j.persona.tocar("Quieto", 0.0)
	for t in u.T.apertura:
		var l := ui.letra(str(t), 58, HoraUI.PAPEL, true, ui.lapiz)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.visible_characters = 0
		v.add_child(l)
		u.bita.leyo(str(t))
		Jugo.toca("h_lapiz", -4, randf_range(0.95, 1.1))
		var c := 0.0
		while c < l.text.length():
			await u.get_tree().process_frame
			c += u.get_process_delta_time() * 24.0
			l.visible_characters = int(c)
		d.son.corta("h_lapiz")
		await u.espera(0.45)
	await u.espera(0.35)
	# la hoja está pegada en tu puerta
	var hoja := HojaVolante.nueva(1.25)
	d.add_child(hoja)
	var en := puerta + af * 0.02 + af.cross(Vector3.UP) * PUERTA_X + Vector3(0, 1.50, 0)
	hoja.global_position = en
	hoja.global_basis = Basis(af.cross(Vector3.UP), af, Vector3.UP).orthonormalized() if false else Basis.looking_at(-Vector3.UP, af)
	hoja.temblor = 0.6
	var lado := af.cross(Vector3.UP)
	d.cine.look_at_from_position(p[0] + af * 2.5 + lado * -0.95 + Vector3(0, 1.75, 0), en + Vector3(0, -0.12, 0))
	d.cine.fov = 38
	d.cine.current = true
	d.retrato.sujeto = null
	d.son.ambientes({"aves_viento": -15.0})
	v.create_tween().tween_property(v, "modulate:a", 0.0, 0.5)
	v.get_tree().create_timer(0.6).timeout.connect(v.queue_free)
	d.ui.fundido(0.0, 0.5)
	await u.espera(0.35)
	var jalo := [false]
	u.usa("Arrancarla", func(): jalo[0] = true)
	ui.espera = {"tipo": "seguir", "n": 1, "largo": 10, "cb": func(_i): jalo[0] = true}
	u.bita.modo("juega")
	ui._tocado = false
	while not jalo[0]:
		await u.get_tree().process_frame
		ui.accion("Arrancarla")
		if ui._tocado:
			jalo[0] = true
	ui.espera = {}
	u._acc_f = Callable()
	u._acc_txt = ""
	Jugo.toca("papel", -2)
	hoja.temblor = 0.0
	d.j.persona.tocar("Tomar", 0.1)
	await u.espera(0.18)
	Jugo.toca("h_viento", -1)
	d.j.persona.gesto = "sorpresa"
	# el viento gana
	var cam := Rutas.camino(p[0] + af * 3.0, Vector3(-34, 0, 6))
	var s0: Vector3 = _en(cam, 8.0)
	hoja.vuela(s0 + Vector3(0, 0.12, 0), 1.25, 2.2)
	await u.espera(0.22)
	ui.salta("¡Eh!", d.j.global_position + Vector3(0, 1.9, 0), HoraUI.SOL, 60)
	d.j.persona.tocar("Quieto", 0.2)
	d.j.persona.gesto = ""
	d.j.llevar(p[0] + af * 0.9, atan2(-af.x, -af.z))
	d.son.musica("h_persecucion", -14, true, 0.3)
	await _persigue(hoja, cam)

static func _en(c: PackedVector3Array, s: float) -> Vector3:
	var a := 0.0
	for i in range(1, c.size()):
		var l := c[i].distance_to(c[i - 1])
		if a + l >= s:
			return c[i - 1].lerp(c[i], (s - a) / l)
		a += l
	return c[-1]

static func _largo(c: PackedVector3Array) -> float:
	var a := 0.0
	for i in range(1, c.size()):
		a += c[i].distance_to(c[i - 1])
	return a

## Metros recorridos del camino en el punto más cercano a p
static func _s(c: PackedVector3Array, p: Vector3) -> float:
	var a := 0.0
	var mejor := INF
	var r := 0.0
	for i in range(1, c.size()):
		var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), c[i - 1], c[i])
		var dd := q.distance_to(Vector3(p.x, 0, p.z))
		if dd < mejor:
			mejor = dd
			r = a + c[i - 1].distance_to(q)
		a += c[i].distance_to(c[i - 1])
	return r

func _persigue(hoja: HojaVolante, cam: PackedVector3Array) -> void:
	var j := u.j
	var t0 := u.bita.t
	u.manda(true)
	ui.hud(true)
	ui.reloj("7:58", -1)
	ui.marcas = [{"p": hoja, "icono": "hoja", "color": Color("c98a1e")}]
	u.meta_viaje = hoja
	ui.aviso("Se fue. ¡Córrele!" if ui.tactil else "Se fue. ¡Córrele! W A S D y Shift.")
	# tres brincos a pie: casi, casi, casi
	var saltos: Array[float] = [8.0, 19.0, 33.0]
	var kai: Persona = null
	for i in saltos.size():
		var q: Vector3 = _en(cam, saltos[i])
		while hoja.vuela_ya:
			await u.get_tree().process_frame
		while Vector2(j.global_position.x - hoja.global_position.x, j.global_position.z - hoja.global_position.z).length() > 1.7:
			await u.get_tree().process_frame
			hoja._m.rotation.x = 0.15 * sin(u.bita.t * 11.0)
		Jugo.toca("h_viento", -5, 1.1 + 0.1 * i)
		ui.salta(["¡Casi!", "¡Otra vez!", "¡No!"][i], hoja.global_position + Vector3(0, 0.6, 0), HoraUI.SOL, 52)
		u.bita.ev("toca", {"que": "casi"})
		if i == 1:
			# el tenis
			j.persona.tocar("Agacharse", 0.1)
			j.fijo = true
			Jugo.toca("choque", -10, 1.3)
			Jugo.sacude(0.5)
			ui.salta("¡El tenis!", j.global_position + Vector3(0, 1.8, 0), HoraUI.MAL, 48)
			hoja.vuela(u.suelo(_en(cam, saltos[2])) + Vector3(0, 0.1, 0), 1.5, 2.0)
			await u.espera(0.75)
			j.fijo = false
			j.persona.tocar("Quieto", 0.15)
			ui.reloj("8:01", -1)
			# Kai espera con el patín donde cae la tercera
			var z: Vector3 = _en(cam, saltos[2] + 2.5)
			var v := (_en(cam, saltos[2] + 4.0) - z).normalized().cross(Vector3.UP)
			kai = u.pon("kai", z + v * 1.7, 0.0)
			kai.rotation.y = d.mirar_hacia(kai.global_position, j.global_position)
			var pt := Patin.crear({"color": "e07a5f", "tabla": 2, "luz": "fff1d0"})
			d.add_child(pt)
			pt.global_position = u.suelo(z + v * 0.95)
			pt.rotation.y = d.mirar_hacia(z, _en(cam, saltos[2] + 8.0))
			kai.set_meta("patin", pt)
		elif i < 2:
			hoja.vuela(u.suelo(_en(cam, saltos[i + 1])) + Vector3(0, 0.1, 0), 1.3, 1.8)
	# ahora vuela de corrido, y tú en patín
	kai.tocar("Saludar", 0.15)
	ui.globo(kai, "¿Se te va algo? ¡Llévate el mío!", 3.0)
	Partida.v.patin = {"color": "e07a5f", "tabla": 2, "luz": "fff1d0"}
	if kai.has_meta("patin"):
		kai.get_meta("patin").queue_free()
	j.subir_patin()
	Jugo.toca("bien", -8, 1.2)
	var L := _largo(cam)
	var s: float = saltos[2] + 3.0
	var alto := 1.2
	var fase := 0.0
	while s < L - 1.0:
		var dt := u.get_process_delta_time()
		await u.get_tree().process_frame
		if u.get_tree().paused:
			continue
		var mio := _s(cam, j.global_position)
		var hueco := s - mio
		var vel := 7.0 * (1.25 if hueco < 5.0 else (0.30 if hueco > 15.0 else 0.93))
		s += vel * dt
		fase += dt
		alto = 1.1 + 0.5 * sin(fase * 2.1) + 0.25 * sin(fase * 5.0)
		var q := _en(cam, s)
		var v2 := (_en(cam, s + 1.0) - q).normalized().cross(Vector3.UP)
		hoja.global_position = hoja.global_position.lerp(u.suelo(q) + v2 * sin(fase * 1.4) * 1.1 + Vector3(0, alto, 0), clampf(dt * 5.0, 0, 1))
		hoja.rotation = Vector3(sin(fase * 7.0) * 0.9, fase * 4.0, cos(fase * 6.0) * 0.8)
		u._lugares()
		if hueco > 40.0:
			s = minf(s, mio + 40.0)
	# se atora en el zapato de John Harvard
	hoja.vuela(PIE, 0.8, 1.6)
	Jugo.toca("h_viento", -6)
	var ya := [false]
	var frente := Vector3(-33.4, 0, 6.2)
	ui.marcas = [{"p": PIE + Vector3(0, 0.9, 0), "icono": "hoja", "color": Color("c98a1e")}]
	u.meta_viaje = frente
	while not ya[0]:
		await u.get_tree().process_frame
		if hoja.vuela_ya:
			continue
		hoja.rotation = Vector3(-0.5 + 0.15 * sin(u.bita.t * 8.0), -PI * 0.5, 0.2)
		if Vector2(j.global_position.x - PIE.x, j.global_position.z - PIE.z).length() < 3.3:
			u.usa("Despegarla", func(): ya[0] = true)
		else:
			u._acc_f = Callable()
			u._acc_txt = ""
	u.meta_viaje = null
	u._acc_f = Callable()
	u._acc_txt = ""
	ui.marcas = []
	g_seg = u.bita.t - t0
	u.g.seg = g_seg
	u.manda(false)
	if j.en_patin:
		j.bajar_patin()
	Jugo.toca("papel", -2)
	d.son.musica("", -20, true, 0.5)
	hoja.queue_free()
	u._vistos["estatua"] = 1
	# la hoja completa, con lo que acaba de pasar
	var n := int(u.g.choques)
	var h1: Dictionary = u.T.hoja1
	var ch: String = str(h1.choques[mini(n, 2)]).format({"n": n})
	var ls: Array = h1.lineas.map(func(t): return UnDia.llena(str(t), {"hora": "8:04", "seg": int(g_seg), "choque": ch}))
	await Papel.hoja(ui, ls, {"montones": u.g.montones, "boton": "Voltear"})
	ui.b_libreta.set_meta("ya", 1)

var g_seg := 0.0

# ================================================================ la vuelta de 360 grados

const LUGARES := {"theo": [Vector3(-38.0, 0, 3.0), "Quieto"], "nour": [Vector3(-39.0, 0, 5.5), "Quieto"], "kai": [Vector3(-36.6, 0, 10.2), "Quieto"], "eleanor": [Vector3(-32.8, 0, 10.8), "Quieto"], "zara": [Vector3(-34.0, 0, 1.7), "Quieto"]}

func plaza(x: UnDia) -> void:
	u = x
	ui = u.ui
	d = u.d
	var j := u.j
	Partida.v.patin = Partida.v.get("patin", {"color": "e07a5f", "tabla": 2, "luz": "fff1d0"})
	var yo := u.suelo(Vector3(-34.4, 0, 6.2))
	j.llevar(yo, PI * 0.5)
	j.libre = false
	d.m.poner_hora(8.1)
	d.son.ambientes({"aves_viento": -17.0, "murmullo": -30.0})
	for id in LUGARES:
		var q: Vector3 = LUGARES[id][0]
		var p := u.pon(id, q, d.mirar_hacia(q, yo), LUGARES[id][1])
		p.mirar_a = null
		_utileria(id, p)
	var w := Barrendero.pon(u, u.suelo(Vector3(-47.5, 0, -1.5)), d.mirar_hacia(Vector3(-47.5, 0, -1.5), Vector3(-42, 0, 2)), "barre")
	var mt := Montones.uno(1)
	w.get_parent().add_child(mt)
	mt.position = u.suelo(w.position + Basis(Vector3.UP, w.rotation.y) * Vector3(-0.2, 0, -1.3))
	w.tree_exiting.connect(mt.queue_free)
	ui.reloj("8:05", -1)
	ui.hud(true)
	ui.b_libreta.visible = false
	j.visible = false
	var quienes := {"walter": w}
	for id in LUGARES:
		quienes[id] = d.actores[id]
	d.ui.fundido(0.0, 0.2)
	var m := Mirador.new()
	m.u = u
	u.add_child(m)
	var vistos := {}
	var primero := ""
	await m.abre(yo + Vector3(0, 1.62, 0), PI * 0.5 + 0.5, quienes, str(u.T.plaza.pide))
	while true:
		var id: String = await m.toco
		if id == "":
			break
		if primero == "":
			primero = id
			u.g.vio = id == "walter"
		var nuevo := not vistos.has(id)
		vistos[id] = 1
		var t: String = str(u.T.plaza.gente[id][0])
		Jugo.toca("toque", -6, 1.0 + 0.07 * vistos.size())
		if id == "walter":
			Barrendero.de(w).saluda(j, 2.5)
		else:
			quienes[id].gesto = "sonrisa"
		m.tarjeta(t, vistos.keys().filter(func(k): return k != "walter").size(), 5)
		if nuevo:
			u.bita.ev("toca", {"que": "plaza_" + id})
		if vistos.keys().filter(func(k): return k != "walter").size() >= 5:
			m.listo("Listo")
	m.cierra()
	j.visible = true
	# Kai pregunta y tú contestas
	var kai: Persona = d.actores.kai
	kai.position = u.suelo(yo + Vector3(-1.0, 0, 0.9))
	kai.rotation.y = d.mirar_hacia(kai.position, yo)
	kai.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(yo, kai.position)
	j.persona.mirar_a = kai
	var K: Dictionary = u.T.kai
	for t in K.antes:
		await ui.di("kai", t)
	var ids := ["theo", "nour", "kai", "eleanor", "zara"]
	var i := await ui.elige("kai", K.pregunta, ["Theo.", "Nour.", "Tú.", "Eleanor.", "Zara."])
	u.g.primera = ids[i]
	await ui.di("kai", str(u.T.plaza.gente[ids[i]][1]), "sonrisa")
	i = await ui.elige("kai", K.origen, K.ops)
	u.g.dicho.origen = K.tag[i]
	u.g.origen = i
	await ui.di("kai", K.re[i], "sonrisa")
	await ui.di("kai", K.patin)
	await ui.di("kai", K.fin)
	ui.cierra()
	j.persona.mirar_a = null
	await d.ui.fundido(1.0, 0.25)
	d.quitar()
	d.j.cam.current = true
	d.ui.fundido(0.0, 0.3)

## Lo que cada quien trae en la mano dice algo de cómo escribe
func _utileria(id: String, p: Persona) -> void:
	var o := Obra.new("U", 2)
	o.en(Vector3.ZERO)
	var lado := "r"
	var pos := Vector3(0, 0.07, 0.02)
	match id:
		"theo": o.caja("liso", Vector3.ZERO, Vector3(0.075, 0.15, 0.01), Color("1c1d22"))
		"nour", "eleanor":
			o.caja("liso", Vector3.ZERO, Vector3(0.15, 0.21, 0.018), Color("4a3a6a") if id == "nour" else Color("e9e4d6"))
			lado = "r" if id == "nour" else "l"
		"kai": o.caja("liso", Vector3.ZERO, Vector3(0.15, 0.21, 0.02), Color("e9cd74"))
		"zara": o.caja("liso", Vector3.ZERO, Vector3(0.10, 0.065, 0.016), Color("c2334a"))
	p.mano(JuegoHora.pieza(o), pos, Vector3(0.3, 0, 0), lado)
	p.porte.cosa[0 if lado == "l" else 1] = "trae"
	if id in ["nour", "zara", "eleanor"]:
		var l := Obra.new("L", 2)
		l.en(Vector3.ZERO)
		l.cil("liso", Vector3.ZERO, 0.005, 0.005, 0.14, {"nour": Color("7a3fb0"), "zara": Color("23242a"), "eleanor": Color("e0b23a")}[id], 8)
		p.mano(JuegoHora.pieza(l), Vector3(0.02, 0.06, 0.03), Vector3(1.2, 0, 0.3), "l" if lado == "r" else "r")
		p.porte.cosa[1 if lado == "l" else 0] = "apunta"
