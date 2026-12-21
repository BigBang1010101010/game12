extends SceneTree
## Prueba sin pantalla de los motores deportivos: miles de carreras por prueba y nivel.
## Revisa que el promedio coincida con el tiempo de referencia, que más nivel sea más rápido,
## que la puntería y la táctica importen y que no haya números absurdos.
##   godot --headless -s demo/pruebas/prueba_motores.gd -- [carreras por caso]

var fallas := 0

func revisa(ok: bool, que: String) -> void:
	if not ok:
		fallas += 1
		print("  FALLA: ", que)

func _init() -> void:
	var n := 40
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		n = int(args[0])
	var t0 := Time.get_ticks_msec()
	_natacion(n)
	_pista(n)
	_erg(n)
	_bote(n)
	print("FALLAS %d  tiempo %.1f s" % [fallas, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()

func _natacion(n: int) -> void:
	print("== Natación (yardas)")
	for ev in ["50L", "100L", "200L", "100D", "100P", "100M"]:
		var linea := "%s cal %.3f:" % [ev, MotorNado.calibracion(ev)]
		var previo := 9999.0
		for nv in [0.0, 3.0, 6.0, 8.0, 10.0]:
			var suma := 0.0
			var mn := 9999.0
			var mx := 0.0
			for k in n:
				var rng := RandomNumberGenerator.new()
				rng.seed = k * 31 + int(nv) * 7
				var s := MotorNado.nuevo(ev, [{"nivel": nv}], rng)
				var r := MotorNado.simular(s, rng)
				var t: float = r.tiempos[0]
				revisa(t > 0.0 and not is_nan(t), "%s nivel %d tiempo %f" % [ev, nv, t])
				suma += t
				mn = minf(mn, t)
				mx = maxf(mx, t)
			var media := suma / n
			var ref := Marcas.referencia("natacion", ev, nv)
			linea += "  n%d %s (ref %s, ±%.1f%%)" % [nv, Marcas.fmt(media), Marcas.fmt(ref), 100.0 * (mx - mn) / media]
			revisa(absf(media / ref - 1.0) < 0.04, "%s nivel %d media %.2f lejos de %.2f" % [ev, nv, media, ref])
			revisa(media < previo, "%s: nivel %d no es más rápido" % [ev, nv])
			previo = media
		print(linea)
	# puntería del jugador
	for ev in ["50L", "200L"]:
		var ts := []
		for pm in [0.3, 0.7, 1.0]:
			var suma := 0.0
			for k in n:
				var rng := RandomNumberGenerator.new()
				rng.seed = 5000 + k
				var s := MotorNado.nuevo(ev, [{"nivel": 6.0, "ia": false}], rng)
				suma += float(MotorNado.simular(s, rng, {0: pm}).tiempos[0])
			ts.append(suma / n)
		print("%s puntería 0.3/0.7/1.0: %s / %s / %s" % [ev, Marcas.fmt(ts[0]), Marcas.fmt(ts[1]), Marcas.fmt(ts[2])])
		revisa(ts[0] > ts[1] and ts[1] > ts[2], ev + ": la puntería no importa")
	# táctica: 200 libre todo a fondo contra repartido
	var fondo := 0.0
	var reparto := 0.0
	for k in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7000 + k
		var s := MotorNado.nuevo("200L", [{"nivel": 6.0}], rng)
		fondo += float(MotorNado.simular(s, rng, {}, func(_s, ent): ent[0].ritmo = 2).tiempos[0]) / n
		rng.seed = 7000 + k
		s = MotorNado.nuevo("200L", [{"nivel": 6.0}], rng)
		reparto += float(MotorNado.simular(s, rng).tiempos[0]) / n
	print("200L a fondo todo %s contra repartido %s" % [Marcas.fmt(fondo), Marcas.fmt(reparto)])
	revisa(fondo > reparto, "200 libre: salir a fondo no se castiga")
	# no respirar en 100 libre
	var sin_aire := 0.0
	var con_aire := 0.0
	for k in n:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7100 + k
		var s := MotorNado.nuevo("100L", [{"nivel": 6.0}], rng)
		sin_aire += float(MotorNado.simular(s, rng, {}, func(_s, ent): ent[0].erase("respira")).tiempos[0]) / n
		rng.seed = 7100 + k
		s = MotorNado.nuevo("100L", [{"nivel": 6.0}], rng)
		con_aire += float(MotorNado.simular(s, rng).tiempos[0]) / n
	print("100L sin respirar %s contra respirando %s" % [Marcas.fmt(sin_aire), Marcas.fmt(con_aire)])
	revisa(sin_aire > con_aire + 1.0, "no respirar no cuesta")
	# salida en falso
	var rng2 := RandomNumberGenerator.new()
	var s2 := MotorNado.nuevo("50L", [{"nivel": 6.0, "ia": false}, {"nivel": 6.0}], rng2)
	MotorNado.paso(s2, 0.05, {0: {"salida": true}}, rng2)
	revisa(s2.n[0].dq != "", "salir antes de la señal no descalifica")
	# carrera de ocho: lugares coherentes
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 3
	var parts := []
	for i in 8:
		parts.append({"nivel": 3.0 + i})
	var r3 := MotorNado.simular(MotorNado.nuevo("100L", parts, rng3), rng3)
	revisa(int(r3.lugares[7]) <= 2, "el de nivel 10 no queda arriba en 100 libre")

func _pista(n: int) -> void:
	print("== Atletismo")
	for ev in ["60", "100", "200", "400", "800", "1500", "milla"]:
		var linea := "%s cal %.3f:" % [ev, MotorPista.calibracion(ev)]
		var previo := 9999.0
		for nv in [0.0, 3.0, 6.0, 8.0, 10.0]:
			var suma := 0.0
			var cuenta := 0
			for k in n:
				var rng := RandomNumberGenerator.new()
				rng.seed = k * 17 + int(nv)
				var s := MotorPista.nuevo(ev, [{"nivel": nv}], rng)
				s.n[0].falso_ia = false
				var t: float = MotorPista.simular(s, rng).tiempos[0]
				revisa(t > 0.0 and not is_nan(t), "%s nivel %d tiempo %f" % [ev, nv, t])
				suma += t
				cuenta += 1
			var media := suma / cuenta
			var ref := Marcas.referencia("atletismo", ev, nv)
			linea += "  n%d %s (ref %s)" % [nv, Marcas.fmt(media), Marcas.fmt(ref)]
			revisa(absf(media / ref - 1.0) < 0.04, "%s nivel %d media %.2f lejos de %.2f" % [ev, nv, media, ref])
			revisa(media < previo, "%s: nivel %d no es más rápido" % [ev, nv])
			previo = media
		print(linea)
	# salida en falso: reaccionar en menos de 0.1 s descalifica
	var rng := RandomNumberGenerator.new()
	var s := MotorPista.nuevo("100", [{"nivel": 6.0, "ia": false}], rng)
	while float(s.t) < 0.05:
		MotorPista.paso(s, 0.05, {}, rng)
	MotorPista.paso(s, 0.01, {0: {"salida": true}}, rng)
	revisa(s.n[0].dq != "", "reaccionar en menos de 0.1 s no descalifica")
	# táctica de fondo: remate muy temprano contra remate al final
	var temprano := 0.0
	var normal := 0.0
	for k in n:
		var r1 := RandomNumberGenerator.new()
		r1.seed = 900 + k
		var parts := []
		for i in 8:
			parts.append({"nivel": 6.0})
		var s1 := MotorPista.nuevo("1500", parts, r1)
		temprano += float(MotorPista.simular(s1, r1, {}, func(ss, ent): ent[0].remate = float(ss.n[0].pos) > 300.0).lugares[0]) / n
		r1.seed = 900 + k
		s1 = MotorPista.nuevo("1500", parts, r1)
		normal += float(MotorPista.simular(s1, r1).lugares[0]) / n
	print("1500: lugar medio rematando desde los 300 m %.1f contra remate normal %.1f" % [temprano, normal])
	revisa(temprano > normal, "rematar desde lejos no se castiga")
	# encerrado: cuántas veces pasa en un 1500 de 10
	var enc := 0
	for k in n:
		var r2 := RandomNumberGenerator.new()
		r2.seed = 1300 + k
		var parts2 := []
		for i in 10:
			parts2.append({"nivel": 6.0 + r2.randf_range(-1, 1)})
		var s3 := MotorPista.nuevo("1500", parts2, r2)
		var hubo := [false]
		MotorPista.simular(s3, r2, {}, func(ss, _e):
			for x in ss.n:
				if x.encerrado:
					hubo[0] = true)
		if hubo[0]:
			enc += 1
	print("1500 con alguien encerrado: %d de %d carreras" % [enc, n])
	revisa(enc > 0, "nadie se encierra nunca")

func _erg(n: int) -> void:
	print("== Ergómetro 2,000 m")
	var linea := ""
	var previo := 9999.0
	for nv in [0.0, 3.0, 6.0, 8.0, 10.0]:
		var suma := 0.0
		for k in n:
			var rng := RandomNumberGenerator.new()
			rng.seed = k + 11
			suma += MotorErg.simular(MotorErg.nuevo(nv, 1.0), rng) / n
		linea += "  n%d %s (ref %s)" % [nv, Marcas.fmt(suma), Marcas.fmt(Marcas.referencia("remo", "erg", nv))]
		revisa(suma < previo, "erg: nivel %d no es más rápido" % nv)
		revisa(absf(suma / Marcas.referencia("remo", "erg", nv) - 1.0) < 0.05, "erg nivel %d lejos de la referencia" % nv)
		previo = suma
	print(linea)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var loco := MotorErg.simular(MotorErg.nuevo(6.0, 1.0), rng, 0.8, [40, 38, 40])
	rng.seed = 4
	var bien := MotorErg.simular(MotorErg.nuevo(6.0, 1.0), rng, 0.8, [34, 30, 34])
	rng.seed = 4
	var flojo := MotorErg.simular(MotorErg.nuevo(6.0, 1.0), rng, 0.8, [24, 22, 24])
	print("erg nivel 6: a 40 todo %s, plan 34-30-34 %s, flojo 24-22 %s" % [Marcas.fmt(loco), Marcas.fmt(bien), Marcas.fmt(flojo)])
	revisa(loco > bien and flojo > bien, "el erg no premia repartir")

func _bote(n: int) -> void:
	print("== Bote de ocho, 2,000 m")
	for nv in [4.0, 6.0, 7.0, 8.0]:
		var suma := 0.0
		for k in n:
			var rng := RandomNumberGenerator.new()
			rng.seed = 40 + k
			var s := MotorBote.nuevo(2000.0, "regata", [{"nombre": "A", "nivel": nv}], {"nivel": nv}, rng)
			suma += float(MotorBote.simular(s, rng).tiempos[0]) / n
		var rng2 := RandomNumberGenerator.new()
		print("  nivel %d: %s (rápido %s)" % [nv, Marcas.fmt(suma), Marcas.fmt(MotorBote.rapido(2000.0, nv, rng2))])
	var t := []
	for pm in [0.3, 0.9]:
		var suma := 0.0
		for k in n:
			var rng := RandomNumberGenerator.new()
			rng.seed = 60 + k
			var s := MotorBote.nuevo(2000.0, "regata", [{"nombre": "Harvard", "nivel": 7.0, "yo": true}, {"nombre": "Yale", "nivel": 7.0}], {"nivel": 7.0}, rng)
			var r := MotorBote.simular(s, rng, pm)
			suma += float(r.tiempos[0]) / n
		t.append(suma)
	print("  tu puntería 0.3 / 0.9 en el bote: %s / %s" % [Marcas.fmt(t[0]), Marcas.fmt(t[1])])
	revisa(t[0] > t[1] + 2.0, "ir fuera de tiempo no frena el bote")
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = 9
	var bs := [{"nombre": "Harvard", "nivel": 7.0, "yo": true}]
	for k in 10:
		bs.append({"nombre": "B%d" % k, "nivel": 6.5})
	var h := MotorBote.nuevo(4800.0, "head", bs, {"nivel": 7.0}, rng3)
	var rh := MotorBote.simular(h, rng3, 0.85)
	print("  Head (4,800 m): tu bote %s, lugar %d de 11, técnica %.2f" % [Marcas.fmt(rh.tiempos[0]), rh.lugares[0], rh.tecnica])
	revisa(float(rh.tiempos[0]) > 840.0 and float(rh.tiempos[0]) < 1200.0, "head con tiempo absurdo")
