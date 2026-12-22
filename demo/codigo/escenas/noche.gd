extends RefCounted
## Escena "noche" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	var abajo := d.m.punto("escalinata_abajo", 0.1)
	var alta := d.m.punto("escalinata_alta")
	var dir_ := (alta - abajo)
	dir_.y = 0
	dir_ = dir_.normalized()
	var a := abajo - dir_ * 26.0
	await d.afuera(a, d.mirar_hacia(a, abajo), 20.6)
	d.estacionar(a + Vector3(2, 0, 1))
	d.son.ambientes({"noche": -22.0, "platica": -26.0})
	d.son.musica("")
	var lat := dir_.cross(Vector3.UP)
	# grupos con chocolate en los escalones
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var esc := Node3D.new()
	d.add_child(esc)
	for k in 12:
		var f := 5.0 + 1.9 * (k % 3)
		var p := abajo + dir_ * f + lat * ((k / 3) * 3.4 - (9.2 if k / 3 < 2 else 1.4) + (k % 3) * 0.7)
		p.y = _altura(d, p)
		var g := Gente.uno("g%d" % (k % Gente.CUANTOS + 1), rng)
		esc.add_child(g)
		g.position = p
		g.rotation.y = d.mirar_hacia(abajo + dir_ * 5, abajo) + rng.randf_range(-0.5, 0.5)
		g.tocar(["Sentado", "SentadoHablar", "Sentado"][k % 3], 0.0)
		g.anim.seek(rng.randf() * 3)
		if k % 3 != 1:
			g.mano(d.cosa("taza"), Vector3(0, 0.09, 0.035))
	var con: String = Partida.v.get("comio", "theo")
	var quienes := []
	for q in [con, "nour", "theo", "amina", "marsh"]:
		if q not in quienes:
			quienes.append(q)
	var cen := abajo + dir_ * 2.6
	for k in quienes.size():
		var an := PI * (0.06 + 0.88 * k / (quienes.size() - 1))
		var p := cen + lat * cos(an) * 2.1 + dir_ * (sin(an) * 1.25 - 0.4)
		p.y = _altura(d, p)
		d.poner(quienes[k], p, d.mirar_hacia(p, abajo - dir_ * 0.6))
		if quienes[k] in [con, "nour", "marsh"]:
			d.actores[quienes[k]].mano(d.cosa("taza"), Vector3(0, 0.09, 0.035))
	for q in [abajo + dir_ * 1.5, abajo + dir_ * 4 + lat * 5, abajo + dir_ * 4 - lat * 5]:
		var o := OmniLight3D.new()
		o.light_color = Color("ffbe78")
		o.light_energy = 2.2
		o.omni_range = 9
		o.position = q + Vector3(0, 3.0, 0)
		esc.add_child(o)
	await d.ui.fundido(0.0, 1.4)
	d.libre(true)
	d.ui.nota("La escalinata de la biblioteca. Huele a chocolate.")
	await d.hablar(con, "noche_llega", "Acércate a la escalinata", "20:10")
	d.libre(false)
	var pg := abajo - dir_ * 1.6 + lat * 1.0
	d.poner("grace", Vector3(pg.x, _altura(d, pg), pg.z), d.mirar_hacia(pg, d.j.global_position))
	d.actores.grace.mano(d.cosa("carpeta"), Vector3(0.02, 0.12, 0.06), Vector3(0.2, 0.3, 0))
	d.son.musica("musica_final", -14, false)
	await d.platica("grace_noche", "grace")
	d.libre(false)
	await Guion.correr("reconoce_" + Partida.v.historia, d.ui, d)
	d.ui.cerrar_dialogo()
	# toma larga: la escalinata completa
	d.cine.position = abajo - dir_ * 15 + lat * 5 + Vector3(0, 2.2, 0)
	d.cine.look_at(abajo + dir_ * 8 + Vector3(0, 4.2, 0))
	d.cine.fov = 58
	d.cine.current = true
	var w := d.create_tween()
	w.tween_property(d.cine, "position", d.cine.position - dir_ * 5 + Vector3(0, 1.6, 0), 6.0)
	await d.espera(1.2)
	await d.ui.titular("No saliste en la foto.", "Unas cuantas personas saben tu nombre.", 2.6)
	await d.ui.fundido(1.0, 1.2)
	esc.queue_free()


static func _altura(d: Director, p: Vector3) -> float:
	var h := d.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 7, p.z), Vector3(p.x, -1, p.z), 1))
	return h.position.y if not h.is_empty() else 0.05
