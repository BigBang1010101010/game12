extends RefCounted
class_name Clubes
## Vida en clubes (lógica):
##  comp  - semanas de trabajo (horas) más piezas que se deciden; se resuelve en la semana 8
##  finales - no se juegan: el punch es para segundo año. Se ven desde afuera y, en mayo, puede haber una nota bajo la puerta
##  miembro - reunión fija de la semana, red de contactos, elecciones en primavera
##  secreta - sociedad inventada: nota, medianoche y tres misiones
## Estado v.clubes = {comp:{id, horas, calidad, piezas, estado}, miembro:[...], puestos:{}, secreta:{...}}

static func datos() -> Dictionary:
	return Datos.de("clubes")

static func nuevo(v: Dictionary) -> void:
	v.clubes = {"comp": {}, "miembro": [], "puestos": {}, "asistencia": {}, "secreta": {"estado": ""}}

static func club(id: String) -> Dictionary:
	for c in datos().comp + datos().cortos + datos().finales:
		if c.id == id:
			return c
	if id == "secreta":
		return {"id": "secreta", "nombre": datos().secreta.nombre}
	return {}

static func con_piezas(id: String) -> bool:
	return datos().comp_piezas.any(func(x): return x.club == id)

static func miembro_de(v: Dictionary) -> Array:
	return v.get("clubes", {}).get("miembro", [])

static func es_miembro(v: Dictionary, id: String) -> bool:
	return id in miembro_de(v)

static func empezar_comp(v: Dictionary, id: String) -> String:
	if club(id).get("entrada", "comp") == "abierta":
		hacer_miembro(v, int(v.dia), id)
		return ""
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
	Datos.suma(v, "hab." + str(club(c.id).get("habilidad", "social")), 0.012 * rinde, 0.0, 10.0)

static func hacer_miembro(v: Dictionary, d: int, id: String) -> void:
	if es_miembro(v, id):
		return
	v.clubes.miembro.append(id)
	Datos.suma(v, "social.red", 3.0)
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
		var ok: bool = float(c.horas) >= float(datos().comp_horas) and prom >= float(club(cid).get("minimo", 3)) / 10.0 - 0.05
		c.estado = "aceptado" if ok else "rechazado"
		if ok:
			hacer_miembro(v, d, cid)
			Registro.mensaje(v, d, club(cid).nombre, "Terminaste el comp. Bienvenido.")
		else:
			Registro.mensaje(v, d, club(cid).nombre, "Gracias por tu trabajo. Esta vez no pasaste el comp (%d de %d horas)." % [c.horas, datos().comp_horas])
	# el punch se ve desde afuera: es para segundo año
	if sem == 5 and dw == 3 and Datos.n(v, "flag.vio_punch") < 1:
		Datos.pon(v, "flag.vio_punch", 1)
		Registro.mensaje(v, d, "Pasillo", "Dos de segundo año corrieron con un sobre en la mano. " + str(datos().punch.que))
	if sem == 34 and dw == 2 and Datos.n(v, "flag.nota_punch") < 1:
		Datos.pon(v, "flag.nota_punch", 1)
		if Datos.n(v, "hab.social") + Datos.n(v, "social.rep") * 0.3 >= 4.0:
			Registro.mensaje(v, d, "Bajo tu puerta", "Un sobre grueso, sin remitente: \"Nos vemos en otoño\". Theo dice que lo guardes o lo uses de separador.")
	# sociedad secreta: si conoces los tres lugares y tienes amigos
	var sc: Dictionary = v.clubes.secreta
	# en la historia, la Llave entra por Adrian: esta version solo sale en el ano libre
	if v.get("hist", {}).get("fin", true) and sc.estado == "" and sem >= 5 and Datos.n(v, "visto.estatua") > 0 and Datos.n(v, "visto.widener") > 0 and Datos.n(v, "visto.memorial_hall") > 0 and _amistad(v) >= 30.0:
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
