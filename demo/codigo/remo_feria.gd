extends Control
class_name RemoFeria
## La prueba de remo de la feria: Ji-woo te pide imaginarte en un bote con otros siete. Se ve el
## bote en el Charles, tú vas en el asiento de adelante de ella y hay que tocar cuando las palas
## entran al agua. Cada palada buena empuja; si llegas tarde o temprano, salpicas y el bote se mece.

signal fin
const YO := 7
const HORA := 7.4
const RUMBO := 238.0        # de donde viene el sol: 180 = la popa, 270 = del lado de la camara
const GENTE := ["g3", "g6", "g13", "g12", "g11", "g8", "g15"]
const GRITOS := {-2: "Listos...", -1: "¡Ya!", 2: "¡Juntos!", 4: "¡Largo y parejo!", 6: "¡Dos más!", 8: "¡Alto!"}

var s                       # Semestre
var d: Director
var ui: Interfaz
var titulo := ""
var ayuda := ""
var n := 8
var ciclo := 1.76
var t := -7.0               # segundo; la palada k entra en k * ciclo
var puntos := 0.0
var juicios := []           # lo que saco cada palada: 1.0, 0.6 o 0.0
var solo := false           # se juega solo (fotos y video)
var quieto := false         # congelado en un instante (fotos)
var rio: Rio
var bote: BoteOcho
var _usados := {}
var _ult := ""
var _ult_t := 0.0
var _ult_c := Color.WHITE
var _mece := 0.0            # vaiven por una palada mala
var _mece_t := 9.0
var _sono := -99
var _huella := -99
var _z0 := 0.0
var _hora := 0.0
var _amb := {}
var _acabo := false
var _chispas: GPUParticles3D
var _brisa: Array[GPUParticles3D] = []
var _tit: Label
var _ay: Label
var _entra: Label
var _entra2: Label

# ------------------------------------------------------------------ armar

static func ropa(g: String, mia: bool) -> Dictionary:
	var c := "f1ece0" if mia else "9c2236"
	return {"arriba": ["playera" if g == "m" else "playera_f", c], "abajo": ["corto" if g == "m" else "corto_f", "1d1e24"], "zapatos": ["correr", "e9e4d8"]}

static func tripula(d: Director) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var l := []
	for k in 8:
		var p: Persona
		if k == YO:
			var f := d.ficha_jugador()
			f[1].atuendo = ropa("m" if Partida.v.get("genero", "m") == "m" else "f", true)
			p = Persona.nueva(f[0], f[1])
		else:
			p = Gente.uno(GENTE[k], rng)
			var at := ropa(p.genero, false)
			if k in [2, 5]:
				at.gorro = ["gorra", "f1ece0"]
			p.ponerse(at)
			if p.genero == "f" and p.has_method("peinar"):
				p.peinar("cola", str(p.datos.color_pelo))
		l.append(p)
	return l

static func timonel() -> Persona:
	return Persona.nueva("jiwoo", {"atuendo": {"arriba": ["sudadera", "9c2236"], "abajo": ["jeans_f", "23262e"], "zapatos": ["altos", "d8d4cc"], "gorro": ["gorra", "f1ece0"]}})

func armar(sem, hora := HORA) -> void:
	s = sem
	d = s.d
	ui = s.ui
	_hora = d.m.hora
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	ui.raiz.add_child(self)
	d.m.poner_hora(hora)
	d.m.adentro(true, "c9d2d6", 0.7)
	d.m.al_aire()
	sol_a(d.m, RUMBO)
	d.gente.visible = false
	monta(d, d.m, d.cine, tripula(d))
	_amb = d.son.pidio.duplicate()
	d.son.ambientes({"aves_viento": -15.0}, 1.0)
	var izq := 46.0 + Graficos.orillas(get_viewport()).x
	_tit = _letra(titulo, 30, Interfaz.CREMA, Vector2(izq, 26))
	_ay = _letra(ayuda, 19, Color("ffe3a8"), Vector2(izq, 68))
	_entra = _letra("Te lo imaginas", 58, Interfaz.CREMA, Vector2.ZERO, true)
	_entra2 = _letra("Ocho en un bote, en el río Charles. Tú vas de blanco.", 26, Color("ffe3a8"), Vector2.ZERO, true)

