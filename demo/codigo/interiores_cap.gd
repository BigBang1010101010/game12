extends RefCounted
class_name InterioresCap
## Los cuartos nuevos de la historia: el salon del club y la Casa de la Tarde. Tambien la fiesta del pasillo.

## Salon de madera con chimenea, mesa larga y pantalla. fiesta: sin mesa y con luces de color.
static func salon(m: Mundo, fiesta := false) -> Dictionary:
	var o := Obra.new("Salon", 91)
	var w := 11.0
	var d := 8.4
	var h := 3.6
	o.piso(w, d, "piso", Color("9a6d49"))
	o.techo(w, d, h, "yeso", Color("ece3d2"))
	o.cuarto(w, d, h, [], [], [], [[1.4, 3.0, 0.9, 2.9, "ventana", 1], [5.4, 7.0, 0.9, 2.9, "ventana", 1]], "yeso", Color("8fa399") if not fiesta else Color("7d6a86"), 1.35, Color("7c553b"))
	o.puerta(Vector3(3.6, 0, d / 2 - 0.06), PI, 1.1, 2.3)
	# chimenea al fondo
	o.en(Vector3(0, 0, -d / 2 + 0.26))
	o.caja("piedra" if false else "yeso", Vector3(0, 0, 0), Vector3(2.5, h, 0.42), Color("d6c9b1"), true, 0.5)
	o.caja("ladrillo", Vector3(0, 0.06, 0.16), Vector3(1.5, 1.05, 0.14), Color("7a4a3a"), false, 1.0)
	o.caja("liso", Vector3(0, 0.08, 0.2), Vector3(1.05, 0.8, 0.12), Color("17110e"))
	for k in 5:
		o.caja("luz", Vector3(-0.3 + k * 0.15, 0.14, 0.262), Vector3(0.07, 0.16 + 0.12 * ((k * 3) % 4) / 3.0, 0.01), Color("ff9a3c"))
	for k in 3:
		o.cil("roble", Vector3(-0.38, 0.12 + 0.05 * (k % 2), 0.28 + k * 0.05), 0.05, 0.05, 0.76, Color("4a2f1f"), 10, Basis(Vector3.FORWARD, PI / 2) * Basis(Vector3.UP, 0.0) * Basis.IDENTITY if false else Basis(Vector3.FORWARD, -PI / 2))
	o.caja("nogal", Vector3(0, 1.22, 0.14), Vector3(2.7, 0.09, 0.62), Color("5e3d27"))
	o.foco(Vector3(0, 0.5, 0.75), Color("ff9d52"), 0.8, 3.6)
	o.en(Vector3.ZERO)
	o.cuadro(Vector3(0, 1.75, -d / 2 + 0.5), 0, 1.1, 0.8, 0)
	o.pieza("mantel_clock_01", Vector3(0.75, 1.31, -d / 2 + 0.42), PI, 0.3)
	for s in [-1, 1]:
		o.librero(Vector3(s * 2.35, 0, -d / 2 + 0.2), 0, 1.7, 2.5, Color("5e3d27"))
		o.pieza("ArmChair_01", Vector3(s * 1.7, 0.0, -2.15), s * 0.9 + PI, 0.85, true)
	o.pieza("sofa_02", Vector3(-4.7, 0, 1.4), -PI / 2 + PI, 1.9, true)
	o.pieza("CoffeeTable_01", Vector3(-3.55, 0, 1.4), PI / 2, 1.1, true)
	o.pieza("potted_plant_02", Vector3(4.8, 0, -3.5), 0.4, 0.75)
	o.pieza("vintage_grandfather_clock_01", Vector3(5.15, 0, -1.4), -PI / 2 + PI, 0.6, true)
	for k in 4:
		o.cuadro(Vector3(5.42, 1.65, 0.1 + k * 0.85), -PI / 2, 0.42, 0.52, 1)
	var asientos := []
	var frente := []
	if not fiesta:
		o.alfombra(Vector3(0.4, 0, 0.7), 5.4, 3.4, Color("5b1f26"))
		o.mesa(Vector3(0.4, 0, 0.7), 0, 3.8, 1.25, 0.76, Color("6b452e"))
		for k in 4:
			for s in [-1, 1]:
				var p := Vector3(-1.05 + k * 0.97, 0, 0.7 + s * 0.98)
				o.silla(p, 0.0 if s > 0 else PI, Color("4a3020"), Color("5b1f26"))
				asientos.append([p + Vector3(0, 0.05, 0), 0.0 if s > 0 else PI])
		for k in 3:
			o.lampara_techo(Vector3(-0.9 + k * 1.3, h - 0.75, 0.7), 0.2, 0.72, 0.9 if k == 1 else 0.35, 7.0)
			o.en(Vector3(-0.7 + k * 1.1, 0.76, 0.6))
			o.caja("liso", Vector3.ZERO, Vector3(0.22, 0.01, 0.3), Color("f4efe2"))
			o.cil("vidrio", Vector3(0.25, 0, 0.1), 0.035, 0.04, 0.12, Color(0.8, 0.92, 1, 0.35), 12)
	else:
		var i := 0
		for c in ["ff5a7a", "5aa8ff", "ffd25a", "9a6bff"]:
			o.en(Vector3([-3.6, 3.6, -1.4, 1.8][i], h - 0.35, [-2.4, -1.6, 2.4, 2.9][i]))
			o.cil("liso", Vector3(0, 0, 0), 0.09, 0.12, 0.2, Color("1b1b1d"), 14)
			o.cil("luz", Vector3(0, -0.01, 0), 0.085, 0.085, 0.012, Color(c), 14)
			o.foco(Vector3(0, -0.4, 0), Color(c), 2.9, 7.0)
			i += 1
		# dos lamparas calidas para que las caras se vean con su color
		o.lampara_mesa(Vector3(-4.6, 0.42, -2.9), 0.0)
		o.foco(Vector3(-3.9, 1.7, -2.2), Color("ffd3a0"), 1.5, 6.5)
		o.foco(Vector3(1.2, 2.3, 0.6), Color("ffdcb4"), 1.25, 7.5)
		# mesa de bocadillos y bocina
		o.mesa(Vector3(3.9, 0, 2.6), PI / 2, 1.8, 0.7, 0.78, Color("8a6246"))
		for k in 10:
			o.en(Vector3(3.75 + 0.14 * (k % 3), 0.78, 1.95 + k * 0.13))
			o.cil("liso", Vector3.ZERO, 0.03, 0.038, 0.1, [Color("b3202e"), Color("f1ead8"), Color("2f6d7a")][k % 3], 12)
		o.pieza("boombox", Vector3(-3.55, 0.36, 1.4), PI / 2, 0.6)
		for k in 26:
			var u := k / 25.0
			o.en(Vector3(lerpf(-5.2, 5.2, u), h - 0.28 - absf(sin(u * PI * 5.0)) * 0.22, 0.4 + sin(u * 9.0) * 0.3))
			o.cil("luz", Vector3.ZERO, 0.022, 0.028, 0.05, [Color("ffd9a0"), Color("ff9ab0"), Color("a0d8ff")][k % 3], 8)
	var nodo := o.fin()
	var pant := Label3D.new()
	if not fiesta:
		var q := MeshInstance3D.new()
		var pl := BoxMesh.new()
		pl.size = Vector3(0.05, 1.5, 2.5)
		q.mesh = pl
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("f2f0ea")
		mt.emission_enabled = true
		mt.emission = Color("dfe6ea")
		mt.emission_energy_multiplier = 0.35
		q.material_override = mt
		q.position = Vector3(5.3, 1.95, 1.0)
		nodo.add_child(q)
		# la pantalla estorba de verdad: la camara de las platicas no se puede meter atras de ella
		var cu := StaticBody3D.new()
		var fo := CollisionShape3D.new()
		var bo := BoxShape3D.new()
		bo.size = Vector3(0.5, 1.6, 2.6)
		fo.shape = bo
		fo.position = Vector3(0.24, 0, 0)
		cu.add_child(fo)
		q.add_child(cu)
		pant.font = load("res://demo/fuentes/GoudyBookletter1911.otf")
		pant.font_size = 80
		pant.pixel_size = 0.0026
		pant.width = 860
		pant.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pant.modulate = Color("2a211c")
		pant.outline_size = 0
		pant.rotation.y = -PI / 2
		pant.position = Vector3(5.262, 1.95, 1.0)
		nodo.add_child(pant)
	return {"nodo": nodo, "asientos": asientos, "pantalla": pant, "marcas": {"entra": [Vector3(3.5, 0.05, 1.9), 0.7], "sale": [Vector3(3.6, 0.05, 3.5), PI], "frente": [Vector3(4.4, 0.05, 1.6), PI / 2], "chimenea": [Vector3(0.9, 0.05, -2.7), PI], "centro": [Vector3(0.3, 0.05, 0.3), 0.0], "ventana": [Vector3(-4.7, 0.05, -1.6), -PI / 2 + PI], "sofa": [Vector3(-3.0, 0.05, 2.6), 0.6], "mesa": [Vector3(3.0, 0.05, 2.0), -PI / 2 + PI]}}

