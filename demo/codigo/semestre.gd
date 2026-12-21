extends Node
class_name Semestre
## Fase B: el semestre. Después del primer día vives semanas: planeas tu rutina,
## la vives y ves qué pasó con tu energía, tu salud y tus cursos.
## En el campus: Widener para estudiar y Annenberg para comer.

const DIAS := ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes"]
var d: Director
var ui: Interfaz
var hud: PanelContainer
var _barras := {}
var _sem: Label
var _usos := {}
var _panel: Control
var plan := {"tarde": "estudiar_ciencias", "noche": "social", "sueno": 7, "cafe": 1, "bebida": 0}
var auto := false

static func empezar(dir: Director) -> void:
	var s := Semestre.new()
	s.d = dir
	s.ui = dir.ui
	s.name = "Semestre"
	dir.add_child(s)
	s._arrancar()

func _arrancar() -> void:
	auto = OS.has_environment("AUTO")
	if auto:
		# el semestre lo maneja su propio piloto; el robot del dia no sabe de planes
		for x in d.get_children():
			if x.has_method("tecla") and x.has_method("foto"):
				x.queue_free()
	Partida.v.escena = "semestre"
	if not Partida.v.has("privilegio"):
		Partida.v.privilegio = 10
		Partida.v.privilegio_modo = "realista"
		Partida.v.economia = "media"
	if not Vida.iniciado():
		await _reparto()
	Partida.guardar()
	ui.hud(true)
	_hud()
	await d.afuera(d.m.punto("patio", 0.1), 0.4, 8.4)
	await ui.fundido(0.0, 1.0)
	d.libre(true)
	_usos.estudiar = d.uso(d.m.punto("escalinata_abajo", 0.0), 6.0, "Estudiar en Widener un rato")
	_usos.comer = d.uso(d.m.punto("puerta_comedor", 0.0), 6.0, "Comer en Annenberg")
	_usos.deportes = d.uso(d.m.punto("patio", 0.0) + Vector3(5, 0, 5), 4.0, "Ir al complejo deportivo de Allston")
	d._usado.connect(_al_usar)
	_objetivo()
	if auto:
		_auto.call_deferred()

func _objetivo() -> void:
	ui.objetivo("P  planear la semana %d de %d" % [int(Partida.num("semana")), int(Vida.datos().semanas)], null, DIAS[0])

# ------------------------------------------------------------------ HUD de energia y salud

func _hud() -> void:
	hud = PanelContainer.new()
	hud.add_theme_stylebox_override("panel", Interfaz.caja(Color("16100ecc"), 10, Color("6b5138"), 1, 12))
	var v := VBoxContainer.new()
	hud.add_child(v)
	_sem = ui.etiqueta("", 16, Interfaz.LATON)
	v.add_child(_sem)
	for k in [["energia", "Energía", Color("e0b24a")], ["salud", "Salud", Color("7fb069")]]:
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := ui.etiqueta(k[1], 15, Interfaz.CREMA)
		l.custom_minimum_size.x = 64
		h.add_child(l)
		var b := ProgressBar.new()
		b.custom_minimum_size = Vector2(150, 12)
		b.show_percentage = false
		var f := StyleBoxFlat.new()
		f.bg_color = k[2]
		f.set_corner_radius_all(4)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(1, 1, 1, 0.12)
		bg.set_corner_radius_all(4)
		b.add_theme_stylebox_override("fill", f)
		b.add_theme_stylebox_override("background", bg)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(b)
		_barras[k[0]] = b
		v.add_child(h)
	var tel := ui.boton("Teléfono  (T)", func(): if _panel == null and not ui.ocupado: Telefono.abrir(self), 15)
	v.add_child(tel)
	var plan_b := ui.boton("Planear semana  (P)", func(): if _panel == null and not ui.ocupado: planear(), 15)
	v.add_child(plan_b)
	ui.raiz.add_child(hud)
	hud.position = Vector2(1280 - 260, 92)

func _process(_dt: float) -> void:
	if hud == null:
		return
	hud.visible = _panel == null and not ui.ocupado
	_barras.energia.max_value = Vida.energia_max()
	_barras.energia.value = Partida.num("energia")
	_barras.salud.value = Partida.num("salud")
	_sem.text = "Semana %d de %d%s\nCuota $%d de $%d   ·   Deuda $%d" % [int(Partida.num("semana")), int(Vida.datos().semanas), ("   ·   Promedio %.2f" % Partida.num("gpa")) if Partida.v.has("gpa") else "", Partida.num("aportado"), Vida.cuota(), Partida.num("deuda")]

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and _panel == null and d.j.libre and not ui.ocupado:
		if ev.physical_keycode == KEY_P:
			planear()
		elif ev.physical_keycode == KEY_T:
			Telefono.abrir(self)

