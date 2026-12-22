extends SceneTree
## Quita de las caras los adornos sueltos que traian (collares, cuellos de camisa): islas de malla que
## quedan completas por debajo del cuello. godot --headless --script tools/islas.gd -- [ver]
func _initialize() -> void:
	var ver := "ver" in OS.get_cmdline_user_args()
	var av: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://demo/rostros/rostros.json")).avatares
	for n in av:
		var tope := 1.535 if av[n].g == "m" else 1.345
		var ruta := "res://demo/rostros/mallas/rostro_%s.res" % n
		var am: ArrayMesh = load(ruta)
		var quita := 0
		var im := ImporterMesh.new()
		im.set_blend_shape_mode(am.blend_shape_mode)
		for f in am.get_blend_shape_count():
			im.add_blend_shape(am.get_blend_shape_name(f))
		for s in am.get_surface_count():
			var a := am.surface_get_arrays(s)
			if am.surface_get_name(s) in ["rostro", "mechon"]:
				quita += _limpia(a, tope, n, am.surface_get_name(s))
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, am.surface_get_blend_shape_arrays(s), {}, null, am.surface_get_name(s))
		if quita == 0 or ver:
			continue
		im.generate_lods(60, 25, [])
		var o := im.get_mesh()
		for s in am.get_surface_count():
			o.surface_set_name(s, am.surface_get_name(s))
		for k in am.get_meta_list():
			o.set_meta(k, am.get_meta(k))
		o.custom_aabb = am.custom_aabb
		print(n, " guardado ", ResourceSaver.save(o, ruta, ResourceSaver.FLAG_COMPRESS))
	quit()

func _limpia(a: Array, tope: float, n: String, sup: String) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var de := {}
	var id := PackedInt32Array()
	id.resize(v.size())
	for i in v.size():
		var c := Vector3i((v[i] * 10000.0).round())
		if not de.has(c):
			de[c] = i
		id[i] = de[c]
	var papa := PackedInt32Array(range(v.size()))
	var raiz := func(i: int) -> int:
		while papa[i] != i:
			papa[i] = papa[papa[i]]
			i = papa[i]
		return i
	for t in range(0, ix.size(), 3):
		var r: int = raiz.call(id[ix[t]])
		for k in [1, 2]:
			papa[raiz.call(id[ix[t + k]])] = r
	var alto := {}
	var bajo := {}
	for i in ix:
		var r: int = raiz.call(id[i])
		alto[r] = maxf(alto.get(r, -9.0), v[i].y)
		bajo[r] = minf(bajo.get(r, 9.0), v[i].y)
	var o := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var m := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0
		# esta trae pintado un tirante sobre el pecho
		if n == "f_adult_15" and m.y < tope - 0.01 and absf(m.x) < 0.11 and m.z > 0.0:
			continue
		# y esta una medalla
		if n == "m_adult_06" and m.y < tope + 0.012 and absf(m.x) < 0.06 and m.z > 0.0 and (a[Mesh.ARRAY_COLOR] as PackedColorArray)[ix[t]].b > 0.5:
			continue
		if alto[raiz.call(id[ix[t]])] > tope:
			o.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	var q := (ix.size() - o.size()) / 3
	var l := []
	for r in alto:
		if bajo[r] < tope + 0.03: l.append("%.2f-%.2f" % [bajo[r], alto[r]])
	print(n, " ", sup, " islas ", alto.size(), " bajas ", l.slice(0, 12), " quita ", q)
	if o.size() > 0:
		a[Mesh.ARRAY_INDEX] = o
		return q
	return 0
