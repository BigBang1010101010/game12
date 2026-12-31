extends JuegoHora
## Ocho tiros contra Daniel. El balón vuela de verdad: gravedad, aro y tablero. Se aprieta para cargar y se suelta para tirar;
## subiendo o bajando el dedo se cambia el arco. La zona buena de la barra sale de la misma física del vuelo, un poco más
## ancha de lo exacto (un pulgar no es un robot): si sueltas en lo verde, entra. Con más arco, lo verde crece.

const ARO := Vector3(0, 3.05, -13.7)
const TABLA := -14.13
const RB := 0.12
const RA := 0.2286
const G := 9.81
const SITIOS := [Vector3(0, 0, -8.6), Vector3(2.9, 0, -9.6), Vector3(-2.9, 0, -9.6), Vector3(0, 0, -7.4), Vector3(4.3, 0, -11.2), Vector3(-4.3, 0, -11.2), Vector3(2.6, 0, -7.8), Vector3(0, 0, -6.6)]
## Dónde entra de verdad, calculado antes con la misma física (tools/zonas_basquet.py): por sitio y por arco (44 a 62, de 2 en 2),
## los tramos de fuerza que pasan por el aro: directo y con tablero.
const _Z0 := [[[0.523, 0.557], [0.663, 0.767]], [[0.513, 0.550], [0.673, 0.783]], [[0.510, 0.553], [0.667, 0.763]], [[0.507, 0.553], [0.663, 0.790]], [[0.500, 0.550], [0.667, 0.787]], [[0.500, 0.553], [0.667, 0.793]], [[0.490, 0.557], [0.667, 0.767]], [[0.487, 0.557], [0.663, 0.797]], [[0.487, 0.553], [0.663, 0.777]], [[0.480, 0.553], [0.660, 0.773]]]
const _Z1 := [[[0.527, 0.553]], [[0.513, 0.557]], [[0.513, 0.557]], [[0.507, 0.553]], [[0.503, 0.557]], [[0.493, 0.557]], [[0.493, 0.553]], [[0.490, 0.550]], [[0.483, 0.553]], [[0.483, 0.553]]]
const _Z3 := [[[0.517, 0.547], [0.643, 0.740]], [[0.513, 0.547], [0.650, 0.737]], [[0.507, 0.547], [0.640, 0.747]], [[0.500, 0.547], [0.643, 0.723]], [[0.500, 0.547], [0.637, 0.727]], [[0.497, 0.547], [0.640, 0.723]], [[0.493, 0.547], [0.633, 0.727]], [[0.493, 0.543], [0.633, 0.733]], [[0.490, 0.547], [0.640, 0.730]], [[0.483, 0.543], [0.637, 0.717]]]
const _Z4 := [[[0.527, 0.557]], [[0.517, 0.557]], [[0.510, 0.553]], [[0.507, 0.557]], [[0.500, 0.553]], [[0.500, 0.557]], [[0.493, 0.560]], [[0.490, 0.560]], [[0.487, 0.557]], [[0.480, 0.553]]]
const _Z6 := [[[0.507, 0.547]], [[0.510, 0.547]], [[0.507, 0.543]], [[0.500, 0.547]], [[0.500, 0.543]], [[0.497, 0.543]], [[0.493, 0.543]], [[0.493, 0.540]], [[0.490, 0.543]], [[0.490, 0.543]]]
const _Z7 := [[[0.510, 0.543], [0.630, 0.700]], [[0.503, 0.540], [0.623, 0.697]], [[0.507, 0.543], [0.630, 0.697]], [[0.503, 0.543], [0.627, 0.707]], [[0.503, 0.543], [0.627, 0.700]], [[0.497, 0.543], [0.623, 0.707]], [[0.490, 0.543], [0.623, 0.703]], [[0.490, 0.543], [0.620, 0.707]], [[0.490, 0.540], [0.620, 0.707]], [[0.487, 0.537], [0.627, 0.693]]]
const ZONAS := [_Z0, _Z1, _Z1, _Z3, _Z4, _Z4, _Z6, _Z7]
var balon: MeshInstance3D
var balon2: MeshInstance3D
var red: MeshInstance3D
var _k := 0.0                    # carga
var _sitio := 0
var _bota := 0.0                 # el balón que botas mientras lo piensas
var _dijo := false
var _sube := true
var _arco := 52.0
var _zona := []                  # tramos buenos [a, b]
var _de := Vector3.ZERO
var _dir := Vector3.ZERO
var _bar: Control
var _carga := false
var _tiro := -1.0
var _red_t := 9.0
var _mi := []
var _su := []

