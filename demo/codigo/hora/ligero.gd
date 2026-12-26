extends Node3D
class_name Ligero
## Lo que cuesta dibujar el campus en el teléfono, sin que se note: el suelo va en dos grupos en vez de 89 placas sueltas
## y la gente que está lejos no hace sombra. Cada dibujo que se ahorra son milisegundos de cada cuadro.

const CERCA := 85.0              # el mismo límite que usan las placas del juego grande
const SOMBRA := 17.0
var u: UnDia
var _placas := PackedVector3Array()
var _suelo := []                 # [cerca, lejos]
var _antes := PackedByteArray()
var _t := 0.0
var _g := {}                     # persona -> sus mallas que sí hacen sombra
var _con := {}                   # persona -> si ahora hace sombra

static func crear(x: UnDia) -> Ligero:
	var l := Ligero.new()
	l.u = x
	l.name = "Ligero"
	x.d.m.add_child(l)
	l._junta_suelo()
	return l

func _junta_suelo() -> void:
	var mallas := [null, null]
	for c in u.d.m.get_children():
		if c is MeshInstance3D and c.mesh is PlaneMesh and c.material_override == u.d.m.mats.get("_terreno"):
			var k := 0 if c.visibility_range_end > 0.0 else 1
			mallas[k] = c.mesh
			if k == 0:
				_placas.append(c.position)
			c.queue_free()
	if _placas.is_empty():
		return
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mallas[k]
		mm.instance_count = _placas.size()
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-2000, -4, -2000), Vector3(4000, 40, 4000))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = u.d.m.mats["_terreno"]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_suelo.append(mm)
	acomoda(u.j.global_position)

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or not is_visible_in_tree():
		return
	_t = 0.3
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	acomoda(c.global_position)
	_sombras(c.global_position)

func acomoda(p: Vector3) -> void:
	if _suelo.is_empty():
		return
	var ya := PackedByteArray()
	ya.resize(_placas.size())
	for i in _placas.size():
		ya[i] = 0 if Vector2(_placas[i].x - p.x, _placas[i].z - p.z).length() < CERCA else 1
	if ya == _antes:
		return
	_antes = ya
	var n := [0, 0]
	for i in _placas.size():
		var k := ya[i]
		_suelo[k].set_instance_transform(n[k], Transform3D(Basis.IDENTITY, _placas[i]))
		n[k] += 1
	for k in 2:
		_suelo[k].visible_instance_count = n[k]

func _sombras(p: Vector3) -> void:
	# un montón de hojas lejano no necesita sombra
	for x in u.montones.get_children():
		if x is GeometryInstance3D:
			var c := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if x.global_position.distance_to(p) < 24.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if x.cast_shadow != c:
				x.cast_shadow = c
	var todos: Array = u.d.gente.lista.map(func(e): return e.p)
	todos.append_array(u.d.actores.values())
	for x in todos:
		if not is_instance_valid(x) or not x.visible:
			continue
		var si: bool = x.global_position.distance_to(p) < SOMBRA
		if _con.get(x, true) == si:
			continue
		_con[x] = si
		if not si:
			_g[x] = x.find_children("*", "GeometryInstance3D", true, false).filter(func(n): return n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		for n in _g.get(x, []):
			if is_instance_valid(n):
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if si else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
