extends RefCounted
class_name Anio
## El primer año completo: arranque, avance día por día, vacaciones de invierno,
## inscripción de primavera y las políticas del piloto automático (para las pruebas).

## opts: historia, economia, privilegio (puntos), privilegio_modo, reparto {hab: n}, grupo,
##       atraccion, genero, intereses, cursos (otoño), pais
static func nuevo(v: Dictionary, opts: Dictionary) -> void:
	v.version = 2
	v.semilla = int(opts.get("semilla", randi() % 900000 + 1))
	v.historia = opts.get("historia", "cohetes")
	v.genero = opts.get("genero", "m")
	v.pais = opts.get("pais", "mexico")
	v.hab = {}
	for h in ["ciencias", "humanidades", "lenguaje", "social", "resistencia", "natacion", "remo", "atletismo"]:
		v.hab[h] = float(opts.get("reparto", {}).get(h, 0))
	# lo que ya traes de casa
	var fam: Dictionary = opts.get("familia", {})
	v.familia = fam
	for q in [["madres", "madre"], ["padres", "padre"]]:
		var x: Dictionary = Datos.de("herencias")[q[0]].get(str(fam.get(q[1], "")), {})
		if not x.is_empty():
			v.hab[x.hab] = minf(10.0, v.hab[x.hab] + 0.8)
	var usados := 0
	for k in opts.get("reparto", {}):
		usados += int(opts.reparto[k])
	v.privilegio = {"puntos": int(opts.get("privilegio", 10)), "modo": opts.get("privilegio_modo", "realista"), "guardados": maxi(0, int(opts.get("privilegio", 10)) - usados)}
	Cuerpo.nuevo(v)
	Agenda.nueva(v)
	Economia.nueva(v, opts.get("economia", "media"))
	Social.nueva(v, opts.get("grupo", "camila"), opts.get("atraccion", "ambos"), opts.get("intereses", ["ciencias", "lectura"]), opts.get("genero", "m"))
	Clubes.nuevo(v)
	v.deportes = {}
	v.academico = {"semestres": {}, "gpa": 0.0, "advertencias": 0}
	v.cursos = {}
	v.dia = 0
	v.log = []
	v.mensajes = []
	v.flag = {}
	if opts.has("cursos"):
		Academico.inscribir(v, "otono", opts.cursos)
		Economia.mover(v, 0, -float(Economia.cfg().gastos.libros_por_curso) * opts.cursos.size(), "libros")

static func terminado(v: Dictionary) -> bool:
	return int(v.dia) > Calendario.ultimo_dia() or Datos.n(v, "flag.fin") > 0 or Datos.n(v, "academico.advertencias") >= 2

