extends RefCounted
class_name Materias
## Una actividad distinta para cada materia. Devuelven 0..1. ay = con ayuda (tercera vez)

const NOMBRE := {"expos20": "Lo que sí prueba", "cs50": "Ordenar con pocos cambios", "math21a": "Bajar la colina a ciegas", "physics15a": "El mismo tiro en otro planeta", "physics15b": "Que prenda el foco",
	"ls1a": "Una gota de más", "ls1b": "La camada", "ec10a": "¿A cuánto lo vendes?", "ec10b": "El freno que tarda", "stat110": "¿De qué bolsa salió?", "gov20": "Juntar sesenta y uno",
	"etica": "Lo que dijiste hace un minuto", "aleman": "El verbo va segundo", "filosofia": "Uno de ellos miente", "historia": "El documento falso", "cs32": "Que quepa todo", "math21b": "Girar, voltear, estirar"}

static func hay(id: String) -> bool:
	return NOMBRE.has(id)

static func jugar(s: Semestre, id: String, ay := false) -> float:
	var r: float = await Callable(Materias, id).call(s, ay)
	r = clampf(r, 0.0, 1.0)
	if s.auto:
		print("MATERIA ", id, " ", JuegosAno.piloto(), " = ", snappedf(r, 0.01))
	return r

static func _bien() -> bool:
	return JuegosAno.piloto() == "bien"

static func _espera(s: Semestre) -> Signal:
	return s.get_tree().process_frame

## Dibujo generico: el lienzo llama a "pinta" y avisa los toques
class Lona extends Control:
	var pinta: Callable
	var toca: Callable
	var arrastra: Callable
	var suelta: Callable
	var t := 0.0
	var f: Font
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed and toca.is_valid(): toca.call(ev.position)
			elif not ev.pressed and suelta.is_valid(): suelta.call(ev.position)
		elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT and arrastra.is_valid(): arrastra.call(ev.position)
	func _draw() -> void:
		pinta.call(self)
	func txt(p: Vector2, t2: String, tam := 22, c := Color("efe4cf"), w := 400.0) -> void:
		draw_string(f, p - Vector2(w / 2, 0), t2, HORIZONTAL_ALIGNMENT_CENTER, w, tam, c)

static func _lona(s: Semestre, titulo: String, ayuda: String, pinta: Callable) -> Lona:
	var c := Lona.new()
	c.f = s.ui.serif
	c.pinta = pinta
	JuegosFin._lienzo(s, c, titulo, ayuda)
	return c

static func _boton(s: Semestre, c: Control, t: String, x: float, y: float, f: Callable, w := 200.0) -> Button:
	var b := s.ui.boton(t, f, 22)
	c.add_child(b)
	b.custom_minimum_size = Vector2(w, 66)
	b.position = Vector2(s.ui.raiz.size.x * x - w / 2, s.ui.raiz.size.y * y)
	return b

static func _foto(s: Semestre, id: String) -> void:
	if s.auto:
		await s.get_tree().create_timer(0.25).timeout
		await s._foto("mat_" + id)

# ================================================================ escoger varias

static func _varias(s: Semestre, titulo: String, ayuda: String, texto: String, ops: Array, bien: Array, n: int, id: String) -> Array:
	var sel := []
	var ya := [false]
	var vb := s._velo()
	s._texto(vb, titulo, 28)
	s._texto(vb, ayuda, 17, Color("ffe3a8"))
	s._texto(vb, texto, 22)
	var bs := []
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	vb.add_child(g)
	var pinta := func() -> void:
		for i in bs.size():
			for e in ["normal", "hover", "pressed"]:
				bs[i].add_theme_stylebox_override(e, Interfaz.caja(Color("4b3a1c") if i in sel else Color("2b211c"), 8, Interfaz.LATON if i in sel else Color(1, 1, 1, 0.15), 1, 10))
	for i in ops.size():
		var b := s.ui.boton(ops[i], func():
			if i in sel: sel.erase(i)
			elif sel.size() < n: sel.append(i)
			pinta.call(), 18)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(410, 74)
		g.add_child(b)
		bs.append(b)
	pinta.call()
	vb.add_child(s.ui.boton("Listo", func(): ya[0] = sel.size() == n, 21))
	if s.auto:
		if JuegosAno.piloto() != "nada": sel.append_array(bien if _bien() else range(ops.size()).filter(func(i): return not i in bien).slice(0, n))
		pinta.call()
		await _foto(s, id)
		ya[0] = true
	while not ya[0]:
		await _espera(s)
	s._cerrar()
	return sel

static func expos20(s: Semestre, ay := false) -> float:
	var l := [["Tesis: \"El narrador del cuento miente, y lo hace para que lo perdonen.\"", ["Dice que esa noche llovía. Antes dijo que se veía la luna.", "El cuento tiene doce páginas.", "Pide perdón antes de contar qué hizo.", "El autor nació en un puerto.", "Cambia la hora cada vez que habla de su hermano.", "Es un cuento muy conocido."], [0, 2, 4]],
		["Tesis: \"La ciudad cambió sus calles pensando en los coches, no en la gente.\"", ["Quitaron las bancas para hacer un carril más.", "La ciudad tiene un río.", "El semáforo da 9 segundos para cruzar seis carriles.", "El alcalde usa lentes.", "Cerraron la escuela que no tenía estacionamiento.", "Hay muchos taxis amarillos."], [0, 2, 4]]]
	var p := 0.0
	for q in l:
		var r := await _varias(s, "Lo que sí prueba", "Escoge las tres que apoyan la tesis. Las otras solo hablan del tema.", q[0], q[1], q[2], 3, "expos20")
		p += r.filter(func(i): return i in q[2]).size() / 6.0
	return p

