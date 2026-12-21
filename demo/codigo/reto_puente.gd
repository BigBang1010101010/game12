extends Reto
## El puente: se dibuja barra por barra y se prueba con un calculo de verdad
## (marcos planos con esfuerzo axial, flexion y pandeo). Sin azar: el mismo
## puente siempre se comporta igual.

const CLARO := 8.0
const PRESUPUESTO := 1000
# E (GPa), area (m2), inercia (m4), resistencia (MPa), costo por metro, peso por metro, color
const MAT := {
	"madera": {"n": "Madera", "E": 10.0, "A": 0.0016, "I": 2.13e-7, "S": 24.0, "c": 38, "w": 2.2, "col": Color("c99a5f"), "g": 9.0, "d": "barata, se pandea si es larga"},
	"acero": {"n": "Acero", "E": 200.0, "A": 0.00025, "I": 4.0e-8, "S": 210.0, "c": 92, "w": 5.5, "col": Color("8fa3b3"), "g": 6.0, "d": "fuerte, cara y pesada"},
	"cable": {"n": "Cable", "E": 120.0, "A": 0.00005, "I": 1e-11, "S": 420.0, "c": 24, "w": 1.6, "col": Color("d8d2c4"), "g": 2.5, "d": "solo sirve si la jalan"},
	"piso": {"n": "Piso", "E": 10.0, "A": 0.012, "I": 2.0e-5, "S": 14.0, "c": 0, "w": 9.0, "col": Color("a97b4a"), "g": 13.0, "d": ""}}
const CARGAS := [["persona", "Una persona", 80.0], ["bici", "Una bici con mochila", 150.0], ["carrito", "El carrito de comida", 420.0]]
var nodos := []                  # posiciones en metros (y hacia arriba)
var barras := []                 # {a, b, m, fija, r, rota}
var mat := "madera"
var borrar := false
var desde := -1
var raton := Vector2.ZERO
var esc := 100.0
var org := Vector2.ZERO
var probando := false
var carga_x := -1.0
var carga_i := 0
var def := {}                    # desplazamientos
var mensaje := ""
var resultado := {}
var caidas := []
var _bs := {}
var _b_probar: Button
var _b_fin: Button
var _antes := []
var cruces := 0

func jugar(dir: Director) -> void:
	preparar(dir)
	for y in [0, 1, 2, -1]:
		for x in 9:
			if y == 0 or x % 2 == (1 if y != 0 else 0) or y == 1:
				nodos.append(Vector2(x, y))
	_limpiar()
	_botones()
	if Partida.v.has("puente.guardado"):
		for b in Partida.v["puente.guardado"]:
			barras.append({"a": int(b[0]), "b": int(b[1]), "m": b[2], "fija": false, "r": 0.0})
	await get_tree().process_frame
	_medidas()
	await instruye("El puente", ["Haz clic en un punto y luego en otro para poner una barra. Los triángulos no se doblan.", "Prueba el puente: cruza una persona, luego una bici y al final el carrito. El color dice qué barra sufre.", "Tienes %d dólares. No hay una respuesta correcta." % PRESUPUESTO])
	await termino
	await _maqueta()
	Partida.v["puente.guardado"] = barras.filter(func(b): return not b.fija).map(func(b): return [b.a, b.b, b.m])
	cerrar()

