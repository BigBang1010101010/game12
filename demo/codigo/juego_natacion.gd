extends RefCounted
## Natación: entra a Blodgett Pool y nada la prueba con el motor. Devuelve el resultado del motor.
## carrera: {ev, parts, mi, titulo}

func jugar(s: Node, carrera: Dictionary) -> Dictionary:
	var d: Director = s.d
	await d.entrar("alberca", 17.0, "entra", ["e3e9ec", 0.8])
	d.son.ambientes({"alberca": -16.0})
	d.j.visible = false
	await d.ui.fundido(0.0, 0.8)
	var c := CarreraNado.new()
	var r: Dictionary = await c.correr(d, d.sala, carrera.ev, carrera.parts, carrera.mi, carrera.titulo)
	d.j.visible = true
	await d.ui.fundido(1.0, 0.6)
	return r
