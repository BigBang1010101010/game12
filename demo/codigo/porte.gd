extends SkeletonModifier3D
class_name Porte
## Lo que hace que alguien se vea vivo cuando "no hace nada": respira, cambia el peso de pierna, acomoda los
## brazos a su modo, mueve las manos al hablar y voltea primero con los ojos, luego la cabeza y al final los hombros.
## Va encima de la animacion y solo trabaja en quien esta cerca de la camara.

## Como se para cada quien. Los que no estan aqui sacan el suyo de su nombre
const DE := {"theo": "juntas", "eleanor": "cruzados", "zara": "cadera", "kai": "bolsillos", "mateo": "bolsillos", "whitcomb": "atras",
	"rosario": "cadera", "walter": "", "daniel": "cruzados", "grace": "juntas", "ines": "juntas", "ravi": "bolsillos", "lucia": "juntas",
	"jiwoo": "atras", "camila": "cadera", "nour": "cruzados", "jugador": ""}
const LEJOS := 15.0
## Donde va la mano (x en anchos de hombro hacia afuera, y entre cadera 0 y hombro 1, z en metros hacia el frente),
## hacia donde sale el codo, hacia donde apuntan los dedos y hacia donde mira la palma. x siempre es "hacia afuera"
const POSES := {
	"": [Vector3(1.12, -0.17, 0.015), Vector3(0.55, -0.1, -1.0), Vector3(-0.05, -1.0, 0.14), Vector3(-1.0, 0.0, -0.08)],
	"bolsillos": [Vector3(0.80, -0.03, 0.035), Vector3(0.7, -0.1, -1.0), Vector3(-0.10, -1.0, 0.22), Vector3(-1.0, 0.0, -0.1)],
	"cruzados": [Vector3(-0.20, 0.50, 0.165), Vector3(0.85, -1.0, 0.1), Vector3(-1.0, 0.30, -0.25), Vector3(-0.2, -0.25, -1.0)],
	"cadera": [Vector3(0.98, 0.12, -0.015), Vector3(1.0, 0.15, -0.45), Vector3(-0.35, -0.55, 0.8), Vector3(-1.0, -0.25, -0.25)],
	"juntas": [Vector3(0.20, 0.04, 0.150), Vector3(0.9, -0.5, -0.4), Vector3(-0.75, -0.75, 0.05), Vector3(-0.1, 0.0, -1.0)],
	"atras": [Vector3(0.15, 0.04, -0.150), Vector3(0.7, 0.0, -0.8), Vector3(-0.8, -0.7, 0.0), Vector3(0.0, 0.1, -1.0)],
	# con algo en la mano: la libreta o el teléfono enfrente, y el lápiz listo a un lado
	"trae": [Vector3(0.34, 0.44, 0.255), Vector3(0.75, -1.0, -0.35), Vector3(-0.55, 0.30, 0.70), Vector3(-0.15, 0.62, -0.75)],
	"apunta": [Vector3(0.52, 0.52, 0.250), Vector3(0.85, -1.0, -0.25), Vector3(-0.72, -0.10, 0.60), Vector3(-0.35, -0.80, -0.35)]}

var p: Persona
var pose := ""
var cerca := true
var gira := Vector2.ZERO            # hacia donde voltea la cabeza (lo pone Persona)
var libre := [true, true]           # una mano con algo agarrado no se mueve
var cosa := ["", ""]                # "trae" o "apunta": lo que hace con lo que agarró (sin esto, se queda la animación)
var _h := {}
var _t := 0.0
var _rev := 0.0
var _w := 0.0                       # cuanto lleva puesta su pose
var _prisa := 1.5
var _peso := 0.0
var _peso_a := 0.0
var _peso_t := 0.0
var _g := [0.0, 0.0]                # manos al hablar
var _g_a := [0.0, 0.0]
var _g_t := 0.0
var _g_p := [Vector3.ZERO, Vector3.ZERO]
var _g_m := [Vector3(-0.5, 0.7, -0.3), Vector3(-0.5, 0.7, -0.3)]
var _golpe := 0.0
var _s := 0.0
## Bailar: cuanto (0 a 1), en que segundo cayo un golpe de la cancion y a que paso va. Cada quien baila a su manera
var ritmo := 0.0
var estilo := 0
## Manos puestas a propósito (botar un balón, alzar los brazos): [lugar, dedos, palma, cuánto] por mano, o null
var pide := [null, null]
var _pide := [0.0, 0.0]
var _pide_q := [null, null]
## Reírse sentado (0 a 1): sacude los hombros, echa la cabeza atrás y unos aplauden
var risa := 0.0
static var cero := 0.0
static var compas := 112.0
var _r := 0.0

