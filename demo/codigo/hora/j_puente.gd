extends JuegoHora
## El puente se cae enfrente de ti y lo arreglas con pocos palitos: se toca un nudo y luego otro.
## Adentro hay una armadura de verdad: cada carga se resuelve con las fuerzas de cada barra (rigidez directa, 8 nudos).
## Rojo: la aplastan. Azul: la jalan. Un palito largo aguanta más jalado que aplastado, y un cuadro sin diagonal se dobla.
## Si aguanta los 80 kilos, puedes seguir subiendo peso hasta que truene.

const X0 := 0.35
const PASO := 0.72
const Y0 := 0.97
const ALTO := 0.62
const Z := -0.2
var nudos := []                  # Vector2 en metros (x, y)
var barras := []                 # {a, b, mia, f, n: Node3D, rota}
var _raiz: Node3D
var _bolas := []
var _sel := -1
var _palitos := 4
var _capa2: Control
var _peso: Node3D
var _kg := 0
var _def := []                   # cuánto se movió cada nudo
var _toco := -1
var _accion := ""
var _record := 0
var _caidas := 0
var _bt: Button
var _bb: Button

func entra(hora: float) -> void:
	await u.entra("taller", hora, "marsh", ["c5c8c8", 0.72], "solo")
	d.son.ambientes({"platica": -30.0})
	# el modelo que trae el cuarto se quita: aquí se arma uno que se puede romper
	_raiz = Node3D.new()
	d.sala.nodo.add_child(_raiz)
	var o: Vector3 = d.sala.nodo.position
	_modelo_nuevo(false)
	# la cámara de las pláticas no debe meterse detrás del puente
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(PASO * 4 + 0.5, 0.95, 0.6)
	cs.shape = bx
	sb.add_child(cs)
	d.sala.nodo.add_child(sb)
	sb.position = Vector3(X0 + PASO * 2, Y0 + 0.35, Z)
	j.llevar(o + Vector3(1.2, 0.05, 1.9), 0.0)
	var m := u.pon("marsh", o + Vector3(3.1, 0.05, 1.2), 0.0)
	m.rotation.y = d.mirar_hacia(m.position, j.global_position)
	m.mirar_a = j
	var t := u.pon("theo", o + Vector3(-0.3, 0.05, 1.5), 0.0)
	t.rotation.y = d.mirar_hacia(t.position, j.global_position)
	t.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, m.position)
	Barrendero.pon(u, o + Vector3(-3.4, 0.05, 2.6), d.mirar_hacia(Vector3(-3.4, 0, 2.6), Vector3(-1.5, 0, 1.0)), "barre")
	u.abre(0.4)

func platica() -> void:
	await ui.di(P.platica[0][0], P.platica[0][1])
	# se cae
	ui.cierra()
	var o: Vector3 = d.sala.nodo.position
	await camara(o + Vector3(1.8, 1.75, 2.1), o + Vector3(1.8, 1.15, Z), 46.0, 0.45)
	_pon_peso(80)
	await _baja_peso(0.5)
	Jugo.toca("cruje", -4)
	await u.espera(0.35)
	await _tumba()
	await u.espera(0.35)
	await ui.di(P.platica[2][0], P.platica[2][1])
	await u.pregunta(P.pregunta)

# ---------------------------------------------------------------- armar

func _modelo_nuevo(guarda_mias := true) -> void:
	var mias := barras.filter(func(b): return b.mia) if guarda_mias else []
	for c in _raiz.get_children():
		c.queue_free()
	nudos = []
	barras = []
	_bolas = []
	for i in 5:
		nudos.append(Vector2(X0 + i * PASO, Y0))
	for i in 3:
		nudos.append(Vector2(X0 + (i + 1) * PASO, Y0 + ALTO))
	# cuerda de abajo, cuerda de arriba, postes y las dos rampas. Faltan las diagonales de en medio
	for p in [[0, 1], [1, 2], [2, 3], [3, 4], [5, 6], [6, 7], [1, 5], [2, 6], [3, 7], [0, 5], [4, 7]]:
		barras.append({"a": p[0], "b": p[1], "mia": false})
	for b in mias:
		barras.append({"a": b.a, "b": b.b, "mia": true})
	_def = []
	for i in nudos.size():
		_def.append(Vector2.ZERO)
	for b in barras:
		_viste(b)
	for i in nudos.size():
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.032
		s.height = 0.064
		m.mesh = s
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("f2c14e")
		mt.emission_enabled = true
		mt.emission = Color("f2c14e") * 0.4
		m.material_override = mt
		_raiz.add_child(m)
		_bolas.append(m)
	# tablero y apoyos
	var o := Obra.new("Piso", 3)
	for i in 4:
		for k in 3:
			o.en(Vector3(X0 + (i + (k + 0.5) / 3.0) * PASO, Y0 + 0.012, Z))
			o.caja("roble_claro", Vector3.ZERO, Vector3(PASO / 3.0 - 0.02, 0.016, 0.40), Color("e2c79c"))
	var pn := pieza(o)
	pn.name = "Tablas"
	_raiz.add_child(pn)
	_peso = null
	_kg = 0
	_acomoda()

