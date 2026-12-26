extends RefCounted
class_name JuegosFin
## Minijuegos de los capitulos 6 a 8. Todos devuelven 0..1. JUEGA=bien|mal|nada: como los juega el piloto.

static func _lienzo(s: Semestre, c: Control, titulo: String, ayuda: String) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.clip_contents = true
	s.ui.raiz.add_child(c)
	JuegosAno.toma(s, c)
	JuegosCap._pinta_txt(s, c, titulo, 28, Interfaz.CREMA, Vector2(50, 22))
	JuegosCap._pinta_txt(s, c, ayuda, 17, Color("ffe3a8"), Vector2(50, 60))

static func _dice(s: Semestre, n: String, r: float, extra := "") -> void:
	if s.auto:
		print("JUEGO ", n, " ", JuegosAno.piloto(), " = ", snappedf(r, 0.01), " ", extra)

# ================================================================ limpiar el pasillo con Walter

class Trapeador extends Control:
	const NX := 40
	const NY := 16
	var mugre := PackedFloat32Array()
	var t := 0.0
	var dura := 38.0
	var mano := Vector2(-999, -999)
	var fuente: Font = ThemeDB.fallback_font
	var frases := ["\"De la pared hacia el centro. Si no, la empujas.\"", "\"Los de primero pisan donde uno acaba de pasar. Siempre.\"", "\"Mi señora decía que yo barría para no llegar temprano.\"", "\"Ya casi. Las esquinas son las que hablan mal de uno.\""]
	signal fin
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var r := RandomNumberGenerator.new()
		r.seed = 5
		mugre.resize(NX * NY)
		for k in 15:
			var c := Vector2(r.randf_range(1, NX - 1), r.randf_range(1, NY - 1))
			var ra := r.randf_range(2.0, 4.6)
			for i in NX * NY:
				var q := Vector2(i % NX, i / NX)
				mugre[i] = maxf(mugre[i], clampf(1.4 - q.distance_to(c) / ra, 0.0, 1.0))
	func piso() -> Rect2:
		return Rect2(size.x * 0.06, size.y * 0.22, size.x * 0.88, size.y * 0.62)
	func pasa(p: Vector2) -> void:
		var r := piso()
		var q := (p - r.position) / r.size * Vector2(NX, NY)
		for i in NX * NY:
			var d := Vector2(i % NX + 0.5, i / NX + 0.5).distance_to(q)
			if d < 2.3:
				mugre[i] = maxf(0.0, mugre[i] - 0.32)
		mano = p
	func limpio() -> float:
		var a := 0.0
		for x in mugre: a += x
		return clampf(1.0 - a / 205.0, 0.0, 1.0)
	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT) or (ev is InputEventMouseButton and ev.pressed):
			pasa(ev.position)
	func _process(dt: float) -> void:
		var antes := int(t / 9.5)
		t += dt
		# alguien cruza con las botas mojadas
		if int(t / 9.5) != antes and antes < 3:
			for k in 9:
				var i := (3 + antes * 4) * NX + 2 + k * 4 + (k % 2) * NX
				for q in [i, i + 1]:
					if q < mugre.size(): mugre[q] = 1.0
		if t >= dura or limpio() > 0.985:
			set_process(false)
			fin.emit()
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("2a211c"))
		var r := piso()
		var u := r.size / Vector2(NX, NY)
		for y in 8:
			for x in 20:
				draw_rect(Rect2(r.position + Vector2(x, y) * u * 2.0, u * 2.0 - Vector2(1.5, 1.5)), Color("b8a88c") if (x + y) % 2 == 0 else Color("a4947a"))
		for i in NX * NY:
			if mugre[i] > 0.03:
				draw_rect(Rect2(r.position + Vector2(i % NX, i / NX) * u, u + Vector2.ONE), Color(0.24, 0.17, 0.10, mugre[i] * 0.78))
		if mano.x > 0:
			draw_line(mano + Vector2(90, -150), mano, Color("c79a5a"), 7, true)
			draw_rect(Rect2(mano - Vector2(46, 9), Vector2(92, 24)), Color("e8e2d2"))
		draw_rect(Rect2(r.position.x, r.end.y + 16, r.size.x, 8), Color(1, 1, 1, 0.14))
		draw_rect(Rect2(r.position.x, r.end.y + 16, r.size.x * limpio(), 8), Color("7fb069"))
		draw_string(fuente, Vector2(r.position.x, r.end.y + 56), "Walter: " + frases[mini(int(t / 9.5), 3)], HORIZONTAL_ALIGNMENT_LEFT, r.size.x, 20, Color("e9dcc4"))

