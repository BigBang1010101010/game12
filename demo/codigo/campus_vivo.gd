extends Node
class_name CampusVivo
## El reloj del semestre y lo que se ve de la vida de fondo.
## Los datos (Vida, Partidos) corren siempre; aqui solo se dibuja lo que tienes cerca:
##  - la gente que camina tiene nombre, carrera y horario de verdad
##  - tus conocidos aparecen donde les toca estar
##  - en el campus hay sucesos que empiezan y terminan sin ti
##  - al entrar a un edificio esta ocupado por quien debe estar ahi a esa hora
## Las personas que caminan afuera se prestan para llenar los interiores: no se crean de nuevo.

const SEG_HORA := 80.0
var s: Semestre
var d: Director
var v: Dictionary
var frac := 0.0
var activo := false
var haciendo := "explorar"      # lo que cuenta para la hora en curso
var _t_luz := 0.0
var _amigos := {}               # id -> uso
var _sucesos := []              # {def, nodo, uso}
var _prestados := []
var _avisado := ""
var _lbl: Label
var _pausa := 0
var acompana := ""             # quien camina contigo
var _busca := 0.0

static func crear(sem: Semestre) -> CampusVivo:
	var c := CampusVivo.new()
	c.s = sem
	c.d = sem.d
	c.v = sem.v
	sem.add_child(c)
	return c

# ------------------------------------------------------------------ reloj

func hora() -> float:
	return float(v.hoy.h) + frac if v.has("hoy") else 8.0

func dia() -> int:
	return int(v.hoy.d) if v.has("hoy") else int(v.dia)

static func se_vive(di: int) -> bool:
	if di > Calendario.ultimo_dia():
		return false
	# en vacaciones el campus duerme, menos los dias en que pasa algo de la historia
	return Calendario.tipo(di) in ["clases", "lectura", "finales"] or Historia.es_dia(di)

## Empieza (o retoma) el dia en curso
func amanecer() -> void:
	var di := int(v.dia)
	if not se_vive(di) or Anio.terminado(v):
		activo = false
		v.erase("hoy")
		return
	if int(v.get("hoy", {}).get("d", -1)) != di:
		v.hoy = Dia.empezar(v, di)
		frac = 0.35
	activo = true
	haciendo = "explorar"
	_avisado = ""
	d.m.poner_hora(clampf(hora(), 6.5, 24.0))
	var est := Calendario.estacion(di)
	d.m.estacion(est, est.nieve > 0.5 and Vida.azar(di, 71) < 0.4)
	_abrigar(est.nieve > 0.3)
	repartir()

var _abrigados := false

## Con nieve nadie anda en bermudas
func _abrigar(si: bool) -> void:
	if si == _abrigados:
		return
	_abrigados = si
	for e in d.gente.lista:
		var p: Persona = e.p
		if not si:
			if e.has("ligero"):
				p.ponerse(e.ligero)
			continue
		e.ligero = p.atuendo.duplicate(true)
		var at: Dictionary = p.atuendo.duplicate(true)
		if at.has("abajo") and at.abajo[0] in ["corto", "corto_f", "falda", "falda_larga"]:
			at.abajo = ["jeans" if p.genero == "m" else "jeans_f", "3a4252"]
		if at.has("arriba") and at.arriba[0] in ["playera", "playera_f", "polo", "sin_mangas", "rayas"]:
			at.arriba = [["sudadera", "cuello_alto"][hash(p.name) % 2], at.arriba[1] if at.arriba[1] != "" else "5a4470"]
		if not at.has("gorro") and hash(e.ligero) % 3 == 0:
			at.gorro = ["boina", "7d2230"]
		p.ponerse(at)

func corre() -> bool:
	return activo and _pausa == 0 and d.j.libre and not d.ui.ocupado and not d.ui.en_pausa and s._panel == null and not s._ocupado