static func gov20(s: Semestre, ay := false) -> float:
	var part := [["Verdes", 14], ["Campo", 23], ["Obrero", 31], ["Liberal", 20], ["Orden", 27], ["Costa", 6]]
	var no := [["Verdes", "Campo"], ["Obrero", "Orden"], ["Verdes", "Orden"], ["Liberal", "Obrero"]]
	var sel := []
	var ya := [false]
	var c: Lona = _lona(s, "Juntar sesenta y uno", "Son 121 lugares y necesitas 61. Toca partidos para sumarlos. Los unidos con rojo no se sientan juntos.", func(x: Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("1b2028"))
		var pos := func(i: int) -> Vector2: return Vector2(x.size.x * (0.2 + 0.3 * (i % 3)), x.size.y * (0.36 + 0.30 * floorf(i / 3.0)))
		for q in no:
			var a := part.find(part.filter(func(z): return z[0] == q[0])[0])
			var b := part.find(part.filter(func(z): return z[0] == q[1])[0])
			x.draw_line(pos.call(a), pos.call(b), Color("d8412f") if a in sel and b in sel else Color("d8412f", 0.4), 6 if a in sel and b in sel else 3, true)
		var t := 0
		for i in part.size():
			var on: bool = i in sel
			t += part[i][1] if on else 0
			x.draw_circle(pos.call(i), 34 + part[i][1] * 1.3, Color("c9a24a") if on else Color("3a4456"))
			x.txt(pos.call(i) + Vector2(0, -2), part[i][0], 23, Color("1b1410") if on else Color("efe4cf"))
			x.txt(pos.call(i) + Vector2(0, 24), str(part[i][1]), 21, Color("1b1410") if on else Color("efe4cf"))
		x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.93), "Llevas %d de 61" % t, 28))
	c.toca = func(p: Vector2):
		for i in part.size():
			if p.distance_to(Vector2(c.size.x * (0.2 + 0.3 * (i % 3)), c.size.y * (0.36 + 0.30 * floorf(i / 3.0)))) < 80:
				if i in sel: sel.erase(i)
				else: sel.append(i)
	_boton(s, c, "Votar", 0.88, 0.84, func(): ya[0] = true)
	if s.auto:
		if JuegosAno.piloto() != "nada": sel.append_array([1, 4, 3] if _bien() else [2, 4])
		await _foto(s, "gov20")
		ya[0] = true
	while not ya[0]:
		await _espera(s)
	var t := 0
	for i in sel: t += part[i][1]
	var pleito := no.filter(func(q): return sel.any(func(i): return part[i][0] == q[0]) and sel.any(func(i): return part[i][0] == q[1])).size()
	c.queue_free()
	if not s.auto: await s._aviso("Hay gobierno" if t >= 61 and pleito == 0 else "No hay gobierno", "Sumaste %d. %s" % [t, "Se odian en público y firman en privado." if pleito == 0 else "Dos de los tuyos no se sientan en la misma mesa."])
	return (0.6 if t >= 61 else t / 122.0) + (0.4 if pleito == 0 and t >= 61 else 0.0)

# ================================================================ cs50: ordenar

static func cs50(s: Semestre, ay := false) -> float:
	var v := [5, 2, 6, 1, 4, 3]
	var minimo := 0
	for i in v.size():
		for j in range(i + 1, v.size()): minimo += int(v[i] > v[j])
	var n := [0]
	var c := _lona(s, "Ordenar con pocos cambios", "Toca entre dos columnas vecinas para cambiarlas. Déjalas de chica a grande. Se puede en %d." % minimo, func(x: Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("171d1b"))
		var w := x.size.x * 0.12
		for i in v.size():
			var h: float = x.size.y * 0.09 * v[i]
			var q := Vector2(x.size.x * 0.14 + i * w, x.size.y * 0.84)
			x.draw_style_box(Interfaz.caja(Color("7fb069") if v[i] == i + 1 else Color("5d7f8c"), 8), Rect2(q.x + 8, q.y - h, w - 16, h))
			x.txt(q + Vector2(w / 2, 34), str(v[i]), 26)
			if i < v.size() - 1: x.draw_circle(q + Vector2(w, -x.size.y * 0.61), 15, Color("ffd98a", 0.8))
		x.txt(Vector2(x.size.x * 0.88, x.size.y * 0.3), "%d cambios" % n[0], 26))
	var cambia := func(i: int) -> void:
		var z = v[i]
		v[i] = v[i + 1]
		v[i + 1] = z
		n[0] += 1
		s.ui.suena("toque", -10)
	c.toca = func(p: Vector2):
		var i := int(round((p.x - c.size.x * 0.14) / (c.size.x * 0.12))) - 1
		if i >= 0 and i < v.size() - 1: cambia.call(i)
	var lim := minimo * (4 if ay else 3)
	if s.auto: await _foto(s, "cs50")
	while n[0] < lim:
		var ok := true
		for i in v.size(): ok = ok and v[i] == i + 1
		if ok: break
		if s.auto:
			if JuegosAno.piloto() == "nada": break
			var antes: int = n[0]
			for i in v.size() - 1:
				if (v[i] > v[i + 1]) == _bien():
					cambia.call(i)
					break
			if n[0] == antes: break
			await s.get_tree().create_timer(0.05).timeout
		await _espera(s)
	var bien := 0
	for i in v.size(): bien += int(v[i] == i + 1)
	await s.get_tree().create_timer(0.4).timeout
	c.queue_free()
	return (1.0 if bien == 6 else 0.0) - maxf(0.0, n[0] - minimo) * 0.06

# ================================================================ math21a: bajar la colina con la pura pendiente

static func math21a(s: Semestre, ay := false) -> float:
	var alt := func(p: Vector2) -> float: return 1.0 - 0.85 * exp(-p.distance_squared_to(Vector2(0.76, 0.66)) * 9.0) - 0.42 * exp(-p.distance_squared_to(Vector2(0.30, 0.74)) * 22.0)
	var rec := [Vector2(0.24, 0.26)]
	var c := _lona(s, "Bajar la colina a ciegas", "Toca hacia dónde dar el paso. La flecha dice para dónde baja aquí, nada más aquí. Tienes 9 pasos.", func(x: Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("20261d"))
		var a := func(p: Vector2) -> Vector2: return Vector2(x.size.x * (0.1 + 0.8 * p.x), x.size.y * (0.16 + 0.8 * p.y))
		if ay:
			for i in 30:
				for j in 16:
					var q := Vector2(i / 29.0, j / 15.0)
					x.draw_circle(a.call(q), 13, Color("5b7f4a").lerp(Color("d9c08a"), alt.call(q)))
		for i in rec.size():
			if i > 0: x.draw_line(a.call(rec[i - 1]), a.call(rec[i]), Color("ffd98a"), 4, true)
			x.draw_circle(a.call(rec[i]), 9, Color("5b9f4a").lerp(Color("e06a3a"), alt.call(rec[i])))
			x.txt(a.call(rec[i]) + Vector2(0, -16), "%d m" % int(alt.call(rec[i]) * 100), 18)
		var p: Vector2 = rec.back()
		var g := -Vector2(alt.call(p + Vector2(0.01, 0)) - alt.call(p - Vector2(0.01, 0)), alt.call(p + Vector2(0, 0.01)) - alt.call(p - Vector2(0, 0.01))) / 0.02
		var u: Vector2 = a.call(p)
		var e := u + g.normalized() * (26.0 + minf(120.0, g.length() * 48.0))
		x.draw_line(u, e, Color.WHITE, 5, true)
		x.draw_circle(e, 8, Color.WHITE)
		x.txt(Vector2(x.size.x * 0.9, x.size.y * 0.94), "Quedan %d" % (10 - rec.size()), 24))
	var paso := func(p: Vector2) -> void:
		var q: Vector2 = rec.back()
		rec.append((q + (p - q).limit_length(0.17)).clamp(Vector2.ZERO, Vector2.ONE))
		s.ui.suena("toque", -12)
	c.toca = func(p: Vector2): paso.call(Vector2((p.x / c.size.x - 0.1) / 0.8, (p.y / c.size.y - 0.16) / 0.8))
	while rec.size() < 10:
		if s.auto:
			if JuegosAno.piloto() == "nada": break
			paso.call(Vector2(0.76, 0.66) if _bien() else Vector2(0.0, 0.0))
			if rec.size() == 5: await _foto(s, "math21a")
		if alt.call(rec.back()) < 0.17: break
		await _espera(s)
	var h: float = alt.call(rec.back())
	await s.get_tree().create_timer(0.7).timeout
	c.queue_free()
	return clampf((1.0 - h) / 0.80, 0.0, 1.0) if h < 0.4 else (1.0 - h) * 0.6

