extends Node
class_name Recorrido
## Harvard de verdad. Al pasar por cada lugar real aparece lo que pasó ahí, con su fuente.
## La estatua de John Harvard, fotos para el logro "Cuartos de leyenda" (F) y el mapa con
## viaje rápido y todo lo descubierto (M). Los datos están en demo/datos/harvard.json.

const DATOS := "res://demo/datos/harvard.json"
const MAPA_TEX := "res://demo/interfaz/mapa.jpg"
const MAPA_CENTRO := Vector2(-20, -30)     # lo que cubre la foto del mapa, en metros
const MAPA_LADO := 420.0
var d: Director
var ui: Interfaz
var lugares: Array = []
var logro: Dictionary
var _tarjeta: Control
var _t_tarjeta := 0.0
var _pista: Label
var _cerca = null
var _mapa: Control
var _fotos := {}
var _tomando := false

static func crear(dir: Director) -> Recorrido:
	var r := Recorrido.new()
	r.d = dir
	r.ui = dir.ui
	r.name = "Recorrido"
	dir.add_child(r)
	return r

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var datos: Dictionary = Mundo.leer_json(DATOS)
	logro = datos.logro
	for l in datos.lugares:
		var x: Dictionary = l.duplicate()
		x.p = d.m.punto(l.punto, 0.0) if l.has("punto") else Vector3(l.pos[0], 0.0, l.pos[1])
		lugares.append(x)
	_estatua()
	_pista = ui.etiqueta("", 19, Interfaz.LATON, true)
	ui._sombra(_pista)
	_pista.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_pista.position.y -= 150
	_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(_pista)
	_pista.visible = false
	if OS.has_environment("VER_HARVARD"):
		_ver.call_deferred()
	for l in lugares:
		if Partida.v.has("foto." + l.id):
			var f := "user://fotos/%s.png" % l.id
			if FileAccess.file_exists(f):
				_fotos[l.id] = ImageTexture.create_from_image(Image.load_from_file(f))

func fotos_tomadas() -> int:
	return lugares.filter(func(l): return l.get("foto", false) and Partida.v.has("foto." + l.id)).size()

func fotos_total() -> int:
	return lugares.filter(func(l): return l.get("foto", false)).size()

# ------------------------------------------------------------------ la estatua

func _estatua() -> void:
	var e: Dictionary = {}
	for l in lugares:
		if l.id == "estatua":
			e = l
	if e.is_empty():
		return
	var raiz := Node3D.new()
	raiz.name = "EstatuaJohnHarvard"
	d.m.add_child(raiz)
	raiz.position = e.p + Vector3(1.5, 0, 0)
	raiz.rotation.y = -PI * 0.5        # mira al oeste, hacia la reja
	var granito := StandardMaterial3D.new()
	granito.albedo_color = Color("6e6a66")
	granito.roughness = 0.7
	if ResourceLoader.exists(Arte.textura("losa.png")):
		granito.albedo_texture = load(Arte.textura("losa.png"))
		granito.uv1_scale = Vector3(1.5, 1.5, 1.5)
		granito.uv1_triplanar = true
	for b in [[Vector3(2.7, 0.3, 3.1), 0.15], [Vector3(2.4, 0.18, 2.8), 0.39], [Vector3(2.0, 1.1, 2.3), 1.03], [Vector3(2.3, 0.14, 2.6), 1.62]]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		m.mesh = bm
		m.material_override = granito
		m.position.y = b[1]
		raiz.add_child(m)
	var est: Node3D = Arte.escena("objetos", "john_harvard")
	est.scale = Vector3.ONE * 1.22
	est.position = Vector3(0, 1.68, 0.15)
	raiz.add_child(est)
	var bronce := ShaderMaterial.new()
	bronce.shader = load("res://demo/codigo/bronce.gdshader")
	var punta: Node3D = est.find_child("punta", true, false)
	if punta:
		bronce.set_shader_parameter("punta", punta.position)
	for mi in ([] if Arte.hay("objetos", "john_harvard") else est.find_children("*", "MeshInstance3D", true, false)):
		mi.material_override = bronce
	# la inscripcion, del lado que mira a la reja
	var t := Label3D.new()
	t.text = "JOHN HARVARD\nFOUNDER\n1638"
	t.font = ui.serif
	t.font_size = 64
	t.pixel_size = 0.0042
	t.modulate = Color("6b5232")
	t.outline_size = 0
	t.line_spacing = -6
	t.position = Vector3(0, 0.95, 1.21)
	t.shaded = true
	raiz.add_child(t)
	var cuerpo := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(2.6, 3.6, 3.0)
	c.shape = s
	c.position.y = 1.8
	cuerpo.add_child(c)
	raiz.add_child(cuerpo)
	# quien camina solo por el campus no debe pasar por encima
	var g := Rutas.malla()
	var p := raiz.global_position
	for dx in [-2.0, 0.0, 2.0]:
		for dz in [-2.0, 0.0, 2.0]:
			var q := Vector2i(floori((p.x + dx - Rutas.X0) / Rutas.C), floori((p.z + dz - Rutas.Z0) / Rutas.C))
			if g.is_in_boundsv(q):
				g.set_point_solid(q)