## La prueba de verdad: el puente que dibujaste, hecho maqueta sobre dos mesas
## del taller, y el carrito de comida (a escala) cruzandolo frente a todos.
func _maqueta() -> void:
	if d.j == null or barras.size() <= 4:
		return
	var vista := get_viewport().get_camera_3d()
	modulate.a = 0.0
	d.j.visible = false
	var s := 0.13
	var raiz := Node3D.new()
	d.add_child(raiz)
	var fw := -d.j.cam.global_basis.z
	fw.y = 0
	fw = fw.normalized()
	var ojo := d.j.global_position + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(ojo, ojo + fw * 2.2, 1)
	var h := d.get_world_3d().direct_space_state.intersect_ray(q)
	var lejos := 1.7 if h.is_empty() else clampf(ojo.distance_to(h.position) * 0.6, 0.9, 1.7)
	raiz.global_position = d.j.global_position + fw * lejos + Vector3(0, 0.82, 0)
	raiz.look_at(raiz.global_position + fw.cross(Vector3.UP), Vector3.UP)
	var caja := func(tam: Vector3, pos: Vector3, col: Color, padre: Node3D = raiz) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = tam
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.6
		bm.material = m
		mi.mesh = bm
		mi.position = pos
		padre.add_child(mi)
		return mi
	var ancho := 0.13
	# mesas, agua y orillas
	caja.call(Vector3(0.5, 0.06, 0.5), Vector3(-0.22, -0.04, 0), Color("6b4a2e"))
	caja.call(Vector3(0.5, 0.06, 0.5), Vector3(CLARO * s + 0.22, -0.04, 0), Color("6b4a2e"))
	caja.call(Vector3(CLARO * s, 0.01, 0.42), Vector3(CLARO * s * 0.5, -0.16, 0), Color("4f7c96"))
	var piezas := []
	for b in barras:
		var a: Vector2 = nodos[b.a] * s
		var c: Vector2 = nodos[b.b] * s
		var m: Dictionary = MAT[b.m]
		var g: float = {"madera": 0.016, "acero": 0.01, "cable": 0.004, "piso": 0.02}[b.m]
		var col: Color = m.col.lerp(Color("d23b2a"), clampf((float(b.get("r", 0.0)) - 0.55) / 0.45, 0.0, 1.0))
		for z in ([0.0] if b.m == "piso" else [-ancho * 0.5, ancho * 0.5]):
			var mi: MeshInstance3D = caja.call(Vector3(a.distance_to(c), g, g if b.m != "piso" else ancho + 0.02), Vector3((a.x + c.x) * 0.5, (a.y + c.y) * 0.5, z), col)
			mi.rotation.z = (c - a).angle()
			piezas.append([mi, b])
	# carrito de comida a escala, con su toldo
	var carro := Node3D.new()
	raiz.add_child(carro)
	caja.call(Vector3(0.08, 0.05, 0.06), Vector3(0, 0.04, 0), Color("e8d6a8"), carro)
	caja.call(Vector3(0.095, 0.01, 0.075), Vector3(0, 0.08, 0), Color("b03a2e"), carro)
	carro.position = Vector3(-0.25, 0.01, 0)
	var rotulo := Label3D.new()
	rotulo.text = "Prueba en el taller: el carrito de comida, a escala"
	rotulo.font_size = 40
	rotulo.pixel_size = 0.0009
	rotulo.modulate = Color("f1e6d0")
	rotulo.outline_size = 10
	rotulo.position = Vector3(CLARO * s * 0.5, 0.38, 0)
	raiz.add_child(rotulo)
	# camara: tres cuartos, bajando poco a poco hacia el puente
	var centro := raiz.to_global(Vector3(CLARO * s * 0.5, 0.06, 0))
	var lado := raiz.global_basis.z
	d.cine.fov = 40
	d.cine.current = true
	var ok: bool = resultado.get("ok", false)
	var debiles := piezas.filter(func(p): return float(p[1].get("r", 0.0)) > 1.0 and not p[1].fija)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(k: float):
		var p := centro + (lado * 1.15).rotated(Vector3.UP, lerpf(-0.6, 0.3, k)) + Vector3(0, lerpf(0.6, 0.26, k), 0)
		d.cine.look_at_from_position(p, centro), 0.0, 1.0, 6.0)
	var mitad := 0.5 if not ok else 1.0
	var t2 := create_tween()
	t2.tween_interval(1.0)
	t2.tween_property(carro, "position:x", CLARO * s * mitad + (0.12 if ok else 0.0), 3.2 * mitad)
	await t2.finished
	_robot_foto("maqueta_cruza")
	ui.suena("bien" if ok else "rompe", -8)
	if ok:
		rotulo.text = "Cruzó. %d dólares de %d." % [costo(), PRESUPUESTO]
	else:
		rotulo.text = "Se vino abajo."
		for p in (debiles if not debiles.is_empty() else piezas.slice(0, 3)):
			var c: Node3D = p[0]
			var t3 := create_tween().set_parallel(true)
			t3.tween_property(c, "position:y", -0.15, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t3.tween_property(c, "rotation:x", randf_range(-1.2, 1.2), 0.7)
		var t4 := create_tween()
		t4.tween_property(carro, "position:y", -0.15, 0.6).set_ease(Tween.EASE_IN)
	await _pausa(1.2)
	_robot_foto("maqueta_fin")
	await _pausa(1.4)
	raiz.queue_free()
	d.j.visible = true
	if vista:
		vista.current = true
	modulate.a = 1.0

func _robot_foto(n: String) -> void:
	for c in d.get_children():
		if c.has_method("tecla") and c.has_method("foto"):
			c.foto(n)

func _limpiar() -> void:
	barras = []
	for i in 4:
		barras.append({"a": nodo(i * 2, 0), "b": nodo(i * 2 + 2, 0), "m": "piso", "fija": true, "r": 0.0})

func nodo(x: int, y: int) -> int:
	return nodos.find(Vector2(x, y))

func _botones() -> void:
	var y := 96.0
	for k in ["madera", "acero", "cable"]:
		_bs[k] = boton_en(Vector2(28, y), "%s  $%d/m" % [MAT[k].n, MAT[k].c], func():
			mat = k
			borrar = false
			_pinta(), 210, 22)
		y += 72
	_bs["borrar"] = boton_en(Vector2(28, y), "Quitar barras", func():
		borrar = true
		desde = -1
		_pinta(), 210, 22)
	boton_en(Vector2(28, y + 56), "Deshacer", _deshacer, 210, 20)
	_b_probar = boton_en(Vector2(0, 0), "Probar", func(): _probar(), 190, 28)
	_b_fin = boton_en(Vector2(0, 0), "Entregar", func(): termino.emit(), 190, 22)
	_pinta()

func _pinta() -> void:
	for k in _bs:
		if (borrar and k == "borrar") or (not borrar and k == mat):
			_bs[k].add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.LATON, 2, 18))
		else:
			_bs[k].remove_theme_stylebox_override("normal")

