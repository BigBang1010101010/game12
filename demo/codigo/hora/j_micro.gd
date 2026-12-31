extends JuegoHora
## El micrófono: se dice la preparación, se aprieta un remate y se AGUANTA el silencio. Al soltar, se dice.
## El público avisa con el cuerpo: se va inclinando hacia ti, y cuando ya no puede más, alguien tose.

var _num := 0
var _sillas: Node3D
var _pub := []                   # [Persona, posición, giro, inclinación propia]
var _mic: Node3D
var _t := 0.0                    # silencio que llevas
var _a := 1.0
var _b := 2.0
var _esc := -1
var _capa3: Control
var _texto_g := ""
var _tos := false
var _tension := 0.0
var _risa := 0.0
var _bs := []

func entra(hora: float) -> void:
	await u.entra("fiesta", hora + 8.0, "centro", ["8a7a86", 0.5])
	var o: Vector3 = d.sala.nodo.position
	d.son.ambientes({"platica": -24.0})
	var ob := Obra.new("Sillas", 9)
	var gente := []
	for f in 2:
		for i in 5:
			var p := Vector3((i - 2) * 0.86 + (0.2 if f else -0.1), 0, 0.55 + f * 1.05)
			ob.silla(p, 0.0, Color("4a3020"), Color("5b1f26"))
			gente.append(p)
	# tarima, telón de fondo y foco
	ob.en(Vector3.ZERO)
	ob.caja("tablones", Vector3(0, 0, -2.6), Vector3(3.6, 0.16, 1.9), Color("6b452e"))
	for i in 15:
		ob.caja("tela", Vector3(-1.75 + i * 0.25, 0.1, -3.52 + 0.05 * (i % 2)), Vector3(0.26, 2.9, 0.10), Color("7a1f2c").darkened(0.12 * (i % 2)), false, 2)
	ob.foco(Vector3(0.4, 2.7, -1.0), Color("fff0d8"), 3.0, 4.6)
	_sillas = pieza(ob)
	_sillas.set_meta("asientos", ob.asientos)
	d.add_child(_sillas)
	_sillas.position = o
	var om := Obra.new("Mic", 4)
	om.en(Vector3.ZERO)
	om.cil("metal", Vector3.ZERO, 0.15, 0.13, 0.03, Color("23252b"), 20)
	om.cil("metal", Vector3(0, 0.03, 0), 0.011, 0.011, 1.40, Color("9a9da0"), 10)
	om.cil("metal", Vector3(0, 1.42, 0.0), 0.017, 0.022, 0.15, Color("23252b"), 12, Basis(Vector3.RIGHT, -0.9))
	om.cil("metal", Vector3(0, 1.505, -0.115), 0.034, 0.034, 0.06, Color("b9bcc0"), 14, Basis(Vector3.RIGHT, -0.9))
	_mic = pieza(om)
	d.sala.nodo.add_child(_mic)
	_mic.position = Vector3(0, 0.16, -2.2)
	_mic.rotation.y = 0.0
	var l := u.presta(gente.map(func(p): return [p + Vector3(0, 0.05, 0), 0.0]), "Sentado")
	_pub = []
	for i in l.size():
		var q := Director.acomodar_asiento(_sillas, o + gente[i] + Vector3(0, 0.05, 0), 0.0)
		l[i].position = q[0] - o
		l[i].rotation.y = q[1]
		_pub.append([l[i], l[i].position, l[i].rotation.y, u.rng.randf_range(0.75, 1.2)])
	j.llevar(o + Vector3(1.7, 0.05, -1.2), 0.0)
	var t := u.pon("theo", o + Vector3(2.7, 0.05, -1.7), 0.0)
	t.rotation.y = d.mirar_hacia(t.position, j.global_position)
	t.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, t.position)
	Barrendero.pon(u, o + Vector3(-4.4, 0.05, 2.9), -0.7, "bolsas")
	u.abre(0.4)

func termina() -> void:
	if is_instance_valid(_sillas):
		_sillas.queue_free()
	limpia()

