extends Node3D
func _ready() -> void:
	Partida.nueva()
	Partida.cfg.calidad = int(OS.get_environment("CAL")) if OS.has_environment("CAL") else 2
	var m := Mundo.new(); add_child(m); Graficos.ajustar_vista(get_viewport()); m.poner_calidad(); get_viewport().scaling_3d_scale = 1.0
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.near = 0.05; cam.far = 600
	for v in JSON.parse_string(OS.get_environment("VISTAS")):
		var d: Dictionary = Interiores.casa(m, "c9a27c") if v[0] == "casa" else Callable(Interiores, v[0]).call(m)
		var n: Node3D = d.nodo; n.position = Vector3(3000, 0, 0); add_child(n)
		m.poner_hora(v[1]); var dia := Obra.luz_de_ventanas(n, v[1]); m.adentro(true, v[2], v[3] * lerpf(1.0, 0.62, dia))
		for k in v[4]:
			if not d.marcas.has(k[1]): continue
			var p := Persona.nueva(k[0]); n.add_child(p); p.position = d.marcas[k[1]][0]; p.rotation.y = d.marcas[k[1]][1]; p.tocar(k[2], 0.0); p.porte._w = 1.0
			if k[2].begins_with("Sentado"):
				var t := Director.acomodar_asiento(n, n.position + d.marcas[k[1]][0], d.marcas[k[1]][1]); p.position = t[0] - n.position; p.rotation.y = t[1]
		var i := 0
		for c in v[5]:
			cam.fov = c[2]
			cam.look_at_from_position(Vector3(3000 + c[0][0], c[0][1], c[0][2]), Vector3(3000 + c[1][0], c[1][1], c[1][2]))
			for q in (int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 8): await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/cap_%s%d.jpg" % [v[0], i], 0.9); i += 1
		print(v[0], " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		n.queue_free(); await get_tree().process_frame
	OS.kill(OS.get_process_id())
