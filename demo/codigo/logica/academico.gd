extends RefCounted
class_name Academico
## Cursos, tareas con fecha, asistencia, horas de oficina, exámenes y calificaciones.
## Estado: v.cursos[id] = {nombre, area, dif, semestre, dominio, horas_clase, asistidas,
##   oficina, tareas:[{id, nombre, dia, horas, hecho, nota, extension}], examenes:{parcial:{dia,nota}, final:{...}}, nota}
## v.academico = {semestres: {otono: {gpa, cursos}}, gpa, advertencias, casa, bloque}

const INICIO := {"otono": 1, "primavera": 20}
const FINALES := {"otono": 14, "primavera": 34}
## Horas reales de trabajo por cada hora nominal de tarea (balance)
const CARGA := 1.4

static func cat() -> Dictionary:
	return Datos.de("cursos")

static func semana_abs(sem: String, rel: int) -> int:
	var w := int(INICIO[sem]) + rel - 1
	if sem == "primavera" and rel >= 8:
		pass
	return w

static func ofertas(sem: String) -> Array:
	var r := []
	for id in cat().cursos:
		if sem in cat().cursos[id].semestres:
			r.append(id)
	return r

static func actuales(v: Dictionary, sem: String) -> Array:
	var r := []
	for id in v.get("cursos", {}):
		if v.cursos[id].semestre == sem:
			r.append(id)
	return r

static func ya_tomo(v: Dictionary, id: String) -> bool:
	return v.get("cursos", {}).has(id)

static func choca(a_id: String, b_id: String) -> bool:
	var a: Dictionary = cat().cursos[a_id]
	var b: Dictionary = cat().cursos[b_id]
	var dias := (a.dias as Array).filter(func(x): return x in b.dias)
	return not dias.is_empty() and int(a.ini) < int(b.fin) and int(b.ini) < int(a.fin)

## Qué cursos se pueden elegir y por qué no otros (choques de horario, ya cursado)
static func valida(v: Dictionary, sem: String, ids: Array) -> Array:
	var errores := []
	if ids.size() != int(cat().por_semestre):
		errores.append("Debes tomar %d cursos." % cat().por_semestre)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = cat().cursos[ids[i]]
			var b: Dictionary = cat().cursos[ids[j]]
			var dias := (a.dias as Array).filter(func(x): return x in b.dias)
			if not dias.is_empty() and int(a.ini) < int(b.fin) and int(b.ini) < int(a.fin):
				errores.append("%s y %s chocan de horario." % [a.nombre.split(":")[0], b.nombre.split(":")[0]])
	if sem == "primavera" and not ya_tomo(v, cat().obligatorio) and not cat().obligatorio in ids:
		errores.append("Expos 20 es obligatorio en primer año: si no lo tomaste en otoño, va ahora.")
	return errores

static func inscribir(v: Dictionary, sem: String, ids: Array) -> void:
	if not v.has("cursos"):
		v.cursos = {}
	var ultima := int(FINALES[sem])
	for id in ids:
		var c: Dictionary = cat().cursos[id]
		var tareas := []
		var k := 0
		for t in c.tareas:
			var semanas: Array = []
			if t.semanas is String:
				for rel in range(2, (13 if sem == "otono" else 14) + 1):
					if not (sem == "primavera" and rel == 8):
						semanas.append(rel)
			else:
				semanas = t.semanas
			for rel in semanas:
				var w := semana_abs(sem, int(rel))
				tareas.append({"id": "%s_%d" % [id, k], "nombre": "%s %s" % [t.tipo.capitalize(), c.nombre.split(":")[0]], "dia": (w - 1) * 7 + int(t.dia), "horas": float(t.horas) * CARGA, "hecho": 0.0, "nota": -1.0, "extension": 0})
				k += 1
		var ex := {}
		var primero := int((c.dias as Array).min())
		if c.examenes in ["parcial", "ambos"]:
			ex.parcial = {"dia": (int(Datos.de("anio").parciales[sem]) - 1) * 7 + primero, "nota": -1.0}
		if c.examenes in ["final", "ambos"]:
			ex.final = {"dia": (ultima - 1) * 7 + (ids.find(id) % 4), "nota": -1.0}
		v.cursos[id] = {"nombre": c.nombre, "area": c.area, "dif": int(c.dif), "semestre": sem, "dominio": 0.0, "horas_clase": 0.0, "asistidas": 0.0, "oficina": 0.0, "tareas": tareas, "examenes": ex, "nota": -1.0}
		Agenda.agrega_fijo(v, {"id": "clase_" + id, "tipo": "clase", "ref": id, "nombre": c.nombre.split(":")[0], "dias": c.dias, "ini": int(c.ini), "fin": int(c.fin), "desde_semana": int(INICIO[sem]), "hasta_semana": ultima - 2 if sem == "otono" else ultima - 2})