func juega() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	var th: Persona = d.actores.theo
	th.position = o + Vector3(2.5, 0.05, -1.9)
	th.rotation.y = d.mirar_hacia(th.position, o + Vector3(0, 0, -2.4))
	th.mirar_a = j
	j.fijo = true
	j.global_position = o + Vector3(0, 0.16, -2.62)
	j.cuerpo.rotation.y = PI
	j.persona.mirar_a = null
	j.persona.tocar("Quieto", 0.0)
	d.son.musica("", -20, true, 0.3)
	_capa3 = Control.new()
	_capa3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa3.draw.connect(_pinta)
	capa().add_child(_capa3)
	var par := ui.parado()
	var chs: Array = u.T.chistes.duplicate()
	chs.shuffle()
	var lista := []
	var risas := 0
	var seg := 0.0
	_risa = 0.0
	await camara(o + Vector3(0.9, 2.2, 3.7), o + Vector3(0, 1.35, -2.4), 46.0 if not par else 62.0, 0.5)
	ui.grande("Mantén un remate", "Aguanta el silencio y suéltalo cuando ya no puedan más.", 1.7)
	await u.espera(1.2)
	for i in 5:
		var ch: Array = chs[i]
		cabeza({"t": "", "de": 5, "lista": lista})
		_num = i
		# la preparación
		_texto_g = ch[0]
		_t = 0.0
		_esc = -1
		_tos = false
		_tension = 0.0
		u.bita.leyo(ch[0])
		Persona.habla_texto = ch[0]
		Persona.habla_inicio = Persona.ahora()
		j.persona.hablando = true
		j.persona.tocar("Hablar", 0.2)
		camara(o + Vector3(-0.75, 1.75, -0.35), o + Vector3(0, 1.60, -2.62), 40.0 if not par else 44.0, 0.9)
		var t := 0.0
		var lee: float = clampf(str(ch[0]).length() / 17.0, 1.1, 2.4)
		u.bita.modo("mira")
		while t < lee:
			t += await cuadro()
			_mueve(0.0)
			_capa3.queue_redraw()
		j.persona.hablando = false
		# los dos remates; cada uno pide su silencio
		var r: Array = ch[1]
		_bs = []
		var W := ui.raiz.size.x
		var H := ui.raiz.size.y
		var bw := minf(W - 48.0, 560.0) if not par else W - 48.0
		for k in 2:
			var b := ui.boton(r[k], func(): pass, HoraUI.BLANCO, 27)
			b.custom_minimum_size = Vector2(bw, 96)
			b.size = b.custom_minimum_size
			b.position = Vector2(W * 0.5 + (k * 2 - 1) * (bw * 0.5 + 8) - bw * 0.5, H - 126) if not par else Vector2(24, H - 330 + k * 108)
			capa().add_child(b)
			_bs.append(b)
			b.button_down.connect(func(): if _esc < 0: _esc = k)
			u.bita.leyo(r[k])
		u.bita.modo("juega")
		var esp := 0.0
		var plan := u.rng.randi() % 2
		while _esc < 0:
			var dt := await cuadro()
			esp += dt
			_mueve(0.0)
			_capa3.queue_redraw()
			for q in 2:
				if Input.is_physical_key_pressed(KEY_1 + q):
					_esc = q
			if auto and esp > 1.6 and auto.habil != "nada":
				_esc = plan
			if auto and auto.habil == "nada" and esp > 3.0:
				_esc = 0
		u.bita.ev("elige", {"n": 2, "yo": true, "que": "remate"})
		_bs[1 - _esc].modulate.a = 0.0
		# el silencio
		var centro := 1.15 + str(r[_esc]).length() * 0.016 + u.rng.randf_range(-0.15, 0.45)
		var ancho: float = [0.80, 0.50, 0.36][nivel]
		_a = centro - ancho * 0.5
		_b = centro + ancho * 0.5
		d.son.ambientes({"platica": -50.0}, 0.3)
		j.persona.tocar("Quieto", 0.3)
		j.persona.gesto = "duda"
		var fin := 99.0
		if auto:
			fin = centro + pulso() * 1.6 if auto.habil != "nada" else 0.05
		_t = 0.0
		var c0 := d.cine.global_transform
		var ltic := 0
		while true:
			var dt := await cuadro()
			if get_tree().paused:
				continue
			_t += dt
			_tension = clampf(_t / _a, 0.0, 1.0) if _t < _b else maxf(0.0, 1.0 - (_t - _b) * 1.6)
			_mueve(_tension)
			# la cámara se te acerca mientras aguantas
			d.cine.fov = lerpf(40.0 if not par else 44.0, 27.0 if not par else 31.0, clampf(_t / _b, 0.0, 1.0))
			if int(_t * 2.0) != ltic:
				ltic = int(_t * 2.0)
				Jugo.toca("h_paso_robot" if false else "balon", -26 + 10.0 * _tension, 0.55)
			if _t > _b and not _tos:
				_tos = true
				Jugo.toca("h_tos", -4)
			_capa3.queue_redraw()
			var sigue: bool = _bs[_esc].button_pressed or Input.is_physical_key_pressed(KEY_1 + _esc)
			if auto:
				sigue = _t < fin
			if (not sigue and _t > 0.05) or _t > _b + 1.6:
				break
		d.cine.global_transform = c0
		seg += _t
		for b in _bs:
			b.queue_free()
		# el remate
		_texto_g = r[_esc]
		var q := 0
		if _t >= _a and _t <= _b:
			q = 2
		elif _t > _a * 0.68 and _t < _b * 1.32:
			q = 1
		risas += q
		lista.append(q > 0)
		_t = -1.0
		_esc = -1
		j.persona.gesto = "sonrisa"
		_capa3.queue_redraw()
		u.bita.modo("mira")
		await u.espera(0.30)
		_risa = [0.0, 0.55, 1.0][q]
		Jugo.toca("h_redoble", -9 if q > 0 else -30, 1.0)
		if q == 2:
			Jugo.toca("h_risa_grande", -2)
			Jugo.sacude(0.35)
			Jugo.vibra(40)
			Jugo.racha("risa", "bien", -14, 6, 40.0)
			ui.salta(["¡JA JA JA!", "¡No puede ser!", "¡Otra!"][i % 3], ui.raiz.size * Vector2(0.5, 0.24), HoraUI.SOL, 76)
		elif q == 1:
			Jugo.toca("h_risa", -7)
			ui.salta("Ja.", ui.raiz.size * Vector2(0.5, 0.24), HoraUI.BIEN, 60)
		else:
			Jugo.toca("h_tos", -6)
			ui.salta("..." if _tos else "Muy rápido.", ui.raiz.size * Vector2(0.5, 0.24), HoraUI.MAL, 54)
		# así se ve desde donde estás tú
		camara(o + Vector3(0.75, 2.15, -3.3), o + Vector3(0, 0.95, 1.2), 56.0 if not par else 70.0, 0.0)
		cabeza({"lista": lista})
		var t2 := 0.0
		while t2 < [0.95, 1.35, 1.9][q]:
			t2 += await cuadro()
			_risa = move_toward(_risa, 0.0, get_process_delta_time() * 0.45)
			_mueve(0.0)
		d.son.ambientes({"platica": -30.0}, 0.4)
		_texto_g = ""
		j.persona.gesto = ""
	_risa = 0.0
	_mueve(0.0)
	j.fijo = false
	limpia()
	_capa3 = null
	var meta: int = [5, 7, 9][nivel]
	var n := lista.count(true)
	var gano := risas >= meta or n == lista.size()
	return {"gano": gano, "cerca": absi(risas - meta) <= 1, "p": risas / 10.0, "grande": "%d de 5 pegaron" % n, "chico": ("Aplausos. De pie, uno. Buscaba su abrigo." if gano else "Alguien aplaudió por lástima. Eso también cuenta."), "dato": {"n": n, "seg": int(roundf(seg))}}

