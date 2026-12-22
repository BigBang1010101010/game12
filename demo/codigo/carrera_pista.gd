extends Carrera
class_name CarreraPista
## Vista de una prueba de atletismo (MotorPista). Velocidad: "Salida" al disparo (no antes:
## una salida en falso descalifica), luego "Zancada" con la zona verde y "Ritmo".
## Fondo: la zancada va sola; tú decides el ritmo, si vas por fuera para no encerrarte
## y cuándo rematar.

var sala: Dictionary
var figuras := []
var fondo := false
var dist := 400.0

func correr(dir: Director, sl: Dictionary, ev_id: String, parts: Array, yo: int, tit: String) -> Dictionary:
	sala = sl
	preparar(dir, tit)
	mi = yo
	s = MotorPista.nuevo(ev_id, parts, rng)
	fondo = s.fondo
	dist = s.dist
	acelera = 2.0 if dist > 1000.0 else (1.4 if dist > 600.0 else 1.0)
	if fondo:
		botones("Salida", "Ritmo: Normal", "Ir por fuera")
	else:
		botones("Salida", "Ritmo: Normal")
	var f := d.ficha_jugador()
	var gente := RandomNumberGenerator.new()
	gente.seed = 21
	for i in parts.size():
		var p: Persona
		if i == mi:
			var c: Dictionary = f[1].duplicate()
			c.tinte = "8b1e2d"
			c.pantalon = "1d1d1d"
			p = Persona.nueva(f[0], c)
		else:
			var gid := "g%d" % (i % 10 + 1)
			Gente.uno(gid, gente).free()
			p = Persona.nueva(gid, {"tinte": Uniforme.color(parts[i].get("esc", "")), "pantalon": "1d1d1d"})
		sala.nodo.add_child(p)
		p.uniformar("pista", "8b1e2d" if i == mi else Uniforme.color(parts[i].get("esc", "")), "17171c")
		p.tocar("Quieto", 0.0)
		figuras.append(p)
	_mover()
	d.cine.current = true
	d.cine.fov = 50
	_camara(0.0)
	orden("En sus marcas…", 1.6)
	if fondo:
		await ensena("fondo", ["La zancada va sola. Tú decides el ritmo y la táctica.", "Ir por fuera cuesta metros, pero evita que te encierren.", "Remate: es tu último cambio. Muy temprano y te apagas antes de la meta."])
	else:
		await ensena("pista", ["Salida: espera el disparo. Una salida en falso descalifica.", "Zancada: toca al compás hasta la meta.", "Ritmo cambia cuánta energía gastas."], "Zancada")
	listo = true
	var r: Dictionary = await termino
	return r

func compas() -> Array:
	var n: Dictionary = s.n[mi]
	return [n.fase, n.zona if not fondo else 0.0, n.energia, -1.0]

func accion() -> void:
	if float(s.n[mi].reaccion) < 0.0:
		_ent.salida = true
	elif fondo:
		_ent.remate = not s.n[mi].remate
	else:
		_ent.toque = true

func accion2() -> void:
	var r := (int(s.n[mi].esf) + 1) % 3
	_ent.ritmo = r
	_b2.text = "Ritmo: " + MotorPista.NOMBRES_RITMO[r]

