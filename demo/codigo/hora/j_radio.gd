extends JuegoHora
## Al aire: un disco suena y otro espera. Se le cambia la velocidad con el control y se empuja con el dedo
## hasta que las rayas de los dos caigan juntas. Entonces, ¡suéltalo! Los dos ritmos suenan de verdad.

const RIT := ["h_ritmo_a", "h_ritmo_b", "h_ritmo_c"]
const BPM := 100.0
var _pa: AudioStreamPlayer
var _pb: AudioStreamPlayer
var _fa := 0.0                   # golpes que lleva el disco que suena
var _fb := 0.0
var _vel := 1.0                  # velocidad del que entra
var _malo := 1.0                 # con qué velocidad venía
var _junto := 0.0
var _platos := []
var _capa3: Control
var _sl: HSlider
var _accion := ""
var _resta := 1.0
var _luz: MeshInstance3D
var _empuja := 0.0
var _pulso := 0.0
var _bs := []
var _suelta := false

func _cabina() -> Dictionary:
	var o := Obra.new("Cabina", 23)
	var w := 5.6
	var f := 4.4
	var h := 2.7
	o.piso(w, f, "alfombra", Color("4a4152"))
	o.techo(w, f, h, "yeso", Color("3a3640"))
	o.cuarto(w, f, h, [], [], [], [], "yeso", Color("4f4660"), 0.9, Color("5a3d2a"))
	# espuma en la pared, discos y calcomanías
	for i in 12:
		for k in 4:
			o.caja("tela", Vector3(-2.2 + i * 0.4, 1.15 + k * 0.36, -f / 2 + 0.05), Vector3(0.36, 0.32, 0.07 if (i + k) % 2 else 0.12), Color("4b4660") if (i + k) % 2 else Color("5d5676"), false, 2)
	o.en(Vector3(2.55, 0, 0.3), -PI / 2)
	o.caja("roble", Vector3.ZERO, Vector3(2.2, 1.9, 0.36), Color("6b452e"))
	for k in 4:
		for i in 30:
			o.caja("liso", Vector3(-1.0 + i * 0.068, 0.12 + k * 0.45, 0.10), Vector3(0.05, 0.33, 0.20), [Color("c22a34"), Color("e8e2d2"), Color("2f6fb3"), Color("23252b"), Color("d9a02c"), Color("3f7d4e"), Color("8b6bd9")][(i * 5 + k * 3) % 7])
	# mesa con los dos platos y la mezcladora
	o.en(Vector3.ZERO)
	o.mesa(Vector3(0, 0, -0.75), 0, 2.5, 0.85, 0.86, Color("3a2a22"))
	for s in [-1, 1]:
		o.en(Vector3(s * 0.62, 0.86, -0.75))
		o.caja("liso", Vector3.ZERO, Vector3(0.62, 0.10, 0.56), Color("5b5f6d"))
		o.caja("liso", Vector3(0, 0.012, 0.281), Vector3(0.58, 0.012, 0.006), Color("c9ccd4"))
		o.cil("liso", Vector3(-0.05, 0.10, 0), 0.240, 0.240, 0.022, Color("c4c7cd"), 40)
		o.cil("liso", Vector3(0.24, 0.10, -0.18), 0.028, 0.028, 0.07, Color("d5d8dc"), 14)
		o.caja("luz", Vector3(0.24, 0.101, 0.20), Vector3(0.05, 0.012, 0.05), Color("ff7a5c") if s < 0 else Color("6fd6e4"))
		o.cil("liso", Vector3(0.24, 0.165, -0.18), 0.008, 0.008, 0.27, Color("eceef0"), 8, Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, PI / 2))
	o.en(Vector3(0, 0.86, -0.75))
	o.caja("liso", Vector3.ZERO, Vector3(0.44, 0.11, 0.52), Color("3f434f"))
	# agujas de volumen hechas de lucecitas
	for s in [-1, 1]:
		for k in 8:
			o.caja("luz", Vector3(s * 0.195, 0.111, 0.10 - k * 0.036), Vector3(0.022, 0.008, 0.022), Color("6fe08a") if k < 5 else (Color("ffd66b") if k < 7 else Color("ff5a4a")))
	for i in 3:
		for k in 4:
			o.cil("liso", Vector3(-0.11 + i * 0.11, 0.11, -0.19 + k * 0.08), 0.019, 0.016, 0.028, Color("e4e6ea"), 12)
	for i in 3:
		o.caja("liso", Vector3(-0.11 + i * 0.11, 0.11, 0.17), Vector3(0.035, 0.02, 0.05), Color("ff7a5c"))
	# micrófono de brazo
	o.en(Vector3(-1.05, 0.86, -1.05))
	o.cil("liso", Vector3.ZERO, 0.014, 0.014, 0.55, Color("9a9da0"), 8, Basis(Vector3.BACK, -0.35))
	o.cil("liso", Vector3(0.19, 0.51, 0), 0.012, 0.012, 0.42, Color("9a9da0"), 8, Basis(Vector3.BACK, -1.2))
	o.cil("liso", Vector3(0.56, 0.54, 0.0), 0.040, 0.040, 0.13, Color("1b1d22"), 16)
	o.pieza("potted_plant_02", Vector3(-2.3, 0, -1.6) if false else Vector3(-2.35, 0.0, -1.7), 0.4, 0.62)
	o.en(Vector3.ZERO)
	# lámpara sobre los platos, luz morada de un lado y tira de luz detrás de la mesa
	o.foco(Vector3(0.0, 2.2, 0.05), Color("ffdcb0"), 2.6, 5.5)
	o.foco(Vector3(-2.0, 1.9, -1.0), Color("a888ff"), 2.6, 4.6)
	o.foco(Vector3(2.0, 1.7, -1.5), Color("ff8a6a"), 1.6, 3.4)
	o.caja("luz", Vector3(0, 0.80, -1.19), Vector3(2.5, 0.02, 0.02), Color("b58cff"))
	o.caja("luz", Vector3(0, 2.18, -f / 2 + 0.12), Vector3(3.6, 0.025, 0.02), Color("ff8a6a"))
	var n := pieza(o, true)
	return {"nodo": n, "marcas": {"entra": [Vector3(0.2, 0.05, 0.9), 0.0]}}