func entra(hora: float) -> void:
	await u.entra("cancha", hora, "centro", ["cfc8bb", 0.56], Color("a8703a"))
	d.son.ambientes({"multitud": -27.0})
	# las dos gradas con gente (retratada, un solo dibujo por grada)
	var gr = load("res://demo/codigo/cancha_viva.gd").new()
	gr.p = {"rival": "Yale", "dia": 75}
	gr.set_process(false)
	d.sala.nodo.add_child(gr)
	gr._publico(true)
	var g2 := MultiMeshInstance3D.new()
	g2.multimesh = (gr.get_child(gr.get_child_count() - 1) as MultiMeshInstance3D).multimesh
	g2.rotation.y = PI
	g2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gr.add_child(g2)
	# y otra detrás del aro: el tiro se ve contra gente, no contra una pared
	var g3 := MultiMeshInstance3D.new()
	g3.multimesh = g2.multimesh
	g3.rotation.y = -PI / 2
	g3.position.z = -7.0
	g3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gr.add_child(g3)
	var ob := Obra.new("GradaFondo", 6)
	ob.en(Vector3.ZERO)
	for k in 8:
		ob.caja("liso", Vector3(0, k * 0.42, -(16.0 + k * 0.7)), Vector3(25.0, 0.42, 0.7), Color("8b1e2d") if k % 2 == 0 else Color("6d1824"))
	# pared del fondo pintada, con pendones: el balón en el aire se ve contra algo claro
	ob.caja("yeso", Vector3(0, 3.4, -21.7), Vector3(30.0, 9.6, 0.1), Color("c7b69c"))
	ob.caja("liso", Vector3(0, 5.0, -21.62), Vector3(30.0, 0.55, 0.06), Color("8b1e2d"))
	for k in 9:
		if k != 4:
			ob.caja("tela", Vector3(-12.0 + k * 3.0, 7.0, -21.5), Vector3(1.7, 3.2, 0.05), [Color("8b1e2d"), Color("efe6d4"), Color("27405f")][k % 3], false, 2)
			ob.caja("liso", Vector3(-12.0 + k * 3.0, 9.0, -21.46), Vector3(1.7, 0.28, 0.03), [Color("efe6d4"), Color("8b1e2d"), Color("efe6d4")][k % 3])
	# marco blanco del tablero: el vidrio solo no se distinguía de la gente
	for s in [-1, 1]:
		ob.caja("liso", Vector3(s * 0.875, 2.9, -14.12), Vector3(0.05, 1.05, 0.05), Color("f6f3ec"))
	ob.caja("liso", Vector3(0, 2.9, -14.12), Vector3(1.8, 0.05, 0.05), Color("f6f3ec"))
	ob.caja("liso", Vector3(0, 3.90, -14.12), Vector3(1.8, 0.05, 0.05), Color("f6f3ec"))
	ob.caja("vidrio", Vector3(0, 2.92, -14.16), Vector3(1.74, 1.0, 0.02), Color(0.93, 0.96, 1.0, 0.5))
	for k in 3:
		ob.foco(Vector3(-8.0 + k * 8.0, 7.5, -17.5), Color("fff1dc"), 1.5, 11.0)
	d.sala.nodo.add_child(pieza(ob))
	balon = _balon()
	balon2 = _balon()
	_red()
	var o := d.sala.nodo.position as Vector3
	j.llevar(o + Vector3(0, 0.05, -8.0), 0.0)
	var da := u.pon("daniel", o + Vector3(0.9, 0.05, -9.0), 0.0)
	da.rotation.y = d.mirar_hacia(da.position, j.global_position)
	da.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, da.position)
	var no := u.pon("nour", o + Vector3(2.2, 0.05, -9.9), 0.0)
	no.rotation.y = d.mirar_hacia(no.position, j.global_position)
	no.mirar_a = j
	Barrendero.pon(u, o + Vector3(5.6, 0.05, -4.5), d.mirar_hacia(Vector3(5.6, 0, -4.5), Vector3(3.5, 0, -7)), "trapea")
	u.abre(0.4)

