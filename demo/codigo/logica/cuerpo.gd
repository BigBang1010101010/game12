extends RefCounted
class_name Cuerpo
## Energía, salud, estrés, hambre y sueño. Todo vive en v.cuerpo.
##   energia   0..maximo (sube con la resistencia)
##   salud     0..100 (baja con desvelos, estimulantes, hambre y frío; si baja mucho, enfermas)
##   estres    0..100 (sube con pendientes, exámenes, deudas y conflictos; si sube mucho, crisis)
##   hambre    0..100 (0 = acabas de comer)
##   deuda     horas de sueño que debes

static func c() -> Dictionary:
	return Datos.de("anio").cuerpo

static func nuevo(v: Dictionary) -> void:
	v.cuerpo = {"energia": maximo(v), "salud": float(c().salud_inicial), "estres": float(c().estres_inicial), "hambre": 20.0, "deuda": 0.0, "cafes": 0, "bebidas": 0, "enfermo": 0, "crisis": 0, "sin_comer": 0}

static func hab(v: Dictionary, h: String) -> float:
	return Datos.n(v, "hab." + h)

static func maximo(v: Dictionary) -> float:
	var m := float(c().energia_base) + float(c().energia_por_resistencia) * hab(v, "resistencia")
	if int(Datos.n(v, "cuerpo.enfermo")) > 0:
		m *= 0.6
	return m

static func get_(v: Dictionary, k: String) -> float:
	return Datos.n(v, "cuerpo." + k)

static func cambia(v: Dictionary, k: String, d: float) -> void:
	var tope := maximo(v) if k == "energia" else 100.0
	Datos.suma(v, "cuerpo." + k, d, 0.0, tope)

## Lo que algo te cuesta según qué tan bueno eres: un experto gasta la mitad
static func factor(v: Dictionary, h: String) -> float:
	if h == "":
		return 1.0
	return clampf(1.35 - 0.07 * hab(v, h), 0.55, 1.35)

## Qué tan bien rindes ahora: energía, estrés, hambre y sueño atrasado
static func rinde(v: Dictionary) -> float:
	var r := clampf(get_(v, "energia") / 55.0, 0.25, 1.0)
	r *= 1.0 - clampf((get_(v, "estres") - 55.0) / 100.0, 0.0, 0.35)
	if get_(v, "hambre") > float(c().hambre_castigo):
		r *= 0.8
	r *= 1.0 - clampf(get_(v, "deuda") / 40.0, 0.0, 0.3)
	if int(get_(v, "enfermo")) > 0:
		r *= 0.6
	return clampf(r, 0.15, 1.0)

## Una hora despierto haciendo algo que cuesta 'costo' de energía por hora
static func hora(v: Dictionary, costo: float, estres: float, h := "") -> void:
	var f := factor(v, h) if costo > 0 else 1.0
	if get_(v, "hambre") > float(c().hambre_castigo):
		f *= 1.25
	cambia(v, "energia", -costo * f)
	cambia(v, "estres", estres)
	cambia(v, "hambre", float(c().hambre_por_hora))
	if get_(v, "energia") <= 0.0 and costo > 0:
		cambia(v, "salud", -1.5)
		cambia(v, "estres", 1.5)

static func comer(v: Dictionary, bien := true) -> void:
	v.cuerpo.hambre = 0.0
	v.cuerpo.sin_comer = 0
	cambia(v, "energia", 6.0)
	cambia(v, "salud", 0.4 if bien else -0.2)

static func estimulante(v: Dictionary, cual: String) -> void:
	var e: Dictionary = c()[cual]
	cambia(v, "energia", float(e.energia))
	cambia(v, "salud", float(e.salud))
	cambia(v, "estres", float(e.estres))
	v.cuerpo[cual + "s"] = int(v.cuerpo.get(cual + "s", 0)) + 1

## Dormir: la energía vuelve según horas y calidad; la salud cobra los desvelos
static func dormir(v: Dictionary, horas: float) -> Dictionary:
	var cal := 1.0 + int(v.cuerpo.cafes) * float(c().cafe.sueno) + int(v.cuerpo.bebidas) * float(c().bebida.sueno)
	cal -= clampf((get_(v, "estres") - 60.0) / 150.0, 0.0, 0.25)
	cal = clampf(cal, 0.3, 1.0)
	var ideal := float(c().sueno_ideal)
	cambia(v, "energia", horas * float(c().sueno_por_hora) * cal)
	var deuda := get_(v, "deuda") + (ideal - horas) if horas < ideal else get_(v, "deuda") - (horas - ideal) * 0.9
	v.cuerpo.deuda = clampf(deuda, 0.0, 30.0)
	cambia(v, "salud", (horas - 6.0) * 0.9 - get_(v, "deuda") * 0.04 + 0.6)
	cambia(v, "estres", -horas * 0.8 * cal)
	cambia(v, "hambre", 15.0)
	v.cuerpo.cafes = 0
	v.cuerpo.bebidas = 0
	return {"calidad": cal}

## Una vez al día: enfermedad y crisis
static func fin_del_dia(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Array:
	var notas := []
	if int(get_(v, "enfermo")) > 0:
		v.cuerpo.enfermo = int(v.cuerpo.enfermo) - 1
		cambia(v, "salud", 9.0)
		if int(v.cuerpo.enfermo) == 0:
			v.cuerpo.inmune = d + 10
			notas.append(["salud", "Ya te sientes mejor."])
	elif d >= int(v.cuerpo.get("inmune", 0)):
		var p := float(c().enfermo_base)
		p += clampf((50.0 - get_(v, "salud")) / 400.0, 0.0, 0.12)
		p += clampf(get_(v, "deuda") / 400.0, 0.0, 0.05)
		if Calendario.frio(d) and Datos.n(v, "flag.abrigo") < 1:
			p += 0.04
		p += Datos.n(v, "contagio") * 0.05
		if get_(v, "salud") < float(c().enfermo_salud) or rng.randf() < p:
			v.cuerpo.enfermo = rng.randi_range(2, 4)
			notas.append(["salud", "Te enfermaste. Vas a estar %d días a medio gas." % v.cuerpo.enfermo])
	v.contagio = maxf(0.0, Datos.n(v, "contagio") - 0.2)
	if int(get_(v, "crisis")) > 0:
		v.cuerpo.crisis = int(v.cuerpo.crisis) - 1
	elif get_(v, "estres") >= float(c().crisis_estres):
		v.cuerpo.crisis = 2
		notas.append(["estres", "No puedes más. El estrés te tumba: dos días en que nada rinde."])
	return notas
