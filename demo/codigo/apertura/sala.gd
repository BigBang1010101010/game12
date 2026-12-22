extends RefCounted
## Apertura, fase "sala". La crea y la corre apertura.gd.

var a: Apertura
var juguetes := {}
var _mira := Vector2.ZERO
var _raton := Vector2(640, 360)
var _sobre := ""
var _elegido := ""
var _pista: Label
var _gateo := false
signal _toco(n: String)


func correr() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.86, 0.72)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 0.9
	a._nuevo_mundo(env)
	# la sala ya viene horneada con su luz: sin la gradacion de color encima
	env.adjustment_enabled = false
	a.cam.fov = 62.0
	a.post.set_shader_parameter("sueno", 0.55)
	a.post.set_shader_parameter("vineta", 0.5)
	a.post.set_shader_parameter("calor", Color(1.0, 0.97, 0.92))
	a.post.set_shader_parameter("contraste", 1.0)
	a.post.set_shader_parameter("blanco", 0.0)
	var casa: Node3D = load("res://demo/apertura/casa.glb").instantiate()
	a.mundo.add_child(casa)
	for mi in casa.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.get_active_material(s)
			if m is StandardMaterial3D:
				m = m.duplicate()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mi.set_surface_override_material(s, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_afuera()
	_retratos()
	# el sol de la tarde que entra por la ventana (el mismo con el que se horneo la sala)
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.82, 0.62)
	sol.light_energy = 0.7
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 8.0
	sol.look_at_from_position(Vector3.ZERO, Vector3(0.42, -0.62, 1.0))
	a.mundo.add_child(sol)
	_rayos()
	var todos: Node3D = load("res://demo/apertura/juguetes.glb").instantiate()
	a.mundo.add_child(todos)
	for n in a.cfg.juguetes:
		var j: Node3D = todos.find_child(n, true, false)
		if j == null:
			continue
		var info: Array = a.cfg.juguetes[n]
		j.position = a._v(info[0])
		j.rotation.y = deg_to_rad(info[1])
		juguetes[n] = j
	# sin un cielo que reflejar, el metal se ve negro: se vuelve laton mate
	for mi in todos.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var mt = mi.mesh.surface_get_material(s)
			if mt is StandardMaterial3D and mt.metallic > 0.5:
				var c: StandardMaterial3D = mt.duplicate()
				c.metallic = 0.3
				c.roughness = 0.4
				mi.set_surface_override_material(s, c)
	var pel: Node3D = todos.find_child("Peluca", true, false)
	if pel:
		pel.visible = false
		juguetes["_peluca"] = pel
	a.pantalla.modulate = Color(0, 0, 0, 1)
	a.d.son.ambientes({"casa": -16.0, "aves_viento": -30.0}, 2.0)
	a.d.son.musica("cajita", -14.0, true, 0.5)
	_raton = Vector2(640, 360)
	var w := a.create_tween()
	w.tween_property(a.pantalla, "modulate", Color.WHITE, 2.5)
	await a._titulo_suave(a.cfg.titulos.sala)
	_pista = a.ui.etiqueta(a.cfg.titulos.sala_pista, 26, Interfaz.CREMA, true)
	a.ui._sombra(_pista)
	_pista.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_pista.position.y = 30
	a.hud.add_child(_pista)
	a._foto_robot("sala")
	if a.auto:
		_auto_juguete.call_deferred()
	while _elegido == "":
		var n: String = await _toco
		var h: String = a.cfg.juguetes[n][3]
		if h == "":
			_pista.text = a.cfg.nada.get(n, "")
			a.d.son.toca("toque", -12, 0.7)
			var j: Node3D = juguetes[n]
			var t := a.create_tween()
			t.tween_property(j, "position:y", 0.06, 0.15).set_trans(Tween.TRANS_QUAD)
			t.tween_property(j, "position:y", 0.012, 0.3).set_trans(Tween.TRANS_BOUNCE)
			continue
		_elegido = h
	Partida.v.historia = _elegido
	await _gatear()
	await _revelar()


func _auto_juguete() -> void:
	var auto_cfg := OS.get_environment("AUTO").split(",")
	await a._espera(2.0)
	for n in a.cfg.juguetes:
		if a.cfg.juguetes[n][3] == auto_cfg[0]:
			_toco.emit(n)
			return


func _afuera() -> void:
	# lo que se ve por la ventana: el parque, fuera de foco
	var q := MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = Vector2(9.0, 4.5)
	q.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://demo/apertura/ventana.jpg")
	m.albedo_color = Color(1.25, 1.2, 1.1)
	q.material_override = m
	q.position = a._v(a.cfg.sala.ventana_fondo)
	a.mundo.add_child(q)


