extends Node
class_name Semestre
## El primer año jugable (interfaz). Toda la lógica vive en demo/codigo/logica/ y trabaja
## sobre Partida.v.anio; aquí solo se muestra y se decide.
##   P  agenda de la semana        Espacio/botón  vivir el día
##   T  teléfono                   M  mapa del campus
## Pantallas: Agenda, Cursos, Gente, Dinero, Clubes, Deportes, Teléfono.

const DIAS := ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
const BLOQUES := [["manana", "Mañana 9-13"], ["tarde", "Tarde 14-18"], ["noche", "Noche 19-23"]]
var d: Director
var ui: Interfaz
var v: Dictionary
var rng := RandomNumberGenerator.new()
var hud: PanelContainer
var _info: Label
var _barras := {}
var _panel: Control
var auto := false
var _ocupado := false
var _usos := {}
var campus: CampusVivo
var misiones: Misiones
var historia: Historia
var auto_ya := false

static func empezar(dir: Director) -> void:
	var s := Semestre.new()
	s.d = dir
	s.ui = dir.ui
	s.name = "Semestre"
	dir.add_child(s)
	s._arrancar()

func _arrancar() -> void:
	auto = OS.has_environment("AUTO")
	if auto and OS.has_environment("SOLO_DEPORTE"):
		get_viewport().disable_3d = true   # hasta que empiece la carrera
	rng.randomize()
	if auto:
		rng.seed = 7
		for x in d.get_children():
			if x.has_method("tecla") and x.has_method("foto"):
				x.queue_free()
	Partida.v.escena = "semestre"
	if not Partida.v.has("anio") or int(Partida.v.anio.get("version", 0)) < 2:
		await _inicio_del_anio()
	v = Partida.v.anio
	if not v.has("semilla"):
		v.semilla = rng.randi() % 900000 + 1
	Partida.guardar()
	ui.hud(true)
	campus = CampusVivo.crear(self)
	misiones = Misiones.crear(self)
	historia = Historia.crear(self)
	_hud()
	await d.afuera(d.m.punto("patio", 0.1), 0.4, 8.4)
	registrar_usos()
	campus.amanecer()
	misiones.poner()
	historia.poner()
	await ui.fundido(0.0, 1.0)
	d.libre(true)
	d._usado.connect(_al_usar)
	if Datos.n(v, "flag.tuto_vida") < 1 and campus.activo and not auto:
		Datos.pon(v, "flag.tuto_vida", 1)
		await _aviso("El campus tiene su propio reloj", "Una hora aquí dura poco más de un minuto y corre mientras caminas. Las clases empiezan contigo o sin ti: si no estás en el salón, es falta.\n\nA la izquierda está lo de hoy. Lo dorado no se puede dejar para mañana; lo azul es lo que decide si pasas, pasas bien o pasas con todo. Toca cualquiera y la marca te lleva.\n\nTodos los que ves tienen nombre, carrera y horario. En \"Ahora\" ves qué clases hay en este momento, qué partidos van corriendo y dónde está cada conocido.\n\nSi no quieres caminar un día completo, \"Terminar el día\" sigue tu agenda por ti.")
	await historia.amanece()
	if not historia.viva() and int(v.dia) > 0 and not v.has("sin_hist") and not auto:
		v.sin_hist = 1
		await _aviso("Hay una historia nueva", "Los tres primeros capítulos se viven desde el primer día. Esta partida ya iba avanzada, así que sigue libre. Para vivirlos, empieza una partida nueva.")
	if auto:
		_piloto.call_deferred()

## Lugares del campus donde se puede hacer algo (al volver de un interior hay que ponerlos otra vez)
func registrar_usos() -> void:
	_usos.cuarto = d.uso(d.m.punto("puerta_dormitorio", 0.0), 4.0, "Entrar a tu cuarto")
	_usos.estudiar = d.uso(d.m.punto("escalinata_abajo", 0.0), 5.0, "Entrar a Widener")
	_usos.comer = d.uso(d.m.punto("puerta_comedor", 0.0), 5.0, "Entrar a Annenberg")
	_usos.ciencias = d.uso(d.m.punto("puerta_ciencias", 0.0), 4.5, "Science Center: clases")
	_usos.sever = d.uso(Vector3(101.5, 0.0, 17.0), 4.5, "Sever Hall: clases")
	if misiones:
		misiones.poner()
	if historia:
		historia.poner()
	_usos.deportes = d.uso(d.m.punto("patio", 0.0) + Vector3(5, 0, 5), 4.0, "Complejo deportivo")

# ================================================================ arranque del año

func _inicio_del_anio() -> void:
	var opts := {"historia": Partida.v.get("historia", "cohetes"), "economia": Partida.v.get("economia", "media"), "privilegio": int(Partida.v.get("privilegio", 10)), "privilegio_modo": Partida.v.get("privilegio_modo", "realista"), "grupo": Partida.v.get("grupo", "camila"), "genero": "f" if Partida.v.get("genero", "m") == "f" else "m", "pais": str(Partida.v.get("pais", "mexico")).to_lower()}
	if Partida.v.has("raza"):
		opts.familia = {"madre": Partida.v.get("madre", ""), "padre": Partida.v.get("padre", "")}
	opts.reparto = await _reparto(int(opts.privilegio), str(opts.privilegio_modo))
	var pref := await _preferencias()
	opts.atraccion = pref[0]
	opts.intereses = pref[1]
	var a := {}
	Anio.nuevo(a, opts)
	opts.cursos = await elegir_cursos(a, "otono")
	Academico.inscribir(a, "otono", opts.cursos)
	Economia.mover(a, 0, -float(Economia.cfg().gastos.libros_por_curso) * 4, "libros")
	Partida.v.anio = a

func _reparto(puntos: int, modo: String) -> Dictionary:
	var r := {} if modo != "realista" else _al_azar(puntos)
	var vb := _velo()
	_texto(vb, "Con qué llegas", 36)
	var quedan := _texto(vb, "", 20, Interfaz.LATON)
	_texto(vb, "En modo realista la suerte reparte tus %d puntos." % puntos if modo == "realista" else "Cada punto es un nivel con el que ya llegas. Los que no uses se guardan para inscribirte a un deporte.", 17, Interfaz.GRIS)
	if Partida.v.has("raza"):
		var hd: Dictionary = Datos.de("herencias")
		var ma: Dictionary = hd.madres.get(Partida.v.get("madre", ""), {})
		var pa: Dictionary = hd.padres.get(Partida.v.get("padre", ""), {})
		if not ma.is_empty() and not pa.is_empty():
			_texto(vb, "Aparte, lo que ya traes de casa: tu mamá te enseñó a %s; tu papá, a %s." % [ma.sabe, pa.sabe], 17, Color("e7d3a8"))
	var filas := {}
	var cuenta := func() -> int:
		var s := 0
		for k in r:
			s += int(r[k])
		return s
	var pinta := func():
		quedan.text = "Puntos de privilegio: %d de %d por repartir" % [puntos - cuenta.call(), puntos]
		for k in filas:
			filas[k].text = "●".repeat(int(r.get(k, 0))) + "○".repeat(6 - int(r.get(k, 0)))
	for h in [["ciencias", "Ciencias"], ["humanidades", "Humanidades"], ["lenguaje", "Escritura"], ["social", "Facilidad social"], ["resistencia", "Resistencia"], ["natacion", "Natación"], ["remo", "Remo"], ["atletismo", "Atletismo"]]:
		var f := HBoxContainer.new()
		var n := ui.etiqueta(h[1], 20)
		n.custom_minimum_size.x = 240
		f.add_child(n)
		var menos := ui.boton("−", func():
			if int(r.get(h[0], 0)) > 0:
				r[h[0]] = int(r[h[0]]) - 1
				pinta.call(), 20)
		var mas := ui.boton("+", func():
			if cuenta.call() < puntos and int(r.get(h[0], 0)) < 6:
				r[h[0]] = int(r.get(h[0], 0)) + 1
				pinta.call(), 20)
		menos.disabled = modo == "realista"
		mas.disabled = modo == "realista"
		f.add_child(menos)
		var pips := ui.etiqueta("", 22, Interfaz.LATON)
		pips.custom_minimum_size.x = 150
		f.add_child(pips)
		filas[h[0]] = pips
		f.add_child(mas)
		vb.add_child(f)
	pinta.call()
	var b := ui.boton("Así empiezo", func(): pass, 24)
	vb.add_child(b)
	await _espera_boton(b, "reparto")
	_cerrar()
	return r

func _al_azar(puntos: int) -> Dictionary:
	var r := {}
	var hs := ["ciencias", "humanidades", "lenguaje", "social", "resistencia", "natacion", "remo", "atletismo"]
	while puntos > 0:
		var h: String = hs[rng.randi() % hs.size()]
		if int(r.get(h, 0)) < 6:
			r[h] = int(r.get(h, 0)) + 1
			puntos -= 1
	return r

func _preferencias() -> Array:
	var vb := _velo()
	_texto(vb, "Quién eres aquí", 36)
	_texto(vb, "Lo que te interesa decide con quién congenias. A quién te atrae decide con quién puede haber romance (nada explícito).", 17, Interfaz.GRIS)
	var elegidos := []
	var g := HFlowContainer.new()
	var nombres := {"ciencias": "Ciencias", "politica": "Política", "lectura": "Lectura", "fiesta": "Fiesta", "musica": "Música", "derecho": "Derecho", "arte": "Arte", "deporte": "Deporte", "videojuegos": "Videojuegos"}
	for i in nombres:
		var cb := CheckBox.new()
		cb.text = nombres[i]
		cb.add_theme_font_size_override("font_size", 19)
		cb.toggled.connect(func(on): if on: elegidos.append(i) else: elegidos.erase(i))
		g.add_child(cb)
	_texto(vb, "Tus intereses (elige hasta tres)", 20, Interfaz.LATON)
	vb.add_child(g)
	_texto(vb, "¿Quién te atrae?", 20, Interfaz.LATON)
	var atr := ["ninguno"]
	var h := HBoxContainer.new()
	var opciones := [["m", "Hombres"], ["f", "Mujeres"], ["ambos", "Ambos"], ["ninguno", "Prefiero sin romance"]]
	var bs := []
	for o in opciones:
		var b := ui.boton(o[1], func():
			atr[0] = o[0]
			for x in bs:
				x.modulate = Color(1, 1, 1, 0.55)
			bs[opciones.find(o)].modulate = Color.WHITE, 19)
		bs.append(b)
		h.add_child(b)
	vb.add_child(h)
	var listo := ui.boton("Seguir", func(): pass, 24)
	vb.add_child(listo)
	if auto:
		elegidos = ["ciencias", "musica", "deporte"]
		atr[0] = "ambos"
	await _espera_boton(listo, "preferencias")
	_cerrar()
	if elegidos.is_empty():
		elegidos = ["lectura"]
	return [atr[0], elegidos.slice(0, 3)]

## Elegir 4 cursos sin choques (y Expos en algún semestre)
func elegir_cursos(a: Dictionary, sem: String) -> Array:
	var sugeridos := Anio.elegir_cursos(a, sem)
	var sel := sugeridos.duplicate()
	var vb := _velo()
	_texto(vb, "Cursos de %s" % ("otoño" if sem == "otono" else "primavera"), 36)
	_texto(vb, "Elige cuatro. Ya vienen marcados los que sugiere tu concentración (%s). Los que chocan de horario no se pueden tomar juntos." % Academico.cat().concentraciones[a.get("historia", "cohetes")].nombre, 17, Interfaz.GRIS)
	var aviso := _texto(vb, "", 18, Color("c98f7e"))
	var checks := {}
	for id in Academico.ofertas(sem):
		if Academico.ya_tomo(a, id):
			continue
		var c: Dictionary = Academico.cat().cursos[id]
		var cb := CheckBox.new()
		var dias := ", ".join((c.dias as Array).map(func(x): return DIAS[int(x)]))
		cb.text = "%s   ·   %s %d-%d h   ·   %s" % [c.nombre, dias, c.ini, c.fin, ["", "ligero", "medio", "pesado"][int(c.dif)]]
		cb.add_theme_font_size_override("font_size", 17)
		cb.button_pressed = id in sel
		cb.toggled.connect(func(on):
			if on and not id in sel:
				sel.append(id)
			elif not on:
				sel.erase(id)
			var e := Academico.valida(a, sem, sel)
			aviso.text = " ".join(e))
		checks[id] = cb
		vb.add_child(cb)
	var listo := ui.boton("Inscribirme", func(): pass, 24)
	vb.add_child(listo)
	while true:
		await _espera_boton(listo, "cursos_" + sem)
		var e := Academico.valida(a, sem, sel)
		if e.is_empty():
			break
		aviso.text = " ".join(e)
		if auto:
			sel = sugeridos
			break
	_cerrar()
	return sel

# ================================================================ HUD

## Musica del campus: cambia con la hora y la estacion, y calla a ratos para que se oiga el lugar
func poner_musica() -> void:
	if campus == null or not campus.activo or d.j.dentro:
		return
	var h := campus.hora()
	var n := "musica_noche" if h >= 18.5 else ("musica_invierno" if Calendario.estacion(int(v.dia)).nieve > 0.4 else "musica_primavera" if int(v.dia) >= 189 else "musica_otono" if int(v.dia) in range(30, 92) and h >= 12.0 else "musica_tarde" if h >= 12.0 else "musica_manana")
	d.son.musica(n, -21.0, false, 2.5)