func _medidas() -> void:
	esc = minf((size.x - 330) / 9.4, (size.y - 250) / 4.6)
	org = Vector2(290 + (size.x - 290 - esc * CLARO) * 0.5, size.y * 0.60)
	_b_probar.position = Vector2(size.x - 222, size.y - 84)
	_b_fin.position = Vector2(size.x - 426, size.y - 78)

func px(p: Vector2) -> Vector2:
	return org + Vector2(p.x, -p.y) * esc

func costo() -> int:
	var c := 0.0
	for b in barras:
		if not b.fija:
			c += nodos[b.a].distance_to(nodos[b.b]) * MAT[b.m].c
	return int(round(c))

func peso() -> float:
	var c := 0.0
	for b in barras:
		c += nodos[b.a].distance_to(nodos[b.b]) * MAT[b.m].w
	return c

func _deshacer() -> void:
	if probando:
		return
	for i in range(barras.size() - 1, -1, -1):
		if not barras[i].fija:
			barras.remove_at(i)
			break
	_olvida()

func _olvida() -> void:
	for b in barras:
		b.r = 0.0
	def = {}
	mensaje = ""
	resultado = {}

func _cerca(p: Vector2) -> int:
	var r := -1
	var m := 0.36 * esc
	for i in nodos.size():
		var l := px(nodos[i]).distance_to(p)
		if l < m:
			m = l
			r = i
	return r

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		raton = ev.position
	if probando or not ev is InputEventMouseButton or not ev.pressed or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	raton = ev.position
	if borrar:
		for i in range(barras.size() - 1, -1, -1):
			var b: Dictionary = barras[i]
			if not b.fija and Geometry2D.get_closest_point_to_segment(ev.position, px(nodos[b.a]), px(nodos[b.b])).distance_to(ev.position) < 14:
				barras.remove_at(i)
				ui.suena("papel", -12)
				_olvida()
				return
		return
	var n := _cerca(ev.position)
	if n < 0:
		desde = -1
	elif desde < 0:
		desde = n
		ui.suena("toque", -10)
	elif n != desde:
		_poner(desde, n)
		desde = n

func _poner(a: int, b: int) -> void:
	var l: float = nodos[a].distance_to(nodos[b])
	if l > 2.9:
		mensaje = "Esa barra es muy larga. Máximo 2.9 metros."
		ui.suena("mal", -14)
		return
	for x in barras:
		if (x.a == a and x.b == b) or (x.a == b and x.b == a):
			if x.fija:
				return
			x.m = mat
			_olvida()
			return
	if costo() + l * MAT[mat].c > PRESUPUESTO:
		mensaje = "No alcanza. Quita algo o usa otro material."
		ui.suena("mal", -14)
		return
	barras.append({"a": a, "b": b, "m": mat, "fija": false, "r": 0.0})
	ui.suena("toque", -6, 0.8)
	_olvida()

# ------------------------------------------------------------------ calculo

## Un cable solo trabaja jalado: si queda flojo se quita del calculo y se repite
func _estado(x: float, kg: float) -> Dictionary:
	var flojas := {}
	var r := {}
	for _k in 7:
		var clave := str(flojas.keys())
		if not _memo.has(clave):
			_memo[clave] = _armar(flojas)
		r = _resuelve(_memo[clave], x, kg, flojas)
		var cambio := false
		for i in barras.size():
			if barras[i].m != "cable":
				continue
			var est: float = barras[i].est
			if est < -1e-7 and not flojas.has(i):
				flojas[i] = 1
				cambio = true
			elif est > 1e-6 and flojas.has(i):
				flojas.erase(i)
				cambio = true
		if not cambio:
			break
	return r

