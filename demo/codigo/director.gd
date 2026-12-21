extends Node3D
class_name Director
## Lleva el primer dia de principio a fin. Cada escena se prepara sola, asi que
## se puede continuar desde cualquiera de ellas.

const ORDEN := ["llegada", "oficina", "patio", "clase1", "comedor", "clase2", "feria", "bajon", "noche", "cuarto"]
const RETOS := {"puente": "res://demo/codigo/reto_puente.gd", "turno": "res://demo/codigo/reto_turno.gd", "testimonio": "res://demo/codigo/reto_testimonio.gd"}
var m: Mundo
var j: Jugador
var ui: Interfaz
var son: Sonido
var gente: Gente
var cine: Camera3D
var bici: Node3D
var actores := {}
var usos := []            # cosas que se pueden usar con E
var sala := {}
var cartas: Dictionary
var listo := false
var escena_actual := ""
signal _usado(u)
var _cerca = null
var lado_k := 0.62
var _reloj_fps := 0.0
var _lentos := 0

func _ready() -> void:
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(1280, 720)
	Mundo.apagar_sistemas_viejos(get_tree())
	if Partida.v.is_empty():
		Partida.nueva()
	Partida.cargar(false)
	Partida.datos()
	son = Sonido.new()
	add_child(son)
	ui = Interfaz.new()
	ui.sonido = son
	add_child(ui)
	ui.camara = _camara_dialogo
	ui.volver_inicio.connect(func():
		Partida.guardar()
		get_tree().reload_current_scene())
	ui.fundido(1.0, 0)
	var c := ui.etiqueta("Barriendo las hojas…", 24, Interfaz.GRIS, true)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui.raiz.add_child(c)
	for i in 3:
		await get_tree().process_frame
	Guion.escenas = {}
	Guion.cargar(["dia", "origen"])
	cartas = Mundo.leer_json("res://demo/datos/cartas.json")
	m = Mundo.new()
	add_child(m)
	m.poner_calidad()
	await get_tree().process_frame
	j = Jugador.new()
	add_child(j)
	j.paso.connect(son.paso)
	j.libre = false
	cine = Camera3D.new()
	cine.near = 0.06
	cine.far = 650
	cine.fov = 42
	add_child(cine)
	gente = Gente.new()
	gente.jugador = j
	add_child(gente)
	for n in ["puerta_oficina", "entrada", "capilla", "puerta_dormitorio", "patio", "plaza", "escalinata_abajo", "puerta_ciencias", "puerta_comedor"]:
		gente.destinos.append(m.punto(n))
	gente.poblar([14, 22, 30][int(Partida.cfg.calidad)], [[Vector3(-100, 0.06, -20), 3], [Vector3(-70, 0.06, -12), 4], [Vector3(-30, 0.06, 8), 3], [Vector3(8, 0.06, -152), 4], [Vector3(60, 0.06, 20), 3]])
	bici = load("res://demo/codigo/bici.gd").crear()
	add_child(bici)
	bici.visible = false
	c.queue_free()
	listo = true
	if OS.has_environment("AUTO"):
		var b: Node = load("res://demo/codigo/robot.gd").new()
		b.d = self
		add_child(b)
	if OS.has_environment("APERTURA"):
		Partida.nueva()
		load("res://demo/codigo/apertura.gd").new().abrir(self)
		return
	load("res://demo/codigo/maleta.gd").new().abrir(self)

# ------------------------------------------------------------------ utilidades

func espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

func vestir_jugador() -> void:
	j.vestir(Persona.nueva(Partida.v.cuerpo, {"tinte": Partida.v.get("tinte", "8c1f2f")}))

func poner(id: String, p: Vector3, giro: float, an := "Quieto") -> Persona:
	var x: Persona = actores.get(id)
	if x == null:
		x = Persona.nueva(id)
		var b := StaticBody3D.new()
		b.collision_layer = 4
		var c := CollisionShape3D.new()
		var s := CapsuleShape3D.new()
		s.radius = 0.28
		s.height = 1.7
		c.shape = s
		c.position.y = 0.86
		b.add_child(c)
		x.add_child(b)
		add_child(x)
		actores[id] = x
	x.position = p
	x.rotation.y = giro
	x.gesto = ""
	x.hablando = false
	x.tocar(an, 0.0)
	x.mirar_a = j if an != "Sentado" else null
	return x

func marca(n: String) -> Vector3:
	return sala.nodo.position + sala.marcas[n][0]

func poner_en(id: String, n: String, an := "Quieto") -> Persona:
	return poner(id, marca(n), sala.marcas[n][1], an)

func quitar(id := "") -> void:
	for k in actores.keys():
		if id == "" or k == id:
			actores[k].queue_free()
			actores.erase(k)

func uso(nodo, radio: float, texto: String) -> Dictionary:
	var u := {"n": nodo, "r": radio, "t": texto}
	usos.append(u)
	return u