func _hud() -> void:
	hud = PanelContainer.new()
	hud.add_theme_stylebox_override("panel", Interfaz.caja(Color("16100ecc"), 10, Color("6b5138"), 1, 12))
	var vb := VBoxContainer.new()
	hud.add_child(vb)
	_info = ui.etiqueta("", 15, Interfaz.LATON)
	vb.add_child(_info)
	for k in [["energia", "Energía", Color("e0b24a")], ["salud", "Salud", Color("7fb069")], ["estres", "Estrés", Color("c4573f")]]:
		var h := HBoxContainer.new()
		var l := ui.etiqueta(k[1], 14)
		l.custom_minimum_size.x = 62
		h.add_child(l)
		var b := ProgressBar.new()
		b.custom_minimum_size = Vector2(150, 11)
		b.show_percentage = false
		var f := StyleBoxFlat.new()
		f.bg_color = k[2]
		f.set_corner_radius_all(4)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(1, 1, 1, 0.12)
		bg.set_corner_radius_all(4)
		b.add_theme_stylebox_override("fill", f)
		b.add_theme_stylebox_override("background", bg)
		h.add_child(b)
		_barras[k[0]] = b
		vb.add_child(h)
	# lo de siempre a la vista; lo demas, detras de "Más"
	var g := GridContainer.new()
	g.columns = 2
	var mas := GridContainer.new()
	mas.columns = 2
	mas.visible = false
	var pon := func(donde: GridContainer, l: Array) -> void:
		for x in l:
			var b := ui.boton(x[0], func(): if _libre(): x[1].call(), 14)
			b.name = "hud_" + str(x[0]).split(" ")[0]
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			donde.add_child(b)
	pon.call(g, [["Teléfono (T)", func(): telefono()], ["Ahora", func(): ahora()], ["Terminar el día", func(): vivir(1)]])
	var bm := ui.boton("Más", func():
		mas.visible = not mas.visible
		(g.get_node("hud_mas") as Button).text = "Menos" if mas.visible else "Más"
		hud.reset_size(), 14)
	bm.name = "hud_mas"
	g.add_child(bm)
	pon.call(mas, [["Saltar días", func(): saltar()], ["Tu cuarto", func(): if not d.j.dentro: _ir_a_cuarto()], ["Agenda (P)", func(): agenda()], ["Misiones", func(): misiones.panel()], ["Cursos", func(): cursos()], ["Gente", func(): gente()], ["Dinero", func(): dinero()], ["Clubes", func(): clubes()], ["Deportes", func(): deportes()], ["Pintar scooter", func(): historia.repintar()]])
	vb.add_child(g)
	vb.add_child(mas)
	ui.raiz.add_child(hud)
	hud.position = Vector2(d.ui.raiz.size.x - 300 - Graficos.orillas(get_viewport()).y, 80)

func _libre() -> bool:
	return _panel == null and not ui.ocupado and not _ocupado and not d.j.dentro and not (historia and historia._corriendo)

func _process(_dt: float) -> void:
	if hud == null or v.is_empty():
		return
	hud.visible = _panel == null and not ui.ocupado and not d.j.dentro and not (historia and historia._corriendo) and not (d.recorrido and d.recorrido.leyendo())
	var di := int(v.dia)
	_info.text = "%s%s\n$%d   ·   %s" % [Calendario.nombre(mini(di, Calendario.ultimo_dia())), ("\n" + campus.linea()) if campus and campus.activo else "", Economia.dinero(v), ("promedio %.2f" % float(v.academico.gpa)) if float(v.academico.gpa) > 0 else "sin promedio aún"]
	_barras.energia.max_value = Cuerpo.maximo(v)
	_barras.energia.value = Cuerpo.get_(v, "energia")
	_barras.salud.value = Cuerpo.get_(v, "salud")
	_barras.estres.value = Cuerpo.get_(v, "estres")
	for k in Partida.v:
		if str(k).begins_with("visto."):
			Datos.pon(v, k, 1)

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo) or not _libre() or not d.j.libre:
		return
	match ev.physical_keycode:
		KEY_SPACE:
			vivir(1)
		KEY_P:
			agenda()
		KEY_T:
			telefono()

func _ir_a_cuarto() -> void:
	_usos.clear()
	hud.modulate.a = 0.0
	await d.armario.mi_cuarto(self)
	hud.modulate.a = 1.0

func _al_usar(u) -> void:
	if u == _usos.get("cuarto"):
		_ir_a_cuarto()
		return
	if d.j.dentro or historia._corriendo:
		return
	if historia.al_usar(u) or Secundarias.al_usar(self, u) or Noches.al_usar(self, u) or Secretos.al_usar(self, u) or campus.al_usar(u) or misiones.al_usar(u):
		return
	if u == _usos.get("estudiar"):
		if campus.activo:
			await EscenasVida.biblioteca(self)
		else:
			cursos()
	elif u == _usos.get("comer"):
		if campus.activo:
			await EscenasVida.comedor(self)
		else:
			Cuerpo.comer(v)
			ui.titular("Comes en Annenberg", "Se te quita el hambre.")
			d.libre(true)
	elif u == _usos.get("ciencias"):
		clases_en("ciencias")
	elif u == _usos.get("sever"):
		clases_en("sever")
	elif u == _usos.get("deportes"):
		deportes()

# ================================================================ pantallas: utilidades

func _velo() -> VBoxContainer:
	d.libre(false)
	ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _panel:
		_panel.queue_free()
	_panel = ColorRect.new()
	(_panel as ColorRect).color = Color("0d0a09e0")
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.raiz.add_child(_panel)
	var s := ScrollContainer.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(s)
	var c := CenterContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Interfaz.caja(Color("1b1311f2"), 14, Interfaz.LATON, 1, 24))
	c.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	vb.custom_minimum_size.x = 820
	p.add_child(vb)
	return vb

func _cerrar() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	ui.ocupado = false
	if d.j:
		d.libre(true)

