extends Carrera
## Fútbol americano en Harvard Stadium. Eres el quarterback: lees a la defensa,
## eliges la jugada y la ejecutas con un toque a tiempo. Cinco jugadas para avanzar.

var s: Semestre
var sala: Dictionary
var of := []
var de := []
var balon: MeshInstance3D
var yo: Persona
var yardas := 0.0
var meta := 35.0
var linea := 0.0
var jugada := ""
var defensa := 0
var k := 0
var n_jugadas := 5
var es_prueba := true
var _elegida := ""
var botones_jugada := []
signal _elegido
signal _hecho

const DEFENSAS := [
	["La defensa se pega a la línea: van a presionar.", {"carrera": 0.4, "corto": 1.0, "largo": 1.5}],
	["Los profundos están muy atrás: cuidan el pase largo.", {"carrera": 1.3, "corto": 1.1, "largo": 0.4}],
	["Marcaje uno a uno en todo el campo.", {"carrera": 0.9, "corto": 0.8, "largo": 1.1}],
	["Defensa en zona: huecos en medio del campo.", {"carrera": 0.8, "corto": 1.4, "largo": 0.8}]]
const BASE := {"carrera": 5.0, "corto": 8.0, "largo": 18.0}
const RIESGO := {"carrera": 0.05, "corto": 0.12, "largo": 0.3}

func jugar(sem: Semestre, rivales: Array) -> Dictionary:
	s = sem
	var dir := s.d
	es_prueba = rivales.is_empty()
	await dir.entrar("estadio", 14.5, "entra", ["c4ccd2", 0.6])
	dir.son.ambientes({"multitud": -16.0 if es_prueba else -6.0})
	dir.j.visible = false
	sala = dir.sala
	preparar(dir, Vida.hab("americano"))
	periodo = 1.0 - 0.02 * nivel
	botones("¡Ya!", "")
	_b1.visible = false
	_b2.visible = false
	_jugadores()
	d.cine.current = true
	d.cine.fov = 55
	await d.ui.fundido(0.0, 0.8)
	aviso("Avanza %d yardas en %d jugadas" % [meta, n_jugadas] if es_prueba else "The Game: anota en %d jugadas" % n_jugadas, 1.6)
	await get_tree().create_timer(1.6).timeout
	listo = true
	for i in n_jugadas:
		k = i
		await _una_jugada()
		if yardas >= meta:
			break
	acabo = true
	var r := {"texto": "Avanzaste %d yardas en %d jugadas." % [yardas, k + 1]}
	if es_prueba:
		r["equipo"] = "varsity" if yardas >= meta else ("club" if yardas >= meta * 0.55 else "intramural")
	else:
		r["gano"] = yardas >= meta
		r["lugar"] = 1 if yardas >= meta else 2
		r["texto"] = ("¡Touchdown! " if yardas >= meta else "Se acabó el tiempo. ") + r["texto"]
	await get_tree().create_timer(1.2).timeout
	for x in of + de:
		x.queue_free()
	balon.queue_free()
	d.j.visible = true
	await d.ui.fundido(1.0, 0.6)
	cerrar()
	return r

func _figura(col: Color, casco: Color) -> Node3D:
	var n := Node3D.new()
	var cu := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.32
	c.height = 1.7
	cu.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	cu.material_override = m
	cu.position.y = 0.85
	n.add_child(cu)
	var ca := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.38
	ca.mesh = sm
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = casco
	m2.metallic = 0.5
	m2.roughness = 0.3
	ca.material_override = m2
	ca.position.y = 1.78
	n.add_child(ca)
	sala.nodo.add_child(n)
	return n

func _jugadores() -> void:
	var f := d.ficha_jugador()
	var c: Dictionary = f[1].duplicate()
	c.tinte = "8b1e2d"
	c.pantalon = "e8e2d4"
	yo = Persona.nueva(f[0], c)
	sala.nodo.add_child(yo)
	of.append(yo)
	for i in 6:
		of.append(_figura(Color("8b1e2d"), Color("8b1e2d")))
	for i in 7:
		de.append(_figura(Color("1b3a78"), Color("e8e8e8")))
	balon = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.22
	balon.mesh = sm
	balon.scale = Vector3(1, 1, 1.7)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("6b3a1f")
	balon.material_override = mt
	sala.nodo.add_child(balon)

