extends RefCounted
class_name MotorErg
## La prueba real de remo: 2,000 m en ergómetro. Usa la relación del monitor del ergómetro
## entre potencia y ritmo (vatios = 2.80 / ritmo³, con el ritmo en segundos por metro).
## Tú eliges las paladas por minuto y jalas al compás; por encima de tu potencia crítica
## gastas una reserva que no vuelve rápido. Si la vacías, te quemas y el final es lento.
##
## Entrada: {jalon | golpe:p, ritmo:+1/-1 o paladas:n}

const DT := 0.1
const MIN_SPM := 18
const MAX_SPM := 40

static func cp(nivel: float, genero := "m") -> float:
	var c: Dictionary = Marcas.cfg().remo.erg
	var p := float(c.cp0) + float(c.cpn) * nivel
	return p / (pow(float(Marcas.cfg().genero.remo), 3.0) if genero == "f" else 1.0)

static func reserva(nivel: float, genero := "m") -> float:
	var c: Dictionary = Marcas.cfg().remo.erg
	var w := float(c.w0) + float(c.wn) * nivel
	return w / (pow(float(Marcas.cfg().genero.remo), 3.0) if genero == "f" else 1.0)

static func ritmo_de(vatios: float) -> float:
	return pow(2.8 / maxf(vatios, 20.0), 1.0 / 3.0)

static func nuevo(nivel: float, forma: float, genero := "m", dist := 2000.0) -> Dictionary:
	return {"nivel": nivel, "forma": forma, "cp": cp(nivel, genero) * clampf(forma, 0.7, 1.1), "w_max": reserva(nivel, genero), "w": reserva(nivel, genero),
		"dist": dist, "pos": 0.0, "t": 0.0, "spm": 24, "fase": 0.0, "calidad": 0.8, "vatios": 0.0, "pal_vatios": 0.0, "jalo": false,
		"zona": Marcas.zona(nivel), "quemado": false, "tiempo": -1.0, "parciales": [], "paladas": 0, "eventos": [], "fin": false, "_sig": 0.0}

static func periodo(s: Dictionary) -> float:
	return 60.0 / float(s.spm)

## Potencia de una palada con buen jalón a estas paladas por minuto
static func potencia(s: Dictionary) -> float:
	var p := float(s.cp) * pow(float(s.spm) / 30.0, 1.15) * (0.78 + 0.22 * float(s.calidad)) / 0.967
	if s.quemado:
		p = minf(p, float(s.cp) * 0.78)
	return p

static func paso(s: Dictionary, dt: float, e: Dictionary) -> void:
	s.eventos = []
	if s.fin:
		return
	s.t = float(s.t) + dt
	if e.has("paladas"):
		s.spm = clampi(int(e.paladas), MIN_SPM, MAX_SPM)
	elif e.has("ritmo"):
		s.spm = clampi(int(s.spm) + int(e.ritmo) * 2, MIN_SPM, MAX_SPM)
	var antes: float = s.fase
	s.fase = float(s.fase) + dt / periodo(s)
	var p := -1.0
	if e.has("golpe"):
		p = float(e.golpe)
	elif e.get("jalon", false) and not s.jalo:
		p = Marcas.precision(fmod(float(s.fase), 1.0), float(s.zona))
	if p >= 0.0:
		s.jalo = true
		s.calidad = lerpf(float(s.calidad), 0.55 + 0.5 * p, 0.4)
	if floor(float(s.fase)) > floor(antes):
		# termina una palada: si no jalaste, fue una palada perdida
		s.paladas = int(s.paladas) + 1
		if not s.jalo:
			s.calidad = lerpf(float(s.calidad), 0.3, 0.5)
		s.jalo = false
		s.pal_vatios = potencia(s)
		s.eventos.append(["palada", int(s.paladas)])
	var w := float(s.pal_vatios) if float(s.pal_vatios) > 0.0 else potencia(s)
	s.vatios = lerpf(float(s.vatios), w, clampf(dt * 2.0, 0.0, 1.0))
	if float(s.vatios) > float(s.cp):
		s.w = float(s.w) - (float(s.vatios) - float(s.cp)) * dt
	else:
		s.w = minf(float(s.w_max), float(s.w) + (float(s.cp) - float(s.vatios)) * 0.25 * dt)
	if float(s.w) <= 0.0 and not s.quemado:
		s.quemado = true
		s.eventos.append(["quemado", 0])
	if s.quemado and float(s.w) > float(s.w_max) * 0.25:
		s.quemado = false
	var antes_pos: float = s.pos
	s.pos = float(s.pos) + dt / ritmo_de(float(s.vatios))
	if floor(float(s.pos) / 500.0) > floor(antes_pos / 500.0):
		s.parciales.append(float(s.t))
	if float(s.pos) >= float(s.dist):
		s.tiempo = float(s.t) - (float(s.pos) - float(s.dist)) * ritmo_de(float(s.vatios))
		s.fin = true
		s.eventos.append(["meta", 0])

## Parcial a 500 m del ritmo actual, como en el monitor
static func parcial_500(s: Dictionary) -> float:
	return ritmo_de(float(s.vatios)) * 500.0

## Plan de una remera de su nivel: salida fuerte, ritmo de crucero y remate
static func piloto(s: Dictionary, rng: RandomNumberGenerator, punteria := 0.8, plan := [34, 30, 34], dt := DT) -> Dictionary:
	var e := {}
	var f: float = float(s.pos) / float(s.dist)
	e.paladas = plan[0] if f < 0.1 else (plan[2] if f > 0.75 else plan[1])
	if s.quemado:
		e.paladas = 26
	s._sig = float(s._sig) - dt
	if float(s._sig) <= 0.0:
		e.golpe = clampf(rng.randfn(punteria, 0.12), 0.0, 1.0)
		s._sig = periodo(s)
	return e

static func simular(s: Dictionary, rng: RandomNumberGenerator, punteria := 0.8, plan := [34, 30, 34]) -> float:
	var g := 0
	while not s.fin and g < 40000:
		paso(s, DT, piloto(s, rng, punteria, plan))
		g += 1
	return float(s.tiempo)
