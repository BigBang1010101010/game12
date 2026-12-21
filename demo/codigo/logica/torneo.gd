extends RefCounted
class_name Torneo
## Un encuentro del calendario con todas sus reglas: quién entra a cada prueba, series por
## marca, preliminares y finales, puntos por equipo y el resultado de la temporada.
##   Natación: duales 9-4-3-2-1 (solo puntúan los tres mejores de cada equipo; los demás nadan
##   de exhibición) y relevos 11-4-2; en un encuentro de tres escuelas se cuenta como dos duales.
##   El campeonato tiene preliminares y finales A, B y C con puntuación de 24 lugares.
##   Atletismo: invitacionales por secciones; el Heptagonal con preliminares, final y 10-8-6-5-4-3-2-1.
##   Remo: cada bote corre contra el bote de su misma categoría; Sprints con series y finales.
##
## Uso:  t = crear(v, dep, def, rng);  while (c = siguiente_mia(t, rng)) no está vacío:
##       registrar(t, c, resultado_del_motor) o simular_mia(v, t, c, rng, punteria);  cerrar(v, t, d, rng)

const NOMBRES := ["Alex", "Sam", "Jordan", "Taylor", "Morgan", "Casey", "Riley", "Drew", "Quinn", "Avery", "Rowan", "Elliot", "Parker", "Reese", "Hayden", "Emerson", "Skyler", "Logan", "Dakota", "Jules", "Noa", "Ari", "Kit", "Remy"]
const INICIALES := "ABCDEFGHJKLMNPRSTVW"

static func cfg() -> Dictionary:
	return Marcas.cfg()

static func _nombre(rng: RandomNumberGenerator) -> String:
	return "%s %s." % [NOMBRES[rng.randi() % NOMBRES.size()], INICIALES[rng.randi() % INICIALES.length()]]

static func fuerza(esc: String) -> float:
	return float(cfg().escuelas.get(esc, 5.5))

