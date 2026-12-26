extends RefCounted
class_name CalleClubes
## Los final clubs vistos desde la banqueta: fachada, dato con fuente y lo que se dice.
## Las fachadas son inventadas y no copian las casas reales. Lo que pasa adentro no se cuenta porque nadie de aqui lo sabe.

const LARGO := 104.0
const PASO := 14.0
## Lo que dicen los alumnos (inventados). Son rumores de rumores: ninguno afirma nada del club
const DICEN := {
	"porcellian": "Una de primero: \"Dicen que hay una lista. El que me dijo no la ha visto. El que le dijo a él, tampoco.\"",
	"ad": "Un muchacho con patines: \"Yo paso diario. Lo único que he visto salir es un perro.\"",
	"fly": "Una de tercero: \"Mi primo jura que lo iban a invitar. Mi primo estudia en Ohio.\"",
	"spee": "Alguien amarrándose la agujeta: \"Me dijeron que mirara la ventana de arriba. Llevo dos años mirando. Es una ventana.\"",
	"owl": "Un repartidor: \"Dan buena propina. Bueno, una vez.\"",
	"fox": "Una pareja: \"Dicen que si tocas el barandal te va bien en química.\" \"Eso es la estatua.\" \"Ah.\"",
	"delphic": "Uno con audífonos: \"¿Este es un club? Yo pensé que era un dentista.\"",
	"phoenix": "Una de segundo: \"Me contaron una historia larguísima. Al final era otra casa.\"",
	"bee": "Dos amigas: \"Dicen que conocen a todo el mundo.\" \"Yo no las conozco.\" \"Pues por eso.\"",
	"ic": "Un alumno perdido: \"¿I.C.? Creí que era un laboratorio.\"",
	"pleiades": "Una de astronomía: \"Son siete estrellas. A simple vista se ven seis. Eso no es rumor.\"",
	"sab": "Uno con bicicleta: \"Me dijeron que es mixto. También me dijeron que no. Fui a la página y ya.\"",
	"lavie": "Una que espera el camión: \"Dicen que es el más joven. Dicen que tiene 18. Ya puede votar.\"",
	"seneca": "Un señor barriendo: \"Aquí sí saludan.\""}
const PIDE := [["porcellian", "La más antigua de todas."], ["bee", "El primero que fue de mujeres."], ["spee", "El primero de hombres que aceptó mujeres, en 2015."],
	["phoenix", "Tres clubes metidos en una sola casa."], ["seneca", "La que dice que no es un final club."]]

static func est(v: Dictionary) -> Dictionary:
	if not v.clubes.has("calle"):
		v.clubes.calle = {"vistos": [], "fotos": [], "pidio": false, "dos": false, "fin": false}
	return v.clubes.calle

static func estado(v: Dictionary) -> String:
	var e := est(v)
	if e.fin:
		return "Nour ya tiene sus cinco fotos. Placas leídas: %d de 14." % e.vistos.size()
	return "Catorce puertas. Nour busca a alguien que le ayude con unas fotos." if not e.pidio else "Fotos para Nour: %d de 5. Placas leídas: %d de 14." % [e.fotos.size(), e.vistos.size()]

# ---------------------------------------------------------------- la calle

