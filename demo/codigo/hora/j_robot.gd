extends JuegoHora
## El robot Café: se le dan órdenes en fila y las cumple al pie de la letra, aunque no sea lo que querías.
## Tres entregas; cada una con su reloj, que es la temperatura del café.

const C := Vector3(1, 0, -151)
const COL := 7
const FIL := 5
const DX := [0, 1, 0, -1]
const DY := [-1, 0, 1, 0]
## [columna, renglón, hacia dónde mira, cliente, obstáculos]. 0 arriba, 1 derecha, 2 abajo, 3 izquierda
const MAPAS := [
	[[1, 3, 1, [5, 3], []], [1, 3, 1, [5, 1], [[3, 3]]], [0, 4, 0, [4, 2], [[0, 1], [2, 3]]]],
	[[1, 3, 1, [5, 1], [[3, 3]]], [0, 4, 0, [6, 2], [[0, 2], [2, 3], [4, 3], [3, 1]]], [6, 4, 3, [1, 1], [[3, 4], [4, 2], [1, 3], [2, 2]]]],
	[[0, 4, 0, [6, 2], [[0, 2], [2, 3], [4, 3], [3, 1]]], [6, 0, 2, [0, 3], [[6, 2], [4, 1], [3, 3], [2, 2], [1, 4]]], [3, 4, 1, [3, 0], [[3, 2], [5, 4], [1, 3], [5, 1], [2, 1]]]]]
var _nodo: Node3D
var robot: Node3D
var _ojos := []
var _flecha: MeshInstance3D
var _rects := []                 # dónde está cada orden en la pantalla: tocarla la quita
var _fuera := []                 # gente que pasaba por encima del tablero
var _t_gente := 0.0
var _taza: Node3D
var _cosas := []
var _prog := []                  # [[orden, veces], ...]
var _falla := -1
var _va := -1
var _corre := false
var _fila: Control
var _b := {}
var _accion := ""
var _k := 0
var _x := 0
var _y := 0
var _dir := 0
var _mapa: Array

func _pos(x: int, y: int) -> Vector3:
	var p := C + Vector3((x - (COL - 1) * 0.5) * 1.05, 0, (y - (FIL - 1) * 0.5) * 1.05)
	return u.suelo(p)

func entra(hora: float) -> void:
	await d.ui.fundido(1.0, 0.25)
	d.quitar()
	d.m.poner_hora(hora)
	d.son.ambientes({"aves_viento": -19.0, "murmullo": -25.0})
	_nodo = Node3D.new()
	d.add_child(_nodo)
	# la cuadrícula pintada con gis
	var q := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(COL, FIL) * 1.05
	q.mesh = pl
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = """shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 g = UV * vec2(7.0, 5.0);
	vec2 c = abs(fract(g) - 0.5);
	float l = smoothstep(0.462, 0.480, max(c.x, c.y));
	float n = texture(ruido, UV * vec2(9.0, 6.0)).r;
	float cuadro = mod(floor(g.x) + floor(g.y), 2.0) * 0.10;
	ALBEDO = vec3(0.95, 0.95, 0.90);
	ALPHA = max(l * smoothstep(0.25, 0.6, n + 0.15) * 0.92, cuadro);
	ROUGHNESS = 1.0;
}"""
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	nt.noise = fn
	sm.set_shader_parameter("ruido", nt)
	q.material_override = sm
	_nodo.add_child(q)
	q.global_position = u.suelo(C) + Vector3(0, 0.03, 0)
	_arma_robot()
	j.dentro = false
	j.llevar(u.suelo(C + Vector3(-1.2, 0, 4.2)), 0.0)
	var t := u.pon("tomasz", C + Vector3(-0.1, 0, 3.4), 0.0)
	t.rotation.y = d.mirar_hacia(t.global_position, j.global_position)
	t.mirar_a = j
	var k := u.pon("kai", C + Vector3(1.3, 0, 3.9), 0.0)
	k.rotation.y = d.mirar_hacia(k.global_position, j.global_position)
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, t.global_position)
	Barrendero.pon(u, u.suelo(C + Vector3(-5.6, 0, -4.4)), d.mirar_hacia(Vector3(-5.6, 0, -4.4), Vector3(-3, 0, -3)), "barre")
	robot.global_position = _pos(1, 3)
	u.abre(0.4)

