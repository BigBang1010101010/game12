extends RefCounted
## El espejo: que sacaste de tu mama y que de tu papa. Sale una mezcla al azar (siempre la misma para
## los mismos papas y nombre) y aqui se ajusta zona por zona, sin salirse de lo que ellos tienen.

var d: Director
var _p: PanelContainer
signal _listo

func abrir(dir: Director) -> void:
	d = dir
	var ui := d.ui
	var g: String = "m" if Partida.v.get("genero", "m") == "m" else "f"
	var pd: Dictionary = Mundo.leer_json("res://demo/datos/padres.json")
	var ma: Dictionary = pd.madres.filter(func(x): return x.id == Partida.v.get("madre", "rosa"))[0]
	var pa: Dictionary = pd.padres.filter(func(x): return x.id == Partida.v.get("padre", "jorge"))[0]
	var h := Rostro.herencia(ma.id, pa.id, g, Partida.v.get("nombre", ""))
	var r := {"zonas": h.zonas.duplicate(), "piel": h.tono, "pelo": 0.5, "ojo": h.ojo, "pecas": 0.0, "estatura": 1.0, "robusto": 0.0}
	r.erase("pelo")
	var extra := {"pelo": "", "barba": "", "color": ""}
	var c := d.m.punto("entrada", 0.1) + Vector3(6, 0, 3)
	await d.afuera(c, 0.9, 9.4)
	d.libre(false)
	ui.ocupado = true
	ui.hud(false)
	d.j.fijo = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	extra.pelo = d.j.persona.datos.pelo
	var cam := func(cerca: bool) -> void:
		var f := Vector3(0, 0, -1).rotated(Vector3.UP, d.j.cuerpo.rotation.y)
		var l := f.cross(Vector3.UP)
		var ce := d.j.global_position + Vector3(0, (1.60 if cerca else 0.98) * float(r.estatura), 0)
		var dist := 1.25 if cerca else 3.3
		d.cine.fov = 36
		d.cine.look_at_from_position(ce + f * dist + Vector3(0, 0.05, 0) - l * dist * 0.30, ce - l * dist * 0.30)
		d.cine.current = true
	cam.call(true)
	var luz := OmniLight3D.new()
	luz.light_color = Color("fff2e2")
	luz.light_energy = 0.7
	luz.omni_range = 5.0
	d.add_child(luz)
	var fr := Vector3(0, 0, -1).rotated(Vector3.UP, d.j.cuerpo.rotation.y)
	luz.global_position = d.j.global_position + fr * 1.6 + Vector3(0, 2.3, 0) - fr.cross(Vector3.UP) * 0.9
	_p = PanelContainer.new()
	_p.add_theme_stylebox_override("panel", Interfaz.caja(Color("1b1311ee"), 14, Interfaz.LATON, 1, 20))
	ui.raiz.add_child(_p)
	var o := Graficos.orillas(d.get_viewport()).y
	_p.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_p.offset_left = -590 - o
	_p.offset_top = 20
	_p.offset_right = -20 - o
	_p.offset_bottom = -20
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_p.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 9)
	sc.add_child(vb)
	var rehace := func() -> void:
		d.j.persona.heredar(r.duplicate(true))
	var pinta := [Callable()]
	var chip := func(t: String, on: bool, f: Callable) -> Button:
		var b := ui.boton(t, func():
			f.call()
			(pinta[0] as Callable).call(), 16)
		if on:
			b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.CREMA, 2, 14))
		return b
	var fila := func(t: String, bs: Array) -> void:
		var f := HBoxContainer.new()
		var e := ui.etiqueta(t, 17)
		e.custom_minimum_size.x = 150
		f.add_child(e)
		var w := HFlowContainer.new()
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for b in bs:
			w.add_child(b)
		f.add_child(w)
		vb.add_child(f)
	pinta[0] = func() -> void:
		for x in vb.get_children():
			x.queue_free()
		vb.add_child(ui.etiqueta("El espejo", 34))
		var t := ui.etiqueta(Rostro.texto_herencia(d.j.persona.rostro.herencia), 16, Interfaz.LATON)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 500
		vb.add_child(t)
		var n := ["Ojos y frente", "Nariz", "Boca", "Mandíbula"]
		for i in 4:
			var z: float = r.zonas[i]
			fila.call(n[i], [chip.call(ma.nombre, z < 0.4, func(): r.zonas[i] = 0.12; rehace.call()), chip.call("Los dos", z >= 0.4 and z <= 0.6, func(): r.zonas[i] = 0.5; rehace.call()), chip.call(pa.nombre, z > 0.6, func(): r.zonas[i] = 0.88; rehace.call())])
		var tonos := []
		for k in [0.1, 0.3, 0.5, 0.7, 0.9]:
			var pr := Rostro.herencia(ma.id, pa.id, g, "", {"piel": k})
			var col := Color(pr.piel.x, pr.piel.y, pr.piel.z).linear_to_srgb()
			var b: Button = chip.call("", false, func(): r.piel = k; rehace.call())
			b.custom_minimum_size = Vector2(50, 38)
			b.add_theme_stylebox_override("normal", Interfaz.caja(col, 8, Interfaz.CREMA if absf(float(r.piel) - k) < 0.11 else Color("5a4632"), 3 if absf(float(r.piel) - k) < 0.11 else 1, 6))
			tonos.append(b)
		fila.call("Piel", tonos)
		var oa := str(Rostro.datos().gente["p_" + ma.id][3])
		var ob := str(Rostro.datos().gente["p_" + pa.id][3])
		var ojos := [oa] if oa == ob else [oa, ob]
		if not "cafe" in ojos:
			ojos.append("cafe")
		fila.call("Ojos", ojos.map(func(q): return chip.call({"cafe": "Café"}.get(q, str(q).capitalize()), r.ojo == q, func(): r.ojo = q; rehace.call())))
		var ps: Dictionary = Rostro.datos().peinados[g]
		fila.call("Pelo", ps.keys().map(func(q): return chip.call(ps[q][1], extra.pelo == q, func(): extra.pelo = q; d.j.persona.peinar(q, d.j.persona.datos.get("pelo_nuevo", ""), extra.barba))))
		fila.call("Tinte", [chip.call("El tuyo", extra.color == "", func(): extra.color = ""; d.j.persona.peinar(extra.pelo, "", extra.barba); rehace.call())] + Armario.datos().colores_pelo.map(func(q):
			var b: Button = chip.call("", false, func(): extra.color = q[0]; d.j.persona.peinar(extra.pelo, q[0], extra.barba))
			b.custom_minimum_size = Vector2(38, 34)
			b.tooltip_text = q[1]
			b.add_theme_stylebox_override("normal", Interfaz.caja(Color(q[0]).lightened(0.08), 8, Interfaz.CREMA if extra.color == q[0] else Color("5a4632"), 3 if extra.color == q[0] else 1, 6))
			return b))
		if Armario.pelo_largo(d.j.persona):
			fila.call("Largo", Armario.LARGOS.map(func(q): return chip.call(q[0], int(d.j.persona.datos.get("corte_pelo", 0)) == q[1], func(): Armario.retoque(d.j.persona, {"corte_pelo": q[1]}))))
		fila.call("Volumen", Armario.VOLUMENES.map(func(q): return chip.call(q[0], int(d.j.persona.datos.get("volumen_pelo", 1)) == q[1], func(): Armario.retoque(d.j.persona, {"volumen_pelo": q[1]}))))
		fila.call("Reflejos", Armario.REFLEJOS.map(func(q): return chip.call(q[0], Armario.reflejo_de(d.j.persona) == q[1], func(): Armario.retoque(d.j.persona, Armario.reflejo(d.j.persona, q[1])))))
		if Armario.reflejo_de(d.j.persona) >= 0:
			fila.call("Su color", Armario.TONOS_PUNTAS.map(func(q):
				var on: bool = str(d.j.persona.datos.get("puntas_pelo", "")) == q
				var b: Button = chip.call("", false, func(): Armario.retoque(d.j.persona, {"puntas_pelo": q}))
				b.custom_minimum_size = Vector2(38, 34)
				b.add_theme_stylebox_override("normal", Interfaz.caja(Color(q), 8, Interfaz.CREMA if on else Color("5a4632"), 3 if on else 1, 6))
				return b))
		if g == "m":
			fila.call("Barba", Armario.datos().barbas.map(func(q): return chip.call(q[1], extra.barba == q[0], func(): extra.barba = q[0]; d.j.persona.peinar(extra.pelo, d.j.persona.datos.get("pelo_nuevo", ""), q[0]))))
		fila.call("Pecas", [["No", 0.0], ["Pocas", 0.45], ["Muchas", 0.9]].map(func(q): return chip.call(q[0], absf(float(r.pecas) - q[1]) < 0.05, func(): r.pecas = q[1]; rehace.call())))
		fila.call("Estatura", [["Baja", 0.95], ["Media", 1.0], ["Alta", 1.05]].map(func(q): return chip.call(q[0], absf(float(r.estatura) - q[1]) < 0.01, func(): r.estatura = q[1]; rehace.call(); cam.call(false))))
		fila.call("Complexión", [["Delgada", -0.15], ["Media", 0.0], ["Fuerte", 0.35], ["Grande", 0.7]].map(func(q): return chip.call(q[0], absf(float(r.robusto) - q[1]) < 0.05, func(): r.robusto = q[1]; rehace.call(); cam.call(false))))
		var pie := HBoxContainer.new()
		pie.add_child(ui.boton("Que decida la vida", func():
			for i in 4:
				r.zonas[i] = randf_range(0.72, 0.9) if randf() < 0.5 else randf_range(0.1, 0.28)
			r.piel = randf_range(0.2, 0.8)
			r.ojo = ojos.pick_random()
			r.pecas = [0.0, 0.0, 0.0, 0.45, 0.9].pick_random()
			extra.pelo = ps.keys().pick_random()
			d.j.persona.datos.pelo = extra.pelo
			rehace.call()
			cam.call(true)
			(pinta[0] as Callable).call(), 17))
		pie.add_child(ui.boton("Ver la cara", func(): cam.call(true), 15))
		var ok := ui.boton("Así soy", func(): _listo.emit(), 21)
		pie.add_child(ok)
		vb.add_child(pie)
	(pinta[0] as Callable).call()
	await ui.fundido(0.0, 0.8)
	if OS.has_environment("AUTO"):
		await d.get_tree().create_timer(0.6).timeout
		if OS.has_environment("FOTOS"):
			await RenderingServer.frame_post_draw
			d.get_viewport().get_texture().get_image().save_jpg(OS.get_environment("FOTOS") + "/espejo.jpg", 0.92)
	else:
		await _listo
	Partida.v.rasgos = r
	var ro: Dictionary = Armario.ropa()
	ro.pelo = extra.pelo
	ro.barba = extra.barba
	ro.retoques = Armario.retoques_de(d.j.persona)
	if extra.color != "":
		ro.color = extra.color
	Partida.v.ropa = ro
	Partida.guardar()
	_p.queue_free()
	luz.queue_free()
	await ui.fundido(1.0, 0.6)
	ui.ocupado = false
	ui.hud(true)
	d.j.fijo = false
	d.vestir_jugador()
