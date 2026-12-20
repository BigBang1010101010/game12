extends RefCounted
## La bici del juego anterior, lista para estacionarse o montarse
static func crear() -> Node3D:
	var n := Node3D.new()
	n.name = "Bici"
	var m: Node3D = load("res://assets/environment/bicycle.fbx").instantiate()
	m.scale = Vector3.ONE * 0.32
	m.position.y = 0.95 * 0.32
	n.add_child(m)
	return n