func _arma_robot() -> void:
	robot = Node3D.new()
	_nodo.add_child(robot)
	var o := Obra.new("Cafe", 7)
	o.en(Vector3.ZERO)
	o.caja("liso", Vector3(0, 0.12, 0), Vector3(0.50, 0.42, 0.46), Color("f4f1ea"))
	o.caja("liso", Vector3(0, 0.50, 0.0), Vector3(0.44, 0.24, 0.38), Color("f4f1ea"))
	o.caja("liso", Vector3(0, 0.52, -0.185), Vector3(0.36, 0.18, 0.02), Color("15171c"))
	o.caja("liso", Vector3(0, 0.30, -0.232), Vector3(0.26, 0.09, 0.01), Color("e2603f"))
	o.caja("liso", Vector3(0, 0.74, 0.02), Vector3(0.46, 0.02, 0.36), Color("2b3140"))
	o.cil("metal", Vector3(0.17, 0.74, 0.12), 0.008, 0.008, 0.26, Color("9a9da0"), 8)
	o.cil("luz", Vector3(0.17, 0.99, 0.12), 0.026, 0.026, 0.05, Color("ff6a4a"), 12)
	for s in [-1, 1]:
		o.caja("liso", Vector3(s * 0.275, 0.24, 0), Vector3(0.05, 0.10, 0.22), Color("2b3140"))
		for z in [-0.15, 0.15]:
			o.cil("liso", Vector3(s * 0.20 - 0.035 * s - 0.035, 0.09, z), 0.09, 0.09, 0.07, Color("1b1b1f"), 18, Basis(Vector3.FORWARD, PI / 2))
	robot.add_child(pieza(o))
	for s in [-1, 1]:
		var m := MeshInstance3D.new()
		var c := BoxMesh.new()
		c.size = Vector3(0.07, 0.09, 0.012)
		m.mesh = c
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color("7dfff0")
		m.material_override = mt
		m.position = Vector3(s * 0.085, 0.61, -0.20)
		robot.add_child(m)
		_ojos.append(m)
	var o2 := Obra.new("Taza", 3)
	o2.en(Vector3.ZERO)
	o2.cil("liso", Vector3.ZERO, 0.055, 0.07, 0.15, Color("fdf8ec"), 16)
	o2.cil("liso", Vector3(0, 0.045, 0), 0.061, 0.0665, 0.05, Color("e2603f"), 16)
	o2.cil("liso", Vector3(0, 0.146, 0), 0.062, 0.062, 0.006, Color("4a2a1a"), 16)
	_taza = pieza(o2)
	robot.add_child(_taza)
	_taza.position = Vector3(-0.06, 0.76, -0.02)
	# una flecha en el piso: para dónde camina si le dices "Avanza"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0, -0.98), Vector3(0.21, 0, -0.66), Vector3(-0.21, 0, -0.66), Vector3(0.075, 0, -0.66), Vector3(0.075, 0, -0.44), Vector3(-0.075, 0, -0.44), Vector3(0.075, 0, -0.66), Vector3(-0.075, 0, -0.44), Vector3(-0.075, 0, -0.66)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	_flecha = MeshInstance3D.new()
	_flecha.mesh = st.commit()
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.cull_mode = BaseMaterial3D.CULL_DISABLED
	mf.albedo_color = HoraUI.SOL
	_flecha.material_override = mf
	_flecha.position.y = 0.05
	_flecha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flecha.visible = false
	robot.add_child(_flecha)

