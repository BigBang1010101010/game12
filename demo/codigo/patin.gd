extends RefCounted
class_name Patin
## Scooter electrico plegable: se saca y se guarda donde sea. Color, tabla y luz a tu gusto.
## Partida.v.patin = {"color": "c8102e", "tabla": 0, "luz": "fff1d0"}

const COLORES := [["b3202e", "Carmesí"], ["1f1f22", "Negro mate"], ["e9e5da", "Hueso"], ["2f6d7a", "Petróleo"], ["d9a441", "Mostaza"], ["6a4c93", "Uva"], ["3f7d4e", "Bosque"], ["e07a5f", "Coral"]]
const TABLAS := ["Lija negra", "Cuadros", "Rayas", "Estrellas"]

## Los de siempre y los que te has ganado
static func colores() -> Array:
	const N := {"2f6a5a": "Camioneta", "c0703a": "Cobre", "8fd0e8": "Cielo", "f2efe6": "Nieve"}
	return COLORES + Partida.v.get("pinturas", []).map(func(c): return [c, N.get(c, "Tuyo")])

static func tengo() -> bool:
	return Partida.v.has("patin")

static func crear(cfg := {}) -> Node3D:
	var c: Dictionary = cfg if not cfg.is_empty() else Partida.v.get("patin", {})
	var col := Color(str(c.get("color", "b3202e")))
	var neg := Color("1b1b1d")
	var o := Obra.new("Patin", 5)
	o.en(Vector3.ZERO)
	# tabla con cantos de color y lija
	o.caja("liso", Vector3(0, 0.115, 0.05), Vector3(0.20, 0.045, 0.80), col)
	o.caja("metal", Vector3(0, 0.105, 0.05), Vector3(0.12, 0.02, 0.84), Color("5a5d61"))
	var t := int(c.get("tabla", 0))
	o.caja("liso", Vector3(0, 0.161, 0.05), Vector3(0.18, 0.006, 0.74), Color("232326"))
	for i in 12:
		var z := -0.29 + i * 0.062
		if t == 1:
			o.caja("liso", Vector3(-0.036 if i % 2 else 0.036, 0.1645, z), Vector3(0.07, 0.004, 0.06), col.lightened(0.25))
		elif t == 2 and i % 2 == 0:
			o.caja("liso", Vector3(0, 0.1645, z), Vector3(0.14, 0.004, 0.025), col.lightened(0.2))
		elif t == 3 and i % 3 == 1:
			for k in 2:
				o.caja("laton", Vector3((k - 0.5) * 0.07, 0.1645, z), Vector3(0.028, 0.004, 0.028), Color("f1d58a"), false, 0.8, Basis(Vector3.UP, PI / 4 * k))
	# cuello, columna inclinada y manubrio
	var inc := Basis(Vector3.RIGHT, 0.20)
	o.caja("liso", Vector3(0, 0.13, -0.40), Vector3(0.10, 0.09, 0.17), col, false, 0.8, Basis(Vector3.RIGHT, 0.35))
	o.cil("liso", Vector3(0, 0.16, -0.50), 0.027, 0.024, 0.86, neg, 16, inc)
	o.cil("liso", Vector3(0, 0.30, -0.472), 0.031, 0.031, 0.20, col, 16, inc)
	var man := Vector3(0, 1.0, -0.33)
	o.cil("metal", man + Vector3(-0.25, 0, 0), 0.013, 0.013, 0.50, Color("8d9094"), 10, Basis(Vector3.FORWARD, PI / 2))
	for s in [-1, 1]:
		o.cil("liso", man + Vector3(0.14 if s > 0 else -0.26, 0, 0), 0.019, 0.019, 0.12, neg, 12, Basis(Vector3.FORWARD, PI / 2))
		o.caja("metal", man + Vector3(s * 0.16, -0.012, -0.045), Vector3(0.09, 0.008, 0.012), Color("b9bcc0"))
	o.caja("liso", man + Vector3(0, 0.0, 0.0), Vector3(0.075, 0.035, 0.05), neg)
	o.caja("luz", man + Vector3(0, 0.036, 0.004), Vector3(0.045, 0.002, 0.028), Color("9fe0c0"))
	# faro, luz trasera, salpicaderas
	o.cil("liso", Vector3(0, 0.80, -0.405), 0.034, 0.030, 0.05, neg, 14, Basis(Vector3.RIGHT, -PI / 2))
	o.cil("luz", Vector3(0, 0.80, -0.452), 0.024, 0.024, 0.006, Color(str(c.get("luz", "fff1d0"))), 14, Basis(Vector3.RIGHT, -PI / 2))
	o.caja("luz", Vector3(0, 0.215, 0.585), Vector3(0.07, 0.022, 0.01), Color("ff4a3a"))
	for z in [-0.56, 0.52]:
		for k in 5:
			var a := -0.75 + k * 0.38
			o.caja("liso", Vector3(0, 0.105 + cos(a) * 0.135, z + sin(a) * 0.135), Vector3(0.062, 0.008, 0.058), neg if z > 0 else col, false, 0.8, Basis(Vector3.RIGHT, a))
	# pata y cable
	o.cil("liso", Vector3(0.022, 0.22, -0.50), 0.006, 0.006, 0.74, Color("0e0e10"), 6, Basis(Vector3.RIGHT, 0.17))
	var n := o.fin()
	n.name = "Patin"
	for x in n.find_children("*", "ReflectionProbe", true, false):
		x.queue_free()
	# ruedas aparte: giran
	for z in [-0.56, 0.52]:
		var r := Obra.new("Rueda", 3)
		var eje := Basis(Vector3.FORWARD, PI / 2)
		r.cil("liso", Vector3(-0.024, 0, 0), 0.105, 0.105, 0.048, Color("17171a"), 28, eje)
		r.cil("metal", Vector3(-0.027, 0, 0), 0.066, 0.066, 0.054, Color("9b9ea2"), 18, eje)
		for k in 5:
			var a := TAU * k / 5.0
			r.caja("liso", Vector3(0, sin(a) * 0.04 - 0.008, cos(a) * 0.04), Vector3(0.058, 0.016, 0.03), Color("2a2a2d"), false, 0.8, Basis(Vector3.RIGHT, -a))
		var rn := r.fin()
		for x in rn.find_children("*", "ReflectionProbe", true, false):
			x.queue_free()
		rn.name = "Rueda%d" % int(z > 0)
		rn.position = Vector3(0, 0.105, z)
		n.add_child(rn)
	return n

