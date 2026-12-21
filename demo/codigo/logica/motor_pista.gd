extends RefCounted
class_name MotorPista
## Atletismo sin gráficos. Velocidad (60 a 400 m): salida con pistola a un tiempo que no se
## sabe (reaccionar en menos de 0.1 s o antes del disparo es salida en falso y descalifica),
## aceleración, zancada al compás y ritmo. Fondo (800 m a la milla): grupo en el carril 1,
## ir pegado a alguien ahorra energía, encerrarse te frena, salir por fuera cuesta distancia,
## y el remate gasta lo que te quede.
##
## Entrada: {salida, toque | golpe:p, ritmo:0..2, remate:bool, fuera:bool}

const RITMOS := [0.96, 1.0, 1.04]
const NOMBRES_RITMO := ["Suave", "Normal", "A fondo"]
const REMATE := 1.085
const DT := 0.1
const TAU := 1.05
static var _cal := {}

static func nuevo(ev_id: String, participantes: Array, rng: RandomNumberGenerator) -> Dictionary:
	var ev := Marcas.evento("atletismo", ev_id)
	var fondo: bool = ev.tipo == "fondo"
	var s := {"ev": ev_id, "dist": float(ev.dist), "fondo": fondo, "corte": float(ev.get("corte", 0.0)), "t": -rng.randf_range(1.4, 2.6), "n": [], "eventos": [], "fin": false, "disparo": false}
	var cal := calibracion(ev_id)
	for i in participantes.size():
		var p: Dictionary = participantes[i]
		var nv := float(p.get("nivel", 5.0))
		var tr := Marcas.referencia("atletismo", ev_id, nv, p.get("genero", "m"))
		s.n.append({"nivel": nv, "carril": i, "t_ref": tr, "vp": float(ev.dist) / maxf(tr - TAU - 0.17, 1.0) * cal, "forma": float(p.get("forma", 1.0)), "res": float(p.get("resistencia", nv)),
			"pos": 0.0, "v": 0.0, "energia": 1.0, "calidad": 0.8, "fase": 0.0, "esf": 1, "remate": false, "lado": 0.0, "fuera": false, "zona": Marcas.zona(nv),
			"qref": 0.75 + 0.25 * Marcas.calidad_ref(nv), "reaccion": -1.0, "dq": "", "tiempo": -1.0, "ultimo": -9.0, "encerrado": false, "tirando": false, "parciales": [],
			"ia": bool(p.get("ia", true)), "pm": clampf(0.6 + 0.03 * nv, 0.55, 0.95) * rng.randf_range(0.95, 1.03),
			"reacc_ia": clampf(rng.randfn(0.17 - 0.002 * nv, 0.025), 0.11, 0.3), "falso_ia": rng.randf() < 0.004, "_sig": 0.0,
			"remate_en": rng.randf_range(0.8, 0.88)})
	return s

static func periodo(s: Dictionary, i: int) -> float:
	return (0.62 if s.fondo else 0.5) / RITMOS[int(s.n[i].esf)]

static func termino(s: Dictionary) -> bool:
	for n in s.n:
		if float(n.tiempo) < 0.0 and n.dq == "":
			return false
	return true

## ¿Ya se rompió el carril? (en fondo, después del corte todos van al carril 1)
static func en_grupo(s: Dictionary, i: int) -> bool:
	return s.fondo and float(s.n[i].pos) >= float(s.corte)

