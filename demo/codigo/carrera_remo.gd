extends Carrera
class_name CarreraRemo
## Vista de una regata en ocho (MotorBote). Tú remas en tu asiento: "Palada" cuando la marca
## pase por la zona verde, al compás del bote. El timonel da las órdenes (Power 10, sube dos,
## sincroniza, sprint) y se ven arriba; cumplirlas te gana el asiento. Si vas fuera de tiempo,
## el bote se frena. En una carrera "head" los botes salen uno tras otro: gana el menor tiempo.

var sala: Dictionary
var botes := []          # {nodo, remos, gente, fase}
const TRAMO := 170.0      # metros de rio que se ven antes del siguiente corte de camara
var _corte := -1
var _toma := 0
var _x := []

func correr(dir: Director, sl: Dictionary, dist: float, tipo: String, lista: Array, jugador: Dictionary, tit: String) -> Dictionary:
	sala = sl
	preparar(dir, tit)
	s = MotorBote.nuevo(dist, tipo, lista, jugador, rng)
	mi = int(s.yo)
	acelera = 4.0 if tipo == "head" else 2.5
	botones("Palada", "—")
	_b2.disabled = true
	var gente := RandomNumberGenerator.new()
	gente.seed = 5
	var n := lista.size()
	for k in n:
		var b := _bote(k, Color(Uniforme.color(lista[k].nombre)), k == mi, gente)
		var x := (k - (n - 1) / 2.0) * 14.0 if tipo != "head" else (k % 3 - 1) * 14.0
		x *= 9.5 / 14.0
		_x.append(x)
		b[0].position = Vector3(x, 0, float(sala.inicio))
		botes.append({"nodo": b[0], "remos": b[1], "gente": b[2], "fase": 0.0})
	d.cine.current = true
	d.cine.fov = 50
	_camara(0.0)
	orden("Atención…" if tipo != "head" else "Salen uno tras otro: gana el menor tiempo", 1.5)
	await ensena("remo", ["Palada: rema al mismo compás que los otros siete. Fuera de tiempo, frenas el bote.", "El timonel grita órdenes arriba de la pantalla. Cumplirlas te gana el asiento."], "Palada")
	listo = true
	var r: Dictionary = await termino
	return r

func _bote(i: int, color: Color, propio: bool, rng: RandomNumberGenerator) -> Array:
	var raiz := Node3D.new()
	sala.nodo.add_child(raiz)
	# el mismo casco de cedro de la feria; el color de cada equipo va en las palas
	var casco := BoteOcho.new()
	raiz.add_child(casco)
	casco._casco()
	casco.position.y = -0.14
	var remos := []
	var gente := []
	var mr := StandardMaterial3D.new()
	mr.albedo_color = Color("e9e4d8")
	var mp := StandardMaterial3D.new()
	mp.albedo_color = color.lightened(0.25)
	for k in 8:
		var z := -5.6 + k * 1.45
		var lado := 1.0 if k % 2 == 0 else -1.0
		var g: Node3D = null
		# gente de verdad en tu bote y en los rivales cercanos; en las regatas largas, los lejanos van simplificados
		if propio or s.botes.size() <= 3:
			var gid := "g%d" % ((k * (3 if not propio else 1) + i * 5) % 16 + 1)
			Gente.uno(gid, rng).free()
			var p := Persona.nueva(gid)
			raiz.add_child(p)
			p.uniformar("remo", "8b1e2d" if propio else color.to_html(false), "17171c")
			p.position = Vector3(0, -0.2, z)
			p.rotation.y = PI
			Nado.preparar(p, "Sentado")
			g = p
		else:
			g = MeshInstance3D.new()
			var c := CapsuleMesh.new()
			c.radius = 0.2
			c.height = 0.95
			(g as MeshInstance3D).mesh = c
			(g as MeshInstance3D).material_override = mp
			g.position = Vector3(0, 0.3, z)
			raiz.add_child(g)
		g.set_meta("z", z)
		gente.append(g)
		# el soporte del remo sale 80 cm del casco; el remo gira ahi
		var br := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.62, 0.02, 0.03)
		br.mesh = bm
		br.material_override = mr
		br.position = Vector3(lado * 0.52, 0.16, z + 0.32)
		br.rotation.z = lado * 0.25
		raiz.add_child(br)
		var piv := Node3D.new()
		piv.position = Vector3(lado * 0.8, 0.24, z + 0.32)
		raiz.add_child(piv)
		var remo := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.022
		rm.bottom_radius = 0.022
		rm.height = 3.6
		remo.mesh = rm
		remo.material_override = mr
		remo.rotation.x = PI / 2
		remo.position = Vector3(0, 0, -0.95)      # -Z del soporte es hacia el agua
		piv.add_child(remo)
		var pala := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.02, 0.22, 0.52)
		pala.mesh = pb
		pala.material_override = mp
		pala.position = Vector3(0, 0, -2.9)
		piv.add_child(pala)
		piv.set_meta("lado", lado)
		piv.set_meta("pala", pala)
		remos.append(piv)
	return [raiz, remos, gente]

