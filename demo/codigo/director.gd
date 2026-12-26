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
var retrato: LuzRetrato
var bici: Node3D
var actores := {}
var usos := []            # cosas que se pueden usar con E
var fijos := []           # lo que siempre esta en el campus: tiendas, objetos escondidos, gente
var armario: Armario
var recorrido: Recorrido
var sala := {}
var cartas: Dictionary
var listo := false
var escena_actual := ""
signal _usado(u)
var con_quien := ""        # con quien es la platica del semestre
var _cerca = null
var _paso: Paso = null
var _paso_de := 0
var _guia_t := 0.0
var lado_k := 0.7
var _reloj_fps := 0.0
var _lentos := 0

func _ready() -> void:
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	w.content_scale_size = Vector2i(1280, 720)
	Graficos.ajustar_vista(get_viewport())
	if OS.has_feature("mobile"):
		Engine.max_fps = 60
	add_child(Medidor.new())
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
	Guion.cargar(["dia", "origen", "amor", "capitulos"])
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
	retrato = LuzRetrato.poner(self, null)
	retrato.mundo = m
	gente = Gente.new()
	gente.mundo = m
	gente.jugador = j
	add_child(gente)
	for n in ["puerta_oficina", "entrada", "capilla", "puerta_dormitorio", "patio", "plaza", "escalinata_abajo", "puerta_ciencias", "puerta_comedor"]:
		gente.destinos.append(m.punto(n))
	gente.poblar([14, 22, 30][int(Partida.cfg.calidad)], m.puntos.zonas_gente.map(func(z): return [Vector3(z[0], 0.06, z[1]), int(z[2])]))
	gente.nombrar()
	armario = Armario.crear(self)
	bici = load("res://demo/codigo/bici.gd").crear()
	add_child(bici)
	bici.visible = false
	recorrido = Recorrido.crear(self)
	if not UnDia.pedido():
		Tactil.crear(self)
	c.queue_free()
	listo = true
	if UnDia.pedido():
		UnDia.abrir(self)
		return
	if OS.has_environment("MIDE"):
		var vg: Node = load("res://demo/codigo/vigia.gd").new()
		vg.d = self
		add_child(vg)
	if OS.has_environment("AUTO"):
		var b: Node = load("res://demo/codigo/robot.gd").new()
		b.d = self
		add_child(b)
	if OS.has_environment("APERTURA"):
		Partida.nueva()
		load("res://demo/codigo/apertura.gd").new().abrir(self)
		return
	if OS.has_environment("PRUEBA_ROPA"):
		armario.probar_todo()
		return
	if OS.has_environment("VER_ARMARIO"):
		armario.ver()
		return
	load("res://demo/codigo/maleta.gd").new().abrir(self)

# ------------------------------------------------------------------ utilidades

func espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

func vestir_jugador() -> void:
	var f := ficha_jugador()
	j.vestir(Persona.nueva(f[0], f[1], "tu"))

## El cuerpo y los rasgos del jugador, para vestirlo o para copiarlo (deportes)
func ficha_jugador() -> Array:
	var c := {"tinte": Partida.v.get("tinte", "8c1f2f")}
	var id: String = Partida.v.cuerpo
	if Partida.v.has("raza"):
		# el rostro sale de mezclar a los padres que elegiste; el cuerpo toma el mismo origen
		var g: String = "m" if Partida.v.get("genero", "m") == "m" else "f"
		id = "j%s0" % g
		c.merge({"raza": Partida.v.raza, "mezcla": {"madre": Partida.v.get("madre", "rosa"), "padre": Partida.v.get("padre", "jorge"), "nombre": Partida.v.get("nombre", ""), "genero": g, "rasgos": Partida.v.get("rasgos", {})}}, true)
		var ra: Dictionary = Partida.v.get("rasgos", {})
		c.estatura = float(ra.get("estatura", 1.0))
		c.robusto = float(ra.get("robusto", 0.0))
	# lo que compraste y como te peinaste
	c.merge(Armario.ficha(), true)
	c.erase("tinte")
	return [id, c]