var _memo := {}

## Matriz de rigidez de marcos planos, factorizada una vez por configuracion
func _armar(flojas := {}) -> Dictionary:
	var idx := {}
	for b in barras:
		for n in [b.a, b.b]:
			if not idx.has(n):
				idx[n] = idx.size()
	var N := idx.size() * 3
	var K := []
	for i in N:
		var f := PackedFloat64Array()
		f.resize(N)
		K.append(f)
	for ib in barras.size():
		if flojas.has(ib):
			continue
		var b: Dictionary = barras[ib]
		var m: Dictionary = MAT[b.m]
		var v: Vector2 = nodos[b.b] - nodos[b.a]
		var L := v.length()
		var c := v.x / L
		var s := v.y / L
		var ea: float = m.E * 1e9 * m.A / L
		var ei: float = m.E * 1e9 * m.I
		var k1 := 12 * ei / pow(L, 3)
		var k2 := 6 * ei / (L * L)
		var k3 := 4 * ei / L
		var k4 := 2 * ei / L
		var q := [idx[b.a] * 3, idx[b.a] * 3 + 1, idx[b.a] * 3 + 2, idx[b.b] * 3, idx[b.b] * 3 + 1, idx[b.b] * 3 + 2]
		var a11 := ea * c * c + k1 * s * s
		var a12 := (ea - k1) * c * s
		var a22 := ea * s * s + k1 * c * c
		var e := [
			[a11, a12, -k2 * s, -a11, -a12, -k2 * s], [a12, a22, k2 * c, -a12, -a22, k2 * c], [-k2 * s, k2 * c, k3, k2 * s, -k2 * c, k4],
			[-a11, -a12, k2 * s, a11, a12, k2 * s], [-a12, -a22, -k2 * c, a12, a22, -k2 * c], [-k2 * s, k2 * c, k4, k2 * s, -k2 * c, k3]]
		for i in 6:
			for j in 6:
				K[q[i]][q[j]] += e[i][j]
	# apoyos: las dos orillas, arriba y abajo
	for n in idx:
		var p: Vector2 = nodos[n]
		if (p.x == 0 or p.x == CLARO) and p.y <= 0:
			K[idx[n] * 3][idx[n] * 3] += 1e13
			K[idx[n] * 3 + 1][idx[n] * 3 + 1] += 1e13
		for i in 3:
			K[idx[n] * 3 + i][idx[n] * 3 + i] += 1.0
	# Cholesky
	for i in N:
		var fi: PackedFloat64Array = K[i]
		for j in i + 1:
			var fj: PackedFloat64Array = K[j] if j < i else fi
			var t := fi[j]
			for k in j:
				t -= fi[k] * fj[k]
			if i == j:
				fi[i] = sqrt(maxf(t, 1e-9))
			else:
				fi[j] = t / fj[j]
		K[i] = fi
	return {"idx": idx, "L": K, "N": N}