func _reman(vb: Dictionary) -> void:
	var fx := fposmod(float(vb.fase), 1.0)
	var jala := fx < 0.5
	for q in vb.gente.size():
		var g: Node3D = vb.gente[q]
		var piv: Node3D = vb.remos[q]
		var z: float = g.get_meta("z")
		var mango: Vector3
		if g is Persona:
			mango = Nado.palada(g, fx, vb.nodo.to_global(Vector3(0, 0.10, z + 0.06)), vb.nodo.to_global(Vector3(0, 0.0, z + 0.50)), -vb.nodo.global_basis.z, 0.5 * (g as Persona).modelo.scale.x)
		else:
			mango = vb.nodo.to_global(Vector3(0, 0.45, z + 0.35 * cos(fx * TAU)))
		var d := piv.global_position - mango
		d.y = -0.17 if jala else 0.03
		piv.look_at(piv.global_position + d, Vector3.UP)
		(piv.get_meta("pala") as Node3D).rotation.z = 0.0 if jala else PI / 2

## El bote avanza en metros de verdad. Cada tramo, un corte: otra camara y otra vez el principio del rio
func _pon(k: int) -> void:
	var yo := minf(float(s.botes[mi].pos), float(s.dist))
	var z := float(sala.inicio) - fmod(yo, TRAMO) - (minf(float(s.botes[k].pos), float(s.dist) + 30.0) - yo)
	var n: Node3D = botes[k].nodo
	# de una por una se ven; las que van muy lejos ya no caben en este tramo
	n.visible = z < 78.0 and z > -230.0
	n.position = Vector3(Rio.curva(z) + _x[k], 0.35, z)
	n.rotation.y = -atan2(Rio.curva(z - 1.0) - Rio.curva(z + 1.0), 2.0)

func _camara(dt: float) -> void:
	var b: Node3D = botes[mi].nodo
	var n := int(minf(float(s.botes[mi].pos), float(s.dist)) / TRAMO)
	if n != _corte:
		_corte = n
		_toma = n % 4
		dt = 0.0
	var ba := b.global_basis
	var meta: Vector3 = b.global_position + ba * [Vector3(8.0, 2.4, -9.0), Vector3(-9.5, 1.7, -4.0), Vector3(6.0, 5.2, 13.0), Vector3(-6.5, 3.0, -12.0)][_toma]
	d.cine.global_position = meta if dt == 0.0 else d.cine.global_position.lerp(meta, clampf(dt * 9.0, 0.0, 1.0))
	d.cine.look_at(b.global_position + ba * Vector3(0, 0.3, [-0.5, -1.0, -3.0, 0.5][_toma]))

func compas() -> Array:
	var b: Dictionary = s.botes[mi]
	return [fmod(float(s.fase), 1.0), s.zona, float(b.w) / float(b.w_max), -1.0]

func accion() -> void:
	_ent.jalon = true
	ui.suena("remo", -10, randf_range(0.95, 1.05))

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	var ps := pasos(dt)
	dt = ps[1]
	var mia := tomar_entrada()
	var eventos := []
	for k in int(ps[0]):
		var e: Dictionary = MotorBote.piloto(s, rng, punteria, dt) if auto else (mia if k == 0 else {})
		MotorBote.paso(s, dt, e, rng)
		eventos.append_array(s.eventos)
	s.eventos = eventos
	dt *= int(ps[0])
	for ev in s.eventos:
		match ev[0]:
			"salida":
				ui.suena("silbato", -6)
				orden("¡Remen!", 0.6)
			"llamada":
				orden("Timonel: " + str(ev[1]), 2.4)
			"cumpliste":
				aviso("Cumpliste la orden", 0.8)
			"fallaste":
				aviso("No seguiste la orden", 0.8)
			"meta":
				if ev[1] == mi:
					aviso("¡Meta! %s" % Marcas.fmt(float(s.botes[mi].tiempo)), 1.6)
	for k in s.botes.size():
		var b: Dictionary = s.botes[k]
		var vb: Dictionary = botes[k]
		var t_b: float = float(s.t) - float(b.salida)
		if t_b > 0.0 and float(b.tiempo) < 0.0:
			vb.fase = float(vb.fase) + dt * float(b.spm) / 60.0
		if k == mi:
			vb.fase = fmod(float(s.fase), 1.0) + floor(float(vb.fase))
		_pon(k)
		# los rivales se turnan: cada cuadro se mueve la gente de uno
		if k == mi or Engine.get_process_frames() % maxi(1, s.botes.size() - 1) == (k if k < mi else k - 1):
			_reman(vb)
	var yo: Dictionary = s.botes[mi]
	var lugar := 1
	for b in s.botes:
		if b != yo and float(b.pos) > float(yo.pos) and s.tipo != "head":
			lugar += 1
	info.text = "%s   ·   %s   ·   %d m   ·   %d paladas/min%s" % [titulo, Marcas.fmt(maxf(0.0, float(s.t) - float(yo.salida))), int(minf(float(yo.pos), float(s.dist))), int(yo.spm), ("   ·   lugar %d de %d" % [lugar, s.botes.size()]) if s.tipo != "head" else ""]
	barra.queue_redraw()
	_camara(dt)
	fotos_auto()
	if float(yo.tiempo) > 0.0:
		s["_espera"] = float(s.get("_espera", 0.0)) + dt
	if s.fin or float(s.get("_espera", 0.0)) > 5.0:
		_terminar()

func _terminar() -> void:
	acabo = true
	var g := 0
	while not s.fin and g < 60000:
		MotorBote.paso(s, MotorBote.DT, {}, rng)
		g += 1
	var r := MotorBote.resultado(s)
	await get_tree().create_timer(1.0).timeout
	for b in botes:
		b.nodo.queue_free()
	cerrar()
	termino.emit(r)
