extends RefCounted
class_name Secundarias
## Doce historias secundarias. Cada una: alguien te pide algo, buscas tres lugares sin flechas, vuelves y se juega,
## y otro dia cierra. Datos en secundarias.json y secundarias.txt. Estado: v.secundarias[id] = {p: paso, b: [vistos], dia}
## pasos: 0 sin empezar, 1 buscando, 2 volver, 3 cierre, 4 hecha

static var _usos := {}
static var _otros := []

static func todas() -> Array:
	return Datos.de("secundarias").historias

static func de(id: String) -> Dictionary:
	for x in todas():
		if x.id == id:
			return x
	return {}

static func est(v: Dictionary, id: String) -> Dictionary:
	var t: Dictionary = Datos.get_dict(v, "secundarias")
	if not t.has(id):
		t[id] = {"p": 0, "b": [], "dia": -9}
	return t[id]

static func alista() -> void:
	for k in [["mama_z", "La mamá de Zara"], ["abuela_c", "La abuela"], ["lupita", "Lupita"]]:
		Interfaz.APODOS[k[0]] = k[1]
	if not Guion.escenas.has("s_zara_1"):
		Guion.cargar(["secundarias"])

## El capitulo que vas viviendo (9 si la historia ya se acabo)
static func capitulo(s: Semestre) -> int:
	if s.historia == null or s.historia.h.get("fin", true) or s.historia.dias().is_empty():
		return 9
	return int(s.historia.cap().n)

static func toca(s: Semestre, x: Dictionary) -> bool:
	var e := est(s.v, x.id)
	if int(e.p) >= 4 or capitulo(s) < int(x.cap):
		return false
	# con quien esta lastimado no se empieza nada hasta que se arregle
	if str(Partida.v.get("falla", "")) == x.id and Partida.num("reparo") < 1 and int(e.p) == 0:
		return false
	return int(e.p) != 3 or int(s.v.dia) >= int(e.dia) + 2

static func _punto(s: Semestre, en: String, dx := 0.0, dz := 0.0) -> Vector3:
	return s.campus._libre(s.historia.lugar(en) + Vector3(dx, 0, dz))

static func poner(s: Semestre) -> void:
	quitar(s)
	if s.d.j.dentro or s.campus == null or not s.campus.activo or s.historia == null:
		return
	alista()
	var n := 0
	for x in todas():
		if not toca(s, x):
			continue
		var e := est(s.v, x.id)
		if int(e.p) == 1:
			for i in 3:
				if not i in e.b:
					var q: Array = x.pistas[i]
					_usos["%s:%d" % [x.id, i]] = s.d.uso(_punto(s, q[0], q[1], q[2]), 2.8, "Mirar")
			continue
		# a lo mas tres personas esperando a la vez, y nadie que ya este en el campus por la historia
		if n >= 3 or s.historia.ocupa.has(x.id):
			continue
		n += 1
		var p := _punto(s, x.en[[0, 0, 1, 2][int(e.p)]], 6.5, -5.5)
		s.historia._suelta_amigo(x.id)
		var a: Persona = s.d.poner(x.id, p, s.d.mirar_hacia(p, s.d.m.punto("patio")), "Quieto", s.historia._cuerpo(x.id))
		a.mirar_a = null
		_otros.append(x.id)
		_usos[x.id] = s.d.uso(a, 2.8, "%s: %s" % [ClubesVivos.NOMBRES.get(x.id, str(Interfaz.APODOS.get(x.id, Interfaz.NOMBRES.get(x.id, x.id))).split(" ")[0]), x.titulo])

static func quitar(s: Semestre) -> void:
	for k in _usos:
		s.d.usos.erase(_usos[k])
	_usos.clear()
	for id in _otros:
		if s.d.actores.has(id) and not (s.historia and s.historia.ocupa.has(id)) and s.campus.acompana != id:
			s.d.quitar(id)
	_otros.clear()

static func al_usar(s: Semestre, u) -> bool:
	for k in _usos:
		if u == _usos[k]:
			if ":" in k:
				_mira(s, k.get_slice(":", 0), int(k.get_slice(":", 1)))
			else:
				_habla(s, k)
			return true
	return false

static func _mira(s: Semestre, id: String, i: int) -> void:
	var e := est(s.v, id)
	s.historia._corriendo = true
	s.campus._pausa += 1
	s.d.usos.erase(_usos["%s:%d" % [id, i]])
	_usos.erase("%s:%d" % [id, i])
	await s.d.platica("s_%s_b%d" % [id, i + 1])
	e.b.append(i)
	if e.b.size() >= 3:
		e.p = 2
		s.ui.nota("Ya tienes los tres. Regresa con %s." % _nombre(id))
	_acaba(s)

static func _nombre(id: String) -> String:
	return str(Interfaz.APODOS.get(id, Interfaz.NOMBRES.get(id, id.capitalize()))).split(" ")[0]

