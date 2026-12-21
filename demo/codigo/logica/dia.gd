extends RefCounted
class_name Dia
## Simula un día hora por hora con la agenda. Devuelve lo que pasó y las decisiones pendientes.
## Los compromisos fijos (clase, turno, entreno, club) tienen prioridad sobre el plan libre.
## Si estás enfermo o en crisis, faltas a lo que no puedes sostener, y eso cuenta.

const COSTOS := {"descanso": -5.0, "libre": -2.0, "estudiar": 12.0, "oficina": 8.0, "social": 5.0, "cita": 6.0, "gimnasio": 12.0, "telefono": 2.0, "comp": 9.0, "explorar": 4.0, "clase": 7.0, "club": 5.0}
const ESTRES := {"descanso": -2.0, "libre": -1.0, "estudiar": 0.55, "oficina": 0.0, "social": 0.0, "cita": 0.0, "gimnasio": -3.0, "telefono": 0.3, "comp": 0.5, "explorar": -1.5, "clase": 0.2, "club": 0.0}
const LUGARES := ["estatua", "widener", "memorial_hall", "massachusetts", "tercentenary"]

static func simular(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Dictionary:
	var log := []
	var dec := []
	var tipo := Calendario.tipo(d)
	v.dia_actual = d
	if tipo == "invierno":
		return Anio.dia_invierno(v, d, rng)
	var desp := Agenda.despertar(v, d)
	var dormir := Agenda.hora_dormir(v, d)
	var enfermo := int(Datos.n(v, "cuerpo.enfermo")) > 0
	var crisis := int(Datos.n(v, "cuerpo.crisis")) > 0
	var cafes := int(v.agenda.get("cafe", {}).get(str(Calendario.dow(d)), 0))
	var bebidas := int(v.agenda.get("bebida", {}).get(str(Calendario.dow(d)), 0))
	var salidas := 0.0
	var rinde_manana := Cuerpo.rinde(v)
	var comidas: Array = Datos.de("anio").comidas.duplicate()
	var faltas := []
	for k in cafes:
		Cuerpo.estimulante(v, "cafe")
	for k in bebidas:
		Cuerpo.estimulante(v, "bebida")
	var h := desp
	while h < int(ceil(dormir)):
		var rinde := Cuerpo.rinde(v)
		var f := Agenda.fijo_en(v, d, h)
		# comer cuando toca y hay hueco (si no, se recorre a la siguiente hora libre)
		if not comidas.is_empty() and h >= int(comidas[0]) and f.is_empty():
			Cuerpo.comer(v)
			comidas.pop_front()
			h += 1
			continue
		if not f.is_empty():
			var va := true
			if crisis:
				va = false
			elif enfermo and f.tipo != "clase":
				va = rng.randf() < 0.3
			elif enfermo:
				va = rng.randf() < 0.5
			elif v.agenda.get("faltar", {}).has("%d_%s" % [d, f.id]):
				va = false
			match f.tipo:
				"clase":
					Academico.clase(v, d, f.ref, va, rinde)
					if va:
						Cuerpo.hora(v, COSTOS.clase, ESTRES.clase, str(v.cursos[f.ref].area))
				"turno":
					var r := Economia.turno(v, d, f.ref, va, rinde)
					if r.get("estudio", 0.0) > 0:
						var u := Academico.urgente(v, d, Calendario.semestre(d))
						if u != "":
							Academico.estudiar(v, d, u, rinde * float(r.estudio))
					if r.get("social", 0.0) > 0:
						Datos.suma(v, "hab.social", 0.005, 0.0, 10.0)
					if r.get("falta", false):
						faltas.append(f.nombre)
					if r.get("despido", false):
						log.append(["trabajo", "Faltaste por tercera vez: te despidieron de %s." % f.nombre])
						Registro.mensaje(v, d, f.nombre, "Lo sentimos, ya no podemos contar contigo este semestre.")
				"entreno":
					var r := Equipos.entreno(v, d, f.ref, va, rinde)
					if r.get("falta", false):
						faltas.append(f.nombre)
					if r.has("baja"):
						log.append(["deporte", "Por tus faltas, el entrenador te mandó al equipo de %s." % r.baja])
				"club":
					Clubes.hora_club(v, d, f.ref, va)
					if va:
						Cuerpo.hora(v, COSTOS.club, ESTRES.club)
			if not va:
				Cuerpo.hora(v, -2.0, 0.5)
			h += 1
			continue
		var act := Agenda.plan_en(v, d, h)
		if crisis or enfermo:
			act = "descanso"
		salidas += _hacer(v, d, h, act, rinde, rng)
		h += 1
	if not comidas.is_empty():
		v.cuerpo.sin_comer = int(v.cuerpo.sin_comer) + comidas.size()
		Cuerpo.cambia(v, "salud", -0.7 * comidas.size())
	if not faltas.is_empty():
		log.append(["falta", "Faltaste a: " + ", ".join(faltas)])
	# dormir hasta la hora de despertar de mañana
	var horas := 24.0 + Agenda.despertar(v, d + 1) - dormir
	var s := Cuerpo.dormir(v, clampf(horas, 2.0, 12.0))
	if horas < 6.0:
		log.append(["sueno", "Dormiste %.1f horas." % horas])
	# cierre del día de cada sistema
	var rinde_examen := rinde_manana
	log.append_array(Academico.fin_dia(v, d, rng, rinde_examen))
	log.append_array(Economia.fin_dia(v, d, rng, salidas, cafes, bebidas))
	log.append_array(Cuerpo.fin_del_dia(v, d, rng))
	dec.append_array(Social.fin_dia(v, d, rng))
	dec.append_array(Clubes.fin_dia(v, d, rng))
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
