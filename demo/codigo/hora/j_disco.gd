extends JuegoHora
## El disco: Kai lanza y tú corres a donde va a caer. Diez puntos en juego; el último lanzamiento vale doble.
## Se ve de lejos, como en la tele, para poder leer la curva. La sombra dice dónde está; el aro, dónde va a caer.

const C := Vector3(-45, 0, -3)
const R := 8.6
const FONDO := 4.9               # lo más cerca de la cámara que se ven los pies
var disco: Node3D
var aro: MeshInstance3D
var sombra: MeshInstance3D
var _lista := []
var _caidas := 0
var _bucea := 0.0
var _suelo := 0.0
var _b: Button
var _giro := 0.0
var estela: MeshInstance3D
var _huella := []

func entra(hora: float) -> void:
	await d.ui.fundido(1.0, 0.25)
	d.quitar()
	d.m.poner_hora(hora)
	d.son.ambientes({"aves_viento": -16.0, "murmullo": -30.0})
	j.dentro = false
	j.llevar(u.suelo(C + Vector3(0, 0, 4.6)), 0.0)
	var k := u.pon("kai", C + Vector3(0.9, 0, 3.4), 0.0)
	k.rotation.y = d.mirar_hacia(k.global_position, j.global_position)
	k.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, k.global_position)
	# dos que ya estaban y el señor de siempre, en la orilla
	var z := u.pon("nour", C + Vector3(-8.2, 0, -5.0), 0.0, "Hablar")
	z.rotation.y = d.mirar_hacia(z.global_position, C)
	Barrendero.pon(u, u.suelo(C + Vector3(7.4, 0, -7.4)), d.mirar_hacia(C + Vector3(7.4, 0, -7.4), C + Vector3(3, 0, -9)), "barre")
	_arma()
	u.abre(0.4)

func _arma() -> void:
	disco = Node3D.new()
	d.add_child(disco)
	for z in [[0.150, 0.150, 0.012, 0.0, "ff5a36"], [0.150, 0.132, 0.022, -0.014, "d8432f"], [0.066, 0.066, 0.004, 0.008, "fff3d6"]]:
		var c := CylinderMesh.new()
		c.top_radius = z[0]
		c.bottom_radius = z[1]
		c.height = z[2]
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(z[4])
		m.emission_enabled = true
		m.emission = Color(z[4]) * 0.35
		c.material = m
		var x := MeshInstance3D.new()
		x.mesh = c
		x.position.y = z[3]
		disco.add_child(x)
	disco.scale = Vector3.ONE * 2.1        # de lejos se tiene que ver
	disco.visible = false
	estela = MeshInstance3D.new()
	estela.mesh = ImmediateMesh.new()
	var me := StandardMaterial3D.new()
	me.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	me.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	me.vertex_color_use_as_albedo = true
	me.cull_mode = BaseMaterial3D.CULL_DISABLED
	estela.material_override = me
	estela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(estela)
	aro = _plano(Color(1, 1, 1, 0.0), "aro")
	sombra = _plano(Color(0, 0, 0, 0.55), "sombra")

## La cola que deja en el aire: ahí se lee la curva
func _pinta_estela(p: Vector3, vivo := true) -> void:
	if vivo:
		_huella.append(p)
		if _huella.size() > 22:
			_huella.pop_front()
	elif not _huella.is_empty():
		_huella.pop_front()
	var im: ImmediateMesh = estela.mesh
	im.clear_surfaces()
	if _huella.size() < 3:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _huella.size():
		var k := float(i) / (_huella.size() - 1)
		im.surface_set_color(Color(1.0, 0.85, 0.6, 0.55 * k * k))
		im.surface_add_vertex(_huella[i] + Vector3(0, 0.05 + 0.10 * k, 0))
		im.surface_set_color(Color(1.0, 0.45, 0.25, 0.35 * k * k))
		im.surface_add_vertex(_huella[i] - Vector3(0, 0.05 + 0.10 * k, 0))
	im.surface_end()

func _plano(c: Color, que: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1.0, 1.0)
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = Shader.new()
	s.shader.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec4 color : source_color;
