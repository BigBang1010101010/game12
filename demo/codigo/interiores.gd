extends RefCounted
class_name Interiores
## Los interiores de la demo. Son inventados: no copian ninguna sala real.
## Cada uno devuelve {nodo, marcas}; una marca es [posicion, giro].

static func exterior(o: Obra, m: Mundo, lados: Array, piso := -0.05) -> void:
	# lo que se alcanza a ver por las ventanas
	var i := 0
	for l in lados:
		var n := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(90, 60)
		n.mesh = pl
		n.material_override = m.mats.pasto
		n.position = Vector3(l.x * 2.0, piso - 0.6, l.z * 2.0)
		o.raiz.add_child(n)
		var lat := Vector3(l.z, 0, -l.x).normalized()
		for k in 5:
			m.arbol_de(o.raiz, l + lat * (k - 2) * 8.0 + l.normalized() * (3 + (k * 7 % 5) * 2.5) + Vector3(0, piso - 0.6, 0), [0.05, 0.3, 0.55, 0.2, 0.8][(k + i) % 5], 0.85 + 0.1 * (k % 3))
		i += 1

static func casa(m: Mundo, color: String) -> Dictionary:
	var o := Obra.new("Casa", 3)
	var w := 4.2
	var d := 3.8
	o.piso(w, d, "piso", Color("8f6a4c"))
	o.techo(w, d, 2.6, "yeso", Color("d8cfc0"))
	o.cuarto(w, d, 2.6, [], [], [[1.0, 2.1, 1.0, 2.1, "ventana", 2]], [], "yeso", Color(color), 0.12, Color("7a5a42"))
	o.cama(Vector3(-1.5, 0, 0.75), 0, Color("7a3b3b"), Color("6f4a32"), 1.9, 0.92)
	# la maleta abierta sobre la cama
	o.en(Vector3(-1.45, 0.555, 0.0), 0.12)
	for s in [[0.0, 0.0], [0.0, 0.0]]:
		o.caja("tela", Vector3(0, 0, 0), Vector3(0.66, 0.16, 0.44), Color("5b2a30"), false, 2)
	o.caja("tela", Vector3(0, 0.161, 0), Vector3(0.6, 0.005, 0.38), Color("d8c7a6"), false, 2)
	o.caja("tela", Vector3(0, 0.15, 0.27), Vector3(0.66, 0.46, 0.1), Color("5b2a30"), false, 2, Basis(Vector3.RIGHT, 0.28))
	for k in 4:
		o.caja("tela", Vector3(-0.2 + (k % 2) * 0.3, 0.165, -0.09 + (k / 2) * 0.18), Vector3(0.26, 0.05 + 0.015 * k, 0.16), [Color("8f8a80"), Color("2f3a55"), Color("f0ece2"), Color("4c5a42")][k], false, 2)
	o.escritorio(Vector3(1.35, 0, 1.45), PI, 1.2, 0.6, Color("7a5238"))
	o.silla(Vector3(1.3, 0, 0.8), 0.3)
	o.en(Vector3(1.15, 0.78, 1.5))
	for k in 3:
		o.caja("liso", Vector3(0, k * 0.035, 0), Vector3(0.24, 0.033, 0.17), [Color("7a2231"), Color("33415c"), Color("b98a3e")][k])
	o.lampara_mesa(Vector3(1.7, 0.77, 1.55), 2.6)
	# repisa: aqui va el objeto del pais
	o.en(Vector3.ZERO)
	o.caja("roble", Vector3(2.02, 1.35, -0.3), Vector3(0.22, 0.03, 1.3), Color("6f4a32"))
	o.en(Vector3(2.02, 1.38, -0.85), -PI / 2)
	o.libros(Vector3(0, 0, 0), 0.42, 0.22)
	o.cuadro(Vector3(2.08, 1.75, -0.95), -PI / 2, 0.22, 0.28, 1)
	o.cuadro(Vector3(2.08, 1.82, -0.5), -PI / 2, 0.3, 0.22, 0)
	o.puerta(Vector3(1.0, 0, -1.86), 0, 0.85, 2.0, Color("8a6246"))
	o.alfombra(Vector3(0.1, 0, -0.3), 1.7, 1.2, Color("3b4a63"))
	o.foco(Vector3(0, 2.1, -0.6), Color("ffca8e"), 0.9, 5.0)
	return {"nodo": o.fin(), "marcas": {"parado": [Vector3(-0.15, 0.03, -0.2), -2.75], "repisa": [Vector3(2.0, 1.385, 0.05), -PI / 2], "camara": [Vector3(0.9, 1.5, -1.6), 0.0]}}

static func admisiones(m: Mundo) -> Dictionary:
	var o := Obra.new("Admisiones", 8)
	o.tipo_silla = "piel"
	# sala de espera 8 x 6 y oficina 5.4 x 6, unidas por una puerta
	o.en(Vector3.ZERO)
	var cz := Color("7d563c")
	o.piso(8, 6, "piso", Color("a87d58"))
	o.techo(8, 6, 3.5)
	o.cuarto(8, 6, 3.5, [], [[2.1, 3.2, 0, 2.2]], [[0.9, 2.4, 0.95, 2.85, "ventana", 1], [3.3, 4.8, 0.95, 2.85, "ventana", 1], [5.6, 7.1, 0.95, 2.85, "ventana", 1]], [[2.5, 3.5, 0, 2.2]], "yeso", Color("d9cdb2"), 1.15, cz)
	o.puerta(Vector3(-4.06, 0, 0), PI / 2, 1.0, 2.15)
	o.alfombra(Vector3(0.2, 0, 0.9), 4.6, 2.6)
	for k in 4:
		o.silla(Vector3(-1.5 + k * 0.85, 0, 2.5), 0)
	o.sillon(Vector3(-3.2, 0, 1.9), -2.2)
	o.sillon(Vector3(-3.25, 0, -1.9), -0.9)
	o.mesa(Vector3(-3.3, 0, 0.95), 0, 0.5, 0.5, 0.5)
	o.escritorio(Vector3(0.6, 0, -1.75), PI, 2.2, 0.8)
	o.silla(Vector3(0.6, 0, -2.45), PI)
	o.lampara_mesa(Vector3(1.4, 0.77, -1.75), 0.8)
	o.en(Vector3(0.1, 0.77, -1.75))
	o.caja("liso", Vector3(0, 0, 0), Vector3(0.3, 0.02, 0.22), Color("f4efe2"))
	o.caja("liso", Vector3(0.02, 0.02, 0.01), Vector3(0.3, 0.015, 0.22), Color("e3d9c2"))
	o.cil("laton", Vector3(-0.42, 0, 0.1), 0.05, 0.035, 0.05, Color("d0a350"))
	o.librero(Vector3(-1.3, 0, -2.8), PI, 1.5, 2.3)
	o.cuadro(Vector3(0.6, 1.75, -2.98), 0, 1.5, 0.85, 0)
	o.cuadro(Vector3(2.5, 1.7, -2.98), 0, 0.62, 0.8, 1)
	o.cuadro(Vector3(-2.9, 1.75, -2.98), 0, 0.62, 0.8, 1)
	o.reloj(Vector3(3.95, 2.65, -0.35), -PI / 2, 8, 52, 0.24)
	o.lampara_techo(Vector3(0, 2.9, 0), 0.26, 0.6, 1.3, 8)
	# oficina
	o.tipo_sillon = "modern_arm_chair_01"
	o.pieza("vintage_grandfather_clock_01", Vector3(3.55, 0, 2.6), 0.0)
	o.pieza("potted_plant_02", Vector3(-3.35, 0.5, 0.95))
	o.en(Vector3(6.95, 0, 0))
	o.piso(5.4, 6, "piso", Color("a87d58"))
	o.techo(5.4, 6, 3.5)
	o.muro(Vector2(-2.7, 3), Vector2(2.7, 3), 3.5, [[0.9, 2.3, 0.95, 2.85, "ventana", 1], [3.1, 4.5, 0.95, 2.85, "ventana", 1]], "yeso", Color("b9c0ae"), 1.15, "roble", cz)
	o.muro(Vector2(2.7, -3), Vector2(-2.7, -3), 3.5, [], "yeso", Color("b9c0ae"), 1.15, "roble", cz)
	o.muro(Vector2(2.7, 3), Vector2(2.7, -3), 3.5, [], "yeso", Color("b9c0ae"), 1.15, "roble", cz)
	o.muro(Vector2(-2.7, -3), Vector2(-2.7, 3), 3.5, [[2.8, 3.9, 0, 2.2]], "yeso", Color("b9c0ae"), 1.15, "roble", cz, 0.02)
	var b := 6.95
	o.alfombra(Vector3(b, 0, 0.2), 3.6, 3.2, Color("2f4a3a"))
	o.escritorio(Vector3(b + 0.55, 0, 0.1), PI / 2, 1.8, 0.85)
	o.sillon(Vector3(b - 0.75, 0, 0.35), -PI / 2 - 0.1, Color("6d4a2e"))
	o.sillon(Vector3(b - 0.8, 0, -0.95), -PI / 2 - 0.35, Color("6d4a2e"))
	o.silla(Vector3(b + 1.35, 0, 0.1), PI / 2)
	o.librero(Vector3(b + 2.5, 0, 1.6), PI / 2, 1.5, 2.4)
	o.librero(Vector3(b + 2.5, 0, -0.1), PI / 2, 1.5, 2.4)
	o.librero(Vector3(b + 2.5, 0, -1.8), PI / 2, 1.5, 2.4)
	o.cuadro(Vector3(b - 0.4, 1.7, -2.98), 0, 1.3, 0.8, 0)
	for k in 3:
		o.cuadro(Vector3(b + 0.85 + k * 0.55, 1.9 - 0.0 * k, -2.98), 0, 0.36, 0.46, 2)
	o.lampara_mesa(Vector3(b + 0.5, 0.77, 0.85), 0.35)
	o.en(Vector3(b + 0.35, 0.77, 0.05), PI / 2)
	o.caja("tela", Vector3(0, 0, 0), Vector3(0.46, 0.012, 0.32), Color("5b2a30"), false, 2)
	o.caja("liso", Vector3(0, 0.012, 0), Vector3(0.22, 0.004, 0.29), Color("fbf6ea"))
	o.caja("liso", Vector3(-0.55, 0, 0.02), Vector3(0.26, 0.07, 0.34), Color("c9a777"))
	o.cil("laton", Vector3(0.42, 0, -0.1), 0.04, 0.045, 0.1, Color("8d6a30"))
	o.lampara_techo(Vector3(b, 2.9, 0), 0.24, 0.6, 1.2, 7)
	exterior(o, m, [Vector3(2, 0, 16), Vector3(12, 0, 17)])
	return {"nodo": o.fin(), "marcas": {"entra": [Vector3(-3.4, 0.05, 0.0), -PI / 2], "recepcion": [Vector3(0.6, 0.05, -2.42), PI], "ante_recepcion": [Vector3(0.6, 0.05, -0.75), 0.0], "espera": [Vector3(0.2, 0.05, 2.46), 0.0], "puerta_grace": [Vector3(4.1, 0.05, 0.4), -PI / 2], "grace": [Vector3(b + 1.32, 0.05, 0.1), PI / 2], "grace_puerta": [Vector3(3.5, 0.05, 0.3), PI / 2], "visita": [Vector3(b - 0.72, 0.05, 0.33), -PI / 2 - 0.1], "cam_espera": [Vector3(-1.9, 1.35, 0.6), 0.0]}}

