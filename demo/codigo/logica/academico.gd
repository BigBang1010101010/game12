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
	ef *= rendimiento_metodo(v, c, d, "grupo" if grupo else str(v.get("agenda", {}).get("metodo", "practicar")))
	var t := proxima(v, d, id)
	if not t.is_empty():
		t.hecho = minf(float(t.horas), float(t.hecho) + ef)
		c.dominio = minf(100.0, c.dominio + 0.45 * ef)
	else:
		c.dominio = minf(100.0, c.dominio + 1.0 * ef)
	Datos.suma(v, "hab." + str(c.area), 0.02 * rinde, 0.0, 10.0)
	return ""

## Como estudias importa tanto como cuanto. Releer cansa poco y deja poco; practicar es lo que mas
## queda; espaciar gana si dejaste pasar unos dias; y despues de dos horas seguidas de lo mismo, baja.
const METODOS := {
	"releer": ["Releer y subrayar", "Cansa poco y se olvida pronto.", 0.78, -0.35, 1.5],
	"practicar": ["Practicar sin ver la respuesta", "Cuesta más y es lo que más se queda.", 1.0, 0.0, 0.7],
	"espaciar": ["Repasar espaciado", "Rinde mucho si vuelves al curso cada dos a cinco días; amontonado, rinde menos.", 1.0, 0.0, 0.5],
	"ensenar": ["Explicárselo a alguien", "Descubres lo que no sabías. Pide energía y da amistad.", 1.12, 0.25, 0.6]}

static func rendimiento_metodo(v: Dictionary, c: Dictionary, d: int, metodo: String) -> float:
	if int(c.get("dia_est", -9)) != d:
		c.antes = int(c.get("dia_est", -9))
		c.dia_est = d
		c.h_hoy = 0
	c.h_hoy = int(c.get("h_hoy", 0)) + 1
	var k := 1.0
	if METODOS.has(metodo):
		k = METODOS[metodo][2]
		Cuerpo.cambia(v, "estres", METODOS[metodo][3])
		c.olvido = METODOS[metodo][4]
	if metodo == "espaciar":
		var hace: int = d - int(c.get("antes", -9))
		k *= 1.3 if hace >= 2 and hace <= 5 else 0.85
	if metodo == "ensenar" and v.has("social"):
		for id in Social.miembros_grupo(v):
			Social.cambia(v, d, id, 0.12)
	if c.h_hoy > 2:
		k *= pow(0.84, c.h_hoy - 2)
	return k

## Lo que no se repasa se va. Se nota despues de cuatro dias sin tocar el curso.
static func olvidar(v: Dictionary, d: int) -> void:
	for id in v.get("cursos", {}):
		var c: Dictionary = v.cursos[id]
		if float(c.nota) >= 0.0 or not c.has("dia_est"):
			continue
		if d - int(c.dia_est) > 4:
			c.dominio = maxf(0.0, c.dominio - 0.28 * float(c.get("olvido", 0.7)))

## Resultado de una sesion de practica jugada: aciertos 0..1. Una por curso y dia.
static func practica(v: Dictionary, d: int, id: String, aciertos: float, temas: Dictionary) -> float:
	var c: Dictionary = v.cursos[id]
	c.practica_dia = d
	rendimiento_metodo(v, c, d, "practicar")
	var gana: float = (1.2 + 4.3 * aciertos) * (0.8 + 0.04 * hab(v, c.area)) / (0.7 + 0.15 * c.dif)
	c.dominio = minf(100.0, c.dominio + gana)
	var t: Dictionary = c.get("temas", {})
	for k in temas:
		t[k] = clampf(float(t.get(k, 0.0)) * 0.6 + float(temas[k]) * 0.4 + 0.05, 0.0, 1.0)
	c.temas = t
	Datos.suma(v, "hab." + str(c.area), 0.03 + 0.03 * aciertos, 0.0, 10.0)
	return gana

# ------------------------------------------------------------------ el grupo y la curva

## Desde mayo de 2026 Harvard aprobo que las A sean, a lo mas, el 20% de los alumnos del curso mas
## cuatro, y que los honores internos se den por percentil promedio (APR) y no por GPA. La regla
## empieza en otono de 2027. Aqui tus companeros existen: son los mismos que ves en el salon.
static func tope_a(n: int) -> int:
	return int(floor(0.2 * n)) + 4