static func sala(m: Mundo) -> Dictionary:
	var o := Obra.new("Calle", 14)
	Rio._vidrio()
	var L := LARGO
	o.caja("tartan", Vector3(0, -0.22, 0), Vector3(7.4, 0.1, L + 30), Color("55555a"), true, 0.4)
	for s in [-1.0, 1.0]:
		o.caja("concreto", Vector3(s * 3.85, -0.22, 0), Vector3(0.3, 0.24, L + 30), Color("b5aea0"))
		o.caja("ladrillo", Vector3(s * 5.6, -0.22, 0), Vector3(3.2, 0.24, L + 30), Color("9a5a44"), true, 0.8)
		o.caja("pasto", Vector3(s * 14.0, -0.25, 0), Vector3(13.8, 0.24, L + 30), Color("6f7f3c"), true, 0.45)
		o.tope(Vector3(s * 7.3, 1.0, 0), Vector3(0.2, 3.0, L + 30))
	for z in [-L / 2 - 4, L / 2 + 4]:
		o.tope(Vector3(0, 1.0, z), Vector3(30, 3.0, 0.4))
	var puertas := []
	var l: Array = Clubes.datos().finales
	for i in l.size():
		var s := -1.0 if i % 2 == 0 else 1.0
		var z := L / 2 - 10.0 - floorf(i / 2.0) * PASO
		_casa(o, i, s, z)
		puertas.append([l[i].id, Vector3(s * 6.2, 0.05, z)])
	# faroles y un fondo que cierra la calle
	for k in 8:
		var s := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(s * 4.35, 0, L / 2 - 4.0 - k * 13.0)
		o.en(p)
		o.cil("liso", Vector3.ZERO, 0.12, 0.06, 3.6, Color("20262a"), 10)
		o.caja("luz", Vector3(0, 3.62, 0), Vector3(0.26, 0.42, 0.26), Color("ffdca0"))
		o.cil("liso", Vector3(0, 4.05, 0), 0.24, 0.03, 0.22, Color("20262a"), 8)
		if k % 2 == 0:
			o.foco(Vector3(0, 3.6, 0), Color("ffd8a0"), 1.6, 9.0)
	for z in [-L / 2 - 16.0, L / 2 + 16.0]:
		o.en(Vector3(0, 0, z), 0.0 if z < 0 else PI)
		o.caja("ladrillo", Vector3(0, 0, 0), Vector3(44, 12, 6), Color("8a4634"))
		for q in 12:
			for f in 3:
				Rio._ventana(o, -20.0 + q * 3.6, 2.4 + f * 3.6, 3.0, 1.2, 2.0, (q + f * 3) % 5 == 0)
	o.en(Vector3.ZERO)
	var nodo := o.fin()
	for k in 14:
		var s := -1.0 if k % 2 == 0 else 1.0
		m.arbol_de(nodo, Vector3(s * 8.6, -0.05, L / 2 - 3.0 - k * 7.0 + (0.0 if k % 4 < 2 else 1.0)), [0.05, 0.3, 0.55, 0.2, 0.8][k % 5], 0.62 + 0.08 * (k % 3))
	return {"nodo": nodo, "puertas": puertas, "asientos": [], "marcas": {"entra": [Vector3(5.4, 0.05, L / 2 - 2.0), 0.0], "nour": [Vector3(5.6, 0.05, L / 2 - 6.0), PI], "dos": [Vector3(-5.6, 0.05, 2.0), PI / 2]}}

