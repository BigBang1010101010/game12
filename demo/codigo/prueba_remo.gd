extends Node3D
## Desarrollo: el bote de ocho en el rio, sin la historia. HORAS=7.15,17.2  TS=-4,-0.02,0.4 (segundos)  SOLO=nada
class DirFalso:
	pass
func _ready() -> void:
	Partida.nueva()
	get_viewport().disable_3d = true      # el campus completo no hace falta: tarda minutos en dibujarse
	Partida.cfg.calidad = int(OS.get_environment("CAL")) if OS.has_environment("CAL") else 2
	print("inicio ", Time.get_ticks_msec()); var m := Mundo.new(); add_child(m); print("mundo ", Time.get_ticks_msec())
	Graficos.ajustar_vista(get_viewport()); m.poner_calidad(); get_viewport().scaling_3d_scale = 1.0
	var cam := Camera3D.new(); add_child(cam); cam.near = 0.06; cam.far = 650.0
	for i in 2: await get_tree().process_frame; print("cuadro ", i, " ", Time.get_ticks_msec())
	var horas := OS.get_environment("HORAS").split(",") if OS.has_environment("HORAS") else PackedStringArray(["7.15"])
	m.poner_hora(float(horas[0].split(":")[0])); m.adentro(true, "c9d2d6", 0.7); m.al_aire()
	var rng := RandomNumberGenerator.new(); rng.seed = 31
	var g := []
	if OS.get_environment("SOLO") != "rio":
		for k in 8:
			var p: Persona = Persona.nueva("jm2") if k == 7 else Gente.uno(RemoFeria.GENTE[k], rng)
			var at := RemoFeria.ropa(p.genero, k == 7)
			if k in [2, 5]: at.gorro = ["gorra", "f1ece0"]
			p.ponerse(at)
			if p.genero == "f": p.peinar("cola", str(p.datos.color_pelo))
			g.append(p)
	var j := RemoFeria.new()
	j.set_process(false)
	var t0 := Time.get_ticks_msec()
	j.monta(self, m, cam, g)
	print("montar ms ", Time.get_ticks_msec() - t0)
	for i in 4:
		j._mueve(0.0)
		await get_tree().process_frame
	# candado: sin ropa puesta no hay foto
	for p in g + [j.bote.timonel]:
		var pz := []
		for x in p._puesto: pz.append(str(x.name))
		print("ropa ", p.id, " ", p.genero, " ", p._puesto.size(), " ", p.atuendo)
		if p._puesto.size() < 3:
			print("SIN ROPA: no se toma foto"); get_tree().quit(); return
	get_viewport().disable_3d = false
	var n := 0
	for h in horas:
		m.poner_hora(float(h.split(":")[0]))
		if ":" in h: RemoFeria.sol_a(m, float(h.split(":")[1]))
		if j.rio.espejo: j.rio.espejo.ambiente(m.amb.environment)
		for x in OS.get_environment("TS").split(","):
			# unas paladas antes para que haya huellas en el agua
			j.t = float(x) - 4.0
			for i in 100:
				j.t += 0.04; j._mueve(0.04)
			# la luz del cielo tarda unos veinte cuadros en juntarse: van en chiquito
			get_viewport().scaling_3d_scale = 0.12
			if j.rio.espejo: j.rio.espejo.parte = 0.06
			for i in (26 if n == 0 else 8):
				j._mueve(0.0)
				await get_tree().process_frame
			get_viewport().scaling_3d_scale = 1.0
			if j.rio.espejo: j.rio.espejo.parte = 0.5
			for i in 3:
				j._mueve(0.0)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var t1 := Time.get_ticks_msec()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/cap_remo%d.jpg" % n, 0.93)
			print("foto ", n, " ms/cuadro ", Time.get_ticks_msec() - t1, " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k dibujos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); n += 1
	get_tree().quit()
