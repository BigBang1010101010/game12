extends RefCounted
## La bici del juego anterior, lista para estacionarse o montarse
static func crear() -> Node3D:
	var n := Node3D.new()
	n.name = "Bici"
	var m: Node3D = load("res://assets/environment/bicycle.fbx").instantiate()
	m.scale = Vector3.ONE * 0.32
	m.position.y = 0.95 * 0.32
	n.add_child(m)
	# cuadro vino, llantas negras y lo demas cromado
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var t := StandardMaterial3D.new()
		var s := String(c.name)
		if "Wheel" in s:
			t.albedo_color = Color("26221f")
			t.roughness = 0.9
		elif "Handle" in s or "Pedal" in s or "Chain" in s:
			t.albedo_color = Color("9a9ca0")
			t.metallic = 0.5
			t.roughness = 0.4
		else:
			t.albedo_color = Color("7a1f2c")
			t.roughness = 0.35
			t.metallic_specular = 0.6
		c.material_override = t
	return n