## Quien te acompana camina a tu lado, un paso atras
func _caminar_juntos(dt: float) -> void:
	var p: Persona = d.actores.get(acompana)
	if p == null or d.j.dentro:
		acompana = ""
		return
	var meta: Vector3 = d.j.global_position + d.j.cuerpo.global_basis * Vector3(0.95, 0, 0.55)
	var m := meta - p.position
	m.y = 0
	var l := m.length()
	if l > 26.0:
		p.position = _libre(d.j.global_position + Vector3(3, 0, 3))
		return
	if l < 0.35:
		p.tocar("Quieto", 0.25)
		p.mirar_a = d.j
		return
	p.mirar_a = null
	var vel := clampf(l * 1.6, 0.6, 5.2)
	p.position += m.normalized() * minf(vel * dt, l)
	p.position.y = lerpf(p.position.y, d.j.global_position.y, clampf(dt * 6.0, 0, 1))
	p.rotation.y = lerp_angle(p.rotation.y, atan2(-m.x, -m.z), clampf(dt * 7.0, 0, 1))
	p.tocar("Trotar" if vel > 2.9 else "Caminar", 0.2, vel / (4.4 if vel > 2.9 else 1.4))

func _process(dt: float) -> void:
	if acompana != "" and activo:
		_caminar_juntos(dt)
	if not corre() or not v.has("hoy") or (s.historia and s.historia.frena()):
		return
	frac += dt / SEG_HORA * float(OS.get_environment("RELOJ") if OS.has_environment("RELOJ") else "1")
	_t_luz += dt
	if _t_luz > 1.5 and not d.j.dentro:
		_t_luz = 0.0
		Secretos.paso(s)
		d.m.poner_hora(clampf(hora(), 6.5, 24.0))
	var f := siguiente()
	if not f.is_empty():
		var falta := float(f.ini) - hora()
		var clave := "%d_%s" % [dia(), f.id]
		if falta < 0.34 and _avisado != clave:
			_avisado = clave
			d.ui.nota("%s empieza a las %d:00, en %s." % [f.nombre, f.ini, lugar_de(f)])
			d.son.toca("toque", -8)
			d.ui.objetivo("%s, %s" % [f.nombre, lugar_de(f)], punto_de(f) + Vector3(0, 1.9, 0))
	if frac >= 1.0:
		frac -= 1.0
		_cumple_hora(haciendo)

## Se acaba una hora: la logica la registra y el campus se reacomoda
func _cumple_hora(que: String) -> void:
	var r := Dia.hora(v, v.hoy, s.rng, que)
	if r.falta != "":
		d.ui.nota("Faltaste a %s." % r.falta)
	if v.hoy.fin:
		_noche.call_deferred()
		return
	if not d.j.dentro:
		repartir()
		if int(hora()) % 2 == 0:
			s.poner_musica()
	else:
		_reacomodar_sala()

func _noche() -> void:
	if not activo or s._ocupado:
		return
	activo = false
	await d.ui.titular("Se acabó el día", "Ya es hora de dormir.", 1.6)
	s.vivir(1)

## Salta n horas haciendo algo, con un fundido corto
func pasar(n: int, que: String, con_fundido := true) -> void:
	_pausa += 1
	if con_fundido:
		await d.ui.fundido(1.0, 0.35)
	for i in n:
		if v.hoy.fin or (s.historia and s.historia.frena()):
			break
		var r := Dia.hora(v, v.hoy, s.rng, que)
		if r.falta != "":
			d.ui.nota("Faltaste a %s." % r.falta)
	frac = 0.05
	d.m.hora = hora()
	if not d.j.dentro:
		d.m.poner_hora(clampf(hora(), 6.5, 24.0))
		repartir()
	if con_fundido:
		await d.ui.fundido(0.0, 0.35)
	_pausa -= 1
	if v.hoy.fin:
		_noche.call_deferred()

static func reloj_txt(h: float) -> String:
	var hh := int(h)
	return "%d:%02d" % [hh % 24, int((h - hh) * 60.0)]

# ------------------------------------------------------------------ tus compromisos y donde son

const CIENCIAS := ["cs50", "math21a", "physics15a", "ls1a", "ec10a", "math21b", "physics15b", "ls1b", "ec10b", "stat110", "cs32"]

