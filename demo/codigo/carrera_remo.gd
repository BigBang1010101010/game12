extends Carrera
class_name CarreraRemo
## Regata de 300 m en ocho con timonel. Toca "Palada" cuando la marca pase por la
## zona verde; "Ritmo" sube las paladas por minuto (más rápido, más cansado).

var sala: Dictionary
var botes := []          # {nodo, z, v, fase, nivel, fin, remos, gente}
var yo := 1
var ritmo := 32
const RITMOS := [28, 32, 36, 40]
const NOMBRES := ["Yale", "Harvard", "Princeton"]
const COLORES := [Color("1b3a78"), Color("8b1e2d"), Color("e2781e")]
var largo := 300.0

func correr(dir: Director, s: Dictionary, n: float, rivales: Array) -> Dictionary:
	sala = s
	preparar(dir, n)
	periodo = 60.0 / ritmo
	botones("Palada", "Ritmo 32")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 3:
		var b := _bote(i, rng)
		var nv: float = nivel if i == yo else float(rivales[0 if i < yo else 1])
		botes.append({"nodo": b[0], "z": float(sala.inicio), "v": 0.0, "fase": 0.0, "nivel": nv, "fin": -1.0, "remos": b[1], "gente": b[2]})
	d.cine.current = true
	d.cine.fov = 50
	_camara(0.0)
	aviso("Atención…", 1.2)
	await get_tree().create_timer(1.5).timeout
	aviso("¡Remen!", 0.6)
	ui.suena("silbato", -6)
	listo = true
	var r: Dictionary = await termino
	return r

func _bote(i: int, rng: RandomNumberGenerator) -> Array:
	var raiz := Node3D.new()
	sala.nodo.add_child(raiz)
	var casco := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.32
	cm.height = 17.5
	casco.mesh = cm
	casco.rotation.x = PI / 2
	casco.scale = Vector3(1.0, 1.0, 0.55)
	casco.position.y = -0.18
	var mt := StandardMaterial3D.new()
	mt.albedo_color = COLORES[i]
	mt.roughness = 0.35
	casco.material_override = mt
	raiz.add_child(casco)
	var remos := []
	var gente := []
	var mr := StandardMaterial3D.new()
	mr.albedo_color = Color("e9e4d8")
	var mp := StandardMaterial3D.new()
	mp.albedo_color = COLORES[i].lightened(0.25)
	for k in 8:
		var z := -5.6 + k * 1.45
		var lado := 1.0 if k % 2 == 0 else -1.0
		var g: Node3D
		if i == yo:
			var gid := "g%d" % (k % 10 + 1)
			Gente.uno(gid, rng).free()
			var p := Persona.nueva(gid, {"tinte": "8b1e2d", "pantalon": "2a2a2a"})
			raiz.add_child(p)
			p.position = Vector3(0, -0.2, z)
			p.rotation.y = PI
			Nado.preparar(p, "Sentado")
			g = p
		else:
			g = MeshInstance3D.new()
			var c := CapsuleMesh.new()
			c.radius = 0.2
			c.height = 0.95
			(g as MeshInstance3D).mesh = c
			(g as MeshInstance3D).material_override = mp
			g.position = Vector3(0, 0.3, z)
			raiz.add_child(g)
		gente.append(g)
		var piv := Node3D.new()
		piv.position = Vector3(lado * 0.3, 0.25, z - 0.3)
		raiz.add_child(piv)
		var remo := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.025
		rm.bottom_radius = 0.025
		rm.height = 3.7
		remo.mesh = rm
		remo.material_override = mr
		remo.rotation.z = PI / 2
		remo.position = Vector3(lado * 1.6, 0, 0)
		piv.add_child(remo)
		var pala := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.5, 0.02, 0.22)
		pala.mesh = pb
		pala.material_override = mp
		pala.position = Vector3(lado * 3.4, 0, 0)
		piv.add_child(pala)
		piv.set_meta("lado", lado)
		remos.append(piv)
	raiz.position = Vector3(sala.carriles[i], 0, float(sala.inicio))
	return [raiz, remos, gente]