## "", "fiesta" o "formal": cambia como se viste la gente que llega a la escena
var ocasion := ""

func poner(id: String, p: Vector3, giro: float, an := "Quieto", cuerpo := "") -> Persona:
	var x: Persona = actores.get(id)
	if x == null:
		x = Persona.nueva(id if cuerpo == "" else cuerpo, Persona.look(id, int(Partida.v.get("dia", 0)), ocasion), id)
		if x.porte and Porte.DE.has(id):
			x.porte.pose = Porte.DE[id]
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
	if an.begins_with("Sentado"):
		var t := al_asiento(marca(n), sala.marcas[n][1])
		return poner(id, t[0], t[1], an)
	return poner(id, marca(n), sala.marcas[n][1], an)

## La pose de sentado deja la cadera 27 cm detras de los pies del personaje. Si hay una silla o un
## sillon cerca de la marca, se acomoda para que la cadera caiga en el asiento y la espalda y los
## brazos no atraviesen el respaldo. Regresa [posicion, giro].
func al_asiento(p: Vector3, giro: float) -> Array:
	if sala.is_empty():
		return [p, giro]
	return Director.acomodar_asiento(sala.nodo, p, giro)

static func acomodar_asiento(nodo: Node3D, p: Vector3, giro: float) -> Array:
	if not nodo.has_meta("asientos"):
		return [p, giro]
	var o: Vector3 = nodo.position
	var mejor = null
	var dmin := 0.8
	for a in nodo.get_meta("asientos"):
		var q: Vector3 = o + a[0]
		var dd := Vector2(q.x - p.x, q.z - p.z).length()
		if dd < dmin:
			dmin = dd
			mejor = a
	if mejor == null:
		return [p, giro]
	var g: float = mejor[1]
	# silla: la espalda toca el respaldo delgado; sillon: el cojin del respaldo es mas grueso
	var adelante := 0.17 if mejor[2] == "silla" else 0.2
	var c: Vector3 = o + mejor[0] + Basis(Vector3.UP, g) * Vector3(0, 0, -adelante)
	return [Vector3(c.x, p.y, c.z), g]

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
		retrato.sujeto = null
		j.fijo = false
		ui.cerrar_dialogo()
		j.cam.current = true
		for a in actores.values():
			a.hablando = false
			a.gesto = ""
		if not OS.has_environment("AUTO") and not Tactil.activo:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Para platicar se paran a metro y cuarto, no a dos metros y medio
