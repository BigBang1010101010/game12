extends Node
class_name Misiones
## Misiones secundarias: se encuentran caminando. Cada paso es un lugar, lo que pasa ahi y a veces una
## pregunta. "cartas" usa la vida de fondo: hay que deducir por el horario donde esta cada persona.
## Estado: v.misiones = {id: {paso, hecho, sitio?, gente?}}

var s: Semestre
var d: Director
var v: Dictionary
var _usos := {}
var _sala_usos := {}
var _frio_t := 0.0

static func crear(sem: Semestre) -> Misiones:
	var m := Misiones.new()
	m.s = sem
	m.d = sem.d
	m.v = sem.v
	sem.add_child(m)
	return m

static func todas() -> Array:
	return Datos.de("misiones").misiones

func est(id: String) -> Dictionary:
	return Datos.get_dict(v, "misiones").get(id, {})

func _punto(x) -> Vector3:
	if x is Array:
		return s.campus._libre(Vector3(x[0], 0, x[1]))
	if x == "ciencias":
		return s.campus._libre(d.m.punto("puerta_ciencias") + Vector3(4, 0, 6))
	if x == "widener":
		return s.campus._libre(d.m.punto("escalinata_abajo") + Vector3(9, 0, -6))
	return s.campus._libre(CampusVivo.LUGAR[x] + Vector3(-4, 0, 4))

## Pone en el campus lo que toca: el inicio de las que no has empezado y el paso de las que si
func poner() -> void:
	for k in _usos:
		d.usos.erase(_usos[k])
	_usos.clear()
	if d.j.dentro:
		return
	for m in todas():
		var e := est(m.id)
		if e.is_empty():
			# aparecen poco a poco, una nueva cada semana y media
			if Calendario.semana(int(v.dia)) >= 1 + todas().find(m):
				_usos["ini_" + m.id] = d.uso(_punto(m.donde), 2.6, m.titulo)
		elif not e.get("hecho", false) and not m.has("personas"):
			var p: Dictionary = m.pasos[int(e.paso)]
			var q: Vector3
			if str(p.en) == "azar":
				if not e.has("sitio"):
					var r := s.campus._libre(Vector3(lerpf(-110, 40, s.rng.randf()), 0, lerpf(-60, 60, s.rng.randf())))
					e.sitio = [r.x, r.z]
				q = s.campus._libre(Vector3(e.sitio[0], 0, e.sitio[1]))
			else:
				q = _punto(p.en)
			_usos["paso_" + m.id] = d.uso(q, 2.6 if str(p.en) != "azar" else 1.8, p.uso)
	_objetivo()

func _objetivo() -> void:
	var a := str(v.get("mision_activa", ""))
	if a == "" or not _usos.has("paso_" + a):
		return
	var m := _de(a)
	var p: Dictionary = m.pasos[int(est(a).paso)]
	d.ui.objetivo("%s: %s" % [m.titulo, p.obj], null if str(p.en) == "azar" else _usos["paso_" + a].n + Vector3(0, 1.9, 0))

func _de(id: String) -> Dictionary:
	for m in todas():
		if m.id == id:
			return m
	return {}

func al_usar(u) -> bool:
	for k in _usos.keys():
		if u == _usos[k]:
			if str(k).begins_with("ini_"):
				_empezar(_de(str(k).substr(4)))
			else:
				_paso(_de(str(k).substr(5)))
			return true
	return false

func _empezar(m: Dictionary) -> void:
	var i := await s.pregunta(m.titulo, m.pide, ["Averiguarlo", "Ahora no"])
	if i == 0:
		var e := {"paso": 0, "hecho": false}
		if m.has("personas"):
			e.gente = _destinatarios(int(m.personas))
			e.entregadas = []
		Datos.get_dict(v, "misiones")[m.id] = e
		v.mision_activa = m.id
		d.ui.flota(m.titulo, 0.5, 0.3, Interfaz.LATON, 2.4, 36)
		if m.has("personas"):
			cartas()
		poner()
		Partida.guardar()

