extends Carrera
class_name CarreraErg
## La prueba de remo: 2,000 m en el ergómetro, dibujada en 2D (un monito de palo y el
## monitor). "Jalar" con la zona verde; "−" y "+" cambian las paladas por minuto.
## Arriba de tu potencia crítica gastas la reserva (barra amarilla); si se vacía, te quemas.

var lienzo: Control

func correr(dir: Director, nivel: float, forma: float, genero: String, tit: String) -> Dictionary:
	preparar(dir, tit)
	s = MotorErg.nuevo(nivel, forma, genero)
	acelera = 3.0
	var fondo := ColorRect.new()
	fondo.color = Color("15110f")
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	move_child(fondo, 0)
	lienzo = Control.new()
	lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.draw.connect(_dibuja)
	add_child(lienzo)
	move_child(lienzo, 1)
	botones("Jalar", "− paladas", "+ paladas")
	orden("Cuando quieras: el monitor empieza con tu primer jalón", 2.0)
	await ensena("erg", ["Jalar: toca al compás para que cada palada rinda.", "Con más y menos cambias las paladas por minuto.", "La barra amarilla es tu reserva. Si se vacía te quemas: guárdala para los últimos 500 metros."], "Jalar")
	listo = true
	var r: Dictionary = await termino
	return r

func compas() -> Array:
	return [fmod(float(s.fase), 1.0), s.zona, float(s.w) / float(s.w_max), -1.0]

func accion() -> void:
	_ent.jalon = true

func accion2() -> void:
	_ent.ritmo = -1

func accion3() -> void:
	_ent.ritmo = 1

var _empezo := false
func _process(dt: float) -> void:
	if not listo or acabo:
		return
	var ps := pasos(dt)
	dt = ps[1]
	var mia := tomar_entrada()
	if not _empezo:
		if mia.get("jalon", false) or auto:
			_empezo = true
		else:
			lienzo.queue_redraw()
			barra.queue_redraw()
			return
	var eventos := []
	for k in int(ps[0]):
		var e: Dictionary = MotorErg.piloto(s, rng, punteria, [34, 30, 34], dt) if auto else (mia if k == 0 else {})
		MotorErg.paso(s, dt, e)
		eventos.append_array(s.eventos)
		if s.fin:
			break
	s.eventos = eventos
	for ev in s.eventos:
		match ev[0]:
			"palada":
				ui.suena("remo", -16, randf_range(0.95, 1.05))
			"quemado":
				aviso("Te quemaste: la reserva está vacía", 1.6)
			"meta":
				aviso("2,000 m: %s" % Marcas.fmt(float(s.tiempo)), 2.0)
	info.text = "%s   ·   %s   ·   %d m" % [titulo, Marcas.fmt(float(s.t)), int(minf(float(s.pos), float(s.dist)))]
	lienzo.queue_redraw()
	barra.queue_redraw()
	fotos_auto()
	if s.fin:
		_terminar()

func _dibuja() -> void:
	var c := Color("e9dcc4")
	# el ergómetro
	var base := Vector2(250, 470)
	lienzo.draw_line(base, base + Vector2(560, 0), Color("6b5138"), 8)
	lienzo.draw_circle(base + Vector2(560, -40), 42, Color("3a2c22"))
	lienzo.draw_arc(base + Vector2(560, -40), 42, 0, TAU, 32, Color("8b6a48"), 3)
	# el monito: el asiento va y viene con la palada (0 = ataque, 0.5 = final)
	var f: float = fmod(float(s.fase), 1.0)
	var atras := 0.5 - 0.5 * cos(f * TAU)
	var asiento := base + Vector2(lerpf(400, 160, atras), -40)
	var hombro := asiento + Vector2(lerpf(70, -20, atras), -110)
	var manos := Vector2(lerpf(base.x + 470, hombro.x + 30, atras), hombro.y + 40)
	var pie := base + Vector2(470, -30)
	var rodilla := (asiento + pie) / 2.0 + Vector2(0, -lerpf(70, 10, atras))
	lienzo.draw_line(asiento, hombro, c, 6)
	lienzo.draw_circle(hombro + Vector2(0, -26), 20, c)
	lienzo.draw_line(hombro, manos, c, 5)
	lienzo.draw_line(asiento, rodilla, c, 6)
	lienzo.draw_line(rodilla, pie, c, 6)
	lienzo.draw_line(manos, base + Vector2(560, -40), Color("8b8f94"), 2)
	# el monitor
	var m := Rect2(Vector2(860, 110), Vector2(330, 300))
	lienzo.draw_rect(m, Color("0f1a14"))
	lienzo.draw_rect(m, Color("6b5138"), false, 3)
	var fnt := ui.etiqueta("", 10).get_theme_font("font")
	var filas := [["Tiempo", Marcas.fmt(float(s.t))], ["/500 m", Marcas.fmt(MotorErg.parcial_500(s)) if float(s.vatios) > 1.0 else "—"], ["Paladas/min", str(s.spm)], ["Vatios", "%d" % int(s.vatios)], ["Metros", "%d" % int(minf(float(s.pos), float(s.dist)))]]
	for k in filas.size():
		lienzo.draw_string(fnt, m.position + Vector2(18, 48 + k * 54), filas[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("9fc7a8"))
		lienzo.draw_string(fnt, m.position + Vector2(170, 48 + k * 54), filas[k][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("d8f0dc"))
	if s.quemado:
		lienzo.draw_string(fnt, Vector2(250, 180), "QUEMADO", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("c4573f"))

func _terminar() -> void:
	acabo = true
	var r := {"tiempos": [float(s.tiempo)], "lugares": [1], "parciales": s.parciales}
	await get_tree().create_timer(1.5).timeout
	cerrar()
	termino.emit(r)
