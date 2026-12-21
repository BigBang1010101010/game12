extends Node3D
## Pruebas de errores: en cada interior pone el cuerpo del jugador en una rejilla de puntos y lo
## empuja en 8 direcciones con la misma fisica del juego. Marca:
##  TRAMPA  donde no puede salir en ninguna direccion
##  ENCIMA  donde termina parado sobre un mueble (mas de 25 cm del piso)
##  SALE    donde termina fuera del edificio o cayendo
## y si se puede llegar caminando desde la entrada (relleno por pasos de 30 cm).
const SALAS := ["admisiones", "comedor", "taller", "practica", "tribunal", "cuarto", "casa", "alberca", "rio", "cancha", "estadio", "pista"]
var cuerpo: CharacterBody3D
var _ok := 0

func _ready() -> void:
	Partida.nueva()
	var m := Mundo.new()
	add_child(m)
	cuerpo = CharacterBody3D.new()
	cuerpo.collision_layer = 2
	cuerpo.collision_mask = 1 | 4
	cuerpo.floor_max_angle = deg_to_rad(64)
	cuerpo.floor_snap_length = 0.35
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.3
	s.height = 1.7
	c.shape = s
	c.position.y = 0.85
	cuerpo.add_child(c)
	add_child(cuerpo)
	var lista := SALAS if OS.get_environment("SALAS") == "" else Array(OS.get_environment("SALAS").split(","))
	for n in lista:
		var sala: Dictionary
		if n == "casa":
			sala = Interiores.casa(m, "8a7c74")
		else:
			sala = Callable(Interiores, n).call(m)
		sala.nodo.position = Vector3(3000, 0, 0)
		add_child(sala.nodo)
		m.adentro(true)
		for i in 3:
			await get_tree().physics_frame
		if OS.get_environment("SONDA") != "":
			# barre una linea fina: x fija, z de -1.5 a 1.5
			var xs := float(OS.get_environment("SONDA"))
			for rr in [0.29, 0.43]:
				radio_prueba = rr
				var lib := ""
				var zz := -1.5
				while zz <= 1.5:
					lib += "." if not _choca(Vector3(3000 + xs, 0.02, zz)) else "#"
					zz += 0.05
				print("x=", xs, " r=", rr, "  ", lib)
			radio_prueba = 0.29
			continue
		await _revisar(n, sala)
		sala.nodo.queue_free()
		await get_tree().physics_frame
		await get_tree().physics_frame
	print("FIN PRUEBA")
	get_tree().quit()

var radio_prueba := 0.29
func _choca(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = radio_prueba
	s.height = 1.6
	q.shape = s
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.86, 0))
	q.collision_mask = 1 | 4
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _piso(p: Vector3) -> float:
	var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), p + Vector3(0, -2.0, 0), 1 | 4)
	var h := get_world_3d().direct_space_state.intersect_ray(r)
	return h.position.y if h else -99.0

## mueve el cuerpo como en el juego durante t segundos; devuelve donde termina
func _empuja(p: Vector3, dir: Vector3, t := 0.6) -> Vector3:
	cuerpo.global_position = p
	cuerpo.velocity = Vector3.ZERO
	var dt := 1.0 / 60.0
	for i in int(t / dt):
		var v := dir * 1.6
		v.y = cuerpo.velocity.y - 18.0 * dt if not cuerpo.is_on_floor() else -0.5
		cuerpo.velocity = v
		cuerpo.move_and_slide()
	return cuerpo.global_position