static func limpiar(s: Semestre, ayuda := false) -> float:
	var c := Trapeador.new()
	c.fuente = s.ui.serif
	c.dura = 55.0 if ayuda else 38.0
	_lienzo(s, c, "Trapea el pasillo", "Pasa el dedo por las manchas. Alguien va a volver a pisar.")
	if s.auto:
		var f := func() -> void:
			var k := 0.0
			while is_instance_valid(c) and c.is_processing():
				if JuegosAno.piloto() != "nada":
					k += s.get_process_delta_time() * (1.0 if JuegosAno.piloto() == "bien" else 0.12)
					var r: Rect2 = c.piso()
					var fila := fposmod(k * 0.55, 8.0)
					for z in 3: c.pasa(r.position + Vector2(fposmod(k * 0.55 + z * 0.33, 1.0), (floorf(fila) + 0.5) / 8.0) * r.size)
				if c.t > 6.0 and c.t < 6.5: await s._foto("limpiar")
				await s.get_tree().process_frame
		f.call()
	await c.fin
	var r2 := clampf(c.limpio() * 1.05, 0.0, 1.0)
	c.queue_free()
	_dice(s, "limpiar", r2)
	return r2

# ================================================================ rastrear las cartas en el registro del correo

static func rastro(s: Semestre, ayuda := false) -> float:
	var pais: String = Partida.texto("<lugar>")
	# fecha, de donde, peso en gramos, remitente
	var l := [["8 dic", "Boston", 40, "Laboratorio Hale"], ["14 dic", pais, 60, "Tu escuela"], ["2 ene", "Vermont", 310, "Whitcomb e hijos"], ["9 ene", pais, 45, "Tu escuela"],
		["17 ene", "Nueva York", 520, "Sin remitente"], ["23 ene", pais, 380, "Sin remitente"], ["23 ene", pais, 35, "Sin remitente"], ["30 ene", "Chicago", 290, "Coro Lakeside"], ["11 mar", pais, 410, "Sin remitente"], ["15 mar", "Boston", 25, "Sin remitente"]]
	var pide := ["Sin nombre en el sobre", "Con muchas hojas: más de 200 gramos", "Desde %s" % pais, "Antes de la votación, que fue en febrero"]
	var fallas := 0
	while true:
		var vb := s._velo()
		s._texto(vb, "Registro del correo, invierno pasado", 28)
		s._texto(vb, "Kai fue por un café. Se tarda once minutos. Encuentra el paquete.", 18, Color("ffe3a8"))
		s._texto(vb, "Lo que sabes:  " + "   ·   ".join(pide), 16, Color("e9dcc4"))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 8)
		vb.add_child(g)
		var r := [-1]
		for i in l.size():
			var q: Array = l[i]
			var b := s.ui.boton("%s   %s\n%d g   %s" % [q[0], q[1], q[2], q[3]], func(): r[0] = i, 16)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(404, 62)
			if (ayuda or fallas >= 2) and i in [2, 5, 8]:
				b.add_theme_stylebox_override("normal", Interfaz.caja(Color("3a2c18"), 8, Interfaz.LATON, 2, 8))
			g.add_child(b)
		if s.auto:
			await s.get_tree().create_timer(0.2).timeout
			await s._foto("rastro")
			r[0] = 5 if JuegosAno.piloto() == "bien" or fallas > 1 else [4, 8][fallas]
		while r[0] < 0:
			await s.get_tree().process_frame
		s._cerrar()
		if r[0] == 5:
			break
		fallas += 1
		var q2: Array = l[r[0]]
		var no := "Trae nombre." if q2[3] != "Sin remitente" else ("Pesa como dos hojas. No son muchas cartas." if q2[2] < 200 else ("No salió de %s." % pais if q2[1] != pais else "Llegó cuando ya habían votado."))
		if not s.auto:
			await s._aviso("Ese no es", no)
	_dice(s, "rastro", 1.0 - fallas * 0.3)
	return clampf(1.0 - fallas * 0.3, 0.1, 1.0)

# ================================================================ prototipo: probar, fallar y corregir

const RUTAS := {
	"cohetes": ["La calefacción de la camioneta", ["Aire", "Combustible", "Ventilador"], [6, 3, 7],
		[["Echa humo: le falta aire.", "Se apaga: le sobra aire."], ["Prende y se muere: le falta combustible.", "Huele feo: le sobra combustible."], ["El calor se queda adelante: sube el ventilador.", "Hace ruido y enfría: baja el ventilador."]]],
	"medicina": ["Una clínica de un solo día", ["Mesas", "Minutos por persona", "Voluntarios en la puerta"], [5, 6, 3],
		[["La fila llega a la calle: faltan mesas.", "Hay mesas vacías."], ["Se van sin entender: dales más minutos.", "Los de atrás se cansan y se van: menos minutos."], ["Nadie sabe a dónde ir: falta gente en la puerta.", "Hay más voluntarios que pacientes."]]],
	"derecho": ["Una guía de derechos que sí se lea", ["Páginas", "Tamaño de letra", "Ejemplos"], [2, 7, 5],
		[["Le falta lo del primer día: más páginas.", "La doblan y la tiran: menos páginas."], ["Mateo se la acerca a la nariz: letra más grande.", "Parece de kínder: letra más chica."], ["\"¿Y eso cuándo me pasa a mí?\": faltan ejemplos.", "Se pierden en los ejemplos: quita algunos."]]]}

