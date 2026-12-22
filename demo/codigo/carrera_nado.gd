extends Carrera
class_name CarreraNado
## Vista de una prueba de natación (MotorNado). "Salida" al oír la señal (antes descalifica),
## luego "Brazada" con la zona verde; "Respirar" cuando falte aire (libre y mariposa) y
## "Vuelta" cerca de la pared; "Ritmo" cambia entre suave, normal y a fondo.
## La alberca de 50 m se usa con el recorrido de 25 yardas, como en los duales.

const YARDA := 0.9144
var sala: Dictionary
var figuras := []
var tirado := []          # ya se tiró al agua
var _senal := false

func correr(dir: Director, sl: Dictionary, ev_id: String, parts: Array, yo: int, tit: String) -> Dictionary:
	sala = sl
	preparar(dir, tit)
	mi = yo
	s = MotorNado.nuevo(ev_id, parts, rng)
	acelera = 1.5 if float(s.dist) > 150.0 else 1.0
	botones("Salida", "Respirar", "Ritmo: Normal")
	var f := d.ficha_jugador()
	var gente := RandomNumberGenerator.new()
	gente.seed = 11
	for i in parts.size():
		var p: Persona
		if i == mi:
			var c: Dictionary = f[1].duplicate()
			c.tinte = "7a1424"
			c.pantalon = "7a1424"
			p = Persona.nueva(f[0], c)
		else:
			var gid := "g%d" % (i % 10 + 1)
			Gente.uno(gid, gente).free()
			p = Persona.nueva(gid, {"tinte": Uniforme.color(parts[i].get("esc", "")), "pantalon": Uniforme.color(parts[i].get("esc", ""))})
		sala.nodo.add_child(p)
		var ue := "8b1e2d" if i == mi else Uniforme.color(parts[i].get("esc", ""))
		p.uniformar("nado", ue, Color(ue).darkened(0.55).to_html(false))
		p.position = Vector3(_x(i), 0.77, sala.largo / 2 + 0.6)
		p.rotation = Vector3.ZERO
		p.tocar("Quieto", 0.0)
		figuras.append(p)
		tirado.append(false)
	if s.estilo == "dorso":
		for i in figuras.size():
			_al_agua(i, false)
	d.cine.current = true
	d.cine.fov = 55
	_camara(0.0)
	orden("Nadadores, a sus marcas…", 2.0)
	await ensena("nado", ["Salida: espera la señal. Si te adelantas, te descalifican.", "Brazada: toca al compás de la barra. Respirar: cuando baje la barra azul. Cerca de la pared, ese mismo botón da la vuelta.", "Ritmo cambia cuánta energía gastas. Si empiezas a fondo, no llegas."], "Brazada")
	listo = true
	var r: Dictionary = await termino
	return r

func _x(i: int) -> float:
	var carriles: Array = sala.carriles
	var base := maxi(0, (carriles.size() - s.n.size()) / 2)
	return float(carriles[clampi(base + i, 0, carriles.size() - 1)])

func _al_agua(i: int, clavado := true) -> void:
	if tirado[i]:
		return
	tirado[i] = true
	var p: Persona = figuras[i]
	Nado.preparar(p)
	if clavado:
		var w := create_tween().set_parallel(true)
		w.tween_property(p, "position", p.position + Vector3(0, -0.98, -2.6), 0.45).set_trans(Tween.TRANS_QUAD)
		w.tween_property(p, "rotation:x", -PI / 2, 0.4)
	else:
		p.position.y = -0.2
		p.rotation = Vector3(PI / 2, PI, 0)

func compas() -> Array:
	var n: Dictionary = s.n[mi]
	return [n.fase, n.zona, n.energia, n.aire if float(s.aire_gasto) > 0.0 else -1.0]

func accion() -> void:
	if float(s.n[mi].reaccion) < 0.0:
		_ent.salida = true
	else:
		_ent.toque = true

func accion3() -> void:
	var r := (int(s.n[mi].esf) + 1) % 3
	_ent.ritmo = r
	_b3.text = "Ritmo: " + MotorNado.NOMBRES_RITMO[r]

