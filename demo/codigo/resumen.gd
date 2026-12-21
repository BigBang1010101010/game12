extends Node
## Lo que queda del dia: que hiciste, quien te conoce, dos carreras por explorar
## con su razon, y la clase que no viviste.

const CLASE := {"puente": ["el puente", "Ingeniería, con la profesora Marsh"], "turno": ["la guardia", "Medicina, con Amina"], "testimonio": ["el juicio", "Derecho, con Ravi"]}
var d: Director

func abrir(dir: Director) -> void:
	d = dir
	d.add_child(self)
	d.ui.hud(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Partida.v.tunel = minf(Partida.num("tunel"), 0.14)
	var c := ui_caja()
	_quien(c)

static func veces(n: int, f := false) -> String:
	return ["cero", "una" if f else "un", "dos", "tres", "cuatro", "cinco", "seis"][mini(n, 6)]

## Senales de lo que la persona hizo por gusto, no de si acerto
static func senales() -> Dictionary:
	var s := {}
	for c in CLASE:
		var p := Partida.num(c + ".partidas")
		if p < 1:
			s[c] = 0.0
			continue
		var x := 0.30
		x += 0.22 * minf(Partida.num(c + ".reintentos"), 3.0)
		x += 0.12 if Partida.v.get("clase1") == c else 0.0
		x += clampf((Partida.num(c + ".seg") - 150.0) / 600.0, 0.0, 0.25)
		x += 0.10 * Partida.num(c + ".detalle")
		x += 0.12 if Partida.num(c + ".gano") + Partida.num(c + ".cruzo") > 0 else 0.0
		s[c] = minf(x, 1.2)
	for e in ["explora", "seguro", "oficio", "cuida"]:
		s[e] = 0.35 * minf(Partida.num("estilo." + e), 3.0)
	if Partida.num("ayudo") > 0:
		s.cuida += 0.25
	for i in ["ingenieria", "medicina", "derecho", "mundo"]:
		s[i] = 0.4 * Partida.num("interes." + i)
	return s

static func carreras() -> Array:
	var s := senales()
	var l := []
	for c in Mundo.leer_json("res://demo/datos/carreras.json"):
		var t := 0.0
		var mejor := ["", 0.0]
		for k in c.pesos:
			var x: float = c.pesos[k] * s.get(k, 0.0)
			t += x
			if x > mejor[1]:
				mejor = [k, x]
		l.append({"c": c, "t": t, "por": mejor[0]})
	l.sort_custom(func(a, b): return a.t > b.t)
	var r := [l[0]]
	for x in l.slice(1):
		if x.por != l[0].por:
			r.append(x)
			break
	if r.size() < 2:
		r.append(l[1])
	return r

static func razon(k: String) -> String:
	var re := int(Partida.num(k + ".reintentos"))
	match k:
		"puente", "turno", "testimonio":
			if re > 0:
				return "Repetiste %s %s sin que nadie te lo pidiera." % [CLASE[k][0], "una vez" if re == 1 else veces(re) + " veces"]
			if Partida.v.get("clase1") == k:
				return "De tres puertas abiertas, esa fue la primera que abriste."
			if Partida.num(k + ".seg") > 270:
				return "Te quedaste más tiempo del que hacía falta en %s." % CLASE[k][0]
			return "Ya habías tomado una clase y entraste a otra: %s." % CLASE[k][0]
		"explora": return "Varias veces escogiste ver qué pasaba, aunque no hiciera falta."
		"seguro": return "Cuando tuviste que elegir, pusiste primero que nadie se cayera."
		"oficio": return "Te importó que quedara bien hecho, no solo que quedara."
		"cuida": return "Te paraste a ayudar cuando no ganabas nada." if Partida.num("ayudo") > 0 else "Te fijaste en las personas antes que en el resultado."
		"ingenieria": return "En la feria fuiste a la mesa de ingeniería."
		"medicina": return "En la feria fuiste a la mesa de premédicos."
		"derecho": return "En la feria preguntaste por Derecho."
		"mundo": return "Buscaste a la gente que viene de lejos."
	return ""

func ui_caja() -> VBoxContainer:
	var f := ColorRect.new()
	f.color = Color("17100e")
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.ui.raiz.add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 880
	v.add_theme_constant_override("separation", 13)
	c.add_child(v)
	f.modulate.a = 0.0
	create_tween().tween_property(f, "modulate:a", 1.0, 1.2)
	return v

func _linea(v: VBoxContainer, t: String, tam := 25, c := Interfaz.CREMA) -> void:
	var l := d.ui.etiqueta(t, tam, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 880
	v.add_child(l)

func _limpia(v: VBoxContainer) -> void:
	for x in v.get_children():
		x.queue_free()

static func conocen() -> Array:
	var l := []
	var v := Partida.v
	l.append("Walter sabe tu nombre. Fue el primero.")
	if v.has("sabe.jiwoo.ayudo"):
		l.append("Ji-woo sabe que te paraste cuando ibas tarde.")
	match v.get("comio", ""):
		"camila": l.append("Camila sabe qué comerías si estuvieras en tu casa." if v.has("sabe.camila.plato") else "Camila sabe que extrañas a los tuyos.")
		"theo": l.append("Theo te guarda lugar sin que se lo pidas.")
		"ravi": l.append("Ravi ya discutió contigo. Es su forma de querer.")
	if v.has("sabe.amina.volantes"):
		l.append("Amina sabe que, de doscientas personas, corriste tú.")
	if v.has("sabe.walter.objeto") or v.has("sabe.theo.objeto"):
		l.append(Partida.texto("Alguien ya vio <tienes>."))
	l.append("Grace siempre supo.")
	return l.slice(0, 4) + ([l[-1]] if l.size() > 4 else [])

func _quien(v: VBoxContainer) -> void:
	_linea(v, "Quién te conoce ahora", 42, Interfaz.LATON)
	for t in conocen():
		_linea(v, t)
	_linea(v, "No es mucha gente. Esta mañana no había nadie.", 23, Interfaz.GRIS)
	if Partida.num("oculto") < 1:
		var f := []
		if Partida.num("mostro") < 1:
			f.append("enseñarle a alguien lo que traes")
		if Partida.num("dijo_verdad") < 1:
			f.append("decir la verdad cuando podías no decirla")
		if Partida.num("ayudo") < 1:
			f.append("ayudar a alguien sin ganar nada")
		_linea(v, "Quedó algo sin abrir. Le faltó a tu día: " + ", ".join(f) + ".", 21, Color("c98f7e"))
	v.add_child(d.ui.boton("Seguir", func():
		_limpia(v)
		_carreras(v)))

func _carreras(v: VBoxContainer) -> void:
	_linea(v, "Dos caminos para asomarte", 42, Interfaz.LATON)
	for x in carreras():
		_linea(v, x.c.nombre, 31)
		_linea(v, razon(x.por), 23, Interfaz.GRIS)
		_linea(v, "Esta semana: " + x.c.accion, 23, Color("e7d3a8"))
	_linea(v, "Veinticinco minutos no definen una vocación. Solo dicen qué hiciste cuando nadie te obligaba.", 21, Interfaz.GRIS)
	for c in CLASE:
		if Partida.num(c + ".partidas") < 1:
			_linea(v, "Una puerta que no abriste: %s." % CLASE[c][1], 23, Color("c98f7e"))
	v.add_child(d.ui.boton("Empezar el semestre", func():
		v.get_parent().get_parent().queue_free()
		d.ui.hud(true)
		Partida.v.tunel = 0.0
		Semestre.empezar(d)))
	v.add_child(d.ui.boton("Caminar por el campus sin prisa", func():
		v.get_parent().get_parent().queue_free()
		_paseo()))
	v.add_child(d.ui.boton("Volver al inicio", func(): get_tree().reload_current_scene()))

## Paseo libre al atardecer, con la bici
func _paseo() -> void:
	d.ui.hud(true)
	Partida.v.tunel = 0.0
	var a := d.m.punto("patio", 0.1)
	await d.afuera(a, 0.4, 16.8)
	d.estacionar(a + Vector3(2, 0, 2))
	d.son.musica("")
	d.son.ambientes({"aves_viento": -13.0, "murmullo": -32.0})
	await d.ui.fundido(0.0, 1.2)
	d.libre(true)
	d.ui.objetivo("Sin prisa", null, "Otro día")
