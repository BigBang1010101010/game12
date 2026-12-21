extends RefCounted
class_name Telefono
## Fase G: el teléfono. Mensajes (tu grupo, tu familia, clubes), el feed de la red
## social del campus (inventada: "Patio"), tu banco y tu calendario.
## Publicar sube seguidores y reputación; ver el feed cuesta energía y no da nada.
## Estado: Partida.v.mensajes [[de, texto, semana]], publicables [[texto]], seguidores

static func mensaje(de: String, texto: String) -> void:
	var l: Array = Partida.v.get("mensajes", [])
	l.push_front([de, texto, int(Partida.num("semana"))])
	Partida.v.mensajes = l.slice(0, 40)

static func publicable(texto: String) -> void:
	var l: Array = Partida.v.get("publicables", [])
	l.push_front(texto)
	Partida.v.publicables = l.slice(0, 20)

## Lo que llega cada semana: la familia, el grupo, avisos
static func semana(sem: int) -> void:
	var g: String = Partida.v.get("grupo", "")
	if g != "" and sem % 2 == 0:
		mensaje(Interfaz.NOMBRES.get(g, g).split(" ")[0], ["¿Comemos el jueves?", "Mañana hay algo en el patio, ven.", "No te vimos en toda la semana. ¿Estás bien?", "Te guardamos lugar en Annenberg."][sem / 2 % 4])
	if Vida.clase() == "baja" and sem % 3 == 1:
		mensaje("Mamá", "Aquí todo bien. Este mes está difícil; si puedes mandar algo, te lo agradecemos. Si no, no te preocupes.")
		Partida.v.familia_pide = 1
	if Partida.num("salud") < 35:
		mensaje("Servicios de salud", "Notamos que faltaste a clases. Tenemos citas sin costo esta semana.")
	if sem == 9:
		mensaje("Harvard Athletics", "The Game contra Yale es en dos semanas. Boletos gratis para alumnos.")