func _ready() -> void:
	var e := get_skeleton()
	for n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head"]:
		_h[n] = e.find_bone(n)
	for l in ["l", "r"]:
		for n in ["clavicle_", "upperarm_", "lowerarm_", "hand_", "thigh_", "calf_", "foot_", "middle_01_", "index_01_", "pinky_01_"]:
			_h[n + l] = e.find_bone(n + l)
	_t = randf() * 60.0
	_s = randf() * 90.0
	elegir()
	# en la demo la pose entra desde el primer cuadro y rápido: la animación base trae las manos atrás
	if UnDia.pedido():
		_w = 1.0
		_prisa = 4.5

## Mismo punto de partida siempre (para grabar un clip por tramos en varias maquinas)
func siembra() -> void:
	_t = randf() * 60.0
	_s = randf() * 90.0
	_peso_t = randf_range(5.0, 12.0)
	_peso_a = randf_range(-0.8, 0.8)
	_peso = _peso_a
	_g_t = 0.4
	_golpe = 0.0
	_g = [0.0, 0.0]
	_g_a = [0.0, 0.0]
	_rev = randf() * 0.3
	cerca = true
	_w = 1.0 if p.actual == "Quieto" and libre[0] and libre[1] else 0.0

func elegir() -> void:
	if p.datos.has("pose"):
		pose = str(p.datos.pose)
	elif DE.has(p.id) or p.datos.has("mezcla"):
		pose = str(DE.get(p.id, ""))
	else:
		var k := absi(hash(str(p.id) + str(p.rostro.get("avatar", "")) + str(p.atuendo))) % 9
		pose = ["", "", "", "cruzados", "atras", "juntas", "bolsillos", "bolsillos", "cadera"][k] if p.genero == "m" else ["", "", "", "cruzados", "cruzados", "juntas", "juntas", "cadera", "bolsillos"][k]
	# sin bolsas no hay donde meter las manos
	# con las manos atrás, de frente se asomaban los dedos entre las piernas
	if pose == "atras" and UnDia.pedido():
		pose = "bolsillos"
	if pose == "bolsillos" and (p.atuendo.has("completo") and p.genero == "f" or "falda" in str(p.atuendo.get("abajo", ""))):
		pose = "juntas"

func _process_modification_with_delta(dt: float) -> void:
	var e := get_skeleton()
	if e == null or p == null:
		return
	dt = minf(dt, 0.1)
	_rev -= dt
	if _rev < 0.0:
		_rev = 0.35 + randf() * 0.2
		var c := get_viewport().get_camera_3d()
		cerca = c == null or c.global_position.distance_to(e.global_position) < LEJOS
	if not cerca:
		return
	_t += dt
	var parado: bool = p.actual in ["Quieto", "Hablar", "Timido"]
	_r = move_toward(_r, ritmo, dt * 1.4)
	if p.actual in ["Quieto", "Hablar"]:
		_cadera(e, dt)
	_respira(e, parado)
	if risa > 0.01:
		_rie(e)
	_voltea(e)
	_brazos(e, dt)

func _n(f: float, k: float) -> float:
	return (sin(_t * f + _s + k) + sin(_t * f * 1.73 + _s * 1.3 + k * 2.1)) * 0.5

func _rota(e: Skeleton3D, n: String, b: Basis) -> void:
	var i: int = _h[n]
	if i >= 0:
		var x := e.get_bone_global_pose(i)
		x.basis = b * x.basis
		e.set_bone_global_pose(i, x)

