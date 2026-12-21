extends RefCounted
## Escena "clase1" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	if d.actores.is_empty():
		var a := d.m.punto("puerta_oficina", 0.1) + Vector3(-10, 0, 2)
		await d.afuera(a, 0.6, 10.0)
		d.estacionar(a + Vector3(2, 0, 2))
		await d.ui.fundido(0.0, 1.0)
		d.libre(true)
	d.son.ambientes({"aves_viento": -15.0, "murmullo": -33.0})
	# Ji-woo y la cadena: ayudar cuesta tiempo y no da nada
	var r := d._ruta_clase(Partida.v.clase1)
	var ji := Rutas.camino(d.j.global_position, r[0])
	var q: Vector3 = ji[mini(ji.size() - 1, 24)] + Vector3(1.6, 0, 1.2)
	if not Partida.v.has("vista.jiwoo_ayuda"):
		var cj := Rutas.celda(q)
		q = Vector3(Rutas.X0 + cj.x * 2 + 1, 0.06, Rutas.Z0 + cj.y * 2 + 1)
		d.poner("jiwoo", q, d.mirar_hacia(q, d.j.global_position), "Agacharse")
		var u := d.uso(d.actores.jiwoo, 2.6, "Ver qué le pasa a su bici")
		_una_vez(d, u, "jiwoo_ayuda", "jiwoo")
	await d.puerta(r[0], r[2], "Ve " + r[1], "9:45", 4.5)
	await d._clase(Partida.v.clase1, 10.2)


static func _una_vez(d: Director, u: Dictionary, guion: String, con: String) -> void:
	while u in d.usos:
		var x = await d._usado
		if x == u:
			d.usos.erase(u)
			await d.platica(guion, con)
			return