func _paso(m: Dictionary) -> void:
	var e := est(m.id)
	var p: Dictionary = m.pasos[int(e.paso)]
	d.libre(false)
	d.ui.ocupado = true
	for l in p.di:
		if not s.auto:
			await d.ui.decir(l[0], l[1])
	if p.has("p"):
		if not s.auto:
			await d.ui.decir("voz", p.p)
		# la respuesta correcta no siempre va primero
		var ord := range(p.ops.size())
		ord.sort_custom(func(a, b): return Vida.azar(a, hash(p.p) & 0xffff) < Vida.azar(b, hash(p.p) & 0xffff))
		var i: int = ord[0 if s.auto else await d.ui.elegir(ord.map(func(z): return p.ops[z]))]
		if not s.auto:
			if p.has("fin"):
				await d.ui.decir("voz", p.fin[i])
			else:
				await d.ui.decir("voz", p.bien if i == int(p.r) else p.mal)
				if i == int(p.r):
					Datos.suma(v, "social.rep", 0.5)
	d.ui.cerrar_dialogo()
	d.libre(true)
	e.paso = int(e.paso) + 1
	if int(e.paso) >= m.pasos.size():
		await _terminar(m)
	poner()
	Partida.guardar()

func _terminar(m: Dictionary) -> void:
	est(m.id).hecho = true
	v.mision_activa = ""
	Efectos.aplicar(v, int(v.dia), m.premio)
	Registro.nota(v, int(v.dia), "mision", "Terminaste \"%s\"." % m.titulo)
	Telefono.publicable(v, "Terminé \"%s\". Pregúntenme." % m.titulo)
	d.ui.objetivo("")
	await s._aviso(m.titulo, m.cierre)

# ------------------------------------------------------------------ caliente o frio

func _process(dt: float) -> void:
	if not _usos.has("paso_llaves") or d.j == null or not d.j.libre or d.j.dentro:
		return
	var e := est("llaves")
	if int(e.get("paso", 1)) != 0:
		return
	_frio_t -= dt
	if _frio_t > 0.0:
		return
	_frio_t = 6.0
	var p: Vector3 = _usos.paso_llaves.n
	var l := Vector2(p.x - d.j.global_position.x, p.z - d.j.global_position.z).length()
	var t := "Hirviendo." if l < 5 else ("Caliente." if l < 14 else ("Tibio." if l < 30 else ("Frío." if l < 60 else "Helado.")))
	d.ui.flota(t, 0.5, 0.62, Color("e88a5a").lerp(Color("8ab4e0"), clampf(l / 60.0, 0, 1)), 1.6, 26)

# ------------------------------------------------------------------ cartas: encontrar a alguien por su horario

func _destinatarios(n: int) -> Array:
	var r := []
	var l := Vida.alumnos(v)
	var sem := Calendario.semestre(int(v.dia))
	while r.size() < n:
		var a: Dictionary = l[9 + s.rng.randi() % (l.size() - 9)]
		# que pasen por lugares a donde se puede entrar
		if not a.i in r and not a.cursos.get(sem, []).is_empty() and a.empeno > 0.5:
			r.append(a.i)
	return r

func cartas() -> void:
	var e := est("cartas")
	var vb := s._velo()
	s._texto(vb, "Cartas que no llegaron", 32)
	s._texto(vb, "Tienes que coincidir con cada persona. Las clases y Annenberg son los mejores lugares; en Widener están quienes estudian mucho.", 16, Interfaz.GRIS)
	var sem := Calendario.semestre(int(v.dia))
	for i in e.gente:
		var a: Dictionary = Vida.alumnos(v)[int(i)]
		var listo: bool = float(i) in e.entregadas.map(func(q): return float(q))
		var cl := []
		for c in a.cursos.get(sem, []):
			var k: Dictionary = Academico.cat().cursos[c]
			cl.append("%s (%s %d h, %s)" % [str(k.nombre).split(":")[0], ", ".join((k.dias as Array).map(func(x): return Semestre.DIAS[int(x)])), k.ini, "Science Center" if CampusVivo.edificio(c) == "ciencias" else "Sever"])
		s._texto(vb, a.nombre + ("   ·   entregada" if listo else ""), 21, Interfaz.LATON if not listo else Color("9fd08a"))
		if not listo:
			s._texto(vb, "%s, vive en %s.%s\n%s" % [a.carrera, a.dorm, (" Está en " + a.club + ".") if a.club != "" else "", "   ".join(cl)], 15, Interfaz.GRIS)
	s._volver(vb)

