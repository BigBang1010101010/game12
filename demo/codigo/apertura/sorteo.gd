extends RefCounted
## Apertura, fase "sorteo": antes de nacer se decide con qué ventaja empiezas.
## Dos dificultades separadas:
##  - Privilegio (0 a 20 puntos): talento, recursos y apoyo con los que llegas.
##    Fácil 16, Medio 10, Difícil 0, Realista: al azar con forma de campana.
##  - Economía familiar: baja, media o alta. "Según tus padres" sale de sus oficios.
## Los números viven en Ventaja (demo/codigo/ventaja.gd) y en Partida.v.

var a: Apertura
var _modo_priv := "realista"
var _modo_eco := "padres"
var _chips := {}
var _res: Label
var _det: Label
var _tarjeta: PanelContainer
signal _listo

func _chip(fila: HBoxContainer, clave: String, texto: String, f: Callable) -> void:
	var b := a.ui.boton(texto, f, 18)
	b.name = clave
	_chips[clave] = b
	fila.add_child(b)

func _pinta() -> void:
	for k in _chips:
		var on: bool = k == "p_" + _modo_priv or k == "e_" + _modo_eco
		var b: Button = _chips[k]
		b.add_theme_color_override("font_color", Interfaz.LATON if on else Interfaz.CREMA)
		var st := Interfaz.caja(Color("7a2231e6") if on else Color("2c1f1bcc"), 8, Interfaz.LATON if on else Color("6b5138"), 1, 12)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("disabled", st)
		b.add_theme_color_override("font_disabled_color", Interfaz.LATON if on else Interfaz.GRIS)

func correr() -> void:
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.hud.add_child(r)
	r.modulate.a = 0.0
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.add_child(c)
	_tarjeta = PanelContainer.new()
	_tarjeta.add_theme_stylebox_override("panel", Interfaz.caja(Color("16100eee"), 14, Interfaz.LATON, 1, 30))
	c.add_child(_tarjeta)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_tarjeta.add_child(v)
	v.add_child(a.ui.etiqueta("Antes de nacer", 40, Interfaz.CREMA, true))
	var sub := a.ui.etiqueta("Nadie elige con qué empieza. Aquí sí puedes, o dejarlo a la suerte.", 19, Interfaz.LATON, true)
	v.add_child(sub)
	v.add_child(a.ui.etiqueta("Puntos de privilegio", 22, Interfaz.CREMA))
	var f1 := HBoxContainer.new()
	f1.add_theme_constant_override("separation", 8)
	for m in [["facil", "Fácil · 16"], ["medio", "Medio · 10"], ["dificil", "Difícil · 0"], ["realista", "Realista · al azar"]]:
		_chip(f1, "p_" + m[0], m[1], func(): _modo_priv = m[0]; _pinta())
	v.add_child(f1)
	v.add_child(a.ui.etiqueta("Economía de tu familia", 22, Interfaz.CREMA))
	var f2 := HBoxContainer.new()
	f2.add_theme_constant_override("separation", 8)
	for m in [["padres", "Según tus padres"], ["baja", "Baja"], ["media", "Media"], ["alta", "Alta"]]:
		_chip(f2, "e_" + m[0], m[1], func(): _modo_eco = m[0]; _pinta())
	v.add_child(f2)
	var ayuda := a.ui.etiqueta("Con menos puntos todo cuesta más energía y hay que entrenar más. Sin dinero hay que trabajar, pedir préstamos o ganar una beca.", 16, Interfaz.GRIS)
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ayuda.custom_minimum_size.x = 620
	v.add_child(ayuda)
	_res = a.ui.etiqueta("", 34, Interfaz.LATON, true)
	_det = a.ui.etiqueta("", 18, Color("e9dcc4"), true)
	_det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_det.custom_minimum_size.x = 620
	v.add_child(_res)
	v.add_child(_det)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	var sortear := a.ui.boton("Sortear mi vida", func(): _sortear(), 22)
	sortear.name = "Sortear"
	h.add_child(sortear)
	v.add_child(h)
	_pinta()
	a.create_tween().tween_property(r, "modulate:a", 1.0, 0.8)
	if a.auto:
		_auto.call_deferred()
	await _listo
	var w := a.create_tween()
	w.tween_property(r, "modulate:a", 0.0, 0.8)
	await w.finished
	r.queue_free()

func _auto() -> void:
	await a._espera(0.8)
	_sortear()

var _sorteado := false
func _sortear() -> void:
	if _sorteado:
		return
	_sorteado = true
	for k in _chips:
		_chips[k].disabled = true
	var pts := Ventaja.puntos_iniciales(_modo_priv, _modo_eco, a._m(), a._p())
	var eco := Ventaja.economia(_modo_eco, a._m(), a._p())
	# los numeros giran un momento antes de quedarse
	for i in 18:
		_res.text = "%d de 20" % (randi() % 21)
		a.ui.suena("letra", -14, 0.8 + i * 0.03)
		await a._espera(0.04 + i * 0.008)
	Partida.v.privilegio_modo = _modo_priv
	Partida.v.privilegio = pts
	Partida.v.economia_modo = _modo_eco
	Partida.v.economia = eco
	_res.text = "%d de 20 puntos de privilegio" % pts
	var pct := Ventaja.percentil(pts)
	var quien := "%s, %s, y %s, %s" % [a._m().nombre, a._m().oficio, a._p().nombre, a._p().oficio]
	_det.text = "Hijo%s de %s.\nMás que el %d%% de las vidas posibles.\n%s" % ["" if Partida.v.genero == "m" else "a", quien, pct, Ventaja.TEXTO_ECONOMIA[eco]]
	a.ui.suena("destello", -10)
	var h: HBoxContainer = _res.get_parent().get_child(_res.get_parent().get_child_count() - 1)
	for x in h.get_children():
		x.visible = false
	var g := a.ui.boton("Guardar tarjeta", func(): _guardar(), 18)
	h.add_child(g)
	var s := a.ui.boton("Nacer", func(): _listo.emit(), 22)
	s.name = "NacerSorteo"
	s.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.LATON, 1, 22))
	h.add_child(s)
	if a.auto:
		a._foto_robot("sorteo")
		await a._espera(1.2)
		_listo.emit()

## Guarda la tarjeta como imagen para compartirla
func _guardar() -> void:
	await RenderingServer.frame_post_draw
	var img := a.get_viewport().get_texture().get_image()
	var rc := Rect2i(_tarjeta.get_global_rect())
	img = img.get_region(rc)
	var png := img.save_png_to_buffer()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(png, "mi_punto_de_partida.png", "image/png")
	else:
		img.save_png("user://mi_punto_de_partida.png")
	a.ui.suena("papel", -8)