static func edificio(curso: String) -> String:
	return "ciencias" if curso in CIENCIAS else "sever"

func punto_edificio(e: String) -> Vector3:
	match e:
		"ciencias": return d.m.punto("puerta_ciencias", 0.0)
		"sever": return Vector3(101.5, 0.0, 17.0)
		"widener": return d.m.punto("escalinata_abajo", 0.0)
		"comedor": return d.m.punto("puerta_comedor", 0.0)
	return d.m.punto("patio", 0.0)

func lugar_de(f: Dictionary) -> String:
	if f.tipo == "clase":
		return "el Science Center" if edificio(f.ref) == "ciencias" else "Sever Hall"
	return {"turno": "tu trabajo", "entreno": "el complejo deportivo", "club": "su salón"}.get(f.tipo, "el campus")

func punto_de(f: Dictionary) -> Vector3:
	if f.tipo == "clase":
		return punto_edificio(edificio(f.ref))
	if f.tipo == "entreno":
		return d.m.punto("patio", 0.0) + Vector3(5, 0, 5)
	return d.m.punto("patio", 0.0)

## Lo proximo que tienes hoy
func siguiente() -> Dictionary:
	var mejor := {}
	for f in v.agenda.fijos:
		if Agenda.activo(f, dia()) and float(f.ini) > hora() and (mejor.is_empty() or int(f.ini) < int(mejor.ini)):
			mejor = f
	return mejor

func en_curso() -> Dictionary:
	return Agenda.fijo_en(v, dia(), int(hora()))

func linea() -> String:
	if not activo or not v.has("hoy"):
		return ""
	var t := reloj_txt(hora())
	var f := en_curso()
	if not f.is_empty():
		return t + "   ·   ahora: " + f.nombre
	f = siguiente()
	return t + ("   ·   %d:00 %s" % [f.ini, f.nombre] if not f.is_empty() else "   ·   nada más hoy")

# ------------------------------------------------------------------ quien anda afuera

## Lugar de los datos -> indice de destinos de Gente (director.gd)
const DESTINO := {"cuarto": 3, "comedor": 8, "biblioteca": 6, "ciencias": 7, "patio": 4, "plaza": 1, "gimnasio": 5, "capilla": 2, "fiesta": 5}

func _destino(lugar: String) -> int:
	if DESTINO.has(lugar):
		return DESTINO[lugar]
	if lugar.begins_with("aula:"):
		return 7 if edificio(lugar.substr(5)) == "ciencias" else 9
	return 1

## Cada quien que camina es un alumno que va de donde estaba a donde le toca estar ahora
func repartir() -> void:
	if not activo:
		return
	var g := d.gente
	if g.destinos.size() < 10:
		g.destinos.append(Vector3(101.5, 0.06, 17.0))
	var di := dia()
	var h := int(hora())
	var van := {"m": [], "f": []}
	var estan := {"m": [], "f": []}
	for a in Vida.alumnos(v):
		if a.id != "":
			continue
		var ahora: String = Vida.donde(v, a, di, h).lugar
		var antes: String = Vida.donde(v, a, di, maxi(h - 1, 6)).lugar
		if ahora in ["patio", "plaza"]:
			estan[a.g].append([a, ahora])
		elif ahora != antes and not ahora in ["casa"]:
			van[a.g].append([a, ahora])
	var i := 0
	for e in g.lista:
		var l: Array = van[e.p.genero] if e.tipo == "anda" and (i % 5 != 0) else estan[e.p.genero]
		if l.is_empty():
			l = estan[e.p.genero] if not estan[e.p.genero].is_empty() else van[e.p.genero]
		if l.is_empty():
			continue
		# quien se parece a su ficha primero; si no, cualquiera
		var k := i % l.size()
		for q in l.size():
			if l[q][0].cuerpo == e.p.id:
				k = q
				break
		var x: Array = l.pop_at(k)
		e.nombre = x[0].nombre
		e.carrera = x[0].carrera
		e.alumno = x[0].i
		e.saludo_hoy = false
		e.meta = _destino(x[1])
		i += 1
	_conocidos()
	_montar_sucesos()
	if not d.j.dentro and s.historia:
		Secretos.poner(s)
		Noches.poner(s)