func _balon() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = RB
	s.height = RB * 2
	s.radial_segments = 24
	s.rings = 14
	m.mesh = s
	var mt := ShaderMaterial.new()
	mt.shader = Shader.new()
	mt.shader.code = """shader_type spatial;
varying vec3 p;
void vertex() { p = normalize(VERTEX); }
void fragment() {
	// cuero naranja con las cuatro costuras
	float c = min(min(abs(p.x), abs(p.y)), abs(length(p.xz - vec2(0.0, 1.05)) - 0.80));
	c = min(c, abs(length(p.xz + vec2(0.0, 1.05)) - 0.80));
	float l = 1.0 - smoothstep(0.018, 0.034, c);
	vec3 a = mix(vec3(0.80, 0.26, 0.05), vec3(0.05, 0.03, 0.03), l);
	ALBEDO = OUTPUT_IS_SRGB ? pow(a, vec3(0.4545)) : a;
	EMISSION = ALBEDO * 0.22;
	ROUGHNESS = 0.62;
}"""
	m.material_override = mt
	d.sala.nodo.add_child(m)
	m.visible = false
	return m

## Red que se mueve cuando entra
func _red() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var n := 12
	var filas := 6
	for f in filas:
		for i in n:
			var p := func(ff: int, ii: float) -> Vector3:
				var r: float = lerpf(0.225, 0.135, pow(ff / float(filas), 0.8))
				var a := TAU * ii / n
				return Vector3(cos(a) * r, -0.44 * ff / filas, sin(a) * r)
			var des := 0.5 * (f % 2)
			for q in [[f, i + des, f + 1, i + des + 0.5], [f, i + des, f + 1, i + des - 0.5]]:
				st.set_uv(Vector2(0, float(q[0]) / filas))
				st.add_vertex(p.call(q[0], q[1]))
				st.set_uv(Vector2(0, float(q[2]) / filas))
				st.add_vertex(p.call(q[2], q[3]))
	red = MeshInstance3D.new()
	red.mesh = st.commit()
	var mt := ShaderMaterial.new()
	mt.shader = Shader.new()
	mt.shader.code = """shader_type spatial;
render_mode unshaded;
uniform float golpe = 0.0;
void vertex() {
	float k = UV.y;
	VERTEX.y += golpe * k * 0.20 * sin(k * 3.0 + 1.0);
	VERTEX.xz *= 1.0 + golpe * 0.35 * sin(k * 3.14);
}
void fragment() { ALBEDO = vec3(0.95); }"""
	red.material_override = mt
	red.position = ARO
	d.sala.nodo.add_child(red)

# ---------------------------------------------------------------- el tiro

## Velocidad exacta para pasar por el centro del aro con ese arco
func _v0(de: Vector3, ang: float) -> float:
	var L := Vector2(ARO.x - de.x, ARO.z - de.z).length()
	var h := ARO.y - de.y
	var t := tan(ang)
	return sqrt(maxf(G * L * L / (2.0 * pow(cos(ang), 2) * maxf(L * t - h, 0.01)), 1.0))