func _resuelve(s: Dictionary, x: float, kg: float, flojas := {}) -> Dictionary:
	var N: int = s.N
	var f := PackedFloat64Array()
	f.resize(N)
	var idx: Dictionary = s.idx
	for b in barras:
		var w: float = nodos[b.a].distance_to(nodos[b.b]) * MAT[b.m].w * 9.81 * 0.5
		f[idx[b.a] * 3 + 1] -= w
		f[idx[b.b] * 3 + 1] -= w
	var carga_b = null
	for b in barras:
		if b.fija and x >= nodos[b.a].x and x <= nodos[b.b].x:
			carga_b = b
	if kg > 0 and carga_b:
		var L: float = nodos[carga_b.b].x - nodos[carga_b.a].x
		var a: float = x - nodos[carga_b.a].x
		var bb: float = L - a
		var P := kg * 9.81
		f[idx[carga_b.a] * 3 + 1] -= P * bb * bb * (3 * a + bb) / pow(L, 3)
		f[idx[carga_b.a] * 3 + 2] -= P * a * bb * bb / (L * L)
		f[idx[carga_b.b] * 3 + 1] -= P * a * a * (a + 3 * bb) / pow(L, 3)
		f[idx[carga_b.b] * 3 + 2] += P * a * a * bb / (L * L)
	var K: Array = s.L
	for i in N:
		var t := f[i]
		var r: PackedFloat64Array = K[i]
		for k in i:
			t -= r[k] * f[k]
		f[i] = t / r[i]
	for i in range(N - 1, -1, -1):
		var t := f[i]
		for k in range(i + 1, N):
			t -= K[k][i] * f[k]
		f[i] = t / K[i][i]
	var peor := [null, 0.0, ""]
	for ib in barras.size():
		var b: Dictionary = barras[ib]
		var m: Dictionary = MAT[b.m]
		var v: Vector2 = nodos[b.b] - nodos[b.a]
		var L := v.length()
		var c := v.x / L
		var sn := v.y / L
		var i: int = idx[b.a] * 3
		var j: int = idx[b.b] * 3
		var ua := f[i] * c + f[i + 1] * sn
		var ub := f[j] * c + f[j + 1] * sn
		var va := -f[i] * sn + f[i + 1] * c
		var vb := -f[j] * sn + f[j + 1] * c
		b.est = ub - ua
		if flojas.has(ib):
			b.rn = 0.0
			continue
		var Nn: float = m.E * 1e9 * m.A * (ub - ua) / L
		var ei: float = m.E * 1e9 * m.I
		var Ma := ei / L * (4 * f[i + 2] + 2 * f[j + 2] - 6 * (vb - va) / L)
		var Mb := ei / L * (2 * f[i + 2] + 4 * f[j + 2] - 6 * (vb - va) / L)
		if b == carga_b and kg > 0:
			var a: float = x - nodos[b.a].x
			var bb2 := L - a
			var P := kg * 9.81
			Ma += P * a * bb2 * bb2 / (L * L)
			Mb -= P * a * a * bb2 / (L * L)
			var Mc := P * a * bb2 / L - absf(Ma) * bb2 / L - absf(Mb) * a / L
			Ma = maxf(absf(Ma), absf(Mc))
		if b.m == "cable":
			Ma = 0.0
			Mb = 0.0
		var h: float = sqrt(12.0 * m.I / m.A) * 0.5
		var sig: float = absf(Nn) / m.A + maxf(absf(Ma), absf(Mb)) * h / m.I
		var r: float = sig / (m.S * 1e6)
		var por := "se jaló de más" if Nn > 0 else "se aplastó"
		if maxf(absf(Ma), absf(Mb)) * h / m.I > absf(Nn) / m.A:
			por = "se dobló"
		if Nn < 0:
			if b.m == "cable":
				r = 0.02
			else:
				var pand: float = -Nn / (PI * PI * ei / (L * L))
				if pand > r:
					r = pand
					por = "se pandeó: era larga y la estaban apretando"
		b.rn = r
		if r > peor[1]:
			peor = [b, r, por]
	var dd := {}
	for n in idx:
		dd[n] = Vector2(f[idx[n] * 3], f[idx[n] * 3 + 1])
	return {"peor": peor, "d": dd}

# ------------------------------------------------------------------ prueba

func _probar() -> void:
	if probando:
		return
	desde = -1
	probando = true
	_b_probar.disabled = true
	_b_fin.disabled = true
	Partida.suma("puente.pruebas")
	if Partida.num("puente.cruzo") > 0 and barras.size() != _antes.size():
		Partida.v["puente.detalle"] = 1
	for b in barras:
		b.mx = 0.0
	_antes = barras.duplicate(true)
	caidas = []
	var maxr := 0.0
	var critica = null
	var paso := 0
	mensaje = ""
	for ci in CARGAS.size():
		carga_i = ci
		_memo = {}
		var x := 0.0
		var roto := false
		mensaje = "Cruza: " + CARGAS[ci][1].to_lower()
		while x <= CLARO:
			var r := _estado(x, CARGAS[ci][2])
			def = r.d
			for b in barras:
				b.r = lerpf(b.r, b.rn, 0.5)
				b.mx = maxf(b.get("mx", 0.0), b.rn)
			carga_x = x
			if r.peor[1] > maxr:
				maxr = r.peor[1]
				critica = r.peor
			if r.peor[1] > 1.0:
				var b: Dictionary = r.peor[0]
				caidas.append({"a": nodos[b.a], "b": nodos[b.b], "m": b.m, "t": 0.0})
				barras.erase(b)
				ui.suena("rompe", -5, randf_range(0.9, 1.1))
				mensaje = "Barra de %s: %s." % [MAT[b.m].n.to_lower(), r.peor[2]] if not b.fija else "El piso se quedó sin apoyo y se partió."
				queue_redraw()
				if b.fija:
					roto = true
					break
				await _pausa(0.7)
				_memo = {}
				continue
			if paso % 9 == 0 and r.peor[1] > 0.75:
				ui.suena("cruje", -12 + 8 * (r.peor[1] - 0.75) * 4.0)
			paso += 1
			queue_redraw()
			x += 0.09
			await _pausa(0.02)
		if roto:
			var y0 := 0.0
			for k in 26:
				y0 += 0.012 * k
				def["caida"] = y0
				queue_redraw()
				await _pausa(0.02)
			break
		cruces = ci + 1
		ui.suena("bien", -12, 1.0 + ci * 0.12)
		await _pausa(0.35)
		if ci == CARGAS.size() - 1:
			ui.suena("aplauso", -10)
	var ok := carga_i == CARGAS.size() - 1 and not def.has("caida")
	var rotas := caidas.size()
	resultado = {"ok": ok, "c": costo(), "p": peso(), "max": maxr, "rotas": rotas}
	Partida.v["puente.cruzo"] = 1 if ok else int(Partida.num("puente.cruzo"))
	if ok:
		Partida.v["puente.holgura"] = maxf(0, 100.0 * (1.0 - maxr))
		mensaje = "Cruzaron los tres." if rotas == 0 else "Cruzaron los tres, con %d barra%s menos." % [rotas, "" if rotas == 1 else "s"]
	carga_x = -1.0
	# se restaura el puente para poder cambiarlo en dos segundos
	await _pausa(1.4)
	var r2 := {}
	for b in barras:
		r2[[b.a, b.b]] = b.get("mx", 0.0)
	barras = _antes.duplicate(true)
	for b in barras:
		b.r = r2.get([b.a, b.b], 1.2)
	def = {}
	caidas = []
	probando = false
	_b_probar.disabled = false
	_b_fin.disabled = false
	queue_redraw()

