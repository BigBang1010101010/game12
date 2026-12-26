extends JuegoHora
## 23:58. Los faroles del camino se apagan uno por uno, desde la fiesta hasta la reja. Hay que pasar bajo cada uno
## antes de que se apague: si la oscuridad te gana, vuelves al último que alcanzaste.

var _far := []                   # {p, luz: OmniLight3D, haz, prendido}
var _i := 0
var _capa3: Control
var _oscuro := 0.0
var _caidas := 0

func correr(x: UnDia) -> void:
	u = x
	id = "faroles"
	x.add_child(self)
	auto = u.robot.perfil if u.robot else null
	u.bita.que = "faroles"
	Partida.v.patin = Partida.v.get("patin", {"color": "e07a5f", "tabla": 2, "luz": "fff1d0"})
	var a := u.suelo(Vector3(-56.0, 0, -50.0))
	var b := u.suelo(Vector3(-122.0, 0, -17.0))
	# de la fiesta a la reja, dando la vuelta larga por el patio viejo
	var via := [a, Vector3(-44, 0, -28), Vector3(-36, 0, 12), Vector3(-58, 0, 34), Vector3(-80, 0, 6), b]
	var cam := PackedVector3Array()
	for i in via.size() - 1:
		var c := Rutas.camino(u.suelo(via[i]), u.suelo(via[i + 1]))
		if i > 0 and c.size() > 0:
			c.remove_at(0)
		cam.append_array(c)
	await u.sale(cam[0], d.mirar_hacia(cam[0], cam[mini(3, cam.size() - 1)]), 23.9)
	u.luna(0.46)
	u.montones.visible = false
	d.gente.visible = false
	d.son.ambientes({"noche": -14.0})
	d.son.musica("h_persecucion", -12, true, 0.3)
	# un farol cada 13 metros, a un lado del camino
	var L: float = 0.0
	for i in range(1, cam.size()):
		L += cam[i].distance_to(cam[i - 1])
	var n := int(L / 13.0)
	for k in n:
		var s := (k + 1) * 13.0
		var q := _en(cam, s)
		var v := (_en(cam, s + 1.0) - _en(cam, s - 1.0)).normalized()
		var p := u.suelo(q + v.cross(Vector3.UP) * (1.7 if k % 2 else -1.7))
		_far.append({"p": p, "c": u.suelo(q), "n": _farol(p)})
	# los del campus ya están apagados: la única luz es la que persigues
	d.m.mats.luz.emission_energy_multiplier = 0.0
	for q in d.m.luces_farol:
		q.visible = false
	_capa3 = Control.new()
	_capa3.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa3.draw.connect(_pinta)
	capa().add_child(_capa3)
	ui.reloj("11:58", 7)
	ui.hud(true)
	ui.b_libreta.visible = false
	await u.abre(0.4)
	ui.grande("¡Va apagando los faroles!", "Alcanza cada luz antes de que se apague.", 1.5)
	d.j.subir_patin()
	var faro := SpotLight3D.new()
	faro.light_color = Color("fff1d0")
	faro.light_energy = 5.0
	faro.spot_range = 17.0
	faro.spot_angle = 38.0
	faro.spot_angle_attenuation = 0.8
	j.cuerpo.add_child(faro)
	faro.position = Vector3(0, 0.95, -0.55)
	faro.rotation.x = -0.20
	u.manda(true)
	u.sin_patin = true
	_i = 0
	var falta := _tiempo(0) + 2.2
	var total := falta
	while _i < _far.size():
		var dt := await cuadro()
		if get_tree().paused:
			continue
		falta -= dt
		var f: Dictionary = _far[_i]
		u.meta_viaje = f.c
		# el que sigue parpadea antes de irse
		var k := clampf(falta / total, 0.0, 1.0)
		_pon_luz(f, 1.0 if k > 0.35 else (0.35 + 0.65 * float(sin(u.bita.t * 42.0) > -0.2)), true)
		_oscuro = move_toward(_oscuro, 0.0, dt * 1.6)
		_capa3.queue_redraw()
		var lejos := Vector2(j.global_position.x - f.c.x, j.global_position.z - f.c.z).length()
		if lejos < 3.6:
			# lo alcanzaste; se apaga a tu espalda
			Jugo.toca("h_farol", -5, 1.0 + 0.02 * _i)
			Jugo.racha("faroles", "bien", -15, 12, 9.0)
			Jugo.vibra(12)
			_apaga(f, 0.35)
			_i += 1
			if _i < _far.size():
				total = _tiempo(_i)
				falta = minf(falta * 0.35, 1.2) + total
			ui.reloj(["11:58", "11:59", "12:00", "12:01", "12:02"][mini(int(5.0 * _i / _far.size()), 4)], 7)
		elif falta <= 0.0:
			# te ganó la oscuridad
			_caidas += 1
			_oscuro = 1.0
			Jugo.toca("h_farol", -1, 0.7)
			Jugo.sacude(0.5)
			u.bita.ev("choque", {"que": "oscuro"})
			ui.grande("Se fue la luz", "", 0.5, HoraUI.MAL)
			_i = maxi(_i - 2, 0)
			for q in range(_i, _far.size()):
				_far[q].n.visible = true
				_pon_luz(_far[q], 1.0, false)
			var r: Dictionary = _far[_i]
			var sig: Dictionary = _far[mini(_i + 1, _far.size() - 1)]
			j.llevar(r.c, d.mirar_hacia(r.c, sig.c))
			total = _tiempo(_i) * (1.0 + 0.18 * _caidas) + 0.8
			falta = total
	u.meta_viaje = null
	u.sin_patin = false
	u.g.faroles = _caidas
	u.bita.ev("termina", {"id": "faroles", "nivel": 1, "gano": _caidas == 0, "cerca": _caidas < 2, "dura": 0.0, "p": 1.0 / (1.0 + _caidas)})
	u.manda(false)
	if j.en_patin:
		j.bajar_patin()
	for f in _far:
		f.n.queue_free()
	faro.queue_free()
	limpia()
	d.son.musica("", -20, true, 1.2)
	await d.ui.fundido(1.0, 0.5)
	queue_free()

