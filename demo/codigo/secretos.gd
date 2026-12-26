extends RefCounted
class_name Secretos
## Los 25 secretos: 20 de secretos.json y las 5 huellas de Julian. No salen en ninguna lista de pendientes ni llevan
## flecha: las pistas se oyen en "Se dice en el campus". Estado: v.secretos = {id: 1}, v.secretos_et = {id: [etapa, dia]}

static var _usos := {}
static var _cosas := []

static func todos() -> Array:
	return Datos.de("secretos").secretos

static func hechos(v: Dictionary) -> Dictionary:
	return Datos.get_dict(v, "secretos")

static func cuantos(v: Dictionary) -> int:
	return hechos(v).size() + int(Partida.num("rastros"))

static func _et(v: Dictionary, id: String) -> Array:
	return Datos.get_dict(v, "secretos_et").get(id, [0, -99])

static func se_ve(s: Semestre, x: Dictionary) -> bool:
	var v: Dictionary = s.v
	var di := int(v.dia)
	if hechos(v).has(x.id) or di < 5:
		return false
	var h := s.campus.hora()
	if x.has("h") and (h < float(x.h[0]) or h > float(x.h[1])):
		return false
	if x.get("nieve", false) and Calendario.estacion(di).nieve < 0.3:
		return false
	if di < int(x.get("desde", 0)):
		return false
	if x.has("etapas"):
		return di >= int(_et(v, x.id)[1]) + 24
	if x.has("diario"):
		return int(_et(v, x.id)[0]) >= int(x.diario)
	return true

static func poner(s: Semestre) -> void:
	for k in _usos:
		s.d.usos.erase(_usos[k])
	_usos.clear()
	for n in _cosas:
		if is_instance_valid(n):
			n.queue_free()
	_cosas.clear()
	if s.d.j.dentro or s.campus == null or not s.campus.activo:
		return
	for x in todos():
		if not se_ve(s, x):
			continue
		var p: Array = x.p if not x.has("etapas") else x.etapas[int(_et(s.v, x.id)[0])][1]
		var q := s.campus._libre(Vector3(p[0], 0, p[1]))
		_usos[x.id] = s.d.uso(q, 1.7, "Mirar de cerca")
		if x.has("prop"):
			var n := _prop(str(x.prop))
			s.d.add_child(n)
			n.position = q
			n.rotation.y = float(hash(x.id) % 60) / 10.0
			_cosas.append(n)

## Pasar por la reja en dias distintos. Se llama seguido desde el campus
static func paso(s: Semestre) -> void:
	for x in todos():
		if not x.has("diario") or hechos(s.v).has(x.id):
			continue
		var e := _et(s.v, x.id)
		var a := s.d.j.global_position
		if int(e[1]) != int(s.v.dia) and Vector2(a.x - x.p[0], a.z - x.p[1]).length() < 14.0:
			Datos.get_dict(s.v, "secretos_et")[x.id] = [int(e[0]) + 1, int(s.v.dia)]
			if int(e[0]) + 1 >= int(x.diario):
				poner(s)

static func al_usar(s: Semestre, u) -> bool:
	for k in _usos:
		if u == _usos[k]:
			_ve(s, k)
			return true
	return false

static func _ve(s: Semestre, id: String) -> void:
	var v: Dictionary = s.v
	var x: Dictionary = todos().filter(func(z): return z.id == id)[0]
	s.campus._pausa += 1
	var t: String = x.texto
	var fin := true
	if x.has("etapas"):
		var e := _et(v, id)
		t = x.etapas[int(e[0])][0]
		fin = int(e[0]) + 1 >= x.etapas.size()
		Datos.get_dict(v, "secretos_et")[id] = [int(e[0]) + 1, int(v.dia)]
	if fin:
		hechos(v)[id] = 1
	s.d.son.toca("papel", -8)
	await s._aviso(x.titulo, t + ("\n\nSecreto %d de 25" % cuantos(v) if fin else ""))
	s.campus._pausa -= 1
	poner(s)
	Premios.revisa(s)
	s.d.libre(true)
	Partida.guardar()

## Una pista por semana, en lo que se dice en el campus
static func rumor(v: Dictionary, d: int) -> void:
	if d < 7 or d % 5 != 2:
		return
	var l := todos().filter(func(x): return not hechos(v).has(x.id) and d >= int(x.get("desde", 0)) - 3 and (not x.get("nieve", false) or Calendario.estacion(d).nieve >= 0.3))
	if l.is_empty():
		return
	Vida.estado(v).noticias.push_front([d, l[int(Vida.azar(d, 313) * l.size()) % l.size()].pista])