static func paso(s: Dictionary, dt: float, entradas: Dictionary, rng: RandomNumberGenerator) -> void:
	s.eventos = []
	var antes_t: float = s.t
	s.t = antes_t + dt
	if antes_t < 0.0 and float(s.t) >= 0.0:
		s.disparo = true
		s.eventos.append(["disparo", -1])
	var falso := float(Marcas.cfg().salida_en_falso)
	for i in s.n.size():
		var n: Dictionary = s.n[i]
		var e: Dictionary = entradas.get(i, {})
		if n.dq != "" or float(n.tiempo) > 0.0:
			continue
		if e.has("ritmo"):
			n.esf = clampi(int(e.ritmo), 0, 2)
		if e.has("remate"):
			n.remate = bool(e.remate)
		if e.has("fuera"):
			n.fuera = bool(e.fuera)
		if float(n.reaccion) < 0.0:
			if e.get("salida", false):
				if float(s.t) < falso and not (s.fondo and float(s.t) >= 0.0):
					n.dq = "Salida en falso"
					s.eventos.append(["falsa", i])
					continue
				n.reaccion = float(s.t)
				s.eventos.append(["salio", i])
			elif float(s.t) > 1.2:
				n.reaccion = float(s.t)
			continue
		var per := periodo(s, i)
		n.fase = fmod(float(n.fase) + dt / per, 1.0)
		var p := -1.0
		if e.has("golpe"):
			p = float(e.golpe)
		elif e.get("toque", false):
			p = Marcas.precision(float(n.fase), float(n.zona))
			if float(s.t) - float(n.ultimo) < 0.2:
				p = 0.0
		if p >= 0.0:
			n.ultimo = float(s.t)
			n.calidad = lerpf(float(n.calidad), 0.55 + 0.5 * p, 0.3)
		elif not s.fondo and float(s.t) - float(n.ultimo) > per * 1.4:
			n.calidad = lerpf(float(n.calidad), 0.45, dt * 1.0)
		if s.fondo:
			# en fondo la zancada es casi automática: decide la táctica
			n.calidad = lerpf(float(n.calidad), maxf(float(n.calidad), 0.85), dt * 0.5)
		var esf: float = REMATE if n.remate else RITMOS[int(n.esf)]
		var gasto := Marcas.gasto(esf, float(n.t_ref), float(n.res), float(n.nivel))
		# en grupo: ir pegado a alguien ahorra; salir por fuera cuesta camino
		n.lado = move_toward(float(n.lado), 1.0 if n.fuera else 0.0, dt / 0.6)
		n.encerrado = false
		n.tirando = false
		var delante := -1
		if en_grupo(s, i):
			var mejor := 99.0
			for j in s.n.size():
				if j == i or float(s.n[j].tiempo) > 0.0 or s.n[j].dq != "":
					continue
				var dx: float = float(s.n[j].pos) - float(n.pos)
				if dx > 0.0 and dx < mejor and absf(float(s.n[j].lado) - float(n.lado)) < 0.5:
					mejor = dx
					delante = j
			if delante >= 0 and mejor < 2.6 and mejor > 0.25:
				gasto *= 0.93
				n.tirando = true
			if delante >= 0 and mejor < 1.4 and float(n.lado) < 0.5:
				for k in s.n.size():
					if k != i and k != delante and absf(float(s.n[k].pos) - float(n.pos)) < 1.2 and float(s.n[k].lado) > 0.5:
						n.encerrado = true
		n.energia = maxf(0.0, float(n.energia) - gasto * dt)
		var q2 := (0.75 + 0.25 * float(n.calidad)) / float(n.qref)
		var meta := float(n.vp) * esf * q2 * Marcas.factor_energia(float(n.energia)) * clampf(float(n.forma), 0.7, 1.1)
		var tc := TAU if float(n.pos) < 40.0 and not s.fondo else 0.9
		n.v = float(n.v) + (meta - float(n.v)) * clampf(dt / tc, 0.0, 1.0)
		if n.encerrado and delante >= 0:
			n.v = minf(float(n.v), float(s.n[delante].v))
		var avance := float(n.v) * dt * (1.0 - 0.018 * float(n.lado))
		var antes_pos: float = n.pos
		n.pos = float(n.pos) + avance
		if floor(float(n.pos) / 200.0) > floor(antes_pos / 200.0):
			n.parciales.append(float(s.t))
		if float(n.pos) >= float(s.dist):
			n.tiempo = float(s.t) - (float(n.pos) - float(s.dist)) / maxf(float(n.v), 0.1)
			s.eventos.append(["meta", i])
	s.fin = termino(s)

## Lo que hace un corredor de su nivel
static func piloto(s: Dictionary, i: int, rng: RandomNumberGenerator, punteria := -1.0, dt := DT) -> Dictionary:
	var n: Dictionary = s.n[i]
	var pm: float = punteria if punteria >= 0.0 else float(n.pm)
	var e := {}
	if float(n.reaccion) < 0.0:
		if n.falso_ia and float(s.t) > -0.15 and not s.fondo:
			e.salida = true
		elif float(s.t) >= float(n.reacc_ia):
			e.salida = true
		return e
	n._sig = float(n._sig) - dt
	if float(n._sig) <= 0.0:
		e.golpe = clampf(rng.randfn(pm, 0.12), 0.0, 1.0)
		n._sig = periodo(s, i)
	var f: float = float(n.pos) / float(s.dist)
	if s.fondo:
		e.ritmo = 1
		e.remate = f > float(n.remate_en) and float(n.energia) > (1.0 - f) * 0.6
		e.fuera = n.encerrado or (e.remate and n.tirando)
	else:
		var d: float = s.dist
		e.ritmo = 2 if d <= 200.0 else (2 if f > 0.75 else 1)
	return e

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
	return {"tiempos": ts, "lugares": Marcas.lugares(ts), "dq": s.n.map(func(n): return n.dq), "reacciones": s.n.map(func(n): return n.reaccion)}

static func calibracion(ev_id: String) -> float:
	if _cal.has(ev_id):
		return _cal[ev_id]
	_cal[ev_id] = 1.0
	var k := 1.0
	for vuelta in 3:
		var suma := 0.0
		for sem in 6:
			var rng := RandomNumberGenerator.new()
			rng.seed = 700 + sem
			var s := nuevo(ev_id, [{"nivel": 5.0}], rng)
			s.n[0].falso_ia = false
			var r := simular(s, rng)
			suma += float(r.tiempos[0])
		k *= (suma / 6.0) / Marcas.referencia("atletismo", ev_id, 5.0)
		_cal[ev_id] = k
	return k
