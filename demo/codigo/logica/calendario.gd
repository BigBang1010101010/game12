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

static func nombre(d: int) -> String:
	return "%s, semana %d (%s)" % [Datos.de("anio").dias[dow(d)].capitalize(), semana(d), mes(d)]
