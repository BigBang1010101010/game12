extends RefCounted
class_name Social
## Relaciones con cada persona, tu grupo, y el romance.
## v.social = {grupo, atraccion: m|f|ambos, intereses:[...], rep, red, seguidores,
##   gente: {id: {rel, rom, estado: ""|interes|saliendo|pareja|ex|amigos, desde, ultimo, horas_semana, celos}}}

static func cfg() -> Dictionary:
	return Datos.de("personas")

static func nueva(v: Dictionary, grupo: String, atraccion: String, intereses: Array, genero: String) -> void:
	v.social = {"grupo": grupo, "atraccion": atraccion, "intereses": intereses, "genero": genero, "rep": 0.0, "red": 0.0, "seguidores": 0.0, "gente": {}}
	for id in cfg().personas:
		var p: Dictionary = cfg().personas[id]
		v.social.gente[id] = {"rel": 18.0 if p.grupo == grupo else 6.0, "rom": 0.0, "estado": "", "desde": -1, "ultimo": 0, "horas_semana": 0.0, "celos": 0}

static func p(id: String) -> Dictionary:
	return cfg().personas.get(id, {})

static func g(v: Dictionary, id: String) -> Dictionary:
	return v.social.gente.get(id, {})

## Qué tanto tienen en común: intereses, grupo, equipo o club
static func afinidad(v: Dictionary, id: String) -> float:
	var a := 0.4
	for i in p(id).intereses:
		if i in v.social.intereses:
			a += 0.2
	if p(id).grupo == v.social.grupo:
		a += 0.15
	return clampf(a, 0.3, 1.2)

## ¿Puede haber romance? Es mutuo solo si a cada quien le atrae el otro
static func compatible(v: Dictionary, id: String) -> bool:
	var q := p(id)
	var yo_atrae: bool = v.social.atraccion == "ambos" or v.social.atraccion == q.genero
	var le_atraigo: bool = q.romance == "ambos" or q.romance == v.social.genero
	return yo_atrae and le_atraigo

static func cambia(v: Dictionary, d: int, id: String, delta: float) -> void:
	if not v.social.gente.has(id):
		return
	var x: Dictionary = v.social.gente[id]
	x.rel = clampf(x.rel + delta, 0.0, 100.0)
	if delta > 0:
		x.ultimo = d

static func cambia_romance(v: Dictionary, d: int, id: String, delta: float) -> void:
	if not v.social.gente.has(id):
		return
	var x: Dictionary = v.social.gente[id]
	x.rom = clampf(x.rom + delta, 0.0, 100.0)
	if delta > 0:
		x.ultimo = d

static func miembros_grupo(v: Dictionary) -> Array:
	var r := []
	for id in cfg().personas:
		if p(id).grupo == v.social.grupo:
			r.append(id)
	return r

## Una hora con tu grupo: suben todos un poco y baja tu estrés
static func hora_grupo(v: Dictionary, d: int, rinde: float) -> void:
	var s := 0.6 + 0.06 * Datos.n(v, "hab.social")
	for id in miembros_grupo(v):
		cambia(v, d, id, 0.9 * s * afinidad(v, id))
		v.social.gente[id].horas_semana += 0.3
	Datos.suma(v, "hab.social", 0.01 * rinde, 0.0, 10.0)
	Cuerpo.cambia(v, "estres", -2.2)

## Una hora con una persona (comer, estudiar juntos, salir, cita)
static func hora_con(v: Dictionary, d: int, id: String, tipo: String, rinde: float) -> void:
	var x: Dictionary = g(v, id)
	if x.is_empty():
		return
	var s := (0.6 + 0.07 * Datos.n(v, "hab.social")) * afinidad(v, id)
	cambia(v, d, id, (3.0 if tipo != "estudio" else 1.6) * s)
	x.horas_semana += 1.0
	if tipo == "cita" or (x.estado in ["interes", "saliendo", "pareja"] and tipo == "salir"):
		cambia_romance(v, d, id, 3.5 * s)
		Cuerpo.cambia(v, "estres", -2.5)
	else:
		Cuerpo.cambia(v, "estres", -1.2)
	Datos.suma(v, "hab.social", 0.012 * rinde, 0.0, 10.0)

## Invitar a salir: depende de qué tanto le gustas y de tu facilidad social
static func invitar(v: Dictionary, d: int, id: String, rng: RandomNumberGenerator) -> bool:
	var x: Dictionary = g(v, id)
	if not compatible(v, id):
		x.estado = "amigos"
		return false
	var prob := clampf(0.2 + x.rom / 120.0 + x.rel / 300.0 + Datos.n(v, "hab.social") * 0.03, 0.05, 0.92)
	if rng.randf() < prob:
		x.estado = "saliendo"
		x.desde = d
		cambia_romance(v, d, id, 10.0)
		return true
	cambia(v, d, id, -3.0)
	x.rom = maxf(0.0, x.rom - 8.0)
	return false

