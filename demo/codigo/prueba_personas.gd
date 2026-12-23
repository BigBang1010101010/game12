extends Node3D
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree())
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("c8cdd0"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("aab4c4"); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var s := DirectionalLight3D.new(); s.light_color = Color("ffe2b8"); s.light_energy = 1.4; s.shadow_enabled = true; s.rotation_degrees = Vector3(-38, 145 if OS.get_environment("LUZ") == "" else float(OS.get_environment("LUZ")), 0); s.directional_shadow_max_distance = 30; add_child(s)
	print("sol ", s.rotation_degrees, " ", -s.global_basis.z, " LUZ=", OS.get_environment("LUZ"))
	var p := MeshInstance3D.new(); var m := PlaneMesh.new(); m.size = Vector2(60, 60); p.mesh = m; add_child(p)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 35
	Graficos.vivo(e, "exterior")
	var rg := RandomNumberGenerator.new(); rg.seed = 5
	await get_tree().process_frame
	await get_tree().process_frame
	print("luego ", s.rotation_degrees, s.light_energy)
	Mundo.apagar_sistemas_viejos(get_tree())
	s.rotation_degrees = Vector3(-38, float(OS.get_environment("LUZ")), 0); s.light_energy = 1.15
	for v in JSON.parse_string(OS.get_environment("VISTAS")):
		var l: Array = []
		for i in v[1].size():
			var q := (Gente.uno(v[1][i][0], rg) if String(v[1][i][0]).begins_with("g") and String(v[1][i][0]).substr(1).is_valid_int() else Persona.nueva(v[1][i][0], v[1][i][5] if v[1][i].size() > 5 else {})); q.position = Vector3((i - (v[1].size() - 1) * 0.5) * -v[3], 0, 0); add_child(q); l.append(q)
			q.tocar(v[1][i][1], 0.0); q.anim.seek(v[1][i][2], true); q.anim.speed_scale = 0.0; q._parpadeo = 9.0
			if v[1][i].size() > 3: q.gesto = v[1][i][3]
			if v[1][i].size() > 4: q.rotation_degrees.y = v[1][i][4]
			if v[1][i].size() > 5 and v[1][i][5].has("sin"): q.porte.active = false
			if v[1][i].size() > 6:
				q.hablando = true; q.habla_texto = str(v[1][i][6]).repeat(400); q.habla_inicio = Time.get_ticks_msec() * 0.001
		cam.look_at_from_position(Vector3(0, v[2][1], -v[2][0]), Vector3(0, v[2][2], 0))
		for i in (int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 50): await get_tree().process_frame
		for i in v[1].size():
			if v[1][i].size() > 5 and v[1][i][5].has("ojos"):   # obliga la mirada: angulos en radianes, izquierda/arriba de quien mira
				var o: Array = v[1][i][5].ojos
				l[i].set_process(false); l[i].malla.set_instance_shader_parameter("mirada", Vector2(sin(o[0]), -sin(o[1])) * 0.40)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/cap_%s.jpg" % v[0], 0.92)
		for q in l: q.queue_free()
	get_tree().quit()
