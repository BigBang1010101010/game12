extends RefCounted
class_name Deportes
## Fase D/F: inscribirse a un deporte, la prueba para entrar al equipo, entrenar y competir.
## Al inscribirte eliges cómo llegas: de cero, gastando puntos de privilegio guardados
## o en modo realista (la vida decide si nadaste de niño).

static func dato(dep: String) -> Dictionary:
	return Vida.datos().deportes[dep]

static func equipo(dep: String) -> String:
	return Partida.v.get("equipo." + dep, "")

static func menu(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Deportes", 36, Interfaz.CREMA)
	s._texto(v, "Harvard tiene 42 equipos varsity y no da becas deportivas: entras por tu nivel y lo pagas con tiempo y energía. Si no llegas al varsity, hay equipos de club e intramurales.", 17, Interfaz.GRIS)
	var guardados := int(Partida.num("privilegio_guardado"))
	if guardados > 0:
		s._texto(v, "Tienes %d puntos de privilegio guardados." % guardados, 18, Interfaz.LATON)
	for dep in Vida.datos().deportes:
		var dd: Dictionary = dato(dep)
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 12)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 430
		col.add_child(s.ui.etiqueta("%s · nivel %.1f" % [dd.nombre, Vida.hab(dep)], 21, Interfaz.CREMA))
		var eq := equipo(dep)
		col.add_child(s.ui.etiqueta(Vida.datos().equipos.get(eq, "Sin equipo") + "   ·   " + dd.lugar, 16, Interfaz.LATON if eq != "" else Interfaz.GRIS))
		f.add_child(col)
		var jugable: bool = dep in ["natacion", "remo", "americano", "basquet"] and ResourceLoader.exists("res://demo/codigo/juego_%s.gd" % dep)
		if eq == "":
			var b := s.ui.boton("Inscribirme" if jugable else "Pronto", func(): s._cerrar(); inscribirse(s, dep), 18)
			b.disabled = not jugable
			b.name = "Inscribir_" + dep
			f.add_child(b)
		else:
			var sem := int(Partida.num("semana"))
			if sem in dd.competencias and Partida.num("compitio.%s.%d" % [dep, sem]) < 1:
				var b := s.ui.boton("Competencia de esta semana", func(): s._cerrar(); competir(s, dep), 18)
				f.add_child(b)
			else:
				var prox: Array = dd.competencias.filter(func(x): return x > sem)
				f.add_child(s.ui.etiqueta("Entrena desde el plan semanal" + (". Competencia: semana %d" % prox[0] if not prox.is_empty() else ""), 15, Interfaz.GRIS))
		v.add_child(f)
	v.add_child(s.ui.boton("Volver", func(): s._cerrar(), 20))

