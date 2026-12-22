extends Node3D
## Desarrollo: el campus con gente y el jugador, fotos a varias horas para revisar la imagen
var m: Mundo
var j: Jugador
func foto(n: String) -> void:
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/cap_%s.jpg" % n, 0.9)
func espera(s: float) -> void:
	for i in int(s * 60): await get_tree().physics_frame
func _ready() -> void:
	Partida.nueva()
	m = Mundo.new(); add_child(m)
	j = Jugador.new(); add_child(j); j.vestir(Persona.nueva("jm2", {"tinte": "8c1f2f"})); j.cam.current = true
	var g := Gente.new(); g.jugador = j; g.mundo = m
	for n in ["puerta_oficina", "entrada", "capilla", "puerta_dormitorio", "patio", "plaza", "escalinata_abajo"]: g.destinos.append(m.punto(n))
	add_child(g)
	var a := m.punto("afuera", 0.1)
	g.poblar(30, [[a + Vector3(-7, 0, 3), 4], [a + Vector3(-12, 0, -4), 3], [m.punto("plaza", 0.06) + Vector3(2, 0, 2), 4]])
	# grupo de prueba frente a la camara para ver piel y ropa de cerca
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	var giro0 := -PI / 2 - 0.25
	var fr := Vector3(0, 0, -1).rotated(Vector3.UP, giro0)
	var centro := a + Vector3(-2, 0.06, 1.5) + fr * 4.0
	var lado := fr.cross(Vector3.UP)
	var grupo: Array[Persona] = []
	for i in 6:
		var p := Gente.uno("g%d" % [1, 6, 2, 7, 3, 8][i], rng); add_child(p)
		p.position = centro + lado * (i - 2.5) * 0.8 + fr * absf(i - 2.5) * 0.3
		p.rotation.y = giro0 + PI + (i - 2.5) * 0.15
		p.tocar("Hablar" if i == 2 else "Quieto")
		grupo.append(p)
	await espera(3.0)
	var t := ""
	if t != "":
		var e := m.amb.environment
		e.adjustment_saturation = 0.0 if t == "gris" else 1.0
		if t == "glow":
			e.glow_enabled = true; e.glow_intensity = 3.0; e.glow_bloom = 1.0
		if t == "aces":
			e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 3.0
	var vistas := OS.get_environment("VISTAS").split(",") if OS.get_environment("VISTAS") != "" else PackedStringArray(["8.6", "12", "17.4", "20.5"])
	var k := 0
	for h in vistas:
		m.poner_hora(float(h))
		# detras del jugador, mirando a un grupo
		j.llevar(a + Vector3(-2, 0, 1.5), -PI / 2 - 0.25); j.pitch = -0.1; m.seguir(j.position)
		await espera(0.6); await foto("v%d_a" % k)
		# de frente a un grupo, cerca, para ver piel y ropa
		j.llevar(a + Vector3(-2, 0, 1.5) - lado * 0.6, giro0); j.pitch = -0.02
		j.cam.fov = 45
		await espera(0.6); await foto("v%d_b" % k)
		# retratos: caras de cerca con otra camara
		var rc := Camera3D.new(); add_child(rc); rc.fov = 30; rc.current = true
		for q in [2, 3]:
			var cab := grupo[q].global_position + Vector3(0, 1.62 if q != 3 else 1.55, 0)
			rc.look_at_from_position(cab - fr * 1.1 + lado * 0.25 + Vector3(0, 0.05, 0), cab)
			await foto("v%d_e%d" % [k, q])
		rc.queue_free(); j.cam.current = true
		j.cam.fov = 62
		# plaza abierta
		j.llevar(m.punto("plaza", 0.06) + Vector3(-8, 0, 6), -0.9); j.pitch = 0.05
		await espera(0.6); await foto("v%d_c" % k)
		# biblioteca desde la escalinata
		var e := m.punto("escalinata_abajo", 0.1)
		j.llevar(e + (e - m.punto("escalinata_alta", 0)).normalized() * 14, 0.0)
		var d := m.punto("escalinata_alta", 0) - j.position
		j.yaw = atan2(-d.x, -d.z); j.pitch = 0.12
		await espera(0.6); await foto("v%d_d" % k)
		k += 1
	get_tree().quit()
