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
	"sorpresa": ["sorpresa", "eyeWideLeft", "eyeWideRight", "browInnerUp"],
	"e": ["e", "mouthStretchLeft", "mouthStretchRight"], "u": ["u", "mouthPucker"], "mbp": ["mbp", "mouthClose"], "cejas": ["cejas", "browInnerUp"]}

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
## Como se pone la boca en cada letra: [abierta, estirada, en trompita, apretada]
const LETRAS := {"a": [0.85, 0.15, 0.0, 0.0], "e": [0.42, 0.55, 0.0, 0.0], "i": [0.20, 0.80, 0.0, 0.0], "o": [0.52, 0.0, 0.55, 0.0], "u": [0.20, 0.0, 0.95, 0.0],
	"m": [0.0, 0.0, 0.0, 1.0], "b": [0.0, 0.0, 0.0, 1.0], "p": [0.0, 0.0, 0.0, 1.0], "f": [0.06, 0.25, 0.0, 0.5], "v": [0.08, 0.2, 0.0, 0.5],
	"r": [0.22, 0.2, 0.12, 0.0], "l": [0.30, 0.2, 0.0, 0.0], "s": [0.10, 0.5, 0.0, 0.0], "z": [0.10, 0.45, 0.0, 0.0], "t": [0.14, 0.3, 0.0, 0.0], "d": [0.18, 0.25, 0.0, 0.0],
	"n": [0.14, 0.25, 0.0, 0.0], "ñ": [0.16, 0.3, 0.0, 0.0], "q": [0.18, 0.0, 0.5, 0.0], "j": [0.24, 0.1, 0.1, 0.0], "g": [0.24, 0.1, 0.1, 0.0], "c": [0.18, 0.25, 0.0, 0.0]}
const TILDES := {"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u", "y": "i"}
var _vis := [0.0, 0.0, 0.0, 0.0]
var _letra := -1
var _cejas := 0.0
var _mirada := Vector2.ZERO
var _salto := Vector2.ZERO
var _salto_t := 0.0
var _doble := false
var porte: Porte
var gesto := ""
var _g := {}
var _parpadeo := 2.0
var _cuello := Vector2.ZERO
var _hueso_cabeza := -1

static func ficha(i: String) -> Dictionary:
	if _ficha.is_empty():
		_ficha = Mundo.leer_json("res://demo/datos/personajes.json")
	return _ficha.get(i, {})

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

## Pega los brazos al cuerpo (la pose original los trae abiertos, como de muneco). Una vez por animacion.
static func bajar_brazos(a: Animation, sk: Skeleton3D, grados: float) -> void:
	if a.has_meta("brazos"):
		return
	a.set_meta("brazos", true)
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var n := String(a.track_get_path(t).get_concatenated_subnames())
		if not n.begins_with("upperarm_"):
			continue
		var b := sk.find_bone(n)
		var pq := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
		var s := -1.0 if sk.get_bone_global_rest(b).origin.x > 0.0 else 1.0
		var r := pq.inverse() * Quaternion(Vector3(0, 0, 1), s * deg_to_rad(grados)) * pq
		for i in a.track_get_key_count(t):
			a.track_set_key_value(t, i, r * (a.track_get_key_value(t, i) as Quaternion))

## Hacia donde le queda la cara cuando termina de voltear con quien habla
func frente_cara() -> Vector3:
	var y := 0.0
	if mirar_a and is_instance_valid(mirar_a):
		var l := to_local(mirar_a.global_position)
		if Vector2(l.x, l.z).length() < 7.0 and Vector2(l.x, l.z).length() > 0.2:
			var q := atan2(-l.x, -l.z)
			if absf(q) < 1.9:
				y = clampf(q, -1.15, 1.15) * 0.9
	return (global_transform.basis.orthonormalized() * Vector3.FORWARD.rotated(Vector3.UP, y)).normalized()

func siembra(n: int) -> void:
	seed(n)
	_parpadeo = randf_range(0.5, 4.0)
	_doble = false
	_salto_t = randf_range(0.2, 0.8)
	_salto = Vector2.ZERO
	_letra = -1
	_vis = [0.0, 0.0, 0.0, 0.0]
	_cejas = 0.0
	_cuello = Vector2.ZERO
	_mirada = Vector2.ZERO
	if anim.current_animation != "":
		anim.seek(fmod(n * 0.731, maxf(anim.current_animation_length, 0.1)), true)
	if porte:
		porte.siembra()

## quien: nombre del personaje en el catalogo de arte, si no es el mismo que el del cuerpo que usa hoy
static func nueva(i: String, cambios := {}, quien := "") -> Persona:
	var p := Persona.new()
	p.id = i
	p.quien = quien if quien != "" else i
	p._armar(cambios)
	return p

