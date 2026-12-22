extends RefCounted
class_name Eventos
## Decisiones del año: fechadas (Head of the Charles, The Game, Housing Day...) y al azar.
## Una decisión es {id, titulo, texto, opciones:[[texto, efectos]], auto}.

static func decision(id: String, titulo: String, texto: String, opciones: Array, auto := 0) -> Dictionary:
	return {"id": id, "titulo": titulo, "texto": texto, "opciones": opciones, "auto": auto}

static func _cumple(v: Dictionary, si: String) -> bool:
	match si:
		"":
			return true
		"sin_abrigo":
			return Datos.n(v, "flag.abrigo") < 1
		"grupo":
			return true
		"sin_historia":
			return v.get("hist", {}).get("fin", true)
		"trabaja":
			return v.eco.empleos.values().any(func(e): return e.activo)
		"pareja":
			return not Social.en_romance(v).is_empty()
	if si.begins_with("clase:"):
		return Economia.clase(v) == si.substr(6)
	return true

static func del_dia(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Array:
	var r := []
	var dat: Dictionary = Datos.de("eventos")
	for e in dat.fechados:
		if int(e.semana) == Calendario.semana(d) and int(e.dia) == Calendario.dow(d) and _cumple(v, e.get("si", "")):
			r.append(decision(e.id, e.titulo, e.texto, _grupo(v, e.opciones), 0))
	r.append_array(_de_casa(v, d))
	# uno al azar cada tanto, solo con clases
	if Calendario.tipo(d) in ["clases", "lectura"] and rng.randf() < 0.12:
		var pool: Array = dat.azar.filter(func(x): return _cumple(v, x.get("si", "")))
		var total := 0.0
		for x in pool:
			total += float(x.peso)
		var t := rng.randf() * total
		for x in pool:
			t -= float(x.peso)
			if t <= 0.0:
				if x.has("ef_auto"):
					Datos.suma(v, "contagio", 1.0)
				r.append(decision(x.id + "_%d" % d, x.titulo, x.texto, _grupo(v, x.opciones), 0))
				break
	return r

## Lo que te ensenaron tus papas aparece cuando hace falta (semanas 4 y 9), y los mensajes de casa
static func _de_casa(v: Dictionary, d: int) -> Array:
	var r := []
	var fam: Dictionary = v.get("familia", {})
	if fam.is_empty() or Calendario.dow(d) != 2:
		return r
	var h: Dictionary = Datos.de("herencias")
	var ma: Dictionary = h.madres.get(str(fam.madre), {})
	var pa: Dictionary = h.padres.get(str(fam.padre), {})
	var sem := Calendario.semana(d)
	for x in [[4, ma, "Tu mamá te enseñó a"], [9, pa, "Tu papá te enseñó a"], [23, ma, "Tu mamá te enseñó a"]]:
		if sem == x[0] and not x[1].is_empty() and Datos.n(v, "flag.casa_%d" % sem) < 1:
			Datos.pon(v, "flag.casa_%d" % sem, 1)
			if sem == 23:
				if str(v.historia) != "medicina":
					Registro.mensaje(v, d, "Mamá", Vida._genero(str(ma.mensaje), v.genero == "f"))
				continue
			var m: Array = x[1].momento
			r.append(decision("casa_%d" % sem, m[0], "%s\n\n%s %s." % [m[1], x[2], x[1].sabe], _grupo(v, m[2]), 0))
	return r

## "rel.grupo" se reparte entre los miembros de tu grupo
static func _grupo(v: Dictionary, opciones: Array) -> Array:
	var r := []
	for o in opciones:
		var ef: Dictionary = o[1].duplicate()
		if ef.has("rel.grupo"):
			var x = ef["rel.grupo"]
			ef.erase("rel.grupo")
			for id in Social.miembros_grupo(v):
				ef["rel." + id] = x
		r.append([o[0], ef])
	return r

## Aplica la opción elegida y lo que dispara (vacaciones, Housing Day...)
static func resolver(v: Dictionary, d: int, dec: Dictionary, i: int, rng: RandomNumberGenerator) -> String:
	var op: Array = dec.opciones[clampi(i, 0, dec.opciones.size() - 1)]
	Efectos.aplicar(v, d, op[1])
	Registro.nota(v, d, "decision", "%s: %s" % [dec.titulo, op[0]])
	var extra := ""
	if Datos.n(v, "flag.aporte_extra") > 0:
		var sem := Calendario.semestre(d)
		if sem != "":
			Datos.suma(v, "eco.aportado." + sem, Datos.n(v, "flag.aporte_extra"))
		Datos.pon(v, "flag.aporte_extra", 0)
	if dec.id == "housing":
		var casa := Academico.housing_day(v, rng)
		extra = "Te tocó %s House." % casa
		Registro.nota(v, d, "casa", extra)
	if dec.id == "vuelo":
		extra = Anio.invierno(v, d, str(Datos.get_dict(v, "flag").get("invierno", "casa")), rng)
	return extra