## Las manos van al manubrio: dos huesos por brazo, resueltos despues de la animacion.
class Manos extends SkeletonModifier3D:
	var obj: Array[Node3D] = []      # izquierda, derecha
	var fuerza := 0.0
	func _process_modification_with_delta(_dt: float) -> void:
		var e := get_skeleton()
		if e == null or fuerza < 0.01:
			return
		for i in 2:
			var l: String = ["l", "r"][i]
			var ih := e.find_bone("upperarm_" + l)
			var ic := e.find_bone("lowerarm_" + l)
			var im := e.find_bone("hand_" + l)
			if ih < 0 or ic < 0 or im < 0 or obj.size() < 2:
				return
			var ph := e.get_bone_global_pose(ih)
			var pc := e.get_bone_global_pose(ic)
			var pm := e.get_bone_global_pose(im)
			var meta: Vector3 = e.global_transform.affine_inverse() * obj[i].global_position
			meta = pm.origin.lerp(meta, fuerza)
			var a := ph.origin.distance_to(pc.origin)
			var b := pc.origin.distance_to(pm.origin)
			var v := meta - ph.origin
			var d := clampf(v.length(), 0.05, (a + b) * 0.995)
			var dir := v.normalized()
			# el codo cae hacia abajo y afuera
			var polo := Vector3(0.35 if i == 0 else -0.35, -1.0, -0.15)
			polo = (polo - dir * polo.dot(dir)).normalized()
			var ca := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
			var codo := ph.origin + dir * (a * ca) + polo * (a * sqrt(1.0 - ca * ca))
			_gira(e, ih, ph, pc.origin - ph.origin, codo - ph.origin)
			pc = e.get_bone_global_pose(ic)
			pm = e.get_bone_global_pose(im)
			_gira(e, ic, pc, pm.origin - pc.origin, meta - pc.origin)
	func _gira(e: Skeleton3D, i: int, p: Transform3D, de: Vector3, a: Vector3) -> void:
		var q := Quaternion(de.normalized(), a.normalized())
		p.basis = Basis(q) * p.basis
		e.set_bone_global_pose(i, p)
