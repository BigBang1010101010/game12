extends Node
## Portada y la maleta: de donde vienes, como te ves, como te llamas y que guardas.

const CUERPOS := [["jm1", "m"], ["jm2", "m"], ["jm3", "m"], ["jm4", "m"], ["jf1", "f"], ["jf2", "f"], ["jf3", "f"], ["jf4", "f"]]
const TINTES := ["8c1f2f", "2a62b8", "2f8f5a", "e3a02a", "f2ede2", "e0703a"]
var d: Director
var ui: Interfaz
var caja_der: Control
var objeto_pais: Node3D
var _orbita := true

func abrir(dir: Director) -> void:
	d = dir
	ui = d.ui
	d.add_child(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	d.gente.visible = true
	d.m.poner_hora(17.0)
	d.j.position = d.m.punto("portada_jugador", 0.1)
	d.j.vestir(Persona.nueva("jm2"))
	d.j.visible = false
	d.cine.fov = 50
	d.cine.current = true
	ui.hud(false)
	d.son.musica("musica_inicio", -11)
	d.son.ambientes({"aves_viento": -22.0})
	_portada()
	ui.fundido(0.0, 2.0)
	var t := 0.0
	while _orbita:
		t += get_process_delta_time()
		var x := -108.0 + 46.0 * (0.5 - 0.5 * cos(t * 0.035))
		d.cine.look_at_from_position(Vector3(x, 2.4 + 1.2 * sin(t * 0.06), -10.5), Vector3(x + 40, 5.5, -2.0 + 6.0 * sin(t * 0.05)))
		await get_tree().process_frame

func _portada() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	v.position = Vector2(90, 0)
	v.custom_minimum_size = Vector2(430, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	ui.raiz.add_child(v)
	caja_der = v
	var l := ui.etiqueta(Partida.CORTO, 96)
	ui._sombra(l)
	v.add_child(l)
	var s := ui.etiqueta("El primer día", 36, Color("f6dfae"))
	ui._sombra(s)
	v.add_child(s)
	var e := Control.new()
	e.custom_minimum_size.y = 26
	v.add_child(e)
	if Partida.hay():
		v.add_child(ui.boton("Continuar tu día", func():
			_quita()
			_orbita = false
			await ui.fundido(1.0, 0.8)
			Partida.cargar()
			ui.hud(true)
			d.j.visible = true
			d.comenzar()
			queue_free(), 28))
	v.add_child(ui.boton("Empezar", func():
		_quita()
		_aviso(), 28))
	v.add_child(ui.boton("Opciones", func(): ui.menu_pausa(true), 22))
	v.add_child(ui.boton("Créditos", _creditos, 22))

func _quita() -> void:
	if caja_der:
		caja_der.queue_free()
		caja_der = null

func _centro(titulo: String, cuerpo: String, boton: String, f: Callable) -> void:
	var o := ColorRect.new()
	o.color = Color("120c0bb8")
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.raiz.add_child(o)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	p.add_child(v)
	v.add_child(ui.etiqueta(titulo, 36, Interfaz.LATON, true))
	var l := ui.etiqueta(cuerpo, 23, Interfaz.CREMA)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	v.add_child(l)
	v.add_child(ui.boton(boton, func():
		o.queue_free()
		f.call(), 26))

func _creditos() -> void:
	_centro("Créditos", "Campus trazado a partir de los datos abiertos de la ciudad de Cambridge, Massachusetts (dominio público). Harvard es una universidad real; los nombres de sus lugares se usan como referencia y este juego no está afiliado a ella. Los interiores y las personas son inventados.\n\nCuerpos, pieles y ropa: comunidad de MakeHuman (CC0 y CC BY 4.0), con prendas de Mindfront, punkduck, Elvaerwyn, culturalibre, EWS, MargaretToigo, Joel Palmius, Cortu, frankyaye, jujube, namuhekam y spamrakuen, adaptadas para este juego. Rostros y cabello: Microsoft Rocketbox Avatar Library, Copyright (c) 2020 Microsoft, licencia MIT, adaptados y mezclados para este juego. Muebles, texturas y cielos: Poly Haven (CC0). Parte de las animaciones: Universal Animation Library de Quaternius (CC0). Tipografía: Goudy Bookletter 1911 de Barry Schwartz (dominio público). Ambiente de aves y viento: grabación aportada por el autor. La música y los demás sonidos se hicieron para este juego.\n\nHecho con Godot Engine.", "Cerrar", func(): pass)

func _aviso() -> void:
	_centro("Antes de entrar", "Esta historia dura unos 25 minutos. Habla de la ansiedad de sentirse un error, de la muerte de una madre, de un encierro injusto y de una adicción. Nada de eso se muestra de forma explícita.\n\nLa pantalla se oscurece en las orillas cuando crece el miedo. Puedes bajar ese efecto en Opciones.", "Entrar", _apertura)

func _apertura() -> void:
	_orbita = false
	d.son.musica("", -13.0, true, 0.8)
	await ui.fundido(1.0, 0.8)
	Partida.nueva()
	load("res://demo/codigo/apertura.gd").new().abrir(d)
	queue_free()

func _maleta() -> void:
	_orbita = false
	await ui.fundido(1.0, 0.8)
	Partida.nueva()
	Partida.v.tinte = TINTES[0]
	await _cuarto()
	_paso_pais()
	ui.fundido(0.0, 1.2)

func _cuarto() -> void:
	var p: Dictionary = Partida.paises[Partida.v.pais]
	if d.sala.is_empty():
		await d.entrar("casa", 22.0, "parado", ["8a7c74", 0.62], p.pared)
	else:
		d._quitar_sala()
		d.sala = Interiores.casa(d.m, p.pared)
		d.sala.nodo.position = Vector3(3000, 0, 0)
		d.add_child(d.sala.nodo)
	d.son.ambientes({"noche": -24.0})
	d.j.visible = true
	_cosa(Partida.v.pais)
	_vestir()
	d.cine.fov = 46
	d.cine.look_at_from_position(Vector3(3000.95, 1.45, -1.62), Vector3(3000.12, 1.0, 0.35))
	d.cine.h_offset = 0.0
	d.cine.current = true

func _vestir() -> void:
	d.vestir_jugador()
	d.j.global_position = d.marca("parado")
	d.j.cuerpo.rotation.y = d.sala.marcas.parado[1] + PI + 0.25
	d.j.velocity = Vector3.ZERO
	d.j.persona.tocar("Quieto", 0.0)

## El objeto del pais, en la repisa
func _cosa(p: String) -> void:
	var o := Obra.new("Cosa", 9)
	o.en(Vector3.ZERO)
	match p:
		"mexico":
			o.caja("liso", Vector3(0, 0.06, 0), Vector3(0.18, 0.08, 0.07), Color("d8452e"))
			o.caja("liso", Vector3(0.11, 0.1, 0), Vector3(0.07, 0.07, 0.06), Color("2f8f8a"))
			o.caja("liso", Vector3(-0.12, 0.1, 0), Vector3(0.09, 0.02, 0.02), Color("e0b030"), false, 1, Basis(Vector3.BACK, -0.7))
			for x in [-0.06, 0.06]:
				for z in [-0.025, 0.025]:
					o.cil("liso", Vector3(x, 0, z), 0.01, 0.012, 0.07, Color("2f8f8a"), 6)
			for k in 5:
				o.caja("liso", Vector3(-0.07 + k * 0.035, 0.085, 0.036), Vector3(0.014, 0.014, 0.004), Color("f2e6c0"))
			for s in [-1, 1]:
				o.cil("liso", Vector3(0.115, 0.165, s * 0.02), 0.008, 0.002, 0.05, Color("e0b030"), 6)
		"colombia":
			o.caja("liso", Vector3(0, 0.03, 0), Vector3(0.26, 0.06, 0.1), Color("c33b2c"))
			o.caja("liso", Vector3(-0.02, 0.09, 0), Vector3(0.2, 0.05, 0.1), Color("e0b030"))
			o.caja("liso", Vector3(-0.02, 0.14, 0), Vector3(0.22, 0.012, 0.11), Color("2c5fa0"))
			for k in 4:
				o.caja("liso", Vector3(-0.09 + k * 0.05, 0.152, 0), Vector3(0.035, 0.03, 0.06), [Color("7a5238"), Color("4c8a4a"), Color("d8a06a"), Color("c33b2c")][k])
			for x in [-0.08, 0.08]:
				o.cil("liso", Vector3(x, 0.03, -0.055), 0.03, 0.03, 0.11, Color("2a2523"), 12, Basis(Vector3.RIGHT, PI / 2))
		"brasil":
			o.caja("liso", Vector3(0, 0, 0), Vector3(0.24, 0.05, 0.07), Color("2c7fa0"))
			o.caja("liso", Vector3(0, 0.05, 0), Vector3(0.26, 0.012, 0.08), Color("f1e6cc"))
			o.cil("liso", Vector3(0, 0.05, 0), 0.005, 0.005, 0.22, Color("7a5238"), 6)
			o.caja("tela", Vector3(0.05, 0.1, 0), Vector3(0.1, 0.14, 0.004), Color("f1c84a"))
		"nigeria":
			for k in 6:
				o.cil("liso", Vector3(0, k * 0.022, 0), 0.07 + 0.006 * k, 0.073 + 0.006 * k, 0.022, [Color("c99a50"), Color("7a3b24")][k % 2], 18)
		"india", "egipto":
			if p == "india":
				o.caja("roble_claro", Vector3(0, 0.07, 0), Vector3(0.16, 0.1, 0.1), Color("b07a48"))
				o.caja("roble_claro", Vector3(0.1, 0.1, 0), Vector3(0.08, 0.09, 0.08), Color("b07a48"))
				o.caja("roble_claro", Vector3(0.15, 0.02, 0), Vector3(0.022, 0.11, 0.022), Color("a06c3e"))
				o.caja("laton", Vector3(0, 0.172, 0), Vector3(0.1, 0.008, 0.11), Color("c8452e"))
				for x in [-0.05, 0.05]:
					for z in [-0.032, 0.032]:
						o.cil("roble_claro", Vector3(x, 0, z), 0.02, 0.018, 0.08, Color("a06c3e"), 8)
			else:
				for k in 5:
					o.cil("laton", Vector3(0, 0.03 + k * 0.035, 0), [0.04, 0.07, 0.08, 0.07, 0.04][k], [0.07, 0.08, 0.07, 0.04, 0.015][k], 0.035, Color("c79a4b"), 12)
				o.cil("laton", Vector3.ZERO, 0.05, 0.03, 0.03, Color("8d6a30"), 12)
				o.cil("luz", Vector3(0, 0.07, 0), 0.081, 0.081, 0.02, Color("ffd68a"), 12, Basis.IDENTITY, false)
		"corea":
			o.cil("tela", Vector3(0, 0, 0), 0.05, 0.07, 0.08, Color("b8344a"), 14)
			o.cil("tela", Vector3(0, 0.08, 0), 0.07, 0.03, 0.03, Color("b8344a"), 14)
			o.cil("tela", Vector3(0, 0.11, 0), 0.03, 0.06, 0.03, Color("2c5f8a"), 14)
			o.cil("laton", Vector3(0, 0.05, 0.062), 0.02, 0.02, 0.006, Color("e0c060"), 10, Basis(Vector3.RIGHT, PI / 2))
		_:
			o.caja("metal", Vector3(0.02, 0.03, 0), Vector3(0.24, 0.045, 0.1), Color("a33a2a"))
			o.caja("metal", Vector3(0.05, 0.075, 0), Vector3(0.09, 0.05, 0.09), Color("a33a2a"))
			o.caja("liso", Vector3(0.05, 0.08, 0), Vector3(0.094, 0.03, 0.094), Color("cfe0e6"))
			for x in [-0.06, 0.1]:
				o.cil("liso", Vector3(x, 0.03, -0.055), 0.032, 0.032, 0.11, Color("2a2523"), 12, Basis(Vector3.RIGHT, PI / 2))
	var n := o.fin()
	d.sala.nodo.add_child(n)
	n.position = d.sala.marcas.repisa[0]
	n.rotation.y = -PI / 2
	objeto_pais = n

func _pagina(titulo: String, sub: String) -> VBoxContainer:
	_quita()
	var p := PanelContainer.new()
	ui.raiz.add_child(p)
	p.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	p.custom_minimum_size = Vector2(560, 0)
	p.position = Vector2(54, 0)
	caja_der = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 11)
	p.add_child(v)
	v.add_child(ui.etiqueta(titulo, 36, Interfaz.CREMA))
	var l := ui.etiqueta(sub, 21, Interfaz.GRIS)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 500
	v.add_child(l)
	p.modulate.a = 0.0
	_acomoda.call_deferred(p)
	return v

func _acomoda(p: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(p):
		p.position = Vector2(54, (ui.raiz.size.y - p.size.y) * 0.5)
		p.modulate.a = 1.0

func _marcar(b: Button, si: bool) -> void:
	if si:
		b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231"), 8, Interfaz.LATON, 2, 18))
	else:
		b.remove_theme_stylebox_override("normal")

func _siguiente(v: VBoxContainer, atras, sigue: Callable, t := "Siguiente") -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	if atras != null:
		h.add_child(ui.boton("Atrás", atras, 21))
	var b := ui.boton(t, sigue, 26)
	b.name = "Siguiente"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b)

func _paso_pais() -> void:
	var v := _pagina("La maleta", "Mañana sale el avión. ¿Desde dónde?")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 9)
	g.add_theme_constant_override("v_separation", 9)
	v.add_child(g)
	var nota := ui.etiqueta("", 20, Interfaz.LATON)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size = Vector2(500, 52)
	var bs := {}
	var pinta := func():
		for k in bs:
			_marcar(bs[k], k == Partida.v.pais)
		nota.text = Partida.texto("En la repisa, <cosa>. En la cocina, <plato>.")
	for k in Partida.paises:
		var b := ui.boton(Partida.paises[k].lugar, func():
			Partida.v.pais = k
			await _cuarto()
			pinta.call(), 23)
		b.custom_minimum_size.x = 246
		bs[k] = b
		g.add_child(b)
	v.add_child(nota)
	pinta.call()
	_siguiente(v, null, _paso_cuerpo)

