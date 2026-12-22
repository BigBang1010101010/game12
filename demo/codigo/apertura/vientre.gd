extends RefCounted
## Apertura, fase "vientre". La crea y la corre apertura.gd.

var a: Apertura
var pared: ShaderMaterial
var luz_v: OmniLight3D
var _latido_t := 0.0
var _orbita := 0.0
var _vivo := true

func correr() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.005, 0.004)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.16, 0.12)
	env.ambient_light_energy = 0.16
	env.fog_enabled = true
	env.fog_light_color = Color(0.35, 0.05, 0.03)
	env.fog_density = 0.07
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.15
	a._nuevo_mundo(env)
	a.post.set_shader_parameter("sueno", 0.8)
	a.post.set_shader_parameter("vineta", 0.75)
	a.post.set_shader_parameter("calor", Color(1.0, 0.9, 0.86))
	# la pared
	var esf := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.3
	sm.height = 2.3
	sm.radial_segments = 64
	sm.rings = 32
	esf.mesh = sm
	pared = ShaderMaterial.new()
	pared.shader = load("res://demo/codigo/vientre.gdshader")
	pared.set_shader_parameter("ruido", a._ruido(0.012))
	pared.set_shader_parameter("venas", a._ruido(0.006, FastNoiseLite.TYPE_PERLIN, 3))
	esf.material_override = pared
	a.mundo.add_child(esf)
	# el bebe
	var b: Node3D = load("res://demo/apertura/bebe.glb").instantiate()
	a.mundo.add_child(b)
	a.bebe = b.find_children("*", "MeshInstance3D", true, false)[0]
	a.piel = ShaderMaterial.new()
	a.piel.shader = load("res://demo/codigo/piel_bebe.gdshader")
	a.piel.set_shader_parameter("foto", load("res://demo/gente/tex/piel_m_claro.jpg"))
	a.piel.set_shader_parameter("detalle", load("res://demo/personajes/tex/piel_detalle.png"))
	a.piel.set_shader_parameter("ruido", a._ruido(0.012))
	a.bebe.material_override = a.piel
	b.rotation.x = -0.25
	_cordon()
	# la luz de afuera que atraviesa todo, y un poco de rojo que rebota
	luz_v = OmniLight3D.new()
	luz_v.position = Vector3(0.35, 0.9, -0.45)
	luz_v.light_color = Color(1.0, 0.62, 0.38)
	luz_v.omni_range = 3.0
	luz_v.shadow_enabled = true
	a.mundo.add_child(luz_v)
	var l2 := OmniLight3D.new()
	l2.position = Vector3(-0.5, -0.4, 0.6)
	l2.light_color = Color(0.9, 0.25, 0.2)
	l2.light_energy = 0.25
	l2.omni_range = 2.0
	a.mundo.add_child(l2)
	var l3 := OmniLight3D.new()
	l3.position = Vector3(-0.25, 0.35, -0.55)
	l3.light_color = Color(1.0, 0.75, 0.65)
	l3.light_energy = 0.8
	l3.omni_range = 1.2
	a.mundo.add_child(l3)
	pared.set_shader_parameter("hacia_luz", luz_v.position)
	_motas()
	a.madre = 0
	a.padre = 0
	a._mezcla()
	# primero el negro, con el corazon de fondo
	a.pantalla.modulate = Color(1, 1, 1, 0)
	a.ui.fundido(0.0, 0.0)
	a.d.son.musica("")
	a.d.son.ambientes({"latido": -12.0, "vientre": -16.0}, 3.0)
	var bloques: Array = a.cfg.texto_inicial
	var salto := a.ui.etiqueta("Clic o espacio para seguir", 16, Color(1, 1, 1, 0.28), true)
	salto.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	salto.position.y -= 40
	a.hud.add_child(salto)
	for i in bloques.size():
		if i == 1:
			a.create_tween().tween_property(a.pantalla, "modulate:a", 1.0, 6.0)
		await _bloque(bloques[i], 20.0 if not a.auto else 0.6, i >= 1)
	salto.queue_free()


func _bloque(lineas: Array, max_t: float, abajo := false) -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_END if abajo else BoxContainer.ALIGNMENT_CENTER
	if abajo:
		v.offset_bottom = -96
	v.add_theme_constant_override("separation", 14)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.hud.add_child(v)
	for i in lineas.size():
		var l := a.ui.etiqueta(lineas[i], 40 if lineas.size() > 1 else 48, Interfaz.CREMA, true)
		a.ui._sombra(l)
		l.modulate.a = 0.0
		v.add_child(l)
		var w := a.create_tween()
		w.tween_property(l, "modulate:a", 1.0, 1.6 if not a.auto else 0.2)
		await a._o_clic(2.2 if not a.auto else 0.25)
		l.modulate.a = 1.0
	await a._o_clic(max_t * 0.25)
	var w2 := a.create_tween()
	w2.tween_property(v, "modulate:a", 0.0, 1.0 if not a.auto else 0.2)
	await w2.finished
	v.queue_free()


