extends RefCounted
class_name MotorBote
## Regata en ocho con timonel. La velocidad del bote sale de la potencia de los ocho
## (proporcional a la raíz cúbica, como en el agua) y de qué tan juntos reman: si tu jalón
## va fuera de tiempo, el bote se frena. El timonel da órdenes (Power 10, sube dos, sincroniza,
## sprint) y cumplirlas cuenta para tu lugar en el bote. En una carrera "head" (contrarreloj,
## como el Head of the Charles) los botes salen uno tras otro y gana el menor tiempo.
##
## Entrada del jugador: {jalon | golpe:p}

const DT := 0.1

## botes: [{nombre, nivel, genero, yo:bool}]; jugador: {nivel, forma, asiento}
static func nuevo(dist: float, tipo: String, botes: Array, jugador: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var s := {"dist": dist, "tipo": tipo, "t": -1.5, "botes": [], "yo": -1, "asiento": int(jugador.get("asiento", 4)), "llamada": {}, "proxima": 25.0,
		"buenas": 0, "cumplidas": 0, "dadas": 0, "eventos": [], "fin": false, "calidad": 0.8, "fase": 0.0, "jalo": false, "zona": Marcas.zona(float(jugador.get("nivel", 5.0)))}
	var orden := range(botes.size())
	for k in botes.size():
		var b: Dictionary = botes[k]
		var g: String = b.get("genero", "m")
		var rem := []
		for a in 8:
			if b.get("yo", false) and a == int(s.asiento):
				rem.append(MotorErg.cp(float(jugador.nivel), g) * clampf(float(jugador.get("forma", 1.0)), 0.7, 1.1))
			else:
				rem.append(MotorErg.cp(clampf(rng.randfn(float(b.nivel), 0.7), 0.0, 11.0), g))
		var cpt := 0.0
		for x in rem:
			cpt += float(x)
		var w := 0.0
		for a in 8:
			w += MotorErg.reserva(float(b.nivel), g)
		var salida := 0.0
		if tipo == "head":
			salida = 10.0 * k
		s.botes.append({"nombre": b.nombre, "nivel": float(b.nivel), "remeros": rem, "cp": cpt, "w": w, "w_max": w, "spm": 38, "pos": 0.0, "v": 0.0, "sync": clampf(rng.randfn(0.975, 0.004), 0.96, 0.985),
			"tiempo": -1.0, "salida": salida, "yo": bool(b.get("yo", false)), "boost": 0.0, "plan": [38, 32 if tipo == "head" else 34, 37], "quemado": false})
		if b.get("yo", false):
			s.yo = k
	return s

static func periodo(s: Dictionary) -> float:
	return 60.0 / float(s.botes[s.yo].spm) if int(s.yo) >= 0 else 1.8

static func termino(s: Dictionary) -> bool:
	for b in s.botes:
		if float(b.tiempo) < 0.0:
			return false
	return true

static func _ordenar(s: Dictionary, txt: String, tipo: String, dura: float, extra := {}) -> void:
	s.llamada = {"txt": txt, "tipo": tipo, "fin": float(s.t) + dura, "buenas": 0, "toques": 0, "ok": false}
	s.llamada.merge(extra)
	s.dadas = int(s.dadas) + 1
	s.eventos.append(["llamada", txt])

static func _timonel(s: Dictionary, rng: RandomNumberGenerator) -> void:
	if int(s.yo) < 0:
		return
	var b: Dictionary = s.botes[s.yo]
	var f: float = float(b.pos) / float(s.dist)
	var ll: Dictionary = s.llamada
	if not ll.is_empty() and float(s.t) > float(ll.fin):
		var ok := false
		match ll.tipo:
			"power":
				ok = int(ll.buenas) >= 7
			"sube":
				ok = int(ll.buenas) >= 10
			"sincroniza":
				ok = int(ll.buenas) >= 5
		if ok:
			s.cumplidas = int(s.cumplidas) + 1
		s.eventos.append(["cumpliste" if ok else "fallaste", ll.txt])
		if ll.tipo == "sube":
			b.spm = int(b.spm) - 2
		s.llamada = {}
	if not s.llamada.is_empty() or float(s.t) < 0.0:
		return
	if f > 0.75 and not s.get("sprint", false):
		s.sprint = true
		_ordenar(s, "¡Últimos quinientos! ¡Sprint, sube a 37!", "sube", 14.0)
		b.spm = 37
		return
	if float(s.t) - float(b.salida) > float(s.proxima):
		s.proxima = float(s.t) - float(b.salida) + rng.randf_range(28.0, 42.0)
		var r := rng.randf()
		if s.tipo == "head":
			var puentes: Array = Marcas.cfg().remo.puentes
			var k := clampi(int(f * puentes.size()), 0, puentes.size() - 1)
			if r < 0.5:
				_ordenar(s, "Pasando %s: ¡Power 10, ahora!" % puentes[k], "power", 10 * periodo(s))
				return
		if r < 0.45:
			_ordenar(s, "¡Power 10, ahora!", "power", 10 * periodo(s))
		elif r < 0.75:
			_ordenar(s, "Sube dos, en dos… ¡ahora!", "sube", 12 * periodo(s))
			b.spm = int(b.spm) + 2
		else:
			_ordenar(s, "Junten las palas: cinco limpias", "sincroniza", 6 * periodo(s))

static func paso(s: Dictionary, dt: float, e: Dictionary, rng: RandomNumberGenerator) -> void:
	s.eventos = []
	s.t = float(s.t) + dt
	if float(s.t) - dt < 0.0 and float(s.t) >= 0.0:
		s.eventos.append(["salida", -1])
	_timonel(s, rng)
	for k in s.botes.size():
		var b: Dictionary = s.botes[k]
		if float(b.tiempo) > 0.0:
			continue
		var tb: float = float(s.t) - float(b.salida)
		if tb < 0.0:
			continue
		var f: float = float(b.pos) / float(s.dist)
		if not b.yo:
			b.spm = b.plan[0] if float(b.pos) < 250.0 else (b.plan[2] if f > 0.75 else b.plan[1])
		elif float(b.pos) >= 250.0 and int(b.spm) == 38 and s.llamada.is_empty():
			b.spm = int(b.plan[1])
			s.eventos.append(["llamada", "Asienta… largo y suelto, a %d" % int(b.plan[1])])
		var sync: float = b.sync
		if b.yo:
			var antes: float = s.fase
			s.fase = float(s.fase) + dt / periodo(s)
			var p := -1.0
			if e.has("golpe"):
				p = float(e.golpe)
			elif e.get("jalon", false) and not s.jalo:
				p = Marcas.precision(fmod(float(s.fase), 1.0), float(s.zona))
			if p >= 0.0 and not s.jalo:
				s.jalo = true
				s.calidad = lerpf(float(s.calidad), 0.55 + 0.5 * p, 0.4)
				if not s.llamada.is_empty():
					s.llamada.toques = int(s.llamada.toques) + 1
					if p >= 0.5:
						s.llamada.buenas = int(s.llamada.buenas) + 1
						if s.llamada.tipo == "power":
							b.boost = 2.2
			if floor(float(s.fase)) > floor(antes):
				if not s.jalo:
					s.calidad = lerpf(float(s.calidad), 0.3, 0.5)
				s.jalo = false
			sync = float(b.sync) - 0.07 * (1.0 - float(s.calidad))
		var pot: float = float(b.cp) * pow(float(b.spm) / 30.0, 1.15)
		if float(b.boost) > 0.0:
			b.boost = float(b.boost) - dt
			pot *= 1.07
		if b.quemado:
			pot = minf(pot, float(b.cp) * 0.8)
		if pot > float(b.cp):
			b.w = float(b.w) - (pot - float(b.cp)) * dt
		else:
			b.w = minf(float(b.w_max), float(b.w) + (float(b.cp) - pot) * 0.25 * dt)
		if float(b.w) <= 0.0:
			b.quemado = true
		elif float(b.w) > float(b.w_max) * 0.25:
			b.quemado = false
		var meta := float(Marcas.cfg().remo.bote.c) * pow(pot, 1.0 / 3.0) * sync / 0.975
		b.v = lerpf(float(b.v), meta, clampf(dt * (1.2 if tb < 6.0 else 2.0), 0.0, 1.0))
		b.pos = float(b.pos) + float(b.v) * dt
		if float(b.pos) >= float(s.dist):
			b.tiempo = tb - (float(b.pos) - float(s.dist)) / maxf(float(b.v), 0.5)
			s.eventos.append(["meta", k])
	s.fin = termino(s)

static func piloto(s: Dictionary, rng: RandomNumberGenerator, punteria := 0.8, dt := DT) -> Dictionary:
	var e := {}
	if int(s.yo) < 0 or float(s.t) < 0.0:
		return e
	s._sig = float(s.get("_sig", 0.0)) - dt
	if float(s._sig) <= 0.0:
		e.golpe = clampf(rng.randfn(punteria, 0.12), 0.0, 1.0)
		s._sig = periodo(s)
	return e

static func simular(s: Dictionary, rng: RandomNumberGenerator, punteria := 0.8) -> Dictionary:
	var g := 0
	while not s.fin and g < 60000:
		paso(s, DT, piloto(s, rng, punteria), rng)
		g += 1
	return resultado(s)

static func resultado(s: Dictionary) -> Dictionary:
	var ts: Array = s.botes.map(func(b): return float(b.tiempo))
	return {"tiempos": ts, "lugares": Marcas.lugares(ts), "nombres": s.botes.map(func(b): return b.nombre), "tecnica": (float(s.cumplidas) / float(s.dadas)) if int(s.dadas) > 0 else 1.0, "calidad": s.calidad}

## Tiempo de un bote de ese nivel sin simular paso a paso
static func rapido(dist: float, nivel: float, rng: RandomNumberGenerator, genero := "m", tipo := "regata") -> float:
	var cpt := 8.0 * MotorErg.cp(nivel, genero)
	var spm := 32.0 if tipo == "head" else 34.5
	var pot := cpt * pow(spm / 30.0, 1.15)
	var v := float(Marcas.cfg().remo.bote.c) * pow(pot, 1.0 / 3.0)
	return dist / v * rng.randfn(1.0, 0.01) * (1.0 + 0.004 if tipo == "head" else 1.0)
