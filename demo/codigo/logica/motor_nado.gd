extends RefCounted
class_name MotorNado
## Natación sin gráficos: cuatro estilos, salida con tiempo de reacción (una salida en falso
## descalifica), brazadas al compás, respiración en libre y mariposa, vueltas cada 25 yardas,
## ritmo con energía y parciales. Todos los nadadores siguen las mismas reglas; a los rivales
## (y al piloto automático) los maneja piloto().
##
## Entrada por nadador y paso: {salida, toque | golpe:p, toque2 | vuelta_q:q | respira, ritmo:0..2}

const RITMOS := [0.955, 1.0, 1.045]
const NOMBRES_RITMO := ["Suave", "Normal", "A fondo"]
const DT := 0.1
static var _cal := {}

## participantes: [{nivel, forma, resistencia, genero, ia}]  (ia = false para quien juega)
static func nuevo(ev_id: String, participantes: Array, rng: RandomNumberGenerator) -> Dictionary:
	var ev := Marcas.evento("natacion", ev_id)
	var es: Dictionary = Marcas.cfg().natacion.estilos[ev.estilo]
	var s := {"ev": ev_id, "dist": float(ev.dist), "estilo": ev.estilo, "periodo_base": float(es.periodo), "aire_gasto": float(es.aire), "largo": float(Marcas.cfg().natacion.largo), "t": -rng.randf_range(1.3, 2.0), "n": [], "eventos": [], "fin": false}
	for i in participantes.size():
		var p: Dictionary = participantes[i]
		var nv := float(p.get("nivel", 5.0))
		var tr := Marcas.referencia("natacion", ev_id, nv, p.get("genero", "m"))
		var cal := calibracion(ev_id)
		s.n.append({"nivel": nv, "carril": i, "t_ref": tr, "vb": float(ev.dist) / tr * cal, "forma": float(p.get("forma", 1.0)), "res": float(p.get("resistencia", nv)),
			"pos": 0.0, "v": 0.0, "energia": 1.0, "aire": 1.0, "calidad": 0.8, "fase": rng.randf(), "esf": 1, "zona": Marcas.zona(nv),
			"aire_k": float(s.aire_gasto) * Marcas.referencia("natacion", ev_id, 5.0) / Marcas.referencia("natacion", ev_id, nv), "qref": 0.7 + 0.3 * Marcas.calidad_ref(nv), "reaccion": -1.0, "dq": "", "tiempo": -1.0, "empuje": 0.0, "pausa": 0.0, "respira_t": 0.0, "ultimo": -9.0, "pared": 1,
			"parciales": [], "ia": bool(p.get("ia", true)), "pm": clampf(0.6 + 0.03 * nv, 0.55, 0.95) * rng.randf_range(0.95, 1.03),
			"reacc_ia": clampf(rng.randfn(0.72 - 0.008 * nv, 0.04), 0.55, 0.95), "_sig": 0.0, "lado": 0.0})
	return s

static func periodo(s: Dictionary, i: int) -> float:
	return float(s.periodo_base) * (1.06 - 0.012 * float(s.n[i].nivel)) / RITMOS[int(s.n[i].esf)]

static func termino(s: Dictionary) -> bool:
	for n in s.n:
		if float(n.tiempo) < 0.0 and n.dq == "":
			return false
	return true

## La ventana de vuelta está abierta (a menos de 1.8 yardas de una pared que no es la meta)
static func en_vuelta(s: Dictionary, i: int) -> bool:
	var n: Dictionary = s.n[i]
	var pared: float = float(n.pared) * float(s.largo)
	return pared < float(s.dist) - 0.01 and pared - float(n.pos) < 1.8 and float(n.tiempo) < 0.0

static func debe_respirar(s: Dictionary, i: int) -> bool:
	return float(s.aire_gasto) > 0.0 and float(s.n[i].aire) < 0.55

