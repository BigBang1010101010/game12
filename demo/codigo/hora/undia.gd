extends Node
class_name UnDia
## "Un día": la demo de una hora. Alguien escribe hojas sobre ti con lo que de verdad acabas de hacer,
## y tienes hasta medianoche para saber quién es. El diseño y sus razones están en DEMO.md.
## Arranca con la marca "undia" en la exportación, o con UNDIA=1 en el entorno.
## Pruebas: ETAPA=fiesta empieza ahí con un día inventado; SOLO=1 termina al acabar esa etapa.

const PASOS := ["prologo", "plaza", "t0", "t1", "t2", "t3", "adrian", "t4", "t5", "t6", "rio", "fiesta", "faroles", "parada", "fin"]
const HORAS := [9.17, 10.33, 11.5, 12.67, 13.83, 15.0, 16.17]
const RELOJ := ["9:10", "10:20", "11:30", "12:40", "13:50", "15:00", "16:10"]
const CUERPOS := {"kai": "jm3", "daniel": "jm4", "zara": "jf3", "odette": "g10", "tomasz": "g1", "adrian": "g3"}
## Cada quien se reconoce por su ropa: aquí, lo que cambia respecto al armario del juego grande
const ROPA := {"ravi": {"arriba": ["camisa", "9fb4c6"], "abajo": ["pinzas", "2a2c33"], "zapatos": ["oxford", ""]}}
const PUERTAS := ["disco", "basquet", "puente", "robot", "guardia", "juicio", "micro", "tramoya", "radio"]

var d: Director
var j: Jugador
var ui: HoraUI
var bita: Bitacora
var mando: Mando
var montones: Montones
var perdidas: Perdidas
var g := {}                      # el día: lo que hiciste, dijiste y notaste
var T: Dictionary                # todo el texto (demo/datos/undia.json)
var rng := RandomNumberGenerator.new()
var fotos := []                  # [{img, r: Rect2 de Walter en la foto (0 a 1), titulo, id}]
var robot = null
var sin_patin := false
var sigue_camara := true
var meta_viaje = null            # a dónde va el viaje de ahora (lo usa el piloto)
var _barre: Persona
var _barre_t := -1               # en qué turno está puesto
var _barre_ya := false
var _choque_t := 0.0
var _vel_antes := 0.0
var _prestados := []
var _vistos := {}
var _acc_f := Callable()
var _acc_txt := ""
var _directo := false
var _nuevo_vestido := false

static func pedido() -> bool:
	return OS.has_feature("undia") or OS.has_environment("UNDIA")

static func abrir(dir: Director) -> void:
	var x := UnDia.new()
	x.d = dir
	x.name = "UnDia"
	dir.add_child(x)
	x._abre()

# ================================================================ arranque

func _abre() -> void:
	# pruebas en el navegador: window.UNDIA = {AUTO: "...", ETAPA: "..."} hace lo mismo que las variables de entorno
	if OS.has_feature("web"):
		for k in ["AUTO", "VEL", "ETAPA", "SOLO", "PUERTA", "SINVIAJE", "VE3D", "DIBUJO", "NIVEL"]:
			var v := str(JavaScriptBridge.eval("(window.UNDIA||{}).%s||''" % k))
			if v != "" and v != "<null>":
				OS.set_environment(k, v)
	T = Mundo.leer_json("res://demo/datos/undia.json")
	rng.randomize()
	j = d.j
	Partida.cfg.tunel = 0.0
	Tactil.activo = true          # el mando de la demo sustituye al del año; el ratón no se captura
	bita = Bitacora.new()
	add_child(bita)
	Jugo.crear(self, d.son)
	ui = HoraUI.crear(d, bita)
	d.ui.avisa = func(t: String): _acc_txt = t if not t.begins_with("Haz clic") else ""
	d.ui.avisa_nota = func(t: String): ui.aviso(t)
	d.ui.globo = func(p: Node3D, t: String): ui.globo(p, t)
	d.ui.hud(false)
	d.ui.capa_reto.visible = false
	if d.recorrido:
		d.recorrido.process_mode = Node.PROCESS_MODE_DISABLED
	mando = Mando.crear(self)
	Dedos.crear(self)
	montones = Montones.crear(self)
	montones.visible = false
	perdidas = Perdidas.crear(self)
	perdidas.visible = false
	Ligero.crear(self)
	ui.accion_usada.connect(_usa)
	ui.b_libreta.pressed.connect(func():
		if mando.manda(): await abre_libreta(false))
	ui.b_directo.pressed.connect(func(): _directo = true)
	_gira_pantalla()
	get_viewport().size_changed.connect(_gira_pantalla)
	if OS.has_feature("web"):
		Partida.cfg.calidad = 1
		# un escalón arriba de lo que este teléfono aguantó la vez pasada (o el pedido para una prueba)
		_dibujo(int(OS.get_environment("DIBUJO")) if OS.has_environment("DIBUJO") else clampi(int(Partida.cfg.get("dibujo", 0)) - 1, 0, 4))
	if OS.has_environment("AUTO"):
		robot = load("res://demo/codigo/hora/robot_hora.gd").new()
		robot.u = self
		add_child(robot)
	var desde := 0
	if OS.get_environment("ETAPA") != "":
		_inventa(OS.get_environment("ETAPA"))
		if OS.has_environment("RETRATOS"):
			await load("res://demo/codigo/hora/retratos.gd").tomar(self, OS.get_environment("RETRATOS"))
			return
		desde = PASOS.find(str(g.paso))
	else:
		desde = await _portada()
	_apunta("inicio" if desde == 0 else "retoma")
	for i in range(desde, PASOS.size()):
		g.paso = PASOS[i]
		_guarda()
		bita.que = PASOS[i]
		var de := bita.t
		if robot:
			print("PASO ", PASOS[i])
		if i > 0:
			await _completo()
		if PASOS[i].begins_with("t") and PASOS[i].length() == 2:
			await _turno(int(PASOS[i].substr(1)))
		else:
			await call("_" + PASOS[i])
		bita.ev("paso", {"que": PASOS[i], "dura": snappedf(bita.t - de, 0.1)})
		_apunta(PASOS[i])
		if OS.has_environment("SOLO"):
			break
	print("UNDIA FIN  t=", snappedf(bita.t, 1.0), "  palabras=", bita.palabras)
	if OS.has_environment("BITACORA"):
		bita.guarda(OS.get_environment("BITACORA"))
	if robot:
		get_tree().quit()

