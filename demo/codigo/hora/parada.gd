extends RefCounted
## 0:04, la parada. Te da tu carta, hecha con lo que hiciste; tú le das el principio de la suya, hecho con lo que notaste.

const B := Vector3(-138.2, 0, -21.5)        # la banca, afuera de la reja, viendo a la calle
var u: UnDia
var ui: HoraUI
var d: Director
var _nodo: Node3D
var _camion: Node3D

func correr(x: UnDia) -> void:
	u = x
	ui = u.ui
	d = u.d
	var j := u.j
	var P: Dictionary = u.T.parada
	u.bita.que = "parada"
	ui.hud(false)
	var b := u.suelo(B)
	await u.sale(b + Vector3(1.0, 0, 6.5), 0.0, 0.05 + 24.0 if false else 23.95)
	u.luna(0.36)
	u.montones.visible = false
	d.gente.visible = false
	d.m.mats.luz.emission_energy_multiplier = 1.4
	_parada(b)
	var w := u.pon("walter", b + Vector3(0.02, 0, 0.45), PI * 0.5)
	for c in w.get_children():
		if c is Barrendero:
			c.quita()
	w.position.y = b.y + 0.02
	w.rotation.y = PI * 0.5
	w.tocar("Sentado", 0.0)
	w.mirar_a = null
	d.son.ambientes({"noche": -13.0})
	d.son.musica("musica_final", -20, true, 1.5)
	# llegas corriendo
	j.visible = true
	j.libre = false
	j.fijo = true
	var de := b + Vector3(1.3, 0, 7.5)
	var a := b + Vector3(-0.25, 0, 1.95)
	var par := ui.parado()
	d.cine.look_at_from_position(b + Vector3(-4.3, 1.45, 2.6), b + Vector3(0, 0.95, 1.0))
	d.cine.fov = 40 if not par else 44
	d.cine.current = true
	d.retrato.sujeto = b + Vector3(0, 1.2, 0.8)
	j.global_position = u.suelo(de)
	j.persona.tocar("Trotar", 0.0)
	await u.abre(0.6)
	var t := 0.0
	while t < 1.5:
		await u.get_tree().process_frame
		t += u.get_process_delta_time()
		var k := clampf(t / 1.5, 0, 1)
		j.global_position = u.suelo(de.lerp(a, 1.0 - pow(1.0 - k, 1.6)))
		j.cuerpo.rotation.y = d.mirar_hacia(de, a)
		if k > 0.8:
			j.persona.tocar("Quieto", 0.3)
	j.persona.tocar("Quieto", 0.2)
	j.cuerpo.rotation.y = d.mirar_hacia(a, w.global_position)
	j.persona.mirar_a = w
	w.mirar_a = j
	w.gesto = "sonrisa"
	j.visible = false   # de cerca, tu manga tapaba la orilla del cuadro
	await u.platica(P.di)
	# si traes su sobre y nunca se lo diste, se lo puedes dar aquí
	var ops0: Array = P.ops.duplicate()
	var trae: bool = u.g.get("halladas", []).has("sobre") and not u.g.has("sobre")
	if trae:
		ops0[-1] = P.trae_sobre
	var i := await ui.elige("walter", "", ops0)
	u.g.pregunto = i
	if trae and i == ops0.size() - 1:
		u.g.sobre = 1
		u.g.entregadas = int(u.g.get("entregadas", 0)) + 1
		await ui.di("walter", u.T.caja.sobre, "triste")
	else:
		await ui.di("walter", str(P.re[i][0]))
	if u.g.confronto:
		await ui.di("walter", P.confeso, "sonrisa")
	await u.platica(P.luego)
	await ui.di("walter", P.da)
	ui.cierra()
	u.bita.ev("carta")
	# en dos partes: la primera es lo que contaste; la segunda, lo que él vio. Con la foto que te tomó el día
	var ct := carta(u)
	await Papel.hoja(ui, ct[0], {"tam": 38, "lento": 1, "toca": 1, "boton": "Voltear"})
	await Papel.hoja(ui, ct[1], {"tam": 38, "lento": 1, "toca": 1, "boton": "Guardarla", "foto": _la_foto()})
	# el principio de la suya
	var ops := []
	var cual := []
	for k in P.inicios.size():
		if u.g.saludos.has(str(k)) and int(u.g.saludos[str(k)]) >= 0:
			var txt: String = P.inicios[k]
			if k == P.inicios.size() - 1:
				txt = txt.format({"consejo": P.consejo[clampi(int(u.g.get("consejo", 2)), 0, 2)]})
			ops.append(txt)
			cual.append(k)
	if u.g.has("sobre"):
		ops.append(P.inicio_sobre)
		cual.append(9)
	while ops.size() > 5:
		ops.pop_front()
		cual.pop_front()
	ops.append(P.nada)
	cual.append(-1)
	i = await ui.elige("walter", P.pide, ops)
	u.g.inicio = cual[i]
	if cual[i] < 0:
		await ui.di("walter", P.nada_re, "sonrisa")
		ui.cierra()
		await Papel.hoja(ui, ["Nora:"], {"lento": 1, "tam": 44, "boton": "Mañana"})
	else:
		ui.cierra()
		await Papel.hoja(ui, [ops[i]], {"lento": 1, "tam": 44, "boton": "Así"})
		w.gesto = "sonrisa"
		await ui.di("walter", P.escribe)
	ui.cierra()
	u.bita.ev("inicio", {"i": cual[i], "de": ops.size() - 1})
	j.visible = true
	await _llega_camion(b, w)
	await _negro()
	u.g.fin = 1
	_nodo.queue_free()
	if is_instance_valid(_camion):
		_camion.queue_free()
	d.quitar()
	j.fijo = false
	j.persona.mirar_a = null

