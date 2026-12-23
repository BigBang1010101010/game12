extends Node3D
## Desarrollo: el campus sin historia, para revisar luz, arboles, suelos y gente en su lugar.
## VISTAS = [[nombre, hora, [camara], [mira], fov, [[id, x, z, mira_a_grados, cambios, texto], ...]], ...]
func _ready() -> void:
	Partida.nueva()
	Partida.cfg.calidad = int(OS.get_environment("CAL")) if OS.has_environment("CAL") else 2
	var m := Mundo.new(); add_child(m)
	m.poner_calidad()
	Graficos.ajustar_vista(get_viewport())
	m.poner_calidad()
	get_viewport().scaling_3d_scale = 1.0
	if OS.has_environment("EST"):
		m.estacion(JSON.parse_string(OS.get_environment("EST")), false)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.far = 900.0
	for v in JSON.parse_string(OS.get_environment("VISTAS")):
		m.poner_hora(float(v[1]))
		var p := Vector3(v[2][0], v[2][1] + m.altura(v[2][0], v[2][2]), v[2][2])
		var q := Vector3(v[3][0], v[3][1] + m.altura(v[3][0], v[3][2]), v[3][2])
		cam.fov = float(v[4])
		cam.look_at_from_position(p, q)
		m.seguir(p)
		var l := []
		for g in v[5]:
			var x := Persona.nueva(g[0], g[4] if g.size() > 4 else {})
			add_child(x)
			x.position = Vector3(g[1], maxf(m.altura(g[1], g[2]), 0.06), g[2])
			x.rotation_degrees.y = float(g[3])
			x.tocar(str(g[6]) if g.size() > 6 else "Quieto", 0.0)
			if g.size() > 5 and str(g[5]) != "":
				x.hablando = true
				x.habla_texto = str(g[5]).repeat(300)
				x.habla_inicio = Time.get_ticks_msec() * 0.001
			if x.porte:
				x.porte._w = 1.0
			l.append(x)
		for i in (int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 9):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/pa_%s.jpg" % v[0], 0.93)
		print("LISTA ", v[0], " ", Time.get_ticks_msec() / 1000)
		for x in l:
			x.queue_free()
	OS.kill(OS.get_process_id())   # al salir por la buena el dibujante por software tarda minutos
