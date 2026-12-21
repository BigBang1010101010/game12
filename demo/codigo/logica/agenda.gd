extends RefCounted
class_name Agenda
## La semana tipo:
##   fijos: compromisos que se repiten (clases, turnos, entrenamientos, reuniones)
##          {id, tipo, ref, nombre, dias:[0..6], ini, fin, desde_semana, hasta_semana}
##   plan:  qué haces en tu tiempo libre por día y bloque (manana/tarde/noche) -> "tipo:ref"
##   dormir: hora de dormir por día (21 a 27; 25 = 1 de la mañana)

static func nueva(v: Dictionary) -> void:
	v.agenda = {"fijos": [], "plan": {}, "dormir": {}}
	for i in 7:
		v.agenda.plan[str(i)] = {"manana": "descanso", "tarde": "descanso", "noche": "social:grupo"}
		v.agenda.dormir[str(i)] = 23.5 if i < 5 else 25.0

static func agrega_fijo(v: Dictionary, f: Dictionary) -> void:
	quita_fijo(v, f.id)
	# los JSON traen números como float; los días se comparan como enteros
	f.dias = (f.dias as Array).map(func(x): return int(x))
	f.ini = int(f.ini)
	f.fin = int(f.fin)
	v.agenda.fijos.append(f)

static func quita_fijo(v: Dictionary, id: String) -> void:
	v.agenda.fijos = v.agenda.fijos.filter(func(x): return x.id != id)

static func fijos_de(v: Dictionary, tipo: String) -> Array:
	return v.agenda.fijos.filter(func(x): return x.tipo == tipo)

static func activo(f: Dictionary, d: int) -> bool:
	var sem := Calendario.semana(d)
	if sem < int(f.get("desde_semana", 1)) or sem > int(f.get("hasta_semana", 999)):
		return false
	if f.tipo == "clase" and not Calendario.hay_clases(d):
		return false
	if f.tipo in ["turno", "entreno", "club"] and Calendario.tipo(d) in ["invierno"] and not f.get("invierno", false):
		return false
	return Calendario.dow(d) in (f.dias as Array).map(func(x): return int(x))

## El compromiso fijo que ocupa la hora h del día d, o {}
static func fijo_en(v: Dictionary, d: int, h: int) -> Dictionary:
	for f in v.agenda.fijos:
		if activo(f, d) and h >= int(f.ini) and h < int(f.fin):
			return f
	return {}

static func bloque_de(h: int) -> String:
	var b: Dictionary = Datos.de("anio").bloques
	for k in b:
		if h >= int(b[k][0]) and h < int(b[k][1]):
			return k
	return ""

static func plan_en(v: Dictionary, d: int, h: int) -> String:
	var b := bloque_de(h)
	if b == "":
		return "libre"
	return str(v.agenda.plan[str(Calendario.dow(d))].get(b, "descanso"))

static func despertar(v: Dictionary, d: int) -> int:
	var h := 8 if Calendario.fin_de_semana(d) else 7
	for f in v.agenda.fijos:
		if activo(f, d) and int(f.ini) < h:
			h = int(f.ini) - 1
	return maxi(h, 4)

static func hora_dormir(v: Dictionary, d: int) -> float:
	return float(v.agenda.dormir.get(str(Calendario.dow(d)), 23.5))

## Choques entre compromisos fijos en la misma hora
static func conflictos(v: Dictionary) -> Array:
	var r := []
	var fs: Array = v.agenda.fijos
	for i in fs.size():
		for j in range(i + 1, fs.size()):
			var a: Dictionary = fs[i]
			var b: Dictionary = fs[j]
			var dias := (a.dias as Array).filter(func(x): return x in b.dias)
			if not dias.is_empty() and int(a.ini) < int(b.fin) and int(b.ini) < int(a.fin):
				r.append([a.nombre, b.nombre])
	return r