func _al_usar(u) -> void:
	if u == _usos.get("estudiar"):
		var curso: Array = Vida.cursos()[randi() % Vida.cursos().size()]
		Vida.hacer("estudiar_" + curso[1])
		ui.titular("Una hora en Widener: %s" % curso[0])
	elif u == _usos.get("deportes"):
		Deportes.menu(self)
		return
	elif u == _usos.get("comer"):
		Vida._energia(12)
		Vida._salud(1)
		ui.titular("Comes en Annenberg. +12 de energía")
	d.libre(true)

# ------------------------------------------------------------------ pantallas

func _velo() -> VBoxContainer:
	d.libre(false)
	ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_panel = ColorRect.new()
	_panel.color = Color("0d0a09d8")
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
	p.add_theme_stylebox_override("panel", Interfaz.caja(Color("1b1311f2"), 14, Interfaz.LATON, 1, 26))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = 760
	p.add_child(v)
	return v

func _cerrar() -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	ui.ocupado = false
	d.libre(true)

func _texto(v: VBoxContainer, t: String, tam := 20, c := Interfaz.CREMA) -> Label:
	var l := ui.etiqueta(t, tam, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 740
	v.add_child(l)
	return l

## Al empezar: con qué habilidades llegas, según tus puntos de privilegio
func _reparto() -> void:
	var puntos := int(Partida.v.get("privilegio", 10))
	var modo: String = Partida.v.get("privilegio_modo", "realista")
	var r := {} if modo != "realista" else Vida.repartir_al_azar(puntos)
	var v := _velo()
	_texto(v, "Con qué llegas", 38, Interfaz.CREMA)
	var quedan := _texto(v, "", 20, Interfaz.LATON)
	if modo == "realista":
		_texto(v, "En modo realista nadie elige: la suerte repartió tus %d puntos. Lo demás se entrena." % puntos, 18, Interfaz.GRIS)
	else:
		_texto(v, "Cada punto es un nivel con el que ya llegas. Lo que no tengas, se entrena, pero cuesta más energía. Los puntos que no uses se guardan para cuando te inscribas a un deporte.", 18, Interfaz.GRIS)
	var filas := {}
	var cuenta := func() -> int:
		var s := 0
		for k in r:
			s += int(r[k])
		return s
	var pinta := func():
		quedan.text = "Puntos de privilegio: %d de %d por repartir" % [puntos - cuenta.call(), puntos]
		for k in filas:
			filas[k].text = "●".repeat(int(r.get(k, 0))) + "○".repeat(int(Vida.datos().nivel_max_inicial) - int(r.get(k, 0)))
	for h in Vida.datos().habilidades:
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 10)
		var n := ui.etiqueta(Vida.datos().habilidades[h], 20, Interfaz.CREMA)
		n.custom_minimum_size.x = 260
		f.add_child(n)
		var menos := ui.boton("−", func():
			if int(r.get(h, 0)) > 0:
				r[h] = int(r[h]) - 1
				pinta.call(), 20)
		var mas := ui.boton("+", func():
			if cuenta.call() < puntos and int(r.get(h, 0)) < int(Vida.datos().nivel_max_inicial):
				r[h] = int(r.get(h, 0)) + 1
				pinta.call(), 20)
		menos.disabled = modo == "realista"
		mas.disabled = modo == "realista"
		f.add_child(menos)
		var pips := ui.etiqueta("", 22, Interfaz.LATON)
		pips.custom_minimum_size.x = 150
		f.add_child(pips)
		filas[h] = pips
		f.add_child(mas)
		v.add_child(f)
	pinta.call()
	var listo := ui.boton("Así empiezo", func(): pass, 24)
	v.add_child(listo)
	if auto:
		if modo != "realista":
			r = Vida.repartir_al_azar(puntos)
		pinta.call()
		await get_tree().create_timer(0.6).timeout
		await _foto("reparto")
	else:
		await listo.pressed
	Vida.iniciar(r)
	var usados := 0
	for k in r:
		usados += int(r[k])
	Partida.v.privilegio_guardado = maxi(0, puntos - usados)
	_cerrar()