## Reloj de la voz y la boca. Al grabar un clip cada cuadro tarda minutos: ahi manda el numero de cuadro
static func ahora() -> float:
	return Engine.get_process_frames() / 24.0 if OS.has_environment("CLIP") else Time.get_ticks_msec() * 0.001

static var _looks := {}
## Que trae puesto hoy un personaje de la historia: cada quien tiene su estilo y no repite la misma ropa todos los dias
static func look(i: String, dia: int, ocasion := "") -> Dictionary:
	if _looks.is_empty():
		_looks = Mundo.leer_json("res://demo/datos/vestuario.json")
	if ocasion != "" and _looks[ocasion].has(i):
		return {"atuendo": _looks[ocasion][i]}
	var l: Array = _looks.diario.get(i, [])
	return {"atuendo": l[(dia / 2 + hash(i) % 3) % l.size()]} if not l.is_empty() else {}

## true si este personaje usa un modelo final completo (arte/catalogo.json): trae su cara, pelo y ropa puestos
var hecho := false
var quien := ""

static func _g_() -> String:
	return Arte.carpeta_de("gente")

static var _ajustes := {}
static var _prendas := {}
static var _mallas := {}

## Medidas de cada cabeza (para que pelo, lentes y gorras le queden a todos)
static func ajustes() -> Dictionary:
	if _ajustes.is_empty():
		_ajustes = Mundo.leer_json(_g_() + "ajustes.json")
	return _ajustes

## Catalogo tecnico de prendas; nombre, tienda y precio estan en demo/datos/armario.json
static func prendas() -> Dictionary:
	if _prendas.is_empty():
		_prendas = Mundo.leer_json(_g_() + "prendas.json")
	return _prendas

static func _malla_de(n: String) -> Mesh:
	if not _mallas.has(n):
		_mallas[n] = _malla_final(n) if Arte.hay("prendas", n) else load(_g_() + "mallas/" + n + ".res")
	return _mallas[n]

static func _t(n: String) -> Texture2D:
	return load(Arte.textura(n, "gente_tex"))

var genero := "m"
var datos := {}
var atuendo := {}                 # arriba, abajo, zapatos, completo, lentes, gorro -> [prenda, color]
var modelo: Node3D
var cuerpo: MeshInstance3D
var _puesto: Array[Node] = []
var _en_cabeza: Node3D
var _tapa: ImageTexture
var _skin: Skin

func _armar(cambios: Dictionary) -> void:
	datos = ficha(id).duplicate(true)
	datos.merge(cambios, true)
	var aj: Dictionary = ajustes().cabezas[id]
	genero = aj.g
	modelo = load(Arte.ruta("esqueletos", "persona_" + genero)).instantiate()
	# el modelo mira hacia +Z; en el juego el frente es -Z
	modelo.rotation.y = PI
	modelo.scale = Vector3.ONE * float(datos.get("estatura", 1.0))
	add_child(modelo)
	anim = modelo.find_children("*", "AnimationPlayer", true, false)[0]
	esqueleto = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		m.queue_free()
	_hueso_cabeza = esqueleto.find_bone("head")
	for a in anim.get_animation_list():
		anim.get_animation(a).loop_mode = Animation.LOOP_NONE if a in ["Tomar"] else Animation.LOOP_LINEAR
	# la carrera de origen es muy brincada (se agacha al caer y vuela entre pasos): se templa
	if anim.has_animation("Trotar"):
		suavizar(anim.get_animation("Trotar"), esqueleto, 0.62)
	for q in ["Quieto", "Caminar", "Timido"]:
		if anim.has_animation(q):
			bajar_brazos(anim.get_animation(q), esqueleto, 9.0 if q != "Caminar" else 6.0)
	_skin = Skin.new()
	for i in ajustes().huesos.size():
		var h := esqueleto.find_bone(ajustes().huesos[i])
		_skin.add_named_bind(ajustes().huesos[i], esqueleto.get_bone_global_rest(h).affine_inverse())
	if Arte.hay("personajes", quien):
		_cuerpo_final()
	else:
		cuerpo = _parte("cuerpo_" + genero)
		_rostro()
	var b := BoneAttachment3D.new()
	b.bone_name = "head"
	esqueleto.add_child(b)
	_en_cabeza = Node3D.new()
	_en_cabeza.transform = esqueleto.get_bone_global_rest(_hueso_cabeza).affine_inverse()
	b.add_child(_en_cabeza)
	var at: Dictionary = datos.get("atuendo", {}).duplicate(true)
	# las escenas viejas piden color con "tinte" (arriba) y "pantalon" (abajo)
	if cambios.has("tinte") and at.has("arriba"):
		at.arriba[1] = cambios.tinte
	if cambios.has("pantalon") and at.has("abajo"):
		at.abajo[1] = cambios.pantalon
	ponerse(at)
	_parpadeo = randf_range(0.5, 4.0)
	tocar("Quieto", 0.0)
	anim.seek(randf() * 3.0)
	_capas()
	add_child(_sombra_pies())
	porte = Porte.new()
	porte.p = self
	esqueleto.add_child(porte)