## La foto de la puerta que más repetiste; si no repetiste, la primera del día
func _la_foto() -> Dictionary:
	var mejor := {}
	var n := 0
	for x in u.fotos:
		var v := int(u.g.veces.get(x.id, 1))
		if v > n:
			n = v
			mejor = x
	return mejor

## La carta sale de lo que hiciste, dijiste y notaste. Ninguna es igual. Regresa sus dos caras
static func carta(u: UnDia) -> Array:
	var C: Dictionary = u.T.carta
	var g := u.g
	var ls := [C.abre]
	ls.append(str(C.todo).format({"n": UnDia.cuantos(g.hechas.size())}))
	if g.dicho.has("origen"):
		ls.append(str(C.origen).format({"origen": g.dicho.origen}))
	# dos cosas que contaste de ti
	var de := {"perder": "Cuando va perdiendo, {x}.", "dolor": "Cuando le duele algo, {x}.", "caer": "Cuando algo se cae, {x}.", "aplauso": "Prefiere {x}.", "oir": "Cuando nadie lo oye, pone {x}." if Partida.v.get("genero", "m") == "m" else "Cuando nadie la oye, pone {x}.", "risa": "Lo que le da risa: {x}.", "mentir": "Dice que miente {x}.", "mandar": "Explica las cosas {x}.", "correr": "Corre {x}."}
	var n := 0
	for k in ["dolor", "aplauso", "perder", "caer", "oir", "risa", "mentir", "mandar", "correr"]:
		if g.dicho.has(k) and n < 2:
			ls.append(UnDia.llena(str(de[k]).format({"x": g.dicho[k]}), {}))
			n += 1
	var uno := ls
	ls = []
	# lo que repitió sin que nadie se lo pidiera
	var mas := ""
	var nm := 1
	for k in g.veces:
		if int(g.veces[k]) > nm:
			nm = int(g.veces[k])
			mas = k
	if mas != "":
		ls.append(str(C.repite).format({"juego": "el río" if mas == "rio" else "«%s»" % str(u.T.puertas[mas].nombre), "n": UnDia.veces(nm)}))
	else:
		ls.append(C.sinrepite)
	var s: int = g.saludos.values().filter(func(v): return int(v) >= 0).size()
	if g.vio:
		ls.append(C.vio)
	elif s > 0:
		ls.append(str(C.saludo).format({"k": UnDia.veces(s)}))
	else:
		ls.append(C.nosaludo)
	var hl := int(g.get("entregadas", 0))
	if hl > 0:
		ls.append(str(C.caja).format({"n": hl}) if hl > 1 else C.caja1)
	elif int(g.montones) > 0:
		ls.append((str(C.montones).format({"n": g.montones}) if int(g.montones) > 1 else str(C.montones1)))
	ls.append(C.cierra)
	ls.append(C.firma)
	return [uno, ls]

