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

## Las pruebas que se pueden hacer para entrar (natación: 4 estilos; atletismo: 100, 400 o 1500)
static func pruebas(id: String) -> Array:
	return cfg()[id].pruebas

static func nombre_prueba(id: String, ev: String) -> String:
	return cfg()[id].eventos[ev].nombre

## Tu prueba corrida con el motor, sin pantalla (simulada o el piloto de pruebas)
static func prueba_simulada(v: Dictionary, id: String, ev: String, rng: RandomNumberGenerator, punteria := 0.72) -> float:
	var n := Datos.n(v, "hab." + id)
	var g: String = v.get("genero", "m")
	var forma := 0.9 + 0.1 * Cuerpo.rinde(v)
	var res := n + 0.4 * (Datos.n(v, "hab.resistencia") - 3.0)
	match id:
		"natacion":
			var s := MotorNado.nuevo(ev, [{"nivel": n, "forma": forma, "resistencia": res, "genero": g, "ia": false}], rng)
			return float(MotorNado.simular(s, rng, {0: punteria}).tiempos[0])
		"atletismo":
			var s := MotorPista.nuevo(ev, [{"nivel": n, "forma": forma, "resistencia": res, "genero": g, "ia": false}], rng)
			s.n[0].falso_ia = false
			return float(MotorPista.simular(s, rng, {0: punteria}).tiempos[0])
		"remo":
			return MotorErg.simular(MotorErg.nuevo(n, forma, g), rng, punteria)
	return 999.0

## El equipo que te toca por tu marca (los cortes están en nivel equivalente)
static func equipo_por_tiempo(id: String, ev: String, t: float, genero := "m") -> String:
	if t <= 0.0:
		return "intramural"
	var nv := Marcas.nivel_de(id, ev, t, genero)
	var k: Dictionary = cfg().cortes
	return "varsity" if nv >= float(k.varsity) else ("club" if nv >= float(k.club) else "intramural")

## Las pruebas en que compites según la de tu prueba de entrada
static func eventos_iniciales(id: String, ev: String) -> Array:
	match ev:
		"50L":
			return ["50L", "100L"]
		"100":
			return ["100", "200"]
	return [ev]

static func hay_pruebas(sem: int) -> bool:
	for r in cfg().pruebas_semanas:
		if sem >= int(r[0]) and sem <= int(r[1]):
			return true
	return false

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
static func asignar(v: Dictionary, id: String, eq: String, marca: float, ev := "") -> void:
	if not v.has("deportes"):
		v.deportes = {}
	if ev == "":
		ev = pruebas(id)[0]
	v.deportes[id] = {"equipo": eq, "faltas": 0, "marca": marca, "prueba": ev, "eventos": eventos_iniciales(id, ev), "pb": {ev: marca}, "competencias": [], "tecnica": 0.7, "temporada": {"ganados": 0, "perdidos": 0, "encuentros": []}}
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

## El encuentro de esta semana, si hay (el sábado): [[deporte, definición]]
static func competencia_hoy(v: Dictionary, d: int) -> Array:
	var r := []
	if Calendario.dow(d) != 5:
		return r
	for id in v.get("deportes", {}):
		if v.deportes[id].equipo == "intramural":
			continue
		for c in cfg()[id].calendario:
			if int(c.sem) == Calendario.semana(d):
				r.append([id, c])
	return r

## Todo el encuentro sin pantalla (para el piloto y para "simular todo")
static func competir_simulado(v: Dictionary, d: int, id: String, def: Dictionary, rng: RandomNumberGenerator, punteria := 0.72) -> Dictionary:
	var t := Torneo.crear(v, id, def, rng)
	var c := Torneo.siguiente_mia(t, rng)
	while not c.is_empty():
		Torneo.simular_mia(v, t, c, rng, punteria)
		c = Torneo.siguiente_mia(t, rng)
	return Torneo.cerrar(v, t, d, rng)
