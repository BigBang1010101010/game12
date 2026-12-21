extends Node
## Desarrollo: juega la demo completa con teclas y raton de verdad.
## AUTO=historia,pais,nombre,semilla,politica   politica: primera | ultima | azar | bueno
var d: Director
var cfg := PackedStringArray()
var rng := RandomNumberGenerator.new()
var t := 0.0
var _esp := 0.0
var _ruta := PackedVector3Array()
var _meta := Vector3.INF
var _i := 0
var _w := false
var _fotos := {}
var _quieto := 0.0
var _ult := Vector3.ZERO
var _esc := ""
var _t_esc := 0.0
var _e := false
var _grid: AStarGrid2D
var _grid_de = null
var charla := 0
var _atoros := 0
var _org := Vector3.ZERO
var _f := 1.0
var _adios := false
var hist_tiempo := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cfg = OS.get_environment("AUTO").split(",")
	rng.seed = int(cfg[3])
	Engine.time_scale = float(OS.get_environment("VEL")) if OS.has_environment("VEL") else 3.0
	Partida.cfg.calidad = 0
	if not OS.has_environment("FOTOS"):
		get_viewport().disable_3d = true

func tecla(k: int, si := true, uni := 0) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.unicode = uni
	e.pressed = si
	Input.parse_input_event(e)

func toque(k: int) -> void:
	tecla(k, true)
	tecla(k, false)

func clic(c: Control) -> void:
	clic_en(c.get_global_rect().get_center())

func clic_en(p: Vector2) -> void:
	var q := get_viewport().get_screen_transform() * p
	for s in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = s
		e.position = q
		e.global_position = q
		Input.parse_input_event(e)

func foto(n: String) -> void:
	if _fotos.has(n) or not OS.has_environment("FOTOS"):
		return
	_fotos[n] = 1
	_foto.call_deferred(n)

func _foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("FOTOS") + "/%02d_%s.jpg" % [_fotos.size(), n], 0.88)

func botones(n: Node = null) -> Array:
	return (n if n else d.ui.raiz).find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion())

func camina(si: bool) -> void:
	if si != _w:
		_w = si
		tecla(KEY_W, si)
		tecla(KEY_SHIFT, si)

func _process(dt: float) -> void:
	t += dt
	_esp -= dt
	if _adios:
		return
	if d.escena_actual != _esc:
		if _esc != "":
			print("  %s: %.0f s de juego" % [_esc, t - _t_esc])
		_esc = d.escena_actual
		_t_esc = t
		print("ESCENA ", _esc, "  tunel ", snappedf(Partida.num("tunel"), 0.01))
	if _esp > 0.0 or not d.listo:
		return
	var ui := d.ui
	if ui.firmando:
		if not _e:
			_e = true
			tecla(KEY_E, true)
		foto("firma")
		return
	elif _e:
		_e = false
		tecla(KEY_E, false)
	if ui._hoja:
		camina(false)
		foto("carta_" + str(_fotos.size()))
		_esp = 0.7
		toque.call_deferred(KEY_E)
		return
	if not ui.opciones_visibles.is_empty():
		camina(false)
		charla += 1
		if charla % 6 == 1 or OS.has_environment("TODAS"):
			foto("opciones_" + _esc)
		var i := elige(ui.opciones_visibles)
		if OS.has_environment("VERBO"):
			print("    > ", ui.opciones_visibles[i])
		_esp = 0.35
		toque.call_deferred(KEY_1 + i)
		return
	if ui._panel.visible:
		camina(false)
		if ui._escribiendo or ui._sigue_lbl.visible:
			hist_tiempo += ui._texto.get_total_character_count() / 17.0 * (1.0 if ui._sigue_lbl.visible else 0.0)
			if ui._sigue_lbl.visible and (charla % 5 == 0 or OS.has_environment("TODAS")):
				foto("habla_%s_%s%s" % [_esc, ui.hablante, str(_fotos.size()) if OS.has_environment("TODAS") else ""])
				charla += 1
			_esp = 0.12
			toque.call_deferred(KEY_E)
		return
	if ui.capa_reto.get_child_count() > 0:
		camina(false)
		var r: Node = ui.capa_reto.get_child(ui.capa_reto.get_child_count() - 1)
		if r.has_method("robot"):
			r.robot(self)
		_esp = 0.15
		return
	if d.j and d.j.libre and not ui.ocupado:
		_moverse(dt)
		return
	camina(false)
	_menus()