func _arrima(x: Persona) -> void:
	if j.fijo or j.persona.actual in ["Sentado", "Leer"] or x.actual.begins_with("Sentado"):
		return
	var v := j.global_position - x.global_position
	v.y = 0.0
	var l := v.length()
	if l < 1.35 or l > 4.5:
		return
	var meta := x.global_position + v / l * 1.28
	meta.y = j.global_position.y
	var q := PhysicsRayQueryParameters3D.create(j.global_position + Vector3(0, 0.7, 0), meta + Vector3(0, 0.7, 0), 1, [j.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	if not j.dentro:
		meta.y = maxf(m.altura(meta.x, meta.z), 0.03) + 0.02
	j.global_position = meta

## Corre una escena escrita y devuelve el control al jugador
func platica(n: String, con := "") -> void:
	if j.bici_puesta:
		j.bajar_bici()
	if j.en_patin:
		j.bajar_patin()
	libre(false)
	ui.ocupado = true
	_plano = 0
	if con == "":
		j.cam.current = true
	if con != "" and actores.has(con):
		_arrima(actores[con])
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
	var dia := Obra.luz_de_ventanas(sala.nodo, hora)
	m.adentro(true, amb[0], amb[1] * lerpf(1.0, 0.86, dia))
	if n in ["rio", "pista", "estadio", "calle"]:
		m.al_aire()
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
	# siempre del mismo lado del eje, para que nadie "brinque" de lugar entre un plano y otro
	var gira := -1.0 if q != "yo" else 1.0
	var sentado: bool = q != "yo" and actores[q].actual.begins_with("Sentado")
	var hay_otro := b.distance_to(a) < 2.8 and b.distance_to(a) > 0.8 and b != Vector3.ZERO
	_plano += 1
	# la primera linea presenta a los dos; despues, planos cerrados de quien habla, sin el hombro del otro encima
	if _plano == 1 and hay_otro and not sentado:
		var medio := (a + b) * 0.5
		var fuera := dir.rotated(Vector3.UP, deg_to_rad(90.0 * gira))
		for s in [1.0, -1.0]:
			for giro in [18.0, 38.0, 0.0, -20.0]:
				var p2: Vector3 = medio + fuera.rotated(Vector3.UP, deg_to_rad(giro * -gira)) * s * (1.75 + b.distance_to(a) * 0.42) + Vector3(0, 0.05, 0)
				if _toma_libre(medio, p2, [q, "yo" if q != "yo" else otro]):
					_encuadra(p2, medio + Vector3(0, -0.22, 0), 34.0, p2.distance_to(medio))
					retrato.sujeto = a
					return
	# se prueban muchos lugares y gana el que mejor deja ver la cara, sin nadie enfrente
	# el angulo se mide desde su cara, no desde el otro: sentados a la mesa miran de lado
	var quien: Persona = j.persona if q == "yo" else actores[q]
	var cara := quien.frente_cara()
	cara.y = 0.0
	cara = cara.normalized() if cara.length() > 0.2 else dir
	var hacia_otro := signf(cara.cross(dir).y) if absf(cara.cross(dir).y) > 0.12 else gira
	var mejor := INF
	var toma := []
	for d in [1.52, 1.90, 2.40]:
		for k in range(-8, 9):
			var ang := k * 9.0 + 3.0
			var p: Vector3 = a + cara.rotated(Vector3.UP, deg_to_rad(ang * hacia_otro)) * d + Vector3(0, 0.03, 0)
			var c := _estorbo(a, p, [q])
			if c == INF:
				continue
			c += absf(absf(ang) - 26.0) * 0.014 + (0.16 if ang < 0.0 else 0.0) + (d - 1.52) * 0.30
			if c < mejor:
				mejor = c
				toma = [p, ang, d]
	if not toma.is_empty():
		var p: Vector3 = toma[0]
		var va := (a - p).normalized()
		# mira hacia donde esta el otro: se le deja aire de ese lado. De mas lejos, lente mas largo
		_encuadra(p, a + Vector3(0, -0.15, 0) + va.cross(Vector3.UP) * signf(toma[1] * hacia_otro) * 0.12, rad_to_deg(2.0 * atan(tan(deg_to_rad(15.0)) * 1.52 / toma[2])), toma[2])
		retrato.sujeto = a
		return
	var lado := dir.cross(Vector3.UP) * (1.0 if q != "yo" else -1.0)
	var largo := clampf(b.distance_to(a) + 0.45, 1.25, 1.9)
	for s in [1.0, -1.0]:
		var p: Vector3 = a + dir * largo + lado * lado_k * s + Vector3(0, 0.06, 0)
		var cerca := Vector2(p.x - b.x, p.z - b.z)
		if cerca.length() < 0.62 and lado_k > 0.3:
			p += lado * s * (0.62 - cerca.length())
		var r := PhysicsRayQueryParameters3D.create(a, p, 1)
		var h := get_world_3d().direct_space_state.intersect_ray(r)
		if not h.is_empty():
			p = a + (h.position - a) * 0.86
			if a.distance_to(p) < 0.7 and s > 0:
				continue
		_encuadra(p, a + Vector3(0, -0.17, 0) - lado * s * 0.13, 28.0, a.distance_to(p))
		break
	retrato.sujeto = a

var _plano := 0

func _encuadra(p: Vector3, mira: Vector3, fov: float, foco: float) -> void:
	cine.look_at_from_position(p, mira)
	cine.fov = fov
	cine.current = true
	_toma_t = 0.0
	_toma_fov = fov
	_toma_en = cine.global_transform
	# el fondo se desenfoca un poco, como con un lente de retrato
	if int(Partida.cfg.get("calidad", 1)) >= 2 and Graficos.alto():
		if cine.attributes == null:
			cine.attributes = CameraAttributesPractical.new()
		var at: CameraAttributesPractical = cine.attributes
		at.dof_blur_far_enabled = true
		at.dof_blur_far_distance = foco + 0.9
		at.dof_blur_far_transition = 3.2
		at.dof_blur_amount = 0.036

## La camara de las platicas nunca esta congelada: se acerca despacito y respira apenas, como en la mano
var _toma_t := -1.0
var _toma_fov := 30.0
var _toma_en := Transform3D()
func _mueve_toma(dt: float) -> void:
	if _toma_t < 0.0:
		return
	# si otra escena ya movio la camara (el baile, el scooter), esta toma se acabo
	if cine.current and ui.ocupado and cine.global_transform.is_equal_approx(_toma_en):
		_toma_t += dt
		cine.fov = _toma_fov - 1.9 * (1.0 - exp(-_toma_t * 0.24))
		cine.h_offset = sin(_toma_t * 0.71) * 0.0045
		cine.v_offset = sin(_toma_t * 0.53 + 0.6) * 0.0030
	else:
		_toma_t = -1.0
		cine.h_offset = 0.0
		cine.v_offset = 0.0
		if cine.attributes is CameraAttributesPractical:
			cine.attributes.dof_blur_far_enabled = false

## Se puede poner la camara en p para ver a? Nada en medio, nadie en el cuadro que no toque y la camara no se mete en nadie
func _toma_libre(a: Vector3, p: Vector3, salen: Array) -> bool:
	return _estorbo(a, p, salen) < 0.3

## Que tanto estorba lo que hay entre la camara y la cara: 0 nada, INF no se puede
func _estorbo(a: Vector3, p: Vector3, salen: Array) -> float:
	var es := get_world_3d().direct_space_state
	if not es.intersect_ray(PhysicsRayQueryParameters3D.create(a, p + (p - a).normalized() * 0.18, 1)).is_empty():
		return INF
	var va := (a - p).normalized()
	# que tampoco tapen los hombros ni el pecho: una lampara, un respaldo, el borde de una mesa
	var der := va.cross(Vector3.UP).normalized()
	var c := 0.0
	for o in [der * 0.19 + Vector3(0, -0.10, 0), der * -0.19 + Vector3(0, -0.10, 0), Vector3(0, -0.26, 0)]:
		if not es.intersect_ray(PhysicsRayQueryParameters3D.create(p, a + o - va * 0.24, 1)).is_empty():
			c += 0.45
	var largo := a.distance_to(p)
	for k in actores.keys() + ["yo"]:
		if k in salen or (k == "yo" and not j.visible):
			continue
		var h3 := _cabeza(k)
		if h3 == Vector3.ZERO:
			continue
		var h := Vector2(h3.x - p.x, h3.z - p.z)
		if h.length() < 0.50:
			return INF
		var av := h.dot(Vector2(va.x, va.z))
		var fuera_eje := h.distance_to(Vector2(va.x, va.z) * av)
		if av > 0.0 and av < largo + 0.10:
			# delante o a la altura de quien habla: encima de la cara, nunca; asomado en la orilla, solo si no hay de otra
			if fuera_eje < 0.24 + 0.06 * av:
				return INF
			var orilla := 0.12 + av * 0.60 * 1.52 / maxf(largo, 1.52)
			if fuera_eje < orilla:
				c += 0.55 + 0.6 * (1.0 - fuera_eje / orilla) if av < largo * 0.86 else 0.12
		elif av > 0.0 and av < largo + 1.2 and fuera_eje < 0.34 + av * 0.10:
			c += 0.18
	return c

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
		"rom":
			Social.cambia_romance(Partida.v.anio, int(Partida.v.anio.dia), con_quien, float(a[1]))
			if absf(float(a[1])) >= 3.0:
				ui.flota("♥" if float(a[1]) > 0 else "…", 0.5, 0.3, Color("e58f98") if float(a[1]) > 0 else Interfaz.GRIS, 1.4, 40)
		"rel": Social.cambia(Partida.v.anio, int(Partida.v.anio.dia), con_quien, float(a[1]))
		"sabe":
			var g := Social.g(Partida.v.anio, con_quien)
			var sb: Dictionary = g.get("sabe", {})
			sb[a[1]] = 1
			g.sabe = sb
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
	_guiar(_dt)
	_mueve_toma(_dt)
	_cerca = null
	if j.libre and not ui.ocupado:
		var mejor := INF
		for u in usos + ([] if j.dentro else fijos):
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
	if j.libre and not j.dentro and not ui.en_pausa and not OS.has_environment("AUTO") and not UnDia.pedido():
		_reloj_fps += _dt
		if _reloj_fps > 4.0:
			_reloj_fps = 0.0
			_lentos = _lentos + 1 if Engine.get_frames_per_second() < 25 else 0
			if _lentos >= 2:
				_lentos = 0
				if m.aligerar():
					ui.nota("Gráficos más ligeros para que corra mejor.")

## Adentro, si el objetivo esta en otro cuarto, la marca se pone sobre la puerta por donde hay
## que pasar (el punto mas lejano del camino que ya se ve), no a traves de la pared.
func _guiar(dt: float) -> void:
	if ui._meta == null or not j.libre or j.bici_puesta or (j.dentro and sala.is_empty()):
		ui.guia = null
		return
	_guia_t -= dt
	if _guia_t > 0.0:
		return
	_guia_t = 0.25 if j.dentro else 0.5
	var meta: Vector3 = ui._meta.global_position if ui._meta is Node3D else ui._meta
	var alto := j.global_position.y + 0.5
	var desde := Vector3(j.global_position.x, alto, j.global_position.z)
	# cerca de la meta, o si lo unico que estorba es la meta misma (una banca, un escritorio), la marca va directo
	if Vector2(meta.x - desde.x, meta.z - desde.z).length() < (2.2 if j.dentro else 4.5) or _se_ve(desde, Vector3(meta.x, alto, meta.z)):
		ui.guia = null
		return
	var r: PackedVector3Array
	if j.dentro:
		if _paso_de != sala.nodo.get_instance_id():
			_paso = Paso.de_sala(sala, get_world_3d())
			_paso_de = sala.nodo.get_instance_id()
		r = _paso.camino(j.global_position, meta)
	else:
		# afuera, por los caminos del campus
		r = Rutas.camino(j.global_position, meta)
		r.insert(0, j.global_position)
		r.append(meta)
	if r.size() < 2:
		ui.guia = null
		return
	# la guia anterior se conserva mientras se vea y falte camino: asi la marca no brinca
	if ui.guia != null and not j.dentro:
		var gv: Vector3 = ui.guia
		var dg := Vector2(gv.x - desde.x, gv.z - desde.z).length()
		if dg > 3.0 and _se_ve(desde, Vector3(gv.x, alto, gv.z)):
			return
	var g: Vector3 = r[1]
	# cada comprobacion barre el cuerpo entero: afuera se prueban a lo mas unos diez puntos, cada 4 m
	var previo := 999.0
	for k in range(r.size() - 1, 0, -1):
		var dk := Vector2(r[k].x - desde.x, r[k].z - desde.z).length()
		if not j.dentro and (dk > 45.0 or dk < 4.0 or absf(dk - previo) < 4.0):
			continue
		previo = dk
		if _se_ve(desde, Vector3(r[k].x, alto, r[k].z)):
			g = r[k]
			break
	ui.guia = Vector3(g.x, j.global_position.y + 1.9, g.z)

## ¿se puede ir derecho de a a b? barre una capsula del tamano del cuerpo (de 17 cm a 1.4 m
## del piso): cuentan muros, mesas, bardas bajas y bancas. Lo que estorba junto a la meta no cuenta.
var _barrido: PhysicsShapeQueryParameters3D
func _se_ve(a: Vector3, b: Vector3) -> bool:
	if _barrido == null:
		_barrido = PhysicsShapeQueryParameters3D.new()
		var c := CapsuleShape3D.new()
		c.radius = 0.3
		c.height = 1.2
		_barrido.shape = c
		_barrido.collision_mask = 1
	var suelo := j.global_position.y
	var ini := Vector3(a.x, suelo + 0.77, a.z)
	var fin := Vector3(b.x, suelo + 0.77, b.z)
	var dir := fin - ini
	var largo := dir.length()
	if largo < 0.9:
		return true
	# de lejos no se ve nada derecho, y barrer medio campus de un golpe congela el juego
	if not j.dentro and largo > 60.0:
		return false
	# primero un rayo, que casi no cuesta: si ya estorba algo, no hace falta barrer el cuerpo
	var fin_r := ini + dir * ((largo - 0.7) / largo)
	var q := PhysicsRayQueryParameters3D.create(ini, fin_r, 1, [j.get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return false
	# se deja libre el final: la meta misma (banca, escritorio) no estorba
	var tramo := dir * ((largo - 0.7) / largo)
	_barrido.transform = Transform3D(Basis(), ini)
	_barrido.motion = tramo
	_barrido.exclude = [j.get_rid()]
	var r := get_world_3d().direct_space_state.cast_motion(_barrido)
	return r[0] >= 0.999

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_R and listo and j.libre and not ui.ocupado and not j.dentro and Patin.tengo():
		if j.bici_puesta:
			j.bajar_bici()
		else:
			j.subir_patin()
			son.toca("bien", -16, 1.4)
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_E and listo and j.libre and not ui.ocupado:
		if _cerca:
			_usado.emit(_cerca)
		elif j.bici_puesta:
			j.bajar_bici()
		elif bici.visible and bici.global_position.distance_to(j.global_position) < 1.9:
			j.subir_bici(bici)

# ------------------------------------------------------------------ el dia

func comenzar() -> void:
	armario.refrescar()
	vestir_jugador()
	if Partida.v.has("raza") and not Partida.v.has("rasgos") and Partida.v.get("escena", "llegada") == "llegada":
		await load("res://demo/codigo/espejo.gd").new().abrir(self)
	if Partida.v.get("escena", "") == "semestre":
		Semestre.empezar(self)
		return
	var i := maxi(ORDEN.find(Partida.v.escena), 0)
	while i < ORDEN.size():
		escena_actual = ORDEN[i]
		Partida.v.escena = ORDEN[i]
		Partida.guardar()
		await load("res://demo/codigo/escenas/%s.gd" % ORDEN[i]).correr(self)
		i += 1
	Partida.v.escena = "fin"
	Partida.guardar()
	load("res://demo/codigo/resumen.gd").new().abrir(self)

func _sentar(n: String) -> void:
	j.fijo = true
	var t := al_asiento(marca(n), sala.marcas[n][1])
	j.global_position = t[0]
	j.cuerpo.rotation.y = t[1]
	j.persona.tocar("Sentado", 0.0)

func _ruta_clase(c: String) -> Array:
	return [m.punto("puerta_tribunal"), "al salón de juicios", "Entrar"] if c == "testimonio" else [m.punto("puerta_ciencias"), "al edificio de ciencias", "Entrar al taller" if c == "puente" else "Entrar a la sala de práctica"]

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

## Objetos sencillos para las manos
static func cosa(n: String) -> Node3D:
	if Arte.hay("objetos", n):
		return Arte.escena("objetos", n)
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
	if Arte.hay("objetos", "recuerdo_" + h):
		return Arte.escena("objetos", "recuerdo_" + h)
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