static func prototipo(s: Semestre, ruta: String, ayuda := false) -> float:
	var q: Array = RUTAS.get(ruta, RUTAS.cohetes)
	var val := [5, 5, 5]
	var dicho := ["", "", ""]
	var hechas := 0
	var mejor := 0.0
	const PRUEBAS := 4
	while hechas < PRUEBAS:
		var vb := s._velo()
		s._texto(vb, q[0], 30)
		s._texto(vb, "Mueve, prueba y corrige. Te quedan %d pruebas." % (PRUEBAS - hechas), 18, Color("ffe3a8"))
		for i in 3:
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 14)
			vb.add_child(hb)
			var l := s.ui.etiqueta(q[1][i], 20)
			l.custom_minimum_size.x = 250
			hb.add_child(l)
			var n := s.ui.etiqueta(str(val[i]), 26, Interfaz.LATON)
			n.custom_minimum_size.x = 46
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			for d in [-1, 1]:
				var b := s.ui.boton("−" if d < 0 else "+", func():
					val[i] = clampi(val[i] + d, 1, 9)
					n.text = str(val[i]), 26)
				b.custom_minimum_size = Vector2(74, 58)
				hb.add_child(b)
				if d < 0: hb.add_child(n)
			var e := s.ui.etiqueta(dicho[i], 16, Color("e9dcc4"))
			e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			e.custom_minimum_size.x = 330
			hb.add_child(e)
		var r := [0]
		vb.add_child(s.ui.boton("Probar", func(): r[0] = 1, 22))
		if s.auto:
			if JuegosAno.piloto() == "bien":
				for i in 3:
					if hechas == 1: val[i] = q[2][i] + (1 if q[2][i] < 5 else -1)
					elif hechas > 1: val[i] = q[2][i]
			elif JuegosAno.piloto() == "mal":
				val = [9, 1, 9]
			await s.get_tree().create_timer(0.2).timeout
			if hechas == 1: await s._foto("prototipo")
			r[0] = 1
		while r[0] == 0:
			await s.get_tree().process_frame
		s._cerrar()
		hechas += 1
		var err := 0
		for i in 3:
			var dif: int = val[i] - q[2][i]
			err += absi(dif)
			dicho[i] = "Así." if dif == 0 else str(q[3][i][0 if dif < 0 else 1]) + ("" if absi(dif) > 1 and not ayuda else " Poquito.")
		mejor = maxf(mejor, 1.0 - err / 10.0)
		s.ui.suena("martillo" if err > 0 else "bien", -10)
		if err == 0:
			break
	_dice(s, "prototipo", clampf(mejor, 0.0, 1.0), "pruebas %d" % hechas)
	return clampf(mejor, 0.0, 1.0)

# ================================================================ la disculpa: decir de menos falla, decir de mas tambien

static func disculpa(s: Semestre, quien: String, ayuda := false) -> float:
	var z := quien == "zara"
	# [frase, tipo]: hecho, dano, cambio = lo que si; excusa, drama, relleno = lo que echa a perder
	var l := [["Te dije a las siete y no llegué." if z else "Te dije que iba y no fui.", "hecho"], ["Había mucha nieve.", "excusa"],
		["Hiciste el examen sin tus notas." if z else "Esperaste cincuenta minutos.", "dano"], ["Soy la peor persona del mundo.", "drama"],
		["Escogí a alguien más y no te avisé.", "hecho"], ["No sabes el semestre que tuve.", "excusa"],
		["Hablé con la profesora: puedes reponer una tarea." if z else "Llamé. Hay otra fecha de entrevista.", "cambio"], ["¿Me perdonas? ¿Sí? ¿Ya?", "drama"], ["Los jueves a las cuatro estoy aquí, vengas o no.", "cambio"]]
	var dicho := []
	while dicho.size() < 7:
		var vb := s._velo()
		s._texto(vb, "Una disculpa", 30)
		s._texto(vb, "Escoge qué decir y cuándo callarte. De menos no sirve. De más tampoco.", 18, Color("ffe3a8"))
		s._texto(vb, "\"" + " ".join(dicho.map(func(i): return l[i][0])) + "\"" if not dicho.is_empty() else "...", 20, Interfaz.CREMA)
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 10)
		vb.add_child(g)
		var r := [-2]
		for i in l.size():
			if i in dicho or (ayuda and l[i][1] == "drama"):
				continue
			var b := s.ui.boton(l[i][0], func(): r[0] = i, 17)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(264, 74)
			g.add_child(b)
		vb.add_child(s.ui.boton("(Callarte y esperar)", func(): r[0] = -1, 20))
		if s.auto:
			await s.get_tree().create_timer(0.15).timeout
			if dicho.size() == 2: await s._foto("disculpa")
			var orden: Array = {"bien": [0, 2, 6], "mal": [1, 3, 5, 7, 8, 0, 2], "nada": []}[JuegosAno.piloto()]
			r[0] = orden[dicho.size()] if dicho.size() < orden.size() else -1
		while r[0] == -2:
			await s.get_tree().process_frame
		s._cerrar()
		if r[0] == -1:
			break
		dicho.append(r[0])
		s.ui.suena("letra", -14)
	var hay := {}
	for i in dicho: hay[l[i][1]] = int(hay.get(l[i][1], 0)) + 1
	var p := (0.4 if hay.has("hecho") else 0.0) + (0.3 if hay.has("dano") else 0.0) + (0.3 if hay.has("cambio") else 0.0)
	p -= 0.25 * int(hay.get("excusa", 0)) + 0.2 * int(hay.get("drama", 0)) + 0.12 * maxi(0, dicho.size() - 4)
	p = clampf(p, 0.0, 1.0)
	_dice(s, "disculpa", p)
	return p

