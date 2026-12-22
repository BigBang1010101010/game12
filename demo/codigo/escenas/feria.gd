extends RefCounted
## Escena "feria" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	var c := d.m.punto("plaza")
	var a := c + Vector3(-18, 0.1, 6)
	await d.afuera(a, d.mirar_hacia(a, c), 16.2)
	d.estacionar(a + Vector3(-3, 0, 2))
	d.son.ambientes({"aves_viento": -20.0, "murmullo": -17.0})
	d.son.musica("musica_llegada", -20, true)
	d.lado_k = 0.22
	var puestos := [["ravi", "feria_juicios", "Juicios simulados", "Leer el cartel de juicios"], ["marsh", "feria_ingenieria", "Ingeniería", ""], ["amina", "feria_premed", "Premédicos", ""], ["camila", "feria_internacional", "Comunidad internacional", ""], ["jiwoo", "feria_remo", "Remo", ""], ["", "feria_dona", "Sidra y donas", "Pedir una dona de sidra"]]
	var fer := Node3D.new()
	d.add_child(fer)
	var us := {}
	for i in puestos.size():
		var an := -0.5 + i * TAU / 6.0
		var p := c + Vector3(cos(an) * 9.5, 0.08, sin(an) * 7.5)
		var g := atan2(cos(an) * 9.5, sin(an) * 7.5)
		_puesto(d, fer, i, p, g, puestos[i][2])
		var f := p - Vector3(sin(g), 0, cos(g)) * 0.35
		if puestos[i][0] != "":
			d.poner(puestos[i][0], p + Vector3(sin(g), 0, cos(g)) * 0.9, g)
		if i == 0:
			d.poner("nour", p + Vector3(sin(g), 0, cos(g)) * 0.9 + Vector3(cos(g), 0, -sin(g)) * 0.85, g)
		us[puestos[i][1]] = [d.uso(f - Vector3(sin(g), 0, cos(g)) * 1.0, 2.0, "Mesa de " + puestos[i][2] if puestos[i][0] != "" else puestos[i][3]), puestos[i][0]]
	await d.get_tree().physics_frame
	var rg := RandomNumberGenerator.new()
	rg.seed = 6
	for k in [6, 10, 14][int(Partida.cfg.calidad)]:
		var an: float = -0.5 + (k % 6) * TAU / 6.0 + rg.randf_range(-0.16, 0.16)
		var q := Gente.uno("g%d" % (k * 3 % Gente.CUANTOS + 1), rg)
		fer.add_child(q)
		q.position = c + Vector3(cos(an) * 6.4, 0.08, sin(an) * 4.7) + Vector3(rg.randf_range(-0.9, 0.9), 0, rg.randf_range(-0.7, 0.7))
		q.rotation.y = atan2(-cos(an), -sin(an)) + rg.randf_range(-0.5, 0.5)
		q.tocar("Hablar" if k % 3 == 0 else "Quieto", 0.0)
		q.anim.seek(rg.randf() * 3.0)
	await d.ui.fundido(0.0, 1.0)
	await d.platica("feria_llega")
	var vistas := 0
	d.ui.objetivo("Visita las mesas que quieras (al menos 3)", null, "16:10")
	var ir_se = null
	while true:
		var x = await d._usado
		if ir_se and x == ir_se:
			break
		for k in us:
			if us[k][0] == x:
				d.usos.erase(x)
				if k == "feria_dona":
					d.son.toca("papel", -10)
				await d.platica(k, us[k][1])
				vistas += 1
				if vistas == 3:
					ir_se = d.uso(c + Vector3(-12, 0, -11), 3.0, "Apartarte un momento")
				d.ui.objetivo("Visita las mesas que quieras (al menos 3)" if vistas < 3 else "Sigue en la feria, o apártate un momento", ir_se.n + Vector3(0, 1.8, 0) if ir_se else null, "16:40")
	d.lado_k = 0.7
	d.usos.clear()
	d.ui.objetivo("")
	d.libre(false)
	d.j.cam.current = true
	await Guion.correr("bajon_1", d.ui, d)
	d.ui.cerrar_dialogo()
	await d.ui.fundido(1.0, 1.0)
	fer.queue_free()


static func _puesto(d: Director, fer: Node3D, i: int, p: Vector3, g: float, nombre: String) -> void:
	var o := Obra.new("Puesto", i + 1)
	o.en(Vector3.ZERO)
	var tela: Color = [Color("7a2231"), Color("33415c"), Color("56705c"), Color("c08a35"), Color("4a5f7a"), Color("a9603a")][i]
	o.caja("tela", Vector3(0, 0, 0), Vector3(2.2, 0.8, 0.8), tela, true, 1.5)
	o.caja("roble_claro", Vector3(0, 0.8, 0), Vector3(2.3, 0.03, 0.9), Color("d8b98c"))
	for k in 5:
		o.caja("liso", Vector3(-0.8 + k * 0.4, 0.83, 0.1 * (k % 2)), Vector3(0.2, 0.015 + 0.02 * (k % 3), 0.28), [Color("f4efe2"), tela.lightened(0.3), Color("e7d3a8")][k % 3])
	if i == 5:
		for k in 8:
			o.cil("liso", Vector3(-0.7 + k * 0.2, 0.85, 0.05 * (k % 2)), 0.07, 0.07, 0.045, Color("b4763a"), 12)
	var n := o.fin()
	n.position = p
	n.rotation.y = g
	fer.add_child(n)
	if not d.m.mats.has("_m"):
		d.m.mats["_m"] = d.m._mallas("res://demo/modelos/objetos.glb")
	var mm: Dictionary = d.m.mats["_m"]
	var t := MeshInstance3D.new()
	t.mesh = mm["carpa%d" % (i % 2)]
	t.position = p + Vector3(sin(g), 0, cos(g)) * 0.4
	t.rotation.y = g
	fer.add_child(t)
	var l := Label3D.new()
	l.text = nombre
	l.font = d.ui.serif
	l.font_size = 64
	l.pixel_size = 0.0042
	l.outline_size = 0
	l.modulate = Color("f4ead8")
	l.position = p + Vector3(0, 0.45, 0) - Vector3(sin(g), 0, cos(g)) * 0.42
	l.rotation.y = g + PI
	fer.add_child(l)