## Una prenda final: malla ya pesada al mismo esqueleto
static func _malla_final(n: String) -> Mesh:
	var x := Arte.escena("prendas", n)
	var m: Mesh = x.find_children("*", "MeshInstance3D", true, false)[0].mesh
	x.free()
	return m

## Viste el esqueleto de siempre con un modelo hecho fuera. Los huesos se buscan por nombre,
## asi que todas las animaciones del juego le sirven sin tocar nada.
func _cuerpo_final() -> void:
	hecho = true
	var x := Arte.escena("personajes", quien)
	var suyo: Skeleton3D = null
	for s in x.find_children("*", "Skeleton3D", true, false):
		suyo = s
	for m in x.find_children("*", "MeshInstance3D", true, false):
		var q := MeshInstance3D.new()
		q.name = m.name
		q.mesh = m.mesh
		q.extra_cull_margin = 0.8
		for i in m.mesh.get_surface_count():
			if m.get_surface_override_material(i):
				q.set_surface_override_material(i, m.get_surface_override_material(i))
		esqueleto.add_child(q)
		if m.skin and suyo:
			var sk := Skin.new()
			for i in m.skin.get_bind_count():
				var h: String = m.skin.get_bind_name(i)
				if h == "":
					h = suyo.get_bone_name(m.skin.get_bind_bone(i))
				if esqueleto.find_bone(h) < 0:
					push_error("%s: el hueso '%s' no existe en el esqueleto del juego" % [quien, h])
				sk.add_named_bind(h, m.skin.get_bind_pose(i))
			q.skin = sk
			q.skeleton = NodePath("..")
		for f in q.mesh.get_blend_shape_count():
			var de := String(q.mesh.get_blend_shape_name(f))
			for n in FORMAS:
				if de == n or de in FORMAS[n]:
					if not _g.has(n):
						_g[n] = [[], 0.0]
					_g[n][0].append([q, f])
		if malla == null or q.mesh.get_blend_shape_count() > malla.mesh.get_blend_shape_count():
			malla = q
	cuerpo = malla
	x.free()

func _parte(n: String) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	x.name = n
	x.mesh = _malla_de(n)
	x.extra_cull_margin = 0.8
	esqueleto.add_child(x)
	x.skin = _skin
	x.skeleton = NodePath("..")
	var r := x.find_blend_shape_by_name("robusto")
	if r >= 0:
		x.set_blend_shape_value(r, float(datos.get("robusto", 0.0)))
	return x

static func _t3(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(a[0][0], a[1][0], a[2][0]), Vector3(a[0][1], a[1][1], a[2][1]), Vector3(a[0][2], a[1][2], a[2][2])), Vector3(a[0][3], a[1][3], a[2][3]))

## Donde va algo de la cabeza (pelo, ceja, barba, gorro, lentes) segun la forma de esta cabeza
func _ajuste(que: String) -> Transform3D:
	var aj: Dictionary = ajustes().cabezas[id]
	var t := _t3(aj[que])
	if datos.has("raza") and aj.has("asiatico"):
		var o := t
		for k in 3:
			var p := _t3(aj[["asiatico", "caucasico", "africano"][k]][que])
			var w := float(datos.raza[k])
			t.basis.x += (p.basis.x - o.basis.x) * w
			t.basis.y += (p.basis.y - o.basis.y) * w
			t.basis.z += (p.basis.z - o.basis.z) * w
			t.origin += (p.origin - o.origin) * w
	return t

func _sobre_cabeza(n: String, que: String, mat: Material) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	x.mesh = _malla_de(n)
	x.material_override = mat
	x.transform = _ajuste(que)
	_en_cabeza.add_child(x)
	return x

## Que rostro, piel, pelo y ojos lleva: del reparto, o heredados de los padres (protagonista)
var rostro := {}