## Cada casa sale de su numero: ancho, pisos, material, techo, puerta y portico
static func _casa(o: Obra, i: int, s: float, z: float) -> void:
	var W: float = [10.4, 9.0, 11.2, 9.6, 10.0, 8.6, 11.0][i % 7]
	var pisos: int = [3, 3, 2, 3, 2, 3, 3][(i * 3) % 7]
	var D := 9.0
	var H := pisos * 3.3 + 0.8
	var ladr := i % 5 != 3
	var col: Color = [Color("96452f"), Color("7d3b2c"), Color("a5563c"), Color("d9d2bf"), Color("8a4a3a")][i % 5]
	var pu: Color = [Color("1f3f33"), Color("20304f"), Color("4a1f26"), Color("26221f"), Color("6b2a22"), Color("2f4f6a"), Color("3a2a4a")][(i * 4) % 7]
	var cre := Color("ebe5d6")
	o.en(Vector3(s * (9.4 + D / 2), 0, z), -s * PI / 2)
	o.caja("concreto", Vector3(0, -0.2, 0), Vector3(W + 0.3, 0.9, D + 0.3), Color("b0a898"))
	o.caja("ladrillo" if ladr else "tablones", Vector3(0, 0.7, 0), Vector3(W, H - 0.7, D), col, true)
	o.caja("liso", Vector3(0, H - 0.1, 0), Vector3(W + 0.7, 0.45, D + 0.7), cre)
	if i % 3 != 1:
		# dos aguas
		var hr := 2.4 + (i % 4) * 0.4
		var a := W / 2 + 0.5
		var b := D / 2 + 0.5
		for q in [1.0, -1.0]:
			o.cara("pizarra", [Vector3(-a * q, H + 0.35, b * q), Vector3(a * q, H + 0.35, b * q), Vector3(a * q, H + 0.35 + hr, 0), Vector3(-a * q, H + 0.35 + hr, 0)], Color("555c63"), [Vector2(0, 5), Vector2(W, 5), Vector2(W, 0), Vector2(0, 0)])
			o.cara("liso", [Vector3(q * a, H + 0.35, b * q), Vector3(q * a, H + 0.35, -b * q), Vector3(q * a, H + 0.35 + hr, 0), Vector3(q * a, H + 0.35 + hr, 0)], col.lightened(0.1), [Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0), Vector2(0.5, 0)])
	else:
		o.caja("liso", Vector3(0, H + 0.35, 0), Vector3(W + 0.2, 0.7, D + 0.2), cre.darkened(0.06))
	for q in [-1.0, 1.0]:
		o.caja("ladrillo", Vector3(q * (W / 2 - 1.0), H, -1.5), Vector3(1.1, 3.6, 0.9), Color("8a4634"))
	var f0 := D / 2
	var nv := 3 if W < 9.5 else 5
	for f in pisos:
		for k in nv:
			if f == 0 and k == nv / 2:
				continue
			Rio._ventana(o, (k - (nv - 1) / 2.0) * (W - 1.0) / nv, 0.8 + f * 3.3 + 1.75, f0, 1.0, 1.9 if f < 2 else 1.5, (i * 5 + f * 3 + k) % 4 == 0)
	# puerta con escalones, marco, numero y una placa sin escudo
	Rio._plano(o, "liso", 0, 2.05, f0 + 0.05, 1.75, 2.75, cre)
	Rio._plano(o, "liso", 0, 1.95, f0 + 0.08, 1.12, 2.3, pu)
	for q in 4:
		Rio._plano(o, "liso", -0.27 + (q % 2) * 0.54, 1.45 + floorf(q / 2.0) * 1.0, f0 + 0.10, 0.36, 0.7, pu.lightened(0.12))
	o.cil("laton", Vector3(0.42, 1.85, f0 + 0.12), 0.05, 0.05, 0.05, Color("c99a48"), 8)
	Rio._plano(o, "laton", 1.25, 2.2, f0 + 0.07, 0.34, 0.24, Color("c99a48"))
	for q in 4:
		o.caja("concreto", Vector3(0, -0.02, f0 + 0.35 + (3 - q) * 0.34), Vector3(2.4, 0.2 * (q + 1), 0.36), Color("c4bcac"))
	if i % 2 == 0:
		for q in [-1.0, 1.0]:
			o.cil("liso", Vector3(q * 1.1, 0.75, f0 + 0.6), 0.14, 0.11, 2.9, cre, 12)
		o.caja("liso", Vector3(0, 3.62, f0 + 0.45), Vector3(2.9, 0.4, 1.2), cre)
	else:
		o.caja("liso", Vector3(0, 3.5, f0 + 0.15), Vector3(2.2, 0.22, 0.4), cre)
	o.caja("luz", Vector3(-1.2, 2.55, f0 + 0.12), Vector3(0.16, 0.28, 0.14), Color("ffd99a") if i != 2 else Color("55504a"))
	# reja baja
	o.en(Vector3(s * 7.35, 0, z))
	for q in [-1.0, 1.0]:
		o.caja("liso", Vector3(0, 0.85, q * (W / 4 + 1.0)), Vector3(0.05, 0.05, W / 2 - 1.2), Color("20262a"))
		var n := int((W / 2 - 1.2) / 0.22)
		for k in n:
			o.caja("liso", Vector3(0, 0.0, q * (1.65 + k * 0.22)), Vector3(0.03, 1.0, 0.03), Color("20262a"))
	o.en(Vector3.ZERO)

# ---------------------------------------------------------------- el paseo