func _vel(de: Vector3, k: float) -> Vector3:
	var ang := deg_to_rad(_arco)
	var v := _v0(de, ang) * lerpf(0.82, 1.18, k)
	var h := Vector3(ARO.x - de.x, 0, ARO.z - de.z).normalized()
	return h * cos(ang) * v + Vector3(0, sin(ang) * v, 0)

## Un paso de vuelo con choques de verdad contra el aro y el tablero. Regresa "aro", "tabla", "entra" o ""
func _paso(e: Dictionary, dt: float) -> String:
	var r := ""
	e.v.y -= G * dt
	var antes: Vector3 = e.p
	e.p += e.v * dt
	var p: Vector3 = e.p
	# tablero
	if p.z - RB < TABLA and antes.z - RB >= TABLA and absf(p.x) < 0.9 + RB and p.y > 2.9 - RB and p.y < 3.95 + RB:
		e.p.z = TABLA + RB
		e.v.z = absf(e.v.z) * 0.62
		e.v.x *= 0.9
		r = "tabla"
	# aro: el punto del círculo más cercano al balón
	var q := Vector3(p.x - ARO.x, 0, p.z - ARO.z)
	var l := q.length()
	if l > 0.001:
		var c := ARO + q / l * RA
		var n := p - c
		if n.length() < RB + 0.012:
			var nn := n.normalized()
			e.p = c + nn * (RB + 0.013)
			var vn: float = e.v.dot(nn)
			if vn < 0.0:
				e.v -= nn * vn * 1.58
				e.v *= 0.94
				r = "aro"
	if not e.entro and antes.y > ARO.y and e.p.y <= ARO.y and Vector2(e.p.x - ARO.x, e.p.z - ARO.z).length() < RA - 0.03:
		e.entro = true
		r = "entra"
	return r

func _simula(de: Vector3, v: Vector3) -> bool:
	var e := {"p": de, "v": v, "entro": false}
	for i in 420:
		if _paso(e, 1.0 / 120.0) == "entra":
			return true
		if e.p.y < 2.2 and e.v.y < 0.0:
			return false
	return false

func _calcula_zona() -> void:
	_zona = []
	var ancho: float = [0.135, 0.112, 0.082][nivel] * lerpf(0.82, 1.34, (_arco - 44.0) / 18.0)
	for q in ZONAS[_sitio][clampi(roundi((_arco - 44.0) / 2.0), 0, 9)]:
		var c: float = (q[0] + q[1]) * 0.5
		var m := maxf(ancho, q[1] - q[0]) * 0.5
		var z := [clampf(c - m, 0.02, 0.98), clampf(c + m, 0.02, 0.98), q[0], q[1]]
		if not _zona.is_empty() and z[0] < _zona[-1][1] + 0.012:
			# que no se encimen: cada quien hasta la mitad
			var h: float = (z[0] + _zona[-1][1]) * 0.5
			_zona[-1][1] = h - 0.006
			z[0] = h + 0.006
		_zona.append(z)

## Soltar en lo verde siempre entra: la fuerza se acomoda al tramo que de verdad pasa por el aro
func _ayuda(k: float) -> float:
	for z in _zona:
		if k >= z[0] and k <= z[1]:
			var m: float = (z[3] - z[2]) * 0.22
			return clampf(k, z[2] + m, z[3] - m)
	return k