# ================================================================ physics15a: el tiro con otra gravedad

static func physics15a(s: Semestre, ay := false) -> float:
	var mun := [["La Tierra", 9.8, Color("6f9fc8"), Color("5f7f3c")], ["La Luna", 1.6, Color("0c0d12"), Color("8a8a90")], ["Júpiter", 24.8, Color("b08a62"), Color("7a5a3f")]]
	var e := {"k": 0, "mira": Vector2(120, -120), "p": Vector2.ZERO, "v": Vector2.ZERO, "vuela": false, "bien": 0, "tiros": 0, "rastro": []}
	var meta := [30.0, 62.0, 17.0]
	var esc := func(x: Lona) -> float: return x.size.x * 0.82 / 74.0
	var ori := func(x: Lona) -> Vector2: return Vector2(x.size.x * 0.08, x.size.y * 0.84)
	var c := _lona(s, "El mismo tiro en otro planeta", "Arrastra para apuntar y suelta para tirar. La misma fuerza llega distinto según qué tanto jale el planeta.", func(x: Lona):
		var m: Array = mun[mini(e.k, 2)]
		x.draw_rect(Rect2(Vector2.ZERO, x.size), m[2])
		x.draw_rect(Rect2(0, x.size.y * 0.84, x.size.x, x.size.y), m[3])
		var o: Vector2 = ori.call(x)
		var u: float = esc.call(x)
		var gx: float = o.x + meta[mini(e.k, 2)] * u
		x.draw_rect(Rect2(gx - 46, o.y - 34, 92, 34), Color("a51c30"))
		x.draw_rect(Rect2(gx - 38, o.y - 34, 76, 8), Color("1b1410"))
		x.draw_circle(o + Vector2(0, -14), 15, Color("efe4cf"))
		if not e.vuela:
			x.draw_line(o + Vector2(0, -14), o + Vector2(0, -14) + e.mira, Color("ffe08a"), 7, true)
			x.draw_circle(o + Vector2(0, -14) + e.mira, 17, Color("ffe08a"))
		for q in e.rastro: x.draw_circle(o + Vector2(q.x, -q.y) * u + Vector2(0, -14), 3, Color(1, 1, 1, 0.5))
		x.draw_circle(o + Vector2(e.p.x, -e.p.y) * u + Vector2(0, -14), 11, Color("ff9a3c"))
		x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.24), "%s   ·   jala %.1f" % [m[0], m[1]], 30)
		x.txt(Vector2(x.size.x * 0.86, x.size.y * 0.24), "Tiro %d de 3" % (e.tiros + 1), 22))
	var tira := func() -> void:
		if e.vuela: return
		e.v = Vector2(e.mira.x, -e.mira.y) * 0.105
		e.p = Vector2.ZERO
		e.rastro = []
		e.vuela = true
	c.arrastra = func(p: Vector2): if not e.vuela: e.mira = (p - ori.call(c) - Vector2(0, -14)).limit_length(230).clamp(Vector2(4, -230), Vector2(230, 0))
	c.toca = c.arrastra
	c.suelta = func(_p): tira.call()
	if s.auto: await _foto(s, "physics15a")
	while e.k < 3:
		if not e.vuela and s.auto:
			var g: float = mun[e.k][1]
			var vel := sqrt(meta[e.k] * g) / 0.105 / sqrt(2.0) * (1.0 if _bien() else 0.4)
			e.mira = Vector2(vel, -vel) if JuegosAno.piloto() != "nada" else Vector2(8, -8)
			tira.call()
		await _espera(s)
		if e.vuela:
			var dt := minf(0.04, s.get_process_delta_time()) * 2.2
			for z in 4:
				e.v.y -= mun[e.k][1] * dt / 4.0
				e.p += e.v * dt / 4.0
			e.rastro.append(e.p)
			if e.p.y <= 0.0 and e.v.y < 0.0:
				e.vuela = false
				e.tiros += 1
				var ok: bool = absf(e.p.x - meta[e.k]) < (6.0 if ay else 3.4)
				s.ui.suena("aplauso" if ok else "mal", -14)
				await s.get_tree().create_timer(0.05 if s.auto else 0.7).timeout
				if ok:
					e.bien += 1.0 - (e.tiros - 1) * 0.2
				if ok or e.tiros >= 3:
					e.k += 1
					e.tiros = 0
					e.p = Vector2.ZERO
					e.rastro = []
	c.queue_free()
	return e.bien / 3.0

# ================================================================ physics15b: circuito

