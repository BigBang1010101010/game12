extends Node
class_name Armario
## Lo que te pones y lo que encuentras: tiendas y peluqueria en el campus, el armario del
## dormitorio, los objetos escondidos que decoran tu repisa, y la gente que te va conociendo.
## Los datos estan en demo/datos/armario.json. Estado en Partida.v:
##   ropa = {tengo: ["sueter|8c1f2f", ...], puesto: {arriba: [id, color], ...}, pelo, color, barba}
##   hallazgos = [ids], conocidos = {nombre: veces}

const PARTES := {"arriba": "Arriba", "abajo": "Abajo", "completo": "Trajes", "zapatos": "Zapatos", "lentes": "Lentes", "gorro": "Gorros"}
var d: Director
var ui: Interfaz
var _u := {}                    # uso -> que hace
var _objetos := {}
var _panel: Control
var _foco := Vector3.ZERO
var _giro := 0.0
var _arrastra := false
var _saludo_t := 0.0
var _cerca_g = null
var _u_saludo: Dictionary
var vendedores := []

static func datos() -> Dictionary:
	return Datos.de("armario")

static func crear(dir: Director) -> Armario:
	var a := Armario.new()
	a.d = dir
	a.ui = dir.ui
	a.name = "Armario"
	dir.add_child(a)
	return a

# ------------------------------------------------------------------ estado

static func ropa() -> Dictionary:
	if not Partida.v.has("ropa"):
		var g: String = "f" if Partida.v.get("genero", "m") == "f" else "m"
		var b: Dictionary = datos().inicio[g]
		var r := {"tengo": [], "puesto": {}}
		for k in ["arriba", "abajo", "zapatos"]:
			var x: Array = b[k].duplicate()
			if k == "arriba":
				x[1] = Partida.v.get("tinte", x[1])
			r.puesto[k] = x
			r.tengo.append("%s|%s" % [x[0], x[1]])
		for x in b.extra:
			r.tengo.append("%s|%s" % [x[0], x[1]])
		Partida.v.ropa = r
	return Partida.v.ropa

static func dinero() -> float:
	if Partida.v.has("anio"):
		return Economia.dinero(Partida.v.anio)
	if not Partida.v.has("bolsillo"):
		Partida.v.bolsillo = float(datos().bolsillo.get(Partida.v.get("economia", "media"), 110))
	return float(Partida.v.bolsillo)

static func pagar(monto: float, concepto: String) -> bool:
	if dinero() < monto:
		return false
	if Partida.v.has("anio"):
		Economia.mover(Partida.v.anio, int(Partida.v.anio.dia), -monto, concepto)
	else:
		Partida.v.bolsillo = dinero() - monto
	return true

static func hallazgos() -> Array:
	return Partida.v.get("hallazgos", [])

static func le_queda(id: String) -> bool:
	var g: String = "f" if Partida.v.get("genero", "m") == "f" else "m"
	return Persona.prendas()[id].g in ["u", g]

static func quitar_parte(p: Dictionary, k: String) -> void:
	p.erase(k)

static func combinar(p: Dictionary, id: String, color: String) -> Dictionary:
	var r := p.duplicate(true)
	var k: String = Persona.prendas()[id].tipo
	if k == "completo":
		r.erase("arriba")
		r.erase("abajo")
	elif k in ["arriba", "abajo"] and r.has("completo"):
		r.erase("completo")
		var g: String = "f" if Partida.v.get("genero", "m") == "f" else "m"
		for q in ["arriba", "abajo"]:
			if q != k:
				r[q] = datos().inicio[g][q].duplicate()
	r[k] = [id, color]
	return r

## Lo que hay que sumarle a la ficha del jugador
static func ficha() -> Dictionary:
	var r := ropa()
	var f := {"atuendo": r.puesto}
	if r.has("pelo"):
		f.pelo = r.pelo
	if r.has("color"):
		f.pelo_nuevo = r.color
	if r.has("barba"):
		f.barba = r.barba
	f.merge(r.get("retoques", {}), true)
	return f

const LARGOS := [["Completo", 0], ["A los hombros", 1], ["A la barbilla", 2]]
const VOLUMENES := [["Poco", 0], ["Normal", 1], ["Mucho", 2]]
const REFLEJOS := [["Sin reflejos", -1], ["Puntas", 0], ["Mechas suaves", 1], ["Mechas marcadas", 2]]
const TONOS_PUNTAS := ["d9b27a", "b5793c", "8a4a26", "a8342a", "c86a8c", "6a4fa0", "2f6f9e", "2f7d6b", "cfc8bc"]

## Solo tiene caso cortar lo que pasa de los hombros
static func pelo_largo(p: Persona) -> bool:
	return str(p.rostro.get("peinado", "")) in ["lacio", "ondas", "fleco", "melena", "rizos", "medio"]

static func reflejo_de(p: Persona) -> int:
	return -1 if str(p.datos.get("puntas_pelo", "")) == "" else int(p.datos.get("mechas_pelo", 0))

static func reflejo(p: Persona, cual: int) -> Dictionary:
	if cual < 0:
		return {"puntas_pelo": "", "mechas_pelo": 0}
	var c := str(p.datos.get("puntas_pelo", ""))
	return {"puntas_pelo": c if c != "" else TONOS_PUNTAS[0], "mechas_pelo": cual}

## Cambia solo eso y deja lo demas como estaba
static func retoque(p: Persona, que: Dictionary) -> void:
	p.peinar(p.datos.pelo, str(p.datos.get("pelo_nuevo", "")), str(p.datos.get("barba", "")), que)

static func retoques_de(p: Persona) -> Dictionary:
	var f := {}
	for k in ["corte_pelo", "volumen_pelo", "puntas_pelo", "mechas_pelo"]:
		if p.datos.has(k):
			f[k] = p.datos[k]
	return f

# ------------------------------------------------------------------ el campus

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for t in datos().tiendas:
		_puesto(t)
	for h in datos().hallazgos:
		if h.id not in hallazgos() and not UnDia.pedido():
			_escondido(h)
	d._usado.connect(_al_usar)
	_u_saludo = {"n": Vector3(0, -99, 0), "r": 1.9, "t": "Saludar"}
	d.fijos.append(_u_saludo)