## Annenberg Hall: el comedor de primer año dentro de Memorial Hall. Proporciones,
## armaduras de madera, lambrín alto, retratos, candiles y vitrales al estilo del real;
## los diseños de los vitrales son inventados (tools/vitrales.py).
static func comedor(m: Mundo) -> Dictionary:
	var o := Obra.new("Annenberg", 5)
	var w := 18.0
	var d := 44.0
	var h := 11.0
	var cumbre := 19.0
	var nogal := Color("3e281b")
	o.piso(w, d, "losa", Color("8a7a66"), 0.4)
	o.cuarto(w, d, h, [], [], [[7.9, 10.1, 0.0, 3.4]], [], "yeso", Color("b9a582"), 3.6, Color("4a3020"))
	# cornisa sobre el lambrin
	for s in [-1, 1]:
		o.en(Vector3.ZERO)
		o.caja("roble", Vector3(s * (w / 2 - 0.12), 3.55, 0), Vector3(0.3, 0.22, d), nogal, false, 0.9)
		o.caja("roble", Vector3(s * (w / 2 - 0.1), h - 0.4, 0), Vector3(0.4, 0.4, d), nogal, false, 0.9)
	# techo de dos aguas, de tablas oscuras
	var lado := sqrt(81.0 + 64.0)
	var ang := atan2(cumbre - h, w / 2)
	o.en(Vector3.ZERO)
	o.caja("roble", Vector3(-w / 4, (h + cumbre) / 2, 0), Vector3(lado + 0.6, 0.25, d + 0.4), Color("5e4130"), false, 0.6, Basis(Vector3.BACK, ang))
	o.caja("roble", Vector3(w / 4, (h + cumbre) / 2, 0), Vector3(lado + 0.6, 0.25, d + 0.4), Color("5e4130"), false, 0.6, Basis(Vector3.BACK, -ang))
	# frontones de los extremos
	for z in [-d / 2, d / 2]:
		var n := 16
		for i in n:
			var y0 := h + (cumbre - h) * i / n
			var ancho := w * (1.0 - float(i) / n)
			o.caja("yeso", Vector3(0, y0, z + (0.1 if z > 0 else -0.1)), Vector3(ancho, (cumbre - h) / n + 0.02, 0.25), Color("b9a582"), false, 0.5)
	# armaduras de martillo (hammerbeam) cada 4.4 m
	var nar := 10
	for k in nar:
		var z := -d / 2 + 2.2 + k * (d - 4.4) / (nar - 1)
		o.en(Vector3(0, 0, z))
		for s in [-1, 1]:
			var x0: float = s * (w / 2 - 0.25)
			# pie de la armadura contra el muro y la mensula curva
			o.caja("roble", Vector3(x0, 6.6, 0), Vector3(0.36, h - 6.6, 0.36), nogal)
			for q in 4:
				var a := PI * 0.5 * (q + 0.5) / 4
				var r := 2.1
				o.caja("roble", Vector3(x0 - s * (r - cos(a) * r), 8.6 + sin(a) * r - 2.1 + 0.2, 0), Vector3(0.62, 0.3, 0.3), nogal, false, 0.8, Basis(Vector3.BACK, s * (a - PI * 0.5) * -1.0))
			# viga de martillo y poste
			o.caja("roble", Vector3(x0 - s * 1.1, h - 0.45, 0), Vector3(2.4, 0.4, 0.34), nogal)
			o.caja("roble", Vector3(x0 - s * 2.2, h - 0.05, 0), Vector3(0.3, 2.6, 0.3), nogal)
			# remate tallado en la punta del martillo
			o.cil("roble", Vector3(x0 - s * 2.2, h - 0.95, 0), 0.08, 0.22, 0.5, nogal.lightened(0.08), 8)
			# arco hacia el centro
			for q in 5:
				var a2 := PI * 0.5 * (q + 0.5) / 5
				var r2 := w / 2 - 2.45
				o.caja("roble", Vector3(-s * cos(a2) * r2 * -1.0 + s * 0.0, h + 2.4 + sin(a2) * 2.6, 0).lerp(Vector3(s * cos(a2) * r2, h + 2.4 + sin(a2) * 2.6, 0), 1.0), Vector3(1.4, 0.3, 0.3), nogal, false, 0.8, Basis(Vector3.BACK, s * (PI * 0.5 - a2)))
		o.caja("roble", Vector3(0, h + 5.0, 0), Vector3(w * 0.42, 0.34, 0.34), nogal)
		o.caja("roble", Vector3(0, h + 5.3, 0), Vector3(0.3, cumbre - h - 5.5, 0.3), nogal)
	# vigas longitudinales (correas)
	o.en(Vector3.ZERO)
	for s in [-1, 1]:
		for q in 3:
			var x: float = s * (w / 2) * (1.0 - (q + 1) * 0.25)
			o.caja("roble", Vector3(x, h + (cumbre - h) * (q + 1) * 0.25 - 0.45, 0), Vector3(0.25, 0.3, d), nogal)
	# mesas largas a lo largo de la nave, como en el comedor real
	var asientos := []
	for f in 3:
		for k in 7:
			var p := Vector3((f - 1) * 5.0, 0, 15.6 - k * 5.4)
			o.mesa(p, 0, 1.1, 4.6, 0.76, Color("5e3d27"))
			for s in [-1, 1]:
				for q in 5:
					var sp := p + Vector3(s * 0.86, 0, -1.8 + q * 0.9)
					o.silla(sp, s * PI / 2, Color("3e281b"), Color("5b1f26"))
					asientos.append([sp + Vector3(0, 0.05, 0), s * PI / 2, f, k, s, q])
			for q in 3:
				o.en(p + Vector3(0, 0.76, -1.5 + q * 1.5))
				if q == 1:
					o.cil("laton", Vector3.ZERO, 0.07, 0.05, 0.02, Color("b88a3f"))
					o.cil("laton", Vector3(0, 0.02, 0), 0.01, 0.01, 0.22, Color("b88a3f"), 6)
					o.cil("luz", Vector3(0, 0.2, 0), 0.1, 0.06, 0.12, Color("ffdf9f"), 12)
				else:
					for s in [-1, 1]:
						o.cil("liso", Vector3(s * 0.3, 0, 0.1 * s), 0.09, 0.14, 0.02, Color("f4f0e6"), 16)
						o.cil("liso", Vector3(s * 0.3, 0.015, 0.1 * s), 0.08, 0.07, 0.025, [Color("c98b3c"), Color("7c8f4a"), Color("b4553a")][(k + q + f) % 3], 10)
						o.cil("vidrio", Vector3(s * 0.16, 0, -0.12), 0.03, 0.035, 0.11, Color(0.85, 0.93, 1.0, 0.45), 10)
	# barra de servicio al fondo
	o.en(Vector3(0, 0, -d / 2 + 1.4))
	o.caja("roble", Vector3(0, 0, 0), Vector3(9.0, 0.95, 0.8), Color("4a3020"), true)
	o.caja("liso", Vector3(0, 0.95, 0), Vector3(9.2, 0.05, 0.95), Color("d9d2c4"))
	for k in 8:
		o.cil("metal", Vector3(-3.9 + k * 1.1, 1.0, 0), 0.2, 0.22, 0.14, Color("b9bcc0"), 18)
		o.cil("liso", Vector3(-3.9 + k * 1.1, 1.1, 0), 0.18, 0.18, 0.03, [Color("e8dcc0"), Color("c98b3c"), Color("b4553a"), Color("7c8f4a"), Color("d9b25e")][k % 5], 16)
	# retratos al oleo y bustos sobre el lambrin
	for k in 9:
		for s in [-1, 1]:
			var z := -d / 2 + 4.4 + k * 4.4 - 2.2
			o.cuadro(Vector3(s * (w / 2 - 0.08), 4.25, z), -s * PI / 2, 0.95, 1.25, 1)
	for k in 4:
		for s in [-1, 1]:
			var z := -d / 2 + 7.0 + k * 10.0
			o.en(Vector3(s * (w / 2 - 0.55), 0, z))
			o.caja("liso", Vector3.ZERO, Vector3(0.44, 1.25, 0.44), Color("4b3f36"), true)
			o.caja("liso", Vector3(0, 1.25, 0), Vector3(0.52, 0.06, 0.52), Color("3a302a"))
			o.cil("laton", Vector3(0, 1.31, 0), 0.2, 0.13, 0.28, Color("6b5434"), 14)
			o.cil("laton", Vector3(0, 1.59, 0), 0.08, 0.06, 0.08, Color("6b5434"), 10)
			o.cil("laton", Vector3(0, 1.66, 0), 0.1, 0.07, 0.24, Color("6b5434"), 12)
	# candiles de hierro de dos pisos
	for z in [-15.0, -5.0, 5.0, 15.0]:
		o.en(Vector3(0, 0, z))
		for x in [-5.0, 5.0]:
			o.cil("metal", Vector3(x, 7.2, 0), 0.02, 0.02, h + 4.0 - 7.2, Color("2a2622"), 6)
			for piso in [[6.6, 1.3, 12], [7.3, 0.8, 8]]:
				o.cil("metal", Vector3(x, piso[0], 0), piso[1], piso[1], 0.06, Color("2a2622"), 20, Basis.IDENTITY, false)
				for i in piso[2]:
					var a: float = TAU * i / piso[2]
					o.cil("luz", Vector3(x + cos(a) * piso[1], piso[0] + 0.06, sin(a) * piso[1]), 0.04, 0.03, 0.14, Color("ffe1a4"), 6)
		o.foco(Vector3(0, 6.2, 0), Color("ffc98a"), 3.2, 16)
	o.en(Vector3.ZERO)
	o.puerta(Vector3(0, 0, d / 2 - 0.06), 0, 2.2, 3.4)
	var nodo := o.fin()
	# vitrales altos entre las armaduras y el gran ventanal del fondo
	var vmat := []
	for i in 6:
		var vm := ShaderMaterial.new()
		vm.shader = load("res://demo/codigo/vitral.gdshader")
		vm.set_shader_parameter("vidrio", load("res://demo/texturas/vitral_%d.png" % i))
		vmat.append(vm)
	var n := 0
	for k in nar - 1:
		var z := -d / 2 + 2.2 + (k + 0.5) * (d - 4.4) / (nar - 1)
		for s in [-1, 1]:
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(1.7, 6.4)
			q.mesh = qm
			q.material_override = vmat[n % 6]
			q.position = Vector3(s * (w / 2 - 0.05), 4.1 + 3.2, z)
			q.rotation.y = -s * PI / 2
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodo.add_child(q)
			n += 1
	for i in 3:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2.2, 8.8)
		q.mesh = qm
		q.material_override = vmat[(i + 2) % 6]
		q.position = Vector3((i - 1) * 2.6, h - 0.2 + (1.0 if i == 1 else 0.0), -d / 2 + 0.2)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(q)
	# luz que sube hacia las armaduras
	for z in [-12.0, 0.0, 12.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 13.5, z)
		l.light_color = Color("ffcf9a")
		l.light_energy = 1.1
		l.omni_range = 11.0
		nodo.add_child(l)
	# la luz de color que entra por los vitrales
	for c in [[Vector3(-7.0, 6.0, -8.0), "8f7cff"], [Vector3(7.0, 6.0, 4.0), "ff8f6a"], [Vector3(0, 8.0, -19.0), "ffd27a"]]:
		var l := OmniLight3D.new()
		l.position = c[0]
		l.light_color = Color(c[1])
		l.light_energy = 0.9
		l.omni_range = 13.0
		l.shadow_enabled = false
		nodo.add_child(l)
	return {"nodo": nodo, "asientos": asientos, "marcas": {"entra": [Vector3(0, 0.05, 20.4), 0.0], "sale": [Vector3(0, 0.05, 21.4), PI], "barra": [Vector3(0, 0.05, -19.8), 0.0], "camara": [Vector3(6.0, 1.7, 20.0), 0.0]}}

