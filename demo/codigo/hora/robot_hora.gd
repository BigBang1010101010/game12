extends Node
## Piloto automático de la demo: juega como persona, con tiempo para leer, pulso imperfecto y caminos de verdad.
## AUTO=habil,politica,semilla[,opciones]
##   habil: bien | mal | nada        politica: primera | ultima | azar
##   opciones: directo (usa "Ir directo"), salta (no lee), saluda (saluda a Walter), repite (pide otra si pierde)
## VEL acelera el reloj; FOTOS=carpeta guarda imágenes; BITACORA=archivo guarda lo que pasó.

var u: UnDia
var perfil := {"habil": "bien", "politica": "azar", "error": 0.055}
var ops := []
var rng := RandomNumberGenerator.new()
var _t := 0.0
var _de = null
var _ruta := PackedVector3Array()
var _i := 0
var _meta := Vector3.INF
var _atoro := 0.0
var _ult := Vector3.ZERO
var _n := 0
var _otras := {}
var _tope := 0.0
var _ultimo_paso := 0.0
var _que := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := OS.get_environment("AUTO").split(",")
	perfil.habil = c[0] if c.size() > 0 and c[0] != "" else "bien"
	perfil.politica = c[1] if c.size() > 1 else "azar"
	var s := int(c[2]) if c.size() > 2 else 1
	ops = Array(c).slice(3)
	rng.seed = s
	seed(s + 5)
	u.rng.seed = s
	Engine.time_scale = float(OS.get_environment("VEL")) if OS.has_environment("VEL") else 4.0
	Partida.cfg.calidad = int(OS.get_environment("CAL")) if OS.has_environment("CAL") else 0
	u.d.m.poner_calidad()
	if OS.has_environment("VE3D"):
		pass
	elif not OS.has_environment("FOTOS"):
		get_viewport().disable_3d = true
	else:
		Engine.time_scale = 1.0
		RenderingServer.render_loop_enabled = false   # solo se dibujan los cuadros que se guardan
	_cada = float(OS.get_environment("CADA")) if OS.has_environment("CADA") else 1e9
	_desde = float(OS.get_environment("DESDE")) if OS.has_environment("DESDE") else 0.0

var _cada := 1e9
var _desde := 0.0
var _prox := 0.0
var _tomando := false

func _enter_tree() -> void:
	if OS.has_environment("PERFT"):
		add_child(load("res://demo/codigo/hora/zz_perf.gd").new())
	if OS.has_environment("DIBUJOS"):
		add_child(load("res://demo/codigo/hora/zz_dibujos.gd").new())
	if OS.has_environment("MALLAS"):
		add_child(load("res://demo/codigo/hora/zz_mallas.gd").new())

func foto(n: String) -> void:
	if not OS.has_environment("FOTOS") or _tomando:
		return
	_tomando = true
	_n += 1
	var k := _n
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	im.save_jpg(OS.get_environment("FOTOS") + "/%03d_%s.jpg" % [k, n], 0.9)
	print("  foto %03d %s  t=%.1f  (%.1f s)" % [k, n, u.bita.t, (Time.get_ticks_msec() - t0) / 1000.0])
	if OS.has_environment("PERF"):
		var ri := func(q): return RenderingServer.get_rendering_info(q)
		print("  PERF %s dibujos=%d triangulos=%dk objetos=%d texturas=%dMB mallas=%dMB" % [n, ri.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ri.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, ri.call(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), ri.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, ri.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])
	_tomando = false
	if OS.has_environment("MAXF") and k >= int(OS.get_environment("MAXF")):
		get_tree().quit()

func _escoge(n: int) -> int:
	match perfil.politica:
		"primera": return 0
		"ultima": return n - 1
	return rng.randi() % n

func _process(dt: float) -> void:
	if u.ui == null:
		return
	if u.bita.que != _que:
		if _que != "":
			print("  %-10s %5.0f s   t=%d:%02d" % [_que, u.bita.t - _ultimo_paso, int(u.bita.t) / 60, int(u.bita.t) % 60])
		_que = u.bita.que
		_ultimo_paso = u.bita.t
		_tope = 0.0
	_tope += dt
	_prox -= dt
	if _prox <= 0.0 and _cada < 1e8 and u.bita.t >= _desde and not _tomando:
		_prox = _cada
		foto(u.bita.que)
	if _tope > 900.0:
		print("ATORADO en ", _que, "  espera=", u.ui.espera.get("tipo", ""), "  meta=", u.meta_viaje, "  pos=", u.j.global_position)
		get_tree().quit(1)
	var e: Dictionary = u.ui.espera
	if not e.is_empty():
		if _de != e.get("cb"):
			_de = e.get("cb")
			var lee: float = float(e.get("largo", 20)) / 16.0
			_t = 0.45 + (lee if not ops.has("salta") else lee * 0.3) + 0.35 * log(float(e.get("n", 1)) + 1.0) / log(2.0) + rng.randf_range(0.0, 0.5)
			if e.tipo == "linea":
				_t = 99.0 if not ops.has("salta") else 0.5 + float(e.n) / 40.0
		_t -= dt
		if _t <= 0.0:
			_t = 0.7
			_responde(e)
	else:
		_de = null
	if u.meta_viaje != null and u.mando.manda():
		_camina(dt)
	elif _ruta.size() > 0:
		_ruta = PackedVector3Array()
		u.mando.pon(Vector2.ZERO)

