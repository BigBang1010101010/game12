extends Node
## Desarrollo: el vientre sin el resto del juego
func _ready() -> void:
	Mundo.apagar_sistemas_viejos(get_tree()); Partida.nueva()
	var a := Apertura.new(); add_child(a)
	a.d = Director.new(); a.d.son = Sonido.new(); add_child(a.d.son)
	a.ui = Interfaz.new(); a.ui.sonido = a.d.son; add_child(a.ui)
	a.datos = Mundo.leer_json(Apertura.PADRES); a.cfg = Mundo.leer_json(Apertura.DATOS); a.cfg.texto_inicial = [["x"], ["x"]]; a.auto = true
	a.hud = Control.new(); a.hud.visible = false; add_child(a.hud)
	a.pantalla = TextureRect.new(); a.pantalla.set_anchors_preset(Control.PRESET_FULL_RECT); a.post = ShaderMaterial.new(); a.post.shader = load("res://demo/codigo/sueno.gdshader"); a.pantalla.material = a.post; add_child(a.pantalla)
	var f = a.fase_obj("vientre")
	f.correr()
	for q in [[0.5, 0.35], [2.2, 0.35], [4.2, 0.85], [6.0, 0.1]]:
		f._orbita = q[0]; f._latido_t = 7.0
		for i in 3: await get_tree().process_frame
		a.pantalla.modulate = Color.WHITE; a.piel.set_shader_parameter("melanina", q[1])
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/cap_b_%d.jpg" % int(q[0] * 10), 0.93)
	get_tree().quit()