static func fiesta(m: Mundo) -> Dictionary:
	return salon(m, true)

## La Casa de la Tarde: una bodega chica pintada a mano, con mesas, sopa y una pared llena de nombres.
static func centro(m: Mundo) -> Dictionary:
	var o := Obra.new("Centro", 93)
	var w := 11.0
	var d := 8.6
	var h := 3.3
	o.piso(w, d, "losa", Color("b9a88e"), 0.5)
	o.techo(w, d, h, "yeso", Color("efe9dd"))
	o.cuarto(w, d, h, [], [], [], [[1.2, 3.2, 1.1, 2.6, "ventana", 0], [5.2, 7.2, 1.1, 2.6, "ventana", 0]], "yeso", Color("e3b65b"), 1.15, Color("2f6d6a"))
	o.puerta(Vector3(3.8, 0, d / 2 - 0.06), PI, 1.1, 2.2, Color("b0533c"))
	var asientos := []
	var cs := [Color("b0533c"), Color("2f6d7a"), Color("d9a441"), Color("5f7d4a")]
	for i in 4:
		var c := Vector3([-2.6, 0.7, -2.6, 0.7][i], 0, [-1.2, -1.2, 1.9, 1.9][i])
		o.en(c)
		o.cil("roble", Vector3(0, 0.70, 0), 0.68, 0.68, 0.045, Color("c9a77e"), 28)
		o.cil("metal", Vector3(0, 0, 0), 0.05, 0.05, 0.70, Color("4a4a4e"), 12)
		o.cil("metal", Vector3(0, 0, 0), 0.30, 0.10, 0.05, Color("4a4a4e"), 16)
		for k in 4:
			var a := PI / 4 + k * PI / 2
			var p := c + Vector3(sin(a), 0, cos(a)) * 0.98
			o.silla(p, a, cs[(k + i) % 4], cs[(k + i + 1) % 4])
			asientos.append([p + Vector3(0, 0.05, 0), a])
		o.en(c + Vector3(0, 0.745, 0))
		for k in 5:
			o.caja("liso", Vector3(cos(k * 1.3) * 0.36, 0, sin(k * 1.3) * 0.36), Vector3(0.2, 0.008, 0.27), [Color("f6f1e4"), Color("dfe9ea"), Color("f3e2b8")][k % 3], false, 0.8, Basis(Vector3.UP, k * 1.1))
	# pizarron, libros, sillon vencido, cocina y olla
	o.en(Vector3(-1.0, 0, -d / 2 + 0.06))
	o.caja("roble", Vector3(0, 0.95, 0), Vector3(3.3, 1.5, 0.05), Color("8a6246"))
	o.caja("liso", Vector3(0, 1.0, 0.01), Vector3(3.15, 1.38, 0.05), Color("27392f"))
	o.librero(Vector3(3.4, 0, -d / 2 + 0.2), 0, 1.8, 1.7, Color("8a6246"))
	o.pieza("sofa_03", Vector3(-4.9, 0, 0.3), PI / 2 + PI, 2.2, true, Color("8f9f92"))
	o.en(Vector3(4.85, 0, -1.0), -PI / 2)
	o.caja("roble", Vector3.ZERO, Vector3(2.6, 0.9, 0.62), Color("e9dfcb"), true)
	o.caja("nogal", Vector3(0, 0.9, 0), Vector3(2.7, 0.05, 0.68), Color("6f4a32"))
	o.cil("metal", Vector3(-0.5, 0.95, 0), 0.19, 0.19, 0.28, Color("8d9094"), 22)
	o.cil("metal", Vector3(-0.5, 1.23, 0), 0.20, 0.03, 0.05, Color("a9acb0"), 22)
	for k in 6:
		o.cil("liso", Vector3(0.1 + (k % 3) * 0.17, 0.95, -0.12 + (k / 3) * 0.2), 0.05, 0.075, 0.06, cs[k % 4], 16)
	o.en(Vector3(-4.3, 0, 3.5))
	for k in 3:
		o.cil("liso", Vector3(k * 0.28, 0.0, 0), 0.02, 0.02, 0.001, Color("444444"), 6)
	# banderines de papel de lado a lado y fotos en la pared
	for k in 28:
		var u := k / 27.0
		o.en(Vector3(lerpf(-5.2, 5.2, u), h - 0.35 - sin(u * PI) * 0.35, 0.3))
		o.caja("liso", Vector3(0, -0.2, 0), Vector3(0.24, 0.2, 0.004), cs[k % 4].lightened(0.45), false, 0.8, Basis(Vector3.BACK, sin(k * 2.0) * 0.12))
	o.en(Vector3.ZERO)
	for k in 14:
		o.en(Vector3(5.38, 1.35 + (k % 2) * 0.36, 0.6 + (k / 2) * 0.42), -PI / 2)
		o.caja("liso", Vector3.ZERO, Vector3(0.24, 0.29, 0.01), Color("fbf6ea"))
		o.caja("liso", Vector3(0, 0.07, 0.004), Vector3(0.2, 0.19, 0.01), [Color("7fa3ad"), Color("d08a6a"), Color("9bb07a"), Color("c9a24a")][k % 4])
	for x in [-2.6, 0.7]:
		o.lampara_techo(Vector3(x, h - 0.7, 0.3), 0.26, 0.68, 1.35, 8.0)
	o.pieza("wall_clock", Vector3(1.6, 2.1, -d / 2 + 0.04), PI, 0.34)
	var nodo := o.fin()
	var pz := Label3D.new()
	pz.font = load("res://demo/fuentes/GoudyBookletter1911.otf")
	pz.font_size = 90
	pz.pixel_size = 0.0032
	pz.width = 900
	pz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pz.modulate = Color("edf2e8")
	pz.outline_size = 0
	pz.position = Vector3(-1.0, 1.72, -d / 2 + 0.13)
	pz.text = "Hoy sí hay camioneta"
	nodo.add_child(pz)
	# la pelota de Mateo, a la entrada
	var pe := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	pe.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("c8642a")
	mt.roughness = 0.75
	pe.material_override = mt
	pe.position = Vector3(2.95, 0.14, 3.7)
	nodo.add_child(pe)
	return {"nodo": nodo, "asientos": asientos, "pizarra": pz, "pelota": pe, "marcas": {"entra": [Vector3(3.6, 0.05, 2.2), 0.6], "sale": [Vector3(3.8, 0.05, 3.7), PI], "mesa": [Vector3(0.7, 0.05, 1.9), 0.0], "cocina": [Vector3(4.1, 0.05, -1.0), -PI / 2], "pizarron": [Vector3(-1.0, 0.05, -3.4), PI], "frente": [Vector3(0.6, 0.05, -3.1), PI], "centro": [Vector3(-0.9, 0.05, 0.3), 0.0]}}