func _escondido(h: Dictionary) -> void:
	var n: Node3D = load("res://demo/muebles/%s/%s.gltf" % [h.de, h.de]).instantiate()
	var raiz := Node3D.new()
	raiz.add_child(n)
	d.m.add_child(raiz)
	_escala(n, float(h.m))
	raiz.position = Vector3(h.p[0], maxf(d.m.altura(h.p[0], h.p[1]), 0.05) + 0.02, h.p[1])
	raiz.rotation.y = h.p[0] * 0.7
	# un brillo que respira: se nota de cerca, no de lejos
	var b := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	b.mesh = q
	var mt := StandardMaterial3D.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.82, 0.45, 0.55))
	gr.set_color(1, Color(1, 0.75, 0.3, 0.0))
	g.gradient = gr
	mt.albedo_texture = g
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	b.material_override = mt
	b.position.y = float(h.m) * 0.6
	b.visibility_range_end = 22.0
	raiz.add_child(b)
	var w := raiz.create_tween().set_loops()
	w.tween_property(b, "scale", Vector3.ONE * 1.7, 1.3).set_trans(Tween.TRANS_SINE)
	w.tween_property(b, "scale", Vector3.ONE * 0.9, 1.3).set_trans(Tween.TRANS_SINE)
	var u := {"n": raiz.position, "r": 1.7, "t": "Recoger"}
	d.fijos.append(u)
	_u[u.n] = ["hallazgo", h]
	_objetos[h.id] = [raiz, u]

static func _escala(n: Node3D, medida: float) -> void:
	var bb := AABB()
	var pr := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var q: Node = m
		while q != n:
			t = q.transform * t
			q = q.get_parent()
		var a: AABB = t * m.get_aabb()
		bb = a if pr else bb.merge(a)
		pr = false
	var e := medida / maxf(bb.size.x, bb.size.z)
	n.transform = Transform3D(Basis.from_scale(Vector3.ONE * e), -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z) * e) * n.transform

