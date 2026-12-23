extends Node3D
## Desarrollo: todas las cabezas de un genero en filas. GEN=f|m, PEINADO=color opcional
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree())
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("9aa3a8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("b4bccb"); e.ambient_light_energy = 0.75
	var w := WorldEnvironment.new(); w.environment = e; add_child(w); Graficos.vivo(e, "exterior"); e.tonemap_exposure = 1.1
	var s := DirectionalLight3D.new(); s.light_color = Color("ffeed8"); s.light_energy = 2.0; s.rotation_degrees = Vector3(-32, 215, 0); s.shadow_enabled = true; s.directional_shadow_max_distance = 12; add_child(s)
	var g := OS.get_environment("GEN")
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var L: Array = Rostro.datos().avatares.keys().filter(func(a): return Rostro.avatar(a).g == g)
	var id := "jf1" if g == "f" else "jm1"
	var ncol := 11
	for i in L.size():
		var x: Array = Rostro.datos().gente[id].duplicate()
		x[0] = L[i]
		x[2] = OS.get_environment("PEINADO") if OS.has_environment("PEINADO") else null
		Rostro.datos().gente[id] = x
		var p := Persona.nueva(id, {"atuendo": {"arriba": ["cuello_alto", "3a4252"], "abajo": ["jeans", "48566b"], "zapatos": ["tenis", ""]}})
		add_child(p)
		p.position = Vector3((i % ncol - (ncol - 1) * 0.5) * -0.46, (i / ncol) * -0.56, (i / ncol) * -0.7)
		p.rotation_degrees.y = 12
		var t := Label3D.new(); t.text = L[i]; t.font_size = 16; t.pixel_size = 0.0022; t.position = p.position + Vector3(0, (1.63 if g == "f" else 1.84), -0.25); t.rotation.y = PI; t.no_depth_test = true; t.modulate = Color.BLACK; t.outline_size = 0; add_child(t)
	var filas := ceili(L.size() / float(ncol))
	var y := (1.44 if g == "f" else 1.66) - (filas - 1) * 0.28
	cam.size = filas * 0.56
	cam.look_at_from_position(Vector3(0, y, -9), Vector3(0, y, 0))
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/cabezas_%s.jpg" % g, 0.92)
	print("LISTA")
	OS.kill(OS.get_process_id())