func _paso_cuerpo() -> void:
	var v := _pagina("El espejo", "Como tú quieras. No depende de dónde vienes.")
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 9)
	g.add_theme_constant_override("v_separation", 9)
	v.add_child(g)
	var bs := []
	var pinta := func():
		for i in bs.size():
			_marcar(bs[i], CUERPOS[i][0] == Partida.v.cuerpo)
	for i in CUERPOS.size():
		var b := ui.boton(["Él", "Ella"][int(i > 3)] + " %d" % (i % 4 + 1), func():
			Partida.v.cuerpo = CUERPOS[i][0]
			Partida.v.genero = CUERPOS[i][1]
			Partida.v.erase("ropa")
			_vestir()
			pinta.call(), 22)
		b.custom_minimum_size.x = 118
		bs.append(b)
		g.add_child(b)
	v.add_child(ui.etiqueta("El suéter que escogió alguien de tu familia", 20, Interfaz.GRIS))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for c in TINTES:
		var b := ui.boton("", func():
			Partida.v.tinte = c
			Partida.v.erase("ropa")
			_vestir(), 20)
		b.custom_minimum_size = Vector2(56, 44)
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Interfaz.caja(Color(c).lightened(0.12 if e == "hover" else 0.0), 8, Interfaz.CREMA if e != "normal" else Color("6b5138"), 2, 8))
		h.add_child(b)
	pinta.call()
	_siguiente(v, _paso_pais, _paso_nombre)