func _viste(b: Dictionary) -> void:
	var n := Node3D.new()
	for s in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		var c := BoxMesh.new()
		c.size = Vector3(0.030, 1.0, 0.030)
		m.mesh = c
		m.position.z = s * 0.20
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("e8963a") if b.mia else Color("d8b98c")
		mt.roughness = 0.7
		m.material_override = mt
		n.add_child(m)
	_raiz.add_child(n)
	b.n = n
	b.f = 0.0
	b.rota = false

## Coloca cada barra entre sus nudos, ya deformados
func _acomoda() -> void:
	for i in nudos.size():
		var p: Vector2 = nudos[i] + _def[i]
		if i < _bolas.size():
			_bolas[i].position = Vector3(p.x, p.y, Z)
	for b in barras:
		if b.rota:
			continue
		var a: Vector2 = nudos[b.a] + _def[b.a]
		var c: Vector2 = nudos[b.b] + _def[b.b]
		var v := c - a
		b.n.position = Vector3((a.x + c.x) * 0.5, (a.y + c.y) * 0.5, Z)
		b.n.rotation.z = atan2(-v.x, v.y)
		b.n.scale = Vector3(1, v.length(), 1)
		var k := clampf(absf(b.f), 0.0, 1.0)
		var base := Color("e8963a") if b.mia else Color("d8b98c")
		var col := base.lerp(Color("e0392b") if b.f < 0.0 else Color("2f7fe0"), smoothstep(0.12, 0.85, k))
		for x in b.n.get_children():
			(x as MeshInstance3D).material_override.albedo_color = col
	if _peso:
		var q: Vector2 = nudos[2] + _def[2]
		_peso.position = Vector3(q.x, q.y + 0.03, Z)
	var tb := _raiz.get_node_or_null("Tablas") as Node3D
	if tb:
		tb.position.y = (_def[2] as Vector2).y * 0.55

func _pon_peso(kg: int) -> void:
	if _peso:
		_peso.queue_free()
	_kg = kg
	var o := Obra.new("Pesa", 5)
	o.en(Vector3.ZERO)
	var n := clampi(int(kg / 20.0), 1, 12)
	for i in n:
		o.cil("metal", Vector3(0, i * 0.052, 0), 0.105, 0.105, 0.046, [Color("2f3540"), Color("8c1f2f"), Color("2f5f8a"), Color("3c4048")][i % 4], 20)
	o.cil("metal", Vector3(0, n * 0.052, 0), 0.012, 0.012, 0.07, Color("b9bcc0"), 8)
	o.cil("metal", Vector3(0, n * 0.052 + 0.06, 0), 0.035, 0.035, 0.012, Color("b9bcc0"), 12)
	_peso = pieza(o)
	_raiz.add_child(_peso)
	_peso.position = Vector3(nudos[2].x, Y0 + 0.9, Z)

func _baja_peso(seg: float) -> void:
	var y1: float = Y0 + 0.03
	var y0 := y1 + 0.75
	var t := 0.0
	while t < seg:
		t += await cuadro()
		_peso.position = Vector3(nudos[2].x, lerpf(y0, y1, smoothstep(0.0, 1.0, minf(t / seg, 1.0))), Z)
	Jugo.toca("choque", -12, 0.7)

# ---------------------------------------------------------------- las fuerzas