static func physics15b(s: Semestre, ay := false) -> float:
	# A: en serie con el foco; B y C en paralelo; D es un corto: si se cierra, truena
	var on := [false, false, false, false]
	var ya := [false]
	var c := _lona(s, "Que prenda el foco", "Toca los interruptores. La corriente tiene que salir de la pila, pasar por el foco y regresar. Si se va por el atajo, truena.", func(x: Lona):
		var W := x.size.x
		var H := x.size.y
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("16211c"))
		var corto: bool = on[3] and on[0]
		var luz: bool = on[0] and (on[1] or on[2]) and not on[3]
		var k := Color("ffd24a") if luz else (Color("ff5a3a") if corto else Color("8a9a8c"))
		var P := {"p1": Vector2(W * .14, H * .42), "p2": Vector2(W * .14, H * .66), "a": Vector2(W * .14, H * .26), "b": Vector2(W * .42, H * .26), "c": Vector2(W * .42, H * .42), "d": Vector2(W * .66, H * .26), "e": Vector2(W * .66, H * .42), "f": Vector2(W * .84, H * .26), "g": Vector2(W * .84, H * .86), "h": Vector2(W * .14, H * .86), "i": Vector2(W * .42, H * .86)}
		for q in [["p1", "a"], ["a", "b"], ["b", "d"], ["b", "c"], ["c", "e"], ["e", "d"], ["d", "f"], ["f", "g"], ["g", "h"], ["h", "p2"], ["c", "i"]]:
			x.draw_line(P[q[0]], P[q[1]], k if luz or corto else Color("8a9a8c"), 6, true)
		x.draw_rect(Rect2(P.p1.x - 34, P.p1.y, 68, P.p2.y - P.p1.y), Color("2f6a4a"))
		x.txt(P.p1 + Vector2(0, 40), "+", 30)
		x.txt(P.p1 + Vector2(0, 66), "Pila", 22)
		var fo := Vector2(W * .84, H * .56)
		if luz:
			for q in 3: x.draw_circle(fo, 110 - q * 26, Color(1, 0.85, 0.4, 0.16))
		x.draw_circle(fo, 44, Color("fff0b0") if luz else Color("3a4038"))
		x.draw_arc(fo, 44, 0, TAU, 40, Color("e8e2d2"), 4, true)
		for i in 4:
			var q: Vector2 = [Vector2(W * .28, H * .26), Vector2(W * .54, H * .26), Vector2(W * .54, H * .42), Vector2(W * .42, H * .64)][i]
			x.draw_circle(q, 40, Color("16211c"))
			x.draw_arc(q, 40, 0, TAU, 40, Color("ffd98a"), 3, true)
			var u := Vector2(28, 0) if i < 3 else Vector2(0, 28)
			x.draw_line(q - u, q + (u if on[i] else u.rotated(-0.8)), Color("fff2cf"), 7, true)
		if corto: x.txt(Vector2(W * .55, H * .56), "¡Corto! Se fue por el atajo", 28, Color("ff8a6a")))
	c.toca = func(p: Vector2):
		for i in 4:
			if p.distance_to([Vector2(c.size.x * .28, c.size.y * .26), Vector2(c.size.x * .54, c.size.y * .26), Vector2(c.size.x * .54, c.size.y * .42), Vector2(c.size.x * .42, c.size.y * .64)][i]) < 60:
				on[i] = not on[i]
				s.ui.suena("toque", -8)
	_boton(s, c, "Así queda", 0.62, 0.90, func(): ya[0] = true)
	if s.auto:
		if _bien(): on[0] = true; on[1] = true
		elif JuegosAno.piloto() == "mal": on[0] = true; on[3] = true
		await _foto(s, "physics15b")
		ya[0] = true
	while not ya[0]:
		await _espera(s)
	c.queue_free()
	var r1 := 0.5 if on[0] and (on[1] or on[2]) and not on[3] else 0.0
	# la segunda parte: que siga prendido aunque se rompa uno
	var i := await JuegosClub._elige(s, "Y si se afloja un cable", "El de en medio y el de abajo van por caminos distintos hacia el foco.", "Cierras los dos caminos y uno se afloja. ¿Qué pasa?", ["Se apaga todo", "Sigue prendido por el otro camino", "Truena"], 1, 0.0, 1)
	return r1 + (0.5 if i == 1 else 0.0)

# ================================================================ ls1a: titulacion

static func ls1a(s: Semestre, ay := false) -> float:
	var e := {"ml": 0.0, "abre": false, "ya": false, "gotas": []}
	var meta := 24.0
	var c := _lona(s, "Una gota de más", "Deja el dedo en la llave para que gotee. Suéltala cuando quede rosa claro. Rosa fuerte ya te pasaste.", func(x: Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("dfe6e4"))
		x.draw_rect(Rect2(0, x.size.y * 0.90, x.size.x, x.size.y), Color("3a4a4a"))
		var m := x.size.x * 0.4
		var y := x.size.y
		x.draw_rect(Rect2(m - 15, y * 0.17, 30, y * 0.34), Color(1, 1, 1, 0.9))
		x.draw_rect(Rect2(m - 11, y * (0.18 + 0.30 * e.ml / 40.0), 22, y * (0.33 - 0.30 * e.ml / 40.0)), Color("9fc4d8"))
		for i in 9: x.draw_line(Vector2(m + 15, y * (0.18 + i * 0.0375)), Vector2(m + 27, y * (0.18 + i * 0.0375)), Color("3a4a4a"), 2)
		x.draw_circle(Vector2(m, y * 0.53), 17, Color("c0703a") if e.abre else Color("5a6a6a"))
		for g in e.gotas: x.draw_circle(Vector2(m, g), 6, Color("9fc4d8"))
		var k := clampf((e.ml - meta + 0.7) / 2.2, 0.0, 1.0)
		if e.abre and e.ml > meta - 7.0: k = maxf(k, 0.12 + 0.14 * sin(x.t * 9.0))
		var col := Color("eef3f2").lerp(Color("f6b6d0"), minf(1.0, k * 2.2)).lerp(Color("c21a72"), maxf(0.0, k * 1.8 - 0.8))
		x.draw_colored_polygon(PackedVector2Array([Vector2(m - 26, y * 0.62), Vector2(m + 26, y * 0.62), Vector2(m + 120, y * 0.89), Vector2(m - 120, y * 0.89)]), Color(1, 1, 1, 0.75))
		x.draw_colored_polygon(PackedVector2Array([Vector2(m - 62, y * 0.73), Vector2(m + 62, y * 0.73), Vector2(m + 114, y * 0.88), Vector2(m - 114, y * 0.88)]), col)
		x.txt(Vector2(x.size.x * 0.72, y * 0.5), "%.1f ml" % e.ml, 40, Color("2a3a3a")))
	c.toca = func(_p): e.abre = true
	c.suelta = func(_p): e.abre = false
	_boton(s, c, "Ya quedó", 0.78, 0.78, func(): e.ya = true)
	if s.auto: await _foto(s, "ls1a")
	var g := 0.0
	while not e.ya and c.t < 60.0:
		await _espera(s)
		var dt := s.get_process_delta_time()
		if s.auto:
			e.abre = JuegosAno.piloto() != "nada" and e.ml < (meta if _bien() else 33.0)
			if not e.abre: e.ya = true
		if e.abre:
			e.ml = minf(40.0, e.ml + dt * (3.4 if e.ml < meta - 7.0 else (0.8 if ay else 1.5)))
			g += dt
			if g > 0.22:
				g = 0.0
				e.gotas.append(c.size.y * 0.56)
		e.gotas = e.gotas.map(func(q): return q + dt * 420.0).filter(func(q): return q < c.size.y * 0.74)
	var dif: float = absf(e.ml - meta - 0.35)
	c.queue_free()
	return 1.0 - maxf(0.0, dif - 0.5) * 0.35

