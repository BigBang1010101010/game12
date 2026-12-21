extends RefCounted
class_name Ventaja
## Puntos de privilegio y economía familiar. Todos los números del sistema viven aquí.

const MAXIMO := 20
const MODOS := {"facil": 16, "medio": 10, "dificil": 0}
## Modo realista: campana con centro 10 y ancho 3.5; casi nadie queda en 0 o en 20
const MEDIA := 10.0
const DESVIACION := 3.5
## En la vida real la ventaja y el dinero van algo juntos; en realista se nota un poco
const EMPUJE_ECONOMIA := {"baja": 0, "media": 1, "alta": 3}

const TEXTO_ECONOMIA := {
	"baja": "Economía baja: Harvard te cubre todo, pero igual debes trabajar unas 10 a 12 horas por semana, y en casa cuentan contigo.",
	"media": "Economía media: no pagas colegiatura, pero hay gastos y debes trabajar unas 10 a 12 horas por semana.",
	"alta": "Economía alta: tu familia paga. Tu tiempo es tuyo."}

static func economia(modo: String, madre: Dictionary, padre: Dictionary) -> String:
	if modo != "padres":
		return modo
	var s := int(madre.get("ingreso", 1)) + int(padre.get("ingreso", 1))
	return "baja" if s <= 3 else ("media" if s <= 5 else "alta")

static func puntos_iniciales(modo: String, modo_eco: String, madre: Dictionary, padre: Dictionary) -> int:
	if MODOS.has(modo):
		return MODOS[modo]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var x: float = rng.randfn(MEDIA, DESVIACION) + float(EMPUJE_ECONOMIA[economia(modo_eco, madre, padre)])
	return clampi(roundi(x), 0, MAXIMO)

## Qué porcentaje de las vidas del modo realista queda por debajo de estos puntos
static func percentil(p: int) -> int:
	var z := (float(p) - MEDIA) / DESVIACION
	return clampi(roundi(100.0 / (1.0 + exp(-1.702 * z))), 1, 99)
