extends Node3D
## Herramienta: retratos con cuerpo y ropa. IDS=theo,camila o MEZCLA=madre+padre+m+nombre+peinado;...
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree())
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(OS.get_environment("FONDO") if OS.has_environment("FONDO") else "7a8088"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("dfe3ec"); e.ambient_light_energy = 0.7
	Graficos.vivo(e, "exterior")
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	await get_tree().process_frame
	Mundo.apagar_sistemas_viejos(get_tree())
	var s := DirectionalLight3D.new(); add_child(s); s.rotation_degrees = Vector3(-34, 150, 0); s.light_color = Color("fff1e0"); s.light_energy = 1.0; s.shadow_enabled = true; s.directional_shadow_max_distance = 8
	var r := OmniLight3D.new(); add_child(r); r.position = Vector3(1.4, 2.2, 1.0); r.light_color = Color("ffe2c2"); r.light_energy = 1.2; r.omni_range = 5
	if OS.has_environment("TONO"): e.tonemap_mode = int(OS.get_environment("TONO"))
	if OS.has_environment("SINLUT"): e.adjustment_color_correction = null; e.adjustment_contrast = 1.0
	var l := []
	for i in OS.get_environment("IDS").split(",", false): l.append([i, {}])
	for m in OS.get_environment("MEZCLA").split(";", false):
		var q := m.split("+"); l.append(["j%s0" % q[2], {"mezcla": {"madre": q[0], "padre": q[1], "nombre": q[3], "genero": q[2]}, "pelo": q[4] if q.size() > 4 else ""}])
	var t0 := Time.get_ticks_msec(); var x := 0.0
	for k in l:
		var azar := RandomNumberGenerator.new(); azar.seed = 4
		var p: Persona = Gente.uno(k[0], azar) if str(k[0]).begins_with("g") and Gente.BASE.has(k[0]) else Persona.nueva(k[0], k[1])
		add_child(p); p.position.x = x; p.set_process(false); x -= 0.62
		if OS.has_environment("GESTO"): p._forma(OS.get_environment("GESTO"), 1.0)
		if OS.has_environment("GORRA"): var at: Dictionary = p.atuendo.duplicate(); at.gorro = ["gorra", "23262e"]; p.ponerse(at)
	prints("ms por persona", (Time.get_ticks_msec() - t0) / maxf(1.0, l.size()))
	var n := l.size(); var c := Camera3D.new(); add_child(c); c.current = true; c.fov = float(OS.get_environment("FOV")) if OS.has_environment("FOV") else 14.0; c.near = 0.05
	var y := float(OS.get_environment("Y")) if OS.has_environment("Y") else 1.52
	var cx := -0.62 * (n - 1) / 2.0; var a := float(OS.get_environment("ANG")) if OS.has_environment("ANG") else 0.0; var ds := float(OS.get_environment("DIST")) if OS.has_environment("DIST") else 6.0
	c.look_at_from_position(Vector3(cx + sin(a) * ds, y + 0.05, -cos(a) * ds), Vector3(cx, y, 0))
	get_viewport().msaa_3d = Viewport.MSAA_4X
	if OS.has_environment("RETRATO"): LuzRetrato.poner(self, c, float(OS.get_environment("RETRATO")))
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SALE") if OS.has_environment("SALE") else "/tmp/rostro.jpg", 0.94)
	get_tree().quit()
