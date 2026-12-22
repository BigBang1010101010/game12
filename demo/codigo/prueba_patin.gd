extends Node3D
## Herramienta: retrata a alguien en el scooter y los colores
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree())
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("8a8f98"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("dfe3ec"); e.ambient_light_energy = 0.8
	Graficos.vivo(e, "exterior")
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	await get_tree().process_frame
	Mundo.apagar_sistemas_viejos(get_tree())
	var s := DirectionalLight3D.new(); add_child(s); s.rotation_degrees = Vector3(-40, 150, 0); s.light_color = Color("fff1e0"); s.light_energy = 1.1; s.shadow_enabled = true
	var k := 0
	for q in [["theo", {"color": "b3202e", "tabla": 1}, 0.0], ["camila", {"color": "2f6d7a", "tabla": 3}, 1.9], ["ravi", {"color": "d9a441", "tabla": 2}, 3.6]]:
		var n := Node3D.new(); add_child(n); n.position = Vector3(k * -1.5, 0, 0); n.rotation.y = float(q[2])
		Partida.v = {"patin": q[1]}
		var pa := Patin.crear(q[1]); n.add_child(pa)
		var p := Persona.nueva(q[0], {}); n.add_child(p); p.position = Vector3(0, 0.165, 0.12); p.rotation.y = -0.42
		var m := Patin.Manos.new(); p.esqueleto.add_child(m); m.fuerza = 1.0
		for z in [-1, 1]:
			var g := Node3D.new(); pa.add_child(g); g.position = Vector3(z * 0.20, 1.015, -0.31); m.obj.append(g)
		k += 1
	var c := Camera3D.new(); add_child(c); c.current = true; c.fov = 32
	c.look_at_from_position(Vector3(-1.5 + 1.4, 1.5, -6.2), Vector3(-1.5, 0.9, 0))
	for i in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/patin.jpg", 0.92)
	get_tree().quit()