## Lo que se "debería" dominar a esta altura del semestre (para calificar exámenes)
static func esperado(sem: String, d: int) -> float:
	var ini := int(INICIO[sem])
	var fin := int(FINALES[sem]) - 1
	return clampf(100.0 * float(Calendario.semana(d) - ini + 1) / float(fin - ini + 1), 10.0, 100.0)

static func hab(v: Dictionary, area: String) -> float:
	return Datos.n(v, "hab." + area)

## Una hora en clase
static func clase(v: Dictionary, d: int, id: String, presente: bool, rinde: float) -> void:
	var c: Dictionary = v.cursos[id]
	c.horas_clase += 1.0
	if presente:
		c.asistidas += 1.0
		c.dominio = minf(100.0, c.dominio + 0.6 * rinde * (0.8 + 0.04 * hab(v, c.area)) / (0.7 + 0.15 * c.dif))
		Datos.suma(v, "hab." + str(c.area), 0.004 * rinde, 0.0, 10.0)

## Una hora de estudio: primero avanza la tarea más próxima, y siempre algo de dominio
static func estudiar(v: Dictionary, d: int, id: String, rinde: float, grupo := false) -> String:
	if not v.get("cursos", {}).has(id):
		return ""
	var c: Dictionary = v.cursos[id]
	var ef: float = rinde * (0.75 + 0.06 * hab(v, c.area)) * (1.2 if grupo else 1.0) / (0.7 + 0.15 * c.dif)
	var t := proxima(v, d, id)
	if not t.is_empty():
		t.hecho = minf(float(t.horas), float(t.hecho) + ef)
		c.dominio = minf(100.0, c.dominio + 0.45 * ef)
	else:
		c.dominio = minf(100.0, c.dominio + 1.0 * ef)
	Datos.suma(v, "hab." + str(c.area), 0.02 * rinde, 0.0, 10.0)
	return ""

static func oficina(v: Dictionary, d: int, id: String, rinde: float) -> void:
	if not v.get("cursos", {}).has(id):
		return
	var c: Dictionary = v.cursos[id]
	c.oficina += 1.0
	c.dominio = minf(100.0, c.dominio + 3.0 * rinde)

static func proxima(v: Dictionary, d: int, id: String) -> Dictionary:
	var mejor := {}
	for t in v.cursos[id].tareas:
		if t.nota < 0 and t.dia + int(t.extension) >= d and t.hecho < t.horas:
			if mejor.is_empty() or t.dia < mejor.dia:
				mejor = t
	return mejor

## El curso que más urge estudiar (para el piloto y para "estudiar lo urgente")
static func urgente(v: Dictionary, d: int, sem: String) -> String:
	var mejor := ""
	var puntaje := -1.0
	for id in actuales(v, sem):
		var t := proxima(v, d, id)
		var p := 0.0
		if not t.is_empty():
			p = (float(t.horas) - float(t.hecho)) / maxf(1.0, float(t.dia + int(t.extension) - d) + 0.5)
		for k in v.cursos[id].examenes:
			var e: Dictionary = v.cursos[id].examenes[k]
			if e.nota < 0 and e.dia >= d and e.dia - d <= 6:
				p += (esperado(sem, d) - v.cursos[id].dominio) / 10.0 / maxf(1.0, e.dia - d)
		if p > puntaje:
			puntaje = p
			mejor = id
	return mejor

## Pedir una extensión: se da si estás enfermo o en crisis, o una vez por curso
static func extension(v: Dictionary, d: int, tarea_id: String) -> bool:
	for id in v.get("cursos", {}):
		for t in v.cursos[id].tareas:
			if t.id == tarea_id and t.extension == 0:
				var justificada := int(Datos.n(v, "cuerpo.enfermo")) > 0 or int(Datos.n(v, "cuerpo.crisis")) > 0
				if justificada or Datos.n(v, "ext_usadas." + id) < 1:
					t.extension = 3
					Datos.suma(v, "ext_usadas." + id, 1.0)
					return true
	return false