func _pausa(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

# ------------------------------------------------------------------ dibujo

func _process(dt: float) -> void:
	for c in caidas:
		c.t += dt
	queue_redraw()

static func color_r(r: float) -> Color:
	if r < 0.02:
		return Color("b9aa97")
	return Color("6fae7a").lerp(Color("e0b040"), clampf(r / 0.6, 0, 1)) if r < 0.6 else Color("e0b040").lerp(Color("d8402f"), clampf((r - 0.6) / 0.4, 0, 1))

func _p(n: int) -> Vector2:
	var v: Vector2 = def.get(n, Vector2.ZERO) * 9.0
	return px(nodos[n] + v.limit_length(0.7))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("22181540"))
	_medidas()
	# hoja de taller con cuadricula
	var a := px(Vector2(-1.15, 2.75))
	var b := px(Vector2(CLARO + 1.15, -1.95))
	draw_rect(Rect2(a, b - a), Color("e9dfc8"))
	for i in 42:
		var x := -1.0 + i * 0.25
		if x <= CLARO + 1.1:
			draw_line(px(Vector2(x, 2.75)), px(Vector2(x, -1.95)), Color("cbbd9f", 0.55 if i % 4 else 1.0), 1)
	for i in 19:
		var y := -1.75 + i * 0.25
		draw_line(px(Vector2(-1.15, y)), px(Vector2(CLARO + 1.15, y)), Color("cbbd9f", 0.55 if (i + 1) % 4 else 1.0), 1)
	# las dos orillas y el rio
	draw_rect(Rect2(px(Vector2(-1.15, -1.5)), Vector2((CLARO + 2.3) * esc, 0.45 * esc)), Color("7f9fae"))
	for i in 12:
		var x := -1.0 + i * 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.001 + i)
		draw_line(px(Vector2(x, -1.62)), px(Vector2(x + 0.35, -1.62)), Color("a9c0c9"), 2)
	for s in [[-1.15, 0.0], [CLARO, CLARO + 1.15]]:
		draw_rect(Rect2(px(Vector2(s[0], 0)), Vector2((s[1] - s[0]) * esc, 1.95 * esc)), Color("8a5a44"))
		for k in 7:
			draw_line(px(Vector2(s[0], -k * 0.28)), px(Vector2(s[1], -k * 0.28)), Color("6e4535"), 2)
		draw_rect(Rect2(px(Vector2(s[0], 0.06)), Vector2((s[1] - s[0]) * esc, 0.1 * esc)), Color("5f7a4a"))
	# barras
	for x in barras:
		_barra(_p(x.a), _p(x.b), x.m, x.r, x.fija)
	for c in caidas:
		var g := Vector2(0, 420.0 * c.t * c.t)
		var m: Vector2 = (px(c.a) + px(c.b)) * 0.5
		var v: Vector2 = (px(c.b) - px(c.a)) * 0.5
		for s in [-1, 1]:
			var q: Vector2 = m + v * 0.5 * s + g
			var w := v.rotated(s * c.t * 1.8) * 0.48
			draw_line(q - w, q + w, MAT[c.m].col, MAT[c.m].g * 0.8, true)
	# puntos
	var cer := _cerca(raton) if not probando else -1
	for i in nodos.size():
		var p := _p(i) if def.has(i) else px(nodos[i])
		var ap: bool = (nodos[i].x == 0 or nodos[i].x == CLARO) and nodos[i].y <= 0
		draw_circle(p, 9 if i == cer or i == desde else 5.5, Color("7a2231") if i == desde else Color("4a3a30") if not ap else Color("1b1311"), true, -1, true)
		draw_circle(p, 5 if i == cer or i == desde else 2.5, Color("f4ead8"), true, -1, true)
	if desde >= 0 and not probando and not borrar:
		var f := nodos[cer] as Vector2 if cer >= 0 else Vector2((raton.x - org.x) / esc, (org.y - raton.y) / esc)
		var l: float = nodos[desde].distance_to(f)
		draw_dashed_line(px(nodos[desde]), px(f), Color("7a2231") if l <= 2.9 else Color("999999"), 3, 9)
		if cer >= 0 and cer != desde:
			texto(px((nodos[desde] + f) * 0.5) + Vector2(10, -10), "$%d" % int(l * MAT[mat].c), 20, Color("4a1a22"))
	if carga_x >= 0:
		_carga()
	# datos: maximo tres
	var c := costo()
	texto(Vector2(28, 54), "El puente", 36, Interfaz.LATON)
	var xb := px(Vector2(0, 0)).x
	texto(Vector2(xb, 50), "Presupuesto", 20, Interfaz.GRIS)
	draw_rect(Rect2(xb + 110, 35, 260, 16), Color("3a2a24"))
	draw_rect(Rect2(xb + 110, 35, 260.0 * minf(1.0, c / float(PRESUPUESTO)), 16), Interfaz.LATON if c < PRESUPUESTO * 0.92 else Color("d8402f"))
	texto(Vector2(xb + 382, 51), "$%d de $%d" % [c, PRESUPUESTO], 21)
	if mensaje != "":
		texto(Vector2(org.x + CLARO * 0.5 * esc, 88), mensaje, 26, Interfaz.CREMA, true)
	if not resultado.is_empty() and not probando:
		texto(Vector2(xb, size.y - 60), "Costo $%d     Peso %d kg" % [resultado.c, int(resultado.p)], 23)
		texto(Vector2(xb, size.y - 30), "Barra más forzada: %s" % ("se rompió" if resultado.max > 1 else "%d%%" % int(resultado.max * 100)), 23, color_r(resultado.max).lightened(0.15))
	elif not probando:
		texto(Vector2(xb, size.y - 60), MAT[mat].n + ": " + MAT[mat].d + "." if not borrar else "Haz clic en una barra para quitarla.", 22, Interfaz.GRIS)

