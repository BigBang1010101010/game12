extends RefCounted
## Escena "comedor" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	await d.entrar("comedor", 12.4, "entra", ["c9b299", 0.6])
	d.son.ambientes({"murmullo": -15.0})
	d.son.musica("")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var reserv := {"camila": [0, 2, 1, 2], "theo": [1, 1, -1, 2], "ravi": [2, 2, -1, 2]}
	var sitios := {}
	var n := 0
	for a in d.sala.asientos:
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
			d.poner(id, d.sala.nodo.position + a[0], a[1], "Sentado").mirar_a = d.j
		elif rng.randf() < [0.16, 0.24, 0.34][int(Partida.cfg.calidad)]:
			var p := Gente.uno("g%d" % (n % Gente.CUANTOS + 1), rng)
			n += 1
			d.sala.nodo.add_child(p)
			p.position = a[0]
			p.rotation.y = a[1]
			p.tocar("SentadoHablar" if rng.randf() < 0.5 else "Sentado", 0.0)
			p.anim.seek(rng.randf() * 3)
	await d.ui.fundido(0.0, 1.0)
	await d.platica("comedor_elige")
	d.ui.objetivo("Elige con quién comer", null, "12:25")
	var us := {}
	for k in sitios:
		us[k] = d.uso(d.sala.nodo.position + sitios[k][0], 1.9, "Sentarte con %s: %s" % [Interfaz.NOMBRES[k], {"camila": "los que vienen de lejos", "theo": "los que construyen", "ravi": "los que discuten todo"}[k]])
	var con := ""
	while con == "":
		var x = await d._usado
		for k in us:
			if us[k] == x:
				con = k
	d.usos.clear()
	# la mesa que eliges es tu grupo: te acompaña en la noche y cierra tu historia
	Partida.v.grupo = con
	d.ui.objetivo("")
	d.libre(false)
	var s: Array = sitios[con]
	d.j.fijo = true
	d.j.global_position = d.sala.nodo.position + s[0]
	d.j.cuerpo.rotation.y = s[1]
	d.j.persona.tocar("Sentado", 0.2)
	await Guion.correr(con + "_mesa", d.ui, d)
	await Guion.correr("comedor_fin", d.ui, d)
	d.ui.cerrar_dialogo()