func _obstaculo(i: int) -> Node3D:
	var o := Obra.new("Cosa", 3 + i)
	o.en(Vector3.ZERO)
	match i % 3:
		0:
			var c: Color = [Color("2f6fb3"), Color("8c1f2f"), Color("3f7d4e")][i / 3 % 3]
			o.caja("tela", Vector3(0, 0, 0), Vector3(0.42, 0.52, 0.26), c)
			o.caja("tela", Vector3(0, 0.04, -0.16), Vector3(0.32, 0.26, 0.09), c.darkened(0.2))
			o.caja("tela", Vector3(0, 0.50, 0.0), Vector3(0.36, 0.07, 0.22), c.lightened(0.08))
			o.caja("tela", Vector3(0, 0.56, 0.05), Vector3(0.10, 0.05, 0.03), c.darkened(0.35))
		1:
			o.caja("liso", Vector3.ZERO, Vector3(0.42, 0.04, 0.42), Color("e2603f"))
			o.cil("liso", Vector3(0, 0.04, 0), 0.15, 0.03, 0.56, Color("e2603f"), 18)
			o.cil("liso", Vector3(0, 0.24, 0), 0.107, 0.080, 0.11, Color("fdf8ec"), 18)
		2:
			for k in 5:
				o.caja("liso", Vector3(0.02 * ((k * 3) % 4 - 1.5), k * 0.065, 0.01 * (k % 3)), Vector3(0.36, 0.06, 0.27), [Color("7a2a3a"), Color("2f4a6e"), Color("c08a2e"), Color("2f5a45"), Color("5a4470")][k])
	var n := pieza(o)
	n.rotation.y = 0.5 * i
	return n

func termina() -> void:
	for e in _fuera:
		e.erase("prestado")
	_fuera.clear()
	if is_instance_valid(_nodo):
		_nodo.queue_free()
	limpia()

func juega() -> Dictionary:
	j.persona.mirar_a = null
	j.fijo = true
	j.global_position = u.suelo(C + Vector3(-4.7, 0, 3.0))
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, C)
	var tom: Persona = d.actores.tomasz
	tom.global_position = u.suelo(C + Vector3(-5.2, 0, 1.6))
	tom.rotation.y = d.mirar_hacia(tom.global_position, C)
	tom.mirar_a = null
	var par := ui.parado()
	await camara(u.suelo(C) + (Vector3(0, 6.6, 7.1) if not par else Vector3(0, 9.4, 8.2)), u.suelo(C) + Vector3(0, 0.0, 0.75 if not par else 1.6), 41.0 if not par else 46.0, 0.6)
	d.son.musica("h_ritmo_c", -21, true, 0.4)
	_botones()
	var listos := 0
	var corridas := 0
	var lista := []
	for k in 3:
		_mapa = MAPAS[nivel][k]
		_monta(k)
		var seg: float = [75.0, 62.0, 52.0][nivel] + k * 6.0
		var resta := seg
		if k == 0:
			ui.grande("Dale órdenes y córrelo", "Lleva el café antes de que se enfríe.", 1.4)
		u.bita.modo("juega")
		_prog = []
		_falla = -1
		_va = -1
		_fila.queue_redraw()
		var ok := false
		var plan := _plan() if auto else []
		var err: bool = auto != null and u.rng.randf() < {"bien": 0.35, "mal": 0.8, "nada": 1.0}[auto.habil]
		var esp := 0.0
		while resta > 0.0 and not ok:
			var dt := await cuadro()
			if get_tree().paused:
				continue
			resta -= dt
			esp += dt
			cabeza({"t": "Entrega %d de 3" % (k + 1), "de": 3, "lista": lista, "seg": resta / seg})
			_ojea(dt)
			if auto and auto.habil != "nada" and esp > 0.55:
				esp = 0.0
				if plan.size() > 0:
					_orden(plan.pop_front())
				else:
					if err and corridas % 2 == 0 and _prog.size() > 2:
						_prog[1][0] = {"i": "d", "d": "i", "a": "d"}.get(_prog[1][0], "a")
					err = false
					_accion = "corre"
					plan = _plan()
			if _accion == "corre" and not _prog.is_empty():
				_accion = ""
				corridas += 1
				ok = await _ejecuta(resta)
				if not ok:
					if auto:
						_prog = []
					_pon_inicio()
			_accion = ""
		lista.append(ok)
		cabeza({"lista": lista})
		if ok:
			listos += 1
			await u.espera(0.5)
		else:
			ui.grande("Se enfrió", "", 0.8, HoraUI.MAL)
			Jugo.toca("h_robot_mal", -6)
			await u.espera(0.5)
	_quita_botones()
	_flecha.visible = false
	d.son.musica("", -20, true, 0.6)
	j.fijo = false
	limpia()
	var meta: int = [2, 3, 3][nivel]
	var gano := listos >= meta
	return {"gano": gano, "cerca": listos == meta, "p": listos / 3.0, "grande": "%d de 3 cafés" % listos, "chico": ("Lo corriste %d veces." % corridas) if corridas != 1 else "A la primera.", "dato": {"n": listos, "m": 3, "robot": "El robot le entendió." if listos == 3 else "Al robot le costó."}}

