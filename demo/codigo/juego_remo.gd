extends RefCounted
## Remo: la prueba de 2,000 m en ergómetro, o una regata en el río Charles con el motor del bote.
## carrera: {tipo: erg | regata | head, dist, botes, jugador {nivel, forma, asiento, genero}, titulo}

func jugar(s: Node, carrera: Dictionary) -> Dictionary:
	var d: Director = s.d
	var j: Dictionary = carrera.jugador
	if carrera.tipo == "erg":
		await d.entrar("ergometros", 16.5, "entra", ["e4dccf", 1.0])
		d.son.ambientes({"aves_viento": -22.0})
		d.j.visible = false
		await d.ui.fundido(0.0, 0.8)
		var e := CarreraErg.new()
		var r0: Dictionary = await e.correr(d, d.sala, float(j.nivel), float(j.get("forma", 1.0)), str(j.get("genero", "m")), carrera.titulo)
		d.j.visible = true
		await d.ui.fundido(1.0, 0.6)
		return r0
	await d.entrar("rio", 9.0, "entra", ["c9d2d6", 0.7])
	d.son.ambientes({"aves_viento": -14.0})
	d.j.visible = false
	await d.ui.fundido(0.0, 0.8)
	var c := CarreraRemo.new()
	var r: Dictionary = await c.correr(d, d.sala, float(carrera.dist), carrera.tipo, carrera.botes, j, carrera.titulo)
	d.j.visible = true
	await d.ui.fundido(1.0, 0.6)
	return r