func _retratos() -> void:
	# tus papas, enmarcados arriba del sillon
	var marco_m := StandardMaterial3D.new()
	marco_m.albedo_color = Color(0.28, 0.17, 0.1)
	marco_m.roughness = 0.4
	for i in 2:
		var id: String = a._m().id if i == 0 else a._p().id
		var f := Node3D.new()
		f.position = a._v(a.cfg.sala.retrato_mama if i == 0 else a.cfg.sala.retrato_papa)
		f.rotation.y = -PI * 0.5
		f.rotation.z = deg_to_rad(1.5 - i * 3.0)
		a.mundo.add_child(f)
		var marco := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.36, 0.44, 0.025)
		marco.mesh = b
		marco.material_override = marco_m
		f.add_child(marco)
		var foto := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.29, 0.36)
		foto.mesh = q
		foto.position.z = 0.014
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = load("res://demo/apertura/padres/%s.jpg" % id)
		fm.roughness = 0.2
		foto.material_override = fm
		f.add_child(foto)


func _rayos() -> void:
	# haces de luz con polvo: planos suaves que suman luz
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.6, 0.0))
	g.add_point(0.4, Color(1, 0.85, 0.6, 0.035))
	g.set_color(1, Color(1, 0.85, 0.6, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 8
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = t
	m.disable_receive_shadows = true
	var dirr := Vector3(0.42, -0.62, 1.0).normalized()
	for k in 0:
		var q := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(0.3, 3.2)
		q.mesh = pm
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var arriba := Vector3(-1.45 + k * 0.42, 1.85, -2.75)
		var centro := arriba + dirr * 1.6
		q.look_at_from_position(centro, centro + Vector3(0.3, 0, 1).normalized() * (1 if k % 2 else -1), dirr)
		a.mundo.add_child(q)
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.9, 0.7, 0.6)
	p.position = Vector3(-0.5, 1.0, -1.6)
	p.gravity = Vector3(0, -0.002, 0)
	p.direction = Vector3(0.3, 0.2, 0.1)
	p.spread = 180.0
	p.initial_velocity_min = 0.005
	p.initial_velocity_max = 0.02
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.006, 0.006)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_texture = a._punto()
	mm.albedo_color = Color(1, 0.9, 0.7, 0.6)
	q2.material = mm
	p.mesh = q2
	a.mundo.add_child(p)


func _marca_sobre() -> void:
	var mejor := ""
	var dist := 1e9
	var esc := Vector2(a.vista.size) / a.pantalla.size
	var r := _raton * esc
	for n in juguetes:
		if n.begins_with("_") or a.cfg.juguetes[n][2] == "" and a.cfg.juguetes[n][3] != "":
			continue
		var j: Node3D = juguetes[n]
		var c := j.global_position + Vector3(0, 0.1, 0)
		if a.cam.is_position_behind(c):
			continue
		var s := a.cam.unproject_position(c)
		var lim := 70.0 / maxf(a.cam.global_position.distance_to(c), 0.5)
		var dd := s.distance_to(r)
		if dd < lim * 1.4 and dd < dist:
			dist = dd
			mejor = n
	if mejor == "":
		for n in ["Mazo"]:
			if juguetes.has(n):
				var s := a.cam.unproject_position(juguetes[n].global_position + Vector3(0, 0.05, 0))
				if s.distance_to(r) < 45:
					mejor = "Balanza"
	if mejor != _sobre:
		_sobre = mejor
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if mejor != "" else Input.CURSOR_ARROW)
		if _pista and mejor != "" and a.cfg.juguetes[mejor][2] != "":
			_pista.text = a.cfg.juguetes[mejor][2]


func _gatear() -> void:
	_gateo = true
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_pista.text = ""
	var n := ""
	for k in a.cfg.juguetes:
		if a.cfg.juguetes[k][3] == _elegido and a.cfg.juguetes[k][2] != "":
			n = k
	var j: Node3D = juguetes[n]
	var desde := a.cam.global_position
	var meta := j.global_position + (desde - j.global_position).normalized() * 0.45
	meta.y = 0.42
	var w := a.create_tween()
	w.tween_method(func(t: float):
		var p := desde.lerp(meta, t)
		p.y += 0.035 * absf(sin(t * 18.0)) - 0.2 * t
		a.cam.look_at_from_position(p, j.global_position + Vector3(0, 0.08, 0)), 0.0, 1.0, 2.6 if not a.auto else 0.8).set_trans(Tween.TRANS_SINE)
	w.parallel().tween_property(a.post, "shader_parameter/sueno", 1.4, 2.6)
	await w.finished
	await a._espera(0.4)


