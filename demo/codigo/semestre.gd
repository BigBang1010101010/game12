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

static func empezar(dir: Director) -> void:
	var s := Semestre.new()
	s.d = dir
	s.ui = dir.ui
	s.name = "Semestre"
	dir.add_child(s)
	s._arrancar()

func _arrancar() -> void:
	auto = OS.has_environment("AUTO")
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
	Partida.guardar()
	ui.hud(true)
	_hud()
	await d.afuera(d.m.punto("patio", 0.1), 0.4, 8.4)
	await ui.fundido(0.0, 1.0)
	d.libre(true)
	_usos.estudiar = d.uso(d.m.punto("escalinata_abajo", 0.0), 6.0, "Widener: ver tus cursos")
	_usos.comer = d.uso(d.m.punto("puerta_comedor", 0.0), 6.0, "Annenberg: comer")
	_usos.deportes = d.uso(d.m.punto("patio", 0.0) + Vector3(5, 0, 5), 4.0, "Complejo deportivo")
	d._usado.connect(_al_usar)
	ui.objetivo("Espacio: vivir el día   ·   P: agenda   ·   T: teléfono", null, "")
	if auto:
		_piloto.call_deferred()

# ================================================================ arranque del año

func _inicio_del_anio() -> void:
	var opts := {"historia": Partida.v.get("historia", "cohetes"), "economia": Partida.v.get("economia", "media"), "privilegio": int(Partida.v.get("privilegio", 10)), "privilegio_modo": Partida.v.get("privilegio_modo", "realista"), "grupo": Partida.v.get("grupo", "camila"), "genero": "f" if Partida.v.get("genero", "m") == "f" else "m", "pais": str(Partida.v.get("pais", "mexico")).to_lower()}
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
	var g := GridContainer.new()
	g.columns = 2
	for x in [["Vivir el día", func(): vivir(1)], ["Hasta el domingo", func(): vivir(7 - Calendario.dow(int(v.dia)))], ["Agenda (P)", func(): agenda()], ["Teléfono (T)", func(): telefono()], ["Cursos", func(): cursos()], ["Gente", func(): gente()], ["Dinero", func(): dinero()], ["Clubes", func(): clubes()], ["Deportes", func(): deportes()]]:
		var b := ui.boton(x[0], func(): if _libre(): x[1].call(), 14)
		b.name = "hud_" + str(x[0]).split(" ")[0]
		g.add_child(b)
	vb.add_child(g)
	ui.raiz.add_child(hud)
	hud.position = Vector2(1280 - 300, 80)

func _libre() -> bool:
	return _panel == null and not ui.ocupado and not _ocupado

func _process(_dt: float) -> void:
	if hud == null or v.is_empty():
		return
	hud.visible = _panel == null and not ui.ocupado
	var di := int(v.dia)
	_info.text = "%s\n$%d   ·   %s" % [Calendario.nombre(mini(di, Calendario.ultimo_dia())), Economia.dinero(v), ("promedio %.2f" % float(v.academico.gpa)) if float(v.academico.gpa) > 0 else "sin promedio aún"]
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

func _al_usar(u) -> void:
	if u == _usos.get("estudiar"):
		cursos()
	elif u == _usos.get("comer"):
		Cuerpo.comer(v)
		ui.titular("Comes en Annenberg", "Se te quita el hambre.")
		d.libre(true)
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

