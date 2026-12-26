extends RefCounted
class_name Familia
## Tu mamá y tu papá durante el año: llamadas, confianza y mentiras que se descubren.
## v.casa = {madre: {conf, ult, veces, vistos: []}, padre: {...}, mentiras: [[que, dia, quien]]}
## En la historia de medicina la mamá ya no vive: solo contesta tu papá.

static func cfg() -> Dictionary:
	return Datos.de("familia")

static func estado(v: Dictionary) -> Dictionary:
	if not v.has("casa"):
		v.casa = {"mentiras": [], "aviso": -99}
		for q in ["madre", "padre"]:
			v.casa[q] = {"conf": 50.0, "ult": -99, "veces": 0, "vistos": []}
	return v.casa

static func quienes(v: Dictionary) -> Array:
	return ["padre"] if str(v.get("historia", "")) == "medicina" else ["madre", "padre"]

static func ficha(v: Dictionary, q: String) -> Dictionary:
	var id := str(v.get("familia", {}).get(q, ""))
	var d: Dictionary = Datos.de("padres")
	for x in d[q + "s"]:
		if x.id == id:
			return x
	return d[q + "s"][0]

static func puede(v: Dictionary, d: int, q: String) -> bool:
	return int(estado(v)[q].ult) != d

## Que tema toca hoy: primero lo que duele, luego lo que pasa, luego la vida de siempre
static func tema(v: Dictionary, d: int, q: String) -> String:
	var c := estado(v)
	var x: Dictionary = c[q]
	if int(x.veces) == 0:
		return "primera"
	for m in c.mentiras:
		if d - int(m[1]) >= 16 and str(m[2]) == q:
			return "descubre"
	var hace := func(t: String, dias: int) -> bool:
		for y in x.vistos:
			if y[0] == t and d - int(y[1]) < dias:
				return false
		return true
	if (Cuerpo.get_(v, "estres") > 72 or Cuerpo.get_(v, "energia") < 22) and hace.call("agotado", 21):
		return "agotado"
	# lo que has vivido: pregunta una vez por cada cosa, y luego se acuerda
	for r in cfg().recuerdos:
		var y = Partida.v.get(cfg().temas[r].si, "")
		# una pregunta la hace uno solo de los dos, y no en cada llamada
		var ya: bool = quienes(v).any(func(o): return c[o].vistos.any(func(z): return z[0] == r))
		if str(y) not in ["", "0", "0.0"] and not ya and (x.vistos.is_empty() or not str(x.vistos.back()[0]).begins_with("r_")):
			return r
	if Economia.dinero(v) < 60 and hace.call("sin_dinero", 28):
		return "sin_dinero"
	if float(v.academico.gpa) > 0 and hace.call("calificaciones", 70):
		return "calificaciones"
	if _pareja(v) != "" and hace.call("pareja", 400):
		return "pareja"
	if not v.deportes.is_empty() and hace.call("deporte", 400):
		return "deporte"
	if Calendario.frio(d) and hace.call("frio", 400):
		return "frio"
	var l: Array = cfg().rota
	return l[(int(x.veces) + (2 if q == "padre" else 0)) % l.size()]

static func _pareja(v: Dictionary) -> String:
	for id in v.social.gente:
		if v.social.gente[id].estado in ["saliendo", "pareja"]:
			return str(Social.p(id).nombre)
	return ""

## Empieza una llamada: {tema, nombre, dice, ops: [texto...]}
static func llamar(v: Dictionary, d: int, q: String, nombre: String, plato: String) -> Dictionary:
	var c := estado(v)
	var t := tema(v, d, q)
	var def: Dictionary = cfg().temas[t]
	var f := ficha(v, q)
	var de_que := ""
	if t == "descubre":
		for m in c.mentiras:
			if str(m[2]) == q:
				de_que = str(m[0]).replace("encajas", "que no te sentías en casa")
				break
	var dep := ""
	for k in v.deportes:
		dep = str(Equipos.cfg()[k].nombre).to_lower()
	var her: Dictionary = Datos.de("herencias")[q + "s"].get(f.id, {})
	var txt := str(def.dice[0]).format({"n": nombre, "gpa": "%.2f" % float(v.academico.gpa), "dinero": int(Economia.dinero(v)), "pareja": _pareja(v), "deporte": dep, "oficio_frase": "Es " + str(f.oficio) + "." if not str(f.oficio).begins_with("vende") else "Vende telas.", "texto": str(f.texto), "sabe": str(her.get("sabe", "")), "plato": plato, "de_que": de_que, "otro": "papá" if q == "madre" else "mamá"})
	# algo que le contaste en otra llamada: una vez, dias despues, y a quien se lo contaste
	var sabe: Dictionary = c.get("sabe", {})
	for r in sabe:
		if str(sabe[r][1]) == q and d - int(sabe[r][0]) >= 7 and not sabe[r][2]:
			sabe[r][2] = true
			txt = str(cfg().temas[r].luego) + "\n\n" + txt
			break
	return {"tema": t, "quien": q, "dice": Vida._genero(txt, v.genero == "f"), "ops": def.ops.map(func(o): return Vida._genero(str(o[0]), v.genero == "f"))}

