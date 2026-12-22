extends Carrera
class_name CarreraErg
## La prueba de remo: 2,000 m en el ergómetro, en la casa de botes, con otros tres remando al lado.
## "Jalar" con la zona verde; "−" y "+" cambian las paladas por minuto.
## Arriba de tu potencia crítica gastas la reserva (barra amarilla); si se vacía, te quemas.

var lienzo: Control

var sala: Dictionary
var filas := []           # {p, asiento, mango, cadena, volante, fase, ritmo}

func correr(dir: Director, sl: Dictionary, nivel: float, forma: float, genero: String, tit: String) -> Dictionary:
	sala = sl
	preparar(dir, tit)
	s = MotorErg.nuevo(nivel, forma, genero)
	acelera = 3.0
	lienzo = Control.new()
	lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.draw.connect(_dibuja)
	add_child(lienzo)
	move_child(lienzo, 0)
	var f := d.ficha_jugador()
	var gr := RandomNumberGenerator.new()
	gr.seed = 12
	for k in 4:
		var p: Persona
		if k == 1:
			p = Persona.nueva(f[0], f[1].duplicate())
		else:
			var gid: String = ["g2", "", "g5", "g13"][k] if genero != "f" else ["g7", "", "g9", "g12"][k]
			Gente.uno(gid, gr).free()
			p = Persona.nueva(gid)
		filas.append(maquina(sala.nodo, Vector3(sala.maquinas[k], 0.02, 0.0), p, "8b1e2d" if k == 1 else ["2f4a6e", "", "3d4a3c", "5a4470"][k]))
		filas[-1].fase = gr.randf()
		filas[-1].ritmo = gr.randf_range(0.42, 0.55)
	d.cine.fov = 40
	d.cine.look_at_from_position(sala.nodo.global_position + Vector3(sala.maquinas[1] - 2.7, 1.55, -2.5), sala.nodo.global_position + Vector3(sala.maquinas[1] + 0.35, 0.72, 0.15))
	d.cine.current = true
	_remar(0.0)
	botones("Jalar", "− paladas", "+ paladas")
	orden("Cuando quieras: el monitor empieza con tu primer jalón", 2.0)
	await ensena("erg", ["Jalar: toca al compás para que cada palada rinda.", "Con más y menos cambias las paladas por minuto.", "La barra amarilla es tu reserva. Si se vacía te quemas: guárdala para los últimos 500 metros."], "Jalar")
	listo = true
	var r: Dictionary = await termino
	return r

func compas() -> Array:
	return [fmod(float(s.fase), 1.0), s.zona, float(s.w) / float(s.w_max), -1.0]

func accion() -> void:
	_ent.jalon = true

func accion2() -> void:
	_ent.ritmo = -1

func accion3() -> void:
	_ent.ritmo = 1

## Una maquina de remo completa con su persona encima (tambien la usa la prueba de imagen)
static func maquina(padre: Node3D, donde: Vector3, p: Persona, color: String) -> Dictionary:
	var r := Node3D.new()
	padre.add_child(r)
	r.position = donde
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color("1b1c1f")
	negro.roughness = 0.5
	var riel := StandardMaterial3D.new()
	riel.albedo_color = Color("aeb3b8")
	riel.metallic = 0.7
	riel.roughness = 0.3
	var cubo := func(c: Vector3, t: Vector3, m: Material, giro := 0.0) -> MeshInstance3D:
		var x := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = t
		x.mesh = b
		x.material_override = m
		x.position = c
		x.rotation.x = giro
		r.add_child(x)
		return x
	# el volante queda en -Z y la persona se sienta mirando hacia alla
	cubo.call(Vector3(0, 0.33, 0.28), Vector3(0.075, 0.07, 1.75), riel)
	cubo.call(Vector3(0, 0.16, 1.08), Vector3(0.06, 0.30, 0.05), negro)
	cubo.call(Vector3(0, 0.03, 1.08), Vector3(0.50, 0.05, 0.07), negro)
	cubo.call(Vector3(0, 0.03, -1.05), Vector3(0.58, 0.05, 0.08), negro)
	cubo.call(Vector3(0, 0.20, -0.78), Vector3(0.09, 0.20, 0.62), negro)
	for s in [-1, 1]:
		cubo.call(Vector3(s * 0.12, 0.27, -0.50), Vector3(0.13, 0.03, 0.34), negro, 0.75)
	var vol := MeshInstance3D.new()
	var ci := CylinderMesh.new()
	ci.top_radius = 0.27
	ci.bottom_radius = 0.27
	ci.height = 0.15
	ci.radial_segments = 40
	vol.mesh = ci
	vol.material_override = negro
	vol.rotation.z = PI / 2
	vol.position = Vector3(0, 0.42, -1.05)
	r.add_child(vol)
	for q in 12:
		var a := TAU * q / 12.0
		var ra := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.012, 0.158, 0.17)
		ra.mesh = bx
		ra.material_override = riel
		ra.position = Vector3(cos(a) * 0.16, 0, sin(a) * 0.16)
		ra.rotation.y = -a + PI / 2
		vol.add_child(ra)
	cubo.call(Vector3(0, 0.78, -0.86), Vector3(0.035, 0.62, 0.035), riel, -0.30)
	cubo.call(Vector3(0, 1.10, -0.94), Vector3(0.20, 0.17, 0.045), negro, -0.25)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("b9c9ae")
	pm.emission_enabled = true
	pm.emission = Color("7d8f74")
	pm.emission_energy_multiplier = 0.35
	cubo.call(Vector3(0, 1.11, -0.915), Vector3(0.15, 0.105, 0.012), pm, -0.25)
	var asi: MeshInstance3D = cubo.call(Vector3(0, 0.39, 0.0), Vector3(0.30, 0.045, 0.24), negro)
	var man: MeshInstance3D = cubo.call(Vector3(0, 0.8, 0.0), Vector3(0.46, 0.032, 0.032), StandardMaterial3D.new())
	(man.material_override as StandardMaterial3D).albedo_color = Color("a8763c")
	var cad: MeshInstance3D = cubo.call(Vector3.ZERO, Vector3(0.012, 0.012, 1.0), riel)
	r.add_child(p)
	p.uniformar("remo", color, "17171c", true)
	p.position = Vector3.ZERO
	Nado.preparar(p, "Sentado")
	return {"r": r, "p": p, "asiento": asi, "mango": man, "cadena": cad, "volante": vol, "fase": 0.0, "ritmo": 0.5}