## La rutina de la semana: tarde, noche, horas de sueño y estimulantes
func planear() -> void:
	var v := _velo()
	_texto(v, "Semana %d de %d" % [int(Partida.num("semana")), int(Vida.datos().semanas)], 36, Interfaz.CREMA)
	var ev: String = Vida.datos().eventos.get(str(int(Partida.num("semana"))), "")
	if ev != "":
		_texto(v, ev, 19, Color("e7d3a8"))
	_texto(v, "En las mañanas vas a clases. Elige qué haces en las tardes y en las noches de lunes a viernes.", 17, Interfaz.GRIS)
	var acts: Dictionary = Vida.datos().actividades
	var lista := acts.keys().filter(func(x): return Vida.puede(x))
	var falta := maxf(0.0, Vida.cuota() - Partida.num("aportado"))
	if Vida.cuota() > 0:
		_texto(v, "Cuota de trabajo del semestre: llevas $%d de $%d.%s" % [Partida.num("aportado"), Vida.cuota(), " En casa cuentan con $%d de eso." % Vida.eco().familia[Vida.clase()] if float(Vida.eco().familia[Vida.clase()]) > 0 else ""], 18, Color("e7d3a8"))
	else:
		_texto(v, "Tu familia paga todo. No tienes cuota de trabajo.", 18, Color("e7d3a8"))
	var filas := [["tarde", "Tardes", lista], ["noche", "Noches", lista], ["sueno", "Horas de sueño", [5, 6, 7, 8, 9]], ["cafe", "Cafés al día", [0, 1, 2, 3]], ["bebida", "Bebidas energéticas", [0, 1, 2]]]
	var botones := {}
	var pinta := func():
		for k in botones:
			for b in botones[k]:
				var on: bool = str(plan[k]) == str(b.get_meta("valor"))
				b.add_theme_stylebox_override("normal", Interfaz.caja(Color("7a2231e6") if on else Color("2c1f1bcc"), 8, Interfaz.LATON if on else Color("6b5138"), 1, 10))
				b.add_theme_color_override("font_color", Interfaz.LATON if on else Interfaz.CREMA)
	for f in filas:
		_texto(v, f[1], 20, Interfaz.LATON)
		var g := HFlowContainer.new()
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		botones[f[0]] = []
		for x in f[2]:
			var t: String = acts[x].nombre if x is String else str(x)
			var b := ui.boton(t, func(): plan[f[0]] = x; pinta.call(), 17)
			b.set_meta("valor", x)
			g.add_child(b)
			botones[f[0]].append(b)
		v.add_child(g)
	for c in Clubes.cenas_pendientes():
		var cb := CheckBox.new()
		cb.text = "Ir a la cena del %s (una noche, −25 de energía)" % c.nombre
		cb.add_theme_font_size_override("font_size", 18)
		cb.button_pressed = Partida.num("punch_va." + c.id) > 0
		cb.toggled.connect(func(on): Partida.v["punch_va." + c.id] = 1 if on else 0)
		v.add_child(cb)
	var aviso := _texto(v, "", 16, Interfaz.GRIS)
	aviso.text = "Café: +%d de energía, %d de salud y duermes peor. Bebida energética: +%d de energía y %d de salud." % [Vida.datos().cafe.energia, Vida.datos().cafe.salud, Vida.datos().bebida.energia, Vida.datos().bebida.salud]
	pinta.call()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var vivir := ui.boton("Vivir la semana", func(): pass, 24)
	vivir.name = "VivirSemana"
	h.add_child(vivir)
	h.add_child(ui.boton("Deportes", func(): _cerrar(); Deportes.menu(self), 18))
	h.add_child(ui.boton("Clubes", func(): _cerrar(); Clubes.menu(self), 18))
	h.add_child(ui.boton("Becas", func(): _cerrar(); _becas(), 18))
	if falta > 0:
		h.add_child(ui.boton("Pedir préstamo por $%d" % falta, func():
			Vida.prestamo(falta)
			ui.titular("Préstamo de $%d" % falta, "Ya no tienes que trabajar este semestre, pero lo vas a deber.")
			_cerrar(), 18))
	h.add_child(ui.boton("Todavía no", func(): _cerrar(), 18))
	v.add_child(h)
	await vivir.pressed
	_cerrar()
	await _vivir()