## Un puesto con toldo, mostrador, perchero con prendas de verdad y su vendedor
func _puesto(t: Dictionary) -> void:
	var o := Obra.new("Tienda_" + t.id, 7)
	var c1 := Color(t.toldo[0])
	var c2 := Color(t.toldo[1])
	var mad := Color("8a6246")
	o.en(Vector3.ZERO)
	o.caja("tablones", Vector3(0, -0.45, 0), Vector3(4.2, 0.5, 3.0), Color("a88a68"), true, 0.8)
	for x in [-1.95, 1.95]:
		for z in [-1.35, 1.35]:
			o.caja("roble", Vector3(x, 0.05, z), Vector3(0.09, 2.45 if z < 0 else 2.75, 0.09), mad)
	# pared de tablas al fondo y repisa
	o.caja("roble", Vector3(0, 0.05, 1.36), Vector3(3.9, 2.5, 0.05), mad.lightened(0.12), true, 0.8)
	for y in [0.5, 1.0, 1.5, 2.0]:
		o.caja("roble", Vector3(0, y, 1.32), Vector3(3.9, 0.02, 0.02), mad.darkened(0.25))
	# toldo de franjas, con faldon
	var incl := Basis(Vector3.RIGHT, -0.11)
	for k in 14:
		var c: Color = c1 if k % 2 == 0 else c2
		o.caja("tela", Vector3(-2.11 + (k + 0.5) * 0.302, 2.62, 0), Vector3(0.302, 0.02, 3.3), c, false, 1.0, incl)
		o.caja("tela", Vector3(-2.11 + (k + 0.5) * 0.302, 2.2, -1.64), Vector3(0.302, 0.26, 0.012), c, false, 1.0)
	# letrero
	o.caja("nogal", Vector3(0, 2.19, -1.68), Vector3(2.7, 0.3, 0.03), Color("2c1c14"))
	o.caja("laton", Vector3(0, 2.175, -1.672), Vector3(2.76, 0.33, 0.02), Color("a97f3c"))
	# mostrador
	o.caja("roble", Vector3(1.05, 0.05, -0.55), Vector3(1.5, 0.92, 0.55), mad, true)
	o.caja("nogal", Vector3(1.05, 0.97, -0.55), Vector3(1.62, 0.05, 0.66), Color("6f4a32"))
	o.pieza("CashRegister_01", Vector3(1.45, 1.02, -0.5), 0.0, 0.34)
	o.pieza("standing_chalkboard_01", Vector3(-2.55, 0, -1.5), 0.25)
	o.pieza("potted_plant_04", Vector3(0.6, 1.02, -0.6))
	o.en(Vector3.ZERO)
	o.foco(Vector3(0, 2.2, -0.2), Color("ffe6c4"), 0.5, 4.5)
	if t.get("peluqueria", false):
		o.pieza("BarberShopChair_01", Vector3(-0.7, 0.05, 0.1), 0.0)
		o.pieza("ornate_mirror_01", Vector3(-0.7, 0.75, 1.27), 0.0, 0.75)
		o.en(Vector3(0.75, 1.15, 1.2))
		o.caja("roble", Vector3(0, 0, 0), Vector3(1.6, 0.03, 0.22), mad)
		for k in 9:
			o.cil("vidrio" if k % 3 == 0 else "liso", Vector3(-0.68 + k * 0.17, 0.03, 0), 0.03, 0.022, 0.12 + 0.05 * (k % 3), [Color(0.5, 0.75, 0.9, 0.5), Color("d9d2c0"), Color("7d2230")][k % 3], 10)
	var n := o.fin()
	d.m.add_child(n)
	var p := Vector3(t.p[0], 0, t.p[1])
	p.y = d.m.altura(p.x, p.z) + 0.05
	var giro := atan2(-(t.hacia[0] - p.x), -(t.hacia[1] - p.z))
	n.position = p
	n.rotation.y = giro
	for k in [[0, 0.03, -1.665, t.nombre, 46, Color("f6ecd8"), 0], [0, 2.52, 0, "", 1, Color.WHITE, 0]]:
		if k[3] == "":
			continue
		var l := Label3D.new()
		l.text = t.nombre
		l.font = ui.serif
		l.font_size = 90
		l.pixel_size = 0.0026
		l.modulate = Color("fff4dc")
		l.outline_modulate = Color(0.1, 0.05, 0.04, 0.9)
		l.outline_size = 22
		l.position = Vector3(0, 2.335, -1.705)
		l.rotation.y = PI
		n.add_child(l)
	var piz := Label3D.new()
	piz.text = t.lema
	piz.font = ui.serif
	piz.font_size = 46
	piz.pixel_size = 0.0019
	piz.width = 230
	piz.autowrap_mode = TextServer.AUTOWRAP_WORD
	piz.modulate = Color("efe9da")
	piz.position = Vector3(-2.55, 0.68, -1.5) + Basis(Vector3.UP, 0.25) * Vector3(0, 0.05, -0.26)
	piz.rotation = Vector3(-0.17, PI + 0.25, 0)
	piz.outline_size = 0
	n.add_child(piz)
	# perchero con las prendas que vende
	if t.has("vende"):
		var tubo := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.014
		cy.bottom_radius = 0.014
		cy.height = 1.9
		tubo.mesh = cy
		tubo.material_override = Obra.mat("metal")
		tubo.rotation.z = PI / 2
		tubo.position = Vector3(-0.85, 1.78, 0.75)
		n.add_child(tubo)
		var cuelga := []
		for v in t.vende:
			if Persona.prendas()[v[0]].tipo in ["arriba", "completo"]:
				for c in v[2].slice(0, 3):
					cuelga.append([v[0], c])
		for i in mini(cuelga.size(), 9 if not UnDia.pedido() else 5):
			var id: String = cuelga[i][0]
			var g: String = Persona.prendas()[id].g
			var x := MeshInstance3D.new()
			x.mesh = Persona._malla_de("ropa_%s_%s" % [id, "m" if g == "u" else g])
			x.material_override = Persona._material_prenda(id, cuelga[i][1])
			# de lado, colgada de los hombros
			x.rotation.y = PI / 2
			x.scale = Vector3(0.62, 0.9, 0.62)
			x.position = Vector3(-1.72 + i * 0.205, 1.74 - 1.44 * 0.9 * (1.0 if g != "f" else 0.95), 0.75)
			x.visibility_range_end = 40.0
			x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(x)
		# zapatos y gorras en la repisa del fondo
		var tabla := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(1.7, 0.03, 0.26)
		tabla.mesh = bx
		tabla.material_override = Obra.mat("metal")
		tabla.position = Vector3(1.05, 1.42, 1.2)
		n.add_child(tabla)
		var k := 0
		for v in t.vende:
			var tp: String = Persona.prendas()[v[0]].tipo
			if tp in ["zapatos", "gorro"] and k < 5 and not UnDia.pedido():
				var g: String = Persona.prendas()[v[0]].g
				var x := MeshInstance3D.new()
				x.mesh = Persona._malla_de("ropa_%s_%s" % [v[0], "m" if g == "u" else g])
				x.material_override = Persona._material_prenda(v[0], v[2][0])
				var bb := x.mesh.get_aabb()
				x.rotation.y = PI
				x.position = Vector3(0.38 + k * 0.33, 1.435 - bb.position.y, 1.2) + Vector3(bb.get_center().x, 0, bb.get_center().z)
				x.visibility_range_end = 25.0
				x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(x)
				k += 1
	# quien atiende
	var rng := RandomNumberGenerator.new()
	rng.seed = String(t.id).hash()
	var q := Gente.uno(t.quien, rng)
	n.add_child(q)
	q.position = Vector3(1.05, 0.05, 0.25)
	q.mirar_a = d.j
	vendedores.append(q)
	var u := {"n": n.to_global(Vector3(-0.2, 0, -1.9)), "r": 2.6, "t": "Entrar a %s" % t.nombre}
	if not UnDia.pedido():   # en la demo de una hora los puestos están de adorno
		d.fijos.append(u)
	_u[u.n] = ["tienda", t, n]
	# nadie camina por encima del puesto
	for i in range(-2, 3):
		for j in range(-2, 3):
			var w := n.to_global(Vector3(i * 1.05, 0, j * 0.8))
			var ce := Vector2i(floori((w.x - Rutas.X0) / Rutas.C), floori((w.z - Rutas.Z0) / Rutas.C))
			if Rutas.malla().is_in_boundsv(ce):
				Rutas.malla().set_point_solid(ce)

func _al_usar(u: Dictionary) -> void:
	if u == _u_saludo:
		await _saludar()
		return
	if not _u.has(u.n):
		return
	var q: Array = _u[u.n]
	match q[0]:
		"tienda":
			await _abrir_tienda(q[1], q[2])
		"hallazgo":
			await _recoger(q[1])

func _recoger(h: Dictionary) -> void:
	var o: Array = _objetos[h.id]
	d.libre(false)
	ui.ocupado = true
	d.j.persona.tocar("Tomar", 0.2)
	d.son.toca("papel", -6)
	await d.espera(0.7)
	o[0].queue_free()
	d.fijos.erase(o[1])
	_u.erase(o[1].n)
	_objetos.erase(h.id)
	var l := hallazgos()
	l.append(h.id)
	Partida.v.hallazgos = l
	if h.has("dinero"):
		if Partida.v.has("anio"):
			Economia.mover(Partida.v.anio, int(Partida.v.anio.dia), float(h.dinero), "un cofre")
		else:
			Partida.v.bolsillo = dinero() + float(h.dinero)
	Partida.guardar()
	d.j.persona.tocar("Quieto", 0.3)
	ui.ocupado = false
	d.libre(true)
	await ui.titular(h.nombre, "%s  (%d de %d, para tu repisa)" % [h.texto, l.size(), datos().hallazgos.size()], 4.2)

## Al continuar una partida: quita del campus lo que ya habias encontrado
func refrescar() -> void:
	for id in hallazgos():
		if _objetos.has(id):
			var o: Array = _objetos[id]
			o[0].queue_free()
			d.fijos.erase(o[1])
			_u.erase(o[1].n)
			_objetos.erase(id)

