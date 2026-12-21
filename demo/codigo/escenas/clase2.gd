extends RefCounted
## Escena "clase2" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	var r := d._ruta_clase(Partida.v.clase2)
	var a := d.m.punto("puerta_comedor", 0.1) + Vector3(-4, 0, 1)
	await d.afuera(a, d.mirar_hacia(a, r[0]), 14.0)
	d.estacionar(a + Vector3(-2, 0, 3))
	d.son.ambientes({"aves_viento": -15.0, "murmullo": -33.0})
	await d.ui.fundido(0.0, 1.0)
	d.libre(true)
	await d.puerta(r[0], r[2], "Ve " + r[1], "13:40", 4.5)
	await d._clase(Partida.v.clase2, 14.2)