func _vivir() -> void:
	var sem := int(Partida.num("semana"))
	var lineas := []
	var d0 := Partida.num("dinero")
	var e0 := Partida.num("energia")
	var s0 := Partida.num("salud")
	var dias_perdidos := 0
	for i in 5:
		if Partida.num("enfermo") > 0:
			Partida.v.enfermo = 0
			dias_perdidos += 1
			Vida._salud(14)
			Vida._energia(30)
			lineas.append("%s: enfermo en cama. No hiciste nada." % DIAS[i])
			continue
		Vida.estimulantes(int(plan.cafe), int(plan.bebida))
		Vida.clases()
		var n1 := Vida.hacer(plan.tarde)
		var n2 := Vida.hacer(plan.noche)
		Vida.dormir(float(plan.sueno), int(plan.cafe), int(plan.bebida))
		var t := "%s: clases, %s y %s." % [DIAS[i], Vida.datos().actividades[plan.tarde].nombre.to_lower(), Vida.datos().actividades[plan.noche].nombre.to_lower()]
		if "agotado" in [n1, n2]:
			t += " Llegaste sin energía: rendiste a la mitad."
		lineas.append(t)
		# gripe de la semana 4: le pega primero a quien duerme poco
		var riesgo := 0.04 + (0.25 if sem == 4 and plan.sueno < 7 else 0.0)
		if Partida.num("salud") < float(Vida.datos().enfermo_bajo) or randf() < riesgo * (1.0 - Partida.num("salud") / 120.0):
			Partida.v.enfermo = 1
			lineas.append("   Te sientes mal. Mañana no te vas a poder levantar.")
	for c in Clubes.cenas_pendientes():
		if Partida.num("punch_va." + c.id) > 0:
			Vida._energia(-25)
			Vida._sube("social", 0.15)
			lineas.append("Una noche: cena del %s. Corbatas, preguntas raras, sonrisas medidas." % c.nombre)
	# el fin de semana repone
	Vida._energia(40)
	Vida._salud(3)
	Partida.suma("dinero", float(Vida.eco().mesada[Vida.clase()]))
	var v := _velo()
	_texto(v, "Así fue tu semana %d" % sem, 34, Interfaz.CREMA)
	for l in lineas:
		_texto(v, l, 18, Color("e9dcc4"))
	_texto(v, "Energía %d → %d     Salud %d → %d" % [e0, Partida.num("energia"), s0, Partida.num("salud")], 20, Interfaz.LATON)
	if Partida.num("dinero") > d0:
		_texto(v, "Ganaste $%d esta semana." % (Partida.num("dinero") - d0), 18, Color("e7d3a8"))
	var cur := "Lo que dominas: "
	var partes := []
	for c in Vida.cursos():
		partes.append("%s %d%%" % [c[0], Partida.num("dom." + c[0])])
	_texto(v, cur + ", ".join(partes), 17, Interfaz.GRIS)
	Clubes.semana(self, v, sem)
	Telefono.semana(sem)
	if sem == int(Vida.datos().parcial) or sem == int(Vida.datos().final):
		_examenes(v, sem == int(Vida.datos().final))
		Telefono.publicable("Promedio %.2f en %s. Sobreviví." % [Partida.num("gpa"), "los parciales" if sem == int(Vida.datos().parcial) else "el semestre"])
		_resolver_becas(v)
	if sem == int(Vida.datos().final):
		var falta := Vida.cuota() - Partida.num("aportado")
		if falta > 0:
			Vida.prestamo(falta)
			_texto(v, "No alcanzaste tu cuota de trabajo: te faltaron $%d y se cubrieron con un préstamo." % falta, 18, Color("c98f7e"))
	var seguir := ui.boton("Seguir", func(): pass, 22)
	seguir.name = "SeguirSemana"
	v.add_child(seguir)
	if auto:
		_foto("semana_%d" % sem)
		await get_tree().create_timer(0.4).timeout
	else:
		await seguir.pressed
	_cerrar()
	Partida.v.semana = sem + 1
	Partida.guardar()
	if sem >= int(Vida.datos().semanas):
		await _fin()
	else:
		_objetivo()