func _monta(k: int) -> void:
	for x in _cosas:
		x.queue_free()
	_cosas.clear()
	var i := k * 2
	for q in _mapa[4]:
		var n := _obstaculo(i)
		_nodo.add_child(n)
		n.global_position = _pos(q[0], q[1])
		_cosas.append(n)
		i += 1
	var kai := u.pon("kai", _pos(_mapa[3][0], _mapa[3][1]), 0.0)
	kai.rotation.y = d.mirar_hacia(kai.global_position, C + Vector3(0, 0, 7))
	kai.mirar_a = null
	kai.gesto = ""
	_pon_inicio()

func _pon_inicio() -> void:
	_x = _mapa[0]
	_y = _mapa[1]
	_dir = _mapa[2]
	robot.global_position = _pos(_x, _y)
	robot.rotation = Vector3(0, -_dir * PI / 2, 0)
	_taza.visible = true

## Nadie camina encima del tablero mientras juegas
func _despeja() -> void:
	for e in d.gente.lista:
		if not e.has("prestado") and Vector2(e.p.global_position.x - C.x, e.p.global_position.z - C.z).length() < 7.5:
			e["prestado"] = true
			e.p.visible = false
			_fuera.append(e)

func _ojea(dt: float) -> void:
	_t_gente -= dt
	if _t_gente <= 0.0:
		_t_gente = 0.4
		_despeja()
	_flecha.visible = not _corre
	_flecha.position.z = -0.05 * (0.5 + 0.5 * sin(u.bita.t * 5.0))
	var b := fposmod(u.bita.t, 3.1) < 0.12
	for o in _ojos:
		o.scale.y = 0.15 if b else 1.0
	robot.position.y = u.suelo(robot.global_position).y + 0.006 * sin(u.bita.t * 6.0)

func _ejecuta(_resta: float) -> bool:
	_corre = true
	_falla = -1
	Jugo.toca("h_robot_bien", -10, 0.8)
	for i in _prog.size():
		_va = i
		_fila.queue_redraw()
		for v in _prog[i][1]:
			var que: String = _prog[i][0]
			match que:
				"a":
					var nx: int = _x + DX[_dir]
					var ny: int = _y + DY[_dir]
					Jugo.toca("h_paso_robot", -9, 1.0 + 0.04 * v)
					var choca := ""
					if nx < 0 or ny < 0 or nx >= COL or ny >= FIL:
						choca = "Se salió."
					elif _mapa[4].any(func(q): return q[0] == nx and q[1] == ny):
						choca = "¡Mochila!" if _mapa[4].find([nx, ny]) % 3 == 0 else "¡Pum!"
					elif _mapa[3][0] == nx and _mapa[3][1] == ny:
						choca = "¡A Kai no!"
					if choca != "":
						await anima(robot, "global_position", robot.global_position.lerp(robot.global_position + Vector3(DX[_dir], 0, DY[_dir]) * 0.55, 0.8), 0.12)
						return await _mal(i, choca)
					_x = nx
					_y = ny
					await anima(robot, "global_position", _pos(_x, _y), 0.20)
				"i", "d":
					_dir = (_dir + (3 if que == "i" else 1)) % 4
					Jugo.toca("h_paso_robot", -10, 1.3)
					await anima(robot, "rotation:y", robot.rotation.y + (PI / 2 if que == "i" else -PI / 2), 0.17)
				"s":
					var sx: int = _x + DX[_dir]
					var sy: int = _y + DY[_dir]
					if _mapa[3][0] == sx and _mapa[3][1] == sy:
						_va = -1
						_corre = false
						_taza.visible = false
						var kai: Persona = d.actores.kai
						kai.tocar("Tomar", 0.1)
						kai.gesto = "sonrisa"
						Jugo.toca("h_robot_bien", -3)
						Jugo.racha("cafe", "bien", -8, 6, 60.0)
						Jugo.estalla(_nodo, robot.global_position + Vector3(0, 1.2, 0), "papelito", 30, 3.4)
						Jugo.vibra(30)
						ui.salta("¡Servido!", kai.global_position + Vector3(0, 2.2, 0), HoraUI.BIEN, 56)
						ui.globo(kai, ["Tibio. Perfecto.", "Hola, Café.", "Gracias, máquina."][u.rng.randi() % 3], 1.6)
						await u.espera(0.6)
						return true
					Jugo.estalla(_nodo, _pos(clampi(sx, 0, 6), clampi(sy, 0, 4)) + Vector3(0, 0.2, 0), "polvo", 20, 1.8, ["5a3018", "3a1e10"])
					return await _mal(i, "Se lo sirvió al piso.")
	return await _mal(_prog.size() - 1, "Llegó. No sirvió nada." if _junto() else "Hasta ahí le dijiste.")