static func vive(s: Semestre) -> void:
	ClubesVivos.alista()
	Interfaz.APODOS["alumna_c"] = "Ella"
	Interfaz.APODOS["alumno_c"] = "Él"
	var v: Dictionary = s.v
	var h: Historia = s.historia
	var d: Director = s.d
	var e := est(v)
	s.campus._pausa += 1
	h._corriendo = true
	await h._dentro("calle", "calle_clubes", [])
	d.poner("nour", d.marca("nour"), d.sala.marcas.nour[1], "Quieto", h._cuerpo("nour")).mirar_a = d.j
	var p := d.marca("dos")
	d.poner("alumna_c", p, PI, "Hablar", "g8")
	d.poner("alumno_c", p + Vector3(0, 0, 1.3), 0.0, "Quieto", "g15")
	await s.ui.fundido(0.0, 0.8)
	var us := {}
	for x in d.sala.puertas:
		us[x[0]] = d.uso(d.sala.nodo.position + x[1], 2.6, "Leer la placa")
	us.nour = d.uso(d.actores.nour, 2.4, "Hablar con Nour")
	us.dos = d.uso(d.actores.alumna_c, 2.6, "Oír la discusión")
	us.salir = d.uso(d.marca("entra") + Vector3(0, 0, 1.2), 1.4, "Volver al campus")
	var plan: Array = []
	if s.auto:
		plan = ["nour", "dos"] + Clubes.datos().finales.map(func(c): return c.id) + ["nour", "salir"]
	while true:
		s.ui.objetivo(_pendiente(e))
		d.libre(true)
		if s.auto:
			var k: String = plan.pop_front()
			if not us.has(k):
				continue
			if k in ["nour", "bee"]:
				d.j.llevar((d.sala.nodo.position + d.sala.puertas.filter(func(z): return z[0] == "bee")[0][1]) if k == "bee" else d.marca("entra"), 0.0)
				await s.get_tree().create_timer(0.3).timeout
				await s._foto("calle_" + k)
			d._usado.emit.call_deferred(us[k])
		var u = await d._usado
		var id = us.find_key(u)
		if id == null:
			continue
		if id == "salir":
			break
		if id == "nour":
			if not e.pidio:
				e.pidio = true
				await d.platica("calle_nour", "nour")
				await s._aviso("Las cinco de Nour", "\n".join(PIDE.map(func(x): return "· " + x[1])))
			elif e.fotos.size() >= 5 and not e.fin:
				e.fin = true
				await d.platica("calle_nour_fin", "nour")
				Social.cambia(v, int(v.dia), "nour", 10.0)
				Datos.suma(v, "social.red", 2.0)
				d.usos.erase(us.nour)
				us.erase("nour")
			elif not e.fin:
				await s._aviso("Te faltan", "\n".join(PIDE.filter(func(x): return not x[0] in e.fotos).map(func(x): return "· " + x[1])))
			continue
		if id == "dos":
			e.dos = true
			await d.platica("calle_dos", "alumna_c")
			d.usos.erase(us.dos)
			us.erase("dos")
			continue
		var c := Clubes.club(id)
		if not id in e.vistos:
			e.vistos.append(id)
		var ops := ["Seguir"]
		if e.pidio and not e.fin and not id in e.fotos:
			ops = ["Tomar la foto", "Seguir"]
		var i := await s.pregunta(c.nombre + (", %d" % int(c.anio) if int(c.anio) > 0 else ""), "%s\n\nLo que se dice. %s" % [c.dato, DICEN[id]], ops)
		if ops.size() > 1 and i == 0:
			s.ui.suena("toque", -4)
			if PIDE.any(func(x): return x[0] == id):
				e.fotos.append(id)
				s.ui.nota("Esa sí era. Van %d de 5." % e.fotos.size())
			else:
				s.ui.nota("Bonita puerta. No es de las que pidió Nour.")
	if s.auto:
		print("CALLE vistos ", e.vistos.size(), " fotos ", e.fotos.size(), " fin ", e.fin)
	s.ui.objetivo("")
	await h._fuera("plaza", clampi(int(22.9 - s.campus.hora()), 0, 1))
	h._corriendo = false
	s.campus._pausa -= 1
	h.poner()
	d.libre(true)
	Partida.guardar()

static func _pendiente(e: Dictionary) -> String:
	if e.fin:
		return "Catorce puertas: %d leídas" % e.vistos.size()
	if not e.pidio:
		return "Nour está en la banqueta"
	return "Llévale las fotos a Nour" if e.fotos.size() >= 5 else "Fotos para Nour: %d de 5" % e.fotos.size()
