extends RefCounted
class_name Equipos
## Deportes: la prueba, los entrenamientos (compromisos fijos), las faltas y las competencias.
## v.deportes[id] = {equipo: varsity|club|intramural, faltas, marca, competencias:[...], via}

static func cfg() -> Dictionary:
	return Datos.de("deportes")

static func ids() -> Array:
	return ["natacion", "remo", "atletismo"]

static func equipo(v: Dictionary, id: String) -> String:
	return str(v.get("deportes", {}).get(id, {}).get("equipo", ""))

## Tiempo de una prueba según tu nivel, cómo llegas (rinde) y la suerte
static func tiempo(id: String, nivel: float, rinde: float, rng: RandomNumberGenerator) -> float:
	var c: Dictionary = cfg()[id]
	var vel := (float(c.v0) + float(c.vn) * nivel) * rng.randfn(0.95, 0.03) * (0.82 + 0.18 * rinde)
	return float(c.distancia) / maxf(vel, 0.3)

static func equipo_por_tiempo(id: String, t: float) -> String:
	var k: Dictionary = cfg()[id].cortes
	return "varsity" if t < float(k.varsity) else ("club" if t < float(k.club) else "intramural")

## Cómo llegas a la prueba: de cero, gastando puntos guardados, o que lo decida la vida
static func via(v: Dictionary, id: String, como: String, rng: RandomNumberGenerator) -> String:
	var n := Datos.n(v, "hab." + id)
	match como:
		"puntos":
			var g := int(Datos.n(v, "privilegio.guardados"))
			var usa := mini(g, 6 - int(n))
			Datos.pon(v, "hab." + id, n + usa)
			Datos.pon(v, "privilegio.guardados", g - usa)
			return "Gastaste %d puntos de privilegio." % usa
		"realista":
			var x := clampf(roundf(rng.randfn(2.5, 1.8)), 0.0, 7.0)
			Datos.pon(v, "hab." + id, maxf(n, x))
			return ["Nunca lo habías hecho.", "Lo hiciste un poco de niño.", "Lo hiciste bastante.", "Fuiste de los buenos en tu escuela."][clampi(int(x / 2.0), 0, 3)]
	return "Llegas con lo que tienes."

## Te asignan al equipo y sus entrenamientos entran a tu agenda
static func asignar(v: Dictionary, id: String, eq: String, marca: float) -> void:
	if not v.has("deportes"):
		v.deportes = {}
	v.deportes[id] = {"equipo": eq, "faltas": 0, "marca": marca, "competencias": []}
	_horario(v, id, eq)

static func _horario(v: Dictionary, id: String, eq: String) -> void:
	Agenda.quita_fijo(v, "entreno_" + id)
	Agenda.quita_fijo(v, "entreno_" + id + "_2")
	var h: Dictionary = cfg()[id].horarios[eq]
	var nombre := "Entreno de %s (%s)" % [cfg()[id].nombre.to_lower(), eq]
	Agenda.agrega_fijo(v, {"id": "entreno_" + id, "tipo": "entreno", "ref": id, "nombre": nombre, "dias": h.dias, "ini": int(h.ini), "fin": int(h.fin)})
	if h.has("extra"):
		Agenda.agrega_fijo(v, {"id": "entreno_" + id + "_2", "tipo": "entreno", "ref": id, "nombre": nombre, "dias": h.extra.dias, "ini": int(h.extra.ini), "fin": int(h.extra.fin)})

static func dejar(v: Dictionary, id: String) -> void:
	v.deportes.erase(id)
	Agenda.quita_fijo(v, "entreno_" + id)
	Agenda.quita_fijo(v, "entreno_" + id + "_2")

## Una hora de entrenamiento (o la falta)
static func entreno(v: Dictionary, d: int, id: String, presente: bool, rinde: float) -> Dictionary:
	var st: Dictionary = v.deportes[id]
	var r := {}
	if presente:
		var n := Datos.n(v, "hab." + id)
		var intensidad: float = {"varsity": 1.0, "club": 0.8, "intramural": 0.5}[st.equipo]
		Datos.suma(v, "hab." + id, 0.04 * rinde * intensidad * (1.0 - n / 12.0), 0.0, 10.0)
		Datos.suma(v, "hab.resistencia", 0.012 * rinde * intensidad, 0.0, 10.0)
		Cuerpo.hora(v, float(cfg().costo_hora) * intensidad, -1.0, id)
		Cuerpo.cambia(v, "salud", 0.3)
		if id == "remo" or st.equipo == "varsity":
			for p in Social.cfg().personas:
				if "deporte" in Social.p(p).intereses:
					Social.cambia(v, d, p, 0.15)
	else:
		var marca := "falta_%s_%d" % [id, d]
		if Datos.n(v, "marcas_falta." + marca) < 1:
			Datos.pon(v, "marcas_falta." + marca, 1)
			st.faltas = int(st.faltas) + 1
			r.falta = true
			if int(st.faltas) >= int(cfg().faltas_baja) and st.equipo != "intramural":
				st.equipo = "club" if st.equipo == "varsity" else "intramural"
				st.faltas = 0
				_horario(v, id, st.equipo)
				r.baja = st.equipo
	return r

## La competencia de esta semana, si hay (el sábado)
static func competencia_hoy(v: Dictionary, d: int) -> Array:
	var r := []
	if Calendario.dow(d) != 5:
		return r
	for id in v.get("deportes", {}):
		if v.deportes[id].equipo == "intramural":
			continue
		for c in cfg()[id].competencias:
			if int(c[0]) == Calendario.semana(d):
				r.append([id, c[1]])
	return r

## Resultado de una competencia simulada (o con el tiempo que hiciste jugando)
static func competir(v: Dictionary, d: int, id: String, nombre: String, rinde: float, rng: RandomNumberGenerator, tiempo_jugado := -1.0) -> Dictionary:
	var n := Datos.n(v, "hab." + id)
	var t := tiempo_jugado if tiempo_jugado > 0 else tiempo(id, n, rinde, rng)
	var nivel_rivales: float = {"varsity": 7.0, "club": 4.0}[v.deportes[id].equipo]
	var lugar := 1
	for k in 7:
		if tiempo(id, nivel_rivales + rng.randf_range(-2.0, 2.0), 0.9, rng) < t:
			lugar += 1
	v.deportes[id].competencias.append([d, nombre, t, lugar])
	if t < float(v.deportes[id].marca):
		v.deportes[id].marca = t
	Datos.suma(v, "social.rep", 3.0 if lugar <= 3 else 0.8)
	Datos.suma(v, "hab." + id, 0.15, 0.0, 10.0)
	Cuerpo.cambia(v, "energia", -30.0)
	return {"tiempo": t, "lugar": lugar}
