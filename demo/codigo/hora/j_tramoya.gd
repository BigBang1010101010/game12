extends JuegoHora
## Detrás del telón: tres cuerdas (luz, telón, trueno) y una obra que no se detiene. Las palabras se van prendiendo
## como en un karaoke; cuando llega la palabra marcada, se jala la cuerda que le toca. Todo pasa de verdad en el escenario.

## [quién, texto]. La palabra entre asteriscos es la entrada; l luz, c telón, t trueno
const OBRA := [
	["reina", "¡Que empiece la *función*!", "c"], ["reina", "Ya salió el *sol* y el rey sigue dormido.", "l"], ["rey", "No estoy dormido. Estoy *furioso*.", "t"],
	["reina", "Miren. Ni la *luna* se quiso quedar.", "l"], ["rey", "Se fue por la cuenta de la *luz*.", "l"], ["reina", "¡Mi madre te lo *advirtió*!", "t"],
	["rey", "Voy a cerrar los *ojos* un momento.", "c"], ["reina", "Eso dijiste el *día* de la boda.", "l"], ["rey", "¡Ese día *gritaste*!", "t"],
	["reina", "¡Grité porque se cayó el *telón*!", "c"], ["rey", "Te amo como al primer *rayo* de la mañana.", "l"], ["reina", "Ay, no. Me va a dar un *infarto*.", "t"],
	["rey", "¿Eso fue un *trueno*?", "t"], ["reina", "Fue tu *estómago*.", "t"], ["rey", "Y así se acaba el *cuento*.", "c"]]
const CUERDA := {"l": ["Luz", Color("ffc93c")], "c": ["Telón", Color("d8432e")], "t": ["Trueno", Color("8b6bd9")]}
var _esc: Node3D
var _tel := []
var _telon := 1.0                # 1 cerrado, 0 abierto
var _telon_a := 1.0
var _sol: Node3D
var _luna: Node3D
var _sol_y := 0.0
var _sol_a := 0.0
var _rayo := 0.0
var _foco: OmniLight3D
var _cielo: ShaderMaterial       # el telón pintado: de día y de noche
const CIELO := """shader_type spatial;
render_mode unshaded;
uniform float dia = 1.0;
uniform float rayo = 0.0;
float az(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	// manta pintada a brochazos: cielo, nubes y estrellas
	vec2 u = UV;
	float br = (az(floor(u * vec2(70.0, 9.0))) - 0.5) * 0.035;
	vec3 d = mix(vec3(0.98, 0.86, 0.66), vec3(0.36, 0.68, 0.90), smoothstep(0.95, 0.35, u.y));
	float nu = 0.0;
	for (int i = 0; i < 7; i++) {
		vec2 c = vec2(0.10 + 0.135 * float(i) + 0.04 * sin(float(i) * 5.0), 0.20 + 0.11 * fract(float(i) * 0.61));
		nu = max(nu, smoothstep(1.0, 0.86, length((u - c) * vec2(13.0, 26.0))));
		nu = max(nu, smoothstep(1.0, 0.86, length((u - c - vec2(0.035, 0.012)) * vec2(17.0, 36.0))));
	}
	d = mix(d, vec3(1.0, 0.98, 0.94), nu * 0.85);
	vec3 n = mix(vec3(0.30, 0.22, 0.50), vec3(0.06, 0.09, 0.27), smoothstep(0.95, 0.30, u.y));
	vec2 g = u * vec2(26.0, 12.0);
	vec2 q = fract(g) - 0.5 - (vec2(az(floor(g)), az(floor(g) + 3.7)) - 0.5) * 0.7;
	n += vec3(1.0, 0.95, 0.75) * step(0.62, az(floor(g) + 9.1)) * smoothstep(0.075, 0.05, abs(q.x) + abs(q.y)) * step(u.y, 0.72);
	vec3 c = mix(n, d, dia) + br;
	c = mix(c, vec3(0.86, 0.86, 1.0), rayo);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}"""
var _frio: OmniLight3D
var _capa3: Control
var _pal := []                   # palabras del renglón
var _cue := -1
var _que := ""
var _pt := 0.0                   # tiempo dentro del renglón
var _dp := 0.3                   # lo que dura cada palabra
var _jalo := ""
var _hecho := false
var _b := {}
var _ver := true
var _quien := ""