uniform float hueco = 0.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = 1.0 - smoothstep(0.92, 1.0, r);
	a *= mix(1.0 - r * 0.6, smoothstep(0.74, 0.80, r), hueco);
	ALBEDO = color.rgb;
	ALPHA = a * color.a;
}"""
	s.set_shader_parameter("color", c)
	s.set_shader_parameter("hueco", 1.0 if que == "aro" else 0.0)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(m)
	m.visible = false
	return m

func _lado() -> float:
	return 5.3 if ui.parado() else R

func termina() -> void:
	for x in [disco, aro, sombra, estela]:
		if is_instance_valid(x):
			x.queue_free()
	if _b:
		_b.queue_free()
		_b = null
	limpia()

func juega() -> Dictionary:
	_lista = []
	_caidas = 0
	var meta: int = [5, 7, 8][nivel]
	var kai: Persona = d.actores.kai
	var nk := u.suelo(C + Vector3(0, 0, -R - 0.6))
	kai.position = nk
	kai.rotation.y = PI
	kai.mirar_a = null
	kai.gesto = ""
	j.llevar(u.suelo(C + Vector3(0, 0, 3.0)), 0.0)
	var par := ui.parado()
	var cam := C + (Vector3(0, 6.6, 12.0) if not par else Vector3(0, 11.0, 14.5))
	var mira := C + Vector3(0, 0.4, -1.6)
	await camara(cam, mira, 43.0 if not par else 40.0, 0.7)
	j.yaw = 0.0
	u.sin_patin = true
	u.sigue_camara = false
	j.libre = true
	j.mirar_libre = false
	d.cine.current = true
	u.bita.modo("juega")
	u.ui.hud(false)
	d.son.musica("h_ritmo_a", -17, true, 0.4)
	ui.grande("Corre a donde va a caer", "Junta %d puntos. El último vale doble." % meta, 1.3)
	if _b == null:
		_b = ui.boton("¡Lánzate!", func(): _clava(), HoraUI.SABOR.cuerpo, 30)
		_b.custom_minimum_size = Vector2(230, 110)
		capa().add_child(_b)
	_b.position = Vector2(ui.raiz.size.x - 262 - ui.orilla().y, ui.raiz.size.y - (160 if not par else 230))
	oye = false
	await u.espera(1.1)
	var puntos := 0
	const N := 9
	for i in N:
		cabeza({"t": "%d de %d puntos" % [puntos, meta], "de": N, "lista": _lista})
		var vale := 2 if i == N - 1 else 1
		var ok := await _lanza(i, N, kai)
		_lista.append(ok)
		if ok:
			puntos += vale
		if puntos >= meta and i < N - 1 and puntos - vale < meta:
			ui.grande("¡Ya!", "Lo demás es por gusto.", 0.5, HoraUI.SOL)
	cabeza({"t": "%d de %d puntos" % [puntos, meta], "de": N, "lista": _lista})
	await u.espera(0.5)
	d.son.musica("", -20, true, 0.6)
	disco.visible = false
	aro.visible = false
	sombra.visible = false
	j.libre = false
	u.mando.pon(Vector2.ZERO)
	u.sin_patin = false
	u.sigue_camara = true
	_b.queue_free()
	_b = null
	limpia()
	var gano := puntos >= meta
	var n := _lista.count(true)
	return {"gano": gano, "cerca": absi(puntos - meta) <= 1, "p": puntos / 10.0, "grande": "¡%d!" % puntos if gano else ("Por uno." if puntos == meta - 1 else "%d puntos" % puntos),
		"chico": "Pedían %d." % meta, "dato": {"n": n, "m": N, "caidas": UnDia.veces(_caidas) if _caidas > 0 else "ninguna vez", "veces": "veces"}}

func _clava() -> void:
	if _bucea > 0.0 or _suelo > 0.0:
		return
	_bucea = 0.42
	_caidas += 1
	j.persona.tocar("Trotar", 0.05, 0.4)
	Jugo.toca("h_viento", -14, 2.0)

func _input(ev: InputEvent) -> void:
	super(ev)
	if _b and not ui.ocupado and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_SPACE, KEY_E]:
		_clava()
		get_viewport().set_input_as_handled()

func _lanza(i: int, n: int, kai: Persona) -> bool:
	var et := float(i) / (n - 1)
	# cada lanzamiento más largo, más curvo y con menos aviso
	var lejos := lerpf(3.6, 6.6, et) * [0.85, 1.0, 1.12][nivel] as float
	var pj := j.global_position
	var a := u.rng.randf() * TAU
	var meta := pj + Vector3(cos(a), 0, sin(a)) * lejos
	for q in 14:
		if Vector2(meta.x - C.x, meta.z - C.z).length() < R - 0.6 and meta.z > C.z - R * 0.55:
			break
		a += 0.52
		meta = pj + Vector3(cos(a), 0, sin(a)) * lejos
	# siempre cae donde se alcanza a ver
	meta = Vector3(clampf(meta.x, C.x - _lado() + 0.9, C.x + _lado() - 0.9), 0, clampf(meta.z, C.z - R * 0.6, C.z + FONDO - 0.6))
	meta = u.suelo(meta)
	var T_ := (lerpf(2.55, 1.95, et) + (0.55 if i == n - 1 else 0.0)) * [1.2, 1.0, 0.9][nivel] as float
	var curva := lerpf(0.6, 4.2, et) * (1.0 if u.rng.randf() < 0.5 else -1.0) * [0.6, 1.0, 1.25][nivel] as float
	var alto := lerpf(1.8, 3.4, u.rng.randf())
	kai.tocar("Tomar", 0.1, 1.6)
	if i == n - 1:
		ui.salta("¡Doble!", kai.global_position + Vector3(0, 2.4, 0), HoraUI.SOL, 54)
	await u.espera(0.28)
	Jugo.toca("h_disco", -8, randf_range(0.95, 1.1))
	var de := kai.global_position + Vector3(0.3, 1.25, 0.4)
	disco.visible = true
	sombra.visible = true
	aro.visible = true
	aro.global_position = meta + Vector3(0, 0.05, 0)
	aro.scale = Vector3.ONE * 2.1
	var aviso_en: float = [0.0, 0.34, 0.66][nivel]
	var t := 0.0
	var cachado := false
	var mejor := 99.0
	_suelo = 0.0
	var rob := _robot_plan(meta, T_)
	while t < T_ + 0.42:
		var dt := await cuadro()
		if get_tree().paused:
			continue
		t += dt
		var k := t / T_
		var p := de.lerp(meta + Vector3(0, 1.05, 0), minf(k, 1.0))
		var v := (meta - de).normalized().cross(Vector3.UP)
		p += v * sin(minf(k, 1.0) * PI) * curva
		p.y += sin(minf(k, 1.0) * PI) * alto * (1.0 - 0.25 * k)
		if k > 1.0:
			p.y = lerpf(meta.y + 1.05, meta.y + 0.05, (t - T_) / 0.42)
		disco.global_position = p
		disco.rotation = Vector3(sin(t * 3.0) * 0.08, t * 22.0, -signf(curva) * 0.35 * sin(minf(k, 1.0) * PI))
		_pinta_estela(p)
		sombra.global_position = u.suelo(p) + Vector3(0, 0.04, 0)
		sombra.scale = Vector3.ONE * (0.55 + 0.10 * (p.y - meta.y))
		(aro.material_override as ShaderMaterial).set_shader_parameter("color", Color(1.0, 0.92, 0.45, clampf((k - aviso_en) * 5.0, 0.0, 0.95)))
		aro.scale = Vector3.ONE * lerpf(2.6, 1.5, clampf(k, 0, 1))
		_corre(dt, rob, t, T_, meta)
		var dd := Vector2(j.global_position.x - p.x, j.global_position.z - p.z).length()
		var alc := 0.98 + (0.95 if _bucea > 0.0 else 0.0)
		if p.y - meta.y < 2.15 and k > 0.45:
			mejor = minf(mejor, dd)
			if dd < alc and not cachado:
				cachado = true
				break
	disco.visible = not cachado
	aro.visible = false
	if cachado:
		var clav := _bucea > 0.0
		Jugo.toca("h_atrapa", -2)
		Jugo.racha("disco", "bien", -12, 8, 12.0)
		Jugo.sacude(0.3)
		Jugo.congela(0.05)
		Jugo.vibra(25)
		Jugo.estalla(d, j.global_position + Vector3(0, 1.3, 0), "papelito", 18, 2.8)
		ui.salta("¡De clavado!" if clav else ["¡Mío!", "¡Eso!", "¡Limpio!", "¡Sí!"][i % 4], j.global_position + Vector3(0, 2.0, 0), HoraUI.BIEN, 50)
		sombra.visible = false
		j.persona.gesto = "sonrisa"
		if u.rng.randf() < 0.4:
			ui.globo(kai, ["¿Quién te enseñó?", "Eso no estaba en el plan.", "¡Oye!", "Suerte."][u.rng.randi() % 4], 1.6)
	else:
		Jugo.toca("h_aro", -16, 0.6)
		ui.salta("¡Por nada!" if mejor < 1.9 else "Uy.", u.suelo(meta) + Vector3(0, 1.0, 0), HoraUI.MAL, 42)
		if u.rng.randf() < 0.4:
			ui.globo(kai, ["El pasto lo atrapó.", "Casi lo saludas.", "Va a donde va, no a donde está."][u.rng.randi() % 3], 1.8)
	var esp := 0.0
	while esp < 0.55:
		var dt2 := await cuadro()
		esp += dt2
		_pinta_estela(Vector3.ZERO, false)
		_corre(dt2, [], 9.0, 1.0, meta)
	disco.visible = false
	sombra.visible = false
	_huella.clear()
	_pinta_estela(Vector3.ZERO, false)
	j.persona.gesto = ""
	return cachado

## Correr y tirarse. En este juego siempre se corre
func _corre(dt: float, rob: Array, t: float, T_: float, meta: Vector3) -> void:
	if auto and not rob.is_empty():
		var v := Vector3.ZERO
		if t > float(rob[0]):
			v = (rob[1] as Vector3) - j.global_position
		v.y = 0.0
		u.mando.pon(Vector2(v.x, v.z).limit_length(1.0) if v.length() > 0.25 else Vector2.ZERO)
		if bool(rob[2]) and t > T_ * 0.97 and Vector2(j.global_position.x - meta.x, j.global_position.z - meta.z).length() > 0.9:
			_clava()
	Input.action_press("sprint")
	if _bucea > 0.0:
		_bucea -= dt
		j.cuerpo.rotation.x = lerpf(j.cuerpo.rotation.x, -1.15, clampf(dt * 14.0, 0, 1))
		j.global_position += -j.cuerpo.global_basis.z.slide(Vector3.UP).normalized() * 5.2 * dt
		if _bucea <= 0.0:
			_suelo = 0.55
			Jugo.toca("h_monton1", -10)
			Jugo.sacude(0.25)
			Jugo.estalla(d, j.global_position + Vector3(0, 0.2, 0), "hoja", 10, 2.0)
	elif _suelo > 0.0:
		_suelo -= dt
		j.libre = false
		if _suelo <= 0.0:
			j.libre = true
	j.cuerpo.rotation.x = lerpf(j.cuerpo.rotation.x, 0.0 if _bucea <= 0.0 and _suelo <= 0.2 else -1.15, clampf(dt * 9.0, 0, 1))
	# no se sale del pasto
	var q := j.global_position - C
	q.y = 0.0
	var q0 := q
	q = q.limit_length(R + 0.8)
	# ni de la pantalla
	q = Vector3(clampf(q.x, -_lado(), _lado()), 0, minf(q.z, FONDO))
	if q != q0:
		j.global_position = Vector3(C.x + q.x, j.global_position.y, C.z + q.z)

## Lo que haría una persona: tarda en leer la curva y le atina más o menos
func _robot_plan(meta: Vector3, T_: float) -> Array:
	if auto == null:
		return []
	var malo: float = {"bien": 0.42, "mal": 1.25, "nada": 0.0}[auto.habil]
	if auto.habil == "nada":
		return [999.0, meta, false]
	var ve: float = [0.30, 0.42, 0.62][nivel] * T_ * 0.55 + u.rng.randf_range(0.15, 0.35)
	return [ve, meta + Vector3(u.rng.randfn(0, malo), 0, u.rng.randfn(0, malo)), u.rng.randf() < 0.75]

func despues(r: Dictionary) -> void:
	var kai: Persona = d.actores.kai
	kai.position = u.suelo(j.global_position + Vector3(1.0, 0, -0.7))
	kai.rotation.y = d.mirar_hacia(kai.position, j.global_position)
	kai.mirar_a = j
	j.cuerpo.rotation.x = 0.0
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, kai.position)
	await super(r)

func para_foto() -> Dictionary:
	var c := C + Vector3(-0.4, 0, 1.6)
	return {"ids": ["kai"], "centro": c, "cam": u.suelo(c) + Vector3(-0.7, 1.45, 3.1), "barre": [u.suelo(C + Vector3(3.0, 0, -5.6)), d.mirar_hacia(C + Vector3(3.0, 0, -5.6), C + Vector3(1.0, 0, -3.0)), "barre"]}