func entra(hora: float) -> void:
	await u.entra_obra(_cabina(), hora, ["b9accf", 0.92])
	var o: Vector3 = d.sala.nodo.position
	d.son.ambientes({"sala": -28.0})
	_platos = []
	for s in [-1, 1]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.222
		c.bottom_radius = 0.222
		c.height = 0.006
		m.mesh = c
		var mt := ShaderMaterial.new()
		mt.shader = Shader.new()
		mt.shader.code = """shader_type spatial;
uniform vec4 centro : source_color;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float r = length(p.xz) / 0.222;
	float a = atan(p.z, p.x);
	vec3 v = vec3(0.018) + 0.02 * step(0.5, fract(r * 34.0));
	// cuatro marcas en la orilla: una por golpe
	float m = step(0.90, r) * step(0.93, cos(a * 4.0));
	float et = step(r, 0.36);
	v = mix(v, centro.rgb, et);
	v = mix(v, vec3(1.0, 0.93, 0.7), m);
	v = mix(v, vec3(0.95), et * step(0.985, cos(a - 0.6)) * step(0.12, r));
	ALBEDO = v;
	ROUGHNESS = 0.32;
}"""
		mt.set_shader_parameter("centro", Color("e2603f") if s < 0 else Color("37a3b3"))
		m.material_override = mt
		d.sala.nodo.add_child(m)
		m.position = Vector3(s * 0.62 - 0.05, 0.986, -0.75)
		_platos.append(m)
	# letrero de AL AIRE
	var l := Label3D.new()
	l.text = "AL AIRE"
	l.font = ui.negra
	l.font_size = 90
	l.pixel_size = 0.0028
	l.modulate = Color("ff5a4a")
	l.outline_size = 0
	l.position = Vector3(0, 2.36, -2.06)
	d.sala.nodo.add_child(l)
	j.llevar(o + Vector3(0.3, 0.05, 0.75), 0.0)
	var z := u.pon("zara", o + Vector3(-0.75, 0.05, 0.35), 0.0)
	z.rotation.y = d.mirar_hacia(z.position, j.global_position)
	z.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, z.position)
	Barrendero.pon(u, o + Vector3(1.75, 0.05, -1.55), -0.5, "barre")
	u.abre(0.4)

func _toca(p: AudioStreamPlayer, n: String, db: float) -> void:
	var s: AudioStreamOggVorbis = load("res://demo/audio/%s.ogg" % n)
	s.loop = true
	p.stream = s
	p.volume_db = db
	p.play()

