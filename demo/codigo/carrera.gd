extends Control
class_name Carrera
## Vista de una carrera. No decide nada: cada cuadro manda tus toques al motor
## (logica/motor_*.gd), mueve los monitos según lo que dice el motor y muestra avisos.
## Botones grandes para el celular (y teclas: Espacio/E acción, Q/R/W segunda, T tercera).
## Los gráficos se pueden cambiar sin tocar las reglas.

signal termino(resultado: Dictionary)
var d: Director
var ui: Interfaz
var s: Dictionary          # estado del motor
var mi := 0                # tu índice en el motor
var auto := false
var punteria := 0.78       # puntería del piloto automático
var rng := RandomNumberGenerator.new()
var titulo := ""
var listo := false
var acabo := false
var _ent := {}             # tu entrada de este cuadro
var barra: Control
var _b1: Button
var _b2: Button
var _b3: Button
var info: Label
var _aviso: Label
var _orden: Label
var _fotos := 0
var acelera := 1.0        # carreras largas en cámara rápida (el motor corre más tiempo por cuadro)

## Cuántos pasos del motor tocan en este cuadro y de qué tamaño
func pasos(dt: float) -> Array:
	var total := minf(dt, 0.1) * acelera
	var n := maxi(1, int(ceil(total / 0.05)))
	return [n, total / n]

func preparar(dir: Director, tit: String) -> void:
	d = dir
	ui = d.ui
	titulo = tit
	auto = OS.has_environment("AUTO")
	if auto and OS.has_environment("SOLO_DEPORTE"):
		dir.get_viewport().disable_3d = false
	rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.raiz.add_child(self)
	ui.hud(false)
	ui.ocupado = true
	info = ui.etiqueta("", 22, Interfaz.CREMA)
	ui._sombra(info)
	info.position = Vector2(30 + Graficos.orillas(get_viewport()).x, 24)
	add_child(info)
	_aviso = ui.etiqueta("", 34, Interfaz.LATON, true)
	ui._sombra(_aviso)
	_aviso.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_aviso.position.y = 120
	add_child(_aviso)
	_orden = ui.etiqueta("", 26, Color("f2e6c8"), true)
	ui._sombra(_orden)
	_orden.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_orden.position.y = 180
	add_child(_orden)
	barra = Control.new()
	var tam := get_viewport().get_visible_rect().size
	barra.position = Vector2(tam.x * 0.5 - 250, tam.y - 120)
	barra.size = Vector2(500, 26)
	barra.draw.connect(_dibuja_barra)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(barra)

func botones(a: String, b: String, c := "") -> void:
	var tam := get_viewport().get_visible_rect().size
	var o := Graficos.orillas(get_viewport())
	_b1 = ui.boton(a, func(): accion(), 26)
	_b1.position = Vector2(tam.x - 250 - o.y, tam.y - 160)
	_b1.custom_minimum_size = Vector2(210, 110)
	add_child(_b1)
	_b2 = ui.boton(b, func(): accion2(), 22)
	_b2.position = Vector2(40 + o.x, tam.y - 140)
	_b2.custom_minimum_size = Vector2(190, 90)
	add_child(_b2)
	if c != "":
		_b3 = ui.boton(c, func(): accion3(), 20)
		_b3.position = Vector2(40 + o.x, tam.y - 240)
		_b3.custom_minimum_size = Vector2(190, 80)
		add_child(_b3)

func aviso(t: String, dur := 1.0) -> void:
	_aviso.text = t
	_aviso.modulate.a = 1.0
	var w := create_tween()
	w.tween_interval(dur)
	w.tween_property(_aviso, "modulate:a", 0.0, 0.4)

func orden(t: String, dur := 2.5) -> void:
	_orden.text = t
	_orden.modulate.a = 1.0
	var w := create_tween()
	w.tween_interval(dur)
	w.tween_property(_orden, "modulate:a", 0.0, 0.5)