# ================================================================ armar el bloque: ocho lugares

## Quienes no se llevan entre si (inventado): los pares cuestan
const ROCES := [["theo", "ravi", "Ravi duerme a las diez. Theo empieza a las diez."], ["zara", "lucia", "Se pelearon por una mesa en octubre."], ["daniel", "jiwoo", "Él canta en la regadera. Ella entrena a las cinco."], ["camila", "kai", "Camila cocina con ajo. Kai no."]]

static func bloque(s: Semestre, gente: Array, ayuda := false) -> Dictionary:
	var dentro := []
	var listo := [false]
	var nota := func() -> Array:
		var p := 1.0 if dentro.size() == 7 else dentro.size() / 9.0
		var por := []
		for x in ROCES:
			if x[0] in dentro and x[1] in dentro:
				p -= 0.14
				por.append(x[2])
		var cerca := 0.0
		for id in dentro: cerca += clampf(float(Social.g(s.v, id).get("rel", 10.0)) / 40.0, 0.0, 1.0) / 7.0
		return [clampf(p * 0.6 + cerca * 0.4, 0.0, 1.0), por]
	var vb := s._velo()
	s._texto(vb, "Ocho camas", 30)
	s._texto(vb, "Tú y siete más, tres años en la misma casa. Son %d. Alguien se queda fuera." % gente.size(), 18, Color("ffe3a8"))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	vb.add_child(g)
	var bs := {}
	var ab := s.ui.etiqueta("", 17, Color("e9dcc4"))
	ab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ab.custom_minimum_size = Vector2(800, 60)
	var ok := s.ui.boton("Mandar la lista", func(): listo[0] = true, 21)
	var pinta := func() -> void:
		for id in bs:
			var si: bool = id in dentro
			for e in ["normal", "hover", "pressed"]:
				bs[id].add_theme_stylebox_override(e, Interfaz.caja(Color("3f5d46") if si else Color("2b211c"), 10, Interfaz.LATON if si else Color("6b5138"), 2 if si else 1, 8))
		var z: Array = nota.call()
		ab.text = "Van %d de 7.   %s" % [dentro.size(), "  ".join(z[1])]
		ok.disabled = dentro.size() != 7
	for id in gente:
		var rel := float(Social.g(s.v, id).get("rel", 0.0))
		var b := s.ui.boton("%s\n%s" % [Social.p(id).get("nombre", str(id).capitalize()), "Tu roommate" if id == "theo" else "Amistad" if rel >= 40 else ("Se llevan bien" if rel >= 18 else "Apenas se conocen")], func():
			if id in dentro: dentro.erase(id)
			elif dentro.size() < 7: dentro.append(id)
			pinta.call(), 18)
		b.custom_minimum_size = Vector2(264, 76)
		g.add_child(b)
		bs[id] = b
	vb.add_child(ab)
	vb.add_child(ok)
	pinta.call()
	if s.auto:
		var l := gente.duplicate()
		if JuegosAno.piloto() == "bien":
			l = l.filter(func(x): return not x in ["ravi", "lucia"]) + ["ravi", "lucia"]
		dentro.append_array(l.slice(0, 7))
		pinta.call()
		await s.get_tree().create_timer(0.2).timeout
		await s._foto("bloque")
		listo[0] = true
	while not listo[0]:
		await s.get_tree().process_frame
	s._cerrar()
	var z2: Array = nota.call()
	_dice(s, "bloque", z2[0])
	return {"r": z2[0], "dentro": dentro, "fuera": gente.filter(func(x): return not x in dentro)}

# ================================================================ Housing Day: carrera por los pasillos