static func en_romance(v: Dictionary) -> Array:
	var r := []
	for id in v.social.gente:
		if v.social.gente[id].estado in ["saliendo", "pareja"]:
			r.append(id)
	return r

static func terminar(v: Dictionary, d: int, id: String, quien: String) -> void:
	var x: Dictionary = g(v, id)
	x.estado = "ex"
	x.rom = 0.0
	x.rel = maxf(0.0, x.rel - 25.0)
	Cuerpo.cambia(v, "estres", 22.0 if quien == "ellos" else 12.0)
	Datos.pon(v, "flag.corazon_roto", d + int(cfg().romance.corazon_roto_dias))

## Una vez al día: el olvido, los celos, y las decisiones que aparecen (chispa, qué somos, lejanía)
static func fin_dia(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Array:
	var dec := []
	var rc: Dictionary = cfg().romance
	var parejas := en_romance(v)
	for id in v.social.gente:
		var x: Dictionary = v.social.gente[id]
		var sin_verse := d - int(x.ultimo)
		if sin_verse > 7:
			x.rel = maxf(0.0, x.rel - 0.35)
		if x.estado in ["saliendo", "pareja"] and sin_verse > 4:
			x.rom = maxf(0.0, x.rom - 1.2)
		# chispa: amistad alta y compatibles
		if x.estado == "" and x.rel >= float(rc.chispa) and compatible(v, id) and rng.randf() < 0.08:
			x.estado = "interes"
			x.rom = maxf(x.rom, 15.0)
			dec.append(Eventos.decision("chispa_" + id, "Algo cambió con %s" % p(id).nombre, "Últimamente %s busca sentarse junto a ti y se ríe de tus chistes malos. Te sostiene la mirada un segundo de más." % p(id).nombre, [
				["Coquetear de vuelta", {"rom." + id: 12, "rel." + id: 3}],
				["Seguir como amigos", {"flag.solo_amigos_" + id: 1, "rel." + id: 2}],
				["Hacerte el despistado", {}]], 0))
		# qué somos
		if x.estado == "saliendo" and x.rom >= float(rc.dtr) and d - int(x.desde) >= 7 * int(rc.semanas_dtr) and Datos.n(v, "flag.dtr_" + id) < 1:
			Datos.pon(v, "flag.dtr_" + id, 1)
			dec.append(Eventos.decision("dtr_" + id, "¿Qué somos?", "%s te pregunta, sin rodeos, qué son." % p(id).nombre, [
				["Somos pareja", {"rom." + id: 10, "flag.pareja_" + id: 1}],
				["Prefiero no ponerle nombre todavía", {"rom." + id: -8}],
				["Creo que es mejor terminar", {"flag.terminar_" + id: 1}]], 0))
		if Datos.n(v, "flag.pareja_" + id) > 0 and x.estado == "saliendo":
			x.estado = "pareja"
		if Datos.n(v, "flag.terminar_" + id) > 0 and x.estado in ["saliendo", "pareja"]:
			Datos.pon(v, "flag.terminar_" + id, 0)
			terminar(v, d, id, "tu")
		# lejanía en pareja: el domingo se revisa cuánto tiempo pasaron juntos
		if Calendario.dow(d) == 6:
			if x.estado == "pareja" and x.horas_semana < float(rc.pareja_horas_semana):
				dec.append(Eventos.decision("lejos_" + id, "%s se siente lejos" % p(id).nombre, "Esta semana casi no se vieron. %s te dice que siente que no es tu prioridad." % p(id).nombre, [
					["Prometer y apartar tiempo", {"rom." + id: 4, "flag.apartar_" + id: 1}],
					["Explicar que es una semana pesada", {"rom." + id: -4}],
					["Discutir", {"rom." + id: -12, "estres": 6}]], 0))
				if x.rom < 15:
					terminar(v, d, id, "ellos")
					Registro.mensaje(v, d, p(id).nombre, "Creo que lo mejor es terminar. Lo siento.")
			x.horas_semana = 0.0
	# celos: si sales con dos personas a la vez
	if parejas.size() >= 2 and rng.randf() < 0.06:
		var a: String = parejas[0]
		var b: String = parejas[1]
		g(v, a).rom = maxf(0.0, g(v, a).rom - 30.0)
		g(v, b).rom = maxf(0.0, g(v, b).rom - 30.0)
		Registro.nota(v, d, "romance", "%s y %s se enteraron de que sales con los dos." % [p(a).nombre, p(b).nombre])
		Cuerpo.cambia(v, "estres", 15.0)
		if g(v, a).rom < 20:
			terminar(v, d, a, "ellos")
		if g(v, b).rom < 20:
			terminar(v, d, b, "ellos")
	# un corazón roto pesa en todo
	if d < int(Datos.n(v, "flag.corazon_roto")):
		Cuerpo.cambia(v, "estres", 1.0)
	elif not en_romance(v).filter(func(i): return g(v, i).estado == "pareja").is_empty():
		Cuerpo.cambia(v, "estres", -0.8)
	return dec