## El peso descansa en una pierna; cada tanto se cambia. Los pies no se mueven de su lugar
func _cadera(e: Skeleton3D, dt: float) -> void:
	_peso_t -= dt
	if _peso_t < 0.0:
		_peso_t = randf_range(5.0, 12.0)
		_peso_a = randf_range(0.55, 1.0) * (-1.0 if _peso_a > 0.0 else 1.0)
	_peso = lerpf(_peso, _peso_a, 1.0 - exp(-dt * 1.7))
	var pies := [e.get_bone_global_pose(_h.foot_l), e.get_bone_global_pose(_h.foot_r)]
	var rod := [e.get_bone_global_pose(_h.calf_l).origin, e.get_bone_global_pose(_h.calf_r).origin]
	var x := e.get_bone_global_pose(_h.pelvis)
	x.origin += Vector3(_peso * 0.024 + _n(0.5, 1.0) * 0.003, -0.007 * absf(_peso) - 0.002, _n(0.41, 5.0) * 0.004)
	if _r > 0.01:
		# el cuerpo baja en cada golpe y el peso pasa de un pie al otro; el pie que descansa se levanta tantito
		var f := golpe_de()
		var la := sin(f * PI)
		x.origin += Vector3(la * 0.052, -0.016 - 0.030 * (0.5 + 0.5 * cos(f * TAU)), 0.014 * sin(f * TAU)) * _r
		x.basis = Basis(Vector3.UP, deg_to_rad(sin(f * PI + 0.5) * 9.0 * _r)) * Basis(Vector3.BACK, deg_to_rad(la * -5.0 * _r)) * x.basis
		for i in 2:
			var alza := maxf(0.0, (la if i == 1 else -la) - 0.25) * _r
			pies[i].origin += Vector3((0.03 if i == 1 else -0.03) * alza * float(estilo % 2), 0.050 * alza, 0.0)
			pies[i].basis = Basis(Vector3.RIGHT, deg_to_rad(16.0 * alza)) * pies[i].basis
		_rota(e, "spine_01", Basis(Vector3.BACK, deg_to_rad(la * 6.0 * _r)))
		_rota(e, "spine_03", Basis(Vector3.UP, deg_to_rad(sin(f * PI + 0.5) * -13.0 * _r)) * Basis(Vector3.BACK, deg_to_rad(sin(f * PI + 0.9) * 4.0 * _r)))
		_rota(e, "head", Basis(Vector3.RIGHT, deg_to_rad((0.5 + 0.5 * cos(f * TAU)) * 7.0 * _r)) * Basis(Vector3.BACK, deg_to_rad(la * -5.0 * _r)))
	x.basis = Basis(Vector3.BACK, deg_to_rad(_peso * 1.7)) * x.basis
	e.set_bone_global_pose(_h.pelvis, x)
	_rota(e, "spine_01", Basis(Vector3.BACK, deg_to_rad(-_peso * 2.1)))
	_rota(e, "spine_03", Basis(Vector3.BACK, deg_to_rad(-_peso * 0.8)))
	for i in 2:
		var l: String = ["l", "r"][i]
		var a := e.get_bone_global_pose(_h["thigh_" + l]).origin
		var m: Vector3 = (rod[i] as Vector3) - a.lerp(pies[i].origin, 0.5) + Vector3(0, 0, 0.05)
		_dos(e, _h["thigh_" + l], _h["calf_" + l], _h["foot_" + l], pies[i].origin, m)
		e.set_bone_global_pose(_h["foot_" + l], pies[i])

## En que golpe va la cancion (con decimales)
func golpe_de() -> float:
	return (Persona.ahora() - cero) * compas / 60.0 + float(estilo) * 0.06

func _respira(e: Skeleton3D, parado: bool) -> void:
	var s := sin(_t * TAU / (3.7 if not p.hablando else 2.9))
	var k := 1.0 if parado or p.actual.begins_with("Sentado") else 0.4
	_rota(e, "spine_02", Basis(Vector3.RIGHT, deg_to_rad(-0.9 * s * k)))
	_rota(e, "spine_03", Basis(Vector3.RIGHT, deg_to_rad(-0.8 * s * k + _n(0.33, 2.0) * 0.6 * k)) * Basis(Vector3.UP, deg_to_rad(_n(0.27, 7.0) * 1.4 * k)))
	var ho := 6.5 if parado else 3.0
	_rota(e, "clavicle_l", Basis(Vector3.BACK, deg_to_rad(0.9 * s * k - ho)))
	_rota(e, "clavicle_r", Basis(Vector3.BACK, deg_to_rad(-0.9 * s * k + ho)))
	_rota(e, "neck_01", Basis(Vector3.RIGHT, deg_to_rad(1.5 * s * k)))

