extends Node3D
class_name Persona
## Un personaje: malla, materiales, animaciones horneadas, parpadeo, gestos y mirada.
## Lo que debe traer un modelo para entrar al juego esta en demo/PERSONAJES.md (el contrato);
## validar() lo revisa al cargar y avisa en la consola lo que falte.

const HUESOS := ["head", "neck_01", "hand_l", "hand_r"]
const ANIMACIONES := ["Quieto"]
static var _avisados := {}
const ANIMACIONES_OPCIONALES := ["Trotar", "Saludar", "Sentado", "SentadoHablar", "Tomar", "Pedalear", "Timido", "Agacharse"]
const MATERIALES := ["piel", "ropa", "pelo", "zapato", "ojo", "ceja"]
## Gestos del juego y como se llaman en modelos con formas tipo ARKit (MetaHuman, Ready Player Me, etc.)
const FORMAS := {
	"parpadeo": ["parpadeo", "eyeBlinkLeft", "eyeBlinkRight", "eyeBlink_L", "eyeBlink_R"],
	"boca": ["boca", "jawOpen"],
	"sonrisa": ["sonrisa", "mouthSmileLeft", "mouthSmileRight", "mouthSmile_L", "mouthSmile_R"],
	"triste": ["triste", "mouthFrownLeft", "mouthFrownRight", "browInnerUp"],
	"duda": ["duda", "browDownLeft", "mouthPressLeft"],
	"sorpresa": ["sorpresa", "eyeWideLeft", "eyeWideRight", "browInnerUp"]}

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
## Lo que se esta diciendo ahora y desde cuando: la boca lo "pronuncia" a ritmo de habla
static var habla_texto := ""
static var habla_inicio := 0.0
const APERTURA := {"a": 0.9, "á": 0.95, "e": 0.55, "é": 0.6, "i": 0.32, "í": 0.36, "o": 0.72, "ó": 0.75, "u": 0.4, "ú": 0.42, "m": 0.0, "b": 0.0, "p": 0.0, "f": 0.12, "v": 0.08, " ": 0.06, ",": 0.0, ".": 0.0, "?": 0.0, "!": 0.0, "¿": 0.0, "¡": 0.0}
var _boca := 0.0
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

## Acerca cada hueso a su pose de pie (la de reposo del esqueleto): k = cuanto conserva del
## movimiento original. Piernas y cadera se templan juntas, asi los pies siguen en el piso.
## Se hace una sola vez por animacion.
static func suavizar(a: Animation, sk: Skeleton3D, k: float) -> void:
	if a.has_meta("suave"):
		return
	a.set_meta("suave", true)
	for t in a.get_track_count():
		var hueso := sk.find_bone(String(a.track_get_path(t).get_concatenated_subnames()))
		if hueso < 0:
			continue
		var reposo := sk.get_bone_rest(hueso)
		match a.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				var r := reposo.basis.get_rotation_quaternion()
				for i in a.track_get_key_count(t):
					var q: Quaternion = a.track_get_key_value(t, i)
					a.track_set_key_value(t, i, r.slerp(q, k))
			Animation.TYPE_POSITION_3D:
				for i in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, i)
					# todos los ejes: en estos esqueletos lo vertical de la cadera es Z, no Y
					a.track_set_key_value(t, i, reposo.origin + (v - reposo.origin) * k)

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
	# la carrera de origen es muy brincada (se agacha al caer y vuela entre pasos): se templa
	if anim.has_animation("Trotar"):
		suavizar(anim.get_animation("Trotar"), esqueleto, 0.62)
	# un modelo con "materiales_propios" en su ficha trae sus materiales (personajes realistas);
	# si no, los materiales se arman aqui segun el nombre de cada uno
	for x in mallas:
		for s in x.mesh.get_surface_count():
			var mt: Material = x.mesh.surface_get_material(s)
			var n: String = mt.resource_name.get_slice(".", 0) if mt else ""
			if not d.get("materiales_propios", false) and n in MATERIALES:
				x.set_surface_override_material(s, _material(n, d))
		if x.get_blend_shape_count() > 0:
			malla = x
	# origen (asiatico, caucasico, africano): mezcla de los padres, solo en modelos que lo traen
	if d.has("raza"):
		for x in mallas:
			for k in 3:
				var b: int = x.find_blend_shape_by_name(["asiatico", "caucasico", "africano"][k])
				if b >= 0:
					x.set_blend_shape_value(b, float(d.raza[k]))
	# cada gesto mueve todas las formas que le corresponden, en cualquier malla
	for x in mallas:
		for b in x.get_blend_shape_count():
			var nombre := String(x.mesh.get_blend_shape_name(b))
			for g in FORMAS:
				if nombre in FORMAS[g]:
					if not _g.has(g):
						_g[g] = [[], 0.0]
					_g[g][0].append([x, b])
	if OS.is_debug_build() and not _avisados.has(id):
		_avisados[id] = 1
		for aviso in validar(d.get("fondo", false)):
			push_warning("Personaje %s: %s" % [id, aviso])
	_parpadeo = randf_range(0.5, 4.0)
	tocar("Quieto", 0.0)
	anim.seek(randf() * 3.0)

