extends RefCounted
## Qué te dejó el día: tres carreras con su razón, las puertas que no abriste, y tres preguntas para saber si de
## verdad divirtió. El reporte se puede copiar y mandar: es lo único que prueba si el diseño funciona.

var u: UnDia
var ui: HoraUI

func correr(x: UnDia) -> void:
	u = x
	ui = u.ui
	u.bita.que = "fin"
	var g := u.g
	var R := u.bita.reporte()
	u.d.ui.fundido(1.0, 0.0)
	# tu día, en una hoja
	var c := carreras(u)
	var ls := ["De lo que vio, le quedan tres caminos:"]
	for k in c:
		ls.append(UnDia.llena("%s. %s" % [k[0], k[1]], {}))
	await Papel.hoja(ui, ls, {"tam": 34, "boton": "Seguir"})
	var no := UnDia.PUERTAS.filter(func(id): return not g.hechas.has(id)).map(func(id): return str(u.T.puertas[id].nombre))
	await Papel.hoja(ui, ["No le dio tiempo de abrir:", (", ".join(no) + ".").replace("!.", "!"), "Mañana siguen ahí."], {"tam": 36, "boton": "Seguir"})
	# tres preguntas de siempre
	var a := []
	for q in [["¿Qué tanto te divertiste?", ["Nada", "Poco", "Más o menos", "Bastante", "Muchísimo"]], ["¿Se te hizo pesado?", ["Mucho", "A ratos", "Casi nada", "Nada"]], ["¿Volverías a jugar mañana?", ["No", "Tal vez", "Sí"]]]:
		a.append(await ui.elige("", q[0], q[1], "", false))
	# y dos con nombre y apellido: qué se queda y qué se va
	var partes: Array = g.hechas.map(func(id): return str(u.T.puertas[id].nombre)) + ["El río", "La fiesta"]
	var i1 := await ui.elige("", "¿Qué repetirías?", partes, "", false)
	var i2 := await ui.elige("", "¿Dónde te aburriste?", ["En ninguna"] + partes, "", false)
	a.append(partes[i1])
	a.append("en ninguna" if i2 == 0 else partes[i2 - 1])
	ui.cierra()
	g.opinion = a
	var t := texto(u, R, a)
	print(t)
	u._apunta("fin", {"opinion": a, "texto": t})
	Partida.v.escena = "undia"
	g.paso = "fin"
	Partida.guardar()
	while true:
		var i := await _ultima(t)
		if i == 0:
			if OS.has_feature("web"):
				# la página lo copia; si el navegador no deja, enseña el texto con su propio botón
				JavaScriptBridge.eval("window.undiaReporte&&window.undiaReporte(%s)" % JSON.stringify(t))
			else:
				DisplayServer.clipboard_set(t)
				ui.aviso("Copiado. Pégalo en el chat.")
			await u.espera(0.6)
			if u.robot:
				return
		elif i == 1:
			if OS.has_feature("web"):
				JavaScriptBridge.eval("window.undiaCreditos&&window.undiaCreditos()")
			else:
				await _creditos()
			if u.robot:
				return
		else:
			if u.robot:
				return
			Partida.v.erase("undia")
			Partida.v.escena = "maleta"
			Partida.guardar()
			u.get_tree().reload_current_scene()
			return

static func carreras(u: UnDia) -> Array:
	var g := u.g
	var p := {}
	var mejor := {}
	for id in g.hechas:
		var P: Dictionary = u.T.puertas[id]
		var r: Dictionary = g.res.get(id, {})
		var v := int(g.veces.get(id, 1))
		var s := 1.0 + 1.3 * (v - 1) + float(r.get("p", 0.5)) + 0.4 * int(r.get("nivel", 1))
		var f: String = P.campo
		p[f] = float(p.get(f, 0.0)) + s
		if not mejor.has(f) or s > mejor[f][0]:
			var por := ""
			if v > 1:
				por = "Repitió «%s» %s sin que nadie se lo pidiera." % [P.nombre, UnDia.veces(v)]
			elif float(r.get("p", 0)) >= 0.9:
				por = "En «%s» casi no falló." % P.nombre
			elif r.get("gano", false):
				por = ["Ganó en «%s» y ni volteó a ver.", "Salió de «%s» caminando más derecho.", "En «%s» le salió. Se rio sol<o|a>."][mejor.size() % 3] % P.nombre
			else:
				por = ["Perdió en «%s» y se quedó pensando.", "En «%s» no le salió. Volteó dos veces hacia la puerta.", "De «%s» salió hablando sol<o|a>. Iba corrigiendo."][mejor.size() % 3] % P.nombre
			mejor[f] = [s, por]
	var l := p.keys()
	l.sort_custom(func(a, b): return p[a] > p[b])
	return l.slice(0, 3).map(func(f): return [u.T.carreras[f], mejor[f][1]])