func _revelar() -> void:
	# el niño, visto desde afuera, con lo que eligió
	var w := a.create_tween()
	w.tween_property(a.post, "shader_parameter/blanco", 1.0, 0.6)
	await w.finished
	var g: String = Partida.v.genero
	var nino: Node3D = load("res://demo/apertura/nino_%s.glb" % g).instantiate()
	a.mundo.add_child(nino)
	nino.position = a._v(a.cfg.sala.nino)
	_vestir_nino(nino)
	var cuello: Node3D = nino.find_child("ancla_cuello", true, false)
	var cabeza: Node3D = nino.find_child("ancla_cabeza", true, false)
	# lo elegido, frente a él
	for k in juguetes:
		if k.begins_with("_"):
			continue
		var info: Array = a.cfg.juguetes[k]
		if info[3] != "" and info[3] != _elegido:
			juguetes[k].visible = false
		if info[3] == _elegido:
			var j: Node3D = juguetes[k]
			j.position = nino.position + a._v(a.cfg.sala.juguete_junto_nino if k != "Mazo" else a.cfg.sala.mazo_junto_nino)
			j.rotation.y = deg_to_rad(-35.0 if k != "Mazo" else 60.0)
	a.cam.fov = 40.0
	var o := nino.position + a._v(a.cfg.sala.camara_revelar_desde)
	var mira := nino.position + Vector3(0, 0.3, 0)
	a.cam.look_at_from_position(o, mira)
	var w2 := a.create_tween()
	w2.tween_property(a.post, "shader_parameter/blanco", 0.0, 1.2)
	w2.parallel().tween_property(a.post, "shader_parameter/sueno", 0.4, 1.2)
	var fin := nino.position + a._v(a.cfg.sala.camara_revelar_hasta)
	a.cam.create_tween().tween_method(func(t: float): a.cam.look_at_from_position(o.lerp(fin, t), mira), 0.0, 1.0, 6.0)
	await a._espera(1.4 if not a.auto else 0.4)
	a.d.son.toca("destello", -8)
	await _accesorio(nino, cuello, cabeza)
	a._foto_robot("eleccion")
	var l := a.ui.etiqueta(a.cfg.despues[_elegido], 30, Interfaz.CREMA, true)
	a.ui._sombra(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.position.y -= 80
	l.modulate.a = 0.0
	a.hud.add_child(l)
	var w3 := a.create_tween()
	w3.tween_property(l, "modulate:a", 1.0, 1.0)
	await w3.finished
	await a._o_clic(5.0 if not a.auto else 0.5)
	var w4 := a.create_tween()
	w4.tween_property(l, "modulate:a", 0.0, 0.8)
	w4.parallel().tween_property(a.pantalla, "modulate", Color.BLACK, 1.6)
	a.d.son.musica("", -14.0, true, 1.6)
	a.d.son.ambientes({}, 1.6)
	await w4.finished
	l.queue_free()
	if _pista:
		_pista.queue_free()


func _vestir_nino(nino: Node3D) -> void:
	var r := a._raza()
	var mel := a._melanina()
	var tinte := Color(Partida.v.get("tinte", "33415c"))
	for mi in nino.find_children("*", "MeshInstance3D", true, false):
		for i in 3:
			var k: int = mi.find_blend_shape_by_name(["asiatico", "caucasico", "africano"][i])
			if k >= 0:
				mi.set_blend_shape_value(k, float(r[i]))
		var m = mi.get_active_material(0)
		var tex: Texture2D = m.albedo_texture if m is StandardMaterial3D else null
		if mi.name == "Cuerpo":
			var s := ShaderMaterial.new()
			s.shader = load("res://demo/codigo/piel.gdshader")
			var gx := String(Partida.v.genero)
			var cual := "asia" if float(r[0]) > 0.6 and mel < 0.4 else "claro" if mel < 0.25 else "medio" if mel < 0.52 else "moreno" if mel < 0.75 else "oscuro"
			s.set_shader_parameter("textura", load("res://demo/gente/tex/piel_%s_%s.jpg" % [gx, cual]))
			s.set_shader_parameter("relieve", load("res://demo/gente/tex/piel_relieve.jpg"))
			s.set_shader_parameter("detalle", load("res://demo/personajes/tex/piel_detalle.png"))
			s.set_shader_parameter("zonas", load("res://demo/gente/tex/piel_zonas.png"))
			s.set_shader_parameter("arrugas", 0.0)
			s.set_shader_parameter("poros", 0.08)
			mi.material_override = s
		elif mi.name == "Clothes":
			var s := ShaderMaterial.new()
			s.shader = load("res://demo/codigo/ropa.gdshader")
			s.set_shader_parameter("tela", tex)
			s.set_shader_parameter("tejido", load("res://demo/personajes/tex/tela_detalle.png"))
			s.set_shader_parameter("tinte", tinte)
			s.set_shader_parameter("pantalon", Color(0.45, 0.5, 0.6))
			mi.material_override = s
		elif mi.name in ["Eyes", "Eyebrows", "Eyelashes"] and m is StandardMaterial3D:
			var e: StandardMaterial3D = m.duplicate()
			e.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			e.alpha_scissor_threshold = 0.5
			e.cull_mode = BaseMaterial3D.CULL_DISABLED
			e.roughness = 0.25
			mi.material_override = e
		elif mi.name == "Hair" and m is StandardMaterial3D:
			var h: StandardMaterial3D = m.duplicate()
			h.albedo_color = Color(0.07, 0.05, 0.04) if mel > 0.3 or float(r[0]) > 0.5 else Color(0.35, 0.22, 0.12)
			h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			h.alpha_scissor_threshold = 0.4
			h.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = h


func _accesorio(nino: Node3D, cuello: Node3D, cabeza: Node3D) -> void:
	var brillo := CPUParticles3D.new()
	brillo.amount = 40
	brillo.lifetime = 1.6
	brillo.one_shot = true
	brillo.explosiveness = 0.8
	brillo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	brillo.emission_sphere_radius = 0.12
	brillo.gravity = Vector3(0, 0.05, 0)
	brillo.initial_velocity_min = 0.05
	brillo.initial_velocity_max = 0.25
	brillo.scale_amount_min = 0.5
	brillo.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.025)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_texture = a._punto()
	mm.albedo_color = Color(1, 0.9, 0.55, 1)
	q.material = mm
	brillo.mesh = q
	a.mundo.add_child(brillo)
	var cosa: Node3D
	if _elegido == "medicina":
		cosa = juguetes.Maletin.find_child("Estetoscopio", true, false)
		cosa.reparent(cuello, false)
		cosa.position = a._v(a.cfg.sala.estetoscopio_en_cuello)
		cosa.rotation = Vector3(PI * 0.5, 0, PI)
		cosa.scale = Vector3.ONE * 0.85
	elif _elegido == "derecho":
		cosa = juguetes._peluca
		cosa.visible = true
		cosa.reparent(cabeza, false)
		cosa.position = a._v(a.cfg.sala.peluca_en_cabeza)
		cosa.rotation = Vector3(-0.15, 0, 0)
		cosa.scale = Vector3.ONE * 0.78
	else:
		cosa = juguetes.Cohete
		var c0 := cosa.global_position
		var centro := cabeza.global_position
		var w := cosa.create_tween()
		w.tween_method(func(t: float):
			var a := t * TAU * 1.5
			var p := c0.lerp(centro + Vector3(cos(a) * 0.28, 0.12 + 0.05 * sin(a * 2.0), sin(a) * 0.28), smoothstep(0.0, 0.25, t))
			cosa.global_position = p
			cosa.rotation = Vector3(0.4 * sin(a), -a, 0.25), 0.0, 1.0, 9.0)
		brillo.global_position = c0
		brillo.emitting = true
		await a._espera(1.2)
		return
	brillo.global_position = cosa.global_position
	brillo.emitting = true
	var s0 := cosa.scale
	cosa.scale = s0 * 0.01
	var w2 := a.create_tween()
	w2.tween_property(cosa, "scale", s0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await w2.finished

func cada_cuadro(dt: float) -> void:
	if _gateo or juguetes.is_empty() or a.cam == null or _elegido != "":
		return
	_mira = _mira.lerp((_raton / Vector2(a.get_viewport().get_visible_rect().size) - Vector2(0.5, 0.5)) * Vector2(-0.8, -0.45), minf(dt * 2.0, 1.0))
	var t := Time.get_ticks_msec() * 0.001
	var o: Vector3 = a._v(a.cfg.sala.ojos_nino) + Vector3(0.05 * sin(t * 0.5), 0.012 * sin(t * 1.3), 0)
	var adelante := Vector3(0, -0.22, -1).rotated(Vector3.UP, _mira.x).normalized()
	adelante.y += _mira.y
	a.cam.look_at_from_position(o, o + adelante)
	_marca_sobre()

func entrada(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_raton = ev.position
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_raton = ev.position
		if _sobre != "" and _elegido == "" and not _gateo:
			_toco.emit(_sobre)
