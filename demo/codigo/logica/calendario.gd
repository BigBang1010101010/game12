extends RefCounted
class_name Calendario
## El año en días: el día 0 es el lunes de la semana 1. 7 días por semana.

static func semana(d: int) -> int:
	return d / 7 + 1

static func dow(d: int) -> int:
	return d % 7

static func fin_de_semana(d: int) -> bool:
	return dow(d) >= 5

static func tipo_semana(sem: int) -> Dictionary:
	for s in Datos.de("anio").semanas:
		if sem >= int(s.de) and sem <= int(s.a):
			return s
	return {"tipo": "fin", "semestre": ""}

static func tipo(d: int) -> String:
	return tipo_semana(semana(d)).tipo

static func semestre(d: int) -> String:
	return tipo_semana(semana(d)).semestre

static func hay_clases(d: int) -> bool:
	return tipo(d) == "clases" and not fin_de_semana(d)

static func ultimo_dia() -> int:
	var s: Array = Datos.de("anio").semanas
	return int(s[-1].a) * 7 - 1

static func mes(d: int) -> String:
	var m := "septiembre"
	for x in Datos.de("anio").meses:
		if semana(d) >= int(x[0]):
			m = x[1]
	return m

static func frio(d: int) -> bool:
	var r: Array = Datos.de("anio").invierno_frio
	return semana(d) >= int(r[0]) and semana(d) <= int(r[1])

## Como se ve el campus ese dia: {nieve, follaje, verde, hojarasca}, de 0 a 1, cambiando poco a poco
static func estacion(d: int) -> Dictionary:
	const T := {"septiembre": [0.0, 1.0, 0.45, 0.25], "octubre": [0.0, 1.0, 0.0, 0.8], "noviembre": [0.0, 0.42, 0.0, 1.0], "diciembre": [0.85, 0.03, 0.0, 0.3], "enero": [1.0, 0.0, 0.0, 0.0],
		"febrero": [1.0, 0.0, 0.0, 0.0], "marzo": [0.45, 0.02, 0.2, 0.1], "abril": [0.0, 0.6, 0.85, 0.0], "mayo": [0.0, 1.0, 1.0, 0.0]}
	var a: Array = T.get(mes(d), T.octubre)
	var b: Array = T.get(mes(mini(d + 14, ultimo_dia())), a)
	# en las ultimas dos semanas del mes ya se nota el que sigue
	var k := 0.0
	while k < 14.0 and mes(mini(d + 14 - int(k), ultimo_dia())) != mes(d):
		k += 1.0
	var t := k / 14.0 * 0.6
	var o := []
	for i in 4:
		o.append(lerpf(a[i], b[i], t))
	return {"nieve": o[0], "follaje": o[1], "verde": o[2], "hojarasca": o[3]}

static func nombre(d: int) -> String:
	return "%s, semana %d (%s)" % [Datos.de("anio").dias[dow(d)].capitalize(), semana(d), mes(d)]
