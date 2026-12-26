extends RefCounted
class_name Dia
## Simula un día hora por hora con la agenda. Devuelve lo que pasó y las decisiones pendientes.
## Los compromisos fijos (clase, turno, entreno, club) tienen prioridad sobre el plan libre.
## Si estás enfermo o en crisis, faltas a lo que no puedes sostener, y eso cuenta.

const COSTOS := {"descanso": -5.0, "libre": -2.0, "estudiar": 12.0, "oficina": 8.0, "social": 5.0, "cita": 6.0, "gimnasio": 12.0, "telefono": 2.0, "comp": 9.0, "explorar": 4.0, "clase": 7.0, "club": 5.0}
const ESTRES := {"descanso": -2.0, "libre": -1.0, "estudiar": 0.55, "oficina": 0.0, "social": 0.0, "cita": 0.0, "gimnasio": -3.0, "telefono": 0.3, "comp": 0.5, "explorar": -1.5, "clase": 0.2, "club": 0.0}
const LUGARES := ["estatua", "widener", "memorial_hall", "massachusetts", "tercentenary"]

static func simular(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Dictionary:
	if Calendario.tipo(d) == "invierno":
		v.dia_actual = d
		return Anio.dia_invierno(v, d, rng)
	var e := empezar(v, d)
	while not e.fin:
		hora(v, e, rng)
	return cerrar(v, e, rng)

## El dia se puede vivir de corrido (simular) o por horas, con el reloj del campus. El estado `e` se
## guarda en v.hoy para poder dejar el juego a media tarde.
static func empezar(v: Dictionary, d: int) -> Dictionary:
	v.dia_actual = d
	var cafes := int(v.agenda.get("cafe", {}).get(str(Calendario.dow(d)), 0))
	var bebidas := int(v.agenda.get("bebida", {}).get(str(Calendario.dow(d)), 0))
	var e := {"d": d, "h": Agenda.despertar(v, d), "dormir": Agenda.hora_dormir(v, d), "salidas": 0.0, "manana": Cuerpo.rinde(v), "comidas": Datos.de("anio").comidas.duplicate(), "faltas": [], "log": [], "cafes": cafes, "bebidas": bebidas, "fin": false}
	for k in cafes:
		Cuerpo.estimulante(v, "cafe")
	for k in bebidas:
		Cuerpo.estimulante(v, "bebida")
	return e

## Vive la hora e.h. `en_vivo`: lo que el jugador hizo de verdad, o "" para seguir la agenda.
## En vivo, "clase:<id>", "turno", "comer"... cumplen el compromiso; cualquier otra cosa es faltar.
static func hora(v: Dictionary, e: Dictionary, rng: RandomNumberGenerator, en_vivo := "") -> Dictionary:
	var d: int = e.d
	var h: int = e.h
	var enfermo := int(Datos.n(v, "cuerpo.enfermo")) > 0
	var crisis := int(Datos.n(v, "cuerpo.crisis")) > 0
	var log: Array = e.log
	var r := {"hizo": "", "falta": ""}
	var rinde := Cuerpo.rinde(v)
	var f := Agenda.fijo_en(v, d, h)
	var comidas: Array = e.comidas
	if not f.is_empty():
		var va := true
		if en_vivo != "":
			va = en_vivo == "agenda" or en_vivo == str(f.id)
			# hay compromisos que no tienen escena propia: esos se cumplen si no estabas en otra cosa
			if not va and f.tipo != "clase":
				va = en_vivo in ["libre", "explorar"]
		elif crisis:
			va = false
		elif enfermo and f.tipo != "clase":
			va = rng.randf() < 0.3
		elif enfermo:
			va = rng.randf() < 0.5
		elif v.agenda.get("faltar", {}).has("%d_%s" % [d, f.id]):
			va = false
		r.hizo = f.nombre
		match f.tipo:
			"clase":
				Academico.clase(v, d, f.ref, va, rinde)
				if va:
					Cuerpo.hora(v, COSTOS.clase, ESTRES.clase, str(v.cursos[f.ref].area))
			"turno":
				var t := Economia.turno(v, d, f.ref, va, rinde)
				if t.get("estudio", 0.0) > 0:
					var u := Academico.urgente(v, d, Calendario.semestre(d))
					if u != "":
						Academico.estudiar(v, d, u, rinde * float(t.estudio))
				if t.get("social", 0.0) > 0:
					Datos.suma(v, "hab.social", 0.005, 0.0, 10.0)
				if t.get("falta", false):
					e.faltas.append(f.nombre)
				if t.get("despido", false):
					log.append(["trabajo", "Faltaste por tercera vez: te despidieron de %s." % f.nombre])
					Registro.mensaje(v, d, f.nombre, "Lo sentimos, ya no podemos contar contigo este semestre.")
			"entreno":
				var t := Equipos.entreno(v, d, f.ref, va, rinde)
				if t.get("falta", false):
					e.faltas.append(f.nombre)
				if t.has("baja"):
					log.append(["deporte", "Por tus faltas, el entrenador te mandó al equipo de %s." % t.baja])
			"club":
				Clubes.hora_club(v, d, f.ref, va)
				if va:
					Cuerpo.hora(v, COSTOS.club, ESTRES.club)
		if not va:
			r.falta = f.nombre
			if en_vivo == "":
				Cuerpo.hora(v, -2.0, 0.5)
			else:
				e.salidas += _hacer(v, d, h, en_vivo, rinde, rng)
	elif en_vivo == "comer" or (en_vivo in ["", "agenda"] and not comidas.is_empty() and h >= int(comidas[0])):
		# comer cuando toca y hay hueco (si no, se recorre a la siguiente hora libre)
		Cuerpo.comer(v)
		if not comidas.is_empty() and h >= int(comidas[0]) - 1:
			comidas.pop_front()
		r.hizo = "comer"
	else:
		var act := en_vivo if not en_vivo in ["", "agenda"] else Agenda.plan_en(v, d, h)
		if (crisis or enfermo) and en_vivo == "":
			act = "descanso"
		r.hizo = act
		e.salidas += _hacer(v, d, h, act, rinde, rng)
	e.h = h + 1
	e.fin = e.h >= int(ceil(float(e.dormir)))
	return r

static func cerrar(v: Dictionary, e: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var d: int = e.d
	var log: Array = e.log
	var dec := []
	var comidas: Array = e.comidas
	if not comidas.is_empty():
		v.cuerpo.sin_comer = int(v.cuerpo.sin_comer) + comidas.size()
		Cuerpo.cambia(v, "salud", -0.7 * comidas.size())
	if not e.faltas.is_empty():
		log.append(["falta", "Faltaste a: " + ", ".join(e.faltas)])
	# dormir hasta la hora de despertar de mañana
	var horas := 24.0 + Agenda.despertar(v, d + 1) - (float(e.h) if e.h > int(ceil(float(e.dormir))) else float(e.dormir))
	Cuerpo.dormir(v, clampf(horas, 2.0, 12.0))
	if horas < 6.0:
		log.append(["sueno", "Dormiste %.1f horas." % horas])
	# cierre del día de cada sistema
	log.append_array(Academico.fin_dia(v, d, rng, float(e.manana)))
	log.append_array(Economia.fin_dia(v, d, rng, float(e.salidas), int(e.cafes), int(e.bebidas)))
	log.append_array(Cuerpo.fin_del_dia(v, d, rng))
	log.append_array(Partidos.fin_dia(v, d))
	Familia.fin_dia(v, d)
	dec.append_array(Social.fin_dia(v, d, rng))
	dec.append_array(Vida.fin_dia(v, d, rng))
	dec.append_array(Clubes.fin_dia(v, d, rng))
	Secretos.rumor(v, d)
	for c in Equipos.competencia_hoy(v, d):
		dec.append(Eventos.decision("competencia_%s_%d" % [c[0], d], c[1].nombre, "Hoy hay %s: %s." % [Equipos.cfg()[c[0]].nombre.to_lower(), c[1].nombre], [["Ir", {"flag.compite": c[0], "flag.compite_nombre": c[1].nombre}]], 0))
	dec.append_array(Eventos.del_dia(v, d, rng))
	if Calendario.semana(d) == Academico.FINALES.otono and Calendario.dow(d) == 6:
		log.append_array(Economia.fin_semestre(v, d, "otono"))
	if Calendario.semana(d) == Academico.FINALES.primavera and Calendario.dow(d) == 6:
		log.append_array(Economia.fin_semestre(v, d, "primavera"))
	for l in log:
		Registro.nota(v, d, l[0], l[1])
	return {"log": log, "decisiones": dec}

## Una hora de tiempo libre. Devuelve horas de salida (para el gasto del día).
static func _hacer(v: Dictionary, d: int, h: int, act: String, rinde: float, rng: RandomNumberGenerator) -> float:
	var partes := act.split(":")
	var t := partes[0]
	var ref := partes[1] if partes.size() > 1 else ""
	var sem := Calendario.semestre(d)
	match t:
		"estudiar", "grupo_estudio":
			var c := ref if ref != "" and ref != "urgente" else Academico.urgente(v, d, sem)
			if c == "":
				Cuerpo.hora(v, COSTOS.descanso, ESTRES.descanso)
				return 0.0
			Cuerpo.hora(v, COSTOS.estudiar, ESTRES.estudiar, str(v.cursos[c].area))
			Academico.estudiar(v, d, c, rinde, t == "grupo_estudio")
			if t == "grupo_estudio":
				Social.hora_grupo(v, d, rinde * 0.4)
		"oficina":
			var c := ref if ref != "" else Academico.urgente(v, d, sem)
			if c != "" and not Calendario.fin_de_semana(d):
				Cuerpo.hora(v, COSTOS.oficina, ESTRES.oficina)
				Academico.oficina(v, d, c, rinde)
		"social":
			Cuerpo.hora(v, COSTOS.social, ESTRES.social)
			if ref == "grupo" or ref == "":
				Social.hora_grupo(v, d, rinde)
			else:
				Social.hora_con(v, d, ref, "salir", rinde)
			return 1.0
		"cita":
			Cuerpo.hora(v, COSTOS.cita, ESTRES.cita)
			Social.hora_con(v, d, ref, "cita", rinde)
			Economia.mover(v, d, -float(Social.cfg().romance.cita_costo_hora), "cita")
		"gimnasio":
			Cuerpo.hora(v, COSTOS.gimnasio, ESTRES.gimnasio, "resistencia")
			Datos.suma(v, "hab.resistencia", 0.025 * rinde, 0.0, 10.0)
			Cuerpo.cambia(v, "salud", 0.5)
		"telefono":
			Cuerpo.hora(v, COSTOS.telefono, ESTRES.telefono)
			Datos.suma(v, "social.pantalla", 1.0)
			Telefono.hora_feed(v, d, rng)
		"partido":
			Cuerpo.hora(v, COSTOS.social, ESTRES.explorar)
			Social.hora_grupo(v, d, rinde * 0.7)
			return 1.0
		"comp":
			if Clubes.comp_activo(v) != "":
				Cuerpo.hora(v, COSTOS.comp, ESTRES.comp)
				Clubes.hora_comp(v, d, rinde)
		"explorar":
			Cuerpo.hora(v, COSTOS.explorar, ESTRES.explorar)
			if rng.randf() < 0.35:
				Datos.pon(v, "visto." + LUGARES[rng.randi() % LUGARES.size()], 1)
		_:
			Cuerpo.hora(v, COSTOS.descanso if t == "descanso" else COSTOS.libre, ESTRES.descanso if t == "descanso" else ESTRES.libre)
	return 0.0
