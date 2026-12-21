extends Node3D
## Herramienta de desarrollo: foto del campus desde arriba (ortografica) para el mapa del juego
func _ready() -> void:
	var m: Mundo = load("res://demo/codigo/mundo.gd").new()
	add_child(m)
	m.poner_hora(float(OS.get_environment("HORA")) if OS.has_environment("HORA") else 12.5)
	m.amb.environment.fog_enabled = false
	m.sol.shadow_enabled = false
	m.amb.environment.ambient_light_energy = 1.1
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var c := Vector3(float(OS.get_environment("MX")), 0, float(OS.get_environment("MZ")))
	cam.size = float(OS.get_environment("MS"))
	cam.far = 900.0
	add_child(cam)
	cam.look_at_from_position(c + Vector3(0, 400, 0.001), c, Vector3(0, 0, -1))
	cam.current = true
	m.seguir(c)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SALIDA"))
	get_tree().quit()