## Lo que contestaste. Devuelve lo que te dicen de regreso.
static func responder(v: Dictionary, d: int, ll: Dictionary, i: int) -> String:
	var c := estado(v)
	var x: Dictionary = c[ll.quien]
	var o: Array = cfg().temas[ll.tema].ops[i]
	var ef: Dictionary = o[1].duplicate()
	x.conf = clampf(float(x.conf) + float(ef.get("conf", 0)), 0.0, 100.0)
	x.ult = d
	x.veces = int(x.veces) + 1
	x.vistos = (x.vistos as Array).filter(func(y): return y[0] != ll.tema) + [[ll.tema, d]]
	if ll.tema == "descubre":
		c.mentiras = c.mentiras.filter(func(m): return str(m[2]) != ll.quien)
	if ef.has("miente"):
		c.mentiras.append([ef.miente, d, ll.quien])
	if ef.has("cuenta"):
		if not c.has("sabe"):
			c.sabe = {}
		c.sabe[ll.tema] = [d, ll.quien, false]
	if ef.has("gusto"):
		Brujula.gusto(v, ef.gusto)
	var r := str(o[2])
	if ef.has("pide"):
		var m: Array = cfg().manda[Economia.clase(v)]
		var ya := int(c.get("pidio", -99))
		if d - ya < 30:
			r = "\"Este mes ya no puedo\", dice, y se nota que le cuesta decirlo. Le dices que no pasa nada. Pasa un poco."
			x.conf = maxf(0.0, float(x.conf) - 3.0)
			Cuerpo.cambia(v, "estres", 3.0)
		else:
			c.pidio = d
			Economia.mover(v, d, float(m[0]), "tu familia")
			r = str(m[1]).replace("{otro}", "papá" if ll.quien == "madre" else "mamá")
			Cuerpo.cambia(v, "estres", 2.0 if Economia.clase(v) == "baja" else -3.0)
	for k in ["conf", "cuenta", "miente", "gusto", "pide"]:
		ef.erase(k)
	Efectos.aplicar(v, d, ef)
	Registro.nota(v, d, "casa", "Hablaste con tu %s." % ("mamá" if ll.quien == "madre" else "papá"))
	return Vida._genero(r, v.genero == "f") + "\n\n" + str(cfg().adios[int(Vida.azar(d, int(x.veces), 5) * 3.0) % 3])

## Si no llamas en tres semanas te escriben; la confianza baja despacio
static func fin_dia(v: Dictionary, d: int) -> void:
	var c := estado(v)
	for q in quienes(v):
		var x: Dictionary = c[q]
		var hace := d - maxi(int(x.ult), 0)
		if hace > 0 and hace % 21 == 0:
			x.conf = maxf(0.0, float(x.conf) - 4.0)
			if d - int(c.aviso) > 6:
				c.aviso = d
				var l: Array = cfg().extranan
				# en la historia de medicina no se nombra a la otra persona
				var k := int(Vida.azar(d, 41) * l.size()) % l.size()
				if quienes(v).size() < 2 and k == 1:
					k = 0
				Registro.mensaje(v, d, "Mamá" if q == "madre" else "Papá", str(l[k]).replace("{otro}", "papá" if q == "madre" else "mamá"))

static func animo(v: Dictionary, q: String) -> String:
	var x: Dictionary = estado(v)[q]
	if int(x.veces) == 0:
		return "No han hablado desde que llegaste."
	var c := float(x.conf)
	return "Te cuentan todo y les cuentas todo." if c >= 85 else "Se hablan con la verdad." if c >= 65 else "Se quieren y se cuidan de más." if c >= 45 else "Algo quedó sin decir." if c >= 25 else "Contesta, pero corto."