## Nivel de un companero en un curso, 0 a 100, alrededor del dia d
static func nota_companero(v: Dictionary, a: Dictionary, id: String, semilla_item: int, ruido := 9.0) -> float:
	var s := Vida.semilla(v)
	var fuerte: bool = Vida.CARRERAS[a.carrera][0] == cat().cursos[id].area
	var base: float = 57.0 + 40.0 * (0.42 * a.talento + 0.58 * a.empeno) + (2.5 if fuerte else -1.0)
	return clampf(base + (Vida.azar(s + int(a.i), semilla_item, hash(id) & 0xffff) - 0.5) * 2.0 * ruido, 0.0, 100.0)

static func grupo(v: Dictionary, id: String, semilla_item := 0, ruido := 5.0) -> Array:
	var sem: String = v.cursos[id].semestre
	var r := []
	for a in Vida.inscritos(v, id, sem):
		r.append(nota_companero(v, a, id, semilla_item, ruido))
	return r

## Donde quedas: {lugar, n, percentil, mediana, tope}
static func posicion(mia: float, notas: Array) -> Dictionary:
	var arriba := 0
	var iguales := 0
	for x in notas:
		if x > mia:
			arriba += 1
		elif x == mia:
			iguales += 1
	var o := notas.duplicate()
	o.sort()
	var n := notas.size() + 1
	return {"lugar": arriba + 1, "n": n, "percentil": 100.0 * float(notas.size() - arriba - 0.5 * iguales) / maxf(1.0, notas.size()), "mediana": o[o.size() / 2] if not o.is_empty() else mia, "tope": tope_a(n)}

## La letra sale de tu lugar en el grupo, con un piso: nadie aprueba sin saber lo minimo
static func curva(mia: float, notas: Array) -> Dictionary:
	var p := posicion(mia, notas)
	var f: float = float(p.lugar) / float(p.n)
	var l := "C"
	if p.lugar <= p.tope and mia >= 80.0:
		l = "A"
	else:
		for x in [[0.52, "A-"], [0.72, "B+"], [0.87, "B"], [0.94, "B-"], [0.975, "C+"]]:
			if f <= x[0]:
				l = x[1]
				break
	# el piso absoluto
	for x in [[45.0, "E"], [55.0, "D"], [62.0, "C"], [68.0, "B-"]]:
		if mia < x[0]:
			if PUNTOS[x[1]] < PUNTOS[l]:
				l = x[1]
			break
	p.letra = l
	return p

const PUNTOS := {"A": 4.0, "A-": 3.67, "B+": 3.33, "B": 3.0, "B-": 2.67, "C+": 2.33, "C": 2.0, "C-": 1.67, "D+": 1.33, "D": 1.0, "E": 0.0}

## Como vas hoy en un curso (con lo que ya se califico)
static func como_voy(v: Dictionary, id: String) -> Dictionary:
	var c: Dictionary = v.cursos[id]
	var mia := avance(c)
	if mia < 0.0:
		return {}
	var r := curva(mia, grupo(v, id, Calendario.semana(int(v.dia)) / 2))
	r.nota = mia
	return r

## Promedio ponderado de lo ya calificado, o -1 si todavia no hay nada
static func avance(c: Dictionary) -> float:
	var p: Dictionary = cat().pesos
	var t := 0.0
	var n := 0
	for x in c.tareas:
		if float(x.nota) >= 0.0:
			t += float(x.nota)
			n += 1
	if n == 0 and not c.examenes.values().any(func(e): return float(e.nota) >= 0.0):
		return -1.0
	var total := 0.0
	var peso := 0.0
	if n > 0:
		total += t / n * float(p.tareas)
		peso += float(p.tareas)
	total += clampf(c.asistidas / maxf(1.0, c.horas_clase) * 85.0 + c.oficina * 3.0, 0.0, 100.0) * float(p.participacion)
	peso += float(p.participacion)
	for k in ["parcial", "final"]:
		if c.examenes.has(k) and float(c.examenes[k].nota) >= 0.0:
			total += float(c.examenes[k].nota) * float(p[k])
			peso += float(p[k])
	return total / peso