## Resuelve la armadura con la carga en el nudo de en medio. Regresa {ok, peor, i, mec}: ok si nada pasa de su límite
func _resuelve(kg: float) -> Dictionary:
	var n := nudos.size()
	var N := n * 2
	var K := []
	for i in N:
		var r := PackedFloat64Array()
		r.resize(N + 1)
		K.append(r)
	const EA := 2.0e5
	for b in barras:
		if b.get("rota", false):
			continue
		var v: Vector2 = nudos[b.b] - nudos[b.a]
		var L := v.length()
		var c := v.x / L
		var s := v.y / L
		var k := EA / L
		var g := [b.a * 2, b.a * 2 + 1, b.b * 2, b.b * 2 + 1]
		var e := [-c, -s, c, s]
		for i in 4:
			for q in 4:
				K[g[i]][g[q]] += k * e[i] * e[q]
	# un nudo clavado no es perfecto: aguanta poquito giro
	for i in N:
		K[i][i] += 26.0
	K[2 * 2 + 1][N] = -kg * 9.81 * 0.5
	for i in [1, 3]:
		K[i * 2 + 1][N] = -kg * 9.81 * 0.25
	for i in [0, 1, 9]:             # apoyos: izquierda fija, derecha rueda
		for q in N + 1:
			K[i][q] = 0.0
		for q in N:
			K[q][i] = 0.0
		K[i][i] = 1.0
	for i in N:
		var piv: float = K[i][i]
		for q in range(i + 1, N):
			var f: float = K[q][i] / piv
			if f == 0.0:
				continue
			for w in range(i, N + 1):
				K[q][w] -= f * K[i][w]
	var x := PackedFloat64Array()
	x.resize(N)
	for i in range(N - 1, -1, -1):
		var s2: float = K[i][N]
		for q in range(i + 1, N):
			s2 -= K[i][q] * x[q]
		x[i] = s2 / K[i][i]
	var peor := 0.0
	var ip := -1
	for i in barras.size():
		var b: Dictionary = barras[i]
		var v: Vector2 = nudos[b.b] - nudos[b.a]
		var L := v.length()
		var al := ((x[b.b * 2] - x[b.a * 2]) * v.x + (x[b.b * 2 + 1] - x[b.a * 2 + 1]) * v.y) / L
		var F := EA / L * al
		if b.get("rota", false):
			b.fr = 0.0
			continue
		# la madera del puente es gruesa. Un palito jalado aguanta 700 N; aplastado, mucho menos si es largo (se pandea)
		var lim := 1900.0 if not b.mia else (700.0 if F > 0.0 else 230.0 / (L * L))
		b.fr = F / lim
		if absf(b.fr) > peor:
			peor = absf(b.fr)
			ip = i
	var mov := 0.0
	for i in n:
		mov = maxf(mov, Vector2(x[i * 2], x[i * 2 + 1]).length())
	return {"ok": peor < 1.0 and mov < 0.09, "peor": peor, "i": ip, "mec": mov >= 0.09, "x": x, "mov": mov}

func _aplica(r: Dictionary, k: float) -> void:
	for i in nudos.size():
		var m := Vector2(r.x[i * 2], r.x[i * 2 + 1]) * (7.0 if not r.mec else 1.0) * k
		_def[i] = m.limit_length(0.16)
	for b in barras:
		b.f = float(b.fr) * k
	_acomoda()

## Prueba con ese peso; regresa si aguantó
func _prueba(kg: int, seg := 0.75) -> bool:
	_pon_peso(kg)
	await _baja_peso(0.34)
	var r := _resuelve(kg)
	var t := 0.0
	Jugo.toca("cruje", -9 + 6.0 * clampf(r.peor, 0.0, 1.2), randf_range(0.9, 1.1))
	while t < seg:
		var dt := await cuadro()
		t += dt
		var k := smoothstep(0.0, 1.0, minf(t / seg, 1.0))
		_aplica(r, k)
		if not r.ok and k > (0.75 if r.mec else 1.0 / maxf(r.peor, 1.0)):
			break
	while not r.ok:
		if r.mec or int(r.i) < 0:
			await _tumba()
			return false
		await _truena(barras[int(r.i)])
		# a veces el puente todavía se sostiene con lo que queda
		r = _resuelve(kg)
		if r.ok:
			_aplica(r, 1.0)
			Jugo.toca("cruje", -3, 0.8)
			ui.salta("Uy...", d.sala.nodo.position + Vector3(nudos[2].x, Y0 + 0.9, Z), HoraUI.SOL, 44)
			await u.espera(0.4)
	return true

