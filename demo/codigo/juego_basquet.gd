extends Carrera
## Básquetbol en la cancha: tiros desde distintos puntos. Cada tiro tiene dos toques:
## primero la fuerza y luego la dirección, las dos con la marca en la zona verde.

var s: Semestre
var sala: Dictionary
var yo: Persona
var balon: MeshInstance3D
var tiros := []           # [distancia, angulo, puntos]
var k := 0
var etapa := 0            # 0 fuerza, 1 direccion, 2 volando
var p_fuerza := 0.0
var anotados := 0
var puntos := 0
var res := {}
var es_prueba := true
signal _tiro_hecho

func jugar(sem: Semestre, rivales: Array) -> Dictionary:
	s = sem
	var dir := s.d
	es_prueba = rivales.is_empty()
	await dir.entrar("cancha", 18.0, "entra", ["e6ddd0", 0.85])
	dir.son.ambientes({"multitud": -22.0 if es_prueba else -12.0})
	dir.j.visible = false
	sala = dir.sala
	preparar(dir, Vida.hab("basquet"))
	periodo = 1.05 - 0.025 * nivel
	botones("Tirar", "")
	_b2.visible = false
	var f := d.ficha_jugador()
	var c: Dictionary = f[1].duplicate()
	c.tinte = "8b1e2d"
	c.pantalon = "2a2a2a"
	yo = Persona.nueva(f[0], c)
	sala.nodo.add_child(yo)
	balon = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	balon.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("d0651f")
	mt.roughness = 0.8
	balon.material_override = mt
	sala.nodo.add_child(balon)
	tiros = [[1.8, 0.0, 2], [2.6, 0.8, 2], [2.6, -0.8, 2], [4.2, 0.4, 2], [4.6, -1.1, 2], [5.0, 1.3, 2], [4.0, -0.2, 2], [7.0, 0.0, 3], [7.0, 1.2, 3], [7.0, -1.2, 3]]
	if not es_prueba:
		tiros = [[4.0, 0.3, 2], [7.0, -0.6, 3], [2.4, 0.9, 2], [7.0, 0.0, 3], [5.0, -1.0, 2]]
	d.cine.current = true
	d.cine.fov = 50
	await d.ui.fundido(0.0, 0.8)
	aviso("Prueba de tiro: %d tiros" % tiros.size() if es_prueba else "Partido: cada tiro cuenta", 1.5)
	await get_tree().create_timer(1.2).timeout
	listo = true
	for i in tiros.size():
		k = i
		await _preparar_tiro()
		await _tiro_hecho
	acabo = true
	var r := {"anotados": anotados, "de": tiros.size(), "puntos": puntos, "texto": "Encestaste %d de %d tiros (%d puntos)." % [anotados, tiros.size(), puntos]}
	if es_prueba:
		r["equipo"] = "varsity" if anotados >= 8 else ("club" if anotados >= 5 else "intramural")
	else:
		r["gano"] = anotados >= 3
		r["lugar"] = 1 if anotados >= 3 else 4
	await get_tree().create_timer(1.0).timeout
	yo.queue_free()
	balon.queue_free()
	d.j.visible = true
	cerrar()
	await d.ui.fundido(1.0, 0.6)
	return r

func _preparar_tiro() -> void:
	var aro: Vector3 = sala.aros[0]
	var tir: Array = tiros[k]
	var p := aro + Vector3(sin(tir[1]) * tir[0], 0, cos(tir[1]) * tir[0])
	p.y = 0.05
	yo.position = p
	yo.rotation = Vector3.ZERO
	yo.look_at(sala.nodo.global_position + Vector3(aro.x, 0.05, aro.z), Vector3.UP)
	yo.tocar("Quieto", 0.0)
	balon.position = p + Vector3(0, 1.1, 0) + (Vector3(aro.x, 0, aro.z) - Vector3(p.x, 0, p.z)).normalized() * 0.3
	var atras := (p - Vector3(aro.x, p.y, aro.z)).normalized()
	d.cine.global_position = sala.nodo.global_position + p + atras * 3.2 + Vector3(0.9, 2.1, 0)
	d.cine.look_at(sala.nodo.global_position + aro + Vector3(0, -0.6, 0))
	etapa = 0
	zona = (0.16 + 0.014 * nivel) * (1.25 - 0.06 * float(tir[0]))
	info.text = "Tiro %d de %d   ·   %d encestados   ·   %s" % [k + 1, tiros.size(), anotados, "triple" if tir[2] == 3 else "doble"]
	aviso("Fuerza", 0.6)

func golpe(p: float) -> void:
	if etapa == 0:
		p_fuerza = p
		etapa = 1
		aviso("Dirección", 0.6)
	elif etapa == 1:
		etapa = 2
		_lanzar(p_fuerza, p)

func _lanzar(pf: float, pd: float) -> void:
	var aro: Vector3 = sala.aros[0]
	var tir: Array = tiros[k]
	var calidad_tiro := minf(pf, pd)
	# cuanto mejor el tiro y el nivel, mas probable que entre
	var prob := clampf(0.18 + 0.75 * calidad_tiro + 0.03 * nivel - 0.04 * float(tir[0]), 0.03, 0.97)
	var entra := randf() < prob
	var desde := balon.position
	var hasta := aro + Vector3(0, 0.05, 0)
	if not entra:
		hasta += Vector3(randf_range(-0.35, 0.35), 0.12, randf_range(-0.2, 0.3))
	var w := create_tween()
	w.tween_method(func(x: float): balon.position = desde.lerp(hasta, x) + Vector3(0, sin(x * PI) * (1.4 + float(tir[0]) * 0.18), 0), 0.0, 1.0, 0.9)
	await w.finished
	if entra:
		var w2 := create_tween()
		w2.tween_property(balon, "position", hasta + Vector3(0, -1.2, 0), 0.4)
		anotados += 1
		puntos += int(tir[2])
		ui.suena("balon", -6)
		aviso("¡Adentro!", 0.7)
		await w2.finished
	else:
		ui.suena("balon", -10, 1.3)
		var w2 := create_tween()
		w2.tween_property(balon, "position", hasta + Vector3(randf_range(-1.5, 1.5), -2.9, randf_range(0.6, 1.8)), 0.6).set_trans(Tween.TRANS_BOUNCE)
		aviso("Fuera", 0.7)
		await w2.finished
	await get_tree().create_timer(0.5).timeout
	_tiro_hecho.emit()

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	t += dt
	if etapa < 2:
		avanzar_marcador(dt)
		if auto:
			pilotar(dt)