func libre(si: bool) -> void:
	j.libre = si
	j.mirar_libre = si
	if si:
		j.fijo = false
		ui.cerrar_dialogo()
		j.cam.current = true
		for a in actores.values():
			a.hablando = false
			a.gesto = ""
		if not OS.has_environment("AUTO"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Corre una escena escrita y devuelve el control al jugador
func platica(n: String, con := "") -> void:
	if j.bici_puesta:
		j.bajar_bici()
	libre(false)
	ui.ocupado = true
	if con == "":
		j.cam.current = true
	if con != "" and actores.has(con):
		var d: Vector3 = actores[con].global_position - j.global_position
		if j.persona.actual not in ["Sentado", "Leer"]:
			j.cuerpo.rotation.y = atan2(-d.x, -d.z)
			j.persona.tocar("Quieto", 0.2)
		j.persona.mirar_a = actores[con]
		if actores[con].actual in ["Quieto", "Hablar", "Timido", "Leer", "Saludar", "Agacharse"]:
			actores[con].tocar("Quieto", 0.2)
			actores[con].rotation.y = atan2(d.x, d.z)
	await Guion.correr(n, ui, self)
	j.persona.mirar_a = null
	libre(true)

## Espera a que el jugador se acerque a alguien y le hable
func hablar(id: String, n: String, obj := "", hora := "", texto := "") -> void:
	var u := uso(actores[id], 2.3, texto if texto != "" else "Hablar con " + String(Interfaz.NOMBRES[id]).split(" ")[0].replace("Prof.", "la profesora"))
	if obj != "":
		ui.objetivo(obj, actores[id], hora)
	while true:
		var x = await _usado
		if x == u:
			break
	usos.erase(u)
	ui.objetivo("")
	await platica(n, id)

func ir(p: Vector3, radio: float, obj: String, hora := "") -> void:
	ui.objetivo(obj, p + Vector3(0, 1.7, 0), hora)
	while Vector2(j.global_position.x - p.x, j.global_position.z - p.z).length() > radio:
		await get_tree().physics_frame
	ui.objetivo("")

func puerta(p: Vector3, texto: String, obj: String, hora := "", radio := 3.2) -> void:
	var u := uso(p, radio, texto)
	ui.objetivo(obj, p + Vector3(0, 1.9, 0), hora)
	while true:
		var x = await _usado
		if x == u:
			break
	usos.erase(u)
	ui.objetivo("")
	son.toca("puerta", -8)

## Entra a un interior con fundido
func entrar(n: String, hora: float, donde := "entra", amb := ["c9b9a4", 0.6], tono = null) -> void:
	libre(false)
	j.mirar_libre = false
	await ui.fundido(1.0, 0.6)
	_quitar_sala()
	quitar()
	if j.bici_puesta:
		j.bajar_bici()
	sala = Callable(Interiores, n).call(m) if tono == null else Callable(Interiores, n).call(m, tono)
	sala.nodo.position = Vector3(3000, 0, 0)
	add_child(sala.nodo)
	m.poner_hora(hora)
	m.adentro(true, amb[0], amb[1])
	gente.visible = false
	bici.visible = false
	j.dentro = true
	j.llevar(marca(donde), sala.marcas[donde][1])
	j.persona.tocar("Quieto", 0.0)
	j.cam.current = true

func _quitar_sala() -> void:
	if not sala.is_empty():
		sala.nodo.queue_free()
		remove_child(sala.nodo)
		sala = {}

func afuera(p: Vector3, giro: float, hora: float) -> void:
	libre(false)
	await ui.fundido(1.0, 0.6)
	_quitar_sala()
	quitar()
	usos.clear()
	m.hora = hora
	m.adentro(false)
	m.poner_hora(hora)
	gente.visible = true
	j.dentro = false
	j.llevar(p, giro)
	j.persona.tocar("Quieto", 0.0)
	m.seguir(p)
	bici.visible = Partida.num("bici") > 0
	j.cam.current = true

## Estaciona la bici en un lugar libre cerca de p
func estacionar(p: Vector3) -> void:
	if j.bici_puesta:
		return
	var r := Rutas.celda(p)
	bici.global_position = Vector3(Rutas.X0 + r.x * 2.0 + 1.0, 0.05, Rutas.Z0 + r.y * 2.0 + 1.0)
	bici.rotation = Vector3(0, 0.6, 0.0)
	bici.visible = true
	Partida.v.bici = 1

func mirar_hacia(a: Vector3, b: Vector3) -> float:
	return atan2(-(b.x - a.x), -(b.z - a.z))

# ------------------------------------------------------------------ camara y ordenes de los guiones

func _cabeza(q: String) -> Vector3:
	var p: Persona = j.persona
	if q != "yo":
		p = actores.get(q)
	if p == null:
		return Vector3.ZERO
	var b: Transform3D = p.esqueleto.global_transform * p.esqueleto.get_bone_global_pose(p.esqueleto.find_bone("head"))
	return b.origin + Vector3(0, 0.07, 0)

func _camara_dialogo(q: String, g: String) -> void:
	for k in actores:
		actores[k].hablando = k == q
		if k == q:
			actores[k].gesto = g
			if actores[k].actual == "Quieto" and g == "" and randf() < 0.5:
				actores[k].tocar("Hablar", 0.4)
		elif actores[k].actual == "Hablar":
			actores[k].tocar("Quieto", 0.5)
	if j.persona:
		j.persona.hablando = q == "yo"
	if q != "yo" and not actores.has(q):
		return
	var otro := ""
	if q == "yo":
		var d := INF
		for k in actores:
			var l: float = actores[k].global_position.distance_to(j.global_position)
			if l < d:
				d = l
				otro = k
		if otro == "":
			return
	var a := _cabeza(q)
	var b := _cabeza("yo" if q != "yo" else otro)
	var dir := b - a
	dir.y = 0
	if dir.length() < 0.3 or dir.length() > 9:
		dir = Vector3.BACK.rotated(Vector3.UP, (actores[q].rotation.y if q != "yo" else j.cuerpo.rotation.y) + PI)
	dir = dir.normalized()
	var lado := dir.cross(Vector3.UP) * (1.0 if q != "yo" else -1.0)
	# por encima del hombro de quien escucha, siempre del mismo lado del eje
	var largo := clampf(b.distance_to(a) + 0.45, 1.25, 1.75 if q != "yo" and actores[q].actual.begins_with("Sentado") and not j.dentro or (j.dentro and sala.has("asientos")) else 2.2)
	for s in [1.0, -1.0]:
		var p: Vector3 = a + dir * largo + lado * lado_k * s + Vector3(0, 0.06, 0)
		var r := PhysicsRayQueryParameters3D.create(a, p, 1)
		var h := get_world_3d().direct_space_state.intersect_ray(r)
		if not h.is_empty():
			p = a + (h.position - a) * 0.86
			if a.distance_to(p) < 0.7 and s > 0:
				continue
		cine.look_at_from_position(p, a + Vector3(0, -0.23, 0))
		break
	cine.fov = 40
	cine.current = true

func orden(t: String) -> void:
	var a := Partida.texto(t).split(" ")
	match a[0]:
		"espera": await espera(float(a[1]))
		"sonido": son.toca(a[1], -6)
		"gesto": actores[a[1]].gesto = a[2]
		"anim":
			if a[1] == "yo":
				j.persona.tocar(a[2])
			elif actores.has(a[1]):
				actores[a[1]].tocar(a[2])
		"tunel":
			Partida.v.tunel = float(a[1])
			await espera(0.8)
		"firma": await ui.firma(Partida.v.nombre if not Partida.v.has("firmo") else "Hoy")
		"correo": await mostrar_carta("correo")
		_:
			if a[0].begins_with("carta_"):
				await mostrar_carta(a[0].substr(6))
			else:
				push_error("Orden desconocida: " + t)

func mostrar_carta(n: String) -> void:
	var c: Dictionary = cartas[n]
	await ui.carta(Partida.texto(c.titulo), Partida.texto(c.cuerpo), Partida.texto(c.get("firma", "")), -1.0 if n != "correo" else 0.0, c.get("escrita", false))
	ui.ocupado = true

func _process(_dt: float) -> void:
	if not listo or j == null or j.persona == null:
		return
	_cerca = null
	if j.libre and not ui.ocupado:
		var mejor := INF
		for u in usos:
			var p: Vector3 = u.n.global_position if u.n is Node3D else u.n
			var d := Vector2(p.x - j.global_position.x, p.z - j.global_position.z).length()
			if d < u.r and d < mejor:
				mejor = d
				_cerca = u
		if _cerca:
			ui.mostrar_aviso(_cerca.t)
		elif j.bici_puesta:
			ui.mostrar_aviso("Bajar" if absf(j._vel) < 1.0 else "")
		elif bici.visible and bici.global_position.distance_to(j.global_position) < 1.9:
			ui.mostrar_aviso("Subir a la bici")
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not OS.has_environment("AUTO"):
			ui.mostrar_aviso("Haz clic para mirar con el ratón, o usa las flechas")
		else:
			ui.mostrar_aviso("")
	else:
		ui.mostrar_aviso("")
	if not j.dentro and Engine.get_process_frames() % 20 == 0:
		m.seguir(j.global_position)
	# si el juego va lento al caminar afuera, se aligera solo
	if j.libre and not j.dentro and not ui.en_pausa and not OS.has_environment("AUTO"):
		_reloj_fps += _dt
		if _reloj_fps > 4.0:
			_reloj_fps = 0.0
			_lentos = _lentos + 1 if Engine.get_frames_per_second() < 25 else 0
			if _lentos >= 2:
				_lentos = 0
				if m.aligerar():
					ui.nota("Gráficos más ligeros para que corra mejor.")

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_E and listo and j.libre and not ui.ocupado:
		if _cerca:
			_usado.emit(_cerca)
		elif j.bici_puesta:
			j.bajar_bici()
		elif bici.visible and bici.global_position.distance_to(j.global_position) < 1.9:
			j.subir_bici(bici)

# ------------------------------------------------------------------ el dia

func comenzar() -> void:
	vestir_jugador()
	var i := maxi(ORDEN.find(Partida.v.escena), 0)
	while i < ORDEN.size():
		escena_actual = ORDEN[i]
		Partida.v.escena = ORDEN[i]
		Partida.guardar()
		await call("_" + ORDEN[i])
		i += 1
	Partida.v.escena = "fin"
	Partida.guardar()
	load("res://demo/codigo/resumen.gd").new().abrir(self)

func _llegada() -> void:
	var p := m.punto("afuera", 0.1) + Vector3(-5, 0, 0)
	await afuera(p, -PI / 2, 8.4)
	son.ambientes({"aves_viento": -13.0})
	son.musica("musica_llegada", -12, false)
	Partida.v.tunel = 0.10
	poner("walter", Vector3(-119.5, 0.06, -12.4), PI / 2 + 0.5)
	actores.walter.mano(cosa("escoba"), Vector3(0, 0.09, 0.03), Vector3(PI, 0, 0))
	await ui.fundido(0.0, 1.6)
	await ui.titular(Partida.UNIVERSIDAD, "Massachusetts. Un lunes de octubre.", 2.4)
	await platica("reja")
	ui.objetivo("Cruza la reja", Vector3(-131.5, 2.4, -15), "8:24")
	ui.nota("W A S D para caminar. El ratón para mirar. Shift para correr.")
	son.toca("campana", -18, 1.0, true)
	await hablar("walter", "walter_1", "Habla con el señor de las hojas", "8:26")
	var u := uso(actores.walter, 2.0, "Hablar con Walter")
	_atiende(u, "walter_otra", "walter")
	# las dos voces, mientras camina a la oficina
	_dos_voces()
	await puerta(m.punto("puerta_oficina"), "Entrar a Admisiones", "Ve al edificio de piedra clara", "8:40", 4.5)
	Partida.v.voces_fin = 1

## Deja a alguien disponible para platicar mientras dura la escena
func _atiende(u: Dictionary, guion: String, con: String) -> void:
	while u in usos:
		var x = await _usado
		if x == u and u in usos:
			await platica(guion, con)

func _dos_voces() -> void:
	var v := [["Te eligieron.", 0], ["Hoy te sacan.", 1], ["Leyeron todo y dijeron que sí.", 0], ["Leyeron mal.", 1], ["Tu nombre está en la lista.", 0], ["En otra hoja.", 1], ["Es tuyo.", 0], ["Todavía no firmas nada.", 1], ["Ya estás aquí.", 0], ["Por eso duele más si te regresan.", 1]]
	Partida.v.erase("voces_fin")
	await espera(3.0)
	for x in v:
		while ui.ocupado and not Partida.v.has("voces_fin"):
			await espera(0.5)
		if Partida.v.has("voces_fin"):
			return
		ui.flota(x[0], 0.25 if x[1] == 0 else 0.75, 0.32 + randf() * 0.12, Color("f6e3b4") if x[1] == 0 else Color("aebccd"), 2.6, 34)
		Partida.suma("tunel", 0.012 if x[1] else -0.004)
		await espera(3.6)

func _oficina() -> void:
	usos.clear()
	await entrar("admisiones", 8.7)
	son.ambientes({"sala": -20.0, "platica": -30.0})
	poner_en("ines", "recepcion", "Sentado").mirar_a = j
	await ui.fundido(0.0, 0.9)
	libre(true)
	await hablar("ines", "recepcion", "Anúnciate en recepción", "8:41")
	var u := uso(marca("espera"), 1.6, "Sentarte a esperar")
	ui.objetivo("Siéntate a esperar", marca("espera") + Vector3(0, 1.2, 0), "8:43")
	while await _usado != u:
		pass
	usos.erase(u)
	ui.objetivo("")
	libre(false)
	_sentar("espera")
	# la sala se queda sin sonido
	son.silencio = 0.0
	var w := create_tween()
	w.tween_property(son, "silencio", 1.0, 2.0)
	Partida.v.tunel = 0.42
	cine.position = marca("cam_espera")
	cine.look_at(marca("espera") + Vector3(0.1, 0.95, 0))
	cine.fov = 38
	cine.current = true
	await espera(2.4)
	await Guion.correr("espera_1", ui, self)
	ui.cerrar_dialogo()
	poner_en("grace", "grace_puerta")
	son.silencio = 0.0
	son.toca("puerta", -8)
	Partida.v.tunel = 0.3
	await platica("grace_puerta", "grace")
	libre(false)
	await ui.fundido(1.0, 0.5)
	poner_en("grace", "grace", "Sentado").mirar_a = j
	_sentar("visita")
	await ui.fundido(0.0, 0.6)
	await Guion.correr("grace_1", ui, self)
	Partida.v.firmo = 1
	ui.cerrar_dialogo()
	await ui.fundido(1.0, 0.6)

func _sentar(n: String) -> void:
	j.fijo = true
	j.global_position = marca(n)
	j.cuerpo.rotation.y = sala.marcas[n][1]
	j.persona.tocar("Sentado", 0.0)

func _patio() -> void:
	var a := m.punto("puerta_oficina", 0.1) + Vector3(-3.5, 0, -1.5)
	await afuera(a, PI / 2, 10.0)
	son.ambientes({"aves_viento": -15.0, "murmullo": -33.0})
	son.musica("")
	var t := Vector3(a.x - 13, 0.06, a.z + 2.5)
	poner("theo", t, mirar_hacia(t, a), "Saludar")
	actores.theo.gesto = "sonrisa"
	estacionar(t + Vector3(1.6, 0, 2.0))
	actores.theo.set_meta("bici", 1)
	await ui.fundido(0.0, 1.0)
	libre(true)
	ui.nota("Los bordes de las cosas se ven oscuros. Va a tardar en quitarse.")
	await hablar("theo", "theo_1", "Alguien te está saludando", "9:20")
	ui.nota("La bici ya es tuya. Súbete con E.")

func _ruta_clase(c: String) -> Array:
	return [m.punto("puerta_tribunal"), "al salón de juicios", "Entrar"] if c == "testimonio" else [m.punto("puerta_ciencias"), "al edificio de ciencias", "Entrar al taller" if c == "puente" else "Entrar a la sala de práctica"]

func _clase1() -> void:
	if actores.is_empty():
		var a := m.punto("puerta_oficina", 0.1) + Vector3(-10, 0, 2)
		await afuera(a, 0.6, 10.0)
		estacionar(a + Vector3(2, 0, 2))
		await ui.fundido(0.0, 1.0)
		libre(true)
	son.ambientes({"aves_viento": -15.0, "murmullo": -33.0})
	# Ji-woo y la cadena: ayudar cuesta tiempo y no da nada
	var r := _ruta_clase(Partida.v.clase1)
	var ji := Rutas.camino(j.global_position, r[0])
	var q: Vector3 = ji[mini(ji.size() - 1, 24)] + Vector3(1.6, 0, 1.2)
	if not Partida.v.has("vista.jiwoo_ayuda"):
		var cj := Rutas.celda(q)
		q = Vector3(Rutas.X0 + cj.x * 2 + 1, 0.06, Rutas.Z0 + cj.y * 2 + 1)
		poner("jiwoo", q, mirar_hacia(q, j.global_position), "Agacharse")
		var u := uso(actores.jiwoo, 2.6, "Ver qué le pasa a su bici")
		_una_vez(u, "jiwoo_ayuda", "jiwoo")
	await puerta(r[0], r[2], "Ve " + r[1], "9:45", 4.5)
	await _clase(Partida.v.clase1, 10.2)

func _una_vez(u: Dictionary, guion: String, con: String) -> void:
	while u in usos:
		var x = await _usado
		if x == u:
			usos.erase(u)
			await platica(guion, con)
			return

func _clase(c: String, hora: float) -> void:
	usos.clear()
	var quien: String = {"puente": "marsh", "turno": "amina", "testimonio": "ravi"}[c]
	if c == "puente":
		await entrar("taller", hora, "entra", ["c5c8c8", 0.65])
		poner_en("marsh", "marsh")
		poner_en("theo" if Partida.v.get("clase1") != c else "lucia", "otro", "Tomar" if false else "Quieto").mirar_a = null
		son.ambientes({"platica": -27.0})
	elif c == "turno":
		await entrar("practica", hora, "entra", ["cdd6d0", 0.7])
		poner_en("amina", "guia")
		poner_en("ines", "enf1")
		poner_en("nour", "enf2").mirar_a = null
		son.ambientes({"sala": -18.0, "platica": -32.0})
	else:
		await entrar("tribunal", hora, "entra")
		poner_en("ravi", "ravi")
		poner_en("lucia", "testigo", "Sentado")
		poner_en("nour", "juez", "Sentado")
		son.ambientes({"platica": -28.0})
	await ui.fundido(0.0, 0.9)
	libre(true)
	await hablar(quien, quien + "_intro", {"puente": "Habla con la profesora Marsh", "turno": "Habla con Amina", "testimonio": "Habla con Ravi"}[c], "%d:%02d" % [int(hora), int(hora * 60) % 60])
	if c == "testimonio":
		j.llevar(marca("atril"), sala.marcas.atril[1])
	while true:
		libre(false)
		ui.ocupado = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var r: Control = load(RETOS[c]).new()
		ui.capa_reto.add_child(r)
		var t0 := Time.get_ticks_msec()
		await r.jugar(self)
		Partida.suma(c + ".seg", (Time.get_ticks_msec() - t0) / 1000.0)
		Partida.suma(c + ".partidas")
		r.queue_free()
		ui.ocupado = false
		await Guion.correr("otra_vuelta", ui, self)
		ui.cerrar_dialogo()
		if Partida.num("otra") < 1:
			break
		Partida.suma(c + ".reintentos")
	await platica(quien + "_fin", quien)
	libre(false)

func _comedor() -> void:
	await entrar("comedor", 12.4, "entra", ["c9b299", 0.6])
	son.ambientes({"murmullo": -15.0})
	son.musica("")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var reserv := {"camila": [0, 2, 1, 2], "theo": [1, 1, -1, 2], "ravi": [2, 2, -1, 2]}
	var sitios := {}
	var n := 0
	for a in sala.asientos:
		var id := ""
		for k in reserv:
			var r: Array = reserv[k]
			if a[2] == r[0] and a[3] == r[1] and a[5] == r[2 + 1]:
				if a[4] == r[2]:
					id = k
				else:
					sitios[k] = a
					id = "-"
			elif a[2] == r[0] and a[3] == r[1] and a[4] == r[2] and a[5] == 3 and k == "ravi":
				id = "nour"
		if id == "-":
			continue
		if id != "":
			poner(id, sala.nodo.position + a[0], a[1], "Sentado").mirar_a = j
		elif rng.randf() < [0.16, 0.24, 0.34][int(Partida.cfg.calidad)]:
			var p := Gente.uno("g%d" % (n % 10 + 1), rng)
			n += 1
			sala.nodo.add_child(p)
			p.position = a[0]
			p.rotation.y = a[1]
			p.tocar("SentadoHablar" if rng.randf() < 0.5 else "Sentado", 0.0)
			p.anim.seek(rng.randf() * 3)
	await ui.fundido(0.0, 1.0)
	await platica("comedor_elige")
	ui.objetivo("Elige con quién comer", null, "12:25")
	var us := {}
	for k in sitios:
		us[k] = uso(sala.nodo.position + sitios[k][0], 1.9, "Sentarte con " + Interfaz.NOMBRES[k])
	var con := ""
	while con == "":
		var x = await _usado
		for k in us:
			if us[k] == x:
				con = k
	usos.clear()
	ui.objetivo("")
	libre(false)
	var s: Array = sitios[con]
	j.fijo = true
	j.global_position = sala.nodo.position + s[0]
	j.cuerpo.rotation.y = s[1]
	j.persona.tocar("Sentado", 0.2)
	await Guion.correr(con + "_mesa", ui, self)
	await Guion.correr("comedor_fin", ui, self)
	ui.cerrar_dialogo()

func _clase2() -> void:
	var r := _ruta_clase(Partida.v.clase2)
	var a := m.punto("puerta_comedor", 0.1) + Vector3(-4, 0, 1)
	await afuera(a, mirar_hacia(a, r[0]), 14.0)
	estacionar(a + Vector3(-2, 0, 3))
	son.ambientes({"aves_viento": -15.0, "murmullo": -33.0})
	await ui.fundido(0.0, 1.0)
	libre(true)
	await puerta(r[0], r[2], "Ve " + r[1], "13:40", 4.5)
	await _clase(Partida.v.clase2, 14.2)

func _feria() -> void:
	var c := m.punto("plaza")
	var a := c + Vector3(-18, 0.1, 6)
	await afuera(a, mirar_hacia(a, c), 16.2)
	estacionar(a + Vector3(-3, 0, 2))
	son.ambientes({"aves_viento": -20.0, "murmullo": -17.0})
	son.musica("musica_llegada", -20, true)
	lado_k = 0.22
	var puestos := [["ravi", "feria_juicios", "Juicios simulados", "Leer el cartel de juicios"], ["marsh", "feria_ingenieria", "Ingeniería", ""], ["amina", "feria_premed", "Premédicos", ""], ["camila", "feria_internacional", "Comunidad internacional", ""], ["jiwoo", "feria_remo", "Remo", ""], ["", "feria_dona", "Sidra y donas", "Pedir una dona de sidra"]]
	var fer := Node3D.new()
	add_child(fer)
	var us := {}
	for i in puestos.size():
		var an := -0.5 + i * TAU / 6.0
		var p := c + Vector3(cos(an) * 9.5, 0.08, sin(an) * 7.5)
		var g := atan2(cos(an) * 9.5, sin(an) * 7.5)
		_puesto(fer, i, p, g, puestos[i][2])
		var f := p - Vector3(sin(g), 0, cos(g)) * 0.35
		if puestos[i][0] != "":
			poner(puestos[i][0], p + Vector3(sin(g), 0, cos(g)) * 0.9, g)
		if i == 0:
			poner("nour", p + Vector3(sin(g), 0, cos(g)) * 0.9 + Vector3(cos(g), 0, -sin(g)) * 0.85, g)
		us[puestos[i][1]] = [uso(f - Vector3(sin(g), 0, cos(g)) * 1.0, 2.0, "Mesa de " + puestos[i][2] if puestos[i][0] != "" else puestos[i][3]), puestos[i][0]]
	await get_tree().physics_frame
	var rg := RandomNumberGenerator.new()
	rg.seed = 6
	for k in [6, 10, 14][int(Partida.cfg.calidad)]:
		var an: float = -0.5 + (k % 6) * TAU / 6.0 + rg.randf_range(-0.16, 0.16)
		var q := Gente.uno("g%d" % (k * 3 % 10 + 1), rg)
		fer.add_child(q)
		q.position = c + Vector3(cos(an) * 6.4, 0.08, sin(an) * 4.7) + Vector3(rg.randf_range(-0.9, 0.9), 0, rg.randf_range(-0.7, 0.7))
		q.rotation.y = atan2(-cos(an), -sin(an)) + rg.randf_range(-0.5, 0.5)
		q.tocar("Hablar" if k % 3 == 0 else "Quieto", 0.0)
		q.anim.seek(rg.randf() * 3.0)
	await ui.fundido(0.0, 1.0)
	await platica("feria_llega")
	var vistas := 0
	ui.objetivo("Visita las mesas que quieras (al menos 3)", null, "16:10")
	var ir_se = null
	while true:
		var x = await _usado
		if ir_se and x == ir_se:
			break
		for k in us:
			if us[k][0] == x:
				usos.erase(x)
				if k == "feria_dona":
					son.toca("papel", -10)
				await platica(k, us[k][1])
				vistas += 1
				if vistas == 3:
					ir_se = uso(c + Vector3(-12, 0, -11), 3.0, "Apartarte un momento")
				ui.objetivo("Visita las mesas que quieras (al menos 3)" if vistas < 3 else "Sigue en la feria, o apártate un momento", ir_se.n + Vector3(0, 1.8, 0) if ir_se else null, "16:40")
	lado_k = 0.62
	usos.clear()
	ui.objetivo("")
	libre(false)
	j.cam.current = true
	await Guion.correr("bajon_1", ui, self)
	ui.cerrar_dialogo()
	await ui.fundido(1.0, 1.0)
	fer.queue_free()

func _puesto(fer: Node3D, i: int, p: Vector3, g: float, nombre: String) -> void:
	var o := Obra.new("Puesto", i + 1)
	o.en(Vector3.ZERO)
	var tela: Color = [Color("7a2231"), Color("33415c"), Color("56705c"), Color("c08a35"), Color("4a5f7a"), Color("a9603a")][i]
	o.caja("tela", Vector3(0, 0, 0), Vector3(2.2, 0.8, 0.8), tela, true, 1.5)
	o.caja("roble_claro", Vector3(0, 0.8, 0), Vector3(2.3, 0.03, 0.9), Color("d8b98c"))
	for k in 5:
		o.caja("liso", Vector3(-0.8 + k * 0.4, 0.83, 0.1 * (k % 2)), Vector3(0.2, 0.015 + 0.02 * (k % 3), 0.28), [Color("f4efe2"), tela.lightened(0.3), Color("e7d3a8")][k % 3])
	if i == 5:
		for k in 8:
			o.cil("liso", Vector3(-0.7 + k * 0.2, 0.85, 0.05 * (k % 2)), 0.07, 0.07, 0.045, Color("b4763a"), 12)
	var n := o.fin()
	n.position = p
	n.rotation.y = g
	fer.add_child(n)
	if not m.mats.has("_m"):
		m.mats["_m"] = m._mallas("res://demo/modelos/objetos.glb")
	var mm: Dictionary = m.mats["_m"]
	var t := MeshInstance3D.new()
	t.mesh = mm["carpa%d" % (i % 2)]
	t.position = p + Vector3(sin(g), 0, cos(g)) * 0.4
	t.rotation.y = g
	fer.add_child(t)
	var l := Label3D.new()
	l.text = nombre
	l.font = ui.serif
	l.font_size = 64
	l.pixel_size = 0.0042
	l.outline_size = 0
	l.modulate = Color("f4ead8")
	l.position = p + Vector3(0, 0.45, 0) - Vector3(sin(g), 0, cos(g)) * 0.42
	l.rotation.y = g + PI
	fer.add_child(l)

func _bajon() -> void:
	# una banca del patio, lejos de la gente
	var b: Array = datos_banca(Vector3(20, 0, 10))
	var p := Vector3(b[0], 0.06, b[1])
	var f := Vector3(0, 0, 1).rotated(Vector3.UP, b[2])
	var mira: float = b[2] + PI
	var a := p + f * 14.0
	await afuera(Vector3(a.x, 0.1, a.z), mirar_hacia(a, p), 17.4)
	estacionar(a + Vector3(2, 0, 2))
	Partida.v.tunel = maxf(Partida.num("tunel"), 0.8)
	son.ambientes({"aves_viento": -24.0})
	son.musica("musica_bajon", -15)
	Partida.v.pose = "Timido"
	await ui.fundido(0.0, 1.6)
	libre(true)
	var u := uso(p, 2.2, "Sentarte")
	ui.objetivo("Busca dónde sentarte", p + Vector3(0, 1.4, 0), "17:20")
	while await _usado != u:
		pass
	usos.clear()
	ui.objetivo("")
	libre(false)
	var lado := f.cross(Vector3.UP)
	j.global_position = p - lado * 0.4 - f * 0.02
	j.fijo = true
	j.cuerpo.rotation.y = mira
	j.persona.tocar("Sentado", 0.3)
	poner("walter", p + lado * 0.45 - f * 0.02, mira, "Sentado")
	actores.walter.visible = false
	cine.position = p + f * 2.7 + lado * 1.2 + Vector3(0, 1.25, 0)
	cine.look_at(p + Vector3(0, 0.85, 0))
	cine.fov = 46
	cine.current = true
	await espera(2.0)
	actores.walter.visible = true
	actores.walter.mirar_a = j
	await Guion.correr("bajon_2", ui, self)
	quitar("walter")
	Partida.v.pose = "Quieto"
	# la llamada: se queda en la banca y anochece
	ui._panel.visible = false
	await ui.fundido(1.0, 1.0)
	m.poner_hora(18.7)
	m.seguir(p)
	son.musica("musica_llamada", -15)
	cine.position = p + f * 2.0 - lado * 1.3 + Vector3(0, 1.35, 0)
	cine.look_at(p - lado * 0.3 + Vector3(0, 0.98, 0))
	cine.current = true
	await ui.fundido(0.0, 1.2)
	ui._hora.text = "18:45"
	await Guion.correr("llamada_inicio", ui, self)
	await Guion.correr("llamada_" + Partida.v.historia, ui, self)
	ui.cerrar_dialogo()
	await ui.fundido(1.0, 1.0)

func datos_banca(cerca: Vector3) -> Array:
	var r: Array = []
	var d := INF
	for b in m.datos.objetos.banca:
		var x := Vector2(b[0] - cerca.x, b[1] - cerca.z).length()
		if x < d:
			d = x
			r = b
	return r

func _noche() -> void:
	var abajo := m.punto("escalinata_abajo", 0.1)
	var alta := m.punto("escalinata_alta")
	var d := (alta - abajo)
	d.y = 0
	d = d.normalized()
	var a := abajo - d * 26.0
	await afuera(a, mirar_hacia(a, abajo), 20.6)
	estacionar(a + Vector3(2, 0, 1))
	son.ambientes({"noche": -22.0, "platica": -26.0})
	son.musica("")
	var lat := d.cross(Vector3.UP)
	# grupos con chocolate en los escalones
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var esc := Node3D.new()
	add_child(esc)
	for k in 12:
		var f := 5.0 + 1.9 * (k % 3)
		var p := abajo + d * f + lat * ((k / 3) * 3.4 - (9.2 if k / 3 < 2 else 1.4) + (k % 3) * 0.7)
		p.y = _altura(p)
		var g := Gente.uno("g%d" % (k % 10 + 1), rng)
		esc.add_child(g)
		g.position = p
		g.rotation.y = mirar_hacia(abajo + d * 5, abajo) + rng.randf_range(-0.5, 0.5)
		g.tocar(["Sentado", "SentadoHablar", "Sentado"][k % 3], 0.0)
		g.anim.seek(rng.randf() * 3)
		if k % 3 != 1:
			g.mano(cosa("taza"), Vector3(0, 0.09, 0.035))
	var con: String = Partida.v.get("comio", "theo")
	var quienes := []
	for q in [con, "nour", "theo", "amina", "lucia", "marsh"]:
		if q not in quienes:
			quienes.append(q)
	var cen := abajo + d * 2.6
	for k in quienes.size():
		var an := PI * (0.06 + 0.88 * k / (quienes.size() - 1))
		var p := cen + lat * cos(an) * 2.1 + d * (sin(an) * 1.25 - 0.4)
		p.y = _altura(p)
		poner(quienes[k], p, mirar_hacia(p, abajo - d * 0.6))
		if quienes[k] in [con, "nour", "marsh"]:
			actores[quienes[k]].mano(cosa("taza"), Vector3(0, 0.09, 0.035))
	for q in [abajo + d * 1.5, abajo + d * 4 + lat * 5, abajo + d * 4 - lat * 5]:
		var o := OmniLight3D.new()
		o.light_color = Color("ffbe78")
		o.light_energy = 2.2
		o.omni_range = 9
		o.position = q + Vector3(0, 3.0, 0)
		esc.add_child(o)
	await ui.fundido(0.0, 1.4)
	libre(true)
	ui.nota("La escalinata de la biblioteca. Huele a chocolate.")
	await hablar(con, "noche_llega", "Acércate a la escalinata", "20:10")
	libre(false)
	var pg := abajo - d * 1.6 + lat * 1.0
	poner("grace", Vector3(pg.x, _altura(pg), pg.z), mirar_hacia(pg, j.global_position))
	actores.grace.mano(cosa("carpeta"), Vector3(0.02, 0.12, 0.06), Vector3(0.2, 0.3, 0))
	son.musica("musica_final", -14, false)
	await platica("grace_noche", "grace")
	libre(false)
	await Guion.correr("reconoce_" + Partida.v.historia, ui, self)
	ui.cerrar_dialogo()
	# toma larga: la escalinata completa
	cine.position = abajo - d * 15 + lat * 5 + Vector3(0, 2.2, 0)
	cine.look_at(abajo + d * 8 + Vector3(0, 4.2, 0))
	cine.fov = 58
	cine.current = true
	var w := create_tween()
	w.tween_property(cine, "position", cine.position - d * 5 + Vector3(0, 1.6, 0), 6.0)
	await espera(1.2)
	await ui.titular("No saliste en la foto.", "Unas cuantas personas saben tu nombre.", 2.6)
	await ui.fundido(1.0, 1.2)
	esc.queue_free()

func _altura(p: Vector3) -> float:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 7, p.z), Vector3(p.x, -1, p.z), 1))
	return h.position.y if not h.is_empty() else 0.05

