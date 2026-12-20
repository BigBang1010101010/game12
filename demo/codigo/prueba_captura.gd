extends Node3D
## Herramienta de desarrollo: capturas del campus desde varios puntos
func _ready() -> void:
	var m: Mundo = load("res://demo/codigo/mundo.gd").new()
	add_child(m)
	var cam := Camera3D.new()
	cam.far = 700.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	for v in JSON.parse_string(OS.get_environment("VISTAS")):
		m.poner_hora(v[2])
		cam.fov = v[3] if v.size() > 3 else 62.0
		cam.look_at_from_position(Vector3(v[0][0], v[0][1], v[0][2]), Vector3(v[1][0], v[1][1], v[1][2]))
		m.seguir(cam.position)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/cap_%s.jpg" % v[4], 0.9)
		print(v[4], " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
