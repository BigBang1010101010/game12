extends SceneTree
func _init() -> void:
	var v := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var opts := {"historia": "cohetes", "economia": "media", "privilegio": 10, "reparto": {"ciencias": 3, "lenguaje": 2, "social": 3, "resistencia": 2}, "grupo": "theo", "atraccion": "f", "genero": "m", "intereses": ["ciencias"]}
	opts.cursos = Anio.elegir_cursos({"historia": "cohetes", "cursos": {}}, "otono")
	Anio.nuevo(v, opts)
	Anio.politica(v, OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "equilibrado", rng)
	print("cursos ", opts.cursos)
	while int(v.dia) < 14 * 7:
		var r := Anio.dia(v, rng)
		for dec in r.decisiones:
			Eventos.resolver(v, r.d, dec, int(dec.auto), rng)
		if Calendario.dow(r.d) == 6:
			var cs := []
			for id in v.cursos:
				var c: Dictionary = v.cursos[id]
				var hechas: Array = c.tareas.filter(func(t): return t.nota >= 0).map(func(t): return int(t.nota))
				cs.append("%s dom=%d asis=%d/%d tareas=%s" % [id, c.dominio, c.asistidas, c.horas_clase, hechas.slice(-3)])
			print("sem %d E=%d S=%d St=%d deuda=%.1f enf=%d | %s" % [Calendario.semana(r.d), v.cuerpo.energia, v.cuerpo.salud, v.cuerpo.estres, v.cuerpo.deuda, v.cuerpo.enfermo, " | ".join(cs)])
	for id in v.cursos:
		print(id, " ", v.cursos[id].examenes, " nota ", v.cursos[id].nota)
	print("gpa ", v.academico)
	quit()