# ------------------------------------------------------------------ cerca de un lugar

func _process(dt: float) -> void:
	if not d.listo or d.j == null or get_tree().paused:
		return
	if _t_tarjeta > 0.0:
		_t_tarjeta -= dt
		if _t_tarjeta <= 0.0:
			_quita_tarjeta()
	var afuera: bool = d.j.visible and not d.j.dentro and d.j.libre
	if not afuera and _t_tarjeta > 0.0:
		# una conversacion o escena empezo: la tarjeta no le roba la pantalla
		_t_tarjeta = 0.0
		_quita_tarjeta()
	if not afuera:
		_corta_ecos()
	_cerca = null
	if afuera:
		var mejor := 1e9
		var pj := Vector2(d.j.global_position.x, d.j.global_position.z)
		for l in lugares:
			var dd := pj.distance_to(Vector2(l.p.x, l.p.z))
			if dd < float(l.radio) and dd < mejor:
				mejor = dd
				_cerca = l
	if _cerca and not Partida.v.has("visto." + _cerca.id) and not ui.ocupado:
		Partida.v["visto." + _cerca.id] = 1
		_mostrar(_cerca)
	var puede_foto: bool = _cerca != null and _cerca.get("foto", false) and not Partida.v.has("foto." + _cerca.id) and not ui.ocupado
	_pista.visible = puede_foto
	if puede_foto:
		_pista.text = "F  tomar foto: aquí vivió %s   (%d de %d)" % [_cerca.quien, fotos_tomadas(), fotos_total()]

func _mostrar(l: Dictionary) -> void:
	_quita_tarjeta()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Interfaz.caja(Color("1b1311e8"), 12, Interfaz.LATON, 1, 22))
	p.custom_minimum_size = Vector2(430, 0)
	# toma el lugar del panel de estado (no se enciman) y se quita con un toque
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and _tarjeta == p:
			_quita_tarjeta())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	v.add_child(ui.etiqueta("¿Sabías que…?", 17, Interfaz.LATON))
	v.add_child(ui.etiqueta(l.nombre, 27, Interfaz.CREMA))
	var tx := ui.etiqueta(l.texto, 18, Color("e9dcc4"))
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size.x = 400
	v.add_child(tx)
	v.add_child(ui.etiqueta("Toca para cerrar   ·   M  mapa y lo que has descubierto", 15, Interfaz.GRIS))
	ui.raiz.add_child(p)
	p.reset_size()
	p.position = Vector2(get_viewport().get_visible_rect().size.x - p.size.x - 28 - Graficos.orillas(get_viewport()).y, 80)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.5)
	ui.suena("papel", -10)
	_tarjeta = p
	_t_tarjeta = 9.0 + l.texto.length() * 0.035
	if l.has("ecos"):
		_ecos(l.ecos)