static func _acaba(s: Semestre) -> void:
	s.historia._corriendo = false
	s.campus._pausa -= 1
	poner(s)
	s.d.libre(true)
	Partida.guardar()

static func _habla(s: Semestre, id: String) -> void:
	alista()
	var e := est(s.v, id)
	var x := de(id)
	s.historia._corriendo = true
	s.campus._pausa += 1
	match int(e.p):
		0:
			await s.d.platica("s_%s_1" % id, id)
			e.p = 1
			if not s.auto:
				await s._aviso(x.titulo, "\n".join(x.pistas.map(func(q): return "· " + q[3])) + "\n\nNo hay flechas. Las pistas quedan guardadas en Misiones.")
		2:
			var ex := []
			var base: Vector3 = s.d.actores[id].global_position
			for i in range(0, x.extra.size(), 2):
				var q: String = x.extra[i]
				if q == "abuela_c":
					continue
				s.historia._suelta_amigo(q)
				var p: Vector3 = s.campus._libre(base + Vector3(1.1 + i * 0.5, 0, 0.7 - i * 0.3))
				s.d.poner(q, p, s.d.mirar_hacia(p, s.d.j.global_position), "Quieto", x.extra[i + 1] if x.extra[i + 1] != "" else s.historia._cuerpo(q))
				ex.append(q)
			await s.d.platica("s_%s_2" % id, id)
			var r: float = await JuegosAno.intenta(s, func(ay): return await JuegosSec.jugar(s, id, ay))
			Partida.v.jb = int(r >= 0.6)
			await s.d.platica("s_%s_2f" % id, id)
			for q in ex:
				if s.d.actores.has(q):
					s.d.quitar(q)
			e.p = 3
			e.dia = int(s.v.dia)
			await s.campus.pasar(clampi(int(22.9 - s.campus.hora()), 0, 1), "explorar", false)
		3:
			await s.d.platica("s_%s_3" % id, id)
			e.p = 4
			Social.cambia(s.v, int(s.v.dia), id, 14.0)
			Registro.nota(s.v, int(s.v.dia), "secundaria", x.titulo + ".")
			if not s.auto:
				s.ui.titular(x.titulo, "Historia completa", 2.2)
	s.d.quitar(id)
	_acaba(s)

## Lo que se lee en la agenda
static func pendientes(v: Dictionary) -> Array:
	var r := []
	for x in todas():
		var e := est(v, x.id)
		match int(e.p):
			1: r.append([x.titulo, "\n".join(range(3).map(func(i): return ("✓ " if i in e.b else "· ") + str(x.pistas[i][3])))])
			2: r.append([x.titulo, "Regresa con %s." % _nombre(x.id)])
			3: r.append([x.titulo, "%s te va a buscar en unos días." % _nombre(x.id)])
	return r

static func hechas(v: Dictionary) -> int:
	return todas().filter(func(x): return int(est(v, x.id).p) >= 4).size()

## Prueba: SEC=todas o un id
static func piloto(s: Semestre) -> void:
	for x in todas():
		if not OS.get_environment("SEC") in ["todas", x.id]:
			continue
		var e := est(s.v, x.id)
		while int(e.p) < 4:
			var antes: int = int(e.p) * 10 + e.b.size()
			s.v.erase("hoy")
			s.campus.amanecer()
			e.dia = -9
			s.historia.limpiar()
			quitar(s)
			# solo esta, aunque haya otras antes en la fila
			var l: Array = todas().filter(func(z): return z.id != x.id and int(est(s.v, z.id).p) < 4).map(func(z): return [z.id, est(s.v, z.id).p])
			for z in l: est(s.v, z[0]).p = 4
			poner(s)
			for z in l: est(s.v, z[0]).p = z[1]
			var k: Array = _usos.keys()
			if k.is_empty():
				print("SIN USO ", x.id, " paso ", e.p)
				break
			var n = _usos[k[0]].n
			var pt: Vector3 = n if n is Vector3 else n.global_position
			var ca := Rutas.camino(s.d.m.punto("puerta_dormitorio") + Vector3(-3, 0, 2), pt)
			var f: float = INF if ca.is_empty() else Vector2(ca[-1].x - pt.x, ca[-1].z - pt.z).length()
			if f > 3.0: print("  SIN CAMINO ", k[0], " ", pt, " ", f)
			s.d.j.llevar(pt + Vector3(1.4, 0.1, 1.0), 0.0)
			await s.get_tree().process_frame
			if OS.has_environment("FOTOS") and ":" not in k[0]: await s._foto("s_%s_%d" % [x.id, e.p])
			if ":" in k[0]: await _mira(s, x.id, int(str(k[0]).get_slice(":", 1)))
			else: await _habla(s, x.id)
			if int(e.p) * 10 + e.b.size() == antes:
				print("ATORADA ", x.id)
				break
		print("SECUNDARIA ", x.id, " p ", e.p, " sec ", Partida.v.get("sec_" + x.id, ""))
	print("SECUNDARIAS FIN ", hechas(s.v))