## Tus nueve conocidos: los que a esta hora estan en un lugar abierto, se ven ahi
func _conocidos() -> void:
	for id in _amigos.keys():
		d.usos.erase(_amigos[id])
		if d.actores.has(id) and id != acompana:
			d.quitar(id)
	_amigos.clear()
	var puntos := {"patio": [Vector3(-52, 0, 2), Vector3(-36, 0, -14), Vector3(-66, 0, 12)], "plaza": [Vector3(-118, 0, -8), Vector3(-108, 0, -14)], "biblioteca": [d.m.punto("escalinata_abajo") + Vector3(-6, 0, -5), d.m.punto("escalinata_abajo") + Vector3(5, 0, -6)], "ciencias": [d.m.punto("puerta_ciencias") + Vector3(-6, 0, -5)], "comedor": [d.m.punto("puerta_comedor") + Vector3(-7, 0, 4)]}
	var n := {}
	for id in Social.cfg().personas:
		var a := Vida.por_id(v, id)
		var l: String = Vida.donde(v, a, dia(), int(hora())).lugar
		if not puntos.has(l) or _amigos.size() >= 4 or id == acompana or (s.historia and id in s.historia.ocupa):
			continue
		var k := int(n.get(l, 0))
		if k >= puntos[l].size():
			continue
		n[l] = k + 1
		var p := _libre(puntos[l][k])
		var x := d.poner(id, p, Vida.azar(dia(), hash(id) & 0xffff) * TAU, "Quieto", _cuerpo(id))
		x.mirar_a = null
		_amigos[id] = d.uso(x, 2.3, "Hablar con " + Social.p(id).nombre)

## El personaje 3D de cada persona (varios usan un cuerpo de la lista general)
static func _cuerpo(id: String) -> String:
	return str(Social.p(id).cuerpo)

func _libre(p: Vector3) -> Vector3:
	var c := Rutas.celda(p)
	var q := Vector3(Rutas.X0 + c.x * 2.0 + 1.0, 0, Rutas.Z0 + c.y * 2.0 + 1.0)
	q.y = maxf(d.m.altura(q.x, q.z), 0.06)
	return q

# ------------------------------------------------------------------ sucesos del campus

const LUGAR := {"estatua": Vector3(-30.5, 0, 11.0), "patio": Vector3(-46, 0, -2), "plaza": Vector3(-104, 0, -10), "entrada": Vector3(-126, 0, -8), "memorial": Vector3(94, 0, -158), "capilla": Vector3(58, 0, -4), "ciencias": Vector3(20, 0, -152), "dormitorio": Vector3(-74, 0, -52), "widener": Vector3(40, 0, 48)}

## Los sucesos de un dia: siempre los mismos para esa partida y ese dia
static func sucesos_de(v: Dictionary, di: int) -> Array:
	var r := []
	if not se_vive(di):
		return r
	var sem := Calendario.semana(di)
	var pool: Array = Datos.de("vida").sucesos.filter(func(x): return sem >= int(x.sem[0]) and sem <= int(x.sem[1]))
	var k := 0
	var usados := {}
	while r.size() < 5 and k < 24:
		var x: Dictionary = pool[int(Vida.azar(Vida.semilla(v), di, 400 + k) * pool.size()) % pool.size()]
		k += 1
		if usados.has(x.id) or usados.has(x.lugar):
			continue
		usados[x.id] = 1
		usados[x.lugar] = 1
		var ini := int(x.h[0]) + int(Vida.azar(Vida.semilla(v), di, 500 + k) * maxf(1.0, float(x.h[1]) - float(x.h[0]) - 1.0))
		r.append({"def": x, "ini": ini, "fin": ini + 2, "k": r.size()})
	return r

