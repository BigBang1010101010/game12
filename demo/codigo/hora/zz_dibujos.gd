extends Node
var _tri := {}
# de qué son los dibujos que se ven afuera (solo pruebas): DIBUJOS=segundos
func _ready():
	await get_tree().create_timer(float(OS.get_environment("DIBUJOS")) / Engine.time_scale, true, false, true).timeout
	var cam := get_viewport().get_camera_3d()
	var pl := cam.get_frustum()
	var g := {}
	var tot := [0, 0, 0, 0]
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var s := 1
		if n is MeshInstance3D and n.mesh: s = n.mesh.get_surface_count()
		elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh: s = n.multimesh.mesh.get_surface_count()
		elif n is Label3D or n is GPUParticles3D: s = 1
		else: continue
		var b: AABB = n.global_transform * n.get_aabb()
		var c := b.get_center()
		var dist := cam.global_position.distance_to(c)
		var e: float = n.visibility_range_end
		if e > 0.0 and dist > e: continue
		if n.visibility_range_begin > 0.0 and dist < n.visibility_range_begin: continue
		var dentro := true
		for p in pl:
			if p.distance_to(b.get_support(-p.normal)) > 0.0:
				dentro = false; break
		var som: bool = n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and dist - b.size.length() * 0.5 < 95.0
		if not dentro and not som: continue
		var ruta := str(get_tree().root.get_path_to(n))
		var k := ""
		for q in ruta.split("/"):
			if q.begins_with("@") or q.is_valid_int(): q = "*"
			k += "/" + q.rstrip("0123456789")
		k = k.right(80)
		if n is MultiMeshInstance3D: k = "MM " + (n.multimesh.mesh.resource_path.get_file() if n.multimesh.mesh.resource_path != "" else k)
		if k.ends_with("Inicio/*/*"): k = n.get_class() + " " + str(n.mesh.resource_path if n is MeshInstance3D and n.mesh else "") + " " + str(n.material_override.shader.resource_path if n.material_override is ShaderMaterial else n.material_override) + " " + str(b.size.round())
		var mm: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D else null)
		var tr := 0
		if mm:
			if not _tri.has(mm):
				var x := 0
				if mm is ArrayMesh:
					for q in mm.get_surface_count(): x += (mm.surface_get_array_index_len(q) if mm.surface_get_array_index_len(q) > 0 else mm.surface_get_array_len(q)) / 3
				else: x = mm.get_faces().size() / 3
				_tri[mm] = x
			tr = _tri[mm]
			if n is MultiMeshInstance3D: tr *= n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		if not g.has(k): g[k] = [0, 0, 0, 0, 0]
		if dentro: g[k][0] += s; tot[0] += s; g[k][3] += tr; tot[2] += tr
		if som: g[k][1] += s; tot[1] += s; g[k][4] += tr; tot[3] += tr
		g[k][2] += 1
	var l := g.keys()
	l.sort_custom(func(a, b): return g[a][0] + g[a][1] > g[b][0] + g[b][1])
	print("DIBUJOS a la vista ", tot[0], "  con sombra ", tot[1], "  miles de triangulos: ", tot[2] / 1000, "  sombra ", tot[3] / 1000)
	for k in l.slice(0, 45): print("  %4d %4d  n=%d  %s" % [g[k][0], g[k][1], g[k][2], k])
	print("POR TRIANGULOS")
	l.sort_custom(func(a, b): return g[a][3] + g[a][4] > g[b][3] + g[b][4])
	for k in l.slice(0, 30): print("  %5d %5d mil  n=%d  %s" % [g[k][3] / 1000, g[k][4] / 1000, g[k][2], k])
	get_tree().quit()
