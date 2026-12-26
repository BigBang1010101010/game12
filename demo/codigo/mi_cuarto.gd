extends RefCounted
class_name MiCuarto
## Tu lado del dormitorio: todo se mueve, se gira, se cuelga y cambia de color.
## Partida.v.cuarto = {pared, ladrillo, piso, manta, luz, alfombra, tengo:[id], puesto:[{o, x, z, g} | {o, w, u, y}]}
## o = id de objeto, "p:<poster>" o "f:<foto>". w: 0 muro derecho, 1 muro de la puerta, 2 muro de las ventanas.

const X0 := 0.12
const X1 := 2.88
const Z0 := -2.48
const Z1 := 2.48
const ALTO := 2.9

static func datos() -> Dictionary:
	return Datos.de("cuarto")

static func conf() -> Dictionary:
	if not Partida.v.has("cuarto"):
		var c: Dictionary = datos().inicio.duplicate(true)
		c.puesto.append({"o": "lampara", "x": 2.38, "z": 2.12, "g": 0})
		c.puesto.append({"o": "alfombra", "x": 0.95, "z": 0.1, "g": 1})
		Partida.v.cuarto = c
	return Partida.v.cuarto

static func def(id: String) -> Dictionary:
	if id.begins_with("p:"):
		for p in datos().posters:
			if p[0] == id.substr(2):
				return {"id": id, "nombre": "Póster: " + p[1], "tipo": "muro", "de": id, "t": [0.44, 0.62]}.merged({"$": 6} if p.size() < 3 else {})
	if id.begins_with("f:"):
		return {"id": id, "nombre": "Foto: " + id.substr(2), "tipo": "muro", "de": id, "t": [0.46, 0.32]}
	for o in datos().objetos:
		if o.id == id:
			return o
	return {}

static func tiene(id: String) -> bool:
	return id in conf().tengo

static func dar(id: String) -> void:
	if not tiene(id):
		conf().tengo.append(id)

static func puestos(id: String) -> Array:
	return conf().puesto.filter(func(p): return p.o == id)

## Tamano en el piso segun el giro
static func huella(p: Dictionary) -> Vector2:
	var t: Array = def(p.o).t
	return Vector2(t[0], t[1]) if int(p.get("g", 0)) % 2 == 0 else Vector2(t[1], t[0])

static func rect(p: Dictionary) -> Rect2:
	var h := huella(p)
	return Rect2(Vector2(p.x, p.z) - h * 0.5, h)

## Altura del mueble que hay debajo (para lo que va sobre una mesa)
static func base_en(x: float, z: float) -> Array:
	var y := 0.0
	var quien = null
	for p in conf().puesto:
		if p.has("w"):
			continue
		var d := def(p.o)
		if d.has("alto") and rect(p).has_point(Vector2(x, z)) and float(d.alto) > y:
			y = float(d.alto)
			quien = p
	return [y, quien]

static func lugar(p: Dictionary) -> Transform3D:
	if p.has("w"):
		var b := Basis(Vector3.UP, [-PI / 2, 0.0, PI][int(p.w)])
		var q: Vector3 = [Vector3(2.885, p.y, p.u), Vector3(p.u, p.y, -2.465), Vector3(p.u, p.y, 2.485)][int(p.w)]
		return Transform3D(b, q)
	var y := 0.0
	if def(p.o).tipo == "mesa":
		y = base_en(p.x, p.z)[0]
	return Transform3D(Basis(Vector3.UP, int(p.get("g", 0)) * PI / 2), Vector3(p.x, y, p.z))

# ------------------------------------------------------------------ construir

