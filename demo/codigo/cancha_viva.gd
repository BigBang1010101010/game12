extends Node3D
## Un partido visto desde la grada: el marcador es el de Partidos (ya iba corriendo antes de que
## llegaras) y en la cancha los dos equipos lo representan. Los jugadores y el publico son los
## estudiantes que caminan por el campus, prestados mientras dura.

var s: Semestre
var p: Dictionary
var jug := []            # {n, eq, base, meta, vel}
var balon: MeshInstance3D
var tablero: Label3D
var _prest := []
var _due := 0
var _t := 0.0
var _pase := 0.0
var _ini := Vector3.ZERO
var _fin := Vector3.ZERO
var _alto := 1.0
var _u := 1.0
var medio := Vector2(7.0, 13.0)
var minu := 0.0
var _apoyo := 0
var _tiro := -1.0        # segundos desde que salio el tiro
var _arco := Vector3.ZERO
var _anota := 0
var _animo := 0.0
var _lejos: ShaderMaterial
var letrero: Label

func preparar(sem: Semestre, partido: Dictionary) -> void:
	s = sem
	p = partido
	var duela: bool = p.sala == "cancha"
	medio = Vector2(6.6, 12.6) if duela else Vector2(18.0, 24.0)
	var pool := s.d.gente.lista.duplicate()
	var aqui: Array = Vida.en(s.v, "partido:" + str(p.id), s.campus.dia(), int(s.campus.hora()))
	var por := 5 if duela else 7
	# jugadores: equipo de mujeres o de hombres, no revueltos
	var gen: String = "m" if p.dep == "fútbol americano" or hash(str(p.id)) % 2 == 0 else "f"
	pool = pool.filter(func(e): return e.p.genero == gen) + pool.filter(func(e): return e.p.genero != gen)
	for i in por * 2:
		if pool.is_empty():
			break
		var e: Dictionary = pool.pop_front()
		var q := _presta(e)
		var eq := i % 2
		q.uniformar("pista", ["8b1e2d", "e8e6df"][eq], ["23262e", "2f4a6e"][eq], true)
		var k := i / 2
		var b := Vector3(lerpf(-medio.x * 0.8, medio.x * 0.8, float(k % 3) / 2.0), 0.05, (0.25 + 0.6 * float(k) / por) * medio.y * (1.0 if eq == 0 else -1.0))
		q.position = b
		q.rotation.y = 0.0 if eq == 0 else PI
		jug.append({"n": q, "eq": eq, "base": b, "meta": b, "vel": 3.4 + 0.3 * (i % 4)})
	# publico en las gradas
	var k := 0
	for e in pool:
		var q := _presta(e)
		if duela:
			var fila := k % 3
			q.position = Vector3(9.0 + (1 + fila * 2) * 0.7 - 0.1, (1 + fila * 2) * 0.42 + 0.42 - 0.40, -4.4 + float(k / 3) * 1.15)
			q.rotation.y = PI / 2
		else:
			var fila := k % 3
			q.position = Vector3(25.0 + 6.0 + (2 + fila * 2) * 0.8 - 0.15, (2 + fila * 2) * 0.55 + 0.55 - 0.42, -5.0 + float(k / 3) * 1.2)
			q.rotation.y = PI / 2
		q.tocar("SentadoHablar" if k % 3 == 1 else "Sentado", 0.0)
		q.anim.seek(Vida.azar(k, 3) * 3.0)
		k += 1
	_publico(duela)
	balon = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.125 if duela else 0.13
	sm.height = sm.radius * (2.0 if p.dep != "fútbol americano" else 3.0)
	balon.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("d0651f") if duela else (Color("7a4426") if p.dep == "fútbol americano" else Color("f2f0ea"))
	mt.roughness = 0.75
	balon.material_override = mt
	add_child(balon)
	tablero = Label3D.new()
	tablero.font = s.ui.serif
	tablero.font_size = 160
	tablero.pixel_size = 0.0036 if duela else 0.0125
	tablero.outline_size = 0
	tablero.modulate = Color("ffcf7a")
	tablero.position = Vector3(-14.6, 6.4, 0) if duela else Vector3(-44.0, 19.5, -6)
	tablero.rotation.y = PI / 2
	var fondo := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.2, 2.6, 9.0) if duela else Vector3(0.6, 7.6, 27.0)
	fondo.mesh = bm
	var mf := StandardMaterial3D.new()
	mf.albedo_color = Color("191413")
	fondo.material_override = mf
	fondo.position = tablero.position + Vector3(-0.16 if duela else -0.5, 0, 0)
	add_child(fondo)
	add_child(tablero)
	minu = Partidos.minuto(p, s.campus.hora())
	_pinta()
	s.d.ui.nota("%s. Hay %d de tu generación en las gradas." % [p.titulo, aqui.size()])

