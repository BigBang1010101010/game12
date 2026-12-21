extends RefCounted
## Natación: entra a la alberca y nada los 50 m libres.

func jugar(s: Semestre, rivales: Array) -> Dictionary:
	var d := s.d
	await d.entrar("alberca", 17.0, "entra", ["e3e9ec", 0.8])
	d.son.ambientes({"alberca": -16.0})
	d.j.visible = false
	await d.ui.fundido(0.0, 0.8)
	var c := CarreraNado.new()
	var r: Dictionary = await c.correr(d, d.sala, Vida.hab("natacion"), rivales)
	d.j.visible = true
	await d.ui.fundido(1.0, 0.6)
	return r