static func taller(m: Mundo) -> Dictionary:
	var o := Obra.new("Taller", 12)
	var w := 13.0
	var d := 10.0
	o.piso(w, d, "losa", Color("8b8780"), 0.35)
	o.techo(w, d, 4.4, "yeso", Color("cfcac0"))
	o.cuarto(w, d, 4.4, [], [], [[0.8, 3.6, 1.1, 3.5, "ventana"], [4.4, 7.2, 1.1, 3.5, "ventana"], [8.6, 12.2, 1.1, 3.5, "ventana"]], [], "yeso", Color("c4beb0"), 1.0, Color("5d6a70"))
	o.puerta(Vector3(-w / 2 + 0.06, 0, 2.2), PI / 2, 1.1, 2.2, Color("54626a"))
	# banco de pruebas con el claro que hay que cruzar
	o.mesa(Vector3(-0.2, 0, -0.2), 0, 1.0, 1.2, 0.95, Color("b08a5e"), "roble_claro")
	o.mesa(Vector3(3.8, 0, -0.2), 0, 1.0, 1.2, 0.95, Color("b08a5e"), "roble_claro")
	o.en(Vector3(1.8, 0, -0.2))
	for k in 6:
		for s in [-1, 1]:
			var x := -1.5 + k * 0.5
			o.caja("roble_claro", Vector3(x + 0.25, 0.95, s * 0.28), Vector3(0.5, 0.035, 0.035), Color("d8b98c"))
			if k < 5:
				o.caja("roble_claro", Vector3(x + 0.5, 1.4, s * 0.28), Vector3(0.5, 0.035, 0.035), Color("d8b98c"))
			o.caja("roble_claro", Vector3(x, 0.96, s * 0.28), Vector3(0.03, 0.66, 0.03), Color("caa878"), false, 1, Basis(Vector3.FORWARD, 0.51) if k < 6 else Basis.IDENTITY)
	for k in 13:
		o.caja("roble_claro", Vector3(-1.5 + k * 0.25, 0.985, 0), Vector3(0.2, 0.02, 0.6), Color("e2c79c"))
	# la mesa del lado oeste deja 80 cm a la pared: antes eran 60, justo el ancho del cuerpo, y ahi uno se atoraba
	for q in [[-4.4, -3.6, 2.6], [-0.6, -4.2, 3.2], [3.6, -4.2, 3.2]]:
		o.mesa(Vector3(q[0], 0, q[1]), 0, q[2], 0.8, 0.92, Color("a67d52"), "roble_claro")
	for k in 12:
		o.en(Vector3(-5.6 + k * 0.95 + (0.2 if k <= 2 else 0.0), 0.92, -4.1 if k > 2 else -3.6))
		var c: Color = [Color("8c1f2f"), Color("33415c"), Color("c08a35"), Color("56705c"), Color("b9bcc0")][k % 5]
		match k % 4:
			0: o.caja("metal", Vector3.ZERO, Vector3(0.34, 0.16, 0.2), c)
			1:
				o.cil("liso", Vector3.ZERO, 0.06, 0.06, 0.14, c)
				for q in 4:
					o.cil("liso", Vector3(0.02 * (q - 1.5), 0.08, 0.015 * (q % 2)), 0.005, 0.005, 0.16, Color("e0c050"), 5)
			2: o.caja("liso", Vector3.ZERO, Vector3(0.3, 0.03, 0.22), Color("efe9dc"))
			3: o.cil("metal", Vector3.ZERO, 0.09, 0.09, 0.22, Color("9aa0a5"))
	# tablero de herramientas
	o.en(Vector3(1.4, 1.5, -4.97), 0)
	o.caja("roble_claro", Vector3.ZERO, Vector3(5.2, 1.5, 0.04), Color("c9a877"))
	for k in 16:
		var x := -2.3 + k * 0.3
		o.caja("metal", Vector3(x, 0.45 + 0.3 * (k % 3) * 0.6, 0.03), Vector3(0.045, 0.34, 0.02), Color("8e9499"))
		o.caja("liso", Vector3(x, 0.30 + 0.3 * (k % 3) * 0.6, 0.03), Vector3(0.055, 0.17, 0.03), [Color("8c1f2f"), Color("c08a35"), Color("2c2c30")][k % 3])
	# pizarron
	o.en(Vector3(6.46, 1.15, -0.6), -PI / 2)
	o.caja("roble", Vector3(0, -0.05, 0), Vector3(3.5, 1.65, 0.04), Color("6b452e"))
	o.caja("liso", Vector3(0, 0.02, 0.012), Vector3(3.34, 1.5, 0.04), Color("2f4038"))
	for k in 7:
		o.caja("liso", Vector3(-1.2 + k * 0.4, 0.5, 0.034), Vector3(0.40, 0.012, 0.004), Color("dfe6dc"), false, 1, Basis(Vector3.BACK, 0.9 if k % 2 else -0.9))
	o.caja("liso", Vector3(0, 0.36, 0.034), Vector3(2.7, 0.012, 0.004), Color("dfe6dc"))
	for k in 4:
		o.caja("liso", Vector3(-0.9 + 0.1 * k, 1.3 - k * 0.09, 0.034), Vector3(0.9 - 0.12 * k, 0.014, 0.004), Color("dfe6dc"))
	# cohete de practica colgado del techo
	o.en(Vector3(-3.4, 3.2, 1.0))
	var r := Basis(Vector3.FORWARD, PI / 2 - 0.12)
	o.cil("liso", Vector3(-1.1, 0, 0), 0.11, 0.11, 1.9, Color("efe9dc"), 18, r)
	o.cil("liso", Vector3(-1.1, 0, 0) + r * Vector3(0, 1.9, 0), 0.11, 0.005, 0.4, Color("8c1f2f"), 18, r)
	for k in 3:
		o.caja("liso", Vector3(-1.1, 0, 0) + r * Vector3(0, 0.02, 0), Vector3(0.5, 0.3, 0.012), Color("8c1f2f"), false, 1, r * Basis(Vector3.UP, k * PI / 3))
	for x in [-0.6, 0.5]:
		o.cil("metal", Vector3(x, 0.1, 0), 0.004, 0.004, 1.1, Color("888888"), 4)
	for x in [-4.2, 0, 4.2]:
		for z in [-2.4, 2.4]:
			o.en(Vector3(x, 4.1, z))
			o.caja("luz", Vector3.ZERO, Vector3(1.9, 0.05, 0.2), Color("fff3dc"))
	o.foco(Vector3(0, -0.5, -2.4), Color("ffeccb"), 1.5, 9)
	o.en(Vector3(-3.5, 4.1, 0))
	o.foco(Vector3(0, -0.5, 0), Color("ffeccb"), 1.3, 8)
	exterior(o, m, [Vector3(0, 0, 17)])
	return {"nodo": o.fin(), "marcas": {"entra": [Vector3(-5.6, 0.05, 2.2), -PI / 2], "marsh": [Vector3(2.0, 0.05, -1.55), PI], "mesa": [Vector3(1.8, 0.05, 1.15), 0.0], "otro": [Vector3(4.6, 0.05, -3.2), PI], "otro2": [Vector3(-4.4, 0.05, -2.75), 0.0]}}