func _camara(dt: float) -> void:
	var b: Node3D = botes[yo].nodo
	var meta := b.global_position + Vector3(11.0, 5.5, -9.0)
	d.cine.global_position = meta if dt == 0.0 else d.cine.global_position.lerp(meta, clampf(dt * 2.5, 0.0, 1.0))
	d.cine.look_at(b.global_position + Vector3(0, 0.4, -3.0))

func golpe(p: float) -> void:
	ui.suena("remo", -12 + 6 * p, randf_range(0.95, 1.05))
	if p < 0.2:
		aviso("Fuera de tiempo", 0.5)

func accion2() -> void:
	if not listo or acabo:
		return
	ritmo = RITMOS[(RITMOS.find(ritmo) + 1) % RITMOS.size()]
	periodo = 60.0 / ritmo
	_b2.text = "Ritmo %d" % ritmo

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	t += dt
	avanzar_marcador(dt)
	if auto:
		pilotar(dt)
		if aire < 0.35 and ritmo > 32:
			accion2()
		elif aire > 0.8 and ritmo < 36 and t > 4.0:
			accion2()
	if t - _ultimo > periodo * 1.4:
		calidad = lerpf(calidad, 0.45, dt * 0.9)
	# la fuerza baja más rápido con ritmo alto y se recupera con ritmo bajo
	aire = clampf(aire + dt * (0.035 - (ritmo - 28) * 0.0055), 0.0, 1.0)
	var todos := true
	var rf := {28: 0.9, 32: 1.0, 36: 1.07, 40: 1.12}
	for i in botes.size():
		var b: Dictionary = botes[i]
		var base := 3.6 + 0.22 * float(b.nivel)
		if i == yo:
			b.v = base * calidad * float(rf[ritmo]) * (0.62 + 0.38 * aire)
			b.fase += dt * ritmo / 60.0
		else:
			b.v = base * (0.95 + 0.03 * sin(t * 0.7 + i))
			b.fase += dt * 34.0 / 60.0
		if b.fin < 0.0:
			b.z -= b.v * dt
			if b.z <= float(sala.inicio) - largo:
				b.fin = t
				if i == yo:
					aviso("¡Meta!", 1.2)
			todos = false
		b.nodo.position.z = b.z
		for k in b.remos.size():
			var piv: Node3D = b.remos[k]
			var fx: float = b.fase * TAU
			piv.rotation.y = 0.55 * cos(fx) * float(piv.get_meta("lado"))
			piv.rotation.z = (0.12 if sin(fx) > 0.0 else -0.05) * float(piv.get_meta("lado"))
		if i == yo:
			for g in b.gente:
				Nado.remar(g, b.fase)
	var lugar := 1
	for b in botes:
		if b != botes[yo] and b.z < botes[yo].z:
			lugar += 1
	var falta := maxf(0.0, botes[yo].z - (float(sala.inicio) - largo))
	info.text = "Regata 300 m   ·   %s   ·   faltan %d m   ·   lugar %d de 3" % [Carrera.fmt(t), falta, lugar]
	_camara(dt)
	if botes[yo].fin > 0.0 and (todos or t - botes[yo].fin > 6.0):
		_terminar()

func _terminar() -> void:
	acabo = true
	var lista := []
	for i in botes.size():
		var b: Dictionary = botes[i]
		var tt: float = b.fin if b.fin > 0.0 else t + (b.z - (float(sala.inicio) - largo)) / maxf(b.v, 0.1)
		lista.append([tt, i])
	lista.sort()
	var lugar := 1
	for k in lista.size():
		if lista[k][1] == yo:
			lugar = k + 1
	var r := {"tiempo": botes[yo].fin, "lugar": lugar, "tiempos": lista.map(func(x): return [x[0], NOMBRES[x[1]]])}
	await get_tree().create_timer(1.0).timeout
	for b in botes:
		b.nodo.queue_free()
	cerrar()
	termino.emit(r)