func accion3() -> void:
	if fondo:
		_ent.fuera = not s.n[mi].fuera

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	var ps := pasos(dt)
	dt = ps[1]
	var antes: float = s.t
	if antes < -0.9 and float(s.t) + dt >= -0.9:
		orden("Listos…", 1.0)
	var eventos := []
	var mia := tomar_entrada() if not auto else {}
	for k in int(ps[0]):
		var ent := {}
		for i in s.n.size():
			ent[i] = MotorPista.piloto(s, i, rng, punteria if i == mi else -1.0, dt) if (i != mi or auto) else (mia if k == 0 else {})
		MotorPista.paso(s, dt, ent, rng)
		eventos.append_array(s.eventos)
	s.eventos = eventos
	dt *= int(ps[0])
	for ev in s.eventos:
		match ev[0]:
			"disparo":
				ui.suena("silbato", -2)
				orden("¡BANG!", 0.5)
				for p in figuras:
					p.tocar("Trotar" if p.anim.has_animation("Trotar") else "Caminar", 0.1)
			"falsa":
				if ev[1] == mi:
					aviso("Salida en falso: descalificado", 2.5)
				else:
					aviso("Salida en falso en el carril %d" % (int(ev[1]) + 1), 1.2)
			"salio":
				if ev[1] == mi:
					aviso("Reacción %.3f s" % float(s.n[mi].reaccion), 1.0)
			"meta":
				if ev[1] == mi:
					aviso("¡Meta! %s" % Marcas.fmt(float(s.n[mi].tiempo)), 1.6)
	_mover()
	var yo: Dictionary = s.n[mi]
	if float(yo.reaccion) >= 0.0:
		if fondo:
			_b1.text = "Rematar" if not yo.remate else "Aflojar"
			if _b3:
				_b3.text = "Ir por dentro" if yo.fuera else "Ir por fuera"
			if yo.encerrado:
				aviso("Vas encerrado", 0.5)
		else:
			_b1.text = "Zancada"
	var lugar := 1
	for n in s.n:
		if n != yo and float(n.pos) > float(yo.pos):
			lugar += 1
	info.text = "%s   ·   %s   ·   %d m   ·   lugar %d de %d" % [titulo, Marcas.fmt(maxf(0.0, float(s.t))), int(minf(float(yo.pos), dist)), lugar, s.n.size()]
	barra.queue_redraw()
	_camara(dt)
	fotos_auto()
	var fuera: bool = float(yo.tiempo) > 0.0 or yo.dq != ""
	if fuera:
		s["_espera"] = float(s.get("_espera", 0.0)) + dt
	if s.fin or (fuera and float(s.get("_espera", 0.0)) > 4.0):
		_terminar()

## Posición en la pista: x metros a lo largo del carril (carril puede ser decimal)
func _punto(x: float, carril: float) -> Array:
	var r: float = sala.radio + (carril + 0.5) * sala.carril
	var recta: float = sala.recta
	var curva := PI * r
	var vuelta := 2.0 * recta + 2.0 * curva
	x = fposmod(x, vuelta)
	if x < recta:
		return [Vector3(r, 0.05, recta / 2 - x), PI]
	x -= recta
	if x < curva:
		var a := x / r
		return [Vector3(cos(a) * r, 0.05, -recta / 2 - sin(a) * r), PI + a]
	x -= curva
	if x < recta:
		return [Vector3(-r, 0.05, -recta / 2 + x), 0.0]
	x -= recta
	var a2 := x / r
	return [Vector3(-cos(a2) * r, 0.05, recta / 2 + sin(a2) * r), a2]

func _mover() -> void:
	var recta: float = sala.recta
	for i in s.n.size():
		var n: Dictionary = s.n[i]
		var p: Persona = figuras[i]
		var pos := minf(float(n.pos), dist)
		if dist <= 100.0:
			# recta (con la extensión de la recta para 100 m)
			var r: float = sala.radio + (i + 0.5) * sala.carril
			p.position = Vector3(r, 0.05, -recta / 2 + (dist - pos))
			p.rotation.y = PI
		else:
			var carril := float(i)
			if fondo:
				var corte: float = s.corte
				carril = lerpf(float(i) if corte > 0.0 else 0.0, 0.0, clampf((pos - corte) / 60.0, 0.0, 1.0)) if corte > 0.0 else 0.0
				carril += float(n.lado) * 0.9 + float(i % 3) * 0.12
			var q := _punto(recta - dist + pos, carril)
			p.position = q[0]
			p.rotation.y = q[1]
		if float(n.reaccion) >= 0.0:
			p.anim.speed_scale = clampf(float(n.v) / 5.0, 0.5, 2.4)

func _camara(dt: float) -> void:
	var p: Persona = figuras[mi]
	var adelante := -p.global_basis.z
	var meta := p.global_position - adelante * 7.0 + Vector3(0, 3.2, 0) + adelante.cross(Vector3.UP) * 3.0
	d.cine.global_position = meta if dt == 0.0 else d.cine.global_position.lerp(meta, clampf(dt * 3.0, 0.0, 1.0))
	d.cine.look_at(p.global_position + adelante * 3.0 + Vector3(0, 1.0, 0))

func _terminar() -> void:
	acabo = true
	var g := 0
	while not s.fin and g < 20000:
		var ent := {}
		for i in s.n.size():
			ent[i] = MotorPista.piloto(s, i, rng)
		MotorPista.paso(s, MotorPista.DT, ent, rng)
		g += 1
	var r := MotorPista.resultado(s)
	await get_tree().create_timer(1.0).timeout
	for p in figuras:
		p.queue_free()
	cerrar()
	termino.emit(r)
