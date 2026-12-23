extends RefCounted
class_name Minijuegos
## Juegos cortos que aparecen en el campus: frisbee, guerra de nieve, ajedrez y trivia.

static func jugar(cual: String, s: Semestre) -> void:
	match cual:
		"frisbee": await _frisbee(s)
		"nieve": await _nieve(s)
		"ajedrez": await _ajedrez(s)
		"trivia": await _trivia(s)

static func _lienzo(s: Semestre, c: Control, titulo: String, ayuda: String) -> Control:
	s.d.libre(false)
	s.ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.ui.raiz.add_child(c)
	s._panel = c
	var t := s.ui.etiqueta(titulo, 30, Interfaz.CREMA)
	t.position = Vector2(60, 34)
	c.add_child(t)
	var a := s.ui.etiqueta(ayuda, 18, Interfaz.LATON)
	a.position = Vector2(60, 76)
	c.add_child(a)
	for x in [t, a]:
		x.add_theme_color_override("font_shadow_color", Color(0.06, 0.04, 0.03, 0.85))
		x.add_theme_constant_override("shadow_outline_size", 9)
		x.add_theme_constant_override("shadow_offset_y", 1)
	a.add_theme_color_override("font_color", Color("ffe3a8"))
	return c

static func _premio(s: Semestre, titulo: String, texto: String, ef: Dictionary) -> void:
	s._cerrar()
	Efectos.aplicar(s.v, int(s.v.dia), ef)
	await s._aviso(titulo, texto)

## Camara a la altura de los ojos en un claro del Yard, mirando a donde pasa el juego
static func escenario(s: Semestre) -> Node3D:
	var d := s.d
	var e := Node3D.new()
	d.add_child(e)
	var p: Vector3 = s.campus._libre(CampusVivo.LUGAR.patio + Vector3(4, 0, 6))
	e.global_position = p
	# el rumbo mas despejado
	var mejor := 0.0
	var largo := -1.0
	var esp := d.get_world_3d().direct_space_state
	for k in 16:
		var g := k * TAU / 16.0
		var f := Basis(Vector3.UP, g) * Vector3(0, 0, -1)
		var l := 99.0
		for x in [-3.2, 0.0, 3.6]:
			var o := p + Basis(Vector3.UP, g) * Vector3(x, 1.1, 0)
			var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + f * 26.0))
			l = minf(l, 26.0 if h.is_empty() else o.distance_to(h.position))
		if l > largo:
			largo = l
			mejor = g
	e.rotation.y = mejor
	d.j.visible = false
	s.hud.visible = false
	d.cine.look_at_from_position(e.to_global(Vector3(0, 1.62, 0.4)), e.to_global(Vector3(0, 1.15, -12)))
	d.cine.fov = 52
	d.cine.current = true
	return e

static func desmontar(s: Semestre, e: Node3D) -> void:
	for k in s.d.actores.keys():
		if String(k).begins_with("mini_"):
			s.d.quitar(k)
	e.queue_free()
	s.d.j.visible = true
	s.hud.visible = true
	s.d.j.cam.current = true

# ------------------------------------------------------------------ frisbee