static func armar(raiz: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "MiLado"
	raiz.add_child(n)
	for p in conf().puesto:
		poner(n, p)
	return marcas()

static func poner(n: Node3D, p: Dictionary) -> Node3D:
	var x := objeto(p.o)
	n.add_child(x)
	x.transform = lugar(p)
	x.set_meta("p", p)
	return x

static func objeto(id: String) -> Node3D:
	var c := conf()
	var d := def(id)
	var de := str(d.de)
	if de.begins_with("p:") and id.begins_with("p:"):
		return _lamina(load(Arte.textura(id.substr(2) + ".jpg", "posters")), Vector2(0.44, 0.62), false)
	if id.begins_with("f:"):
		return _lamina(foto(id.substr(2)), Vector2(0.42, 0.28), true)
	if Arte.hay("muebles", "cuarto_" + id):
		return Arte.escena("muebles", "cuarto_" + id)
	var o := Obra.new("Mio_" + id, hash(id) % 90 + 1)
	if de.begins_with("p:"):
		var base := 0.0
		if d.tipo == "muro":
			o.pieza(de.substr(2), Vector3(0, 0.12, 0.02), PI, float(d.get("m", 0.0)))
		else:
			o.pieza(de.substr(2), Vector3(0, base, 0), 0.0, float(d.get("m", 0.0)))
	else:
		match de.substr(2):
			"copa":
				# un vaso con cinta plateada
				o.cil("liso", Vector3.ZERO, 0.045, 0.045, 0.012, Color("3a2a20"), 20)
				o.cil("metal", Vector3(0, 0.012, 0), 0.034, 0.046, 0.12, Color("c9cdd2"), 20)
				o.cil("liso", Vector3(0, 0.055, 0), 0.0445, 0.0455, 0.018, Color("a51c30"), 20)
			"cama":
				o.cama(Vector3.ZERO, 0.0, Color(c.manta))
			"escritorio":
				o.escritorio(Vector3.ZERO, 0.0, 1.3, 0.65, Color("8a6246"))
			"silla":
				o.silla(Vector3.ZERO, 0.0)
			"librero":
				o.librero(Vector3.ZERO, 0.0, 0.9, 1.7)
			"alfombra":
				o.alfombra(Vector3.ZERO, 1.6, 1.2, Color(c.alfombra))
			"lampara":
				o.lampara_mesa(Vector3.ZERO, 0.0)
				o.foco(Vector3(0, 0.45, 0), Color(c.luz), 1.0, 4.5)
			"armario":
				_armario(o)
			"serie":
				var pts := []
				for i in 13:
					var u := i / 12.0
					pts.append(Vector3((u - 0.5) * 1.8, -absf(sin(u * PI * 3.0)) * 0.13, 0.03))
				for i in 12:
					var a: Vector3 = pts[i]
					var b: Vector3 = pts[i + 1]
					o.cil("liso", a, 0.003, 0.003, a.distance_to(b), Color("2f3a2e"), 5, Basis(Quaternion(Vector3.UP, (b - a).normalized())), false)
					o.cil("luz", b + Vector3(0, -0.045, 0.004), 0.013, 0.016, 0.034, Color(c.luz).lerp(Color.WHITE, 0.2), 8)
				o.foco(Vector3(-0.5, -0.1, 0.25), Color(c.luz), 0.45, 2.4)
				o.foco(Vector3(0.5, -0.1, 0.25), Color(c.luz), 0.45, 2.4)
			"tira":
				o.caja("liso", Vector3(0, 0, 0.012), Vector3(1.4, 0.03, 0.02), Color("d8d8d8"))
				o.caja("luz", Vector3(0, 0.028, 0.02), Vector3(1.38, 0.010, 0.02), Color(c.luz))
				o.foco(Vector3(0, 0.12, 0.28), Color(c.luz), 1.1, 3.2)
			"banderin":
				for i in 16:
					var u := i / 16.0
					o.caja("tela", Vector3(-0.38 + u * 0.76, -0.15 * (1.0 - u) , 0.012 + sin(u * 7.0) * 0.004), Vector3(0.049, 0.30 * (1.0 - u) + 0.012, 0.006), Color("8c1f2f") if i > 0 else Color("e9dfcb"))
			"corcho":
				o.caja("roble", Vector3(0, -0.28, 0.01), Vector3(0.84, 0.60, 0.022), Color("8a6246"))
				o.caja("adoquin" if false else "tela", Vector3(0, -0.255, 0.016), Vector3(0.78, 0.55, 0.022), Color("b98a58"))
				var fs := fotos()
				for i in 6:
					var q := Vector3(-0.26 + (i % 3) * 0.26, -0.21 + (i / 3) * 0.25, 0.032)
					if i >= fs.size():
						o.caja("liso", q, Vector3(0.12, 0.15, 0.004), [Color("f3ead6"), Color("e6d08a"), Color("cfe0d8")][i % 3], false, 0.8, Basis(Vector3.BACK, (i % 3 - 1) * 0.08))
					o.cil("liso", q + Vector3(0, 0.15, 0.0), 0.008, 0.008, 0.02, Color("b3202e"), 8, Basis(Vector3.RIGHT, PI / 2))
	var n := o.fin()
	for x in n.find_children("*", "ReflectionProbe", true, false):
		x.queue_free()
	if id == "banderin":
		var l := Label3D.new()
		l.text = Partida.CORTO.to_upper()
		l.font = load("res://demo/fuentes/GoudyBookletter1911.otf")
		l.font_size = 64
		l.pixel_size = 0.0017
		l.modulate = Color("f3e6cf")
		l.outline_size = 0
		l.position = Vector3(-0.10, 0.0, 0.024)
		n.add_child(l)
	if id == "corcho":
		var fs := fotos()
		for i in mini(6, fs.size()):
			var q := _lamina(foto(fs[i]), Vector2(0.2, 0.135), false)
			n.add_child(q)
			q.position = Vector3(-0.26 + (i % 3) * 0.26, -0.13 + (i / 3) * 0.25, 0.034)
			q.rotation.z = (i % 3 - 1) * 0.07
	return n

static func _lamina(t: Texture2D, s: Vector2, marco: bool) -> Node3D:
	var n := Node3D.new()
	if marco:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(s.x + 0.05, s.y + 0.05, 0.02)
		m.mesh = b
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("2a1f19")
		mt.roughness = 0.45
		m.material_override = mt
		m.position.z = 0.01
		n.add_child(m)
	var q := MeshInstance3D.new()
	var pl := QuadMesh.new()
	pl.size = s
	q.mesh = pl
	var p := StandardMaterial3D.new()
	p.albedo_texture = t
	p.roughness = 0.55 if not marco else 0.2
	p.metallic_specular = 0.35
	p.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	q.material_override = p
	q.position.z = 0.022 if marco else 0.006
	n.add_child(q)
	return n

static func _armario(o: Obra) -> void:
	var mad := Color("7d563c")
	o.en(Vector3.ZERO)
	for s in [-1, 1]:
		o.caja("nogal", Vector3(s * 0.56, 0, 0), Vector3(0.04, 2.05, 0.54), mad)
	o.caja("nogal", Vector3(0, 0, 0.25), Vector3(1.12, 2.05, 0.03), mad.darkened(0.2))
	for y in [0.04, 0.36, 2.02]:
		o.caja("nogal", Vector3(0, y, 0), Vector3(1.16 if y > 2.0 else 1.08, 0.04, 0.56), mad)
	o.cil("laton", Vector3(-0.54, 1.86, 0), 0.012, 0.012, 1.08, Color("c79a4b"), 8, Basis(Vector3.FORWARD, PI / 2))
	o.caja("nogal", Vector3(0.83, 0.08, -0.42), Vector3(0.54, 1.92, 0.035), mad.lightened(0.05), true, 0.8, Basis(Vector3.UP, 0.9))
	o.tope(Vector3.ZERO, Vector3(1.16, 2.1, 0.56))
	o.sombra(Vector3.ZERO, 0.0, 1.16, 0.56)
	var i := 0
	for k in Armario.ropa().tengo:
		var p: PackedStringArray = String(k).split("|")
		var pr: Dictionary = Persona.prendas()[p[0]]
		if pr.tipo in ["arriba", "completo"] and i < 7:
			var g: String = pr.g if pr.g != "u" else "m"
			var x := MeshInstance3D.new()
			x.mesh = Persona._malla_de("ropa_%s_%s" % [p[0], g])
			x.material_override = Persona._material_prenda(p[0], p[1])
			x.rotation.y = PI / 2
			x.scale = Vector3(0.6, 0.86, 0.6)
			x.position = Vector3(-0.42 + i * 0.14, 1.83 - 1.44 * 0.86, 0)
			o.raiz.add_child(x)
			i += 1

## Donde se para uno para usar cada cosa
static func marcas() -> Dictionary:
	var r := {}
	var al := func(p: Dictionary, lejos: float) -> Array:
		# del lado libre: el que queda mas hacia el centro del cuarto
		var mejor := []
		var md := INF
		for g in 4:
			var dir := Basis(Vector3.UP, g * PI / 2) * Vector3(0, 0, -1)
			var h := huella(p)
			var q := Vector3(p.x, 0.05, p.z) + dir * ((h.x if absf(dir.x) > 0.5 else h.y) * 0.5 + lejos)
			if q.x > X1 - 0.2 or q.x < -0.9 or q.z < Z0 + 0.25 or q.z > Z1 - 0.25:
				continue
			var estorba := 0.0
			for o in conf().puesto:
				if not o.has("w") and o != p and not def(o.o).get("plano", false) and def(o.o).tipo == "piso" and o.o != "silla" and rect(o).grow(0.22).has_point(Vector2(q.x, q.z)):
					estorba += 5.0
			var l := Vector2(q.x - 0.9, q.z).length() + estorba
			if l < md:
				md = l
				mejor = [q, atan2(dir.x, dir.z)]
		return mejor if not mejor.is_empty() else [Vector3(0.9, 0.05, 0.0), 0.0]
	var cama: Dictionary = puestos("cama")[0]
	var ar: Dictionary = puestos("armario")[0]
	var es: Dictionary = puestos("escritorio")[0]
	r.cama = al.call(cama, 0.12)
	r.armario = al.call(ar, 0.3)
	var f: Array = al.call(es, 0.36)
	r.silla = f
	if not puestos("silla").is_empty():
		var s: Dictionary = puestos("silla")[0]
		r.silla = [Vector3(s.x, 0.05, s.z + 0.03), int(s.g) * PI / 2]
	r.objeto = [Vector3(es.x, 0.775, es.z) + (f[0] - Vector3(es.x, 0.05, es.z)).normalized() * 0.1, f[1]]
	r.probador = [Vector3(0.75, 0.05, 0.35), atan2(-(ar.x - 0.75), -(ar.z - 0.35)) + PI + 0.35]
	return r

# ------------------------------------------------------------------ fotos que tomaste

static func fotos() -> Array:
	return Partida.v.get("album", [])

static func foto(n: String) -> Texture2D:
	var ruta := "user://fotos/%s.jpg" % n
	if FileAccess.file_exists(ruta):
		var im := Image.load_from_file(ruta)
		if im:
			im.generate_mipmaps()
			return ImageTexture.create_from_image(im)
	return load("res://demo/apertura/ventana.jpg")

static func guardar_foto(n: String, im: Image) -> void:
	DirAccess.make_dir_recursive_absolute("user://fotos")
	var s := im.get_size()
	var h := int(s.x / 1.5)
	if h < s.y:
		im = im.get_region(Rect2i(0, (s.y - h) / 2, s.x, h))
	im.resize(768, 512, Image.INTERPOLATE_LANCZOS)
	im.save_jpg("user://fotos/%s.jpg" % n, 0.88)
	var a: Array = Partida.v.get("album", [])
	if not n in a:
		a.append(n)
	Partida.v.album = a
	dar("f:" + n)

# ------------------------------------------------------------------ como se siente

## [palabra, frase de Theo, cuanto baja el estres al dormir 0..3]
static func ambiente() -> Array:
	var c := conf()
	var n := {"piso": 0, "muro": 0, "mesa": 0}
	for p in c.puesto:
		var t: String = def(p.o).tipo
		if not def(p.o).get("fijo", false):
			n[t] += 1
	var total: int = n.piso + n.muro + n.mesa
	var luces: int = puestos("lampara").size() + puestos("serie").size() + puestos("tira").size()
	var verdes: int = puestos("planta").size() + puestos("planta_g").size()
	var k := clampf(total * 0.16 + luces * 0.3 + verdes * 0.25, 0.0, 3.0)
	if total < 6:
		return ["De paso", "“Parece que en cualquier momento te vas a ir.” Lo dice de broma. Luego se te queda viendo.", k]
	if not fotos().is_empty() and c.puesto.any(func(p): return str(p.o).begins_with("f:")):
		return ["Tuyo", "“Espera, ¿esa la tomaste tú?” Se acerca a la foto. “Okay. Ahora sí vives aquí.”", k + 0.3]
	if puestos("consola").size() + puestos("dardos").size() >= 1:
		return ["De visitas", "“Voy a dejar de estudiar en la biblioteca”, dice Theo. No estudiaba en la biblioteca.", k]
	if verdes >= 2:
		return ["Vivo", "“Huele a planta”, dice Theo. “Es lo mejor que ha olido este cuarto en dos años.”", k]
	if n.muro >= 5:
		return ["Con mucho que decir", "Theo lee todos los pósters en orden, como si fuera un museo. Asiente en tres.", k]
	if luces >= 3:
		return ["Cálido", "Theo apaga la luz del techo para ver cómo queda. “No la vuelvas a prender nunca.”", k]
	return ["Tranquilo", "“Está bien”, dice Theo, dando una vuelta. “Está muy bien. Me das ganas de tender mi cama.” No la tiende.", k]
