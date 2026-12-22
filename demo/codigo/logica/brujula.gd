extends RefCounted
class_name Brujula
## Que carrera va contigo, segun lo que hiciste por gusto durante el ano. No premia sacar diez:
## pesa mas volver a algo sin que te lo pidan. Cada resultado trae sus razones, con tus numeros.
## v.gusto = {senal: veces}

static func cfg() -> Dictionary:
	return Datos.de("brujula")

static func gusto(v: Dictionary, s: String, k := 1.0) -> void:
	Datos.suma(v, "gusto." + s, k)

## senal -> [fuerza 0..1.2, [[peso, razon]...]]
static func senales(v: Dictionary) -> Dictionary:
	var r := {}
	var mete := func(s: String, x: float, por: String) -> void:
		if x <= 0.0:
			return
		if not r.has(s):
			r[s] = [0.0, []]
		r[s][0] = float(r[s][0]) + x
		r[s][1].append([x, por])
	var cs: Dictionary = cfg().cursos
	for c in v.cursos:
		var x: Dictionary = v.cursos[c]
		if not cs.has(c):
			continue
		var n := str(x.nombre).split(":")[0]
		mete.call(cs[c], 0.38 * float(x.dominio) / 100.0 * (0.5 if c == "expos20" else 1.0), "En %s llegaste a dominar %d%% del curso." % [n, x.dominio])
		var pr := Datos.n(v, "gusto.practica_" + c)
		mete.call(cs[c], minf(0.09 * pr, 0.55), "Practicaste %s %s por tu cuenta." % [n, veces(pr)])
	for c in cs:
		var oy := Datos.n(v, "gusto.oyente_" + c)
		mete.call(cs[c], minf(0.22 * oy, 0.6), "Entraste %s a %s sin estar inscrit%s." % [veces(oy), str(Academico.cat().cursos[c].nombre).split(":")[0], "a" if v.genero == "f" else "o"])
	for t in cfg().turnos:
		var h: float = float(v.eco.empleos.get(t, {}).get("horas", 0.0))
		mete.call(cfg().turnos[t], minf(h * 0.006, 0.45), "Trabajaste %d horas de %s." % [h, str(Economia.cfg().empleos[t].nombre).to_lower()])
	for id in Clubes.miembro_de(v):
		if cfg().clubes.has(id):
			mete.call(cfg().clubes[id], 0.4, "Hiciste el comp de %s y te quedaste." % Clubes.club(id).nombre)
	for s in cfg().hizo:
		var k := Datos.n(v, "gusto." + s)
		mete.call(s, minf(0.13 * k, 0.8), str(cfg().hizo[s][0]).replace("{k}", veces(k)))
	mete.call(cfg().historias.get(str(v.historia), ""), 0.22, {"cohetes": "Lo tuyo empezó lanzando cohetes.", "medicina": "Lo tuyo empezó con las notas de tu mamá.", "derecho": "Lo tuyo empezó por alguien que necesitaba un abogado."}.get(str(v.historia), ""))
	for s in r:
		r[s][0] = minf(1.2, r[s][0])
	return r

static func veces(n: float) -> String:
	var k := int(round(n))
	return "una vez" if k <= 1 else "%d veces" % k

## Las tres que mas van contigo: [{nombre, accion, t (0..100 relativo), por: [razones]}]
static func carreras(v: Dictionary, n := 3) -> Array:
	var s := senales(v)
	var l := []
	for c in cfg().carreras:
		var t := 0.0
		var suma := 0.0
		var por := []
		for k in c.pesos:
			suma += float(c.pesos[k])
			if s.has(k):
				t += float(c.pesos[k]) * float(s[k][0])
				for p in s[k][1]:
					por.append([float(p[0]) * float(c.pesos[k]), p[1]])
		# se divide entre la raiz: una carrera con muchas senales chicas no le gana a una clara
		t /= sqrt(suma)
		por.sort_custom(func(a, b): return a[0] > b[0])
		l.append({"nombre": c.nombre, "accion": c.accion, "t": t, "por": por.slice(0, 3).map(func(p): return p[1])})
	l.sort_custom(func(a, b): return a.t > b.t)
	return l.slice(0, n)

## ¿Ya hay de donde decir algo? Antes de eso seria adivinar
static func lista(v: Dictionary) -> bool:
	return Calendario.semana(int(v.dia)) >= 5