static func rema(f: Dictionary, dt := 0.0) -> void:
	var r: Node3D = f.r
	var e: float = (f.p as Persona).modelo.scale.x
	var m: Vector3 = Nado.palada(f.p, f.fase, r.to_global(Vector3(0, 0.50, -0.06)), r.to_global(Vector3(0, 0.33, -0.50)), Vector3(0, 0, 1), 0.50 * e)
	var k: Skeleton3D = f.p.esqueleto
	var cad: Vector3 = r.to_local(k.global_transform * k.get_bone_global_pose(k.find_bone("pelvis")).origin)
	f.asiento.position.z = cad.z + 0.03
	var l := r.to_local(m)
	f.mango.position = l
	var sale := Vector3(0, 0.56, -0.86)
	f.cadena.position = (l + sale) * 0.5
	f.cadena.scale.z = l.distance_to(sale)
	f.cadena.basis = Basis.looking_at(l - sale) * Basis.from_scale(Vector3(1, 1, l.distance_to(sale)))
	f.volante.rotate_object_local(Vector3.UP, dt * 14.0)

func _remar(dt: float) -> void:
	for k in filas.size():
		var f: Dictionary = filas[k]
		f.fase = fmod(float(s.fase), 1.0) if k == 1 else f.fase + dt * f.ritmo
		rema(f, dt)

var _empezo := false
func _process(dt: float) -> void:
	if not listo or acabo:
		return
	var ps := pasos(dt)
	dt = ps[1]
	var mia := tomar_entrada()
	if not _empezo:
		if mia.get("jalon", false) or auto:
			_empezo = true
		else:
			_remar(dt)
			lienzo.queue_redraw()
			barra.queue_redraw()
			return
	var eventos := []
	for k in int(ps[0]):
		var e: Dictionary = MotorErg.piloto(s, rng, punteria, [34, 30, 34], dt) if auto else (mia if k == 0 else {})
		MotorErg.paso(s, dt, e)
		eventos.append_array(s.eventos)
		if s.fin:
			break
	s.eventos = eventos
	for ev in s.eventos:
		match ev[0]:
			"palada":
				ui.suena("remo", -16, randf_range(0.95, 1.05))
			"quemado":
				aviso("Te quemaste: la reserva está vacía", 1.6)
			"meta":
				aviso("2,000 m: %s" % Marcas.fmt(float(s.tiempo)), 2.0)
	info.text = "%s   ·   %s   ·   %d m" % [titulo, Marcas.fmt(float(s.t)), int(minf(float(s.pos), float(s.dist)))]
	_remar(dt * int(ps[0]))
	lienzo.queue_redraw()
	barra.queue_redraw()
	fotos_auto()
	if s.fin:
		_terminar()

func _dibuja() -> void:
	# el monitor
	var m := Rect2(Vector2(lienzo.size.x - 370 - Graficos.orillas(get_viewport()).y, 60), Vector2(330, 300))
	lienzo.draw_rect(m, Color("0f1a14e0"))
	lienzo.draw_rect(m, Color("6b5138"), false, 3)
	var fnt := ui.etiqueta("", 10).get_theme_font("font")
	var filas := [["Tiempo", Marcas.fmt(float(s.t))], ["/500 m", Marcas.fmt(MotorErg.parcial_500(s)) if float(s.vatios) > 1.0 else "—"], ["Paladas/min", str(s.spm)], ["Vatios", "%d" % int(s.vatios)], ["Metros", "%d" % int(minf(float(s.pos), float(s.dist)))]]
	for k in filas.size():
		lienzo.draw_string(fnt, m.position + Vector2(18, 48 + k * 54), filas[k][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("9fc7a8"))
		lienzo.draw_string(fnt, m.position + Vector2(170, 48 + k * 54), filas[k][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("d8f0dc"))
	if s.quemado:
		lienzo.draw_string(fnt, Vector2(lienzo.size.x * 0.5 - 100, 180), "QUEMADO", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("c4573f"))

func _terminar() -> void:
	acabo = true
	var r := {"tiempos": [float(s.tiempo)], "lugares": [1], "parciales": s.parciales}
	await get_tree().create_timer(1.5).timeout
	cerrar()
	termino.emit(r)