func _elige_rostro() -> void:
	if datos.has("mezcla"):
		var x: Dictionary = datos.mezcla
		var ra: Dictionary = x.get("rasgos", {})
		var h := Rostro.herencia(x.madre, x.padre, genero, x.nombre, ra)
		var p: String = datos.get("pelo", "")
		var todos: Dictionary = Rostro.datos().peinados[genero]
		if not todos.has(p):
			p = peinado_inicial(x)
		datos.pelo = p
		rostro = {"avatar": todos[p][0], "piel": h.piel, "pelo": h.pelo, "ojo": h.ojo, "herencia": h, "pecas": float(ra.get("pecas", 0.0)), "peinado": p}
	else:
		var g: Array = Rostro.datos().gente.get(id, Rostro.datos().gente["g1" if genero == "m" else "g6"])
		rostro = {"avatar": g[0], "piel": Rostro.piel_de(g), "pelo": Rostro.lineal(g[2]) if g[2] != null else null, "ojo": g[3], "herencia": null, "peinado": g[4] if g.size() > 4 else ""}
	rostro.barba = str(datos.get("barba", ""))
	if datos.get("pelo_nuevo", "") != "":
		rostro.pelo = Rostro.lineal(datos.pelo_nuevo)
	for k in ["corte", "volumen", "puntas", "mechas"]:
		if datos.has(k + "_pelo"):
			rostro[k] = datos[k + "_pelo"]

## Peinado con el que empieza el protagonista, segun el pelo de sus papas
static func peinado_inicial(x: Dictionary) -> String:
	var r := [0.0, 0.0, 0.0]
	var d: Dictionary = Mundo.leer_json("res://demo/datos/padres.json")
	for l in [d.madres, d.padres]:
		for q in l:
			if q.id in [x.madre, x.padre]:
				for i in 3:
					r[i] += float(q.raza[i]) * 0.5
	if x.get("genero", "m") == "m":
		return "afro" if r[2] > 0.62 else "rizos_cortos" if r[2] > 0.3 else "texturizado" if r[0] > 0.45 else "lado"
	return "afro_f" if r[2] > 0.45 else "lacio" if r[0] > 0.45 else "ondas"

func _rostro() -> void:
	if hecho:
		return
	_elige_rostro()
	if malla:
		malla.queue_free()
	malla = MeshInstance3D.new()
	malla.name = "rostro"
	malla.extra_cull_margin = 0.8
	malla.mesh = Rostro.mezcla(rostro.avatar, rostro.herencia) if rostro.herencia != null else Rostro.malla(rostro.avatar)
	esqueleto.add_child(malla)
	malla.skin = _skin
	malla.skeleton = NodePath("..")
	for s in malla.mesh.get_surface_count():
		malla.set_surface_override_material(s, Rostro.material(malla.mesh.surface_get_name(s), rostro))
	_g.clear()
	for f in malla.mesh.get_blend_shape_count():
		var nombre := String(malla.mesh.get_blend_shape_name(f))
		if FORMAS.has(nombre):
			_g[nombre] = [[[malla, f]], 0.0]
	_cabello()
	# el cuerpo toma la piel de este rostro
	var av := Rostro.avatar(rostro.avatar)
	var meta := Rostro.v3(av.cuello) / Rostro.v3(av.piel) * (rostro.piel as Vector3) * 0.88
	var mejor := ""
	var dif := 99.0
	for k in Rostro.datos().cuerpos:
		if not String(k).begins_with(genero) or "mayor" in k or "adulta" in k:
			continue
		var q := absf(log(Rostro.v3(Rostro.datos().cuerpos[k]).dot(Vector3.ONE) / meta.dot(Vector3.ONE)))
		if q < dif:
			dif = q
			mejor = k
	if datos.get("piel", "") in ["m_mayor", "f_mayor"]:
		mejor = datos.piel
	datos.piel = mejor
	datos.tinte_piel = meta / Rostro.v3(Rostro.datos().cuerpos[mejor])
	# en el cuello, la piel del cuerpo es la de la cara: sin escalon arriba de la ropa
	datos.tono_cuello = meta
	datos.tono_nuca = Rostro.v3(av.get("nuca", av.cuello)) / Rostro.v3(av.piel) * (rostro.piel as Vector3) * 0.88
	for s in cuerpo.mesh.get_surface_count():
		cuerpo.set_surface_override_material(s, _material(cuerpo.mesh.surface_get_name(s), datos))

