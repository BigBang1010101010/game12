extends RefCounted
## Herramienta: RETRATOS=carpeta toma la foto de cada sospechoso para la libreta (vestido y dentro del campus).
## Se usa una vez y las fotos quedan en demo/interfaz/hora/r_<id>.jpg

static func tomar(u: UnDia, a: String) -> void:
	var d := u.d
	d.m.poner_hora(16.6)
	d.gente.visible = false
	u.montones.visible = false
	u.j.visible = false
	d.ui.visible = false
	u.ui.visible = false
	d.ui.fundido(0.0, 0.0)
	RenderingServer.render_loop_enabled = false   # sin tarjeta gráfica cada cuadro tarda: solo se dibuja el que se guarda
	var p := u.suelo(Vector3(-60, 0, 26))
	for id in ["theo", "nour", "kai", "eleanor", "zara", "walter"]:
		var x := u.pon(id, p, PI)
		x.mirar_a = null
		x.gesto = "sonrisa" if id in ["kai", "zara", "nour"] else ""
		for k in 12:
			await u.get_tree().process_frame
		var c := x.global_position + Vector3(0, 1.0, 0)
		if x.has_method("cabeza"):
			c = x.cabeza()
		else:
			c = d._cabeza(id)
		var f: Vector3 = x.frente_cara()
		f.y = 0
		f = f.normalized()
		d.cine.look_at_from_position(c + f.rotated(Vector3.UP, 0.35) * 1.5 + Vector3(0, 0.02, 0), c + Vector3(0, -0.02, 0))
		d.cine.fov = 16.5
		d.cine.current = true
		d.retrato.sujeto = c
		for k in 4:
			await u.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		var im := u.get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		var n := mini(im.get_width(), im.get_height())
		im = im.get_region(Rect2i((im.get_width() - n) / 2, (im.get_height() - n) / 2, n, n))
		im.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		im.save_jpg("%s/r_%s.jpg" % [a, id], 0.92)
		print("retrato ", id)
		d.quitar(id)
		await u.get_tree().process_frame
	u.get_tree().quit()
