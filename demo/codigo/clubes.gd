extends RefCounted
class_name Clubes
## Vida en clubes (lógica):
##  comp  - semanas de trabajo (horas) más piezas que se deciden; se resuelve en la semana 8
##  punch - invitaciones a final clubs en la semana 3; cenas en 4, 6 y 8 con preguntas; cada club
##          valora algo distinto (discreción, tradición, humor...)
##  miembro - reunión fija de la semana, red de contactos, elecciones en primavera
##  secreta - sociedad inventada: nota, medianoche y tres misiones
## Estado v.clubes = {comp:{id, horas, calidad, piezas, estado}, punch:{id:{ronda, va, estado}}, miembro:[...], puestos:{}, secreta:{...}}

static func datos() -> Dictionary:
	return Datos.de("clubes")

static func nuevo(v: Dictionary) -> void:
	v.clubes = {"comp": {}, "punch": {}, "miembro": [], "puestos": {}, "asistencia": {}, "secreta": {"estado": ""}}

static func club(id: String) -> Dictionary:
	for c in datos().comp + datos().finales:
		if c.id == id:
			return c
	if id == "secreta":
		return {"id": "secreta", "nombre": datos().secreta.nombre}
	return {}

static func miembro_de(v: Dictionary) -> Array:
	return v.get("clubes", {}).get("miembro", [])

static func es_miembro(v: Dictionary, id: String) -> bool:
	return id in miembro_de(v)

static func empezar_comp(v: Dictionary, id: String) -> String:
	if not v.clubes.comp.is_empty() and v.clubes.comp.estado == "activo":
		return "Ya estás haciendo un comp."
	v.clubes.comp = {"id": id, "horas": 0.0, "calidad": 0.0, "piezas": 0, "estado": "activo"}
	return ""

static func comp_activo(v: Dictionary) -> String:
	var c: Dictionary = v.get("clubes", {}).get("comp", {})
	return str(c.id) if not c.is_empty() and c.estado == "activo" else ""

static func hora_comp(v: Dictionary, d: int, rinde: float) -> void:
	var c: Dictionary = v.clubes.comp
	c.horas = float(c.horas) + rinde
	Datos.suma(v, "hab." + str(club(c.id).habilidad), 0.012 * rinde, 0.0, 10.0)

static func hacer_miembro(v: Dictionary, d: int, id: String) -> void:
	if es_miembro(v, id):
		return
	v.clubes.miembro.append(id)
	Datos.suma(v, "social.red", 6.0 if id in datos().finales.map(func(x): return x.id) else 3.0)
	Datos.suma(v, "social.rep", 2.0)
	if id != "secreta":
		Agenda.agrega_fijo(v, {"id": "club_" + id, "tipo": "club", "ref": id, "nombre": "Reunión de " + club(id).nombre, "dias": [3], "ini": 20, "fin": 22})

static func hora_club(v: Dictionary, d: int, id: String, presente: bool) -> void:
	var a: Dictionary = Datos.get_dict(v, "clubes.asistencia")
	var k: Array = a.get(id, [0, 0])
	k[1] += 1
	if presente:
		k[0] += 1
		Datos.suma(v, "social.red", 0.25)
		Cuerpo.cambia(v, "estres", -1.0)
	a[id] = k