func _revisar(n: String, sala: Dictionary) -> void:
	var org: Vector3 = sala.nodo.global_position
	var entra: Vector3 = org + sala.marcas[sala.marcas.keys()[0]][0]
	if sala.marcas.has("entra"):
		entra = org + sala.marcas.entra[0]
	# zona a revisar: alrededor de todas las marcas
	var mn := Vector3(1e9, 0, 1e9)
	var mx := -mn
	for k in sala.marcas:
		var q: Vector3 = sala.marcas[k][0]
		mn = Vector3(minf(mn.x, q.x), 0, minf(mn.z, q.z))
		mx = Vector3(maxf(mx.x, q.x), 0, maxf(mx.z, q.z))
	mn -= Vector3(6, 0, 6)
	mx += Vector3(6, 0, 6)
	var paso := 0.3
	var libres := {}
	var x := mn.x
	while x <= mx.x:
		var z := mn.z
		while z <= mx.z:
			var p := org + Vector3(x, 0, z)
			var y := _piso(p)
			if y > -0.3 and y < 0.2 and not _choca(Vector3(p.x, y + 0.02, p.z)):
				libres[Vector2i(roundi(x / paso), roundi(z / paso))] = Vector3(p.x, y + 0.02, p.z)
			z += paso
		x += paso
	# relleno desde la entrada: que puntos se alcanzan caminando
	var inicio := Vector2i(roundi((entra.x - org.x) / paso), roundi((entra.z - org.z) / paso))
	var mejor := inicio
	var dmin := 1e9
	for k in libres:
		var dd: float = Vector2(k - inicio).length()
		if dd < dmin:
			dmin = dd
			mejor = k
	var alcanza := {mejor: true}
	var cola := [mejor]
	var vecinos := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not cola.is_empty():
		var k: Vector2i = cola.pop_front()
		for v in vecinos:
			var w: Vector2i = k + v
			if libres.has(w) and not alcanza.has(w):
				var fin := _empuja(libres[k], Vector3(v.x, 0, v.y), paso / 1.6 + 0.02)
				if Vector2(fin.x - libres[w].x, fin.z - libres[w].z).length() < 0.16:
					alcanza[w] = true
					cola.append(w)
	# en cada punto alcanzable: 8 empujones
	var trampas := []
	var encima := []
	var sale := []
	for k in alcanza:
		var p: Vector3 = libres[k]
		var mueve := 0.0
		for a in 8:
			var dir := Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0))
			var fin := _empuja(p, dir)
			mueve = maxf(mueve, Vector2(fin.x - p.x, fin.z - p.z).length())
			if fin.y > p.y + 0.25:
				encima.append([k, fin - org])
			if fin.y < p.y - 0.6:
				sale.append([k, fin - org])
		if mueve < 0.05:
			trampas.append(p - org)
	if OS.get_environment("MAPA") != "":
		var kz := alcanza.keys().map(func(q): return q.y)
		var kx := alcanza.keys().map(func(q): return q.x)
		for zz in range(kz.min() - 2, kz.max() + 3):
			var fila := ""
			for xx in range(kx.min() - 2, kx.max() + 3):
				var q := Vector2i(xx, zz)
				fila += "o" if alcanza.has(q) else ("." if libres.has(q) else "#")
			print(fila)
	print("SALA %s: puntos libres %d, se llega a %d desde la entrada" % [n, libres.size(), alcanza.size()])
	# pasos angostos: con un cuerpo 14 cm mas ancho, ¿que partes quedan aisladas?
	radio_prueba = 0.43
	var holgado := {}
	for k in alcanza:
		if not _choca(libres[k]):
			holgado[k] = true
	radio_prueba = 0.29
	var ini2 := mejor
	if not holgado.has(ini2):
		for k in holgado:
			ini2 = k
			break
	var vis := {ini2: true}
	var c2 := [ini2]
	while not c2.is_empty():
		var k: Vector2i = c2.pop_front()
		for v in vecinos:
			var w: Vector2i = k + v
			if holgado.has(w) and not vis.has(w):
				vis[w] = true
				c2.append(w)
	var aislados := holgado.keys().filter(func(q): return not vis.has(q))
	print("  (holgado %d, conectado %d)" % [holgado.size(), vis.size()])
	if aislados.size() > 8:
		var cx := 0.0
		var cz := 0.0
		for q in aislados:
			cx += q.x * paso
			cz += q.y * paso
		print("  PASO ANGOSTO: %d puntos solo se alcanzan pasando por un hueco de menos de 1 m; zona cerca de (%.1f, %.1f)" % [aislados.size(), cx / aislados.size(), cz / aislados.size()])
	for t in trampas:
		print("  TRAMPA en ", t)
	var vistos := {}
	for e in encima:
		var r := Vector2i(roundi(e[1].x), roundi(e[1].z))
		if not vistos.has(r):
			vistos[r] = 1
			print("  ENCIMA desde ", Vector3(e[0].x * paso, 0, e[0].y * paso), " termina en ", e[1])
	for e in sale:
		print("  SALE desde ", Vector3(e[0].x * paso, 0, e[0].y * paso), " termina en ", e[1])
