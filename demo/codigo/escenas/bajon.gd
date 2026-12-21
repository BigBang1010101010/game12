extends RefCounted
## Escena "bajon" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	# una banca del patio, lejos de la gente
	var b: Array = datos_banca(d, d.m.punto("banca_bajon_cerca"))
	var p := Vector3(b[0], 0.06, b[1])
	var f := Vector3(0, 0, 1).rotated(Vector3.UP, b[2])
	var mira: float = b[2] + PI
	var a := p + f * 14.0
	await d.afuera(Vector3(a.x, 0.1, a.z), d.mirar_hacia(a, p), 17.4)
	d.estacionar(a + Vector3(2, 0, 2))
	Partida.v.tunel = maxf(Partida.num("tunel"), 0.8)
	d.son.ambientes({"aves_viento": -24.0})
	d.son.musica("musica_bajon", -15)
	Partida.v.pose = "Timido"
	await d.ui.fundido(0.0, 1.6)
	d.libre(true)
	var u := d.uso(p, 2.2, "Sentarte")
	d.ui.objetivo("Busca dónde sentarte", p + Vector3(0, 1.4, 0), "17:20")
	while await d._usado != u:
		pass
	d.usos.clear()
	d.ui.objetivo("")
	d.libre(false)
	var lado := f.cross(Vector3.UP)
	d.j.global_position = p - lado * 0.4 - f * 0.02
	d.j.fijo = true
	d.j.cuerpo.rotation.y = mira
	d.j.persona.tocar("Sentado", 0.3)
	d.poner("walter", p + lado * 0.45 - f * 0.02, mira, "Sentado")
	d.actores.walter.visible = false
	d.cine.position = p + f * 2.7 + lado * 1.2 + Vector3(0, 1.25, 0)
	d.cine.look_at(p + Vector3(0, 0.85, 0))
	d.cine.fov = 46
	d.cine.current = true
	await d.espera(2.0)
	d.actores.walter.visible = true
	d.actores.walter.mirar_a = d.j
	await Guion.correr("bajon_2", d.ui, d)
	d.quitar("walter")
	Partida.v.pose = "Quieto"
	# la llamada: se queda en la banca y anochece
	d.ui._panel.visible = false
	await d.ui.fundido(1.0, 1.0)
	d.m.poner_hora(18.7)
	d.m.seguir(p)
	d.son.musica("musica_llamada", -15)
	d.cine.position = p + f * 2.0 - lado * 1.3 + Vector3(0, 1.35, 0)
	d.cine.look_at(p - lado * 0.3 + Vector3(0, 0.98, 0))
	d.cine.current = true
	await d.ui.fundido(0.0, 1.2)
	d.ui._hora.text = "18:45"
	await Guion.correr("llamada_inicio", d.ui, d)
	await Guion.correr("llamada_" + Partida.v.historia, d.ui, d)
	d.ui.cerrar_dialogo()
	await d.ui.fundido(1.0, 1.0)


static func datos_banca(d: Director, cerca: Vector3) -> Array:
	var r: Array = []
	var mejor := INF
	for b in d.m.datos.objetos.banca:
		var x := Vector2(b[0] - cerca.x, b[1] - cerca.z).length()
		if x < mejor:
			mejor = x
			r = b
	return r