func _junto() -> bool:
	return absi(_x - int(_mapa[3][0])) + absi(_y - int(_mapa[3][1])) == 1

func _mal(i: int, t: String) -> bool:
	_falla = i
	_va = -1
	Jugo.toca("h_robot_mal", -5)
	Jugo.sacude(0.3)
	Jugo.vibra(30)
	for o in _ojos:
		o.scale.y = 0.25
	ui.salta(t, robot.global_position + Vector3(0, 1.5, 0), HoraUI.MAL, 44)
	await anima(robot, "rotation:z", 0.22, 0.10)
	await anima(robot, "rotation:z", 0.0, 0.25, Tween.TRANS_ELASTIC)
	await u.espera(0.45)
	_corre = false
	_fila.queue_redraw()
	return false

# ---------------------------------------------------------------- botones y fila de órdenes

const ORD := {"a": "Avanza", "i": "Izquierda", "d": "Derecha", "s": "Sirve"}

func _botones() -> void:
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	var par := ui.parado()
	_fila = Control.new()
	_fila.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila.draw.connect(_pinta)
	capa().add_child(_fila)
	var l := [["a", HoraUI.BLANCO], ["i", HoraUI.BLANCO], ["d", HoraUI.BLANCO], ["s", HoraUI.SOL], ["borra", Color("2b3140")], ["corre", HoraUI.SABOR.cuerpo]]
	var n := 3 if par else 6
	var w := (minf(W, 1240.0) - 40.0 - 10.0 * (n - 1)) / n
	var x0 := (W - (w * n + 10.0 * (n - 1))) * 0.5
	for i in l.size():
		var q: String = l[i][0]
		var b := ui.boton(ORD.get(q, "Borra" if q == "borra" else "¡Corre!"), func(): _orden(q), l[i][1], 26)
		b.custom_minimum_size = Vector2(w, 82)
		b.position = Vector2(x0 + (i % n) * (w + 10), H - ((96 if not par else 250) - (i / n) * 92))
		capa().add_child(b)
		_b[q] = b

func _quita_botones() -> void:
	for k in _b:
		if is_instance_valid(_b[k]):
			_b[k].queue_free()
	_b.clear()

func _orden(q: String) -> void:
	if _corre:
		return
	u.bita.ev("toca", {"que": "orden"})
	_falla = -1
	if q == "corre":
		_accion = "corre"
		return
	if q == "borra":
		if not _prog.is_empty():
			_prog[-1][1] -= 1
			if _prog[-1][1] < 1:
				_prog.pop_back()
	elif not _prog.is_empty() and _prog[-1][0] == q and q == "a":
		_prog[-1][1] += 1
	elif _prog.size() < 12:
		_prog.append([q, 1])
	Jugo.toca("h_paso_robot", -13, 0.8 + 0.05 * _prog.size())
	_fila.queue_redraw()