## La primera vez de cada deporte: qué hace cada botón y, si hay compás, tres toques de práctica
func ensena(clave: String, lineas: Array, boton := "") -> void:
	if auto or Partida.v.has("aprendio." + clave):
		return
	var f := ColorRect.new()
	f.color = Color("120c0bd8")
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(ui.etiqueta("Antes de empezar", 34, Interfaz.LATON, true))
	for t in lineas:
		var x := ui.etiqueta(t, 23)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.custom_minimum_size.x = 640
		v.add_child(x)
	var sigue := [false]
	if boton == "":
		v.add_child(ui.boton("Empezar", func(): sigue[0] = true, 26))
		while not sigue[0]:
			await get_tree().process_frame
	else:
		var z := [0.0, 0, 0.0]     # fase, aciertos, destello
		var est := ui.etiqueta("Practica: toca tres veces cuando la marca pase por lo verde", 21, Interfaz.LATON, true)
		v.add_child(est)
		var m := Control.new()
		m.custom_minimum_size = Vector2(640, 46)
		m.draw.connect(func():
			var w := m.size.x
			m.draw_rect(Rect2(0, 10, w, 26), Color(0, 0, 0, 0.45))
			m.draw_rect(Rect2(w * 0.38, 10, w * 0.24, 26), Color("4f8f5a").lerp(Color("bfe8a8"), z[2]))
			m.draw_rect(Rect2(w * (0.5 + 0.5 * sin(z[0] * TAU)) - 3, 4, 6, 38), Interfaz.CREMA))
		v.add_child(m)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 16)
		v.add_child(fila)
		var salta := ui.boton("Saltar práctica", func(): sigue[0] = true, 20)
		fila.add_child(salta)
		var b := ui.boton(boton, func():
			var x := 0.5 + 0.5 * sin(z[0] * TAU)
			if absf(x - 0.5) <= 0.12:
				z[1] += 1
				z[2] = 1.0
				est.text = ["", "Bien. Dos más.", "Eso. Una más.", "Listo, ya tienes el compás."][mini(z[1], 3)]
			else:
				est.text = "Muy pronto: espera a que entre a lo verde." if cos(z[0] * TAU) * (0.5 - x) > 0.0 else "Un poco tarde. Adelántate al borde verde."
			, 28)
		b.custom_minimum_size = Vector2(300, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(b)
		while not sigue[0] and z[1] < 3:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			z[0] += dt * 0.42
			z[2] = maxf(z[2] - dt * 2.5, 0.0)
			m.queue_redraw()
		if not sigue[0]:
			await get_tree().create_timer(0.7).timeout
	Partida.v["aprendio." + clave] = 1
	f.queue_free()

## Lo que el motor dice de tu compás: [fase 0..1, zona, energía 0..1, aire 0..1 o -1]
func compas() -> Array:
	return [0.0, 0.2, 1.0, -1.0]

func _dibuja_barra() -> void:
	var c := compas()
	var w := barra.size.x
	barra.draw_rect(Rect2(Vector2.ZERO, barra.size), Color(0, 0, 0, 0.45))
	var zona: float = c[1]
	if zona > 0.0:
		barra.draw_rect(Rect2(Vector2(w * (0.5 - zona * 0.5), 0), Vector2(w * zona, barra.size.y)), Color("4f8f5a"))
		var marca := 0.5 + 0.5 * sin(float(c[0]) * TAU)
		barra.draw_rect(Rect2(Vector2(w * marca - 3, -6), Vector2(6, barra.size.y + 12)), Interfaz.CREMA)
	barra.draw_rect(Rect2(Vector2(0, barra.size.y + 8), Vector2(w * float(c[2]), 8)), Color("e0b24a"))
	if float(c[3]) >= 0.0:
		barra.draw_rect(Rect2(Vector2(0, barra.size.y + 20), Vector2(w * float(c[3]), 8)), Color("6fa6c9"))

func accion() -> void:
	_ent.toque = true

func accion2() -> void:
	_ent.toque2 = true

func accion3() -> void:
	pass

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and listo and not acabo:
		if ev.physical_keycode in [KEY_SPACE, KEY_E]:
			accion()
			get_viewport().set_input_as_handled()
		elif ev.physical_keycode in [KEY_Q, KEY_R, KEY_W]:
			accion2()
			get_viewport().set_input_as_handled()
		elif ev.physical_keycode == KEY_T:
			accion3()
			get_viewport().set_input_as_handled()

## Toma la entrada del cuadro (la tuya o la del piloto) y la limpia
func tomar_entrada() -> Dictionary:
	var e := _ent
	_ent = {}
	return e

func fotos_auto() -> void:
	if auto and _fotos < 2 and float(s.get("t", 0.0)) > 3.0 + _fotos * 6.0:
		_fotos += 1
		var sem := d.get_node_or_null("Semestre")
		if sem:
			sem._foto("%s_%d" % [get_script().resource_path.get_file().get_basename(), _fotos])

func cerrar() -> void:
	ui.ocupado = false
	ui.hud(true)
	queue_free()

static func fmt(t: float) -> String:
	return Marcas.fmt(t)