static func practica(m: Mundo) -> Dictionary:
	var o := Obra.new("Practica", 21)
	var w := 12.0
	var d := 8.0
	o.piso(w, d, "losa", Color("b9c2bd"), 0.5)
	o.techo(w, d, 3.1, "yeso", Color("e6e6df"))
	o.cuarto(w, d, 3.1, [], [], [[1.0, 3.2, 1.0, 2.6, "ventana", 3], [4.9, 7.1, 1.0, 2.6, "ventana", 3], [8.8, 11.0, 1.0, 2.6, "ventana", 3]], [], "yeso", Color("d7ded6"), 1.0, Color("7f9a8c"))
	o.puerta(Vector3(-w / 2 + 0.06, 0, -2.2), PI / 2, 1.2, 2.2, Color("8fa396"))
	for k in 4:
		var x := -4.2 + k * 2.8
		o.cama(Vector3(x, 0, 2.6), 0, [Color("7fa0a6"), Color("a7b79a"), Color("7fa0a6"), Color("c2a98a")][k], Color("c9cdd0"), 2.0, 0.95)
		o.en(Vector3(x + 0.85, 0, 3.4))
		o.caja("metal", Vector3.ZERO, Vector3(0.45, 0.75, 0.42), Color("d5d8d6"))
		o.caja("metal", Vector3(0, 1.25, 0.2), Vector3(0.5, 0.36, 0.08), Color("3a4045"))
		o.caja("luz", Vector3(0, 1.28, 0.155), Vector3(0.44, 0.3, 0.01), Color("10312c"))
		for q in 9:
			o.caja("luz", Vector3(-0.18 + q * 0.045, 1.42 + [0, 0, 0.02, 0.1, -0.05, 0.01, 0, 0.03, 0][q], 0.148), Vector3(0.046, 0.008, 0.004), Color("6fe0a4"))
		if k < 3:
			o.en(Vector3(x + 1.4, 0, 2.6))
			o.cil("metal", Vector3(0, 2.5, -1.3), 0.015, 0.015, 2.7, Color("b9bcc0"), 6, Basis(Vector3.RIGHT, PI / 2))
			for q in 7:
				o.caja("tela", Vector3(0.02 * (q % 2), 0.35, 1.2 - q * 0.11), Vector3(0.05, 2.14, 0.12), Color("b7cdbf").darkened(0.07 * (q % 2)), false, 2)
	o.en(Vector3(1.0, 0, -2.4))
	o.caja("roble_claro", Vector3.ZERO, Vector3(3.6, 1.0, 0.7), Color("c7ad84"), true)
	o.caja("liso", Vector3(0, 1.0, 0), Vector3(3.8, 0.04, 0.85), Color("e8e6dd"))
	for k in 4:
		o.caja("liso", Vector3(-1.4 + k * 0.5, 1.04, 0.05), Vector3(0.24, 0.02 + 0.01 * k, 0.32), [Color("f4efe2"), Color("c9d7cf"), Color("f4efe2"), Color("d8c3a0")][k])
	o.en(Vector3(1.0, 1.35, -3.98), 0)
	o.caja("liso", Vector3.ZERO, Vector3(3.0, 1.2, 0.04), Color("f5f3ec"))
	for k in 6:
		for q in 4:
			o.caja("liso", Vector3(-1.15 + q * 0.75, 0.15 + k * 0.16, 0.006), Vector3(0.6 if q else 0.4, 0.05, 0.04), [Color("8fa396"), Color("c98b3c"), Color("b9c2bd"), Color("a8514a")][(k * 3 + q) % 4])
	o.reloj(Vector3(-2.2, 2.1, -3.95), 0, 10, 20, 0.22)
	for x in [-3.5, 0.0, 3.5]:
		o.en(Vector3(x, 3.0, 0))
		o.caja("luz", Vector3.ZERO, Vector3(1.2, 0.05, 0.6), Color("fdfdf4"))
	o.en(Vector3(-2.5, 2.6, 0))
	o.foco(Vector3.ZERO, Color("f5f4e6"), 1.3, 8)
	o.en(Vector3(3.0, 2.6, 0))
	o.foco(Vector3.ZERO, Color("f5f4e6"), 1.3, 8)
	exterior(o, m, [Vector3(0, 0, 16)])
	return {"nodo": o.fin(), "marcas": {"entra": [Vector3(-5.2, 0.05, -2.2), -PI / 2], "guia": [Vector3(0.4, 0.05, -1.2), PI * 0.5], "mesa": [Vector3(-0.9, 0.05, -1.1), -PI / 2], "enf1": [Vector3(-3.3, 0.05, 1.4), PI], "enf2": [Vector3(2.1, 0.05, 1.3), PI], "cama0": [Vector3(-4.2, 0, 2.6), 0.0]}}

static func tribunal(m: Mundo) -> Dictionary:
	var o := Obra.new("Tribunal", 31)
	var w := 11.0
	var d := 13.0
	var cz := Color("6b452e")
	o.piso(w, d, "piso", Color("94694a"))
	o.techo(w, d, 5.0, "yeso", Color("e4dac6"))
	o.cuarto(w, d, 5.0, [], [], [[1.2, 3.0, 1.3, 4.1, "ventana", 1], [8.0, 9.8, 1.3, 4.1, "ventana", 1]], [[2.0, 3.6, 1.4, 4.1, "ventana", 1], [5.6, 7.2, 1.4, 4.1, "ventana", 1], [9.4, 11.0, 1.4, 4.1, "ventana", 1]], "yeso", Color("d3c19c"), 1.25, cz)
	# estrado
	o.en(Vector3(0, 0, -5.0))
	o.caja("roble", Vector3(0, 0, -0.4), Vector3(6.4, 0.3, 2.2), cz.darkened(0.15), true)
	o.caja("roble", Vector3(0, 0.3, 0.35), Vector3(3.2, 1.05, 0.5), cz, true)
	o.caja("roble", Vector3(0, 1.35, 0.35), Vector3(3.4, 0.06, 0.62), cz.lightened(0.1))
	for k in 4:
		o.caja("roble", Vector3(-1.17 + k * 0.78, 0.45, 0.61), Vector3(0.62, 0.75, 0.02), cz.lightened(0.08))
	o.caja("roble", Vector3(0, 0.3, -1.1), Vector3(1.0, 2.3, 0.14), cz.darkened(0.1))
	o.cil("laton", Vector3(0, 3.6, -1.45), 0.42, 0.42, 0.04, Color("c79a4b"), 28, Basis(Vector3.RIGHT, PI / 2))
	o.cil("roble", Vector3(0.5, 1.41, 0.4), 0.06, 0.06, 0.03, Color("4a3020"))
	# testigo
	o.en(Vector3(-2.7, 0, -4.4))
	for s in [-1, 1]:
		o.caja("roble", Vector3(s * 0.6, 0, 0), Vector3(0.06, 0.95, 1.2), cz, true)
	o.caja("roble", Vector3(0, 0, 0.6), Vector3(1.26, 0.78, 0.06), cz, true)
	o.silla(Vector3(-2.7, 0.0, -4.5), PI)
	for s in [-1, 1]:
		o.mesa(Vector3(s * 2.0, 0, -0.6), 0, 2.2, 0.9, 0.76, Color("7a5238"))
		o.silla(Vector3(s * 2.0 - 0.5, 0, 0.35), 0)
		o.silla(Vector3(s * 2.0 + 0.5, 0, 0.35), 0)
		o.en(Vector3(s * 2.0, 0.76, -0.6))
		o.caja("liso", Vector3(-0.3, 0, 0.05), Vector3(0.22, 0.02, 0.3), Color("f4efe2"))
		o.caja("liso", Vector3(0.3, 0, 0.0), Vector3(0.28, 0.05, 0.34), Color("c9a777"))
		for q in 2:
			o.en(Vector3(0, 0, 2.3 + q * 1.3))
			o.caja("roble", Vector3(s * 2.9, 0.42, 0), Vector3(4.0, 0.05, 0.42), cz.lightened(0.06), true)
			o.caja("roble", Vector3(s * 2.9, 0.4, 0.24), Vector3(4.0, 0.55, 0.05), cz)
			for z in [-1, 1]:
				o.caja("roble", Vector3(s * 2.9 + z * 1.95, 0, 0.02), Vector3(0.06, 0.95, 0.5), cz.darkened(0.1))
		o.en(Vector3(0, 0, 1.4))
		o.caja("roble", Vector3(s * 3.1, 0.85, 0), Vector3(4.4, 0.07, 0.1), cz, true)
		for k in 15:
			o.cil("roble", Vector3(s * 3.1 - 2.1 + k * 0.3, 0, 0), 0.025, 0.025, 0.85, cz, 6)
	# jurado
	for f in 2:
		for k in 4:
			o.en(Vector3.ZERO)
			o.silla(Vector3(4.2 + f * 0.75, f * 0.0, -3.6 + k * 0.8), PI / 2)
	o.puerta(Vector3(0, 0, d / 2 - 0.06), 0, 1.5, 2.4)
	for k in 2:
		o.cuadro(Vector3(w / 2 - 0.06, 2.1, 1.0 + k * 2.4), -PI / 2, 0.9, 1.2, 1)
	for z in [-3.0, 2.5]:
		o.lampara_techo(Vector3(0, 4.0, z), 0.34, 1.0, 1.8, 10)
	exterior(o, m, [Vector3(0, 0, 17), Vector3(-16, 0, 0)])
	return {"nodo": o.fin(), "marcas": {"entra": [Vector3(0, 0.05, 5.6), 0.0], "ravi": [Vector3(0.75, 0.05, 0.9), PI], "atril": [Vector3(0.0, 0.05, -0.8), 0.55], "testigo": [Vector3(-2.7, 0.05, -4.46), PI], "juez": [Vector3(0, 0.32, -5.15), PI], "publico": [Vector3(2.4, 0.05, 2.25), 0.0], "publico2": [Vector3(-2.2, 0.05, 2.25), 0.0]}}