static func inscribirse(s: Semestre, dep: String) -> void:
	var v := s._velo()
	var dd: Dictionary = dato(dep)
	s._texto(v, "Inscripción: %s" % dd.nombre, 34, Interfaz.CREMA)
	s._texto(v, "La prueba es %s en %s. ¿Cómo llegas?" % [dd.prueba, dd.lugar], 18, Interfaz.GRIS)
	var guardados := int(Partida.num("privilegio_guardado"))
	var elegido := [""]
	var listo := [false]
	var op := func(clave: String, titulo: String, texto: String, activo := true):
		var col := VBoxContainer.new()
		var b := s.ui.boton(titulo, func(): elegido[0] = clave; listo[0] = true, 20)
		b.disabled = not activo
		b.name = "Via_" + clave
		col.add_child(b)
		var l := s.ui.etiqueta(texto, 16, Interfaz.GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 700
		col.add_child(l)
		v.add_child(col)
	op.call("cero", "Empezar de cero", "Llegas con el nivel que tienes (%.1f). Tus puntos de privilegio se quedan guardados. Vas a entrenar mucho más." % Vida.hab(dep))
	op.call("puntos", "Usar mis puntos guardados (%d)" % guardados, "Cada punto es un nivel más en %s, hasta 6. Lo que gastes aquí ya no sirve para otra cosa." % dd.nombre.to_lower(), guardados > 0 and Vida.hab(dep) < 6.0)
	op.call("realista", "Realista: que lo decida la vida", "¿Hubo una alberca, un río o una cancha en tu infancia? La suerte decide tu nivel de entrada. Solo se puede una vez por deporte.", Partida.num("vida." + dep) < 1)
	if s.auto:
		elegido[0] = "realista"
		await s.get_tree().create_timer(0.5).timeout
		await s._foto("inscripcion_" + dep)
		listo[0] = true
	while not listo[0]:
		await s.get_tree().process_frame
	s._cerrar()
	match elegido[0]:
		"puntos":
			var usa := mini(guardados, 6 - int(Vida.hab(dep)))
			Partida.v["hab." + dep] = Vida.hab(dep) + usa
			Partida.v.privilegio_guardado = guardados - usa
			s.ui.titular("Gastaste %d puntos de privilegio" % usa, "%s nivel %.0f" % [dd.nombre, Vida.hab(dep)])
		"realista":
			Partida.v["vida." + dep] = 1
			var x := clampf(roundf(randfn(2.5, 1.8)), 0.0, 7.0)
			Partida.v["hab." + dep] = maxf(Vida.hab(dep), x)
			s.ui.titular("La vida decidió: nivel %.0f" % Vida.hab(dep), ["Nunca lo habías hecho.", "Lo hiciste un poco de niño.", "Lo hiciste bastante.", "Fuiste bueno en tu escuela."][clampi(int(x / 2.0), 0, 3)])
	await s.get_tree().create_timer(1.2).timeout
	var r: Dictionary = await jugar(s, dep, dd.get("rivales", []), "Prueba")
	var eq := _equipo_por(dep, r)
	Partida.v["equipo." + dep] = eq
	Telefono.publicable("Entré al %s de %s." % [Vida.datos().equipos[eq].to_lower(), dd.nombre.to_lower()])
	await _resultado(s, dep, r, "Prueba para el equipo", "Entraste al %s." % Vida.datos().equipos[eq].to_lower())

static func _equipo_por(dep: String, r: Dictionary) -> String:
	var dd: Dictionary = dato(dep)
	if dep == "natacion":
		return "varsity" if r.tiempo < float(dd.varsity) else ("club" if r.tiempo < float(dd.club) else "intramural")
	return ["varsity", "club", "intramural"][clampi(int(r.lugar) - 1, 0, 2)] if r.has("lugar") else str(r.get("equipo", "intramural"))

static func competir(s: Semestre, dep: String) -> void:
	var sem := int(Partida.num("semana"))
	Partida.v["compitio.%s.%d" % [dep, sem]] = 1
	var dd: Dictionary = dato(dep)
	var r: Dictionary = await jugar(s, dep, dd.get("rivales_comp", []), "Competencia")
	var gano: bool = int(r.get("lugar", 9)) <= 3 or bool(r.get("gano", false))
	Partida.suma("reputacion", 3.0 if gano else 1.0)
	Vida._sube(dep, 0.3)
	await _resultado(s, dep, r, "Competencia de la semana %d" % sem, "Subiste al podio. Se habla de ti en el comedor." if gano else "No subiste al podio, pero ganaste experiencia.")

## Va al lugar, corre el juego del deporte y regresa al campus
static func jugar(s: Semestre, dep: String, rivales: Array, _tipo: String) -> Dictionary:
	var d := s.d
	var r := {}
	var j = load("res://demo/codigo/juego_%s.gd" % dep).new()
	r = await j.jugar(s, rivales)
	Vida._energia(-25)
	await d.afuera(d.m.punto("patio", 0.1), 0.4, 16.0)
	await d.ui.fundido(0.0, 0.8)
	d.libre(true)
	return r

static func _resultado(s: Semestre, dep: String, r: Dictionary, titulo: String, conclusion: String) -> void:
	var v := s._velo()
	s._texto(v, titulo, 34, Interfaz.CREMA)
	if r.has("tiempo") and float(r.tiempo) > 0.0:
		s._texto(v, "Tu tiempo: %s   ·   lugar %d" % [Carrera.fmt(float(r.tiempo)), int(r.lugar)], 24, Interfaz.LATON)
	if r.has("texto"):
		s._texto(v, str(r.texto), 22, Interfaz.LATON)
	s._texto(v, conclusion, 20, Color("e9dcc4"))
	if Deportes.equipo(dep) != "":
		s._texto(v, "Ahora puedes elegir \"Entrenar %s\" en tu plan semanal." % dato(dep).nombre.to_lower(), 17, Interfaz.GRIS)
	var b := s.ui.boton("Seguir", func(): pass, 22)
	v.add_child(b)
	if s.auto:
		await s._foto("resultado_" + dep)
		await s.get_tree().create_timer(0.4).timeout
	else:
		await b.pressed
	s._cerrar()