## Tu dormitorio en el semestre: armario, repisa, cama y escritorio
func mi_cuarto(sem: Node) -> void:
	var vivo: bool = sem.campus != null and sem.campus.activo
	var h: float = sem.campus.hora() if vivo else 20.4
	if vivo:
		sem.campus.entrar()
		sem.campus.haciendo = "descanso"
	await d.entrar("cuarto", clampf(h, 7.0, 23.5), "entra", ["8f8a98", 0.6] if h > 17.5 else ["c9c4b8", 0.75])
	# Theo esta si a esa hora le toca estar; si no, solo su desorden
	var esta: bool = not vivo or Vida.donde(Partida.v.anio, Vida.por_id(Partida.v.anio, "theo"), sem.campus.dia(), int(h)).lugar == "cuarto"
	if esta:
		d.poner_en("theo", "theo_silla", "Sentado")
	await ui.fundido(0.0, 0.8)
	d.libre(true)
	var u_ar := d.uso(d.marca("armario"), 1.5, "Abrir tu armario")
	var u_re := d.uso(d.marca("repisa"), 1.3, "Ver tu repisa")
	var u_ca := d.uso(d.marca("cama"), 1.3, "Dormir (vivir el día)")
	var u_es := d.uso(d.marca("objeto"), 1.4, "Tu agenda")
	var u_de := d.uso(d.marca("tuyo"), 1.2, "Decorar tu lado")
	var u_sa := d.uso(d.marca("entra") + Vector3(0, 0, -0.6), 1.2, "Salir al campus")
	var u_th = d.uso(d.actores.theo, 1.4, "Hablar con Theo") if esta else null
	var u_es2 = d.uso(d.marca("objeto") + Vector3(0.6, 0, 0.6), 1.2, "Estudiar en tu escritorio") if vivo else null
	if not esta and not (sem.get("historia") != null and "cuarto" in sem.historia.lugares_hoy() and not sem.historia.listo({"id": "c1_caja", "hace": ""})):
		ui.nota("Theo no está: %s." % str(Vida.donde(Partida.v.anio, Vida.por_id(Partida.v.anio, "theo"), sem.campus.dia(), int(h)).hace))
	var sigue := ""
	if sem.get("historia") != null:
		await sem.historia.en_cuarto()
	while sigue == "":
		var u = await d._usado
		if sem.get("historia") != null:
			await sem.historia.uso_cuarto(u)
		if u == u_ar:
			await abrir_armario(d.marca("probador"), d.sala.marcas.probador[1])
		elif u == u_de:
			var cambios := await EditorCuarto.abrir(d)
			for x in [[u_ar, "armario"], [u_ca, "cama"], [u_es, "objeto"]]:
				x[0].n = d.marca(x[1])
			if cambios >= 3 and esta:
				ui.nota(MiCuarto.ambiente()[1])
			if sem.get("historia") != null and cambios > 0:
				sem.historia.hecho("deco", cambios)
		elif u == u_re:
			var n := hallazgos().size()
			await ui.titular("Tu repisa", "Todavía está vacía. Hay cosas escondidas por todo el campus." if n == 0 else "%d de %d objetos encontrados." % [n, datos().hallazgos.size()], 3.0)
		elif u_es2 != null and u == u_es2:
			await sem.estudiar_aqui()
			if not sem.v.has("hoy") or sem.v.hoy.fin:
				return
			d.libre(true)
		elif u_th != null and u == u_th and vivo:
			await sem.charla("theo")
			d.libre(true)
		elif u_th != null and u == u_th:
			ui.nota(["“¿Viste mi cinta de aislar? No la muevas si la ves.”", "“Si el cohete se cae, no fui yo.”", "“Compré palomitas. La mitad es tuya.”"][randi() % 3])
		elif u == u_ca:
			if sem.get("historia") == null or await sem.historia.puede_dormir():
				sigue = "dormir"
		elif u == u_es:
			sigue = "agenda"
		elif u == u_sa:
			sigue = "salir"
	d.usos.clear()
	d.quitar()
	if vivo and sigue != "dormir":
		await sem.campus.salir(d.m.punto("puerta_dormitorio", 0.1), d.m.punto("patio"))
	elif not vivo:
		await d.afuera(d.m.punto("puerta_dormitorio", 0.1), d.mirar_hacia(d.m.punto("mira_dormitorio"), d.m.punto("puerta_dormitorio")), 8.4)
		await ui.fundido(0.0, 0.8)
		d.libre(true)
		sem.registrar_usos()
	if sigue == "dormir":
		sem.vivir(1)
	elif sigue == "agenda":
		sem.agenda()