## Segundos para llegar de uno a otro: siempre justos, nunca imposibles
func _tiempo(i: int) -> float:
	var de: Vector3 = _far[i - 1].c if i > 0 else j.global_position
	return maxf(1.15, de.distance_to(_far[i].c) / 5.6)

static func _en(c: PackedVector3Array, s: float) -> Vector3:
	var a := 0.0
	for i in range(1, c.size()):
		var l := c[i].distance_to(c[i - 1])
		if a + l >= s:
			return c[i - 1].lerp(c[i], clampf((s - a) / maxf(l, 0.001), 0, 1))
		a += l
	return c[-1]

func _farol(p: Vector3) -> Node3D:
	var o := Obra.new("Farol", 3)
	o.en(Vector3.ZERO)
	o.cil("liso", Vector3.ZERO, 0.11, 0.07, 0.45, Color("1c1e22"), 12)
	o.cil("liso", Vector3(0, 0.45, 0), 0.042, 0.036, 2.55, Color("1c1e22"), 10)
	o.cil("luz", Vector3(0, 3.0, 0), 0.12, 0.17, 0.36, Color("ffe2a8"), 14)
	o.cil("liso", Vector3(0, 3.36, 0), 0.21, 0.02, 0.18, Color("1c1e22"), 12)
	var n := pieza(o)
	d.add_child(n)
	n.global_position = p
	# charco de luz en el piso: se ve de lejos y cuesta casi nada
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(9, 9)
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = Shader.new()
	s.shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float fuerza = 1.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(1.0, 0.72, 0.36) * pow(max(0.0, 1.0 - r), 1.8) * 0.75 * fuerza;
}"""
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	m.position.y = 0.05
	n.set_meta("charco", s)
	return n

func _pon_luz(f: Dictionary, k: float, sigue: bool) -> void:
	(f.n.get_meta("charco") as ShaderMaterial).set_shader_parameter("fuerza", k * (1.5 if sigue else 1.0))
	for c in f.n.get_children():
		if c is Node3D and not c is MeshInstance3D:
			pass

func _apaga(f: Dictionary, seg: float) -> void:
	await get_tree().create_timer(seg, false).timeout
	if is_instance_valid(f.n) and _far.find(f) < _i:
		f.n.visible = false

func _pinta() -> void:
	if _oscuro > 0.0:
		_capa3.draw_rect(Rect2(Vector2.ZERO, _capa3.size), Color(0, 0, 0.02, 0.92 * _oscuro))
	if _i >= _far.size():
		return
	var s := en_pantalla(_far[_i].p + Vector3(0, 3.3, 0))
	var W := _capa3.size.x
	var H := _capa3.size.y
	var q := s.clamp(Vector2(60, 130), Vector2(W - 60, H - 200)) if s.x > -900 else Vector2(W * 0.5, H - 200)
	var r := 26.0 + 5.0 * sin(u.bita.t * 8.0)
	_capa3.draw_arc(q, r, 0, TAU, 36, HoraUI.SOL, 6, true)
	_texto("%d" % (_far.size() - _i), Vector2(W * 0.5, 74 if not ui.parado() else 110), 46, HoraUI.SOL, ui.negra, _capa3)