func _examenes(v: VBoxContainer, final: bool) -> void:
	_texto(v, "Exámenes finales" if final else "Exámenes parciales", 26, Interfaz.CREMA)
	var notas: Dictionary = Partida.v.get("notas", {})
	var suma := 0.0
	for c in Vida.cursos():
		var n := Vida.examen(c[0])
		var k: String = c[0]
		notas[k] = (float(notas.get(k, n)) + n) * 0.5 if final else n
		_texto(v, "%s: %s" % [c[0], Vida.letra(n)], 20, Color("e7d3a8"))
		suma += Vida.puntos_gpa(float(notas[k]))
	Partida.v.notas = notas
	Partida.v.gpa = suma / Vida.cursos().size()
	_texto(v, "Promedio: %.2f de 4.0" % Partida.v.gpa, 22, Interfaz.LATON)

## Lo que te ofrecerían con lo que llevas: promedio, red, reputación, habilidades y deuda
func perfil_empleo() -> String:
	var g := Partida.num("gpa")
	var red := Partida.num("red") + Partida.num("reputacion") * 0.5 + Partida.num("seguidores") / 200.0
	var o := []
	if g >= 3.6 and Vida.hab("ciencias") >= 5:
		o.append("laboratorios de investigación y empresas de tecnología")
	if g >= 3.4 and red >= 6:
		o.append("consultoras y bancos de inversión (la red pesa tanto como el promedio)")
	if Vida.hab("lenguaje") >= 5 or Partida.num("club.crimson") > 0:
		o.append("medios y editoriales")
	if Vida.hab("social") >= 5:
		o.append("organizaciones sin fines de lucro y gobierno")
	if o.is_empty():
		o.append("prácticas de verano generales; todavía no destacas en nada")
	var t := ", ".join(o) + "."
	if Partida.num("deuda") > 3000:
		t += " Con tu deuda, te va a pesar elegir lo que paga menos."
	return t

## Becas externas: se piden cuando quieras y se deciden en parciales y finales
func _becas() -> void:
	var v := _velo()
	_texto(v, "Becas externas", 34, Interfaz.CREMA)
	_texto(v, "Harvard solo da ayuda según tu necesidad; no hay becas por mérito ni deportivas. Las becas de fuera existen: primero reducen lo que debes trabajar. Se deciden después de los parciales y de los finales, y si dejas de cumplir, ya no se renuevan.", 17, Interfaz.GRIS)
	for b in Vida.eco().becas:
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 12)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 520
		col.add_child(ui.etiqueta("%s · $%d" % [b.nombre, b.monto], 20, Interfaz.CREMA))
		col.add_child(ui.etiqueta(b.requisito + ("   (ya la cumples)" if Vida.cumple_beca(b) else ""), 16, Interfaz.LATON if Vida.cumple_beca(b) else Interfaz.GRIS))
		f.add_child(col)
		var estado := "Ganada" if Partida.num("beca." + b.id) > 0 else ("Solicitada" if Partida.num("pide." + b.id) > 0 else "")
		if estado == "":
			f.add_child(ui.boton("Solicitar", func(): Partida.v["pide." + b.id] = 1; _cerrar(); _becas(), 18))
		else:
			f.add_child(ui.etiqueta(estado, 18, Interfaz.LATON))
		v.add_child(f)
	v.add_child(ui.boton("Volver", func(): _cerrar(), 20))

func _resolver_becas(v: VBoxContainer) -> void:
	for b in Vida.eco().becas:
		if Partida.num("pide." + b.id) < 1:
			continue
		if Vida.cumple_beca(b):
			if Partida.num("beca." + b.id) < 1:
				Partida.v["beca." + b.id] = 1
				Partida.suma("aportado", float(b.monto))
				_texto(v, "Ganaste la %s: $%d menos que trabajar." % [b.nombre.to_lower(), b.monto], 19, Interfaz.LATON)
		else:
			Partida.v["pide." + b.id] = 0
			if Partida.num("beca." + b.id) > 0:
				Partida.v["beca." + b.id] = 0
				_texto(v, "Perdiste la %s: ya no cumples el requisito." % b.nombre.to_lower(), 19, Color("c98f7e"))
			else:
				_texto(v, "No te dieron la %s." % b.nombre.to_lower(), 18, Color("c98f7e"))

