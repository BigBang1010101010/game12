extends RefCounted
## Remo: baja al río Charles y rema una regata de 300 m contra Yale y Princeton.

func jugar(s: Semestre, rivales: Array) -> Dictionary:
	var d := s.d
	await d.entrar("rio", 9.0, "entra", ["c9d2d6", 0.7])
	d.son.ambientes({"aves_viento": -14.0})
	d.j.visible = false
	await d.ui.fundido(0.0, 0.8)
	var c := CarreraRemo.new()
	var r: Dictionary = await c.correr(d, d.sala, Vida.hab("remo"), rivales)
	d.j.visible = true
	await d.ui.fundido(1.0, 0.6)
	return r
