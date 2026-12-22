extends Node3D
## Desarrollo: lamina con todos los muebles, vistos desde +Z
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree())
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("8d9196"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("c8ccd4"); e.ambient_light_energy = 0.8
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var c := Camera3D.new(); add_child(c); c.fov = 30; c.current = true
	await get_tree().process_frame
	await get_tree().process_frame
	var s := DirectionalLight3D.new(); add_child(s); s.rotation_degrees = Vector3(-40, 30, 0)
	var k := 0
	var l := DirAccess.get_directories_at("res://demo/muebles"); 
	for n in l:
		var x: Node3D = load("res://demo/muebles/%s/%s.gltf" % [n, n]).instantiate(); add_child(x)
		var b := AABB(); var pr := true
		for m in x.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = m.global_transform * m.get_aabb(); b = a if pr else b.merge(a); pr = false
		var r := b.size.length() * 0.5
		c.look_at_from_position(b.get_center() + Vector3(0.45, 0.35, 1).normalized() * r * 4.2, b.get_center())
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/mu/%02d_%s.jpg" % [k, n]); k += 1
		x.free()
	get_tree().quit()