## Ecos: lo que pasó en este lugar aparece como un recuerdo sepia, un año a la vez
var _eco := []
func _ecos(lista: Array) -> void:
	var capa := ColorRect.new()
	capa.color = Color(0.32, 0.22, 0.12, 0.0)
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(capa)
	var lb := Label.new()
	lb.add_theme_font_override("font", ui.serif)
	lb.add_theme_font_size_override("font_size", 64)
	lb.add_theme_color_override("font_color", Color("f3e3c2"))
	lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	lb.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lb.offset_left = 40
	lb.offset_right = -480
	lb.position.y = 300
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tx := lb.duplicate() as Label
	tx.add_theme_font_size_override("font_size", 26)
	tx.position.y = 385
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.offset_left = 60
	tx.offset_right = -500
	for x in [lb, tx]:
		x.modulate.a = 0.0
		ui.raiz.add_child(x)
	var t := create_tween()
	t.tween_property(capa, "color:a", 0.38, 0.8)
	for e in lista:
		t.tween_callback(func(): lb.text = e[0]; tx.text = e[1]; ui.suena("papel", -16))
		t.tween_property(lb, "modulate:a", 1.0, 0.6)
		t.parallel().tween_property(tx, "modulate:a", 1.0, 0.8)
		t.tween_interval(2.4 + String(e[1]).length() * 0.04)
		t.tween_property(lb, "modulate:a", 0.0, 0.5)
		t.parallel().tween_property(tx, "modulate:a", 0.0, 0.5)
	t.tween_property(capa, "color:a", 0.0, 0.8)
	t.tween_callback(func(): _corta_ecos())
	_eco = [t, capa, lb, tx]

## Una escena o un reto empezo: el recuerdo se quita, no se encima
func _corta_ecos() -> void:
	if _eco.is_empty():
		return
	_eco[0].kill()
	for x in _eco.slice(1):
		if is_instance_valid(x): x.queue_free()
	_eco = []

## Mientras se lee una tarjeta, el panel de estado se esconde
func leyendo() -> bool:
	return _tarjeta != null

func _quita_tarjeta() -> void:
	if _tarjeta and is_instance_valid(_tarjeta):
		var t := _tarjeta
		var w := create_tween()
		w.tween_property(t, "modulate:a", 0.0, 0.4)
		w.tween_callback(t.queue_free)
	_tarjeta = null
	_t_tarjeta = 0.0

# ------------------------------------------------------------------ teclas

func _input(ev: InputEvent) -> void:
	# Esc cierra el mapa antes de que la interfaz lo tome como pausa
	if _mapa and ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
		cerrar_mapa()
		get_viewport().set_input_as_handled()

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo) or not d.listo:
		return
	if ev.physical_keycode == KEY_M or ev.physical_keycode == KEY_TAB:
		if _mapa:
			cerrar_mapa()
		elif not ui.ocupado and not ui.en_pausa and d.j.visible:
			abrir_mapa()
		get_viewport().set_input_as_handled()
	elif ev.physical_keycode == KEY_F and _pista.visible and not _tomando:
		foto()
		get_viewport().set_input_as_handled()

func foto() -> void:
	if _cerca == null:
		return
	var l: Dictionary = _cerca
	_tomando = true
	_pista.visible = false
	ui.hud(false)
	if _tarjeta:
		_tarjeta.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	ui.hud(true)
	if _tarjeta and is_instance_valid(_tarjeta):
		_tarjeta.visible = true
	img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
	DirAccess.make_dir_recursive_absolute("user://fotos")
	img.save_png("user://fotos/%s.png" % l.id)
	_fotos[l.id] = ImageTexture.create_from_image(img)
	Partida.v["foto." + l.id] = 1
	Partida.guardar()
	var f := ColorRect.new()
	f.color = Color(1, 1, 1, 0.85)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(f)
	var w := create_tween()
	w.tween_property(f, "color:a", 0.0, 0.45)
	w.tween_callback(f.queue_free)
	ui.suena("toque", -4, 1.6)
	var n := fotos_tomadas()
	if n >= fotos_total():
		ui.titular(logro.nombre, "Los %d cuartos. Nadie te lo pidió y lo hiciste." % n, 3.0)
	else:
		ui.flota("%s  %d de %d" % [logro.nombre, n, fotos_total()], 0.5, 0.22, Interfaz.LATON, 2.6, 30)
	_tomando = false

