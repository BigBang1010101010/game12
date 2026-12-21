extends RefCounted
class_name Clubes
## Fase E: vida social. Tres caminos:
##  comp  - periódicos y sociedades por mérito: semanas de trabajo y luego te aceptan o no
##  punch - final clubs: no se pide, te invitan; rondas de cenas que cuestan noches
##  la sociedad secreta inventada: pistas en el mapa (estatua, Widener, Memorial Hall)
## Estado en Partida.v: comp.<id> (sesiones), club.<id> = 1, punch.<id> = ronda, red, reputacion

static var cfg := {}
static func datos() -> Dictionary:
	if cfg.is_empty():
		cfg = Mundo.leer_json("res://demo/datos/clubes.json")
	return cfg

static func es_miembro(id: String) -> bool:
	return Partida.num("club." + id) > 0

static func menu(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Clubes y sociedades", 36, Interfaz.CREMA)
	s._texto(v, datos().historia, 16, Interfaz.GRIS)
	s._texto(v, "Por mérito (hay que hacer el \"comp\": varias semanas de trabajo)", 20, Interfaz.LATON)
	for c in datos().comp:
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 12)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 520
		col.add_child(s.ui.etiqueta(c.nombre, 20, Interfaz.CREMA))
		var l := s.ui.etiqueta(c.que, 15, Interfaz.GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 520
		col.add_child(l)
		f.add_child(col)
		if es_miembro(c.id):
			f.add_child(s.ui.etiqueta("Miembro", 18, Interfaz.LATON))
		elif Partida.v.has("comp." + c.id):
			f.add_child(s.ui.etiqueta("En comp: %d de 6 sesiones" % int(Partida.num("comp." + c.id)), 16, Interfaz.LATON))
		elif not _comp_activo():
			f.add_child(s.ui.boton("Hacer el comp", func():
				Partida.v["comp." + c.id] = 0.0
				Partida.v.comp_activo = c.id
				s._cerrar()
				s.ui.titular("Empiezas el comp de %s" % c.nombre, "Elige \"Comp\" en tu plan semanal. Se decide en la semana 8."), 17))
		v.add_child(f)
	s._texto(v, "Final clubs (no se piden: te invitan o no)", 20, Interfaz.LATON)
	for c in datos().finales:
		var f := HBoxContainer.new()
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 520
		col.add_child(s.ui.etiqueta(c.nombre, 20, Interfaz.CREMA))
		var l := s.ui.etiqueta(c.que, 15, Interfaz.GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 520
		col.add_child(l)
		f.add_child(col)
		var est := "Miembro" if es_miembro(c.id) else ("Invitación: ronda %d de 3" % int(Partida.num("punch." + c.id)) if Partida.num("punch." + c.id) > 0 else ("Ya no sigues" if Partida.num("punch." + c.id) < 0 else ""))
		f.add_child(s.ui.etiqueta(est, 16, Interfaz.LATON))
		v.add_child(f)
	if es_miembro("secreta"):
		s._texto(v, datos().secreta.nombre + ": miembro. (Inventada para el juego.)", 18, Interfaz.LATON)
	v.add_child(s.ui.boton("Volver", func(): s._cerrar(), 20))

static func _comp_activo() -> bool:
	var a: String = Partida.v.get("comp_activo", "")
	return a != "" and not es_miembro(a) and Partida.num("comp." + a) >= 0

## Se llama cada semana después de vivirla. Escribe lo que pasó en el resumen.
static func semana(s: Semestre, v: VBoxContainer, sem: int) -> void:
	# invitaciones a punch: dependen de tu red, tu reputación y tus privilegios
	if sem == 3:
		var puntaje: float = Vida.hab("social") * 0.9 + Partida.num("reputacion") * 0.6 + Partida.num("privilegio") * 0.35 + {"baja": 0.0, "media": 1.0, "alta": 3.0}[Vida.clase()] + randf_range(0.0, 3.0)
		var lista := []
		for c in datos().finales:
			if puntaje > 4.0 + 7.0 * float(c.dificultad) * randf_range(0.7, 1.1):
				Partida.v["punch." + c.id] = 1
				lista.append(c.nombre)
		if lista.is_empty():
			s._texto(v, "Bajo la puerta de tus compañeros llegan sobres gruesos con invitaciones. Bajo la tuya, nada.", 18, Color("c98f7e"))
		else:
			s._texto(v, "Un sobre grueso bajo tu puerta: te invitan al \"punch\" de " + ", ".join(lista) + ". Abre Clubes en tu plan para decidir.", 18, Interfaz.LATON)
			Telefono.mensaje("Invitación", "Te invitan al punch de " + ", ".join(lista) + ".")
	# rondas de punch en semanas 4, 6 y 8
	if sem in [4, 6, 8]:
		for c in datos().finales:
			var r := int(Partida.num("punch." + c.id))
			if r <= 0 or es_miembro(c.id):
				continue
			if Partida.num("punch_va." + c.id) < 1:
				Partida.v["punch." + c.id] = -1
				s._texto(v, "No fuiste a la cena del %s. Ya no te invitarán." % c.nombre, 17, Interfaz.GRIS)
				continue
			Partida.v["punch_va." + c.id] = 0
			var pasa := randf() < clampf(0.45 + Vida.hab("social") * 0.05 + Partida.num("reputacion") * 0.03 - float(c.dificultad) * 0.25, 0.1, 0.9)
			if not pasa:
				Partida.v["punch." + c.id] = -1
				s._texto(v, "Del %s ya no te llamaron después de la cena." % c.nombre, 17, Color("c98f7e"))
			elif r >= 3:
				Partida.v["club." + c.id] = 1
				Partida.suma("red", 6.0)
				Partida.suma("reputacion", 2.0)
				s._texto(v, "Te aceptaron en el %s. Tu red de contactos crece de golpe." % c.nombre, 19, Interfaz.LATON)
				var g: String = Partida.v.get("grupo", "")
				if g != "":
					s._texto(v, "Tu grupo del comedor se entera. %s no dice nada, pero esa noche no te guardan lugar." % Interfaz.NOMBRES.get(g, g).split(" ")[0], 17, Interfaz.GRIS)
					Partida.suma("amistad", -2.0)
			else:
				Partida.v["punch." + c.id] = r + 1
				s._texto(v, "Pasaste a la ronda %d del %s." % [r + 1, c.nombre], 17, Interfaz.LATON)
	# resultado del comp
	if sem == 8:
		var a: String = Partida.v.get("comp_activo", "")
		if a != "" and not es_miembro(a):
			for c in datos().comp:
				if c.id == a:
					var hechas := Partida.num("comp." + a)
					if hechas >= 6 and Vida.hab(c.habilidad) >= float(c.minimo):
						Partida.v["club." + a] = 1
						Partida.suma("red", 3.0)
						Partida.suma("reputacion", 3.0)
						s._texto(v, "Terminaste el comp: ya eres de %s." % c.nombre, 19, Interfaz.LATON)
					else:
						Partida.v["comp." + a] = -1.0
						s._texto(v, "No pasaste el comp de %s (%d de 6 sesiones; %s nivel %d o más)." % [c.nombre, hechas, Vida.datos().habilidades[c.habilidad].to_lower(), c.minimo], 17, Color("c98f7e"))
	# la sociedad secreta: si conoces los tres lugares y tienes amigos, llega una nota
	if sem >= 5 and not es_miembro("secreta") and Partida.num("secreta_nota") < 1:
		if Partida.v.has("visto.estatua") and Partida.v.has("visto.widener") and Partida.v.has("visto.memorial_hall") and Partida.num("amistad") >= 6:
			Partida.v.secreta_nota = 1
			s._texto(v, "Una nota sin firma en tu almohada: \"Tres veces miraste lo que otros pisan. A medianoche, frente al pie que todos tocan.\"", 18, Interfaz.LATON)
			Telefono.mensaje("Número desconocido", "No le digas a nadie. Medianoche. El pie.")

## Las cenas de punch se aceptan desde el plan semanal: cuestan una noche y energía
static func cenas_pendientes() -> Array:
	var r := []
	var sem := int(Partida.num("semana"))
	if not sem in [4, 6, 8]:
		return r
	for c in datos().finales:
		if Partida.num("punch." + c.id) > 0 and not es_miembro(c.id):
			r.append(c)
	return r

## La reunion a medianoche de la sociedad inventada
static func medianoche(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Medianoche, frente a la estatua", 32, Interfaz.CREMA)
	s._texto(v, "Tres personas con abrigos oscuros. Una de ellas te da una llave de bronce, gastada en la punta como el zapato de la estatua.", 18, Color("e9dcc4"))
	s._texto(v, "\"No somos los que tienen casa en Mount Auburn Street. Somos los que se fijan. Cada semestre elegimos a alguien que mira con cuidado.\"", 18, Color("e9dcc4"))
	s._texto(v, "(La Sociedad de la Llave de Bronce es inventada para el juego.)", 15, Interfaz.GRIS)
	var b := s.ui.boton("Tomar la llave", func(): pass, 22)
	v.add_child(b)
	if s.auto:
		await s.get_tree().create_timer(0.4).timeout
	else:
		await b.pressed
	Partida.v["club.secreta"] = 1
	Partida.suma("red", 2.0)
	s._cerrar()
