extends Carrera
class_name CarreraNado
## 50 metros libres. Toca "Brazada" cuando la marca pase por la zona verde y
## "Respirar" cuando te lo pida. Si no respiras te quedas sin aire y vas más lento.

var sala: Dictionary
var nadadores := []      # {p, z, v, fase, nivel, fin}
var yo := 3
var golpes := 0
var debe_respirar := -1.0
var respira_anim := 0.0
var titulo := "50 m libre"

func correr(dir: Director, s: Dictionary, n: float, rivales: Array, tit := "50 m libre") -> Dictionary:
	sala = s
	titulo = tit
	preparar(dir, n)
	periodo = 0.95 - 0.02 * nivel
	botones("Brazada", "Respirar")
	var f := d.ficha_jugador()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 8:
		var p: Persona
		if i == yo:
			var c: Dictionary = f[1].duplicate()
			c.tinte = "7a1424"
			c.pantalon = "7a1424"
			p = Persona.nueva(f[0], c)
		else:
			var gid := "g%d" % (i + 1)
			Gente.uno(gid, rng).free()
			p = Persona.nueva(gid, {"tinte": "1a2238", "pantalon": "1a2238"})
		sala.nodo.add_child(p)
		p.position = Vector3(sala.carriles[i], 0.77, sala.largo / 2 + 0.6)
		p.rotation.y = 0.0
		p.tocar("Quieto", 0.0)
		var nv: float = nivel if i == yo else float(rivales[i if i < yo else i - 1])
		nadadores.append({"p": p, "z": sala.largo / 2, "v": 0.0, "fase": rng.randf(), "nivel": nv, "fin": -1.0, "ritmo": rng.randf_range(0.9, 1.0)})
	d.cine.current = true
	d.cine.fov = 55
	_camara(0.0)
	aviso("En sus marcas", 1.2)
	await get_tree().create_timer(1.4).timeout
	aviso("¡Fuera!", 0.6)
	ui.suena("destello", -6)
	for n2 in nadadores:
		var p: Persona = n2.p
		Nado.preparar(p)
		var w := create_tween().set_parallel(true)
		w.tween_property(p, "position", p.position + Vector3(0, -0.98, -3.6), 0.55).set_trans(Tween.TRANS_QUAD)
		w.tween_property(p, "rotation:x", -PI / 2, 0.45)
	await get_tree().create_timer(0.55).timeout
	for n2 in nadadores:
		n2.z = sala.largo / 2 - 3.6
	listo = true
	ui.suena("agua", -6)
	var r: Dictionary = await termino
	return r

func _camara(dt: float) -> void:
	var p: Persona = nadadores[yo].p
	var meta := p.global_position + Vector3(3.4, 2.0, 2.6)
	d.cine.global_position = meta if dt == 0.0 else d.cine.global_position.lerp(meta, clampf(dt * 3.0, 0.0, 1.0))
	d.cine.look_at(p.global_position + Vector3(-0.8, -0.1, -1.8))

func golpe(p: float) -> void:
	golpes += 1
	if p > 0.7:
		ui.suena("agua", -14, randf_range(0.95, 1.1))
	if golpes % 4 == 0 and debe_respirar < 0.0:
		debe_respirar = t + 1.3
		aviso("¡Respira!", 0.9)

func accion2() -> void:
	if not listo or acabo:
		return
	if debe_respirar > 0.0:
		debe_respirar = -1.0
		aire = minf(1.0, aire + 0.3)
		respira_anim = 0.6
	else:
		calidad = lerpf(calidad, 0.5, 0.2)

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	t += dt
	avanzar_marcador(dt)
	if auto:
		pilotar(dt)
		if debe_respirar > 0.0 and debe_respirar - t < 0.9:
			accion2()
	if t - _ultimo > periodo * 1.3:
		calidad = lerpf(calidad, 0.5, dt * 0.9)
	aire = maxf(0.0, aire - dt * 0.025)
	if debe_respirar > 0.0 and t > debe_respirar:
		debe_respirar = -1.0
		aire = maxf(0.0, aire - 0.3)
		calidad = lerpf(calidad, 0.45, 0.4)
		aviso("Te faltó aire", 0.8)
	respira_anim = maxf(0.0, respira_anim - dt)
	var termino_todos := true
	for i in nadadores.size():
		var n: Dictionary = nadadores[i]
		var base := 1.1 + 0.13 * float(n.nivel)
		if i == yo:
			n.v = base * calidad * (0.6 + 0.4 * aire)
		else:
			n.v = base * float(n.ritmo) * (0.97 + 0.03 * sin(t * 1.3 + i))
		if n.fin < 0.0:
			n.z -= n.v * dt
			n.fase += n.v * dt / 2.1
			if n.z <= -sala.largo / 2 + 0.9:
				n.fin = t
				if i == yo:
					aviso("¡Tocaste la pared!", 1.2)
			termino_todos = false
		var p: Persona = n.p
		p.position = Vector3(sala.carriles[i], -0.16 + 0.04 * sin(n.fase * TAU * 2.0), n.z)
		Nado.crol(p, n.fase, (respira_anim / 0.6) if i == yo else maxf(0.0, sin(n.fase * PI * 0.5)) * 0.6)
	var lugar := 1
	for n in nadadores:
		if n != nadadores[yo] and n.z < nadadores[yo].z:
			lugar += 1
	info.text = "%s   ·   %s   ·   lugar %d de 8" % [titulo, Carrera.fmt(t), lugar]
	_camara(dt)
	if nadadores[yo].fin > 0.0 and (termino_todos or t - nadadores[yo].fin > 5.0):
		_terminar()

func _terminar() -> void:
	acabo = true
	var lista := []
	for i in nadadores.size():
		var n: Dictionary = nadadores[i]
		var tt: float = n.fin if n.fin > 0.0 else t + (n.z + sala.largo / 2) / maxf(n.v, 0.1)
		lista.append([tt, i])
	lista.sort()
	var lugar := 1
	for k in lista.size():
		if lista[k][1] == yo:
			lugar = k + 1
	var r := {"tiempo": nadadores[yo].fin, "lugar": lugar, "tiempos": lista.map(func(x): return x[0])}
	await get_tree().create_timer(1.0).timeout
	for n in nadadores:
		n.p.queue_free()
	cerrar()
	termino.emit(r)