class Disco extends Control:
	var t := 0.0
	var dura := 1.7
	var vivo := false
	var toque := -1.0
	var curva := 0.0
	var res := 0.0
	signal listo
	func lanza(d: float, c: float) -> void:
		t = 0.0
		dura = d
		curva = c
		toque = -1.0
		vivo = true
	func _process(dt: float) -> void:
		if vivo:
			t += dt
			if t > dura * 1.16:
				_fin()
		_dibuja_disco()
		queue_redraw()
	func _fin() -> void:
		vivo = false
		var e := absf((toque if toque >= 0.0 else dura * 1.6) - dura) / dura
		res = 1.0 if e < 0.055 else (0.6 if e < 0.13 else 0.0)
		listo.emit()
	func _input(ev: InputEvent) -> void:
		if vivo and toque < 0.0 and ((ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventKey and ev.pressed and ev.physical_keycode in [KEY_E, KEY_SPACE])):
			toque = t
			_fin()
			get_viewport().set_input_as_handled()
	# --- lo que se ve: el disco viaja por el campus de verdad
	var esc: Node3D
	var cam: Camera3D
	var quien: Persona
	var disco: Node3D
	func montar(s: Semestre) -> void:
		esc = Minijuegos.escenario(s)
		cam = s.d.cine
		quien = s.d.poner("mini_a", esc.to_global(Vector3(-1.5, 0, -9.5)), 0.0, "Quieto", CampusVivo._cuerpo("kai"))
		quien.position.y = s.d.m.altura(quien.position.x, quien.position.z)
		quien.rotation.y = s.d.mirar_hacia(quien.position, esc.global_position)
		var q := s.d.poner("mini_b", esc.to_global(Vector3(2.7, 0, -9.0)), 0.0, "Hablar", CampusVivo._cuerpo("zara"))
		q.position.y = s.d.m.altura(q.position.x, q.position.z)
		q.rotation.y = s.d.mirar_hacia(q.position, esc.global_position)
		disco = Node3D.new()
		esc.add_child(disco)
		for z in [[0.137, 0.137, 0.012, 0.0, "d8432f"], [0.137, 0.122, 0.02, -0.012, "b93222"], [0.06, 0.06, 0.004, 0.008, "f6e7c8"]]:
			var c := CylinderMesh.new()
			c.top_radius = z[0]
			c.bottom_radius = z[1]
			c.height = z[2]
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(z[4])
			m.roughness = 0.35
			c.material = m
			var x := MeshInstance3D.new()
			x.mesh = c
			x.position.y = z[3]
			disco.add_child(x)
		disco.visible = false
	func _manos() -> Vector3:
		return esc.to_global(Vector3(0.35, 1.28, -1.15))
	func _dibuja_disco() -> void:
		if disco == null:
			return
		var u := clampf(t / dura, 0.0, 1.16)
		disco.visible = vivo
		if not vivo:
			return
		var a: Vector3 = quien.global_position + Vector3(0.3, 1.15, 0)
		var b := _manos()
		var lado := cam.global_basis.x
		disco.global_position = a.lerp(b, u) + lado * sin(clampf(u, 0, 1) * PI) * curva * 3.2 + Vector3(0, sin(clampf(u, 0, 1) * PI) * 1.25, 0)
		disco.rotation = Vector3(0.12 + curva * 0.2, t * 16.0, -curva * 0.5)
	func _draw() -> void:
		if disco == null or not vivo:
			return
		var u := clampf(t / dura, 0.0, 1.16)
		var m := cam.unproject_position(_manos())
		draw_circle(m, 66, Color(0, 0, 0, 0.12))
		draw_arc(m, 66, 0, TAU, 64, Color(1, 0.96, 0.85, 0.95), 5, true)
		draw_arc(m, 66 + 210 * maxf(0.0, 1.0 - u), 0, TAU, 64, Color(1, 0.82, 0.4, 0.85), 4, true)

static func _frisbee(s: Semestre) -> void:
	var c := Disco.new()
	_lienzo(s, c, "Frisbee en el pasto", "Toca cuando el aro grande llegue al chico. Cada tiro viene más rápido.")
	c.montar(s)
	var puntos := 0.0
	await s.get_tree().create_timer(1.0).timeout
	for i in 6:
		c.quien.tocar("Saludar", 0.1, 1.6)
		await s.get_tree().create_timer(0.35).timeout
		c.quien.tocar("Quieto", 0.3)
		c.lanza([1.9, 1.6, 1.4, 1.25, 1.1, 0.95][i], [0.0, 0.5, -0.5, 0.8, -0.8, 0.3][i])
		if s.auto:
			c.toque = c.dura
			c._fin.call_deferred()
		await c.listo
		puntos += c.res
		s.d.son.toca("toque", -4)
		s.ui.flota("¡Limpia!" if c.res >= 1.0 else ("Con la punta de los dedos" if c.res > 0.0 else "Se fue"), 0.62, 0.42, Interfaz.CREMA, 0.6, 30)
		await s.get_tree().create_timer(0.75).timeout
	var g := int(round(puntos / 6.0 * 100.0))
	desmontar(s, c.esc)
	await _premio(s, "Frisbee: %d%%" % g, "Te aplauden de pie. Te piden que vengas el jueves." if g >= 80 else ("Sudaste, te reíste y nadie contó los puntos." if g >= 40 else "Pasaste más tiempo buscando el disco en los arbustos. Igual te piden que vuelvas."), {"estres": -9, "energia": -9, "hab.resistencia": 0.05, "hab.social": 0.05, "red": 1 if g >= 40 else 0})

