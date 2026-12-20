extends Reto
## El testimonio: seis frases, cinco pruebas. Se puede pedir que aclare, con
## calma o con dureza, o presentar una prueba. Hay dos contradicciones y
## cualquiera abre el caso. Si la persona se siente acorralada, se cierra.

var c: Dictionary
var i := 0
var confianza := 70.0
var _conf := 70.0
var vistas := {}
var claves := {}
var frase := ""
var quien := "Lucía"
var estado := "dicho"       # dicho, pruebas, habla, fin
var _bt := []
var _n := 0.0
var _cola := []
signal _clic

func jugar(dir: Director) -> void:
	preparar(dir)
	c = Mundo.leer_json("res://demo/datos/testimonio.json")
	var l: Persona = d.actores.lucia
	l.mirar_a = d.j
	d.cine.position = l.global_position + Vector3(0.62, 1.34, 1.85)
	d.cine.look_at(l.global_position + Vector3(0.06, 0.86, 0))
	d.cine.fov = 46
	d.cine.current = true
	await get_tree().process_frame
	await instruye("El testimonio", [c.caso, "Lee lo que dice. Pídele que aclare, o presenta una prueba que la contradiga. Hay más de un camino.", "Si se siente atacada, deja de hablar. Cómo preguntas también cuenta."])
	_dicho()
	await termino
	Partida.v["testimonio.gano"] = 1 if not claves.is_empty() else int(Partida.num("testimonio.gano"))
	Partida.v["testimonio.trato"] = confianza
	if claves.size() > 1:
		Partida.v["testimonio.detalle"] = 1
	l.gesto = ""
	l.hablando = false
	cerrar()

func _quita() -> void:
	for b in _bt:
		b.queue_free()
	_bt = []

func _boton(t: String, f: Callable, x: float, y: float, w: float, tam := 22) -> Button:
	var b := boton_en(Vector2(x, y), t, f, w, tam)
	_bt.append(b)
	return b

func _dicho() -> void:
	_quita()
	estado = "dicho"
	quien = "Lucía"
	frase = "“" + c.dichos[i].t + "”"
	_n = 0
	d.actores.lucia.gesto = "triste" if confianza < 40 else ""
	var y := size.y - 80
	var x := (size.x - 1080) * 0.5
	_boton("‹", func(): _mueve(-1), x, y, 54, 26)
	_boton("›", func(): _mueve(1), x + 1026, y, 54, 26)
	_boton("Que aclare, con calma", func(): _presiona("calma"), x + 70, y, 290)
	_boton("Que aclare, con dureza", func(): _presiona("dura"), x + 374, y, 290)
	_boton("Presentar una prueba", _pruebas, x + 678, y, 334)
	if not claves.is_empty():
		_boton("Terminar el interrogatorio", func(): _cerrar_caso(), size.x - 330, 84, 300, 20)

func _mueve(k: int) -> void:
	i = posmod(i + k, 6)
	_dicho()

func _di(q: String, t: String, g := "") -> void:
	estado = "habla"
	_quita()
	quien = q
	frase = t
	_n = 0
	d.actores.lucia.hablando = q == "Lucía"
	d.actores.lucia.gesto = g
	_boton("E  continuar", func(): _clic.emit(), size.x * 0.5 - 100, size.y - 78, 200, 20)
	await _clic
	d.actores.lucia.hablando = false

func _presiona(tono: String) -> void:
	var x: Array = c.dichos[i][tono]
	vistas[[i, tono]] = 1
	Partida.suma("estilo.cuida" if tono == "calma" else "estilo.explora", 0.15)
	confianza = clampf(confianza + (5 if tono == "calma" else -11), 0, 100)
	await _di(Partida.v.nombre, x[0])
	await _di("Lucía", x[1], "" if tono == "calma" else "sorpresa" if confianza > 40 else "triste")
	_sigue()

func _sigue() -> void:
	if confianza <= 18:
		await _di("Lucía", "Ya no quiero contestar. Perdón. Ya no quiero.", "triste")
		await _di("Nour, desde el estrado", "La testigo puede retirarse. Con eso terminamos.")
		ui.suena("martillo", -6)
		_fin()
	else:
		_dicho()

func _pruebas() -> void:
	_quita()
	estado = "pruebas"
	var w := (size.x - 120 - 4 * 12) / 5.0
	for k in 5:
		var p: Dictionary = c.pruebas[k]
		var b := _boton("", func(): _presenta(p.id), 60 + k * (w + 12), size.y * 0.30, w)
		b.custom_minimum_size = Vector2(w, 210)
		for e in ["normal", "hover", "pressed"]:
			var s := Interfaz.caja(Interfaz.PAPEL if e != "hover" else Color("fff7e4"), 4, Interfaz.VINO if e == "hover" else Color("cdbb97"), 2, 12)
			b.add_theme_stylebox_override(e, s)
		b.set_meta("k", k)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		for q in [[p.n, 22, Interfaz.VINO], [p.t, 20, Color("2c211c")]]:
			var l := ui.etiqueta(q[0], q[1], q[2])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
	_boton("Mejor no", _dicho, size.x * 0.5 - 90, size.y * 0.30 + 232, 180, 20)