## Desarrollo: VER_ARMARIO=1 toma fotos de cada tienda, del armario y del cuarto
func ver() -> void:
	Partida.nueva()
	Partida.v.nombre = "Eli"
	Partida.v.hallazgos = ["pato", "gnomo", "camara", "elefante", "gato"]
	if OS.get_environment("GENERO") == "f":
		Partida.v.genero = "f"
		Partida.v.cuerpo = "jf0"
	d.vestir_jugador()
	ui.hud(false)
	d.m.poner_hora(10.0)
	await ui.fundido(0.0, 0.0)
	var foto := func(n: String) -> void:
		for i in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/cap_z_%s.jpg" % n, 0.92)
	for q in _u.values():
		if q[0] != "tienda" or (OS.get_environment("VER_ARMARIO") != "1" and not q[1].id in OS.get_environment("VER_ARMARIO")):
			continue
		var n: Node3D = q[2]
		d.j.llevar(n.to_global(Vector3(-1.5, 0.05, -4.6)), n.rotation.y + PI)
		d.j.cam.current = true
		d.cine.fov = 55
		d.cine.look_at_from_position(n.to_global(Vector3(-2.6, 1.75, -5.2)), n.to_global(Vector3(0.1, 1.2, 0)))
		d.cine.current = true
		await foto.call(q[1].id + "_a")
		print(q[1].id, " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " llamadas ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		_abrir_tienda(q[1], n)
		for i in 5: await get_tree().process_frame
		if q[1].get("peluqueria", false):
			probando[0].pelo = "rizado" if Partida.v.genero == "m" else "trenza"
			probando[0].color = "4a2c1a"
			probando[2].call()
		else:
			for v in q[1].vende.slice(0, 1) + q[1].vende.slice(4, 5):
				if le_queda(v[0]):
					probando[0].at = combinar(probando[0].at, v[0], v[2][0])
			probando[1].call()
		probando[3].call()
		await foto.call(q[1].id + "_b")
		_cerrado.emit()
		for i in 5: await get_tree().process_frame
	if "cuarto" in OS.get_environment("VER_ARMARIO") or OS.get_environment("VER_ARMARIO") == "1":
		await d.entrar("cuarto", 17.0, "entra", ["8f8a98", 0.6])
		d.poner_en("theo", "theo_silla", "Sentado")
		await ui.fundido(0.0, 0.0)
		d.cine.fov = 72
		d.cine.look_at_from_position(d.sala.nodo.position + Vector3(-1.6, 1.75, -2.2), d.sala.nodo.position + Vector3(1.3, 0.9, 0.8))
		d.cine.current = true
		await foto.call("cuarto_a")
		d.cine.look_at_from_position(d.sala.nodo.position + Vector3(1.0, 1.7, -2.25), d.sala.nodo.position + Vector3(-1.6, 0.8, 1.0))
		await foto.call("cuarto_c")
		abrir_armario(d.marca("probador"), d.sala.marcas.probador[1])
		for i in 5: await get_tree().process_frame
		await foto.call("cuarto_b")
	get_tree().quit()

## Desarrollo: PRUEBA_ROPA=1 compra en cada tienda, recoge todos los objetos y revisa el suelo
func probar_todo() -> void:
	get_viewport().disable_3d = true
	Engine.time_scale = 6.0
	Partida.nueva()
	Partida.v.nombre = "Eli"
	if OS.get_environment("GENERO") == "f":
		Partida.v.genero = "f"
		Partida.v.cuerpo = "jf0"
	Partida.v.bolsillo = 900.0
	d.vestir_jugador()
	await ui.fundido(0.0, 0.0)
	d.libre(true)
	var mal := []
	var plaza: Vector3 = d.m.punto("plaza")
	for u in _u.keys():
		var q: Array = _u[u]
		if q[0] != "tienda":
			continue
		var ruta := Rutas.camino(plaza, u)
		var fin: float = ruta[-1].distance_to(Vector3(u.x, ruta[-1].y, u.z)) if ruta.size() else 999.0
		if fin > 2.4:
			mal.append("no se llega a %s (%.1f m)" % [q[1].id, fin])
		var plata := dinero()
		var tenia: int = ropa().tengo.size()
		_abrir_tienda(q[1], q[2])
		for i in 4: await get_tree().process_frame
		if q[1].get("peluqueria", false):
			probando[0].pelo = "rizado"
			probando[2].call()
		else:
			for v in q[1].vende:
				if le_queda(v[0]) and not "%s|%s" % [v[0], v[2][-1]] in ropa().tengo:
					probando[0].at = combinar(probando[0].at, v[0], v[2][-1])
					break
			probando[1].call()
		var b: Array = _panel.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("Comprar") or x.text.begins_with("Listo"))
		b[0].pressed.emit()
		for i in 4: await get_tree().process_frame
		print("  ", q[1].id, " ruta ", ruta.size(), " pago ", plata - dinero(), " prendas +", ropa().tengo.size() - tenia, " panel cerrado ", _panel == null, " libre ", d.j.libre)
		if plata == dinero() or _panel != null or not d.j.libre:
			mal.append("compra en " + String(q[1].id))
	for h in datos().hallazgos:
		if not _objetos.has(h.id):
			continue
		var p: Vector3 = _objetos[h.id][0].position
		var ruta := Rutas.camino(plaza, p)
		var fin := Vector2(ruta[-1].x - p.x, ruta[-1].z - p.z).length() if ruta.size() else 999.0
		if fin > 1.9:
			mal.append("objeto %s a %.1f m del camino" % [h.id, fin])
		await _recoger(h)
	print("  hallazgos ", hallazgos().size(), " de ", datos().hallazgos.size(), "  dinero ", dinero())
	# el suelo que se pisa contra el que se ve
	var esp := get_viewport().world_3d.direct_space_state
	var peor := 0.0
	var sin_piso := 0
	for i in 60:
		for k in 40:
			var x := -170.0 + i * 5.0
			var z := -90.0 + k * 5.0
			var r := PhysicsRayQueryParameters3D.create(Vector3(x, 0.9, z), Vector3(x, -3, z))
			var c := esp.intersect_ray(r)
			if c.is_empty():
				sin_piso += 1
			elif c.position.y < 0.85:
				peor = maxf(peor, d.m.altura(x, z) - c.position.y)
	print("  suelo: hundimiento peor ", snappedf(peor, 0.01), " m, puntos sin piso ", sin_piso)
	var antes := JSON.stringify(Partida.v.ropa)
	Partida.guardar()
	Partida.cargar(true)
	if JSON.stringify(Partida.v.get("ropa", {})) != antes:
		mal.append("la ropa no se guardo igual")
	print("PRUEBA ROPA ", "BIEN" if mal.is_empty() else mal)
	get_tree().quit()

# ------------------------------------------------------------------ la gente que te conoce

func _process(dt: float) -> void:
	if not d.listo or d.j == null or not d.gente.visible or d.j.dentro:
		_u_saludo.n = Vector3(0, -99, 0)
		return
	_saludo_t -= dt
	if _saludo_t > 0.0 or not d.j.libre:
		return
	_saludo_t = 0.2
	var mejor = null
	var md := 3.4
	for e in d.gente.lista:
		var dd: float = e.p.global_position.distance_to(d.j.global_position)
		if dd < md:
			md = dd
			mejor = e
	_cerca_g = mejor
	if mejor == null:
		_u_saludo.n = Vector3(0, -99, 0)
		return
	var veces := int(Partida.v.get("conocidos", {}).get(mejor.nombre, 0))
	_u_saludo.n = mejor.p.global_position if md < 2.0 else Vector3(0, -99, 0)
	_u_saludo.t = "Saludar a " + mejor.nombre if veces > 0 else "Saludar"
	# quien ya te conoce te saluda primero
	if veces >= 2 and not mejor.get("saludo_hoy", false) and md < 3.2:
		mejor.saludo_hoy = true
		_globo(mejor, _frase(mejor, veces))
		mejor.p.tocar("Saludar", 0.2)
		mejor.para = 2.6