## Los acomoda en formación en la línea de golpeo (z = linea, se avanza hacia -z)
func _formacion() -> void:
	var z0 := 30.0 - yardas * 0.9144
	linea = z0
	yo.position = Vector3(0, 0.05, z0 + 5.0)
	yo.rotation.y = 0.0
	yo.tocar("Quieto", 0.0)
	var pos_of := [Vector3(-1.4, 0, z0 + 0.6), Vector3(0, 0, z0 + 0.6), Vector3(1.4, 0, z0 + 0.6), Vector3(-12, 0, z0 + 0.8), Vector3(12, 0, z0 + 0.8), Vector3(1.2, 0, z0 + 6.5)]
	for i in 6:
		of[i + 1].position = pos_of[i]
		of[i + 1].rotation.y = 0.0
	var pos_de := [Vector3(-1.6, 0, z0 - 1.0), Vector3(0, 0, z0 - 1.0), Vector3(1.6, 0, z0 - 1.0), Vector3(-11, 0, z0 - 4.0), Vector3(11, 0, z0 - 4.0), Vector3(-5, 0, z0 - 12.0), Vector3(5, 0, z0 - 12.0)]
	if defensa == 0:
		pos_de[5].z = z0 - 3.0
		pos_de[6].z = z0 - 3.0
	elif defensa == 1:
		pos_de[5].z = z0 - 20.0
		pos_de[6].z = z0 - 20.0
	for i in 7:
		de[i].position = pos_de[i]
		de[i].rotation.y = PI
	balon.position = yo.position + Vector3(0.3, 1.2, -0.3)
	d.cine.global_position = sala.nodo.global_position + Vector3(9.0, 7.5, z0 + 16.0)
	d.cine.look_at(sala.nodo.global_position + Vector3(0, 0, z0 - 6.0))

func _una_jugada() -> void:
	defensa = randi() % DEFENSAS.size()
	_formacion()
	info.text = "Jugada %d de %d   ·   %d de %d yardas" % [k + 1, n_jugadas, yardas, meta]
	# elige la jugada leyendo a la defensa
	aviso(DEFENSAS[defensa][0], 2.2)
	var h := HBoxContainer.new()
	h.position = Vector2(330, 450)
	h.add_theme_constant_override("separation", 14)
	for j in [["carrera", "Carrera"], ["corto", "Pase corto"], ["largo", "Pase largo"]]:
		var b := ui.boton(j[1], func(): _elegida = j[0]; _elegido.emit(), 24)
		b.custom_minimum_size = Vector2(190, 80)
		h.add_child(b)
	add_child(h)
	if auto:
		await get_tree().create_timer(1.0).timeout
		var mejor := "corto"
		var mx := 0.0
		for j in BASE:
			var v: float = BASE[j] * float(DEFENSAS[defensa][1][j]) * (1.0 - RIESGO[j])
			if v > mx:
				mx = v
				mejor = j
		_elegida = mejor
		s._foto("americano_jugada_%d" % k)
	else:
		await _elegido
	h.queue_free()
	jugada = _elegida
	# ejecuta: un toque a tiempo (lanzar en el momento justo o esquivar)
	aviso("Lanza cuando esté libre" if jugada != "carrera" else "Esquiva al tacleador", 1.0)
	_b1.visible = true
	etapa_toque = true
	_tocado = -1.0
	while _tocado < 0.0:
		await get_tree().process_frame
	_b1.visible = false
	etapa_toque = false
	await _ejecutar(_tocado)

var etapa_toque := false
var _tocado := -1.0

func golpe(p: float) -> void:
	if etapa_toque and _tocado < 0.0:
		_tocado = p

func _ejecutar(p: float) -> void:
	var mult: float = DEFENSAS[defensa][1][jugada]
	var riesgo: float = RIESGO[jugada] * (1.3 - p) * (1.0 - nivel * 0.05)
	var ganadas := 0.0
	var texto := ""
	if randf() < riesgo:
		texto = "¡Intercepción!" if jugada != "carrera" else "¡Balón suelto! Lo recuperan ellos."
		ganadas = 0.0
		n_jugadas = k + 1
	else:
		ganadas = BASE[jugada] * mult * (0.35 + 0.9 * p) * (0.85 + 0.05 * nivel) + randf_range(-1.5, 2.0)
		ganadas = maxf(ganadas, -2.0)
		texto = "%+d yardas" % roundi(ganadas)
	# la animacion: el receptor o el corredor avanza y los defensores se le cierran
	var quien: Node3D = of[6] if jugada == "carrera" else (of[4] if jugada == "largo" else of[5])
	var desde := quien.position
	var hasta := Vector3(desde.x * 0.5, 0, linea - ganadas * 0.9144)
	var w := create_tween().set_parallel(true)
	if jugada != "carrera":
		w.tween_property(quien, "position", hasta, 1.2)
		var b0 := balon.position
		w.tween_method(func(x: float): balon.position = b0.lerp(hasta + Vector3(0, 1.3, 0), x) + Vector3(0, sin(x * PI) * (2.0 + ganadas * 0.15), 0), 0.0, 1.0, 1.2)
		ui.suena("choque", -18)
	else:
		w.tween_property(quien, "position", hasta, 1.1)
		w.tween_method(func(x: float): balon.position = quien.position + Vector3(0.3, 1.1, 0), 0.0, 1.0, 1.1)
	for dd in de:
		w.tween_property(dd, "position", hasta + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.6, -0.4)), 1.15)
	await w.finished
	ui.suena("choque", -6)
	yardas += ganadas
	aviso(texto, 1.2)
	if auto:
		s._foto("americano_resultado_%d" % k)
	await get_tree().create_timer(1.3).timeout

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	t += dt
	if etapa_toque:
		avanzar_marcador(dt)
		if auto:
			pilotar(dt)
