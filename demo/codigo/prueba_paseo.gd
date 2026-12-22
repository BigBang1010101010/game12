extends Node3D
## Desarrollo: mueve al jugador con teclas reales y captura
var m: Mundo
var j: Jugador
func tecla(k: int, si: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = si; Input.parse_input_event(e)
func foto(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/cap_%s.jpg" % n, 0.9)
func espera(s: float) -> void:
	var n := int(s * 60)
	for i in n: await get_tree().physics_frame
func _ready() -> void:
	Partida.nueva()
	m = Mundo.new(); add_child(m)
	j = Jugador.new(); add_child(j); j.vestir(Persona.nueva("jm2", {"tinte": "8c1f2f"})); j.cam.current = true
	var g := Gente.new(); g.jugador = j; g.mundo = m
	for n in ["puerta_oficina", "entrada", "capilla", "puerta_dormitorio", "patio", "plaza", "escalinata_abajo"]: g.destinos.append(m.punto(n))
	add_child(g); g.poblar(24, [[Vector3(-100, 0.06, -20), 3], [Vector3(-70, 0.06, -12), 4]])
	j.llevar(m.punto("afuera", 0.1) + Vector3(-4, 0, 0), -PI / 2 - 0.05)
	m.poner_hora(8.6); m.seguir(j.position)
	tecla(KEY_W, true); await espera(2.0); await foto("p1"); print("pos ", j.global_position, " ", j.persona.actual)
	tecla(KEY_SHIFT, true); await espera(5.0); await foto("p2"); print("pos ", j.global_position, " ", j.persona.actual)
	tecla(KEY_W, false); tecla(KEY_SHIFT, false); await espera(0.6)
	var b: Node3D = load("res://demo/codigo/bici.gd").crear(); add_child(b); j.subir_bici(b)
	tecla(KEY_W, true); tecla(KEY_D, true); await espera(1.0); j.yaw += 1.2; await foto("p3"); tecla(KEY_D, false); await espera(2.0); await foto("p4"); print("pos ", j.global_position, " ", j.persona.actual)
	tecla(KEY_W, false); await espera(1); j.bajar_bici(); await espera(0.4)
	# escalinata de la biblioteca
	var a := m.punto("escalinata_abajo", 0.1); var c := m.punto("escalinata_alta", 0)
	var d := (c - a); j.llevar(a - d.normalized() * 3, atan2(-d.x, -d.z)); tecla(KEY_W, true); await espera(6.0); await foto("p5"); print("escalera alto ", j.global_position, " meta ", c); tecla(KEY_W, false)
	m.poner_hora(21.0); m.seguir(j.position); await espera(0.5); await foto("p6")
	get_tree().quit()