## El sol bajo de la mañana, pero del lado de la camara: ilumina las caras, los remos y las casas
static func sol_a(m: Mundo, rumbo: float) -> void:
	var h: Vector3 = m.sol.global_basis.z.normalized()
	var giro := deg_to_rad(rumbo) - atan2(h.x, -h.z)
	m.sol.look_at_from_position(h.rotated(Vector3.UP, -giro) * 100.0, Vector3.ZERO)
	for q in ["giro_a", "giro_b"]:
		m.cielo.set_shader_parameter(q, float(m.cielo.get_shader_parameter(q)) - giro / TAU)

func _letra(tx: String, tam: int, c: Color, p: Vector2, centro := false) -> Label:
	var l := ui.etiqueta(tx, tam, c, centro)
	ui._sombra(l)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centro:
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.position = p
	l.modulate.a = 0.0
	add_child(l)
	return l

## Rio, bote y camara. Se puede montar sin interfaz para revisar la imagen
func monta(padre: Node, m: Mundo, cam: Camera3D, gente: Array) -> void:
	rio = Rio.crear(m, Graficos.alto() and int(Partida.cfg.calidad) > 0 or OS.has_environment("ALTA"))
	rio.position = Vector3(3000, 0, 0)
	padre.add_child(rio)
	bote = BoteOcho.crear(rio, gente, timonel())
	bote.position = Vector3(0, Rio.AGUA - BoteOcho.AGUA, 0)
	_z0 = 0.0
	_chispas = _gotas(220, 1.7, 0.95)
	rio.add_child(_chispas)
	for k in 8:
		var g := _gotas(56, 0.66, 0.44)
		bote.add_child(g)
		g.position = bote.to_local(bote.entrada(k)) + Vector3(0, 0, 0.10)
		_brisa.append(g)
	cam.attributes = null
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.cull_mask = 0xFFFFF & ~Rio.SOLO_ESPEJO
	cam.current = true
	_cam = cam
	_mueve(0.0)

var _cam: Camera3D

func _gotas(cuantas: int, vel: float, vida: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = cuantas
	g.one_shot = true
	g.emitting = false
	g.explosiveness = 0.92
	g.lifetime = vida
	g.use_fixed_seed = true
	g.seed = 7 + cuantas
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 48.0
	pm.initial_velocity_min = vel
	pm.initial_velocity_max = vel * 2.3
	pm.gravity = Vector3(0, -9.0, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.26, 0.02, 0.10)
	pm.scale_min = 0.3
	pm.scale_max = 1.15
	g.process_material = pm
	g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var q := QuadMesh.new()
	q.size = Vector2(0.011, 0.046)
	var mt := StandardMaterial3D.new()
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.90, 0.95, 1.0, 0.55)
	mt.roughness = 0.2
	if _punto == null:
		var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				im.set_pixel(x, y, Color(1, 1, 1, smoothstep(1.0, 0.35, Vector2(x - 15.5, y - 15.5).length() / 15.5)))
		im.generate_mipmaps()
		_punto = ImageTexture.create_from_image(im)
	mt.albedo_texture = _punto
	q.material = mt
	g.draw_pass_1 = q
	return g
static var _punto: ImageTexture

## Fotos: la luz del cielo se junta en unos veinte cuadros; aqui se dibujan en chiquito antes de tomar la primera
func calienta() -> void:
	var v := get_viewport()
	var antes := v.scaling_3d_scale
	v.disable_3d = false
	v.scaling_3d_scale = 0.25
	if rio.espejo:
		rio.espejo.parte = 0.12
	for i in 28:
		await get_tree().process_frame
	v.scaling_3d_scale = antes
	if rio.espejo:
		rio.espejo.parte = 0.5
	v.disable_3d = true

func quitar() -> void:
	d.son.ambientes(_amb, 1.0)
	rio.queue_free()
	d.m.hora = _hora
	d.m.adentro(false)
	d.m.poner_hora(_hora)
	d.gente.visible = true
	_cam.cull_mask = 0xFFFFF
	d.j.cam.current = true
	queue_free()

# ------------------------------------------------------------------ mover

const VEL := 3.9