## Un paso de simulación. entradas: {indice: entrada}
static func paso(s: Dictionary, dt: float, entradas: Dictionary, rng: RandomNumberGenerator) -> void:
	s.eventos = []
	var t0: float = s.t
	s.t = t0 + dt
	for i in s.n.size():
		var n: Dictionary = s.n[i]
		var e: Dictionary = entradas.get(i, {})
		if n.dq != "" or float(n.tiempo) > 0.0:
			continue
		if e.has("ritmo"):
			n.esf = clampi(int(e.ritmo), 0, 2)
		# salida
		if float(n.reaccion) < 0.0:
			if e.get("salida", false):
				if float(s.t) < float(Marcas.cfg().salida_en_falso):
					n.dq = "Salida en falso"
					s.eventos.append(["falsa", i])
					continue
				n.reaccion = float(s.t)
				n.v = float(n.vb) * 1.9
				n.empuje = 0.75 + 0.25 * clampf(1.0 - (float(n.reaccion) - 0.6) * 2.0, 0.0, 1.0)
				s.eventos.append(["salio", i])
			elif float(s.t) > 1.6:
				n.reaccion = float(s.t)
				n.v = float(n.vb)
				s.eventos.append(["salio", i])
			continue
		var per := periodo(s, i)
		n.fase = fmod(float(n.fase) + dt / per, 1.0)
		# brazadas
		var p := -1.0
		if e.has("golpe"):
			p = float(e.golpe)
		elif e.get("toque", false):
			p = Marcas.precision(float(n.fase), float(n.zona))
			if float(s.t) - float(n.ultimo) < 0.22:
				p = 0.0
		if p >= 0.0:
			n.ultimo = float(s.t)
			n.calidad = lerpf(float(n.calidad), 0.55 + 0.5 * p, 0.35)
		elif float(s.t) - float(n.ultimo) > per * 1.3:
			n.calidad = lerpf(float(n.calidad), 0.45, dt * 0.9)
		# vuelta o respiración
		if en_vuelta(s, i) and (e.get("toque2", false) or e.has("vuelta_q")):
			var dw: float = float(n.pared) * float(s.largo) - float(n.pos)
			var q: float = float(e.vuelta_q) if e.has("vuelta_q") else clampf(1.0 - absf(dw - 0.7) / 1.1, 0.0, 1.0)
			_vuelta(s, i, q)
		elif e.get("toque2", false) or e.get("respira", false):
			if float(s.aire_gasto) > 0.0:
				n.aire = minf(1.0, float(n.aire) + 0.38)
				n.respira_t = 0.25
				s.eventos.append(["respira", i])
		# aire
		if float(s.aire_gasto) > 0.0:
			var antes: float = n.aire
			n.aire = maxf(0.0, float(n.aire) - float(n.aire_k) * RITMOS[int(n.esf)] * dt)
			if antes >= 0.2 and float(n.aire) < 0.2:
				s.eventos.append(["sin_aire", i])
		# energía
		var esf: float = RITMOS[int(n.esf)]
		n.energia = maxf(0.0, float(n.energia) - Marcas.gasto(esf, float(n.t_ref), float(n.res), float(n.nivel)) * dt)
		# velocidad
		var q2 := (0.7 + 0.3 * float(n.calidad)) / float(n.qref)
		var af := 0.62 + 0.38 * clampf(float(n.aire) / 0.35, 0.0, 1.0)
		var meta := float(n.vb) * esf * q2 * af * Marcas.factor_energia(float(n.energia)) * clampf(float(n.forma), 0.7, 1.1)
		if float(n.respira_t) > 0.0:
			n.respira_t = float(n.respira_t) - dt
			meta *= 0.86
		if float(n.empuje) > 0.0:
			n.empuje = float(n.empuje) - dt
			meta *= 1.32
		if float(n.pausa) > 0.0:
			n.pausa = float(n.pausa) - dt
			meta = 0.0
		n.v = lerpf(float(n.v), meta, clampf(dt * 3.0, 0.0, 1.0))
		var antes_pos: float = n.pos
		n.pos = float(n.pos) + float(n.v) * dt
		# la pared sin vuelta: tocas, te detienes y empujas mal
		var pared: float = float(n.pared) * float(s.largo)
		if pared < float(s.dist) - 0.01 and float(n.pos) >= pared:
			n.pos = pared
			_vuelta(s, i, -1.0)
		# parciales cada 25
		var largo: float = s.largo
		if floor(float(n.pos) / largo) > floor(antes_pos / largo):
			n.parciales.append(float(s.t))
		# meta
		if float(n.pos) >= float(s.dist):
			var sobra := (float(n.pos) - float(s.dist)) / maxf(float(n.v), 0.1)
			n.tiempo = float(s.t) - sobra
			s.eventos.append(["toco", i])
	s.fin = termino(s)

