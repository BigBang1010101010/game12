extends RefCounted
## A la mitad: alguien dice que las hojas son suyas. Tienes una sola pregunta para saber si miente.

func correr(u: UnDia) -> void:
	var d := u.d
	var ui := u.ui
	var j := u.j
	var A: Dictionary = u.T.adrian
	var yo := j.global_position
	var fr := -j.cuerpo.global_basis.z
	var p := yo + fr * 7.0
	var c := Rutas.celda(p)
	if Rutas.malla().is_point_solid(c):
		p = yo - fr * 6.0
	d.m.poner_hora(13.4)
	ui.reloj("13:25")
	ui.hud(true)
	var a := u.pon("adrian", p, d.mirar_hacia(p, yo), "Caminar")
	u.manda(false)
	d.j.cam.current = true
	d.son.musica("musica_tension", -17, true, 0.8)
	# llega caminando, como si ya lo hubieras invitado
	var t := 0.0
	var meta := yo + (p - yo).normalized() * 1.35
	while a.global_position.distance_to(u.suelo(meta)) > 0.12 and t < 6.0:
		await u.get_tree().process_frame
		var dt := u.get_process_delta_time()
		t += dt
		var v := u.suelo(meta) - a.global_position
		a.global_position += v.normalized() * minf(1.9 * dt, v.length())
		a.tocar("Caminar", 0.2, 1.3)
	a.tocar("Quieto", 0.3)
	a.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(yo, a.global_position)
	j.persona.mirar_a = a
	ui.hud(false)
	for x in A.di:
		await ui.di("adrian", x)
	var i := await ui.elige("adrian", A.pide, A.ops)
	await ui.di("adrian", str(A.re[i]), "sonrisa" if i == 0 else "")
	if i == 0:
		u.g.adrian = "cae"
		await ui.di("adrian", A.cae, "sonrisa")
	else:
		u.g.adrian = "cachado"
		var r: Array = A.bien if i == 1 else A.bien3
		await ui.di(r[0], r[1])
		a.gesto = "sorpresa"
		await ui.di("adrian", A.sale)
		Jugo.toca("bien", -6)
		ui.grande("No fue él.", "", 0.9, HoraUI.SOL)
	u.bita.ev("adrian", {"i": i})
	ui.cierra()
	j.persona.mirar_a = null
	a.mirar_a = null
	d.son.musica("", -20, true, 0.6)
	# se va por donde vino
	a.rotation.y = d.mirar_hacia(a.global_position, p)
	a.tocar("Caminar", 0.2, 1.3)
	var w := a.create_tween()
	w.tween_property(a, "global_position", u.suelo(p), 4.0)
	d.j.cam.current = true
	await u.espera(0.5)