func _frase(e: Dictionary, veces: int) -> String:
	var g: Dictionary = datos().gente
	var nivel: Array = g.dice[clampi(0 if veces == 0 else 1 if veces < 3 else 2 if veces < 5 else 3, 0, 3)]
	var otra: Array = g.m[randi() % g.m.size()]
	var r := ropa()
	var pr: String = r.puesto.get("arriba", r.puesto.get("completo", ["sueter", ""]))[0]
	return nivel[randi() % nivel.size()].format({"n": e.nombre, "c": e.carrera, "c2": otra[1], "yo": Partida.v.get("nombre", "tú"), "ropa": "tu " + String(Persona.prendas()[pr].nombre).to_lower()})

func _saludar() -> void:
	var e = _cerca_g
	if e == null:
		return
	var con: Dictionary = Partida.v.get("conocidos", {})
	var veces := int(con.get(e.nombre, 0))
	con[e.nombre] = veces + 1
	Partida.v.conocidos = con
	e.saludo_hoy = true
	e.para = 3.4
	var dir: Vector3 = d.j.global_position - e.p.global_position
	e.p.rotation.y = atan2(-dir.x, -dir.z)
	e.p.tocar("Saludar", 0.2)
	e.p.gesto = "sonrisa"
	d.j.cuerpo.rotation.y = atan2(dir.x, dir.z)
	_globo(e, _frase(e, veces))
	if veces == 0:
		ui.nota("Conociste a %s (%s)." % [e.nombre, e.carrera])
	if Partida.v.has("anio"):
		Datos.suma(Partida.v.anio, "social.red", 0.2, 0.0, 100.0)