func _truena(b: Dictionary) -> void:
	Jugo.toca("rompe", -3, 1.2)
	Jugo.congela(0.07)
	var p: Vector3 = d.sala.nodo.position + (b.n as Node3D).position
	Jugo.estalla(d.sala.nodo, p, "polvo", 22, 2.6)
	ui.salta("¡Crac!", p, HoraUI.MAL, 58)
	b.rota = true
	(b.n as Node3D).visible = false
	await u.espera(0.12)

## Se cae todo: cada barra por su lado
func _tumba() -> void:
	_caidas += 1
	Jugo.toca("rompe", -1)
	Jugo.sacude(0.9)
	Jugo.vibra(70)
	var cosas := []
	for b in barras:
		if not b.rota:
			cosas.append([b.n, Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 1.3), randf_range(-0.6, 0.8)), randf_range(-5, 5)])
	for m in _bolas:
		cosas.append([m, Vector3(randf_range(-0.6, 0.6), randf_range(0.3, 1.5), randf_range(-0.4, 0.9)), 0.0])
	if _peso:
		cosas.append([_peso, Vector3(0, 0.0, 0.15), 0.6])
	var tb := _raiz.get_node_or_null("Tablas")
	if tb:
		cosas.append([tb, Vector3(0, -0.4, 0.25), 0.10, 0.07 - Y0])   # su origen está en el piso: cae hasta donde caen las tablas
	Jugo.estalla(d.sala.nodo, d.sala.nodo.position + Vector3(nudos[2].x, Y0, Z), "polvo", 40, 2.2)
	var t := 0.0
	while t < 0.75:
		var dt := await cuadro()
		t += dt
		for c in cosas:
			c[1].y -= 9.0 * dt
			c[0].position += c[1] * dt
			c[0].rotation.z += c[2] * dt
			c[0].rotation.x += c[2] * 0.6 * dt
			var fondo: float = c[3] if c.size() > 3 else 0.05
			if c[0].position.y < fondo:
				c[0].position.y = fondo
				c[1] = Vector3(c[1].x * 0.5, absf(c[1].y) * 0.25, c[1].z * 0.5)
				c[2] *= 0.5

# ---------------------------------------------------------------- jugar