static func cuarto(m: Mundo) -> Dictionary:
	var o := Obra.new("Cuarto", 44)
	var w := 5.8
	var d := 5.0
	o.piso(w, d, "tablones", Color("a87d58"))
	o.techo(w, d, 2.9)
	o.cuarto(w, d, 2.9, [], [], [[0.7, 2.0, 0.95, 2.35, "ventana", 2], [3.8, 5.1, 0.95, 2.35, "ventana", 2]], [], "yeso", Color("d8d0bd"), 0.18, Color("e8e0d0"))
	# pared de ladrillo a la vista detras de la puerta, como en los edificios viejos
	for s in [[-1.69, 2.42], [1.69, 2.42]]:
		o.en(Vector3.ZERO)
		o.caja("ladrillo", Vector3(s[0], 0, -d / 2 + 0.012), Vector3(s[1], 2.76, 0.02), Color("a0563f"), false, 1.0)
	o.caja("ladrillo", Vector3(0, 2.2, -d / 2 + 0.012), Vector3(0.97, 0.56, 0.02), Color("a0563f"), false, 1.0)
	o.puerta(Vector3(0, 0, -d / 2 + 0.06), 0, 0.95, 2.1)
	# lado de Theo: vivido
	o.cama(Vector3(-2.3, 0, -1.0), PI, Color("2f4a3a"))
	o.pieza("throw_pillows_01", Vector3(-2.35, 0.56, -1.62), -0.4, 0.62)
	o.escritorio(Vector3(-1.9, 0, 2.05), PI, 1.3, 0.65, Color("8a6246"))
	o.silla(Vector3(-1.9, 0, 1.4), PI)
	o.pieza("desk_lamp_arm_01", Vector3(-2.38, 0.77, 2.12), 0.5, 0.2)
	o.foco(Vector3(-2.2, 1.35, 1.75), Color("ffc27a"), 1.0, 4.0)
	o.pieza("classic_laptop", Vector3(-1.95, 0.77, 2.02), 0.05 + PI, 0.4)
	for k in 6:
		o.cuadro(Vector3(-2.86, 1.35 + (k % 2) * 0.42, -1.8 + (k / 2) * 0.55), PI / 2, 0.3, 0.24, [0, 2, 0, 1, 0, 2][k])
	o.en(Vector3(-1.62, 0.77, 2.2), 0.0)
	o.libros(Vector3(0, 0, 0), 0.32, 0.24)
	o.pieza("boombox", Vector3(-2.62, 0.0, 0.32), PI / 2 + PI, 0.46)
	o.pieza("wicker_basket_01", Vector3(-1.25, 0, -2.15), 0.2, 0.42)
	# cohete del club de Theo, muy bien hecho
	o.en(Vector3(-2.62, 1.0, 0.75))
	o.caja("roble", Vector3(0, 0.0, 0), Vector3(0.26, 0.03, 0.5), Color("6f4a32"))
	o.cil("metal", Vector3(0, 0.03, 0), 0.04, 0.04, 0.5, Color("d7dadd"), 20)
	o.cil("liso", Vector3(0, 0.53, 0), 0.04, 0.003, 0.14, Color("33415c"), 20)
	for k in 2:
		o.caja("liso", Vector3(0, 0.03, 0), Vector3(0.2, 0.1, 0.008), Color("33415c"), false, 1, Basis(Vector3.UP, k * PI / 2))
	# tu lado
	o.cama(Vector3(2.3, 0, -1.0), PI, Color("6d2430"))
	o.escritorio(Vector3(1.9, 0, 2.05), PI, 1.3, 0.65, Color("8a6246"))
	o.silla(Vector3(1.75, 0, 1.35), PI + 0.3)
	o.lampara_mesa(Vector3(2.4, 0.77, 2.15), 1.3)
	o.pieza("alarm_clock_01", Vector3(1.42, 0.77, 2.2), 0.2, 0.11)
	o.pieza("stationery_supplies", Vector3(2.12, 0.77, 2.2), 0.4)
	o.pieza("vintage_suitcase", Vector3(1.6, 0, -2.2), 0.0, 0.9)
	# armario: dos puertas, una abierta, con tu ropa adentro
	o.en(Vector3(2.58, 0, 0.62), PI / 2)
	var mad := Color("7d563c")
	for s in [-1, 1]:
		o.caja("nogal", Vector3(s * 0.56, 0, 0), Vector3(0.04, 2.05, 0.54), mad)
	o.caja("nogal", Vector3(0, 0, 0.25), Vector3(1.12, 2.05, 0.03), mad.darkened(0.2))
	for y in [0.04, 0.36, 2.02]:
		o.caja("nogal", Vector3(0, y, 0), Vector3(1.16 if y > 2.0 else 1.08, 0.04, 0.56), mad)
	o.cil("laton", Vector3(-0.54, 1.86, 0), 0.012, 0.012, 1.08, Color("c79a4b"), 8, Basis(Vector3.FORWARD, PI / 2))
	o.caja("nogal", Vector3(0.83, 0.08, -0.42), Vector3(0.54, 1.92, 0.035), mad.lightened(0.05), false, 0.8, Basis(Vector3.UP, 0.9))
	o.tope(Vector3.ZERO, Vector3(1.16, 2.1, 0.56))
	o.sombra(Vector3(2.58, 0, 0.62), PI / 2, 1.16, 0.56)
	var cu := Node3D.new()
	cu.transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(2.58, 0, 0.62))
	o.raiz.add_child(cu)
	var i := 0
	for k in Armario.ropa().tengo:
		var p: PackedStringArray = String(k).split("|")
		var pr: Dictionary = Persona.prendas()[p[0]]
		if pr.tipo in ["arriba", "completo"] and i < 7:
			var g: String = pr.g if pr.g != "u" else "m"
			var x := MeshInstance3D.new()
			x.mesh = Persona._malla_de("ropa_%s_%s" % [p[0], g])
			x.material_override = Persona._material_prenda(p[0], p[1])
			x.rotation.y = PI / 2
			x.scale = Vector3(0.6, 0.86, 0.6)
			x.position = Vector3(-0.42 + i * 0.14, 1.83 - 1.44 * 0.86, 0)
			cu.add_child(x)
			i += 1
	# tu repisa: lo que encuentras por el campus
	o.en(Vector3.ZERO)
	for y in [1.32, 1.72]:
		o.caja("roble", Vector3(2.76, y, -1.05), Vector3(0.24, 0.03, 1.5), Color("8a6246"))
	var h: Array = Armario.hallazgos()
	for q in h.size():
		for z in Armario.datos().hallazgos:
			if z.id == h[q]:
				o.pieza(z.de, Vector3(2.75, 1.35 if q < 6 else 1.75, -1.68 + (q % 6) * 0.25), PI / 2, minf(float(z.m), 0.21))
	o.alfombra(Vector3(0, 0, 0.1), 1.9, 2.4, Color("33415c"))
	o.pieza("Ottoman_01", Vector3(0.0, 0.03, 1.95), 0.0, 0.62)
	o.lampara_techo(Vector3(0, 2.6, 0), 0.2, 0.3, 0.7, 6)
	exterior(o, m, [Vector3(0, 0, 15)], -4.5)
	return {"nodo": o.fin(), "marcas": {"entra": [Vector3(0, 0.05, -1.7), PI], "tuyo": [Vector3(1.2, 0.05, 0.9), -2.6], "objeto": [Vector3(1.75, 0.775, 1.95), PI], "theo": [Vector3(-1.0, 0.05, 0.4), -1.6], "theo_silla": [Vector3(-1.9, 0.05, 1.42), PI], "silla": [Vector3(1.75, 0.05, 1.38), PI + 0.3], "cama": [Vector3(1.85, 0.05, -0.9), PI / 2],
		"armario": [Vector3(2.0, 0.05, 0.62), -PI / 2], "probador": [Vector3(1.15, 0.05, 0.35), PI / 2 + 0.35], "repisa": [Vector3(1.75, 0.05, -1.3), -PI / 2]}}

## Alberca de 50 m con ocho carriles, gradas, banderas y tragaluces. Inspirada en una
## alberca universitaria de competencia; no copia los planos de ninguna.
static func alberca(m: Mundo) -> Dictionary:
	var o := Obra.new("Alberca", 21)
	var w := 34.0
	var d := 62.0
	var h := 12.0
	# el piso rodea el vaso de la alberca (21 x 50 m) sin taparlo
	for r in [[-w / 2, -10.5, -d / 2, d / 2], [10.5, w / 2, -d / 2, d / 2], [-10.5, 10.5, -d / 2, -25.0], [-10.5, 10.5, 25.0, d / 2]]:
		o.en(Vector3.ZERO)
		o.caja("losa", Vector3((r[0] + r[1]) / 2, -0.1, (r[2] + r[3]) / 2), Vector3(r[1] - r[0], 0.12, r[3] - r[2]), Color("e4e6e3"), true, 0.9)
	o.techo(w, d, h, "yeso", Color("e8e9e6"))
	o.cuarto(w, d, h, [], [], [[15.9, 18.1, 0.0, 2.6]], [], "yeso", Color("dfe1dc"), 1.2, Color("8b1e2d"))
	# vigas del techo y tragaluces
	for k in 9:
		o.en(Vector3(0, 0, -d / 2 + 3.5 + k * 6.9))
		o.caja("metal", Vector3(0, h - 0.9, 0), Vector3(w, 0.7, 0.35), Color("b8bcbf"))
		o.caja("luz", Vector3(0, h - 0.18, 3.4), Vector3(w * 0.5, 0.05, 2.4), Color("f2f6ff"))
	# vaso de la alberca: 50 x 21 m, ocho carriles de 2.5 m
	o.en(Vector3.ZERO)
	var lw := 2.5
	var pw := lw * 8 + 1.0
	var pl := 50.0

	# fondo con lineas de carril
	o.caja("liso", Vector3(0, -2.0, 0), Vector3(pw, 0.05, pl), Color("5fb7c9"))
	for i in 8:
		o.caja("liso", Vector3(-pw / 2 + 0.5 + lw * (i + 0.5), -1.95, 0), Vector3(0.25, 0.02, pl - 4.0), Color("17324a"))
	for s in [-1, 1]:
		o.caja("liso", Vector3(s * pw / 2, -2.0, 0), Vector3(0.1, 2.0, pl), Color("8fd1dd"))
		o.caja("liso", Vector3(0, -2.0, s * pl / 2), Vector3(pw, 2.0, 0.1), Color("8fd1dd"))
	# corcheras: rojo en las orillas, azul y blanco al centro
	for i in 7:
		var x := -pw / 2 + 0.5 + lw * (i + 1)
		for k in 50:
			var col := Color("c81e32") if k < 5 or k > 44 else (Color("1d4fa3") if k % 2 == 0 else Color("f2f2f2"))
			o.cil("liso", Vector3(x, -0.08, -pl / 2 + 0.5 + k), 0.07, 0.07, 1.0, col, 8, Basis(Vector3.RIGHT, PI / 2))
	# bancos de salida numerados
	for i in 8:
		var x := -pw / 2 + 0.5 + lw * (i + 0.5)
		o.caja("liso", Vector3(x, 0, pl / 2 + 0.7), Vector3(0.6, 0.7, 0.7), Color("d9dde0"), true)
		o.caja("liso", Vector3(x, 0.7, pl / 2 + 0.6), Vector3(0.62, 0.06, 0.8), Color("1d4fa3"))
	# gradas a un lado
	for k in 7:
		o.caja("liso", Vector3(w / 2 - 2.0 - k * 0.0, k * 0.45, 0), Vector3(4.0 - k * 0.5, 0.45, d - 12.0), Color("8b1e2d") if k % 2 == 0 else Color("6d1824"), true)
	# banderines y marcador
	for k in 12:
		o.cil("liso", Vector3(-pw / 2 - 0.5 + 0.0, 2.2, -pl / 2 + 5 + k * 0.0), 0.01, 0.01, 0.01, Color.WHITE, 3)
	for s in [-1, 1]:
		for k in 14:
			o.caja("tela", Vector3(-pw / 2 + 1.0 + k * 1.5, 2.6, s * (pl / 2 - 5.0)), Vector3(0.5, 0.45, 0.02), [Color("c81e32"), Color("f2f2f2"), Color("1d4fa3")][k % 3], false, 2, Basis(Vector3.RIGHT, PI))
		o.cil("liso", Vector3(-pw / 2, 3.05, s * (pl / 2 - 5.0)), 0.01, 0.01, pw, Color("333333"), 4, Basis(Vector3.FORWARD, -PI / 2))
	o.caja("liso", Vector3(0, 5.0, -d / 2 + 0.15), Vector3(9.0, 3.0, 0.2), Color("111418"))
	o.caja("luz", Vector3(0, 5.6, -d / 2 + 0.27), Vector3(8.0, 1.6, 0.02), Color("ffb347"))
	for k in 8:
		o.caja("tela", Vector3(-w / 2 + 0.15, 6.0, -d / 2 + 8 + k * 6.3), Vector3(0.05, 3.2, 1.6), Color("8b1e2d"), false, 2)
	o.puerta(Vector3(0, 0, d / 2 - 0.06), 0, 2.2, 2.6)
	for z in [-18.0, 0.0, 18.0]:
		o.foco(Vector3(0, h - 1.5, z), Color("f4f7ff"), 2.4, 26)
	var nodo := o.fin()
	var agua := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(pw, pl)
	agua.mesh = pm
	agua.position.y = -0.12
	var am := ShaderMaterial.new()
	am.shader = load("res://demo/codigo/agua.gdshader")
	am.set_shader_parameter("ruido", m.mats.pasto.get_shader_parameter("ruido"))
	am.set_shader_parameter("hondo", Color("1f7f9a"))
	am.set_shader_parameter("claro", Color("6fd0df"))
	am.set_shader_parameter("cielo", Color("e6f2f5"))
	am.set_shader_parameter("escala", 0.25)
	am.set_shader_parameter("olas", 0.35)
	am.set_shader_parameter("alfa", 0.72)
	am.set_shader_parameter("lineas", 1.0)
	agua.material_override = am
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.add_child(agua)
	var carriles := []
	for i in 8:
		carriles.append(-pw / 2 + 0.5 + lw * (i + 0.5))
	return {"nodo": nodo, "carriles": carriles, "largo": pl, "marcas": {"entra": [Vector3(0, 0.05, d / 2 - 2.0), 0.0], "salida": [Vector3(carriles[3], 0.77, pl / 2 + 0.6), 0.0], "coach": [Vector3(carriles[5] + 1.6, 0.05, pl / 2 + 2.6), PI * 0.85]}}