func juega() -> Dictionary:
	_mi = []
	_su = []
	var o: Vector3 = d.sala.nodo.position
	var da: Persona = d.actores.daniel
	d.quitar("nour")
	d.actores.erase("nour")
	da.mirar_a = null
	j.persona.mirar_a = null
	j.fijo = true
	if _bar == null or not is_instance_valid(_bar):
		_bar = Control.new()
		_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.draw.connect(_pinta)
		capa().add_child(_bar)
	d.son.musica("h_ritmo_c", -18, true, 0.4)
	_arco = 50.0
	var yo := 0
	var el := 0
	await _acomoda(0, 0.5)
	ui.grande("Aprieta, carga y suelta", "Sube el dedo: más arco. El último vale doble." if ui.tactil else "Mueve el ratón hacia arriba: más arco. El último vale doble.", 1.6)
	u.bita.modo("juega")
	for i in 8:
		if i > 0:
			await _acomoda(i, 0.32)
		_marcador(yo, el, i)
		var vale := 2 if i == 7 else 1
		if i == 7:
			ui.grande("El último vale doble", "", 0.5, HoraUI.SOL)
			d.son.ambientes({"multitud": -20.0})
		var ok := await _tira(i)
		_mi.append(ok)
		if ok:
			yo += vale
		elif not _dijo and _mi.count(false) >= 2 and _arco < 55.0:
			_dijo = true
			ui.aviso("Sube el dedo mientras cargas. Más arco, más verde." if ui.tactil else "Mueve el ratón hacia arriba mientras cargas. Más arco, más verde.")
		_marcador(yo, el, i)
		# Daniel: juega parejo, nunca aplasta ni regala
		var p: float = [0.28, 0.38, 0.52][nivel]
		p += clampf((yo - el) * 0.13, -0.26, 0.26)
		var d_ok := u.rng.randf() < p
		await _daniel(i, d_ok, da)
		_su.append(d_ok)
		if d_ok:
			el += vale
		_marcador(yo, el, i)
	await u.espera(0.5)
	j.fijo = false
	d.son.musica("", -20, true, 0.6)
	d.son.ambientes({"multitud": -27.0})
	balon.visible = false
	limpia()
	_bar = null
	var gano := yo > el
	var n := _mi.count(true)
	return {"gano": gano, "cerca": absi(yo - el) <= 1, "p": yo / 9.0, "grande": "¡%d a %d!" % [yo, el] if gano else ("Empate a %d." % yo if yo == el else "%d a %d" % [yo, el]),
		"chico": ("Le ganaste a Daniel." if gano else ("Daniel dice que está enfermo." if yo == el else "Daniel está insoportable.")),
		"dato": {"n": n, "ultimo": "El último entró." if _mi[7] else "El último se salió."}}

func _marcador(yo: int, el: int, i: int) -> void:
	cabeza({"t": "%s %d   Daniel %d" % [Partida.v.get("nombre", "Tú"), yo, el], "de": 8, "lista": _mi})

func _acomoda(i: int, seg: float) -> void:
	var o: Vector3 = d.sala.nodo.position
	var s: Vector3 = SITIOS[i]
	var p := o + s + Vector3(0, 0.05, 0)
	var h := Vector3(ARO.x - s.x, 0, ARO.z - s.z).normalized()
	_dir = h
	_sitio = i
	j.global_position = p
	j.cuerpo.rotation.y = atan2(-h.x, -h.z)
	j.persona.tocar("Quieto", 0.15)
	_de = s + Vector3(0, 2.12, 0) + h * 0.32
	balon.visible = true
	balon.position = s + Vector3(0, 1.28, 0) + h * 0.34
	var par := ui.parado()
	var lado := h.cross(Vector3.UP)
	var cam := p - h * (2.7 if not par else 3.6) + lado * (0.95 if not par else 0.35) + Vector3(0, 2.05, 0)
	var mira := o + s.lerp(Vector3(ARO.x, 0, ARO.z), 0.72) + Vector3(0, 2.35 if not par else 2.5, 0)
	var da: Persona = d.actores.daniel
	da.global_position = p + lado * -2.3 + h * 0.2
	da.rotation.y = d.mirar_hacia(da.global_position, o + ARO)
	da.tocar("Quieto", 0.2)
	_calcula_zona()
	await camara(cam, mira, 48.0 if not par else 50.0, seg)

func _manos(izq, der) -> void:
	if j.persona.porte:
		j.persona.porte.pide = [izq, der]