static func _prop(q: String) -> Node3D:
	var o := Obra.new("Secreto", 4)
	o.en(Vector3(0, 0.03, 0))
	match q:
		"papel": o.caja("liso", Vector3.ZERO, Vector3(0.16, 0.006, 0.11), Color("f2e8d0"))
		"piedras":
			for i in 5: o.cil("liso", Vector3(i * 0.07 - 0.14, 0, 0), 0.022, 0.012, 0.035, Color("4a4a4e"), 10)
		"barco":
			o.caja("liso", Vector3.ZERO, Vector3(0.2, 0.05, 0.07), Color("f5f1e6"))
			o.caja("liso", Vector3(0, 0.05, 0), Vector3(0.05, 0.08, 0.03), Color("f5f1e6"))
		"llave":
			o.cil("laton", Vector3.ZERO, 0.02, 0.02, 0.22, Color("8a5a34"), 10)
			o.caja("laton", Vector3(0.05, 0.18, 0), Vector3(0.12, 0.035, 0.035), Color("8a5a34"))
		"libro": o.libros(Vector3.ZERO, 0.05, 0.2)
		"tigre":
			o.cil("tela", Vector3.ZERO, 0.09, 0.07, 0.2, Color("e0832a"), 14)
			o.cil("tela", Vector3(0, 0.2, 0), 0.075, 0.05, 0.12, Color("e0832a"), 14)
			for i in 3: o.cil("liso", Vector3(0, 0.05 + i * 0.05, 0), 0.0915 - i * 0.004, 0.0905 - i * 0.004, 0.012, Color("201a16"), 14)
		"pan": o.caja("liso", Vector3(0, 0.0, 0), Vector3(0.13, 0.02, 0.13), Color("c98a4a"))
		"zapato":
			o.caja("piel", Vector3.ZERO, Vector3(0.09, 0.06, 0.26), Color("6a4030"))
			o.caja("piel", Vector3(0, 0.06, 0.07), Vector3(0.085, 0.06, 0.11), Color("6a4030"))
		"ardilla":
			o.cil("tela", Vector3.ZERO, 0.055, 0.035, 0.13, Color("8a6242"), 12)
			o.cil("tela", Vector3(0, 0.12, 0.02), 0.035, 0.02, 0.06, Color("8a6242"), 12)
			o.cil("tela", Vector3(0, 0.02, -0.09), 0.03, 0.05, 0.2, Color("a07850"), 12)
	return o.fin()

## Prueba: visita todos con el dia y la hora que piden
static func piloto(s: Semestre) -> void:
	for vuelta in 12:
		for x in todos():
			s.v.dia = maxi(int(x.get("desde", 0)), 166 if x.get("nieve", false) else 12 + vuelta * 25) % 240
			s.v.erase("hoy")
			s.campus.amanecer()
			if not s.v.has("hoy"): continue
			if x.has("h"): s.v.hoy.h = maxf(7.0, x.h[0])
			if x.has("diario"):
				s.d.j.llevar(Vector3(x.p[0] + 5, 0.1, x.p[1]), 0.0)
				paso(s)
			poner(s)
			if _usos.has(x.id):
				var pt: Vector3 = _usos[x.id].n
				var ca := Rutas.camino(s.d.m.punto("puerta_dormitorio") + Vector3(-3, 0, 2), pt)
				var f: float = INF if ca.is_empty() else Vector2(ca[-1].x - pt.x, ca[-1].z - pt.z).length()
				if f > 2.5: print("  LEJOS ", x.id, " ", pt, " ", f)
				s.d.j.llevar(pt + Vector3(0.8, 0.1, 0.6), 0.0)
				if x.id in ["mono", "zapatero", "sillas", "tigre", "reja"] and OS.has_environment("FOTOS"):
					s.d.j.cuerpo.rotation.y = s.d.mirar_hacia(s.d.j.global_position, pt)
					await s.get_tree().create_timer(0.5).timeout
					await s._foto("secreto_" + x.id)
				await _ve(s, x.id)
	print("SECRETOS FIN ", hechos(s.v).size(), " faltan ", todos().filter(func(x): return not hechos(s.v).has(x.id)).map(func(x): return x.id))
