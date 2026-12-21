extends RefCounted
## Atletismo: sale a la pista y corre la prueba con el motor. Devuelve el resultado del motor.
## carrera: {ev, parts, mi, titulo}

func jugar(s: Node, carrera: Dictionary) -> Dictionary:
	var d: Director = s.d
	await d.entrar("pista", 10.0, "entra", ["d3d9dc", 0.75])
	d.son.ambientes({"multitud": -20.0})
	d.j.visible = false
	await d.ui.fundido(0.0, 0.8)
	var c := CarreraPista.new()
	var r: Dictionary = await c.correr(d, d.sala, carrera.ev, carrera.parts, carrera.mi, carrera.titulo)
	d.j.visible = true
	await d.ui.fundido(1.0, 0.6)
	return r