func _cuarto() -> void:
	await entrar("cuarto", 21.5, "entra", ["8f8a98", 0.65])
	son.ambientes({"noche": -30.0})
	poner_en("theo", "theo")
	await ui.fundido(0.0, 1.2)
	libre(true)
	await hablar("theo", "cuarto_entra", "Tu cuarto", "21:50")
	var ob := marca("objeto")
	var u := uso(ob, 1.6, "Poner en el escritorio " + String(Partida.v.tienes))
	ui.objetivo("Deja tus cosas en tu escritorio", ob + Vector3(0, 0.6, 0), "21:55")
	while await _usado != u:
		pass
	usos.clear()
	ui.objetivo("")
	libre(false)
	j.persona.tocar("Tomar", 0.2)
	var o := objeto(Partida.v.historia)
	sala.nodo.add_child(o)
	o.position = sala.marcas.objeto[0]
	son.toca("papel", -8)
	cine.position = ob + Vector3(-0.75, 0.55, -0.95)
	cine.look_at(ob + Vector3(0.05, 0.08, 0))
	cine.fov = 45
	cine.current = true
	await espera(1.6)
	j.persona.tocar("Quieto", 0.4)
	if Partida.num("mostro") < 1:
		await platica("cuarto_theo_muestra", "theo")
		libre(false)
	# el final escondido: mostro el objeto, dijo la verdad y ayudo a alguien por nada
	Partida.v.oculto = 1 if Partida.num("mostro") > 0 and Partida.num("dijo_verdad") > 0 and Partida.num("ayudo") > 0 else 0
	_sentar("silla")
	cine.position = marca("silla") + Vector3(-1.15, 1.35, -0.75)
	cine.look_at(ob + Vector3(-0.1, 0.16, -0.25))
	cine.current = true
	await Guion.correr("cierre_" + Partida.v.historia, ui, self)
	if Partida.v.oculto:
		await Guion.correr("oculto_" + Partida.v.historia, ui, self)
	await Guion.correr("dormir", ui, self)
	ui.cerrar_dialogo()
	var w := create_tween()
	w.tween_method(func(x): Partida.v.tunel = x, Partida.num("tunel"), minf(Partida.num("tunel"), 0.14), 2.0)
	await espera(1.5)
	await ui.fundido(1.0, 1.6)