## Lo que pasa con los clubes al final de cada día; devuelve decisiones
static func fin_dia(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Array:
	var dec := []
	var sem := Calendario.semana(d)
	var dw := Calendario.dow(d)
	# piezas del comp: una cada martes mientras dure
	var cid := comp_activo(v)
	if cid != "" and dw == 1 and sem <= 7:
		for pz in datos().comp_piezas:
			if pz.club == cid:
				var ops := []
				for o in pz.opciones:
					ops.append([o[0], {"flag.pieza_calidad": Datos.n(v, "hab." + o[1]) / 10.0 + float(o[2]), "flag.pieza_lista": 1}])
				dec.append(Eventos.decision("pieza_%s_%d" % [cid, sem], club(cid).nombre, pz.texto, ops, 0))
	if Datos.n(v, "flag.pieza_lista") > 0:
		Datos.pon(v, "flag.pieza_lista", 0)
		v.clubes.comp.piezas = int(v.clubes.comp.piezas) + 1
		v.clubes.comp.calidad = float(v.clubes.comp.calidad) + Datos.n(v, "flag.pieza_calidad")
	# resultado del comp en la semana 8 (domingo)
	if cid != "" and sem == 8 and dw == 6:
		var c: Dictionary = v.clubes.comp
		var prom := float(c.calidad) / maxf(1.0, int(c.piezas))
		var ok: bool = float(c.horas) >= float(datos().comp_horas) and prom >= float(club(cid).minimo) / 10.0 - 0.05
		c.estado = "aceptado" if ok else "rechazado"
		if ok:
			hacer_miembro(v, d, cid)
			Registro.mensaje(v, d, club(cid).nombre, "Terminaste el comp. Bienvenido.")
		else:
			Registro.mensaje(v, d, club(cid).nombre, "Gracias por tu trabajo. Esta vez no pasaste el comp (%d de %d horas)." % [c.horas, datos().comp_horas])
	# invitaciones a punch (semana 3, lunes)
	if sem == 3 and dw == 0 and v.clubes.punch.is_empty():
		var puntaje: float = Datos.n(v, "hab.social") * 0.9 + Datos.n(v, "social.rep") * 0.6 + Datos.n(v, "privilegio.puntos") * 0.35 + {"baja": 0.0, "media": 1.0, "alta": 3.0}[Economia.clase(v)] + rng.randf_range(0.0, 3.0)
		var lista := []
		for c in datos().finales:
			if puntaje > 4.0 + 7.0 * float(c.dificultad) * rng.randf_range(0.7, 1.1):
				v.clubes.punch[c.id] = {"ronda": 1, "va": true, "estado": "activo"}
				lista.append(c.nombre)
		Registro.mensaje(v, d, "Bajo tu puerta", "Invitación al punch de " + ", ".join(lista) + "." if not lista.is_empty() else "Nada. A tus compañeros les llegaron sobres gruesos.")
	# cenas de punch (jueves de semanas 4, 6 y 8)
	if sem in [4, 6, 8] and dw == 3:
		for id in v.clubes.punch:
			var pu: Dictionary = v.clubes.punch[id]
			if pu.estado != "activo":
				continue
			if not pu.va:
				pu.estado = "fuera"
				continue
			var q: Dictionary = datos().preguntas[(sem / 2 + id.length()) % datos().preguntas.size()]
			var ops := []
			for r in q.respuestas:
				ops.append([r[0], {"flag.punch_%s_valor" % id: 1 if r[1] == club(id).valor else 0, "flag.punch_%s_listo" % id: 1}])
			dec.append(Eventos.decision("punch_%s_%d" % [id, sem], "Cena del " + club(id).nombre, q.texto, ops, rng.randi() % ops.size()))
			Cuerpo.cambia(v, "energia", -20.0)
	# resolver cenas
	for id in v.clubes.punch:
		if Datos.n(v, "flag.punch_%s_listo" % id) > 0:
			Datos.pon(v, "flag.punch_%s_listo" % id, 0)
			var pu: Dictionary = v.clubes.punch[id]
			var p := 0.4 + Datos.n(v, "hab.social") * 0.04 + Datos.n(v, "social.rep") * 0.02 + Datos.n(v, "flag.punch_%s_valor" % id) * 0.22 - float(club(id).dificultad) * 0.22
			if rng.randf() < clampf(p, 0.08, 0.92):
				if int(pu.ronda) >= 3:
					pu.estado = "miembro"
					hacer_miembro(v, d, id)
					Registro.mensaje(v, d, club(id).nombre, "Te aceptaron en el %s." % club(id).nombre)
					var grupo: Array = Social.miembros_grupo(v)
					for g in grupo:
						Social.cambia(v, d, g, -3.0)
				else:
					pu.ronda = int(pu.ronda) + 1
			else:
				pu.estado = "fuera"
				Registro.mensaje(v, d, club(id).nombre, "Gracias por venir. No seguirás en el proceso.")
	# sociedad secreta: si conoces los tres lugares y tienes amigos
	var sc: Dictionary = v.clubes.secreta
	if sc.estado == "" and sem >= 5 and Datos.n(v, "visto.estatua") > 0 and Datos.n(v, "visto.widener") > 0 and Datos.n(v, "visto.memorial_hall") > 0 and _amistad(v) >= 30.0:
		sc.estado = "nota"
		Registro.mensaje(v, d, "Número desconocido", "Tres veces miraste lo que otros pisan. Medianoche. El pie que todos tocan.")
		dec.append(Eventos.decision("secreta", "Una nota en tu almohada", "\"Tres veces miraste lo que otros pisan. A medianoche, frente al pie que todos tocan.\" (La sociedad es inventada para el juego.)", [
			["Ir a la estatua a medianoche", {"flag.secreta_va": 1, "energia": -10}],
			["Ignorarla", {}]], 0))
	if Datos.n(v, "flag.secreta_va") > 0 and sc.estado == "nota":
		sc.estado = "miembro"
		sc.mision = 0
		hacer_miembro(v, d, "secreta")
	if sc.estado == "miembro" and dw == 2 and int(sc.get("mision", 0)) < datos().misiones.size() and sem % 3 == 0:
		var m: Dictionary = datos().misiones[int(sc.mision)]
		dec.append(Eventos.decision("mision_%d" % sc.mision, "La Llave de Bronce", m.texto, [["Cumplir la misión", m.ef], ["Esta vez no", {}]], 0))
		sc.mision = int(sc.mision) + 1
	# elecciones de primavera (semana 31): si asististe y te conocen
	if sem == 31 and dw == 4:
		for id in miembro_de(v):
			var a: Array = Datos.get_dict(v, "clubes.asistencia").get(id, [0, 1])
			if float(a[0]) / maxf(1.0, a[1]) >= 0.7 and Datos.n(v, "hab.social") + Datos.n(v, "social.rep") * 0.3 >= 5.0:
				v.clubes.puestos[id] = "mesa directiva"
				Datos.suma(v, "social.red", 3.0)
				Registro.mensaje(v, d, club(id).nombre, "Te eligieron para la mesa directiva.")
	return dec

static func _amistad(v: Dictionary) -> float:
	var t := 0.0
	for id in v.social.gente:
		t = maxf(t, float(v.social.gente[id].rel))
	return t