## La grada de enfrente: gente retratada (publico.png), cientos en un solo dibujo
## Solo la grada llena, para una escena de la historia
static func grada_llena(sala: Node3D) -> void:
	var c = load("res://demo/codigo/cancha_viva.gd").new()
	c.p = {"rival": "Yale", "dia": 75}
	c.set_process(false)
	sala.add_child(c)
	c._publico(false)
	# la grada donde estas tu tambien se llena, menos el hueco de tu grupo
	var o: MultiMeshInstance3D = c.get_child(c.get_child_count() - 1)
	var g := MultiMeshInstance3D.new()
	g.multimesh = o.multimesh.duplicate()
	g.rotation.y = PI
	g.position.z = 20.0
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in g.multimesh.instance_count:
		var q := g.multimesh.get_instance_transform(i).origin
		if absf(20.0 - q.z) < 3.4 and absf(-q.x - 38.0) < 2.2:
			g.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), q))
	c.add_child(g)

func _publico(duela: bool) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.125, 1.5)
	q.center_offset = Vector3(0, 0.75, 0)
	_lejos = ShaderMaterial.new()
	_lejos.shader = load("res://demo/codigo/publico.gdshader")
	_lejos.set_shader_parameter("gente", load(Arte.textura("publico.png")))
	q.material = _lejos
	var l := []
	var filas := 8 if duela else 20
	var largo := 25.0 if duela else 104.0
	# llena mas o menos segun el partido (el rival de siempre llena el estadio)
	var lleno := 0.94 if p.rival == "Yale" else 0.55 + 0.3 * Vida.azar(int(p.get("dia", 1)), 77)
	for f in range(1, filas):
		var n := int(largo / 0.62)
		for i in n:
			var a := Vida.azar(f * 400 + i, 11, 5)
			# hay huecos por grupos, no parejos
			if a > lleno * (0.75 + 0.5 * Vida.azar(f * 40 + i / 5, 12, 5)):
				continue
			var z := -largo / 2 + i * 0.62 + a * 0.2
			var x := -(9.0 + f * 0.7) if duela else -(31.0 + f * 0.8)
			var y := f * 0.42 if duela else f * 0.55
			l.append([Vector3(x + (0.55 if duela else 0.6), y - 0.02, z + (0.0 if duela else 10.0)), Vida.azar(f * 400 + i, 13, 5), Vida.azar(f * 400 + i, 14, 5)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.95 + 0.08 * l[i][2])), l[i][0]))
		mm.set_instance_custom_data(i, Color(l[i][1], l[i][2], 0, 0))
	var g := MultiMeshInstance3D.new()
	g.multimesh = mm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)

func _presta(e: Dictionary) -> Persona:
	var q: Persona = e.p
	_prest.append([e, q.position, q.rotation.y, q.atuendo.duplicate()])
	q.reparent(self, false)
	q.visible = true
	q.process_mode = Node.PROCESS_MODE_INHERIT
	return q

func recoger() -> void:
	var i := 0
	for x in _prest:
		var q: Persona = x[0].p
		if i < jug.size():
			q.cuerpo.get_surface_override_material(0).set_shader_parameter("con_uniforme", false)
			q.ponerse(x[3])
		i += 1
		q.reparent(s.d.gente, false)
		q.position = x[1]
		q.rotation.y = x[2]
		if x[0].tipo == "grupo":
			q.tocar(x[0].base, 0.0)
		else:
			x[0].ruta = PackedVector3Array()
			x[0].i = 0
			q.tocar("Quieto", 0.0)
	_prest.clear()

## Un tiro que entra (basquetbol)
func tirar(eq: int) -> void:
	if _tiro >= 0.0 or p.sala != "cancha":
		return
	for i in jug.size():
		if jug[i].eq == eq:
			var z0: float = -13.7 if eq == 0 else 13.7
			if absf(jug[i].n.position.z - z0) < 9.0:
				_ini = jug[i].n.position + Vector3(0, 2.0, 0)
				_arco = Vector3(0, 3.05, z0)
				_anota = eq
				_tiro = 0.0
				return

