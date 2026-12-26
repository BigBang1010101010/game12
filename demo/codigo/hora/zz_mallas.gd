extends Node
# suma de memoria de mallas unicas en la escena
func _ready():
	await get_tree().create_timer(6.0).timeout
	var vis := {}
	var tot := {}
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var cnt := 1
		if n is MeshInstance3D: m = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh: m = n.multimesh.mesh; cnt = n.multimesh.instance_count
		if m == null: continue
		var k := m.get_rid()
		if not vis.has(k):
			var v := 0; var ix := 0; var by := 0
			var bs := 0
			if m is ArrayMesh:
				bs = m.get_blend_shape_count()
				for s in m.get_surface_count():
					var l: int = m.surface_get_array_len(s); v += l; ix += m.surface_get_array_index_len(s)
					by += l * (12 + 8 + 16 + 16) + l * bs * 32 + m.surface_get_array_index_len(s) * 4
			vis[k] = [m.resource_path if m.resource_path != "" else n.name, v, ix, bs, by, 0]
		vis[k][5] += cnt
	var l := vis.values()
	l.sort_custom(func(a, b): return a[4] > b[4])
	var t := 0
	for x in l: t += x[4]
	print("MALLAS unicas ", l.size(), " total MB ", t / 1048576)
	for x in l.slice(0, 45): print("  %6.1f MB  v=%d i=%d bs=%d usos=%d  %s" % [x[4] / 1048576.0, x[1], x[2], x[3], x[5], x[0]])
	l.sort_custom(func(a, b): return a[2] * a[5] > b[2] * b[5])
	print("POR TRIANGULOS")
	for x in l.slice(0, 32): print("  %7d mil  t=%d usos=%d  %s" % [x[2] * x[5] / 3000, x[2] / 3, x[5], x[0]])
	get_tree().quit()