func _texto(vb: Control, t: String, tam := 20, c := Interfaz.CREMA) -> Label:
	var l := ui.etiqueta(t, tam, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 800
	vb.add_child(l)
	return l

static func _mayus(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)

func _fila(vb: Control, textos: Array, botones: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 620
	for i in textos.size():
		var l := ui.etiqueta(textos[i], 21 if i == 0 else 17, Interfaz.CREMA if i == 0 else Interfaz.GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 620
		col.add_child(l)
	h.add_child(col)
	for b in botones:
		# un dedo cabe: ni flacos ni estirados a lo alto de la fila
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(maxf(b.custom_minimum_size.x, 92.0 if botones.size() > 1 else 150.0), maxf(b.custom_minimum_size.y, 52.0))
		h.add_child(b)
	vb.add_child(h)
	return h

func _volver(vb: Control) -> void:
	vb.add_child(ui.boton("Volver", func(): _cerrar(), 20))

## Espera a que se pulse un botón; el piloto lo pulsa solo (y toma una foto)
func _espera_boton(b: Button, foto: String) -> void:
	if auto:
		await get_tree().create_timer(0.3).timeout
		await _foto(foto)
		return
	await b.pressed

var _n_foto := 0
func _foto(n: String) -> void:
	if not OS.has_environment("FOTOS"):
		return
	# de una por una: si dos se enciman, la primera apaga el 3D y la otra sale gris
	while _tomando:
		await get_tree().process_frame
	_tomando = true
	await _toma_foto(n)
	_tomando = false

var _tomando := false
func _toma_foto(n: String) -> void:
	# CLIPDE=nombre: solo interesa ese momento; lo demas ni se dibuja
	if OS.has_environment("CLIPDE") and not OS.get_environment("CLIPDE") in n:
		return
	# ALTA=2: el 3D solo se enciende (con todo) para la foto; lo demas corre rapido y sin dibujar
	var alta := OS.has_environment("ALTA")
	var vp := get_viewport()
	if alta:
		if n in ["reparto", "preferencias", "cursos_otono", "pregunta"] and not OS.has_environment("CONMENU"):
			return
		vp.disable_3d = OS.has_environment("TESTIGO")
		Partida.cfg.calidad = int(OS.get_environment("ALTA"))
		d.m.poner_calidad()
		vp.scaling_3d_scale = 1.0
		for i in 4:
			await get_tree().process_frame
	if OS.has_environment("MEMORIA"):
		prints("MEM", n, "texturas MB", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, "buffers MB", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) >> 20, "video MB", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20, "estatica MB", OS.get_static_memory_usage() >> 20, "tri", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), "draw", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	await RenderingServer.frame_post_draw
	_n_foto += 1
	if not OS.has_environment("CLIPDE"):
		get_viewport().get_texture().get_image().save_jpg(OS.get_environment("FOTOS") + "/a%02d_%s.jpg" % [_n_foto, n], 0.93 if alta else 0.85)
	if alta:
		print("FOTO ", n, " ", Time.get_ticks_msec() / 1000, " triangulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k dibujos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " cam ", vp.get_camera_3d().global_position, " ve ", -vp.get_camera_3d().global_basis.z, " yo ", d._cabeza("yo"), " otros ", d.actores.keys().map(func(k): return [k, d._cabeza(k)]), " plano ", d._plano)
		# CLIP=60: ademas de la foto graba ese numero de cuadros seguidos (con --fixed-fps 24 salen a tiempo real)
		# PARTE=2/8: varias maquinas simulan lo mismo y cada una solo dibuja su tramo
		if OS.has_environment("CLIP"):
			var vel := Engine.time_scale
			Engine.time_scale = 1.0
			var total := int(OS.get_environment("CLIP"))
			var de := 0
			var a := total
			if OS.has_environment("PARTE"):
				var pa := OS.get_environment("PARTE").split("/")
				de = total * int(pa[0]) / int(pa[1])
				a = total * (int(pa[0]) + 1) / int(pa[1])
			# si alguien esta hablando, el clip empieza con la frase
			var habla: bool = ui._panel.visible and ui.opciones_visibles.is_empty()
			if habla:
				Persona.habla_inicio = Persona.ahora()
				d._toma_t = 0.0
			# cada maquina arranca igual: misma pose, mismo parpadeo, mismo azar en cada cuadro
			var gente := []
			for e in get_tree().root.find_children("*", "Skeleton3D", true, false):
				if e.get_parent() and e.get_parent().get_parent() is Persona:
					gente.append(e.get_parent().get_parent())
			for i in gente.size():
				# al hablar se escoge al azar entre dos posturas: en el clip siempre es la misma
				if gente[i].actual in ["Quieto", "Hablar"]:
					var n_: String = "Hablar" if habla and gente[i] == d.actores.get(ui.hablante) else "Quieto"
					gente[i].actual = ""
					gente[i].tocar(n_, 0.0)
				gente[i].siembra(101 + i * 17)
			# la camara se acomoda otra vez, ya con esa pose: asi todas las maquinas la ponen en el mismo punto
			if ui._panel.visible and ui.opciones_visibles.is_empty() and ui.hablante != "" and d.actores.has(ui.hablante):
				vp.disable_3d = true
				for k in 40:
					seed(900 + k)
					await get_tree().process_frame
				d._plano = maxi(d._plano, 1)
				d._camara_dialogo(ui.hablante, "")
				for i in gente.size():
					if gente[i] == d.actores.get(ui.hablante) and gente[i].actual in ["Quieto", "Hablar"]:
						gente[i].actual = ""
						gente[i].tocar("Hablar", 0.0)
					gente[i].siembra(101 + i * 17)
			if historia._al_clip.is_valid():
				historia._al_clip.call()
			# TESTIGO=1: no dibuja; escribe donde quedo cada quien, para saber si dos corridas salen iguales
			if OS.has_environment("TESTIGO"):
				de = total
				a = total
				vp.disable_3d = true
				for q in total:
					seed(5000 + q)
					await get_tree().process_frame
				var su := []
				for e in get_tree().root.find_children("*", "Skeleton3D", true, false):
					var po: Vector3 = e.global_position + e.get_bone_global_pose(e.find_bone("head")).origin
					su.append("%.3f,%.3f,%.3f" % [po.x, po.y, po.z])
				su.sort()
				print("TESTIGO ", n, " cuadro ", Engine.get_process_frames(), " azar ", randi(), " n ", su.size(), " ", hash(str(su)), " cam ", get_viewport().get_camera_3d().global_transform, " fov ", get_viewport().get_camera_3d().fov)
				print("QUIENES ", su)
			for q in a:
				seed(5000 + q)
				vp.disable_3d = q < de - 4   # unos cuadros antes, para que la luz de rebote ya este lista
				if habla:
					ui._texto.visible_characters = int(q / 24.0 * 46.0)
					ui._sigue_lbl.visible = false
				await get_tree().process_frame
				if q < de:
					continue
				await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_jpg(OS.get_environment("FOTOS") + "/c_%s_%03d.jpg" % [n, q], 0.95)
			Engine.time_scale = vel
			print("CLIP ", n, " ", Time.get_ticks_msec() / 1000)
			if OS.has_environment("CLIPDE"):
				get_tree().quit()
		vp.disable_3d = true

# ================================================================ vivir

## Vive n días seguidos; se detiene en cada decisión y al final muestra el resumen
func vivir(n: int) -> void:
	if OS.has_environment("VERVIVIR"):
		prints("    vivir", n, "dia", v.dia, "ocupado", _ocupado, "activo", campus.activo, "terminado", Anio.terminado(v))
	if _ocupado or Anio.terminado(v):
		return
	if not await historia.antes_de_dormir():
		return
	n = historia.limita(n)
	_ocupado = true
	var lineas := []
	for i in n:
		if Anio.terminado(v):
			break
		if Anio.necesita_inscripcion(v):
			if Datos.n(v, "flag.bloqueo") > 0 and not Economia.pagar_emergencia(v, int(v.dia)):
				await _aviso("Inscripción bloqueada", "No pagaste el préstamo de emergencia. Consigue el dinero y págalo en Dinero.")
				break
			var sel := await elegir_cursos(v, "primavera")
			Anio.inscribir_primavera(v, sel)
		await _examenes_de_hoy(n)
		var r := Anio.dia(v, rng)
		lineas.append(["dia", Calendario.nombre(r.d)])
		lineas.append_array(r.log)
		for dec in r.decisiones:
			await _decidir(r.d, dec)
		var con := Romance.pelea(v, r.d)
		if con != "":
			await _pleito(con)
	Partida.guardar()
	await _resumen(lineas)
	if Anio.terminado(v):
		await _fin_del_anio()
		_ocupado = false
		return
	if campus.se_vive(int(v.dia)):
		if d.j.dentro or n >= 1:
			campus.devolver_todos()
			campus.acompana = ""
			await d.afuera(d.m.punto("puerta_dormitorio", 0.1), d.mirar_hacia(d.m.punto("mira_dormitorio"), d.m.punto("puerta_dormitorio")), 8.0)
			registrar_usos()
			campus.amanecer()
			await ui.fundido(0.0, 0.7)
			d.libre(true)
			_ocupado = false
			if not auto and n == 1 and historia.hoy().is_empty():
				ui.nota("%s. %s" % [Calendario.nombre(int(v.dia)), _hoy_hay()])
			await historia.amanece()
	else:
		campus.activo = false
	_ocupado = false

## Saltar hasta el siguiente dia que importa, o hasta el domingo
func saltar() -> void:
	var a := historia.siguiente_dia()
	if a < 0:
		vivir(7 - Calendario.dow(int(v.dia)))
		return
	if historia.pendiente():
		await historia.antes_de_dormir()
		return
	var n := a - int(v.dia)
	var i := await pregunta("Saltar días", "La historia sigue el %s. Mientras tanto, tu agenda decide por ti: clases, trabajo, estudio." % Calendario.nombre(a).to_lower(), ["Ir directo a ese día (%d %s)" % [n, "día" if n == 1 else "días"], "Solo hasta mañana", "Quedarme aquí"])
	if i < 2:
		vivir(n if i == 0 else 1)

## Una linea con lo que trae el dia
func _hoy_hay() -> String:
	var l := []
	for p in Partidos.del_dia(v, int(v.dia)):
		l.append("%s a las %d:00" % [p.titulo, p.h])
	return "Hoy hay " + l[0] + "." if not l.is_empty() else ""

func _examenes_de_hoy(dias: int) -> void:
	for id in Academico.actuales(v, Calendario.semestre(int(v.dia))):
		for k in v.cursos[id].examenes:
			var e: Dictionary = v.cursos[id].examenes[k]
			if int(e.dia) == int(v.dia) and float(e.nota) < 0.0 and not e.has("jugado"):
				var i := await pregunta("Examen %s de %s" % [k, str(v.cursos[id].nombre).split(":")[0]], "Es hoy. Tu dominio es de %d%%; a estas alturas se espera %d%%. Te califican contra %d personas." % [v.cursos[id].dominio, Academico.esperado(v.cursos[id].semestre, int(v.dia)), Vida.inscritos(v, id, v.cursos[id].semestre).size()], ["Contestarlo tú (tu nota puede subir o bajar 9 puntos)", "Que salga según lo que estudiaste"])
				if i == 0:
					await Practica.examen(self, id, k)
				else:
					e.jugado = 0.0

func _pleito(id: String) -> void:
	Social.g(v, id).pelea = 1
	var antes := _ocupado
	_ocupado = false
	await EscenasVida.cita(self, id, "pelea_" + id)
	_ocupado = antes
	if float(Social.g(v, id).rom) < 12.0:
		Social.terminar(v, int(v.dia), id, "ellos")
		await _aviso("Se acabó", "%s te pide que ya no se vean por un tiempo." % Social.p(id).nombre)

## Una pregunta con botones; devuelve el numero de la opcion
func pregunta(titulo: String, texto: String, ops: Array) -> int:
	var vb := _velo()
	_texto(vb, titulo, 32)
	_texto(vb, Partida.texto(texto), 19, Color("e9dcc4"))
	var r := [-1]
	for i in ops.size():
		var b := ui.boton(Partida.texto(str(ops[i])), func(): r[0] = i, 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 800
		vb.add_child(b)
	if auto:
		await get_tree().create_timer(0.15).timeout
		await _foto("pregunta")
		r[0] = 0
	while r[0] < 0:
		await get_tree().process_frame
	_cerrar()
	return r[0]

## Corre los efectos de una escena escrita sin mostrarla (pruebas)
func _auto_escena(n: String) -> void:
	for x in Guion.escenas[n]:
		if x.k == "op":
			for y in x.l[0].sub:
				if y.k == "orden" and str(y.t).split(" ")[0] in ["rom", "rel", "sabe"]:
					await d.orden(y.t)

# ================================================================ clases, estudio, gente en vivo

func clases_en(edif: String) -> void:
	if not campus.activo:
		cursos()
		return
	var di := campus.dia()
	var h := int(campus.hora())
	var vb := _velo()
	_texto(vb, "Science Center" if edif == "ciencias" else "Sever Hall", 34)
	_texto(vb, "Clases a esta hora (%s). Puedes entrar de oyente a cualquiera." % CampusVivo.reloj_txt(campus.hora()), 16, Interfaz.GRIS)
	var hay := false
	if Calendario.hay_clases(di):
		for id in Academico.ofertas(Calendario.semestre(di)):
			var k: Dictionary = Academico.cat().cursos[id]
			if CampusVivo.edificio(id) != edif or not Calendario.dow(di) in (k.dias as Array).map(func(x): return int(x)):
				continue
			var mia: bool = v.cursos.has(id) and v.cursos[id].semestre == Calendario.semestre(di)
			var pronto := campus.hora() >= float(k.ini) - 0.5
			if h >= int(k.fin) or not pronto:
				if mia and h < int(k.fin):
					hay = true
					_fila(vb, ["%s (tuya)" % k.nombre, "Empieza a las %d:00." % int(k.ini)], [ui.boton("Esperar", func():
						_cerrar()
						await campus.pasar(maxi(0, int(k.ini) - int(campus.hora())), "agenda", true)
						clases_en(edif), 17)])
				continue
			hay = true
			var n: int = Vida.en(v, "aula:" + id, di, maxi(h, int(k.ini))).size()
			_fila(vb, [str(k.nombre) + ("   ·   tu clase" if mia else ""), "%d-%d h   ·   %d personas adentro   ·   %s" % [k.ini, k.fin, n, EscenasVida.profe(id)[1]]], [ui.boton("Entrar" if mia else "De oyente", func(): _entrar_clase(id, mia), 17)])
	if historia and historia.hoy().get("obj", []).any(func(o): return o.hace == "evento:clase" and historia.abierto(o)):
		var sig := campus.siguiente()
		if sig.is_empty() or sig.tipo != "clase":
			for id in Academico.actuales(v, Calendario.semestre(di)):
				if CampusVivo.edificio(id) == edif and not hay:
					hay = true
					_fila(vb, [str(v.cursos[id].nombre), "Sesión de repaso. La da alguien de tercer año con muy buena letra."], [ui.boton("Entrar", func(): _entrar_clase(id, true), 17)])
	if not hay:
		_texto(vb, "A esta hora no hay clases aquí. Los salones están abiertos y vacíos.", 18, Interfaz.GRIS)
	_volver(vb)

func _entrar_clase(id: String, mia: bool) -> void:
	_cerrar()
	var falta := float(Academico.cat().cursos[id].ini) - campus.hora()
	if falta > 0.0:
		# llegaste antes: se espera a que empiece
		campus.pasar(1, "libre", false)
	EscenasVida.clase(self, id, mia)

## Sentado en Widener: que, como y cuanto
func estudiar_aqui() -> void:
	var di := campus.dia()
	var sem := Calendario.semestre(di)
	var ids := Academico.actuales(v, sem)
	var hecho := [""]
	var vb := _velo()
	_texto(vb, "Una mesa en Widener", 32)
	var met := str(v.agenda.get("metodo", "practicar"))
	_texto(vb, "Cómo estudias: %s. %s" % [Academico.METODOS[met][0], Academico.METODOS[met][1]], 17, Interfaz.LATON)
	var h := HBoxContainer.new()
	for m in Academico.METODOS:
		var b := ui.boton(Academico.METODOS[m][0], func(): v.agenda.metodo = m; hecho[0] = "otra", 14)
		b.disabled = m == met
		h.add_child(b)
	vb.add_child(h)
	for id in ids:
		var c: Dictionary = v.cursos[id]
		var t := Academico.proxima(v, di, id)
		var hace := di - int(c.get("dia_est", -99))
		_fila(vb, [str(c.nombre).split(":")[0], "dominio %d%%   ·   %s%s" % [c.dominio, "hoy ya estudiaste esto" if hace == 0 else ("lo tocaste hace %d días" % hace if hace < 60 else "no lo has tocado"), ("   ·   %s vence %s" % [str(t.nombre).split(" ")[0], Calendario.nombre(int(t.dia) + int(t.extension)).split(",")[0]]) if not t.is_empty() else ""]], [ui.boton("1 hora", func(): hecho[0] = "1:" + id, 15), ui.boton("2 horas", func(): hecho[0] = "2:" + id, 15), ui.boton("Practicar", func(): hecho[0] = "p:" + id, 15)])
	vb.add_child(ui.boton("Levantarte", func(): hecho[0] = "no", 19))
	if auto:
		hecho[0] = "p:" + ids[0] if not ids.is_empty() else "no"
	while hecho[0] == "":
		await get_tree().process_frame
	_cerrar()
	d.libre(false)
	if hecho[0] == "no":
		return
	if hecho[0] == "otra":
		await estudiar_aqui()
		return
	var x: PackedStringArray = str(hecho[0]).split(":")
	if x[0] == "p":
		await Practica.sesion(self, x[1])
		await campus.pasar(1, "libre", true)
	else:
		var antes := float(v.cursos[x[1]].dominio)
		await campus.pasar(int(x[0]), "estudiar:" + x[1], true)
		ui.nota("%s: dominio %d%% (+%.1f)." % [str(v.cursos[x[1]].nombre).split(":")[0], v.cursos[x[1]].dominio, v.cursos[x[1]].dominio - antes])

## Hablar con alguien que conoces, en persona
func charla(id: String) -> void:
	var x: Dictionary = Social.g(v, id)
	var p := Social.p(id)
	var di := campus.dia()
	d.con_quien = id
	var esc := Romance.charla(v, di, id)
	if esc != "":
		Romance.paso_charla(v, di, id)
		if auto:
			await _auto_escena(esc)
		else:
			await d.platica(esc, id)
			if d.j.fijo or d.j.dentro:
				d.j.libre = not d.j.fijo
		Social.cambia(v, di, id, 1.0)
	var an := Vida.animo(v, id)
	var pareja = Vida.estado(v).parejas.get(id, "")
	var ops := [["¿Cómo vas?", "como"]]
	if not d.j.dentro and campus.acompana != id:
		ops.append(["Caminar juntos", "caminar"])
	if x.estado == "interes" and float(x.rom) >= float(Social.cfg().romance.invitar):
		ops.append(["Invitarle a salir", "invitar"])
	if x.estado in ["saliendo", "pareja"] and int(x.get("ult_cita", -9)) != di:
		ops.append(["Salir hoy en la noche", "cita"])
	elif x.estado == "" and Social.compatible(v, id) and float(x.rel) >= 22 and pareja == "":
		ops.append(["Coquetear un poco", "coqueteo"])
	ops.append(["Seguir con lo tuyo", ""])
	var txt := "%s. %s%s" % [_mayus(Romance.etapa(v, id)), "Hoy " + an + ". " if an != "" else "", ("Sale con %s." % Social.p(pareja).nombre) if pareja != "" else ""]
	var i := await pregunta(p.nombre, txt, ops.map(func(o): return o[0]))
	match ops[i][1]:
		"como":
			if str(Vida.estado(v).animo.get(id, [""])[0]) in ["triste", "presion", "molesto"]:
				Brujula.gusto(v, "cuida")
			Social.cambia(v, di, id, 1.2)
			Cuerpo.cambia(v, "estres", -1.0)
			var a := Vida.por_id(v, id)
			var h := int(campus.hora()) + 1
			var dice := {"triste": "\"Regular\", dice. Lo dice mirando al piso.", "bien": "\"Muy bien\", dice, y se le nota.", "presion": "\"No me preguntes\", dice. Luego te cuenta todo.", "enamorado": "\"Bien. Muy bien. ¿Por qué? ¿Se nota?\"", "molesto": "\"Bien.\" Pausa. \"No.\""}
			var cual := str(Vida.estado(v).animo.get(id, [""])[0])
			await _aviso(p.nombre, "%s En una hora %s." % [dice.get(cual, "\"Ahí la llevo\", dice."), str(Vida.donde(v, a, di, mini(h, 23)).hace).replace("está en", "va a estar en")])
		"caminar":
			campus.acompana = id
			d.usos.erase(campus._amigos.get(id))
			campus._amigos.erase(id)
			Social.cambia(v, di, id, 2.0)
			ui.nota("%s camina contigo." % p.nombre)
		"invitar":
			if Social.invitar(v, di, id, rng):
				await _aviso("Dijo que sí", "%s se queda un segundo de más antes de contestar. Dice que sí. Quedan para hoy en la noche." % p.nombre)
				await salir_con(id)
			else:
				await _aviso("Todavía no", "%s te dice que ahorita no, y lo dice con cuidado." % p.nombre)
		"cita":
			await salir_con(id)
		"coqueteo":
			var ok := rng.randf() < 0.3 + float(x.rel) / 120.0
			Social.cambia_romance(v, di, id, 5.0 if ok else 0.0)
			if ok and float(x.rom) >= 14.0:
				x.estado = "interes"
			await _aviso(p.nombre, "Se ríe y no cambia de tema. Eso ya es algo." if ok else "No se da cuenta, o hace como que no.")
	if not d.j.dentro:
		d.libre(true)

## Una cita: la escena escrita que toca o, si ya se acabaron, un lugar que escojas
func salir_con(id: String) -> void:
	var di := int(v.dia)
	var esc := Romance.escena_cita(v, id)
	var x: Dictionary = Social.g(v, id)
	if campus.activo and campus.hora() < 18.0:
		await campus.pasar(18 - int(campus.hora()), "agenda", true)
		if not v.has("hoy") or v.hoy.fin:
			return
	if esc != "":
		if x.estado == "interes":
			x.estado = "saliendo"
			x.desde = di
		await EscenasVida.cita(self, id, esc)
		Romance.paso_cita(v, di, id, esc)
		Economia.mover(v, di, -12.0, "cita")
	else:
		var ks := Romance.LUGARES.keys()
		var i := await pregunta("¿A dónde van?", "A %s le gusta: %s." % [Social.p(id).nombre, ", ".join(Social.p(id).intereses)], ks.map(func(k): return "%s%s" % [Romance.LUGARES[k][0], "   ·   $%d" % Romance.LUGARES[k][1] if Romance.LUGARES[k][1] > 0 else ""]))
		Economia.mover(v, di, -float(Romance.LUGARES[ks[i]][1]), "cita")
		var r := Romance.cita_libre(v, di, id, ks[i])
		await _aviso(Romance.LUGARES[ks[i]][0], r.texto)
	x.horas_semana = float(x.horas_semana) + 2.0
	if campus.activo and v.has("hoy"):
		await campus.pasar(2, "cita:" + id, false)
		if v.has("hoy") and not v.hoy.fin:
			campus.entrar()
			await campus.salir(d.m.punto("patio", 0.1), d.m.punto("escalinata_abajo"))

# ================================================================ ahora: lo que pasa en este momento

func ahora() -> void:
	var vb := _velo()
	var di := campus.dia()
	var h := campus.hora() if campus.activo else 12.0
	_texto(vb, "Ahora mismo", 34)
	_texto(vb, "%s, %s" % [Calendario.nombre(di), CampusVivo.reloj_txt(h)] if campus.activo else "El campus está en receso.", 17, Interfaz.LATON)
	if campus.activo:
		var f := campus.siguiente()
		if not f.is_empty():
			_fila(vb, ["Lo tuyo: %s a las %d:00" % [f.nombre, f.ini], "En %s." % campus.lugar_de(f)], [ui.boton("Esperar", func():
				_cerrar()
				campus.pasar(maxi(0, int(f.ini) - int(campus.hora())), "agenda"), 15), ui.boton("Guíame", func():
				_cerrar()
				ui.objetivo("%s, %s" % [f.nombre, campus.lugar_de(f)], campus.punto_de(f) + Vector3(0, 1.9, 0)), 15)])
		vb.add_child(ui.boton("Dejar pasar una hora", func(): _cerrar(); campus.pasar(1, "agenda"), 16))
	var ps := Partidos.del_dia(v, di)
	if not ps.is_empty():
		_texto(vb, "Partidos", 22, Interfaz.LATON)
	for p in ps:
		var bts := []
		if campus.activo and p.sala != "" and h < float(p.h) + float(p.dura) and h >= float(p.h) - 2.0:
			bts.append(ui.boton("Ir", func(): _ir_partido(p), 16))
		_fila(vb, [Partidos.linea(v, p, h), p.lugar], bts)
	var m := Vida.mapa(v, di, int(h))
	if campus.activo:
		_texto(vb, "En el campus", 22, Interfaz.LATON)
		var cl := []
		for k in m:
			if str(k).begins_with("aula:"):
				cl.append("%s (%d)" % [str(Academico.cat().cursos[str(k).substr(5)].nombre).split(":")[0], m[k].size()])
		if not cl.is_empty():
			_texto(vb, "En clase: " + ", ".join(cl) + ".", 16, Color("d9ccb4"))
		_texto(vb, "Annenberg %d   ·   Widener %d   ·   el Yard %d   ·   Harvard Square %d   ·   gimnasio %d" % ["comedor", "biblioteca", "patio", "plaza", "gimnasio"].map(func(k): return m.get(k, []).size()), 16, Color("d9ccb4"))
		for x in campus._sucesos:
			_fila(vb, [x.def.titulo, "Está pasando ahora."], [ui.boton("Guíame", func():
				_cerrar()
				ui.objetivo(x.def.titulo, x.nodo.global_position + Vector3(0, 1.9, 0)), 15)])
	_texto(vb, "Tus conocidos", 22, Interfaz.LATON)
	for id in v.social.gente:
		if float(v.social.gente[id].rel) < 10:
			continue
		var an := Vida.animo(v, id)
		_texto(vb, "%s %s.%s" % [Social.p(id).nombre, Vida.ahora(v, id, di, int(h)), " Hoy " + an + "." if an != "" else ""], 16, Color("e9dcc4"))
	var ns: Array = Vida.estado(v).noticias
	if not ns.is_empty():
		_texto(vb, "Lo último", 22, Interfaz.LATON)
		for x in ns.slice(0, 6):
			_texto(vb, "%s  ·  %s" % [Calendario.nombre(int(x[0])).split(",")[0].capitalize(), x[1]], 15, Color("d9ccb4"))
	_volver(vb)

func _ir_partido(p: Dictionary) -> void:
	_cerrar()
	if campus.hora() < float(p.h):
		await campus.pasar(int(p.h) - int(campus.hora()), "agenda", true)
	await EscenasVida.partido(self, p)

func _decidir(dia: int, dec: Dictionary) -> void:
	var vb := _velo()
	_texto(vb, dec.titulo, 32)
	_texto(vb, dec.texto, 19, Color("e9dcc4"))
	var elegido := [-1]
	for i in dec.opciones.size():
		var b := ui.boton(dec.opciones[i][0], func(): elegido[0] = i, 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(b)
	if auto:
		await get_tree().create_timer(0.2).timeout
		await _foto("decision_" + str(dec.id).get_slice("_", 0))
		elegido[0] = Anio.elegir(v, dec, "equilibrado", rng)
	while elegido[0] < 0:
		await get_tree().process_frame
	_cerrar()
	var extra := Eventos.resolver(v, dia, dec, elegido[0], rng)
	if Datos.get_dict(v, "flag").has("compite"):
		await _competencia(dia, str(v.flag.compite), str(v.flag.compite_nombre))
		v.flag.erase("compite")
	if extra != "":
		await _aviso(dec.titulo, extra)

func _aviso(titulo: String, texto: String) -> void:
	var vb := _velo()
	_texto(vb, titulo, 30)
	_texto(vb, texto, 19, Color("e9dcc4"))
	var b := ui.boton("Seguir", func(): pass, 22)
	vb.add_child(b)
	await _espera_boton(b, "aviso")
	_cerrar()

func _resumen(lineas: Array) -> void:
	var vb := _velo()
	_texto(vb, "Lo que pasó", 30)
	var colores := {"dia": Interfaz.LATON, "examen": Color("e7d3a8"), "calificacion": Color("e7d3a8"), "academico": Interfaz.LATON, "falta": Color("c98f7e"), "salud": Color("c98f7e"), "estres": Color("c98f7e"), "dinero": Color("bcd3a8"), "beca": Color("bcd3a8"), "trabajo": Color("c98f7e"), "deporte": Color("c98f7e")}
	var mostrados := 0
	for l in lineas:
		if mostrados > 40:
			break
		_texto(vb, ("" if l[0] == "dia" else "   ") + str(l[1]), 18 if l[0] == "dia" else 16, colores.get(l[0], Color("d9ccb4")))
		mostrados += 1
	_texto(vb, "Energía %d   ·   Salud %d   ·   Estrés %d   ·   Dinero $%d" % [Cuerpo.get_(v, "energia"), Cuerpo.get_(v, "salud"), Cuerpo.get_(v, "estres"), Economia.dinero(v)], 18, Interfaz.LATON)
	var b := ui.boton("Seguir", func(): pass, 22)
	b.name = "SeguirDia"
	vb.add_child(b)
	await _espera_boton(b, "resumen")
	_cerrar()

# ================================================================ agenda

const OPCIONES_BASE := [["descanso", "Descansar"], ["estudiar:urgente", "Estudiar lo más urgente"], ["grupo_estudio:urgente", "Estudiar con tu grupo"], ["oficina:urgente", "Horas de oficina"], ["social:grupo", "Salir con tu grupo"], ["gimnasio", "Gimnasio"], ["explorar", "Caminar por el campus"], ["telefono", "Estar en el teléfono"]]

func _opciones_plan() -> Array:
	var r := OPCIONES_BASE.duplicate()
	for id in Academico.actuales(v, Calendario.semestre(int(v.dia))):
		r.append(["estudiar:" + id, "Estudiar " + str(v.cursos[id].nombre).split(":")[0]])
	if Clubes.comp_activo(v) != "":
		r.append(["comp", "Trabajar en tu comp"])
	for id in v.social.gente:
		var x: Dictionary = v.social.gente[id]
		if float(x.rel) >= 20:
			r.append(["social:" + id, "Salir con " + Social.p(id).nombre])
		if x.estado in ["saliendo", "pareja"]:
			r.append(["cita:" + id, "Cita con " + Social.p(id).nombre])
	return r

func agenda() -> void:
	var vb := _velo()
	_texto(vb, "Tu semana", 34)
	var fijos: Array = v.agenda.fijos
	if fijos.is_empty():
		_texto(vb, "Sin compromisos fijos.", 16, Interfaz.GRIS)
	for f in fijos:
		_texto(vb, "%s   ·   %s   ·   %d-%d h" % [f.nombre, ", ".join((f.dias as Array).map(func(x): return DIAS[int(x)])), f.ini, f.fin], 16, Color("e7d3a8"))
	for c in Agenda.conflictos(v):
		_texto(vb, "Choque de horario: %s y %s. Gana el primero; al otro faltas." % c, 16, Color("c98f7e"))
	_texto(vb, "Tiempo libre (toca una casilla para cambiarla)", 20, Interfaz.LATON)
	var ops := _opciones_plan()
	var g := GridContainer.new()
	g.columns = 4
	g.add_child(ui.etiqueta("", 14))
	for b in BLOQUES:
		g.add_child(ui.etiqueta(b[1], 14, Interfaz.LATON))
	for i in 7:
		g.add_child(ui.etiqueta(DIAS[i], 16, Interfaz.CREMA))
		for b in BLOQUES:
			var actual: String = v.agenda.plan[str(i)][b[0]]
			var nombre := actual
			for o in ops:
				if o[0] == actual:
					nombre = o[1]
			var bt := ui.boton(nombre, func(): _elegir_plan(i, b[0]), 13)
			bt.custom_minimum_size = Vector2(230, 36)
			bt.clip_text = true
			g.add_child(bt)
	vb.add_child(g)
	var met := str(v.agenda.get("metodo", "practicar"))
	_texto(vb, "Cómo estudias: %s. %s" % [Academico.METODOS[met][0], Academico.METODOS[met][1]], 16, Interfaz.LATON)
	var hm := HBoxContainer.new()
	for mm in Academico.METODOS:
		var bm := ui.boton(Academico.METODOS[mm][0], func(): v.agenda.metodo = mm; agenda(), 14)
		bm.disabled = mm == met
		hm.add_child(bm)
	vb.add_child(hm)
	_texto(vb, "Hora de dormir y cafés por día", 20, Interfaz.LATON)
	var g2 := GridContainer.new()
	g2.columns = 7
	for i in 7:
		var k := str(i)
		var hd: float = v.agenda.dormir[k]
		var bt := ui.boton("%s %s" % [DIAS[i], _hora(hd)], func():
			var lista := [22.0, 23.0, 23.5, 24.0, 25.0, 26.0]
			v.agenda.dormir[k] = lista[(lista.find(float(v.agenda.dormir[k])) + 1) % lista.size()]
			agenda(), 13)
		g2.add_child(bt)
	for i in 7:
		var k := str(i)
		if not v.agenda.has("cafe"):
			v.agenda.cafe = {}
		var bt := ui.boton("☕ %d" % int(v.agenda.cafe.get(k, 0)), func():
			v.agenda.cafe[k] = (int(v.agenda.cafe.get(k, 0)) + 1) % 4
			agenda(), 13)
		g2.add_child(bt)
	vb.add_child(g2)
	var lunes := int(v.dia) - Calendario.dow(int(v.dia))
	for i in 7:
		var horas := 24.0 + Agenda.despertar(v, lunes + i + 1) - float(v.agenda.dormir[str(i)])
		if horas < 7.0:
			_texto(vb, "Noche del %s: duermes %.1f horas porque al otro día te levantas a las %d." % [DIAS[i].to_lower(), horas, Agenda.despertar(v, lunes + i + 1)], 15, Color("c98f7e"))
	_texto(vb, "Dormir menos de 7 horas o tomar mucho café se cobra en salud. Si faltas a un turno o entreno, cuenta.", 15, Interfaz.GRIS)
	var h := HBoxContainer.new()
	for p in [["Equilibrada", "equilibrado"], ["Estudio intenso", "estudioso"], ["Más vida social", "fiestero"]]:
		h.add_child(ui.boton("Plantilla: " + p[0], func():
			var plan_viejo: Dictionary = v.agenda.plan.duplicate(true)
			_plantilla(p[1])
			agenda(), 15))
	vb.add_child(h)
	_volver(vb)

func _hora(h: float) -> String:
	var hh := int(h) % 24
	return "%d:%s" % [hh, "30" if fmod(h, 1.0) > 0.1 else "00"]

func _plantilla(nombre: String) -> void:
	for i in 7:
		var k := str(i)
		match nombre:
			"estudioso":
				v.agenda.plan[k] = {"manana": "estudiar:urgente", "tarde": "estudiar:urgente", "noche": "estudiar:urgente" if i < 5 else "social:grupo"}
			"fiestero":
				v.agenda.plan[k] = {"manana": "estudiar:urgente" if i < 5 else "descanso", "tarde": "social:grupo" if i % 2 == 0 else "estudiar:urgente", "noche": "social:grupo"}
			_:
				v.agenda.plan[k] = {"manana": "estudiar:urgente" if i < 6 else "descanso", "tarde": "estudiar:urgente" if i % 3 != 2 else "gimnasio", "noche": "estudiar:urgente" if i in [0, 2, 3] else "social:grupo"}

func _elegir_plan(dia: int, bloque: String) -> void:
	var vb := _velo()
	_texto(vb, "%s, %s" % [DIAS[dia], bloque], 30)
	for o in _opciones_plan():
		vb.add_child(ui.boton(o[1], func():
			v.agenda.plan[str(dia)][bloque] = o[0]
			agenda(), 18))
	vb.add_child(ui.boton("Volver", func(): agenda(), 18))

# ================================================================ cursos

func cursos() -> void:
	var vb := _velo()
	var di := int(v.dia)
	_texto(vb, "Cursos", 34)
	_texto(vb, "Promedio acumulado: %.2f   ·   Percentil promedio: %s   ·   Advertencias: %d%s" % [float(v.academico.gpa), "%.0f" % float(v.academico.apr) if v.academico.has("apr") else "aún no", int(v.academico.advertencias), "   ·   " + str(v.academico.honor) if v.academico.has("honor") else ""], 17, Interfaz.LATON)
	_texto(vb, "Aquí tu letra depende de tu lugar en el grupo: solo puede haber A para el 20% más cuatro personas, y los honores se dan por percentil promedio. Es la regla que Harvard aprobó en mayo de 2026 para empezar en otoño de 2027.", 14, Interfaz.GRIS)
	for id in v.cursos:
		var c: Dictionary = v.cursos[id]
		var nota := "   ·   final %s" % Academico.letra_de(c) if float(c.nota) >= 0 else ""
		var asis := "%d%%" % (100.0 * float(c.asistidas) / maxf(1.0, c.horas_clase))
		_texto(vb, "%s  (%s)%s" % [c.nombre, "otoño" if c.semestre == "otono" else "primavera", nota], 19)
		_texto(vb, "Dominio %d%%   ·   asistencia %s   ·   participación %d" % [c.dominio, asis, c.oficina], 15, Interfaz.GRIS)
		if float(c.nota) >= 0.0:
			_texto(vb, "   Lugar %d de %d   ·   percentil %.0f   ·   hubo %d A" % [c.lugar, c.n, c.percentil, c.tope], 15, Color("e7d3a8"))
		else:
			var va := Academico.como_voy(v, id)
			if not va.is_empty():
				_texto(vb, "   Vas en el lugar %d de %d (percentil %.0f). Hoy sería %s. Alcanzan A los primeros %d.%s" % [va.lugar, va.n, va.percentil, va.letra, va.tope, " Te faltan %d lugares." % (va.lugar - va.tope) if va.lugar > va.tope else ""], 15, Color("bcd3a8") if va.letra == "A" else Color("e7d3a8"))
			_fila(vb, ["", ""], [ui.boton("Practicar este curso", func(): _practicar_desde_panel(id), 14)])
		for t in c.tareas:
			var vence: int = int(t.dia) + int(t.extension)
			if float(t.nota) < 0 and vence >= di and vence - di <= 10:
				var bts := []
				if vence - di <= 2 and int(t.extension) == 0:
					bts.append(ui.boton("Pedir extensión", func():
						var ok := Academico.extension(v, di, t.id)
						ui.titular("Extensión concedida: 3 días más" if ok else "No te dieron la extensión")
						cursos(), 14))
				_fila(vb, ["   %s: %d%% hecho, vence %s" % [t.nombre, 100.0 * float(t.hecho) / float(t.horas), Calendario.nombre(vence)]], bts)
		for k in c.examenes:
			var e: Dictionary = c.examenes[k]
			if float(e.nota) >= 0:
				_texto(vb, "   Examen %s: %d" % [k, e.nota], 15, Color("e7d3a8"))
			elif int(e.dia) >= di and int(e.dia) - di <= 14:
				_texto(vb, "   Examen %s: %s" % [k, Calendario.nombre(int(e.dia))], 15, Color("c98f7e"))
	if v.academico.get("casa", "") != "":
		_texto(vb, "Tu House para los próximos tres años: %s." % v.academico.casa, 18, Interfaz.LATON)
	_volver(vb)

func _practicar_desde_panel(id: String) -> void:
	_cerrar()
	await Practica.sesion(self, id)
	cursos()

# ================================================================ gente

func gente() -> void:
	var vb := _velo()
	var di := int(v.dia)
	_texto(vb, "Gente", 34)
	_texto(vb, "Tu grupo: %s." % Social.cfg().grupos.get(v.social.grupo, ""), 17, Interfaz.LATON)
	for id in v.social.gente:
		var x: Dictionary = v.social.gente[id]
		var p := Social.p(id)
		var estado := Romance.etapa(v, id)
		var bts := []
		if x.estado == "interes" and float(x.rom) >= float(Social.cfg().romance.invitar):
			bts.append(ui.boton("Invitar a salir", func():
				var ok := Social.invitar(v, di, id, rng)
				ui.titular("%s dijo que sí" % p.nombre if ok else "%s dijo que no" % p.nombre, "Agéndale una cita en tu semana." if ok else "")
				gente(), 15))
		if x.estado in ["saliendo", "pareja"] and campus.activo and int(x.get("ult_cita", -9)) != di:
			bts.append(ui.boton("Salir hoy", func(): _cerrar(); salir_con(id), 15))
		if x.estado in ["saliendo", "pareja"]:
			bts.append(ui.boton("Terminar", func():
				Social.terminar(v, di, id, "tu")
				gente(), 15))
		_fila(vb, ["%s%s" % [p.nombre, ("   ·   " + estado) if estado != "" else ""], "%s\nAmistad %d   ·   %s   ·   le gusta: %s" % [(_mayus(Vida.ahora(v, id, campus.dia(), int(campus.hora()))) + ".") if campus.activo else "", x.rel, ("romance %d" % x.rom) if x.estado in ["interes", "saliendo", "pareja"] else Social.cfg().grupos.get(p.grupo, ""), ", ".join(p.intereses)]], bts)
	_texto(vb, "Para pasar tiempo con alguien, agéndalo en tu semana (Agenda).", 15, Interfaz.GRIS)
	_volver(vb)

# ================================================================ dinero

func dinero() -> void:
	var vb := _velo()
	var di := int(v.dia)
	var sem := Calendario.semestre(di)
	var cl: Dictionary = Economia.cfg().clases[Economia.clase(v)]
	_texto(vb, "Dinero", 34)
	_texto(vb, "%s: %s" % [cl.nombre, cl.ayuda], 17, Interfaz.GRIS)
	_texto(vb, "Saldo $%d   ·   Deuda $%d" % [Economia.dinero(v), Datos.n(v, "eco.deuda")], 22, Interfaz.LATON)
	if Economia.cuota(v) > 0 and sem != "":
		_texto(vb, "Cuota de trabajo del semestre: $%d de $%d (si no la completas, se vuelve préstamo)." % [Economia.aportado(v, sem), Economia.cuota(v)], 17, Color("e7d3a8"))
	_texto(vb, "Turnos sueltos: dos o tres minutos, uno al día", 22, Interfaz.LATON)
	var pt := Trabajos.puede(self)
	for id in Trabajos.LISTA:
		var tr: Array = Trabajos.LISTA[id]
		_fila(vb, ["%s · %s" % [tr[1], tr[0]], "%s   ·   hasta $%d" % [tr[3], int(tr[2] * 1.2)]], [ui.boton("Trabajar", func(): Trabajos.turno(self, id), 16)] if pt else [])
	_texto(vb, "Empleos fijos", 22, Interfaz.LATON)
	for id in Economia.cfg().empleos:
		var e: Dictionary = Economia.cfg().empleos[id]
		var st: Dictionary = v.eco.empleos.get(id, {})
		var bts := []
		if st.get("activo", false):
			bts.append(ui.boton("Dejar", func(): Economia.dejar_empleo(v, id); dinero(), 15))
		else:
			var no := Economia.puede_empleo(v, id)
			var b := ui.boton("Tomarlo", func(): Economia.tomar_empleo(v, id); dinero(), 15)
			b.disabled = no != ""
			bts.append(b)
		var faltas := ("   ·   faltas %d de %d" % [st.faltas, Economia.cfg().faltas_despido]) if st.get("activo", false) else ""
		_fila(vb, ["%s (%s)" % [e.nombre, e.lugar], "%s %d-%d h   ·   $%d la hora%s%s" % [", ".join((e.dias as Array).map(func(x): return DIAS[int(x)])), e.ini, int(e.fin) % 24, e.pago, faltas, ("   ·   " + Economia.puede_empleo(v, id)) if Economia.puede_empleo(v, id) != "" else ""]], bts)
	_texto(vb, "Préstamos", 22, Interfaz.LATON)
	for tipo in Economia.cfg().prestamos:
		var p: Dictionary = Economia.cfg().prestamos[tipo]
		var b := ui.boton("Pedir", func():
			var e := Economia.prestamo(v, di, tipo, float(p.maximo))
			ui.titular(e if e != "" else "Préstamo aprobado")
			dinero(), 15)
		_fila(vb, [p.nombre, p.nota], [b])
	if not v.eco.get("emergencia", {}).is_empty():
		vb.add_child(ui.boton("Pagar el préstamo de emergencia ($%d)" % v.eco.emergencia.monto, func():
			ui.titular("Pagado" if Economia.pagar_emergencia(v, di) else "No te alcanza")
			dinero(), 16))
	_texto(vb, "Becas externas (se deciden al cerrar cada semestre)", 22, Interfaz.LATON)
	for b in Economia.cfg().becas:
		var est: String = v.eco.becas.get(b.id, "")
		var bts := []
		if est in ["", "perdida"]:
			bts.append(ui.boton("Solicitar", func(): Economia.solicitar_beca(v, b.id); dinero(), 15))
		_fila(vb, ["%s · $%d" % [b.nombre, b.monto], b.requisito + ("   ·   ya cumples" if Economia.cumple_beca(v, b) else "") + ("   ·   " + est if est != "" else "")], bts)
	_volver(vb)

# ================================================================ clubes

func clubes() -> void:
	var vb := _velo()
	var sem := Calendario.semana(int(v.dia))
	_texto(vb, "Clubes y sociedades", 34)
	_texto(vb, "Los clubes son reales y sus datos tienen fuente, salvo los que dicen que son inventados. Lo que hacen los personajes es del juego.", 15, Interfaz.GRIS)
	ClubesVivos.alista()
	for c in Clubes.datos().comp + Clubes.datos().cortos:
		var bts := []
		var e := ClubesVivos.est(v, c.id)
		var no := ClubesVivos.no_puede(self, c.id)
		var estado := ""
		if v.clubes.puestos.has(c.id):
			estado = "Con cargo"
		elif Clubes.es_miembro(v, c.id):
			estado = "Miembro"
		elif int(e.paso) > 0:
			estado = "En comp" if c.entrada == "comp" and ClubesVivos.largo(c.id) > 1 else "Visitado"
		if no == "":
			bts.append(ui.boton("Ir", func():
				_cerrar()
				ClubesVivos.vive(self, c.id), 19))
		var ano: String = "   ·   %d" % int(c.anio) if int(c.anio) > 0 else ""
		var l := [c.nombre + ano + ("   ·   " + estado if estado != "" else ""), "%s %s %s" % [c.que, c.como, c.dato]]
		if ClubesVivos.acabo(v, c.id):
			if ClubesVivos.largo(c.id) > 1:
				l.append("Ya lo viviste completo.")
		else:
			l.append("%s%s: %s%s" % ["Con " + ClubesVivos.con_quien(c.id), "" if ClubesVivos.largo(c.id) == 1 else " · %d de %d" % [int(e.paso) + 1, ClubesVivos.largo(c.id)], ClubesVivos.TITULO[c.id][int(e.paso)], "" if no == "" else ".  " + no])
		_fila(vb, l, bts)
	_texto(vb, "Final clubs", 20, Interfaz.LATON)
	_texto(vb, "%s En primer año no se entra: se ven desde la banqueta." % Clubes.datos().punch.que, 15, Interfaz.GRIS)
	var hi: Dictionary = Clubes.datos().historia
	_texto(vb, "%s %s %s" % [hi.hechos, hi.a_favor_de_sanciones, hi.en_contra], 15, Interfaz.GRIS)
	_fila(vb, ["Caminar por su calle", CalleClubes.estado(v)], [ui.boton("Ir", func():
		_cerrar()
		CalleClubes.vive(self), 19)] if ClubesVivos.no_puede_calle(self) == "" else [])
	if v.clubes.secreta.estado == "miembro":
		_texto(vb, Clubes.datos().secreta.nombre + ": miembro. (Inventada para el juego.)", 17, Interfaz.LATON)
	_volver(vb)

# ================================================================ deportes

const DEP_TEXTO := {
	"natacion": "Blodgett Pool, en yardas. Temporada de octubre a febrero: duales con puntos 9-4-3-2-1 y el campeonato de la Ivy a fines de febrero.",
	"atletismo": "Bajo techo de diciembre a marzo (Gordon Indoor Track y el Heptagonal en Nueva York) y al aire libre de marzo a mayo.",
	"remo": "La prueba es el ergómetro de 2,000 m. Remas en los botes de primer año: Head of the Charles en octubre; Compton, Adams y Smith Cup y Eastern Sprints en primavera."}

func deportes() -> void:
	var vb := _velo()
	var sem := Calendario.semana(int(v.dia))
	_texto(vb, "Deportes", 34)
	_texto(vb, "Las escuelas de la Ivy League no dan becas deportivas: entras al equipo por tu marca y lo pagas con tiempo. Hay pruebas en las semanas 1 a 4 y 20 a 22.", 15, Interfaz.GRIS)
	var bq := Basquet.est(v)
	_texto(vb, "Básquet: retas del sótano", 24, Interfaz.LATON)
	_fila(vb, ["Tres contra tres, a once" if not bq.has("copa") else "Ganaste la copa del sótano", ("Sigue: %s." % Basquet.RETAS[mini(int(bq.n), 4)][0]) + "  Llevas %d ganadas." % int(bq.g)], [ui.boton("Jugar", func(): Basquet.reta(self), 17)] if int(v.dia) >= int(bq.dia) + 3 else [])
	var hay_prueba := Equipos.hay_pruebas(sem)
	for id in Equipos.ids():
		var c: Dictionary = Equipos.cfg()[id]
		var eq := Equipos.equipo(v, id)
		_texto(vb, c.nombre, 24, Interfaz.LATON)
		_texto(vb, DEP_TEXTO[id], 14, Interfaz.GRIS)
		if eq == "":
			var bts := []
			if hay_prueba:
				bts.append(ui.boton("Hacer la prueba", func(): _prueba(id), 15))
			_fila(vb, ["Prueba: " + ", ".join(Equipos.pruebas(id).map(func(e): return Equipos.nombre_prueba(id, e))), "Tu nivel: %.1f" % Datos.n(v, "hab." + id)], bts)
			continue
		var st: Dictionary = v.deportes[id]
		var pbs := []
		for e in st.get("pb", {}):
			pbs.append("%s %s" % [Equipos.nombre_prueba(id, e), Marcas.fmt(float(st.pb[e]))])
		var lineas := ["Equipo %s   ·   faltas %d de %d" % [eq, st.faltas, Equipos.cfg().faltas_baja], "Mejores marcas: " + (", ".join(pbs) if not pbs.is_empty() else "—")]
		if id != "remo":
			lineas.append("Compites en: " + ", ".join(st.get("eventos", []).map(func(e): return Equipos.nombre_prueba(id, e))))
		else:
			var a := Torneo.asiento(v, rng)
			lineas.append(("Remas en el %s, asiento %d (técnica %.0f%%)" % ["primer ocho de primer año" if a.bote == "1F" else "segundo ocho de primer año", int(a.asiento) + 1, 100.0 * float(st.get("tecnica", 0.7))]) if a.get("bote", "") != "" else "Por ahora eres suplente: mejora tu ergómetro o tu técnica")
		var tm: Dictionary = st.get("temporada", {})
		if id == "natacion" and int(tm.get("ganados", 0)) + int(tm.get("perdidos", 0)) > 0:
			lineas.append("Duales de Harvard: %d ganados, %d perdidos" % [tm.ganados, tm.perdidos])
		var prox := ""
		for x in c.calendario:
			if int(x.sem) >= sem:
				prox = "Próximo: %s (semana %d)" % [x.nombre, x.sem]
				break
		lineas.append(prox if prox != "" else "La temporada terminó")
		var bts := []
		if id != "remo":
			bts.append(ui.boton("Cambiar pruebas", func(): _cambiar_pruebas(id), 14))
		bts.append(ui.boton("Dejar el equipo", func(): Equipos.dejar(v, id); deportes(), 14))
		_fila(vb, lineas, bts)
		for enc in tm.get("encuentros", []).slice(-3):
			_texto(vb, "   %s: %s" % [enc[1], enc[2]], 14, Color("d9ccb4"))
	_volver(vb)

## Hasta dos pruebas en las que compites (natación y atletismo)
func _cambiar_pruebas(id: String) -> void:
	var vb := _velo()
	var st: Dictionary = v.deportes[id]
	_texto(vb, "Tus pruebas de " + Equipos.cfg()[id].nombre.to_lower(), 30)
	_texto(vb, "Elige hasta dos. El entrenador te inscribe en ellas; en atletismo, la de 100 m pasa a 60 m bajo techo y la de 1,500 a la milla.", 15, Interfaz.GRIS)
	var lista: Array = Equipos.cfg()[id].eventos.keys()
	if id == "atletismo":
		lista = ["100", "200", "400", "800", "1500"]
	var sel: Array = st.get("eventos", []).duplicate()
	for e in lista:
		var cb := CheckBox.new()
		cb.text = Equipos.nombre_prueba(id, e)
		cb.add_theme_font_size_override("font_size", 19)
		cb.button_pressed = e in sel
		cb.toggled.connect(func(on):
			if on and not e in sel:
				sel.append(e)
			elif not on:
				sel.erase(e))
		vb.add_child(cb)
	vb.add_child(ui.boton("Guardar", func():
		if not sel.is_empty():
			st.eventos = sel.slice(0, 2)
		deportes(), 20))

func _prueba(id: String) -> void:
	var vb := _velo()
	var c: Dictionary = Equipos.cfg()[id]
	_texto(vb, "Prueba de " + c.nombre.to_lower(), 32)
	_texto(vb, "La prueba es %s. ¿Cómo llegas?" % c.prueba, 18, Interfaz.GRIS)
	var como := [""]
	var g := int(Datos.n(v, "privilegio.guardados"))
	for o in [["cero", "Empezar de cero", "Llegas con tu nivel (%.1f). Tus puntos de privilegio quedan guardados." % Datos.n(v, "hab." + id), true], ["puntos", "Usar mis puntos guardados (%d)" % g, "Cada punto es un nivel más, hasta 6. Ya no sirven para otra cosa.", g > 0], ["realista", "Que lo decida la vida", "La suerte decide si hubo alberca, río o pista en tu infancia. Una vez por deporte.", Datos.n(v, "flag.vida_" + id) < 1]]:
		var b := ui.boton(o[1], func(): como[0] = o[0], 19)
		b.disabled = not o[3]
		vb.add_child(b)
		_texto(vb, o[2], 15, Interfaz.GRIS)
	if auto:
		como[0] = "realista"
	while como[0] == "":
		await get_tree().process_frame
	_cerrar()
	if como[0] == "realista":
		Datos.pon(v, "flag.vida_" + id, 1)
	var msg := Equipos.via(v, id, como[0], rng)
	if auto and OS.has_environment("NIVEL"):
		Datos.pon(v, "hab." + id, float(OS.get_environment("NIVEL")))
	ui.titular(msg, "%s nivel %.0f" % [c.nombre, Datos.n(v, "hab." + id)])
	# qué prueba haces
	var ev: String = Equipos.pruebas(id)[0]
	if Equipos.pruebas(id).size() > 1:
		var vb2 := _velo()
		_texto(vb2, "¿Qué prueba haces?", 30)
		var elegido := [""]
		for e in Equipos.pruebas(id):
			vb2.add_child(ui.boton(Equipos.nombre_prueba(id, e), func(): elegido[0] = e, 20))
		if auto:
			elegido[0] = OS.get_environment("PRUEBA") if OS.has_environment("PRUEBA") else Equipos.pruebas(id)[int(v.dia) % Equipos.pruebas(id).size()]
		while elegido[0] == "":
			await get_tree().process_frame
		_cerrar()
		ev = elegido[0]
	var t: float
	if await _jugar_o_simular(c.prueba):
		var r := await _jugar_prueba(id, ev)
		t = float(r.tiempos[r.get("mi", 0)])
	else:
		t = Equipos.prueba_simulada(v, id, ev, rng)
	var eq := Equipos.equipo_por_tiempo(id, ev, t, v.get("genero", "m"))
	Equipos.asignar(v, id, eq, t, ev)
	if auto:
		Anio.ajustar_sueno(v)
	Telefono.publicable(v, "Entré al equipo %s de %s." % [eq, c.nombre.to_lower()])
	var por_que := "" if t > 0.0 else " (descalificación)"
	await _aviso("Resultado de la prueba", "Tu marca en %s: %s%s. Quedas en el equipo %s. Los entrenamientos ya están en tu agenda." % [Equipos.nombre_prueba(id, ev), Marcas.fmt(t), por_que, eq])

## La prueba de entrada jugada: contra el reloj, con otros aspirantes (o sola en el erg)
func _jugar_prueba(id: String, ev: String) -> Dictionary:
	var n := Datos.n(v, "hab." + id)
	var forma := 0.9 + 0.1 * Cuerpo.rinde(v)
	var g: String = v.get("genero", "m")
	if id == "remo":
		return await _jugar(id, {"tipo": "erg", "jugador": {"nivel": n, "forma": forma, "genero": g}, "titulo": "Prueba: 2,000 m en ergómetro"})
	var parts := []
	var mi := 2
	for k in 6:
		if k == mi:
			parts.append({"nivel": n, "forma": forma, "resistencia": n + 0.4 * (Datos.n(v, "hab.resistencia") - 3.0), "genero": g, "ia": false})
		else:
			parts.append({"nivel": clampf(rng.randfn(4.5, 1.6), 0.0, 9.0), "genero": g, "esc": "Harvard"})
	var r := await _jugar(id, {"ev": ev, "parts": parts, "mi": mi, "titulo": "Prueba: " + Equipos.nombre_prueba(id, ev)})
	r.mi = mi
	return r

func _jugar_o_simular(que: String, con_todo := false) -> int:
	var vb := _velo()
	_texto(vb, que, 30)
	_texto(vb, "¿La juegas tú o la simulas con tu nivel?", 18, Interfaz.GRIS)
	var r := [-1]
	vb.add_child(ui.boton("Jugarla", func(): r[0] = 1, 22))
	vb.add_child(ui.boton("Simularla", func(): r[0] = 0, 18))
	if con_todo:
		vb.add_child(ui.boton("Simular todo lo que falta", func(): r[0] = 2, 16))
	if auto:
		r[0] = 1 if OS.has_environment("FOTOS") and _jugadas < 3 else 0
	while r[0] < 0:
		await get_tree().process_frame
	_cerrar()
	if r[0] == 1:
		_jugadas += 1
	return r[0]

var _jugadas := 0

func _jugar(id: String, carrera: Dictionary) -> Dictionary:
	var antes := _ocupado
	_ocupado = true
	var j = load("res://demo/codigo/juego_%s.gd" % id).new()
	var r: Dictionary = await j.jugar(self, carrera)
	if id != "remo" or carrera.tipo != "erg":
		await d.afuera(d.m.punto("patio", 0.1), 0.4, 16.0)
		await ui.fundido(0.0, 0.8)
	d.libre(true)
	_ocupado = antes
	return r

## Un encuentro del calendario: quién entra, tus carreras (jugadas o simuladas) y el resultado
func _competencia(dia: int, id: String, nombre: String) -> void:
	var def: Dictionary = {}
	for c in Equipos.cfg()[id].calendario:
		if c.nombre == nombre:
			def = c
	if def.is_empty():
		return
	var t := Torneo.crear(v, id, def, rng)
	var vb := _velo()
	_texto(vb, nombre, 32)
	_texto(vb, _formato(t), 16, Interfaz.GRIS)
	var mias := _mis_entradas(t)
	_texto(vb, "Tú: " + (", ".join(mias) if not mias.is_empty() else "esta vez no te seleccionaron; ves al equipo desde la orilla."), 18, Color("e7d3a8"))
	var b := ui.boton("Empezar", func(): pass, 22)
	vb.add_child(b)
	await _espera_boton(b, "encuentro_" + id)
	_cerrar()
	var todo := false
	var c := Torneo.siguiente_mia(t, rng)
	while not c.is_empty():
		var modo := 0 if todo else await _jugar_o_simular(c.titulo, true)
		if modo == 2:
			todo = true
			modo = 0
		if modo == 1:
			var res: Dictionary
			if id == "remo":
				var ev: Dictionary = t.eventos[c.e]
				res = await _jugar("remo", {"tipo": "head" if t.tipo == "head" else "regata", "dist": t.dist, "botes": Torneo.botes(t, c), "jugador": {"nivel": Datos.n(v, "hab.remo"), "forma": 0.9 + 0.1 * Cuerpo.rinde(v), "asiento": int(ev.entradas[c.serie[c.mi]].get("asiento", 4)), "genero": v.get("genero", "m")}, "titulo": "%s · %s" % [nombre, c.titulo]})
			else:
				res = await _jugar(id, {"ev": c.ev, "parts": Torneo.participantes(v, t, c), "mi": c.mi, "titulo": "%s · %s" % [nombre, c.titulo]})
			Torneo.registrar(t, c, res)
		else:
			Torneo.simular_mia(v, t, c, rng)
		c = Torneo.siguiente_mia(t, rng)
	var r := Torneo.cerrar(v, t, dia, rng)
	await _resultados(t, r)

func _formato(t: Dictionary) -> String:
	match [t.dep, t.tipo]:
		["natacion", "dual"]:
			return "Encuentro dual: en cada prueba puntúan los tres mejores de cada escuela (9-4-3-2-1); en los relevos, 11-4-2. Si eres el cuarto de Harvard, nadas de exhibición. Con tres escuelas se cuenta como dos duales."
		["natacion", "campeonato"]:
			return "Campeonato: preliminares en la mañana y finales A, B y C en la tarde. Puntúan los 24 primeros; los relevos valen doble."
		["atletismo", "campeonato"]:
			return "Heptagonal: preliminares y final en velocidad y 800 m; la milla y los 1,500 m van directo a la final. Puntúan los ocho primeros (10-8-6-5-4-3-2-1)."
		["natacion", _]:
			return "Encuentro por invitación: aquí no hay puntos de dual; cuentan tus lugares y tus marcas."
		["atletismo", _]:
			return "Invitacional por secciones: corres con quienes tienen marcas parecidas a la tuya. Si no eres varsity, corres sin afiliación."
		["remo", "head"]:
			return "Carrera head de unos 4,800 m: los botes salen uno tras otro y gana el menor tiempo. Hay que rebasar y pasar bajo seis puentes."
		["remo", "sprints"]:
			return "Eastern Sprints: series de seis botes; los tres primeros van a la gran final y los demás a la final menor. 2,000 m."
		["remo", _]:
			return "Regata de 2,000 m en el Charles. Cada bote corre contra el de su misma categoría; la copa es del primer ocho varsity."
	return "Competencia por invitación."

func _mis_entradas(t: Dictionary) -> Array:
	var r := []
	for ev in t.eventos:
		for e in ev.entradas:
			if e.yo:
				var extra := ""
				if e.exhib:
					extra = " (sin afiliación)" if t.dep == "atletismo" else " (exhibición)"
				if t.dep == "remo":
					extra = ", asiento %d" % (int(e.get("asiento", 0)) + 1)
				r.append(ev.nombre + extra)
	return r

func _resultados(t: Dictionary, r: Dictionary) -> void:
	var vb := _velo()
	_texto(vb, t.nombre, 32)
	_texto(vb, r.equipo, 19, Interfaz.LATON)
	for m in r.mias:
		var l := "%s: %s" % [m.nombre, m.dq if m.dq != "" else Marcas.fmt(float(m.tiempo))]
		if int(m.lugar) > 0:
			l += "   ·   lugar %d de %d" % [m.lugar, m.de]
		if m.pb:
			l += "   ·   mejor marca personal"
		if m.exhib and t.tipo in ["dual", "campeonato"]:
			l += "   ·   no puntúa"
		_texto(vb, l, 18, Color("e9dcc4"))
	if t.has("clasificacion"):
		var filas := []
		for k in t.clasificacion.size():
			filas.append("%d. %s %s" % [k + 1, t.clasificacion[k], Torneo._p(float(t.puntos[t.clasificacion[k]]))])
		_texto(vb, "   ".join(filas), 15, Interfaz.GRIS)
	for ev in t.eventos:
		var mio := false
		for e in ev.entradas:
			mio = mio or e.yo
		if not mio:
			continue
		_texto(vb, ev.nombre, 20, Interfaz.LATON)
		for x in Torneo.tabla(t, ev, 8):
			var quien: String = x[1] if x[1] == x[2] else "%s (%s)" % [x[1], x[2]]
			_texto(vb, "   %d. %s   %s" % [x[0], quien, Marcas.fmt(float(x[3])) if float(x[3]) > 0.0 else "DQ"], 15, Color("f2e6c8") if x[4] else Color("cfc2a8"))
	var b := ui.boton("Seguir", func(): pass, 22)
	vb.add_child(b)
	await _espera_boton(b, "resultados_" + t.dep)
	_cerrar()

# ================================================================ teléfono

func telefono() -> void:
	PantallaTelefono.abrir(self)

# ================================================================ fin del año

func _fin_del_anio() -> void:
	var vb := _velo()
	var fuera := Datos.n(v, "academico.advertencias") >= 2
	_texto(vb, "Te piden tomar un año fuera" if fuera else "Fin del primer año", 36)
	if fuera:
		_texto(vb, "Dos advertencias académicas. Harvard te pide tomar un tiempo antes de volver.", 18, Color("c98f7e"))
	var gs: Dictionary = v.academico.semestres
	_texto(vb, "Promedio: %.2f   (otoño %.2f, primavera %.2f)" % [float(v.academico.gpa), float(gs.get("otono", {}).get("gpa", 0)), float(gs.get("primavera", {}).get("gpa", 0))], 22, Interfaz.LATON)
	_texto(vb, "Percentil promedio: %.0f%s" % [Datos.n(v, "academico.apr"), "   ·   " + str(v.academico.honor) if v.academico.has("honor") else ""], 18, Interfaz.LATON)
	if v.academico.get("casa", "") != "":
		_texto(vb, "Tu House: %s" % v.academico.casa, 18)
	var cl := Clubes.miembro_de(v).map(func(x): return Clubes.club(x).nombre)
	_texto(vb, "Clubes: %s" % (", ".join(cl) if not cl.is_empty() else "ninguno"), 18)
	var dep := []
	for id in v.deportes:
		var st: Dictionary = v.deportes[id]
		var pbs := []
		for e in st.get("pb", {}):
			pbs.append("%s %s" % [Equipos.nombre_prueba(id, e), Marcas.fmt(float(st.pb[e]))])
		dep.append("%s (%s; %s)" % [Equipos.cfg()[id].nombre, st.equipo, ", ".join(pbs)])
	_texto(vb, "Deportes: %s" % (", ".join(dep) if not dep.is_empty() else "ninguno"), 18)
	if v.deportes.has("remo"):
		_texto(vb, "En junio, ya sin clases, el primer ocho varsity de Harvard rema contra Yale la regata más antigua entre universidades de Estados Unidos: cuatro millas en New London.", 15, Interfaz.GRIS)
	var am := []
	for id in v.social.gente:
		var x: Dictionary = v.social.gente[id]
		if float(x.rel) >= 50 or x.estado in ["pareja", "saliendo"]:
			am.append(Social.p(id).nombre + (" (pareja)" if x.estado == "pareja" else ""))
	_texto(vb, "Tu gente: %s" % (", ".join(am) if not am.is_empty() else "casi nadie"), 18)
	_texto(vb, "Dinero $%d   ·   Deuda $%d   ·   Red de contactos %d   ·   %d seguidores" % [Economia.dinero(v), Datos.n(v, "eco.deuda"), Datos.n(v, "social.red"), Datos.n(v, "social.seguidores")], 18, Color("e7d3a8"))
	_texto(vb, "Llegaste con %d puntos de privilegio y %s." % [int(v.privilegio.puntos), Economia.cfg().clases[Economia.clase(v)].nombre.to_lower()], 16, Interfaz.GRIS)
	var b := ui.boton("Volver al campus", func(): pass, 22)
	vb.add_child(b)
	await _espera_boton(b, "fin_anio")
	_cerrar()
	if auto:
		get_tree().quit()

# ================================================================ piloto de pruebas

## Recorre todo lo nuevo una vez: clases, Widener, Annenberg, partido, sucesos, minijuegos, charlas,
## citas con las nueve personas y todas las misiones. PRUEBA_VIDA=1
func _probar_vida() -> void:
	var t := func(q: String) -> void: print("VIDA ", q, "  hora ", snappedf(campus.hora(), 0.01) if campus.activo else -1.0, " usos ", d.usos.size(), " dentro ", d.j.dentro, " prestados ", campus._prestados.size(), " libre ", d.j.libre)
	t.call("inicio, linea: " + campus.linea())
	var solo := OS.get_environment("PRUEBA_VIDA")
	if OS.has_environment("DIA0"):
		v.dia = int(OS.get_environment("DIA0"))
		v.erase("hoy")
		campus.amanecer()
	var ids := Academico.actuales(v, "otono")
	for id in ids + ["gov20"] if solo == "1" else []:
		var k: Dictionary = Academico.cat().cursos[id]
		while not (Calendario.hay_clases(int(v.dia)) and Calendario.dow(int(v.dia)) in (k.dias as Array).map(func(x): return int(x))) or campus.hora() >= float(k.fin):
			await vivir(1)
		if campus.hora() < float(k.ini):
			await campus.pasar(int(k.ini) - int(campus.hora()), "agenda", false)
		var antes: float = v.cursos[id].asistidas if v.cursos.has(id) else 0.0
		await EscenasVida.clase(self, id, v.cursos.has(id))
		t.call("clase %s asistidas %s -> %s" % [id, antes, v.cursos[id].asistidas if v.cursos.has(id) else 0.0])
	if solo != "1":
		await _probar_gente(t, solo)
		return
	await vivir(1)
	auto_ya = false
	await EscenasVida.biblioteca(self)
	t.call("biblioteca")
	await vivir(1)
	await campus.pasar(maxi(0, 12 - int(campus.hora())), "agenda", false)
	await EscenasVida.comedor(self)
	t.call("comedor")
	var hubo := {}
	for k in 40:
		for p in Partidos.del_dia(v, int(v.dia)):
			if p.sala != "" and not hubo.has(p.sala) and campus.activo:
				hubo[p.sala] = 1
				await _ir_partido(p)
				t.call("partido " + p.titulo + " " + str(Partidos.marcador(v, p)))
		for x in campus._sucesos.duplicate():
			if not hubo.has(x.def.id):
				hubo[x.def.id] = 1
				await campus._vivir_suceso(x)
		if campus.activo and campus.hora() < 15.0:
			await campus.pasar(4, "agenda", false)
		for x in campus._sucesos.duplicate():
			if not hubo.has(x.def.id):
				hubo[x.def.id] = 1
				await campus._vivir_suceso(x)
		if hubo.size() > 14 and hubo.has("cancha"):
			break
		await vivir(1)
	t.call("sucesos " + str(hubo.keys()))
	for j in ["frisbee", "nieve", "ajedrez", "trivia"]:
		await Minijuegos.jugar(j, self)
	t.call("minijuegos")
	await _probar_gente(t, "")

func _probar_gente(t: Callable, solo: String) -> void:
	for id in Social.cfg().personas:
		if solo.length() > 1 and solo != id:
			continue
		var x: Dictionary = Social.g(v, id)
		x.rel = 60.0
		for k in 3:
			x.ult_charla = -9
			await charla(id)
			campus.acompana = ""
		x.estado = "saliendo"
		x.desde = 0
		x.rom = 40.0
		for k in 5:
			while not campus.activo:
				await get_tree().process_frame
				await vivir(1)
			x.estado = "pareja" if k > 2 else "saliendo"
			x.rom = maxf(x.rom, 79.0 if k > 2 else 40.0)
			x.ult_cita = -9
			var esc := Romance.escena_cita(v, id)
			prints("  sale con", id, "dia", v.dia, "hora", campus.hora())
			await salir_con(id)
			prints("  cita", id, esc, "rom", snappedf(x.rom, 0.1), "sabe", x.get("sabe", {}))
			await vivir(1)
		await _pleito(id)
		Social.terminar(v, int(v.dia), id, "tu")
	t.call("romance")
	while not campus.activo:
		await get_tree().process_frame
		await vivir(1)
	for m in Misiones.todas():
		if campus.hora() > 20.0:
			await vivir(1)
		await misiones._empezar(m)
		_cerrar()
		if m.has("personas"):
			var e := misiones.est(m.id)
			for i in e.gente.duplicate():
				misiones._sala_usos[int(i)] = {"n": Vector3.ZERO}
				await misiones.uso_sala(misiones._sala_usos[int(i)])
		else:
			for p in m.pasos:
				await misiones._paso(m)
		prints("  mision", m.id, misiones.est(m.id))
	t.call("misiones")

## FOTOS=/ruta VER_VIDA=aula,biblioteca,comedor,cancha,estadio,campus: una imagen de cada lugar ya habitado
func _ver_vida() -> void:
	var que := OS.get_environment("VER_VIDA").split(",")
	hud.visible = false
	for q in que:
		if q in ["invierno", "primavera", "frisbee", "nieve"]:
			v.dia = {"invierno": 135, "nieve": 135, "primavera": 235, "frisbee": 24}[q]
			v.erase("hoy")
			campus.amanecer()
			d.m.estacion(Calendario.estacion(v.dia), q in ["invierno", "nieve"])
			if v.has("hoy"): v.hoy.h = 12
			d.m.poner_hora(12.5)
			campus.repartir()
			await ui.fundido(0.0, 0.1)
			if q == "frisbee":
				var c := Minijuegos.Disco.new()
				Minijuegos._lienzo(self, c, "Frisbee en el pasto", "Toca cuando el aro grande llegue al chico.")
				c.montar(self)
				c.lanza(60.0, 0.5)
				c.t = 43.0
				for i in 4: await get_tree().process_frame
				await _foto(q)
				Minijuegos.desmontar(self, c.esc)
				_cerrar()
			elif q == "nieve":
				var n := Minijuegos.Nieve.new()
				Minijuegos._lienzo(self, n, "Guerra de nieve", "Toca a quien se asome.")
				n.montar(self)
				n.t = 9.0
				for i in 3: await get_tree().process_frame
				await _foto(q)
				Minijuegos.desmontar(self, n.esc)
				_cerrar()
			else:
				d.j.llevar(campus._libre(Vector3(-62, 0, 14)), -0.6)
				d.libre(true)
				ui.ocupado = false
				for i in 6: await get_tree().process_frame
				await _foto(q)
			continue
		if q == "platica":
			v.dia = 8
			v.erase("hoy")
			campus.amanecer()
			v.hoy.h = 12
			campus.repartir()
			var c := campus._libre(CampusVivo.LUGAR.patio + Vector3(6, 0, 6))
			d.j.llevar(c, 0.0)
			d.poner("camila", c + Vector3(0.1, 0, -1.35), PI, "Quieto", "camila")
			d.actores.camila.rotation.y = d.mirar_hacia(d.actores.camila.position, c)
			await ui.fundido(0.0, 0.1)
			ui.decir("camila", "¿Sabes qué extraño? El ruido. Aquí a las diez ya nadie grita en la calle.")
			for i in 30: await get_tree().process_frame
			await _foto(q)
			ui.decir("yo", "Yo tampoco puedo dormir con tanto silencio. Pongo un ventilador.")
			for i in 30: await get_tree().process_frame
			await _foto("platica_tu")
			ui.cerrar_dialogo()
			d.quitar("camila")
			continue
		if q == "decora":
			campus.entrar()
			var c := MiCuarto.conf()
			c.pared = "8fa39a"
			c.manta = "c08a2e"
			for o in datos_decora(): c.puesto.append(o)
			await d.entrar("cuarto", 17.0, "entra", ["8f8a98", 0.7])
			await ui.fundido(0.0, 0.1)
			d.j.visible = false
			var e := EditorCuarto.new()
			e.d = d
			e.ui = ui
			ui.raiz.add_child(e)
			for i in 6: await get_tree().process_frame
			for x in e.lado.get_children():
				if x.has_meta("p") and x.get_meta("p").o == "sillon": e._elige(x)
			for i in 3: await get_tree().process_frame
			await _foto("decora")
			e._vista = 1
			e._camara()
			e.tab = "colores"
			e._llena()
			for i in 4: await get_tree().process_frame
			await _foto("decora2")
			e.queue_free()
			continue
		if q == "cuarto":
			campus.entrar()
			await d.entrar("cuarto", 9.0, "entra", ["c9c4b8", 0.75])
			d.poner_en("theo", "theo_silla", "Sentado")
			await ui.fundido(0.0, 0.1)
			var oo: Vector3 = d.sala.nodo.position
			d.cine.look_at_from_position(oo + Vector3(-0.7, 1.75, -2.1), oo + Vector3(0.7, 0.8, 1.0))
			d.cine.fov = 72
			d.cine.current = true
			for i in 12: await get_tree().process_frame
			await _foto(q)
			continue
		var h := 13
		var di := 21
		match q:
			"cancha": di = 11 * 7 - 7 + 4; h = 19
			"estadio": di = 2 * 7 + 5; h = 13
			"campus": h = 12
			"comedor": h = 12
		v.dia = di
		v.erase("hoy")
		campus.amanecer()
		v.hoy.h = h
		campus.frac = 0.3
		if q == "campus":
			d.m.poner_hora(12.3)
			campus.repartir()
			hud.visible = true
			d.j.llevar(campus._libre(Vector3(-62, 0, 14)), -0.6)
			await ui.fundido(0.0, 0.1)
			d.libre(true)
			ui.ocupado = false
			for i in 40: await get_tree().process_frame
			await _foto(q)
			continue
		if q in ["cancha", "estadio"]:
			var p: Dictionary = Partidos.del_dia(v, di).filter(func(x): return x.sala == q)[0]
			campus.entrar()
			await d.entrar(q, float(h) + 0.8, "entra", ["e6ddd0", 0.85])
			var g: Node3D = load("res://demo/codigo/cancha_viva.gd").new()
			g.preparar(self, p)
			d.sala.nodo.add_child(g)
			d.j.visible = false
			d.cine.current = true
			await ui.fundido(0.0, 0.1)
			for i in 30: await get_tree().process_frame
			await _foto(q)
			g.recoger()
			g.queue_free()
			d.j.visible = true
			continue
		campus.entrar()
		var curso := "cs50"
		await d.entrar(q, float(h) + 0.3, "entra", ["d9d0c0", 0.95] if q == "aula" else ["cbb99a", 0.75])
		campus.llenar(Vida.en(v, "aula:" + curso if q == "aula" else q, di, h), d.sala.asientos, 0.2)
		if q == "aula":
			var pr := EscenasVida.profe(curso)
			d.poner("profe", d.marca("profe"), PI, "Hablar", pr[0])
			d.sala.pizarra[0].text = "CS50"
			d.sala.pizarra[1].text = "Memoria"
		await ui.fundido(0.0, 0.1)
		var o: Vector3 = d.sala.nodo.position
		var c: Array = {"aula": [Vector3(5.6, 2.6, -4.6), Vector3(-1.5, 1.0, 2.4), 58], "biblioteca": [Vector3(-5.6, 2.3, 15.6), Vector3(1.0, 1.0, 4.0), 56], "comedor": [Vector3(3.0, 2.1, 19.0), Vector3(-1.5, 1.4, 2.0), 56]}[q]
		d.cine.look_at_from_position(o + c[0], o + c[1])
		d.cine.fov = c[2]
		d.cine.current = true
		for i in 12: await get_tree().process_frame
		await _foto(q)
		if q == "aula":
			d.cine.look_at_from_position(o + Vector3(-3.4, 1.9, 5.6), o + Vector3(-0.4, 1.5, -6.0))
			for i in 6: await get_tree().process_frame
			await _foto("aula2")
		campus.devolver_todos()
	get_tree().quit()

## VER_UI=1: una foto de cada pantalla nueva
func _ver_ui() -> void:
	for a in 12:
		await vivir(1)
	v.hoy.h = 14
	campus.repartir()
	for id in v.social.gente:
		v.social.gente[id].rel = 30.0
	misiones._usos.clear()
	Datos.get_dict(v, "misiones")["placa"] = {"paso": 2, "hecho": false}
	Datos.get_dict(v, "misiones")["cartas"] = {"paso": 0, "hecho": false, "gente": misiones._destinatarios(3), "entregadas": []}
	for p in ["ahora", "cursos", "gente", "agenda", "clubes"]:
		call(p)
		await get_tree().create_timer(0.4).timeout
		await _foto("ui_" + p)
		_cerrar()
	misiones.panel()
	await get_tree().create_timer(0.4).timeout
	await _foto("ui_misiones")
	_cerrar()
	misiones.cartas()
	await get_tree().create_timer(0.4).timeout
	await _foto("ui_cartas")
	_cerrar()
	estudiar_aqui()
	await get_tree().create_timer(0.1).timeout
	var c := Minijuegos.Disco.new()
	Minijuegos._lienzo(self, c, "Frisbee en el pasto", "Toca cuando el aro grande llegue al chico.")
	c.montar(self)
	c.lanza(60.0, 0.6)
	c.t = 40.0
	for i in 4: await get_tree().process_frame
	await _foto("ui_frisbee")
	Minijuegos.desmontar(self, c.esc)
	_cerrar()
	var t := Minijuegos.Tablero.new()
	Minijuegos._lienzo(self, t, "Mate en una", "Juegas blancas.")
	t.pon(Datos.de("ajedrez").mates[12][0])
	await get_tree().process_frame
	await _foto("ui_ajedrez")
	_cerrar()
	var n := Minijuegos.Nieve.new()
	Minijuegos._lienzo(self, n, "Guerra de nieve", "Toca a quien se asome.")
	n.montar(self)
	n.t = 9.0
	for i in 3: await get_tree().process_frame
	await _foto("ui_nieve")
	Minijuegos.desmontar(self, n.esc)
	_cerrar()
	ui.ocupado = false
	d.libre(true)
	for i in 5: await get_tree().process_frame
	await _foto("ui_hud")
	get_tree().quit()

func _piloto() -> void:
	await get_tree().create_timer(1.0).timeout
	if OS.has_environment("VER_UI"):
		await _ver_ui()
		return
	if OS.has_environment("VER_VIDA"):
		await _ver_vida()
		return
	if OS.has_environment("HISTORIA"):
		Anio.politica(v, "equilibrado", rng)
		await historia.piloto()
		get_tree().quit()
		return
	Anio.politica(v, "equilibrado", rng)
	if OS.has_environment("PRUEBA_VIDA"):
		await _probar_vida()
	var solo := OS.get_environment("SOLO_DEPORTE")
	if solo != "":
		await _prueba(solo)
	for p in ["agenda", "cursos", "gente", "dinero", "clubes", "deportes", "telefono", "ahora"]:
		call(p)
		await get_tree().create_timer(0.3).timeout
		await _foto("pantalla_" + p)
		_cerrar()
	if OS.has_environment("PRUEBA_CUARTO"):
		_ir_a_cuarto()
		await get_tree().create_timer(6.0).timeout
		print("CUARTO usos ", d.usos.size(), " dentro ", d.j.dentro)
		for k in 3:
			d._usado.emit(d.usos[[-6, -5, -2][k]])   # armario, repisa, salir
			await get_tree().create_timer(5.0).timeout
		await get_tree().create_timer(3.0).timeout
		print("SALIO dentro ", d.j.dentro, " libre ", d.j.libre, " usos ", d.usos.size())
	var dias := int(OS.get_environment("DIAS")) if OS.has_environment("DIAS") else 999
	while not Anio.terminado(v) and dias > 0:
		await vivir(7 - Calendario.dow(int(v.dia)))
		dias -= 7
		print("SEMANA ", Calendario.semana(int(v.dia)) - 1, " gpa ", v.academico.gpa, " E ", int(Cuerpo.get_(v, "energia")), " S ", int(Cuerpo.get_(v, "salud")), " $", int(Economia.dinero(v)))
	print("FIN DEL AÑO ", v.academico.gpa)
	get_tree().quit()


func datos_decora() -> Array:
	return [{"o": "sillon", "x": 0.95, "z": 1.2, "g": 3}, {"o": "planta_g", "x": 0.75, "z": 2.1, "g": 0}, {"o": "laptop", "x": 1.85, "z": 2.0, "g": 2}, {"o": "planta", "x": 1.42, "z": 2.18, "g": 0}, {"o": "p:cohete", "w": 0, "u": -0.05, "y": 1.75}, {"o": "p:formas", "w": 0, "u": 1.35, "y": 1.75}, {"o": "p:verano", "w": 1, "u": 1.2, "y": 1.75}, {"o": "p:mapa", "w": 1, "u": 1.75, "y": 1.75}, {"o": "serie", "w": 0, "u": -1.0, "y": 2.45}, {"o": "banderin", "w": 1, "u": 2.35, "y": 1.95}, {"o": "buro", "x": 1.45, "z": -1.8, "g": 2}, {"o": "te", "x": 1.45, "z": -1.8, "g": 0}]