## Acostado o parado: la letra mide lo mismo en los dos
func _gira_pantalla() -> void:
	var w := get_window()
	var s := w.size
	var t := Vector2i(720, 1280) if s.y > s.x else Vector2i(1280, 720)
	if w.content_scale_size != t:
		w.content_scale_size = t
	var par := s.y > s.x
	for c in [j.cam, d.cine]:
		c.keep_aspect = Camera3D.KEEP_WIDTH if par else Camera3D.KEEP_HEIGHT

# ---------------------------------------------------------------- lo que llega mientras juegas

var _packs := 0
var _packs_t := 0.0

## En la página, primero baja lo de la salida; los demás lugares llegan mientras juegas y se abren aquí
func _trae(dt: float) -> void:
	_packs_t -= dt
	if _packs_t > 0.0 or _packs < 0:
		return
	_packs_t = 0.5
	var hay := int(JavaScriptBridge.eval("(window.undiaLuego||0)|0"))
	while _packs < hay:
		if not ProjectSettings.load_resource_pack("/luego_%d.pck" % _packs, false):
			push_error("no se pudo abrir /luego_%d.pck" % _packs)
		_packs += 1
	if _packs >= int(JavaScriptBridge.eval("(window.undiaLuegoDe||0)|0")):
		_packs = -1

func _completo() -> void:
	if not OS.has_feature("web") or _packs < 0:
		return
	manda(false)
	var f := Papel.velo(ui, 0.75)
	var l := ui.sombra(ui.letra("", 38, HoraUI.PAPEL, true, ui.lapiz), 8)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.add_child(l)
	while _packs >= 0:
		l.text = str(JavaScriptBridge.eval("window.undiaFalta?window.undiaFalta():''"))
		await espera(0.3)
	await Papel.quita(ui, f)

func _nuevo() -> void:
	g = {"corrida": "r%d" % int(Time.get_unix_time_from_system()), "sesion": 1, "paso": "prologo", "hechas": [], "dicho": {}, "sosp": [], "raras": [], "montones": 0, "choques": 0, "saludos": {}, "res": {}, "veces": {}, "primera": "", "vio": false, "adrian": "", "confronto": false, "sexta": ""}
	for id in ["theo", "nour", "kai", "eleanor", "zara"]:
		g.sosp.append({"id": id, "papel": 1 if id == "kai" else -1, "lapiz": 1 if id == "eleanor" else -1, "zurdo": 1 if id in ["nour", "zara"] else -1, "tachado": false, "por": T.firmas[id].por})
	Partida.v.undia = g

func _guarda() -> void:
	Partida.v.undia = g
	Partida.v.escena = "undia"
	var fs := []
	for f in fotos:
		if f.has("b"):
			fs.append({"b": f.b, "r": [f.r.position.x, f.r.position.y, f.r.size.x, f.r.size.y], "titulo": f.titulo, "id": f.id})
	g.fotos = fs
	Partida.guardar()

func _retoma() -> int:
	g = Partida.v.undia
	fotos.clear()
	for f in g.get("fotos", []):
		var im := Image.new()
		if im.load_jpg_from_buffer(Marshalls.base64_to_raw(f.b)) == OK:
			fotos.append({"img": ImageTexture.create_from_image(im), "b": f.b, "r": Rect2(f.r[0], f.r[1], f.r[2], f.r[3]), "titulo": f.titulo, "id": f.id})
	g.sesion = int(g.get("sesion", 1)) + 1
	return maxi(PASOS.find(str(g.paso)), 0)

## En la página, cada etapa deja un renglón de cómo va (nada de la persona, solo del juego). Con eso se sabe en qué parte
## se quedó, qué tan rápido dibuja su teléfono y qué le tomó más tiempo, aunque no termine.
func _apunta(paso: String, extra := {}) -> void:
	if robot or not OS.has_feature("web"):
		return
	var s := DisplayServer.window_get_size()
	var o := {"corrida": "%s_%d" % [g.get("corrida", "x"), int(g.get("sesion", 1))], "paso": paso, "min": snappedf(bita.t / 60.0, 0.1), "palabras": bita.palabras, "control": int(100.0 * bita.control / maxf(bita.t, 1.0)),
		"hechas": g.hechas, "ganadas": g.hechas.filter(func(id): return g.res.get(id, {}).get("gano", false)), "veces": g.veces, "montones": int(g.montones), "choques": int(g.choques), "saludos": g.saludos.size(),
		"fps": [int(bita.fps_suma / bita.fps_n), int(bita.fps_peor)] if bita.fps_n > 0 else [], "dibujo": _cu_nivel, "pantalla": "%dx%d" % [s.x, s.y], "tactil": ui.tactil,
		"evs": JSON.stringify({"t": snappedf(bita.t, 0.1), "control": snappedf(bita.control, 0.1), "decide": snappedf(bita.decide, 0.1), "lee": snappedf(bita.lee, 0.1), "palabras": bita.palabras, "primer_control": snappedf(bita.primer_control, 0.1), "peor": [snappedf(bita._peor, 0.1), snappedf(bita._peor_en, 0.1), bita._peor_que], "evs": bita.evs})}
	o.merge(extra, true)
	JavaScriptBridge.eval("window.undiaApunta&&window.undiaApunta(%s)" % JSON.stringify(JSON.stringify(o)))

# ================================================================ utilidades

func pon(id: String, p: Vector3, giro := 0.0, anim := "Quieto") -> Persona:
	if not j.dentro:
		p.y = maxf(d.m.altura(p.x, p.z), 0.05)
	var nuevo := not d.actores.has(id)
	var x := d.poner(id, p, giro, anim, str(CUERPOS.get(id, "")))
	if nuevo and ROPA.has(id):
		x.ponerse(ROPA[id].duplicate(true))
	return x

func suelo(p: Vector3) -> Vector3:
	return Vector3(p.x, maxf(d.m.altura(p.x, p.z), 0.05), p.z)

func libre_en(p: Vector3) -> Vector3:
	var c := Rutas.celda(p)
	return suelo(Vector3(Rutas.X0 + c.x * 2.0 + 1.0, 0, Rutas.Z0 + c.y * 2.0 + 1.0))

func espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