func _process(dt: float) -> void:
	if _acabo or rio == null:
		return
	if quieto:
		_mueve(0.0)
		queue_redraw()
		return
	t += dt
	_ult_t -= dt
	_mece_t += dt
	if solo and t >= 0.0:
		var k := roundi(t / ciclo)
		if not _usados.has(k) and k < n and t >= k * ciclo + [0.0, 0.03, 0.13, 0.02, 0.0, 0.05, 0.02, 0.0][k % 8]:
			toca()
	# la que se fue sin tocar
	var kk := int(floor((t - 0.36) / ciclo))
	if kk >= 0 and kk < n and t > kk * ciclo + 0.36 and not _usados.has(kk):
		_califica(kk, 0.0, "Se te fue")
	_mueve(dt)
	if t > n * ciclo + 1.1:
		_acabo = true
		fin.emit()
	queue_redraw()

func toca() -> void:
	# antes de la primera palada los toques no cuentan: apenas estas agarrando el compas
	if t < -0.45:
		return
	var k := roundi(t / ciclo)
	if k < 0 or k >= n or _usados.has(k):
		return
	var e := absf(t - k * ciclo)
	if e < 0.11:
		_califica(k, 1.0, "Limpio")
	elif e < 0.24:
		_califica(k, 0.6, "Bien")
	else:
		_califica(k, 0.0, "Salpicaste")

func _califica(k: int, v: float, que: String) -> void:
	_usados[k] = v
	juicios.append(v)
	puntos += v
	_ult = que
	_ult_t = 0.9
	_ult_c = Color("ffe9c0") if v >= 1.0 else Color("f3d9a0") if v > 0.0 else Color("ffb49a")
	if v <= 0.0:
		_mece = 1.0
		_mece_t = 0.0
		if bote and _chispas:
			_chispas.global_position = bote.entrada(YO)
			_chispas.restart()
			rio.salpica(bote.entrada(YO), 1.4)
		if ui:
			ui.suena("agua", -11, 1.25)
	elif ui and v >= 1.0:
		ui.suena("bip", -24, 1.0 + 0.04 * k)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		toca()
		accept_event()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_E]:
		toca()

func _mueve(dt: float) -> void:
	var f := t / ciclo
	var lento := 0.17 * ciclo / TAU
	# el casco avanza a tirones: mas lento cuando entran las palas, mas rapido cuando todos regresan
	var z := _z0 - VEL * (t + 7.0)
	bote.position.z = z + VEL * lento * sin(TAU * (f - 0.02))
	bote.rotation.x = 0.0035 * sin(TAU * f)
	bote.rotation.z = _mece * 0.055 * exp(-_mece_t * 1.5) * sin(_mece_t * 5.2)
	bote.position.y = Rio.AGUA - BoteOcho.AGUA + 0.010 * sin(TAU * f + 0.8)
	bote.rema(f)
	rio.pasa(dt, bote, 1.0)
	var k := int(floor(f + 0.012))
	if k != _sono:
		_sono = k
		if ui and t > -7.0 + 0.1:
			ui.suena("remo", -11, 0.96 + 0.05 * float(k % 2))
		for g in _brisa:
			g.restart()
	var h := int(floor(f - BoteOcho.JALON + 0.02))
	if h != _huella:
		_huella = h
		rio.huella(bote, 1.0)
	_camara(z)

## Primero de lado, para que se vea el bote completo; luego baja y se acerca a tu lugar
func _camara(z: float) -> void:
	var o := rio.global_position + Vector3(0, Rio.AGUA, z)
	var u := smoothstep(-2.9, -0.9, t)
	var w := clampf((t + 7.0) / 5.0, 0.0, 1.0)
	var pa := Vector3(-12.0, 2.15, 3.4 - w * 2.4)
	var qa := Vector3(0.0, 0.72, 0.9 - w * 0.6)
	var v := clampf(t / (n * ciclo), 0.0, 1.0)
	var pb := Vector3(-5.35 - v * 0.35, 1.42 + v * 0.10, 7.7 - v * 0.7)
	var qb := Vector3(-0.35, 0.52, 1.35 - v * 0.4)
	# respira con la palada, como quien va en la lancha de al lado
	var r := Vector3(sin(t * 0.9) * 0.035, sin(t * 1.3 + 1.0) * 0.022, 0.10 * sin(TAU * (t / ciclo - 0.1)) * 0.35)
	_cam.look_at_from_position(o + pa.lerp(pb, u) + r, o + qa.lerp(qb, u) + r * 0.6)
	_cam.fov = lerpf(43.0, 41.0, u)

# ------------------------------------------------------------------ lo que se dibuja encima