func _tira(i: int) -> bool:
	_k = 0.0
	_sube = true
	_carga = false
	oye = true
	apretado = false
	var vel: float = [0.64, 0.84, 1.18][nivel] * (1.0 + 0.03 * i)
	var esp := 0.0
	var plan := -1.0
	if auto:
		plan = 0.35 + u.rng.randf() * 0.5
		if auto.habil == "bien" and _arco < 55.0:
			_arco = 56.0
			_calcula_zona()
	var arco0 := _arco
	while true:
		var dt := await cuadro()
		esp += dt
		if auto and not _carga and esp > plan and auto.habil != "nada":
			_pulsa(true)
		if not _carga:
			var antes := fmod(_bota, 0.62)
			_bota += dt
			var f := fmod(_bota, 0.62) / 0.62
			if fmod(_bota, 0.62) < antes:
				Jugo.toca("balon", -19, randf_range(0.95, 1.05))
			balon.position = SITIOS[i] + _dir.cross(Vector3.UP) * 0.44 + _dir * 0.12 + Vector3(0, RB + 0.05 + 3.4 * f * (1.0 - f), 0)
			balon.rotate_x(-dt * 5.0)
			# la mano derecha baja con el balón y lo empuja
			_manos(null, [Vector3(2.35, (maxf(balon.position.y + 0.19, 1.0) - 0.95) / 0.47, 0.20), Vector3(0.0, -0.25, 1.0), Vector3(0.0, -1.0, -0.2), 1.0])
		if apretado and not _carga:
			_carga = true
			_k = 0.0
			arco0 = _arco
			Jugo.toca("toque", -12, 0.8)
		if _carga:
			# subir el dedo sube el arco
			var a2 := clampf(arco0 - arrastre.y * 0.07 + (float(Input.is_action_pressed("move_forward")) - float(Input.is_action_pressed("move_back"))) * 14.0, 44.0, 62.0)
			if absf(a2 - _arco) > 0.7:
				_arco = a2
				_calcula_zona()
			_k += vel * dt * (1.0 if _sube else -1.0)
			if _k >= 1.0:
				_k = 1.0
				_sube = false
			elif _k <= 0.0 and not _sube:
				_sube = true
			balon.position = SITIOS[i] + _dir * lerpf(0.34, 0.28, _k) + Vector3(0, lerpf(1.35, 2.05, minf(_k * 2.0, 1.0)), 0)
			var al := (balon.position.y - 0.97) / 0.47
			_manos([Vector3(0.62, al, 0.31), Vector3(-0.25, 0.95, 0.2), Vector3(-1.0, 0.1, 0.0), 1.0], [Vector3(0.45, al - 0.18, 0.24), Vector3(-0.1, 0.8, 0.5), Vector3(-0.3, 0.6, 1.0), 1.0])
			if auto and auto.habil != "nada":
				var c := 0.5
				if not _zona.is_empty():
					var z: Array = _zona.reduce(func(a, b): return a if a[1] - a[0] > b[1] - b[0] else b)
					c = (z[0] + z[1]) * 0.5
				if not has_meta("suelta"):
					set_meta("suelta", c + pulso() * vel)
				if _k >= float(get_meta("suelta")) or not _sube:
					_pulsa(false)
			if not apretado:
				break
		_bar.queue_redraw()
		if esp > (14.0 if auto == null else 5.0) and not _carga:
			_k = 0.15
			break
	remove_meta("suelta") if has_meta("suelta") else null
	oye = false
	_carga = false
	_bar.queue_redraw()
	# el brazo se queda arriba un momento, como quien ya sabe que entró
	_manos([Vector3(0.85, 1.75, 0.30), Vector3(-0.1, 1.0, 0.2), Vector3(-1.0, 0.0, 0.2), 1.0], [Vector3(0.45, 2.30, 0.30), Vector3(0.0, 0.15, 1.0), Vector3(0.0, -1.0, 0.2), 1.0])
	get_tree().create_timer(0.75).timeout.connect(func(): if is_instance_valid(self) and not oye: _manos(null, null))
	return await _vuela(balon, _de, _vel(_de, _ayuda(_k)), true, i)

