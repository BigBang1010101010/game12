extends Control
class_name EditorCuarto
## Decorar tu lado del cuarto. Toca algo para elegirlo, arrastralo, giralo, guardalo en la caja.

signal acabo
var d: Director
var ui: Interfaz
var lado: Node3D
var caja_items: VBoxContainer
var barra: HBoxContainer
var tab := "cosas"
var sel: Node3D
var _marca: MeshInstance3D
var _arr := false
var _dif := Vector3.ZERO
var _antes := {}
var _sobre := []
var _vista := 0
var movidos := 0
const VISTAS := [[Vector3(-2.55, 2.62, 0.15), Vector3(1.75, 0.35, -0.05), 66.0], [Vector3(-1.5, 2.1, 2.1), Vector3(2.4, 0.75, -1.5), 58.0], [Vector3(-1.5, 2.1, -2.1), Vector3(2.4, 0.75, 1.5), 58.0]]

static func abrir(dir: Director) -> int:
	var e := EditorCuarto.new()
	e.d = dir
	e.ui = dir.ui
	dir.libre(false)
	dir.ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	dir.ui.raiz.add_child(e)
	dir.j.visible = false
	if OS.has_environment("AUTO"):
		await dir.get_tree().create_timer(0.3).timeout
		e._termina()
	else:
		await e.acabo
	var n := e.movidos
	e.queue_free()
	dir.j.visible = true
	dir.ui.ocupado = false
	dir.j.cam.current = true
	dir.libre(true)
	return n

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	lado = d.sala.nodo.get_node("MiLado")
	_marca = MeshInstance3D.new()
	_marca.material_override = StandardMaterial3D.new()
	(_marca.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(_marca.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(_marca.material_override as StandardMaterial3D).no_depth_test = true
	_marca.visible = false
	d.sala.nodo.add_child(_marca)
	# panel de la izquierda
	var o := Graficos.orillas(get_viewport())
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Interfaz.caja(Color("16100ee6"), 14, Color("6b5138"), 1, 14))
	p.position = Vector2(18 + o.x, 16)
	p.custom_minimum_size = Vector2(372, ui.raiz.size.y - 32)
	add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(ui.etiqueta("Tu lado del cuarto", 27))
	var fl := HFlowContainer.new()
	vb.add_child(fl)
	for t in [["cosas", "Cosas"], ["posters", "Muros"], ["colores", "Colores"], ["tienda", "Tienda"]]:
		fl.add_child(ui.boton(t[1], func(): tab = t[0]; _llena(), 16))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	caja_items = VBoxContainer.new()
	caja_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja_items.add_theme_constant_override("separation", 6)
	sc.add_child(caja_items)
	var pie := HBoxContainer.new()
	pie.add_child(ui.boton("Vista", func(): _vista = (_vista + 1) % 3; _camara(), 17))
	pie.add_child(ui.boton("Así se queda", func(): _termina(), 19))
	vb.add_child(pie)
	# barra de lo elegido
	barra = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 10)
	add_child(barra)
	_camara()
	_llena()
	_elige(null)

func _termina() -> void:
	_elige(null)
	_marca.queue_free()
	d.sala.marcas.merge(MiCuarto.marcas(), true)
	Partida.guardar()
	acabo.emit()

func _camara() -> void:
	var v: Array = VISTAS[_vista]
	var c := d.cine
	c.current = true
	c.fov = v[2]
	c.look_at_from_position(d.sala.nodo.to_global(v[0]), d.sala.nodo.to_global(v[1]))
	# el panel tapa la izquierda: se recorre la toma
	c.h_offset = -0.62
	c.v_offset = 0.0

func _exit_tree() -> void:
	d.cine.h_offset = 0.0