static func abrir(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Tu teléfono", 34, Interfaz.CREMA)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for a in [["Mensajes", func(): s._cerrar(); _mensajes(s)], ["Patio (red social)", func(): s._cerrar(); _feed(s)], ["Banco", func(): s._cerrar(); _banco(s)], ["Calendario", func(): s._cerrar(); _calendario(s)]]:
		h.add_child(s.ui.boton(a[0], a[1], 20))
	v.add_child(h)
	var sin_leer: int = Partida.v.get("mensajes", []).filter(func(m): return int(m[2]) >= int(Partida.num("semana")) - 1).size()
	s._texto(v, "%d mensajes recientes   ·   %d seguidores en Patio" % [sin_leer, Partida.num("seguidores")], 18, Interfaz.LATON)
	s._texto(v, "Pasas en promedio %.1f horas al día en el teléfono." % (1.5 + Partida.num("scroll") * 0.3), 16, Interfaz.GRIS)
	v.add_child(s.ui.boton("Guardar el teléfono", func(): s._cerrar(), 20))

static func _mensajes(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Mensajes", 32, Interfaz.CREMA)
	var l: Array = Partida.v.get("mensajes", [])
	if l.is_empty():
		s._texto(v, "Nadie te ha escrito todavía.", 18, Interfaz.GRIS)
	for m in l.slice(0, 10):
		s._texto(v, "%s  ·  semana %d" % [m[0], m[1 + 1]], 16, Interfaz.LATON)
		s._texto(v, m[1], 18, Color("e9dcc4"))
	if Partida.num("familia_pide") > 0:
		var monto := minf(100.0, Partida.num("dinero"))
		var b := s.ui.boton("Mandarle $%d a tu familia" % monto, func():
			Partida.suma("dinero", -monto)
			Partida.v.familia_pide = 0
			Partida.suma("familia", 1.0)
			mensaje("Mamá", "Gracias, mijo. No sabes cuánto ayuda.")
			s._cerrar(); _mensajes(s), 18)
		b.disabled = monto <= 0
		v.add_child(b)
	if Partida.num("secreta_nota") > 0 and not Clubes.es_miembro("secreta"):
		v.add_child(s.ui.boton("Ir a la estatua a medianoche", func(): s._cerrar(); Clubes.medianoche(s), 18))
	v.add_child(s.ui.boton("Volver", func(): s._cerrar(); abrir(s), 20))

static func _feed(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Patio", 32, Interfaz.CREMA)
	s._texto(v, "La red social del campus (inventada para el juego).", 15, Interfaz.GRIS)
	var otros := ["Alguien subió una foto de la estatua con el pie brillante. 340 me gusta.", "\"¿Alguien tiene apuntes de Expos?\"", "Video del ensayo del Hasty Pudding. Se viralizó en el campus.", "Foto de la fila en Annenberg a las 12:30. \"Como siempre.\"", "Alguien presume que entró al punch. Lo borra una hora después.", "Resultados de la regata contra Yale.", "Un meme sobre la gripe del edificio."]
	for k in 4:
		s._texto(v, otros[(k + int(Partida.num("semana"))) % otros.size()], 17, Color("e9dcc4"))
	var pub: Array = Partida.v.get("publicables", [])
	if not pub.is_empty():
		s._texto(v, "Algo tuyo para publicar:", 18, Interfaz.LATON)
		s._texto(v, "\"" + str(pub[0]) + "\"", 18, Color("e7d3a8"))
		v.add_child(s.ui.boton("Publicar", func():
			var gana := 5 + int(Vida.hab("social") * 4 + Partida.num("reputacion") * 2 + randf() * 10)
			Partida.suma("seguidores", gana)
			Partida.suma("reputacion", 0.5)
			pub.pop_front()
			Partida.v.publicables = pub
			s.ui.titular("+%d seguidores" % gana)
			s._cerrar(); _feed(s), 18))
	v.add_child(s.ui.boton("Seguir viendo (−5 de energía)", func():
		Vida._energia(-5)
		Partida.suma("scroll", 1.0)
		s._cerrar(); _feed(s), 16))
	v.add_child(s.ui.boton("Volver", func(): s._cerrar(); abrir(s), 20))

static func _banco(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Banco", 32, Interfaz.CREMA)
	s._texto(v, "Saldo: $%d" % Partida.num("dinero"), 24, Interfaz.LATON)
	s._texto(v, "Deuda estudiantil: $%d" % Partida.num("deuda"), 20, Color("c98f7e") if Partida.num("deuda") > 0 else Interfaz.GRIS)
	s._texto(v, "Cuota de trabajo del semestre: $%d de $%d" % [Partida.num("aportado"), Vida.cuota()], 18, Color("e9dcc4"))
	v.add_child(s.ui.boton("Volver", func(): s._cerrar(); abrir(s), 20))

static func _calendario(s: Semestre) -> void:
	var v := s._velo()
	s._texto(v, "Calendario", 32, Interfaz.CREMA)
	var sem := int(Partida.num("semana"))
	var ev: Dictionary = Vida.datos().eventos
	for k in range(sem, int(Vida.datos().semanas) + 1):
		var cosas := []
		if ev.has(str(k)):
			cosas.append(ev[str(k)])
		for dep in Vida.datos().deportes:
			if Deportes.equipo(dep) != "" and k in Deportes.dato(dep).competencias:
				cosas.append("Competencia de " + Deportes.dato(dep).nombre.to_lower())
		if k in [4, 6, 8] and not Clubes.cenas_pendientes().is_empty():
			cosas.append("Cenas de punch")
		if not cosas.is_empty():
			s._texto(v, "Semana %d: %s" % [k, " · ".join(cosas)], 17, Color("e9dcc4"))
	v.add_child(s.ui.boton("Volver", func(): s._cerrar(); abrir(s), 20))