func juega() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	_caidas = 0
	_record = 0
	_palitos = [4, 3, 2][nivel]
	barras = []
	_modelo_nuevo(false)
	j.persona.mirar_a = null
	j.fijo = true
	j.global_position = o + Vector3(0.6, 0.05, -1.5)
	j.cuerpo.rotation.y = PI
	d.actores.marsh.position = o + Vector3(3.0, 0.05, -1.5)
	d.actores.marsh.rotation.y = PI
	d.actores.marsh.mirar_a = null
	d.actores.theo.position = o + Vector3(1.9, 0.05, -1.7)
	d.actores.theo.rotation.y = PI
	d.actores.theo.mirar_a = null
	var par := ui.parado()
	var cx: float = nudos[2].x
	await camara(o + Vector3(cx, 1.55, 2.55 if not par else 2.6), o + Vector3(cx, 1.17 if not par else 1.05, Z), 48.0 if not par else 62.0, 0.5)
	if _capa2 == null or not is_instance_valid(_capa2):
		_capa2 = Control.new()
		_capa2.set_anchors_preset(Control.PRESET_FULL_RECT)
		_capa2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capa2.draw.connect(_pinta)
		capa().add_child(_capa2)
	ui.grande("Junta dos nudos", "Que aguante 80 kilos. Tienes %d palitos." % _palitos, 1.3)
	u.bita.modo("juega")
	d.son.musica("musica_tarde", -19, true, 0.4)
	_bt = ui.boton("¡Cárgalo!", func(): _accion = "carga", HoraUI.SABOR.cuerpo, 32)
	_bt.custom_minimum_size = Vector2(230, 84)
	capa().add_child(_bt)
	_bb = ui.boton("Quitar los míos", func(): _accion = "borra", Color("2b3140"), 25)
	_bb.custom_minimum_size = Vector2(220, 74)
	capa().add_child(_bb)
	var W := ui.raiz.size.x
	var H := ui.raiz.size.y
	_bt.position = Vector2(W * 0.5 + 10, H - (110 if not par else 190))
	_bb.position = Vector2(W * 0.5 - 230, H - (105 if not par else 185))
	oye = true
	var intentos := 0
	var tope: int = [5, 4, 3][nivel]
	var gano := false
	var plan := []
	while intentos < tope and not gano:
		_accion = ""
		if auto:
			for b in barras.filter(func(x): return x.mia):
				b.n.queue_free()
				barras.erase(b)
			plan = _plan(intentos)
		_sel = -1
		_bt.visible = true
		_bb.visible = true
		var esp := 0.0
		while _accion == "":
			var dt := await cuadro()
			esp += dt
			cabeza({"t": "80 kilos.  Intento %d de %d.  Palitos: %d" % [intentos + 1, tope, _palitos - _mias()]})
			_capa2.queue_redraw()
			if auto:
				if auto.habil == "nada":
					_accion = "carga"
				elif esp > 1.1:
					esp = 0.0
					if plan.is_empty():
						_accion = "carga"
					else:
						var q: Array = plan.pop_front()
						_pon(q[0], q[1])
		if _accion == "borra":
			_modelo_nuevo(false)
			Jugo.toca("papel", -10)
			continue
		_bt.visible = false
		_bb.visible = false
		_sel = -1
		_capa2.queue_redraw()
		intentos += 1
		var ok := true
		for kg in [40, 80]:
			cabeza({"t": "%d kilos" % kg})
			ok = await _prueba(kg)
			if not ok:
				break
			Jugo.racha("kilos", "bien", -12, 8, 9.0)
			ui.salta("%d" % kg, o + Vector3(cx, Y0 + 0.75, Z), HoraUI.BIEN, 60)
			_record = kg
			await u.espera(0.25)
		if ok:
			gano = true
		else:
			_record = maxi(_record, 0)
			await u.espera(0.35)
			if intentos < tope:
				var mec := _resuelve(40.0)
				ui.grande("Se dobló un cuadro" if mec.mec else "Tronó uno aplastado", "Un triángulo no se dobla." if mec.mec else "El rojo es el que aplastan. Prueba al revés.", 1.5)
				_modelo_nuevo(true)
	# si aguantó: hasta dónde te atreves
	if gano:
		ui.grande("¡Aguantó!", "¿Otros veinte?", 1.0, HoraUI.SOL)
		_bt.text = "Otros 20"
		_bb.text = "Ahí déjalo"
		_bt.visible = true
		_bb.visible = true
		var kg := 80
		while kg < 400:
			_accion = ""
			var esp := 0.0
			while _accion == "":
				esp += await cuadro()
				cabeza({"t": "Récord: %d kilos" % kg})
				if auto and esp > 0.9:
					_accion = "carga" if u.rng.randf() < 0.75 and kg < 260 else "borra"
			if _accion == "borra":
				break
			_bt.visible = false
			_bb.visible = false
			var ok := await _prueba(kg + 20, 0.55)
			if not ok:
				await u.espera(0.4)
				break
			kg += 20
			ui.salta("%d" % kg, o + Vector3(cx, Y0 + 0.75, Z), HoraUI.SOL, 56 + kg / 20)
			Jugo.racha("kilos", "bien", -10, 12, 12.0)
			_bt.visible = true
			_bb.visible = true
		_record = kg
	oye = false
	j.fijo = false
	d.son.musica("", -20, true, 0.6)
	_bt.queue_free()
	_bb.queue_free()
	limpia()
	_capa2 = null
	var veces := UnDia.veces(maxi(_caidas, 1))
	return {"gano": gano, "cerca": gano and intentos == tope, "p": (1.0 - (intentos - 1) * 0.18) if gano else 0.2, "kg": _record, "grande": "%d kilos" % _record if gano else "Se cayó", "chico": ("Aguantó al intento %d." % intentos) if gano else "Marsh ya está pidiendo más palitos.",
		"dato": {"k": veces, "kg": _record} if gano else {"k": veces, "kg": "cuarenta"}}

func _mias() -> int:
	return barras.filter(func(b): return b.mia).size()

func _hay(a: int, b: int) -> bool:
	return barras.any(func(x): return (x.a == a and x.b == b) or (x.a == b and x.b == a))

func _pon(a: int, b: int) -> bool:
	if a == b or _hay(a, b):
		return false
	if _mias() >= _palitos:
		ui.salta("Ya no hay palitos", ui.raiz.size * Vector2(0.5, 0.32), HoraUI.MAL, 40)
		Jugo.toca("toque", -8, 0.6)
		return false
	if (nudos[a] as Vector2).distance_to(nudos[b]) > PASO * 1.95:
		ui.salta("No alcanza", ui.raiz.size * Vector2(0.5, 0.32), HoraUI.MAL, 40)
		Jugo.toca("toque", -8, 0.6)
		return false
	var x := {"a": a, "b": b, "mia": true}
	barras.append(x)
	_viste(x)
	_acomoda()
	Jugo.toca("martillo", -8, 1.1)
	Jugo.vibra(18)
	u.bita.ev("toca", {"que": "palito"})
	return true