var cabello := []
func _cabello() -> void:
	for x in cabello:
		x.queue_free()
	cabello = []
	var av := Rostro.avatar(rostro.avatar)
	var n: String = str(datos.get("peinado", rostro.get("peinado", av.get("peinado", ""))))
	if n == "" or not av.has("calva"):
		return
	# de cerca, cada mechon; a mas de 9 metros, una version ligera con menos cartas y mas anchas
	# en la demo, quien solo pasa por el campus trae siempre la version ligera: en el telefono cada malla cuenta
	var solo_lejos: bool = datos.get("fondo", false) and UnDia.pedido()
	for suf in (["_l"] if solo_lejos else ["", "_l"]):
		var c := MeshInstance3D.new()
		c.name = "cabello" + suf
		# al sentarse la cabeza baja medio metro: sin este margen el pelo se recortaba con el cuadro y salia pelon
		c.extra_cull_margin = 0.9
		c.mesh = load(Arte.carpeta_de("pelo") + "pelo_%s_%s%s.res" % [genero, n, suf])
		if suf == "":
			c.visibility_range_end = 9.0 if not UnDia.pedido() else 5.0
		else:
			c.visibility_range_begin = 0.0 if solo_lejos else (5.0 if UnDia.pedido() else 9.0)
			c.visibility_range_end = 70.0
		esqueleto.add_child(c)
		c.skin = _skin
		c.skeleton = NodePath("..")
		c.material_override = Rostro.cabello(rostro)
		c.set_blend_shape_value(0, (float(av.get("talla", 1.0)) - 1.0) / 0.06)
		c.set_blend_shape_value(1, [-0.45, 0.0, 0.8][clampi(int(rostro.get("volumen", 1)), 0, 2)])
		cabello.append(c)

## Cambia peinado y color (la peluqueria). El peinado solo cambia en el protagonista; "color" vacio = el suyo
## extra: {corte_pelo: 0..2, volumen_pelo: 0..2, puntas_pelo: "color", mechas_pelo: 0..2}
func peinar(estilo: String, color: String, barba := "", extra := {}) -> void:
	if hecho:
		return
	var firma := func() -> String: return str([rostro.avatar, rostro.pelo, rostro.get("barba", ""), rostro.get("corte", 0), rostro.get("volumen", 1), rostro.get("puntas", ""), rostro.get("mechas", 0)])
	var antes: String = firma.call()
	datos.merge(extra, true)
	datos.pelo = estilo
	datos.color_pelo = color
	datos.barba = barba
	datos.pelo_nuevo = color
	_elige_rostro()
	if firma.call() != antes:
		var u: Dictionary = atuendo
		_rostro()
		if not u.is_empty():
			ponerse(u)
	_gorro_y_pelo()

## Cambia lo que heredo (el espejo) sin rehacer el cuerpo
func heredar(rasgos: Dictionary) -> void:
	datos.mezcla.rasgos = rasgos
	datos.estatura = float(rasgos.get("estatura", 1.0))
	datos.robusto = float(rasgos.get("robusto", 0.0))
	modelo.scale = Vector3.ONE * float(datos.estatura)
	if hecho:
		return
	var u: Dictionary = atuendo
	for x in [cuerpo]:
		var r: int = x.find_blend_shape_by_name("robusto")
		if r >= 0:
			x.set_blend_shape_value(r, float(datos.robusto))
	_rostro()
	ponerse(u)

## Las personas estan en dos capas: la 2 es la que ve la luz de retrato
func _capas() -> void:
	for x in modelo.find_children("*", "GeometryInstance3D", true, false):
		x.layers = 1 | LuzRetrato.CAPA

## Pone un atuendo completo: {"arriba": ["sueter", "8c1f2f"], "abajo": [...], "zapatos": [...], ...}
var _uniformando := false

## Seguro: nadie aparece sin ropa, aunque se le olvide a quien lo pidio. Solo el uniforme (que va pintado) se lo salta.
func _con_ropa(at: Dictionary) -> Dictionary:
	if _uniformando or at.has("completo"):
		return at
	var f := "_f" if genero == "f" else ""
	var r := at.duplicate(true)
	for q in [["arriba", "playera" + f, "6f7d8c"], ["abajo", "jeans" + f, "33425c"], ["zapatos", "tenis", "e9e5da"]]:
		if r.get(q[0]) == null or str(r[q[0]][0]) == "":
			r[q[0]] = [q[1], q[2]]
	# la malla de los tenis de lona pesa diez veces mas que las demas: en la demo del telefono, otros tenis
	if str(r.zapatos[0]) == "lona" and UnDia.pedido():
		r.zapatos[0] = "correr"
	return r

