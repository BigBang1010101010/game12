extends Node
class_name Historia
## Los capitulos del primer ano (datos: capitulos.json, guion: capitulos.txt). Lleva los objetivos del dia,
## los pone en el campus, corre sus escenas y cierra cada capitulo en pasar, pasar bien o pasar con todo.
## Estado: v.hist = {k: dia clave en curso, club, hechos: {id: n}, q: [0..1], fines: {cap: nivel}, contactos, fin}

var s: Semestre
var d: Director
var v: Dictionary
var ui: Interfaz
var h: Dictionary
var ocupa := []                  # actores que la historia tiene puestos afuera
var _usos := {}                  # id de objetivo -> uso
var _sala_usos := {}
var _panel: PanelContainer
var _lista: VBoxContainer
var _plegado := false
var _firma := ""
var _activo := ""                # objetivo que guia la marca
var _corriendo := false
var _feria := {}
var _cosas := []                 # nodos sueltos (scooter en venta, carrito)
var _aviso_noche := -1

static func datos() -> Dictionary:
	return Datos.de("capitulos")

static func es_dia(di: int) -> bool:
	if Partida.v.get("anio", {}).get("hist", {}).get("fin", true):
		return false
	return datos().capitulos.any(func(c): return c.dias.any(func(x): return int(x.d) == di))

static func crear(sem: Semestre) -> Historia:
	var x := Historia.new()
	x.s = sem
	x.d = sem.d
	x.v = sem.v
	x.ui = sem.ui
	x.name = "Historia"
	if not x.v.has("hist"):
		# una partida que ya iba avanzada sigue libre
		var tarde: bool = int(x.v.dia) > 0 or (sem.auto and not OS.has_environment("HISTORIA"))
		x.v.hist = {"k": 0, "club": "", "hechos": {}, "q": [], "fines": {}, "contactos": {}, "fin": tarde, "abierto": 0}
	x.h = x.v.hist
	for n in [["eleanor", "Eleanor Ashworth"], ["rosario", "Rosario"], ["mateo", "Mateo"], ["whitcomb", "Señor Whitcomb"], ["adrian", "Adrián Vale"], ["julian", "Julian Ashworth"], ["telefono_w", "Señor Whitcomb"]]:
		Interfaz.APODOS[n[0]] = n[1]
	sem.add_child(x)
	x._arma_panel()
	return x

# ------------------------------------------------------------------ que toca

## [capitulo, dia] en orden, ya filtrado por el club elegido
func dias() -> Array:
	var r := []
	for c in datos().capitulos:
		for x in c.dias:
			if not x.has("club") or x.club == str(h.club):
				r.append([c, x])
	return r

func viva() -> bool:
	return not h.fin

## El dia clave de hoy, o {}
func hoy() -> Dictionary:
	if h.fin or int(h.k) >= dias().size():
		return {}
	var x: Array = dias()[int(h.k)]
	return x[1] if int(x[1].d) == int(v.dia) else {}

func cap() -> Dictionary:
	return {} if h.fin or int(h.k) >= dias().size() else dias()[int(h.k)][0]

func listo(o: Dictionary) -> bool:
	return int(h.hechos.get(o.id, 0)) >= _meta(o)

func _meta(o: Dictionary) -> int:
	var p := str(o.hace).split(":")
	return int(p[2]) if p.size() > 2 else 1

func visible_(o: Dictionary) -> bool:
	return not o.has("si") or Partida.cumple(o.si)

func abierto(o: Dictionary) -> bool:
	if listo(o) or not visible_(o):
		return false
	for p in o.get("pide", []):
		if int(h.hechos.get(p, 0)) < 1:
			return false
	return true

func faltan() -> Array:
	return hoy().get("obj", []).filter(func(o): return o.get("obl", false) and not listo(o))

func pendiente() -> bool:
	return not hoy().is_empty() and not faltan().is_empty()

## Con algo obligatorio pendiente, la noche te espera
func frena() -> bool:
	return pendiente() and v.has("hoy") and s.campus.hora() >= float(v.hoy.dormir) - 1.0

## Cuantos dias se puede saltar sin pasarse del siguiente dia clave
func limita(n: int) -> int:
	if h.fin:
		return n
	var x := siguiente_dia()
	return n if x < 0 else clampi(n, 1, maxi(1, x - int(v.dia)))

func siguiente_dia() -> int:
	if h.fin:
		return -1
	for x in dias():
		if int(x[1].d) > int(v.dia):
			return int(x[1].d)
	return -1

# ------------------------------------------------------------------ avance

## Algo que hiciste en el juego: clase, comer, deco, llamada, ropa, practica, mesas
func hecho(ev: String, n := 1) -> void:
	for o in hoy().get("obj", []):
		var p := str(o.hace).split(":")
		if p[0] == "evento" and p[1] == ev and abierto(o):
			var a := int(h.hechos.get(o.id, 0))
			h.hechos[o.id] = a + n
			if a + n >= _meta(o):
				_cumplido(o)
			else:
				_pinta()

## Los lugares que la historia ocupa hoy: ahi no se monta nada mas
func lugares_hoy() -> Array:
	return hoy().get("obj", []).filter(func(o): return str(o.hace).begins_with("escena") and not listo(o)).map(func(o): return str(o.get("en", "")))

func _marca(id: String) -> void:
	for o in hoy().get("obj", []):
		if o.id == id and not listo(o):
			h.hechos[id] = _meta(o)
			_cumplido(o)

func _cumplido(o: Dictionary) -> void:
	d.son.toca("destello", -12)
	ui.nota("Hecho:  %s" % o.t)
	Registro.nota(v, int(v.dia), "historia", o.t)
	Datos.suma(v, "social.rep", 0.4 if o.get("obl", false) else 0.7)
	if _activo == o.id:
		_activo = ""
		ui.objetivo("")
	Partida.guardar()
	if s.auto:
		print("  HECHO ", o.id)
	if not d.j.dentro and not _corriendo:
		poner()
	_pinta()
	if faltan().is_empty() and not s.auto:
		ui.nota("Lo importante de hoy ya está. Lo demás depende de ti.")

func nota_de(x: float) -> void:
	h.q.append(clampf(x, 0.0, 1.0))

func contacto(id: String) -> void:
	if h.contactos.has(id):
		return
	h.contactos[id] = {"d": int(v.dia), "favor": 0}
	Datos.suma(v, "social.red", 2.0)
	var c: Dictionary = datos().contactos[id]
	d.son.toca("papel", -8)
	ui.nota("%s, en tus contactos" % c.nombre)

# ------------------------------------------------------------------ el panel de objetivos

func _arma_panel() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Objetivos"
	_panel.add_theme_stylebox_override("panel", Interfaz.caja(Color("16100eb8"), 10, Color("6b513888"), 1, 10))
	_panel.position = Vector2(30 + Graficos.orillas(get_viewport()).x, 92)
	_panel.visible = false
	ui.raiz.add_child(_panel)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 3)
	_panel.add_child(_lista)

func _process(_dt: float) -> void:
	if s.auto:
		_avanza_solo()
	if _panel == null:
		return
	_panel.visible = (not hoy().is_empty() or siguiente_dia() >= 0) and s._panel == null and not ui.ocupado and not s._ocupado and (d.armario == null or d.armario._panel == null) and ui._hud_on and not _corriendo
	if _panel.visible:
		var f := str(h.hechos) + str(int(s.campus.hora() * 2.0)) + str(_plegado) + _activo + str(v.dia)
		if f != _firma:
			_firma = f
			_pinta()
		if _activo == "" and not d.j.dentro and not hoy().is_empty():
			_guia_sola()
		if frena() and _aviso_noche != int(v.dia):
			_aviso_noche = int(v.dia)
			ui.nota("La noche te espera. Todavía falta: %s." % str(faltan()[0].t).to_lower())

func _pinta() -> void:
	if _lista == null:
		return
	for x in _lista.get_children():
		x.queue_free()
		_lista.remove_child(x)
	var t := hoy()
	if t.is_empty():
		# dia libre: se vive o se brinca
		var n := siguiente_dia()
		if n >= 0:
			var l := _boton("Día libre. La historia sigue el %s." % Calendario.nombre(n).split(",")[0].to_lower(), func(): pass, 16, Interfaz.CREMA)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_lista.add_child(l)
			_lista.add_child(_boton("Ir directo a ese día (%d)" % (n - int(v.dia)), func(): if s._libre(): s.vivir(n - int(v.dia)), 16, Interfaz.LATON))
		_panel.reset_size()
		return
	var cb := _boton("Capítulo %d   ·   %s %s" % [cap().n, cap().titulo, "+" if _plegado else ""], func(): _plegado = not _plegado, 16, Interfaz.LATON)
	_lista.add_child(cb)
	if not _plegado:
		for o in t.obj:
			if not visible_(o):
				continue
			var ya := listo(o)
			var ab := abierto(o)
			if not ab and not ya:
				continue
			var fila := HBoxContainer.new()
			fila.add_theme_constant_override("separation", 7)
			var p := Panel.new()
			var c: Color = Color("e0b24a") if o.get("obl", false) else Color("a9b7c4")
			var sb := Interfaz.caja(c if ya else Color(0, 0, 0, 0.2), 7, c, 2, 0)
			p.add_theme_stylebox_override("panel", sb)
			p.custom_minimum_size = Vector2(14, 14)
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fila.add_child(p)
			var tx: String = o.t
			if _meta(o) > 1 and not ya:
				tx += "  %d de %d" % [int(h.hechos.get(o.id, 0)), _meta(o)]
			if o.has("h") and not ya and s.campus.hora() < float(o.h):
				tx += "  (%d:00)" % int(o.h)
			var b := _boton(tx, func(): guiar(o.id), 16, Color("8d8272") if ya else (Color("fff3da") if _activo == o.id else Interfaz.CREMA))
			fila.add_child(b)
			_lista.add_child(fila)
	_panel.reset_size()

