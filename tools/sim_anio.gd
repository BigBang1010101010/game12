extends SceneTree
func _init():
	var t0 := Time.get_ticks_msec()
	for pol in ["equilibrado","estudioso","fiestero","trabajador","romantico"]:
		for sem in 4:
			var v := {}
			var o := {"historia": ["cohetes","medicina","derecho"][sem % 3], "economia":"media", "privilegio":10, "reparto":{"ciencias":2,"social":2,"humanidades":2}, "cursos": []}
			var a := {}
			Anio.nuevo(a, o.duplicate())
			o.cursos = Anio.elegir_cursos(a, "otono")
			var r := Anio.simular(o, pol, 100 + sem)
			print(pol, " ", {"gpa": snappedf(r.get("gpa",0),.01), "o": snappedf(r.get("gpa_otono",0),.01),"sal": int(r.salud_min), "cris": r.crisis, "adv": r.get("advertencias"), "dec": r.decisiones, "am": r.get("amigos"), "par": r.get("parejas"), "dia": r.get("dia_final"), "err": r.get("error","")})
	print("ms ", Time.get_ticks_msec()-t0)
	quit()
