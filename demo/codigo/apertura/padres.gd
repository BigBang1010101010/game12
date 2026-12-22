extends RefCounted
## Apertura, fase "padres". La crea y la corre apertura.gd.

var a: Apertura
var _tarj := {}
var _chips := {}
var _nombre_le: LineEdit

signal _avanza_padres


func _polaroid(quien: String) -> Dictionary:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", Interfaz.caja(Color("f7f1e4"), 3, Color.TRANSPARENT, 0, 12))
	caja.custom_minimum_size = Vector2(250, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	caja.add_child(v)
	var foto := TextureRect.new()
	foto.custom_minimum_size = Vector2(226, 282)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	v.add_child(foto)
	var n := a.ui.etiqueta("", 24, Interfaz.TINTA, true)
	v.add_child(n)
	var lugar := a.ui.etiqueta("", 16, Color("6b5138"), true)
	v.add_child(lugar)
	var flechas := HBoxContainer.new()
	flechas.alignment = BoxContainer.ALIGNMENT_CENTER
	flechas.add_theme_constant_override("separation", 10)
	var ant := a.ui.boton("‹", func(): _cambia(quien, -1), 26)
	var sig := a.ui.boton("›", func(): _cambia(quien, 1), 26)
	ant.name = "ant_" + quien
	sig.name = "sig_" + quien
	flechas.add_child(ant)
	flechas.add_child(a.ui.etiqueta("Mamá" if quien == "madre" else "Papá", 22, Interfaz.VINO, true))
	flechas.add_child(sig)
	v.add_child(flechas)
	var texto := a.ui.etiqueta("", 18, Interfaz.CREMA)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(290, 0)
	a.ui._sombra(texto)
	return {"caja": caja, "foto": foto, "n": n, "lugar": lugar, "texto": texto}


func _pinta() -> void:
	for quien in ["madre", "padre"]:
		var p: Dictionary = a._m() if quien == "madre" else a._p()
		var t: Dictionary = _tarj[quien]
		t.foto.texture = load("res://demo/apertura/padres/%s.jpg" % p.id)
		t.n.text = "%s, %d" % [p.nombre, int(p.edad)]
		t.lugar.text = "%s, %s" % [p.ciudad, a.cfg.lugar.get(p.pais, p.pais)]
		t.texto.text = p.texto
	for k in _chips:
		var b: Button = _chips[k]
		var on: bool = (k == "g_" + a.genero) or (k == "c_" + a.crece)
		b.add_theme_color_override("font_color", Interfaz.LATON if on else Interfaz.CREMA)
		b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231e6") if on else Color("2c1f1bcc"), 8, Interfaz.LATON if on else Color("6b5138"), 1, 14))
	_chips.c_madre.text = "Crecer en " + a.cfg.lugar.get(a._m().pais, "")
	_chips.c_padre.text = "Crecer en " + a.cfg.lugar.get(a._p().pais, "")
	_chips.c_padre.visible = a._p().pais != a._m().pais
	if a._m().pais == a._p().pais:
		a.crece = "madre"
	a._mezcla()


func _cambia(quien: String, k: int) -> void:
	if quien == "madre":
		a.madre = posmod(a.madre + k, a.datos.madres.size())
	else:
		a.padre = posmod(a.padre + k, a.datos.padres.size())
	var t: Dictionary = _tarj[quien]
	t.caja.pivot_offset = t.caja.size * 0.5
	var w := a.create_tween()
	w.tween_property(t.caja, "rotation", deg_to_rad(randf_range(-3.0, 3.0)), 0.25).set_trans(Tween.TRANS_BACK)
	_pinta()


func correr() -> void:
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.hud.add_child(r)
	r.modulate.a = 0.0
	var tit := a.ui.etiqueta(a.cfg.titulos.padres, 46, Interfaz.CREMA, true)
	a.ui._sombra(tit)
	tit.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tit.position.y = 22
	r.add_child(tit)
	var sub := a.ui.etiqueta(a.cfg.titulos.padres_sub, 20, Interfaz.LATON, true)
	a.ui._sombra(sub)
	sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sub.position.y = 82
	r.add_child(sub)
	for quien in ["madre", "padre"]:
		var t := _polaroid(quien)
		_tarj[quien] = t
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 12)
		col.position = Vector2(46 + Graficos.orillas(a.get_viewport()).x if quien == "madre" else a.get_viewport().get_visible_rect().size.x - 46 - 296 - Graficos.orillas(a.get_viewport()).y, 118)
		col.add_child(t.caja)
		col.add_child(t.texto)
		r.add_child(col)
		t.caja.rotation = deg_to_rad(-2.0 if quien == "madre" else 2.0)
	# abajo: quien vas a ser
	var abajo := PanelContainer.new()
	abajo.position = Vector2(370, 470)
	abajo.custom_minimum_size = Vector2(540, 0)
	r.add_child(abajo)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	abajo.add_child(v)
	var h1 := HBoxContainer.new()
	h1.add_theme_constant_override("separation", 8)
	h1.alignment = BoxContainer.ALIGNMENT_CENTER
	for g in [["m", "Niño"], ["f", "Niña"], ["azar", "Que decida la vida"]]:
		var b := a.ui.boton(g[1], func():
			a.genero = g[0]
			_pinta(), 19)
		_chips["g_" + g[0]] = b
		h1.add_child(b)
	v.add_child(h1)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	h2.alignment = BoxContainer.ALIGNMENT_CENTER
	for c in ["madre", "padre"]:
		var b := a.ui.boton("", func():
			a.crece = c
			_pinta(), 19)
		_chips["c_" + c] = b
		h2.add_child(b)
	v.add_child(h2)
	var h3 := HBoxContainer.new()
	h3.add_theme_constant_override("separation", 8)
	_nombre_le = LineEdit.new()
	_nombre_le.name = "NombreBebe"
	_nombre_le.placeholder_text = "¿Cómo te vas a llamar?"
	_nombre_le.max_length = 18
	_nombre_le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre_le.add_theme_font_size_override("font_size", 20)
	h3.add_child(_nombre_le)
	h3.add_child(a.ui.boton("Sugerir", func(): _nombre_le.text = a._nombre_sugerido(), 18))
	v.add_child(h3)
	var h4 := HBoxContainer.new()
	h4.add_theme_constant_override("separation", 10)
	h4.alignment = BoxContainer.ALIGNMENT_CENTER
	h4.add_child(a.ui.boton("Como en la vida real: al azar", func():
		a.madre = randi() % a.datos.madres.size()
		a.padre = randi() % a.datos.padres.size()
		a.genero = "azar"
		a.crece = ["madre", "padre"][randi() % 2]
		_nombre_le.text = ""
		_cambia("madre", 0)
		_cambia("padre", 0), 18))
	var nacer := a.ui.boton("Nacer", func(): _avanza_padres.emit(), 24)
	nacer.name = "Nacer"
	nacer.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.LATON, 1, 22))
	h4.add_child(nacer)
	v.add_child(h4)
	_pinta()
	a.create_tween().tween_property(r, "modulate:a", 1.0, 1.2)
	if a.auto:
		_auto_padres.call_deferred()
	await _avanza_padres
	if a.genero == "azar":
		a.genero = ["m", "f"][randi() % 2]
	a.nombre = _nombre_le.text.strip_edges()
	if a.nombre == "":
		a.nombre = a._nombre_sugerido()
	a._guardar_eleccion()
	var w := a.create_tween()
	w.tween_property(r, "modulate:a", 0.0, 0.8)
	await w.finished
	r.queue_free()

func _auto_padres() -> void:
	var auto_cfg := OS.get_environment("AUTO").split(",")
	await a._espera(1.0)
	for i in a.datos.madres.size():
		if a.datos.madres[i].pais == auto_cfg[1]:
			a.madre = i
	for i in a.datos.padres.size():
		if a.datos.padres[i].pais == auto_cfg[1]:
			a.padre = i
	a.genero = "m"
	_pinta()
	_nombre_le.text = auto_cfg[2]
	a._foto_robot("padres")
	await a._espera(1.5)
	_avanza_padres.emit()