func _rie(e: Skeleton3D) -> void:
	var k := 0.5 + 0.5 * sin(_t * 15.0 + _s)
	var va := sin(_t * 2.1 + _s * 3.0)
	_rota(e, "spine_01", Basis(Vector3.RIGHT, deg_to_rad((9.0 * va + 4.0 * k) * risa)) * Basis(Vector3.BACK, deg_to_rad(5.0 * sin(_t * 1.7 + _s) * risa)))
	_rota(e, "spine_03", Basis(Vector3.RIGHT, deg_to_rad(5.0 * k * risa)))
	_rota(e, "clavicle_l", Basis(Vector3.BACK, deg_to_rad(9.0 * k * risa)))
	_rota(e, "clavicle_r", Basis(Vector3.BACK, deg_to_rad(-9.0 * k * risa)))
	_rota(e, "head", Basis(Vector3.RIGHT, deg_to_rad((-16.0 * maxf(0.0, -va) - 5.0 * k) * risa)))

func _voltea(e: Skeleton3D) -> void:
	var a := 2.3 if p.hablando else 0.9
	_golpe = maxf(0.0, _golpe - get_process_delta_time() * 3.2)
	var g := gira
	for q in [["spine_03", 0.10], ["neck_01", 0.34], ["head", 0.46]]:
		_rota(e, q[0], Basis(Vector3.UP, g.x * q[1]) * Basis(Vector3.RIGHT, -g.y * q[1]))
	_rota(e, "head", Basis(Vector3.UP, deg_to_rad(_n(0.62, 3.0) * a)) * Basis(Vector3.RIGHT, deg_to_rad(_n(0.9, 9.0) * a * 0.7 + sin(_golpe * PI) * 3.6)) * Basis(Vector3.BACK, deg_to_rad(_n(0.45, 11.0) * a * 1.1)))

## Un acento al hablar: cabecea y la mano marca el golpe
func acento() -> void:
	_golpe = 1.0