## Avanza un día. Lo que devuelve: {log, decisiones, d}
static func dia(v: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var d := int(v.dia)
	var r: Dictionary
	var hoy: Dictionary = v.get("hoy", {})
	if int(hoy.get("d", -1)) == d:
		# el dia ya iba empezado con el reloj: se terminan las horas que faltan con la agenda
		while not hoy.fin:
			Dia.hora(v, hoy, rng)
		r = Dia.cerrar(v, hoy, rng)
	else:
		r = Dia.simular(v, d, rng)
	v.erase("hoy")
	r.d = d
	v.dia = d + 1
	return r

static func necesita_inscripcion(v: Dictionary) -> bool:
	return Calendario.semana(int(v.dia)) == 20 and Academico.actuales(v, "primavera").is_empty()

static func inscribir_primavera(v: Dictionary, ids: Array) -> String:
	if Datos.n(v, "flag.bloqueo") > 0:
		return "Tu inscripción está bloqueada: paga el préstamo de emergencia primero."
	var e := Academico.valida(v, "primavera", ids)
	if not e.is_empty():
		return e[0]
	Academico.inscribir(v, "primavera", ids)
	Economia.mover(v, int(v.dia), -float(Economia.cfg().gastos.libros_por_curso) * ids.size(), "libros")
	return ""

## Vacaciones de invierno según lo que elegiste
static func invierno(v: Dictionary, d: int, modo: String, rng: RandomNumberGenerator) -> String:
	v.invierno = modo
	match modo:
		"casa":
			var vuelo := float(Economia.cfg().vuelos.get(v.get("pais", "otro"), Economia.cfg().vuelos.otro))
			Economia.mover(v, d, -vuelo, "vuelo a casa")
			return "Vuelo a casa: $%d." % vuelo
		"trabajo":
			return "Te quedas a trabajar: hay turnos de sobra en enero."
		"curso":
			return "Te quedas a un curso corto de enero."
	return ""

static func dia_invierno(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Dictionary:
	var log := []
	match str(v.get("invierno", "casa")):
		"casa":
			Cuerpo.cambia(v, "estres", -3.0)
			Cuerpo.cambia(v, "salud", 0.8)
			Datos.suma(v, "flag.familia", 0.1)
		"trabajo":
			if not Calendario.fin_de_semana(d):
				Economia.mover(v, d, 17.0 * 6.0, "turnos de invierno")
				Cuerpo.hora(v, 30.0, 1.0)
			Cuerpo.cambia(v, "estres", 0.5)
			if Calendario.dow(d) == 6 and rng.randf() < 0.5:
				log.append(["soledad", "El campus está vacío. Se siente lejos todo."])
		"curso":
			if not Calendario.fin_de_semana(d):
				for h in ["ciencias", "humanidades", "lenguaje"]:
					Datos.suma(v, "hab." + h, 0.02, 0.0, 10.0)
			Cuerpo.cambia(v, "estres", -1.0)
	Cuerpo.dormir(v, 8.5)
	Cuerpo.comer(v)
	for l in log:
		Registro.nota(v, d, l[0], l[1])
	return {"log": log, "decisiones": Eventos.del_dia(v, d, rng)}

## ---------------------------------------------------------------- piloto automático
## Políticas para probar el año sin pantalla: cómo reparte su tiempo cada tipo de estudiante.

static func politica(v: Dictionary, nombre: String, rng: RandomNumberGenerator) -> void:
	var p: Dictionary = v.agenda.plan
	var dormir: Dictionary = v.agenda.dormir
	v.agenda.cafe = {}
	for i in 7:
		var k := str(i)
		match nombre:
			"estudioso":
				p[k] = {"manana": "estudiar:urgente", "tarde": "estudiar:urgente", "noche": "estudiar:urgente" if i < 5 else "social:grupo"}
				dormir[k] = 24.5
				v.agenda.cafe[k] = 2
			"fiestero":
				p[k] = {"manana": "estudiar:urgente" if i < 5 else "descanso", "tarde": "social:grupo" if i % 2 == 0 else "estudiar:urgente", "noche": "social:grupo" if i % 2 == 0 else "telefono"}
				dormir[k] = 25.5 if i >= 4 else 24.5
			"trabajador":
				p[k] = {"manana": "estudiar:urgente", "tarde": "estudiar:urgente", "noche": "estudiar:urgente" if i % 2 == 0 else "social:grupo"}
				dormir[k] = 24.0
				v.agenda.cafe[k] = 1
			"romantico":
				p[k] = {"manana": "estudiar:urgente", "tarde": "estudiar:urgente", "noche": "social:grupo"}
				dormir[k] = 24.0
			_:
				p[k] = {"manana": "estudiar:urgente" if i < 6 else "descanso", "tarde": "estudiar:urgente" if i % 3 != 2 else "gimnasio", "noche": "estudiar:urgente" if i in [0, 2, 3] else ("social:grupo" if i != 6 else "explorar")}
				dormir[k] = 23.5 if i < 5 else 24.5
	if nombre in ["trabajador", "equilibrado"] and Economia.cuota(v) > 0:
		Economia.tomar_empleo(v, "biblioteca")
		if nombre == "trabajador":
			Economia.tomar_empleo(v, "comedor")
	if nombre != "fiestero":
		Clubes.empezar_comp(v, "crimson" if nombre != "estudioso" else "signet")
		for i in [1, 4]:
			p[str(i)].noche = "comp"
	for b in Economia.cfg().becas:
		Economia.solicitar_beca(v, b.id)
	ajustar_sueno(v)

## El piloto se duerme antes cuando al día siguiente madruga (entreno de remo a las 6, por ejemplo)
static func ajustar_sueno(v: Dictionary) -> void:
	var lunes := int(v.get("dia", 0)) - Calendario.dow(int(v.get("dia", 0)))
	for i in 7:
		var desp := Agenda.despertar(v, lunes + i + 1)
		var k := str(i)
		v.agenda.dormir[k] = minf(float(v.agenda.dormir.get(k, 23.5)), float(desp) + 24.0 - 7.5)

## Decide como lo haría la política (para pruebas); casi siempre la opción 'auto'
static func elegir(v: Dictionary, dec: Dictionary, nombre: String, rng: RandomNumberGenerator) -> int:
	if dec.id.begins_with("punch_"):
		return rng.randi() % dec.opciones.size()
	if dec.id.begins_with("chispa_") and nombre in ["romantico", "fiestero"]:
		return 0
	if dec.id.begins_with("chispa_"):
		return 1 if rng.randf() < 0.5 else 0
	if dec.id == "vuelo":
		return 1 if Economia.clase(v) == "baja" else 0
	return int(dec.auto)

## Cursos sugeridos por la concentración, sin choques, completando con lo que quepa
static func elegir_cursos(v: Dictionary, sem: String) -> Array:
	var lista := []
	var cand: Array = Academico.cat().concentraciones[v.get("historia", "cohetes")].sugeridos.duplicate()
	cand.append_array(Academico.ofertas(sem))
	if sem == "primavera" and not Academico.ya_tomo(v, "expos20"):
		cand.push_front("expos20")
	for x in cand:
		if lista.size() >= 4:
			break
		if x in lista or Academico.ya_tomo(v, x) or not x in Academico.ofertas(sem):
			continue
		if lista.any(func(y): return Academico.choca(x, y)):
			continue
		lista.append(x)
	return lista

## Año completo sin pantalla. Devuelve un resumen para las pruebas.
static func simular(opts: Dictionary, nombre: String, semilla: int) -> Dictionary:
	var v := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	opts.semilla = semilla
	nuevo(v, opts)
	politica(v, nombre, rng)
	var stats := {"enfermo": 0, "crisis": 0, "estres_max": 0.0, "salud_min": 100.0, "decisiones": 0, "despidos": 0, "romance": 0, "rupturas": 0, "competencias": 0}
	var corazon := 0
	while not terminado(v):
		if necesita_inscripcion(v):
			var lista := elegir_cursos(v, "primavera")
			if Datos.n(v, "flag.bloqueo") > 0:
				Economia.pagar_emergencia(v, int(v.dia))
			var err := inscribir_primavera(v, lista)
			if err != "":
				stats["inscripcion"] = err
				Academico.inscribir(v, "primavera", lista)
		# en la semana 2, el piloto se inscribe a deportes si su política lo pide
		if int(v.dia) == 7 and nombre in ["equilibrado", "romantico"]:
			var dep: String = ["natacion", "remo", "atletismo"][semilla % 3]
			Equipos.via(v, dep, "realista", rng)
			var ev: String = Equipos.pruebas(dep)[semilla % Equipos.pruebas(dep).size()]
			var t := Equipos.prueba_simulada(v, dep, ev, rng)
			Equipos.asignar(v, dep, Equipos.equipo_por_tiempo(dep, ev, t, v.genero), t, ev)
			ajustar_sueno(v)
		var r := dia(v, rng)
		for dec in r.decisiones:
			var i := elegir(v, dec, nombre, rng)
			Eventos.resolver(v, r.d, dec, i, rng)
			stats.decisiones += 1
			if Datos.get_dict(v, "flag").has("compite"):
				var dep: String = v.flag.compite
				var def: Dictionary = {}
				for c in Equipos.cfg()[dep].calendario:
					if c.nombre == str(v.flag.compite_nombre):
						def = c
				if not def.is_empty():
					var res := Equipos.competir_simulado(v, r.d, dep, def, rng)
					stats.carreras = int(stats.get("carreras", 0)) + res.mias.size()
				v.flag.erase("compite")
				stats.competencias += 1
		# el romántico invita a salir a quien le interesa
		if nombre == "romantico":
			for id in v.social.gente:
				var x: Dictionary = v.social.gente[id]
				if x.estado == "interes" and x.rom >= 20:
					Social.invitar(v, r.d, id, rng)
				if x.estado in ["saliendo", "pareja"]:
					v.agenda.plan["4"].noche = "cita:" + id
					v.agenda.plan["5"].noche = "cita:" + id
		var cu: Dictionary = v.cuerpo
		if int(cu.enfermo) > 0:
			stats.enfermo += 1
		if int(cu.crisis) > 0:
			stats.crisis += 1
		stats.estres_max = maxf(stats.estres_max, float(cu.estres))
		stats.salud_min = minf(stats.salud_min, float(cu.salud))
		if int(Datos.n(v, "flag.corazon_roto")) > corazon:
			corazon = int(Datos.n(v, "flag.corazon_roto"))
			stats.rupturas += 1
		for k in [cu.energia, cu.salud, cu.estres, cu.hambre, v.eco.dinero]:
			if is_nan(float(k)) or is_inf(float(k)):
				stats["error"] = "número inválido el día %d" % r.d
				return stats
	stats.gpa = Datos.n(v, "academico.gpa")
	stats.gpa_otono = Datos.n(v, "academico.semestres.otono.gpa")
	stats.gpa_prim = Datos.n(v, "academico.semestres.primavera.gpa")
	stats.dinero = Datos.n(v, "eco.dinero")
	stats.deuda = Datos.n(v, "eco.deuda")
	stats.red = Datos.n(v, "social.red")
	stats.rep = Datos.n(v, "social.rep")
	stats.clubes = Clubes.miembro_de(v)
	stats.casa = str(v.academico.get("casa", ""))
	stats.parejas = Social.en_romance(v)
	stats.deportes = v.deportes.keys().map(func(k): return "%s:%s" % [k, v.deportes[k].equipo])
	stats.dia_final = int(v.dia)
	stats.advertencias = int(Datos.n(v, "academico.advertencias"))
	var amigos := 0
	for id in v.social.gente:
		if float(v.social.gente[id].rel) >= 50:
			amigos += 1
	stats.amigos = amigos
	return stats