## El río Charles con el embarcadero: agua, orillas con árboles, un puente de arcos
## y un cobertizo de ladrillo. Inspirado en el lugar, no lo copia.
static func rio(m: Mundo) -> Dictionary:
	var o := Obra.new("Rio", 31)
	var ancho := 120.0
	var largo := 900.0
	# orillas
	for s in [-1, 1]:
		o.en(Vector3.ZERO)
		o.caja("pasto", Vector3(s * (ancho / 2 + 30), -0.6, 0), Vector3(60, 1.2, largo), Color("76853f"), false, 0.45)
		o.caja("concreto", Vector3(s * (ancho / 2 + 0.8), -1.2, 0), Vector3(1.6, 1.4, largo), Color("8a8174"))
	# cobertizo de botes en la orilla
	o.en(Vector3(-ancho / 2 - 14, 0, -20))
	o.caja("ladrillo", Vector3(0, 0, 0), Vector3(18, 7, 30), Color("8a3a2a"), true, 0.45)
	for k in 3:
		o.caja("liso", Vector3(9.05, 0.5, -9 + k * 9), Vector3(0.1, 4.0, 6.0), Color("3a2a22"))
	for s in [-1, 1]:
		o.caja("liso", Vector3(s * 4.5, 7.0, 0), Vector3(10.5, 0.3, 31), Color("4d5a5e"), false, 0.8, Basis(Vector3.BACK, s * -0.55))
	o.caja("liso", Vector3(0, 7.6, 0), Vector3(1.2, 2.5, 1.2), Color("e9e4d8"))
	o.cil("liso", Vector3(0, 10.1, 0), 0.7, 0.05, 1.6, Color("2f5d4a"), 8)
	# muelle
	o.en(Vector3(-ancho / 2 + 2, 0, -20))
	o.caja("tablones", Vector3(0, -0.35, 0), Vector3(6, 0.3, 26), Color("7a6650"), true)
	# puente de arcos aguas abajo
	o.en(Vector3(0, 0, -260))
	for k in 5:
		var x := -ancho / 2 + 12 + k * 24.0
		for q in 9:
			var a := PI * q / 8.0
			o.caja("concreto", Vector3(x + cos(a) * 10.0, sin(a) * 6.0 - 0.5, 0), Vector3(2.4, 1.2, 9.0), Color("b6a58e"), false, 0.8, Basis(Vector3.BACK, a - PI / 2))
		o.caja("concreto", Vector3(x - 12.0, -2.0, 0), Vector3(4.0, 8.4, 9.0), Color("a8977f"))
	o.caja("concreto", Vector3(0, 6.4, 0), Vector3(ancho + 10, 1.0, 9.6), Color("c3b39b"))
	o.caja("liso", Vector3(0, 7.4, 4.6), Vector3(ancho + 10, 1.0, 0.4), Color("9a8b75"))
	o.caja("liso", Vector3(0, 7.4, -4.6), Vector3(ancho + 10, 1.0, 0.4), Color("9a8b75"))
	# boyas de la pista: 500 m en tres carriles
	o.en(Vector3.ZERO)
	for k in 26:
		for x in [-18.0, -6.0, 6.0, 18.0]:
			o.cil("liso", Vector3(x, -0.1, 230 - k * 20.0), 0.25, 0.25, 0.3, Color("e85d2a") if k % 5 == 0 else Color("f2f2f2"), 10)
	var nodo := o.fin()
	for s in [-1, 1]:
		for k in 66:
			m.arbol_de(nodo, Vector3(s * (ancho / 2 + 7 + (k * 7) % 19), -0.05, 420 - k * 12.5), [0.05, 0.3, 0.55, 0.2, 0.8][k % 5], 1.0 + 0.15 * (k % 3))
	var agua := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(ancho + 2, largo)
	agua.mesh = pm
	agua.position.y = -0.35
	var am := ShaderMaterial.new()
	am.shader = load("res://demo/codigo/agua.gdshader")
	am.set_shader_parameter("ruido", m.mats.pasto.get_shader_parameter("ruido"))
	am.set_shader_parameter("hondo", Color("142630"))
	am.set_shader_parameter("claro", Color("355058"))
	am.set_shader_parameter("cielo", Color("9fb2bb"))
	am.set_shader_parameter("causticas", 0.0)
	am.set_shader_parameter("escala", 0.05)
	am.set_shader_parameter("olas", 0.5)
	am.set_shader_parameter("alfa", 1.0)
	agua.material_override = am
	nodo.add_child(agua)
	return {"nodo": nodo, "carriles": [-12.0, 0.0, 12.0], "largo": 500.0, "inicio": 240.0, "marcas": {"entra": [Vector3(-ancho / 2 + 2, 0.0, -10), PI], "muelle": [Vector3(-ancho / 2 + 2, 0.0, -20), PI / 2]}}

## Cancha de básquetbol con gradas a los lados, inspirada en un gimnasio universitario
static func cancha(m: Mundo) -> Dictionary:
	var o := Obra.new("Cancha", 41)
	var w := 30.0
	var d := 44.0
	var h := 13.0
	o.piso(w, d, "losa", Color("8f8a82"), 0.6)
	o.techo(w, d, h, "yeso", Color("d8d4cc"))
	o.cuarto(w, d, h, [], [], [[13.9, 16.1, 0.0, 2.6]], [], "yeso", Color("d9d1c3"), 1.4, Color("8b1e2d"))
	# duela de la cancha 28 x 15 y lineas
	o.en(Vector3.ZERO)
	o.caja("piso", Vector3(0, 0.0, 0), Vector3(15.4, 0.04, 28.4), Color("d8a868"), false, 0.35)
	var blanco := Color("f4f1ea")
	for s in [-1, 1]:
		o.caja("liso", Vector3(s * 7.5, 0.041, 0), Vector3(0.06, 0.005, 28.0), blanco)
		o.caja("liso", Vector3(0, 0.041, s * 14.0), Vector3(15.0, 0.005, 0.06), blanco)
		o.caja("liso", Vector3(0, 0.041, s * (14.0 - 5.8)), Vector3(4.9, 0.005, 0.06), blanco)
		for x in [-2.45, 2.45]:
			o.caja("liso", Vector3(x, 0.041, s * (14.0 - 2.9)), Vector3(0.06, 0.005, 5.8), blanco)
		o.caja("liso", Vector3(0, 0.0405, s * (14.0 - 2.9)), Vector3(4.9, 0.004, 5.8), Color("8b1e2d"))
		# arco de tres puntos aproximado
		for k in 24:
			var a := PI * k / 23.0
			o.caja("liso", Vector3(cos(a) * 6.75, 0.041, s * (14.0 - 1.575 - sin(a) * 6.75)), Vector3(0.95, 0.005, 0.06), blanco, false, 0.8, Basis(Vector3.UP, atan2(s * cos(a), -sin(a))))
	o.caja("liso", Vector3(0, 0.041, 0), Vector3(15.0, 0.005, 0.06), blanco)
	o.cil("liso", Vector3(0, 0.041, 0), 1.8, 1.8, 0.004, Color("8b1e2d"), 32)
	# tableros
	for s in [-1, 1]:
		o.en(Vector3(0, 0, s * 14.6))
		o.cil("metal", Vector3(0, 0, s * 0.6), 0.12, 0.12, 3.4, Color("3a3d40"), 10)
		o.caja("metal", Vector3(0, 3.2, s * 0.25), Vector3(0.12, 0.12, 1.4), Color("3a3d40"))
		o.caja("vidrio", Vector3(0, 2.9, -s * 0.45), Vector3(1.8, 1.05, 0.04), Color(0.9, 0.95, 1.0, 0.35))
		o.caja("liso", Vector3(0, 3.05, -s * 0.47), Vector3(0.59, 0.45, 0.01), blanco)
	# gradas a los dos lados
	for s in [-1, 1]:
		for k in 9:
			o.en(Vector3.ZERO)
			o.caja("liso", Vector3(s * (9.0 + k * 0.7), k * 0.42, 0), Vector3(0.7, 0.42, 26.0), Color("8b1e2d") if k % 2 == 0 else Color("6d1824"), true)
	for k in 6:
		o.caja("tela", Vector3(-w / 2 + 0.15, 8.0, -15 + k * 6.0), Vector3(0.05, 3.2, 1.8), Color("8b1e2d"), false, 2)
	o.puerta(Vector3(0, 0, d / 2 - 0.06), 0, 2.2, 2.6)
	for z in [-14.0, -5.0, 5.0, 14.0]:
		o.foco(Vector3(0, h - 3.0, z), Color("fff4e0"), 3.4, 22)
	for k in 6:
		o.caja("luz", Vector3(0, h - 0.2, -15 + k * 6.0), Vector3(8.0, 0.1, 1.2), Color("fffaf0"))
	var nodo := o.fin()
	var aros := []
	for s in [-1, 1]:
		var aro := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.21
		tm.outer_radius = 0.24
		aro.mesh = tm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("e0561f")
		aro.material_override = mt
		aro.position = Vector3(0, 3.05, s * (14.6 - 0.45 - 0.45) - s * 0.0)
		aro.position.z = s * 13.7
		nodo.add_child(aro)
		aros.append(aro.position)
	return {"nodo": nodo, "aros": aros, "marcas": {"entra": [Vector3(0, 0.05, 20.0), 0.0], "centro": [Vector3(0, 0.05, 0), PI]}}

