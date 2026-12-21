extends Node3D
## Herramienta: encuentra qué eje gira el brazo hacia adelante
func _ready() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("c8cdd0"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("aab4c4"); e.ambient_light_energy = 0.8
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, 30, 0); add_child(s)
	var ejes := [Vector3.RIGHT, Vector3.UP, Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, Vector3.FORWARD]
	for i in 6:
		var p := Persona.nueva("jm1", {})
		add_child(p)
		p.position = Vector3((i - 2.5) * 0.9, 0, 0)
		await get_tree().process_frame
		Nado.preparar(p)
		Nado._rot(p, "upperarm_l", ejes[i], 1.2 if i < 3 else -1.2)
	var cam := Camera3D.new(); cam.fov = 35; add_child(cam); cam.look_at_from_position(Vector3(-3.5, 1.4, -4.5), Vector3(0, 1.1, 0)); cam.current = true
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/ejes.jpg")
	get_tree().quit()