func _material(n: String, d: Dictionary) -> Material:
	match n:
		"piel":
			return _mat("piel" + d.piel, func():
				var m := ShaderMaterial.new()
				m.shader = load("res://demo/codigo/piel.gdshader")
				m.set_shader_parameter("textura", _tex("piel_%s.jpg" % d.piel))
				m.set_shader_parameter("detalle", _tex("piel_detalle.png"))
				# la piel mayor tiene mas relieve; la de bebe casi nada
				m.set_shader_parameter("poros", 0.8 if "mayor" in d.piel else 0.55)
				m.set_shader_parameter("brillo", 0.88 * (1.45 if "oscuro" in d.piel or d.piel == "f_adulta" else 0.9 if "mayor" in d.piel else 1.02 if "claro" in d.piel or "asia" in d.piel else 1.15))
				return m)
		"ropa":
			return _mat("ropa%s%s%s" % [d.ropa, d.tinte, d.pantalon], func():
				var m := ShaderMaterial.new()
				m.shader = load("res://demo/codigo/ropa.gdshader")
				m.set_shader_parameter("tela", _tex(d.ropa + ".png"))
				m.set_shader_parameter("tejido", _tex("tela_detalle.png"))
				m.set_shader_parameter("hilos", {"sueter": 18.0, "sudadera": 22.0, "abrigo": 20.0, "traje": 34.0}.get(d.ropa, 28.0))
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
				# brillo de pelo: reflejo suave y borde iluminado a contraluz
				m.roughness = 0.42
				m.metallic_specular = 0.55
				m.rim_enabled = true
				m.rim = 0.35
				m.rim_tint = 0.7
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
	if not anim.has_animation(n):
		# un modelo nuevo al que le falta esta animacion no rompe la escena: se queda quieto y avisa
		if OS.is_debug_build() and not _avisados.has(id + n):
			_avisados[id + n] = 1
			push_warning("Personaje %s: no tiene la animación '%s'" % [id, n])
		n = "Quieto"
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
		for par in _g[n][0]:
			par[0].set_blend_shape_value(par[1], v)

## Lo que le falta a este modelo para cumplir el contrato de demo/PERSONAJES.md
func validar(fondo := false) -> PackedStringArray:
	var f := PackedStringArray()
	for h in HUESOS:
		if esqueleto == null or esqueleto.find_bone(h) < 0:
			f.append("falta el hueso '%s'" % h)
	for a in ANIMACIONES:
		if anim == null or not anim.has_animation(a):
			f.append("falta la animación '%s'" % a)
	for g in ([] if fondo else ["parpadeo", "boca"]):
		if not _g.has(g):
			f.append("sin forma para '%s' (no parpadea o no mueve la boca)" % g)
	return f

func _process(delta: float) -> void:
	_parpadeo -= delta
	if _parpadeo < -0.14:
		_parpadeo = randf_range(1.8, 5.0)
	_forma("parpadeo", clampf(1.0 - absf(_parpadeo + 0.07) / 0.07, 0.0, 1.0) if _parpadeo < 0.0 else 0.0)
	var t := Time.get_ticks_msec() * 0.001
	var meta_boca := 0.0
	if hablando:
		var k := int((t - habla_inicio) * 15.0)
		if k < habla_texto.length():
			meta_boca = APERTURA.get(habla_texto[k].to_lower(), 0.22)
	_boca = lerpf(_boca, meta_boca, clampf(delta * 22.0, 0.0, 1.0))
	_forma("boca", _boca * 0.8)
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