## Al final del día: tareas que vencen, exámenes, y el estrés de lo que viene
static func fin_dia(v: Dictionary, d: int, rng: RandomNumberGenerator, rinde_examen: float) -> Array:
	var notas := []
	var sem := Calendario.semestre(d)
	var presion := 0.0
	for id in v.get("cursos", {}):
		var c: Dictionary = v.cursos[id]
		for t in c.tareas:
			if t.nota < 0 and t.dia + int(t.extension) == d:
				var avance := clampf(float(t.hecho) / float(t.horas), 0.0, 1.0)
				var calidad := clampf(0.55 + c.dominio / 220.0 + hab(v, c.area) * 0.02, 0.5, 1.0)
				t.nota = clampf(30.0 + 70.0 * pow(avance, 0.8) * calidad + rng.randf_range(-4, 4), 0.0, 100.0) if avance > 0.05 else 0.0
				notas.append(["tarea", "%s: %d%s" % [t.nombre, t.nota, " (no la entregaste)" if avance <= 0.05 else ""]])
			elif t.nota < 0 and t.dia + int(t.extension) > d and t.dia + int(t.extension) - d <= 3:
				presion += (1.0 - float(t.hecho) / float(t.horas)) * 2.5
		for k in c.examenes:
			var e: Dictionary = c.examenes[k]
			if e.nota < 0 and e.dia == d:
				var razon: float = c.dominio / esperado(c.semestre, d)
				e.nota = clampf(35.0 + 60.0 * minf(razon, 1.06) * (0.75 + 0.25 * rinde_examen) + rng.randf_range(-5, 5), 0.0, 100.0)
				notas.append(["examen", "Examen %s de %s: %d" % [k, c.nombre.split(":")[0], e.nota]])
			elif e.nota < 0 and e.dia > d and e.dia - d <= 3:
				presion += 3.0
	Cuerpo.cambia(v, "estres", presion)
	# cierre del semestre
	if Calendario.semana(d) == int(FINALES.get(sem, -1)) and Calendario.dow(d) == 6:
		notas.append_array(cerrar_semestre(v, sem))
	return notas

static func letra(n: float) -> String:
	for x in [[93, "A"], [90, "A-"], [87, "B+"], [83, "B"], [80, "B-"], [77, "C+"], [73, "C"], [70, "C-"], [67, "D+"], [60, "D"]]:
		if n >= x[0]:
			return x[1]
	return "E"

static func puntos(n: float) -> float:
	for x in [[93, 4.0], [90, 3.67], [87, 3.33], [83, 3.0], [80, 2.67], [77, 2.33], [73, 2.0], [70, 1.67], [67, 1.33], [60, 1.0]]:
		if n >= x[0]:
			return x[1]
	return 0.0

static func nota_curso(c: Dictionary) -> float:
	var p: Dictionary = cat().pesos
	var tareas := 0.0
	for t in c.tareas:
		tareas += maxf(0.0, float(t.nota))
	tareas = tareas / maxf(1.0, c.tareas.size())
	var asis: float = c.asistidas / maxf(1.0, c.horas_clase)
	var part := clampf(asis * 85.0 + c.oficina * 3.0, 0.0, 100.0)
	var total := tareas * float(p.tareas) + part * float(p.participacion)
	var peso := float(p.tareas) + float(p.participacion)
	for k in ["parcial", "final"]:
		if c.examenes.has(k):
			total += maxf(0.0, float(c.examenes[k].nota)) * float(p[k])
			peso += float(p[k])
	return total / peso

static func cerrar_semestre(v: Dictionary, sem: String) -> Array:
	var notas := []
	var suma := 0.0
	var n := 0
	var reprobo := false
	for id in actuales(v, sem):
		var c: Dictionary = v.cursos[id]
		c.nota = nota_curso(c)
		suma += puntos(c.nota)
		n += 1
		reprobo = reprobo or c.nota < 60.0
		notas.append(["calificacion", "%s: %s" % [c.nombre, letra(c.nota)]])
	var gpa := suma / maxf(1.0, n)
	Datos.pon(v, "academico.semestres." + sem, {"gpa": gpa})
	var total := 0.0
	var k := 0
	for s in v.academico.semestres:
		total += float(v.academico.semestres[s].gpa)
		k += 1
	v.academico.gpa = total / k
	if gpa < 2.0 or reprobo:
		Datos.suma(v, "academico.advertencias", 1.0)
		notas.append(["academico", "Advertencia académica: promedio %.2f. Otra más y te piden tomar un año fuera." % gpa])
	elif gpa >= 3.7:
		notas.append(["academico", "Lista de honor del semestre: promedio %.2f." % gpa])
	else:
		notas.append(["academico", "Promedio del semestre: %.2f." % gpa])
	return notas

## Housing Day: el grupo de bloque (hasta 8 personas) recibe una de las 12 Houses al azar
static func housing_day(v: Dictionary, rng: RandomNumberGenerator) -> String:
	var casas: Array = cat().casas
	var casa: String = casas[rng.randi() % casas.size()]
	Datos.pon(v, "academico.casa", casa)
	return casa