func ponerse(at: Dictionary) -> void:
	at = _con_ropa(at)
	for x in _puesto:
		x.queue_free()
	_puesto.clear()
	atuendo = at
	if hecho:
		_capas()
		return
	var tapa := Image.create(128, 128, false, Image.FORMAT_L8)
	var suela := 0.0
	var bajo := 9.0
	var pantalon: MeshInstance3D
	var partes := ["completo", "zapatos"] if at.has("completo") else ["abajo", "arriba", "zapatos"]
	for k in partes + ["lentes", "gorro"]:
		if not at.has(k) or at[k] == null or String(at[k][0]) == "":
			continue
		var n := String(at[k][0])
		if k == "gorro" or k == "lentes":
			_puesto.append(_sobre_cabeza("ropa_%s_%s" % [n, genero], k, _material_prenda(n, String(at[k][1]))))
			_puesto[-1].set_meta("que", k)
			continue
		var x := _parte("ropa_%s_%s" % [n, genero])
		x.set_surface_override_material(0, _material_prenda(n, String(at[k][1])))
		_puesto.append(x)
		bajo = minf(bajo, float(x.mesh.get_meta("bajo", 9.0)))
		if k == "abajo":
			pantalon = x
		suela = maxf(suela, float(x.mesh.get_meta("suela", 0.0)))
		var im: Image = _tapa_de(n)
		_junta(tapa, im)
	_tapa = ImageTexture.create_from_image(tapa)
	if pantalon:
		pantalon.set_instance_shader_parameter("corte", bajo + 0.014)   # la orilla de arriba no es pareja: se deja un poco mas de pantalon
	# cada quien tapa distinto: material propio solo para el cuerpo
	var mp: ShaderMaterial = cuerpo.get_surface_override_material(0).duplicate()
	mp.set_shader_parameter("tapa", _tapa)
	mp.set_shader_parameter("con_tapa", true)
	cuerpo.set_surface_override_material(0, mp)
	_capas()
	modelo.position.y = suela * modelo.scale.y
	_gorro_y_pelo()

## Uniforme de competencia: que = "nado", "remo" o "pista"; a = color de arriba, b = color de abajo
func uniformar(que: String, a: String, b: String, tenis := false) -> void:
	if hecho:
		return
	_uniformando = true
	ponerse({"zapatos": ["correr", ""]} if que == "pista" or tenis else {})
	_uniformando = false
	var mp: ShaderMaterial = cuerpo.get_surface_override_material(0)
	mp.set_shader_parameter("uniforme", _t("unif_%s_%s.png" % [que, genero]))
	mp.set_shader_parameter("con_uniforme", true)
	cuerpo.set_instance_shader_parameter("uni_a", Color(a))
	cuerpo.set_instance_shader_parameter("uni_b", Color(b))
	if que == "nado":
		malla.set_instance_shader_parameter("gorra", Color(a))
		malla.set_instance_shader_parameter("gorro", 0.007)

func _gorro_y_pelo() -> void:
	# debajo de una gorra el pelo se aplasta
	var con := false
	for x in _puesto:
		con = con or x.get_meta("que", "") == "gorro"
	malla.set_instance_shader_parameter("gorro", 0.022 if con else 0.0)
	for x in cabello:
		x.set_instance_shader_parameter("gorro", 1.0 if con else 0.0)
		x.set_instance_shader_parameter("capucha", (1.345 if genero == "f" else 1.535) if str(atuendo.get("arriba", [""])[0]) == "sudadera" else -9.0)

static var _tapas := {}
static func _tapa_de(n: String) -> Image:
	if not _tapas.has(n):
		var i: Image = _t(n + "_tapa.png").get_image()
		if i.is_compressed():
			i.decompress()
		i.convert(Image.FORMAT_L8)
		_tapas[n] = i
	return _tapas[n]

static func _junta(a: Image, b: Image) -> void:
	var x := a.get_data()
	var y := b.get_data()
	for i in 128 * 128:
		if y[i] > 127:
			x[i] = 255
	a.set_data(128, 128, false, Image.FORMAT_L8, x)

