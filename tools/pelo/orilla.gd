extends SceneTree
## Saca posiciones y UV de todas las caras para tools/pelo/orilla.py. godot --headless --script tools/pelo/orilla.gd
func _initialize() -> void:
	var o := {}
	var av: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://demo/rostros/rostros.json")).avatares
	for n in av:
		if not av[n].has("calva"):
			continue
		var am: ArrayMesh = load("res://demo/rostros/mallas/rostro_%s.res" % n)
		for s in am.get_surface_count():
			if am.surface_get_name(s) != "rostro":
				continue
			var a := am.surface_get_arrays(s)
			var l := PackedFloat32Array()
			for i in a[Mesh.ARRAY_VERTEX].size():
				var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
				var u: Vector2 = a[Mesh.ARRAY_TEX_UV][i]
				l.append_array([p.x, p.y, p.z, u.x, u.y])
			var f := FileAccess.open("/tmp/orilla_%s.bin" % n, FileAccess.WRITE)
			f.store_32(a[Mesh.ARRAY_VERTEX].size())
			f.store_32(a[Mesh.ARRAY_INDEX].size())
			f.store_buffer(l.to_byte_array())
			f.store_buffer((a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
			o[n] = 1
	print("listas ", o.size())
	quit()