func _teatro() -> Dictionary:
	var o := Obra.new("Teatro", 17)
	o.en(Vector3.ZERO)
	# sala a oscuras, tarima y boca del escenario
	o.caja("piso", Vector3(0, -0.02, 6.0), Vector3(16, 0.02, 12), Color("3a2a24"))
	o.caja("tablones", Vector3(0, 0, -2.2), Vector3(11.0, 0.95, 6.4), Color("8a5f3e"), true)
	o.caja("nogal", Vector3(0, 0, 1.02), Vector3(11.4, 1.0, 0.10), Color("4a2f1f"))
	for s in [-1, 1]:
		o.caja("yeso", Vector3(s * 6.3, 0, 0.7), Vector3(2.6, 7.0, 0.5), Color("6d2430"))
		o.caja("laton", Vector3(s * 5.02, 0.95, 0.90), Vector3(0.16, 4.6, 0.16), Color("d9b45a"))
	o.caja("yeso", Vector3(0, 5.5, 0.7), Vector3(15.2, 2.0, 0.5), Color("6d2430"))
	o.caja("laton", Vector3(0, 5.42, 0.90), Vector3(10.2, 0.16, 0.16), Color("d9b45a"))
	for i in 17:
		o.caja("tela", Vector3(-4.8 + i * 0.6, 4.85 - 0.12 * absf(sin(i * 1.2)), 0.72), Vector3(0.62, 0.75, 0.10), Color("a02a34").darkened(0.12 * (i % 2)), false, 2)
	# caja negra: atrás y a los lados no hay más que tela oscura
	o.caja("liso", Vector3(0, 0, -5.4), Vector3(18, 8.0, 0.1), Color("121016"))
	for s in [-1, 1]:
		o.caja("liso", Vector3(s * 6.4, 0, -2.2), Vector3(0.1, 8.0, 6.6), Color("121016"))
	o.caja("liso", Vector3(0, 7.4, -2.2), Vector3(18, 0.1, 6.6), Color("121016"))
	# telón de fondo: cielo, cerros y un castillo de cartón
	for q in [[-3.2, 3.6, 1.5, "4f7d63"], [0.4, 4.4, 1.1, "5f8f6d"], [3.4, 3.8, 1.7, "456f58"]]:
		o.cil("liso", Vector3(q[0], 0.90, -4.2), q[1] * 0.5, 0.05, q[2], Color(q[3]), 26, Basis(Vector3.RIGHT, 0.0) * Basis.from_scale(Vector3(1, 1, 0.05)))
	for q in [[-2.6, 0.9, 2.6], [-1.75, 0.7, 1.9], [-3.45, 0.7, 1.9]]:
		o.caja("liso", Vector3(q[0], 0.95, -3.7), Vector3(q[1], q[2], 0.08), Color("cbbfa8"))
		for k in 3:
			o.caja("liso", Vector3(q[0] + (k - 1) * q[1] * 0.38, 0.95 + q[2], -3.7), Vector3(q[1] * 0.22, 0.18, 0.08), Color("cbbfa8"))
		o.caja("liso", Vector3(q[0], 0.95 + q[2] * 0.62, -3.64), Vector3(0.20, 0.34, 0.03), Color("3a3440"))
	o.caja("liso", Vector3(-2.6, 0.95, -3.64), Vector3(0.46, 0.85, 0.03), Color("5a3a24"))
	# dos árboles planos
	for q in [[2.9, 2.1], [4.0, 1.7]]:
		o.caja("liso", Vector3(q[0], 0.95, -3.0), Vector3(0.14, 0.9, 0.06), Color("6b4a30"))
		o.cil("liso", Vector3(q[0], 1.7, -3.0), 0.62, 0.05, q[1], Color("3f7d4e"), 14, Basis.from_scale(Vector3(1, 1, 0.08)))
	# butacas con cabezas a contraluz
	for f in 2:
		for i in 11:
			o.caja("tela", Vector3(-4.6 + i * 0.92 + 0.3 * f, 0, 5.0 + f * 1.1), Vector3(0.62, 0.92, 0.14), Color("4a1a22"))
	var n := pieza(o, true)
	return {"nodo": n, "marcas": {"entra": [Vector3(-3.2, 1.0, 0.2), 0.0]}}

