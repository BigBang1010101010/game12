extends Node3D
## Herramienta de desarrollo: el jugador con distintos padres, lado a lado
func _ready() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("c8cdd0"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("aab4c4"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35, -30, 0); s.light_energy = 1.2; add_child(s)
	var casos := [["m", [0.4, 0.45, 0.15], 0.45], ["m", [0, 0.08, 0.92], 0.91], ["m", [0.95, 0.05, 0], 0.23], ["f", [0, 1, 0], 0.12], ["f", [0.25, 0.5, 0.25], 0.63], ["f", [0.12, 0.68, 0.2], 0.5]]
	for i in casos.size():
		Partida.v = {"raza": casos[i][1], "melanina": casos[i][2], "genero": casos[i][0], "cuerpo": "jm2", "tinte": "33415c"}
		var dd := Director.new()
		var c := {"tinte": "33415c"}
		var r: Array = casos[i][1]
		var mel: float = casos[i][2]
		var g: String = casos[i][0]
		var tono := "asia" if float(r[0]) > 0.5 else ("claro" if mel < 0.28 else ("medio" if mel < 0.5 else ("moreno" if mel < 0.72 else "oscuro")))
		c.merge({"raza": r, "piel": "%s_%s" % [g, tono], "ojo": "brown", "color_pelo": "1e1612" if mel > 0.3 or float(r[0]) > 0.4 else "5a3a22"}, true)
		var p := Persona.nueva("j%s0" % g, c)
		add_child(p)
		p.position = Vector3((i - 2.5) * 0.75, 0, 0)
		dd.free()
	var cam := Camera3D.new(); cam.fov = 30; add_child(cam); cam.look_at_from_position(Vector3(0, 1.5, -3.6), Vector3(0, 1.4, 0)); s.rotation_degrees = Vector3(-30, 160, 0); cam.current = true
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/jugadores.jpg")
	get_tree().quit()