func _process(dt: float) -> void:
	if not listo or acabo:
		return
	var ps := pasos(dt)
	dt = ps[1]
	var antes: float = s.t
	var eventos := []
	var mia := tomar_entrada() if not auto else {}
	for k in int(ps[0]):
		var ent := {}
		for i in s.n.size():
			ent[i] = MotorNado.piloto(s, i, rng, punteria if i == mi else -1.0, dt) if (i != mi or auto) else (mia if k == 0 else {})
		MotorNado.paso(s, dt, ent, rng)
		eventos.append_array(s.eventos)
	s.eventos = eventos
	dt *= int(ps[0])
	if antes < 0.0 and float(s.t) >= 0.0:
		ui.suena("destello", -4)
		orden("¡Señal!", 0.6)
	for ev in s.eventos:
		var i: int = ev[1]
		match ev[0]:
			"salio":
				_al_agua(i)
				if i == mi:
					aviso("Reacción %.2f s" % float(s.n[mi].reaccion), 1.0)
			"falsa":
				if i == mi:
					aviso("Salida en falso: descalificado", 2.5)
			"respira":
				if i == mi:
					ui.suena("agua", -18, 1.2)
			"sin_aire":
				if i == mi:
					aviso("¡Te falta aire!", 0.9)
			"vuelta":
				if i == mi:
					aviso("Vuelta perfecta" if float(ev[2]) > 0.75 else ("Buena vuelta" if float(ev[2]) > 0.4 else "Vuelta lenta"), 0.8)
					ui.suena("agua", -10)
			"pared_mala":
				if i == mi:
					aviso("Llegaste a la pared sin girar", 1.0)
			"toco":
				if i == mi:
					aviso("¡Tocaste la pared! %s" % Marcas.fmt(float(s.n[mi].tiempo)), 1.6)
	_mover()
	var yo: Dictionary = s.n[mi]
	if float(yo.reaccion) >= 0.0:
		_b1.text = "Brazada"
		var vuelta := MotorNado.en_vuelta(s, mi)
		_b2.text = "Vuelta" if vuelta else ("Respirar" if float(s.aire_gasto) > 0.0 else "—")
		_b2.modulate = Color("f2e6c8") if vuelta or MotorNado.debe_respirar(s, mi) else Color(1, 1, 1, 0.7)
	var lugar := 1
	for n in s.n:
		if n != yo and float(n.pos) > float(yo.pos):
			lugar += 1
	info.text = "%s   ·   %s   ·   %d yardas   ·   lugar %d de %d" % [titulo, Marcas.fmt(maxf(0.0, float(s.t))), int(yo.pos), lugar, s.n.size()]
	barra.queue_redraw()
	_camara(dt)
	fotos_auto()
	var fuera: bool = float(yo.tiempo) > 0.0 or yo.dq != ""
	if fuera:
		s["_espera"] = float(s.get("_espera", 0.0)) + dt
	if s.fin or (fuera and float(s.get("_espera", 0.0)) > 4.0):
		_terminar()

func _mover() -> void:
	var curso := float(s.largo) * YARDA
	var z0: float = sala.largo / 2
	for i in s.n.size():
		var n: Dictionary = s.n[i]
		if not tirado[i]:
			continue
		var p: Persona = figuras[i]
		var pos: float = minf(float(n.pos), float(s.dist) - 0.001)
		var largo := int(pos / float(s.largo))
		var frac := fmod(pos, float(s.largo)) / float(s.largo)
		var ida := largo % 2 == 0
		var z := z0 - frac * curso if ida else z0 - curso + frac * curso
		var dorso: bool = s.estilo == "dorso"
		p.position = Vector3(_x(i), -0.16 + 0.04 * sin(float(n.fase) * TAU * 2.0), z)
		if dorso:
			p.rotation = Vector3(PI / 2, PI if ida else 0.0, 0)
		elif float(n.reaccion) >= 0.0 and float(s.t) - float(n.reaccion) > 0.45:
			p.rotation = Vector3(-PI / 2, 0.0 if ida else PI, 0)
		match s.estilo:
			"libre":
				Nado.crol(p, n.fase, 1.0 if float(n.respira_t) > 0.0 else 0.0)
			"dorso":
				Nado.dorso(p, n.fase)
			"pecho":
				Nado.pecho(p, n.fase)
			"mariposa":
				Nado.mariposa(p, n.fase)

func _camara(dt: float) -> void:
	var p: Persona = figuras[mi]
	var meta := p.global_position + Vector3(3.4, 2.2, 2.6)
	d.cine.global_position = meta if dt == 0.0 else d.cine.global_position.lerp(meta, clampf(dt * 3.0, 0.0, 1.0))
	d.cine.look_at(p.global_position + Vector3(-0.8, -0.1, -1.8))

func _terminar() -> void:
	acabo = true
	# los que no han tocado terminan sin pantalla con las mismas reglas
	var g := 0
	while not s.fin and g < 20000:
		var ent := {}
		for i in s.n.size():
			ent[i] = MotorNado.piloto(s, i, rng)
		MotorNado.paso(s, MotorNado.DT, ent, rng)
		g += 1
	var r := MotorNado.resultado(s)
	await get_tree().create_timer(1.0).timeout
	for p in figuras:
		p.queue_free()
	cerrar()
	termino.emit(r)