static func _vuelta(s: Dictionary, i: int, q: float) -> void:
	var n: Dictionary = s.n[i]
	n.pared = int(n.pared) + 1
	if q < 0.0:
		n.pausa = 0.45
		n.empuje = 0.3
		n.v = 0.0
		s.eventos.append(["pared_mala", i])
	else:
		n.empuje = 0.35 + 0.55 * q
		n.pausa = 0.12 * (1.0 - q)
		s.eventos.append(["vuelta", i, q])

## Lo que haría un nadador de su nivel: brazada cada compás con su puntería, respira cuando
## le falta aire, gira cerca de la pared y reparte el esfuerzo según la distancia
static func piloto(s: Dictionary, i: int, rng: RandomNumberGenerator, punteria := -1.0, dt := DT) -> Dictionary:
	var n: Dictionary = s.n[i]
	var pm: float = punteria if punteria >= 0.0 else float(n.pm)
	var e := {}
	if float(n.reaccion) < 0.0:
		if float(s.t) >= float(n.reacc_ia):
			e.salida = true
		return e
	n._sig = float(n._sig) - dt
	if float(n._sig) <= 0.0:
		e.golpe = clampf(rng.randfn(pm, 0.13), 0.0, 1.0)
		n._sig = periodo(s, i)
	if en_vuelta(s, i):
		var dw: float = float(n.pared) * float(s.largo) - float(n.pos)
		if dw < 0.9:
			e.vuelta_q = clampf(rng.randfn(pm, 0.15), 0.0, 1.0)
	elif debe_respirar(s, i) and rng.randf() < 0.5:
		e.respira = true
	var f: float = float(n.pos) / float(s.dist)
	var d: float = s.dist
	if d <= 50.0:
		e.ritmo = 2
	elif d <= 100.0:
		e.ritmo = 2 if f > 0.72 else 1
	else:
		e.ritmo = 2 if f > 0.82 else 1
	return e

## Corre la carrera entera sin pantalla. controles: {indice: punteria} para manejar a alguien
## con otra puntería (el piloto de pruebas); el resto usa la suya
static func simular(s: Dictionary, rng: RandomNumberGenerator, controles := {}, extra := Callable()) -> Dictionary:
	var guard := 0
	while not s.fin and guard < 20000:
		var ent := {}
		for i in s.n.size():
			ent[i] = piloto(s, i, rng, float(controles.get(i, -1.0)))
		if extra.is_valid():
			extra.call(s, ent)
		paso(s, DT, ent, rng)
		guard += 1
	return resultado(s)

static func resultado(s: Dictionary) -> Dictionary:
	var ts: Array = s.n.map(func(n): return float(n.tiempo) if n.dq == "" else -1.0)
	return {"tiempos": ts, "lugares": Marcas.lugares(ts), "dq": s.n.map(func(n): return n.dq), "reacciones": s.n.map(func(n): return n.reaccion), "parciales": s.n.map(func(n): return n.parciales)}

## Factor para que un nadador manejado por piloto() haga en promedio su tiempo de referencia
static func calibracion(ev_id: String) -> float:
	if _cal.has(ev_id):
		return _cal[ev_id]
	_cal[ev_id] = 1.0
	var k := 1.0
	for vuelta in 3:
		var suma := 0.0
		for sem in 6:
			var rng := RandomNumberGenerator.new()
			rng.seed = 900 + sem
			var s := nuevo(ev_id, [{"nivel": 5.0}], rng)
			var r := simular(s, rng)
			suma += float(r.tiempos[0])
		var tref := Marcas.referencia("natacion", ev_id, 5.0)
		k *= (suma / 6.0) / tref
		_cal[ev_id] = k
	return k