# ------------------------------------------------------------------ nieve

class Nieve extends Control:
	var blancos := []       # [pos 0..1, nace, dura, tocado]
	var t := 0.0
	var puntos := 0
	var golpes := 0
	const TOTAL := 26.0
	signal fin
	func _ready() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var x := 0.8
		while x < TOTAL - 1.2:
			blancos.append([r.randi() % 7, x, lerpf(1.7, 0.95, x / TOTAL), false])
			x += lerpf(1.05, 0.55, x / TOTAL)
	var esc: Node3D
	var cam: Camera3D
	var gente := []
	var _d: Director
	func _sitio(k: int) -> Vector3:
		var w: Vector3 = esc.to_global(Vector3(-5.1 + 1.7 * k, 0, -8.6 if k % 2 == 0 else -11.4))
		w.y = _d.m.altura(w.x, w.z)
		return w
	func montar(s: Semestre) -> void:
		_d = s.d
		esc = Minijuegos.escenario(s)
		cam = s.d.cine
		var mt := ShaderMaterial.new()
		mt.shader = load("res://demo/codigo/monton.gdshader")
		mt.set_shader_parameter("ruido", s.d.m.mats["_ruido"])
		var bola := SphereMesh.new()
		bola.material = mt
		for k in 7:
			# trinchera: un monton de nieve apisonada
			for q in 5:
				var x := MeshInstance3D.new()
				x.mesh = bola
				esc.add_child(x)
				x.global_position = _sitio(k) + esc.global_basis * Vector3((q - 2) * 0.32, 0.22 + 0.12 * (q % 2), 0.55 + 0.08 * (q % 3))
				x.scale = Vector3(0.95, 0.95 + 0.25 * Vida.azar(k, q), 0.75)
		for i in 4:
			var p := s.d.poner("mini_%d" % i, _sitio(i) + Vector3(0, -2.4, 0), 0.0, "Quieto", CampusVivo._cuerpo(["theo", "camila", "ravi", "lucia"][i]))
			p.mirar_a = null
			p.rotation.y = s.d.mirar_hacia(p.position, esc.global_position)
			var at: Dictionary = p.atuendo.duplicate(true)
			at.arriba = [["sudadera", "cuello_alto", "sudadera", "cuello_alto"][i], ["2f4a6e", "8c1f2f", "2f5a45", "c08a2e"][i]]
			at.gorro = ["boina", ["8c1f2f", "e8e2d2", "33415c", "2f5a45"][i]]
			at.erase("completo")
			if not at.has("abajo"):
				at.abajo = ["jeans" if p.genero == "m" else "jeans_f", "3a4252"]
			p.ponerse(at)
			gente.append(p)
	func _lugar(k: int) -> Vector2:
		return cam.unproject_position(_sitio(k) + Vector3(0, 1.1, 0)) + Vector2(0, 46)
	func _asoma() -> void:
		var usado := {}
		for i in blancos.size():
			var b: Array = blancos[i]
			var u: float = (t - b[1]) / b[2]
			if u < 0.0 or u > 1.0:
				continue
			var p: Persona = gente[i % gente.size()]
			usado[p] = true
			var h := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.78, 1.0, u))
			if b[3]:
				h *= maxf(0.0, 1.0 - (t - float(b[4])) * 3.0)
			p.global_position = _sitio(b[0]) + Vector3(0, lerpf(-1.45, -0.28, h), 0)
		for p in gente:
			if not usado.has(p):
				p.global_position.y = -3.0
		for x in vuelo.duplicate():
			var u: float = (t - x[3]) / 0.28
			if u > 1.0:
				if u > 2.4:
					x[0].queue_free()
					vuelo.erase(x)
				else:
					x[0].scale = Vector3.ONE * lerpf(0.9, 3.2, (u - 1.0) / 1.4)
					x[0].transparency = clampf((u - 1.0) / 1.4, 0.0, 1.0)
				continue
			x[0].global_position = (x[1] as Vector3).lerp(x[2], u) + Vector3(0, sin(u * PI) * 0.5, 0)
	var vuelo := []
	func _lanza(p: Vector2, a: Vector3) -> void:
		var x := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.07
		m.height = 0.14
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("f4f7fb")
		mt.roughness = 0.9
		m.material = mt
		x.mesh = m
		esc.add_child(x)
		x.global_position = cam.global_position
		vuelo.append([x, cam.global_position + cam.global_basis * Vector3(0.3, -0.35, -0.5), a, t])
	func _process(dt: float) -> void:
		t += dt
		for b in blancos:
			if not b[3] and t > b[1] + b[2] and b.size() == 4:
				b.append(1)
				golpes += 1
		if esc:
			_asoma()
		if t > TOTAL:
			set_process(false)
			fin.emit()
		queue_redraw()
	func _input(ev: InputEvent) -> void:
		var p := Vector2.INF
		if ev is InputEventMouseButton and ev.pressed:
			p = ev.position
		if p == Vector2.INF:
			return
		var destino := cam.project_position(p, 9.5)
		for b in blancos:
			if not b[3] and t >= b[1] and t <= b[1] + b[2] and p.distance_to(_lugar(b[0]) + Vector2(0, -46)) < 66:
				b[3] = true
				b.append(t)
				puntos += 1
				destino = _sitio(b[0]) + Vector3(0, 1.05, 0)
				break
		_lanza(p, destino)
	func _draw() -> void:
		var w := size
		draw_rect(Rect2(60, w.y - 34, (w.x - 120) * (1.0 - t / TOTAL), 6), Color("7d2230"))