func _fila(vb: Control, textos: Array, botones: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 520
	for i in textos.size():
		var l := ui.etiqueta(textos[i], 19 if i == 0 else 15, Interfaz.CREMA if i == 0 else Interfaz.GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 520
		col.add_child(l)
	h.add_child(col)
	for b in botones:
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
	await RenderingServer.frame_post_draw
	_n_foto += 1
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("FOTOS") + "/a%02d_%s.jpg" % [_n_foto, n], 0.85)

# ================================================================ vivir

## Vive n días seguidos; se detiene en cada decisión y al final muestra el resumen
func vivir(n: int) -> void:
	if _ocupado or Anio.terminado(v):
		return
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
		var r := Anio.dia(v, rng)
		lineas.append(["dia", Calendario.nombre(r.d)])
		lineas.append_array(r.log)
		for dec in r.decisiones:
			await _decidir(r.d, dec)
	Partida.guardar()
	_ocupado = false
	await _resumen(lineas)
	if Anio.terminado(v):
		await _fin_del_anio()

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
	_texto(vb, "Promedio acumulado: %.2f   ·   Advertencias: %d" % [float(v.academico.gpa), int(v.academico.advertencias)], 17, Interfaz.LATON)
	for id in v.cursos:
		var c: Dictionary = v.cursos[id]
		var nota := "   ·   final %s" % Academico.letra(c.nota) if float(c.nota) >= 0 else ""
		var asis := "%d%%" % (100.0 * float(c.asistidas) / maxf(1.0, c.horas_clase))
		_texto(vb, "%s  (%s)%s" % [c.nombre, "otoño" if c.semestre == "otono" else "primavera", nota], 19)
		_texto(vb, "Dominio %d%%   ·   asistencia %s   ·   horas de oficina %d" % [c.dominio, asis, c.oficina], 15, Interfaz.GRIS)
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

# ================================================================ gente

func gente() -> void:
	var vb := _velo()
	var di := int(v.dia)
	_texto(vb, "Gente", 34)
	_texto(vb, "Tu grupo: %s." % Social.cfg().grupos.get(v.social.grupo, ""), 17, Interfaz.LATON)
	for id in v.social.gente:
		var x: Dictionary = v.social.gente[id]
		var p := Social.p(id)
		var estado: String = {"": "", "interes": "hay algo", "saliendo": "están saliendo", "pareja": "pareja", "ex": "ex", "amigos": "solo amigos"}[x.estado]
		var bts := []
		if x.estado == "interes" and float(x.rom) >= float(Social.cfg().romance.invitar):
			bts.append(ui.boton("Invitar a salir", func():
				var ok := Social.invitar(v, di, id, rng)
				ui.titular("%s dijo que sí" % p.nombre if ok else "%s dijo que no" % p.nombre, "Agéndale una cita en tu semana." if ok else "")
				gente(), 15))
		if x.estado in ["saliendo", "pareja"]:
			bts.append(ui.boton("Terminar", func():
				Social.terminar(v, di, id, "tu")
				gente(), 15))
		_fila(vb, ["%s%s" % [p.nombre, ("   ·   " + estado) if estado != "" else ""], "Amistad %d   ·   %s   ·   le gusta: %s" % [x.rel, ("romance %d" % x.rom) if x.estado in ["interes", "saliendo", "pareja"] else Social.cfg().grupos.get(p.grupo, ""), ", ".join(p.intereses)]], bts)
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
	_texto(vb, "Empleos", 22, Interfaz.LATON)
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
	_texto(vb, Clubes.datos().historia, 15, Interfaz.GRIS)
	_texto(vb, "Por mérito: el comp (%d horas de trabajo y piezas semanales; se decide en la semana 8)" % Clubes.datos().comp_horas, 20, Interfaz.LATON)
	var comp: Dictionary = v.clubes.comp
	for c in Clubes.datos().comp:
		var bts := []
		var estado := ""
		if Clubes.es_miembro(v, c.id):
			estado = "Miembro"
		elif not comp.is_empty() and comp.id == c.id:
			estado = "Comp: %d de %d horas, %d piezas" % [comp.horas, Clubes.datos().comp_horas, comp.piezas] if comp.estado == "activo" else ("No pasaste" if comp.estado == "rechazado" else "")
		elif sem <= 4 and Clubes.comp_activo(v) == "":
			bts.append(ui.boton("Hacer el comp", func():
				Clubes.empezar_comp(v, c.id)
				ui.titular("Empiezas el comp de " + c.nombre, "Agenda horas de \"Trabajar en tu comp\".")
				clubes(), 15))
		_fila(vb, [c.nombre + ("   ·   " + estado if estado != "" else ""), c.que], bts)
	_texto(vb, "Final clubs: no se piden; te invitan en la semana 3. Las cenas son los jueves de las semanas 4, 6 y 8.", 20, Interfaz.LATON)
	for c in Clubes.datos().finales:
		var pu: Dictionary = v.clubes.punch.get(c.id, {})
		var bts := []
		var estado := ""
		if Clubes.es_miembro(v, c.id):
			estado = "Miembro"
		elif not pu.is_empty():
			estado = {"activo": "Invitación: ronda %d de 3" % pu.ronda, "fuera": "Ya no sigues"}.get(pu.estado, "")
			if pu.estado == "activo":
				bts.append(ui.boton("Ir a la cena" if not pu.va else "No ir", func(): pu.va = not pu.va; clubes(), 15))
		_fila(vb, [c.nombre + ("   ·   " + estado if estado != "" else ""), c.que], bts)
	if v.clubes.secreta.estado == "miembro":
		_texto(vb, Clubes.datos().secreta.nombre + ": miembro. (Inventada para el juego.)", 17, Interfaz.LATON)
	_volver(vb)

# ================================================================ deportes

func deportes() -> void:
	var vb := _velo()
	var sem := Calendario.semana(int(v.dia))
	_texto(vb, "Deportes", 34)
	_texto(vb, "Harvard tiene 42 equipos varsity y no da becas deportivas: entras por tu marca y lo pagas con tiempo. Hay pruebas al inicio de cada semestre.", 15, Interfaz.GRIS)
	var hay_prueba := sem <= int(Equipos.cfg().pruebas_hasta_semana) or (sem >= 20 and sem <= 22)
	for id in Equipos.ids():
		var c: Dictionary = Equipos.cfg()[id]
		var eq := Equipos.equipo(v, id)
		var bts := []
		var linea2 := "Prueba: %s   ·   nivel %.1f" % [c.prueba, Datos.n(v, "hab." + id)]
		if eq != "":
			var st: Dictionary = v.deportes[id]
			linea2 = "Equipo: %s   ·   mejor marca %s   ·   faltas %d de %d" % [eq, Carrera.fmt(float(st.marca)), st.faltas, Equipos.cfg().faltas_baja]
			bts.append(ui.boton("Dejar el equipo", func(): Equipos.dejar(v, id); deportes(), 14))
		elif hay_prueba:
			bts.append(ui.boton("Hacer la prueba", func(): _prueba(id), 15))
		_fila(vb, [c.nombre, linea2], bts)
	if not hay_prueba:
		_texto(vb, "Las pruebas son en las semanas 1 a 4 y 20 a 22.", 15, Interfaz.GRIS)
	_volver(vb)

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
	ui.titular(msg, "%s nivel %.0f" % [c.nombre, Datos.n(v, "hab." + id)])
	var jugar := await _jugar_o_simular(c.prueba)
	var t: float
	if jugar:
		var r: Dictionary = await _jugar(id, [])
		t = _a_marca(id, r)
	else:
		t = Equipos.tiempo(id, Datos.n(v, "hab." + id), Cuerpo.rinde(v), rng)
	var eq := Equipos.equipo_por_tiempo(id, t)
	Equipos.asignar(v, id, eq, t)
	Telefono.publicable(v, "Entré al equipo %s de %s." % [eq, c.nombre.to_lower()])
	await _aviso("Resultado de la prueba", "Tu marca: %s. Quedas en el equipo %s. Los entrenamientos ya están en tu agenda." % [Carrera.fmt(t), eq])

## Las carreras jugables duran poco; para remo la prueba real es de 2,000 m en ergómetro,
## así que el tiempo jugado de la regata se escala a esa distancia
func _a_marca(id: String, r: Dictionary) -> float:
	var t := float(r.get("tiempo", 0.0))
	if t <= 0.0:
		return 999.0
	if id == "remo":
		return t * 2000.0 / 300.0
	return t

func _jugar_o_simular(que: String) -> bool:
	var vb := _velo()
	_texto(vb, que, 30)
	_texto(vb, "¿La juegas tú o la simulas con tu nivel?", 18, Interfaz.GRIS)
	var r := [-1]
	vb.add_child(ui.boton("Jugarla", func(): r[0] = 1, 22))
	vb.add_child(ui.boton("Simularla", func(): r[0] = 0, 18))
	if auto:
		r[0] = 1 if OS.has_environment("FOTOS") else 0
	while r[0] < 0:
		await get_tree().process_frame
	_cerrar()
	return r[0] == 1

func _jugar(id: String, rivales: Array) -> Dictionary:
	_ocupado = true
	var j = load("res://demo/codigo/juego_%s.gd" % id).new()
	var r: Dictionary = await j.jugar(self, rivales, Datos.n(v, "hab." + id))
	await d.afuera(d.m.punto("patio", 0.1), 0.4, 16.0)
	await ui.fundido(0.0, 0.8)
	d.libre(true)
	_ocupado = false
	return r

func _competencia(dia: int, id: String, nombre: String) -> void:
	var jugar := await _jugar_o_simular(nombre)
	var t := -1.0
	if jugar:
		var niv: float = {"varsity": 7.0, "club": 4.0}.get(Equipos.equipo(v, id), 3.0)
		var r: Dictionary = await _jugar(id, [niv - 1, niv, niv, niv + 1, niv + 1, niv + 2, niv + 2])
		t = _a_marca(id, r)
	var res := Equipos.competir(v, dia, id, nombre, Cuerpo.rinde(v), rng, t)
	Telefono.publicable(v, "%s: lugar %d." % [nombre, res.lugar])
	await _aviso(nombre, "Tu tiempo: %s   ·   lugar %d de 8." % [Carrera.fmt(float(res.tiempo)), res.lugar])

# ================================================================ teléfono

func telefono() -> void:
	var vb := _velo()
	_texto(vb, "Tu teléfono", 34)
	_texto(vb, "%d seguidores en Patio (red social inventada)   ·   %d horas de pantalla" % [Datos.n(v, "social.seguidores"), Datos.n(v, "social.pantalla")], 16, Interfaz.LATON)
	var pub: Array = v.get("publicables", [])
	if not pub.is_empty():
		_fila(vb, ["Publicar en Patio", "\"%s\"" % pub[0]], [ui.boton("Publicar", func():
			var g := Telefono.publicar(v, int(v.dia), rng)
			ui.titular("+%d seguidores" % g)
			telefono(), 15)])
	_texto(vb, "Mensajes", 22, Interfaz.LATON)
	var ms: Array = v.get("mensajes", [])
	if ms.is_empty():
		_texto(vb, "Nadie te ha escrito todavía.", 16, Interfaz.GRIS)
	for m in ms.slice(0, 14):
		_texto(vb, "%s  ·  %s" % [m[0], Calendario.nombre(int(m[2]))], 14, Interfaz.LATON)
		_texto(vb, str(m[1]), 17, Color("e9dcc4"))
	_volver(vb)

# ================================================================ fin del año

func _fin_del_anio() -> void:
	var vb := _velo()
	var fuera := Datos.n(v, "academico.advertencias") >= 2
	_texto(vb, "Te piden tomar un año fuera" if fuera else "Fin del primer año", 36)
	if fuera:
		_texto(vb, "Dos advertencias académicas. Harvard te pide tomar un tiempo antes de volver.", 18, Color("c98f7e"))
	var gs: Dictionary = v.academico.semestres
	_texto(vb, "Promedio: %.2f   (otoño %.2f, primavera %.2f)" % [float(v.academico.gpa), float(gs.get("otono", {}).get("gpa", 0)), float(gs.get("primavera", {}).get("gpa", 0))], 22, Interfaz.LATON)
	if v.academico.get("casa", "") != "":
		_texto(vb, "Tu House: %s" % v.academico.casa, 18)
	var cl := Clubes.miembro_de(v).map(func(x): return Clubes.club(x).nombre)
	_texto(vb, "Clubes: %s" % (", ".join(cl) if not cl.is_empty() else "ninguno"), 18)
	var dep := []
	for id in v.deportes:
		dep.append("%s (%s, %s)" % [Equipos.cfg()[id].nombre, v.deportes[id].equipo, Carrera.fmt(float(v.deportes[id].marca))])
	_texto(vb, "Deportes: %s" % (", ".join(dep) if not dep.is_empty() else "ninguno"), 18)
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

func _piloto() -> void:
	await get_tree().create_timer(1.0).timeout
	Anio.politica(v, "equilibrado", rng)
	var solo := OS.get_environment("SOLO_DEPORTE")
	if solo != "":
		await _prueba(solo)
	for p in ["agenda", "cursos", "gente", "dinero", "clubes", "deportes", "telefono"]:
		call(p)
		await get_tree().create_timer(0.3).timeout
		await _foto("pantalla_" + p)
		_cerrar()
	var dias := int(OS.get_environment("DIAS")) if OS.has_environment("DIAS") else 999
	while not Anio.terminado(v) and dias > 0:
		await vivir(7 - Calendario.dow(int(v.dia)))
		dias -= 7
		print("SEMANA ", Calendario.semana(int(v.dia)) - 1, " gpa ", v.academico.gpa, " E ", int(Cuerpo.get_(v, "energia")), " S ", int(Cuerpo.get_(v, "salud")), " $", int(Economia.dinero(v)))
	print("FIN DEL AÑO ", v.academico.gpa)
	get_tree().quit()
