extends Node3D
class_name ArbolesCerca
## Solo los árboles junto a ti se dibujan completos (13 mil triángulos cada uno); los demás van en versión ligera (mil).
## La sombra siempre la hace la ligera. En el teléfono esto baja de 2.6 a menos de 1 millón los triángulos por cuadro.

const ENTRA := 46.0
const SALE := 54.0
const CELDA := 24.0
var _a := []                     # [posición, tipo, MultiMesh ligero, índice, transform local, transform de mundo, color]
var _celdas := {}
var _cerca := {}                 # árbol -> true
var _mm := []                    # por tipo: MultiMesh completo
var _lista := [[], [], []]       # por tipo: qué árbol ocupa cada lugar
var _t := 0.0

static func crear(m: Node3D, grupos: Dictionary, mallas: Array, ligeras: Array) -> ArbolesCerca:
	var x := ArbolesCerca.new()
	x.name = "Arboles"
	m.add_child(x)
	for k in grupos:
		var tipo: int = k[2]
		var ts: Array = grupos[k][0]
		var cs: Array = grupos[k][1]
		var c := Vector3.ZERO
		for t in ts:
			c += t.origin
		c /= ts.size()
		var mm := x._nuevo(ligeras[tipo], ts.size())
		var n := x._pon(mm, true)
		n.position = c
		n.visibility_range_end = 420.0
		for i in ts.size():
			var t: Transform3D = ts[i]
			var l := t
			l.origin -= c
			mm.set_instance_transform(i, l)
			mm.set_instance_custom_data(i, cs[i])
			mm.set_instance_color(i, Color.WHITE)
			var q := Vector2i(floori(t.origin.x / CELDA), floori(t.origin.z / CELDA))
			if not x._celdas.has(q):
				x._celdas[q] = []
			x._celdas[q].append(x._a.size())
			x._a.append([t.origin, tipo, mm, i, l, t, cs[i]])
	for tipo in 3:
		var mm := x._nuevo(mallas[tipo], 48)
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-2000, -10, -2000), Vector3(4000, 60, 4000))
		x._mm.append(mm)
		x._pon(mm, false)
	# la sombra de los que están cerca la hace su versión ligera, que ahí no se ve
	for tipo in 3:
		var mm := x._nuevo(ligeras[tipo], 48)
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-2000, -10, -2000), Vector3(4000, 60, 4000))
		x._mm.append(mm)
		x._pon(mm, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return x

func _nuevo(malla: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = n
	return mm

func _pon(mm: MultiMesh, sombra: bool) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or not is_visible_in_tree():
		return
	_t = 0.22
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	acomoda(c.global_position)

func acomoda(p: Vector3) -> void:
	for i in _cerca.keys():
		var o: Vector3 = _a[i][0]
		if Vector2(o.x - p.x, o.z - p.z).length() > SALE:
			_suelta(i)
	var r := ceili(ENTRA / CELDA)
	var q := Vector2i(floori(p.x / CELDA), floori(p.z / CELDA))
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			for i in _celdas.get(q + Vector2i(x, y), []):
				if _cerca.has(i):
					continue
				var o: Vector3 = _a[i][0]
				if Vector2(o.x - p.x, o.z - p.z).length() < ENTRA:
					_toma(i)

func _toma(i: int) -> void:
	var a: Array = _a[i]
	var l: Array = _lista[a[1]]
	if l.size() >= 48:
		return
	_cerca[i] = true
	var k := l.size()
	l.append(i)
	for mm in [_mm[a[1]], _mm[a[1] + 3]]:
		mm.set_instance_transform(k, a[5])
		mm.set_instance_custom_data(k, a[6])
		mm.set_instance_color(k, Color.WHITE)
		mm.visible_instance_count = l.size()
	(a[2] as MultiMesh).set_instance_transform(a[3], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), a[4].origin))

func _suelta(i: int) -> void:
	var a: Array = _a[i]
	var l: Array = _lista[a[1]]
	_cerca.erase(i)
	var k := l.find(i)
	var u: int = l.pop_back()
	if u != i:
		l[k] = u
		for mm in [_mm[a[1]], _mm[a[1] + 3]]:
			mm.set_instance_transform(k, _a[u][5])
			mm.set_instance_custom_data(k, _a[u][6])
	for mm in [_mm[a[1]], _mm[a[1] + 3]]:
		mm.visible_instance_count = l.size()
	(a[2] as MultiMesh).set_instance_transform(a[3], a[4])