func juega() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	d.quitar("walter")
	d.actores.erase("walter")
	j.fijo = true
	j.visible = false
	var z: Persona = d.actores.zara
	z.position = o + Vector3(1.25, 0.05, -1.45)
	z.rotation.y = PI - 0.5
	z.mirar_a = null
	z.porte.ritmo = 0.0
	Porte.compas = BPM
	var par := ui.parado()
	await camara(o + (Vector3(0, 1.98, 0.52) if not par else Vector3(0, 2.25, 0.62)), o + Vector3(0, 1.02 if not par else 0.92, -0.95), 50.0 if not par else 66.0, 0.6)
	for q in [_pa, _pb]:
		if q:
			q.queue_free()
	_pa = AudioStreamPlayer.new()
	_pb = AudioStreamPlayer.new()
	add_child(_pa)
	add_child(_pb)
	_capa3 = Control.new()
	_capa3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa3.draw.connect(_pinta)
	capa().add_child(_capa3)
	_controles()
	ui.grande("Que las rayas caigan juntas", "Velocidad con el control. Empujón con los botones.", 1.6)
	u.bita.modo("juega")
	var orden := [0, 1, 2]
	orden.shuffle()
	_toca(_pa, RIT[orden[0]], -9.0)
	_fa = 0.0
	z.porte.ritmo = 0.5
	z.tocar("Quieto", 0.2)
	z.gesto = "sonrisa"
	Porte.cero = Persona.ahora()
	var lista := []
	var suma := 0.0
	for k in 3:
		var seg: float = [38.0, 27.0, 23.0][nivel]
		_resta = 1.0
		_junto = 0.0
		_suelta = false
		var signo := 1.0 if u.rng.randf() < 0.5 else -1.0
		_vel = 1.0 + signo * u.rng.randf_range(0.055, 0.115) * [0.8, 1.0, 1.15][nivel]
		_malo = _vel
		_sl.value = _vel
		_fb = _fa + u.rng.randf_range(0.25, 0.75)
		_toca(_pb, RIT[orden[(k + 1) % 3]], -14.0)
		_pb.pitch_scale = _vel
		_pb.seek(fposmod(_fb * 60.0 / BPM, _pb.stream.get_length()))
		var rob := {"t": 1.4, "f": 0}
		var ok := false
		var tsync := 0.0
		while _resta > 0.0:
			var dt := await cuadro()
			if get_tree().paused:
				continue
			_resta -= dt / seg
			cabeza({"t": "", "de": 3, "lista": lista, "seg": _resta})
			var ga := int(_fa)
			_fa += dt * BPM / 60.0
			_fb += dt * BPM / 60.0 * _vel + _empuja * dt * 0.42
			if int(_fa) != ga:
				_pulso = 1.0
			_pulso = move_toward(_pulso, 0.0, dt * 4.0)
			tsync += dt
			if tsync > (0.35 if _empuja != 0.0 else 2.5):
				tsync = 0.0
				if _pb.playing:
					var quiero := fposmod(_fb * 60.0 / BPM, _pb.stream.get_length())
					if absf(angle_difference(quiero / _pb.stream.get_length() * TAU, _pb.get_playback_position() / _pb.stream.get_length() * TAU)) * _pb.stream.get_length() / TAU > 0.03:
						_pb.seek(quiero)
			_pb.pitch_scale = _vel
			_platos[0].rotation.y = -_fa * TAU / 4.0
			_platos[1].rotation.y = -_fb * TAU / 4.0
			var df := _desfase()
			var cerca: bool = absf(df) < [0.090, 0.060, 0.048][nivel] and absf(_vel - 1.0) < [0.016, 0.012, 0.010][nivel]
			_junto = move_toward(_junto, 1.0 if cerca else 0.0, dt * ([0.95, 0.75, 0.65][nivel] if cerca else 0.9))
			_bs[2].disabled = _junto < 1.0
			_capa3.queue_redraw()
			if auto:
				_robot(dt, rob)
			if _suelta and _junto >= 1.0:
				ok = true
				break
			_suelta = false
		lista.append(ok)
		if ok:
			suma += 0.6 + 0.4 * _resta
			Jugo.toca("destello", -6)
			Jugo.racha("mezcla", "bien", -8, 6, 120.0)
			Jugo.sacude(0.35)
			Jugo.vibra(40)
			ui.salta("¡Ni se notó!" if _resta > 0.4 else "¡Entró!", ui.raiz.size * Vector2(0.5, 0.36), HoraUI.SOL, 70)
			Jugo.estalla(d.sala.nodo, o + Vector3(0, 1.4, -0.9), "papelito", 34, 2.6)
		else:
			Jugo.toca("h_robot_mal", -8)
			ui.salta("Dos trenes", ui.raiz.size * Vector2(0.5, 0.36), HoraUI.MAL, 58)
		# el que entraba ahora es el que suena
		var w := create_tween()
		w.tween_property(_pa, "volume_db", -40.0, 0.5)
		w.parallel().tween_property(_pb, "volume_db", -9.0, 0.4)
		_vel = 1.0
		_pb.pitch_scale = 1.0
		var t := 0.0
		while t < 0.95:
			var dt := await cuadro()
			t += dt
			_fa += dt * BPM / 60.0
			_fb += dt * BPM / 60.0
			_platos[0].rotation.y = -_fa * TAU / 4.0
			_platos[1].rotation.y = -_fb * TAU / 4.0
			_junto = 1.0 if ok else 0.0
			_capa3.queue_redraw()
		_pa.stop()
		var x := _pa
		_pa = _pb
		_pb = x
		_fa = _fb
		cabeza({"lista": lista})
	for q in [_pa, _pb]:
		create_tween().tween_property(q, "volume_db", -50.0, 0.7)
	await u.espera(0.4)
	z.porte.ritmo = 0.0
	limpia()
	_capa3 = null
	_bs.clear()
	j.visible = true
	j.fijo = false
	var n := lista.count(true)
	var meta: int = [2, 3, 3][nivel]
	var gano := n >= meta
	return {"gano": gano, "cerca": n == meta, "p": suma / 3.0, "grande": "%d de 3 discos" % n, "chico": "Se oyó como una sola canción." if n == 3 else ("Casi nadie se dio cuenta." if n == 2 else "Llamó alguien. Colgó."), "dato": {"n": n}}