## Objetos sencillos para las manos
static func cosa(n: String) -> Node3D:
	var o := Obra.new(n, 3)
	o.en(Vector3.ZERO)
	match n:
		"escoba":
			o.cil("roble_claro", Vector3(0, -0.95, 0), 0.013, 0.013, 1.5, Color("b08a5e"), 8)
			for k in 7:
				o.caja("liso", Vector3(-0.12 + k * 0.04, -1.22, 0), Vector3(0.035, 0.3, 0.05), Color("c9a050").darkened(0.06 * (k % 3)), false, 1, Basis(Vector3.BACK, 0.08 * (3 - k)))
		"taza":
			o.cil("liso", Vector3.ZERO, 0.032, 0.042, 0.1, Color("f1e8d6"), 14)
			o.cil("liso", Vector3(0, 0.094, 0), 0.038, 0.038, 0.008, Color("4a2a1a"), 14)
			o.cil("liso", Vector3(0, 0.03, 0), 0.0365, 0.0395, 0.035, Color("7a2231"), 14)
		"carpeta":
			o.caja("liso", Vector3.ZERO, Vector3(0.24, 0.31, 0.02), Color("c9a777"))
			o.caja("liso", Vector3(0.01, 0.012, 0.0), Vector3(0.22, 0.3, 0.012), Color("f4efe2"))
	var r := o.fin()
	r.get_child(0).queue_free()
	return r