# ================================================================ ls1b: la camada

static func ls1b(s: Semestre, ay := false) -> float:
	var total := 0.0
	var G := ["NN", "Nc", "cc"]
	for q in [["Que la mitad salga café.", 2], ["Que los cuatro salgan negros, con papás de distinto color.", 0], ["Que salga uno café de cada cuatro.", 1]]:
		var pa := [0, 0]
		var ya := [false]
		var c := _lona(s, "La camada", "Negro (N) tapa a café (c). Toca a los papás para cambiarlos hasta lograr lo que se pide.", func(x: Lona):
			x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("e8dcc4"))
			x.draw_rect(Rect2(0, 0, x.size.x, 96), Color("2a1d16"))
			x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.24), q[0], 30, Color("2a1d16"), 900)
			var perro := func(p: Vector2, r: float, g: String) -> void:
				var co := Color("2b2522") if "N" in g else Color("8a5a34")
				for z in [-1.0, 1.0]: x.draw_circle(p + Vector2(z * r * 0.85, -r * 0.35), r * 0.42, co.darkened(0.25))
				x.draw_circle(p, r, co)
				for z in [-1.0, 1.0]: x.draw_circle(p + Vector2(z * r * 0.36, -r * 0.12), r * 0.12, Color.WHITE)
				x.draw_circle(p + Vector2(0, r * 0.32), r * 0.17, Color("120e0c"))
			for k in 2:
				var p := Vector2(x.size.x * (0.16 + 0.14 * k), x.size.y * 0.52)
				perro.call(p, 56.0, G[pa[k]])
				x.txt(p + Vector2(0, 96), G[pa[k]], 30, Color("2a1d16"))
			x.draw_line(Vector2(x.size.x * 0.40, x.size.y * 0.52), Vector2(x.size.x * 0.47, x.size.y * 0.52), Color("2a1d16"), 5)
			for i in 4:
				var g: String = G[pa[0]][i % 2] + G[pa[1]][i / 2]
				var p := Vector2(x.size.x * (0.55 + 0.11 * i), x.size.y * 0.52)
				perro.call(p, 40.0, g)
				x.txt(p + Vector2(0, 80), "Nc" if g == "cN" else g, 24, Color("2a1d16")))
		c.toca = func(p: Vector2):
			for k in 2:
				if p.distance_to(Vector2(c.size.x * (0.16 + 0.14 * k), c.size.y * 0.52)) < 84: pa[k] = (pa[k] + 1) % 3
		_boton(s, c, "Estos papás", 0.5, 0.82, func(): ya[0] = true, 240.0)
		if s.auto:
			var sol: Array = [[1, 2], [0, 2], [1, 1]][[2, 0, 1].find(q[1])]
			if _bien(): pa[0] = sol[0]; pa[1] = sol[1]
			if q[1] == 1: await _foto(s, "ls1b")
			ya[0] = true
		while not ya[0]:
			await _espera(s)
		var caf := 0
		for i in 4: caf += int(G[pa[0]][i % 2] + G[pa[1]][i / 2] == "cc")
		if caf == q[1] and (q[1] != 0 or (pa[0] == 2) != (pa[1] == 2)): total += 1.0 / 3.0
		c.queue_free()
	return total

# ================================================================ ec10a: el precio

static func ec10a(s: Semestre, ay := false) -> float:
	var pr := [6.0]
	var hist := []
	var ya := [false]
	var c := _lona(s, "¿A cuánto lo vendes?", "Vendes limonada seis días. Mueve el precio y mira cuánta gente compra. Quieres ganar más, no vender más.", func(x: Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("8fb8c8"))
		x.draw_rect(Rect2(0, x.size.y * 0.72, x.size.x, x.size.y), Color("7f9a54"))
		x.draw_rect(Rect2(x.size.x * 0.06, x.size.y * 0.46, 230, 150), Color("c0703a"))
		for i in 6: x.draw_rect(Rect2(x.size.x * 0.06 + i * 39 - 4, x.size.y * 0.36, 39, 52), Color("f2efe6") if i % 2 == 0 else Color("a51c30"))
		x.txt(Vector2(x.size.x * 0.06 + 115, x.size.y * 0.60), "$%.2f" % pr[0], 36, Color.WHITE)
		if not hist.is_empty():
			for i in hist.back()[1]:
				var p := Vector2(x.size.x * 0.27 + (i % 9) * 30, x.size.y * (0.60 + 0.09 * floorf(i / 9.0)))
				x.draw_circle(p + Vector2(0, -26), 9, Color("d8ab86"))
				x.draw_rect(Rect2(p.x - 10, p.y - 17, 20, 30), [Color("3f6f8c"), Color("8c3f5a"), Color("c9a24a")][i % 3])
		for i in hist.size():
			var h: Array = hist[i]
			x.txt(Vector2(x.size.x * 0.76, x.size.y * (0.24 + i * 0.066)), "Día %d:  a $%.2f, %d vasos, ganas $%d" % [i + 1, h[0], h[1], int(h[2])], 21, Color("1b2a30"), 480))
	var sl := HSlider.new()
	sl.min_value = 1.5
	sl.max_value = 12.0
	sl.step = 0.25
	sl.value = 6.0
	sl.custom_minimum_size = Vector2(460, 60)
	sl.position = Vector2(s.ui.raiz.size.x * 0.10, s.ui.raiz.size.y * 0.86)
	sl.value_changed.connect(func(z): pr[0] = z)
	c.add_child(sl)
	_boton(s, c, "Abrir el puesto", 0.62, 0.84, func(): ya[0] = true, 250.0)
	# la gente que compra baja con el precio; cada vaso cuesta un dolar cincuenta. Lo mejor es cerca de 5.25
	var gana := func(z: float) -> Array:
		var q := maxi(0, int(round(36.0 - 4.0 * z)))
		return [z, q, q * (z - 1.5)]
	for k in 6:
		ya[0] = false
		if s.auto:
			sl.value = [6.0, 5.0, 5.5, 5.25, 5.25, 5.25][k] if _bien() else (11.0 if JuegosAno.piloto() == "mal" else 1.5)
			ya[0] = true
			if k == 4: await _foto(s, "ec10a")
		while not ya[0]:
			await _espera(s)
		hist.append(gana.call(pr[0]))
		s.ui.suena("toque", -10)
	await s.get_tree().create_timer(0.2 if s.auto else 1.4).timeout
	c.queue_free()
	var mejor: float = gana.call(5.25)[2]
	return (hist[4][2] + hist[5][2]) / 2.0 / mejor