## Qué tan lejos cae un golpe del otro: -0.5 a 0.5
func _desfase() -> float:
	return fposmod(_fb - _fa + 0.5, 1.0) - 0.5

func _controles() -> void:
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var par := ui.parado()
	_bs = []
	_sl = HSlider.new()
	_sl.min_value = 0.86
	_sl.max_value = 1.14
	_sl.step = 0.001
	_sl.value = 1.0
	var w := minf(W - 60.0, 680.0)
	_sl.custom_minimum_size = Vector2(w, 74)
	_sl.size = _sl.custom_minimum_size
	_sl.position = Vector2(W * 0.5 - w * 0.5, H - (196 if not par else 380))
	_sl.focus_mode = Control.FOCUS_NONE
	var riel := HoraUI.caja(Color(1, 1, 1, 0.28), 9, Vector2(0, 9))
	_sl.add_theme_stylebox_override("slider", riel)
	_sl.add_theme_stylebox_override("grabber_area", HoraUI.caja(Color(1, 1, 1, 0.0), 9, Vector2(0, 9)))
	_sl.add_theme_stylebox_override("grabber_area_highlight", HoraUI.caja(Color(1, 1, 1, 0.0), 9, Vector2(0, 9)))
	var g := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length()
			g.set_pixel(x, y, Color(HoraUI.BLANCO if r > 22 else HoraUI.SABOR.gente, clampf(31.5 - r, 0, 1)))
	var gt := ImageTexture.create_from_image(g)
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_sl.add_theme_icon_override(k, gt)
	_sl.value_changed.connect(func(v): _vel = v)
	capa().add_child(_sl)
	var l := [["Atrás", -1.0], ["Adelante", 1.0]]
	for i in 2:
		var b := ui.boton(l[i][0], func(): pass, Color("2b3140"), 27)
		b.custom_minimum_size = Vector2(190, 84)
		b.position = Vector2(W * 0.5 - (w * 0.5) if i == 0 else W * 0.5 + w * 0.5 - 190, H - (108 if not par else 270))
		b.button_down.connect(func():
			_empuja = l[i][1]
			u.bita.ev("toca", {"que": "empuja"}))
		b.button_up.connect(func(): _empuja = 0.0)
		capa().add_child(b)
		_bs.append(b)
	var s := ui.boton("¡Suéltalo!", func(): _suelta = true, HoraUI.SABOR.cuerpo, 31)
	s.custom_minimum_size = Vector2(w - 400.0, 84)
	s.position = Vector2(W * 0.5 - s.custom_minimum_size.x * 0.5, H - (108 if not par else 270))
	if par:
		s.custom_minimum_size = Vector2(w, 96)
		s.position = Vector2(W * 0.5 - w * 0.5, H - 176)
	s.disabled = true
	capa().add_child(s)
	_bs.append(s)

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and not ev.echo and not _bs.is_empty() and not ui.ocupado:
		if ev.physical_keycode in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]:
			_empuja = (-1.0 if ev.physical_keycode in [KEY_A, KEY_LEFT] else 1.0) if ev.pressed else 0.0
			get_viewport().set_input_as_handled()
		elif ev.pressed and ev.physical_keycode in [KEY_W, KEY_UP, KEY_S, KEY_DOWN]:
			_sl.value += 0.006 if ev.physical_keycode in [KEY_W, KEY_UP] else -0.006
			get_viewport().set_input_as_handled()
		elif ev.pressed and ev.physical_keycode in [KEY_SPACE, KEY_E, KEY_ENTER]:
			_suelta = true
			get_viewport().set_input_as_handled()

