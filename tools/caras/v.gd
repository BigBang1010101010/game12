extends Node3D
func tx(n): return load("res://" + n)
func _ready():
	var quien = OS.get_environment("QUIEN")
	var e = Environment.new()
	var s = Sky.new(); var p = PanoramaSkyMaterial.new(); p.panorama = tx("brown_photostudio_02.hdr"); s.sky_material = p; s.radiance_size = Sky.RADIANCE_SIZE_256
	e.sky = s; e.background_mode = Environment.BG_COLOR; e.background_color = Color("2b2a2b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.0
	e.ssao_enabled = true; e.ssao_radius = 0.06; e.ssao_intensity = 2.0; e.ssil_enabled = false
	var w = WorldEnvironment.new(); w.environment = e; add_child(w)
	var q = load("res://%s.glb" % quien).instantiate(); add_child(q)
	var ojo = {"m01": "verde", "m04": "cafe", "f02": "cafe", "f04": "gris"}.get(quien, "cafe")
	for mi in q.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n = mi.mesh.surface_get_material(i).resource_name
			var m = ShaderMaterial.new()
			if "opacity" in n: m.shader = tx("mechon.gdshader"); m.set_shader_parameter("foto", tx(quien + "_o.png"))
			elif "globo" in n: m.shader = tx("ojo.gdshader"); m.set_shader_parameter("foto", tx("ojo_%s.png" % ojo))
			elif "cornea" in n: m.shader = tx("cornea.gdshader")
			elif "pestana" in n: m = StandardMaterial3D.new(); m.albedo_color = Color("120c09"); m.roughness = 0.6; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.metallic_specular = 0.2
			else:
				m.shader = tx("piel.gdshader"); m.set_shader_parameter("foto", tx(quien + "_c.png")); m.set_shader_parameter("relieve", tx(quien + "_n.png")); m.set_shader_parameter("brillo", tx(quien + "_s.png"))
			mi.set_surface_override_material(i, m)
			if "cornea" in n: mi.cast_shadow = 0
		var g = OS.get_environment("GESTO")
		if g != "" and mi.mesh.get_blend_shape_count() > 0: mi.set("blend_shapes/" + g, 1.0)
	var oj = JSON.parse_string(FileAccess.get_file_as_string("res://%s.json" % quien)).ojos[0][0]
	var dy = oj[2] * 0.01 - 1.686; var dz = -oj[1] * 0.01 - 0.094
	for l in [[Vector3(-0.9, 2.25, 1.3), 1.5, Color("fff1e2"), 0.35], [Vector3(1.4, 1.7, 0.9), 0.35, Color("cfdcff"), 0.5], [Vector3(0.7, 2.2, -1.2), 1.6, Color("ffe0bd"), 0.2]]:
		var o = SpotLight3D.new(); add_child(o); o.look_at_from_position(l[0] + Vector3(0, dy, dz), Vector3(0, 1.66 + dy, dz)); o.light_energy = l[1] * 1.5; o.light_color = l[2]; o.light_size = l[3]; o.spot_range = 6; o.spot_angle = 30; o.shadow_enabled = true; o.shadow_bias = 0.02; o.shadow_normal_bias = 0.5; o.shadow_blur = 1.5
	var c = Camera3D.new(); add_child(c); c.fov = 22; c.near = 0.05
	var v = get_viewport(); v.msaa_3d = Viewport.MSAA_4X; v.use_taa = false
	var tomas = [["frente", Vector3(0.0, 1.68, 1.25)], ["lado", Vector3(0.75, 1.70, 1.0)], ["ojos", Vector3(0.16, 1.69, 0.62)]]
	for t in tomas:
		c.look_at_from_position(t[1] + Vector3(0, dy, dz), Vector3(0, (1.655 if t[0] != "ojos" else 1.675) + dy, dz)); c.fov = 22 if t[0] != "ojos" else 13
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_jpg("/tmp/cara_%s_%s.jpg" % [quien, t[0]], 0.95)
	get_tree().quit()