func _fin() -> void:
	var v := _velo()
	_texto(v, "Fin del primer semestre", 38, Interfaz.CREMA)
	_texto(v, "Promedio final: %.2f" % Partida.num("gpa"), 24, Interfaz.LATON)
	var hs := []
	for h in Vida.datos().habilidades:
		if Vida.hab(h) >= 1.0:
			hs.append("%s %.1f" % [Vida.datos().habilidades[h], Vida.hab(h)])
	_texto(v, "Tus habilidades: " + ", ".join(hs), 18, Color("e9dcc4"))
	_texto(v, "Dinero: $%d   ·   Deuda: $%d" % [Partida.num("dinero"), Partida.num("deuda")], 20, Color("e7d3a8"))
	var becas := []
	for b in Vida.eco().becas:
		if Partida.num("beca." + b.id) > 0:
			becas.append(b.nombre)
	if not becas.is_empty():
		_texto(v, "Becas: " + ", ".join(becas), 18, Color("e7d3a8"))
	_texto(v, "Llegaste con %d puntos de privilegio y economía %s." % [int(Partida.num("privilegio")), Partida.v.get("economia", "media")], 18, Interfaz.GRIS)
	_texto(v, "Si hoy buscaras trabajo: " + perfil_empleo(), 18, Color("e7d3a8"))
	var b := ui.boton("Volver al campus", func(): pass, 22)
	v.add_child(b)
	if auto:
		_foto("fin_semestre")
		await get_tree().create_timer(0.5).timeout
		get_tree().quit()
		return
	await b.pressed
	_cerrar()

var _n_foto := 0
func _foto(n: String) -> void:
	if not OS.has_environment("FOTOS"):
		return
	await RenderingServer.frame_post_draw
	_n_foto += 1
	get_viewport().get_texture().get_image().save_jpg(OS.get_environment("FOTOS") + "/s%02d_%s.jpg" % [_n_foto, n], 0.88)

func _pulsa_vivir() -> void:
	await get_tree().create_timer(0.6).timeout
	_foto("planear")
	await get_tree().create_timer(0.3).timeout
	for x in _panel.find_children("VivirSemana", "Button", true, false):
		x.pressed.emit()

func _auto() -> void:
	await get_tree().create_timer(1.0).timeout
	var rutinas := [{"tarde": "estudiar_ciencias", "noche": "trabajar_biblioteca", "sueno": 7, "cafe": 1, "bebida": 0}, {"tarde": "estudiar_lenguaje", "noche": "estudiar_humanidades", "sueno": 6, "cafe": 2, "bebida": 1}, {"tarde": "trabajar_comedor", "noche": "estudiar_ciencias", "sueno": 8, "cafe": 0, "bebida": 0}]
	Partida.v["pide.fundacion"] = 1
	Partida.v.comp_activo = "crimson"
	Partida.v["comp.crimson"] = 0.0
	for c in Clubes.datos().finales:
		Partida.v["punch_va." + c.id] = 1
	Partida.v["visto.estatua"] = 1
	Partida.v["visto.widener"] = 1
	Partida.v["visto.memorial_hall"] = 1
	Partida.v.amistad = 8.0
	for dep in (OS.get_environment("SOLO_DEPORTE").split(",") if OS.has_environment("SOLO_DEPORTE") else ["natacion", "remo", "basquet", "americano"]):
		if Deportes.equipo(dep) == "":
			await Deportes.inscribirse(self, dep)
			print("EQUIPO ", dep, " ", Deportes.equipo(dep), " nivel ", Vida.hab(dep))
	while int(Partida.num("semana")) <= int(Vida.datos().semanas):
		plan = rutinas[int(Partida.num("semana")) % 3]
		if int(Partida.num("semana")) in [2, 3, 5, 7]:
			plan.noche = "comp"
		for c in Clubes.datos().finales:
			if Partida.num("punch." + c.id) > 0:
				Partida.v["punch_va." + c.id] = 1
		if int(Partida.num("semana")) == 7:
			Telefono.abrir(self)
			await get_tree().create_timer(0.4).timeout
			await _foto("telefono")
			_cerrar()
			Telefono._mensajes(self)
			await get_tree().create_timer(0.4).timeout
			await _foto("mensajes")
			_cerrar()
			if Partida.num("secreta_nota") > 0:
				await Clubes.medianoche(self)
		if int(Partida.num("semana")) == 1:
			_pulsa_vivir.call_deferred()
			await planear()
		else:
			await _vivir()
		await get_tree().create_timer(0.3).timeout
		print("SEMANA ", Partida.num("semana") - 1, " energia ", int(Partida.num("energia")), " salud ", int(Partida.num("salud")), " gpa ", Partida.num("gpa"))