# ================================================================ ec10b: la tasa que tarda

static func ec10b(s: Semestre, ay := false) -> float:
	var e := {"tasa": 3.0, "inf": [5.5], "cola": [3.0, 3.0], "bien": 0}
	var ya := [false]
	var c := _lona(s, "El freno que tarda", "Subir la tasa frena los precios, pero dos turnos después. Lleva la línea a la franja verde y déjala ahí.", func(x: Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("151b22"))
		var y := func(k: float) -> float: return x.size.y * (0.76 - k / 9.0 * 0.54)
		x.draw_rect(Rect2(x.size.x * 0.06, y.call(2.8), x.size.x * 0.88, y.call(1.2) - y.call(2.8)), Color("3f9d5e", 0.4))
		x.txt(Vector2(x.size.x * 0.86, y.call(1.75)), "aquí: 2%", 20, Color("a8e0b8"))
		for i in range(1, e.inf.size()): x.draw_line(Vector2(x.size.x * (0.06 + 0.07 * (i - 1)), y.call(e.inf[i - 1])), Vector2(x.size.x * (0.06 + 0.07 * i), y.call(e.inf[i])), Color("ffd98a"), 5, true)
		x.draw_circle(Vector2(x.size.x * (0.06 + 0.07 * (e.inf.size() - 1)), y.call(e.inf.back())), 10, Color("ffd98a"))
		x.txt(Vector2(x.size.x * 0.24, x.size.y * 0.24), "Los precios suben %.1f%%" % e.inf.back(), 26)
		x.txt(Vector2(x.size.x * 0.66, x.size.y * 0.24), "Tasa %.1f%%     ya viene en camino: %.1f%% y %.1f%%" % [e.tasa, e.cola[0], e.cola[1]], 20, Color("a9b6c6"), 640))
	for k in 5: _boton(s, c, ["−2", "−1", "Igual", "+1", "+2"][k], 0.18 + k * 0.16, 0.84, func():
		e.tasa = clampf(e.tasa + (k - 2), 0.0, 10.0)
		ya[0] = true, 130.0)
	for n in 12:
		ya[0] = false
		if s.auto:
			if _bien():
				# mira a donde va a llegar con lo que ya viene en camino
				var f: float = e.inf.back() + (3.3 - e.cola[0]) * 0.55 + (3.3 - e.cola[1]) * 0.55
				e.tasa = clampf(3.3 + (f - 2.0) / 0.55 * 0.8, 0.0, 10.0)
			elif JuegosAno.piloto() == "mal": e.tasa = 0.0
			ya[0] = true
			if n == 9: await _foto(s, "ec10b")
		while not ya[0]:
			await _espera(s)
		e.inf.append(clampf(e.inf.back() + (3.3 - e.cola[0]) * (0.4 if ay else 0.55), 0.0, 9.0))
		e.cola = [e.cola[1], e.tasa]
		if n > 3 and e.inf.back() >= 1.2 and e.inf.back() <= 2.8: e.bien += 1
	await s.get_tree().create_timer(0.2 if s.auto else 1.2).timeout
	c.queue_free()
	return e.bien / 7.0

# ================================================================ stat110: que bolsa

static func stat110(s: Semestre, ay := false) -> float:
	var r := JuegosClub._rng(s, 7)
	var total := 0.0
	for k in 3:
		var roja := r.randf() < 0.5         # bolsa roja: 7 de 10 rojas; azul: 3 de 10
		var saca := []
		var ya := [-1]
		var c := _lona(s, "¿De qué bolsa salió?", "Una bolsa tiene 7 rojas de 10. La otra, 3 de 10. Saca canicas y apuesta. Cada canica te cuesta un poco.", func(x: Lona):
			x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("2a2430"))
			for z in 2:
				var p := Vector2(x.size.x * (0.2 + 0.6 * z), x.size.y * 0.42)
				x.draw_circle(p, 92, Color("5a4632"))
				x.draw_rect(Rect2(p.x - 40, p.y - 124, 80, 44), Color("6f573e"))
				for i in 10: x.draw_circle(p + Vector2(-52 + (i % 4) * 35, -34 + floorf(i / 4.0) * 36), 14, Color("d8412f") if i < (7 if z == 0 else 3) else Color("4f7fd0"))
			x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.28), "Ronda %d de 3" % (k + 1), 22)
			for i in saca.size(): x.draw_circle(Vector2(x.size.x * 0.5 - (saca.size() - 1) * 21 + i * 42, x.size.y * 0.44), 18, Color("d8412f") if saca[i] else Color("4f7fd0")))
		var mete := func() -> void: if saca.size() < 12: saca.append(r.randf() < (0.7 if roja else 0.3))
		_boton(s, c, "Es esta", 0.2, 0.70, func(): ya[0] = 0)
		_boton(s, c, "Sacar otra", 0.5, 0.70, func(): mete.call())
		_boton(s, c, "Es esta", 0.8, 0.70, func(): ya[0] = 1)
		mete.call()
		if s.auto:
			if _bien():
				while absi(saca.count(true) - saca.count(false)) < 3 and saca.size() < 12: mete.call()
			if k == 0: await _foto(s, "stat110")
			ya[0] = (0 if saca.count(true) > saca.count(false) else 1) if _bien() else (0 if saca.count(true) < saca.count(false) else 1)
			if JuegosAno.piloto() == "nada": ya[0] = 2
		while ya[0] < 0:
			await _espera(s)
		var ok: bool = (ya[0] == 0) == roja and ya[0] < 2
		c.queue_free()
		if ok: total += 1.0 / 3.0 - maxf(0.0, saca.size() - 5) * 0.02
		if not s.auto: await s._aviso("Era esa" if ok else "Era la otra", "Con %d canicas. %s" % [saca.size(), "Nunca ibas a estar seguro. Pero ibas a estar casi seguro." if ok else "Con pocas canicas, a veces pasa. No fue mala suerte: fueron pocas."])
	return total

# ================================================================ etica: tus propias respuestas

