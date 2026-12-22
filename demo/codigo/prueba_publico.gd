extends Node3D
## Herramienta: retrata a 16 personas sentadas para llenar gradas lejanas (demo/texturas/publico.png, 8 x 2)
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree())
	await get_tree().process_frame
	Mundo.apagar_sistemas_viejos(get_tree())
	var v := SubViewport.new()
	v.size = Vector2i(192, 256)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("f0ece6")
	e.ambient_light_energy = 0.75
	var w := WorldEnvironment.new()
	w.environment = e
	v.add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-55, 200, 0)
	l.light_energy = 1.1
	l.shadow_enabled = true
	v.add_child(l)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 1.5
	v.add_child(c)
	c.look_at_from_position(Vector3(0, 0.98, -4), Vector3(0, 0.74, 0))
	c.current = true
	var im := Image.create_empty(192 * 8, 256 * 2, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 16:
		var p := Gente.uno("g%d" % (i + 1), rng)
		v.add_child(p)
		p.tocar(["Sentado", "SentadoHablar"][i % 2], 0.0)
		p.anim.seek(rng.randf() * 3.0)
		for k in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		im.blit_rect(v.get_texture().get_image(), Rect2i(0, 0, 192, 256), Vector2i(192 * (i % 8), 256 * (i / 8)))
		p.queue_free()
	im.save_png("/tmp/publico.png")
	get_tree().quit()