func _brazos(e: Skeleton3D, dt: float) -> void:
	var de_pie: bool = p.actual in ["Quieto", "Hablar"]
	var carga: bool = cosa[0] != "" or cosa[1] != ""
	_w = move_toward(_w, 1.0 if p.actual == "Quieto" and (carga or (libre[0] and libre[1])) else 0.0, dt * _prisa)
	# al hablar, una mano o las dos suben, marcan el ritmo y descansan
	if _r > 0.05 and de_pie:
		var f := golpe_de()
		_g_a = [_r, _r]
		for i in 2:
			var o := f * PI + (PI if i == 1 else 0.0)
			var su := sin(o)
			match estilo % 5:
				0:   # puños que suben y bajan, uno y uno
					_g_p[i] = Vector3(1.10, 0.62 + 0.30 * su, 0.26 + 0.06 * cos(o))
					_g_m[i] = Vector3(-0.8, 0.0, -0.3)
				1:   # brazos arriba
					_g_p[i] = Vector3(1.25 + 0.30 * su, 1.72 + 0.12 * cos(f * TAU), 0.10)
					_g_m[i] = Vector3(-0.3, 0.1, 1.0)
				2:   # sueltos a los lados, como péndulo
					_g_p[i] = Vector3(1.62, 0.16 + 0.10 * absf(su), 0.04 + 0.20 * su)
					_g_m[i] = Vector3(-1.0, -0.2, 0.0)
				3:   # una arriba y la otra en la cintura
					_g_p[i] = Vector3(1.10 + 0.20 * su, 1.70 + 0.16 * cos(f * TAU), 0.12) if i == 1 else Vector3(1.05, 0.12, 0.02)
					_g_m[i] = Vector3(-0.3, 0.1, 1.0) if i == 1 else Vector3(-1.0, -0.2, -0.2)
				4:   # palmas en cada golpe
					_g_p[i] = Vector3(0.14 + 0.62 * absf(sin(f * PI)), 0.92, 0.31)
					_g_m[i] = Vector3(-1.0, 0.0, 0.0)
	elif p.hablando and de_pie:
		_g_t -= dt
		if _g_t < 0.0:
			_g_t = randf_range(0.8, 1.9)
			var q := randf()
			var der := randf() < 0.65
			_g_a = [1.0, 1.0] if q < 0.28 else ([0.0, 1.0] if der else [1.0, 0.0]) if q < 0.78 else [0.0, 0.0]
			for i in 2:
				_g_p[i] = Vector3(randf_range(0.7, 1.15), randf_range(0.36, 0.60), randf_range(0.24, 0.33))
				_g_m[i] = Vector3(-1.0, randf_range(-0.2, 0.3), -0.2) if randf() < 0.4 else Vector3(-0.45, 0.9, -0.2)
	else:
		_g_a = [0.0, 0.0]
		_g_t = 0.1
		if risa > 0.25 and int(absf(_s)) % 2 == 0:
			_g_a = [0.95, 0.95]
			for i in 2:
				_g_p[i] = Vector3(0.12 + 0.50 * absf(sin(_t * 11.0 + _s)), 0.78, 0.34)
				_g_m[i] = Vector3(-1.0, 0.0, 0.0)
	var S := (e.get_bone_global_pose(_h.upperarm_l).origin + e.get_bone_global_pose(_h.upperarm_r).origin) * 0.5
	var P := e.get_bone_global_pose(_h.pelvis).origin
	var an := absf(e.get_bone_global_pose(_h.upperarm_l).origin.x - S.x)
	var gordo := float(p.datos.get("robusto", 0.0)) * 0.035
	for i in 2:
		_g[i] = lerpf(_g[i], _g_a[i], 1.0 - exp(-dt * (5.5 if _g_a[i] > _g[i] else 3.2)))
		var gk: float = _g[i] if libre[i] else 0.0
		var wk := _w * _w * (3.0 - 2.0 * _w)
		_pide[i] = move_toward(_pide[i], float(pide[i][3]) if pide[i] != null else 0.0, dt * 7.0)
		if pide[i] != null:
			_pide_q[i] = pide[i]
		if gk < 0.01 and wk < 0.01 and _pide[i] < 0.01:
			continue
		var l: String = ["l", "r"][i]
		var s := 1.0 if i == 0 else -1.0
		var m := e.get_bone_global_pose(_h["hand_" + l]).origin
		var hom := e.get_bone_global_pose(_h["upperarm_" + l]).origin
		var co := e.get_bone_global_pose(_h["lowerarm_" + l]).origin - hom.lerp(m, 0.5)
		var meta := m
		var polo := co
		var dedos := Vector3.ZERO
		var palma := Vector3.ZERO
		var suya: String = pose if not carga else str(cosa[i])
		if wk > 0.01 and not (suya == "cadera" and i == 0 and p.genero == "f"):
			var q: Array = POSES[suya]
			var v: Vector3 = q[0]
			if suya == "cruzados" and i == 1:
				v += Vector3(0.0, -0.075, 0.045)
			elif suya == "juntas" and i == 1:
				v += Vector3(-0.05, 0.03, 0.030)
			var a := Vector3(S.x + v.x * an * s, lerpf(P.y, S.y, v.y), P.z * 0.4 + S.z * 0.6 + v.z + signf(v.z) * gordo)
			dedos = q[2]
			palma = q[3]
			meta = m.lerp(a, wk)
			polo = co.normalized().lerp(Vector3(q[1].x * s, q[1].y, q[1].z).normalized(), wk)
		if gk > 0.01:
			var v: Vector3 = _g_p[i]
			var b := sin(_t * 6.1 + i * 1.3) * 0.010 + sin(_golpe * PI) * -0.030
			var a := Vector3(S.x + v.x * an * s, lerpf(P.y, S.y, v.y) + b, S.z + v.z + gordo + _n(1.6, 20.0 + i) * 0.015)
			meta = meta.lerp(a, gk)
			polo = polo.normalized().lerp(Vector3(0.45 * s, -1.0, -0.35).normalized(), gk)
			dedos = dedos.lerp(Vector3(-0.15, 1.0, 0.25) if v.y > 1.2 or risa > 0.25 or (_r > 0.05 and estilo % 5 == 4) else Vector3(-0.30, 0.22 + 0.25 * sin(_t * 2.3 + i), 0.9), gk)
			palma = palma.lerp(_g_m[i], gk)
		if _pide[i] > 0.01:
			var v: Vector3 = _pide_q[i][0]
			var a := Vector3(S.x + v.x * an * s, lerpf(P.y, S.y, v.y), S.z + v.z + gordo)
			meta = meta.lerp(a, _pide[i])
			polo = polo.normalized().lerp(Vector3(0.8 * s, -0.7, -0.5).normalized(), _pide[i])
			dedos = dedos.lerp(_pide_q[i][1], _pide[i])
			palma = palma.lerp(_pide_q[i][2], _pide[i])
		_dos(e, _h["upperarm_" + l], _h["lowerarm_" + l], _h["hand_" + l], meta, polo)
		if suya == "bolsillos" and wk > 0.35 and gk < 0.3:
			# adentro de la bolsa los dedos no se ven: se recogen para que no salgan por la tela
			for n in ["index", "middle", "ring", "pinky", "thumb"]:
				var d1 := e.find_bone(n + "_01_" + l)
				if d1 >= 0:
					e.set_bone_pose_scale(d1, Vector3.ONE * 0.12)
		if dedos != Vector3.ZERO:
			_mano(e, l, s, Vector3(dedos.x * s, dedos.y, dedos.z), Vector3(palma.x * s, palma.y, palma.z), maxf(maxf(wk, gk), _pide[i]))