static func _material_prenda(n: String, color: String) -> Material:
	var p: Dictionary = prendas()[n]
	return _mat("pr%s%s" % [n, color], func():
		if p.tipo == "lentes":
			var g := StandardMaterial3D.new()
			g.albedo_texture = _t(n + (".png" if p.alfa_ else ".jpg"))
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if p.alfa_ else BaseMaterial3D.TRANSPARENCY_DISABLED
			g.roughness = 0.15
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			return g
		var m := ShaderMaterial.new()
		m.shader = load("res://demo/codigo/prenda%s.gdshader" % ("_calada" if p.alfa_ else ""))
		m.set_shader_parameter("tela", _t(n + (".png" if p.alfa_ else ".jpg")))
		m.set_shader_parameter("relieve", _t(n + "_n.png"))
		m.set_shader_parameter("tejido", load("res://demo/personajes/tex/tela_detalle.png"))
		m.set_shader_parameter("pliegues", load("res://demo/personajes/tex/pliegues.png"))
		# lo tejido grueso ya trae su relieve; lo liso necesita pliegues o parece plastico
		m.set_shader_parameter("arrugas", 0.0 if p.tipo in ["zapatos", "gorro"] or n in ["sueter", "sueter_ochos", "nordico", "sudadera"] else 0.26 if n in ["camisa", "camisa_corbata", "playera", "playera_f", "polo", "sudadera", "rayas", "sin_mangas", "cuello_alto", "blusa_cordon", "cuello_v"] else 0.1)
		m.set_shader_parameter("tinte", Color(color) if color != "" else Color.WHITE)
		m.set_shader_parameter("tenir", 1.0 if p.get("color", "") == "tinte" else 0.0)
		m.set_shader_parameter("lavado", {"chinos": 0.88, "camisa": 0.5, "pantalon": 0.5}.get(n, 0.0))
		m.set_shader_parameter("rugosidad", 0.5 if p.tipo == "zapatos" else 0.88)
		m.set_shader_parameter("pelusa", 0.05 if p.tipo == "zapatos" else 0.3)
		m.set_shader_parameter("hilos", 0.0 if p.tipo == "zapatos" else 34.0 if "traje" in n or n == "vestir" else 15.0 if n == "camisa" else 24.0)
		m.set_shader_parameter("trama", 0.46 if n == "camisa" else 0.2)
		if n == "camisa":
			m.set_shader_parameter("arrugas", 0.5)
		return m)