class Pasillo extends Control:
	var carril := 1
	var x := 1.0
	var dist := 0.0
	var vel := 9.0
	var t := 0.0
	var cosas := []     # [distancia, carril, tipo, tocada] tipo 0 estorbo, 1 choca la mano
	var golpes := 0
	var manos := 0
	var freno := 0.0
	const LARGO := 330.0
	signal fin
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var r := RandomNumberGenerator.new()
		r.seed = 28
		var d := 22.0
		var libre := 1
		while d < LARGO - 12.0:
			# siempre hay un solo lado libre, y nunca es el mismo dos veces
			libre = (libre + 1 + r.randi() % 2) % 3
			for c in 3:
				if c != libre: cosas.append([d, c, 0, false])
			if r.randf() < 0.7: cosas.append([d + 6.0, libre, 1, false])
			d += r.randf_range(13.0, 17.0)
	func mueve(k: int) -> void:
		carril = clampi(carril + k, 0, 2)
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			mueve(-1 if ev.position.x < size.x * 0.5 else 1)
	func _unhandled_key_input(ev: InputEvent) -> void:
		if ev.pressed and not ev.echo:
			if ev.physical_keycode in [KEY_A, KEY_LEFT]: mueve(-1)
			elif ev.physical_keycode in [KEY_D, KEY_RIGHT]: mueve(1)
	func _process(dt: float) -> void:
		t += dt
		freno = maxf(0.0, freno - dt)
		vel = lerpf(vel, 2.5 if freno > 0.0 else 9.0 + dist * 0.017, clampf(dt * 5.0, 0.0, 1.0))
		var antes := dist
		dist += vel * dt
		x = lerpf(x, float(carril), clampf(dt * 13.0, 0.0, 1.0))
		for c in cosas:
			if not c[3] and c[0] > antes and c[0] <= dist and absf(x - c[1]) < 0.55:
				c[3] = true
				if c[2] == 0:
					golpes += 1
					freno = 0.55
				else:
					manos += 1
		if dist >= LARGO:
			set_process(false)
			fin.emit()
		queue_redraw()
	func nota() -> float:
		return clampf(1.0 - golpes * 0.10 + minf(0.2, manos * 0.025), 0.0, 1.0)
	func _p(cx: float, d: float) -> Vector3:
		var z := maxf(0.4, d - dist + 4.0)
		var e := 5.2 / z
		return Vector3(size.x * 0.5 + (cx - 1.0) * size.x * 0.21 * e, size.y * 0.30 + size.y * 0.52 * e, e)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("3a2a22"))
		var h := size.y * 0.30
		var l0 := _p(-0.75, dist - 1.0)
		var r0 := _p(2.75, dist - 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5 - 14, h), Vector2(size.x * 0.5 + 14, h), Vector2(r0.x, r0.y), Vector2(l0.x, l0.y)]), Color("9c8a6c"))
		for i in range(14, -1, -1):
			var d := floorf(dist / 6.0) * 6.0 + i * 6.0
			if d - dist + 4.0 < 0.8: continue
			var a := _p(-0.75, d)
			var b := _p(2.75, d)
			draw_line(Vector2(a.x, a.y), Vector2(b.x, b.y), Color(0.25, 0.18, 0.1, 0.35), maxf(1.0, 2.5 * a.z), true)
			for q in [[a, -1.0], [b, 1.0]]:
				var al: float = size.y * 0.55 * q[0].z
				var an: float = size.x * 0.07 * q[0].z
				draw_rect(Rect2(q[0].x + (0.0 if q[1] > 0 else -an), q[0].y - al, an, al), Color("6b452e") if int(d / 6.0) % 2 == 0 else Color("5a3826"))
				draw_circle(Vector2(q[0].x + q[1] * an * 0.25, q[0].y - al * 0.45), maxf(1.5, 5.0 * q[0].z), Color("d0a24a"))
		var v := cosas.filter(func(c): return c[0] > dist - 2.5 and c[0] < dist + 62.0)
		v.sort_custom(func(a, b): return a[0] > b[0])
		for c in v:
			var p := _p(c[1], c[0])
			var u := size.y * 0.13 * p.z
			if c[2] == 0:
				var k := int(c[0]) % 3
				if k == 0:
					draw_rect(Rect2(p.x - u * 0.7, p.y - u, u * 1.4, u), Color("b98a55"))
					draw_line(Vector2(p.x, p.y - u), Vector2(p.x, p.y), Color("8a6236"), maxf(1.0, u * 0.08))
				elif k == 1:
					draw_circle(Vector2(p.x, p.y - u * 0.5), u * 0.62, Color("4a5a86"))
					draw_rect(Rect2(p.x - u * 0.2, p.y - u * 1.3, u * 0.4, u * 0.3), Color("333f60"))
				else:
					draw_rect(Rect2(p.x - u * 0.5, p.y - u * 1.5, u, u * 0.12), Color("8a5a38"))
					for q in [-0.45, 0.45]: draw_line(Vector2(p.x + u * q, p.y), Vector2(p.x + u * q, p.y - u * 1.5), Color("6e4428"), maxf(1.0, u * 0.1))
					draw_rect(Rect2(p.x - u * 0.5, p.y - u * 0.7, u, u * 0.14), Color("8a5a38"))
			elif not c[3]:
				draw_circle(Vector2(p.x, p.y - u * 2.1), u * 0.42, Color("ffd98a"))
				for q in 4: draw_line(Vector2(p.x + (q - 1.5) * u * 0.18, p.y - u * 2.3), Vector2(p.x + (q - 1.5) * u * 0.2, p.y - u * 2.8), Color("ffd98a"), maxf(1.0, u * 0.13), true)
		var yo := _p(x, dist)
		var u2 := size.y * 0.13
		var paso := sin(t * 16.0) * u2 * 0.25
		draw_circle(Vector2(yo.x, yo.y), u2 * 0.6, Color(0, 0, 0, 0.25))
		draw_line(Vector2(yo.x - u2 * 0.2, yo.y - u2 * 0.8), Vector2(yo.x - u2 * 0.25, yo.y + paso), Color("2f3a5a"), u2 * 0.26, true)
		draw_line(Vector2(yo.x + u2 * 0.2, yo.y - u2 * 0.8), Vector2(yo.x + u2 * 0.25, yo.y - paso), Color("2f3a5a"), u2 * 0.26, true)
		draw_style_box(Interfaz.caja(Color("a51c30") if freno <= 0.0 else Color("d9704a"), 16), Rect2(yo.x - u2 * 0.42, yo.y - u2 * 1.9, u2 * 0.84, u2 * 1.2))
		draw_circle(Vector2(yo.x, yo.y - u2 * 2.2), u2 * 0.36, Color("2a1c14"))
		draw_rect(Rect2(0, 0, size.x, 92), Color(0.05, 0.04, 0.03, 0.62))
		draw_rect(Rect2(50, size.y - 22, size.x - 100, 6), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(50, size.y - 22, (size.x - 100) * dist / LARGO, 6), Interfaz.LATON)