func entra(hora: float) -> void:
	await u.entra_obra(_teatro(), hora, ["8a7f8c", 0.42])
	var o: Vector3 = d.sala.nodo.position
	d.son.ambientes({"platica": -24.0})
	var n: Node3D = d.sala.nodo
	_sol = _astro(Color("ffd23c"), 0.62, true)
	_luna = _astro(Color("f4efdc"), 0.46, false)
	# telón: dos hojas con pliegues que se encogen hacia los lados
	_tel = []
	for s in [-1, 1]:
		var ot := Obra.new("Telon", 3)
		ot.en(Vector3.ZERO)
		for i in 16:
			ot.caja("tela", Vector3(-s * (i + 0.5) * 0.32, 0, 0.07 * (i % 2)), Vector3(0.33, 4.6, 0.12), Color("b12c38").darkened(0.16 * (i % 2)), false, 2)
		var t := pieza(ot)
		n.add_child(t)
		t.position = Vector3(s * 5.05, 0.95, 0.45)
		_tel.append([t, s])
	var ci := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(12.4, 5.6)
	ci.mesh = qm
	_cielo = ShaderMaterial.new()
	_cielo.shader = Shader.new()
	_cielo.shader.code = CIELO
	ci.material_override = _cielo
	ci.position = Vector3(0, 0.95 + 2.8, -4.6)
	n.add_child(ci)
	_foco = OmniLight3D.new()
	_foco.light_color = Color("ffe0ad")
	_foco.light_energy = 2.4
	_foco.omni_range = 12.0
	n.add_child(_foco)
	_foco.position = Vector3(0, 4.4, 2.2)
	_frio = OmniLight3D.new()
	_frio.light_color = Color("9fb4ff")
	_frio.light_energy = 0.0
	_frio.omni_range = 14.0
	n.add_child(_frio)
	_frio.position = Vector3(0, 4.2, 2.6)
	_telon = 0.0
	_telon_a = 0.0
	_sol_y = 1.0
	_sol_a = 1.0
	_pon_escena(0.0)
	# tú y Odette, arriba del escenario, con el telón abierto
	j.llevar(o + Vector3(0.7, 1.0, -0.9), -0.6)
	var od := u.pon("odette", o + Vector3(-0.4, 0.95, -1.5), 0.0)
	od.rotation.y = d.mirar_hacia(od.position, j.global_position)
	od.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, od.position)
	Barrendero.pon(u, o + Vector3(4.6, 0.02, 3.6), 1.2, "barre")
	u.abre(0.4)

func _astro(c: Color, r: float, rayos: bool) -> Node3D:
	var o := Obra.new("Astro", 2)
	o.en(Vector3.ZERO)
	var plano := Basis(Vector3.RIGHT, PI / 2)
	o.cil("luz", Vector3.ZERO, r, r, 0.04, c, 36, plano)
	if rayos:
		for i in 12:
			var a := TAU * i / 12.0
			o.caja("luz", Vector3(cos(a), sin(a), 0) * (r + 0.10), Vector3(0.09, 0.26, 0.03), c, false, 1, Basis(Vector3.BACK, a - PI / 2))
	else:
		for q in [[0.12, 0.10, 0.09], [-0.16, -0.05, 0.06], [0.05, -0.2, 0.05]]:
			o.cil("liso", Vector3(q[0], q[1], 0.045), q[2], q[2], 0.01, c.darkened(0.12), 16, plano)
	var n := pieza(o)
	d.sala.nodo.add_child(n)
	return n

