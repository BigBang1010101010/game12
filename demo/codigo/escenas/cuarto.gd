extends RefCounted
## Escena "cuarto" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	await d.entrar("cuarto", 21.5, "entra", ["8f8a98", 0.65])
	d.son.ambientes({"noche": -30.0})
	d.poner_en("theo", "theo")
	await d.ui.fundido(0.0, 1.2)
	d.libre(true)
	await d.hablar("theo", "cuarto_entra", "Tu cuarto", "21:50")
	var ob := d.marca("objeto")
	var u := d.uso(ob, 1.6, "Poner en el escritorio " + String(Partida.v.tienes))
	d.ui.objetivo("Deja tus cosas en tu escritorio", ob + Vector3(0, 0.6, 0), "21:55")
	while await d._usado != u:
		pass
	d.usos.clear()
	d.ui.objetivo("")
	d.libre(false)
	d.j.persona.tocar("Tomar", 0.2)
	var o := d.objeto(Partida.v.historia)
	d.sala.nodo.add_child(o)
	o.position = d.sala.marcas.objeto[0]
	d.son.toca("papel", -8)
	d.cine.position = ob + Vector3(-0.75, 0.55, -0.95)
	d.cine.look_at(ob + Vector3(0.05, 0.08, 0))
	d.cine.fov = 45
	d.cine.current = true
	await d.espera(1.6)
	d.j.persona.tocar("Quieto", 0.4)
	if Partida.num("mostro") < 1:
		await d.platica("cuarto_theo_muestra", "theo")
		d.libre(false)
	# el final escondido: mostro el objeto, dijo la verdad y ayudo a alguien por nada
	Partida.v.oculto = 1 if Partida.num("mostro") > 0 and Partida.num("dijo_verdad") > 0 and Partida.num("ayudo") > 0 else 0
	d._sentar("silla")
	d.cine.position = d.marca("silla") + Vector3(-1.15, 1.35, -0.75)
	d.cine.look_at(ob + Vector3(-0.1, 0.16, -0.25))
	d.cine.current = true
	await Guion.correr("cierre_" + Partida.v.historia, d.ui, d)
	if Partida.v.oculto:
		await Guion.correr("oculto_" + Partida.v.historia, d.ui, d)
	await Guion.correr("dormir", d.ui, d)
	d.ui.cerrar_dialogo()
	var w := d.create_tween()
	w.tween_method(func(x): Partida.v.tunel = x, Partida.num("tunel"), minf(Partida.num("tunel"), 0.14), 2.0)
	await d.espera(1.5)
	await d.ui.fundido(1.0, 1.6)
