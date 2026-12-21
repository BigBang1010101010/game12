extends Carrera
class_name CarreraPista
## 400 m planos. "Zancada" a tiempo con la zona verde; "Apretar" sube el ritmo y gasta
## más aire. Quien se queda sin aire en la última recta se apaga.

var sala: Dictionary
var corredores := []     # {p, s (metros), v, nivel, fin, carril}
var yo := 2
var esfuerzo := 1        # 0 suave, 1 normal, 2 a fondo
const ESF := [0.92, 1.0, 1.08]
const DRENA := [-0.01, 0.018, 0.05]
const NOMBRES := ["Suave", "Normal", "A fondo"]

func correr(dir: Director, s: Dictionary, n: float, rivales: Array) -> Dictionary:
	sala = s
	preparar(dir, n)
	periodo = 0.62 - 0.012 * nivel
	botones("Zancada", "Ritmo: Normal")
	var f := d.ficha_jugador()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 6:
		var p: Persona
		if i == yo:
			var c: Dictionary = f[1].duplicate()
			c.tinte = "8b1e2d"
			c.pantalon = "1d1d1d"
			p = Persona.nueva(f[0], c)
		else:
			var gid := "g%d" % (i + 2)
			Gente.uno(gid, rng).free()
			p = Persona.nueva(gid, {"tinte": ["1b3a78", "2f6b3b", "c9a227", "4b2a66", "e2781e"][i % 5], "pantalon": "1d1d1d"})
		sala.nodo.add_child(p)
		var nv: float = nivel if i == yo else float(rivales[min(i if i < yo else i - 1, rivales.size() - 1)]) if not rivales.is_empty() else 4.0
		# salida escalonada: cada carril exterior arranca más adelante para correr lo mismo
		var adelanto: float = i * sala.carril * PI
		corredores.append({"p": p, "s": adelanto, "inicio": adelanto, "v": 0.0, "nivel": nv, "fin": -1.0, "carril": i, "ritmo": rng.randf_range(0.93, 1.0)})
		_coloca(corredores[-1])
		p.tocar("Quieto", 0.0)
	d.cine.current = true
	d.cine.fov = 50
	_camara(0.0)
	aviso("En sus marcas", 1.2)
	await get_tree().create_timer(1.4).timeout
	aviso("¡Fuera!", 0.6)
	ui.suena("destello", -6)
	for c in corredores:
		c.p.tocar("Trotar", 0.2)
	listo = true
	var r: Dictionary = await termino
	return r

## Posición en la pista: s = metros recorridos desde la meta, en el carril dado
func _punto(s: float, carril: int) -> Array:
	var r: float = sala.radio + (carril + 0.5) * sala.carril
	var recta: float = sala.recta
	var curva := PI * r
	var vuelta := 2.0 * recta + 2.0 * curva
	s = fmod(s, vuelta)
	# recta principal (x=+r) hacia -z, curva norte, recta de enfrente hacia +z, curva sur
	if s < recta:
		return [Vector3(r, 0.05, recta / 2 - s), PI]
	s -= recta
	if s < curva:
		var a := s / r
		return [Vector3(cos(a) * r, 0.05, -recta / 2 - sin(a) * r), PI + a]
	s -= curva
	if s < recta:
		return [Vector3(-r, 0.05, -recta / 2 + s), 0.0]
	s -= recta
	var a2 := s / r
	return [Vector3(-cos(a2) * r, 0.05, recta / 2 + sin(a2) * r), a2]

func _coloca(c: Dictionary) -> void:
	var q := _punto(c.s, c.carril)
	c.p.position = q[0]
	c.p.rotation.y = q[1]

func _camara(dt: float) -> void:
	var p: Persona = corredores[yo].p
	var adelante := -p.global_basis.z
	var meta := p.global_position - adelante * 7.0 + Vector3(0, 3.2, 0) + adelante.cross(Vector3.UP) * 3.0
	d.cine.global_position = meta if dt == 0.0 else d.cine.global_position.lerp(meta, clampf(dt * 3.0, 0.0, 1.0))
	d.cine.look_at(p.global_position + adelante * 3.0 + Vector3(0, 1.0, 0))

func golpe(p: float) -> void:
	if p < 0.2:
		aviso("Pisada fuera de ritmo", 0.4)

func accion2() -> void:
	if not listo or acabo:
		return
	esfuerzo = (esfuerzo + 1) % 3
	_b2.text = "Ritmo: " + NOMBRES[esfuerzo]

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	t += dt
	avanzar_marcador(dt)
	if auto:
		pilotar(dt)
		var faltan: float = 400.0 - (corredores[yo].s - corredores[yo].inicio)
		if faltan < 120.0 and esfuerzo < 2 and aire > 0.25:
			accion2()
		elif aire < 0.2 and esfuerzo == 2:
			accion2()
	if t - _ultimo > periodo * 1.6:
		calidad = lerpf(calidad, 0.5, dt * 1.2)
	aire = clampf(aire - dt * DRENA[esfuerzo], 0.0, 1.0)
	var todos := true
	for i in corredores.size():
		var c: Dictionary = corredores[i]
		var base := 5.2 + 0.35 * float(c.nivel)
		if i == yo:
			c.v = base * calidad * ESF[esfuerzo] * (0.7 + 0.3 * aire)
		else:
			var recorrido: float = c.s - c.inicio
			c.v = base * float(c.ritmo) * (1.03 if recorrido > 300.0 else 0.98)
		if c.fin < 0.0:
			c.s += c.v * dt
			if c.s - c.inicio >= 400.0:
				c.fin = t
				if i == yo:
					aviso("¡Meta!", 1.2)
			todos = false
		_coloca(c)
		c.p.anim.speed_scale = clampf(c.v / 5.0, 0.6, 2.2)
	var lugar := 1
	for c in corredores:
		if c != corredores[yo] and (c.s - c.inicio) > (corredores[yo].s - corredores[yo].inicio):
			lugar += 1
	info.text = "400 m planos   ·   %s   ·   %d m   ·   lugar %d de 6" % [Carrera.fmt(t), mini(400, int(corredores[yo].s - corredores[yo].inicio)), lugar]
	_camara(dt)
	if corredores[yo].fin > 0.0 and (todos or t - corredores[yo].fin > 5.0):
		_terminar()

func _terminar() -> void:
	acabo = true
	var lista := []
	for i in corredores.size():
		var c: Dictionary = corredores[i]
		var tt: float = c.fin if c.fin > 0.0 else t + (400.0 - (c.s - c.inicio)) / maxf(c.v, 0.1)
		lista.append([tt, i])
	lista.sort()
	var lugar := 1
	for k in lista.size():
		if lista[k][1] == yo:
			lugar = k + 1
	var r := {"tiempo": corredores[yo].fin, "lugar": lugar}
	await get_tree().create_timer(1.0).timeout
	for c in corredores:
		c.p.queue_free()
	cerrar()
	termino.emit(r)