func _pon_escena(dt: float) -> void:
	_telon = move_toward(_telon, _telon_a, dt * 1.7)
	_sol_y = move_toward(_sol_y, _sol_a, dt * 1.5)
	_rayo = move_toward(_rayo, 0.0, dt * 2.6)
	for t in _tel:
		t[0].scale.x = lerpf(0.10, 1.0, smoothstep(0.0, 1.0, _telon))
	_sol.position = Vector3(2.1, lerpf(0.4, 4.1, smoothstep(0, 1, _sol_y)), -4.35)
	_luna.position = Vector3(0.6, lerpf(4.0, 0.3, smoothstep(0, 1, _sol_y)), -4.38)
	var e := d.m.amb.environment
	var k := smoothstep(0.0, 1.0, _sol_y)
	e.ambient_light_color = Color("7684d6").lerp(Color("ffe9cf"), k)
	e.ambient_light_energy = lerpf(0.34, 0.60, k)
	_cielo.set_shader_parameter("dia", k)
	_cielo.set_shader_parameter("rayo", _rayo * (0.5 + 0.4 * sin(u.bita.t * 60.0)))
	_foco.light_energy = lerpf(1.3, 2.9, _sol_y) * lerpf(1.0, 0.35, _telon)
	_foco.light_color = Color("9fb0ff").lerp(Color("ffe0ad"), clampf(_sol_y + 0.25, 0, 1))
	_frio.light_energy = 9.0 * _rayo * (0.6 + 0.4 * sin(u.bita.t * 60.0))

func juega() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	d.quitar("walter")
	d.actores.erase("walter")
	j.fijo = true
	j.global_position = o + Vector3(-4.3, 0.95, 0.75)
	j.cuerpo.rotation.y = -PI / 2
	j.persona.mirar_a = null
	var od: Persona = d.actores.odette
	od.position = o + Vector3(-4.75, 0.95, 0.15)
	od.rotation.y = -PI / 2
	od.mirar_a = null
	var re := u.pon("zara", o + Vector3(-0.8, 0.95, -0.7), 0.0)
	re.rotation.y = PI + 0.35
	re.mirar_a = null
	var ry: Persona = d.poner("rey", o + Vector3(1.0, 0.95, -0.7), PI - 0.35, "Quieto", "g11")
	ry.mirar_a = null
	_corona(re, Color("ffd23c"))
	_corona(ry, Color("e8e2d2"))
	_telon = 1.0
	_telon_a = 1.0
	_sol_y = 0.0
	_sol_a = 0.0
	var par := ui.parado()
	await camara(o + (Vector3(0, 2.2, 5.9) if not par else Vector3(0, 2.4, 7.4)), o + Vector3(0, 2.1 if not par else 1.3, -2.0), 47.0 if not par else 60.0, 0.6)
	_capa3 = Control.new()
	_capa3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa3.draw.connect(_pinta)
	capa().add_child(_capa3)
	_botones()
	ui.grande("Cada cuerda en su palabra", "Jala cuando se prenda la palabra de color.", 1.4)
	await u.espera(1.2)
	u.bita.modo("juega")
	d.son.musica("musica_noche", -25, true, 0.4)
	var lista := []
	var L := OBRA.duplicate()
	if nivel == 2:
		var mit := L.slice(1, 14)
		mit.shuffle()
		L = [OBRA[0]] + mit + [OBRA[14]]
	else:
		# trece entradas: se quitan dos de en medio al azar
		for q in 2:
			L.remove_at(2 + u.rng.randi() % 10)
	for i in L.size():
		var x: Array = L[i]
		_prep(x)
		_ver = nivel == 0 or (nivel == 1 and i < 5)
		_dp = [0.40, 0.335, 0.285][nivel] * lerpf(1.06, 0.88, float(i) / L.size()) as float
		var act: Persona = re if x[0] == "reina" else ry
		_quien = "Zara" if x[0] == "reina" else "El rey"
		var dice := " ".join(_pal)
		u.bita.leyo(dice)
		Persona.habla_texto = dice
		Persona.habla_inicio = Persona.ahora()
		act.hablando = true
		act.tocar("Hablar", 0.2)
		_jalo = ""
		_hecho = false
		_pt = -0.55
		var tc := _cue * _dp + _dp * 0.45
		var plan := 99.0
		var cual := _que
		if auto:
			plan = tc + 0.06 + pulso() * 1.25
			if auto.habil == "nada":
				plan = 99.0
			elif not _ver and u.rng.randf() < {"bien": 0.16, "mal": 0.45}[auto.habil]:
				cual = ["l", "c", "t"][u.rng.randi() % 3]
		var tol: float = [0.40, 0.31, 0.26][nivel]
		var ok := false
		var fin: float = _pal.size() * _dp + 0.30
		while _pt < fin:
			var dt := await cuadro()
			if get_tree().paused:
				continue
			_pt += dt
			_pon_escena(dt)
			_capa3.queue_redraw()
			if _pt >= plan and _jalo == "" and not _hecho:
				_jalo = cual
			if _jalo != "" and not _hecho:
				_hecho = true
				ok = _jalo == _que and absf(_pt - tc) < tol
				_efecto(_jalo, ok, act)
				if not ok:
					ui.salta("¡Esa no!" if _jalo != _que else ("Antes." if _pt < tc else "Tarde."), ui.raiz.size * Vector2(0.5, 0.30), HoraUI.MAL, 48)
		if not _hecho:
			Jugo.toca("h_tos", -8)
			ui.salta("Silencio incómodo.", ui.raiz.size * Vector2(0.5, 0.30), HoraUI.MAL, 44)
		lista.append(ok)
		act.hablando = false
		act.tocar("Quieto", 0.3)
		cabeza({"t": "", "de": L.size(), "lista": lista})
		var esp := 0.0
		while esp < 0.32:
			var dt := await cuadro()
			esp += dt
			_pon_escena(dt)
			_capa3.queue_redraw()
		# el telón se vuelve a abrir solo, menos al final
		if _telon_a > 0.5 and i < L.size() - 1:
			_telon_a = 0.0
	Jugo.toca("aplauso", -4)
	_telon_a = 1.0
	_pal = []
	var t := 0.0
	while t < 0.9:
		var dt := await cuadro()
		t += dt
		_pon_escena(dt)
		_capa3.queue_redraw()
	d.son.musica("", -20, true, 0.6)
	for k in _b:
		_b[k].queue_free()
	_b.clear()
	limpia()
	_capa3 = null
	j.fijo = false
	var n := lista.count(true)
	var m := lista.size()
	var meta: int = [8, 9, 10][nivel] + (1 if nivel == 2 else 0)
	var gano := n >= meta
	return {"gano": gano, "cerca": absi(n - meta) <= 1, "p": n / float(m), "grande": "%d de %d" % [n, m], "chico": "Nadie en el público supo que existes. Eso es ganar." if gano else "El público cree que era comedia. No los corrijas.", "dato": {"n": n, "m": m}}