static func objeto(h: String) -> Node3D:
	var o := Obra.new("Objeto", 2)
	o.en(Vector3.ZERO)
	match h:
		"cohetes":
			var c := Color("2a2523")
			o.caja("metal", Vector3(0, 0, 0), Vector3(0.2, 0.16, 0.006), Color("8c1f2f").darkened(0.45), false, 1, Basis(Vector3.RIGHT, -0.5))
			o.caja("metal", Vector3(0.05, 0.0, 0.004), Vector3(0.11, 0.1, 0.006), c, false, 1, Basis(Vector3.RIGHT, -0.5))
			o.caja("metal", Vector3(-0.08, 0.13, -0.065), Vector3(0.08, 0.05, 0.006), c, false, 1, Basis(Vector3.RIGHT, -1.0))
		"medicina":
			o.caja("tela", Vector3(0, 0, 0), Vector3(0.15, 0.018, 0.21), Color("31507a"), false, 3)
			o.caja("liso", Vector3(0.004, 0.003, 0), Vector3(0.147, 0.013, 0.2), Color("f1e8d3"))
			o.caja("liso", Vector3(0, 0.0182, 0.02), Vector3(0.08, 0.001, 0.05), Color("f4efe2"))
		_:
			o.caja("liso", Vector3(0, 0, 0), Vector3(0.22, 0.14, 0.004), Color("efe3c8"), false, 1, Basis(Vector3.RIGHT, 0.28))
			o.caja("liso", Vector3(0, 0.055, 0.017), Vector3(0.07, 0.012, 0.003), Color("27365c"), false, 1, Basis(Vector3.RIGHT, 0.28))
	return o.fin()