func _pendientes() -> Array:
	var e := est("cartas")
	if e.is_empty() or e.get("hecho", false):
		return []
	return e.gente.filter(func(i): return not float(i) in e.entregadas.map(func(q): return float(q))).map(func(i): return int(i))

## Al llenar una sala: si alguna de las personas esta ahi, se le puede dar su carta
func en_sala(_lugar: String, quienes: Array, _u: Dictionary) -> void:
	_sala_usos.clear()
	var pend := _pendientes()
	for a in quienes:
		if a.i in pend:
			for x in s.campus._prestados:
				var q: Persona = x[0].p
				if q.has_meta("alumno") and q.get_meta("alumno").i == a.i:
					_sala_usos[a.i] = d.uso(q, 2.2, "Darle su carta a " + a.nombre)
			if not _sala_usos.has(a.i):
				# esta aqui pero no se le dibujo: alguien te dice donde
				_sala_usos[a.i] = d.uso(d.j.global_position + Vector3(0, 0, -3), 2.2, "Preguntar por " + a.nombre)

func uso_sala(u) -> void:
	for i in _sala_usos.keys():
		if _sala_usos[i] == u:
			d.usos.erase(u)
			_sala_usos.erase(i)
			var a: Dictionary = Vida.alumnos(v)[i]
			await s._aviso(a.nombre, ["\"¿Cómo supiste dónde encontrarme?\" Le dices que hay que fijarse. Abre el sobre ahí mismo y se queda leyendo.", "Voltea el sobre dos veces. \"Es la letra de mi abuela\", dice, y ya no dice más.", "\"Es del banco\", dice. \"Gracias. Supongo.\" Se ríen los dos."][i % 3])
			var e := est("cartas")
			e.entregadas.append(i)
			Datos.suma(v, "social.red", 1.0)
			var con: Dictionary = Partida.v.get("conocidos", {})
			con[a.nombre] = int(con.get(a.nombre, 0)) + 2
			Partida.v.conocidos = con
			if _pendientes().is_empty():
				await _terminar(_de("cartas"))
			d.libre(true)
			return

# ------------------------------------------------------------------ lista

func panel() -> void:
	var vb := s._velo()
	s._texto(vb, "Misiones", 34)
	var ha := Secundarias.hechas(v)
	for x in Secundarias.pendientes(v):
		s._fila(vb, x, [])
	s._texto(vb, "Secretos: %d de 25. Las pistas se oyen en \"Se dice en el campus\"." % Secretos.cuantos(v), 16, Interfaz.LATON)
	s._texto(vb, "Historias de la gente: %d de 12 completas." % ha, 16, Interfaz.LATON)
	var hay := false
	for m in todas():
		var e := est(m.id)
		if e.is_empty():
			continue
		hay = true
		var bts := []
		if not e.get("hecho", false):
			bts.append(s.ui.boton("Ver sobres" if m.has("personas") else "Seguir esta", func():
				v.mision_activa = m.id
				if m.has("personas"):
					cartas()
				else:
					s._cerrar()
					poner(), 15))
		s._fila(vb, [m.titulo + ("   ·   terminada" if e.get("hecho", false) else ""), m.resumen + ("" if e.get("hecho", false) or m.has("personas") else "\nAhora: " + m.pasos[int(e.paso)].obj + ".")], bts)
	if not hay:
		s._texto(vb, "Todavía no encuentras ninguna. Camina: la primera empieza junto a la estatua.", 18, Interfaz.GRIS)
	var falta := todas().filter(func(m): return est(m.id).is_empty()).size()
	if hay and falta > 0:
		s._texto(vb, "Quedan %d por descubrir en el campus." % falta, 15, Interfaz.GRIS)
	s._volver(vb)