func _boton(t: String, f: Callable, tam: int, c: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", ui.serif)
	b.add_theme_font_size_override("font_size", Interfaz._tam(tam))
	for q in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(q, c)
	var vac := StyleBoxEmpty.new()
	vac.content_margin_top = 2
	vac.content_margin_bottom = 2
	for q in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(q, vac)
	b.pressed.connect(func():
		ui.suena("toque", -10)
		f.call()
		_firma = "")
	return b

func _guia_sola() -> void:
	for l in [faltan(), hoy().get("obj", [])]:
		for o in l:
			if abierto(o) and o.has("en"):
				guiar(o.id, false)
				return

func guiar(id: String, avisa := true) -> void:
	for o in hoy().get("obj", []):
		if o.id != id or listo(o):
			continue
		if not o.has("en"):
			if avisa:
				ui.nota(str(o.get("s", o.t)))
			return
		_activo = id
		if not d.j.dentro:
			ui.objetivo(o.t, lugar(o.en) + Vector3(0, 1.9, 0))
		if avisa and o.has("s"):
			ui.nota(o.s)

func lugar(en: String) -> Vector3:
	match en:
		"clase":
			var f := s.campus.siguiente()
			var a := s.campus.en_curso()
			if not a.is_empty() and a.tipo == "clase":
				return s.campus.punto_de(a)
			if not f.is_empty() and f.tipo == "clase":
				return s.campus.punto_de(f)
			return s.campus.punto_edificio("sever")
		"cuarto": return d.m.punto("puerta_dormitorio")
		"comedor": return d.m.punto("puerta_comedor")
		"oficina": return d.m.punto("puerta_oficina")
		"sever": return s.campus._libre(Vector3(95.0, 0, 21.5))
		"ciencias": return s.campus._libre(d.m.punto("puerta_ciencias") + Vector3(-7, 0, 7))
		"widener": return s.campus._libre(d.m.punto("escalinata_abajo") + Vector3(3, 0, -13))
		"teatro": return Vector3(64, 0.06, 9)
		"plaza2": return s.campus._libre(Vector3(-93, 0, 8))
		"dormitorio": return s.campus._libre(Vector3(-79, 0, -47))
		"entrada": return s.campus._libre(d.m.punto("entrada") + Vector3(7.5, 0, 6))
	return s.campus._libre(CampusVivo.LUGAR.get(en, Vector3(-46, 0, -2)))

# ------------------------------------------------------------------ lo que se pone en el campus

## Quien espera afuera en cada escena: id -> [persona, desplazamiento, animacion]
const GENTE := {
	"patin": [["kai", Vector3(0, 0, 0)]], "walter": [["walter", Vector3.ZERO]], "cajas": [["camila", Vector3.ZERO]],
	"con_rosario": [["rosario", Vector3.ZERO]], "con_lucia": [["lucia", Vector3.ZERO]], "con_zara": [["zara", Vector3.ZERO]],
	"theo_abuelo": [["theo", Vector3.ZERO]], "ser_kai": [["kai", Vector3.ZERO]], "ser_jiwoo": [["jiwoo", Vector3.ZERO]],
	"ser_walter": [["walter", Vector3.ZERO]], "ser_mateo": [["mateo", Vector3.ZERO]], "ser_tutor2": [["mateo", Vector3.ZERO]],
	"c4_regata": [["jiwoo", Vector3.ZERO]], "c4_orilla": [["zara", Vector3.ZERO], ["theo", Vector3(1.2, 0, 0.5)]], "c4_adrian": [["adrian", Vector3.ZERO]],
	"c4_theo": [["theo", Vector3.ZERO]], "c5_zara": [["zara", Vector3.ZERO]], "c5_mateo": [["mateo", Vector3.ZERO]], "c5_walter": [["walter", Vector3.ZERO]],
	"c6_limpia": [["walter", Vector3.ZERO]], "c6_rastro": [["kai", Vector3.ZERO]], "c6_eleanor": [["eleanor", Vector3.ZERO]], "c7_bloque": [["theo", Vector3.ZERO]],
	"c7_folleto": [["zara", Vector3.ZERO]], "c7_rosario": [["rosario", Vector3.ZERO]], "c7_oferta": [["adrian", Vector3.ZERO]], "c7_eleanor": [["eleanor", Vector3.ZERO]],
	"c7_housing": [["theo", Vector3.ZERO]], "c8_mateo": [["mateo", Vector3.ZERO]], "c8_carta": [["mateo", Vector3.ZERO]]}
## Cuerpo provisional de quienes no estan en la lista de companeros
const CUERPOS := {"adrian": "g3", "julian": "g2"}

func poner() -> void:
	_pon()
	Secundarias.poner(s)
	Secretos.poner(s)
	Noches.poner(s)
	Premios.revisa(s)

func _pon() -> void:
	limpiar()
	if d.j.dentro or hoy().is_empty() or not s.campus.activo:
		return
	for o in hoy().obj:
		var p := str(o.hace).split(":")
		if p[0] != "escena" or not abierto(o) or not o.has("en") or o.en == "cuarto" or (p[1] == "feria" and not _feria.is_empty()):
			continue
		var q := lugar(o.en)
		var en = q
		var gs: Array = GENTE.get(p[1], [])
		if p[1] == "cafe":
			gs = [["eleanor" if h.club == "con" else "rosario", Vector3.ZERO]]
		elif p[1] == "practica":
			gs = [["zara" if h.club == "con" else "lucia", Vector3.ZERO]]
		elif p[1] in ["c5_despues", "c6_disculpa"]:
			gs = [[str(Partida.v.get("falla", "zara")), Vector3.ZERO]]
		for g in gs:
			_suelta_amigo(g[0])
			var x := d.poner(g[0], s.campus._libre(q + g[1]), d.mirar_hacia(q, d.m.punto("patio")), "Quieto", _cuerpo(g[0]))
			x.mirar_a = null
			if not g[0] in ocupa:
				ocupa.append(g[0])
			en = x
		_usos[o.id] = d.uso(en, 3.0 if en is Node3D else 4.0, str(o.get("uso", o.t)))
		_adorno(p[1], q)
	if not _feria.is_empty():
		_pon_feria()
	_pon_rastros()

## Cinco huellas de Julian. No salen en la lista ni llevan flecha: se encuentran por mirar.
const RASTROS := {1: ["widener", Vector3(5.0, 0, 2.5)], 2: ["entrada", Vector3(-3.0, 0, 3.5)], 3: ["plaza", Vector3(3.5, 0, -3.0)], 4: ["sever", Vector3(-4.0, 0, 2.0)], 5: ["patio", Vector3(6.0, 0, -4.0)]}
var _rastros := {}
func _pon_rastros() -> void:
	for k in _rastros:
		d.usos.erase(_rastros[k])
	_rastros.clear()
	if int(v.dia) < 14:
		return
	for k in RASTROS:
		if _p("rastro%d" % k) < 1:
			_rastros[k] = d.uso(s.campus._libre(lugar(RASTROS[k][0]) + RASTROS[k][1]), 1.5, "Mirar de cerca")

func _ve_rastro(k: int) -> void:
	_corriendo = true
	await d.platica("rastro_%d" % k)
	Partida.v["rastro%d" % k] = 1
	Partida.v.rastros = _p("rastros") + 1
	d.usos.erase(_rastros[k])
	_rastros.erase(k)
	d.son.toca("papel", -10)
	Partida.guardar()
	_corriendo = false
	d.libre(true)

## Si el campus ya tenia a esa persona por ahi, ahora es de la historia
func _suelta_amigo(id: String) -> void:
	if s.campus._amigos.has(id):
		d.usos.erase(s.campus._amigos[id])
		s.campus._amigos.erase(id)
	if s.campus.acompana == id:
		s.campus.acompana = ""

func limpiar() -> void:
	for k in _usos:
		d.usos.erase(_usos[k])
	_usos.clear()
	for id in ocupa:
		if d.actores.has(id) and s.campus.acompana != id and not s.campus._amigos.has(id):
			d.quitar(id)
	ocupa.clear()
	for n in _cosas:
		if is_instance_valid(n):
			n.queue_free()
	_cosas.clear()

func _cuerpo(id: String) -> String:
	if CUERPOS.has(id):
		return CUERPOS[id]
	return str(Social.p(id).cuerpo) if not Social.p(id).is_empty() and Social.p(id).has("cuerpo") else ""

func _adorno(q: String, p: Vector3) -> void:
	if q == "patin":
		var n := Patin.crear({"color": "e9e5da", "tabla": 0, "luz": "fff1d0"})
		_suelta(n, p + Vector3(1.15, 0.02, 0.2), 0.7)
	elif q == "ser_mateo":
		var o := Obra.new("Carrito", 6)
		o.caja("liso", Vector3(0, 0.25, 0), Vector3(1.5, 0.75, 0.75), Color("b0533c"), true)
		o.caja("nogal", Vector3(0, 1.0, 0), Vector3(1.6, 0.05, 0.85), Color("6f4a32"))
		for k in [-0.7, 0.7]:
			o.cil("metal", Vector3(k, 1.05, -0.3), 0.02, 0.02, 1.15, Color("d8d4cc"), 10)
			o.cil("metal", Vector3(k, 1.05, 0.3), 0.02, 0.02, 1.15, Color("d8d4cc"), 10)
			o.cil("liso", Vector3(k * 0.7, 0.18, -0.41), 0.18, 0.18, 0.06, Color("202022"), 18, Basis(Vector3.RIGHT, PI / 2))
		for k in 6:
			o.caja("tela", Vector3(-0.7 + k * 0.28, 2.2, 0), Vector3(0.28, 0.04, 1.0), Color("f1e6cc") if k % 2 else Color("b0533c"))
		o.cil("metal", Vector3(-0.35, 1.05, 0), 0.13, 0.13, 0.34, Color("a9acb0"), 20)
		for k in 5:
			o.cil("liso", Vector3(0.15 + (k % 3) * 0.13, 1.05, -0.1 + (k / 3) * 0.2), 0.035, 0.045, 0.11, Color("f4efe2"), 12)
		o.foco(Vector3(0, 1.95, -0.6), Color("ffd9a0"), 1.4, 5.0)
		_suelta(o.fin(), p + Vector3(-1.25, 0, 0.5), PI / 2)

func _suelta(n: Node3D, p: Vector3, giro: float) -> void:
	for x in n.find_children("*", "ReflectionProbe", true, false):
		x.queue_free()
	d.add_child(n)
	n.position = p
	n.rotation.y = giro
	_cosas.append(n)

func al_usar(u) -> bool:
	for k in _usos:
		if u == _usos[k]:
			_escena(k)
			return true
	for k in _rastros:
		if u == _rastros[k]:
			_ve_rastro(k)
			return true
	for k in _feria.get("usos", {}):
		if u == _feria.usos[k]:
			_mesa(k)
			return true
	return false

func _escena(id: String) -> void:
	var o: Dictionary = {}
	for x in hoy().obj:
		if x.id == id:
			o = x
	if o.is_empty() or _corriendo:
		return
	if o.has("h") and s.campus.hora() < float(o.h):
		var i := await s.pregunta(o.t, "Empieza a las %d:00. Son las %s." % [int(o.h), CampusVivo.reloj_txt(s.campus.hora())], ["Esperar aquí", "Volver luego"])
		if i == 1:
			return
		await s.campus.pasar(maxi(1, int(ceil(float(o.h) - s.campus.hora()))), "agenda", true)
	_corriendo = true
	s.campus._pausa += 1
	ui.objetivo("")
	_activo = ""
	var ok = await call("_e_" + str(o.hace).split(":")[1])
	s.campus._pausa -= 1
	_corriendo = false
	if ok == null or ok:
		_marca(id)
	if not d.j.dentro:
		poner()
		d.libre(true)
	Partida.guardar()

# ------------------------------------------------------------------ dentro de tu cuarto

func en_cuarto() -> void:
	_sala_usos.clear()
	# la solicitud firmada espera en tu escritorio hasta que la entregas
	if _p("firma") > 0 and _p("entrego") < 1 and d.sala.marcas.has("objeto"):
		var ho := Obra.new("Solicitud", 4)
		ho.en(Vector3.ZERO)
		ho.caja("liso", Vector3.ZERO, Vector3(0.216, 0.003, 0.279), Color("f6f2e6"))
		ho.caja("liso", Vector3(0.03, 0.003, 0.10), Vector3(0.10, 0.0012, 0.004), Color("22305c"))
		var hn := ho.fin()
		d.sala.nodo.add_child(hn)
		hn.position = d.sala.marcas.objeto[0] + Vector3(-0.08, 0.004, 0.26)
		hn.rotation.y = 0.25
	for o in hoy().get("obj", []):
		if str(o.hace) == "escena:cuarto" and abierto(o):
			_corriendo = true
			# Theo se levanta a recibirte
			d.poner_en("theo", "theo")
			await d.platica("c1_cuarto", "theo")
			_corriendo = false
			_marca(o.id)
		elif str(o.hace) == "escena:sobre" and abierto(o):
			_sala_usos[o.id] = d.uso(d.marca("cama") + Vector3(0, 0, -0.9), 1.1, "Abrir la caja de J. A.")
	for o in hoy().get("obj", []):
		if o.id == "c1_deco" and abierto(o):
			ui.objetivo("Decora tu lado", d.marca("tuyo") + Vector3(0, 1.4, 0))

func uso_cuarto(u) -> void:
	for k in _sala_usos.keys():
		if u == _sala_usos[k]:
			await d.platica("c1_sobre")
			if _p("sobre") > 0:
				d.usos.erase(u)
				_sala_usos.erase(k)
				_marca(k)

# ------------------------------------------------------------------ ayudas para las escenas

func _p(k: String) -> float:
	return Partida.num(k)

func _di(q: String, t: String, g := "") -> void:
	await ui.decir(q, Partida.texto(t), g)

func _fin_platica() -> void:
	ui.cerrar_dialogo()

var _luz := {}
## luz: nombre de la escena en arte/escenas.json (color, energia, hora y camara)
func _dentro(sala: String, luz: String, gente: Array, musica := "") -> void:
	limpiar()
	_luz = Arte.luz(luz)
	_asiento = -1
	s.campus.entrar()
	await d.entrar(sala, float(_luz.get("hora", clampf(s.campus.hora(), 7.0, 23.5) if sala != "fiesta" else 22.0)), "entra", [_luz.luz, float(_luz.energia)])
	d.ocasion = "fiesta" if sala == "fiesta" else ("formal" if gente.any(func(g): return g[0] == "whitcomb") else "")
	for g in gente:
		var an: String = g[2] if g.size() > 2 else "Quieto"
		if g[1] is int:
			var t: Array = d.sala.asientos[g[1]]
			var q := d.al_asiento(d.sala.nodo.position + t[0], t[1])
			d.poner(g[0], q[0], q[1], an if an != "Quieto" else "Sentado", _cuerpo(g[0])).mirar_a = d.j
		elif g[1] is Vector3:
			d.poner(g[0], d.sala.nodo.position + g[1], PI, an, _cuerpo(g[0])).mirar_a = d.j
		else:
			d.poner(g[0], d.marca(g[1]), d.sala.marcas[g[1]][1], an, _cuerpo(g[0]))
	d.ocasion = ""
	d.son.ambientes({"sala": -22.0})
	d.son.musica(musica if musica != "" else tema(sala), -20.0 if musica != "" else -25.0)

## La musica de cada capitulo, por debajo de las voces. La Casa de la Tarde tiene la suya
func tema(sala := "") -> String:
	if sala == "centro":
		return "musica_casa"
	if h.get("fin", true) or cap().is_empty():
		return ""
	return {1: "musica_manana", 2: "musica_otono", 3: "musica_tarde", 4: "musica_otono", 5: "musica_tension", 6: "musica_invierno", 7: "musica_primavera", 8: "musica_primavera"}.get(int(cap().n), "")

var _asiento := -1
func _sienta(i: int) -> void:
	_asiento = i
	var t: Array = d.sala.asientos[i]
	var q := d.al_asiento(d.sala.nodo.position + t[0], t[1])
	d.j.fijo = true
	d.j.global_position = q[0]
	d.j.cuerpo.rotation.y = q[1]
	d.j.persona.tocar("Sentado", 0.0)

func _fuera(en: String, horas := 1) -> void:
	_asiento = -1
	d.usos.clear()
	if d.son.has_method("musica"):
		d.son.musica("")
	for i in horas:
		if v.hoy.fin or frena():
			break
		await s.campus.pasar(1, "explorar", false)
	d.j.fijo = false
	var p := lugar(en)
	await s.campus.salir(p, d.m.punto("patio"))

func _guion(e: String) -> void:
	# quien esta de pie se vuelve hacia ti; quien esta sentado solo voltea
	for k in d.actores:
		var x: Persona = d.actores[k]
		x.mirar_a = d.j
		if not x.actual.begins_with("Sentado"):
			x.rotation.y = d.mirar_hacia(x.global_position, d.j.global_position)
	d.libre(false)
	ui.ocupado = true
	# un reto pudo haberte levantado de la silla
	if _asiento >= 0 and d.j.dentro:
		var leia: bool = d.j.persona.actual == "Leer"
		_sienta(_asiento)
		if leia:
			d.j.persona.tocar("Leer", 0.0)
	d.lado_k = float(_luz.get("lado", 0.45)) if d.j.dentro else 0.45
	d._plano = 0
	await Guion.correr(e, ui, d)
	d.lado_k = 0.7

## Que tan bien vas vestido para algo formal (1) o para algo de manga remangada (0)
func traje() -> float:
	return Historia.formal(d.j.persona.atuendo)

static func formal(a: Dictionary) -> float:
	var t := 0.0
	var f := {"traje": 1.0, "traje_cruzado": 1.0, "traje_f": 1.0, "traje_falda": 1.0, "esmoquin": 0.7, "camisa_corbata": 0.9, "camisa": 0.6, "cuello_alto": 0.6, "polo": 0.4, "blusa_volantes": 0.6, "sueter": 0.45, "sueter_ochos": 0.45, "tirantes": 0.6}
	var g := {"vestir": 0.3, "chinos": 0.25, "chinos_f": 0.25, "lana": 0.25, "falda_larga": 0.25, "falda": 0.15}
	if a.has("completo"):
		t = float(f.get(a.completo[0], 0.6))
	else:
		t = float(f.get(a.get("arriba", ["", ""])[0], 0.1)) * 0.75 + float(g.get(a.get("abajo", ["", ""])[0], 0.0))
	if a.get("zapatos", ["", ""])[0] in ["oxford", "oxford_f", "botines", "botines_f", "flats"]:
		t += 0.12
	if a.has("gorro"):
		t -= 0.2
	return clampf(t, 0.0, 1.0)

# ------------------------------------------------------------------ capitulo 1

func _e_patin() -> bool:
	if _p("scooter_visto") < 1:
		Partida.v.scooter_visto = 1
		await d.platica("c1_patin", "kai")
	var precio: int = 30 if _p("regateo") >= 2 else (35 if _p("regateo") >= 1 else 45)
	var c := await _color_patin(precio)
	if c.is_empty():
		ui.nota("Kai se encoge de hombros. El scooter también.")
		return false
	if not Armario.pagar(precio, "scooter usado"):
		Registro.mensaje(v, int(v.dia), "Kai", "No te preocupes por los $%d. Me los das cuando los tengas. El freno va por mi cuenta." % precio)
		await s._aviso("Kai te fía", "No te alcanza. Kai hace como que no se da cuenta y te lo da igual. \"Cuando puedas\", dice.")
		Datos.suma(v, "eco.deuda", precio, 0.0)
	Partida.v.patin = c
	Partida.v.scooter = 1
	contacto("kai")
	await d.platica("c1_patin_fin", "kai")
	if not s.auto:
		ui.titular("Tu scooter", "Tecla R o el botón Patín para sacarlo y guardarlo.", 2.4)
	return true

## Volver a pintarlo, con los colores que te has ganado
func repintar() -> void:
	if not Patin.tengo() or d.j.dentro or not s.campus.activo:
		return
	s._cerrar()
	s.campus._pausa += 1
	_corriendo = true
	var c := await _color_patin(10)
	if not c.is_empty():
		if Armario.pagar(10, "pintura del scooter"):
			Partida.v.patin = c
			ui.nota("Kai sopla la pintura. \"No lo toques\", dice. Ya lo tocaste.")
		else:
			ui.nota("No te alcanza para la pintura.")
	_corriendo = false
	s.campus._pausa -= 1
	poner()
	d.libre(true)
	Partida.guardar()

## Escoge color y tabla viendo el scooter de verdad
func _color_patin(precio: int) -> Dictionary:
	d.libre(false)
	ui.ocupado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var c := {"color": "b3202e", "tabla": 0, "luz": "fff1d0"}
	var p := lugar("plaza") + Vector3(1.15, 0.02, 0.2)
	var nodo := [null]
	var arma := func() -> void:
		if nodo[0]:
			nodo[0].queue_free()
		nodo[0] = Patin.crear(c)
		d.add_child(nodo[0])
		nodo[0].position = p
		nodo[0].rotation.y = 0.7
	for n in _cosas:
		if is_instance_valid(n):
			n.visible = false
	arma.call()
	# de lado, con Kai atras; el jugador no estorba
	var lado := Basis(Vector3.UP, 0.7) * Vector3.RIGHT
	d.cine.look_at_from_position(p + lado * 3.7 + Vector3(0, 1.28, 0), p + Vector3(0, 0.90, 0) + Basis(Vector3.UP, 0.7) * Vector3(0, 0, -0.62))
	d.cine.fov = 38
	if d.actores.has("kai"):
		d.retrato.sujeto = d._cabeza("kai")
	d.j.visible = false
	d.cine.current = true
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", Interfaz.caja(Color("1b1311ea"), 14, Color("7d6040"), 1, 20))
	ui.raiz.add_child(caja)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	caja.add_child(vb)
	vb.add_child(ui.etiqueta("Tu scooter", 28))
	vb.add_child(ui.etiqueta("Color", 16, Interfaz.GRIS))
	var g := GridContainer.new()
	g.columns = 4
	vb.add_child(g)
	for x in Patin.colores():
		var b := Button.new()
		b.custom_minimum_size = Vector2(62, 46)
		b.tooltip_text = x[1]
		b.focus_mode = Control.FOCUS_NONE
		for e in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(e, Interfaz.caja(Color(x[0]), 10, Color(1, 1, 1, 0.35), 2, 4))
		b.pressed.connect(func():
			c.color = x[0]
			arma.call())
		g.add_child(b)
	vb.add_child(ui.etiqueta("Tabla", 16, Interfaz.GRIS))
	var g2 := GridContainer.new()
	g2.columns = 2
	vb.add_child(g2)
	for i in Patin.TABLAS.size():
		g2.add_child(ui.boton(Patin.TABLAS[i], func():
			c.tabla = i
			arma.call(), 16))
	var r := [-1]
	vb.add_child(ui.boton("Llevártelo por $%d" % precio if not Partida.v.has("patin") else "Pintarlo por $%d" % precio, func(): r[0] = 1, 21))
	vb.add_child(ui.boton("Ahora no", func(): r[0] = 0, 17))
	await get_tree().process_frame
	caja.reset_size()
	caja.position = Vector2(ui.raiz.size.x - caja.size.x - 40 - Graficos.orillas(get_viewport()).y, (ui.raiz.size.y - caja.size.y) * 0.5)
	if s.auto:
		await get_tree().create_timer(0.4).timeout
		await s._foto("scooter")
		r[0] = 1
	while r[0] < 0:
		await get_tree().process_frame
	caja.queue_free()
	d.j.visible = true
	nodo[0].queue_free()
	return c if r[0] == 1 else {}

func _e_foto() -> bool:
	return await modo_foto("casa", "Una foto para tu casa", "c1_foto")

## Camara libre alrededor de ti, con poses. Guarda la foto para tu cuarto.
func modo_foto(nombre: String, titulo: String, guion := "") -> bool:
	if guion != "":
		await d.platica(guion)
	d.libre(false)
	ui.ocupado = true
	ui.hud(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var e := {"a": d.j.cuerpo.rotation.y + PI + 0.35, "l": 2.5, "alt": 1.45, "pose": 0, "gira": 0.0}
	var est: Node3D = d.m.find_child("EstatuaJohnHarvard", true, false)
	if est and est.global_position.distance_to(d.j.global_position) < 25.0:
		var q := d.j.global_position - est.global_position
		e.a = atan2(q.x, q.z) + 0.28
		e.l = 3.0
		d.j.cuerpo.rotation.y = e.a + PI
	var poses := [["Natural", "Quieto"], ["Saludar", "Saludar"], ["Con pena", "Timido"], ["Leyendo", "Leer"]]
	var capa := Control.new()
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.raiz.add_child(capa)
	capa.gui_input.connect(func(ev):
		if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			e.a -= ev.relative.x * 0.006
			e.alt = clampf(e.alt + ev.relative.y * 0.004, 0.5, 2.6)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			e.l = clampf(e.l + (0.25 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.25), 1.2, 6.0))
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 10)
	capa.add_child(barra)
	var r := [0]
	for i in poses.size():
		barra.add_child(ui.boton(poses[i][0], func():
			e.pose = i
			d.j.persona.tocar(poses[i][1], 0.25), 17))
	barra.add_child(ui.boton("Acercar", func(): e.l = maxf(1.2, e.l - 0.4), 17))
	barra.add_child(ui.boton("Alejar", func(): e.l = minf(6.0, e.l + 0.4), 17))
	barra.add_child(ui.boton("Darte la vuelta", func(): d.j.cuerpo.rotation.y += PI / 4, 17))
	barra.add_child(ui.boton("Tomar la foto", func(): r[0] = 1, 21))
	barra.add_child(ui.boton("Dejarlo", func(): r[0] = 2, 17))
	var t := ui.etiqueta(titulo + "   ·   arrastra para mover la cámara", 18)
	t.position = Vector2(50, 26)
	capa.add_child(t)
	await get_tree().process_frame
	barra.reset_size()
	barra.position = Vector2((ui.raiz.size.x - barra.size.x) * 0.5, ui.raiz.size.y - 74)
	d.j.persona.mirar_a = null
	var n := 0
	while r[0] == 0:
		var q := d.j.global_position + Vector3(0, 1.28, 0)
		var c := d.j.global_position + Vector3(sin(e.a) * e.l, e.alt, cos(e.a) * e.l)
		d.cine.look_at_from_position(c, q)
		d.cine.fov = 38
		d.cine.current = true
		await get_tree().process_frame
		n += 1
		if s.auto and n > 8:
			await s._foto("modo_foto")
			r[0] = 1
	capa.visible = false
	if r[0] == 1:
		await RenderingServer.frame_post_draw
		if DisplayServer.get_name() != "headless" and not get_viewport().disable_3d:
			MiCuarto.guardar_foto(nombre, get_viewport().get_texture().get_image())
		else:
			MiCuarto.dar("f:" + nombre)
		d.son.toca("toque", -4, 1.6)
		var f := ColorRect.new()
		f.color = Color(1, 1, 1, 0.9)
		f.set_anchors_preset(Control.PRESET_FULL_RECT)
		ui.raiz.add_child(f)
		var w := create_tween()
		w.tween_property(f, "color:a", 0.0, 0.5)
		w.tween_callback(f.queue_free)
		if not nombre.begins_with("libre"):
			Registro.mensaje(v, int(v.dia), "Mamá" if str(v.get("historia", "")) != "medicina" else "Papá", "Ya la puse de fondo. Se la enseñé a la señora de la tienda. Ni la conozco.")
		ui.nota("La mandaste a tu casa. También la puedes colgar en tu cuarto." if not nombre.begins_with("libre") else "Quedó en tu teléfono. También la puedes colgar en tu cuarto.")
	capa.queue_free()
	d.j.persona.tocar("Quieto", 0.2)
	ui.hud(true)
	ui.ocupado = false
	return r[0] == 1

func _e_pset() -> bool:
	await _dentro("biblioteca", "pset", [["ravi", 1], ["lucia", 0], ["jiwoo", 2]])
	_sienta(5)
	await ui.fundido(0.0, 0.7)
	await _guion("c1_pset")
	ui.cerrar_dialogo()
	var r := await JuegosCap.escalones(s)
	r = clampf(r + _p("pset") * 0.06, 0.0, 1.0)
	nota_de(r)
	ui.ocupado = true
	await _guion("c1_pset_bien" if r >= 0.6 else "c1_pset_mal")
	_fin_platica()
	for id in ["ravi", "lucia", "jiwoo"]:
		Social.cambia(v, int(v.dia), id, 6.0)
	for c in Academico.actuales(v, "otono"):
		v.cursos[c].dominio = minf(100.0, float(v.cursos[c].dominio) + 1.5)
	await _fuera("widener", 2)
	return true

func _e_walter() -> bool:
	await d.platica("c1_walter", "walter")
	return true

func _e_fiesta() -> bool:
	await _dentro("fiesta", "fiesta", [["theo", "centro"], ["zara", "sofa"], ["eleanor", "ventana"], ["daniel", "frente"]], "musica_fiesta")
	d.son.ambientes({"murmullo": -14.0})
	var gs := _multitud([Vector3(-1.6, 0, -0.6), Vector3(1.9, 0, -0.9), Vector3(-0.4, 0, 1.9), Vector3(1.2, 0, 2.3), Vector3(2.6, 0, 0.3), Vector3(-2.2, 0, -2.2), Vector3(4.3, 0, -1.8), Vector3(-1.9, 0, 0.9), Vector3(0.6, 0, -1.9), Vector3(3.2, 0, 2.6)], true)
	await ui.fundido(0.0, 0.7)
	await _guion("c1_fiesta")
	d.libre(true)
	var u := {}
	for x in ["zara", "eleanor", "daniel"]:
		u[x] = d.uso(d.actores[x], 1.9, "Hablar con " + String(Interfaz.APODOS[x]).split(" ")[0])
	u.sale = d.uso(d.marca("sale"), 1.4, "Irte a dormir")
	u.mesa = d.uso(d.sala.nodo.position + Vector3(3.3, 0, 2.5), 1.5, "Servirte algo")
	var hablo := {}
	while true:
		if s.auto:
			var sig := ""
			for q in ["zara", "daniel", "eleanor", "sale"]:
				if sig == "" and not hablo.has(q):
					sig = q
			d._usado.emit.call_deferred(u[sig])
		var x = await d._usado
		if x == u.sale:
			if s.auto or await s.pregunta("¿Ya te vas?", "La fiesta apenas empieza." if hablo.size() < 2 else "Ya hablaste con casi todos.", ["Quedarme otro rato", "Irme a dormir"]) == 1:
				break
			d.libre(true)
			continue
		if x == u.mesa:
			d.j.persona.tocar("Tomar", 0.2)
			ui.nota(["Es ponche. Sabe a rojo.", "Papas. Alguien contó las papas.", "Agua mineral. Theo decía la verdad."][s.rng.randi() % 3])
			Cuerpo.cambia(v, "energia", 3)
			continue
		for q in u.keys():
			if u[q] == x and q in ["zara", "eleanor", "daniel"]:
				hablo[q] = 1
				d.usos.erase(x)
				await d.platica("c1_f_" + q, q)
				Social.cambia(v, int(v.dia), q, 5.0)
				if q == "daniel" and _p("baila") > 0:
					var r := await _bailan(gs)
					nota_de(r)
					await d.platica("c1_f_baile_bien" if r > 0.5 else "c1_f_baile_mal", "daniel")
	d.libre(false)
	await _guion("c1_rumor")
	_fin_platica()
	if not hablo.has("eleanor"):
		d.poner("eleanor", d.marca("sale") + Vector3(-1.0, 0, -0.5), 0.4, "Quieto")
		await d.platica("c1_f_eleanor", "eleanor")
	contacto("zara")
	Cuerpo.cambia(v, "estres", -10.0)
	await _fuera("dormitorio", 2)
	return true

func _bailan(gs: Array) -> float:
	d.libre(false)
	ui.ocupado = true
	d.j.persona.mirar_a = null
	# tu y Daniel al frente, entre los tres carriles; todos los demas bailan atras
	var c: Vector3 = d.sala.nodo.position + Vector3(-2.75, 1.52, 2.75)
	var va := Vector3(0.77, 0, -0.64).normalized()
	var der := va.cross(Vector3.UP)
	d.cine.look_at_from_position(c, c + va * 3.0 + Vector3(0, -0.40, 0))
	d.cine.fov = 40
	d.cine.current = true
	var piso: float = d.j.global_position.y
	var antes := [d.j.global_position, d.j.cuerpo.rotation.y]
	d.j.fijo = true
	d.j.global_position = Vector3(c.x, piso, c.z) + va * 3.05 - der * 0.80
	d.j.cuerpo.rotation.y = d.mirar_hacia(d.j.global_position, c)
	d.j.persona.tocar("Quieto", 0.0)
	var da: Persona = d.actores.daniel
	da.mirar_a = null
	da.global_position = Vector3(c.x, da.global_position.y, c.z) + va * 3.15 + der * 0.84
	da.rotation.y = d.mirar_hacia(da.global_position, c) + 0.25
	var atras := gs.filter(func(p): return is_instance_valid(p)) + [d.actores.zara, d.actores.theo]
	for k in atras.size():
		var fila := k % 2
		var q: Vector3 = Vector3(c.x, 0, c.z) + va * (4.35 + fila * 0.95) + der * ((k / 2) - (atras.size() / 2 - 1) * 0.5) * (1.15 + fila * 0.2) + der * (0.4 if fila == 1 else 0.0)
		atras[k].global_position = Vector3(q.x, atras[k].global_position.y, q.z)
		atras[k].rotation.y = d.mirar_hacia(q, c) - (k % 3 - 1) * 0.5
	_a_bailar([d.j.persona, da] + atras, 1.0)
	d.retrato.sujeto = d.j.global_position + Vector3(0, 1.6, 0)
	var r := await JuegosCap.bailar(s)
	for p in [d.j.persona, da]:
		p.porte.ritmo = 0.0
		p.gesto = ""
	for p in atras:
		if is_instance_valid(p) and p.porte:
			p.porte.ritmo = 0.55
	d.j.global_position = antes[0]
	d.j.cuerpo.rotation.y = antes[1]
	d.j.fijo = false
	var v2: Vector3 = d.marca("frente")
	da.global_position = v2
	da.rotation.y = d.sala.marcas.frente[1]
	d.j.cam.current = true
	ui.ocupado = false
	return r

## Todos al compas de la cancion que suena, cada quien con su modo
func _a_bailar(gs: Array, fuerza: float) -> void:
	Porte.compas = 112.0
	var paso := 60.0 / 112.0
	Porte.cero = Persona.ahora() - (fposmod(d.son._mus.get_playback_position(), paso) if d.son._mus.playing else 0.0)
	for i in gs.size():
		var p: Persona = gs[i]
		if not is_instance_valid(p) or p.porte == null:
			continue
		p.tocar("Quieto", 0.3)
		p.porte.pose = ""
		p.porte.estilo = [0, 1, 2, 0, 3, 1, 2][i % 7]
		p.porte.ritmo = fuerza * (1.0 if i < 2 else 0.72 + 0.28 * Vida.azar(i, 5))
		p.gesto = "sonrisa"

## Presta gente de la que camina afuera y la para adentro, en puntos de la sala
func _multitud(puntos: Array, baila := false, an := "") -> Array:
	var r := []
	var l: Array = d.gente.lista
	for i in mini(puntos.size(), l.size()):
		var e: Dictionary = l[(i * 3 + 1) % l.size()]
		var p: Persona = e.p
		if s.campus._prestados.any(func(x): return x[0] == e):
			continue
		s.campus._prestados.append([e, p.position, p.rotation.y])
		p.reparent(d.sala.nodo, false)
		p.position = puntos[i] + Vector3(0, 0.05, 0)
		p.rotation.y = atan2(puntos[i].x - 0.4, puntos[i].z - 0.2) if an == "" else 0.0
		p.visible = true
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p.tocar(an if an != "" else ("Hablar" if i % 3 == 0 else "Quieto"), 0.0)
		p.anim.seek(i * 0.7)
		r.append(p)
	if baila:
		_a_bailar(r.slice(0, 6), 0.75)
	return r

func _mientras(n: Node) -> Dictionary:
	var b := {"si": true}
	n.tree_exiting.connect(func(): b.si = false)
	return b

# ------------------------------------------------------------------ capitulo 2

const MESAS := [["eleanor", "consultoria", "Consultoría"], ["rosario", "servicio", "La Casa de la Tarde"], ["zara", "radio", "La radio"], ["jiwoo", "remo", "Remo"], ["nour", "crimson", "El periódico"], ["daniel", "teatro", "Teatro"], ["theo", "cohetes", "Cohetes"], ["camila", "comida", "Once países"]]

func _e_feria() -> bool:
	if not h.has("mesas"):
		h.mesas = {}
	_feria = {"vistas": h.mesas, "usos": {}, "nodo": null}
	_pon_feria()
	d.son.ambientes({"aves_viento": -20.0, "murmullo": -14.0})
	ui.titular("La feria", "Más de cuatrocientas organizaciones. Dos te importan y todavía no lo sabes.", 2.2)
	while _feria.vistas.size() < 4 or not _feria.vistas.has("consultoria") or not _feria.vistas.has("servicio"):
		_corriendo = false
		d.libre(true)
		var f: Array = MESAS.filter(func(m): return not _feria.vistas.has(m[1]))
		var x = ["consultoria", "servicio"].filter(func(q): return not _feria.vistas.has(q))
		ui.objetivo("Visita mesas: %d de 4" % mini(4, _feria.vistas.size()) + ("" if x.is_empty() else ", y no te saltes %s" % {"consultoria": "a la chava de la mesa sin dulces", "servicio": "la mesa que cojea"}[x[0]]), null)
		if s.auto:
			_mesa.call_deferred(f[0][1])
		await mesa_vista
		_corriendo = true
	ui.objetivo("")
	await d.platica("c2_rechazo")
	return true

signal mesa_vista

func _pon_feria() -> void:
	if _feria.get("nodo") != null and is_instance_valid(_feria.nodo):
		_feria.nodo.queue_free()
	for k in _feria.usos:
		d.usos.erase(_feria.usos[k])
	_feria.usos = {}
	var n := Node3D.new()
	d.add_child(n)
	_feria.nodo = n
	var c := Vector3(64, 0, 9)
	var F = load("res://demo/codigo/escenas/feria.gd")
	for i in MESAS.size():
		var an := i * TAU / 8.0
		var g := atan2(cos(an), sin(an))
		var q := c + Vector3(cos(an) * 8.0, 0, sin(an) * 8.0)
		q.y = maxf(d.m.altura(q.x, q.z), 0.06)
		F._puesto(d, n, i % 5, q, g, MESAS[i][2])
		var fr := Vector3(sin(g), 0, cos(g))
		_suelta_amigo(MESAS[i][0])
		var x := d.poner(MESAS[i][0], q + fr * 0.9, g, "Quieto", _cuerpo(MESAS[i][0]))
		x.mirar_a = null
		if not MESAS[i][0] in ocupa:
			ocupa.append(MESAS[i][0])
		if MESAS[i][1] == "remo":
			# dos remos de verdad, parados a los lados de la mesa
			for lado in [-1.0, 1.0]:
				var re := MeshInstance3D.new()
				re.mesh = BoteOcho._remo()
				n.add_child(re)
				re.rotation = Vector3(PI / 2, g, PI / 2)
				re.rotate(fr, -lado * 0.03)
				re.position = q + Vector3(cos(g), 0, -sin(g)) * lado * 1.70 - fr * 0.80 + Vector3(0, 1.18, 0)
		if not _feria.vistas.has(MESAS[i][1]):
			_feria.usos[MESAS[i][1]] = d.uso(q - fr * 1.35, 2.1, "Mesa: " + MESAS[i][2])
	var rg := RandomNumberGenerator.new()
	rg.seed = 14
	for k in [6, 10, 16][int(Partida.cfg.calidad)]:
		var an: float = (k % 8) * TAU / 8.0 + rg.randf_range(-0.2, 0.2)
		var q := Gente.uno("g%d" % (k * 3 % Gente.CUANTOS + 1), rg)
		n.add_child(q)
		var l := rg.randf_range(3.6, 5.2)
		q.position = c + Vector3(cos(an) * l, 0, sin(an) * l)
		q.position.y = maxf(d.m.altura(q.position.x, q.position.z), 0.06)
		q.rotation.y = atan2(-cos(an), -sin(an)) + rg.randf_range(-0.6, 0.6)
		q.tocar("Hablar" if k % 3 == 0 else "Quieto", 0.0)
		q.anim.seek(rg.randf() * 3.0)

func _mesa(k: String) -> void:
	if _corriendo:
		return
	_corriendo = true
	s.campus._pausa += 1
	d.usos.erase(_feria.usos.get(k))
	_feria.usos.erase(k)
	var quien := ""
	for m in MESAS:
		if m[1] == k:
			quien = m[0]
	await d.platica("c2_m_" + k, quien)
	if Social.g(v, quien).has("rel"):
		Social.cambia(v, int(v.dia), quien, 4.0)
	if k == "remo":
		await _reto_remo()
	elif k == "cohetes":
		await _reto_tornillo()
	_feria.vistas[k] = 1
	if k == "servicio":
		contacto("rosario")
	s.campus._pausa -= 1
	_corriendo = false
	d.libre(true)
	mesa_vista.emit()

func _reto_remo() -> void:
	var r := await JuegosCap.ritmo(s, "Prueba de remo", "Rema con los otros siete: toca cuando las palas entren al agua.", 8, 34.0)
	await s._aviso("Ji-woo", ["\"Hiciste que ocho personas imaginarias se cayeran al agua. Vuelve.\"", "\"Bien. Mañana a las cinco.\" Lo dice en serio.", "\"...¿Ya habías remado?\" Le dices que no. Te da una calcomanía igual."][0 if r < 0.4 else (1 if r < 0.8 else 2)])

func _reto_tornillo() -> void:
	var r := await JuegosCap.apretar(s)
	await s._aviso("Theo", "\"¡Perfecto! Ni flojo ni barrido. ¿Sabes cuánta gente lo barre?\"" if r > 0.6 else "\"Está barrido. No pasa nada. Está barrido desde el año pasado.\"")

func _e_cajas() -> bool:
	await d.platica("c2_camila", "camila")
	if _p("ayuda_camila") < 1:
		return false
	var ps := [Vector3(-30, 0, 24), Vector3(6, 0, 4), Vector3(20, 0, -40), Vector3(-36, 0, -44), Vector3(-72, 0, -18)].map(func(p): return s.campus._libre(p))
	var r := await JuegosCap.carrera(s, ps, 75.0 if Patin.tengo() else 110.0, "Las cajas de Camila")
	nota_de(r)
	d.libre(false)
	await ui.fundido(1.0, 0.4)
	d.j.llevar(lugar("patio") + Vector3(-1.6, 0, 0.8), d.mirar_hacia(lugar("patio") + Vector3(-1.6, 0, 0.8), lugar("patio")))
	if not d.actores.has("camila"):
		d.poner("camila", lugar("patio"), 0.0, "Quieto", _cuerpo("camila"))
	await ui.fundido(0.0, 0.4)
	await d.platica("c2_camila_bien" if r >= 0.99 else "c2_camila_mal", "camila")
	if r >= 0.99:
		MiCuarto.dar("planta_g")
	contacto("camila")
	Cuerpo.comer(v)
	return true

## Una llamada a tu casa: te sientas en una banca y contestas
func _llama(e: String) -> bool:
	d.son.toca("vibra", -8)
	await d.platica(e)
	Cuerpo.cambia(v, "estres", -5.0)
	Datos.pon(v, "flag.familia", 1)
	return true

func _e_c1_llama() -> bool: return await _llama("c1_llama")
func _e_c2_llama() -> bool: return await _llama("c2_llama")
func _e_c3_llama() -> bool: return await _llama("c3_llama")

func _e_registro() -> bool:
	limpiar()
	s.campus.entrar()
	await d.entrar("admisiones", s.campus.hora())
	d.son.ambientes({"sala": -20.0})
	d.poner_en("ines", "recepcion", "Sentado").mirar_a = d.j
	d.j.llevar(d.marca("ante_recepcion"), d.sala.marcas.ante_recepcion[1])
	await ui.fundido(0.0, 0.6)
	await d.platica("c2_registro", "ines")
	await _fuera("oficina", 1)
	return true

func _e_grace() -> bool:
	limpiar()
	s.campus.entrar()
	await d.entrar("admisiones", s.campus.hora())
	d.son.ambientes({"sala": -20.0})
	d.poner_en("grace", "grace", "Sentado").mirar_a = d.j
	d._sentar("visita")
	await ui.fundido(0.0, 0.6)
	await _guion("c2_grace")
	_fin_platica()
	if _p("pregunto_lugar") > 0:
		contacto("grace")
	await _fuera("oficina", 1)
	return _p("pregunto_lugar") > 0

func _e_elige() -> bool:
	await d.platica("c2_elige")
	var i := await _dos_puertas()
	h.club = ["con", "ser"][i]
	Partida.v.club = h.club
	Partida.v["club.pts"] = 0
	Registro.nota(v, int(v.dia), "historia", "Elegiste: " + ["el club de consultoría", "la Casa de la Tarde"][i])
	return true

func _dos_puertas() -> int:
	var vb := s._velo()
	s._texto(vb, "Una prueba, tres semanas", 34)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	var r := [-1]
	var ops := [["Consultoría", Color("22384a"), "Con Eleanor, Zara y Daniel", ["Entrevista de caso, trabajo de campo, evidencia y una presentación final.", "Ganas: contactos que contestan el teléfono y soltura con números.", "Cuesta: horas, sueño, y tal vez algo que no querías dar."]], ["La Casa de la Tarde", Color("7a4326"), "Con Rosario, Mateo y Lucía", ["Dar clases, armar un horario imposible, buscar a alguien y defender la casa.", "Ganas: gente que te va a abrir la puerta siempre.", "Cuesta: cariño. Y no viene con diploma."]]]
	for i in 2:
		var b := Button.new()
		b.custom_minimum_size = Vector2(394, 330)
		b.focus_mode = Control.FOCUS_NONE
		for e in [["normal", 0.0], ["hover", 0.07], ["pressed", 0.02]]:
			b.add_theme_stylebox_override(e[0], Interfaz.caja((ops[i][1] as Color).lightened(e[1]), 14, Interfaz.LATON, 2, 18))
		var c := VBoxContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("separation", 10)
		b.add_child(c)
		c.add_child(ui.etiqueta(ops[i][0], 28))
		c.add_child(ui.etiqueta(ops[i][2], 16, Interfaz.LATON))
		for t in ops[i][3]:
			var l := ui.etiqueta(t, 17, Color("eadfc9"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 350
			c.add_child(l)
		b.pressed.connect(func(): r[0] = i)
		hb.add_child(b)
	s._texto(vb, "La otra no se pierde: los dos caminos llegan a la misma casa.", 16, Interfaz.GRIS)
	if s.auto:
		await get_tree().create_timer(0.4).timeout
		await s._foto("dos_puertas")
		r[0] = 1 if OS.get_environment("HISTORIA") == "ser" else 0
	while r[0] < 0:
		await get_tree().process_frame
	s._cerrar()
	return r[0]

func _e_cafe() -> bool:
	var q := "eleanor" if h.club == "con" else "rosario"
	Partida.v.cafe = 0
	await d.platica("c2_cafe_" + h.club, q)
	nota_de(_p("cafe") / 8.0)
	return true

func _e_practica() -> bool:
	if h.club == "con":
		await d.platica("c2_practica", "zara")
		var r := await JuegosCap.estimar(s, "Pizzas de un viernes", "No hay respuesta exacta. Hay respuestas que se sostienen.", [["Estudiantes en el campus", 1000, 20000, 500, 3000, ""], ["De cada 100, cuántos piden pizza", 1, 60, 1, 40, ""], ["Rebanadas por persona", 1, 5, 1, 1, ""]], func(a): return a[0] * a[1] / 100.0 * a[2] / 8.0, 550.0, "pizzas")
		Partida.v.ensayo = 1
		await s._aviso("Zara", "\"Eso. Primero cuántos son, luego cuántos quieren, luego cuánto. El número da igual. Bueno, casi.\"" if r > 0.55 else "\"Con esas pizzas alimentas %s. Otra vez, pero parte de cuánta gente hay.\"" % ("a medio Boston" if r < 0.3 else "a dos campus"))
	else:
		await d.platica("c2_practica_ser", "lucia")
		Partida.v.ensayo = 1
	Social.cambia(v, int(v.dia), "zara" if h.club == "con" else "lucia", 5.0)
	return true

func _e_entrevista() -> bool:
	if h.club == "con":
		return await _entrevista_con()
	return await _entrevista_ser()

func _entrevista_con() -> bool:
	await _dentro("salon", "entrevista_con", [["eleanor", 5], ["daniel", 3]])
	d.sala.pantalla.text = "Está lleno\ny pierde dinero."
	_sienta(4)
	await ui.fundido(0.0, 0.7)
	var t := traje()
	Partida.v.ent = 0
	await _guion("c2_ent_con")
	if t > 0.75:
		await _di("eleanor", "Te vestiste para esto. Se nota y no estorba.")
		Partida.v.ent = 1
	elif t < 0.3:
		await _di("eleanor", "Sudadera. Valiente, o no leíste el correo.")
	ui.cerrar_dialogo()
	var r := await JuegosCap.estimar(s, "¿Cuántos cafés vende al día?", "Cuarenta sillas. Abre doce horas. Dicen que siempre está lleno.", [["Sillas ocupadas", 5, 40, 1, 40, ""], ["Horas que se queda cada persona", 1, 5, 1, 1, "h"], ["Cafés por persona", 1, 4, 1, 3, ""]], func(a): return a[0] * 12.0 / a[1] * a[2], 170.0, "cafés al día")
	ui.ocupado = true
	await _di("eleanor", "Dentro de lo que cree el dueño antes de contar. Bien." if r > 0.6 else "Con esos cafés compra el edificio. ¿Cuánto se queda la gente? Fíjate en las laptops.")
	await _guion("c2_ent_con_2")
	var total := r * 0.4 + _p("ent") / 7.0 * 0.45 + _p("cafe") / 8.0 * 0.15 + (0.08 if _p("ensayo") > 0 else 0.0)
	nota_de(total)
	await _guion("c2_ent_con_bien" if total > 0.55 else "c2_ent_con_mal")
	_fin_platica()
	contacto("eleanor")
	await _fuera("sever", 1)
	return true

func _entrevista_ser() -> bool:
	await _dentro("centro", "entrevista_ser", [["rosario", "cocina"], ["mateo", 4]])
	d.sala.pelota.visible = false
	_multitud_sentada([0, 2, 9, 11, 13], 0.4)
	_sienta(6)
	await ui.fundido(0.0, 0.7)
	await _guion("c2_ent_ser")
	if traje() > 0.8:
		await _di("mateo", "¿Vienes de una boda?")
	ui.cerrar_dialogo()
	var r := await JuegosCap.explicar(s, 0)
	Partida.v.mateo = _p("mateo") + (2 if r > 0.6 else 0)
	ui.ocupado = true
	await _guion("c2_ent_ser_bien" if r > 0.45 else "c2_ent_ser_mal")
	nota_de(r * 0.6 + clampf(_p("mateo") / 6.0, 0.0, 0.4))
	_fin_platica()
	contacto("mateo")
	await _fuera("sever", 1)
	return true

func _multitud_sentada(ks: Array, habla := 0.4) -> void:
	var l: Array = d.gente.lista
	for i in ks.size():
		var e: Dictionary = l[(i * 5 + 2) % l.size()]
		var p: Persona = e.p
		s.campus._prestados.append([e, p.position, p.rotation.y])
		p.reparent(d.sala.nodo, false)
		var t: Array = d.sala.asientos[ks[i]]
		var q := d.al_asiento(d.sala.nodo.position + t[0], t[1])
		p.position = q[0] - d.sala.nodo.position
		p.rotation.y = q[1]
		p.visible = true
		p.process_mode = Node.PROCESS_MODE_INHERIT
		p.tocar("SentadoHablar" if i * 0.3 - int(i * 0.3) < habla else "Sentado", 0.0)
		p.anim.seek(i * 0.9)

# ------------------------------------------------------------------ capitulo 3, consultoria

func _e_con_rosario() -> bool:
	await d.platica("c3a_rosario", "rosario")
	return true

func _e_con_lucia() -> bool:
	await d.platica("c3a_lucia", "lucia")
	return true

func _e_con_ines() -> bool:
	limpiar()
	s.campus.entrar()
	await d.entrar("admisiones", s.campus.hora())
	d.son.ambientes({"sala": -20.0})
	d.poner_en("ines", "recepcion", "Sentado").mirar_a = d.j
	d.j.llevar(d.marca("ante_recepcion"), d.sala.marcas.ante_recepcion[1])
	await ui.fundido(0.0, 0.6)
	await d.platica("c3a_ines", "ines")
	await _fuera("oficina", 1)
	return true

## Cuentas a los que bajan de la camioneta. El papel dice "nueve".
func _e_con_conteo() -> bool:
	d.libre(false)
	ui.ocupado = true
	var c := lugar("plaza2")
	d.cine.look_at_from_position(c + Vector3(0, 2.6, 9.5), c + Vector3(0, 0.9, 0))
	d.cine.fov = 46
	d.cine.current = true
	d.j.visible = false
	var real := 17
	var pone := func(k: Control) -> void:
		k.dura = 25.0
		for i in real:
			var p := Gente.uno("g%d" % (i % Gente.CUANTOS + 1), s.rng)
			k.tree_exiting.connect(p.queue_free)
			d.add_child(p)
			var z := lerpf(-2.6, 2.6, Vida.azar(i, 3))
			var der := i % 4 != 3
			var a := c + Vector3(-11 if der else 11, 0, z)
			var b := c + Vector3(11 if der else -11, 0, z)
			a.y = maxf(d.m.altura(a.x, a.z), 0.06)
			b.y = maxf(d.m.altura(b.x, b.z), 0.06)
			p.position = a
			p.rotation.y = d.mirar_hacia(a, b)
			p.tocar("Caminar", 0.0, 1.1)
			var w := p.create_tween()
			w.tween_interval(0.4 + i * 0.86 + Vida.azar(i, 8) * 0.5)
			w.tween_property(p, "position", b, 8.6)
	var r := await JuegosCap.contar(s, "Cuenta tú", "Es lunes y hay camioneta. Cuenta a todos los que cruzan, vayan hacia donde vayan.", [9, 13, 17, 21], real, pone)
	d.j.visible = true
	Partida.v["pista.conteo"] = 1
	Partida.v["club.pts"] = _p("club.pts") + (2 if r >= 1.0 else 1)
	nota_de(r)
	await s._aviso("El papel dice nueve", ("Fueron %d. " % real) + ("Los contaste bien. " if r >= 1.0 else "") + "El papel dice nueve \"en promedio\". Promedio de cinco días. Hay dos días en los que no llega nadie.")
	return true

func _e_con_reporte() -> bool:
	await _dentro("biblioteca", "con_reporte", [])
	_sienta(5)
	d.j.persona.tocar("Leer", 0.0)
	await ui.fundido(0.0, 0.7)
	await _guion("c3a_reporte")
	_fin_platica()
	await _fuera("ciencias", 1)
	return true

const EVIDENCIA := [["Lunes, miércoles y viernes llegan 17. Martes y jueves, 4.", 1, ""], ["Solo hay camioneta lunes, miércoles y viernes.", 1, ""], ["Dos días más de camioneta cuestan $600 al mes.", 1, ""], ["La asistencia promedio es 43%.", 0, "es cierto y esconde justo lo que pasa"], ["El edificio es de 1961.", 0, "nadie decide nada con eso"], ["La Casa tiene 64 inscritos.", 0, "da contexto, no explica"], ["A los voluntarios les gusta ir.", 0, "se agradece, pero no se firma con eso"], ["Otra casa del barrio cerró en 2019.", 0, "asusta más de lo que explica"], ["Rosario trabaja sesenta horas a la semana.", 0, "conmueve, pero no dice qué hacer"]]

func _e_con_tablero() -> bool:
	await _dentro("salon", "con_tablero", [["zara", 5], ["daniel", 3]])
	d.sala.pantalla.text = "¿Por qué no vienen?"
	_sienta(4)
	await ui.fundido(0.0, 0.7)
	await _guion("c3b_equipo")
	ui.cerrar_dialogo()
	var x := await JuegosCap.tablero(s, "Nueve datos, una hoja", "Escoge tres: qué pasa, por qué, y cuánto cuesta arreglarlo.", EVIDENCIA, 3)
	Partida.v.hoja = x.r
	nota_de(x.r)
	if not x.por.is_empty():
		await s._aviso("Lo que te dicen", "\n\n".join(x.por))
	ui.ocupado = true
	await _guion("c3b_equipo_bien" if x.r > 0.6 else "c3b_equipo_mal")
	_fin_platica()
	await _fuera("widener", 2)
	return true

func _e_con_zara() -> bool:
	await d.platica("c3b_zara", "zara")
	if _p("zara_ayuda") > 0:
		Cuerpo.cambia(v, "energia", -14.0)
		Social.cambia(v, int(v.dia), "zara", 12.0)
	return true

func _e_con_eleanor() -> bool:
	await _dentro("salon", "con_eleanor", [["eleanor", "mesa"]])
	d.sala.pantalla.text = "L 17   M 4   M 17   J 4   V 17"
	d.j.llevar(d.marca("centro") + Vector3(1.4, 0, 1.6), -PI / 2)
	await ui.fundido(0.0, 0.7)
	await d.platica("c3c_eleanor", "eleanor")
	if str(Partida.v.get("dato", "")) == "callado":
		d.sala.pantalla.text = "Asistencia: 43%"
		await get_tree().create_timer(1.2).timeout
	await _fuera("sever", 1)
	return true

func _e_theo_abuelo() -> bool:
	await d.platica("c3c_theo", "theo")
	Social.cambia(v, int(v.dia), "theo", 6.0)
	return true

# ------------------------------------------------------------------ capitulo 3, la Casa

func _e_ser_1() -> bool:
	await _dentro("centro", "ser_1", [["rosario", "pizarron"], ["mateo", 12]])
	_multitud_sentada([1, 3, 7, 8, 10], 0.6)
	await ui.fundido(0.0, 0.7)
	await _guion("c3_abre_ser")
	ui.cerrar_dialogo()
	d.libre(true)
	var u := d.uso(d.actores.mateo, 2.0, "Sentarte con Mateo")
	ui.objetivo("Mateo ya preguntó si venías", d.actores.mateo)
	if s.auto:
		d._usado.emit.call_deferred(u)
	while await d._usado != u:
		pass
	d.usos.erase(u)
	ui.objetivo("")
	_sienta(14)
	await _guion("c3s_1")
	ui.cerrar_dialogo()
	var r := await JuegosCap.explicar(s, 1)
	nota_de(r)
	Partida.v.mateo = _p("mateo") + (2 if r > 0.6 else 0)
	await s._aviso("Mateo", "\"Okay. Okay, ya.\" Lo hace otra vez, sin ti, nada más para ver si era cierto. Era cierto." if r > 0.6 else "\"Creo que ya\", dice. No ya. Pero no se fue.")
	Datos.suma(v, "hab.social", 0.1, 0.0, 10.0)
	await _fuera("sever", 2)
	return true

func _e_ser_kai() -> bool:
	await d.platica("c3s_kai", "kai")
	contacto("kai")
	return true

func _e_ser_hoja() -> bool:
	await _dentro("centro", "ser_hoja", [["rosario", "pizarron"]])
	d.j.llevar(d.marca("pizarron") + Vector3(1.6, 0, 1.0), 0.3)
	await ui.fundido(0.0, 0.7)
	await d.platica("c3a_julian_ser", "rosario")
	await _fuera("sever", 1)
	return true

func _e_ser_horario() -> bool:
	await _dentro("centro", "ser_horario", [["rosario", 4]])
	_sienta(6)
	await ui.fundido(0.0, 0.7)
	await _guion("c3s_horario")
	ui.cerrar_dialogo()
	var r := await JuegosCap.horario(s, ["Lucía", "Don Beto", "Priya", "Marcus", "Ana", "Tú"], [[1, 1, 0, 1, 0], [1, 0, 1, 0, 1], [0, 1, 0, 1, 1], [1, 0, 1, 0, 0], [0, 1, 1, 0, 1], [1, 1, 1, 1, 1]].map(func(f): return f.map(func(x): return x > 0)), [false, true, false, true, false, false], ["Lun", "Mar", "Mié", "Jue", "Vie"], [true, false, true, false, true], [2, 2, 2, 1, 1, 2])
	nota_de(r)
	Partida.v["club.pts"] = _p("club.pts") + (3 if r >= 0.99 else 1)
	ui.ocupado = true
	await _guion("c3s_horario_bien" if r >= 0.99 else "c3s_horario_mal")
	_fin_platica()
	await _fuera("sever", 1)
	return true

func _e_ser_falta() -> bool:
	await _dentro("centro", "ser_falta", [["rosario", "cocina"]])
	d.sala.pizarra.text = "Hoy no hay camioneta"
	d.sala.pelota.visible = false
	d.j.llevar(d.marca("cocina") + Vector3(-1.7, 0, 0.6), -PI / 2 + 0.3)
	await ui.fundido(0.0, 0.7)
	await d.platica("c3s_falta", "rosario")
	await _fuera("sever", 1)
	return true

func _e_ser_jiwoo() -> bool:
	await d.platica("c3s_f_jiwoo", "jiwoo")
	return true

func _e_ser_walter() -> bool:
	await d.platica("c3s_f_walter", "walter")
	if s.campus.hora() < 20.0:
		await s.campus.pasar(20 - int(s.campus.hora()), "agenda", true)
	return true

func _e_ser_mateo() -> bool:
	await d.platica("c3s_f_mateo", "mateo")
	nota_de(clampf(_p("mateo") / 9.0, 0.0, 1.0))
	return true

func _e_ser_tutor2() -> bool:
	await d.platica("c3s_tutor2", "mateo")
	nota_de(clampf(_p("aprende") / 6.0, 0.0, 1.0))
	return true

# ------------------------------------------------------------------ el final del capitulo 3

func _e_final() -> bool:
	if h.club == "con":
		await _final_con()
	else:
		await _final_ser()
	return true

func _final_con() -> void:
	await _dentro("salon", "final_con", [["whitcomb", 5], ["rosario", 3], ["eleanor", 4], ["zara", 2], ["daniel", 1]])
	d.sala.pantalla.text = "La Casa de la Tarde"
	d.j.llevar(d.marca("frente"), d.sala.marcas.frente[1])
	await ui.fundido(0.0, 0.8)
	await _guion("c3d_pres")
	var dicho := str(Partida.v.get("dato", "")) == "dicho"
	var ab := {"whitcomb": 0.0, "rosario": 0.0, "eleanor": 0.0}
	var ventaja := _p("hoja") * 0.5 + traje() * 0.3 + clampf(_p("club.pts") / 10.0, 0.0, 0.5) + (0.3 if _p("pista.abuelo") > 0 else 0.0) - 0.4
	var ro := [
		["whitcomb", "¿Entonces? ¿Pago o no pago?", [["Pague dos días más de camioneta. Le digo por qué.", {"whitcomb": 0.22, "rosario": 0.12}, "Dígame por qué."], ["Primero le cuento cómo hicimos el estudio.", {"whitcomb": -0.12}, "Dije que por el final."], ["Es una organización con mucho potencial.", {"whitcomb": -0.2, "eleanor": 0.05}, "Potencial. Qué palabra tan cara."]]],
		["whitcomb", "Veo aquí un cuarenta y tres por ciento. Menos de la mitad.", [["Ese número junta días con camioneta y días sin ella.", {"whitcomb": 0.2, "rosario": 0.18}, "Sepárelos, pues."], ["Sí. Es bajo, pero es normal en el sector.", {"whitcomb": -0.1, "rosario": -0.2}, "¿Normal para quién?"], ["Cuarenta y tres por ciento es correcto.", {"eleanor": 0.12, "rosario": -0.12}, "Ya sé que es correcto. Le pregunté qué significa."]]]]
	if dicho:
		ro.append(["whitcomb", "Hace un año otro equipo me dijo que cerrara la sede norte.", [["Estaba mal hecho. No separó los días. Fue de este club.", {"whitcomb": 0.28, "rosario": 0.2, "eleanor": 0.05}, "Hace mucho que nadie me dice eso con esa cara."], ["Usó los mismos datos y nadie le preguntó a Rosario.", {"whitcomb": 0.18, "rosario": 0.26}, "Y usted sí le preguntó."], ["No me corresponde opinar de ese reporte.", {"whitcomb": -0.2, "eleanor": -0.1}, "Entonces, ¿a quién?"]]])
	else:
		ro.append(["whitcomb", "Hace un año otro equipo me dijo que cerrara la sede norte. ¿Hicieron bien?", [["Los números de entonces decían eso.", {"whitcomb": 0.02, "eleanor": 0.2, "rosario": -0.3}, "Los números no dicen. Uno les hace decir."], ["No lo revisamos a fondo.", {"whitcomb": -0.1, "rosario": -0.1}, "Mm."], ["No. Faltó separar los días. Quité esa lámina anoche.", {"whitcomb": 0.3, "rosario": 0.35, "eleanor": -0.25, "_arrepiente": 0.0}, "Póngala."]]])
	ro.append(["rosario", "¿Y si dentro de un año me vuelven a medir?", [["Mídanos por los días en que se puede llegar.", {"rosario": 0.2, "whitcomb": 0.1}, "Eso sí lo firmo yo."], ["Con la camioneta los números suben solos.", {"rosario": 0.05, "whitcomb": 0.08}, "Solos no, <mijo|mija>. Pero suben."], ["Habría que contratar otro estudio.", {"rosario": -0.2, "eleanor": 0.05}, "Claro. Otro."]]])
	var x := await JuegosCap.presentar(s, [["whitcomb", "Whitcomb", "que se lo digan claro"], ["rosario", "Rosario", "que no la usen"], ["eleanor", "Eleanor", "que no la dejen mal"]], ro, ventaja)
	if x.get("arrepiente", false):
		Partida.v.dato = "dicho"
		dicho = true
	nota_de(x.r)
	Partida.v.final = x.r
	if not dicho:
		h.casa = "cierra"
		await _guion("c3d_fin_callado")
	elif x.r > 0.55:
		h.casa = "sigue"
		await _guion("c3d_fin_dicho")
		contacto("whitcomb")
	else:
		h.casa = "medio"
		await _guion("c3d_fin_tibio")
	_fin_platica()
	Datos.suma(v, "social.rep", 4.0)
	await _fuera("sever", 2)

func _final_ser() -> void:
	await _dentro("centro", "final_ser", [["rosario", "cocina"], ["whitcomb", 4], ["eleanor", 7], ["zara", 3], ["mateo", 15]])
	_multitud_sentada([0, 8, 11, 12, 1, 14], 0.3)
	d.sala.pizarra.text = "Bienvenidos. Hay sopa."
	d.j.llevar(d.marca("frente"), d.sala.marcas.frente[1])
	await ui.fundido(0.0, 0.8)
	await _guion("c3s_noche")
	var m := _p("mateo_habla") > 0
	var ventaja := clampf(_p("mateo") / 10.0, 0.0, 0.8) + clampf(_p("club.pts") / 10.0, 0.0, 0.5) + (0.3 if _p("pista.abuelo") > 0 else 0.0) - 0.4
	var ro := [
		["whitcomb", "Me dicen que viene menos de la mitad. ¿Por qué pagaría por sillas vacías?", [["Venga un lunes. Luego venga un martes.", {"whitcomb": 0.25, "gente": 0.12}, "¿Qué pasa los martes?"], ["Porque los que vienen lo necesitan mucho.", {"gente": 0.15, "whitcomb": 0.02}, "Todos necesitan mucho. Yo tengo una chequera."], ["Las sillas no están vacías ahora.", {"gente": 0.1, "whitcomb": -0.05}, "Ahora hay sopa."]]],
		["whitcomb", "¿Qué pasa los martes?", [["No hay camioneta. Son cincuenta minutos caminando, de noche.", {"whitcomb": 0.28, "gente": 0.15, "eleanor": 0.2}, "¿Quién camina eso?"] if not m else ["Que se lo diga quien los camina. Mateo.", {"whitcomb": 0.34, "gente": 0.3, "eleanor": 0.25}, "A ver, muchacho."], ["Falta personal los martes.", {"whitcomb": 0.02}, "Eso no es lo que le pregunté a la señora."], ["Hay menos interés entre semana.", {"whitcomb": -0.2, "gente": -0.25}, "Entonces cerramos entre semana."]]],
		["eleanor", "En nuestros datos la asistencia es de cuarenta y tres por ciento.", [["Es verdad. Y si separas los días, es otra cosa.", {"eleanor": 0.3, "whitcomb": 0.18}, "Diecisiete, cuatro, diecisiete, cuatro. ...Sí. Es otra cosa."], ["Tus datos cerraron la sede norte.", {"gente": 0.2, "eleanor": -0.05, "whitcomb": 0.1}, "Ya lo sé. Créeme que ya lo sé."], ["Los datos no saben nada de esto.", {"gente": 0.12, "whitcomb": -0.14, "eleanor": -0.12}, "Los datos no. Pero quien los hizo debería."]]],
		["whitcomb", "¿Qué necesita? Una cosa. No me diga tres.", [["Dos días más de camioneta. Seiscientos al mes.", {"whitcomb": 0.26, "gente": 0.1}, "Eso es una respuesta."], ["Que no cierre.", {"gente": 0.2, "whitcomb": 0.03}, "Eso es un deseo."], ["Camioneta, calefacción y computadoras.", {"whitcomb": -0.12, "gente": 0.05}, "Le dije una."]]]]
	var x := await JuegosCap.presentar(s, [["whitcomb", "Whitcomb", "una cosa, clara"], ["gente", "La Casa", "que no hablen por ella"], ["eleanor", "Eleanor", "que alguien lo diga"]], ro, ventaja)
	nota_de(x.r)
	Partida.v.final = x.r
	if x.r > 0.58:
		h.casa = "sigue"
		await _guion("c3s_fin_dicho")
		contacto("whitcomb")
		contacto("eleanor")
	elif x.r > 0.38:
		h.casa = "medio"
		await _guion("c3s_fin_tibio")
	else:
		h.casa = "cierra"
		await _guion("c3s_fin_mal")
	_fin_platica()
	Datos.suma(v, "social.rep", 4.0)
	Datos.suma(v, "social.red", 3.0)
	await _fuera("sever", 2)

# ------------------------------------------------------------------ capitulo 4: el rio

func _e_c4_regata() -> bool:
	await d.platica("c4_jiwoo", "jiwoo")
	d.son.ambientes({"agua": -12.0, "murmullo": -20.0})
	var r := await JuegosAno.intenta(s, func(ay): return await JuegosAno.regata(s, ay))
	nota_de(r)
	Partida.v.regata_r = r
	d.son.ambientes({"aves_viento": -20.0})
	d.son.toca("aplauso", -10)
	if not d.actores.has("theo"):
		_suelta_amigo("theo")
		d.poner("theo", s.campus._libre(lugar("patio") + Vector3(1.4, 0, 0.6)), 0.0, "Quieto")
		ocupa.append("theo")
	await d.platica("c4_regata_bien" if r >= 0.55 else "c4_regata_mal", "jiwoo")
	Social.cambia(v, int(v.dia), "jiwoo", 6.0)
	return true

func _e_c4_orilla() -> bool:
	await d.platica("c4_orilla", "zara")
	return true

func _e_c4_foto() -> bool:
	return await modo_foto("otono", "Una foto del otoño")

func _e_c4_frio() -> bool:
	await _dentro("centro", "c4_frio", [["rosario", "cocina"], ["mateo", 4]])
	_multitud_sentada([0, 8, 11, 12, 14], 0.4)
	d.j.llevar(d.marca("frente"), d.sala.marcas.frente[1])
	await ui.fundido(0.0, 0.7)
	await _guion("c4_frio")
	ui.cerrar_dialogo()
	var r := await JuegosAno.intenta(s, func(ay): return await JuegosAno.abrigos(s, ay))
	nota_de(r)
	Partida.v.abrigos_bien = int(r >= 0.6)
	ui.ocupado = true
	await _guion("c4_frio_fin")
	_fin_platica()
	contacto("mateo")
	await _fuera("sever", 1)
	return true

func _e_c4_cuenta() -> bool:
	await d.platica("c4_cuenta")
	match str(Partida.v.get("cuenta", "")):
		"cargo": Economia.mover(v, int(v.dia), -240.0, "cargo de la escuela")
		"boleto": Economia.mover(v, int(v.dia), -210.0, "boleto a casa")
		"turnos":
			Cuerpo.cambia(v, "energia", -25.0)
			Cuerpo.cambia(v, "estres", 14.0)
	return true

func _e_c4_adrian() -> bool:
	await d.platica("c4_adrian", "adrian")
	return true

func _e_c4_cena() -> bool:
	await _dentro("biblioteca", "c4_cena", [["adrian", 1]])
	_multitud_sentada([0, 2, 3], 0.3)
	_sienta(5)
	await ui.fundido(0.0, 0.8)
	await _guion("c4_cena")
	if traje() < 0.35:
		await _di("adrian", "Viniste como eres. O no te avisé bien. Las dos me gustan.")
	ui.cerrar_dialogo()
	var r := await JuegosAno.intenta(s, func(ay): return await JuegosAno.cena(s, ay))
	nota_de(r)
	Partida.v.cena_bien = int(r >= 0.6)
	ui.ocupado = true
	await _guion("c4_cena_2")
	await _guion("c4_oferta")
	_fin_platica()
	match str(Partida.v.get("llave", "")):
		"dinero": Economia.mover(v, int(v.dia), 240.0, "la Llave de Bronce")
		"contacto": contacto("adrian")
	await _fuera("teatro", 2)
	return true

func _e_c4_theo() -> bool:
	await d.platica("c4_theo", "theo")
	var como: String = str(Partida.v.get("theo_como", ""))
	var silla: String = str(Partida.v.get("theo_silla", ""))
	# viene contigo si lo escuchaste y no lo mandaste con su abuelo
	Partida.v.theo_viene = int(silla == "conmigo" or (silla == "libre" and como != "cierra"))
	Social.cambia(v, int(v.dia), "theo", -8.0 if como == "cierra" else 3.0)
	return true

func _e_c4_llama() -> bool: return await _llama("c4_llama")
func _e_c5_llama() -> bool: return await _llama("c5_llama")

func _e_c4_game() -> bool:
	var g := [["daniel", Vector3(38.2, 5.52, -1.2)], ["zara", Vector3(38.2, 5.52, 1.2)]]
	if _p("theo_viene") > 0:
		g.append(["theo", Vector3(37.4, 4.97, 0.9)])
	await _dentro("estadio", "c4_game", g)
	load("res://demo/codigo/cancha_viva.gd").grada_llena(d.sala.nodo)
	d.j.fijo = true
	d.j.global_position = d.sala.nodo.position + Vector3(38.2, 5.52, 0.0)
	d.j.cuerpo.rotation.y = PI / 2
	d.son.ambientes({"multitud": -10.0})
	await ui.fundido(0.0, 0.7)
	await _guion("c4_game")
	_fin_platica()
	d.son.toca("aplauso", -6)
	Cuerpo.cambia(v, "estres", -10.0)
	d.j.fijo = false
	await _fuera("plaza", 3)
	return true

# ------------------------------------------------------------------ capitulo 5: el expediente

func _e_c5_zara() -> bool:
	await d.platica("c5_zara", "zara")
	return true

func _e_c5_estudio() -> bool:
	await _dentro("biblioteca", "c5_estudio", [["ravi", 1], ["lucia", 0]])
	_sienta(5)
	await ui.fundido(0.0, 0.7)
	await _guion("c5_estudio")
	ui.cerrar_dialogo()
	var ms := []
	for k in Academico.actuales(v, "otono"):
		ms.append([k, str(v.cursos[k].nombre).split(":")[0].left(14), float(v.cursos[k].dominio)])
	var z := {}
	for n in 3:
		z = await JuegosAno.estudio(s, ms, n == 2)
		if z.r >= 0.4 or s.auto or n == 2 or await s.pregunta("Así no llegas", "Con ese plan te duermes en el examen. Puedes cambiarlo.", ["Cambiar el plan", "Así me voy"]) == 1:
			break
	nota_de(z.r)
	for i in ms.size():
		v.cursos[ms[i][0]].dominio = maxf(float(v.cursos[ms[i][0]].dominio), float(z.sab[i]))
	Partida.v.energia_final = z.e
	Cuerpo.cambia(v, "energia", z.e - 60.0)
	_fin_platica()
	await _fuera("ciencias", 2)
	return true

func _e_c5_mateo() -> bool:
	await d.platica("c5_mateo", "mateo")
	return true

func _e_c5_choque() -> bool:
	await d.platica("c5_choque")
	if str(Partida.v.get("falla", "")) == "zara":
		Social.cambia(v, int(v.dia), "zara", -14.0)
	else:
		Partida.v.mateo = _p("mateo") - 4
	return true

## El examen de verdad: preguntas de tus materias. Si no hay final programado, se arma con la que llevas mas floja.
func _e_c5_examen() -> bool:
	var l: Array = Academico.actuales(v, "otono")
	l.sort_custom(func(a, b): return float(v.cursos[a].dominio) < float(v.cursos[b].dominio))
	var id: String = l[0]
	var r := await Practica.jugar(s, "Examen final: %s" % str(v.cursos[id].nombre).split(":")[0], Practica.elegir(v.cursos[id], id, 6, s.rng), 20.0, false)
	nota_de(r.aciertos)
	Partida.v.examen_final = r.aciertos
	await s._aviso("Entregas la hoja", "%d de %d. Afuera sigue nevando. Tienes los dedos llenos de tinta y el teléfono boca abajo." % [r.bien, r.n])
	return true

func _e_c5_expediente() -> bool:
	limpiar()
	s.campus.entrar()
	_luz = Arte.luz("c5_expediente")
	await d.entrar("admisiones", float(_luz.hora), "entra", [_luz.luz, float(_luz.energia)])
	d.son.ambientes({"sala": -24.0})
	d.poner_en("ines", "recepcion", "Sentado").mirar_a = d.j
	d.j.llevar(d.marca("ante_recepcion"), d.sala.marcas.ante_recepcion[1])
	await ui.fundido(0.0, 0.8)
	await _guion("c5_cita")
	ui.cerrar_dialogo()
	var z := await JuegosAno.expediente(s)
	nota_de(z.r)
	for k in z.pistas:
		Partida.v["leyo_" + k] = 1
	ui.ocupado = true
	await _guion("c5_hoja3")
	_fin_platica()
	Cuerpo.cambia(v, "estres", 20.0)
	await _fuera("oficina", 1)
	return true

func _e_c5_despues() -> bool:
	var q: String = str(Partida.v.get("falla", "zara"))
	await d.platica("c5_despues_" + q, q)
	Partida.v.repara_pts = {"verdad": 2, "excusa": 0, "nada": 0}.get(str(Partida.v.get("repara", "nada")), 0) + (1 if str(Partida.v.get("agenda", "")) == "aviso" else 0)
	return true

func _e_c5_walter() -> bool:
	await d.platica("c5_walter", "walter")
	return true

# ------------------------------------------------------------------ capitulo 6: invierno

func _e_c6_limpia() -> bool:
	await d.platica("c6_walter_1", "walter")
	var r := await JuegosAno.intenta(s, func(ay): return await JuegosFin.limpiar(s, ay))
	nota_de(r)
	Economia.mover(v, int(v.dia), 45.0, "turno con Walter")
	await d.platica("c6_walter_2", "walter")
	return true

func _e_c6_rastro() -> bool:
	await d.platica("c6_kai", "kai")
	nota_de(await JuegosFin.rastro(s))
	await d.platica("c6_rastro_fin")
	return true

func _e_c6_acusa() -> bool: return await _llama("c6_acusa")
func _e_c7_llama() -> bool: return await _llama("c7_llama")
func _e_c8_llama() -> bool: return await _llama("c8_llama")

func _e_c6_julian() -> bool:
	await _dentro("bodega", "c6_julian", [["julian", "marsh"]])
	d.j.llevar(d.marca("mesa"), d.sala.marcas.mesa[1])
	d.son.ambientes({"taller": -24.0} if ResourceLoader.exists("res://demo/audio/taller.ogg") else {"sala": -22.0})
	await ui.fundido(0.0, 1.0)
	await _guion("c6_julian")
	_fin_platica()
	await _fuera("entrada", 4)
	return true

func _e_c6_ruta() -> bool:
	await _dentro("centro", "c6_ruta", [["rosario", "cocina"], ["mateo", 4]])
	d.j.llevar(d.marca("frente"), d.sala.marcas.frente[1])
	await ui.fundido(0.0, 0.7)
	await _guion("c6_ruta")
	ui.cerrar_dialogo()
	var r := await JuegosAno.intenta(s, func(ay): return await JuegosFin.prototipo(s, str(v.get("historia", "cohetes")), ay))
	nota_de(r)
	Partida.v.ruta_bien = int(r >= 0.8)
	Partida.v.ruta_r = r
	ui.ocupado = true
	await _guion("c6_ruta_fin")
	_fin_platica()
	await _fuera("sever", 2)
	return true

func _e_c6_eleanor() -> bool:
	await d.platica("c6_eleanor", "eleanor")
	return true

func _e_c6_disculpa() -> bool:
	var q: String = str(Partida.v.get("falla", "zara"))
	await d.platica("c6_antes_" + q, q)
	var r := await JuegosAno.intenta(s, func(ay): return await JuegosFin.disculpa(s, q, ay))
	r = clampf(r + _p("repara_pts") * 0.08, 0.0, 1.0)
	nota_de(r)
	Partida.v.reparo = int(r >= 0.6)
	await d.platica("c6_%s_%s" % ["bien" if r >= 0.6 else "mal", q], q)
	if q == "zara":
		Social.cambia(v, int(v.dia), "zara", 20.0 if r >= 0.6 else 2.0)
	else:
		Partida.v.mateo = _p("mateo") + (6 if r >= 0.6 else 1)
	return true

func _e_c6_mesa() -> bool:
	await _dentro("biblioteca", "c6_mesa", [["ravi", 1], ["lucia", 0], ["jiwoo", 2]])
	_sienta(5)
	await ui.fundido(0.0, 0.7)
	await _guion("c6_mesa")
	_fin_platica()
	for id in ["ravi", "lucia", "jiwoo"]:
		Social.cambia(v, int(v.dia), id, 8.0)
	Cuerpo.cambia(v, "estres", -15.0)
	await _fuera("ciencias", 2)
	return true

# ------------------------------------------------------------------ capitulo 7: el bloque

func _e_c7_bloque() -> bool:
	await d.platica("c7_bloque", "theo")
	var gente := ["theo", "zara", "lucia", "ravi", "jiwoo", "kai", "camila", "daniel", "amina"]
	# quien quedo lastimado no quiere entrar
	if str(Partida.v.get("falla", "")) == "zara" and _p("reparo") < 1:
		gente.erase("zara")
	var z := await JuegosFin.bloque(s, gente)
	nota_de(z.r)
	h.bloque = z.dentro
	Partida.v.theo_fuera = int(not "theo" in z.dentro)
	for id in z.fuera:
		Social.cambia(v, int(v.dia), id, -10.0)
	Datos.pon(v, "flag.bloque", "grupo")
	await d.platica("c7_bloque_fin", "theo")
	return true

func _e_c7_folleto() -> bool:
	await d.platica("c7_folleto", "zara")
	return true

func _e_c7_rosario() -> bool:
	Partida.v.casa_est = str(h.get("casa", "medio"))
	await d.platica("c7_rosario", "rosario")
	return true

func _e_c7_oferta() -> bool:
	await d.platica("c7_oferta", "adrian")
	return true

func _e_c7_eleanor() -> bool:
	await d.platica("c7_eleanor", "eleanor")
	return true

func _e_c7_housing() -> bool:
	await d.platica("c7_housing", "theo")
	d.son.ambientes({"multitud": -12.0})
	var r := await JuegosAno.intenta(s, func(ay): return await JuegosFin.pasillo(s, ay))
	nota_de(r)
	d.son.toca("aplauso", -6)
	var casa := Academico.housing_day(v, s.rng)
	Datos.pon(v, "flag.housing", 1)
	await ui.titular("%s House" % casa, "Tu casa por los próximos tres años.", 2.4)
	await d.platica("c7_housing_fin", "theo")
	d.son.ambientes({"aves_viento": -20.0})
	return true

func _e_c7_whitcomb() -> bool:
	d.son.toca("vibra", -8)
	await d.platica("c7_whitcomb")
	return true

## Solo llegan los que te ganaste en el ano
func _quien_llega() -> Array:
	var l := ["rosario"]
	if _p("walter_el") > 0 or _p("walter_pregunto") > 0 or _p("sabe.walter.objeto") > 0:
		l.append("walter")
	if _p("mateo") > 2 or _p("reparo") > 0:
		l.append("mateo")
	if _p("dijo_eleanor") + _p("eleanor_llama") > 0:
		l.append("eleanor")
	if _p("theo_fuera") < 1:
		l.append("theo")
	if str(Partida.v.get("falla", "")) == "mateo" or _p("reparo") > 0:
		l.append("zara")
	for id in ["kai", "jiwoo", "camila", "daniel", "ravi"]:
		if float(Social.g(v, id).get("rel", 0.0)) >= 14.0:
			l.append(id)
	# en los clubes tambien se hacen amigos
	l.append_array(ClubesVivos.ayudan(v))
	return l

func _e_c7_noche() -> bool:
	var firmo := _p("firmo_llave") > 0
	await _dentro("centro", "c7_noche", [["rosario", "cocina"], ["mateo", 4]])
	d.j.llevar(d.marca("frente"), d.sala.marcas.frente[1])
	await ui.fundido(0.0, 0.8)
	if firmo:
		h.casa = "placa"
		await _guion("c7_noche_llave")
	else:
		var l := _quien_llega()
		await _guion("c7_noche")
		var nom := l.filter(func(x): return x != "rosario" and x != "mateo").map(func(x): return JuegosFin.MANOS[x][0])
		await _di("voz", "Llegan: %s." % ", ".join(nom) if not nom.is_empty() else "Nadie más llega. Son ustedes tres.")
		if _p("whit_manos") > 0:
			await _di("voz", "Y un plomero que pregunta por la caldera y no por nada más.")
		ui.cerrar_dialogo()
		var z := {}
		var gente := l.duplicate()
		if _p("whit_manos") > 0:
			gente.append("plomero")
		for n in 3:
			z = await JuegosFin.una_noche(s, gente, n == 2)
			if z.pasa or s.auto or n == 2:
				break
			if await s.pregunta("No alcanza la noche", "Con ese reparto falta: %s. Todavía puedes moverlos." % ", ".join(z.faltan).to_lower(), ["Volver a repartir", "Así vamos"]) == 1:
				break
		nota_de(z.r)
		h.casa = "abierta" if z.pasa else "cerrada"
		h.ayudaron = l
		await ui.fundido(1.0, 0.8)
		_luz = Arte.luz("c7_manana")
		d.m.poner_hora(float(_luz.hora))
		d.m.adentro(true, _luz.luz, float(_luz.energia))
		await ui.fundido(0.0, 1.0)
		ui.ocupado = true
		await _guion("c7_noche_bien" if z.pasa else "c7_noche_mal")
	Partida.v.casa_est = h.casa
	_fin_platica()
	Cuerpo.cambia(v, "energia", -30.0)
	await _fuera("sever", 1)
	return true

# ------------------------------------------------------------------ capitulo 8: la carta

func _e_c8_paquete() -> bool:
	await _dentro("cuarto", "c8_paquete", [])
	d.j.llevar(d.marca("tuyo"), d.sala.marcas.tuyo[1])
	await ui.fundido(0.0, 0.8)
	await _guion("c8_paquete")
	ui.cerrar_dialogo()
	var r := await JuegosFin.recuerdo(s, str(v.get("historia", "cohetes")))
	nota_de(r)
	ui.ocupado = true
	await _guion("c8_recuerdo_fin")
	_fin_platica()
	await _fuera("dormitorio", 1)
	return true

func _e_c8_hoja4() -> bool:
	limpiar()
	s.campus.entrar()
	_luz = Arte.luz("c8_hoja4")
	await d.entrar("admisiones", float(_luz.hora), "entra", [_luz.luz, float(_luz.energia)])
	d.son.ambientes({"sala": -20.0})
	d.poner_en("grace", "grace", "Sentado").mirar_a = d.j
	d._sentar("visita")
	await ui.fundido(0.0, 0.6)
	await _guion("c8_hoja4")
	_fin_platica()
	await _fuera("oficina", 1)
	return true

func _e_c8_mateo() -> bool:
	await d.platica("c8_mateo", "mateo")
	return true

func _e_c8_examen() -> bool:
	var l: Array = Academico.actuales(v, "primavera")
	if l.is_empty():
		l = Academico.actuales(v, "otono")
	if l.is_empty():
		return true
	l.sort_custom(func(a, b): return float(v.cursos[a].dominio) > float(v.cursos[b].dominio))
	var id: String = l[0]
	var r := await Practica.jugar(s, "Último examen: %s" % str(v.cursos[id].nombre).split(":")[0], Practica.elegir(v.cursos[id], id, 6, s.rng), 20.0, false)
	nota_de(r.aciertos)
	await s._aviso("Entregas la hoja", "%d de %d. Es la materia que mejor entiendes. En septiembre no sabías cuál iba a ser." % [r.bien, r.n])
	return true

## Lo que de verdad hiciste con Mateo este ano
func _frases() -> Array:
	var l := []
	if h.club == "ser":
		l.append(["Aprendió porcentajes metiendo canastas. Luego me los explicó a mí.", "porcentajes"])
		if _p("busca") > 0 or _p("valor") > 0:
			l.append(["Hacía la tarea en los escalones de una biblioteca, de noche, porque ahí había luz.", "escalones"])
	if _p("mateo_habla") > 0:
		l.append(["Se puso camisa y le explicó a un señor de bastón lo que son cincuenta minutos con hielo.", "camisa"])
	if _p("abrigos_bien") > 0:
		l.append(["Repartió ciento doce abrigos y se quedó sin uno. No me lo dijo. Lo conté.", "abrigos"])
	else:
		l.append(["Cargó ciento doce abrigos en una tarde. Aceptó uno \"porque pesaba\".", "abrigos"])
	if _p("primo") > 0:
		l.append(["Preguntó cuánto costaba esto en noviembre. Dijo que era para un primo.", "primo"])
	if str(Partida.v.get("falla", "")) == "mateo":
		l.append(["Yo le fallé una mañana de nieve. Me esperó cincuenta minutos.", "nieve"])
	else:
		l.append(["Entró solo a su primera entrevista. Lo vi por el vidrio, hablando con las manos.", "vidrio"])
	if _p("ruta_bien") > 0:
		l.append([{"cohetes": "Sostuvo la lámpara mientras arreglábamos la calefacción y encontró el tubo que yo no vi.", "medicina": "En la clínica se puso en la puerta y nadie se perdió.", "derecho": "Corrigió mi guía de derechos. Tenía razón en todo menos en una coma."}[str(v.get("historia", "cohetes"))], "ruta"])
	if h.get("casa", "") == "abierta":
		l.append(["Una noche revisó cables hasta las cinco. A las ocho había que pasar una revisión. Pasó.", "cables"])
	elif _p("jueves") > 0:
		l.append(["Cuando cerraron el lugar donde estudiaba, preguntó qué día seguía.", "jueves"])
	l.append(["Trabaja en un carrito de café y nunca se ha equivocado con el cambio.", "carrito"])
	return l.slice(0, 7)

func _e_c8_carta() -> bool:
	await _di("mateo", "Traje pluma. Por si la tuya es de las buenas y te da miedo gastarla.")
	ui.cerrar_dialogo()
	var c := await JuegosFin.carta(s, _frases())
	# tacha la que mas se parece a pedir lastima
	var cual := c.size() - 1
	for i in c.size():
		if c[i][1] in ["nieve", "escalones", "primo"]:
			cual = i
	h.carta = c.map(func(x): return x[0])
	await _di("mateo", "Esta quítala. \"%s\"" % str(c[cual][0]).left(78))
	await d.platica("c8_carta_fin", "mateo")
	if _p("quito") > 0:
		h.carta.remove_at(cual)
	nota_de(0.6 + 0.1 * c.size())
	return true

func _e_c8_empaca() -> bool:
	await _dentro("cuarto", "c8_empaca", [["theo", "theo"]])
	d.j.llevar(d.marca("tuyo"), d.sala.marcas.tuyo[1])
	await ui.fundido(0.0, 0.8)
	await _guion("c8_empaca")
	_fin_platica()
	await _fuera("dormitorio", 1)
	return true

## La ultima vuelta: cinco personas repartidas por el campus. Las buscas tu.
const DESPEDIDAS := {"theo": "patio", "zara": "plaza", "walter": "entrada", "eleanor": "widener", "rosario": "plaza2"}
func _e_c8_vuelta() -> bool:
	Partida.v.zara_bien = int(str(Partida.v.get("falla", "")) == "mateo" or _p("reparo") > 0)
	limpiar()
	var us := {}
	for q in DESPEDIDAS:
		_suelta_amigo(q)
		var p := lugar(DESPEDIDAS[q])
		var x := d.poner(q, p, d.mirar_hacia(p, d.m.punto("patio")), "Quieto", _cuerpo(q))
		x.mirar_a = null
		ocupa.append(q)
		us[q] = d.uso(x, 3.0, "Despedirte de " + str(Interfaz.APODOS.get(q, q.capitalize())).split(" ")[0])
	var van := 0
	while not us.is_empty():
		d.libre(true)
		ui.objetivo("Despídete: %d de 5" % van)
		if s.auto:
			d._usado.emit.call_deferred(us.values()[0])
		var u = await d._usado
		for q in us.keys():
			if us[q] == u:
				await d.platica("c8_v_" + q, q)
				d.usos.erase(u)
				us.erase(q)
				van += 1
	ui.objetivo("")
	return true

func _e_c8_sobre() -> bool:
	await _dentro("cuarto", "c8_empaca", [])
	d.j.llevar(d.marca("tuyo"), d.sala.marcas.tuyo[1])
	await ui.fundido(0.0, 1.0)
	await _guion("c8_sobre")
	_fin_platica()
	await _fuera("dormitorio", 1)
	return true

# ------------------------------------------------------------------ finales

func amistades() -> int:
	return v.social.gente.keys().filter(func(k): return float(v.social.gente[k].rel) >= 25.0).size()

func cual_final() -> String:
	var forzado := OS.get_environment("FINAL")
	if forzado != "":
		return forzado
	# te cerraste con quien lastimaste, con Theo y con tu casa
	var pausa: bool = _p("reparo") < 1 and _p("casa_dolida") > 0 and (_p("theo_fuera") > 0 or str(Partida.v.get("theo_como", "")) == "cierra")
	if _p("rastros") >= 5 and _p("sobre_ok") > 0 and not pausa:
		return "secreto"
	if pausa:
		return "pausa"
	match str(h.get("casa", "")):
		"placa": return "placa"
		"abierta": return "abierta" if _p("reparo") > 0 else "promedio"
		"cerrada": return "jueves" if _p("jueves") > 0 else "promedio"
	return "promedio"

const FINALES := {"abierta": ["La puerta abierta", "fin_casa"], "placa": ["Con otro nombre en la puerta", "fin_llave"], "jueves": ["Los jueves", ""], "promedio": ["El promedio", "fin_cuarto"], "pausa": ["Me voy un rato", "fin_cuarto"], "secreto": ["Quien durmió aquí", "fin_cuarto"]}

func _final_anio() -> void:
	var f := cual_final()
	h.final = f
	await ui.fundido(1.0, 1.2)
	d.son.musica("musica_final", -14, false)
	match f:
		"abierta": await _dentro("centro", "fin_casa", [["mateo", "frente"], ["rosario", "cocina"]])
		"placa": await _dentro("biblioteca", "fin_llave", [["adrian", 1]])
		"jueves": pass
		_: await _dentro("cuarto", FINALES[f][1], [])
	d.j.visible = f != "secreto"
	await ui.fundido(0.0 if f != "jueves" else 0.35, 1.2)
	await _guion("fin_" + f)
	ui.cerrar_dialogo()
	d.j.visible = true
	await ui.titular(FINALES[f][0], "Ivy League Road" if f == "secreto" else "Fin del primer año.", 3.0)
	if s.auto:
		print("FINAL ", f, " amistades ", amistades(), " reparo ", _p("reparo"), " rastros ", _p("rastros"), " casa ", h.get("casa", ""))
	await _resumen_anio()

## Tres carreras que encajan, con los datos de donde salen
func carreras() -> Array:
	var p := {"puente": 0.0, "turno": 0.0, "testimonio": 0.0, "explora": 0.0, "seguro": 0.0, "oficio": 0.0, "cuida": 0.0, "mundo": 0.0, "ingenieria": 0.0, "medicina": 0.0, "derecho": 0.0}
	var por := {}
	var suma := func(k: String, x: float, razon: String) -> void:
		p[k] = float(p.get(k, 0.0)) + x
		if x > 0.0:
			if not por.has(k): por[k] = []
			por[k].append(razon)
	suma.call({"cohetes": "puente", "medicina": "turno", "derecho": "testimonio"}[str(v.get("historia", "cohetes"))], 0.5, "tu historia de origen")
	if _p("ruta_r") >= 0.8: suma.call({"cohetes": "ingenieria", "medicina": "medicina", "derecho": "derecho"}[str(v.get("historia", "cohetes"))], 0.6, "tu prototipo funcionó")
	if h.club == "ser": suma.call("cuida", 0.8, "escogiste la Casa de la Tarde")
	if h.club == "con": suma.call("oficio", 0.8, "escogiste resolver casos con números")
	if _p("abrigos_bien") > 0: suma.call("cuida", 0.4, "repartiste abrigos sin incomodar a nadie")
	if str(Partida.v.get("dato", "")) == "dicho": suma.call("testimonio", 0.6, "dijiste el dato incómodo")
	if _p("reparo") > 0: suma.call("testimonio", 0.2, "supiste disculparte sin discurso")
	if _p("cena_bien") > 0: suma.call("mundo", 0.4, "leíste la mesa antes de moverte")
	if _p("regata_r") >= 0.6: suma.call("explora", 0.4, "llevaste el timón")
	for k in v.cursos:
		var a := str(Academico.cat().cursos.get(k, {}).get("area", "")) if Academico.cat().cursos is Dictionary else ""
		if float(v.cursos[k].dominio) >= 70.0:
			var nom := str(v.cursos[k].nombre).split(":")[0]
			if a in ["ciencias"]: suma.call("puente", 0.25, "te fue bien en " + nom)
			elif a in ["humanidades", "lenguaje"]: suma.call("testimonio", 0.2, "te fue bien en " + nom)
	var l := []
	for c in Mundo.leer_json("res://demo/datos/carreras.json"):
		var t := 0.0
		var rz := []
		for k in c.pesos:
			t += float(c.pesos[k]) * float(p.get(k, 0.0))
			for x in por.get(k, []):
				if not x in rz: rz.append(x)
		if t > 0.0:
			l.append([t, c.nombre, rz.slice(0, 3), c.accion])
	l.sort_custom(func(a, b): return a[0] > b[0])
	return l.slice(0, 3)

func _resumen_anio() -> void:
	var vb := s._velo()
	s._texto(vb, "Tu primer año", 38, Interfaz.LATON)
	s._texto(vb, FINALES[h.final][0], 24)
	var si := {"firma": "Firmaste la hoja en septiembre", "dato": "", "llave": "", "falla": ""}
	var l := []
	l.append("Pediste tu expediente " + ("por curiosidad, en septiembre." if _p("firma") > 0 else "por coraje, después de un rechazo."))
	if h.club == "con":
		l.append("Dijiste el dato incómodo." if str(Partida.v.get("dato", "")) == "dicho" else "Quitaste el dato incómodo.")
	else:
		l.append("Te quedaste en la Casa de la Tarde.")
	l.append({"rumor": "La Llave calló el rumor por ti.", "dinero": "La Llave pagó tu cargo.", "contacto": "La Llave te dio un teléfono.", "nada": "No aceptaste nada de la Llave."}.get(str(Partida.v.get("llave", "nada")), ""))
	l.append("Le fallaste a %s%s." % ["Zara" if str(Partida.v.get("falla", "")) == "zara" else "Mateo", " y lo reparaste" if _p("reparo") > 0 else ""])
	l.append("Firmaste el folleto." if _p("firmo_llave") > 0 else "No firmaste el folleto.")
	s._texto(vb, "\n".join(l), 18, Color("e9dcc4"))
	var am: Array = v.social.gente.keys().filter(func(k): return float(v.social.gente[k].rel) >= 25.0).map(func(k): return Social.p(k).nombre)
	s._texto(vb, "Tu gente: %s" % (", ".join(am) if not am.is_empty() else "casi nadie, todavía"), 18)
	s._texto(vb, "Promedio: %.2f   ·   %s House   ·   Rastros de Julian: %d de 5" % [float(v.academico.get("gpa", 0.0)), str(v.academico.get("casa", "Sin")), int(_p("rastros"))], 18)
	s._texto(vb, "Lo que más se te dio", 22, Interfaz.LATON)
	var cs := carreras()
	for c in cs:
		s._texto(vb, "%s.  Se nota en esto: %s." % [c[1], ", ".join(c[2])], 17)
		s._texto(vb, "Pruébalo: " + str(c[3]), 15, Interfaz.GRIS)
	s._texto(vb, "Se calculó con tus decisiones, tus materias arriba de 70 y cómo te salieron los retos. Es una pista, no un diagnóstico.", 14, Interfaz.GRIS)
	var b := s.ui.boton("Seguir", func(): pass, 22)
	vb.add_child(b)
	if s.auto:
		print("CARRERAS ", cs.map(func(c): return [c[1], snappedf(c[0], 0.01), c[2]]))
	await s._espera_boton(b, "resumen_anio")
	s._cerrar()

# ------------------------------------------------------------------ dias y capitulos

## Antes de dormir. Devuelve falso si todavia no se puede
func puede_dormir() -> bool:
	if not pendiente():
		return true
	var l := faltan().map(func(o): return "·  " + str(o.t))
	await s._aviso("Todavía no", "Hoy pasa algo que no se puede dejar para mañana.\n\n" + "\n".join(l))
	return false

func antes_de_dormir() -> bool:
	if hoy().is_empty():
		return true
	if not await puede_dormir():
		return false
	var c := cap()
	var ultimo: bool = int(h.k) + 1 >= dias().size() or int(dias()[int(h.k) + 1][0].n) != int(c.n)
	limpiar()
	if not _feria.is_empty():
		if is_instance_valid(_feria.nodo):
			_feria.nodo.queue_free()
		for k in _feria.usos:
			d.usos.erase(_feria.usos[k])
		_feria = {}
	if ultimo:
		await _cierra(c)
	h.k = int(h.k) + 1
	if int(h.k) >= dias().size():
		h.fin = true
	Partida.guardar()
	return true

func nivel(c: Dictionary) -> Array:
	var op := 0
	var hop := 0
	for x in c.dias:
		if x.has("club") and x.club != str(h.club):
			continue
		for o in x.obj:
			if not o.get("obl", false):
				op += 1
				hop += int(listo(o))
	var q := 0.0
	var l: Array = h.q
	for z in l:
		q += float(z) / l.size()
	var n := 0
	if hop * 2 >= op and q >= 0.4:
		n = 1
	if hop >= op and q >= 0.55:
		n = 2
	return [n, hop, op, q]

func _cierra(c: Dictionary) -> void:
	s._ocupado = true
	if int(c.n) == 3:
		await _dentro("cuarto", "cierra", [["eleanor", "entra"]])
		d.j.llevar(d.marca("tuyo"), d.sala.marcas.tuyo[1])
		await ui.fundido(0.0, 0.8)
	await _guion("c%d_cierre" % int(c.n))
	ui.cerrar_dialogo()
	if int(c.n) == 8:
		await _final_anio()
	var r := nivel(c)
	h.fines[str(int(c.n))] = r[0]
	var gana := []
	for i in r[0] + 1:
		for x in c.premio[i]:
			var id: String = str(x).substr(2) if str(x).begins_with("o:") else str(x)
			if not MiCuarto.tiene(id):
				MiCuarto.dar(id)
				gana.append(str(MiCuarto.def(id).get("nombre", id)))
	Datos.suma(v, "social.rep", [1.0, 3.0, 6.0][r[0]])
	Datos.suma(v, "social.red", [0.0, 2.0, 4.0][r[0]])
	await _pantalla_fin(c, r, gana)
	h.q = []
	s._ocupado = false

func _pantalla_fin(c: Dictionary, r: Array, gana: Array) -> void:
	var vb := s._velo()
	s._texto(vb, "Capítulo %d" % int(c.n), 18, Interfaz.LATON)
	s._texto(vb, c.titulo, 44)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)
	for i in 3:
		var si: bool = i <= int(r[0])
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(258, 74)
		p.add_theme_stylebox_override("panel", Interfaz.caja([Color("4b5f94"), Color("3f7d4e"), Color("a4752a")][i] if si else Color("241a17"), 12, Interfaz.LATON if i == int(r[0]) else Color("5a4636"), 3 if i == int(r[0]) else 1, 12))
		var l := ui.etiqueta(["Pasaste", "Pasaste bien", "Pasaste con todo"][i], 23 if i == int(r[0]) else 19, Interfaz.CREMA if si else Color("7a6c60"), true)
		p.add_child(l)
		hb.add_child(p)
	s._texto(vb, "Lo tuyo: %d de %d cosas que no eran obligatorias.   Cómo te salió: %d%%." % [r[1], r[2], int(float(r[3]) * 100.0)], 18, Color("e9dcc4"))
	if int(c.n) == 3:
		s._texto(vb, {"sigue": "La Casa de la Tarde sigue abierta, con camioneta los cinco días.", "medio": "La Casa de la Tarde tiene seis meses. Los vas a pelear tú.", "cierra": "La Casa de la Tarde cierra el viernes. Mateo no ha dicho nada."}.get(str(h.get("casa", "")), ""), 19, Interfaz.LATON)
	if not gana.is_empty():
		s._texto(vb, "Para tu cuarto: " + ", ".join(gana) + ".", 18, Color("bcd3a8"))
	if not h.contactos.is_empty():
		s._texto(vb, "Gente que te contesta: " + ", ".join(h.contactos.keys().map(func(k): return datos().contactos[k].nombre)) + ".", 18, Color("bcd3a8"))
	if int(r[0]) < 2:
		s._texto(vb, ["Para pasar bien: haz al menos la mitad de lo opcional.", "Para pasar con todo: todo lo opcional, y que te salga."][int(r[0])], 16, Interfaz.GRIS)
	if int(c.n) == int(datos().capitulos[-1].n) and int(c.n) < 8:
		s._texto(vb, "Hasta aquí llega la historia por ahora. El año sigue libre: clases, trabajo, amigos, amores y deportes, hasta mayo.", 17, Interfaz.GRIS)
	var b := ui.boton("Seguir", func(): pass, 24)
	vb.add_child(b)
	d.son.toca("bien", -6)
	await s._espera_boton(b, "capitulo%d_fin" % int(c.n))
	s._cerrar()
	if s.auto:
		print("CAPITULO ", c.n, " nivel ", r, " gana ", gana, " casa ", h.get("casa", ""), " contactos ", h.contactos.keys())

## Al despertar: presenta el dia clave o avisa cuanto falta
func amanece() -> void:
	_activo = ""
	_aviso_noche = -1
	if h.fin:
		return
	# si el dia clave ya se paso (partida vieja), se brinca
	while int(h.k) < dias().size() and int(dias()[int(h.k)][1].d) < int(v.dia):
		h.k = int(h.k) + 1
	if int(h.k) >= dias().size():
		h.fin = true
		return
	var t := hoy()
	if t.is_empty():
		return
	var c := cap()
	if int(h.abierto) < int(c.n):
		h.abierto = int(c.n)
		if not s.auto:
			await ui.titular("Capítulo %d" % int(c.n), "%s.  %s" % [c.titulo, c.lema], 2.6)
		if int(c.n) == 2:
			_suelta_amigo("theo")
			d.poner("theo", d.j.global_position + d.j.cuerpo.global_basis * Vector3(0.4, 0, -1.6), 0.0, "Quieto")
			_corriendo = true
			await d.platica("c2_abre", "theo")
			d.quitar("theo")
			_corriendo = false
		elif int(c.n) == 3 and h.club == "con":
			_corriendo = true
			await _dentro("salon", "abre_con", [["eleanor", 5], ["zara", 3], ["daniel", 7]])
			d.sala.pantalla.text = "Cliente:\nFundación Whitcomb"
			_sienta(4)
			await ui.fundido(0.0, 0.7)
			await _guion("c3_abre_con")
			_fin_platica()
			d.j.fijo = false
			await s.campus.salir(d.m.punto("puerta_dormitorio", 0.1), d.m.punto("patio"))
			_corriendo = false
	poner()
	_pinta()

# ------------------------------------------------------------------ contactos y favores

func pedir_favor(id: String) -> void:
	var c: Dictionary = datos().contactos[id]
	var x: Dictionary = h.contactos[id]
	s._cerrar()
	if int(x.favor) > 0 or not c.has("favor"):
		return
	x.favor = 1
	Efectos.aplicar(v, int(v.dia), c.favor[1])
	Registro.nota(v, int(v.dia), "historia", "Le pediste un favor a %s." % c.nombre)
	await s._aviso(c.nombre, Partida.texto(c.favor[0]))
	Partida.guardar()

# ------------------------------------------------------------------ piloto de pruebas

var _t_auto := 0.0
func _avanza_solo() -> void:
	_t_auto += get_process_delta_time()
	if _t_auto < 0.03 or not (ui._panel.visible or ui._hoja):
		return
	_t_auto = 0.0
	if ui._hoja:
		ui._avanza()
		return
	if not ui.opciones_visibles.is_empty():
		if ui._ops.get_child_count() >= ui.opciones_visibles.size():
			var n: int = ui.opciones_visibles.size()
			var i := s.rng.randi() % n if OS.get_environment("POL") == "azar" else (n - 1 if OS.get_environment("POL") == "ultima" else 0)
			for z in n:
				if OS.has_environment("DILO") and OS.get_environment("DILO") in str(ui.opciones_visibles[z]):
					i = z
			ui._elegido.emit(i)
	else:
		if OS.has_environment("HDIA") and not ui._escribiendo:
			_lineas += 1
			if _lineas % int(OS.get_environment("CADA") if OS.has_environment("CADA") else "4") == 1:
				_t_auto = -99999.0
				await s._foto("l%d_%s" % [_lineas, ui.hablante])
				_t_auto = 0.0
		ui._avanza()

var _lineas := 0
## Lo que tiene que pasar mientras se graba un clip
var _al_clip := Callable()
## HDIA=14 HOBJ=c2_mesas,c2_grace HCLUB=con: solo esas escenas, con una foto cada tantas lineas
func _solo_dia() -> void:
	v.dia = int(OS.get_environment("HDIA"))
	h.club = OS.get_environment("HCLUB")
	Partida.v.club = h.club
	for i in dias().size():
		if int(dias()[i][1].d) == int(v.dia):
			h.k = i
	h.abierto = 3
	v.erase("hoy")
	campus_listo()
	for k in OS.get_environment("HVAR").split(",", false):
		Partida.v[k.get_slice("=", 0)] = k.get_slice("=", 1) if not k.get_slice("=", 1).is_valid_float() else float(k.get_slice("=", 1))
	if OS.has_environment("HHORA"):
		v.hoy.h = int(OS.get_environment("HHORA"))
		d.m.poner_hora(float(v.hoy.h))
	poner()
	await get_tree().create_timer(1.0).timeout
	for id in OS.get_environment("HOBJ").split(",", false):
		for o in hoy().obj:
			if o.id == id:
				for q in o.get("pide", []):
					h.hechos[q] = 9
		poner()
		if id == "campus":
			_guia_sola()
			d.libre(true)
			for i in 8:
				await get_tree().process_frame
			await s._foto("campus")
			continue
		if id == "cierre":
			await _cierra(cap())
			continue
		if id == "comedor":
			# Annenberg a la hora de la comida, con la gente que le toca
			s.auto = false
			EscenasVida.comedor(s)
			for i in 400:
				await get_tree().process_frame
				if not d.sala.is_empty() and d.usos.size() > 0:
					break
			await get_tree().create_timer(1.2).timeout
			if OS.has_environment("CLIP"):
				d.libre(true)
				_al_clip = func(): Input.action_press("move_forward")
			await s._foto("comedor")
			get_tree().quit()
			return
		if id in ["paseo", "scooter"]:
			# caminar o ir en scooter por el Yard, con el control de verdad apretado
			_guia_sola()
			d.libre(true)
			var ini: Array = str_to_var(OS.get_environment("DONDE")) if OS.has_environment("DONDE") else [-44.0, 10.8, 90.0]
			d.j.llevar(Vector3(ini[0], d.m.altura(ini[0], ini[1]) + 0.1, ini[1]), deg_to_rad(ini[2]))
			if id == "scooter":
				d.j.subir_patin()
			Input.action_press("move_forward")
			await get_tree().create_timer(1.6).timeout
			await s._foto(id)
			Input.action_release("move_forward")
			if id == "scooter":
				d.j.bajar_patin()
			continue
		if id == "elenco":
			# todos los de la historia, juntos en el Yard
			d.libre(false)
			ui.ocupado = true
			ui.hud(false)
			ui.objetivo("")
			var filas := [["lucia", "zara", "mateo", "camila", "yo", "eleanor", "jiwoo", "rosario", "nour"], ["walter", "kai", "ines", "theo", "ravi", "daniel", "whitcomb", "amina", "grace"]]
			var ce := Vector3(50.6, 0, 45.6)
			for f in 2:
				var n: int = filas[f].size()
				for i in n:
					var x := (i - (n - 1) * 0.5) * 0.68 + (0.34 if f == 1 else 0.0)
					var q := Vector3(ce.x + x, 0, ce.z - f * 0.85 + absf(x) * 0.13)
					q.y = maxf(d.m.altura(q.x, q.z), 0.03) + 0.02
					var gi := PI - x * 0.09
					if filas[f][i] == "yo":
						d.j.llevar(q, 0.0)
						d.j.fijo = true
						d.j.cuerpo.rotation.y = gi
						d.j.persona.mirar_a = null
						d.j.persona.tocar("Quieto", 0.0)
					else:
						_suelta_amigo(filas[f][i])
						var z := d.poner(filas[f][i], q, gi, "Quieto", _cuerpo(filas[f][i]))
						z.mirar_a = null
						z.gesto = "sonrisa" if i % 3 != 1 else ""
			var va2 := func(u: float) -> void:
				u = u * u * (3.0 - 2.0 * u)
				var de := ce + Vector3(lerpf(-1.5, 1.3, u), 0, 6.3)
				d.cine.look_at_from_position(Vector3(de.x, d.m.altura(de.x, de.z) + 1.62, de.z), ce + Vector3(0, d.m.altura(ce.x, ce.z) + 1.42, 0))
			d.cine.fov = 34
			va2.call(0.5)
			d.cine.current = true
			await get_tree().create_timer(1.2).timeout
			d.cine.current = true
			d.retrato.sujeto = null
			if OS.has_environment("CLIP"):
				_al_clip = func(): create_tween().tween_method(va2, 0.0, 1.0, int(OS.get_environment("CLIP")) / 24.0)
			await s._foto("elenco")
			continue
		if id == "postal":
			# un paseo de camara por el campus: RUTA=[de x,y,z, a x,y,z, mira de x,y,z, mira a x,y,z, fov]; las alturas van sobre el piso
			d.libre(false)
			ui.ocupado = true
			ui.hud(false)
			ui.objetivo("")
			d.j.visible = false
			var r: Array = str_to_var(OS.get_environment("RUTA"))
			var v3 := func(k: int) -> Vector3:
				return Vector3(r[k], d.m.altura(r[k], r[k + 2]) + r[k + 1], r[k + 2])
			var pa: Array[Vector3] = [v3.call(0), v3.call(3), v3.call(6), v3.call(9)]
			# la gente camina de verdad por ahi: el jugador invisible se queda cerca para que el campus este vivo
			d.j.llevar(pa[0].lerp(pa[2], 0.35) * Vector3(1, 0, 1) + Vector3(0, d.m.altura(lerpf(pa[0].x, pa[2].x, 0.35), lerpf(pa[0].z, pa[2].z, 0.35)) + 0.05, 0), 0.0)
			d.j.fijo = true
			var va := func(u: float) -> void:
				u = u * u * (3.0 - 2.0 * u) * 0.35 + u * 0.65
				d.cine.look_at_from_position(pa[0].lerp(pa[1], u), pa[2].lerp(pa[3], u))
			d.cine.fov = r[12]
			va.call(0.0)
			d.cine.current = true
			await get_tree().create_timer(1.2).timeout
			d.cine.current = true
			if OS.has_environment("CLIP"):
				_al_clip = func(): create_tween().tween_method(va, 0.0, 1.0, int(OS.get_environment("CLIP")) / 24.0)
				await s._foto("postal")
			else:
				for u in [0.0, 1.0]:
					va.call(u)
					await s._foto("postal%d" % int(u * 10))
			continue
		if id == "looks":
			# el mismo protagonista cambiandose de pelo, ropa y postura en el Yard, sin cortes
			d.libre(false)
			ui.ocupado = true
			ui.hud(false)
			ui.objetivo("")
			for k in d.actores:
				d.actores[k].visible = false
			var c0 := Vector3(49.5, 0.0, 50.4)
			c0.y = maxf(d.m.altura(c0.x, c0.z), 0.03)
			var ha := Vector3(-0.16, 0.0, 0.99).normalized()
			d.j.llevar(c0 + Vector3(0, 0.03, 0), 0.0)
			d.j.fijo = true
			d.j.cuerpo.rotation.y = atan2(-ha.x, -ha.z) + 0.34
			d.j.persona.tocar("Quieto", 0.0)
			await get_tree().create_timer(0.6).timeout
			var pone_cam := func() -> void:
				d._encuadra(c0 + ha * 2.15 + Vector3(0, 1.50, 0), c0 + Vector3(0.0, 1.33, 0), 33.0, 2.15)
				d.retrato.sujeto = d._cabeza("yo")
			pone_cam.call()
			var r := [["lado", "", ["sueter", "8c1f2f"], ["jeans", "48566b"]], ["texturizado", "6b4a30", ["sudadera", "2f4a6e"], ["jeans", "2a2f3a"]], ["copete", "1a120e", ["traje", ""], []], ["medio", "8a5a34", ["nordico", ""], ["chinos", "a8946f"]],
				["degradado", "1a120e", ["playera", "2f7a76"], ["cargo", "66704e"]], ["atras", "3c2a1c", ["esmoquin", ""], []], ["afro", "17110e", ["sudadera", "d08a24"], ["jeans", "48566b"]], ["rizos_cortos", "7a4426", ["camisa", "9fb4c6"], ["chinos", "2f3a4a"]], ["lado", "d9b27a", ["cuello_alto", "23262e"], ["pinzas", "3a3a40"]]]
			var pose := ["", "bolsillos", "cruzados", "cadera", "bolsillos", "atras", "cruzados", "", "juntas"]
			var pon := func(q: Array) -> void:
				d.j.persona.porte.pose = pose[r.find(q)]
				d.j.persona.peinar(q[0], q[1], "")
				var at := {"completo": q[2], "zapatos": ["oxford", ""]} if q[3].is_empty() else {"arriba": q[2], "abajo": q[3], "zapatos": ["tenis", ""]}
				d.j.persona.ponerse(at)
			for q in r:
				pon.call(q)
			pon.call(r[0])
			var cambia := func() -> void:
				pone_cam.call()
				for q in r.slice(1):
					await get_tree().create_timer(0.5).timeout
					pon.call(q)
			if OS.has_environment("CLIP"):
				_al_clip = cambia
			await s._foto("looks")
			if not OS.has_environment("CLIP"):
				for k in [2, 6]:
					pon.call(r[k])
					await s._foto("looks%d" % k)
			continue
		if id == "cuarto":
			s._ir_a_cuarto()
			while not d.usos.any(func(z): return z.t == "Salir al campus"):
				await get_tree().process_frame
			await get_tree().create_timer(1.5).timeout
			await s._foto("cuarto")
			continue
		if id == "fin":
			for c in ["eleanor", "zara", "kai", "whitcomb"]:
				contacto(c)
			h.q = [0.8]
			await _pantalla_fin(cap(), [1, 3, 6, 0.8], ["Banderín", "Póster: Lunación"])
			continue
		if id in ["contactos", "casa", "mensajes", "patio", "inicio"]:
			PantallaTelefono.abrir(s, id if id != "inicio" else "")
			await get_tree().create_timer(0.4).timeout
			await s._foto(id)
			s._cerrar()
			continue
		if _usos.has(id):
			var o: Dictionary = hoy().obj.filter(func(z): return z.id == id)[0]
			d.j.llevar(lugar(o.en) + Vector3(1.3, 0.1, 0.9), 0.0)
			await _escena(id)
		else:
			print("no hay uso ", id, " ", _usos.keys())
	get_tree().quit()

func campus_listo() -> void:
	s.campus.amanecer()

## Prueba de todo junto: entre un dia de la historia y el siguiente, hace lo que un jugador curioso podria hacer
func _vive_todo(hasta: int) -> void:
	while int(v.dia) < hasta:
		if s.campus.activo:
			h.fin = false
			for u in Secundarias._usos.keys().duplicate():
				if Secundarias._usos.has(u):
					if ":" in u:
						await Secundarias._mira(s, u.get_slice(":", 0), int(u.get_slice(":", 1)))
					else:
						await Secundarias._habla(s, u)
			for u in Secretos._usos.keys().duplicate():
				if Secretos._usos.has(u):
					await Secretos._ve(s, u)
			for u in _rastros.keys().duplicate():
				await _ve_rastro(u)
			for id in ClubesVivos.TITULO:
				if s.campus.activo and v.has("hoy") and not v.hoy.fin and ClubesVivos.no_puede(s, id) == "":
					await ClubesVivos.vive(s, id)
					break
			if not Noches._uso.is_empty() and s.campus.activo and v.has("hoy") and not v.hoy.fin:
				await Noches.vive(s, Noches._cual)
			if Trabajos.puede(s) and v.has("hoy") and not v.hoy.fin:
				await Trabajos.turno(s, Trabajos.LISTA.keys()[int(v.dia) % 4])
			if int(v.dia) >= int(Basquet.est(v).dia) + 20 and not Basquet.est(v).has("copa"):
				await Basquet.reta(s)
			if CalleClubes.est(v).vistos.is_empty() and ClubesVivos.no_puede_calle(s) == "":
				await CalleClubes.vive(s)
			for q in Familia.quienes(v):
				if int(v.dia) % 6 == 0 and Familia.puede(v, int(v.dia), q):
					Familia.responder(v, int(v.dia), Familia.llamar(v, int(v.dia), q, "Elias", "discada"), 0)
		var antes := int(v.dia)
		await s.vivir(1)
		if int(v.dia) == antes:
			print("  NO AVANZA el dia ", antes)
			break
	print("TODO dia ", v.dia, " clubes ", v.clubes.get("vida", {}).keys().map(func(k): return "%s%d" % [k, v.clubes.vida[k].paso]), " sec ", Secundarias.hechas(v), " secretos ", Secretos.cuantos(v), " noches ", Datos.get_dict(v, "noches").size(), " premios ", Datos.get_dict(v, "premios").get("l", []).size(), " E ", int(Cuerpo.get_(v, "energia")), " $", int(Economia.dinero(v)))

func piloto() -> void:
	if OS.has_environment("LLAMADAS"):
		for k in Familia.cfg().recuerdos:
			Partida.v[Familia.cfg().temas[k].si] = "si"
		for i in 34:
			var q: String = Familia.quienes(v)[i % Familia.quienes(v).size()]
			v.dia = 8 + i * 4
			var ll := Familia.llamar(v, int(v.dia), q, "Elias", "discada")
			print("LLAMA ", v.dia, " ", q, " ", ll.tema, " | ", str(ll.dice).replace("\n", " / ").left(150), " -> ", Familia.responder(v, int(v.dia), ll, 0).replace("\n", " / ").left(90))
		return
	if OS.has_environment("PANTALLAS"):
		v.dia = 60
		s.campus.amanecer()
		for q in ["clubes", "dinero", "deportes", "misiones", "fotos"]:
			if q == "misiones": s.misiones.panel()
			elif q == "fotos": PantallaTelefono.abrir(s, "fotos")
			else: s.call(q)
			await get_tree().create_timer(0.4).timeout
			await s._foto("p_" + q)
			s._cerrar()
		return
	if OS.has_environment("SECRETOS"):
		h.fin = true
		await Secretos.piloto(s)
		return
	if OS.has_environment("NOCHES"):
		h.fin = true
		await Noches.piloto(s)
		return
	if OS.has_environment("TRABAJO"):
		v.dia = 20
		s.campus.amanecer()
		for id in Trabajos.LISTA:
			await Trabajos.turno(s, id)
		print("TRABAJO FIN $", Economia.dinero(v))
		return
	if OS.has_environment("BASQUET"):
		for k in 5:
			Basquet.est(v).n = k
			await Basquet.reta(s)
		print("BASQUET FIN")
		return
	if OS.has_environment("REGATA"):
		var l := []
		for q in ["Harvard", "Yale", "Princeton", "Cornell"]:
			l.append({"nombre": q, "nivel": 6.0, "genero": "m", "yo": q == "Harvard"})
		var r = await load("res://demo/codigo/juego_remo.gd").new().jugar(s, {"tipo": OS.get_environment("REGATA"), "dist": 2000.0, "botes": l, "jugador": {"nivel": 6.0, "forma": 1.0, "asiento": 4, "genero": "m"}, "titulo": "Prueba"})
		print("REGATA FIN ", r.keys())
		return
	if OS.has_environment("SEC"):
		v.dia = 20
		h.fin = true
		s.campus.amanecer()
		await Secundarias.piloto(s)
		return
	if OS.has_environment("MAT"):
		for id in Materias.NOMBRE.keys():
			if OS.get_environment("MAT") in ["todas", id]:
				await Materias.jugar(s, id)
		print("MATERIAS FIN")
		return
	if OS.has_environment("CLUB"):
		v.dia = 20
		s.campus.amanecer()
		h.club = OS.get_environment("HISTORIA")
		await ClubesVivos.piloto(s)
		return
	if OS.has_environment("HDIA"):
		await _solo_dia()
		return
	# DESDE=6: vive los dias de golpe y empieza la historia en ese capitulo. HVAR=a=1,b=x: decisiones anteriores
	if OS.has_environment("DESDE"):
		h.club = OS.get_environment("HISTORIA")
		h.casa = "medio"
		Partida.v.club = h.club
		for x in OS.get_environment("HVAR").split(",", false):
			var val := x.get_slice("=", 1)
			Partida.v[x.get_slice("=", 0)] = float(val) if val.is_valid_float() else val
		for i in dias().size():
			if int(dias()[i][0].n) == int(OS.get_environment("DESDE")):
				h.k = i
				break
	var vueltas := 0
	while not h.fin and vueltas < 90:
		vueltas += 1
		var t := hoy()
		if t.is_empty():
			var q := siguiente_dia()
			if q < 0:
				break
			if OS.has_environment("TODO"):
				await _vive_todo(q)
				if hoy().is_empty() and siguiente_dia() == int(v.dia):
					continue
			await s.vivir(q - int(v.dia))
			continue
		# como si se guardara y se volviera a abrir
		v.hist = JSON.parse_string(JSON.stringify(h))
		h = v.hist
		for o in t.obj:
			if o.has("en"):
				var a := d.m.punto("puerta_dormitorio") + Vector3(-3, 0, 2)
				var b := lugar(o.en)
				var ca := Rutas.camino(a, b)
				var f: float = INF if ca.is_empty() else Vector2(ca[-1].x - b.x, ca[-1].z - b.z).length()
				if f > 3.0:
					print("  SIN CAMINO ", o.id, " ", o.en, " ", b, " ", f)
		print("DIA ", v.dia, " cap ", cap().n, " ", t.nombre, " club ", h.club, " hora ", s.campus.hora())
		if vueltas == 1 or OS.has_environment("FOTOS"):
			await get_tree().create_timer(0.6).timeout
			await s._foto("dia%d" % int(v.dia))
		var seg := 0
		while seg < 30:
			seg += 1
			var l: Array = t.obj.filter(func(o): return abierto(o))
			if l.is_empty():
				break
			for o in l:
				if not abierto(o):
					continue
				var p := str(o.hace).split(":")
				if p[0] == "evento":
					print("  evento ", o.id)
					if p[1] == "clase" and not OS.has_environment("RAPIDO"):
						var id: String = Academico.actuales(v, "otono")[0]
						await EscenasVida.clase(s, id, true)
					hecho(p[1], _meta(o))
				elif o.en == "cuarto":
					s._ir_a_cuarto()
					while not d.usos.any(func(z): return z.t == "Salir al campus"):
						await get_tree().process_frame
					await get_tree().create_timer(0.4).timeout
					while _corriendo or ui.ocupado:
						await get_tree().process_frame
					for k in _sala_usos.values():
						d._usado.emit(k)
						await get_tree().create_timer(1.0).timeout
					while _corriendo or ui.ocupado:
						await get_tree().process_frame
					d._usado.emit(d.usos.filter(func(z): return z.t == "Salir al campus")[0])
					await get_tree().create_timer(2.6).timeout
				elif _usos.has(o.id):
					d.j.llevar(lugar(o.en) + Vector3(1.4, 0.1, 1.0), 0.0)
					await get_tree().process_frame
					print("  escena ", o.id)
					await _escena(o.id)
				else:
					print("  FALTA USO ", o.id)
				await get_tree().create_timer(0.2).timeout
		if pendiente():
			print("  ATORADO ", faltan().map(func(o): return o.id))
			break
		await s.vivir(1)
	print("FIN DE LA HISTORIA k ", h.k, " fin ", h.fin, " fines ", h.fines, " casa ", h.get("casa", ""), " dato ", Partida.v.get("dato", ""), " contactos ", h.contactos.keys())