static func _nieve(s: Semestre) -> void:
	var c := Nieve.new()
	_lienzo(s, c, "Guerra de nieve", "Toca a quien se asome antes de que se esconda.")
	c.montar(s)
	if s.auto:
		c.t = 25.0
		c.puntos = 12
	await c.fin
	desmontar(s, c.esc)
	var g := c.puntos
	var de := c.blancos.size()
	await _premio(s, "%d de %d" % [g, de], "Tu dormitorio gana el Yard. Dura hasta que sale Walter con la pala." if g > de * 0.6 else "Terminas con nieve dentro de los calcetines. Fue la mejor hora del invierno.", {"estres": -14, "energia": -10, "rep": 1, "hab.resistencia": 0.04})

# ------------------------------------------------------------------ ajedrez: mate en una


class Tablero extends Control:
	var casillas := {}         # Vector2i(col, fila desde arriba) -> letra
	var sel := Vector2i(-1, -1)
	var jugada := ""
	signal movio
	func pon(fen: String) -> void:
		casillas.clear()
		var f := 0
		for fila in fen.split(" ")[0].split("/"):
			var c := 0
			for ch in fila:
				if ch.is_valid_int():
					c += int(ch)
				else:
					casillas[Vector2i(c, f)] = ch
					c += 1
			f += 1
		sel = Vector2i(-1, -1)
		queue_redraw()
	func _lado() -> float: return minf(size.y * 0.095, 66.0)
	func _o() -> Vector2: return Vector2(size.x * 0.5 - _lado() * 4, size.y * 0.17)
	func _nombre(c: Vector2i) -> String: return "abcdefgh"[c.x] + str(8 - c.y)
	func _input(ev: InputEvent) -> void:
		if not (ev is InputEventMouseButton and ev.pressed):
			return
		var p: Vector2 = (ev.position - _o()) / _lado()
		var c := Vector2i(floori(p.x), floori(p.y))
		if c.x < 0 or c.y < 0 or c.x > 7 or c.y > 7:
			return
		var ch: String = casillas.get(c, "")
		if ch != "" and ch == ch.to_upper():
			sel = c
		elif sel.x >= 0:
			jugada = _nombre(sel) + _nombre(c)
			casillas[c] = casillas[sel]
			casillas.erase(sel)
			sel = Vector2i(-1, -1)
			movio.emit()
		queue_redraw()
	func _draw() -> void:
		var l := _lado()
		var o := _o()
		draw_rect(Rect2(Vector2.ZERO, size), Color("171210"))
		draw_rect(Rect2(o - Vector2(12, 12), Vector2(l * 8 + 24, l * 8 + 24)), Color("4a3020"))
		for y in 8:
			for x in 8:
				draw_rect(Rect2(o + Vector2(x, y) * l, Vector2(l, l)), Color("e8d9b8") if (x + y) % 2 == 0 else Color("8a6246"))
		if sel.x >= 0:
			draw_rect(Rect2(o + Vector2(sel) * l, Vector2(l, l)), Color(0.95, 0.8, 0.35, 0.55))
		for c in casillas:
			_pieza(casillas[c], o + (Vector2(c) + Vector2(0.5, 0.5)) * l, l * 0.42)
	## siluetas propias, en unidades de -1 a 1
	func _pieza(ch: String, c: Vector2, k: float) -> void:
		var blanca := ch == ch.to_upper()
		var f := Color("f7f0e0") if blanca else Color("2a211c")
		var b := Color("3a2c22") if blanca else Color("d9c9a8")
		var formas := []
		var base := [Vector2(-0.72, 0.92), Vector2(0.72, 0.92), Vector2(0.62, 0.66), Vector2(-0.62, 0.66)]
		match ch.to_lower():
			"p": formas = [[Vector2(-0.5, 0.7), Vector2(0.5, 0.7), Vector2(0.18, 0.0), Vector2(-0.18, 0.0)]]
			"r": formas = [[Vector2(-0.46, 0.7), Vector2(0.46, 0.7), Vector2(0.40, -0.4), Vector2(-0.40, -0.4)], [Vector2(-0.6, -0.4), Vector2(0.6, -0.4), Vector2(0.6, -0.85), Vector2(0.34, -0.85), Vector2(0.34, -0.62), Vector2(0.14, -0.62), Vector2(0.14, -0.85), Vector2(-0.14, -0.85), Vector2(-0.14, -0.62), Vector2(-0.34, -0.62), Vector2(-0.34, -0.85), Vector2(-0.6, -0.85)]]
			"n": formas = [[Vector2(-0.45, 0.7), Vector2(0.52, 0.7), Vector2(0.5, 0.0), Vector2(0.34, -0.55), Vector2(0.02, -0.92), Vector2(-0.08, -0.68), Vector2(-0.62, -0.18), Vector2(-0.56, 0.08), Vector2(-0.3, 0.1), Vector2(-0.02, -0.08), Vector2(-0.34, 0.36)]]
			"b": formas = [[Vector2(-0.45, 0.7), Vector2(0.45, 0.7), Vector2(0.22, 0.32), Vector2(0.42, -0.12), Vector2(0.0, -0.78), Vector2(-0.42, -0.12), Vector2(-0.22, 0.32)]]
			"q": formas = [[Vector2(-0.5, 0.7), Vector2(0.5, 0.7), Vector2(0.78, -0.55), Vector2(0.36, 0.0), Vector2(0.3, -0.78), Vector2(0.0, -0.08), Vector2(-0.3, -0.78), Vector2(-0.36, 0.0), Vector2(-0.78, -0.55)]]
			"k": formas = [[Vector2(-0.46, 0.7), Vector2(0.46, 0.7), Vector2(0.72, 0.0), Vector2(0.4, -0.36), Vector2(0.0, -0.12), Vector2(-0.4, -0.36), Vector2(-0.72, 0.0)], [Vector2(-0.08, -0.2), Vector2(0.08, -0.2), Vector2(0.08, -0.95), Vector2(-0.08, -0.95)], [Vector2(-0.24, -0.64), Vector2(0.24, -0.64), Vector2(0.24, -0.78), Vector2(-0.24, -0.78)]]
		for g in [base] + formas:
			var pts := PackedVector2Array()
			for v in g:
				pts.append(c + v * k)
			draw_colored_polygon(pts, f)
			pts.append(pts[0])
			draw_polyline(pts, b, 1.8, true)
		if ch.to_lower() == "p":
			draw_circle(c + Vector2(0, -0.26) * k, 0.33 * k, f)
			draw_arc(c + Vector2(0, -0.26) * k, 0.33 * k, 0, TAU, 28, b, 1.8, true)
		if ch.to_lower() == "b":
			draw_circle(c + Vector2(0, -0.84) * k, 0.12 * k, f)
			draw_arc(c + Vector2(0, -0.84) * k, 0.12 * k, 0, TAU, 16, b, 1.6, true)
		if ch.to_lower() == "q":
			for x in [[-0.78, -0.62], [-0.3, -0.86], [0.3, -0.86], [0.78, -0.62]]:
				draw_circle(c + Vector2(x[0], x[1]) * k, 0.1 * k, f)
				draw_arc(c + Vector2(x[0], x[1]) * k, 0.1 * k, 0, TAU, 14, b, 1.5, true)