static func etica(s: Semestre, _ay := false) -> float:
	var q := [["Un amigo copió en un examen. ¿Lo dices?", ["Sí. Las reglas son para todos.", "No. Primero es mi amigo."]],
		["Encuentras una cartera con mucho dinero y nadie te vio.", ["La devuelves. Que nadie vea no cambia nada.", "Te la quedas. Nadie salió lastimado."]],
		["Ahora el que copió es alguien que te cae mal. ¿Lo dices?", ["Sí, lo digo.", "No, me quedo callado."]],
		["La cartera es tuya, y la encontró otro. Nadie lo vio.", ["Que me la devuelva.", "Que se la quede."]]]
	var r := []
	for i in 4:
		r.append(await JuegosClub._elige(s, "Lo que dijiste hace un minuto", "Aquí no hay respuesta correcta. Pero tus respuestas se van a comparar entre ellas.", q[i][0], q[i][1], 1, 0.0, 0 if _bien() else i / 2, "mat_etica" if i == 0 else ""))
	var choca := []
	if r[0] != r[2]: choca.append("Al amigo lo tratas de una forma y al que te cae mal, de otra.")
	if r[1] != r[3]: choca.append("La cartera ajena vale una cosa y la tuya, otra.")
	if choca.is_empty():
		if not s.auto: await s._aviso("No te contradijiste", "Eso no quiere decir que tengas razón. Quiere decir que ya se puede discutir contigo.")
		return 1.0
	var i := await JuegosClub._elige(s, "Aquí hay algo", "Escoge qué haces con eso. Pensar otra vez también cuenta.", "\n".join(choca), ["Cambio una de mis respuestas", "Hay una razón para tratarlos distinto, y puedo decirla", "Me da igual"], 1, 0.0, 0 if _bien() else 2)
	return [0.9, 0.9, 0.3][i]

# ================================================================ aleman: ordenar la oracion

static func aleman(s: Semestre, ay := false) -> float:
	var l := [["Hoy bebo café.", ["Heute", "trinke", "ich", "Kaffee"]], ["Mañana visito a mi abuela.", ["Morgen", "besuche", "ich", "meine", "Oma"]], ["En invierno compramos un abrigo.", ["Im", "Winter", "kaufen", "wir", "einen", "Mantel"]]]
	var total := 0.0
	var r := JuegosClub._rng(s, 5)
	for q in l:
		var van := []
		var mal := 0
		var orden := range(q[1].size())
		for i in range(orden.size() - 1, 0, -1):
			var j := r.randi_range(0, i)
			var z = orden[i]
			orden[i] = orden[j]
			orden[j] = z
		while van.size() < q[1].size():
			var quedan := orden.filter(func(i): return not i in van)
			var i := await JuegosClub._elige(s, "El verbo va segundo", "Toca las palabras en orden. En alemán el verbo siempre va en segundo lugar, empieces con lo que empieces." + (" Sigue: \"%s...\"" % q[1][van.size()].left(2) if ay else ""), "%s\n\n%s ..." % [q[0], " ".join(van.map(func(z): return q[1][z]))], quedan.map(func(z): return q[1][z]), 3, 0.0, quedan.find(van.size()), "mat_aleman" if van.size() == 2 and q == l[1] else "")
			if quedan[i] == van.size(): van.append(quedan[i])
			else:
				mal += 1
				s.ui.suena("mal", -14)
				if s.auto: van.append(van.size())
		total += maxf(0.0, 1.0 - mal * 0.34) / 3.0
	return total

# ================================================================ filosofia: quien miente

static func filosofia(s: Semestre, ay := false) -> float:
	var l := [["Uno siempre dice la verdad y otro siempre miente.\n\nAna: \"Los dos mentimos.\"", ["Ana miente", "Beto miente"], 0, "Si Ana dijera la verdad, sería mentirosa. No se puede. Entonces miente, y Beto no."],
		["Tres personas. Solo una miente siempre.\n\nAna: \"Beto miente.\"\nBeto: \"Ana miente.\"\nCarla: \"Beto dice la verdad.\"", ["Miente Ana", "Miente Beto", "Miente Carla"], 0, "Si mintiera Beto, Carla también estaría mintiendo. Serían dos. Tiene que ser Ana."],
		["Dos puertas: una lleva a la salida. Solo un letrero es verdad.\n\nPuerta 1: \"La salida es esta.\"\nPuerta 2: \"La salida no es la puerta 1.\"\nEn la pared: \"El letrero de la 2 es falso.\"", ["La salida es la 1", "La salida es la 2"], 1, "Si fuera la 1, serían ciertos el de la puerta 1 y el de la pared: dos verdades. Con la 2 solo hay una."]]
	var p := 0.0
	for q in l:
		var i := await JuegosClub._elige(s, "Uno de ellos miente", "No adivines: supón que uno dice la verdad y mira si algo se rompe.", q[0], q[1], 1, 0.0, q[2], "mat_filosofia" if q == l[1] else "")
		p += 1.0 / 3.0 if i == q[2] else 0.0
		if not s.auto: await s._aviso("Eso es" if i == q[2] else "Se rompe", q[3])
	return p

# ================================================================ historia: el documento falso

static func historia(s: Semestre, ay := false) -> float:
	var l := [["Tres papeles del mismo baúl. Uno es falso.", ["1776. \"Te escribo con la vela encendida. El correo tarda tres semanas.\"", "1850. \"Llegué a mi casa y prendí el foco eléctrico de la sala.\"", "1912. \"La vi en el cine. No se oía nada, pero tocaba un piano.\""], 1, "El foco eléctrico que sí servía para una casa es de 1879."],
		["Tres cartas de estudiantes. Una es falsa.", ["1640. \"Somos nueve alumnos y el maestro pega.\"", "1700. \"Te mando mi fotografía junto al río.\"", "1890. \"El tranvía llega hasta la plaza.\""], 1, "La fotografía se dio a conocer en 1839."],
		["Tres recibos. Uno es falso.", ["1865. \"Un caballo, dos sacos de harina.\"", "1870. \"Una llamada por teléfono, cinco centavos.\"", "1925. \"Un radio de bulbos.\""], 1, "El teléfono se patentó en 1876."]]
	var p := 0.0
	var ver := [[1, 0, 2], [0, 2, 1], [2, 1, 0]]
	for k in 3:
		var q: Array = l[k]
		var i := await JuegosClub._elige(s, "El documento falso", "Uno menciona algo que todavía no existía. Tócalo.", q[0], ver[k].map(func(z): return q[1][z]), 1, 0.0 if ay else 30.0, ver[k].find(q[2]), "mat_historia" if k == 0 else "")
		p += 1.0 / 3.0 if i >= 0 and ver[k][i] == q[2] else 0.0
		if not s.auto: await s._aviso("Falso" if i >= 0 and ver[k][i] == q[2] else "Ese era bueno", q[3])
	return p

# ================================================================ cs32: memoria