## El público: se inclina con el silencio y brinca con la risa
func _mueve(ten: float) -> void:
	for x in _pub:
		var p: Persona = x[0]
		if not is_instance_valid(p):
			continue
		var k: float = x[3]
		var f: float = u.bita.t * (9.0 + 3.0 * k) + k * 40.0
		p.position = x[1] + Vector3(0, absf(sin(f)) * 0.045 * _risa * k, -0.10 * ten * k)
		p.rotation = Vector3(-0.16 * ten * k + sin(f * 0.5) * 0.10 * _risa, x[2] + sin(f * 0.37) * 0.16 * _risa, sin(f * 0.61) * 0.06 * _risa)
		if p.porte:
			p.porte.risa = clampf(_risa * (0.75 + 0.35 * k), 0.0, 1.0)
		p.gesto = "sonrisa" if _risa > 0.15 else ("sorpresa" if ten > 0.7 else "")

func _pinta() -> void:
	var W := _capa3.size.x
	var H := _capa3.size.y
	var par := ui.parado()
	if _texto_g != "":
		var y := H - (170.0 if not par else 390.0)
		# en dos renglones si no cabe
		var l := [_texto_g]
		if ui.negra.get_string_size(_texto_g, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x > W - 80:
			var ps := _texto_g.split(" ")
			var m := ps.size() / 2
			l = [" ".join(ps.slice(0, m)), " ".join(ps.slice(m))]
		for i in l.size():
			_texto(l[i], Vector2(W * 0.5, y - (l.size() - 1 - i) * 46), 40, HoraUI.BLANCO, ui.negra, _capa3)
	if _esc >= 0 and _t > 0.0:
		var c := Vector2(W * 0.5 + (210.0 if not par else 0.0), H * (0.24 if not par else 0.16))
		var r := 58.0
		_capa3.draw_arc(c, r, 0, TAU, 48, Color(0, 0, 0, 0.45), 18, true)
		var tot := _b * 1.45
		if nivel < 2 and (nivel == 0 or _num == 0 or _t < 0.55):   # el primer chiste siempre enseña dónde soltar
			_capa3.draw_arc(c, r, -PI / 2 + TAU * _a / tot, -PI / 2 + TAU * _b / tot, 30, HoraUI.BIEN, 12, true)
		if nivel < 2:
			_capa3.draw_arc(c, r, -PI / 2, -PI / 2 + TAU * clampf(_t / tot, 0, 1), 40, HoraUI.BLANCO if not _tos else HoraUI.MAL, 7, true)
		_texto("shh", c + Vector2(0, 11), 34, Color(1, 1, 1, 0.5 + 0.5 * _tension), ui.negra, _capa3)

func despues(r: Dictionary) -> void:
	var o: Vector3 = d.sala.nodo.position
	j.llevar(o + Vector3(1.7, 0.05, -1.2), 0.0)
	var t: Persona = d.actores.theo
	t.position = o + Vector3(2.7, 0.05, -1.7)
	t.rotation.y = d.mirar_hacia(t.position, j.global_position)
	t.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, t.position)
	await super(r)

func para_foto() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	_mic.visible = false
	return {"ids": ["theo"], "centro": o + Vector3(0, 0.16, -2.2), "cam": o + Vector3(-0.35, 1.55, 0.35), "barre": [o + Vector3(2.7, 0.05, -2.9), 2.6, "bolsas"]}