func _paso_nombre() -> void:
	var v := _pagina("La etiqueta", "Escribe tu nombre en la etiqueta de la maleta.")
	var e := LineEdit.new()
	e.name = "Nombre"
	e.max_length = 14
	e.placeholder_text = "Tu nombre"
	e.text = Partida.v.nombre
	e.add_theme_font_size_override("font_size", 34)
	e.custom_minimum_size = Vector2(500, 62)
	v.add_child(e)
	var sig := func():
		Partida.v.nombre = e.text.strip_edges().replace("<", "").replace(">", "").replace("[", "") if e.text.strip_edges() != "" else ("Alex")
		_paso_objeto()
	e.text_submitted.connect(func(_t): sig.call())
	_siguiente(v, _paso_cuerpo, sig)
	e.grab_focus.call_deferred()

func _paso_objeto() -> void:
	var v := _pagina("Lo último que guardas", "Cabe una cosa más. No le vas a explicar a nadie qué es.")
	var hist := ["cohetes", "medicina", "derecho"]
	var bs := {}
	var pista := ui.etiqueta("", 20, Interfaz.LATON)
	pista.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pista.custom_minimum_size = Vector2(500, 60)
	var mod := [null]
	var pinta := func():
		for k in bs:
			_marcar(bs[k], k == Partida.v.historia)
		pista.text = Partida.historias[Partida.v.historia].pista
		if mod[0]:
			mod[0].queue_free()
		mod[0] = Director.objeto(Partida.v.historia)
		d.sala.nodo.add_child(mod[0])
		mod[0].position = Vector3(-1.38, 0.8, -0.02)
		mod[0].rotation.y = PI + 0.5
		mod[0].scale = Vector3.ONE * 1.3
	for k in hist:
		var b := ui.boton(Partida.historias[k].objeto, func():
			Partida.v.historia = k
			pinta.call(), 25)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bs[k] = b
		v.add_child(b)
	v.add_child(pista)
	pinta.call()
	var w := create_tween()
	w.tween_method(func(t: float): d.cine.look_at_from_position(Vector3(3000.95, 1.45, -1.62).lerp(Vector3(2999.5, 1.55, -1.15), t), Vector3(3000.12, 1.0, 0.35).lerp(Vector3(2998.95, 0.82, 0.1), t)), 0.0, 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	d.j.visible = false
	_siguiente(v, func():
		d.j.visible = true
		d.cine.look_at_from_position(Vector3(3000.95, 1.45, -1.62), Vector3(3000.12, 1.0, 0.35))
		_paso_nombre(), _cerrar, "Cerrar la maleta")

func _cerrar() -> void:
	_quita()
	var h: Dictionary = Partida.historias[Partida.v.historia]
	Partida.v.tienes = h.tienes
	Partida.v.llama = h.llama
	d.son.toca("puerta", -10, 1.5)
	await Guion.correr("maleta_" + Partida.v.historia, ui, d)
	ui.cerrar_dialogo()
	d.son.musica("")
	await ui.fundido(1.0, 1.2)
	Partida.v.escena = "llegada"
	ui.hud(true)
	d.j.visible = true
	d.comenzar()
	queue_free()