func _pinta() -> void:
	var m := Partidos.marcador(s.v, p, minu)
	if letrero:
		letrero.text = "Harvard  %d     %s  %d" % [m[0], p.rival, m[1]]
	tablero.text = "HARVARD  %d    %s  %d\n%s" % [m[0], str(p.rival).to_upper(), m[1], Partidos.estado(p, float(p.h) + minu / 60.0 * float(p.dura))]

func _process(dt: float) -> void:
	_t += dt
	_pase -= dt
	_u = minf(1.0, _u + dt * 1.8)
	if jug.is_empty():
		return
	var duela: bool = p.sala == "cancha"
	_animo = maxf(0.0, _animo - dt * 0.35)
	_lejos.set_shader_parameter("animo", minf(1.0, _animo))
	if _pase <= 0.0 and _tiro < 0.0:
		# otro toma la pelota y los demas se mueven con la jugada
		_pase = 1.1 + Vida.azar(int(_t * 10.0), 4) * 1.5
		_ini = balon.position
		var eq: int = jug[_due].eq
		if Vida.azar(int(_t * 10.0), 5) < 0.16:
			eq = 1 - eq
		var c := range(jug.size()).filter(func(i): return jug[i].eq == eq and i != _due)
		_due = c[int(Vida.azar(int(_t * 10.0), 6) * c.size()) % c.size()]
		_u = 0.0
		_alto = 1.2 if duela else 3.4
		var lado := -1.0 if eq == 0 else 1.0
		for i in jug.size():
			var a := Vida.azar(i, int(_t * 3.0), 2)
			var b := Vida.azar(i, int(_t * 3.0), 3)
			var z := lado * medio.y * (0.15 + 0.7 * b) if jug[i].eq == eq else lado * medio.y * (0.35 + 0.55 * b)
			jug[i].meta = Vector3(lerpf(-medio.x, medio.x, a), 0.05, z)
	for x in jug:
		var q: Persona = x.n
		var m: Vector3 = x.meta - q.position
		m.y = 0
		if m.length() > 0.4:
			q.position += m.normalized() * x.vel * dt
			q.rotation.y = lerp_angle(q.rotation.y, atan2(-m.x, -m.z), clampf(dt * 7.0, 0, 1))
			q.tocar("Trotar", 0.2, x.vel / 4.0)
		else:
			q.tocar("Quieto", 0.25)
			var h := balon.position - q.position
			q.rotation.y = lerp_angle(q.rotation.y, atan2(-h.x, -h.z), clampf(dt * 4.0, 0, 1))
	var due: Persona = jug[_due].n
	var mano := due.position + due.basis * Vector3(0.22, 0, -0.35)
	mano.y = 0.95 + (absf(sin(_t * 7.0)) * -0.75 + 0.1 if duela and _u >= 1.0 else 0.15)
	if p.dep == "futbol":
		mano.y = 0.16
	_fin = mano
	if _tiro >= 0.0:
		# el tiro que vale: sube al aro, cae por la red y saca el otro equipo
		_tiro += dt
		var k := minf(1.0, _tiro / 0.95)
		balon.position = _ini.lerp(_arco, k) + Vector3(0, sin(k * PI) * 1.7, 0)
		if _tiro > 0.95:
			balon.position = _arco + Vector3(0, -5.0 * pow(_tiro - 0.95, 2.0) * 1.4, 0)
			balon.position.y = maxf(balon.position.y, 0.13)
			if _animo < 0.3 and _anota == 0:
				_animo = 1.3
		if _tiro > 1.9:
			_tiro = -1.0
			for i in jug.size():
				if jug[i].eq != _anota:
					_due = i
					break
			_ini = balon.position
			_u = 0.0
			_alto = 0.6
			_pase = 1.4
	else:
		balon.position = _ini.lerp(_fin, _u) + Vector3(0, sin(_u * PI) * _alto, 0) if _u < 1.0 else _fin
	# camara desde la grada, siguiendo la jugada con calma
	var cam := s.d.cine
	var o: Vector3 = get_parent().position
	var ojo := Vector3(10.4, 3.3, 0.0) if duela else Vector3(33.0, 6.4, 0.0)
	var mira := o + Vector3(balon.position.x * 0.35 - (1.5 if duela else 0.0), 1.15, balon.position.z * 0.86)
	if cam.has_meta("mira"):
		mira = (cam.get_meta("mira") as Vector3).lerp(mira, clampf(dt * 1.6, 0, 1))
	cam.set_meta("mira", mira)
	ojo.z = (mira.z - o.z) * 0.62
	cam.look_at_from_position(o + ojo, mira)
	cam.fov = 40 if duela else 24