## Llena {llaves} y deja lo demás a Partida.texto
static func llena(t: String, x: Dictionary) -> String:
	return Partida.texto(t.format(x))

static func veces(n: int) -> String:
	return ["ninguna vez", "una vez", "dos veces", "tres veces", "cuatro veces", "cinco veces", "seis veces", "siete veces", "ocho veces", "nueve veces"][n] if n < 10 else "%d veces" % n

static func cuantos(n: int) -> String:
	return ["cero", "un", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve"][clampi(n, 0, 9)]

## Suelta el control al jugador
func manda(si := true) -> void:
	d.libre(si)
	bita.modo("juega" if si else "mira")

func usa(texto: String, f: Callable) -> void:
	_acc_txt = texto
	_acc_f = f

func _usa() -> void:
	if _acc_f.is_valid():
		var f := _acc_f
		bita.ev("toca", {"que": _acc_txt})
		f.call()
	elif d._cerca:
		bita.ev("toca", {"que": _acc_txt})
		d._usado.emit(d._cerca)

# ---------------------------------------------------------------- que corra parejo

var _cu_t := 0.0
var _cu_s := 0.0
var _cu_d := []
var _cu_malos := 0
var _cu_nivel := 0
var _cu_antes := 0.0             # cuadros por segundo antes del último cambio
var _cu_igual := 0
var _cu_fijo := false

## Si el teléfono no alcanza 40 cuadros por segundo, se dibuja un poco menos, sin avisar.
## Si bajar no cambia nada y va clavado en 30, es el ahorro de batería del teléfono: se regresa a dibujar bien.
func _cuida() -> void:
	if robot or _cu_fijo or not OS.has_feature("web"):
		return
	var a := Time.get_ticks_usec() * 0.000001
	if _cu_t > 0.0 and not get_tree().paused:
		_cu_d.append(a - _cu_t)
		_cu_s += a - _cu_t
	_cu_t = a
	if _cu_s < 1.8 or _cu_d.size() < 14:
		return
	# el cuadro típico, no el promedio: un tirón por cargar un lugar no es que el teléfono vaya lento
	_cu_d.sort()
	var f: float = 1.0 / maxf(_cu_d[int(_cu_d.size() * 0.6)], 0.001)
	_cu_d.clear()
	_cu_s = 0.0
	bita.cuadros(f)
	if _cu_antes > 27.0 and _cu_antes < 32.0 and absf(f - _cu_antes) < 1.6:
		_cu_igual += 1
		if _cu_igual >= 3:
			_cu_fijo = true
			_dibujo(0)
			return
	_cu_malos = _cu_malos + 1 if f < 41.0 else 0
	if _cu_nivel < 4 and (_cu_malos >= 2 or f < 22.0):
		_cu_malos = 0
		_cu_antes = f
		_dibujo(mini(_cu_nivel + (2 if f < 22.0 else 1), 4))
		Partida.cfg.dibujo = _cu_nivel

func _dibujo(n: int) -> void:
	_cu_nivel = n
	var e := d.m.amb.environment
	d.m.escala_extra = [0.85, 0.72, 0.62, 0.55, 0.50][n]
	d.m.poner_calidad()
	d.m.sombra_hasta = 45.0 if n >= 2 else 95.0
	d.m.sol.directional_shadow_max_distance = d.m.sombra_hasta
	d.m.sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if n >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if n >= 2:
		e.glow_enabled = false
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
	if n >= 3:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	if n >= 4:
		d.m.sol.shadow_enabled = false
		e.glow_enabled = false

func _process(dt: float) -> void:
	if ui == null:
		return
	_cuida()
	if _packs >= 0 and OS.has_feature("web"):
		_trae(dt)
	d.ui.ocupado = ui.ocupado
	if not mando.manda():
		ui.accion("")
		return
	ui.accion(_acc_txt)
	# choques de verdad: ibas rápido y de pronto ya no
	var v := Vector2(j.get_real_velocity().x, j.get_real_velocity().z).length()
	_choque_t -= dt
	if j.en_patin and _vel_antes > 4.2 and v < _vel_antes * 0.45 and _choque_t < 0.0 and j.get_slide_collision_count() > 0:
		_choque_t = 1.6
		g.choques = int(g.get("choques", 0)) + 1
		Jugo.toca("choque", -7, randf_range(0.9, 1.1))
		Jugo.sacude(0.55)
		Jugo.vibra(40)
		ui.salta(["¡Pum!", "¡Ay!", "¡Perdón!"][int(g.choques) % 3], j.global_position + Vector3(0, 1.9, 0), HoraUI.MAL)
		bita.ev("choque")
	_vel_antes = lerpf(_vel_antes, v, clampf(dt * 14.0, 0, 1)) if v < _vel_antes else v

## Un lugar de verdad: la primera vez que pasas, una sola línea
func _lugares() -> void:
	var p := j.global_position
	for id in T.lugares:
		if _vistos.has(id):
			continue
		for l in d.recorrido.lugares if d.recorrido else []:
			if l.id == id and Vector2(l.p.x - p.x, l.p.z - p.z).length() < float(l.radio) * 1.15:
				_vistos[id] = 1
				ui.aviso(str(T.lugares[id]))
				bita.ev("lugar", {"id": id})
				return

# ---------------------------------------------------------------- pláticas escritas en el archivo

## l: [[quién, texto], ...]
func platica(l: Array, x := {}) -> void:
	for r in l:
		if r[0] == "*":
			continue
		await ui.di(r[0], llena(str(r[1]), x))

## q: [quién, pregunta, opciones, respuestas, etiqueta, valores]. Guarda en g.dicho[etiqueta] lo que contestaste
func pregunta(q: Array) -> int:
	var i := await ui.elige(q[0], str(q[1]), q[2])
	if q.size() > 4:
		g.dicho[q[4]] = q[5][i]
	if q.size() > 3 and str(q[3][i]) != "":
		await ui.di(q[0], str(q[3][i]))
	return i

# ---------------------------------------------------------------- gente prestada para llenar un lugar

func presta(puntos: Array, anim := "Quieto", mira = null) -> Array:
	var r := []
	var l: Array = d.gente.lista
	for i in puntos.size():
		if i >= l.size():
			break
		var e: Dictionary = l[(i * 3 + 1) % l.size()]
		var k := 0
		while e.has("prestado") and k < l.size():
			k += 1
			e = l[(i * 3 + 1 + k) % l.size()]
		if e.has("prestado"):
			break
		e.prestado = true
		var p: Persona = e.p
		_prestados.append([e, p.position, p.rotation.y])
		if j.dentro:
			p.reparent(d.sala.nodo, false)
		p.position = puntos[i] if puntos[i] is Vector3 else puntos[i][0]
		if puntos[i] is Array:
			p.rotation.y = puntos[i][1]
		elif mira is Vector3:
			p.rotation.y = d.mirar_hacia(p.position, mira)
		p.visible = true
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p.tocar(anim, 0.0)
		p.anim.seek(i * 0.7)
		r.append(p)
	return r

func devuelve() -> void:
	for x in _prestados:
		var p: Persona = x[0].p
		if not is_instance_valid(p):
			continue
		if p.get_parent() != d.gente:
			p.reparent(d.gente, false)
		p.position = x[1]
		p.rotation = Vector3(0, x[2], 0)
		p.gesto = ""
		p.mirar_a = null
		if p.porte:
			p.porte.ritmo = 0.0
			p.porte.risa = 0.0
		p.tocar("Quieto", 0.0)
		x[0].erase("prestado")
	_prestados.clear()

## Entra a un cuarto; la pantalla queda en negro hasta que alguien la abra
func entra(sala: String, hora: float, donde := "entra", amb := ["c9b9a4", 0.6], tono = null) -> void:
	bita.modo("mira")
	montones.visible = false
	ui.hud(false)
	_acc_f = Callable()
	_acc_txt = ""
	_barre = null
	await d.entrar(sala, hora, donde, amb, tono)

## Entra a un lugar armado para la demo. s: {nodo, marcas: {entra: [posición, giro]}}
func entra_obra(s: Dictionary, hora: float, amb := ["c9b9a4", 0.6]) -> void:
	bita.modo("mira")
	montones.visible = false
	ui.hud(false)
	_acc_f = Callable()
	_acc_txt = ""
	_barre = null
	d.libre(false)
	j.mirar_libre = false
	await d.ui.fundido(1.0, 0.3)
	d._quitar_sala()
	d.quitar()
	d.sala = s
	s.nodo.position = Vector3(3000, 0, 0)
	d.add_child(s.nodo)
	d.m.poner_hora(hora)
	d.m.adentro(true, amb[0], amb[1])
	d.gente.visible = false
	d.bici.visible = false
	j.dentro = true
	j.llevar(d.marca("entra"), s.marcas.entra[1])
	j.persona.tocar("Quieto", 0.0)
	j.cam.current = true

func sale(p: Vector3, giro: float, hora: float) -> void:
	bita.modo("mira")
	ui.hud(false)
	await d.ui.fundido(1.0, 0.3)
	devuelve()
	await d.afuera(suelo(p), giro, hora)
	montones.visible = true
	_barre = null
	_barre_t = -1

## Noche que se alcanza a ver: luz de luna pareja. Sin esto, en el teléfono todo salía negro
func luna(k := 0.5) -> void:
	var e := d.m.amb.environment
	e.ambient_light_color = Color("7f92e0")
	e.ambient_light_sky_contribution = 0.0
	e.ambient_light_energy = k

func abre(t := 0.5) -> void:
	await d.ui.fundido(0.0, t)

# ================================================================ la foto

## Todos a la foto. ids: quiénes salen contigo. cam: dónde va la cámara. barre: [posición, giro, oficio] de Walter, al fondo
func toma_foto(id: String, ids: Array, centro: Vector3, cam: Vector3, barre: Array, titulo: String, gana := true) -> void:
	await d.ui.fundido(1.0, 0.18)
	manda(false)
	ui.ocupado = true
	if j.en_patin:
		j.bajar_patin()
	var der := (centro - cam)
	der.y = 0.0
	der = der.normalized().cross(Vector3.UP)
	var giro := d.mirar_hacia(centro, cam)
	var n := ids.size() + 1
	var i := 0
	var gente := []
	for q in ["yo"] + ids:
		var k := (i - (n - 1) * 0.5) * 0.62 if q != "yo" else 0.0
		if q == "yo":
			k = -0.5 * 0.62 if n % 2 == 0 else 0.0
		else:
			# los demás a los lados del que juega
			var lado := 1.0 if i % 2 == 1 else -1.0
			k = lado * ceilf(i / 2.0) * 0.64 + (-0.31 if n % 2 == 0 else 0.0)
		var p := centro + der * k + (centro - cam).normalized() * Vector3(1, 0, 1) * (0.10 * absf(k))
		if not j.dentro:
			p = suelo(p)
		if q == "yo":
			j.fijo = true
			j.global_position = p
			j.cuerpo.rotation.y = giro
			j.persona.position = Vector3.ZERO
			j.persona.rotation.y = 0.0
			j.persona.mirar_a = null
			j.persona.tocar("Quieto", 0.0)
			gente.append(j.persona)
		else:
			var x := pon(q, p, giro - k * 0.25)
			x.mirar_a = null
			gente.append(x)
		i += 1
	for x in gente:
		x.gesto = "sonrisa" if gana or x != j.persona else "duda"
	var w := Barrendero.pon(self, barre[0], barre[1], barre[2])
	_barre = w
	d.cine.look_at_from_position(cam, centro + Vector3(0, 1.18, 0))
	d.cine.fov = 44 if not ui.parado() else 40
	d.cine.current = true
	d.retrato.sujeto = centro + Vector3(0, 1.6, 0)
	await espera(0.12)
	await d.ui.fundido(0.0, 0.2)
	# mientras cuentan, cada toque cambia tu pose
	var poses := ["Quieto", "Saludar", "Timido", "cruzados", "cadera", "Tomar"]
	var k2 := 0
	var tarjeta := ui.sombra(ui.letra("Toca para cambiar de pose", 30, HoraUI.BLANCO, true, ui.negra), 10)
	ui.raiz.add_child(tarjeta)
	tarjeta.size = Vector2(ui.raiz.size.x, 40)
	tarjeta.position = Vector2(0, ui.raiz.size.y - 110)
	bita.modo("juega")
	ui.espera = {"tipo": "pose", "n": 1, "cb": func(_i): ui._tocado = true}
	for cuenta in [3, 2, 1]:
		ui.salta(str(cuenta), ui.raiz.size * Vector2(0.5, 0.18), HoraUI.SOL, 96)
		Jugo.toca("bip", -10, 0.8 if cuenta > 1 else 1.0)
		var t := 0.0
		ui._tocado = false
		while t < 0.85:
			await get_tree().process_frame
			t += get_process_delta_time()
			if ui._tocado:
				ui._tocado = false
				k2 += 1
				var q: String = poses[k2 % poses.size()]
				var esa := q[0] == q[0].to_upper()
				j.persona.porte.pose = "" if esa else q
				j.persona.tocar(q if esa else "Quieto", 0.12)
				j.persona.gesto = ["sonrisa", "sorpresa", "", "duda"][k2 % 4]
				Jugo.toca("toque", -8, 1.0 + 0.08 * (k2 % 5))
				bita.ev("toca", {"que": "pose"})
	ui.espera = {}
	bita.modo("mira")
	tarjeta.queue_free()
	var img := await _captura(w)
	Jugo.toca("h_camara", -2)
	var fl := ColorRect.new()
	fl.color = Color.WHITE
	fl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.raiz.add_child(fl)
	fl.create_tween().tween_property(fl, "modulate:a", 0.0, 0.35)
	fl.get_tree().create_timer(0.4).timeout.connect(fl.queue_free)
	if not img.is_empty():
		img.titulo = titulo
		img.id = id
		fotos.append(img)
	var quien: String = str(T.puertas[id].firma) if T.puertas.has(id) else ""
	var fs := []
	if quien != "":
		var f: Dictionary = T.firmas[quien]
		fs.append({"t": f.t, "color": f.color})
	if not img.is_empty():
		await Papel.foto(ui, img.img, titulo, fs)
	ui.ocupado = false
	j.persona.gesto = ""
	j.persona.porte.pose = ""
	j.fijo = false

## Lo que ve la cámara, sin letreros, y en qué parte del cuadro quedó Walter
func _captura(w: Persona) -> Dictionary:
	var cab := w.global_position + Vector3(0, 1.78 * w.modelo.scale.y, 0)
	var pie := w.global_position
	var tam := get_viewport().get_visible_rect().size
	var c := d.cine
	var a := c.unproject_position(cab)
	var b := c.unproject_position(pie)
	var alto := absf(b.y - a.y)
	var r := Rect2(Vector2(a.x - alto * 0.24, a.y - alto * 0.05), Vector2(alto * 0.48, alto * 1.1))
	if DisplayServer.get_name() == "headless" or get_viewport().disable_3d:
		var im0 := Image.create(64, 40, false, Image.FORMAT_RGB8)
		im0.fill(Color("6a7a5a"))
		return {"img": ImageTexture.create_from_image(im0), "r": Rect2(0.7, 0.3, 0.1, 0.4)}
	ui.visible = false
	d.ui.visible = false
	mando.visible = false
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	ui.visible = true
	d.ui.visible = true
	mando.visible = true
	if im == null or im.is_empty():
		return {}
	im.convert(Image.FORMAT_RGB8)
	# recorte 16:10 del centro
	var iw := im.get_width()
	var ih := im.get_height()
	var cw := mini(iw, int(ih * 1.6))
	var ch := mini(ih, int(cw / 1.6))
	var org := Vector2((iw - cw) / 2, (ih - ch) / 2)
	im = im.get_region(Rect2i(int(org.x), int(org.y), cw, ch))
	im.resize(800, 500, Image.INTERPOLATE_LANCZOS)
	var esc := Vector2(iw, ih) / tam
	var r2 := Rect2((r.position * esc - org) / Vector2(cw, ch), r.size * esc / Vector2(cw, ch))
	return {"img": ImageTexture.create_from_image(im), "b": Marshalls.raw_to_base64(im.save_jpg_to_buffer(0.72)), "r": r2}

# ================================================================ la libreta

func abre_libreta(tacha := true, nuevo := "") -> void:
	await Papel.libreta(ui, g, tacha, nuevo)
	_guarda()

func sosp(id: String) -> Dictionary:
	for s in g.sosp:
		if s.id == id:
			return s
	return {}

## Ya viste cómo escribe: se llena lo que falta
func aprende(id: String) -> bool:
	var s := sosp(id)
	if s.is_empty() or int(s.lapiz) == int(T.firmas[id].lapiz) and int(s.zurdo) == int(T.firmas[id].zurdo) and int(s.papel) == int(T.firmas[id].papel):
		return false
	for k in ["papel", "lapiz", "zurdo"]:
		s[k] = int(T.firmas[id][k])
	return true

# ================================================================ portada

func _portada() -> int:
	return await load("res://demo/codigo/hora/portada.gd").new().correr(self)

func _prologo() -> void:
	await load("res://demo/codigo/hora/prologo.gd").new().correr(self)

func _plaza() -> void:
	await load("res://demo/codigo/hora/prologo.gd").new().plaza(self)

func _adrian() -> void:
	await load("res://demo/codigo/hora/adrian.gd").new().correr(self)

func _rio() -> void:
	await load("res://demo/codigo/hora/rio.gd").new().correr(self)

func _fiesta() -> void:
	await load("res://demo/codigo/hora/fiesta.gd").new().correr(self)

func _faroles() -> void:
	await load("res://demo/codigo/hora/faroles.gd").new().correr(self)

func _parada() -> void:
	await load("res://demo/codigo/hora/parada.gd").new().correr(self)

func _fin() -> void:
	await load("res://demo/codigo/hora/fin.gd").new().correr(self)

# ================================================================ los cinco turnos

func punto_de(id: String) -> Vector3:
	var p: Array = T.puertas[id].punto
	return suelo(Vector3(p[0], 0, p[1]))

## Tres puertas: abiertas a esa hora, nunca una que ya hiciste, y primero las que menos te han ofrecido. Así ninguna
## sale en todos los turnos. Entre dos igual de nuevas gana la de un sabor que todavía no está en la mesa.
func opciones(k: int) -> Array:
	var h: float = HORAS[k]
	var ab := PUERTAS.filter(func(id): return not g.hechas.has(id) and h >= float(T.puertas[id].horas[0]) - 0.01 and h <= float(T.puertas[id].horas[1]))
	var r := []
	if OS.has_environment("PUERTA"):
		for id in OS.get_environment("PUERTA").split(","):
			if ab.has(id) or not g.hechas.has(id):
				return [id]
	# si solo queda una abierta, otra se queda abierta un rato más: siempre se escoge
	if ab.size() < 2:
		ab += PUERTAS.filter(func(id): return not g.hechas.has(id) and not ab.has(id)).slice(0, 2 - ab.size())
	var v: Dictionary = g.get("vistas", {})
	var antes: Array = g.get("antes", [])
	var az := func(id): return hash(id + str(g.semilla) + str(k)) % 10
	while r.size() < 3 and r.size() < ab.size():
		var mejor := ""
		var mp := INF
		for id in ab:
			if r.has(id):
				continue
			var x: float = int(v.get(id, 0)) * 100.0 + (60.0 if antes.has(id) else 0.0) + az.call(id)
			if r.any(func(o): return T.puertas[o].sabor == T.puertas[id].sabor):
				x += 45.0
			if cierra(id, k):
				x -= 130.0          # hoy ya no vuelve a abrir: que se alcance a ver
			if x < mp:
				mp = x
				mejor = id
		r.append(mejor)
	for id in r:
		v[id] = int(v.get(id, 0)) + 1
	g.antes = r.duplicate()
	g.vistas = v
	return r

## Es el último turno en que esa puerta abre
func cierra(id: String, k: int) -> bool:
	return k + 1 < HORAS.size() and float(HORAS[k + 1]) > float(T.puertas[id].horas[1])

func _turno(k: int) -> void:
	var h: float = HORAS[k]
	if not g.has("semilla"):
		g.semilla = rng.randi() % 9999
	d.m.poner_hora(h)
	montones.junta()
	montones.visible = true
	perdidas.visible = true
	if perdidas.lista.is_empty():
		perdidas.pon()
	ui.reloj(RELOJ[k], k)
	ui.hud(true)
	var ops := opciones(k)
	var cartas := ops.map(func(id):
		var p: Dictionary = T.puertas[id]
		var m := punto_de(id).distance_to(j.global_position)
		return {"icono": p.icono, "sabor": p.sabor, "nombre": p.nombre, "quien": p.quien, "dice": p.dice, "lejos": "Última vez hoy" if cierra(id, k) else "%d m" % int(m)})
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var i := 0
	if ops.size() > 1:
		i = await Papel.puertas(ui, RELOJ[k] + ". ¿A dónde vas?", cartas)
	var id: String = ops[i]
	await viaja(punto_de(id), str(T.puertas[id].icono), HoraUI.SABOR[T.puertas[id].sabor], "Entrar", k)
	await puerta(id, k)

## Vas de verdad: patín, montones, gente y Walter en el camino. "Ir directo" siempre está
func viaja(meta: Vector3, icono: String, color: Color, texto: String, k := -1, radio := 3.4) -> void:
	_directo = false
	if OS.has_environment("SINVIAJE"):
		return
	var ruta := Rutas.camino(j.global_position, meta)
	if k >= 0:
		_pon_barre(k, ruta)
	manda(true)
	ui.hud(true)
	if Patin.tengo() and j.global_position.distance_to(meta) > 14.0 and not j.en_patin:
		j.subir_patin()
	ui.marcas = [{"p": meta + Vector3(0, 2.6, 0), "icono": icono, "color": color}]
	ui.b_directo.visible = j.global_position.distance_to(meta) > 25.0
	meta_viaje = meta
	var ya := [false]
	var t := 0.0
	while not ya[0] and not _directo:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if not mando.manda():
			continue
		var p := j.global_position
		var lejos := Vector2(p.x - meta.x, p.z - meta.z).length()
		_lugares()
		_acc_f = Callable()
		if lejos < radio:
			usa(texto, func(): ya[0] = true)
		elif _barre and is_instance_valid(_barre) and not _barre_ya and k >= 0 and _barre.global_position.distance_to(p) < 3.0:
			usa("Saludar", func(): _saluda(k))
		elif d._cerca == null:
			_acc_txt = ""
		if _barre and is_instance_valid(_barre) and not _barre_ya and _barre.global_position.distance_to(p) < 9.0:
			_barre.mirar_a = j
		if t > 50.0 and int(t * 1.6) % 2 == 0:
			ui.b_directo.modulate = Color(1.3, 1.25, 0.9)
		else:
			ui.b_directo.modulate = Color.WHITE
	meta_viaje = null
	ui.marcas = []
	ui.b_directo.visible = false
	_acc_f = Callable()
	_acc_txt = ""
	bita.ev("viaje", {"dura": snappedf(t, 0.1), "directo": _directo})
	if _directo:
		bita.modo("mira")
	manda(false)
	if j.en_patin:
		j.bajar_patin()

# ---------------------------------------------------------------- Walter en el camino

## Está donde rompiste un montón, sobre tu ruta. El juego no lo señala
func _pon_barre(k: int, ruta: PackedVector3Array) -> void:
	_barre_ya = false
	_barre_t = k
	if ruta.size() < 4:
		return
	var i := clampi(int(ruta.size() * 0.42), 2, ruta.size() - 2)
	var v := (ruta[i + 1] - ruta[i - 1]).normalized()
	var lado := v.cross(Vector3.UP)
	var p := ruta[i] + lado * 1.9
	for s in [1.9, -1.9, 1.1, -1.1]:
		var q: Vector3 = ruta[i] + lado * s
		var c := Rutas.celda(q)
		if not Rutas.malla().is_point_solid(c) and Vector2(Rutas.X0 + c.x * 2 + 1 - q.x, Rutas.Z0 + c.y * 2 + 1 - q.z).length() < 1.6:
			p = q
			break
	d.quitar("walter")
	_barre = Barrendero.pon(self, suelo(p), d.mirar_hacia(p, ruta[i] - v * 2.0), "barre")
	# con su montón recién hecho
	var m := Montones.uno(k)
	_barre.get_parent().add_child(m)
	m.position = suelo(p + Basis(Vector3.UP, _barre.rotation.y) * Vector3(-0.2, 0, -1.25))
	m.scale = Vector3.ONE * 0.8
	_barre.tree_exiting.connect(m.queue_free)

func _saluda(k: int) -> void:
	if _barre_ya:
		return
	_barre_ya = true
	var x: Dictionary = T.barre[clampi(k, 0, T.barre.size() - 1)]
	var w := _barre
	Barrendero.de(w).saluda(j, 14.0)
	w.rotation.y = d.mirar_hacia(w.global_position, j.global_position)
	if j.en_patin:
		j._vel = minf(j._vel, 1.0)
	j.persona.mirar_a = w
	var mo := int(g.montones)
	ui.globo(w, llena(str(x.di), {"van": "Se le ve en los tenis." if mo == 0 else ("Ya va un montón." if mo == 1 else "Van %d montones." % mo)}), 7.5)
	var ops: Array = x.ops.duplicate()
	if g.raras.size() >= 3 and not g.confronto:
		ops[-1] = T.confronta.op
	var i := await ui.al_paso(ops, 9.0)
	j.persona.mirar_a = null
	g.saludos[str(k)] = i
	if not is_instance_valid(w):
		return
	w.tocar("Quieto", 0.3)
	if i >= 0 and str(ops[i]) == str(T.confronta.op):
		g.confronto = true
		g.sexta = "walter"
		w.gesto = "sonrisa"
		ui.globo(w, T.confronta.re, 3.5)
	elif i >= 0:
		ui.globo(w, str(x.re[i]), 3.6)
		if k == T.barre.size() - 1:
			g.consejo = i
	bita.ev("saluda", {"k": k, "i": i})
	# lo que recogiste va a su caja
	var t: int = int(g.get("traes", 0))
	if t > 0:
		await espera(1.6)
		if not is_instance_valid(w):
			return
		var suyo: bool = g.get("halladas", []).has("sobre") and not g.has("sobre")
		g.entregadas = int(g.get("entregadas", 0)) + t
		if suyo:
			g.sobre = 1
			w.gesto = "triste"
			ui.globo(w, T.caja.sobre, 4.0)
		else:
			ui.globo(w, llena(str(T.caja.di[mini(int(g.get("entregas", 0)), T.caja.di.size() - 1)]), {"n": g.entregadas}), 3.4)
		g.entregas = int(g.get("entregas", 0)) + 1
		g.traes = 0
		Jugo.toca("bien", -9, 1.1)
	Jugo.toca("bien", -14, 0.9)

# ================================================================ una puerta

func puerta(id: String, k: int) -> void:
	bita.que = id
	ui.hud(false)
	var jg: JuegoHora = load("res://demo/codigo/hora/j_%s.gd" % id).new()
	jg.u = self
	jg.id = id
	jg.name = "J_" + id
	add_child(jg)
	Jugo.toca("puerta", -10)
	await jg.entra(HORAS[k])
	# dos pasos de física para que la cámara de la plática ya sepa dónde hay paredes y muebles
	await get_tree().physics_frame
	await get_tree().physics_frame
	await jg.platica()
	var q: Array = T.puertas[id].nivel
	var nivel := await ui.elige(q[0], q[1], q[2], "", false)
	if OS.has_environment("NIVEL"):
		nivel = int(OS.get_environment("NIVEL"))
	ui.cierra()
	var mejor := {}
	var n := 0
	while true:
		n += 1
		jg.nivel = nivel
		bita.ev("empieza", {"id": id, "nivel": nivel})
		var t0 := bita.t
		var r: Dictionary = await jg.juega()
		bita.modo("mira")
		r.nivel = nivel
		bita.ev("termina", {"id": id, "nivel": nivel, "gano": r.gano, "cerca": r.get("cerca", false), "dura": snappedf(bita.t - t0, 0.1), "p": r.get("p", 0.0)})
		if mejor.is_empty() or (r.gano and not mejor.gano) or float(r.get("p", 0)) > float(mejor.get("p", 0)):
			mejor = r
		var mas: bool = r.gano and nivel < 2
		var otra := await Papel.marcador(ui, r.grande, r.chico, str(T.puertas[id].aprende) if n == 1 else "", r.gano, "Otra, más difícil" if mas else "Otra")
		if not otra:
			break
		if mas:
			nivel += 1
		await jg.otra()
	g.veces[id] = n
	mejor.erase("nodo")
	g.res[id] = mejor
	g.hechas.append(id)
	await jg.despues(mejor)
	var f: Dictionary = jg.para_foto()
	await toma_foto(id, f.ids, f.centro, f.cam, f.barre, RELOJ[k] + "  " + str(T.puertas[id].nombre), mejor.gano)
	var firma: String = T.puertas[id].firma
	var sabe_algo := aprende(firma)
	if sabe_algo:
		await d.ui.fundido(1.0, 0.25)
	await jg.termina()
	jg.queue_free()
	await sale(punto_de(id) + _hacia_afuera(id), d.mirar_hacia(punto_de(id), punto_de(id) + _hacia_afuera(id)), HORAS[k] + 0.9)
	await _llega_hoja(id, mejor, k)
	if sabe_algo:
		await abre_libreta(true, firma)
	_guarda()

func _hacia_afuera(id: String) -> Vector3:
	# un par de pasos hacia donde hay más lugar
	var p := punto_de(id)
	var mejor := Vector3.ZERO
	var md := -1.0
	for i in 8:
		var v := Vector3(cos(i * PI / 4), 0, sin(i * PI / 4)) * 5.0
		var c := libre_en(p + v)
		var dd := c.distance_to(p + v)
		if dd < 1.5 and Rutas.piso(c) != 0 and md < 1.0:
			md = 1.0
			mejor = c - p
		elif dd < 1.5 and md < 0.0:
			md = 0.5
			mejor = c - p
	return mejor if md >= 0.0 else Vector3(0, 0, 3)

# ---------------------------------------------------------------- cómo llega cada hoja

var _forma := 0

func _llega_hoja(id: String, r: Dictionary, k: int) -> void:
	var p := j.global_position
	var fr := -j.cuerpo.global_basis.z
	var hoja := HojaVolante.nueva()
	d.add_child(hoja)
	_forma = (_forma + 1) % 3
	d.cine.look_at_from_position(p + fr * 2.7 + fr.cross(Vector3.UP) * 1.3 + Vector3(0, 1.75, 0), p + Vector3(0, 1.15, 0))
	d.cine.fov = 46
	d.cine.current = true
	ui.ocupado = false
	var leer := [false]
	match _forma:
		0:
			# avioncito que te pega en la cabeza
			hoja.avion()
			hoja.global_position = p - fr * 9.0 + Vector3(2.0, 3.4, 0)
			await abre(0.35)
			Jugo.toca("h_viento", -10, 1.4)
			await hoja.vuela(p + Vector3(0, 1.78, 0) - fr * 0.12, 0.85, 0.7)
			Jugo.toca("toque", -2, 0.8)
			Jugo.sacude(0.25)
			ui.salta("¡Toc!", p + Vector3(0, 2.0, 0), HoraUI.SOL)
			j.persona.gesto = "sorpresa"
			await hoja.vuela(suelo(p + fr * 0.75), 0.4, 0.25)
		1:
			# clavada en el patín
			var pt := Patin.crear()
			d.add_child(pt)
			pt.global_position = suelo(p + fr.cross(Vector3.UP) * -1.1 + fr * 0.3)
			pt.rotation.y = j.cuerpo.rotation.y + 0.5
			hoja.reparent(pt)
			hoja.position = Vector3(0, 0.86, -0.47)
			hoja.rotation = Vector3(-1.35, 0, 0)
			hoja.tree_exiting.connect(pt.queue_free)
			await abre(0.35)
		2:
			# la trae el viento y se te atora en el pie
			hoja.global_position = suelo(p + fr * 7.0 + fr.cross(Vector3.UP) * 3.0) + Vector3(0, 0.6, 0)
			await abre(0.35)
			Jugo.toca("h_viento", -9)
			await hoja.vuela(suelo(p + fr * 0.32) + Vector3(0, 0.05, 0), 1.1, 0.9)
	usa("Leer", func(): leer[0] = true)
	ui.accion("Leer")
	ui.espera = {"tipo": "seguir", "n": 1, "largo": 6, "cb": func(_i): leer[0] = true}
	bita.modo("juega")
	while not leer[0]:
		await get_tree().process_frame
		ui.accion("Leer")
		if ui._tocado and not ui.ocupado:
			leer[0] = true
		ui._tocado = false
	bita.modo("mira")
	ui.espera = {}
	_acc_f = Callable()
	_acc_txt = ""
	ui.accion("")
	hoja.queue_free()
	j.persona.gesto = ""
	await lee_hoja(id, r, k)

func datos_hoja(id: String, r: Dictionary, k: int) -> Dictionary:
	var x: Dictionary = g.dicho.duplicate()
	x.h = RELOJ[k] if k >= 0 else ""
	x.merge(r.get("dato", {}), true)
	return x

func lee_hoja(id: String, r: Dictionary, k: int) -> void:
	var p: Dictionary = T.puertas[id]
	var x := datos_hoja(id, r, k)
	var ls: Array = []
	for t in p.hoja:
		var s := llena(str(t), x)
		if not "{" in s:
			ls.append(s)
	if k == 1 and g.primera != "":
		ls.insert(1, "Cree que es %s. Ni cerca." % ui.nombre(g.primera))
	if g.adrian == "cae" and not g.has("adrian_dicho"):
		g.adrian_dicho = 1
		ls.insert(1, T.adrian.hoja)
	while ls.size() > 3:
		ls.remove_at(2)
	var donde := 1 + (hash(id + str(g.get("semilla", 1))) % ls.size())
	ls.insert(donde, str(p.rara))
	await Papel.hoja(ui, ls, {"rara": donde, "pista": p.pista, "montones": g.montones})
	g.raras.append(p.sabe)
	ui.b_libreta.set_meta("ya", 1)
	bita.ev("pista", {"id": id})

# ================================================================ pruebas

## Un día inventado para empezar en cualquier etapa
func _inventa(paso: String) -> void:
	Partida.nueva()
	Partida.v.merge({"nombre": "Alex", "genero": "f" if OS.has_environment("ELLA") else "m", "cuerpo": "jf1" if OS.has_environment("ELLA") else "jm1", "tinte": "2a62b8", "patin": {"color": "e07a5f", "tabla": 2, "luz": "fff1d0"}}, true)
	_nuevo()
	g.semilla = 7
	g.paso = paso if PASOS.has(paso) else "prologo"
	var i := PASOS.find(g.paso)
	g.primera = "nour"
	g.dicho = {"origen": "construir algo"}
	d.armario.refrescar()
	d.vestir_jugador()
	j.visible = true
	var todas := ["disco", "puente", "radio", "guardia", "juicio", "tramoya", "basquet"]
	var hs: Array = todas.slice(0, clampi(i - 2 - (1 if i > 6 else 0), 0, 7))
	for id in hs:
		g.hechas.append(id)
		g.veces[id] = 2 if id == "puente" else 1
		g.res[id] = {"gano": true, "p": 0.7}
		g.raras.append(T.puertas[id].sabe)
		aprende(T.puertas[id].firma)
		if sosp(T.puertas[id].firma).lapiz >= 0:
			sosp(T.puertas[id].firma).tachado = true
	if i >= 1:
		g.montones = 14
		g.dicho.merge({"perder": "se ríe", "dolor": "dice que está bien", "caer": "busca por dónde tronó", "aplauso": "que lo necesiten"})
		g.saludos = {"0": 0, "1": 1, "2": 0, "5": 2}
	if i >= 11:
		for id in hs + ["rio"]:
			var ruta := "res://demo/interfaz/hora/prueba_foto.jpg"
			var im := Image.create(320, 200, false, Image.FORMAT_RGB8)
			im.fill(Color.from_hsv(randf(), 0.3, 0.6))
			if ResourceLoader.exists(ruta):
				im = (load(ruta) as Texture2D).get_image()
			fotos.append({"img": ImageTexture.create_from_image(im), "r": Rect2(0.70, 0.30, 0.10, 0.42), "titulo": id, "id": id})
	arregla_montones()
	var p := d.m.punto("estatua", 0.1) if false else Vector3(-34, 0.1, 6)
	d.gente.visible = true
	d.m.adentro(false)
	d.m.poner_hora(9.2)
	j.llevar(suelo(p), PI / 2)
	d.ui.fundido(0.0, 0.2)
	ui.b_libreta.set_meta("ya", 1)

func arregla_montones() -> void:
	var a := suelo(Vector3(-34, 0, 6))
	var rs := []
	for id in PUERTAS:
		rs.append([a, punto_de(id)])
	rs.append([punto_de("juicio"), punto_de("puente")])
	rs.append([punto_de("guardia"), punto_de("robot")])
	rs.append([punto_de("radio"), punto_de("basquet")])
	montones.reparte(rs)