func _pinta() -> void:
	var W := _capa3.size.x
	var H := _capa3.size.y
	var par := ui.parado()
	var y := H - (330.0 if not par else 560.0)
	var w := minf(W - 60.0, 1000.0)
	var x0 := (W - w) * 0.5
	var cx := W * 0.5
	var paso := 128.0
	_capa3.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.55), 16), Rect2(x0, y - 58, w, 116))
	# dos peines de rayas que avanzan hacia la línea de en medio
	for q in [[_fa, -1.0, Color("ff8a66")], [_fb, 1.0, Color("6fd6e4")]]:
		var esp: float = paso / (1.0 if q[1] < 0 else _vel)
		var f: float = q[0]
		for i in range(int(floorf(f)) - 5, int(floorf(f)) + 6):
			var x: float = cx + (i - f) * esp
			if x < x0 + 14 or x > x0 + w - 14:
				continue
			var fuerte: bool = posmod(i, 4) == 0
			var a := y + (-50.0 if q[1] < 0 else 4.0)
			_capa3.draw_line(Vector2(x, a), Vector2(x, a + 46), q[2], 11.0 if fuerte else 6.0, true)
	var c := HoraUI.BLANCO.lerp(HoraUI.BIEN, _junto)
	_capa3.draw_line(Vector2(cx, y - 66), Vector2(cx, y + 66), c, 5.0 + 5.0 * _pulso, true)
	if _junto > 0.02:
		_capa3.draw_style_box(HoraUI.caja(HoraUI.BIEN, 5), Rect2(cx - w * 0.25 * _junto, y + 72, w * 0.5 * _junto, 11))
	if nivel == 0 and _junto < 0.1:
		var t := "El azul va rápido" if _vel > 1.016 else ("El azul va lento" if _vel < 0.984 else ("Empújalo atrás" if _desfase() > 0 else "Empújalo adelante"))
		_texto(t, Vector2(cx, y - 80), 28, HoraUI.SOL, ui.negra, _capa3)

func _robot(dt: float, r: Dictionary) -> void:
	if auto.habil == "nada":
		return
	r.t -= dt
	if r.t > 0.0:
		return
	if _junto >= 1.0:
		_suelta = true
		r.t = 0.4
		return
	if _empuja != 0.0:
		_empuja = 0.0
		r.t = 0.5
		return
	var ev := _vel - 1.0
	if absf(ev) > 0.009:
		# corrige casi todo el error, con mano humana
		_sl.value = _vel - ev * u.rng.randf_range(0.55, 1.05) + u.rng.randfn(0.0, 0.004 if auto.habil == "bien" else 0.012)
		r.t = u.rng.randf_range(0.8, 1.4) if auto.habil == "bien" else u.rng.randf_range(1.4, 2.4)
	else:
		var df := _desfase()
		if absf(df) > 0.045:
			_empuja = -signf(df)
			r.t = clampf(absf(df) / 0.42 + u.rng.randfn(0.0, 0.06 if auto.habil == "bien" else 0.16), 0.05, 1.4)
		else:
			r.t = 0.2

func termina() -> void:
	for q in [_pa, _pb]:
		if q and is_instance_valid(q):
			q.stop()
	limpia()

func despues(r: Dictionary) -> void:
	var o: Vector3 = d.sala.nodo.position
	j.llevar(o + Vector3(0.3, 0.05, 0.75), 0.0)
	var z: Persona = d.actores.zara
	z.position = o + Vector3(-0.75, 0.05, 0.35)
	z.rotation.y = d.mirar_hacia(z.position, j.global_position)
	z.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, z.position)
	await super(r)

func para_foto() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	return {"ids": ["zara"], "centro": o + Vector3(-0.35, 0.05, 0.25), "cam": o + Vector3(-1.1, 1.5, 2.0), "barre": [o + Vector3(1.75, 0.05, -1.45), PI * 0.93, "barre"]}