## Acomoda la mano: hacia donde apuntan los dedos y hacia donde mira la palma. El antebrazo gira con ella, como de verdad
func _mano(e: Skeleton3D, l: String, s: float, dedos: Vector3, palma: Vector3, w: float) -> void:
	var h: int = _h["hand_" + l]
	var c := e.get_bone_global_pose(h)
	var ve := func() -> Basis:
		var o := e.get_bone_global_pose(h).origin
		var f := (e.get_bone_global_pose(_h["middle_01_" + l]).origin - o).normalized()
		var n := f.cross(e.get_bone_global_pose(_h["index_01_" + l]).origin - e.get_bone_global_pose(_h["pinky_01_" + l]).origin).normalized() * s
		return Basis(f, n, f.cross(n))
	var F: Basis = ve.call()
	var f := dedos.normalized()
	var n := (palma - f * palma.dot(f)).normalized()
	# cuanto hay que girar sobre el eje del antebrazo: 45 % lo pone el antebrazo
	var co := e.get_bone_global_pose(_h["lowerarm_" + l])
	var eje := (c.origin - co.origin).normalized()
	var a := (F.y - eje * F.y.dot(eje)).normalized()
	var b := (n - eje * n.dot(eje)).normalized()
	co.basis = Basis(eje, clampf(a.signed_angle_to(b, eje), -1.9, 1.9) * 0.45 * w) * co.basis
	e.set_bone_global_pose(_h["lowerarm_" + l], co)
	F = ve.call()
	var q := Quaternion((Basis(f, n, f.cross(n)) * F.inverse()).orthonormalized())
	c = e.get_bone_global_pose(h)
	c.basis = Basis(Quaternion.IDENTITY.slerp(q, w)) * c.basis
	e.set_bone_global_pose(h, c)

## Dos huesos que llegan a un punto; "polo" es hacia donde apunta el codo o la rodilla
func _dos(e: Skeleton3D, i1: int, i2: int, i3: int, meta: Vector3, polo: Vector3) -> void:
	var p1 := e.get_bone_global_pose(i1)
	var p2 := e.get_bone_global_pose(i2)
	var p3 := e.get_bone_global_pose(i3)
	var a := p1.origin.distance_to(p2.origin)
	var b := p2.origin.distance_to(p3.origin)
	var v := meta - p1.origin
	var d := clampf(v.length(), 0.06, (a + b) * 0.998)
	var dir := v.normalized()
	polo = polo - dir * polo.dot(dir)
	if polo.length() < 0.001:
		return
	polo = polo.normalized()
	var ca := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var codo := p1.origin + dir * (a * ca) + polo * (a * sqrt(1.0 - ca * ca))
	p1.basis = Basis(Quaternion((p2.origin - p1.origin).normalized(), (codo - p1.origin).normalized())) * p1.basis
	e.set_bone_global_pose(i1, p1)
	p2 = e.get_bone_global_pose(i2)
	p3 = e.get_bone_global_pose(i3)
	p2.basis = Basis(Quaternion((p3.origin - p2.origin).normalized(), (p1.origin + dir * d - p2.origin).normalized())) * p2.basis
	e.set_bone_global_pose(i2, p2)