func _vuela(b: MeshInstance3D, de: Vector3, v: Vector3, mio: bool, i: int) -> bool:
	var e := {"p": de, "v": v, "entro": false}
	var ultimo := mio and i == 7
	Jugo.toca("toque", -14, 0.6)
	var t := 0.0
	var toco := false
	var cam0 := d.cine.global_transform
	var o: Vector3 = d.sala.nodo.position
	while t < 3.2:
		var dt := await cuadro()
		if get_tree().paused:
			continue
		if ultimo and auto == null:
			dt *= 0.62
		t += dt
		var n := maxi(1, ceili(dt / (1.0 / 120.0)))
		for q in n:
			var r := _paso(e, dt / n)
			if r == "aro":
				if not toco:
					Jugo.sacude(0.2)
				toco = true
				Jugo.toca("h_aro", -5 if mio else -11, randf_range(0.95, 1.1))
			elif r == "tabla":
				Jugo.toca("choque", -14 if mio else -20, 1.5)
			elif r == "entra":
				_red_t = 0.0
				Jugo.toca("h_red", -1 if mio else -9)
				if mio:
					var limpio := not toco
					ui.salta("¡Limpio!" if limpio else "¡Entró!", o + ARO + Vector3(0, 0.5, 0), HoraUI.SOL if limpio else HoraUI.BIEN, 58)
					Jugo.racha("canasta", "bien", -9, 8, 14.0)
					Jugo.vibra(30)
					Jugo.estalla(d.sala.nodo, o + ARO, "papelito", 24, 3.0)
		b.position = e.p
		b.rotate_x(-dt * 6.0)
		_red_t += dt
		(red.material_override as ShaderMaterial).set_shader_parameter("golpe", exp(-_red_t * 3.5) * sin(_red_t * 16.0) if _red_t < 2.0 else 0.0)
		if mio and not ui.parado():
			# la cámara acompaña un poquito al balón
			d.cine.global_transform = cam0.interpolate_with(cam0.looking_at(o + ARO + Vector3(0, -0.4, 0), Vector3.UP), smoothstep(0.0, 1.0, minf(t, 1.0)) * 0.55)
		if e.p.y < RB + 0.05 and e.v.y < 0.0:
			e.v.y = absf(e.v.y) * 0.6
			Jugo.toca("balon", -14, 1.0)
			if t > 1.0:
				break
		if e.entro and e.p.y < 2.0:
			break
		if e.p.y < 1.4 and not e.entro:
			break
	if mio and not e.entro:
		ui.salta("Corto." if e.p.z > ARO.z + 0.2 and not toco else ("¡El aro!" if toco else "Largo."), o + ARO + Vector3(0, 0.4, 0), HoraUI.MAL, 46)
	if not e.entro and mio:
		Jugo.toca("mal", -16)
	b.visible = false
	return e.entro

func _daniel(i: int, ok: bool, da: Persona) -> void:
	balon2.visible = true
	var o: Vector3 = d.sala.nodo.position
	var s := da.global_position - o
	var de := s + Vector3(0, 2.15, 0)
	da.tocar("Saludar", 0.08, 1.8)
	var guarda := _arco
	_arco = 53.0
	var k := 0.5
	var c := u.rng.randf_range(0.0, 1.0)
	for q in 60:
		var x := fposmod(c + q * 0.017, 1.0)
		if _simula(de, _vel(de, x)) == ok and (ok or absf(x - 0.5) < 0.42):
			k = x
			break
	var v := _vel(de, k)
	_arco = guarda
	await _vuela(balon2, de, v, false, i)
	da.tocar("Quieto", 0.2)
	if u.rng.randf() < 0.35:
		ui.globo(da, (["Fácil.", "Como siempre.", "¿Lo viste?"] if ok else ["El sol.", "El balón está raro.", "Ese no contaba."])[u.rng.randi() % 3], 1.4)

