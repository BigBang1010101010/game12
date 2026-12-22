extends Node
## Desarrollo: corre el juego normal y toma una foto cada CADA segundos hasta HASTA (nombres /tmp/cap_f_NN.jpg)
func _ready() -> void:
	add_child(load("res://demo/inicio.tscn").instantiate())
	var cada := float(OS.get_environment("CADA")); var n := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < float(OS.get_environment("HASTA")) * 1000.0:
		await get_tree().create_timer(cada, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/cap_f_%02d.jpg" % n, 0.92); n += 1
	get_tree().quit()
