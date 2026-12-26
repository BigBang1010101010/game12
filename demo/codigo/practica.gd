extends RefCounted
class_name Practica
## Sesion de practica: preguntas de verdad del curso, contra el reloj, sin ver la respuesta antes.
## A media sesion vibra el telefono. Contestar da alivio y cuesta tiempo.

static func banco(curso: String) -> Array:
	return Datos.de("temario").cursos.get(curso, [])

## Preguntas de un curso, empezando por los temas que peor llevas
static func elegir(c: Dictionary, curso: String, n: int, rng: RandomNumberGenerator) -> Array:
	var l := banco(curso).duplicate()
	var t: Dictionary = c.get("temas", {})
	var peso := {}
	for q in l:
		peso[q.tema] = float(t.get(q.tema, 0.0)) + rng.randf() * 0.7
	l.sort_custom(func(a, b): return peso[a.tema] < peso[b.tema])
	return l.slice(0, n)

## Devuelve {aciertos: 0..1, temas: {tema: 0|1}, n}
static func jugar(s: Semestre, titulo: String, preguntas: Array, seg := 22.0, distrae := true) -> Dictionary:
	var temas := {}
	var bien := 0
	var racha := 0
	for i in preguntas.size():
		var q: Dictionary = preguntas[i]
		var vb := s._velo()
		s._texto(vb, "%s   ·   %d de %d%s" % [titulo, i + 1, preguntas.size(), "   ·   racha %d" % racha if racha > 1 else ""], 17, Interfaz.LATON)
		if q.has("tema"):
			s._texto(vb, q.tema, 16, Interfaz.GRIS)
		s._texto(vb, q.p, 25)
		var barra := ProgressBar.new()
		barra.show_percentage = false
		barra.custom_minimum_size = Vector2(800, 8)
		barra.max_value = seg
		barra.value = seg
		barra.add_theme_stylebox_override("fill", Interfaz.caja(Interfaz.LATON, 4))
		barra.add_theme_stylebox_override("background", Interfaz.caja(Color(1, 1, 1, 0.12), 4))
		vb.add_child(barra)
		var ops := range(4)
		for k in range(3, 0, -1):
			var r := s.rng.randi() % (k + 1)
			var z = ops[k]
			ops[k] = ops[r]
			ops[r] = z
		var elegido := [-1]
		var bs := []
		for k in ops:
			var b := s.ui.boton(q.ops[k], func(): elegido[0] = k, 20)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(800, 48)
			vb.add_child(b)
			bs.append(b)
		var quedan := [seg]
		if distrae and i == preguntas.size() / 2:
			var quien: String = Social.p(Social.miembros_grupo(s.v)[s.rng.randi() % 3]).nombre
			var tel: Button
			tel = s.ui.boton("El teléfono vibra: %s te mandó algo" % quien, func():
				quedan[0] -= 8.0
				Cuerpo.cambia(s.v, "estres", -2.0)
				Datos.suma(s.v, "social.pantalla", 0.2)
				tel.text = "%s: \"¿viste lo de anoche?\"  (perdiste ocho segundos)" % quien
				tel.disabled = true, 15)
			vb.add_child(tel)
		var t0 := Time.get_ticks_msec()
		if s.auto:
			elegido[0] = 0 if s.rng.randf() < 0.7 else 1
		while elegido[0] < 0:
			await s.get_tree().process_frame
			if s.ui.en_pausa:
				t0 += int(s.get_process_delta_time() * 1000.0)
				continue
			quedan[0] -= s.get_process_delta_time()
			barra.value = quedan[0]
			if quedan[0] <= 0.0:
				elegido[0] = 9
		var ok: bool = elegido[0] == 0
		for k in 4:
			bs[k].disabled = true
			if ops[k] == 0:
				bs[k].add_theme_color_override("font_disabled_color", Color("9fd08a"))
			elif ops[k] == elegido[0]:
				bs[k].add_theme_color_override("font_disabled_color", Color("e08a78"))
		s.d.son.toca("toque", -6)
		if ok:
			bien += 1
			racha += 1
		else:
			racha = 0
		if q.has("tema"):
			temas[q.tema] = 1.0 if ok else 0.0
		s._texto(vb, ("Bien. " if ok else ("Se acabó el tiempo. " if elegido[0] == 9 else "No. ")) + str(q.get("por", "")), 18, Color("bcd3a8") if ok else Color("e0b0a0"))
		var sig := s.ui.boton("Seguir", func(): pass, 21)
		vb.add_child(sig)
		await s._espera_boton(sig, "practica")
		s._cerrar()
	return {"aciertos": float(bien) / maxf(1.0, preguntas.size()), "temas": temas, "bien": bien, "n": preguntas.size()}

## Sesion completa de un curso, con su efecto. Una por curso y por dia.
static func sesion(s: Semestre, curso: String) -> void:
	var c: Dictionary = s.v.cursos[curso]
	var di := int(s.v.dia)
	if int(c.get("practica_dia", -1)) == di:
		await s._aviso("Ya practicaste esto hoy", "Mañana se te va a haber olvidado un poco. Ese es el mejor momento para volver.")
		return
	# la actividad propia de la materia; las preguntas siguen ahi para quien quiera repasar
	if Materias.hay(curso) and (s.auto or await s.pregunta(str(c.nombre).split(":")[0], "¿Cómo quieres practicar?", [Materias.NOMBRE[curso], "Preguntas contra el reloj"]) == 0):
		var x: float = await JuegosAno.intenta(s, func(ay): return await Materias.jugar(s, curso, ay))
		var te := {}
		for t in c.temas.keys().slice(0, 2):
			te[t] = x
		Brujula.gusto(s.v, "practica_" + curso)
		s.historia.hecho("practica")
		var gana := Academico.practica(s.v, di, curso, x, te)
		Cuerpo.hora(s.v, 9.0, 0.3, str(c.area))
		await s._aviso(["Mañana sale mejor", "Va agarrando forma", "Te quedó"][int(x >= 0.4) + int(x >= 0.8)], "Tu dominio del curso subió %.1f puntos, a %d%%." % [gana, c.dominio])
		return
	var r := await jugar(s, "Práctica: " + str(c.nombre).split(":")[0], elegir(c, curso, 5, s.rng))
	Brujula.gusto(s.v, "practica_" + curso)
	s.historia.hecho("practica")
	var g := Academico.practica(s.v, di, curso, r.aciertos, r.temas)
	Cuerpo.hora(s.v, 9.0, 0.3, str(c.area))
	var flojos := []
	for t in c.temas:
		if float(c.temas[t]) < 0.35:
			flojos.append(t)
	await s._aviso("%d de %d" % [r.bien, r.n], "Tu dominio del curso subió %.1f puntos, a %d%%.%s" % [g, c.dominio, "\nTemas flojos: " + ", ".join(flojos) + "." if not flojos.is_empty() else "\nNo tienes temas flojos entre los que ya practicaste."])

## Presentar un examen tu mismo: mueve la nota hasta 9 puntos arriba o abajo de lo que ya sabes
static func examen(s: Semestre, curso: String, cual: String) -> void:
	var c: Dictionary = s.v.cursos[curso]
	var r := await jugar(s, "Examen %s: %s" % [cual, str(c.nombre).split(":")[0]], elegir(c, curso, 6, s.rng), 20.0, false)
	c.examenes[cual].jugado = lerpf(-9.0, 9.0, r.aciertos)
	await s._aviso("Entregas el examen", "Contestaste bien %d de %d de las difíciles. La nota sale esta noche, junto con la mediana de tu grupo." % [r.bien, r.n])