func _t(t: String, tam := 16, c := Interfaz.GRIS) -> void:
	var l := ui.etiqueta(t, tam, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 330
	caja_items.add_child(l)

func _llena() -> void:
	for x in caja_items.get_children():
		x.queue_free()
	var c := MiCuarto.conf()
	match tab:
		"cosas", "posters":
			var hay := 0
			_t("Toca para sacarlo de la caja. Luego arrástralo a donde lo quieras.")
			for id in c.tengo:
				var df := MiCuarto.def(id)
				if df.is_empty() or (df.tipo == "muro") != (tab == "posters") or not MiCuarto.puestos(id).is_empty():
					continue
				hay += 1
				caja_items.add_child(_ficha(id, df, ""))
			if hay == 0:
				_t("La caja está vacía. En la tienda hay más, y otras cosas se ganan.", 17, Interfaz.CREMA)
		"colores":
			_t("Pared", 19, Interfaz.LATON)
			_colores(datos().paredes, "pared", true)
			var b := ui.boton("Muro de ladrillo: " + ("sí" if c.ladrillo else "no"), func(): c.ladrillo = not c.ladrillo; _rehacer(), 16)
			caja_items.add_child(b)
			_t("Piso", 19, Interfaz.LATON)
			_colores(datos().pisos, "piso", true)
			_t("Ropa de cama", 19, Interfaz.LATON)
			_colores(datos().mantas, "manta", false)
			_t("Alfombra", 19, Interfaz.LATON)
			_colores(datos().alfombras, "alfombra", false)
			_t("Color de tus luces", 19, Interfaz.LATON)
			_colores(datos().luces, "luz", false)
		"tienda":
			_t("Tienes $%d" % Armario.dinero(), 19, Interfaz.LATON)
			var l := []
			for x in datos().objetos:
				if not MiCuarto.tiene(x.id):
					l.append(x)
			for x in datos().posters:
				if not MiCuarto.tiene("p:" + x[0]):
					l.append(MiCuarto.def("p:" + x[0]))
			for x in l:
				if x.has("$"):
					caja_items.add_child(_ficha(x.id, x, "$%d" % int(x["$"])))
				else:
					_t("%s: se gana jugando la historia." % x.nombre, 15)

func datos() -> Dictionary:
	return MiCuarto.datos()

func _ficha(id: String, df: Dictionary, precio: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	if id.begins_with("p:") or id.begins_with("f:"):
		var t := TextureRect.new()
		t.texture = load("res://demo/texturas/posters/%s.jpg" % id.substr(2)) if id.begins_with("p:") else MiCuarto.foto(id.substr(2))
		t.custom_minimum_size = Vector2(42, 58) if id.begins_with("p:") else Vector2(74, 50)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.add_child(t)
	var b := ui.boton(df.nombre.replace("Póster: ", "").replace("Foto: ", "") + ("   " + precio if precio != "" else ""), func(): _comprar(id, df) if precio != "" else _sacar(id), 17)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(230, 44)
	h.add_child(b)
	return h

func _colores(l: Array, k: String, todo: bool) -> void:
	var f := HFlowContainer.new()
	caja_items.add_child(f)
	var c := MiCuarto.conf()
	for x in l:
		var b := Button.new()
		b.custom_minimum_size = Vector2(54, 40)
		b.tooltip_text = x[1]
		b.focus_mode = Control.FOCUS_NONE
		var es: bool = str(c[k]) == str(x[0])
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Interfaz.caja(Color(x[0]), 9, Interfaz.CREMA if es else Color("4a3a2c"), 3 if es else 1, 6))
		b.pressed.connect(func():
			c[k] = x[0]
			ui.suena("toque", -8)
			movidos += 1
			if todo:
				_rehacer()
			else:
				_repinta()
				_llena())
		f.add_child(b)

func _comprar(id: String, df: Dictionary) -> void:
	if not Armario.pagar(float(df["$"]), df.nombre):
		ui.nota("No te alcanza.")
		return
	ui.suena("papel", -8)
	MiCuarto.dar(id)
	_sacar(id)

## Cambia el cascaron (pared, piso): se arma el cuarto de nuevo sin moverte
func _rehacer() -> void:
	_elige(null)
	movidos += 1
	var n: Node3D = d.sala.nodo
	var nueva: Dictionary = Interiores.cuarto(d.m)
	nueva.nodo.position = n.position
	d.add_child(nueva.nodo)
	_marca.reparent(nueva.nodo)
	n.queue_free()
	d.sala = nueva
	lado = nueva.nodo.get_node("MiLado")
	_llena()

func _repinta() -> void:
	_elige(null)
	for x in lado.get_children():
		x.queue_free()
	for p in MiCuarto.conf().puesto:
		MiCuarto.poner(lado, p)

func _sacar(id: String) -> void:
	var df := MiCuarto.def(id)
	var p := {"o": id}
	if df.tipo == "muro":
		p.merge({"w": 0, "u": 0.0, "y": 1.35})
		# primer hueco libre
		var listo := false
		for w in [0, 1, 2]:
			for y in [1.42, 2.05]:
				for i in 14:
					p.w = w
					p.y = y
					p.u = (-1.7 + i * 0.27) if w == 0 else (0.85 + i * 0.15)
					if _vale(p):
						listo = true
						break
				if listo: break
			if listo: break
	elif df.tipo == "mesa":
		var e: Dictionary = MiCuarto.puestos("escritorio")[0]
		p.merge({"x": float(e.x) + randf_range(-0.35, 0.35), "z": float(e.z), "g": 0})
	else:
		p.merge({"x": 0.9, "z": 0.2, "g": 0})
		var listo := false
		for i in 12:
			for j in 24:
				p.x = 0.4 + i * 0.2
				p.z = -2.1 + j * 0.19
				if not listo and _vale(p):
					listo = true
					break
			if listo: break
	MiCuarto.conf().puesto.append(p)
	var x := MiCuarto.poner(lado, p)
	movidos += 1
	ui.suena("paso_madera1", -10)
	_elige(x)
	_llena()

# ------------------------------------------------------------------ elegir y mover

func _caja_de(x: Node3D) -> AABB:
	var bb := AABB()
	var pr := true
	for m in x.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = d.sala.nodo.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		bb = a if pr else bb.merge(a)
		pr = false
	return bb

func _rayo(p: Vector2) -> Array:
	var c := d.cine
	var inv: Transform3D = d.sala.nodo.global_transform.affine_inverse()
	return [inv * c.project_ray_origin(p), (inv.basis * c.project_ray_normal(p)).normalized()]

func _en(p: Vector2) -> Node3D:
	var r := _rayo(p)
	var mejor: Node3D = null
	var md := INF
	for x in lado.get_children():
		if x.is_queued_for_deletion() or not x.has_meta("p"):
			continue
		var bb := _caja_de(x).grow(0.03)
		var h = bb.intersects_ray(r[0], r[1])
		if h != null:
			var l: float = (h as Vector3).distance_to(r[0])
			# lo chico gana a la mesa que tiene debajo
			l -= 0.6 if MiCuarto.def(x.get_meta("p").o).tipo == "mesa" else 0.0
			l += 0.8 if MiCuarto.def(x.get_meta("p").o).get("plano", false) else 0.0
			if l < md:
				md = l
				mejor = x
	return mejor

func _punto(p: Vector2, item: Dictionary) -> Variant:
	var r := _rayo(p)
	if item.has("w"):
		# el muro que toca el rayo
		var mejor = null
		var md := INF
		for w in 3:
			var pl: Plane = [Plane(Vector3(-1, 0, 0), -2.885), Plane(Vector3(0, 0, 1), -2.465), Plane(Vector3(0, 0, -1), -2.485)][w]
			var h = pl.intersects_ray(r[0], r[1])
			if h != null and (h as Vector3).distance_to(r[0]) < md:
				md = h.distance_to(r[0])
				mejor = [w, h]
		return mejor
	var y := 0.0
	if MiCuarto.def(item.o).tipo == "mesa":
		y = 0.62
	return Plane(Vector3.UP, y).intersects_ray(r[0], r[1])

func _elige(x: Node3D) -> void:
	sel = x
	for b in barra.get_children():
		b.queue_free()
	_marca.visible = x != null
	if x == null:
		return
	var p: Dictionary = x.get_meta("p")
	var df := MiCuarto.def(p.o)
	barra.add_child(ui.etiqueta(df.nombre, 21))
	if not p.has("w"):
		barra.add_child(ui.boton("Girar", func(): _girar(), 18))
	if not df.get("fijo", false):
		barra.add_child(ui.boton("A la caja", func(): _guardar(), 18))
	barra.position = Vector2(430 + Graficos.orillas(get_viewport()).x, ui.raiz.size.y - 74)
	_dibuja()

func _girar() -> void:
	if sel == null:
		return
	var p: Dictionary = sel.get_meta("p")
	var a := int(p.g)
	for k in 3:
		p.g = (int(p.g) + 1) % 4
		_dentro(p)
		if _vale(p):
			break
	if not _vale(p):
		p.g = a
		ui.nota("Ahí no cabe girado.")
	else:
		movidos += 1
		ui.suena("paso_madera0", -10)
	sel.transform = MiCuarto.lugar(p)
	_dibuja()

func _guardar() -> void:
	var p: Dictionary = sel.get_meta("p")
	MiCuarto.conf().puesto.erase(p)
	sel.queue_free()
	_elige(null)
	movidos += 1
	# lo que estaba encima baja al piso o a la mesa que quede
	for x in lado.get_children():
		if x.has_meta("p") and not x.is_queued_for_deletion():
			x.transform = MiCuarto.lugar(x.get_meta("p"))
	_llena()

func _dentro(p: Dictionary) -> void:
	if p.has("w"):
		var t: Array = MiCuarto.def(p.o).t
		var a: float = t[0] * 0.5 + 0.02
		p.y = clampf(p.y, 0.3 + t[1] * 0.5, MiCuarto.ALTO - 0.16 - t[1] * 0.5)
		p.u = clampf(p.u, MiCuarto.Z0 + a, MiCuarto.Z1 - a) if int(p.w) == 0 else clampf(p.u, 0.12 + a, MiCuarto.X1 - a)
		if int(p.w) == 1:
			p.u = maxf(p.u, 0.62 + a)
	else:
		var h := MiCuarto.huella(p) * 0.5
		p.x = clampf(p.x, MiCuarto.X0 + h.x, MiCuarto.X1 - h.x)
		p.z = clampf(p.z, MiCuarto.Z0 + h.y, MiCuarto.Z1 - h.y)

func _vale(p: Dictionary) -> bool:
	var df := MiCuarto.def(p.o)
	if p.has("w"):
		var t: Array = df.t
		var r := Rect2(p.u - t[0] * 0.5, p.y - t[1] * 0.5, t[0], t[1])
		if int(p.w) == 2:
			# las ventanas: una de tu lado
			if r.intersects(Rect2(0.75, 0.85, 1.6, 1.75)):
				return false
		if int(p.w) == 0 and r.intersects(Rect2(-1.85, 1.28, 1.6, 0.62)):
			return false     # la repisa de lo que encuentras
		for o in MiCuarto.conf().puesto:
			if o != p and o.has("w") and int(o.w) == int(p.w):
				var u: Array = MiCuarto.def(o.o).t
				if r.grow(-0.01).intersects(Rect2(o.u - u[0] * 0.5, o.y - u[1] * 0.5, u[0], u[1])):
					return false
		return true
	var a := MiCuarto.rect(p)
	if df.tipo == "mesa":
		return true
	if df.get("plano", false):
		return true
	# la puerta tiene que abrir
	if a.intersects(Rect2(-0.6, -2.5, 1.2, 1.05)):
		return false
	for o in MiCuarto.conf().puesto:
		if o == p or o.has("w"):
			continue
		var q := MiCuarto.def(o.o)
		if q.tipo == "mesa" or q.get("plano", false):
			continue
		# la silla se mete bajo el escritorio
		if (o.o == "silla" and p.o == "escritorio") or (o.o == "escritorio" and p.o == "silla"):
			if a.grow(-0.17).intersects(MiCuarto.rect(o).grow(-0.05)):
				return false
			continue
		if a.grow(-0.015).intersects(MiCuarto.rect(o)):
			return false
	return true

func _dibuja() -> void:
	if sel == null:
		return
	var p: Dictionary = sel.get_meta("p")
	var ok := _vale(p)
	var t: Array = MiCuarto.def(p.o).t
	var im := ImmediateMesh.new()
	var w: float = t[0] * 0.5 + 0.03
	var h: float = t[1] * 0.5 + 0.03
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [[-w, -h, w, -h + 0.025], [-w, h - 0.025, w, h], [-w, -h, -w + 0.025, h], [w - 0.025, -h, w, h]]:
		for q in [[0, 1], [2, 1], [2, 3], [0, 1], [2, 3], [0, 3]]:
			var a: float = z[q[0]]
			var b: float = z[q[1]]
			im.surface_add_vertex(Vector3(a, b, 0.04) if p.has("w") else Vector3(a, 0.035, b))
	im.surface_end()
	_marca.mesh = im
	_marca.transform = MiCuarto.lugar(p)
	(_marca.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.5, 0.9) if ok else Color(1.0, 0.3, 0.2, 0.9)
	(_marca.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			var x := _en(ev.position)
			if x != sel:
				_elige(x)
			if x:
				var p: Dictionary = x.get_meta("p")
				_antes = p.duplicate()
				var q = _punto(ev.position, p)
				if q == null:
					return
				_arr = true
				_dif = Vector3.ZERO
				if not p.has("w"):
					_dif = Vector3(p.x, 0, p.z) - Vector3((q as Vector3).x, 0, (q as Vector3).z)
				# lo que va encima se mueve con la mesa
				_sobre = []
				if MiCuarto.def(p.o).has("alto"):
					for o in lado.get_children():
						if o.has_meta("p") and o != x and MiCuarto.def(o.get_meta("p").o).tipo == "mesa" and MiCuarto.base_en(o.get_meta("p").x, o.get_meta("p").z)[1] == p:
							_sobre.append([o, float(o.get_meta("p").x) - float(p.x), float(o.get_meta("p").z) - float(p.z)])
		elif _arr:
			_arr = false
			var p: Dictionary = sel.get_meta("p")
			if not _vale(p):
				for k in _antes:
					p[k] = _antes[k]
				_sigue(p)
				ui.nota("Ahí no cabe.")
				ui.suena("mal", -18)
			elif p.hash() != _antes.hash():
				movidos += 1
				ui.suena("paso_madera2", -12)
			sel.transform = MiCuarto.lugar(p)
			_dibuja()
	elif ev is InputEventMouseMotion and _arr and sel:
		var p: Dictionary = sel.get_meta("p")
		var q = _punto(ev.position, p)
		if q == null:
			return
		if p.has("w"):
			p.w = q[0]
			var h: Vector3 = q[1]
			p.u = snappedf(h.z if int(p.w) == 0 else h.x, 0.02)
			p.y = snappedf(h.y, 0.02)
		else:
			p.x = snappedf(q.x + _dif.x, 0.02)
			p.z = snappedf(q.z + _dif.z, 0.02)
		_dentro(p)
		_sigue(p)
		sel.transform = MiCuarto.lugar(p)
		_dibuja()

func _sigue(p: Dictionary) -> void:
	for o in _sobre:
		var q: Dictionary = o[0].get_meta("p")
		q.x = float(p.x) + o[1]
		q.z = float(p.z) + o[2]
		o[0].transform = MiCuarto.lugar(q)