static func pasillo(s: Semestre, ayuda := false) -> float:
	var c := Pasillo.new()
	if ayuda: c.vel = 6.0
	_lienzo(s, c, "¡Ya vienen! Corre a tu puerta", "Toca a la izquierda o a la derecha para cambiar de lado. Esquiva las cosas, choca las manos.")
	if s.auto:
		var f := func() -> void:
			var foto := false
			while is_instance_valid(c) and c.is_processing():
				if JuegosAno.piloto() == "bien":
					var peligro := [0, 0, 0]
					for q in c.cosas:
						if q[2] == 0 and q[0] > c.dist - 0.5 and q[0] < c.dist + 11.0: peligro[q[1]] = 1
					if peligro[c.carril] == 1:
						for k in [1, 0, 2]:
							if peligro[k] == 0: c.carril = k
				elif JuegosAno.piloto() == "mal": c.carril = int(c.t * 3.0) % 3
				if not foto and c.dist > 90.0:
					foto = true
					await s._foto("pasillo")
				await s.get_tree().process_frame
		f.call()
	await c.fin
	var r := c.nota()
	var g := c.golpes
	c.queue_free()
	_dice(s, "pasillo", r, "golpes %d" % g)
	return r

# ================================================================ una noche para pasar la revision

const TAREAS := [["Calefacción", 3, "máquinas"], ["Detectores de humo", 2, "cables"], ["Salida de emergencia", 2, "fuerza"], ["Cocina", 2, "cocina"], ["Papeles y permisos", 2, "papeles"]]
const MANOS := {"walter": ["Walter", "máquinas"], "kai": ["Kai", "cables"], "jiwoo": ["Ji-woo", "fuerza"], "camila": ["Camila", "cocina"], "zara": ["Zara", "papeles"], "theo": ["Theo", "fuerza"], "eleanor": ["Eleanor", "papeles"], "rosario": ["Rosario", "cocina"], "mateo": ["Mateo", "cables"], "ravi": ["Ravi", "papeles"], "daniel": ["Daniel", "fuerza"], "plomero": ["Un plomero", "máquinas"], "dede": ["Dede", "cocina"], "tomasz": ["Tomasz", "cables"], "odette": ["Odette", "fuerza"], "marcus": ["Marcus", "papeles"], "pris": ["Pris", "fuerza"], "petra": ["Petra", "papeles"], "basil": ["Basil", "cocina"], "hana": ["Hana", "papeles"]}

## gente: ids de quienes si llegaron. Cada tarea tarda lo que dice; con quien no sabe, el doble. Todos trabajan a la vez.
static func una_noche(s: Semestre, gente: Array, ayuda := false) -> Dictionary:
	var pone := {}          # id -> tarea
	var sel := [""]
	var listo := [false]
	const HORAS := 5.0
	var estado := func(k: int) -> Array:
		var fuerza := 0.0
		for id in pone:
			if pone[id] == k:
				fuerza += 1.0 if MANOS[id][1] == TAREAS[k][2] else 0.5
		fuerza += 0.5 if k == 4 else 0.0     # tu tambien ayudas, con los papeles
		return [fuerza > 0.0 and TAREAS[k][1] * 2.0 / fuerza <= HORAS + (1.0 if ayuda else 0.0), TAREAS[k][1] * 2.0 / maxf(0.01, fuerza)]
	var vb := s._velo()
	s._texto(vb, "Son las once de la noche. La revisión es a las ocho", 28)
	s._texto(vb, "Toca a alguien y luego una tarea. Cada quien rinde el doble en lo que sabe. Hacen falta cuatro de cinco.", 17, Color("ffe3a8"))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	vb.add_child(g)
	var gb := {}
	var tb := []
	var pinta := func() -> void:
		for id in gb:
			var en: int = pone.get(id, -1)
			gb[id].text = "%s  (%s)\n%s" % [MANOS[id][0], MANOS[id][1], TAREAS[en][0] if en >= 0 else "libre"]
			for e in ["normal", "hover", "pressed"]:
				gb[id].add_theme_stylebox_override(e, Interfaz.caja(Color("4b3a1c") if sel[0] == id else (Color("33422f") if en >= 0 else Color("2b211c")), 8, Interfaz.LATON if sel[0] == id else Color("6b5138"), 3 if sel[0] == id else 1, 6))
		for k in TAREAS.size():
			var z: Array = estado.call(k)
			tb[k].text = "%s  (%s)\n%s" % [TAREAS[k][0], TAREAS[k][2], "lista a tiempo" if z[0] else ("no da tiempo" if z[1] < 100.0 else "sin nadie")]
			for e in ["normal", "hover", "pressed"]:
				tb[k].add_theme_stylebox_override(e, Interfaz.caja(Color("2f5a3c") if z[0] else Color("5a2f2a"), 8, Color(1, 1, 1, 0.2), 1, 6))
	for id in gente:
		var b := s.ui.boton("", func():
			sel[0] = id
			pinta.call(), 16)
		b.custom_minimum_size = Vector2(198, 64)
		g.add_child(b)
		gb[id] = b
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)
	for k in TAREAS.size():
		var b := s.ui.boton("", func():
			if sel[0] != "":
				pone[sel[0]] = k
				sel[0] = ""
				s.ui.suena("martillo", -14)
				pinta.call(), 15)
		b.custom_minimum_size = Vector2(158, 80)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hb.add_child(b)
		tb.append(b)
	vb.add_child(s.ui.boton("A trabajar", func(): listo[0] = true, 21))
	pinta.call()
	if s.auto:
		if JuegosAno.piloto() != "nada":
			for id in gente:
				for k in TAREAS.size():
					if (MANOS[id][1] == TAREAS[k][2]) == (JuegosAno.piloto() == "bien"):
						pone[id] = k
						break
			if JuegosAno.piloto() == "bien":
				# lo que sobra se manda a lo que no alcanza
				for k in TAREAS.size():
					if not estado.call(k)[0]:
						for id in gente:
							var suya: int = pone[id]
							pone[id] = k
							if estado.call(suya)[0]: break
							pone[id] = suya
			pinta.call()
		await s.get_tree().create_timer(0.2).timeout
		await s._foto("noche")
		listo[0] = true
	while not listo[0]:
		await s.get_tree().process_frame
	s._cerrar()
	var bien := 0
	var faltan := []
	for k in TAREAS.size():
		if estado.call(k)[0]: bien += 1
		else: faltan.append(TAREAS[k][0])
	_dice(s, "noche", bien / 5.0, "gente %d listas %d" % [gente.size(), bien])
	return {"r": bien / 5.0, "pasa": bien >= 4, "faltan": faltan}

