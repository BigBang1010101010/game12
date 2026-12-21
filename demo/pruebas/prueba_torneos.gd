extends SceneTree
## Prueba sin pantalla de los encuentros: todas las fechas del calendario de los tres deportes,
## con jugadores de distinto nivel y equipo. Revisa las sumas de puntos (9-4-3-2-1 da 19 por
## prueba en un dual, 11-4-2 da 17 por relevo, 24 lugares en el campeonato, 10..1 en Heps),
## que haya preliminares y finales, que entres o nades de exhibición según tu nivel y los asientos.
##   godot --headless -s demo/pruebas/prueba_torneos.gd -- [temporadas por caso]

var fallas := 0

func revisa(ok: bool, que: String) -> void:
	if not ok:
		fallas += 1
		print("  FALLA: ", que)

func _jugador(dep: String, nivel: float, eq: String, ev: String, genero: String, sem: int) -> Dictionary:
	var v := {}
	Anio.nuevo(v, {"genero": genero, "reparto": {"resistencia": 3}})
	v.hab[dep] = nivel
	Equipos.asignar(v, dep, eq, Marcas.referencia(dep, ev, nivel, genero), ev)
	return v

func _init() -> void:
	var n := 3
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		n = int(args[0])
	var t0 := Time.get_ticks_msec()
	var casos := [["natacion", "50L"], ["natacion", "100P"], ["atletismo", "100"], ["atletismo", "400"], ["atletismo", "1500"], ["remo", "erg"]]
	for caso in casos:
		var dep: String = caso[0]
		for nivel in [3.0, 6.5, 8.5]:
			for eq in ["varsity", "club"]:
				var carreras := 0
				var exhib := 0
				var lugares := []
				for k in n:
					var rng := RandomNumberGenerator.new()
					rng.seed = 100 * k + int(nivel * 10) + dep.length()
					var g: String = ["m", "f"][k % 2]
					var v := _jugador(dep, nivel, eq, caso[1], g, k)
					for def in Equipos.cfg()[dep].calendario:
						var t := Torneo.crear(v, dep, def, rng)
						var c := Torneo.siguiente_mia(t, rng)
						var guard := 0
						while not c.is_empty() and guard < 20:
							var res := Torneo.simular_mia(v, t, c, rng, 0.72)
							revisa(float(res.tiempos[c.mi]) > 0.0 or str(res.get("dq", [""])[c.mi] if res.has("dq") else "") != "", "%s %s: tiempo inválido" % [dep, def.nombre])
							carreras += 1
							c = Torneo.siguiente_mia(t, rng)
							guard += 1
						revisa(int(t.e) >= t.eventos.size(), "%s %s: el encuentro no terminó" % [dep, def.nombre])
						_revisa_puntos(t)
						var r := Torneo.cerrar(v, t, Calendario.ultimo_dia(), rng)
						for m in r.mias:
							if m.exhib:
								exhib += 1
							if int(m.lugar) > 0:
								lugares.append(int(m.lugar))
						if k == 0 and nivel == 6.5 and eq == "varsity":
							print("   %s · %s · %s" % [def.nombre, r.equipo, ", ".join(r.mias.map(func(m): return "%s %s lugar %d/%d%s%s" % [m.nombre, Marcas.fmt(m.tiempo), m.lugar, m.de, " PB" if m.pb else "", " (exhib.)" if m.exhib else ""]))])
				var media := 0.0
				for l in lugares:
					media += float(l) / maxf(1.0, lugares.size())
				print("%s %s nivel %.1f %s: %d carreras, %d de exhibición, lugar medio %.1f" % [dep, caso[1], nivel, eq, carreras, exhib, media])
	# asientos del bote
	for nivel in [2.0, 5.0, 7.0, 9.0]:
		var v := _jugador("remo", nivel, "varsity", "erg", "m", 0)
		var rng := RandomNumberGenerator.new()
		print("remo nivel %.0f: %s" % [nivel, Torneo.asiento(v, rng)])
	print("FALLAS %d  tiempo %.1f s" % [fallas, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()

func _revisa_puntos(t: Dictionary) -> void:
	var c := Marcas.cfg()
	if t.dep == "natacion" and t.tipo == "dual":
		for ev in t.eventos:
			for rival in ev.duales:
				var p: Dictionary = ev.duales[rival]
				var total := float(p.Harvard) + float(p[rival])
				var esperado := 17.0 if ev.relevo else 19.0
				revisa(absf(total - esperado) < 0.01, "%s %s contra %s suma %.0f y no %.0f" % [t.nombre, ev.nombre, rival, total, esperado])
	if t.tipo == "campeonato":
		var total := 0.0
		for esc in t.puntos:
			total += float(t.puntos[esc])
		var esperado := 0.0
		for ev in t.eventos:
			var tabla: Array = c.puntos_campeonato_24 if t.dep == "natacion" else c.puntos_heps
			var k := mini(tabla.size(), ev.final.filter(func(i): return Torneo.tiempo_final(ev, i) > 0.0).size())
			for j in k:
				esperado += float(tabla[j]) * (2.0 if ev.relevo else 1.0)
			revisa(ev.rondas.size() == 1 or ev.has("prelim"), "%s %s sin preliminares" % [t.nombre, ev.nombre])
		revisa(absf(total - esperado) < 0.01, "%s: los puntos suman %.0f y no %.0f" % [t.nombre, total, esperado])