func _responde(e: Dictionary) -> void:
	var cb: Callable = e.cb
	match e.tipo:
		"linea", "seguir", "portada":
			cb.call(0)
		"pose":
			_t = 0.4
			cb.call(0)
		"opciones", "puertas":
			cb.call(_escoge(int(e.n)))
		"otra":
			var k: String = u.bita.que
			_otras[k] = int(_otras.get(k, 0)) + 1
			cb.call(0 if (ops.has("repite") and not e.gano and _otras[k] < 3) else 1)
		"encierra":
			cb.call(int(e.buena) if rng.randf() < {"bien": 0.8, "mal": 0.45, "nada": 0.2}[perfil.habil] else rng.randi() % int(e.n))
		"libreta":
			cb.call(int(e.pend[0]) if not e.pend.is_empty() else -1)
		"mirador":
			var l: Array = e.cosas
			var f: Array = l.filter(func(x): return not e.get("ya", []).has(x) and (x != "walter" or ops.has("saluda")))
			if f.is_empty():
				cb.call(-1)
			else:
				var x: String = f[0]
				e["ya"] = e.get("ya", []) + [x]
				_t = 1.6 + rng.randf()
				cb.call(l.find(x))
		_:
			cb.call(_escoge(maxi(int(e.get("n", 1)), 1)))

## Camina de verdad: con la palanca, por los caminos del campus
func _camina(dt: float) -> void:
	var j := u.j
	var m: Vector3 = u.meta_viaje.global_position if u.meta_viaje is Node3D else u.meta_viaje
	if ops.has("directo") and u.ui.b_directo.visible:
		u._directo = true
		return
	if not u.meta_viaje is Node3D and j.global_position.distance_to(m) > 8.0:
		if ops.has("saluda") and u._barre and is_instance_valid(u._barre) and not u._barre_ya and u._barre.global_position.distance_to(j.global_position) < 26.0:
			m = u._barre.global_position + (j.global_position - u._barre.global_position).normalized() * 1.7
		elif ops.has("explora") and u.perdidas and u.perdidas.visible:
			for x in u.perdidas.lista:
				if x.n.global_position.distance_to(j.global_position) < 34.0:
					m = x.n.global_position
					break
	if _ruta.is_empty() or _meta.distance_to(m) > 2.5:
		_meta = m
		_ruta = Rutas.camino(j.global_position, m)
		_ruta.append(m)
		_i = 1
	if _ruta.size() < 2:
		return
	while _i < _ruta.size() - 1 and Vector2(_ruta[_i].x - j.global_position.x, _ruta[_i].z - j.global_position.z).length() < (2.6 if j.en_patin else 1.3):
		_i += 1
	var v := _ruta[mini(_i, _ruta.size() - 1)] - j.global_position
	v.y = 0.0
	# ¿acción a la mano?
	if u._acc_f.is_valid() and u._acc_txt != "" and rng.randf() < dt * (2.5 if u._acc_txt != "Saludar" else 9.0):
		if u._acc_txt != "Saludar" or ops.has("saluda"):
			u.ui.accion_usada.emit()
	if v.length() < 0.5 and _i >= _ruta.size() - 1:
		u.mando.pon(Vector2.ZERO)
		return
	var dir := v.normalized().rotated(Vector3.UP, -j.yaw)
	var queda := Vector2(m.x - j.global_position.x, m.z - j.global_position.z).length()
	u.mando.pon(Vector2(dir.x, dir.z) * (clampf(queda / 6.0, 0.28, 1.0) if not u.meta_viaje is Node3D else 1.0))
	_atoro += dt
	if _atoro > 1.5:
		if _ult.distance_to(j.global_position) < 0.5:
			# atorado: un paso al lado y ruta nueva
			_ruta = PackedVector3Array()
			j.global_position += Vector3(rng.randf_range(-0.8, 0.8), 0.05, rng.randf_range(-0.8, 0.8))
		_ult = j.global_position
		_atoro = 0.0