func _menus() -> void:
	var bs := botones()
	if bs.is_empty():
		return
	if OS.has_environment("EMPIEZA") and _esc == "":
		var h: String = cfg[0]
		Partida.v = {"escena": OS.get_environment("EMPIEZA"), "nombre": cfg[2], "pais": cfg[1], "genero": "m", "cuerpo": "jm2", "historia": h, "tunel": 0.3, "tienes": Partida.historias[h].tienes, "llama": Partida.historias[h].llama, "clase1": "puente", "clase2": "testimonio", "comio": "camila", "dijo": "mentira", "sabe.grace.error": 1, "sabe.walter.creo": 1, "bici": 1}
		_esc = "-"
		d.ui.raiz.get_children().filter(func(x): return x is VBoxContainer and x != d.ui._obj_caja).map(func(x): x.queue_free())
		d.get_children().filter(func(x): return x.get_script() and "maleta" in x.get_script().resource_path).map(func(x): x._orbita = false)
		d.ui.hud(true)
		d.j.visible = true
		d.comenzar()
		_esp = 1.0
		return
	for b in bs:
		if OS.has_environment("CONTINUA") and b.text == "Continuar tu día":
			print("CONTINUA")
			_esp = 2.0
			clic(b)
			return
	for b in bs:
		if b.text in ["Entrar", "Empezar"]:
			foto("portada" if b.text == "Empezar" else "aviso")
			_esp = 1.2
			clic(b)
			return
	for b in bs:
		if b.text == Partida.paises.get(cfg[1], {}).get("lugar", "-") and Partida.v.pais != cfg[1]:
			_esp = 1.5
			clic(b)
			return
		if b.text == Partida.historias.get(cfg[0], {}).get("objeto", "-") and Partida.v.historia != cfg[0]:
			_esp = 1.0
			clic(b)
			return
		if cfg.size() > 5 and b.text == cfg[5] and not _fotos.has("_cuerpo"):
			_fotos["_cuerpo"] = 1
			_esp = 1.0
			clic(b)
			return
	var le := d.ui.raiz.find_children("Nombre", "LineEdit", true, false)
	if not le.is_empty() and le[0].text == "":
		clic(le[0])
		for c in cfg[2]:
			tecla(0, true, c.unicode_at(0))
		_esp = 0.5
		return
	for b in bs:
		if b.name == "Siguiente" or b.text in ["Seguir", "Caminar por el campus sin prisa"]:
			foto("menu_%d" % int(t))
			if b.text.begins_with("Caminar"):
				_adios = true
				print("  cuarto: %.0f s" % (t - _t_esc))
				print("FIN. recordaron=%d oculto=%d tunel=%.2f lectura=%.0f s" % [int(Partida.num("recordaron")), int(Partida.num("oculto")), Partida.num("tunel"), hist_tiempo])
				print("conocen: ", load("res://demo/codigo/resumen.gd").conocen())
				for x in load("res://demo/codigo/resumen.gd").carreras():
					print("carrera: ", x.c.nombre, " | ", load("res://demo/codigo/resumen.gd").razon(x.por))
				await get_tree().create_timer(1.0).timeout
				get_tree().quit()
			_esp = 1.6
			clic(b)
			return

func elige(l: Array) -> int:
	if l[0] == "Otra vez." and cfg[4] != "azar":
		var k := 0 if cfg[4] == "primera" and not _fotos.has("_otra") else 1
		_fotos["_otra"] = 1
		return k
	match cfg[4]:
		"primera": return 0
		"ultima": return l.size() - 1 if l[0] != "Otra vez." else 1
		"bueno":
			for i in l.size():
				for k in ["Déjame ver", "Te cuento", "Contar un poco", "No sé. De verdad", "Creo que me van", "Tengo miedo", "(Le enseñas", "(Corres", "Contar un poco"]:
					if l[i].begins_with(k):
						return i
			return 0 if l[0] != "Otra vez." else 1
	var i := rng.randi() % l.size()
	return i

func _objetivo() -> Vector3:
	var ui := d.ui
	for u in d.usos:
		if u.t.begins_with("Ver qué") and cfg[4] != "ultima":
			return u.n.global_position
	if ui._meta != null:
		return ui._meta.global_position if ui._meta is Node3D else ui._meta
	for u in d.usos:
		if u.t.begins_with("Sentarte con") and cfg[4] == "azar" and rng.randf() < 0.5:
			continue
		return u.n.global_position if u.n is Node3D else u.n
	return Vector3.INF