func _parada(b: Vector3) -> void:
	var o := Obra.new("Parada", 8)
	o.en(Vector3.ZERO, PI * 0.5)
	# banca de madera, techito, letrero y un farol
	for k in 4:
		o.caja("tablones", Vector3(0, 0.40, -0.16 + k * 0.11), Vector3(2.1, 0.035, 0.095), Color("8a6246"))
	for k in 3:
		o.caja("tablones", Vector3(0, 0.60 + k * 0.13, 0.30 + k * 0.03), Vector3(2.1, 0.095, 0.03), Color("8a6246"))
	for s in [-0.9, 0.9]:
		o.caja("liso", Vector3(s, 0, 0.02), Vector3(0.06, 0.40, 0.42), Color("1f2126"))
		o.caja("liso", Vector3(s, 0.40, 0.33), Vector3(0.05, 0.56, 0.05), Color("1f2126"))
	for s in [-1.5, 1.5]:
		o.cil("liso", Vector3(s, 0, 0.62), 0.04, 0.04, 2.5, Color("1f2126"), 10)
	o.caja("vidrio", Vector3(0, 0.35, 0.64), Vector3(2.9, 1.9, 0.02), Color(0.75, 0.86, 0.95, 0.16))
	o.caja("liso", Vector3(0, 2.48, 0.10), Vector3(3.4, 0.07, 1.6), Color("23262d"))
	o.caja("luz", Vector3(0, 2.455, 0.05), Vector3(2.4, 0.02, 0.12), Color("ffe8bf"))
	o.cil("liso", Vector3(2.3, 0, -0.5), 0.035, 0.035, 2.7, Color("8d9094"), 10)
	o.caja("liso", Vector3(2.3, 2.15, -0.5), Vector3(0.55, 0.55, 0.03), Color("2f6fb3"))
	o.caja("liso", Vector3(0, -0.03, -0.2), Vector3(5.2, 0.05, 2.6), Color("8b8780"))
	o.en(Vector3.ZERO, PI * 0.5)
	# su escoba, recargada, y una carpeta en las piernas
	o.cil("roble_claro", Vector3(-0.72, 0.24, 0.10), 0.0125, 0.0125, 1.22, Color("b08a5e"), 8, Basis(Vector3.RIGHT, 0.18))
	o.caja("liso", Vector3(-0.72, 0.18, 0.09), Vector3(0.26, 0.06, 0.05), Color("7a2a22"))
	for k in 9:
		o.caja("liso", Vector3(-0.85 + k * 0.0325, 0.0, 0.08), Vector3(0.030, 0.19, 0.045), Color("d2a955").darkened(0.05 * (k % 3)))
	_nodo = JuegoHora.pieza(o)
	d.add_child(_nodo)
	_nodo.global_position = b
	var l := OmniLight3D.new()
	l.light_color = Color("ffe2b8")
	l.light_energy = 2.6
	l.omni_range = 6.5
	_nodo.add_child(l)
	l.position = Vector3(-0.4, 2.3, 0.2)
	# luz suave del lado de quien llega: sin ella, la cara de Walter salía roja y dura
	var l2 := OmniLight3D.new()
	l2.light_color = Color("ffeedd")
	l2.light_energy = 1.25
	l2.omni_range = 4.2
	l2.light_specular = 0.2
	_nodo.add_child(l2)
	l2.position = Vector3(-1.5, 1.55, 1.7)
	var t := Label3D.new()
	t.text = "12:10"
	t.font = ui.negra
	t.font_size = 72
	t.pixel_size = 0.0028
	_nodo.add_child(t)
	t.position = Basis(Vector3.UP, PI * 0.5) * Vector3(2.3, 2.42, -0.53)
	t.rotation.y = -PI * 0.5