## Harvard Stadium: herradura de concreto con arcos alrededor del campo (1903).
## Las proporciones son aproximadas.
static func estadio(m: Mundo) -> Dictionary:
	var o := Obra.new("Estadio", 51)
	var campo_l := 110.0
	var campo_a := 50.0
	o.en(Vector3.ZERO)
	o.caja("pasto", Vector3(0, -0.05, 0), Vector3(campo_a + 30, 0.06, campo_l + 40), Color("76853f"), false, 0.45)
	o.caja("pasto", Vector3(0, 0.012, 0), Vector3(campo_a, 0.01, campo_l), Color("66783a"), false, 0.45)
	for k in 23:
		var z := -campo_l / 2 + 5.0 + k * 4.57
		o.caja("liso", Vector3(0, 0.02, z), Vector3(campo_a, 0.005, 0.12 if k % 2 == 0 else 0.06), Color("f2f2ea"))
	for s in [-1, 1]:
		o.caja("liso", Vector3(0, 0.019, s * (campo_l / 2 - 4.5)), Vector3(campo_a, 0.004, 9.0), Color("8b1e2d"))
		o.caja("liso", Vector3(s * campo_a / 2, 0.02, 0), Vector3(0.15, 0.005, campo_l), Color("f2f2ea"))
	# gradas de concreto en herradura: dos lados rectos y la curva en un extremo
	var conc := Color("8e877b")
	for k in 22:
		var y := k * 0.55
		var r := campo_a / 2 + 6.0 + k * 0.8
		for s in [-1, 1]:
			o.caja("concreto", Vector3(s * r, y, 10.0), Vector3(0.8, 0.55, campo_l + 10.0), conc.darkened(0.04 * (k % 2)), k == 0)
		for q in 20:
			var a := PI * (q + 0.5) / 20.0
			o.caja("concreto", Vector3(cos(a) * r, y, -campo_l / 2 - 6.0 - sin(a) * r * 0.9), Vector3(0.8, 0.55, r * PI / 20.0 + 0.3), conc.darkened(0.04 * (k % 2)), false, 0.8, Basis(Vector3.UP, -a + PI / 2))
	# la columnata de arcos en lo alto
	for s in [-1, 1]:
		var r := campo_a / 2 + 6.0 + 22 * 0.8
		for k in 30:
			var z := -campo_l / 2 + 4.0 + k * 4.1
			o.caja("concreto", Vector3(s * r, 12.1, z), Vector3(1.0, 4.0, 0.9), Color("9a9284"))
		o.caja("concreto", Vector3(s * r, 16.0, 10.0), Vector3(1.2, 1.0, campo_l + 10.0), Color("9a9284"))
	# porterias
	for s in [-1, 1]:
		o.en(Vector3(0, 0, s * (campo_l / 2 + 1.0)))
		o.cil("liso", Vector3(0, 0, 0), 0.1, 0.1, 3.05, Color("f0d24a"), 8)
		o.cil("liso", Vector3(-2.8, 3.05, 0), 0.07, 0.07, 5.6, Color("f0d24a"), 8, Basis(Vector3.FORWARD, -PI / 2))
		for x in [-2.8, 2.8]:
			o.cil("liso", Vector3(x, 3.05, 0), 0.07, 0.07, 6.0, Color("f0d24a"), 8)
	var nodo := o.fin()
	return {"nodo": nodo, "largo": campo_l, "marcas": {"entra": [Vector3(0, 0.05, 30.0), 0.0], "centro": [Vector3(0, 0.05, 0), 0.0]}}

## Pista de atletismo de 400 m con ocho carriles, pasto al centro y gradas en la recta.
static func pista(m: Mundo) -> Dictionary:
	var o := Obra.new("Pista", 61)
	var recta := 84.39
	var r0 := 36.5
	var ancho := 1.22
	o.en(Vector3.ZERO)
	o.caja("pasto", Vector3(0, -0.06, 0), Vector3(520, 0.06, 560), Color("76853f"), false, 0.45)
	var rojo := Color("8e3a2a")
	var nseg := 24
	for k in 8 + 1:
		var r := r0 + k * ancho
		# rectas
		for s in [-1, 1]:
			if k < 8:
				o.caja("tartan", Vector3(s * (r + ancho * 0.5), 0.0, 0), Vector3(ancho, 0.02, recta), rojo)
			o.caja("liso", Vector3(s * r, 0.022, 0), Vector3(0.05, 0.004, recta), Color("f2efe6"))
		# curvas
		for c in [-1, 1]:
			for q in nseg:
				var a := PI * (q + 0.5) / nseg
				var p := Vector3(cos(a) * (r + ancho * 0.5), 0.0, c * (recta / 2 + sin(a) * (r + ancho * 0.5)))
				if k < 8:
					o.caja("tartan", p, Vector3(ancho, 0.02, (r + ancho) * PI / nseg + 0.05), rojo, false, 0.8, Basis(Vector3.UP, -c * a + PI / 2 * (1 - c)))
				var pl := Vector3(cos(a) * r, 0.022, c * (recta / 2 + sin(a) * r))
				o.caja("liso", pl, Vector3(0.05, 0.004, r * PI / nseg + 0.02), Color("f2efe6"), false, 0.8, Basis(Vector3.UP, -c * a + PI / 2 * (1 - c)))
	# gradas en la recta principal
	for k in 8:
		o.caja("liso", Vector3(r0 + 8 * ancho + 4.0 + k * 0.8, k * 0.45, 0), Vector3(0.8, 0.45, 70.0), Color("8b1e2d") if k % 2 == 0 else Color("6d1824"), true)
	# caseta de jueces, bancas y vallas junto a la recta
	for k in 9:
		o.caja("liso", Vector3(r0 + 8 * ancho + 1.6, 0.0, -34.0 + k * 8.5), Vector3(0.06, 1.0, 0.06), Color("e9e4d8"))
		o.caja("liso", Vector3(r0 + 8 * ancho + 1.6, 0.95, -34.0 + k * 8.5 + 4.2), Vector3(0.05, 0.06, 8.5), Color("e9e4d8"))
	for k in 4:
		o.caja("tablones", Vector3(r0 - 3.0, 0.42, -24.0 + k * 9.0), Vector3(0.4, 0.05, 2.4), Color("a88a62"))
		for q in [-1.0, 1.0]:
			o.caja("metal", Vector3(r0 - 3.0, 0.0, -24.0 + k * 9.0 + q), Vector3(0.34, 0.42, 0.06), Color("8a8f94"))
	# meta al final de la recta principal
	o.caja("liso", Vector3(r0 + 4 * ancho, 0.025, -recta / 2), Vector3(8 * ancho, 0.006, 0.1), Color("f2efe6"))
	var nodo := o.fin()
	# bosque de otono alrededor, en dos filas, para que el horizonte no quede vacio
	for k in 84:
		var a := TAU * k / 84.0
		var lejos := 1.0 + 0.16 * (k % 3) + 0.05 * (k % 5)
		m.arbol_de(nodo, Vector3(cos(a) * 78.0 * lejos, -0.05, sin(a) * 128.0 * lejos), [0.05, 0.3, 0.55, 0.2, 0.8][k % 5], 1.0 + 0.12 * (k % 4))
	return {"nodo": nodo, "recta": recta, "radio": r0, "carril": ancho, "marcas": {"entra": [Vector3(r0 + 10, 0.05, 10), PI / 2]}}

## Sala de ergometros de la casa de botes: madera, ventanas al rio, botes colgados y cuatro maquinas
static func ergometros(m: Mundo) -> Dictionary:
	var o := Obra.new("Ergometros", 71)
	var w := 12.0
	var d := 9.0
	var h := 4.2
	o.piso(w, d, "tablones", Color("8a6a48"), 0.6)
	o.techo(w, d, h, "tablones", Color("a5835a"))
	o.cuarto(w, d, h, [[1.2, 3.6, 0.9, 3.2, "ventana", 0], [4.8, 7.2, 0.9, 3.2, "ventana", 0], [8.4, 10.8, 0.9, 3.2, "ventana", 0]], [], [], [], "ladrillo", Color("9a5a42"), 0.0)
	exterior(o, m, [Vector3(0, 0, -d / 2 - 9)])
	for k in 5:
		o.en(Vector3(0, 0, -d / 2 + 0.9 + k * 1.8))
		o.caja("roble", Vector3(0, h - 0.32, 0), Vector3(w, 0.3, 0.18), Color("6f4a32"))
	# botes en sus soportes, contra la pared del fondo
	for k in 3:
		o.en(Vector3(0, 0, 0))
		o.cil("liso", Vector3(-4.6, 1.0 + k * 0.85, d / 2 - 0.65), 0.21, 0.21, 9.2, [Color("8b1e2d"), Color("e9e4d8"), Color("8b1e2d")][k], 18, Basis(Vector3.FORWARD, PI / 2))
		for x in [-3.0, 0.0, 3.0]:
			o.caja("metal", Vector3(x, 0.72 + k * 0.85, d / 2 - 0.45), Vector3(0.06, 0.05, 0.75), Color("5b5f63"))
	for x in [-3.0, 0.0, 3.0]:
		o.caja("metal", Vector3(x, 0.0, d / 2 - 0.16), Vector3(0.08, 3.2, 0.08), Color("5b5f63"))
	# remos parados en la esquina
	for k in 7:
		o.en(Vector3(-w / 2 + 0.35, 0, 1.2 + k * 0.22), 0.0)
		o.cil("liso", Vector3(0, 0.05, 0), 0.022, 0.022, 3.3, Color("e9e4d8"), 8, Basis(Vector3.BACK, 0.05))
		o.caja("liso", Vector3(-0.14, 2.95, 0), Vector3(0.02, 0.5, 0.2), Color("8b1e2d"))
	for x in [-3.3, 0.0, 3.3]:
		o.lampara_techo(Vector3(x, h - 0.1, -0.6), 0.24, 0.7, 1.1, 7.0)
	o.reloj(Vector3(w / 2 - 0.02, 2.7, 0), PI / 2, 17, 20, 0.28)
	for x in [-3.5, 0.0, 3.5]:
		o.foco(Vector3(x, 2.9, -3.2), Color("eef2ff"), 1.5, 8.0)      # claridad de las ventanas
	var maquinas := []
	for k in 4:
		var x := -3.6 + k * 2.4
		o.sombra(Vector3(x, 0.03, 0.0), 0.0, 0.7, 2.4, 0.22)
		maquinas.append(x)
	var nodo := o.fin()
	return {"nodo": nodo, "maquinas": maquinas, "marcas": {"entra": [Vector3(4.6, 0.05, 3.0), PI / 2]}}

