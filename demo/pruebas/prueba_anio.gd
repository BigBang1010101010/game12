extends SceneTree
## Prueba sin pantalla: simula años completos con distintas políticas y economías
## y revisa que los números tengan sentido. Uso:
##   godot --headless -s demo/pruebas/prueba_anio.gd -- [años por combinación]

func _init() -> void:
	var n := 3
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		n = int(args[0])
	var politicas := ["equilibrado", "estudioso", "fiestero", "trabajador", "romantico"]
	var economias := ["baja", "media", "alta"]
	var errores := 0
	var t0 := Time.get_ticks_msec()
	for pol in politicas:
		for eco in economias:
			var acum := {}
			for s in n:
				var rng := RandomNumberGenerator.new()
				rng.seed = s * 7919 + pol.length() * 31 + eco.length()
				var opts := {"historia": ["cohetes", "medicina", "derecho"][s % 3], "economia": eco, "privilegio": 10, "reparto": {"ciencias": 3, "lenguaje": 2, "social": 3, "resistencia": 2}, "grupo": ["camila", "theo", "ravi"][s % 3], "atraccion": ["ambos", "f", "m"][s % 3], "genero": ["m", "f"][s % 2], "intereses": ["ciencias", "musica", "deporte"]}
				opts.cursos = Anio.elegir_cursos({"historia": opts.historia, "cursos": {}}, "otono")
				var r := Anio.simular(opts, pol, s + 1)
				if r.has("error"):
					errores += 1
					print("ERROR ", pol, " ", eco, " ", r.error)
					continue
				for k in ["gpa", "gpa_otono", "gpa_prim", "dinero", "deuda", "red", "enfermo", "crisis", "salud_min", "estres_max", "amigos", "rupturas", "competencias", "decisiones", "dia_final", "advertencias"]:
					acum[k] = acum.get(k, 0.0) + float(r.get(k, 0)) / n
				acum["parejas"] = acum.get("parejas", 0.0) + float(r.parejas.size()) / n
				if s == 0:
					acum["ej"] = "clubes=%s casa=%s deportes=%s" % [r.clubes, r.casa, r.deportes]
			var linea := "%-11s %-5s" % [pol, eco]
			for k in ["gpa", "gpa_otono", "gpa_prim", "dinero", "deuda", "red", "enfermo", "crisis", "salud_min", "estres_max", "amigos", "parejas", "rupturas", "competencias", "dia_final", "advertencias"]:
				linea += " %s=%.1f" % [k, acum.get(k, 0.0)]
			print(linea)
			print("            ", acum.get("ej", ""))
	print("ERRORES ", errores, "  tiempo ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	quit()