static func cs32(s: Semestre, ay := false) -> float:
	const N := 24
	var m := []
	m.resize(N)
	m.fill(0)
	var pide := [5, 3, 6, 4, -2, 2, -4, 3, 6, -1, 5]     # negativo: se libera ese bloque
	var e := {"k": 0, "id": 0, "bien": 0, "falla": 0}
	var sel := [-1]
	var col := [Color("c0703a"), Color("5d9f8c"), Color("8a6ab8"), Color("c9a24a"), Color("5d7fc0"), Color("b8506a"), Color("7fa04a"), Color("a08060")]
	var c := _lona(s, "Que quepa todo", "Toca dónde empieza cada bloque. A veces uno se va y deja un hueco. No los dejes regados o ya no cabrá nada.", func(x: Lona):
		x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("14181f"))
		var w := x.size.x * 0.9 / N
		for i in N:
			x.draw_rect(Rect2(x.size.x * 0.05 + i * w + 1, x.size.y * 0.52, w - 2, 110), Color("2a323e") if m[i] == 0 else col[m[i] % 8])
		var n: int = pide[mini(e.k, pide.size() - 1)]
		if n > 0:
			x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.27), "Ahora entra uno de %d" % n, 28)
			for i in n: x.draw_rect(Rect2(x.size.x * 0.5 - n * w / 2 + i * w + 1, x.size.y * 0.31, w - 2, 70), col[(e.id + 1) % 8])
		x.txt(Vector2(x.size.x * 0.5, x.size.y * 0.86), "%d acomodados" % e.bien, 24))
	c.toca = func(p: Vector2): sel[0] = int((p.x / c.size.x - 0.05) / 0.9 * N)
	var cabe := func(i: int, n: int) -> bool: return i >= 0 and i + n <= N and range(i, i + n).all(func(z): return m[z] == 0)
	while e.k < pide.size():
		var n: int = pide[e.k]
		if n < 0:
			await s.get_tree().create_timer(0.05 if s.auto else 0.6).timeout
			for i in N: m[i] = 0 if m[i] == -n else m[i]
			s.ui.suena("toque", -8)
			e.k += 1
			continue
		if not range(N).any(func(i): return cabe.call(i, n)):
			s.ui.suena("mal", -10)
			s.ui.nota("El de %d no cupo en ningún lado." % n)
			e.k += 1
			e.id += 1
			continue
		if s.auto:
			if JuegosAno.piloto() == "nada": break
			if e.k == 5: await _foto(s, "cs32")
			# bien: el hueco mas justo; mal: salteado
			var op := range(N).filter(func(i): return cabe.call(i, n))
			sel[0] = op[0] if _bien() else op[op.size() / 2]
		if sel[0] >= 0:
			if cabe.call(sel[0], n):
				e.id += 1
				for z in range(sel[0], sel[0] + n): m[z] = e.id
				e.bien += 1
				e.k += 1
				s.ui.suena("martillo", -14)
			else: s.ui.suena("mal", -16)
			sel[0] = -1
		await _espera(s)
	await s.get_tree().create_timer(0.1 if s.auto else 0.8).timeout
	c.queue_free()
	return e.bien / 8.0

# ================================================================ math21b: transformar

static func math21b(s: Semestre, ay := false) -> float:
	var F := [Vector2(0, 0), Vector2(0, 2), Vector2(1.2, 2), Vector2(1.2, 1.6), Vector2(0.4, 1.6), Vector2(0.4, 1.2), Vector2(0.9, 1.2), Vector2(0.9, 0.8), Vector2(0.4, 0.8), Vector2(0.4, 0)]
	var op := [["Girar", Transform2D(Vector2(0, 1), Vector2(-1, 0), Vector2.ZERO)], ["Voltear", Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO)], ["Estirar", Transform2D(Vector2(2, 0), Vector2(0, 1), Vector2.ZERO)], ["Inclinar", Transform2D(Vector2(1, 0), Vector2(1, 1), Vector2.ZERO)]]
	var total := 0.0
	for sol in [[0, 1], [2, 0], [3, 1, 0]]:
		var meta := Transform2D.IDENTITY
		for i in sol: meta = op[i][1] * meta
		var e := {"m": Transform2D.IDENTITY, "n": 0}
		var c := _lona(s, "Girar, voltear, estirar", "Convierte tu letra en la sombra. El orden importa: girar y voltear no es lo mismo que voltear y girar. Se puede en %d." % sol.size(), func(x: Lona):
			x.draw_rect(Rect2(Vector2.ZERO, x.size), Color("1c1f2a"))
			var u := x.size.y * 0.088
			var o := Vector2(x.size.x * 0.5, x.size.y * 0.49)
			for i in range(-9, 10): x.draw_line(o + Vector2(i * u, -4 * u), o + Vector2(i * u, 4 * u), Color(1, 1, 1, 0.2 if i == 0 else 0.06), 2)
			for i in range(-4, 5): x.draw_line(o + Vector2(-9 * u, i * u), o + Vector2(9 * u, i * u), Color(1, 1, 1, 0.2 if i == 0 else 0.06), 2)
			for z in [[meta, Color("7a8296", 0.55)], [e.m, Color("ffb648", 0.85)]]:
				var p := PackedVector2Array()
				for q in F:
					var w: Vector2 = z[0] * q
					p.append(o + Vector2(w.x, -w.y) * u * 1.4)
				x.draw_colored_polygon(p, z[1])
			x.txt(Vector2(x.size.x * 0.9, x.size.y * 0.24), "%d pasos" % e.n, 22))
		for i in 4: _boton(s, c, op[i][0], 0.14 + i * 0.17, 0.87, func():
			e.m = op[i][1] * e.m
			e.n += 1, 160.0)
		_boton(s, c, "De nuevo", 0.86, 0.87, func(): e.m = Transform2D.IDENTITY, 160.0)
		if s.auto and sol.size() == 3: await _foto(s, "math21b")
		var k := 0
		while not (e.m.x.is_equal_approx(meta.x) and e.m.y.is_equal_approx(meta.y)) and e.n < (16 if ay else 11):
			if s.auto:
				if JuegosAno.piloto() == "nada": break
				e.m = op[sol[k] if _bien() else 2][1] * e.m
				e.n += 1
				k += 1
			await _espera(s)
		if e.m.x.is_equal_approx(meta.x) and e.m.y.is_equal_approx(meta.y): total += maxf(0.1, 1.0 - maxf(0.0, e.n - sol.size()) * 0.1) / 3.0
		await s.get_tree().create_timer(0.1 if s.auto else 0.6).timeout
		c.queue_free()
	return total
