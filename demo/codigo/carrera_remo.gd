extends Carrera
class_name CarreraRemo
## Vista de una regata en ocho (MotorBote). Tú remas en tu asiento: "Palada" cuando la marca
## pase por la zona verde, al compás del bote. El timonel da las órdenes (Power 10, sube dos,
## sincroniza, sprint) y se ven arriba; cumplirlas te gana el asiento. Si vas fuera de tiempo,
## el bote se frena. En una carrera "head" los botes salen uno tras otro: gana el menor tiempo.

var sala: Dictionary
var botes := []          # {nodo, remos, gente, fase}
var escala := 0.35

func correr(dir: Director, sl: Dictionary, dist: float, tipo: String, lista: Array, jugador: Dictionary, tit: String) -> Dictionary:
	sala = sl
	preparar(dir, tit)
	s = MotorBote.nuevo(dist, tipo, lista, jugador, rng)
	mi = int(s.yo)
	escala = 700.0 / dist
	acelera = 4.0 if tipo == "head" else 2.5
	botones("Palada", "—")
	_b2.disabled = true
	var gente := RandomNumberGenerator.new()
	gente.seed = 5
	var n := lista.size()
	for k in n:
		var b := _bote(k, Color(Uniforme.color(lista[k].nombre)), k == mi, gente)
		var x := (k - (n - 1) / 2.0) * 14.0 if tipo != "head" else (k % 3 - 1) * 14.0
		b[0].position = Vector3(x, 0, float(sala.inicio))
		botes.append({"nodo": b[0], "remos": b[1], "gente": b[2], "fase": 0.0})
	d.cine.current = true
	d.cine.fov = 50
	_camara(0.0)
	orden("Atención…" if tipo != "head" else "Salen uno tras otro: gana el menor tiempo", 1.5)
	await ensena("remo", ["Palada: rema al mismo compás que los otros siete. Fuera de tiempo, frenas el bote.", "El timonel grita órdenes arriba de la pantalla. Cumplirlas te gana el asiento."], "Palada")
	listo = true
	var r: Dictionary = await termino
	return r

func _bote(i: int, color: Color, propio: bool, rng: RandomNumberGenerator) -> Array:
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
	mt.albedo_color = color
	mt.roughness = 0.35
	casco.material_override = mt
	raiz.add_child(casco)
	var remos := []
	var gente := []
	var mr := StandardMaterial3D.new()
	mr.albedo_color = Color("e9e4d8")
	var mp := StandardMaterial3D.new()
	mp.albedo_color = color.lightened(0.25)
	for k in 8:
		var z := -5.6 + k * 1.45
		var lado := 1.0 if k % 2 == 0 else -1.0
		var g: Node3D
		if propio:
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
	return [raiz, remos, gente]

func _camara(dt: float) -> void:
	var b: Node3D = botes[mi].nodo
	var meta := b.global_position + Vector3(11.0, 5.5, -9.0)
	d.cine.global_position = meta if dt == 0.0 else d.cine.global_position.lerp(meta, clampf(dt * 2.5, 0.0, 1.0))
	d.cine.look_at(b.global_position + Vector3(0, 0.4, -3.0))

func compas() -> Array:
	var b: Dictionary = s.botes[mi]
	return [fmod(float(s.fase), 1.0), s.zona, float(b.w) / float(b.w_max), -1.0]

func accion() -> void:
	_ent.jalon = true
	ui.suena("remo", -10, randf_range(0.95, 1.05))

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	var ps := pasos(dt)
	dt = ps[1]
	var mia := tomar_entrada()
	var eventos := []
	for k in int(ps[0]):
		var e: Dictionary = MotorBote.piloto(s, rng, punteria, dt) if auto else (mia if k == 0 else {})
		MotorBote.paso(s, dt, e, rng)
		eventos.append_array(s.eventos)
	s.eventos = eventos
	dt *= int(ps[0])
	for ev in s.eventos:
		match ev[0]:
			"salida":
				ui.suena("silbato", -6)
				orden("¡Remen!", 0.6)
			"llamada":
				orden("Timonel: " + str(ev[1]), 2.4)
			"cumpliste":
				aviso("Cumpliste la orden", 0.8)
			"fallaste":
				aviso("No seguiste la orden", 0.8)
			"meta":
				if ev[1] == mi:
					aviso("¡Meta! %s" % Marcas.fmt(float(s.botes[mi].tiempo)), 1.6)
	for k in s.botes.size():
		var b: Dictionary = s.botes[k]
		var vb: Dictionary = botes[k]
		var t_b: float = float(s.t) - float(b.salida)
		if t_b > 0.0 and float(b.tiempo) < 0.0:
			vb.fase = float(vb.fase) + dt * float(b.spm) / 60.0
		if k == mi:
			vb.fase = fmod(float(s.fase), 1.0) + floor(float(vb.fase))
		vb.nodo.position.z = float(sala.inicio) - minf(float(b.pos), float(s.dist)) * escala
		for piv in vb.remos:
			var fx: float = float(vb.fase) * TAU
			piv.rotation.y = 0.55 * cos(fx) * float(piv.get_meta("lado"))
			piv.rotation.z = (0.12 if sin(fx) > 0.0 else -0.05) * float(piv.get_meta("lado"))
		if k == mi:
			for g in vb.gente:
				Nado.remar(g, vb.fase)
	var yo: Dictionary = s.botes[mi]
	var lugar := 1
	for b in s.botes:
		if b != yo and float(b.pos) > float(yo.pos) and s.tipo != "head":
			lugar += 1
	info.text = "%s   ·   %s   ·   %d m   ·   %d paladas/min%s" % [titulo, Marcas.fmt(maxf(0.0, float(s.t) - float(yo.salida))), int(minf(float(yo.pos), float(s.dist))), int(yo.spm), ("   ·   lugar %d de %d" % [lugar, s.botes.size()]) if s.tipo != "head" else ""]
	barra.queue_redraw()
	_camara(dt)
	fotos_auto()
	if float(yo.tiempo) > 0.0:
		s["_espera"] = float(s.get("_espera", 0.0)) + dt
	if s.fin or float(s.get("_espera", 0.0)) > 5.0:
		_terminar()

func _terminar() -> void:
	acabo = true
	var g := 0
	while not s.fin and g < 60000:
		MotorBote.paso(s, MotorBote.DT, {}, rng)
		g += 1
	var r := MotorBote.resultado(s)
	await get_tree().create_timer(1.0).timeout
	for b in botes:
		b.nodo.queue_free()
	cerrar()
	termino.emit(r)