## Percentil promedio (APR) de toda la generacion en un semestre, de mayor a menor
static func apr_generacion(v: Dictionary, sem: String) -> Array:
	var por := {}
	for id in ofertas(sem):
		var l := Vida.inscritos(v, id, sem)
		var ns := l.map(func(a): return nota_companero(v, a, id, 77 if sem == "otono" else 78, 4.0))
		for i in l.size():
			var abajo := 0
			for x in ns:
				if x < ns[i]:
					abajo += 1
			if not por.has(l[i].i):
				por[l[i].i] = []
			por[l[i].i].append(100.0 * abajo / maxf(1.0, ns.size() - 1))
	var r := []
	for i in por:
		var t := 0.0
		for x in por[i]:
			t += x
		r.append(t / por[i].size())
	r.sort()
	r.reverse()
	return r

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
				var pt := posicion(t.nota, grupo(v, id, d, 9.0))
				t.percentil = pt.percentil
				notas.append(["tarea", "%s: %d%s" % [t.nombre, t.nota, " (no la entregaste)" if avance <= 0.05 else ". La mediana fue %d" % pt.mediana]])
			elif t.nota < 0 and t.dia + int(t.extension) > d and t.dia + int(t.extension) - d <= 3:
				presion += (1.0 - float(t.hecho) / float(t.horas)) * 2.5
		for k in c.examenes:
			var e: Dictionary = c.examenes[k]
			if e.nota < 0 and e.dia == d:
				var razon: float = c.dominio / esperado(c.semestre, d)
				e.nota = clampf(35.0 + 60.0 * minf(razon, 1.06) * (0.75 + 0.25 * rinde_examen) + rng.randf_range(-5, 5) + float(e.get("jugado", 0.0)), 0.0, 100.0)
				var pe := posicion(e.nota, grupo(v, id, d, 9.0))
				e.percentil = pe.percentil
				e.mediana = pe.mediana
				notas.append(["examen", "Examen %s de %s: %d. Mediana del grupo: %d. Quedaste en el lugar %d de %d." % [k, c.nombre.split(":")[0], e.nota, pe.mediana, pe.lugar, pe.n]])
			elif e.nota < 0 and e.dia > d and e.dia - d <= 3:
				presion += 3.0
	Cuerpo.cambia(v, "estres", presion)
	olvidar(v, d)
	# cierre del semestre
	if Calendario.semana(d) == int(FINALES.get(sem, -1)) and Calendario.dow(d) == 6:
		notas.append_array(cerrar_semestre(v, sem))
	return notas

## Letra de un curso ya cerrado
static func letra_de(c: Dictionary) -> String:
	return str(c.get("letra", ""))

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
	var perc := 0.0
	var n := 0
	var reprobo := false
	for id in actuales(v, sem):
		var c: Dictionary = v.cursos[id]
		c.nota = nota_curso(c)
		var r := curva(c.nota, grupo(v, id, 77 if sem == "otono" else 78, 4.0))
		c.letra = r.letra
		c.percentil = r.percentil
		c.lugar = r.lugar
		c.n = r.n
		c.tope = r.tope
		suma += PUNTOS[r.letra]
		perc += r.percentil
		n += 1
		reprobo = reprobo or r.letra == "E"
		notas.append(["calificacion", "%s: %s. Lugar %d de %d; hubo cupo para %d A." % [c.nombre, r.letra, r.lugar, r.n, r.tope]])
	var gpa := suma / maxf(1.0, n)
	var apr := perc / maxf(1.0, n)
	var gen := apr_generacion(v, sem)
	var lugar := 1 + gen.filter(func(x): return x > apr).size()
	Datos.pon(v, "academico.semestres." + sem, {"gpa": gpa, "apr": apr, "lugar": lugar, "n": gen.size() + 1})
	var total := 0.0
	var tapr := 0.0
	var k := 0
	for s in v.academico.semestres:
		total += float(v.academico.semestres[s].gpa)
		tapr += float(v.academico.semestres[s].get("apr", 50.0))
		k += 1
	v.academico.gpa = total / k
	v.academico.apr = tapr / k
	var f := float(lugar) / float(gen.size() + 1)
	notas.append(["academico", "Percentil promedio: %.0f. Lugar %d de %d en tu generación." % [apr, lugar, gen.size() + 1]])
	if gpa < 2.0 or reprobo:
		Datos.suma(v, "academico.advertencias", 1.0)
		notas.append(["academico", "Advertencia académica: promedio %.2f. Otra más y te piden tomar un año fuera." % gpa])
	elif f <= 0.05:
		v.academico.honor = "John Harvard Scholar"
		notas.append(["academico", "John Harvard Scholar: estás en el 5%% más alto de tu generación. Promedio %.2f." % gpa])
	elif f <= 0.10:
		v.academico.honor = "Harvard College Scholar"
		notas.append(["academico", "Harvard College Scholar: estás en el siguiente 5%% de tu generación. Promedio %.2f." % gpa])
	else:
		notas.append(["academico", "Promedio del semestre: %.2f." % gpa])
	return notas

## Housing Day: el grupo de bloque (hasta 8 personas) recibe una de las 12 Houses al azar
static func housing_day(v: Dictionary, rng: RandomNumberGenerator) -> String:
	var casas: Array = cat().casas
	var casa: String = casas[rng.randi() % casas.size()]
	Datos.pon(v, "academico.casa", casa)
	return casa