func _montar_sucesos() -> void:
	for x in _sucesos:
		d.usos.erase(x.uso)
		if is_instance_valid(x.nodo):
			_devolver(x.gente)
			x.nodo.queue_free()
	_sucesos.clear()
	var h := int(hora())
	var hechos: Array = v.hoy.get("sucesos", [])
	var tomados: Array = s.historia.lugares_hoy() if s.historia else []
	for x in sucesos_de(v, dia()):
		if h < x.ini or h >= x.fin or x.def.id in hechos or str(x.def.lugar) in tomados:
			continue
		_montar(x)
	for p in Partidos.del_dia(v, dia()):
		if p.has("local") and h == int(p.h) and not "patio" in tomados:
			_montar({"def": {"id": "cascarita", "titulo": p.titulo, "lugar": "patio", "n": 6, "anim": "Quieto", "cosa": "frisbee", "texto": "Los dos dormitorios juegan en el pasto. Van %d a %d y a uno de los equipos le falta gente." % Partidos.marcador(v, p, Partidos.minuto(p, hora())), "opciones": [["Entrar a jugar", {"juego": "frisbee"}, ""], ["Gritar desde la orilla", {"estres": -4, "rel.grupo": 1}, "Terminas ronco. No sabes bien a quién le ibas."]]}, "ini": h, "fin": h + 1, "k": 9})

func _montar(x: Dictionary) -> void:
	var c := _libre(LUGAR[x.def.lugar] + Vector3((x.k % 3 - 1) * 3.0, 0, (x.k % 2) * 3.0))
	var n := Node3D.new()
	d.add_child(n)
	n.position = c
	var gente := []
	var cu := int(x.def.n)
	var libres := d.gente.lista.filter(func(e): return e.tipo == "anda" and not e.has("prestado") and e.p.global_position.distance_to(d.j.global_position) > 14.0)
	for i in mini(cu, mini(6, libres.size())):
		var e: Dictionary = libres[i]
		e.prestado = true
		var an := TAU * i / maxf(1.0, mini(cu, 6)) + 0.4
		var r := 1.0 + 0.24 * cu if cu > 1 else 0.0
		var pos := c + Vector3(cos(an) * r, 0, sin(an) * r)
		pos.y = maxf(d.m.altura(pos.x, pos.z), 0.06)
		e.p.position = pos
		e.p.rotation.y = atan2(cos(an), sin(an)) if cu > 1 else 0.0
		e.p.visible = true
		e.p.process_mode = Node.PROCESS_MODE_INHERIT
		e.p.tocar(str(x.def.anim) if i % 3 == 0 or x.def.anim != "Hablar" else "Quieto", 0.0)
		gente.append(e)
	if x.def.cosa != "":
		var o := _cosa(str(x.def.cosa))
		if o:
			n.add_child(o)
	var u := d.uso(n, 3.6, x.def.titulo)
	_sucesos.append({"def": x.def, "nodo": n, "uso": u, "gente": gente})

func _cosa(q: String) -> Node3D:
	match q:
		"frisbee":
			var o := Obra.new("Disco", 3)
			o.en(Vector3(0, 0.04, 0))
			o.cil("liso", Vector3.ZERO, 0.135, 0.13, 0.025, Color("d8433a"), 28)
			return o.fin()
		"cartera":
			var o := Obra.new("Cartera", 3)
			o.en(Vector3(0, 0.04, 0), 0.5)
			o.caja("piel", Vector3.ZERO, Vector3(0.12, 0.025, 0.1), Color("5a3a28"))
			return o.fin()
	return null

func _devolver(gs: Array) -> void:
	for e in gs:
		e.erase("prestado")
		if e.tipo == "anda":
			e.ruta = PackedVector3Array()
			e.i = 0

func al_usar(u) -> bool:
	for id in _amigos:
		if u == _amigos[id]:
			s.charla(id)
			return true
	for x in _sucesos:
		if u == x.uso:
			_vivir_suceso(x)
			return true
	return false