func _draw() -> void:
	if rio == null or ui == null:
		return
	var w := size
	var ent := smoothstep(-6.6, -6.0, t) * (1.0 - smoothstep(-3.4, -2.8, t))
	_entra.modulate.a = ent
	_entra2.modulate.a = ent
	_entra.position.y = w.y * 0.72
	_entra2.position.y = w.y * 0.72 + 78.0
	var jug := smoothstep(-1.9, -1.2, t)
	_tit.modulate.a = jug
	_ay.modulate.a = jug
	var der := w.x - 46.0 - Graficos.orillas(get_viewport()).y
	# ocho puntos, uno por palada
	for k in n:
		var c := Vector2(der - (n - 1 - k) * 30.0 - 10.0, 52.0)
		draw_circle(c, 10.0, Color(0.06, 0.05, 0.05, 0.45 * jug), true, -1.0, true)
		draw_arc(c, 9.0, 0, TAU, 28, Color(1, 0.92, 0.75, 0.75 * jug), 1.8, true)
		if _usados.has(k):
			var v: float = _usados[k]
			draw_circle(c, 6.4, Color("ffd36b") if v >= 1.0 else Color("e9d2a4") if v > 0.0 else Color("c4553f"), true, -1.0, true)
	# donde entra tu pala: el aro grande se cierra y al tocar el chico es cuando entra
	if jug > 0.0 and t < (n - 0.6) * ciclo:
		var p := _cam.unproject_position(bote.entrada(YO))
		var falta := fposmod(-t, ciclo)
		if falta > ciclo * 0.72:
			falta -= ciclo
		var k := roundi((t + falta) / ciclo)
		var vis := jug * (0.0 if k < 0 or k >= n else 1.0)
		var r0 := 40.0
		if falta >= 0.0 and not _usados.has(k):
			var g := clampf(falta / (ciclo * 0.72), 0.0, 1.0)
			_aro(p, r0 + g * 120.0, Color(1.0, 0.90, 0.62, vis * (1.0 - g * 0.75)), 5.0)
		var toque := exp(-pow((t - k * ciclo) / 0.12, 2.0))
		_aro(p, r0, Color(1.0, 0.83, 0.42, vis * 0.95), 4.0 + toque * 4.0)
		draw_circle(p, r0 * 0.9, Color(1.0, 0.85, 0.45, vis * toque * 0.30), true, -1.0, true)
	if _ult_t > 0.0:
		var p := _cam.unproject_position(bote.entrada(YO))
		_texto(_ult, p + Vector2(0, -62 - (0.9 - _ult_t) * 22.0), 38, Color(_ult_c, clampf(_ult_t * 3.0, 0.0, 1.0)))
	# quien eres tu
	var tu := smoothstep(-5.6, -5.0, t) * (1.0 - smoothstep(ciclo * 1.6, ciclo * 2.1, t))
	if tu > 0.0:
		var c := _cam.unproject_position(bote.cabeza(YO) + Vector3(0, 0.36, 0))
		var co := Color(1, 0.96, 0.86, tu)
		_texto("Tú", c + Vector2(0, -16), 30, co)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -6), c + Vector2(8, -6), c + Vector2(0, 6)]), co)
	# lo que grita Ji-woo
	var kg := int(floor((t + 0.45) / ciclo))
	if GRITOS.has(kg):
		var tg := t + 0.45 - kg * ciclo
		var a := smoothstep(0.0, 0.12, tg) * (1.0 - smoothstep(ciclo - 0.35, ciclo - 0.05, tg))
		var y := w.y - 46.0
		var nom := "Ji-woo:  "
		var an := ui.serif.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var at := ui.serif.get_string_size(GRITOS[kg], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var x0 := (w.x - an - at) / 2.0
		_texto(nom, Vector2(x0 + an / 2.0, y), 30, Color(1.0, 0.83, 0.42, a))
		_texto(GRITOS[kg], Vector2(x0 + an + at / 2.0, y), 30, Color(1, 0.97, 0.9, a))

func _aro(p: Vector2, r: float, c: Color, g: float) -> void:
	draw_arc(p, r, 0, TAU, 64, Color(0.05, 0.03, 0.02, c.a * 0.35), g + 3.0, true)
	draw_arc(p, r, 0, TAU, 64, c, g, true)

func _texto(tx: String, p: Vector2, tam: int, c: Color) -> void:
	var an := ui.serif.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var o := p - Vector2(an / 2.0, 0)
	draw_string_outline(ui.serif, o, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0.06, 0.04, 0.035, c.a * 0.7))
	draw_string(ui.serif, o, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)