# ================================================================ el recuerdo: escribe mientras no te ven

class Recuerdo extends Control:
	var texto := ""
	var van := 0.0
	var t := 0.0
	var toca := false
	var mira := 0.0          # 0 de espaldas, 1 volteando a verte
	var sig := 2.6
	var avisa := 0.0
	var visto := 0
	var lugar := 0
	var fuente: Font
	var lento := false
	signal fin
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton: toca = ev.pressed
	func _process(dt: float) -> void:
		t += dt
		sig -= dt
		if sig <= 0.0:
			if avisa <= 0.0 and mira == 0.0:
				avisa = 1.3 if lento else 0.85
				sig = avisa
			elif mira == 0.0:
				avisa = 0.0
				mira = 1.0
				sig = 1.5
			else:
				mira = 0.0
				sig = 2.0 + fposmod(t * 1.7, 2.1)
		if toca and mira == 0.0:
			van = minf(texto.length(), van + dt * 17.0)
		elif toca and mira > 0.0 and sig < 1.25:
			visto += 1
			toca = false
			van = maxf(0.0, van - 14.0)
		if van >= texto.length():
			set_process(false)
			fin.emit()
		queue_redraw()
	func _draw() -> void:
		var piel := Color("c99a78")
		draw_rect(Rect2(Vector2.ZERO, size), [Color("2c3a34"), Color("33414c"), Color("3a332c")][lugar])
		draw_rect(Rect2(0, size.y * 0.58, size.x, size.y * 0.42), [Color("5a4632"), Color("8a969c"), Color("4c4238")][lugar])
		var c := Vector2(size.x * 0.70, size.y * 0.34)
		if lugar == 0:
			draw_rect(Rect2(size.x * 0.46, size.y * 0.13, size.x * 0.48, size.y * 0.33), Color("1f4a3a"))
			draw_rect(Rect2(size.x * 0.46, size.y * 0.13, size.x * 0.48, size.y * 0.33), Color("8a6a44"), false, 8)
			draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.54, size.y * 0.42), Vector2(size.x * 0.54, size.y * 0.24), Vector2(size.x * 0.553, size.y * 0.19), Vector2(size.x * 0.566, size.y * 0.24), Vector2(size.x * 0.566, size.y * 0.42)]), Color(1, 1, 1, 0.7))
		elif lugar == 1:
			for i in 3: draw_rect(Rect2(size.x * (0.46 + i * 0.17), size.y * 0.14, size.x * 0.14, size.y * 0.32), Color("dfe8ea"))
			draw_rect(Rect2(size.x * 0.46, size.y * 0.29, size.x * 0.48, 5), Color("7f9aa6"))
		else:
			for i in 9: draw_rect(Rect2(size.x * 0.47 + i * size.x * 0.05, size.y * 0.13, 7, size.y * 0.33), Color("8d8f8c"))
		var g := mira
		draw_colored_polygon(PackedVector2Array([c + Vector2(-62, 210), c + Vector2(-54, 62), c + Vector2(-24, 44), c + Vector2(24, 44), c + Vector2(54, 62), c + Vector2(62, 210)]), Color("8c1f2f"))
		draw_circle(c, 38, piel)
		if g < 0.5:
			draw_circle(c + Vector2(0, -3), 39, Color("2a1c14"))
			draw_line(c + Vector2(50, 80), c + Vector2(88 + sin(t * 6.0) * 7.0, 14 + cos(t * 6.0) * 5.0), Color("8c1f2f"), 24, true)
		else:
			draw_arc(c + Vector2(0, -5), 34, PI, TAU, 26, Color("2a1c14"), 22, true)
			for q in [-13, 13]:
				draw_circle(c + Vector2(q, 3), 5.5, Color.WHITE)
				draw_circle(c + Vector2(q - 1.5, 5), 3.0, Color("1b1410"))
			draw_arc(c + Vector2(0, 12), 9, 0.3, PI - 0.3, 12, Color("6e3a2c"), 3, true)
		if avisa > 0.0:
			draw_string(ThemeDB.fallback_font, c + Vector2(-12, -58), "...", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("ffd98a"))
		var h := Rect2(size.x * 0.06, size.y * 0.50, size.x * 0.44, size.y * 0.42)
		draw_set_transform(h.position, -0.04, Vector2.ONE)
		draw_rect(Rect2(Vector2.ZERO, h.size), Color("f4eedd") if mira == 0.0 or toca else Color("8f8a7c"))
		for i in 9: draw_line(Vector2(0, 44 + i * 30), Vector2(h.size.x, 44 + i * 30), Color(0.45, 0.6, 0.8, 0.4), 1.5)
		draw_multiline_string(fuente, Vector2(18, 38), texto.left(int(van)), HORIZONTAL_ALIGNMENT_LEFT, h.size.x - 36, 24, -1, Color("26304a"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

const RECUERDOS := {
	"cohetes": [0, "Ola. No le digan que les escribi. Cierra la pajina de su unibersidad cuando entramos. Creemos que le da pena quererla. Si no hay lugar yo le doi el mio."],
	"medicina": [1, "Yo escribo todo dos veces porque asi es el turno. Esta la escribo una. Midio cuanto tardamos en comer y nadie se lo pidio. Perdon por la letra, estoy de pie."],
	"derecho": [2, "No le e perdonado todo. Pero vino con un papel que decia que hacer el primer dia, el segundo y el tercero. Dejenlo entrar. A la unibersidad, digo. De aqui ya sali."]}

static func recuerdo(s: Semestre, ruta: String, ayuda := false) -> float:
	var q: Array = RECUERDOS.get(ruta, RECUERDOS.cohetes)
	var c := Recuerdo.new()
	c.lugar = q[0]
	c.texto = q[1]
	c.lento = ayuda
	c.fuente = s.ui.serif
	_lienzo(s, c, "Escribe mientras no voltea", "Mantén el dedo para escribir. Suelta cuando salgan los tres puntos.")
	if s.auto:
		var f := func() -> void:
			var foto := false
			while is_instance_valid(c) and c.is_processing():
				match JuegosAno.piloto():
					"bien": c.toca = c.mira == 0.0 and c.avisa <= 0.0
					"mal": c.toca = true
					"nada": c.van += s.get_process_delta_time() * 40.0
				if not foto and c.van > 70.0:
					foto = true
					await s._foto("recuerdo")
				await s.get_tree().process_frame
		f.call()
	await c.fin
	var r := clampf(1.0 - c.visto * 0.12, 0.0, 1.0)
	c.queue_free()
	_dice(s, "recuerdo", r, "te vio %d" % c.visto)
	return r

# ================================================================ la carta para Mateo

## frases: [texto, clave]. Solo cosas que de verdad pasaron en tu partida.
static func carta(s: Semestre, frases: Array, ayuda := false) -> Array:
	var van := []
	var listo := [false]
	var n := mini(4, frases.size())
	while not listo[0]:
		var vb := s._velo()
		s._texto(vb, "A quien lea la solicitud de Mateo", 28)
		s._texto(vb, "Escoge %d cosas. Solo hay lo que de verdad pasó." % n, 18, Color("ffe3a8"))
		var hoja := PanelContainer.new()
		hoja.add_theme_stylebox_override("panel", Interfaz.caja(Color("f4eedd"), 4, Color("cbbb98"), 2, 16))
		vb.add_child(hoja)
		var tx := s.ui.etiqueta("\n".join(van.map(func(i): return Partida.texto(frases[i][0]))) if not van.is_empty() else " ", 20, Color("26304a"))
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size = Vector2(780, 120)
		tx.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		hoja.add_child(tx)
		var r := [-1]
		for i in frases.size():
			if i in van: continue
			var b := s.ui.boton(Partida.texto(frases[i][0]), func(): r[0] = i, 17)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size.x = 810
			vb.add_child(b)
		if s.auto:
			await s.get_tree().create_timer(0.15).timeout
			if van.size() == 2: await s._foto("carta")
			for i in frases.size():
				if not i in van: r[0] = i
		while r[0] < 0:
			await s.get_tree().process_frame
		s._cerrar()
		van.append(r[0])
		s.ui.suena("letra", -14)
		listo[0] = van.size() >= n
	_dice(s, "carta", 1.0, "frases %d de %d" % [n, frases.size()])
	return van.map(func(i): return frases[i])