## Salon de clases en gradas: seis filas con pasillo a cada lado, pizarron de tres hojas y mesa del profesor.
static func aula(m: Mundo) -> Dictionary:
	var o := Obra.new("Aula", 71)
	var w := 15.0
	var d := 15.0
	var h := 6.0
	var esc := 0.17
	o.piso(w, d, "piso", Color("a77a52"))
	o.techo(w, d, h, "yeso", Color("ece6d8"))
	o.cuarto(w, d, h, [], [], [], [[1.2, 3.6, 2.6, 5.2, "ventana", 2], [5.4, 7.8, 2.6, 5.2, "ventana", 2], [9.6, 12.0, 2.6, 5.2, "ventana", 2]], "yeso", Color("d9cfb8"), 1.5, Color("6f4a32"))
	o.puerta(Vector3(w / 2 - 0.06, 0, -5.2), -PI / 2, 1.1, 2.2)
	# gradas
	var asientos := []
	for f in 6:
		var z := -1.6 + f * 1.45
		var y := f * esc
		o.en(Vector3.ZERO)
		if f > 0:
			o.caja("piso", Vector3(0, 0.0, z + 0.32 + (d / 2 - z) * 0.0), Vector3(w - 3.4, y + 0.02, 1.47), Color("8f6644"), true, 0.45)
		# mesa corrida
		o.caja("roble", Vector3(0, y + 0.70, z - 0.30), Vector3(w - 4.0, 0.045, 0.46), Color("8a6246"))
		o.caja("roble", Vector3(0, y + 0.02, z - 0.50), Vector3(w - 4.0, 0.68, 0.04), Color("6b452e"), true)
		for k in 9:
			var x := -4.8 + k * 1.2
			o.silla(Vector3(x, y + 0.02, z + 0.28), 0.0, Color("5e3d27"), Color("3c4a5c"))
			asientos.append([Vector3(x, y + 0.05, z + 0.28), 0.0, f, k])
			if (k * 7 + f * 5) % 3 != 0:
				o.en(Vector3(x, y + 0.745, z - 0.32))
				if (k + f) % 2 == 0:
					o.caja("liso", Vector3(0, 0, 0), Vector3(0.22, 0.012, 0.3), [Color("f4efe2"), Color("e6d9b8"), Color("33415c")][(k + f) % 3])
				else:
					o.caja("metal", Vector3(0, 0, 0.02), Vector3(0.32, 0.014, 0.22), Color("9aa0a5"))
					o.caja("metal", Vector3(0, 0.0, -0.1), Vector3(0.32, 0.21, 0.01), Color("9aa0a5"), false, 1, Basis(Vector3.RIGHT, -0.25))
					o.caja("luz", Vector3(0, 0.012, -0.093), Vector3(0.29, 0.18, 0.004), Color("6f86a8"), false, 1, Basis(Vector3.RIGHT, -0.25))
	# pasillos con rampa a cada lado
	for s in [-1, 1]:
		o.en(Vector3.ZERO)
		var largo := 1.45 * 5 + 1.2
		var sube := atan2(esc * 5, 1.45 * 5)
		o.caja("tela", Vector3(s * (w / 2 - 0.87), -0.05, -0.9 + largo * 0.5), Vector3(1.66, 0.06, largo), Color("5b1f26"), true, 1.5, Basis(Vector3.RIGHT, -sube))
	# al frente: tarima, pizarron, mesa y reloj
	o.en(Vector3.ZERO)
	o.caja("piso", Vector3(-0.6, 0, -6.2), Vector3(11.0, 0.14, 2.4), Color("8f6644"), true, 0.45)
	o.caja("roble", Vector3(-0.6, 1.05, -7.42), Vector3(9.4, 2.1, 0.06), Color("5e3d27"))
	for k in 3:
		o.caja("liso", Vector3(-3.7 + k * 3.1, 1.15, -7.38), Vector3(3.0, 1.9, 0.03), Color("26382f"))
	o.caja("roble", Vector3(-0.6, 1.0, -7.3), Vector3(9.4, 0.05, 0.14), Color("6f4a32"))
	o.escritorio(Vector3(2.6, 0.14, -6.0), PI, 1.7, 0.75)
	o.en(Vector3(-2.9, 0.14, -5.7))
	o.caja("roble", Vector3.ZERO, Vector3(0.62, 1.1, 0.46), Color("6b452e"), true)
	o.caja("roble", Vector3(0, 1.1, 0.02), Vector3(0.7, 0.04, 0.54), Color("8a6246"), false, 0.8, Basis(Vector3.RIGHT, 0.18))
	o.reloj(Vector3(5.6, 3.4, -7.43), 0, 10, 10, 0.24)
	for x in [-4.6, 0.0, 4.6]:
		for z in [-4.0, 0.6, 5.0]:
			o.lampara_techo(Vector3(x, h - 0.9, z), 0.3, 0.9, 1.0 if (x == 0.0) else 0.0, 11.0)
	for x in [-3.6, 2.4]:
		o.en(Vector3(x, h - 1.4, -4.4))
		o.foco(Vector3.ZERO, Color("fff0d6"), 2.6, 9.0)
	exterior(o, m, [Vector3(-17, 0, 0)])
	var nodo := o.fin()
	var pz := []
	for k in 3:
		var l := Label3D.new()
		l.font = load("res://demo/fuentes/GoudyBookletter1911.otf")
		l.font_size = 96
		l.pixel_size = 0.0040
		l.width = 680
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Color("e9efe6")
		l.outline_size = 0
		l.position = Vector3(-3.7 + k * 3.1, 2.1, -7.34)
		nodo.add_child(l)
		pz.append(l)
	return {"nodo": nodo, "asientos": asientos, "pizarra": pz, "marcas": {"entra": [Vector3(w / 2 - 1.1, 0.05, -5.2), PI / 2], "sale": [Vector3(w / 2 - 0.7, 0.05, -5.2), PI / 2], "profe": [Vector3(-0.9, 0.19, -6.35), PI], "atras": [Vector3(6.4, 1.0, 6.4), 0.0]}}

## Sala de lectura de Widener: boveda de casetones, columnas, mesas largas con lampara y miles de libros.
static func biblioteca(m: Mundo) -> Dictionary:
	var o := Obra.new("Biblioteca", 81)
	var w := 14.0
	var d := 34.0
	var h := 9.0
	var piedra := Color("d8ceb9")
	o.piso(w, d, "losa", Color("9a8a74"), 0.4)
	o.cuarto(w, d, h, [], [[3.0, 5.4, 3.4, 7.6, "ventana", 0], [9.4, 11.8, 3.4, 7.6, "ventana", 0], [15.8, 18.2, 3.4, 7.6, "ventana", 0], [22.2, 24.6, 3.4, 7.6, "ventana", 0], [28.6, 31.0, 3.4, 7.6, "ventana", 0]], [[5.9, 8.1, 0.0, 3.2]], [], "yeso", piedra, 0.5, Color("6f4a32"))
	# boveda de canon con casetones
	var n := 14
	for q in n:
		var a := PI * (q + 0.5) / n
		var r := w / 2 + 0.1
		o.en(Vector3.ZERO)
		o.caja("yeso", Vector3(cos(a) * r, h + sin(a) * r * 0.62, 0), Vector3(r * PI / n + 0.12, 0.2, d + 0.4), Color("e9e1cf"), false, 0.4, Basis(Vector3.BACK, a - PI / 2))
	for k in 11:
		var z := -d / 2 + 1.6 + k * (d - 3.2) / 10
		for q in n:
			var a := PI * (q + 0.5) / n
			var r := w / 2 - 0.05
			o.caja("yeso", Vector3(cos(a) * r, h + sin(a) * r * 0.62, z), Vector3(r * PI / n + 0.08, 0.16, 0.42), Color("d3c7ab"), false, 0.4, Basis(Vector3.BACK, a - PI / 2))
	for z in [-d / 2, d / 2]:
		for i in 9:
			var t := (i + 0.5) / 9.0
			o.caja("yeso", Vector3(0, h + i * 0.5, z), Vector3(w * sqrt(maxf(0.0, 1.0 - t * t)), 0.52, 0.25), piedra, false, 0.4)
	# libreros en los dos muros y pilastras
	for k in 5:
		var z := -d / 2 + 3.4 + k * 6.6
		for s in [-1, 1]:
			for q in 3:
				o.librero(Vector3(s * (w / 2 - 0.2), 0, z - 1.35 + q * 1.35), s * PI / 2, 1.3, 2.7, Color("5e3d27"))
	for k in 6:
		var z := -d / 2 + 0.6 + k * 6.55
		for s in [-1, 1]:
			o.en(Vector3(s * (w / 2 - 0.16), 0, z))
			o.caja("yeso", Vector3.ZERO, Vector3(0.36, h, 0.9), Color("cbbf a3".replace(" ", "")), false, 0.4)
			o.caja("yeso", Vector3(0, h - 0.5, 0), Vector3(0.62, 0.5, 1.2), Color("d9cfb8"), false, 0.4)
	# mesas de lectura
	var asientos := []
	for k in 6:
		for f in 2:
			var p := Vector3((f - 0.5) * 6.0, 0, 11.6 - k * 4.4)
			o.mesa(p, 0, 4.2, 1.3, 0.76, Color("6b452e"))
			for s in [-1, 1]:
				for q in 4:
					var sp := p + Vector3(-1.5 + q * 1.0, 0, s * 0.92)
					o.silla(sp, 0.0 if s > 0 else PI, Color("4a3020"), Color("5b1f26"))
					asientos.append([sp + Vector3(0, 0.05, 0), 0.0 if s > 0 else PI, k, f, q])
					if (k * 3 + f * 5 + q * 7 + s) % 4 != 0:
						o.en(p + Vector3(-1.5 + q * 1.0, 0.76, s * 0.36))
						o.caja("liso", Vector3.ZERO, Vector3(0.36, 0.022, 0.25), Color("f0e8d4"))
						o.caja("liso", Vector3(0.0, 0.022, 0), Vector3(0.006, 0.004, 0.25), Color("b7a98c"))
			for q in 2:
				o.en(p + Vector3(-1.0 + q * 2.0, 0.76, 0))
				o.cil("laton", Vector3.ZERO, 0.1, 0.08, 0.02, Color("b88a3f"), 14)
				o.cil("laton", Vector3(0, 0.02, 0), 0.012, 0.012, 0.3, Color("b88a3f"), 8)
				o.caja("luz", Vector3(0, 0.305, 0), Vector3(0.34, 0.02, 0.1), Color("ffe6b4"))
				o.caja("liso", Vector3(0, 0.32, 0), Vector3(0.42, 0.075, 0.17), Color("1f5a3c"))
	for z in [-12.0, -4.0, 4.0, 12.0]:
		o.en(Vector3(0, 0, z))
		o.foco(Vector3(0, 6.0, 0), Color("ffd8a4"), 2.4, 13.0)
		o.cil("laton", Vector3(0, 6.6, 0), 0.02, 0.02, h - 1.0, Color("8d6a30"), 6)
		o.cil("laton", Vector3(0, 6.5, 0), 0.8, 0.8, 0.05, Color("8d6a30"), 24, Basis.IDENTITY, false)
		for i in 10:
			var a: float = TAU * i / 10
			o.cil("luz", Vector3(cos(a) * 0.8, 6.55, sin(a) * 0.8), 0.07, 0.05, 0.16, Color("ffe6b4"), 8)
	# mostrador al fondo
	o.en(Vector3(0, 0, -d / 2 + 1.7))
	o.caja("roble", Vector3.ZERO, Vector3(4.4, 1.05, 0.7), Color("5e3d27"), true)
	o.caja("roble", Vector3(0, 1.05, 0), Vector3(4.6, 0.05, 0.85), Color("8a6246"))
	o.puerta(Vector3(0, 0, d / 2 - 0.06), 0, 2.0, 3.1)
	o.en(Vector3.ZERO)
	return {"nodo": o.fin(), "asientos": asientos, "marcas": {"entra": [Vector3(0, 0.05, d / 2 - 1.6), 0.0], "sale": [Vector3(0, 0.05, d / 2 - 0.9), PI], "mostrador": [Vector3(0, 0.05, -d / 2 + 0.9), PI]}}