func _corona(p: Persona, c: Color) -> void:
	if p.has_meta("corona"):
		return
	p.set_meta("corona", 1)
	var o := Obra.new("Corona", 1)
	o.en(Vector3.ZERO)
	for i in 10:
		var a := TAU * i / 10.0
		o.caja("laton", Vector3(cos(a) * 0.098, 0, sin(a) * 0.105), Vector3(0.062, 0.05 if i % 2 else 0.10, 0.008), c, false, 1, Basis(Vector3.UP, -a + PI / 2))
	var b := BoneAttachment3D.new()
	b.bone_name = "head"
	p.esqueleto.add_child(b)
	var n := pieza(o)
	b.add_child(n)
	n.position = Vector3(0, 0.105, 0.0)

func _prep(x: Array) -> void:
	_pal = Array(str(x[1]).split(" "))
	_que = x[2]
	for i in _pal.size():
		if "*" in _pal[i]:
			_cue = i
			_pal[i] = str(_pal[i]).replace("*", "")

func _efecto(q: String, ok: bool, act: Persona) -> void:
	u.bita.ev("toca", {"que": "cuerda"})
	Jugo.vibra(20)
	match q:
		"l":
			_sol_a = 1.0 - _sol_a
			Jugo.toca("destello", -9)
		"c":
			_telon_a = 0.0 if _telon_a > 0.5 else 1.0
			Jugo.toca("h_telon", -4)
		"t":
			_rayo = 1.0
			Jugo.toca("h_trueno", -3)
			Jugo.sacude(0.7)
			act.gesto = "sorpresa"
	if ok:
		Jugo.racha("tramoya", "bien", -11, 12, 9.0)
		ui.salta(["¡Justo!", "¡Eso!", "¡En su palabra!"][u.rng.randi() % 3], ui.raiz.size * Vector2(0.5, 0.30), CUERDA[q][1], 50)
	else:
		Jugo.toca("h_risa_chica", -7)