## Corre el partido hasta el final (o hasta que te vayas). Un minuto de juego dura un poco mas de un segundo.
func ver() -> void:
	var ui := s.ui
	var l := Partidos.jugadas(s.v, p)
	var k := 0
	while k < l.size() and l[k][0] <= minu:
		k += 1
	var caja := HBoxContainer.new()
	caja.position = Vector2(60, ui.raiz.size.y - 90)
	ui.raiz.add_child(caja)
	var irse := [false]
	var b1 := ui.boton("Gritar por Harvard", func():
		_apoyo += 1
		_animo = maxf(_animo, 0.9)
		s.d.son.toca("toque", -2)
		if _apoyo % 4 == 1:
			ui.flota(["¡Vamos, Crimson!", "¡De-fen-sa!", "¡Eso!", "¡Otra, otra!"][(_apoyo / 4) % 4], 0.5, 0.7, Color("e39a8e"), 0.9, 30), 19)
	var b2 := ui.boton("Irte", func(): irse[0] = true, 19)
	caja.add_child(b1)
	caja.add_child(b2)
	letrero = Label.new()
	letrero.add_theme_font_override("font", ui.serif)
	letrero.add_theme_font_size_override("font_size", 30)
	letrero.add_theme_color_override("font_color", Color("f6e7c8"))
	letrero.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	letrero.add_theme_constant_override("shadow_outline_size", 6)
	letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letrero.size = Vector2(ui.raiz.size.x, 40)
	letrero.position = Vector2(0, 22)
	letrero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(letrero)
	_pinta()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var antes := minu
	var hora0 := int(s.v.hoy.h)
	while minu < 60.0 and not irse[0]:
		await get_tree().process_frame
		if ui.en_pausa:
			continue
		minu += get_process_delta_time() * (0.85 if not s.auto else 40.0)
		while k < l.size() and l[k][0] <= minu:
			var j: Array = l[k]
			var m := Partidos.marcador(s.v, p, l[k][0])
			tirar(j[1])
			if p.dep != "básquetbol":
				_animo = 1.4 if j[1] == 0 else 0.4
			if p.dep != "básquetbol" or k % 5 == 0 or l[k][0] > 54.0:
				ui.flota("%s de %s   %d a %d" % [Semestre._mayus(str(j[3])), "Harvard" if j[1] == 0 else p.rival, m[0], m[1]], 0.5, 0.2, Color("f2c9c0") if j[1] == 0 else Interfaz.GRIS, 1.4, 28)
				s.d.son.toca("toque", -4)
			k += 1
		if int(minu * 2.0) != int(antes * 2.0):
			_pinta()
		# el reloj del dia avanza con el partido
		var h := int(float(p.h) + minu / 60.0 * float(p.dura))
		while int(s.v.hoy.h) < h and not s.v.hoy.fin:
			Dia.hora(s.v, s.v.hoy, s.rng, "partido")
		antes = minu
	if minu >= 60.0:
		_pinta()
	if s.auto:
		await s._foto("partido")
	caja.queue_free()
	letrero.queue_free()
	letrero = null
	if int(s.v.hoy.h) == hora0 and not s.v.hoy.fin:
		Dia.hora(s.v, s.v.hoy, s.rng, "partido")
	s.campus.frac = 0.1
	var f := Partidos.marcador(s.v, p, minu)
	Cuerpo.cambia(s.v, "estres", -5.0 - minf(6.0, _apoyo * 0.4))
	var g: bool = f[0] > f[1]
	Telefono.publicable(s.v, "Estuve en el %d a %d contra %s." % [f[0], f[1], p.rival])
	await s._aviso("%d a %d" % f if minu >= 60.0 else "Te vas antes", ("Ganó Harvard. Sales con la voz perdida y abrazas a alguien que no conoces." if g else "Perdió Harvard. En el camino de regreso todos son entrenadores.") if minu >= 60.0 else "El marcador iba %d a %d. Afuera todavía se oyen los gritos." % f)