static func crear(v: Dictionary, dep: String, def: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var t := {"dep": dep, "nombre": def.nombre, "tipo": def.tipo, "sem": int(def.sem), "techo": bool(def.get("techo", false)), "genero": str(v.get("genero", "m")),
		"escuelas": ["Harvard"] + Array(def.get("rivales", [])), "eventos": [], "e": 0, "puntos": {}, "duales": [], "mias": [], "equipo": Equipos.equipo(v, dep), "dist": float(def.get("dist", 2000.0))}
	match dep:
		"natacion":
			_armar_nado(v, t, rng)
		"atletismo":
			_armar_pista(v, t, rng)
		"remo":
			_armar_remo(v, t, rng)
	for esc in t.escuelas:
		t.puntos[esc] = 0.0
	return t

# ------------------------------------------------------------------ armar

static func _mi_nivel(v: Dictionary, dep: String) -> float:
	return Datos.n(v, "hab." + dep)

static func _entrada(esc: String, nv: float, rng: RandomNumberGenerator) -> Dictionary:
	return {"esc": esc, "nombre": _nombre(rng), "nivel": nv, "yo": false, "exhib": false}

static func _armar_nado(v: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var c: Dictionary = cfg().natacion
	var campeonato: bool = t.tipo == "campeonato"
	var mios: Array = v.deportes.natacion.get("eventos", [])
	for id in c.programa:
		var relevo: bool = c.relevos.has(id)
		var ev := {"id": id, "nombre": c.relevos[id].nombre if relevo else c.eventos[id].nombre, "relevo": relevo, "entradas": [], "rondas": ["final"], "r": 0, "series": [], "tiempos": {}, "final": []}
		if campeonato and not relevo:
			ev.rondas = ["prelim", "final"]
		var por := 1 if campeonato else 2
		for esc in t.escuelas:
			var s := fuerza(esc)
			if relevo:
				for k in por:
					var e := _entrada(esc, s + 0.3 - 0.8 * k, rng)
					e.nombre = "%s %s" % [esc, "A" if k == 0 else "B"]
					ev.entradas.append(e)
				continue
			var niveles := []
			for k in 3:
				niveles.append(clampf(rng.randfn(s + 0.2, 0.75), 0.0, 11.0))
			niveles.sort()
			niveles.reverse()
			for nv in niveles:
				ev.entradas.append(_entrada(esc, nv, rng))
			if esc == "Harvard" and id in mios:
				var yo := _entrada("Harvard", _mi_nivel(v, "natacion"), rng)
				yo.yo = true
				yo.nombre = "Tú"
				# entras a puntuar si estás entre los tres mejores de Harvard y eres varsity
				var tercero: float = niveles[2]
				if t.equipo == "varsity" and float(yo.nivel) >= tercero:
					for k in ev.entradas.size():
						var x: Dictionary = ev.entradas[ev.entradas.size() - 1 - k]
						if x.esc == "Harvard" and not x.yo and float(x.nivel) == tercero:
							ev.entradas.erase(x)
							break
					ev.entradas.append(yo)
				elif not campeonato:
					yo.exhib = true
					ev.entradas.append(yo)
		t.eventos.append(ev)

static func _eventos_pista(v: Dictionary, techo: bool) -> Array:
	var r := []
	for id in cfg().atletismo.eventos:
		var e: Dictionary = cfg().atletismo.eventos[id]
		if e.techo == null or bool(e.techo) == techo:
			r.append(id)
	return r

## Las pruebas de atletismo en las que compites (con su equivalente bajo techo o al aire libre)
static func mis_pruebas_pista(v: Dictionary, techo: bool) -> Array:
	var r := []
	var disponibles := _eventos_pista(v, techo)
	for id in v.deportes.atletismo.get("eventos", []):
		var x: String = id
		if not x in disponibles:
			x = cfg().atletismo.equivalente.get(id, "")
		if x in disponibles and not x in r:
			r.append(x)
	return r

static func _armar_pista(v: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var campeonato: bool = t.tipo == "campeonato"
	var mios := mis_pruebas_pista(v, t.techo)
	for id in _eventos_pista(v, t.techo):
		var e: Dictionary = cfg().atletismo.eventos[id]
		var ev := {"id": id, "nombre": e.nombre, "relevo": false, "entradas": [], "rondas": ["final"], "r": 0, "series": [], "tiempos": {}, "final": []}
		if campeonato and (e.tipo == "velocidad" or id == "800"):
			ev.rondas = ["prelim", "final"]
		for esc in t.escuelas:
			var niveles := []
			for k in (3 if campeonato else 2):
				niveles.append(clampf(rng.randfn(fuerza(esc), 0.8), 0.0, 11.0))
			niveles.sort()
			niveles.reverse()
			for nv in niveles:
				ev.entradas.append(_entrada(esc, nv, rng))
			if esc == "Harvard" and id in mios:
				var yo := _entrada("Harvard", _mi_nivel(v, "atletismo"), rng)
				yo.yo = true
				yo.nombre = "Tú"
				if campeonato:
					var tercero: float = niveles[2]
					if t.equipo == "varsity" and float(yo.nivel) >= tercero:
						for x in ev.entradas.duplicate():
							if x.esc == "Harvard" and not x.yo and float(x.nivel) == tercero:
								ev.entradas.erase(x)
								break
						ev.entradas.append(yo)
				else:
					# en un invitacional abierto corres aunque no seas varsity (sin afiliación)
					yo.exhib = t.equipo != "varsity"
					if yo.exhib:
						yo.esc = "Sin afiliación"
					ev.entradas.append(yo)
		t.eventos.append(ev)

## En remo cada categoría es una "prueba": varsity (de fondo, para la copa) y tus botes de primer año
static func _armar_remo(v: Dictionary, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var mi_bote := asiento(v, rng)
	t.mi_bote = mi_bote
	for cat in [["1V", "Primer ocho varsity", 0.0], ["1F", "Primer ocho de primer año", -0.6], ["2F", "Segundo ocho de primer año", -1.3]]:
		var ev := {"id": cat[0], "nombre": cat[1], "relevo": false, "entradas": [], "rondas": ["prelim", "final"] if t.tipo == "sprints" else ["final"], "r": 0, "series": [], "tiempos": {}, "final": []}
		for esc in t.escuelas:
			var e := _entrada(esc, clampf(fuerza(esc) + float(cat[2]) + rng.randfn(0.0, 0.25), 0.0, 11.0), rng)
			e.nombre = esc
			if esc == "Harvard" and mi_bote.get("bote", "") == cat[0]:
				e.yo = true
				e.asiento = mi_bote.asiento
			ev.entradas.append(e)
		t.eventos.append(ev)

## Tu lugar en los botes de primer año: por tu ergómetro y tu técnica (cumplir al timonel)
static func asiento(v: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var st: Dictionary = v.deportes.get("remo", {})
	if st.is_empty() or st.equipo == "intramural":
		return {}
	var tec := float(st.get("tecnica", 0.7))
	var mio := _mi_nivel(v, "remo") + 1.5 * (tec - 0.7)
	var semilla := RandomNumberGenerator.new()
	semilla.seed = 4242
	var mejores := 0
	for k in 16:
		if clampf(semilla.randfn(fuerza("Harvard") - 0.9, 0.9), 0.0, 11.0) > mio:
			mejores += 1
	if st.equipo == "club":
		mejores = maxi(mejores, 8)
	if mejores >= 16:
		return {"bote": "", "lugar": mejores + 1}
	var bote := "1F" if mejores < 8 else "2F"
	# los asientos 8 (stroke) y 7 marcan el ritmo; ahí van los de mejor técnica
	var a := 7 - (mejores % 8)
	return {"bote": bote, "asiento": clampi(a, 0, 7), "lugar": mejores + 1}

# ------------------------------------------------------------------ correr

static func _carriles(t: Dictionary, ev: Dictionary) -> int:
	match t.dep:
		"remo":
			return 99 if t.tipo == "head" else 6
		"atletismo":
			return 12 if cfg().atletismo.eventos[ev.id].tipo == "fondo" and ev.id != "800" else 8
	return 8

## Arma las series de la ronda actual: por marca, las más rápidas al final
static func _series(t: Dictionary, ev: Dictionary) -> void:
	var lista: Array
	if int(ev.r) == 0:
		lista = range(ev.entradas.size())
		lista.sort_custom(func(a, b): return float(ev.entradas[a].nivel) < float(ev.entradas[b].nivel))
	else:
		lista = ev.clasificados.duplicate()
		lista.reverse()
	var n := _carriles(t, ev)
	ev.series = []
	if ev.rondas[ev.r] == "final" and int(ev.r) > 0:
		# finales: C, B y A (natación) o la final de 8
		var grupos: Array = ev.grupos
		for g in grupos:
			ev.series.append(g)
		return
	var k := 0
	while k < lista.size():
		ev.series.append(lista.slice(k, mini(k + n, lista.size())))
		k += n

static func _tiempo_rapido(t: Dictionary, ev: Dictionary, e: Dictionary, rng: RandomNumberGenerator) -> float:
	match t.dep:
		"natacion":
			if ev.relevo:
				var r: Dictionary = cfg().natacion.relevos[ev.id]
				var tt := 0.0
				for p in r.piernas:
					tt += Marcas.rapido("natacion", p, float(e.nivel), 1.0, rng, t.genero) * float(r.factor)
				return tt * (0.97 if float(r.factor) < 1.0 else 0.985)
			return Marcas.rapido("natacion", ev.id, float(e.nivel), 1.0, rng, t.genero)
		"atletismo":
			return Marcas.rapido("atletismo", ev.id, float(e.nivel), 1.0, rng, t.genero)
		"remo":
			return MotorBote.rapido(float(t.dist), float(e.nivel), rng, t.genero, "head" if t.tipo == "head" else "regata")
	return 60.0

## Avanza el encuentro hasta tu próxima carrera. Devuelve {} si ya no te toca correr.
static func siguiente_mia(t: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	while int(t.e) < t.eventos.size():
		var ev: Dictionary = t.eventos[t.e]
		if ev.series.is_empty() and not ev.get("ronda_lista", false):
			_series(t, ev)
			ev.s = 0
			ev.ronda_lista = true
		while int(ev.s) < ev.series.size():
			var serie: Array = ev.series[ev.s]
			var mi := -1
			for k in serie.size():
				if ev.entradas[serie[k]].yo:
					mi = k
			if mi >= 0:
				return {"e": int(t.e), "s": int(ev.s), "serie": serie, "mi": mi, "titulo": titulo(t, ev), "ev": ev.id}
			for idx in serie:
				ev.tiempos[idx] = _tiempo_rapido(t, ev, ev.entradas[idx], rng)
			ev.s = int(ev.s) + 1
		_cerrar_ronda(t, ev)
		if int(ev.r) >= ev.rondas.size():
			t.e = int(t.e) + 1
	return {}

static func titulo(t: Dictionary, ev: Dictionary) -> String:
	var ronda: String = ev.rondas[ev.r]
	var extra := ""
	if ronda == "prelim":
		extra = " (preliminar)" if t.dep != "remo" else " (serie)"
	elif ev.rondas.size() > 1:
		var g: int = ev.series.size() - int(ev.s)
		extra = " (final %s)" % ["A", "B", "C"][clampi(g - 1, 0, 2)] if t.dep == "natacion" else (" (final)" if t.dep == "atletismo" else (" (gran final)" if g == 1 else " (final menor)"))
	return ev.nombre + extra

## Participantes para el motor de tu carrera
static func participantes(v: Dictionary, t: Dictionary, c: Dictionary) -> Array:
	var ev: Dictionary = t.eventos[c.e]
	var r := []
	for idx in c.serie:
		var e: Dictionary = ev.entradas[idx]
		if e.yo:
			r.append({"nivel": float(e.nivel), "forma": 0.9 + 0.1 * Cuerpo.rinde(v), "resistencia": float(e.nivel) + 0.4 * (Datos.n(v, "hab.resistencia") - 3.0), "genero": t.genero, "ia": false})
		else:
			r.append({"nivel": float(e.nivel), "forma": 1.0, "genero": t.genero, "ia": true, "nombre": e.nombre, "esc": e.esc})
	return r

## Lo que necesita el motor del bote
static func botes(t: Dictionary, c: Dictionary) -> Array:
	var ev: Dictionary = t.eventos[c.e]
	return c.serie.map(func(idx): return {"nombre": ev.entradas[idx].esc, "nivel": ev.entradas[idx].nivel, "genero": t.genero, "yo": ev.entradas[idx].yo})

## Guarda el resultado del motor para tu serie
static func registrar(t: Dictionary, c: Dictionary, res: Dictionary) -> void:
	var ev: Dictionary = t.eventos[c.e]
	var ts: Array = res.tiempos
	for k in c.serie.size():
		ev.tiempos[c.serie[k]] = float(ts[k])
	var yo: Dictionary = ev.entradas[c.serie[c.mi]]
	t.mias.append({"ev": ev.id, "nombre": titulo(t, ev), "tiempo": float(ts[c.mi]), "lugar_serie": int(res.lugares[c.mi]), "dq": str(res.get("dq", [""])[c.mi] if res.has("dq") else ""), "exhib": yo.exhib, "tecnica": float(res.get("tecnica", -1.0))})
	ev.s = int(ev.s) + 1

## Corre tu carrera con el motor, sin pantalla (simular, o el piloto de pruebas)
static func simular_mia(v: Dictionary, t: Dictionary, c: Dictionary, rng: RandomNumberGenerator, punteria := 0.75) -> Dictionary:
	var res: Dictionary
	match t.dep:
		"natacion":
			res = MotorNado.simular(MotorNado.nuevo(c.ev, participantes(v, t, c), rng), rng, {c.mi: punteria})
		"atletismo":
			var s := MotorPista.nuevo(c.ev, participantes(v, t, c), rng)
			s.n[c.mi].falso_ia = false
			res = MotorPista.simular(s, rng, {c.mi: punteria})
		"remo":
			var ev: Dictionary = t.eventos[c.e]
			var b := MotorBote.nuevo(float(t.dist), "head" if t.tipo == "head" else "regata", botes(t, c), {"nivel": _mi_nivel(v, "remo"), "forma": 0.9 + 0.1 * Cuerpo.rinde(v), "asiento": int(ev.entradas[c.serie[c.mi]].get("asiento", 4))}, rng)
			res = MotorBote.simular(b, rng, punteria)
	registrar(t, c, res)
	return res

static func _orden(ev: Dictionary, idxs: Array) -> Array:
	var r := idxs.duplicate()
	r.sort_custom(func(a, b):
		var ta := float(ev.tiempos.get(a, -1.0))
		var tb := float(ev.tiempos.get(b, -1.0))
		return (ta if ta > 0.0 else 1e9) < (tb if tb > 0.0 else 1e9))
	return r

static func _cerrar_ronda(t: Dictionary, ev: Dictionary) -> void:
	var ronda: String = ev.rondas[ev.r]
	ev.ronda_lista = false
	if ronda == "prelim":
		var orden := _orden(ev, range(ev.entradas.size()))
		ev.prelim = orden.duplicate()
		ev.prelim_tiempos = ev.tiempos.duplicate()
		ev.tiempos = {}
		var grupos := []
		match t.dep:
			"natacion":
				for g in 3:
					var trozo := orden.slice(g * 8, (g + 1) * 8)
					if not trozo.is_empty():
						grupos.push_front(trozo)
			"atletismo":
				grupos = [orden.slice(0, 8)]
			"remo":
				# Sprints: los tres primeros de cada serie a la gran final, los demás a la menor
				var gran := []
				var menor := []
				for serie in ev.series:
					var o: Array = _orden_prelim(ev, serie)
					gran.append_array(o.slice(0, 3))
					menor.append_array(o.slice(3, 6))
				grupos = [menor, gran]
		ev.grupos = grupos.filter(func(x): return not x.is_empty())
		ev.clasificados = orden
		ev.series = []
		ev.r = int(ev.r) + 1
		_series(t, ev)
		ev.s = 0
		ev.ronda_lista = true
		return
	# ronda final: el orden final (A antes que B antes que C) y los puntos
	var final := []
	if ev.rondas.size() > 1:
		var gs: Array = ev.grupos.duplicate()
		gs.reverse()
		for g in gs:
			final.append_array(_orden(ev, g))
		var resto := []
		for idx in ev.prelim:
			if not idx in final:
				resto.append(idx)
		final.append_array(resto)
	else:
		final = _orden(ev, range(ev.entradas.size()))
	ev.final = final
	ev.r = int(ev.r) + 1
	_puntuar(t, ev)

static func _orden_prelim(ev: Dictionary, serie: Array) -> Array:
	var r: Array = serie.duplicate()
	var pt: Dictionary = ev.get("prelim_tiempos", ev.tiempos)
	r.sort_custom(func(a, b): return float(pt.get(a, 1e9)) < float(pt.get(b, 1e9)))
	return r

static func tiempo_final(ev: Dictionary, idx: int) -> float:
	if ev.tiempos.has(idx):
		return float(ev.tiempos[idx])
	return float(ev.get("prelim_tiempos", {}).get(idx, -1.0))

static func _puntuar(t: Dictionary, ev: Dictionary) -> void:
	var c := cfg()
	match [t.dep, t.tipo]:
		["natacion", "dual"]:
			for rival in t.escuelas.slice(1):
				ev.duales = ev.get("duales", {})
				var p := _dual(ev, ["Harvard", rival], c.puntos_dual_relevo if ev.relevo else c.puntos_dual, 2 if ev.relevo else 3)
				ev.duales[rival] = p
		["natacion", "campeonato"]:
			var tabla: Array = c.puntos_campeonato_24
			var k := 0
			for idx in ev.final:
				var e: Dictionary = ev.entradas[idx]
				if k < tabla.size() and tiempo_final(ev, idx) > 0.0:
					t.puntos[e.esc] = float(t.puntos.get(e.esc, 0.0)) + float(tabla[k]) * (2.0 if ev.relevo else 1.0)
				k += 1
		["atletismo", "campeonato"]:
			var tabla: Array = c.puntos_heps
			var k := 0
			for idx in ev.final:
				var e: Dictionary = ev.entradas[idx]
				if k < tabla.size() and tiempo_final(ev, idx) > 0.0:
					t.puntos[e.esc] = float(t.puntos.get(e.esc, 0.0)) + float(tabla[k])
				k += 1

## Puntos de un dual entre dos escuelas en una prueba: solo los mejores "cuantos" de cada una
static func _dual(ev: Dictionary, par: Array, tabla: Array, cuantos: int) -> Dictionary:
	var cuenta := {}
	var r := {par[0]: 0.0, par[1]: 0.0}
	var lugar := 0
	for idx in ev.final:
		var e: Dictionary = ev.entradas[idx]
		if not e.esc in par or e.exhib or tiempo_final(ev, idx) <= 0.0:
			continue
		cuenta[e.esc] = int(cuenta.get(e.esc, 0)) + 1
		if int(cuenta[e.esc]) > cuantos:
			continue
		if lugar < tabla.size():
			r[e.esc] = float(r[e.esc]) + float(tabla[lugar])
		lugar += 1
	return r

# ------------------------------------------------------------------ cierre

## Totales del encuentro, tu temporada, tus marcas y lo que cambia en tu vida
static func cerrar(v: Dictionary, t: Dictionary, d: int, rng: RandomNumberGenerator) -> Dictionary:
	var st: Dictionary = v.deportes[t.dep]
	if not st.has("temporada"):
		st.temporada = {"ganados": 0, "perdidos": 0, "encuentros": []}
	if not st.has("pb"):
		st.pb = {}
	var lineas := []
	var equipo := ""
	match [t.dep, t.tipo]:
		["natacion", "dual"]:
			for rival in t.escuelas.slice(1):
				var h := 0.0
				var o := 0.0
				for ev in t.eventos:
					var p: Dictionary = ev.get("duales", {}).get(rival, {})
					h += float(p.get("Harvard", 0.0))
					o += float(p.get(rival, 0.0))
				var gano := h > o
				st.temporada["ganados" if gano else "perdidos"] = int(st.temporada["ganados" if gano else "perdidos"]) + 1
				t.duales.append([rival, h, o])
				lineas.append(("Harvard le ganó a %s, %s a %s." if gano else "Harvard perdió contra %s, %s a %s.") % [rival, _p(h), _p(o)])
			equipo = lineas[0] if lineas.size() == 1 else " ".join(lineas)
		["natacion", "campeonato"], ["atletismo", "campeonato"]:
			var tabla: Array = t.escuelas.duplicate()
			tabla.sort_custom(func(a, b): return float(t.puntos[a]) > float(t.puntos[b]))
			t.clasificacion = tabla
			var lugar: int = tabla.find("Harvard") + 1
			equipo = "Harvard terminó %d.º con %s puntos; ganó %s con %s." % [lugar, _p(t.puntos.Harvard), tabla[0], _p(t.puntos[tabla[0]])]
			if lugar == 1:
				Datos.pon(v, "flag.campeon_" + t.dep, 1)
				Datos.suma(v, "social.rep", 4.0)
		["remo", _]:
			var ev1v: Dictionary = t.eventos[0]
			var ganador: String = ev1v.entradas[ev1v.final[0]].esc
			equipo = ("El primer ocho varsity de Harvard ganó." if ganador == "Harvard" else "El primer ocho varsity lo ganó %s." % ganador)
			if t.tipo == "regata" and t.nombre.contains("Cup"):
				equipo = ("Harvard se quedó con la copa." if ganador == "Harvard" else "%s se llevó la copa." % ganador)
	# tus carreras
	var mias := []
	for m in t.mias:
		var ev: Dictionary = {}
		for e in t.eventos:
			if e.id == m.ev:
				ev = e
		var lugar := 0
		var de := 0
		if not ev.is_empty() and int(ev.r) >= ev.rondas.size():
			for k in ev.final.size():
				if ev.entradas[ev.final[k]].yo:
					lugar = k + 1
			de = ev.final.size()
		m.lugar = lugar
		m.de = de
		var pb_ev: String = m.ev
		var antes := float(st.pb.get(pb_ev, 0.0))
		m.pb = m.dq == "" and float(m.tiempo) > 0.0 and (antes <= 0.0 or float(m.tiempo) < antes)
		if m.pb:
			st.pb[pb_ev] = float(m.tiempo)
		if float(m.tecnica) >= 0.0:
			st.tecnica = lerpf(float(st.get("tecnica", 0.7)), float(m.tecnica), 0.4)
		mias.append(m)
	# lugar final por prueba (sin repetir) y efectos
	var vistos := {}
	var mejor := 99
	for m in mias:
		if vistos.has(m.ev):
			continue
		vistos[m.ev] = true
		if int(m.lugar) > 0:
			mejor = mini(mejor, int(m.lugar))
	if not mias.is_empty():
		Datos.suma(v, "hab." + t.dep, 0.12, 0.0, 10.0)
		Cuerpo.cambia(v, "energia", -25.0)
		Datos.suma(v, "social.rep", 3.0 if mejor == 1 else (1.5 if mejor <= 3 else 0.6))
		if mejor <= 3:
			Telefono.publicable(v, "%s: %s en %s." % [t.nombre, ["primer", "segundo", "tercer"][mejor - 1] + " lugar", mias[0].nombre.to_lower()])
	var resumen := {"nombre": t.nombre, "equipo": equipo, "mias": mias, "duales": t.duales}
	st.temporada.encuentros.append([d, t.nombre, equipo, mias.map(func(m): return [m.nombre, m.tiempo, m.lugar, m.de, m.pb, m.dq])])
	if not st.has("competencias"):
		st.competencias = []
	st.competencias.append([d, t.nombre, mias[0].tiempo if not mias.is_empty() else -1.0, mejor if mejor < 99 else 0])
	Registro.nota(v, d, "deporte", "%s: %s" % [t.nombre, equipo])
	return resumen

static func _p(x: float) -> String:
	return ("%d" % int(x)) if absf(x - roundf(x)) < 0.01 else ("%.1f" % x)

## Tabla de una prueba para mostrar: [[lugar, nombre, escuela, tiempo, yo]]
static func tabla(t: Dictionary, ev: Dictionary, maximo := 8) -> Array:
	var r := []
	for k in mini(maximo, ev.final.size()):
		var e: Dictionary = ev.entradas[ev.final[k]]
		r.append([k + 1, e.nombre, e.esc, tiempo_final(ev, ev.final[k]), e.yo])
	for k in ev.final.size():
		var e: Dictionary = ev.entradas[ev.final[k]]
		if e.yo and k >= maximo:
			r.append([k + 1, e.nombre, e.esc, tiempo_final(ev, ev.final[k]), true])
	return r
