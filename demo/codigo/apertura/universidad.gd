extends RefCounted
## Apertura, fase "universidad". La crea y la corre apertura.gd.

var a: Apertura

func correr() -> void:
	if a.vista:
		a.vista.queue_free()
		a.vista = null
	a.pantalla.texture = null
	a.pantalla.modulate = Color.WHITE
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color("120c0b")
	a.hud.add_child(fondo)
	await a._titulo_suave(a.cfg.titulos.uni_antes)
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	a.hud.add_child(r)
	r.modulate.a = 0.0
	var tit := a.ui.etiqueta(a.cfg.titulos.uni, 46, Interfaz.CREMA, true)
	tit.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tit.position.y = 52
	r.add_child(tit)
	var sub := a.ui.etiqueta(a.cfg.titulos.uni_sub, 21, Interfaz.LATON, true)
	sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sub.position.y = 112
	r.add_child(sub)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	g.position = Vector2(76, 180)
	r.add_child(g)
	var elegida := [false]
	for u in a.cfg.universidades:
		var abierta: bool = u[4]
		var c := Button.new()
		c.custom_minimum_size = Vector2(266, 210)
		c.focus_mode = Control.FOCUS_NONE
		c.disabled = not abierta
		c.name = "uni_" + String(u[0]).get_slice(" ", 0)
		var col := Color(u[3])
		c.add_theme_stylebox_override("normal", Interfaz.caja(col.darkened(0.55) if abierta else Color("1e1715"), 10, col if abierta else Color("3a2e27"), 2 if abierta else 1, 18))
		c.add_theme_stylebox_override("hover", Interfaz.caja(col.darkened(0.3), 10, Interfaz.LATON, 2, 18))
		c.add_theme_stylebox_override("pressed", Interfaz.caja(col, 10, Interfaz.LATON, 2, 18))
		c.add_theme_stylebox_override("disabled", Interfaz.caja(Color("1a1412"), 10, Color("332822"), 1, 18))
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 6)
		c.add_child(v)
		var banda := ColorRect.new()
		banda.custom_minimum_size = Vector2(0, 5)
		banda.color = col if abierta else col.darkened(0.6)
		banda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(banda)
		var n := a.ui.etiqueta(u[0], 25, Interfaz.CREMA if abierta else Color("6f6359"), true)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(n)
		v.add_child(a.ui.etiqueta(u[1], 16, Interfaz.GRIS if abierta else Color("5a4f47"), true))
		v.add_child(a.ui.etiqueta("Fundada en %d" % u[2], 15, Interfaz.LATON if abierta else Color("54483f"), true))
		var e := a.ui.etiqueta("Entrar" if abierta else "Próximamente", 17, Color.WHITE if abierta else Color("7a6a5c"), true)
		v.add_child(e)
		if abierta:
			c.pressed.connect(func():
				a.ui.suena("toque", -8)
				elegida[0] = true)
		g.add_child(c)
	var wa := a.create_tween()
	wa.tween_property(r, "modulate:a", 1.0, 1.0)
	await wa.finished
	a._foto_robot("universidades")
	if a.auto:
		await a._espera(1.5)
		elegida[0] = true
	while not elegida[0]:
		await a.get_tree().process_frame
	var w := a.create_tween()
	w.tween_property(r, "modulate:a", 0.0, 0.8)
	await w.finished
	r.queue_free()
	a.post.set_shader_parameter("contraste", 1.0)
	await a._titulo_suave("Harvard University")