func _barra(a: Vector2, b: Vector2, m: String, r: float, fija: bool) -> void:
	var g: float = MAT[m].g
	draw_line(a + Vector2(2, 3), b + Vector2(2, 3), Color(0, 0, 0, 0.18), g, true)
	draw_line(a, b, (MAT[m].col as Color).darkened(0.35), g + 2, true)
	draw_line(a, b, MAT[m].col, g, true)
	if r > 0.02:
		draw_line(a, b, color_r(r), maxf(g * 0.5, 2.5), true)

func _carga() -> void:
	# altura del piso deformado bajo la carga
	var i := clampi(int(carga_x / 2.0), 0, 3)
	var pa := _p(nodo(i * 2, 0))
	var pb := _p(nodo(i * 2 + 2, 0))
	var p := pa.lerp(pb, clampf((carga_x - i * 2) / 2.0, 0, 1)) - Vector2(0, 7)
	if def.has("caida"):
		p.y += def.caida * esc
	var c := Color("2b211d")
	var u := esc * 0.01
	var f := carga_x * 7.0
	match CARGAS[carga_i][0]:
		"persona":
			_gente(p, u, f, Color("8c1f2f"))
		"bici":
			for s in [-1, 1]:
				draw_arc(p + Vector2(s * 34, -24) * u, 23 * u, 0, TAU, 28, c, 3, true)
				for k in 4:
					draw_line(p + Vector2(s * 34, -24) * u, p + Vector2(s * 34, -24) * u + Vector2.from_angle(f + k * PI / 2) * 22 * u, Color(c, 0.4), 1, true)
			draw_polyline([p + Vector2(-34, -24) * u, p + Vector2(-10, -58) * u, p + Vector2(22, -58) * u, p + Vector2(0, -24) * u, p + Vector2(-34, -24) * u], Color("8c1f2f"), 4, true)
			draw_line(p + Vector2(34, -24) * u, p + Vector2(20, -72) * u, Color("8c1f2f"), 4, true)
			draw_line(p + Vector2(-12, -70) * u, p + Vector2(2, -108) * u, Color("33415c"), 13 * u, true)
			draw_line(p + Vector2(2, -106) * u, p + Vector2(22, -76) * u, Color("c99a6f"), 6 * u, true)
			draw_line(p + Vector2(-12, -68) * u, p + Vector2(6, -46 + 6 * sin(f)) * u, Color("4a5a78"), 9 * u, true)
			draw_line(p + Vector2(6, -46 + 6 * sin(f)) * u, p + Vector2(8 * cos(f), -24 + 8 * sin(f)) * u, Color("4a5a78"), 8 * u, true)
			draw_rect(Rect2(p + Vector2(-26, -104) * u, Vector2(20, 30) * u), Color("c08a35"))
			draw_circle(p + Vector2(8, -122) * u, 11 * u, Color("c99a6f"), true, -1, true)
		_:
			draw_rect(Rect2(p + Vector2(-52, -78) * u, Vector2(104, 56) * u), Color("7a2231"))
			draw_rect(Rect2(p + Vector2(-56, -84) * u, Vector2(112, 8) * u), Color("d8c7a6"))
			for k in 5:
				draw_rect(Rect2(p + Vector2(-60 + k * 24, -150) * u, Vector2(24, 18) * u), Color("f4ead8") if k % 2 else Color("8c1f2f"))
			for s in [-1, 1]:
				draw_line(p + Vector2(s * 48, -84) * u, p + Vector2(s * 48, -136) * u, c, 3, true)
				draw_circle(p + Vector2(s * 34, -14) * u, 14 * u, c, true, -1, true)
				draw_circle(p + Vector2(s * 34, -14) * u, 5 * u, Color("d0a350"), true, -1, true)
			texto(p + Vector2(0, -42) * u, "SIDRA", int(22 * u) + 1, Color("f4ead8"), true)
			_gente(p + Vector2(-86, 0) * u, u, f, Color("4c5a42"))