func _material(n: String, d: Dictionary) -> Material:
	match n:
		"piel":
			return _mat("piel%s%s%s%s" % [d.piel, d.get("tinte_piel", Vector3.ONE), genero, d.get("tono_nuca", Vector3.ZERO)], func():
				var m := ShaderMaterial.new()
				m.shader = load("res://demo/codigo/piel.gdshader")
				m.set_shader_parameter("textura", _t("piel_%s.jpg" % d.piel))
				m.set_shader_parameter("relieve", _t("piel_relieve.jpg"))
				m.set_shader_parameter("detalle", _tex("piel_detalle.png"))
				m.set_shader_parameter("zonas", _t("piel_zonas.png"))
				m.set_shader_parameter("arrugas", 1.0 if "mayor" in d.piel else 0.16 if genero == "m" else 0.10)
				m.set_shader_parameter("poros", 0.4 if "mayor" in d.piel else 0.22)
				m.set_shader_parameter("tinte_piel", d.get("tinte_piel", Vector3.ONE))
				m.set_shader_parameter("tono_cuello", d.get("tono_cuello", Vector3.ZERO))
				m.set_shader_parameter("tono_nuca", d.get("tono_nuca", Vector3.ZERO))
				return m)
	return _mat(n, func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = _t(n + ".jpg")
		m.albedo_color = Color(0.8, 0.76, 0.7) if n == "dientes" else Color(0.7, 0.45, 0.42)
		m.roughness = 0.25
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
	if porte:
		porte.libre[0 if lado == "l" else 1] = false

## La sonrisa de las cabezas es timida: se le sube para que se note
const FUERZA := {"sonrisa": 1.65, "sorpresa": 1.15}

func _forma(n: String, v: float) -> void:
	if _g.has(n) and absf(_g[n][1] - v) > 0.004:
		_g[n][1] = v
		for par in _g[n][0]:
			par[0].set_blend_shape_value(par[1], v * FUERZA.get(n, 1.0) * (1.3 if n == "sonrisa" and genero == "m" else 1.0))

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

static var _mat_pies: ShaderMaterial

## La sombra suave que queda pegada a los pies: sin ella la gente parece flotar cuando no le da el sol
static func _sombra_pies() -> MeshInstance3D:
	if _mat_pies == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float pies = exp(-dot((q - vec2(0.16, 0.0)) * vec2(3.4, 2.2), (q - vec2(0.16, 0.0)) * vec2(3.4, 2.2))) + exp(-dot((q + vec2(0.16, 0.0)) * vec2(3.4, 2.2), (q + vec2(0.16, 0.0)) * vec2(3.4, 2.2)));
	float s = clamp(pies * 0.55 + 0.32 * exp(-r * r * 3.2), 0.0, 0.8) * smoothstep(1.0, 0.7, r);
	ALBEDO = vec3(0.012, 0.012, 0.016);
	ALPHA = s;
}"""
		_mat_pies = ShaderMaterial.new()
		_mat_pies.shader = sh
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(1.15, 1.15)
	m.mesh = q
	m.name = "sombra_pies"
	m.material_override = _mat_pies
	m.position.y = 0.018
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 22.0
	return m

func _process(delta: float) -> void:
	if porte and not porte.cerca:
		return
	# parpadea cada pocos segundos, a veces dos veces seguidas
	_parpadeo -= delta
	if _parpadeo < -0.17:
		_doble = not _doble and randf() < 0.16
		_parpadeo = 0.06 if _doble else randf_range(1.6, 5.2)
	var cierra := 0.0
	if _parpadeo < 0.0:
		var u := -_parpadeo / 0.17
		cierra = smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(0.45, 1.0, u))
	var t := ahora()
	var q := [0.0, 0.0, 0.0, 0.0]
	if hablando:
		var k := int((t - habla_inicio) * 15.0)
		if k < habla_texto.length():
			var c := habla_texto[k].to_lower()
			var fuerte: bool = TILDES.has(c) and c != "y"
			c = TILDES.get(c, c)
			q = LETRAS.get(c, [0.0, 0.0, 0.0, 0.0] if c in " ,.?!¿¡:;" else [0.18, 0.2, 0.0, 0.0])
			if k != _letra:
				# los acentos se marcan con la cabeza, la mano y las cejas
				if (fuerte or habla_texto[k] in "¿¡!" or (c in "aeo" and randf() < 0.05)) and porte:
					porte.acento()
					_cejas = maxf(_cejas, randf_range(0.35, 0.8))
				_letra = k
	else:
		_letra = -1
	for i in 4:
		_vis[i] = lerpf(_vis[i], q[i], clampf(delta * (20.0 if i < 3 else 28.0), 0.0, 1.0))
	_boca = _vis[0]
	_forma("boca", _boca * 0.86)
	_forma("e", _vis[1] * 0.75)
	_forma("u", _vis[2] * 0.85)
	_forma("mbp", _vis[3] * 0.8)
	_cejas = lerpf(_cejas, 0.0, clampf(delta * 1.9, 0.0, 1.0))
	_forma("cejas", _cejas + maxf(0.0, sin(t * 0.37 + position.x * 3.0)) * 0.08)
	for n in ["sonrisa", "triste", "duda", "sorpresa"]:
		_forma(n, lerpf(_g[n][1], 0.9 if gesto == n else (0.13 + 0.06 * sin(t * 0.23 + position.z) if n == "sonrisa" and gesto == "" else 0.0), clampf(delta * 5.0, 0.0, 1.0)) if _g.has(n) else 0.0)
	# voltea hacia quien le interesa, sin pasarse de lo natural: primero los ojos, luego la cabeza
	var meta := Vector2.ZERO
	var atento := false
	if mirar_a and is_instance_valid(mirar_a):
		var l := to_local(mirar_a.global_position + Vector3(0, 1.55, 0)) - Vector3(0, 1.5, 0)
		if l.length() < 7.0:
			var y := atan2(-l.x, -l.z)
			if absf(y) < 1.9:
				meta = Vector2(clampf(y, -1.15, 1.15), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.40, 0.40))
				atento = true
	_salto_t -= delta
	if _salto_t < 0.0:
		var aparta: bool = atento and randf() < (0.30 if hablando else 0.12)
		_salto_t = randf_range(0.5, 1.1) if aparta else randf_range(0.4, 2.2)
		# mirando a alguien, los ojos brincan entre sus ojos y su boca; a ratos se van a otro lado, a pensar
		_salto = Vector2(randf_range(0.14, 0.26) * (1.0 if randf() < 0.5 else -1.0), randf_range(-0.12, 0.10)) if aparta else Vector2(randf_range(-0.045, 0.045), randf_range(-0.05, 0.02)) * (1.0 if atento else 2.6)
		if aparta and randf() < 0.5 and _parpadeo > 0.3:
			_parpadeo = 0.0
	_cuello = _cuello.lerp(meta, clampf(delta * 3.6, 0.0, 1.0))
	if porte:
		porte.gira = _cuello
	var ojo := meta - _cuello * 0.90 + _salto
	ojo = Vector2(clampf(ojo.x, -0.30, 0.30), clampf(ojo.y, -0.20, 0.16))
	_mirada = _mirada.lerp(ojo, clampf(delta * 26.0, 0.0, 1.0))
	malla.set_instance_shader_parameter("mirada", Vector2(sin(_mirada.x), -sin(_mirada.y)) * 0.40)
	# el parpado baja con la mirada
	_forma("parpadeo", clampf(maxf(cierra, clampf(-_mirada.y, 0.0, 0.2) * 1.6 + (_g.sonrisa[1] * 0.16 if _g.has("sonrisa") else 0.0)), 0.0, 1.0))
