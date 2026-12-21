extends RefCounted
## Escena "oficina" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	d.usos.clear()
	await d.entrar("admisiones", 8.7)
	d.son.ambientes({"sala": -20.0, "platica": -30.0})
	d.poner_en("ines", "recepcion", "Sentado").mirar_a = d.j
	await d.ui.fundido(0.0, 0.9)
	d.libre(true)
	await d.hablar("ines", "recepcion", "Anúnciate en recepción", "8:41")
	var u := d.uso(d.marca("espera"), 1.6, "Sentarte a esperar")
	d.ui.objetivo("Siéntate a esperar", d.marca("espera") + Vector3(0, 1.2, 0), "8:43")
	while await d._usado != u:
		pass
	d.usos.erase(u)
	d.ui.objetivo("")
	d.libre(false)
	d._sentar("espera")
	# la sala se queda sin sonido
	d.son.silencio = 0.0
	var w := d.create_tween()
	w.tween_property(d.son, "silencio", 1.0, 2.0)
	Partida.v.tunel = 0.42
	d.cine.position = d.marca("cam_espera")
	d.cine.look_at(d.marca("espera") + Vector3(0.1, 0.95, 0))
	d.cine.fov = 38
	d.cine.current = true
	await d.espera(2.4)
	await Guion.correr("espera_1", d.ui, d)
	d.ui.cerrar_dialogo()
	d.poner_en("grace", "grace_puerta")
	d.son.silencio = 0.0
	d.son.toca("puerta", -8)
	Partida.v.tunel = 0.3
	await d.platica("grace_puerta", "grace")
	d.libre(false)
	await d.ui.fundido(1.0, 0.5)
	d.poner_en("grace", "grace", "Sentado").mirar_a = d.j
	d._sentar("visita")
	await d.ui.fundido(0.0, 0.6)
	await Guion.correr("grace_1", d.ui, d)
	Partida.v.firmo = 1
	d.ui.cerrar_dialogo()
	await d.ui.fundido(1.0, 0.6)
