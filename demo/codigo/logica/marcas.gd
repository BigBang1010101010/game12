extends RefCounted
class_name Marcas
## Tiempos de referencia por nivel y la ayuda común de los motores deportivos:
## el compás de los toques, la precisión y el modelo de esfuerzo y energía.

static func cfg() -> Dictionary:
	return Datos.de("deportes")

static func evento(dep: String, ev: String) -> Dictionary:
	return cfg()[dep].eventos[ev]

## Tiempo de referencia para alguien de ese nivel (0 a 10; puede pasar de 10)
static func referencia(dep: String, ev: String, nivel: float, genero := "m") -> float:
	var e := evento(dep, ev)
	var t := float(e.t0) * pow(float(e.t10) / float(e.t0), nivel / 10.0)
	return t * (float(cfg().genero[dep]) if genero == "f" else 1.0)

## Nivel que corresponde a un tiempo (lo inverso de referencia)
static func nivel_de(dep: String, ev: String, t: float, genero := "m") -> float:
	var e := evento(dep, ev)
	var tt := t / (float(cfg().genero[dep]) if genero == "f" else 1.0)
	return 10.0 * log(tt / float(e.t0)) / log(float(e.t10) / float(e.t0))

## Tiempo sin jugar la carrera, para quien no eres tú
static func rapido(dep: String, ev: String, nivel: float, forma: float, rng: RandomNumberGenerator, genero := "m") -> float:
	return referencia(dep, ev, nivel, genero) * rng.randfn(1.0, 0.012) / clampf(forma, 0.7, 1.1)

## Precisión de un toque según dónde va la marca: 1 en el centro, 0 fuera de la zona
static func precision(fase: float, zona: float) -> float:
	var marca := 0.5 + 0.5 * sin(fase * TAU)
	var dist := absf(marca - 0.5)
	return clampf(1.0 - dist / (zona * 0.5), 0.0, 1.0) if dist <= zona * 0.5 else 0.0

static func zona(nivel: float) -> float:
	return 0.16 + 0.014 * clampf(nivel, 0.0, 10.0)

## Energía: ir al ritmo justo (1.0) gasta casi toda la energía en el tiempo de la prueba;
## ir más rápido gasta mucho más (a la sexta potencia) y sin energía te caes
## resistencia por encima de tu nivel en el deporte te deja gastar menos (y por debajo, más)
static func gasto(esf: float, t_ref: float, resistencia: float, nivel: float) -> float:
	return 0.92 * pow(esf, 6.0) / t_ref * clampf(1.0 - 0.024 * (resistencia - nivel), 0.85, 1.2)

static func factor_energia(e: float) -> float:
	return 1.0 if e > 0.15 else 0.7 + 2.0 * maxf(e, 0.0)

## Calidad media de toques que logra alguien de ese nivel (para que el nivel no cuente doble)
static func calidad_ref(nivel: float) -> float:
	var pm := clampf(0.6 + 0.03 * nivel, 0.55, 0.95)
	return 0.55 + 0.5 * pm - 0.02

static func fmt(s: float) -> String:
	if s <= 0.0 or s > 9000.0:
		return "—"
	return "%d:%05.2f" % [int(s) / 60, fmod(s, 60.0)] if s >= 60 else "%.2f" % s

## Lugares (1 = el mejor) de una lista de tiempos; los descalificados (<= 0) al final
static func lugares(tiempos: Array) -> Array:
	var idx := range(tiempos.size())
	idx.sort_custom(func(a, b):
		var ta: float = tiempos[a] if tiempos[a] > 0.0 else 1e9
		var tb: float = tiempos[b] if tiempos[b] > 0.0 else 1e9
		return ta < tb)
	var r := []
	r.resize(tiempos.size())
	for k in idx.size():
		r[idx[k]] = k + 1
	return r