func _moverse(dt: float) -> void:
	var j := d.j
	# ayudar a Ji-woo si pasa cerca
	if d._cerca and (d.ui._meta == null or _cerca_de(d._cerca) or (d._cerca.t.begins_with("Ver") and cfg[4] != "ultima")):
		camina(false)
		_esp = 0.5
		toque.call_deferred(KEY_E)
		_meta = Vector3.INF
		return
	var m := _objetivo()
	if m == Vector3.INF:
		camina(false)
		return
	m.y = 0
	if m.distance_to(_meta) > 0.5:
		_meta = m
		_ruta = _camino(j.global_position, m)
		_i = 0
		_quieto = 0
	var p := j.global_position
	p.y = 0
	while _i < _ruta.size() - 1 and p.distance_to(_ruta[_i]) < (0.9 if not j.dentro else 0.6):
		_i += 1
	var q: Vector3 = _ruta[_i] if _i < _ruta.size() - 1 else m
	var dir := q - p
	var giro := wrapf(atan2(-dir.x, -dir.z) - j.yaw, -PI, PI)
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(-giro / 0.0026 * minf(1.0, dt * 14.0), 0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.parse_input_event(e)
	camina(absf(giro) < 0.9)
	_quieto = _quieto + dt if p.distance_to(_ult) < 0.02 else 0.0
	_ult = p
	if int(t) % 9 == 0:
		foto("camina_%s_%d" % [_esc, int(t) / 45])
	if _quieto > 4.0:
		print("ATORADO en ", p, " hacia ", q, " meta ", m, " escena ", _esc, " objetivo ", d.ui._obj.text, " cerca ", d._cerca)
		foto("atorado_%d" % int(t))
		_quieto = 0.0
		_meta = Vector3.INF
		_atoros += 1
		if _atoros > 6:
			print("SE RINDE")
			get_tree().quit()
		tecla(KEY_A, true)
		await get_tree().create_timer(0.7).timeout
		tecla(KEY_A, false)

func _cerca_de(u: Dictionary) -> bool:
	var a: Vector3 = u.n.global_position if u.n is Node3D else u.n
	var b: Vector3 = d.ui._meta.global_position if d.ui._meta is Node3D else d.ui._meta
	return Vector2(a.x - b.x, a.z - b.z).length() < 1.0

func _camino(a: Vector3, b: Vector3) -> PackedVector3Array:
	if not d.j.dentro and _esc != "feria":
		var r := Rutas.camino(a, b)
		r.append(b)
		return r
	var de = d.sala.nodo if d.j.dentro else d
	var f := 1.0 if d.j.dentro else 2.0
	_org = Vector3(2985.0, 0, -20.0) if d.j.dentro else Vector3(-30, 0, -195)
	_f = f
	if _grid_de != de:
		_grid_de = de
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(0, 0, 120, 160)
		_grid.cell_size = Vector2(0.25, 0.25) * f
		_grid.offset = Vector2(_org.x, _org.z)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		var q := PhysicsShapeQueryParameters3D.new()
		var s := CylinderShape3D.new()
		s.radius = 0.32
		s.height = 1.0
		q.shape = s
		q.collision_mask = 5
		for x in 120:
			for y in 160:
				q.transform.origin = Vector3(_org.x + x * 0.25 * f, 0.9, _org.z + y * 0.25 * f)
				if not d.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
					_grid.set_point_solid(Vector2i(x, y))
	var ca := _libre(a)
	var cb := _libre(b)
	var r := PackedVector3Array()
	for p in _grid.get_point_path(ca, cb):
		r.append(Vector3(p.x, 0, p.y))
	if r.is_empty():
		print("SIN RUTA dentro de ", a, " a ", b)
	r.append(b)
	return r

func _libre(p: Vector3) -> Vector2i:
	var c := Vector2i(roundi((p.x - _org.x) * 4 / _f), roundi((p.z - _org.z) * 4 / _f)).clamp(Vector2i.ZERO, Vector2i(119, 159))
	for r in 14:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := (c + Vector2i(x, y)).clamp(Vector2i.ZERO, Vector2i(119, 159))
				if not _grid.is_point_solid(q):
					return q
	return c