func _botones() -> void:
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var par := ui.parado()
	var w := minf((W - 60.0) / 3.0, 330.0)
	var i := 0
	for k in ["l", "c", "t"]:
		var b := ui.boton(CUERDA[k][0], func(): pass, CUERDA[k][1], 34)
		b.custom_minimum_size = Vector2(w, 112 if not par else 150)
		b.position = Vector2(W * 0.5 + (i - 1.5) * (w + 10) + 5, H - (134 if not par else 270))
		b.button_down.connect(func(): _jala(k))
		capa().add_child(b)
		_b[k] = b
		i += 1

func _jala(k: String) -> void:
	if _jalo == "" and not _pal.is_empty():
		_jalo = k

func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not _b.is_empty() and not ui.ocupado:
		var q: String = {KEY_1: "l", KEY_2: "c", KEY_3: "t", KEY_L: "l", KEY_C: "c", KEY_T: "t", KEY_A: "l", KEY_S: "c", KEY_D: "t", KEY_LEFT: "l", KEY_DOWN: "c", KEY_RIGHT: "t"}.get(ev.physical_keycode, "")
		if q != "":
			_jala(q)
			get_viewport().set_input_as_handled()

func _pinta() -> void:
	if _pal.is_empty():
		return
	var W := _capa3.size.x
	var H := _capa3.size.y
	var par := ui.parado()
	var tam := 44 if not par else 36
	var f := ui.negra
	# en renglones que quepan
	var ren := [[]]
	var an := 0.0
	var esp := f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	for i in _pal.size():
		var l := f.get_string_size(_pal[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		if an + l > W - 70:
			ren.append([])
			an = 0.0
		ren[-1].append([i, l])
		an += l + esp
	var y := H - (166.0 if not par else 320.0) - (ren.size() - 1) * (tam + 10)
	_texto(_quien, Vector2(W * 0.5, y - tam - 6), 26, HoraUI.SOL, f, _capa3)
	for r in ren:
		var tot: float = r.reduce(func(a, q): return a + q[1] + esp, -esp)
		var x := (W - tot) * 0.5
		for q in r:
			var i: int = q[0]
			var va := int(floorf(_pt / _dp))
			var c := Color(1, 1, 1, 0.55) if i > va else Color(1, 1, 1, 1)
			if i == _cue:
				c = (CUERDA[_que][1] as Color) if _ver else HoraUI.BLANCO
				_capa3.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.55), 10, Vector2.ZERO, c, 3), Rect2(x - 10, y - tam + 2, q[1] + 20, tam + 14))
				# un aro que se cierra: cuando toca la palabra, es ahora
				var falta := (_cue * _dp + _dp * 0.45) - _pt
				if falta > -0.1 and falta < 1.1 and nivel < 2:
					_capa3.draw_arc(Vector2(x + q[1] * 0.5, y - tam * 0.32), 34 + 95 * maxf(falta, 0.0), 0, TAU, 40, Color(c, 0.85), 5, true)
			_capa3.draw_string_outline(f, Vector2(x, y), _pal[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 10, Color(0, 0, 0, 0.6))
			_capa3.draw_string(f, Vector2(x, y), _pal[i], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)
			x += q[1] + esp
		y += tam + 10

func despues(r: Dictionary) -> void:
	var o: Vector3 = d.sala.nodo.position
	_telon_a = 0.0
	_telon = 0.0
	_sol_a = 1.0
	_sol_y = 1.0
	_pon_escena(0.0)
	d.quitar("rey")
	d.actores.erase("rey")
	j.llevar(o + Vector3(-1.4, 1.0, -0.6), 0.0)
	var z: Persona = d.actores.zara
	z.position = o + Vector3(-0.4, 0.95, -1.2)
	z.rotation.y = d.mirar_hacia(z.position, j.global_position)
	z.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, z.position)
	await super(r)

func para_foto() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	return {"ids": ["odette", "zara"], "centro": o + Vector3(0, 0.95, -1.0), "cam": o + Vector3(-0.35, 2.45, 2.6), "barre": [o + Vector3(3.1, 0.95, -2.5), PI * 0.8, "barre"]}