func _presenta(id: String) -> void:
	var pr: Dictionary = c.dichos[i].prueba
	var p: Dictionary = c.pruebas.filter(func(x): return x.id == id)[0]
	if not pr.has(id):
		confianza = clampf(confianza - 13, 0, 100)
		await _di(Partida.v.nombre, "Aquí dice: %s" % p.t)
		await _di("Lucía", "No entiendo. ¿Qué tiene que ver con lo que dije?", "duda")
		_sigue()
		return
	var r: Array = pr[id]
	await _di(Partida.v.nombre, r[0])
	if r[2] in ["menor", "nada"]:
		confianza = clampf(confianza - (3 if r[2] == "menor" else 8), 0, 100)
		await _di("Lucía", r[1], "triste" if r[2] == "nada" else "")
		_sigue()
		return
	var nueva := not claves.has(r[2])
	claves[r[2]] = 1
	ui.suena("martillo", -10)
	var z: Array = c.cierres[r[2]]
	await _di("Lucía", "...", "sorpresa")
	await _di("Lucía", z[0], "triste")
	if nueva and claves.size() == 1:
		ui.suena("bien", -12)
	await _di("Lucía", z[1], "sonrisa" if confianza > 60 else "triste")
	if claves.size() == 1:
		await _di("Ravi", "Con eso basta. Puedes terminar aquí. Aunque algo más no cuadra, si quieres seguir.")
		_dicho()
	else:
		await _di("Ravi", "Las dos. Nadie encuentra las dos.")
		_cerrar_caso()

func _cerrar_caso() -> void:
	if confianza > 60:
		await _di("Lucía", "Gracias por preguntarme así. Pensé que iba a ser horrible.", "sonrisa")
	else:
		await _di("Lucía", "¿Ya me puedo ir?", "triste")
	await _di("Nour, desde el estrado", "Caso cerrado. El trofeo regresa el martes, con la falta de ortografía corregida.")
	ui.suena("martillo", -6)
	_fin()

func _fin() -> void:
	_quita()
	estado = "fin"
	termino.emit()

func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev.pressed or ev.is_echo():
		return
	if estado == "habla" and ev.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		_clic.emit()
	elif estado == "dicho":
		match ev.physical_keycode:
			KEY_LEFT, KEY_A: _mueve(-1)
			KEY_RIGHT, KEY_D: _mueve(1)

func _process(dt: float) -> void:
	_n += dt * 55
	_conf = lerpf(_conf, confianza, clampf(dt * 4, 0, 1))
	queue_redraw()

func _renglones(t: String, ancho: float, tam: int) -> Array:
	var r := []
	var l := ""
	for w in t.split(" "):
		if ui.serif.get_string_size(l + w, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
			r.append(l)
			l = ""
		l += w + " "
	r.append(l)
	return r

func _draw() -> void:
	if c.is_empty():
		return
	# quien testifica se ve detras; abajo, lo que dice
	draw_rect(Rect2(0, 0, size.x, 74), Color("17100ecc"))
	texto(Vector2(40, 48), "El testimonio", 34, Interfaz.LATON)
	texto(Vector2(size.x - 520, 46), "Qué tan segura se siente", 20, Interfaz.GRIS)
	var r := Rect2(size.x - 290, 31, 250, 16)
	draw_rect(r, Color("3a2a24"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * _conf / 100.0, 16)), Color("d8402f").lerp(Color("7fc49a"), _conf / 100.0))
	draw_line(r.position + Vector2(r.size.x * 0.18, -3), r.position + Vector2(r.size.x * 0.18, 19), Interfaz.CREMA, 1)
	if estado == "fin":
		return
	if estado == "pruebas":
		draw_rect(Rect2(0, 74, size.x, size.y), Color("17100e99"))
		texto(Vector2(size.x * 0.5, size.y * 0.30 - 66), "“" + c.dichos[i].t + "”", 28, Interfaz.CREMA, true)
		texto(Vector2(size.x * 0.5, size.y * 0.30 - 28), "¿Qué prueba no cuadra con esa frase?", 22, Interfaz.LATON, true)
		return
	var h := 176.0
	var y := size.y - h - 92
	var w := minf(1000, size.x - 80)
	var q := Rect2((size.x - w) * 0.5, y, w, h)
	draw_style_box(Interfaz.caja(Color("1b1311ea"), 14, Color("7d6040"), 1), q)
	texto(q.position + Vector2(30, 36), quien, 21, Interfaz.LATON if quien != Partida.v.nombre else Color("e39a8e"))
	var t := frase.substr(0, int(_n))
	var k := 0
	for l in _renglones(t, w - 70, 31):
		texto(q.position + Vector2(30, 82 + k * 38), l, 31)
		k += 1
	if estado == "dicho":
		for m in 6:
			draw_circle(Vector2(size.x * 0.5 + (m - 2.5) * 22, y + h - 18), 6 if m == i else 4, Interfaz.LATON if m == i else Color("6b5138"), true, -1, true)

func robot(r) -> void:
	for b in r.botones(self):
		if b.text == "Empezar":
			r.clic(b)
			return
	if estado == "habla":
		r.toque(KEY_E)
		r.foto("testimonio_habla_%d" % claves.size())
		return
	if estado == "pruebas":
		r.foto("testimonio_pruebas")
		for b in _bt:
			if b.has_meta("k") and b.get_meta("k") == _rob:
				r.clic(b)
				return
	if estado == "dicho":
		if not claves.is_empty():
			print("    testimonio: confianza ", confianza, " claves ", claves.keys())
			r.clic(_bt[-1])
			return
		var meta := 3
		if r.cfg[4] == "ultima":
			r.clic(_bt[3])
			_rep += 1
			return
		if r.cfg[4] == "azar":
			meta = 1
		if i != meta:
			r.foto("testimonio_dicho")
			r.toque(KEY_D)
			return
		_rob = 1 if meta == 3 else 3
		r.clic(_bt[4])
var _rob := 1
var _rep := 0
