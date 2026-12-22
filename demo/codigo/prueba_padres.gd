extends Node3D
## Herramienta: saca las fotos de los papas con la gente nueva (demo/apertura/padres/*.jpg)
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree())
	get_window().size = Vector2i(800, 1000)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("6a5a48"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("dfe3ec"); e.ambient_light_energy = 0.75
	Graficos.vivo(e, "exterior")
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	for i in 2: await get_tree().process_frame
	Mundo.apagar_sistemas_viejos(get_tree())
	var s := DirectionalLight3D.new(); add_child(s); s.rotation_degrees = Vector3(-32, 148, 0); s.light_color = Color("fff1e0"); s.light_energy = 0.85; s.shadow_enabled = true; s.directional_shadow_max_distance = 8
	var r := OmniLight3D.new(); add_child(r); r.position = Vector3(0.9, 2.1, 0.8); r.light_color = Color("ffe2c2"); r.light_energy = 1.0; r.omni_range = 4
	var c := Camera3D.new(); add_child(c); c.current = true; c.fov = 21; LuzRetrato.poner(self, c, 1.7)
	var q := MeshInstance3D.new(); var pl := QuadMesh.new(); pl.size = Vector2(5.6, 4.2); q.mesh = pl; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.material_override = mt; add_child(q); q.position = Vector3(0, 1.6, 4.0); q.rotation.y = PI
	var im: Image = load("res://demo/apertura/ventana.jpg").get_image(); if im.is_compressed(): im.decompress()
	im.resize(24, 18, Image.INTERPOLATE_LANCZOS); im.resize(640, 480, Image.INTERPOLATE_CUBIC); mt.albedo_texture = ImageTexture.create_from_image(im)
	var d: Dictionary = Mundo.leer_json("res://demo/datos/padres.json"); var k := 0
	for g in ["madres", "padres"]:
		for x in d[g]:
			if OS.has_environment("IDS") and not x.id in OS.get_environment("IDS").split(","): k += 1; continue
			mt.albedo_color = [Color("f4e4d0"), Color("dcecea"), Color("f0dcc4"), Color("dbe2f4"), Color("efdcd4")][k % 5]; k += 1
			var p := Persona.nueva("p_" + x.id); add_child(p); p.gesto = "sonrisa"; p.rotation.y = 0.22 if k % 2 else -0.2; p._parpadeo = 9.0
			for i in 2: await get_tree().process_frame
			var y: float = (p.esqueleto.global_transform * p.esqueleto.get_bone_global_pose(p.esqueleto.find_bone("head"))).origin.y + 0.075
			c.look_at_from_position(Vector3(0, y + 0.01, -1.42), Vector3(0, y - 0.055, 0))
			for i in 5: await get_tree().process_frame
			p._parpadeo = 9.0
			for i in 1: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var f := get_viewport().get_texture().get_image(); f.resize(560, 700, Image.INTERPOLATE_LANCZOS); f.save_jpg("res://demo/apertura/padres/%s.jpg" % x.id, 0.92)
			p.queue_free(); await get_tree().process_frame
	get_tree().quit()
