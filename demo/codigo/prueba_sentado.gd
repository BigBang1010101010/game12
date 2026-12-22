extends Node3D
## Desarrollo: mide donde quedan cadera, espalda y manos en la pose Sentado
func _ready() -> void:
	print("inicio")
	for id in ["jm2", "grace", "lucia", "theo"]:
		if id.begins_with("g"):
			var rng := RandomNumberGenerator.new()
			var q0 := Gente.uno(id, rng); add_child(q0); q0.queue_free()
		var p := Persona.nueva(id); add_child(p)
		p.tocar("Sentado", 0.0)
		for i in 8: await get_tree().process_frame
		var sk := p.esqueleto
		var s: String = id + ":"
		for b in ["pelvis", "spine_03", "hand_l", "hand_r", "upperarm_l", "lowerarm_l", "calf_l", "foot_l"]:
			var k := sk.find_bone(b)
			var w := sk.global_transform * sk.get_bone_global_pose(k).origin
			s += " %s=(%.2f,%.2f,%.2f)" % [b, w.x, w.y, w.z]
		print(s)
		p.queue_free()
	get_tree().quit()