func _pinta() -> void:
	var W := _fila.size.x
	var y := _fila.size.y - (158.0 if not ui.parado() else 330.0)
	var n := maxi(_prog.size(), 1)
	var w := minf(118.0, (W - 60.0) / maxf(n, 6.0) - 8.0)
	var x0 := (W - (w + 8.0) * n) * 0.5
	_rects.clear()
	if _prog.is_empty():
		_texto("Aquí van sus órdenes", Vector2(W * 0.5, y + 38), 27, Color(1, 1, 1, 0.85), ui.fuente, _fila)
		return
	for i in _prog.size():
		var r := Rect2(x0 + i * (w + 8.0), y - (6.0 if i == _va else 0.0), w, 54)
		_rects.append(r)
		var c := HoraUI.SOL if i == _va else (HoraUI.MAL if i == _falla else Color(1, 1, 1, 0.94))
		_fila.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.35), 14), Rect2(r.position + Vector2(0, 4), r.size))
		_fila.draw_style_box(HoraUI.caja(c, 14), r)
		var t := {"a": "Avanza", "i": "Izq.", "d": "Der.", "s": "Sirve"}[_prog[i][0]] as String
		if int(_prog[i][1]) > 1:
			t = "Av. %d" % _prog[i][1]
		var tam := 25 if w > 96 else 21
		var L := ui.negra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		_fila.draw_string(ui.negra, r.position + Vector2((w - L) * 0.5, 36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("1b1d24"))

func _quita_orden(i: int) -> void:
	if _corre or i >= _prog.size():
		return
	_falla = -1
	_prog[i][1] -= 1
	if _prog[i][1] < 1:
		_prog.remove_at(i)
		# si quedan dos "Avanza" juntos, se vuelven uno
		if i > 0 and i < _prog.size() and _prog[i][0] == "a" and _prog[i - 1][0] == "a":
			_prog[i - 1][1] += _prog[i][1]
			_prog.remove_at(i)
	u.bita.ev("toca", {"que": "quita"})
	Jugo.toca("h_paso_robot", -12, 0.6)
	_fila.queue_redraw()

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not _b.is_empty() and not ui.ocupado:
		for i in _rects.size():
			if (_rects[i] as Rect2).grow_individual(4, 16, 4, 2).has_point(ev.position):
				_quita_orden(i)
				get_viewport().set_input_as_handled()
				return
	if ev is InputEventKey and ev.pressed and not ev.echo and not _b.is_empty() and not ui.ocupado:
		var q: String = {KEY_UP: "a", KEY_W: "a", KEY_LEFT: "i", KEY_A: "i", KEY_RIGHT: "d", KEY_D: "d", KEY_S: "s", KEY_SPACE: "corre", KEY_ENTER: "corre", KEY_E: "corre", KEY_BACKSPACE: "borra"}.get(ev.physical_keycode, "")
		if q != "":
			_orden(q)
			get_viewport().set_input_as_handled()

## Camino más corto en órdenes (lo usa el piloto y sirve para saber que cada mapa sí tiene solución)
func _plan() -> Array:
	return solucion(_mapa)

static func solucion(m: Array) -> Array:
	var ini := [m[0], m[1], m[2]]
	var cola := [[ini, []]]
	var ya := {str(ini): 1}
	while not cola.is_empty():
		var q: Array = cola.pop_front()
		var e: Array = q[0]
		if e[0] + DX[e[2]] == m[3][0] and e[1] + DY[e[2]] == m[3][1]:
			return q[1] + ["s"]
		for o in ["a", "i", "d"]:
			var n := e.duplicate()
			if o == "a":
				n[0] += DX[e[2]]
				n[1] += DY[e[2]]
				if n[0] < 0 or n[1] < 0 or n[0] >= COL or n[1] >= FIL or (n[0] == m[3][0] and n[1] == m[3][1]) or m[4].any(func(z): return z[0] == n[0] and z[1] == n[1]):
					continue
			else:
				n[2] = (e[2] + (3 if o == "i" else 1)) % 4
			if not ya.has(str(n)):
				ya[str(n)] = 1
				cola.append([n, q[1] + [o]])
	return []

func despues(r: Dictionary) -> void:
	j.llevar(u.suelo(C + Vector3(-1.2, 0, 4.2)), 0.0)
	var k := u.pon("kai", C + Vector3(-0.1, 0, 3.4), 0.0)
	k.rotation.y = d.mirar_hacia(k.global_position, j.global_position)
	k.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, k.global_position)
	await super(r)

func para_foto() -> Dictionary:
	robot.global_position = u.suelo(C + Vector3(1.35, 0, 1.55))
	robot.rotation = Vector3(0, PI + 0.3, 0)
	_taza.visible = true
	return {"ids": ["tomasz", "kai"], "centro": u.suelo(C + Vector3(0, 0, 1.4)), "cam": u.suelo(C) + Vector3(0.3, 1.35, 4.9), "barre": [u.suelo(C + Vector3(-3.1, 0, -4.2)), d.mirar_hacia(Vector3(-3.1, 0, -4.2), Vector3(-1.5, 0, -2)), "barre"]}
