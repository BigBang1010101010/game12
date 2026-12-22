extends Node3D
## Desarrollo: fotos del campus desde puntos dados. TOMAS='[["nombre",hora,[x,y,z],[mx,my,mz],fov],...]' (y sobre el terreno)
func _ready() -> void:
	Partida.nueva()
	var m := Mundo.new(); add_child(m)
	var j := Jugador.new(); add_child(j); j.vestir(Persona.nueva("jm2"))
	var g := Gente.new(); g.jugador = j; g.mundo = m
	for n in ["puerta_oficina", "entrada", "capilla", "puerta_dormitorio", "patio", "plaza", "escalinata_abajo"]: g.destinos.append(m.punto(n))
	add_child(g); g.poblar(30, m.puntos.zonas_gente.map(func(z): return [Vector3(z[0], 0.06, z[1]), int(z[2])]))
	var c := Camera3D.new(); add_child(c); c.current = true; c.far = 650; c.near = 0.05
	LuzRetrato.poner(self, c).mundo = m
	for t in JSON.parse_string(OS.get_environment("TOMAS")):
		m.poner_hora(float(t[1]))
		var a := Vector3(t[2][0], t[2][1], t[2][2]); a.y += m.altura(a.x, a.z)
		var b := Vector3(t[3][0], t[3][1], t[3][2]); b.y += m.altura(b.x, b.z)
		c.look_at_from_position(a, b); c.fov = float(t[4]); j.global_position = Vector3(a.x, 40, a.z); j.fijo = true; j.cam.current = false; c.current = true
		if t.size() > 5: j.global_position = Vector3(t[5][0], m.altura(t[5][0], t[5][1]) + 0.05, t[5][1]); j.cuerpo.rotation.y = t[5][2]
		m.seguir(a)
		for i in (int(OS.get_environment("CUADROS")) if OS.has_environment("CUADROS") else 40): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/cap_t_%s.jpg" % t[0], 0.93)
	get_tree().quit()