func _pinta() -> void:
	var W := _bar.size.x
	var H := _bar.size.y
	# el camino que lleva: se ven los primeros puntos; más en tranquilo
	var o: Vector3 = d.sala.nodo.position
	if oye:
		var k := _k if _carga else 0.5
		var p := _de
		var v := _vel(_de, _ayuda(k))
		var n: int = [15, 9, 5][nivel]
		for i in n:
			for q in 4:
				v.y -= G * 0.0175
				p += v * 0.0175
			var s := en_pantalla(o + p)
			if s.x > -900:
				_bar.draw_circle(s, lerpf(7.0, 2.5, i / float(n)), Color(1, 1, 1, 0.85 * (1.0 - i / float(n + 2))), true, -1.0, true)
	# barra de fuerza, junto al pulgar
	var alto := minf(330.0, H * 0.46)
	var x := W - 120.0 - ui.orilla().y
	var y := H - 90.0 - alto - (90.0 if ui.parado() else 0.0)
	var r := Rect2(x, y, 44, alto)
	_bar.draw_style_box(HoraUI.caja(Color(0, 0, 0, 0.5), 24), r.grow(7))
	_bar.draw_style_box(HoraUI.caja(Color(1, 1, 1, 0.22), 20), r)
	var ya := false
	for z in _zona:
		var a: float = z[0]
		var b: float = z[1]
		var en: bool = _carga and _k >= a and _k <= b
		ya = ya or en
		_bar.draw_rect(Rect2(x - (6 if en else 0), y + alto * (1.0 - b), 56 if en else 44, maxf(alto * (b - a), 3.0)), Color("d9ffd0") if en else HoraUI.BIEN)
	if _carga:
		var yy := y + alto * (1.0 - _k)
		var c1 := HoraUI.SOL if ya else HoraUI.BLANCO
		_bar.draw_rect(Rect2(x - 12, yy - 4, 68, 8), c1 if not ya else Color("1d5c2a"))
		_bar.draw_colored_polygon([Vector2(x - 14, yy), Vector2(x - 36, yy - 14), Vector2(x - 36, yy + 14)], c1)
	# el arco
	var c := Vector2(x - 78, y + alto - 8)
	var pts := PackedVector2Array()
	for i in 15:
		var q := i / 14.0
		pts.append(c + Vector2(-70 + q * 100, -sin(q * PI) * lerpf(26, 92, (_arco - 44.0) / 18.0)))
	_bar.draw_polyline(pts, Color(1, 1, 1, 0.9), 5.0, true)
	_bar.draw_string_outline(ui.negra, c + Vector2(-90, 34), "arco %d°" % int(_arco), HORIZONTAL_ALIGNMENT_CENTER, 140, 24, 8, Color(0, 0, 0, 0.6))
	_bar.draw_string(ui.negra, c + Vector2(-90, 34), "arco %d°" % int(_arco), HORIZONTAL_ALIGNMENT_CENTER, 140, 24, HoraUI.BLANCO)

func despues(r: Dictionary) -> void:
	var o: Vector3 = d.sala.nodo.position
	j.llevar(o + Vector3(0, 0.05, -8.4), 0.0)
	var da := u.pon("daniel", o + Vector3(0.9, 0.05, -9.4), 0.0)
	da.rotation.y = d.mirar_hacia(da.position, j.global_position)
	da.mirar_a = j
	j.cuerpo.rotation.y = d.mirar_hacia(j.global_position, da.position)
	var no := u.pon("nour", o + Vector3(-0.8, 0.05, -9.6), 0.0)
	no.rotation.y = d.mirar_hacia(no.position, j.global_position)
	no.mirar_a = j
	await super(r)

func para_foto() -> Dictionary:
	var o: Vector3 = d.sala.nodo.position
	return {"ids": ["daniel", "nour"], "centro": o + Vector3(0, 0.05, -10.0), "cam": o + Vector3(-0.8, 1.5, -6.6), "barre": [o + Vector3(3.9, 0.05, -12.6), PI * 0.8, "trapea"]}