func _vivir_suceso(x: Dictionary) -> void:
	_pausa += 1
	var i: int = await s.pregunta(x.def.titulo, x.def.texto, x.def.opciones.map(func(o): return o[0]))
	var o: Array = x.def.opciones[i]
	var ef: Dictionary = o[1].duplicate()
	var juego := str(ef.get("juego", ""))
	var chismes := int(ef.get("noticias", 0))
	ef.erase("juego")
	ef.erase("noticias")
	if ef.has("rel.grupo"):
		for q in Social.miembros_grupo(v):
			ef["rel." + q] = ef["rel.grupo"]
		ef.erase("rel.grupo")
	Efectos.aplicar(v, dia(), ef)
	var l: Array = v.hoy.get("sucesos", [])
	l.append(x.def.id)
	v.hoy.sucesos = l
	Registro.nota(v, dia(), "suceso", "%s: %s." % [x.def.titulo, o[0]])
	if juego != "":
		await Minijuegos.jugar(juego, s)
	elif chismes > 0:
		var t := []
		for z in Vida.estado(v).noticias.slice(0, chismes):
			t.append(z[1])
		await s._aviso("Lo que se dice", "\n".join(t) if not t.is_empty() else "Hoy nadie sabe nada. Raro.")
	elif str(o[2]) != "":
		await s._aviso(x.def.titulo, Partida.texto(str(o[2])))
	Partida.guardar()
	_pausa -= 1
	_montar_sucesos()

# ------------------------------------------------------------------ interiores llenos de quien toca

## Presta a los que caminan afuera para sentarlos adentro. `quienes`: alumnos de Vida; `asientos`: de la sala.
func llenar(quienes: Array, asientos: Array, hablando := 0.25, reservado := []) -> int:
	devolver_todos()
	var pool: Array = d.gente.lista.duplicate()
	var libres := asientos.filter(func(a): return not a in reservado)
	# asientos repartidos, siempre igual para la misma hora
	var orden := range(libres.size())
	var k := 0
	orden.sort_custom(func(a, b): return Vida.azar(a, dia(), 3) < Vida.azar(b, dia(), 3))
	for a in quienes:
		if k >= libres.size() or pool.is_empty():
			break
		if a.id != "":
			continue
		var e = null
		for q in pool:
			if q.p.id == a.cuerpo:
				e = q
				break
		if e == null:
			for q in pool:
				if q.p.genero == a.g:
					e = q
					break
		if e == null:
			continue
		pool.erase(e)
		var p: Persona = e.p
		_prestados.append([e, p.position, p.rotation.y])
		p.reparent(d.sala.nodo, false)
		var t: Array = libres[orden[k]]
		k += 1
		p.position = t[0]
		p.rotation.y = t[1]
		p.visible = true
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p.tocar("SentadoHablar" if Vida.azar(int(a.i), dia(), 9) < hablando else "Sentado", 0.0)
		p.anim.seek(Vida.azar(int(a.i), 5) * 3.0)
		p.set_meta("alumno", a)
	return k

func devolver_todos() -> void:
	for x in _prestados:
		var p: Persona = x[0].p
		if not is_instance_valid(p):
			continue
		p.reparent(d.gente, false)
		p.position = x[1]
		p.rotation.y = x[2]
		if x[0].tipo == "grupo":
			p.tocar(x[0].base, 0.0)
		else:
			x[0].ruta = PackedVector3Array()
			x[0].i = 0
			p.tocar("Quieto", 0.0)
	_prestados.clear()

func _reacomodar_sala() -> void:
	pass

## Se va de un interior y vuelve al campus en p
func salir(p: Vector3, mira: Vector3) -> void:
	devolver_todos()
	_amigos.clear()
	for x in _sucesos:
		if is_instance_valid(x.nodo):
			_devolver(x.gente)
			x.nodo.queue_free()
	_sucesos.clear()
	await d.afuera(p, d.mirar_hacia(p, mira), clampf(hora(), 6.5, 24.0))
	s.registrar_usos()
	haciendo = "explorar"
	repartir()
	s.poner_musica()
	await d.ui.fundido(0.0, 0.6)
	d.libre(true)

## Antes de entrar a un interior: los usos de afuera se guardan solos al volver
func entrar() -> void:
	for x in _sucesos:
		if is_instance_valid(x.nodo):
			_devolver(x.gente)
			x.nodo.queue_free()
	_sucesos.clear()
	_amigos.clear()
	d.usos.clear()