func _input(ev: InputEvent) -> void:
	super(ev)
	if not oye or ui.ocupado or not _bt.visible or _bt.text != "¡Cárgalo!":
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var i := _cerca(ev.position)
		if ev.pressed:
			if i >= 0:
				if _sel >= 0 and _sel != i:
					_pon(_sel, i)
					_sel = -1
				elif _sel == i:
					_sel = -1
				else:
					_sel = i
					Jugo.toca("toque", -8, 1.2)
			else:
				# tocar un palito tuyo lo quita
				var b = _barra_en(ev.position)
				if b != null:
					b.n.queue_free()
					barras.erase(b)
					Jugo.toca("papel", -9)
		elif _sel >= 0 and i >= 0 and i != _sel:
			# también se puede arrastrar de un nudo al otro
			_pon(_sel, i)
			_sel = -1

func _cerca(p: Vector2) -> int:
	var mejor := -1
	var md := 62.0
	for i in nudos.size():
		var s := en_pantalla(d.sala.nodo.position + Vector3(nudos[i].x, nudos[i].y, Z))
		if s.distance_to(p) < md:
			md = s.distance_to(p)
			mejor = i
	return mejor

func _barra_en(p: Vector2):
	for b in barras:
		if not b.mia:
			continue
		var o: Vector3 = d.sala.nodo.position
		var a := en_pantalla(o + Vector3(nudos[b.a].x, nudos[b.a].y, Z))
		var c := en_pantalla(o + Vector3(nudos[b.b].x, nudos[b.b].y, Z))
		if Geometry2D.get_closest_point_to_segment(p, a, c).distance_to(p) < 20.0:
			return b
	return null

func _pinta() -> void:
	if not oye or _bt == null or not is_instance_valid(_bt) or not _bt.visible or _bt.text != "¡Cárgalo!":
		return
	var o: Vector3 = d.sala.nodo.position
	for i in nudos.size():
		var s := en_pantalla(o + Vector3(nudos[i].x, nudos[i].y, Z))
		var k := 1.0 + 0.10 * sin(u.bita.t * 5.0 + i)
		_capa2.draw_arc(s, 25 * k, 0, TAU, 32, Color(0, 0, 0, 0.45), 7, true)
		_capa2.draw_arc(s, 25 * k, 0, TAU, 32, HoraUI.SOL if i == _sel else HoraUI.BLANCO, 4, true)
	if _sel >= 0:
		var a := en_pantalla(o + Vector3(nudos[_sel].x, nudos[_sel].y, Z))
		_capa2.draw_dashed_line(a, punto, HoraUI.SOL, 5, 14, true)

## Lo que se le ocurriría a una persona: primero cualquier diagonal, luego la buena
func _plan(vuelta := 0) -> Array:
	var bueno := [[5, 2], [7, 2]]          # jaladas: de arriba afuera hacia abajo en medio
	var malo := [[1, 6], [3, 6]]
	var ok: bool = u.rng.randf() < ({"bien": 0.55, "mal": 0.2}.get(auto.habil, 0.0) + vuelta * {"bien": 0.4, "mal": 0.18}.get(auto.habil, 0.0))
	return bueno.duplicate(true) if ok else (malo.duplicate(true) if u.rng.randf() < 0.6 else [[1, 6]])

func otra() -> void:
	pass

func despues(r: Dictionary) -> void:
	var o: Vector3 = d.sala.nodo.position
	j.llevar(o + Vector3(1.2, 0.05, 1.9), 0.0)
	var m := u.pon("marsh", o + Vector3(2.3, 0.05, 1.5), 0.0)
	m.rotation.y = d.mirar_hacia(m.position, j.global_position)
	m.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, m.position)
	var t := u.pon("theo", o + Vector3(0.1, 0.05, 1.4), 0.0)
	t.rotation.y = d.mirar_hacia(t.position, j.global_position)
	await super(r)

func para_foto() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	return {"ids": ["theo", "marsh"], "centro": o + Vector3(1.6, 0.05, 1.1), "cam": o + Vector3(2.4, 1.5, 4.2), "barre": [o + Vector3(-2.6, 0.05, -1.6), 0.4, "barre"]}
