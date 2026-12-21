extends RefCounted
## Escena "patio" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	var a := d.m.punto("puerta_oficina", 0.1) + Vector3(-3.5, 0, -1.5)
	await d.afuera(a, PI / 2, 10.0)
	d.son.ambientes({"aves_viento": -15.0, "murmullo": -33.0})
	d.son.musica("")
	var t := Vector3(a.x - 13, 0.06, a.z + 2.5)
	d.poner("theo", t, d.mirar_hacia(t, a), "Saludar")
	d.actores.theo.gesto = "sonrisa"
	d.estacionar(t + Vector3(1.6, 0, 2.0))
	d.actores.theo.set_meta("bici", 1)
	await d.ui.fundido(0.0, 1.0)
	d.libre(true)
	d.ui.nota("Los bordes de las cosas se ven oscuros. Va a tardar en quitarse.")
	await d.hablar("theo", "theo_1", "Alguien te está saludando", "9:20")
	d.ui.nota("La bici ya es tuya. Súbete con E.")
