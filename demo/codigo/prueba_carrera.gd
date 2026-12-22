extends Node3D
## Desarrollo: filma al jugador corriendo y caminando de lado, cuadro por cuadro
var j: Jugador
func tecla(k: int, si: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = si; Input.parse_input_event(e)
func _ready() -> void:
	Partida.nueva()
	var m := Mundo.new(); add_child(m)
	j = Jugador.new(); add_child(j); j.vestir(Persona.nueva(OS.get_environment("CUERPO") if OS.get_environment("CUERPO") != "" else "jm2", {"tinte": "8c1f2f"}))
	var a := m.punto("plaza", 0.06)
	j.llevar(a, -PI / 2)
	m.poner_hora(12.0)
	var c := Camera3D.new(); add_child(c); c.fov = 34; c.current = true
	for modo in ["corre", "camina"]:
		j.llevar(a, -PI / 2)
		tecla(KEY_W, true)
		if modo == "corre": tecla(KEY_SHIFT, true)
		for i in 90: await get_tree().physics_frame
		for k in 12:
			var p := j.global_position
			c.look_at_from_position(p + Vector3(0, 1.0, 6.5), p + Vector3(0, 0.9, 0))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/cap_%s_%02d.jpg" % [modo, k], 0.9)
			for q in 4: await get_tree().physics_frame
		tecla(KEY_W, false); tecla(KEY_SHIFT, false)
		for i in 30: await get_tree().physics_frame
	print("vel ", j.get_real_velocity().length())
	get_tree().quit()
