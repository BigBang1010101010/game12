extends Node3D
class_name Persona
## Un personaje: malla, materiales, animaciones horneadas, parpadeo, gestos y mirada.

const DIR := "res://demo/personajes/"
static var _ficha := {}
static var _cache := {}

var id := ""
var anim: AnimationPlayer
var malla: MeshInstance3D
var esqueleto: Skeleton3D
var actual := ""
var mirar_a: Node3D = null
var hablando := false
var gesto := ""
var _g := {}
var _parpadeo := 2.0
var _cuello := Vector2.ZERO
var _hueso_cabeza := -1

static func ficha(i: String) -> Dictionary:
	if _ficha.is_empty():
		_ficha = Mundo.leer_json("res://demo/datos/personajes.json")
	return _ficha[i]

static func _tex(n: String) -> Texture2D:
	return load(DIR + "tex/" + n)

static func _mat(clave: String, f: Callable) -> Material:
	if not _cache.has(clave):
		_cache[clave] = f.call()
	return _cache[clave]

static func nueva(i: String, cambios := {}) -> Persona:
	var p := Persona.new()
	p.id = i
	p._armar(cambios)
	return p

func _armar(cambios: Dictionary) -> void:
	var d: Dictionary = ficha(id).duplicate()
	d.merge(cambios, true)
	var e: Node3D = load(DIR + id + ".glb").instantiate()
	# el modelo mira hacia +Z; en el juego el frente es -Z
	e.rotation.y = PI
	add_child(e)
	anim = e.find_children("*", "AnimationPlayer", true, false)[0]
	var mallas := e.find_children("*", "MeshInstance3D", true, false)
	malla = mallas[0]
	esqueleto = e.find_children("*", "Skeleton3D", true, false)[0]
	_hueso_cabeza = esqueleto.find_bone("head")
	for a in anim.get_animation_list():
		anim.get_animation(a).loop_mode = Animation.LOOP_NONE if a in ["Tomar"] else Animation.LOOP_LINEAR
	for x in mallas:
		for s in x.mesh.get_surface_count():
			var n: String = x.mesh.surface_get_material(s).resource_name
			x.set_surface_override_material(s, _material(n.get_slice(".", 0), d))
		if x.get_blend_shape_count() > 0:
			malla = x
	for b in malla.get_blend_shape_count():
		_g[String(malla.mesh.get_blend_shape_name(b))] = [b, 0.0]
	_parpadeo = randf_range(0.5, 4.0)
	tocar("Quieto", 0.0)
	anim.seek(randf() * 3.0)

func _material(n: String, d: Dictionary) -> Material:
	match n:
		"piel":
			return _mat("piel" + d.piel, func():
				var m := StandardMaterial3D.new()
				m.albedo_texture = _tex("piel_%s.jpg" % d.piel)
				m.albedo_color = Color.WHITE * (1.45 if "oscuro" in d.piel or d.piel == "f_adulta" else 0.9 if "mayor" in d.piel else 1.02 if "claro" in d.piel or "asia" in d.piel or "mayor" in d.piel else 1.15)
				m.roughness = 0.62
				m.metallic_specular = 0.35
				m.rim_enabled = true
				m.rim = 0.1
				m.rim_tint = 0.8
				return m)
		"ropa":
			return _mat("ropa%s%s%s" % [d.ropa, d.tinte, d.pantalon], func():
				var m := ShaderMaterial.new()
				m.shader = load("res://demo/codigo/ropa.gdshader")
				m.set_shader_parameter("tela", _tex(d.ropa + ".png"))
				m.set_shader_parameter("tinte", Color(d.tinte))
				m.set_shader_parameter("pantalon", Color(d.pantalon))
				return m)
		"pelo":
			return _mat("pelo%s%s" % [d.pelo, d.color_pelo], func():
				var m := StandardMaterial3D.new()
				m.albedo_texture = _tex("pelo_%s.png" % d.pelo)
				m.albedo_color = Color(d.color_pelo) * 1.9
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.4
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness = 0.7
				return m)
		"zapato":
			return _mat("zap%d" % int(d.zapato), func():
				var m := StandardMaterial3D.new()
				m.albedo_texture = _tex("zapato%d.png" % int(d.zapato))
				m.roughness = 0.7
				return m)
		"ojo":
			return _mat("ojo" + d.ojo, func():
				var m := StandardMaterial3D.new()
				m.albedo_texture = _tex("ojo_%s.png" % d.ojo)
				m.roughness = 0.15
				return m)
	return _mat("ceja" + d.color_pelo, func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex("ceja.png")
		m.albedo_color = Color(d.color_pelo) * 1.3
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.3
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)

func tocar(n: String, mezcla := 0.25, vel := 1.0) -> void:
	if actual == n:
		anim.speed_scale = vel
		return
	actual = n
	anim.play(n, mezcla)
	anim.speed_scale = vel

## Pone un objeto en la mano (derecha si lado es "r")
func mano(o: Node3D, p := Vector3.ZERO, r := Vector3.ZERO, lado := "r") -> void:
	var b := BoneAttachment3D.new()
	b.bone_name = "hand_" + lado
	esqueleto.add_child(b)
	b.add_child(o)
	o.position = p
	o.rotation = r

func _forma(n: String, v: float) -> void:
	if _g.has(n) and absf(_g[n][1] - v) > 0.004:
		_g[n][1] = v
		malla.set_blend_shape_value(_g[n][0], v)

func _process(delta: float) -> void:
	_parpadeo -= delta
	if _parpadeo < -0.14:
		_parpadeo = randf_range(1.8, 5.0)
	_forma("parpadeo", clampf(1.0 - absf(_parpadeo + 0.07) / 0.07, 0.0, 1.0) if _parpadeo < 0.0 else 0.0)
	var t := Time.get_ticks_msec() * 0.001
	_forma("boca", (0.25 + 0.45 * absf(sin(t * 11.0)) * (0.6 + 0.4 * sin(t * 3.7))) if hablando else 0.0)
	for n in ["sonrisa", "triste", "duda", "sorpresa"]:
		_forma(n, lerpf(_g[n][1], 1.0 if gesto == n else 0.0, clampf(delta * 6.0, 0.0, 1.0)) if _g.has(n) else 0.0)
	# la cabeza gira hacia quien le interesa, sin pasarse de lo natural
	var meta := Vector2.ZERO
	if mirar_a and is_instance_valid(mirar_a):
		var l := to_local(mirar_a.global_position + Vector3(0, 1.55, 0)) - Vector3(0, 1.5, 0)
		if l.length() < 7.0:
			var y := atan2(-l.x, -l.z)
			if absf(y) < 1.9:
				meta = Vector2(clampf(y, -1.0, 1.0), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.35, 0.35))
	_cuello = _cuello.lerp(meta, clampf(delta * 4.0, 0.0, 1.0))
	if _cuello.length() > 0.01 and _hueso_cabeza >= 0:
		var p := esqueleto.get_bone_global_pose_no_override(_hueso_cabeza)
		p.basis = Basis(Vector3.UP, _cuello.x * 0.85) * Basis(Vector3.RIGHT, -_cuello.y * 0.8) * p.basis
		esqueleto.set_bone_global_pose_override(_hueso_cabeza, p, 1.0, true)
	elif _hueso_cabeza >= 0:
		esqueleto.clear_bones_global_pose_override()