func _gente(p: Vector2, u: float, f: float, c: Color) -> void:
	for s in [0.0, PI]:
		var k := p + Vector2(sin(f + s) * 12, -26) * u
		draw_line(p + Vector2(0, -52) * u, k, Color("4a5a78"), 9 * u, true)
		draw_line(k, p + Vector2(sin(f + s) * 20 - 4, -maxf(0, cos(f + s)) * 8) * u, Color("4a5a78"), 8 * u, true)
	draw_line(p + Vector2(0, -52) * u, p + Vector2(2, -92) * u, c, 17 * u, true)
	draw_line(p + Vector2(2, -88) * u, p + Vector2(-sin(f) * 16, -60) * u, c.darkened(0.2), 7 * u, true)
	draw_circle(p + Vector2(4, -110) * u, 11 * u, Color("c99a6f"), true, -1, true)
	draw_arc(p + Vector2(4, -112) * u, 10 * u, PI * 0.9, TAU * 0.98, 12, Color("3a2a20"), 6 * u, true)

# ------------------------------------------------------------------ para las pruebas automaticas

var _plan := []
var _paso_r := 0
func robot(r) -> void:
	var bs: Array = r.botones(self)
	for b in bs:
		if b.text == "Empezar":
			r.clic(b)
			return
	if probando:
		if int(r.t * 2) % 5 == 0:
			r.foto("puente_prueba_%d" % (int(carga_x / 3) + carga_i * 3))
		return
	if _plan.is_empty():
		# diagonales y cordon superior
		var y := -1 if r.cfg[4] == "bueno" else 1
		_plan = [["m", "madera"], [0, 0, 1, y], [1, y, 2, 0], [2, 0, 3, y], [3, y, 4, 0], [4, 0, 5, y], [5, y, 6, 0], [6, 0, 7, y], [7, y, 8, 0], [1, y, 3, y], [3, y, 5, y], [5, y, 7, y], ["probar"], ["fin"]] if barras.size() < 6 else [["probar"], ["fin"]]
	if _paso_r >= _plan.size():
		return
	var q: Array = _plan[_paso_r]
	_paso_r += 1
	if q[0] is String:
		match q[0]:
			"m": r.clic(_bs[q[1]])
			"probar":
				r.foto("puente_listo")
				r.clic(_b_probar)
			"fin":
				print("    puente: ", resultado, " ", mensaje)
				r.foto("puente_fin")
				r.clic(_b_fin)
		return
	desde = -1
	r.clic_en(px(Vector2(q[0], q[1])))
	r.clic_en(px(Vector2(q[2], q[3])))