## Un camión de noche: casi pura luz
func _llega_camion(b: Vector3, w: Persona) -> void:
	var o := Obra.new("Camion", 4)
	o.en(Vector3.ZERO)
	o.caja("liso", Vector3(0, 0.38, 0), Vector3(2.5, 2.55, 10.2), Color("dfe3e6"))
	o.caja("liso", Vector3(0, 0.36, 0), Vector3(2.54, 0.62, 10.22), Color("b8860b") if false else Color("c9a227"))
	o.caja("liso", Vector3(0, 2.94, 0), Vector3(2.3, 0.16, 9.6), Color("c4c8cc"))
	for s in [-1, 1]:
		for k in 7:
			o.caja("luz", Vector3(s * 1.262, 1.36, -4.0 + k * 1.33), Vector3(0.02, 0.98, 1.12), Color("ffe3ad"))
		for z in [-3.2, 3.1]:
			o.cil("liso", Vector3(s * 1.05 - 0.13, 0.46, z), 0.46, 0.46, 0.26, Color("17181b"), 20, Basis(Vector3.FORWARD, PI / 2))
	o.caja("luz", Vector3(0, 1.30, -5.12), Vector3(2.1, 1.15, 0.02), Color("d8c69a"))
	o.caja("luz", Vector3(0, 2.52, -5.13), Vector3(1.5, 0.24, 0.02), Color("ffb23c"))
	for s in [-0.85, 0.85]:
		o.cil("luz", Vector3(s, 0.72, -5.14), 0.12, 0.12, 0.03, Color("fffbe8"), 14, Basis(Vector3.RIGHT, -PI / 2))
	_camion = JuegoHora.pieza(o)
	d.add_child(_camion)
	var f := SpotLight3D.new()
	f.light_color = Color("fff3d0")
	f.light_energy = 9.0
	f.spot_range = 26.0
	f.spot_angle = 34.0
	_camion.add_child(f)
	f.position = Vector3(0, 1.0, -5.3)
	f.rotation.x = -0.10
	var x := b.x - 4.2
	var ini := u.suelo(Vector3(x, 0, b.z + 46.0))
	var alto := u.suelo(Vector3(x, 0, b.z + 1.2))
	_camion.global_position = ini
	var j := u.j
	d.cine.look_at_from_position(b + Vector3(3.4, 1.75, 3.7), b + Vector3(-1.4, 1.15, 0.2))
	d.cine.fov = 50 if not ui.parado() else 58
	Jugo.toca("h_camion", -8)
	var t := 0.0
	var tw := 2.6
	while t < tw:
		await u.get_tree().process_frame
		t += u.get_process_delta_time()
		var k := clampf(t / tw, 0, 1)
		_camion.global_position = ini.lerp(alto, 1.0 - pow(1.0 - k, 2.2))
	Jugo.toca("h_puertas", -5)
	w.mirar_a = null
	w.tocar("Quieto", 0.4)
	await u.espera(0.5)
	# sube
	var de := w.global_position
	var a := alto + Vector3(1.0, 0.25, -3.2)
	w.rotation.y = d.mirar_hacia(de, a)
	w.tocar("Caminar", 0.2, 0.9)
	t = 0.0
	var tt := de.distance_to(a) / 1.35
	while t < tt:
		await u.get_tree().process_frame
		t += u.get_process_delta_time()
		w.global_position = de.lerp(a, clampf(t / tt, 0, 1))
	# desde la ventana
	w.reparent(_camion)
	w.tocar("Quieto", 0.2)
	w.position = Vector3(1.02, 0.42, -0.2)
	w.rotation = Vector3(0, -PI / 2, 0)
	w.scale = Vector3.ONE * 0.92
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, _camion.global_position)
	Jugo.toca("h_puertas", -7, 1.1)
	# un paso a la izquierda: tu cabeza no lo tapa
	d.cine.look_at_from_position(b + Vector3(0.80, 1.65, 2.85), alto + Vector3(1.2, 1.72, -0.2))
	d.cine.fov = 33 if not ui.parado() else 40
	# se abre la ventanilla: la luz de adentro ya no lo tapa
	w.position.x = 1.36
	await u.espera(0.5)
	var S: String = u.T.parada.sobre
	var ps := S.split(". ")
	for i in ps.size():
		_linea_cam(ps[i] + ("." if not ps[i].ends_with(".") else ""))
		await ui.pausa(clampf(ps[i].length() / 14.0 + 0.8, 1.5, 4.0), false)
	ui.cierra()
	Jugo.toca("h_camion", -8, 1.1)
	t = 0.0
	var v := 0.0
	while t < 3.2:
		await u.get_tree().process_frame
		var dt := u.get_process_delta_time()
		t += dt
		v += 2.3 * dt
		_camion.global_position.z -= v * dt
		if t > 0.7:
			d.cine.look_at(_camion.global_position + Vector3(0.6, 1.5, 0))
	d.actores.erase("walter")

func _linea_cam(t: String) -> void:
	ui.ocupado = true
	ui._nom.visible = true
	ui._nom.text = "Walter"
	ui._txt.text = t
	ui._txt.visible_characters = -1
	for c in ui._ops.get_children():
		c.queue_free()
	ui._fondo.visible = true
	ui._platica.visible = true
	ui._pon_platica()
	ui.bita.leyo(t)

## Termina como empezó: negro y lápiz
func _negro() -> void:
	await d.ui.fundido(1.0, 1.0)
	d.son.ambientes({}, 1.5)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	ui.raiz.add_child(v)
	for t in ["0:11. Se queda un rato en la parada.", "Los dos tenis amarrados."]:
		var l := ui.letra(t, 54, HoraUI.PAPEL, true, ui.lapiz)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.visible_characters = 0
		v.add_child(l)
		ui.bita.leyo(t)
		Jugo.toca("h_lapiz", -5)
		var c := 0.0
		while c < l.text.length():
			await u.get_tree().process_frame
			c += u.get_process_delta_time() * 20.0
			l.visible_characters = int(c)
		d.son.corta("h_lapiz")
		await u.espera(0.9)
	await ui.pausa(1.6)
	v.queue_free()