static func _ajedrez(s: Semestre) -> void:
	var l: Array = Datos.de("ajedrez").mates
	var ini := int(Datos.n(s.v, "flag.mates"))
	var c := Tablero.new()
	_lienzo(s, c, "Mate en una", "Juegas blancas. Toca una pieza y luego a dónde va. Tres tableros.")
	var bien := 0
	for i in 3:
		var m: Array = l[(ini + i) % l.size()]
		c.pon(m[0])
		if s.auto:
			c.jugada = m[1][0]
			await s.get_tree().create_timer(0.2).timeout
			await s._foto("ajedrez")
		else:
			await c.movio
		var ok: bool = c.jugada in m[1]
		bien += int(ok)
		s.ui.flota("Jaque mate." if ok else "Se escapa. Era %s." % m[2], 0.5, 0.08, Color("bcd3a8") if ok else Color("e0b0a0"), 1.2, 30)
		await s.get_tree().create_timer(1.7).timeout
	Datos.pon(s.v, "flag.mates", (ini + 3) % l.size())
	await _premio(s, "%d de 3" % bien, "El señor de la gorra te da la mano. \"Mañana sin ayuda\", dice. No te estaba ayudando nadie." if bien == 3 else ("\"Ves el tablero\", dice. \"Todavía no lo crees.\"" if bien > 0 else "\"Siéntate mañana\", dice. \"El tablero no se va a mover.\""), {"hab.ciencias": 0.02 + 0.03 * bien, "estres": -4, "rep": 1 if bien == 3 else 0})

# ------------------------------------------------------------------ trivia

static func _trivia(s: Semestre) -> void:
	var l: Array = Datos.de("temario").trivia.duplicate()
	for i in range(l.size() - 1, 0, -1):
		var r := s.rng.randi() % (i + 1)
		var z = l[i]
		l[i] = l[r]
		l[r] = z
	var r := await Practica.jugar(s, "Trivia", l.slice(0, 6), 14.0, false)
	var ef := {"estres": -8, "energia": -6, "hab.social": 0.06}
	for id in Social.miembros_grupo(s.v):
		ef["rel." + id] = 2
	if r.bien >= 5:
		ef.dinero = 25
		ef.rep = 1
	Efectos.aplicar(s.v, int(s.v.dia), ef)
	await s._aviso("%d de %d" % [r.bien, r.n], "Primer lugar. Reparten 100 dólares entre los cuatro de la mesa y se los gastan ahí mismo. Bueno, casi." if r.bien >= 5 else ("Cuarto lugar. Discuten toda la noche la pregunta tres." if r.bien >= 3 else "Último lugar, con el mejor nombre de equipo."))