func _globo(e: Dictionary, t: String) -> void:
	if ui.globo.is_valid():
		ui.globo.call(e.p, t)
		return
	var l := Label3D.new()
	l.text = t
	l.font = ui.serif
	l.font_size = 44
	l.pixel_size = 0.0022
	l.width = 620
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 14
	l.outline_modulate = Color(0.08, 0.05, 0.04, 0.9)
	l.modulate = Color("fff3dd")
	l.position = Vector3(0, 2.1, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	e.p.add_child(l)
	d.son.toca("toque", -14)
	var w := l.create_tween()
	w.tween_interval(3.2)
	w.tween_property(l, "modulate:a", 0.0, 0.5)
	w.tween_callback(l.queue_free)

# ------------------------------------------------------------------ probador: tienda, peluqueria y armario

func _abrir_tienda(t: Dictionary, n: Node3D) -> void:
	var antes := d.j.global_position
	d.j.global_position = n.to_global(Vector3(-0.75, 0.08, -0.35))
	d.j.cuerpo.rotation.y = n.rotation.y
	_frase_v = "“%s”" % t.dice
	await _probador(t, n.rotation.y)
	d.j.global_position = antes

## El armario de tu cuarto: todo lo que tienes
func abrir_armario(p: Vector3, giro: float) -> void:
	d.j.global_position = p
	d.j.cuerpo.rotation.y = giro
	await _probador({}, giro)

const TINTE := 4
const TINTES := ["8c1f2f", "c8503c", "d9a441", "e8e2d2", "9aa56a", "3f7d4e", "2f8f8a", "3f5f8a", "24344d", "6a4c93", "c77a9a", "6b4a34", "8d9094", "23262e"]

signal _cerrado
var _frase_v := ""
func _probador(t: Dictionary, giro: float) -> void:
	var como := str(d.j.persona.atuendo) + str(d.j.persona.datos.get("pelo", "")) + str(d.j.persona.datos.get("color_pelo", ""))
	await _probador_abre(t, giro)
	if como != str(d.j.persona.atuendo) + str(d.j.persona.datos.get("pelo", "")) + str(d.j.persona.datos.get("color_pelo", "")):
		var sem = d.get_node_or_null("Semestre")
		if sem and sem.historia:
			sem.historia.hecho("ropa")

func _probador_abre(t: Dictionary, giro: float) -> void:
	d.libre(false)
	ui.ocupado = true
	d.j.fijo = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	d.j.persona.tocar("Quieto", 0.2)
	_giro = giro
	var r := ropa()
	var prueba := {"at": r.puesto.duplicate(true), "pelo": r.get("pelo", d.j.persona.datos.pelo), "color": r.get("color", d.j.persona.datos.get("pelo_nuevo", "")), "barba": r.get("barba", d.j.persona.datos.get("barba", ""))}
	var peluqueria: bool = t.get("peluqueria", false)
	# camara de frente, con el cuerpo a la izquierda del cuadro
	var frente := Vector3(0, 0, -1).rotated(Vector3.UP, giro)
	var lado := frente.cross(Vector3.UP)
	var ce := d.j.global_position + Vector3(0, 1.58 if peluqueria else 0.98, 0)
	var dist := 1.15 if peluqueria else 3.0
	d.cine.fov = 38
	var corre := lado * dist * (-0.30)
	d.cine.look_at_from_position(ce + frente * dist + Vector3(0, 0.12, 0) + corre, ce + corre)
	d.cine.current = true
	var luz := OmniLight3D.new()
	luz.light_color = Color("fff6ea")
	luz.light_energy = 0.45 if not d.j.dentro else 0.25
	luz.omni_range = 5.0
	d.add_child(luz)
	luz.global_position = ce + frente * 2.0 + Vector3(0, 0.9, 0) - lado * 0.9
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Interfaz.caja(Color("1b1311ee"), 14, Interfaz.LATON, 1, 20))
	ui.raiz.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	var orilla := Graficos.orillas(get_viewport()).y
	_panel.offset_left = -560 - orilla
	_panel.offset_top = 24
	_panel.offset_right = -24 - orilla
	_panel.offset_bottom = -24
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_panel.add_child(vb)
	var cab := ui.etiqueta(t.get("nombre", "Tu armario"), 32)
	vb.add_child(cab)
	var plata := ui.etiqueta("", 17, Interfaz.LATON)
	vb.add_child(plata)
	if _frase_v != "" and not t.is_empty():
		var fr := ui.etiqueta(_frase_v, 17, Interfaz.GRIS)
		fr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(fr)
	var fichas := HFlowContainer.new()
	fichas.add_theme_constant_override("h_separation", 6)
	fichas.add_theme_constant_override("v_separation", 6)
	vb.add_child(fichas)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 7)
	sc.add_child(lista)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 8)
	vb.add_child(pie)
	var girar := ui.etiqueta("Arrastra a tu personaje para girarlo", 15, Interfaz.GRIS)
	ui.raiz.add_child(girar)
	girar.position = Vector2(60, ui.raiz.size.y - 52)
	# que se ofrece aqui: [id, color, precio (0 = ya es tuyo)]
	var cosas := {}
	var suyas := func(id: String, c: String) -> bool: return "%s|%s" % [id, c] in r.tengo
	if t.is_empty():
		for k in r.tengo:
			var p: PackedStringArray = String(k).split("|")
			var tp: String = Persona.prendas()[p[0]].tipo
			if not cosas.has(tp):
				cosas[tp] = []
			cosas[tp].append([p[0], 0, [p[1]]])
	elif not peluqueria:
		for v in t.vende:
			if le_queda(v[0]):
				var tp: String = Persona.prendas()[v[0]].tipo
				if not cosas.has(tp):
					cosas[tp] = []
				cosas[tp].append(v)
	var est := {"parte": ""}
	var viste := func() -> void: d.j.persona.ponerse(prueba.at.duplicate(true))
	var peina := func() -> void: d.j.persona.peinar(prueba.pelo, prueba.color, prueba.barba)
	var pinta: Callable
	var swatch := func(c: String, puesto: bool, f: Callable) -> Button:
		var b := ui.boton("", f, 14)
		b.custom_minimum_size = Vector2(50, 40)
		var base := Color(c) if c != "" else Color("6b5138")
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Interfaz.caja(base.lightened(0.1 if e == "hover" else 0.0), 8, Interfaz.CREMA if puesto else Color("5a4632"), 3 if puesto else 1, 6))
		return b
	pinta = func() -> void:
		plata.text = "Tienes $%d" % int(dinero()) if not t.is_empty() else "%d prendas   ·   $%d" % [r.tengo.size(), int(dinero())]
		for x in fichas.get_children() + lista.get_children():
			x.queue_free()
		if peluqueria:
			var g: String = "f" if Partida.v.get("genero", "m") == "f" else "m"
			lista.add_child(ui.etiqueta("Peinado", 19, Interfaz.LATON))
			var fl := HFlowContainer.new()
			for p in datos().peinados[g]:
				var b := ui.boton(p[1], func():
					prueba.pelo = p[0]
					peina.call()
					pinta.call(), 17)
				if prueba.pelo == p[0]:
					b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.CREMA, 2, 18))
				fl.add_child(b)
			lista.add_child(fl)
			lista.add_child(ui.etiqueta("Color", 19, Interfaz.LATON))
			var fc := HFlowContainer.new()
			for c in datos().colores_pelo:
				var b: Button = swatch.call(c[0], prueba.color == c[0], func():
					prueba.color = c[0]
					peina.call()
					pinta.call())
				b.tooltip_text = c[1]
				fc.add_child(b)
			lista.add_child(fc)
			var q: Persona = d.j.persona
			var grupo := func(titulo: String, op: Array, como: Callable, al: Callable) -> void:
				lista.add_child(ui.etiqueta(titulo, 19, Interfaz.LATON))
				var w := HFlowContainer.new()
				for o in op:
					var b := ui.boton(o[0], func():
						al.call(o[1])
						pinta.call(), 17)
					if como.call() == o[1]:
						b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.CREMA, 2, 18))
					w.add_child(b)
				lista.add_child(w)
			if pelo_largo(q):
				grupo.call("Largo", LARGOS, func(): return int(q.datos.get("corte_pelo", 0)), func(x): retoque(q, {"corte_pelo": x}))
			grupo.call("Volumen", VOLUMENES, func(): return int(q.datos.get("volumen_pelo", 1)), func(x): retoque(q, {"volumen_pelo": x}))
			grupo.call("Reflejos", REFLEJOS, func(): return reflejo_de(q), func(x): retoque(q, reflejo(q, x)))
			if reflejo_de(q) >= 0:
				var fr := HFlowContainer.new()
				for c in TONOS_PUNTAS:
					fr.add_child(swatch.call(c, str(q.datos.get("puntas_pelo", "")) == c, func():
						retoque(q, {"puntas_pelo": c})
						pinta.call()))
				lista.add_child(fr)
			if g == "m":
				lista.add_child(ui.etiqueta("Barba", 19, Interfaz.LATON))
				var fb := HFlowContainer.new()
				for p in datos().barbas:
					var b := ui.boton(p[1], func():
						prueba.barba = p[0]
						peina.call()
						pinta.call(), 17)
					if prueba.barba == p[0]:
						b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.CREMA, 2, 18))
					fb.add_child(b)
				lista.add_child(fb)
			return
		var claves := PARTES.keys().filter(func(k): return cosas.has(k))
		if est.parte == "" and not claves.is_empty():
			est.parte = claves[0]
		for k in claves:
			var b := ui.boton(PARTES[k], func():
				est.parte = k
				pinta.call(), 17)
			if k == est.parte:
				b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.CREMA, 2, 18))
			fichas.add_child(b)
		for v in cosas.get(est.parte, []):
			var id: String = v[0]
			var ca := PanelContainer.new()
			var on: bool = prueba.at.has(est.parte) and prueba.at[est.parte][0] == id and (not t.is_empty() or prueba.at[est.parte][1] == v[2][0])
			ca.add_theme_stylebox_override("panel", Interfaz.caja(Color("3a2620") if on else Color("261a17"), 9, Interfaz.LATON if on else Color("4a3a2c"), 1, 12))
			var fila := HBoxContainer.new()
			fila.add_theme_constant_override("separation", 8)
			ca.add_child(fila)
			var tx := VBoxContainer.new()
			tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tx.add_child(ui.etiqueta(Persona.prendas()[id].nombre, 19))
			if v[1] > 0:
				tx.add_child(ui.etiqueta("$%d" % int(v[1]), 15, Interfaz.LATON))
			fila.add_child(tx)
			for c in v[2]:
				var sel: bool = prueba.at.has(est.parte) and prueba.at[est.parte] == [id, c]
				fila.add_child(swatch.call(c, sel, func():
					prueba.at = combinar(prueba.at, id, c)
					viste.call()
					pinta.call()))
			lista.add_child(ca)
		if t.is_empty() and prueba.at.has(est.parte) and str(prueba.at[est.parte][1]) != "":
			# la prenda que traes puesta, del color que quieras
			var id: String = prueba.at[est.parte][0]
			lista.add_child(ui.etiqueta("Teñir: %s   ·   $%d" % [Persona.prendas()[id].nombre, TINTE], 17, Interfaz.LATON))
			var ft := HFlowContainer.new()
			for c in TINTES:
				var b: Button = swatch.call(c, prueba.at[est.parte][1] == c, func():
					prueba.at = combinar(prueba.at, id, c)
					viste.call()
					pinta.call())
				b.custom_minimum_size = Vector2(44, 36)
				ft.add_child(b)
			lista.add_child(ft)
		if t.is_empty():
			var fo := Historia.formal(prueba.at)
			lista.add_child(ui.etiqueta("Se lee: " + ("para sentarte frente a alguien importante" if fo > 0.75 else "arreglado sin exagerar" if fo > 0.45 else "cómodo, de todos los días" if fo > 0.2 else "domingo sin planes"), 17, Color("d9c9a0")))
			var fc := HFlowContainer.new()
			var cj: Array = r.get("conjuntos", [null, null, null])
			for i in 3:
				var hay: bool = cj[i] != null
				fc.add_child(ui.boton("Ponerte el %d" % (i + 1) if hay else "Guardar como %d" % (i + 1), func():
					if hay:
						prueba.at = (cj[i] as Dictionary).duplicate(true)
						viste.call()
					else:
						cj[i] = prueba.at.duplicate(true)
						r.conjuntos = cj
						d.son.toca("bien", -14)
					pinta.call(), 15))
			if cj.any(func(q): return q != null):
				fc.add_child(ui.boton("Borrar conjuntos", func():
					r.conjuntos = [null, null, null]
					pinta.call(), 15))
			lista.add_child(fc)
		if est.parte in ["lentes", "gorro"] and prueba.at.has(est.parte):
			lista.add_child(ui.boton("Quitar", func():
				prueba.at.erase(est.parte)
				viste.call()
				pinta.call(), 17))
	pinta.call()
	# pie: comprar lo que no es tuyo y salir
	var pend := func() -> Array:
		var l := []
		var tot := 0.0
		if peluqueria:
			if prueba.pelo != d.j.persona.get_meta("pelo0") or prueba.color != d.j.persona.get_meta("color0") or prueba.barba != d.j.persona.get_meta("barba0") or str(retoques_de(d.j.persona)) != str(d.j.persona.get_meta("retoques0")):
				l.append("corte")
				tot = float(t.precio)
			return [l, tot]
		for k in prueba.at:
			var x: Array = prueba.at[k]
			if not suyas.call(x[0], x[1]):
				if t.is_empty():
					l.append(x)
					tot += TINTE
				for v in t.get("vende", []):
					if v[0] == x[0]:
						l.append(x)
						tot += float(v[1])
		return [l, tot]
	d.j.persona.set_meta("pelo0", prueba.pelo)
	d.j.persona.set_meta("color0", prueba.color)
	d.j.persona.set_meta("barba0", prueba.barba)
	d.j.persona.set_meta("retoques0", retoques_de(d.j.persona))
	var hecho := {"si": false}
	var comprar := ui.boton("Comprar", func():
		var x: Array = pend.call()
		if x[0].is_empty():
			hecho.si = true
			_cerrado.emit()
			return
		if not pagar(x[1], "ropa" if not peluqueria else "peluquería"):
			ui.nota("No te alcanza: cuesta $%d y tienes $%d." % [int(x[1]), int(dinero())])
			return
		d.son.toca("papel", -4)
		if not peluqueria:
			for y in x[0]:
				r.tengo.append("%s|%s" % [y[0], y[1]])
		hecho.si = true
		_cerrado.emit(), 21)
	comprar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(comprar)
	pie.add_child(ui.boton("Salir", func(): _cerrado.emit(), 21))
	var reloj := Timer.new()
	reloj.wait_time = 0.15
	reloj.autostart = true
	_panel.add_child(reloj)
	reloj.timeout.connect(func():
		var x: Array = pend.call()
		comprar.text = "Listo, me lo llevo puesto" if x[0].is_empty() else "Comprar y ponérmelo  ·  $%d" % int(x[1]))
	if OS.has_environment("AUTO"):
		get_tree().create_timer(1.2).timeout.connect(func(): _cerrado.emit())
	probando = [prueba, viste, peina, pinta, est]
	await _cerrado
	probando = []
	if hecho.si:
		if peluqueria:
			r.pelo = prueba.pelo
			r.color = prueba.color
			r.barba = prueba.barba
			r.retoques = retoques_de(d.j.persona)
		else:
			r.puesto = prueba.at
	Partida.v.ropa = r
	Partida.guardar()
	d.j.persona.ponerse(r.puesto.duplicate(true))
	d.j.persona.peinar(r.get("pelo", d.j.persona.get_meta("pelo0")), r.get("color", d.j.persona.get_meta("color0")), r.get("barba", d.j.persona.get_meta("barba0")), {"corte_pelo": 0, "volumen_pelo": 1, "puntas_pelo": "", "mechas_pelo": 0}.merged(r.get("retoques", d.j.persona.get_meta("retoques0")), true))
	luz.queue_free()
	girar.queue_free()
	_panel.queue_free()
	_panel = null
	ui.ocupado = false
	d.j.fijo = false
	d.libre(true)

var probando := []

func _input(ev: InputEvent) -> void:
	if _panel == null:
		return
	# girar al personaje arrastrando del lado izquierdo
	var ancho := get_viewport().get_visible_rect().size.x - 570.0
	if ev is InputEventMouseButton or ev is InputEventScreenTouch:
		_arrastra = ev.pressed and ev.position.x < ancho
	elif (ev is InputEventScreenDrag or (ev is InputEventMouseMotion and not Tactil.activo)) and _arrastra:
		d.j.cuerpo.rotation.y += ev.relative.x * 0.01