# ------------------------------------------------------------------ el mapa

func abrir_mapa() -> void:
	_quita_tarjeta()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fondo := ColorRect.new()
	fondo.color = Color("120c0bf2")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.raiz.add_child(fondo)
	_mapa = fondo
	var tit := ui.etiqueta("Harvard Yard", 34, Interfaz.CREMA)
	tit.position = Vector2(40, 22)
	fondo.add_child(tit)
	var sub := ui.etiqueta("%s: %d de %d fotos   ·   %d de %d lugares descubiertos" % [logro.nombre, fotos_tomadas(), fotos_total(), lugares.filter(func(l): return Partida.v.has("visto." + l.id)).size(), lugares.size()], 18, Interfaz.LATON)
	sub.position = Vector2(42, 66)
	fondo.add_child(sub)
	# la foto aerea con los lugares
	var lado := 600.0
	var m := TextureRect.new()
	m.texture = load(MAPA_TEX)
	m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m.custom_minimum_size = Vector2(lado, lado)
	m.size = Vector2(lado, lado)
	m.position = Vector2(40, 100)
	fondo.add_child(m)
	var a_mapa := func(p: Vector3) -> Vector2:
		return (Vector2(p.x, p.z) - MAPA_CENTRO) / MAPA_LADO * lado + Vector2(lado, lado) * 0.5
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 12)
	var sc := ScrollContainer.new()
	sc.position = Vector2(670, 100)
	sc.size = Vector2(575, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(lista)
	fondo.add_child(sc)
	var puede_ir: bool = d.j.libre and not d.j.dentro and d.j.visible
	for l in lugares:
		var visto: bool = Partida.v.has("visto." + l.id)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.text = "" if visto else "?"
		b.tooltip_text = l.nombre if visto else "Sin descubrir"
		b.custom_minimum_size = Vector2(18, 18)
		b.size = Vector2(18, 18)
		var col := Interfaz.LATON if visto else Color("6b5f55")
		if l.get("foto", false) and Partida.v.has("foto." + l.id):
			col = Color("e8c46a")
		b.add_theme_stylebox_override("normal", Interfaz.caja(col, 9, Color("1b1311"), 2, 0))
		b.add_theme_stylebox_override("hover", Interfaz.caja(Color.WHITE, 9, Color("1b1311"), 2, 0))
		b.add_theme_font_size_override("font_size", 12)
		b.position = a_mapa.call(l.p) - Vector2(9, 9)
		m.add_child(b)
		if visto:
			var et := ui.etiqueta(l.nombre, 13, Interfaz.CREMA)
			ui._sombra(et)
			et.add_theme_constant_override("outline_size", 5)
			et.position = b.position + Vector2(20, -2)
			et.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m.add_child(et)
		if visto and puede_ir:
			b.pressed.connect(func(): ir_a(l))
		if not visto:
			continue
		var tarjeta := VBoxContainer.new()
		tarjeta.add_theme_constant_override("separation", 3)
		var cab := HBoxContainer.new()
		cab.add_theme_constant_override("separation", 10)
		var nombre := ui.etiqueta(l.nombre, 22, Interfaz.CREMA)
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cab.add_child(nombre)
		if puede_ir:
			cab.add_child(ui.boton("Ir", func(): ir_a(l), 16))
		cab.add_child(ui.boton("Fuente", func(): OS.shell_open(l.fuente), 16))
		tarjeta.add_child(cab)
		if _fotos.has(l.id):
			var tf := TextureRect.new()
			tf.texture = _fotos[l.id]
			tf.custom_minimum_size = Vector2(240, 135)
			tf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tarjeta.add_child(tf)
		var tx := ui.etiqueta(l.texto, 16, Color("d9ccb6"))
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size.x = 540
		tarjeta.add_child(tx)
		lista.add_child(tarjeta)
	if lista.get_child_count() == 0:
		var nada := ui.etiqueta("Todavía no descubres nada. Camina por el Yard: cada edificio tiene algo que contar.", 18, Interfaz.GRIS)
		nada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nada.custom_minimum_size.x = 540
		lista.add_child(nada)
	# donde estas tu
	var yo := ColorRect.new()
	yo.color = Color("e2483d")
	yo.size = Vector2(12, 12)
	yo.position = a_mapa.call(d.j.global_position) - Vector2(6, 6)
	m.add_child(yo)
	var pie := ui.etiqueta(("Toca un lugar descubierto para ir ahí.   " if puede_ir else "") + "M o Esc para cerrar", 16, Interfaz.GRIS)
	pie.position = Vector2(40, 706)
	fondo.add_child(pie)
	var cerrar := ui.boton("Cerrar", cerrar_mapa, 18)
	cerrar.position = Vector2(1150, 22)
	fondo.add_child(cerrar)

func cerrar_mapa() -> void:
	if _mapa:
		_mapa.queue_free()
		_mapa = null
	get_tree().paused = false
	if not ui.ocupado:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func ir_a(l: Dictionary) -> void:
	cerrar_mapa()
	var c := Rutas.celda(l.p)
	var p := Vector3(Rutas.X0 + c.x * Rutas.C + 1.0, 0.1, Rutas.Z0 + c.y * Rutas.C + 1.0)
	d.j.libre = false
	await ui.fundido(1.0, 0.45)
	if d.j.bici_puesta:
		d.j.bajar_bici()
	d.j.llevar(p, d.mirar_hacia(p, l.p))
	d.m.seguir(p)
	await get_tree().create_timer(0.15).timeout
	await ui.fundido(0.0, 0.45)
	d.j.libre = true

## Desarrollo: fotos de la estatua, una tarjeta y el mapa
func _ver() -> void:
	while not d.listo or not d.j.visible or not d.j.libre:
		await get_tree().create_timer(0.5).timeout
	for x in d.get_children():
		if x.get_script() and "robot" in x.get_script().resource_path:
			x.queue_free()
	d.j.libre = false
	if OS.get_environment("VER_HARVARD") == "eco":
		var l: Dictionary = lugares.filter(func(x): return x.id == "tercentenary")[0]
		d.j.llevar(l.p + Vector3(0, 0.1, 18), d.mirar_hacia(l.p + Vector3(0, 0, 18), l.p))
		d.j.yaw = d.j.cuerpo.rotation.y
		d.j.libre = true
		await get_tree().create_timer(2.0).timeout
		_mostrar(l)
		await get_tree().create_timer(2.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/h_eco.jpg")
		get_tree().quit()
		return
	var e: Vector3 = lugares.filter(func(l): return l.id == "estatua")[0].p
	d.j.llevar(e + Vector3(-7.5, 0.1, 2.0), d.mirar_hacia(e + Vector3(-7.5, 0, 2.0), e))
	d.j.yaw = d.j.cuerpo.rotation.y
	await get_tree().create_timer(4.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/h_estatua.jpg")
	d.j.llevar(e + Vector3(-4.0, 0.1, 2.6), d.mirar_hacia(e + Vector3(-4.0, 0, 2.6), e + Vector3(1.5, 0, 0)))
	d.j.pitch = 0.15
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/h_estatua2.jpg")
	for l in lugares:
		Partida.v["visto." + l.id] = 1
	abrir_mapa()
	await get_tree().create_timer(1.0, true, false, true).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/h_mapa.jpg")
	get_tree().quit()