func texto(u2: UnDia, r: Dictionary, a: Array) -> String:
	var g := u2.g
	var ls := ["UN DÍA, reporte de juego", "Duró %d min. Leyó %d palabras. Tuvo el control %d%% del tiempo." % [int(r.t / 60.0), r.palabras, int(100.0 * r.control / maxf(r.t, 1.0))],
		"Puertas: " + ", ".join(g.hechas.map(func(id): return "%s (x%d%s)" % [id, int(g.veces.get(id, 1)), ", ganó" if g.res.get(id, {}).get("gano", false) else ""])),
		"Saludó a Walter %d veces. Montones: %d. Choques: %d." % [g.saludos.values().filter(func(v): return int(v) >= 0).size(), int(g.montones), int(g.choques)],
		"Diversión %d/5. Pesado %d/4 (4 = nada). Volvería %d/3." % [a[0] + 1, a[1] + 1, a[2] + 1],
		"Repetiría: %s. Se aburrió: %s." % [a[3], a[4]],
		"Rato más largo sin hacer nada: %d s, en %s." % [int(r.peor[0]), r.peor[2]]]
	if u2.bita.fps_n > 0:
		ls.append("Cuadros por segundo: %d en promedio, %d en el peor rato (dibujo %d)." % [int(u2.bita.fps_suma / u2.bita.fps_n), int(u2.bita.fps_peor), u2._cu_nivel])
	return "\n".join(ls).replace("!.", "!")

## Fuera de la página, los créditos se leen aquí mismo
func _creditos() -> void:
	var f := FileAccess.open("res://demo/datos/creditos_undia.txt", FileAccess.READ)
	if f == null:
		return
	var v := Papel.velo(ui, 0.92)
	var s := ScrollContainer.new()
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	s.offset_bottom = -130
	v.add_child(s)
	var l := ui.letra(f.get_as_text(), 24, HoraUI.HUESO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(l)
	var ya := [false]
	var b := ui.boton("Volver", func(): ya[0] = true, HoraUI.SABOR.cuerpo)
	v.add_child(b)
	b.position = Vector2(ui.raiz.size.x * 0.5 - 110, ui.raiz.size.y - 110)
	b.custom_minimum_size.x = 220
	ui.espera = {"tipo": "seguir", "n": 1, "cb": func(_i): ya[0] = true}
	while not ya[0]:
		await ui.get_tree().process_frame
	ui.espera = {}
	await Papel.quita(ui, v)

func _ultima(t: String) -> int:
	var f := Papel.velo(ui, 0.0)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	f.add_child(v)
	v.add_child(ui.sombra(ui.letra("Un día", 92, HoraUI.BLANCO, true, ui.negra), 12))
	var s := ui.letra("Si quieres que mejore, cópialo y pégaselo a Claude:" if not OS.has_feature("web") else ("Tu reporte se guardó en esta página. También lo puedes copiar:" if int(JavaScriptBridge.eval("window.undiaGuardado?1:0")) else "Tu reporte no se guardó. Si quieres, cópialo y mándalo:"), 27, HoraUI.BLANCO, true)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size.x = ui.ancho(900)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(s)
	var c := ui.letra(t, 23, HoraUI.HUESO, true)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.custom_minimum_size.x = ui.ancho(960)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(c)
	var r := [-1]
	var h: BoxContainer = VBoxContainer.new() if ui.parado() else HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	for x in [["Copiar mi reporte", HoraUI.BLANCO], ["Créditos", HoraUI.BLANCO], ["Otro día, otras puertas", HoraUI.SABOR.cuerpo]]:
		var i := h.get_child_count()
		var b := ui.boton(x[0], func(): r[0] = i, x[1])
		b.custom_minimum_size.x = 380 if x[0] != "Créditos" else 220
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	ui.espera = {"tipo": "opciones", "n": 3, "largo": 60, "cb": func(i): r[0] = i}
	while r[0] < 0:
		await ui.get_tree().process_frame
	ui.espera = {}
	await Papel.quita(ui, f)
	return r[0]