func _cordon() -> void:
	var c := Curve3D.new()
	for p in [Vector3(0.0, -0.05, 0.02), Vector3(0.012, -0.075, 0.075), Vector3(0.09, -0.17, 0.13), Vector3(0.30, -0.12, 0.10), Vector3(0.5, 0.1, -0.2), Vector3(0.7, 0.35, -0.55), Vector3(0.9, 0.55, -0.7)]:
		c.add_point(p)
	for i in c.point_count:
		var a := c.get_point_position(maxi(i - 1, 0))
		var b := c.get_point_position(mini(i + 1, c.point_count - 1))
		c.set_point_in(i, (a - b) * 0.25)
		c.set_point_out(i, (b - a) * 0.25)
	var pts := c.tessellate(7, 1.2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 30
	var lado := Vector3.UP
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := t.cross(lado).normalized()
		var y := x.cross(t).normalized()
		var r := 0.0125 * (1.0 - 0.2 * float(i) / pts.size())
		for k in n + 1:
			var a := TAU * k / n
			var nn := (x * cos(a) + y * sin(a))
			# dos arterias y una vena enrolladas: el cordon es un trenzado, no un tubo liso
			var giro := a * 3.0 + float(i) * 0.42
			var rr := r * (0.86 + 0.20 * pow(absf(cos(giro * 0.5)), 1.6) + 0.05 * sin(float(i) * 0.9))
			st.set_normal((nn + (y * cos(a) - x * sin(a)) * sin(giro) * 0.30).normalized())
			st.set_uv(Vector2(float(k) / n, float(i) * 0.42 / 6.2832))
			st.add_vertex(pts[i] + nn * rr)
	for i in pts.size() - 1:
		for k in n:
			var a := i * (n + 1) + k
			var b := a + n + 1
			st.add_index(a); st.add_index(b); st.add_index(a + 1)
			st.add_index(a + 1); st.add_index(b); st.add_index(b + 1)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode diffuse_burley;
void fragment() {
	float g = UV.x * 3.0 + UV.y;
	float surco = pow(abs(cos(g * 3.14159)), 1.6);
	int cual = int(floor(mod(g + 0.5, 3.0)));
	vec3 vaso = cual == 0 ? vec3(0.34, 0.09, 0.16) : vec3(0.52, 0.12, 0.12);
	vec3 gel = vec3(0.62, 0.42, 0.40);
	ALBEDO = mix(gel * 0.8, mix(gel, vaso, 0.48), smoothstep(0.35, 0.95, surco));
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	EMISSION = vec3(0.55, 0.13, 0.08) * rim * 0.7 ;
}"""
	mi.material_override = m
	a.mundo.add_child(mi)


func _motas() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.9
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.005
	p.initial_velocity_max = 0.02
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = a._punto()
	m.albedo_color = Color(1.0, 0.6, 0.45, 0.5)
	q.material = m
	p.mesh = q
	a.mundo.add_child(p)


func nacer() -> void:
	var w := a.create_tween()
	w.tween_method(func(x: float):
		_latido_t += x * 0.02
		pared.set_shader_parameter("claro", x * x)
		a.piel.set_shader_parameter("claro", x * x * 0.8)
		a.post.set_shader_parameter("blanco", clampf(x * 1.4 - 0.4, 0.0, 1.0)), 0.0, 1.0, 4.0 if not a.auto else 1.0)
	a.d.son.toca("destello", -10)
	await w.finished
	a.d.son.ambientes({}, 2.0)
	var l := a.ui.etiqueta(a.nombre, 64, Interfaz.TINTA, true)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	a.hud.add_child(l)
	var p: Dictionary = a._m() if a.crece == "madre" else a._p()
	var l2 := a.ui.etiqueta("%s, %s" % [p.ciudad, a.cfg.lugar.get(p.pais, "")], 24, Color("6b5138"), true)
	l2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l2.position.y += 62
	l2.modulate.a = 0.0
	a.hud.add_child(l2)
	var w2 := a.create_tween()
	w2.tween_property(l, "modulate:a", 1.0, 1.2)
	w2.tween_property(l2, "modulate:a", 1.0, 0.8)
	await w2.finished
	await a._o_clic(3.0 if not a.auto else 0.3)
	a.bebe = null
	var w3 := a.create_tween()
	w3.tween_property(a.post, "shader_parameter/blanco", 1.0, 0.1)
	w3.parallel().tween_property(l, "modulate:a", 0.0, 1.0)
	w3.parallel().tween_property(l2, "modulate:a", 0.0, 1.0)
	w3.tween_property(a.pantalla, "modulate", Color(0, 0, 0, 1), 1.0)
	await w3.finished
	l.queue_free()
	l2.queue_free()

func cada_cuadro(dt: float) -> void:
	if a.bebe == null or not is_instance_valid(a.bebe):
		return
	_latido_t += dt
	var f := fmod(_latido_t, 0.8) / 0.8
	var p := exp(-pow((f - 0.04) * 22.0, 2.0)) + 0.6 * exp(-pow((f - 0.34) * 22.0, 2.0))
	pared.set_shader_parameter("pulso", p)
	luz_v.light_energy = 1.5 + 0.4 * p
	_orbita += dt * 0.05
	var r := 0.50 - 0.07 * sin(_orbita * 0.7)
	a.cam.look_at_from_position(Vector3(sin(_orbita) * r, 0.1 + 0.08 * sin(_orbita * 1.3), cos(_orbita) * r), Vector3(0, 0.02, 0))
	a.bebe.rotation.y = 0.25 * sin(_latido_t * 0.11)
	var k: int = a.bebe.find_blend_shape_by_name("mueve")
	if k >= 0:
		a.bebe.set_blend_shape_value(k, clampf(sin(_latido_t * 0.37) * 1.6 - 0.9, 0.0, 1.0))
